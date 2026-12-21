import WidgetKit
import SwiftUI
import ActivityKit
import AlarmKit
import AppIntents

struct AlarmWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AlarmAttributes<MusicMetadata>.self) { context in
            HStack {
                Image(systemName: "alarm")
                Text(context.attributes.metadata?.name ?? "Music Alarm")
                Spacer()
                if case .countdown(let countdown) = context.state.mode {
                    Text(timerInterval: Date()...max(Date(), countdown.fireDate), countsDown: true)
                        .monospacedDigit()
                    Button(intent: AlarmControlIntent(alarmID: context.state.alarmID.uuidString, action: "pause")) {
                        Image(systemName: "pause.fill")
                    }
                } else if case .paused = context.state.mode {
                    Button(intent: AlarmControlIntent(alarmID: context.state.alarmID.uuidString, action: "resume")) {
                        Image(systemName: "play.fill")
                    }
                }
            }.padding().activityBackgroundTint(.indigo)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    Text(context.attributes.metadata?.name ?? "Music Alarm")
                    if case .countdown(let countdown) = context.state.mode {
                        Text(timerInterval: Date()...max(Date(), countdown.fireDate), countsDown: true)
                    }
                }
            } compactLeading: {
                Image(systemName: "alarm")
            } compactTrailing: {
                Text("Snooze")
            } minimal: {
                Image(systemName: "alarm")
            }
        }
    }
}

@main
struct AlarmWidgetBundle: WidgetBundle {
    var body: some Widget { AlarmWidget() }
}
