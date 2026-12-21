import SwiftUI
import UniformTypeIdentifiers
import PhotosUI

struct AlarmList: View {
    @EnvironmentObject var store: AlarmStore
    @EnvironmentObject var updates: UpdateService
    @State private var editing: AlarmEntry?
    @State private var importing = false
    @State private var music = false
    @State private var settings = false
    @State private var video: PhotosPickerItem?
    var body: some View {
        NavigationStack {
            List {
                if let available = updates.available {
                    Section(L10n.t("Updates")) {
                        Button(L10n.t("Update available") + " " + available.version) {
                            settings = true
                        }
                    }
                }
                Section {
                    Text(L10n.t("System alarms use short sounds. Full songs require opening the app."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section(L10n.t("Alarms")) {
                    ForEach(store.entries) { entry in
                        HStack {
                            Button { editing = entry } label: {
                                VStack(alignment: .leading) {
                                    Text(String(format: "%02d:%02d", entry.hour, entry.minute))
                                        .font(.largeTitle.monospacedDigit())
                                    Text(entry.title).foregroundStyle(.secondary)
                                    if let purpose = entry.purpose, !purpose.isEmpty {
                                        Text(purpose).font(.footnote).foregroundStyle(.secondary)
                                    }
                                }
                            }.buttonStyle(.plain)
                            Spacer()
                            if entry.sound != nil || entry.musicID != nil {
                                Button {
                                    Task { await store.playAssociatedSong(entry) }
                                } label: {
                                    Image(systemName: "play.circle")
                                }.buttonStyle(.borderless).accessibilityLabel(L10n.t("Play full song"))
                            }
                            Toggle(L10n.t("Enabled"), isOn: Binding(
                                get: { entry.enabled },
                                set: { value in
                                    var changed = entry
                                    changed.enabled = value
                                    Task { await store.save(changed) }
                                }
                            )).labelsHidden().disabled(store.busyIDs.contains(entry.id))
                        }
                        .contextMenu {
                            Button(L10n.t("Play full song")) { Task { await store.playAssociatedSong(entry) } }
                            Button(L10n.t("Edit")) { editing = entry }
                        }
                    }.onDelete { offsets in
                        let selected = offsets.map { store.entries[$0] }
                        selected.forEach { store.remove($0) }
                    }
                }
                Section(L10n.t("Local sounds")) {
                    Button(L10n.t("Import audio")) { importing = true }
                    PhotosPicker(selection: $video, matching: .videos) {
                        Text(L10n.t("Import video from Photos"))
                    }
                    if store.importingMedia { ProgressView(L10n.t("Importing media")) }
                    ForEach(store.sounds, id: \.self) { sound in
                        Button(L10n.t("Preview") + " " + store.soundLabel(sound)) { store.play(sound) }
                    }
                    if !store.sounds.isEmpty { Button(L10n.t("Stop preview")) { store.stop() } }
                }
                Section(L10n.t("Full local songs")) {
                    ForEach(store.tracks, id: \.self) { track in
                        Button(String(track.dropFirst(37))) { store.playTrack(track) }
                    }
                    if !store.tracks.isEmpty { Button(L10n.t("Stop playback")) { store.stop() } }
                }
                Section {
                    Button(L10n.t("Apple Music search")) { music = true }
                    Button(L10n.t("Stop all playback")) { store.stop() }
                }
            }
            .navigationTitle(L10n.t("Music Alarm"))
            .toolbar {
                Button(L10n.t("Settings"), systemImage: "gearshape") { settings = true }
                Button(L10n.t("Add"), systemImage: "plus") { editing = AlarmEntry() }
            }
            .sheet(item: $editing) { entry in AlarmEditor(entry: entry) }
            .sheet(isPresented: $music) { MusicSearchView() }
            .sheet(isPresented: $settings) { SettingsView() }
            .onChange(of: video) { _, item in
                guard let item else { return }
                Task {
                    do {
                        guard let imported = try await item.loadTransferable(type: ImportedVideo.self) else {
                            store.message = L10n.t("Cannot export audio from this video.")
                            video = nil
                            return
                        }
                        defer { imported.cleanUp() }
                        await store.importMedia(imported.url)
                    } catch { store.message = error.localizedDescription }
                    video = nil
                }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.audio, .movie]) { result in
                switch result {
                case .success(let url): Task { await store.importMedia(url) }
                case .failure(let error): store.message = error.localizedDescription
                }
            }
            .alert(L10n.t("Music Alarm"), isPresented: Binding(
                get: { store.message != nil },
                set: { if !$0 { store.message = nil } }
            )) { Button(L10n.t("OK")) { store.message = nil } } message: { Text(store.message ?? "") }
        }
    }
}

struct AlarmEditor: View {
    @EnvironmentObject var store: AlarmStore
    @Environment(\.dismiss) private var dismiss
    @State var entry: AlarmEntry
    @State private var date = Date()
    @State private var saving = false
    @State private var choosingMusic = false
    private let days = Calendar.current.shortWeekdaySymbols
    init(entry: AlarmEntry) { _entry = State(initialValue: entry) }
    var body: some View {
        NavigationStack {
            Form {
                DatePicker(L10n.t("Time"), selection: $date, displayedComponents: .hourAndMinute)
                TextField(L10n.t("Label"), text: $entry.title)
                TextField(L10n.t("Purpose / notes"), text: Binding(
                    get: { entry.purpose ?? "" }, set: { entry.purpose = $0 }), axis: .vertical)
                Section(L10n.t("Repeat weekly")) {
                    ForEach(1...7, id: \.self) { day in
                        Button {
                            if entry.weekdays.contains(day) { entry.weekdays.removeAll { $0 == day } }
                            else { entry.weekdays.append(day) }
                        } label: {
                            HStack {
                                Text(days[day - 1])
                                Spacer()
                                if entry.weekdays.contains(day) { Image(systemName: "checkmark") }
                            }
                        }
                    }
                    Text(L10n.t("No days selected schedules the next occurrence."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Picker(L10n.t("Sound"), selection: $entry.sound) {
                    Text(L10n.t("System default")).tag(nil as String?)
                    ForEach(store.sounds, id: \.self) { sound in
                        Text(store.soundLabel(sound)).tag(Optional(sound))
                    }
                }
                Section(L10n.t("Full-song playback")) {
                    Button(entry.musicTitle ?? "Choose Apple Music song") { choosingMusic = true }
                    if entry.musicID != nil {
                        Button(L10n.t("Remove Apple Music selection")) {
                            entry.musicID = nil
                            entry.musicTitle = nil
                        }
                    }
                    Text(L10n.t("Open the app and tap play beside the alarm to play the full song."))
                        .font(.footnote).foregroundStyle(.secondary)
                    Text(L10n.t("The system alert uses the Sound setting above."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Toggle(L10n.t("Snooze for 9 minutes"), isOn: $entry.snooze)
            }
            .navigationTitle(L10n.t("Edit alarm"))
            .sheet(isPresented: $choosingMusic) {
                MusicSearchView { song in
                    entry.musicID = song.id.rawValue
                    entry.musicTitle = song.title
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L10n.t("Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.t("Save")) {
                        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                        entry.hour = parts.hour ?? 7
                        entry.minute = parts.minute ?? 0
                        entry.enabled = true
                        saving = true
                        Task {
                            await store.save(entry)
                            saving = false
                            if store.message == nil { dismiss() }
                        }
                    }.disabled(saving)
                }
            }
            .onAppear {
                date = Calendar.current.date(from: DateComponents(hour: entry.hour, minute: entry.minute)) ?? Date()
            }
            .alert(L10n.t("Unable to save"), isPresented: Binding(
                get: { store.message != nil },
                set: { if !$0 { store.message = nil } }
            )) { Button(L10n.t("OK")) { store.message = nil } } message: { Text(store.message ?? "") }
        }
    }
}
