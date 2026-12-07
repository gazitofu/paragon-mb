import Foundation
import XCTest
@testable import PMCore

final class KISWebSocketClientTests: XCTestCase {
    private struct Envelope: Decodable {
        struct Header: Decodable {
            let approval_key: String
            let tr_type: String
        }

        struct Body: Decodable {
            struct Input: Decodable {
                let tr_id: String
                let tr_key: String
            }

            let input: Input
        }

        let header: Header
        let body: Body
    }

    private let codes: Set<String> = ["005930"]

    func testAC01_approvalAlwaysFails_stopsAtCap() async throws {
        let connector = FakeConnector([.failOnSend])
        let approval = FakeApproval(fail: true)
        let client = makeClient(connector, approval: approval)
        let events = EventRecorder(await client.events)

        await client.connect(codes: codes)

        try await assertStoppedAtCap(client, events: events)
        XCTAssertEqual(approval.calls, 4)
        XCTAssertEqual(connector.created.count, 0)
    }

    func testAC01_AC02_sendAlwaysFails_stopsAtCapAndClosesEachConnection() async throws {
        let connector = FakeConnector([.failOnSend])
        let approval = FakeApproval()
        let client = makeClient(connector, approval: approval)
        let events = EventRecorder(await client.events)

        await client.connect(codes: codes)

        try await assertStoppedAtCap(client, events: events)
        XCTAssertEqual(approval.calls, 4)
        XCTAssertEqual(connector.created.count, 4)
        XCTAssertLessThanOrEqual(connector.maxConcurrentOpen, 1)
        XCTAssertTrue(connector.created.allSatisfy(\.isClosed), "송신에 실패한 연결이 모두 닫혀야 합니다")
    }

    func testAC02_receiveAlwaysFails_createsOneConnectionPerAttempt() async {
        let connector = FakeConnector([.failOnReceive])
        let client = makeClient(connector)
        let events = EventRecorder(await client.events)

        await client.connect(codes: codes)

        let stopped = await waitForGaveUp(events)
        XCTAssertTrue(stopped, "수신 실패가 상한에 도달해야 합니다")
        let attempts = await client.attemptCount
        XCTAssertEqual(attempts, 4)
        XCTAssertEqual(connector.created.count, attempts)
        XCTAssertLessThanOrEqual(connector.maxConcurrentOpen, 1)
    }

    func testAC03_sendFailures_respectBackoffBetweenConnections() async {
        let connector = FakeConnector([.failOnSend])
        let client = makeClient(connector)
        let events = EventRecorder(await client.events)

        await client.connect(codes: codes)

        let stopped = await waitForGaveUp(events)
        XCTAssertTrue(stopped, "시도 간격을 잴 네 연결이 생성되어야 합니다")
        assertBackoff(connector.createdAt)
    }

    func testAC04_fiftyReplacements_keepLastLoopBoundedAndRespectBackoff() async {
        let connector = FakeConnector([.failOnSend])
        let client = makeClient(connector)
        let events = EventRecorder(await client.events)
        let beforeBurst = connector.created.count
        let attemptsBeforeBurst = await client.attemptCount

        for _ in 0..<49 {
            await client.disconnect()
            await client.connect(codes: codes)
        }
        await client.disconnect()
        let beforeLastConnect = connector.created.count
        let attemptsBeforeLastConnect = await client.attemptCount
        await client.connect(codes: codes)

        let stopped = await waitForGaveUp(events)
        XCTAssertTrue(stopped, "마지막 루프가 재시도를 멈춰야 합니다")
        XCTAssertLessThanOrEqual(connector.maxConcurrentOpen, 1)
        XCTAssertLessThanOrEqual(beforeLastConnect - beforeBurst, 50)
        XCTAssertLessThanOrEqual(attemptsBeforeLastConnect - attemptsBeforeBurst, 50)
        let lastLoopCreations = Array(connector.createdAt.dropFirst(beforeLastConnect))
        let totalAttempts = await client.attemptCount
        XCTAssertLessThanOrEqual(lastLoopCreations.count, 4)
        XCTAssertLessThanOrEqual(totalAttempts - attemptsBeforeLastConnect, 4)
        assertBackoff(lastLoopCreations)
    }

    func testAC04_replacementDuringBackoff_doesNotLetOldLoopRetry() async throws {
        let connector = FakeConnector([.failOnSend])
        let client = makeClient(connector)
        let clock = ContinuousClock()

        for iteration in 1...20 {
            let beforeOriginal = connector.created.count
            await client.connect(codes: codes)
            let failed = await waitForCondition(interval: .milliseconds(1)) {
                let connections = connector.created
                return connections.count > beforeOriginal && connections[beforeOriginal].isClosed
            }
            guard failed else {
                XCTFail("\(iteration)회차 교체 전 첫 송신 실패를 기다리다 시간 초과")
                return
            }
            let oldFirst = connector.createdAt[beforeOriginal]
            try await clock.sleep(until: oldFirst + .milliseconds(10))
            await client.disconnect()
            let beforeReplacement = connector.created.count
            XCTAssertEqual(beforeReplacement - beforeOriginal, 1, "\(iteration)회차 대기 중 기존 루프 교체")

            let replacementStart = clock.now
            await client.connect(codes: codes)
            let windowEnd = replacementStart + .milliseconds(15)
            try await clock.sleep(until: windowEnd)
            let inWindow = connector.createdAt.dropFirst(beforeReplacement).filter { $0 < windowEnd }
            XCTAssertLessThanOrEqual(inWindow.count, 1, "\(iteration)회차 교체 후 처음 15밀리초")

            let hasRetry = await waitForCondition(interval: .milliseconds(1)) {
                connector.createdAt.count >= beforeReplacement + 2
            }
            guard hasRetry else {
                XCTFail("\(iteration)회차 새 루프의 두 번째 시도를 기다리다 시간 초과")
                return
            }
            let times = connector.createdAt
            XCTAssertGreaterThanOrEqual(times[beforeReplacement + 1] - times[beforeReplacement],
                                        .milliseconds(10), "\(iteration)회차 새 루프의 첫 재시도 간격")
            await client.disconnect()
        }
        XCTAssertLessThanOrEqual(connector.maxConcurrentOpen, 1)
    }

    func testAC05_disconnectAfterSubscription_staysQuiet() async throws {
        let connector = FakeConnector([.deliver([WebSocketFixture.subscriptionSuccess], end: .hangUntilClosed)])
        let client = makeClient(connector)
        let events = EventRecorder(await client.events)

        await client.connect(codes: codes)
        let connected = await events.waitFor { $0.contains { WebSocketEventKind($0) == .connected } }
        XCTAssertTrue(connected, "구독 성공 후 연결을 해제해야 합니다")
        let beforeDisconnect = connector.created.count
        let disconnectEvents = events.count(of: .disconnected)

        await client.disconnect()
        try await Task.sleep(for: .milliseconds(300))

        XCTAssertEqual(connector.created.count, beforeDisconnect)
        XCTAssertEqual(events.count(of: .gaveUp), 0)
        XCTAssertEqual(events.count(of: .disconnected) - disconnectEvents, 0)
        XCTAssertTrue(connector.created.allSatisfy(\.isClosed))
    }

    func testAC06_success_deliversTwoQuotesAndEchoesPingPong() async throws {
        let connector = FakeConnector([liveScript()])
        let client = makeClient(connector)
        let events = EventRecorder(await client.events)

        await client.connect(codes: codes)
        let delivered = await events.waitFor { $0.filter { WebSocketEventKind($0) == .quote }.count >= 2 }

        XCTAssertTrue(delivered, "체결 한 프레임에서 시세 두 건이 나와야 합니다")
        XCTAssertEqual(events.count(of: .connected), 1)
        XCTAssertEqual(events.count(of: .quote), 2)
        let quotes = events.recorded.compactMap { event -> (code: String, quote: Quote)? in
            guard case let .quote(code, quote) = event else { return nil }
            return (code, quote)
        }
        XCTAssertEqual(quotes.map(\.code), ["005930", "000660"])
        XCTAssertEqual(quotes.first { $0.code == "005930" }?.quote.price, WebSocketFixture.samsungPrice)

        let connection = try XCTUnwrap(connector.created.first, "초기 구독을 송신한 연결이 필요합니다")
        let sent = connection.sent
        let first = try XCTUnwrap(sent.first, "초기 구독 메시지가 필요합니다")
        let envelope = try JSONDecoder().decode(Envelope.self, from: Data(first.utf8))
        XCTAssertEqual(envelope.header.approval_key, "KEY-1")
        XCTAssertEqual(envelope.header.tr_type, "1")
        XCTAssertEqual(envelope.body.input.tr_id, "H0STCNT0")
        XCTAssertEqual(envelope.body.input.tr_key, "005930")
        XCTAssertTrue(sent.contains(WebSocketFixture.ping), "수신한 확인 메시지와 동일한 원문을 보내야 합니다")
    }

    func testAC06_setSubscriptions_sendsOnlyChangesWhileConnected() async throws {
        let connector = FakeConnector([liveScript()])
        let approval = FakeApproval()
        let client = makeClient(connector, approval: approval)
        let events = EventRecorder(await client.events)

        await client.setSubscriptions(["000660"])
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(connector.created.count, 0)
        XCTAssertEqual(connector.created.flatMap(\.sent).count, 0)
        XCTAssertEqual(approval.calls, 0)

        await client.connect(codes: codes)
        let ready = await events.waitFor { $0.filter { WebSocketEventKind($0) == .quote }.count >= 2 }
        XCTAssertTrue(ready, "초기 구독과 확인 메시지 응답이 끝나야 합니다")
        let connection = try XCTUnwrap(connector.created.first, "구독을 바꿀 연결이 필요합니다")
        let initiallySent = connection.sent.count

        await client.setSubscriptions(["005930", "000660"])
        let added = await waitForCondition {
            self.hasSubscription(in: connection.sent.dropFirst(initiallySent), type: "1", code: "000660")
        }
        XCTAssertTrue(added, "추가한 종목의 구독 메시지가 필요합니다")
        XCTAssertEqual(connection.sent.count - initiallySent, 1)
        let beforeRemoval = connection.sent.count

        await client.setSubscriptions(["000660"])
        let removed = await waitForCondition {
            self.hasSubscription(in: connection.sent.dropFirst(beforeRemoval), type: "2", code: "005930")
        }
        XCTAssertTrue(removed, "제거한 종목의 해지 메시지가 필요합니다")
        XCTAssertEqual(connection.sent.count - beforeRemoval, 1)
        XCTAssertEqual(approval.calls, 3)

        await client.disconnect()
        let beforeOfflineChange = connector.created.count
        let sentBeforeOfflineChange = connector.created.flatMap(\.sent).count
        await client.setSubscriptions(codes)
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(connector.created.count - beforeOfflineChange, 0)
        XCTAssertEqual(connector.created.flatMap(\.sent).count - sentBeforeOfflineChange, 0)
        XCTAssertEqual(approval.calls, 3)
    }

    func testAC06_rejectedSubscription_doesNotEmitConnected() async {
        let connector = FakeConnector([.deliver([WebSocketFixture.subscriptionFailure], end: .fail)])
        let client = makeClient(connector)
        let events = EventRecorder(await client.events)

        await client.connect(codes: codes)

        let stopped = await waitForGaveUp(events)
        XCTAssertTrue(stopped, "구독 실패가 상한에 도달해야 합니다")
        let attempts = await client.attemptCount
        XCTAssertEqual(attempts, 4)
        XCTAssertEqual(events.count(of: .gaveUp), 1)
        XCTAssertEqual(events.count(of: .connected), 0)
    }

    func testAC07_stableConnections_resetFailureCount() async throws {
        let stable = FakeConnection.Script.deliver([WebSocketFixture.subscriptionSuccess], end: .failAfter(0.2))
        let failure = FakeConnection.Script.failOnSend
        let last = FakeConnection.Script.deliver([WebSocketFixture.subscriptionSuccess], end: .hangUntilClosed)
        let connector = FakeConnector([stable, failure, failure, stable, failure, failure, stable, failure, failure, last])
        let client = makeClient(connector)
        let events = EventRecorder(await client.events)

        await client.connect(codes: codes)
        let reachedLast = await events.waitFor({ updates in
            connector.created.count >= 10 && updates.filter { WebSocketEventKind($0) == .connected }.count >= 4
        }, timeout: .seconds(5))

        XCTAssertTrue(reachedLast, "열 번째 연결의 구독 성공이 필요합니다")
        let attempts = await client.attemptCount
        XCTAssertGreaterThanOrEqual(attempts, 10)
        XCTAssertEqual(events.count(of: .gaveUp), 0)
        let connection = try XCTUnwrap(connector.created.last, "마지막 연결이 생성되어야 합니다")
        XCTAssertFalse(connection.isClosed)
    }

    func testAC07_immediateDropsAfterSubscription_stopAtCap() async {
        let connector = FakeConnector([.deliver([WebSocketFixture.subscriptionSuccess], end: .fail)])
        let client = makeClient(connector)
        let events = EventRecorder(await client.events)

        await client.connect(codes: codes)

        let stopped = await waitForGaveUp(events)
        XCTAssertTrue(stopped, "구독 직후 끊기는 연결도 연속 실패로 세어야 합니다")
        let attempts = await client.attemptCount
        XCTAssertEqual(attempts, 4)
        XCTAssertEqual(events.count(of: .gaveUp), 1)
        XCTAssertEqual(events.count(of: .connected), 4)
    }

    func testAC01_AC07_disconnected_deduplicatesFailuresAndAlternatesAfterSuccess() async {
        let rejected = makeClient(FakeConnector([.failOnSend]), approval: FakeApproval(fail: true))
        let rejectionEvents = EventRecorder(await rejected.events)
        await rejected.connect(codes: codes)
        let rejectedStopped = await waitForGaveUp(rejectionEvents)
        XCTAssertTrue(rejectedStopped, "접속 승인 실패가 상한에 도달해야 합니다")
        XCTAssertEqual(rejectionEvents.recorded.map(WebSocketEventKind.init), [.disconnected, .gaveUp])

        let flapping = makeClient(FakeConnector([.deliver([WebSocketFixture.subscriptionSuccess], end: .fail)]))
        let flappingEvents = EventRecorder(await flapping.events)
        await flapping.connect(codes: codes)
        let flappingStopped = await waitForGaveUp(flappingEvents)
        XCTAssertTrue(flappingStopped, "연결과 끊김 반복이 상한에 도달해야 합니다")
        let expected = Array(repeating: [WebSocketEventKind.connected, .disconnected], count: 4).flatMap { $0 }
        XCTAssertEqual(flappingEvents.recorded.map(WebSocketEventKind.init), expected + [.gaveUp])
    }

    private func makeClient(_ connector: FakeConnector, approval: FakeApproval = FakeApproval()) -> KISWebSocketClient {
        let client = KISWebSocketClient(connector: connector.connector, policy: WebSocketFixture.policy,
                                        random: { 0.5 }, approvalKeyProvider: approval.provider)
        addTeardownBlock { await client.disconnect() }
        return client
    }

    private func liveScript() -> FakeConnection.Script {
        .deliver([WebSocketFixture.subscriptionSuccess, WebSocketFixture.ping, WebSocketFixture.twoExecutions],
                 end: .hangUntilClosed)
    }

    private func waitForGaveUp(_ events: EventRecorder) async -> Bool {
        await events.waitFor { $0.contains { WebSocketEventKind($0) == .gaveUp } }
    }

    private func assertStoppedAtCap(
        _ client: KISWebSocketClient, events: EventRecorder, file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        let stopped = await waitForGaveUp(events)
        XCTAssertTrue(stopped, "연속 실패가 상한에 도달해야 합니다", file: file, line: line)
        let attempts = await client.attemptCount
        let active = await client.isLoopActive
        XCTAssertEqual(attempts, 4, file: file, line: line)
        XCTAssertEqual(events.count(of: .gaveUp), 1, file: file, line: line)
        XCTAssertFalse(active, file: file, line: line)

        try await Task.sleep(for: .milliseconds(500))

        let laterAttempts = await client.attemptCount
        XCTAssertEqual(laterAttempts, attempts, file: file, line: line)
        XCTAssertEqual(events.count(of: .gaveUp), 1, file: file, line: line)
    }

    private func assertBackoff(_ times: [ContinuousClock.Instant], file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(times.count, 4, file: file, line: line)
        let minimumGaps: [Duration] = [.milliseconds(10), .milliseconds(30), .milliseconds(70)]
        let gaps = zip(times.dropFirst(), times).map { $0 - $1 }
        for (index, measurement) in zip(gaps, minimumGaps).enumerated() {
            XCTAssertGreaterThanOrEqual(measurement.0, measurement.1, "\(index + 1)번째 재시도 간격", file: file, line: line)
        }
    }

    private func hasSubscription(in messages: ArraySlice<String>, type: String, code: String) -> Bool {
        messages.contains { message in
            guard let envelope = try? JSONDecoder().decode(Envelope.self, from: Data(message.utf8)) else { return false }
            return envelope.header.tr_type == type && envelope.body.input.tr_id == "H0STCNT0" && envelope.body.input.tr_key == code
        }
    }
}
