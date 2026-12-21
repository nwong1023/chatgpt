import AlarmKit
import AppIntents
import Foundation

struct AlarmControlIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Control alarm"
    @Parameter(title: "Alarm ID") var alarmID: String
    @Parameter(title: "Action") var action: String

    init() {
        alarmID = ""
        action = ""
    }
    init(alarmID: String, action: String) {
        self.alarmID = alarmID
        self.action = action
    }
    func perform() throws -> some IntentResult {
        guard let id = UUID(uuidString: alarmID) else { throw CocoaError(.fileReadInvalidFileName) }
        let manager = AlarmManager.shared
        switch action {
        case "snooze": try manager.countdown(id: id)
        case "pause": try manager.pause(id: id)
        case "resume": try manager.resume(id: id)
        case "stop": try manager.stop(id: id)
        default: throw CocoaError(.validationMissingMandatoryProperty)
        }
        return .result()
    }
}
