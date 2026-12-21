import SwiftUI
import UniformTypeIdentifiers

struct AlarmList: View {
    @EnvironmentObject var store: AlarmStore
    @State private var editing: AlarmEntry?
    @State private var importing = false
    @State private var music = false
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("System alarms use short sounds. Full songs require opening the app.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Alarms") {
                    ForEach(store.entries) { entry in
                        HStack {
                            Button { editing = entry } label: {
                                VStack(alignment: .leading) {
                                    Text(String(format: "%02d:%02d", entry.hour, entry.minute))
                                        .font(.largeTitle.monospacedDigit())
                                    Text(entry.title).foregroundStyle(.secondary)
                                }
                            }.buttonStyle(.plain)
                            Spacer()
                            if entry.sound != nil || entry.musicID != nil {
                                Button {
                                    Task { await store.playAssociatedSong(entry) }
                                } label: {
                                    Image(systemName: "play.circle")
                                }.buttonStyle(.borderless).accessibilityLabel("Play full song")
                            }
                            Toggle("Enabled", isOn: Binding(
                                get: { entry.enabled },
                                set: { value in
                                    var changed = entry
                                    changed.enabled = value
                                    Task { await store.save(changed) }
                                }
                            )).labelsHidden().disabled(store.busyIDs.contains(entry.id))
                        }
                        .contextMenu {
                            Button("Play full song") { Task { await store.playAssociatedSong(entry) } }
                            Button("Edit") { editing = entry }
                        }
                    }.onDelete { offsets in
                        let selected = offsets.map { store.entries[$0] }
                        selected.forEach { store.remove($0) }
                    }
                }
                Section("Local sounds") {
                    Button("Import audio") { importing = true }
                    ForEach(store.sounds, id: \.self) { sound in
                        Button("Preview " + store.soundLabel(sound)) { store.play(sound) }
                    }
                    if !store.sounds.isEmpty { Button("Stop preview") { store.stop() } }
                }
                Section("Full local songs") {
                    ForEach(store.tracks, id: \.self) { track in
                        Button(String(track.dropFirst(37))) { store.playTrack(track) }
                    }
                    if !store.tracks.isEmpty { Button("Stop playback") { store.stop() } }
                }
                Section {
                    Button("Apple Music search") { music = true }
                    Button("Stop all playback") { store.stop() }
                }
            }
            .navigationTitle("Music Alarm")
            .toolbar { Button("Add", systemImage: "plus") { editing = AlarmEntry() } }
            .sheet(item: $editing) { entry in AlarmEditor(entry: entry) }
            .sheet(isPresented: $music) { MusicSearchView() }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.audio]) { result in
                switch result {
                case .success(let url): Task { await store.importSound(url) }
                case .failure(let error): store.message = error.localizedDescription
                }
            }
            .alert("Music Alarm", isPresented: Binding(
                get: { store.message != nil },
                set: { if !$0 { store.message = nil } }
            )) { Button("OK") { store.message = nil } } message: { Text(store.message ?? "") }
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
                DatePicker("Time", selection: $date, displayedComponents: .hourAndMinute)
                TextField("Label", text: $entry.title)
                Section("Repeat weekly") {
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
                    Text("No days selected schedules the next occurrence.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Picker("Sound", selection: $entry.sound) {
                    Text("System default").tag(nil as String?)
                    ForEach(store.sounds, id: \.self) { sound in
                        Text(store.soundLabel(sound)).tag(Optional(sound))
                    }
                }
                Section("Full-song playback") {
                    Button(entry.musicTitle ?? "Choose Apple Music song") { choosingMusic = true }
                    if entry.musicID != nil {
                        Button("Remove Apple Music selection") {
                            entry.musicID = nil
                            entry.musicTitle = nil
                        }
                    }
                    Text("Open the app and tap play beside the alarm to play the full song.")
                        .font(.footnote).foregroundStyle(.secondary)
                    Text("The system alert uses the Sound setting above.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Toggle("Snooze for 9 minutes", isOn: $entry.snooze)
            }
            .navigationTitle("Edit alarm")
            .sheet(isPresented: $choosingMusic) {
                MusicSearchView { song in
                    entry.musicID = song.id.rawValue
                    entry.musicTitle = song.title
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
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
            .alert("Unable to save", isPresented: Binding(
                get: { store.message != nil },
                set: { if !$0 { store.message = nil } }
            )) { Button("OK") { store.message = nil } } message: { Text(store.message ?? "") }
        }
    }
}
