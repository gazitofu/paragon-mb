import Foundation
import os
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
        let gaveUpEmissions = OSAllocatedUnfairLock(initialState: [(connectionCount: Int, lastConnectionClosed: Bool)]())
        let client = makeClient(connector, approval: approval, onEmit: { event in
            guard case .gaveUp = event else { return }
            gaveUpEmissions.withLock { emissions in
                let connections = connector.created
                emissions.append((connections.count, connections.last?.isClosed ?? false))
            }
        })
        let events = EventRecorder(await client.events)

        await client.connect(codes: codes)

        try await assertStoppedAtCap(client, events: events)
        XCTAssertEqual(approval.calls, 4)
        XCTAssertEqual(connector.created.count, 4)
        assertAlternation(approvals: approval.calledAt, creations: connector.createdAt)
        XCTAssertLessThanOrEqual(connector.maxConcurrentOpen, 1)
        XCTAssertTrue(connector.created.allSatisfy(\.isClosed), "송신에 실패한 연결이 모두 닫혀야 합니다")

        let emissions = gaveUpEmissions.withLock { $0 }
        XCTAssertEqual(emissions.count, 1, "재연결 정지는 한 번만 방출되어야 합니다")
        let emission = try XCTUnwrap(emissions.first, "재연결 정지의 방출 기록이 필요합니다")
        XCTAssertEqual(emission.connectionCount, 4, "재연결 정지 방출 순간에 연결이 네 개 생성되어 있어야 합니다")
        XCTAssertTrue(emission.lastConnectionClosed, "재연결 정지 방출 순간에 마지막 연결은 닫혀 있어야 합니다")
    }

    func testAC02_receiveAlwaysFails_createsOneConnectionPerAttempt() async {
        let connector = FakeConnector([.failOnReceive])
        let approval = FakeApproval()
        let client = makeClient(connector, approval: approval)
        let events = EventRecorder(await client.events)

        await client.connect(codes: codes)

        let stopped = await waitForGaveUp(events)
        XCTAssertTrue(stopped, "수신 실패가 상한에 도달해야 합니다")
        let attempts = await client.attemptCount
        XCTAssertEqual(attempts, 4)
        XCTAssertEqual(connector.created.count, attempts)
        assertAlternation(approvals: approval.calledAt, creations: connector.createdAt)
        XCTAssertLessThanOrEqual(connector.maxConcurrentOpen, 1)
    }

    func testAC03_sendFailures_respectBackoffBetweenConnections() async {
        let connector = FakeConnector([.failOnSend])
        let approval = FakeApproval()
        let client = makeClient(connector, approval: approval)
        let events = EventRecorder(await client.events)

        await client.connect(codes: codes)

        let stopped = await waitForGaveUp(events)
        XCTAssertTrue(stopped, "시도 간격을 잴 네 연결이 생성되어야 합니다")
        assertBackoff(connector.createdAt)
        assertBackoff(approval.calledAt)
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
        let approval = FakeApproval()
        var backoffSignal: AsyncStream<Int>.Continuation?
        let backoffs = AsyncStream<Int> { backoffSignal = $0 }
        let signal = try XCTUnwrap(backoffSignal)
        defer { signal.finish() }
        let backoffStarts = StreamRecorder(backoffs)
        let client = makeClient(connector, approval: approval, random: {
            // 실패 처리 뒤 정책 대기를 계산하는 시점을 연결 생성 번호로 기록한다.
            signal.yield(connector.created.count)
            return 0.5
        })
        let events = EventRecorder(await client.events)
        let clock = ContinuousClock()

        for iteration in 1...50 {
            let beforeOriginal = connector.created.count
            let approvalsBeforeOriginal = approval.calls
            await client.connect(codes: codes)
            let failed = await waitForCondition(interval: .milliseconds(1)) {
                let connections = connector.created
                return connections.count > beforeOriginal && connections[beforeOriginal].isClosed
                    && backoffStarts.recorded.contains(beforeOriginal + 1)
            }
            guard failed else {
                XCTFail("\(iteration)회차 교체 전 첫 송신 실패 뒤 대기 진입을 기다리다 시간 초과")
                return
            }
            await client.disconnect()
            let beforeReplacement = connector.created.count
            XCTAssertEqual(beforeReplacement - beforeOriginal, 1, "\(iteration)회차 대기 중 기존 루프 교체")
            let approvalsBeforeReplacement = approval.calls
            XCTAssertEqual(approvalsBeforeReplacement - approvalsBeforeOriginal, 1, "\(iteration)회차 교체 전 기존 루프의 발급 횟수")
            let attemptsBeforeReplacement = await client.attemptCount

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
            let firstApprovals = approval.calledAt.dropFirst(approvalsBeforeReplacement).prefix(2)
            let firstApproval = try XCTUnwrap(firstApprovals.first, "\(iteration)회차 새 루프의 첫 발급이 필요합니다")
            let retryApproval = try XCTUnwrap(firstApprovals.dropFirst().first, "\(iteration)회차 새 루프의 재시도 발급이 필요합니다")
            XCTAssertGreaterThanOrEqual(retryApproval - firstApproval, .milliseconds(10), "\(iteration)회차 첫 두 발급 사이 간격")

            if iteration == 50 {
                let stopped = await waitForGaveUp(events)
                XCTAssertTrue(stopped, "마지막 교체로 시작한 루프가 재시도 상한에 도달해야 합니다")
                let totalAttempts = await client.attemptCount
                XCTAssertEqual(totalAttempts - attemptsBeforeReplacement, 4)
                assertBackoff(Array(approval.calledAt.dropFirst(approvalsBeforeReplacement)))
            } else {
                await client.disconnect()
            }
        }
        XCTAssertLessThanOrEqual(connector.maxConcurrentOpen, 1)
    }

    func testAC05_disconnectAfterSubscription_staysQuiet() async throws {
        let connector = FakeConnector([.deliver([WebSocketFixture.subscriptionSuccess], end: .hangUntilClosed)])
        let approval = FakeApproval()
        let client = makeClient(connector, approval: approval)
        let events = EventRecorder(await client.events)

        await client.connect(codes: codes)
        let connected = await events.waitFor { $0.contains { WebSocketEventKind($0) == .connected } }
        XCTAssertTrue(connected, "구독 성공 후 연결을 해제해야 합니다")
        let beforeDisconnect = connector.created.count
        let attemptsBeforeDisconnect = await client.attemptCount
        let approvalsBeforeDisconnect = approval.calls
        let disconnectEvents = events.count(of: .disconnected)

        await client.disconnect()
        try await Task.sleep(for: .milliseconds(300))

        XCTAssertEqual(connector.created.count, beforeDisconnect)
        let attempts = await client.attemptCount
        XCTAssertEqual(attempts, attemptsBeforeDisconnect, "해제 뒤 연결 시도가 늘면 안 됩니다")
        XCTAssertEqual(approval.calls, approvalsBeforeDisconnect, "해제 뒤 발급 호출이 늘면 안 됩니다")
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

    func testAC06d_entry_disconnectBeforeSubscriptionChange_doesNotIssueOrSend() async throws {
        let connector = FakeConnector([liveScript()])
        let approval = FakeApproval()
        let client = makeClient(connector, approval: approval)
        let events = EventRecorder(await client.events)
        let first = try await connectLive(client, connector: connector, events: events)
        let sendCalls = first.sendCalls
        let approvalCalls = approval.calls

        await client.setSubscriptionsThenDisconnect(["005930", "000660"])
        try await Task.sleep(for: .milliseconds(300))

        XCTAssertTrue(first.isClosed, "앞 연결이 해제되어야 합니다")
        XCTAssertEqual(first.sendCalls, sendCalls, "해제된 앞 연결에 송신을 호출하면 안 됩니다")
        XCTAssertEqual(approval.calls, approvalCalls, "해제 뒤 진입한 구독 변경은 승인 키를 발급하면 안 됩니다")
    }

    func testAC06d_entry_reconnectBeforeSubscriptionChange_onlyIssuesForNewConnection() async throws {
        let connector = FakeConnector([liveScript()])
        let approval = FakeApproval()
        let client = makeClient(connector, approval: approval)
        let events = EventRecorder(await client.events)
        let first = try await connectLive(client, connector: connector, events: events)
        let sendCalls = first.sendCalls
        let approvalCalls = approval.calls
        let replacementCode = "035420"

        await client.setSubscriptionsThenReconnect(["005930", "000660"], codes: [replacementCode])
        try await Task.sleep(for: .milliseconds(300))

        XCTAssertTrue(first.isClosed, "앞 연결이 닫혀야 합니다")
        XCTAssertEqual(first.sendCalls, sendCalls, "교체된 앞 연결에 송신을 호출하면 안 됩니다")
        XCTAssertEqual(approval.calls - approvalCalls, 1, "새 연결의 초기 구독에만 승인 키를 발급해야 합니다")
        XCTAssertEqual(connector.created.count, 2)
        let second = try XCTUnwrap(connector.created.dropFirst().first, "새 연결이 필요합니다")
        let initial = try XCTUnwrap(second.sent.first, "새 연결의 첫 송신이 필요합니다")
        let envelope = try JSONDecoder().decode(Envelope.self, from: Data(initial.utf8))
        XCTAssertEqual(envelope.header.tr_type, "1")
        XCTAssertEqual(envelope.body.input.tr_id, "H0STCNT0")
        XCTAssertEqual(envelope.body.input.tr_key, replacementCode, "새 연결의 첫 송신은 자기 종목의 초기 구독이어야 합니다")
    }

    func testAC06d_reconnectDuringSubscriptionApproval_keepsOldConnectionQuiet() async throws {
        let connector = FakeConnector([liveScript()])
        let approval = FakeApproval(delays: [2: .milliseconds(300)])
        let client = makeClient(connector, approval: approval)
        let events = EventRecorder(await client.events)
        let first = try await connectLive(client, connector: connector, events: events)
        let initiallySent = first.sent.count

        await client.setSubscriptions(["005930", "000660"])
        try await waitForDelayedApproval(approval)
        let sentBeforeReplacement = first.sent.count
        let callsBeforeReplacement = first.sendCalls
        XCTAssertEqual(sentBeforeReplacement, initiallySent, "교체 전에는 구독 변경이 발급을 기다려야 합니다")
        await client.connect(codes: ["035420"])
        try await Task.sleep(for: .milliseconds(600))

        XCTAssertEqual(first.sent.count, sentBeforeReplacement)
        XCTAssertEqual(first.sendCalls, callsBeforeReplacement, "닫힌 앞 연결에도 송신을 호출하면 안 됩니다")
        XCTAssertTrue(first.isClosed)
        XCTAssertEqual(approval.calls, 3)
        XCTAssertEqual(connector.created.count, 2)
        XCTAssertEqual(events.count(of: .connected), 2)
        let second = try XCTUnwrap(connector.created.dropFirst().first, "교체된 연결이 필요합니다")
        let initial = try XCTUnwrap(second.sent.first, "교체된 연결의 첫 구독 메시지가 필요합니다")
        let envelope = try JSONDecoder().decode(Envelope.self, from: Data(initial.utf8))
        XCTAssertEqual(envelope.header.approval_key, "KEY-3")
        XCTAssertEqual(envelope.header.tr_type, "1")
        XCTAssertEqual(envelope.body.input.tr_id, "H0STCNT0")
        XCTAssertEqual(envelope.body.input.tr_key, "035420")
    }

    func testAC06d_disconnectDuringSubscriptionApproval_keepsOldConnectionQuiet() async throws {
        let connector = FakeConnector([liveScript()])
        let approval = FakeApproval(delays: [2: .milliseconds(300)])
        let client = makeClient(connector, approval: approval)
        let events = EventRecorder(await client.events)
        let first = try await connectLive(client, connector: connector, events: events)
        let initiallySent = first.sent.count

        await client.setSubscriptions(["005930", "000660"])
        try await waitForDelayedApproval(approval)
        let sentBeforeDisconnect = first.sent.count
        let callsBeforeDisconnect = first.sendCalls
        XCTAssertEqual(sentBeforeDisconnect, initiallySent, "해제 전에는 구독 변경이 발급을 기다려야 합니다")
        await client.disconnect()
        try await Task.sleep(for: .milliseconds(600))

        XCTAssertEqual(first.sent.count, sentBeforeDisconnect)
        XCTAssertEqual(first.sendCalls, callsBeforeDisconnect, "닫힌 앞 연결에도 송신을 호출하면 안 됩니다")
        XCTAssertTrue(first.isClosed)
        XCTAssertEqual(approval.calls, 2)
        XCTAssertEqual(connector.created.count, 1)
        XCTAssertEqual(events.count(of: .connected), 1)
    }

    func testAC06d_reconnectDuringMultipleChanges_stopsSendingOnOldConnection() async throws {
        let sendPaused = expectation(description: "첫 구독 변경 송신이 복귀를 기다립니다")
        let sendResumed = expectation(description: "교체 뒤 첫 구독 변경 송신이 복귀합니다")
        var releaseSend: AsyncStream<Void>.Continuation!
        let holdSend = AsyncStream<Void> { releaseSend = $0 }
        defer { releaseSend.finish() }

        let connector = FakeConnector([liveScript()]) { call in
            // 초기 구독과 확인 응답 뒤의 첫 변경만 송신 완료 직전에 멈춘다.
            guard call == 3 else { return }
            sendPaused.fulfill()
            for await _ in holdSend { break }
            sendResumed.fulfill()
        }
        let approval = FakeApproval()
        let client = makeClient(connector, approval: approval)
        let events = EventRecorder(await client.events)
        let first = try await connectLive(client, connector: connector, events: events)
        let initiallySent = first.sent.count

        await client.setSubscriptions(["000660", "035420"])
        await fulfillment(of: [sendPaused], timeout: 3)
        let sentBeforeReplacement = first.sent.count
        let callsBeforeReplacement = first.sendCalls
        XCTAssertEqual(sentBeforeReplacement - initiallySent, 1, "세 변경 중 첫 송신만 완료 직전이어야 합니다")
        XCTAssertTrue(hasSubscription(in: first.sent.dropFirst(initiallySent), type: "1", code: "000660"))

        await client.connect(codes: ["051910"])
        XCTAssertTrue(first.isClosed)
        releaseSend.finish()
        await fulfillment(of: [sendResumed], timeout: 3)
        try await Task.sleep(for: .milliseconds(600))

        XCTAssertEqual(first.sent.count, sentBeforeReplacement)
        XCTAssertEqual(first.sendCalls, callsBeforeReplacement, "교체 뒤 남은 추가·제거 메시지를 앞 연결에 송신하면 안 됩니다")
        XCTAssertEqual(approval.calls, 3)
        XCTAssertEqual(connector.created.count, 2)
        XCTAssertEqual(events.count(of: .connected), 2)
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

    private func makeClient(
        _ connector: FakeConnector, approval: FakeApproval = FakeApproval(),
        random: @escaping @Sendable () -> Double = { 0.5 },
        onEmit: (@Sendable (KISWebSocketClient.Event) -> Void)? = nil
    ) -> KISWebSocketClient {
        let client = KISWebSocketClient(connector: connector.connector, policy: WebSocketFixture.policy,
                                        random: random, approvalKeyProvider: approval.provider, onEmit: onEmit)
        addTeardownBlock { await client.disconnect() }
        return client
    }

    private func liveScript() -> FakeConnection.Script {
        .deliver([WebSocketFixture.subscriptionSuccess, WebSocketFixture.ping, WebSocketFixture.twoExecutions],
                 end: .hangUntilClosed)
    }

    private func connectLive(
        _ client: KISWebSocketClient, connector: FakeConnector, events: EventRecorder
    ) async throws -> FakeConnection {
        await client.connect(codes: codes)
        let ready = await events.waitFor { updates in
            let kinds = updates.map(WebSocketEventKind.init)
            return kinds.contains(.connected) && kinds.filter { $0 == .quote }.count == 2
        }
        XCTAssertTrue(ready, "구독 성공과 확인 메시지 응답을 마친 연결이 필요합니다")
        return try XCTUnwrap(connector.created.first, "구독을 변경할 연결이 필요합니다")
    }

    private func waitForDelayedApproval(_ approval: FakeApproval) async throws {
        let started = await waitForCondition { approval.calls >= 2 }
        XCTAssertTrue(started, "구독 변경의 발급이 먼저 시작되어야 합니다")
        let calledAt = try XCTUnwrap(approval.calledAt.dropFirst().first, "두 번째 발급 시각이 필요합니다")
        let clock = ContinuousClock()
        try await clock.sleep(until: calledAt + .milliseconds(50))
        XCTAssertLessThan(clock.now - calledAt, .milliseconds(300), "발급 대기 중에 연결을 바꿔야 합니다")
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

private extension KISWebSocketClient {
    // 같은 액터에서 중단 없이 호출해 구독 변경 작업이 진입하기 전에 연결을 해제하거나 교체한다.
    func setSubscriptionsThenDisconnect(_ subscriptions: Set<String>) {
        setSubscriptions(subscriptions)
        disconnect()
    }

    func setSubscriptionsThenReconnect(_ subscriptions: Set<String>, codes: Set<String>) {
        setSubscriptions(subscriptions)
        connect(codes: codes)
    }
}
