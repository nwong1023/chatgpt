import XCTest
@testable import MusicAlarm

final class AlarmRulesTests: XCTestCase {
    func testPurposePersists() throws {
        var entry = AlarmEntry()
        entry.purpose = "Morning class"
        let data = try JSONEncoder().encode(entry)
        XCTAssertEqual(try JSONDecoder().decode(AlarmEntry.self, from: data).purpose, "Morning class")
    }
    func testLanguageSelection() {
        let defaults = UserDefaults.standard
        let previous = defaults.string(forKey: "appLanguage")
        defer {
            if let previous { defaults.set(previous, forKey: "appLanguage") }
            else { defaults.removeObject(forKey: "appLanguage") }
        }
        defaults.set("zh-Hans", forKey: "appLanguage")
        XCTAssertEqual(L10n.t("Settings"), "设置")
        defaults.set("en", forKey: "appLanguage")
        XCTAssertEqual(L10n.t("Settings"), "Settings")
    }
    func testUpdateManifest() throws {
        let data = Data(#"{"version":"1.1.0","ipaURL":"MusicAlarm-unsigned.ipa","notes":"Update"}"#.utf8)
        let manifest = try JSONDecoder().decode(UpdateManifest.self, from: data)
        XCTAssertEqual(manifest.version, "1.1.0")
        XCTAssertEqual(manifest.ipaURL, "MusicAlarm-unsigned.ipa")
    }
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
