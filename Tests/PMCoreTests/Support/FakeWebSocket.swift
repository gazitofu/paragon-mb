import Foundation
import XCTest
@testable import PMCore

final class FakeConnection: KISWebSocketConnection, @unchecked Sendable {
    enum Script {
        case failOnSend
        case failOnReceive
        case deliver([String], end: End)
    }

    enum End {
        case fail
        case hangUntilClosed
        case failAfter(TimeInterval)
    }

    private enum Failure: Error {
        case closed
        case send
        case receive
    }

    private struct PendingReceive {
        let continuation: CheckedContinuation<String, Error>
        let timer: Task<Void, Never>?
    }

    private let lock = NSLock()
    private let script: Script
    private let afterSend: (@Sendable (Int) async -> Void)?
    private var nextMessage = 0
    private var sentMessages: [String] = []
    private var attemptedSends = 0
    private var closed = false
    private var pending: [UUID: PendingReceive] = [:]

    init(_ script: Script, afterSend: (@Sendable (Int) async -> Void)? = nil) {
        self.script = script
        self.afterSend = afterSend
    }

    var sent: [String] { lock.withLock { sentMessages } }
    var sendCalls: Int { lock.withLock { attemptedSends } }
    var isClosed: Bool { lock.withLock { closed } }

    func send(_ text: String) async throws {
        let call = try lock.withLock {
            attemptedSends += 1
            if closed { throw Failure.closed }
            if case .failOnSend = script { throw Failure.send }
            sentMessages.append(text)
            return attemptedSends
        }
        await afterSend?(call)
    }

    func receive() async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            let ready: Result<String, Error>? = lock.withLock {
                if closed { return .failure(Failure.closed) }
                guard case let .deliver(messages, end) = script else {
                    return .failure(Failure.receive)
                }
                if nextMessage < messages.count {
                    let message = messages[nextMessage]
                    nextMessage += 1
                    return .success(message)
                }

                let id = UUID()
                switch end {
                case .fail:
                    return .failure(Failure.receive)
                case .hangUntilClosed:
                    pending[id] = PendingReceive(continuation: continuation, timer: nil)
                case .failAfter(let seconds):
                    let timer = Task { [weak self] in
                        do {
                            try await Task.sleep(for: .seconds(seconds))
                        } catch {
                            return
                        }
                        self?.failReceive(id)
                    }
                    pending[id] = PendingReceive(continuation: continuation, timer: timer)
                }
                return nil
            }
            if let ready { continuation.resume(with: ready) }
        }
    }

    func close() {
        let waiting = lock.withLock {
            closed = true
            let waiting = pending
            pending.removeAll()
            return waiting
        }
        for receive in waiting.values {
            receive.timer?.cancel()
            receive.continuation.resume(throwing: Failure.closed)
        }
    }

    private func failReceive(_ id: UUID) {
        let receive = lock.withLock { pending.removeValue(forKey: id) }
        receive?.continuation.resume(throwing: Failure.receive)
    }
}

final class FakeConnector: @unchecked Sendable {
    private let lock = NSLock()
    private let scripts: [FakeConnection.Script]
    private let afterFirstConnectionSend: (@Sendable (Int) async -> Void)?
    private var connections: [FakeConnection] = []
    private var creationTimes: [ContinuousClock.Instant] = []
    private var peakOpen = 0

    init(_ scripts: [FakeConnection.Script], afterFirstConnectionSend: (@Sendable (Int) async -> Void)? = nil) {
        precondition(!scripts.isEmpty, "가짜 연결 스크립트가 필요합니다")
        self.scripts = scripts
        self.afterFirstConnectionSend = afterFirstConnectionSend
    }

    var created: [FakeConnection] { lock.withLock { connections } }
    var createdAt: [ContinuousClock.Instant] { lock.withLock { creationTimes } }
    var maxConcurrentOpen: Int { lock.withLock { peakOpen } }
    var connector: KISWebSocketConnector { { self.make() } }

    func make() -> KISWebSocketConnection {
        lock.withLock {
            let script = scripts[min(connections.count, scripts.count - 1)]
            let connection = FakeConnection(script, afterSend: connections.isEmpty ? afterFirstConnectionSend : nil)
            connections.append(connection)
            creationTimes.append(.now)
            peakOpen = max(peakOpen, connections.filter { !$0.isClosed }.count)
            return connection
        }
    }
}

final class FakeApproval: @unchecked Sendable {
    private struct Rejected: Error {}

    private let lock = NSLock()
    private let fail: Bool
    private let delays: [Int: Duration]
    private var callTimes: [ContinuousClock.Instant] = []

    init(fail: Bool = false, delays: [Int: Duration] = [:]) {
        self.fail = fail
        self.delays = delays
    }

    var calls: Int { lock.withLock { callTimes.count } }
    var calledAt: [ContinuousClock.Instant] { lock.withLock { callTimes } }

    var provider: KISWebSocketClient.ApprovalKeyProvider {
        { try await self.issueKey() }
    }

    private func issueKey() async throws -> String {
        let call = lock.withLock {
            callTimes.append(.now)
            return callTimes.count
        }
        if let delay = delays[call] { try await Task.sleep(for: delay) }
        if fail { throw Rejected() }
        return "KEY-\(call)"
    }
}

func assertAlternation(
    approvals: [ContinuousClock.Instant], creations: [ContinuousClock.Instant],
    file: StaticString = #filePath, line: UInt = #line
) {
    XCTAssertEqual(approvals.count, creations.count, "발급과 연결 생성 횟수가 같아야 합니다", file: file, line: line)
    for (index, times) in zip(approvals, creations).enumerated() {
        XCTAssertLessThanOrEqual(times.0, times.1, "\(index + 1)번째 발급은 같은 시도의 연결 생성 이하여야 합니다", file: file, line: line)
        if index + 1 < approvals.count {
            XCTAssertLessThan(times.1, approvals[index + 1], "\(index + 1)번째 연결은 다음 발급보다 먼저 생성되어야 합니다", file: file, line: line)
        }
    }
}

final class StreamRecorder<Value: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var receptions: [(value: Value, receivedAt: ContinuousClock.Instant)] = []
    private var consumer: Task<Void, Never>?

    init(_ stream: AsyncStream<Value>) {
        consumer = Task { [weak self] in
            for await value in stream {
                let receivedAt = ContinuousClock.now
                guard let self else { return }
                self.lock.withLock { self.receptions.append((value, receivedAt)) }
            }
        }
    }

    deinit { consumer?.cancel() }

    var recorded: [Value] { lock.withLock { receptions.map(\.value) } }
    var recordedWithTimes: [(value: Value, receivedAt: ContinuousClock.Instant)] { lock.withLock { receptions } }

    func waitFor(_ predicate: ([Value]) -> Bool, timeout: Duration = .seconds(3)) async -> Bool {
        await waitForCondition(timeout: timeout) { predicate(recorded) }
    }
}

typealias EventRecorder = StreamRecorder<KISWebSocketClient.Event>

enum WebSocketEventKind: Equatable {
    case connected, disconnected, gaveUp, quote

    init(_ event: KISWebSocketClient.Event) {
        switch event {
        case .connected: self = .connected
        case .disconnected: self = .disconnected
        case .gaveUp: self = .gaveUp
        case .quote: self = .quote
        }
    }
}

extension StreamRecorder where Value == KISWebSocketClient.Event {
    func count(of kind: WebSocketEventKind) -> Int {
        recorded.filter { WebSocketEventKind($0) == kind }.count
    }
}

func waitForCondition(
    timeout: Duration = .seconds(3),
    interval: Duration = .milliseconds(5),
    _ predicate: () -> Bool
) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now + timeout
    while !predicate() {
        guard clock.now < deadline else { return false }
        do {
            try await clock.sleep(until: min(clock.now + interval, deadline))
        } catch {
            return false
        }
    }
    return true
}

enum WebSocketFixture {
    static let policy = KISReconnectPolicy(
        baseDelay: 0.02, maxDelay: 0.08, jitter: 0,
        maxConsecutiveFailures: 4, stableConnection: 0.15
    )

    static let subscriptionSuccess = #"{"header":{"tr_id":"H0STCNT0","tr_key":"005930","encrypt":"N"},"body":{"rt_cd":"0","msg_cd":"OPSP0000","msg1":"SUBSCRIBE SUCCESS"}}"#
    static let subscriptionFailure = #"{"header":{"tr_id":"H0STCNT0","tr_key":"005930","encrypt":"N"},"body":{"rt_cd":"1","msg_cd":"OPSP0000","msg1":"구독 실패"}}"#
    static let ping = #"{"header":{"tr_id":"PINGPONG","datetime":"20261207130000"}}"#
    static let samsungPrice = 356_000
    static let twoExecutions = "0|H0STCNT0|002|" + (
        execution(code: "005930", price: samsungPrice, sign: "5", change: "-4500", rate: "-1.25") +
        execution(code: "000660", price: 220_000, sign: "2", change: "+2000", rate: "+0.92")
    ).joined(separator: "^")

    // KISQuoteParser의 체결 레코드 계약과 QuoteParsingTests의 필드 배치를 사용한다.
    private static func execution(code: String, price: Int, sign: String, change: String, rate: String) -> [String] {
        var fields = Array(repeating: "0", count: 46)
        fields[0] = code
        fields[2] = String(price)
        fields[3] = sign
        fields[4] = change
        fields[5] = rate
        return fields
    }
}
