import SwiftUI

@main
struct MusicAlarmApp: App {
    @StateObject private var store = AlarmStore()
    @StateObject private var updates = UpdateService()
    @AppStorage("appLanguage") private var language = "en"
    @Environment(\.scenePhase) private var phase
    var body: some Scene {
        WindowGroup {
            AlarmList().environmentObject(store).environmentObject(updates)
                .environment(\.locale, Locale(identifier: language))
                .id(language)
                .task { await updates.check(automatic: true) }
                .onChange(of: phase, initial: true) { _, value in
                    if value == .active { store.reconcile() }
                }
        }
    }
}
