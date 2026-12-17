import Foundation
import XCTest
@testable import PMCore

final class ThrottleQueueTests: XCTestCase {
    func testAC12_alreadyCancelledCall_throwsAndDoesNotAdvanceThrottle() async throws {
        let queue = KISRESTClient.ThrottleQueue(minInterval: 0.3)
        let clock = ContinuousClock()

        try await queue.waitIfNeeded()
        let t0 = clock.now
        try await clock.sleep(until: t0 + .milliseconds(250))

        let cancelledCall = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            let started = clock.now
            do {
                try await queue.waitIfNeeded()
                XCTFail("취소된 호출이 제한 큐를 통과했습니다")
            } catch is CancellationError {
                // 취소가 정상적으로 전파됐다.
            } catch {
                XCTFail("취소 오류를 기대했지만 다른 오류가 발생했습니다 \(error)")
            }
            return clock.now - started
        }
        let cancelledElapsed = await cancelledCall.value
        XCTAssertLessThan(cancelledElapsed, .milliseconds(100))

        try await clock.sleep(until: t0 + .milliseconds(310))
        let normalStarted = clock.now
        try await queue.waitIfNeeded()
        XCTAssertLessThan(clock.now - normalStarted, .milliseconds(50), "취소된 호출이 다음 정상 호출을 지연하면 안 됩니다")
    }

    func testAC12_consecutiveNormalCalls_preserveMinimumInterval() async throws {
        let queue = KISRESTClient.ThrottleQueue(minInterval: 0.3)

        try await queue.waitIfNeeded()
        let secondStarted = ContinuousClock.now
        try await queue.waitIfNeeded()

        XCTAssertGreaterThanOrEqual(ContinuousClock.now - secondStarted, .milliseconds(280))
    }

    func testAC12b_cancelWhileWaiting_throwsPromptlyAndDoesNotAdvanceThrottle() async throws {
        let queue = KISRESTClient.ThrottleQueue(minInterval: 0.3)
        let clock = ContinuousClock()
        try await queue.waitIfNeeded()
        let t0 = clock.now
        try await clock.sleep(until: t0 + .milliseconds(50))

        let entered = expectation(description: "두 번째 호출이 제한 큐 대기를 요청합니다")
        let waitingCall = Task {
            entered.fulfill()
            do {
                try await queue.waitIfNeeded()
                XCTFail("대기 중 취소된 호출이 제한 큐를 통과했습니다")
            } catch is CancellationError {
                // 대기 중 취소가 호출자에게 전파됐다.
            } catch {
                XCTFail("대기 중 취소와 다른 오류가 발생했습니다 \(error)")
            }
            return clock.now
        }
        defer { waitingCall.cancel() }
        await fulfillment(of: [entered], timeout: 0.05)
        try await clock.sleep(until: t0 + .milliseconds(100))
        let cancelledAt = clock.now
        waitingCall.cancel()
        let finishedAt = await waitingCall.value
        XCTAssertGreaterThanOrEqual(finishedAt, cancelledAt, "두 번째 호출은 취소 전까지 대기해야 합니다")
        XCTAssertLessThan(finishedAt - cancelledAt, .milliseconds(50), "취소 오류가 50밀리초 안에 전파되어야 합니다")

        try await clock.sleep(until: t0 + .milliseconds(310))
        let normalStarted = clock.now
        try await queue.waitIfNeeded()
        XCTAssertLessThan(clock.now - normalStarted, .milliseconds(50), "취소 뒤 정상 호출은 바로 통과해야 합니다")
    }

    func testAC12c_cancelAfterSleep_throwsAndDoesNotAdvanceThrottle() async throws {
        let calls = CallCounter()
        let queue = KISRESTClient.ThrottleQueue(minInterval: 0.3) { nanoseconds in
            let cancelAfterSleep = calls.current == 2
            try await Task.sleep(nanoseconds: nanoseconds)
            if cancelAfterSleep {
                withUnsafeCurrentTask { $0?.cancel() }
            }
        }
        let wait: @Sendable () async throws -> Void = {
            calls.advance()
            try await queue.waitIfNeeded()
        }
        let clock = ContinuousClock()

        try await wait()
        let t0 = clock.now
        let cancelledCall = Task { try await wait() }
        do {
            try await cancelledCall.value
            XCTFail("대기를 정상 완료한 직후 취소된 호출은 취소 오류를 던져야 합니다")
        } catch is CancellationError {
            // 대기 함수가 정상 반환한 뒤 큐에서 취소 오류가 전파됐다.
        }

        try await clock.sleep(until: t0 + .milliseconds(310))
        let normalStarted = clock.now
        try await wait()
        XCTAssertLessThan(clock.now - normalStarted, .milliseconds(50), "취소된 두 번째 호출이 세 번째 호출을 지연하면 안 됩니다")
    }

    private final class CallCounter: @unchecked Sendable {
        private let lock = NSLock()
        private var count = 0

        var current: Int { lock.withLock { count } }

        func advance() {
            lock.withLock { count += 1 }
        }
    }
}
