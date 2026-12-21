import XCTest
@testable import MusicAlarm

final class AlarmRulesTests: XCTestCase {
    func testTimeBoundaries() {
        XCTAssertTrue(AlarmRules.validTime(hour: 0, minute: 0))
        XCTAssertTrue(AlarmRules.validTime(hour: 23, minute: 59))
        XCTAssertFalse(AlarmRules.validTime(hour: 24, minute: 0))
        XCTAssertFalse(AlarmRules.validTime(hour: 1, minute: -1))
    }
    func testDays() {
        XCTAssertEqual(AlarmRules.normalizedDays([7, 2, 2, 0, 8]), [2, 7])
        XCTAssertEqual(AlarmRules.normalizedDays([]), [])
    }
}
