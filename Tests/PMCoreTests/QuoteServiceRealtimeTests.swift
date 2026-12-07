import Foundation
import XCTest
@testable import PMCore

final class QuoteServiceRealtimeTests: XCTestCase {
    private struct UnexpectedTokenRequest: Error {}
    private struct TokenRequestFailed: Error {}

    private final class CallCounter: @unchecked Sendable {
        private let lock = NSLock()
        private var calls = 0

        var count: Int { lock.withLock { calls } }

        @discardableResult
        func next() -> Int {
            lock.withLock {
                calls += 1
                return calls
            }
        }
    }

    private let intraday = Date(timeIntervalSince1970: 1_796_691_600) // 2026-12-08 10:00 KST
    private let afterHours = Date(timeIntervalSince1970: 1_796_727_600) // 2026-12-08 20:00 KST

    func testAC09_stopThenBeginRealtime_deliversConnectedAgain() async {
        let connector = FakeConnector([.deliver([WebSocketFixture.subscriptionSuccess], end: .hangUntilClosed)])
        let ws = KISWebSocketClient(connector: connector.connector, policy: WebSocketFixture.policy,
                                    random: { 0.5 }, approvalKeyProvider: FakeApproval().provider)
        let service = makeService(ws)
        let updates = StreamRecorder(await service.updates)

        await service.beginRealtime(["005930"])
        let firstConnected = await updates.waitFor { self.connectedCount($0) >= 1 }
        XCTAssertTrue(firstConnected, "첫 실시간 시작에서 연결 이벤트가 필요합니다")
        XCTAssertEqual(connectedCount(updates.recorded), 1)

        await service.stop()
        XCTAssertTrue(connector.created.first?.isClosed == true, "중지 시 첫 실시간 연결이 닫혀야 합니다")
        await service.beginRealtime(["005930"])
        let connectedAgain = await updates.waitFor { self.connectedCount($0) >= 2 }
        XCTAssertTrue(connectedAgain, "중지 뒤 다시 시작해도 연결 이벤트가 도착해야 합니다")
        XCTAssertEqual(connectedCount(updates.recorded), 2)
    }

    func testAC09_gaveUp_becomesRealtimeGaveUpError() async {
        let connector = FakeConnector([.failOnSend])
        let approval = FakeApproval(fail: true)
        var policy = WebSocketFixture.policy
        policy.maxConsecutiveFailures = 2
        let ws = KISWebSocketClient(connector: connector.connector, policy: policy,
                                    random: { 0.5 }, approvalKeyProvider: approval.provider)
        let service = makeService(ws)
        let updates = StreamRecorder(await service.updates)

        await service.beginRealtime(["005930"])
        let gotError = await updates.waitFor { updates in
            updates.contains { update in
                switch update {
                case .error(.realtimeGaveUp): return true
                default: return false
                }
            }
        }

        XCTAssertTrue(gotError, "재연결 정지가 서비스 오류로 전달되어야 합니다")
        XCTAssertEqual(approval.calls, 2)
        XCTAssertEqual(connector.created.count, 0)
    }

    func testAC09b_stopDuringIntradayInitialLoad_doesNotOpenConnection() async throws {
        let connector = FakeConnector([.deliver([WebSocketFixture.subscriptionSuccess], end: .hangUntilClosed)])
        let ws = KISWebSocketClient(connector: connector.connector, policy: WebSocketFixture.policy,
                                    random: { 0.5 }, approvalKeyProvider: FakeApproval().provider)
        let fetches = CallCounter()
        let tokenManager = TokenManager {
            fetches.next()
            try await Task.sleep(for: .milliseconds(300))
            throw TokenRequestFailed()
        }
        let service = makeService(ws, tokenManager: tokenManager, now: { [intraday] in intraday })
        let updates = StreamRecorder(await service.updates)

        let start = Task {
            await service.start(codes: ["005930"])
            return ContinuousClock.now
        }
        let loading = await waitForCondition { fetches.count == 1 }
        XCTAssertTrue(loading, "장중 시작의 토큰 요청이 필요합니다")
        try await Task.sleep(for: .milliseconds(50))
        await service.stop()
        let stoppedAt = ContinuousClock.now
        let startFinishedAt = await start.value
        XCTAssertGreaterThan(startFinishedAt, stoppedAt, "초기 로드를 기다리는 중에 중지를 마쳐야 합니다")
        try await Task.sleep(for: .milliseconds(200))

        let active = await ws.isLoopActive
        XCTAssertEqual(marketStatuses(updates.recorded), [.open])
        XCTAssertEqual(authFailureCount(updates.recorded), 1)
        XCTAssertEqual(connector.created.count, 0)
        XCTAssertEqual(connectedCount(updates.recorded), 0)
        XCTAssertFalse(active)
    }

    func testAC09c_staleAfterHoursStart_doesNotCloseNewIntradayConnection() async throws {
        let connector = FakeConnector([.deliver([WebSocketFixture.subscriptionSuccess], end: .hangUntilClosed)])
        let ws = KISWebSocketClient(connector: connector.connector, policy: WebSocketFixture.policy,
                                    random: { 0.5 }, approvalKeyProvider: FakeApproval().provider)
        let fetches = CallCounter()
        let clockReads = CallCounter()
        let tokenManager = TokenManager {
            if fetches.next() == 1 { try await Task.sleep(for: .milliseconds(400)) }
            throw TokenRequestFailed()
        }
        let service = makeService(ws, tokenManager: tokenManager) { [afterHours, intraday] in
            clockReads.next() == 1 ? afterHours : intraday
        }
        let updates = StreamRecorder(await service.updates)

        let oldStart = Task {
            await service.start(codes: ["005930"])
            return ContinuousClock.now
        }
        let loading = await waitForCondition { fetches.count == 1 }
        XCTAssertTrue(loading, "장 외 시작의 토큰 요청이 먼저 시작되어야 합니다")
        try await Task.sleep(for: .milliseconds(50))
        await service.start(codes: ["005930"])
        let connected = await updates.waitFor { self.connectedCount($0) >= 1 }
        let newConnectionObservedAt = ContinuousClock.now
        XCTAssertTrue(connected, "새 장중 시작에서 연결 이벤트가 필요합니다")
        let connection = try XCTUnwrap(connector.created.first, "새 장중 시작이 연결을 열어야 합니다")
        let oldStartFinishedAt = await oldStart.value
        XCTAssertGreaterThan(oldStartFinishedAt, newConnectionObservedAt, "옛 호출이 반환하기 전에 새 연결이 열려야 합니다")
        try await Task.sleep(for: .milliseconds(200))

        let active = await ws.isLoopActive
        XCTAssertEqual(marketStatuses(updates.recorded), [.closed, .open])
        XCTAssertEqual(authFailureCount(updates.recorded), 2)
        XCTAssertEqual(fetches.count, 2)
        XCTAssertEqual(connector.created.count, 1)
        XCTAssertFalse(connection.isClosed)
        XCTAssertTrue(active)
    }

    private func makeService(
        _ ws: KISWebSocketClient,
        tokenManager: TokenManager = TokenManager {
            XCTFail("실시간 전용 경로에서 접근 토큰을 요청했습니다")
            throw UnexpectedTokenRequest()
        },
        now: @escaping @Sendable () -> Date = { Date() }
    ) -> QuoteService {
        let service = QuoteService(rest: KISRESTClient(), tokenManager: tokenManager,
                                   ws: ws, appKey: "", appSecret: "", now: now)
        addTeardownBlock { await service.stop() }
        return service
    }

    private func marketStatuses(_ updates: [QuoteUpdate]) -> [MarketStatus] {
        updates.compactMap { update in
            guard case let .marketStatus(status) = update else { return nil }
            return status
        }
    }

    private func authFailureCount(_ updates: [QuoteUpdate]) -> Int {
        updates.filter { update in
            if case .error(.authFailed) = update { return true }
            return false
        }.count
    }

    private func connectedCount(_ updates: [QuoteUpdate]) -> Int {
        updates.filter { update in
            switch update {
            case .connection(true): return true
            default: return false
            }
        }.count
    }
}
