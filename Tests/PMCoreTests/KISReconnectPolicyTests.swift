import XCTest
@testable import PMCore

final class KISReconnectPolicyTests: XCTestCase {
    func testAC11_standardPolicyWithoutJitter_doublesThenCaps() {
        var policy = KISReconnectPolicy.standard
        policy.jitter = 0
        let delays = (1...9).map { policy.delay(afterFailure: $0, random: 0) }
        XCTAssertEqual(delays, [2, 4, 8, 16, 30, 30, 30, 30, 30])
    }

    func testAC11_standardPolicyJitter_observesBothEndpointsAndCap() {
        let policy = KISReconnectPolicy.standard
        XCTAssertEqual(policy.delay(afterFailure: 1, random: 0), 1.6, accuracy: 1e-9)
        XCTAssertEqual(policy.delay(afterFailure: 1, random: 1), 2.4, accuracy: 1e-9)
        XCTAssertEqual(policy.delay(afterFailure: 5, random: 1), 30, accuracy: 1e-9)
        XCTAssertEqual(policy.delay(afterFailure: 5, random: 0), 24, accuracy: 1e-9)
    }

    func testAC11_extremeFailureCounts_stayFiniteAndClampAtBothEnds() {
        let policy = KISReconnectPolicy.standard
        for count in [1_000, Int.max] {
            let delay = policy.delay(afterFailure: count, random: 0.5)
            XCTAssertTrue(delay.isFinite, "실패 횟수 \(count)에서 대기 시간이 유한해야 합니다")
            XCTAssertEqual(delay, 30)
        }
        for count in [0, -1, Int.min] {
            XCTAssertEqual(policy.delay(afterFailure: count, random: 0.5), policy.delay(afterFailure: 1, random: 0.5))
        }
    }
}
