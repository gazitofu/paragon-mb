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
}
