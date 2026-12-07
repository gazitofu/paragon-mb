import Foundation
import XCTest
@testable import PMCore

final class KISWebSocketIntegrationTests: XCTestCase {
    func testAC08_closedLoopbackPort_stopsAtThreeRealConnections() async throws {
        let session = URLSession(configuration: .ephemeral)
        let url = try XCTUnwrap(URL(string: "ws://127.0.0.1:1"))
        let tracker = ConnectionTracker(session: session, url: url)
        let policy = KISReconnectPolicy(baseDelay: 0.02, maxDelay: 0.05, jitter: 0,
                                        maxConsecutiveFailures: 3, stableConnection: 0.15)
        let approval = FakeApproval()
        let client = KISWebSocketClient(connector: { tracker.make() }, policy: policy,
                                        random: { 0.5 }, approvalKeyProvider: approval.provider)
        addTeardownBlock {
            await client.disconnect()
            session.invalidateAndCancel()
        }
        let events = EventRecorder(await client.events)

        await client.connect(codes: ["005930"])
        let stopped = await events.waitFor({ $0.contains { WebSocketEventKind($0) == .gaveUp } }, timeout: .seconds(10))
        XCTAssertTrue(stopped, "닫힌 로컬 포트에서 세 번 실패하면 재시도가 끝나야 합니다")
        let attemptsAtGaveUp = await client.attemptCount

        // 정책 대기 합 60밀리초의 세 배보다 긴 구간을 관측한다.
        try await Task.sleep(for: .milliseconds(200))

        let attempts = await client.attemptCount
        let active = await client.isLoopActive
        XCTAssertEqual(attempts, 3)
        XCTAssertEqual(attempts, attemptsAtGaveUp, "재연결 정지 뒤에는 시도가 추가되면 안 됩니다")
        XCTAssertEqual(tracker.created.count, 3)
        assertAlternation(approvals: approval.calledAt, creations: tracker.createdAt)
        XCTAssertLessThanOrEqual(tracker.maxConcurrentOpen, 1)
        XCTAssertTrue(tracker.created.allSatisfy(\.isClosed))
        XCTAssertFalse(active)
        XCTAssertEqual(events.count(of: .gaveUp), 1)
        XCTAssertEqual(events.count(of: .connected), 0)

        let lastClose = try XCTUnwrap(tracker.created.dropFirst(2).first?.closedAt, "세 번째 연결의 닫힘 시각이 필요합니다")
        let gaveUp = try XCTUnwrap(
            events.recordedWithTimes.first { WebSocketEventKind($0.value) == .gaveUp }?.receivedAt,
            "재연결 정지 이벤트의 수신 시각이 필요합니다"
        )
        XCTAssertGreaterThanOrEqual(gaveUp, lastClose, "세 번째 연결을 닫은 뒤에 재연결 정지를 수신해야 합니다")
    }

    private final class ConnectionTracker: @unchecked Sendable {
        private let lock = NSLock()
        private let session: URLSession
        private let url: URL
        private var connections: [TrackedConnection] = []
        private var creationTimes: [ContinuousClock.Instant] = []
        private var peakOpen = 0

        init(session: URLSession, url: URL) {
            self.session = session
            self.url = url
        }

        var created: [TrackedConnection] { lock.withLock { connections } }
        var createdAt: [ContinuousClock.Instant] { lock.withLock { creationTimes } }
        var maxConcurrentOpen: Int { lock.withLock { peakOpen } }

        func make() -> KISWebSocketConnection {
            lock.withLock {
                let connection = TrackedConnection(URLSessionKISWebSocketConnection(session: session, url: url))
                connections.append(connection)
                creationTimes.append(.now)
                peakOpen = max(peakOpen, connections.filter { !$0.isClosed }.count)
                return connection
            }
        }
    }

    private final class TrackedConnection: KISWebSocketConnection, @unchecked Sendable {
        private let underlying: URLSessionKISWebSocketConnection
        private let lock = NSLock()
        private var closeTime: ContinuousClock.Instant?

        init(_ underlying: URLSessionKISWebSocketConnection) {
            self.underlying = underlying
        }

        var isClosed: Bool { closedAt != nil }
        var closedAt: ContinuousClock.Instant? { lock.withLock { closeTime } }

        func send(_ text: String) async throws {
            try await underlying.send(text)
        }

        func receive() async throws -> String {
            try await underlying.receive()
        }

        func close() {
            lock.withLock {
                underlying.close()
                if closeTime == nil { closeTime = .now }
            }
        }
    }
}
