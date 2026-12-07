import XCTest
@testable import PMCore

final class QuoteServiceRealtimeTests: XCTestCase {
    private struct UnexpectedTokenRequest: Error {}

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

    private func makeService(_ ws: KISWebSocketClient) -> QuoteService {
        let service = QuoteService(rest: KISRESTClient(), tokenManager: TokenManager {
            XCTFail("실시간 전용 경로에서 접근 토큰을 요청했습니다")
            throw UnexpectedTokenRequest()
        }, ws: ws, appKey: "", appSecret: "")
        addTeardownBlock { await service.stop() }
        return service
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
