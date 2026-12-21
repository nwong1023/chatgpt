import SwiftUI

@main
struct MusicAlarmApp: App {
    @StateObject private var store = AlarmStore()
    @Environment(\.scenePhase) private var phase
    var body: some Scene {
        WindowGroup {
            AlarmList().environmentObject(store)
                .onChange(of: phase, initial: true) { _, value in
                    if value == .active { store.reconcile() }
                }
        }
    }
}
