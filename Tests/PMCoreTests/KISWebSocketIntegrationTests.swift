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
        let client = KISWebSocketClient(connector: { tracker.make() }, policy: policy,
                                        random: { 0.5 }, approvalKeyProvider: { "KEY" })
        addTeardownBlock {
            await client.disconnect()
            session.invalidateAndCancel()
        }
        let events = EventRecorder(await client.events)

        await client.connect(codes: ["005930"])
        let stopped = await events.waitFor({ $0.contains { WebSocketEventKind($0) == .gaveUp } }, timeout: .seconds(10))
        XCTAssertTrue(stopped, "닫힌 로컬 포트에서 세 번 실패하면 재시도가 끝나야 합니다")

        try await Task.sleep(for: .milliseconds(200))

        let attempts = await client.attemptCount
        let active = await client.isLoopActive
        XCTAssertEqual(attempts, 3)
        XCTAssertEqual(tracker.created.count, 3)
        XCTAssertLessThanOrEqual(tracker.maxConcurrentOpen, 1)
        XCTAssertTrue(tracker.created.allSatisfy(\.isClosed))
        XCTAssertFalse(active)
        XCTAssertEqual(events.count(of: .gaveUp), 1)
        XCTAssertEqual(events.count(of: .connected), 0)
    }

    private final class ConnectionTracker: @unchecked Sendable {
        private let lock = NSLock()
        private let session: URLSession
        private let url: URL
        private var connections: [TrackedConnection] = []
        private var peakOpen = 0

        init(session: URLSession, url: URL) {
            self.session = session
            self.url = url
        }

        var created: [TrackedConnection] { lock.withLock { connections } }
        var maxConcurrentOpen: Int { lock.withLock { peakOpen } }

        func make() -> KISWebSocketConnection {
            lock.withLock {
                let connection = TrackedConnection(URLSessionKISWebSocketConnection(session: session, url: url))
                connections.append(connection)
                peakOpen = max(peakOpen, connections.filter { !$0.isClosed }.count)
                return connection
            }
        }
    }

    private final class TrackedConnection: KISWebSocketConnection, @unchecked Sendable {
        private let underlying: URLSessionKISWebSocketConnection
        private let lock = NSLock()
        private var closed = false

        init(_ underlying: URLSessionKISWebSocketConnection) {
            self.underlying = underlying
        }

        var isClosed: Bool { lock.withLock { closed } }

        func send(_ text: String) async throws {
            try await underlying.send(text)
        }

        func receive() async throws -> String {
            try await underlying.receive()
        }

        func close() {
            lock.withLock {
                underlying.close()
                closed = true
            }
        }
    }
}
