import SwiftUI
import AlarmKit
import ActivityKit
import MusicKit
import AVFoundation
import UniformTypeIdentifiers

struct AlarmEntry: Codable, Identifiable {
    var id = UUID()
    var title = L10n.t("Music Alarm")
    var purpose: String? = nil
    var hour = 7
    var minute = 0
    var weekdays: [Int] = []
    var sound: String? = nil
    var musicID: String? = nil
    var musicTitle: String? = nil
    var enabled = true
    var snooze = true
}

@MainActor
final class AlarmStore: ObservableObject {
    @Published var entries: [AlarmEntry] = []
    @Published var message: String?
    @Published var sounds: [String] = []
    @Published var tracks: [String] = []
    @Published var importingMedia = false
    @Published private(set) var busyIDs: Set<UUID> = []
    private let manager = AlarmManager.shared
    private let defaults = UserDefaults.standard
    private var player: AVAudioPlayer?
    private var updates: Task<Void, Never>?
    private var soundDirectory: URL {
        URL.libraryDirectory.appending(path: "Sounds", directoryHint: .isDirectory)
    }
    private var trackDirectory: URL {
        URL.documentsDirectory.appending(path: "Tracks", directoryHint: .isDirectory)
    }
    init() {
        if let data = defaults.data(forKey: "alarms"),
           let saved = try? JSONDecoder().decode([AlarmEntry].self, from: data) {
            entries = saved
        }
        refreshSounds()
        updates = Task { [weak self] in
            for await _ in AlarmManager.shared.alarmUpdates {
                guard let self else { return }
                self.reconcile()
            }
        }
    }
    deinit { updates?.cancel() }
    func reconcile() {
        guard let alarms = try? manager.alarms else { return }
        let ids = Set(alarms.map(\.id))
        for index in entries.indices {
            entries[index].enabled = ids.contains(entries[index].id)
        }
        persist()
    }
    private func persist() {
        if let data = try? JSONEncoder().encode(entries) {
            defaults.set(data, forKey: "alarms")
        }
    }
    private func refreshSounds() {
        sounds = (try? FileManager.default.contentsOfDirectory(atPath: soundDirectory.path))?
            .filter { $0.hasSuffix(".caf") }.sorted() ?? []
        tracks = (try? FileManager.default.contentsOfDirectory(atPath: trackDirectory.path))?.sorted() ?? []
    }
    func soundLabel(_ name: String) -> String {
        let labels = defaults.dictionary(forKey: "soundLabels") as? [String: String]
        return labels?[name] ?? String(name.prefix(8))
    }
    func save(_ entry: AlarmEntry) async {
        guard busyIDs.insert(entry.id).inserted else { return }
        defer { busyIDs.remove(entry.id) }
        guard AlarmRules.validTime(hour: entry.hour, minute: entry.minute),
              AlarmRules.normalizedDays(entry.weekdays) == entry.weekdays.sorted() else {
            message = L10n.t("Invalid alarm time or weekdays.")
            return
        }
        if let sound = entry.sound,
           !FileManager.default.fileExists(atPath: soundDirectory.appending(path: sound).path) {
            message = L10n.t("The selected sound is missing. Choose another sound.")
            return
        }
        do {
            if entry.enabled {
                var state = manager.authorizationState
                if state == .notDetermined { state = try await manager.requestAuthorization() }
                guard state == .authorized else {
                    message = L10n.t("Alarm permission is required. Enable it in Settings.")
                    return
                }
            }
            let exists = entries.contains { $0.id == entry.id && $0.enabled }
            if exists { try manager.cancel(id: entry.id) }
            do {
                if entry.enabled { try await schedule(entry) }
            } catch {
                if let i = entries.firstIndex(where: { $0.id == entry.id }) {
                    entries[i].enabled = false
                    persist()
                }
                throw error
            }
            if let i = entries.firstIndex(where: { $0.id == entry.id }) { entries[i] = entry }
            else { entries.append(entry) }
            persist()
        } catch { message = error.localizedDescription }
    }
    private func schedule(_ entry: AlarmEntry) async throws {
        let days = entry.weekdays.compactMap { day -> Locale.Weekday? in
            switch day {
            case 1: .sunday
            case 2: .monday
            case 3: .tuesday
            case 4: .wednesday
            case 5: .thursday
            case 6: .friday
            case 7: .saturday
            default: nil
            }
        }
        let time = Alarm.Schedule.Relative.Time(hour: entry.hour, minute: entry.minute)
        let schedule: Alarm.Schedule = .relative(.init(time: time,
            repeats: days.isEmpty ? .never : .weekly(days)))
        let alert = AlarmPresentation.Alert(title: LocalizedStringResource(stringLiteral: entry.title),
            stopButton: AlarmButton(text: LocalizedStringResource(stringLiteral: L10n.t("Stop")), textColor: .white, systemImageName: "stop.circle"),
            secondaryButton: entry.snooze ? AlarmButton(text: LocalizedStringResource(stringLiteral: L10n.t("Snooze")), textColor: .blue, systemImageName: "zzz") : nil,
            secondaryButtonBehavior: entry.snooze ? .countdown : nil)
        let presentation = AlarmPresentation(alert: alert,
            countdown: entry.snooze ? .init(title: LocalizedStringResource(stringLiteral: L10n.t("Snoozing"))) : nil,
            paused: entry.snooze ? .init(title: LocalizedStringResource(stringLiteral: L10n.t("Paused")), resumeButton: AlarmButton(text: LocalizedStringResource(stringLiteral: L10n.t("Resume")), textColor: .blue, systemImageName: "play.circle")) : nil)
        let attributes = AlarmAttributes(presentation: presentation,
            metadata: MusicMetadata(name: entry.title), tintColor: .indigo)
        let sound: AlertConfiguration.AlertSound = entry.sound.map { .named($0) } ?? .default
        let config = AlarmManager.AlarmConfiguration(
            countdownDuration: entry.snooze ? .init(preAlert: nil, postAlert: 540) : nil,
            schedule: schedule, attributes: attributes,
            secondaryIntent: entry.snooze ? AlarmControlIntent(alarmID: entry.id.uuidString, action: "snooze") : nil,
            sound: sound)
        _ = try await manager.schedule(id: entry.id, configuration: config)
    }
    func remove(_ entry: AlarmEntry) {
        guard !busyIDs.contains(entry.id) else { return }
        do {
            if entry.enabled { try manager.cancel(id: entry.id) }
            entries.removeAll { $0.id == entry.id }
            persist()
        } catch { message = error.localizedDescription }
    }
    func importMedia(_ url: URL) async {
        guard !importingMedia else { return }
        importingMedia = true
        defer { importingMedia = false }
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        if UTType(filenameExtension: url.pathExtension)?.conforms(to: .movie) == true {
            let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: directory) }
            do {
                let asset = AVURLAsset(url: url)
                guard !(try await asset.loadTracks(withMediaType: .audio)).isEmpty else {
                    message = L10n.t("Video has no audio track.")
                    return
                }
                guard let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
                    message = L10n.t("Cannot export audio from this video.")
                    return
                }
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                let audio = directory.appending(path: url.deletingPathExtension().lastPathComponent + ".m4a")
                try await session.export(to: audio, as: .m4a)
                await importSound(audio)
            } catch { message = error.localizedDescription }
        } else {
            await importSound(url)
        }
    }
    func importSound(_ url: URL) async {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        do {
            try FileManager.default.createDirectory(at: trackDirectory, withIntermediateDirectories: true)
            let trackName = UUID().uuidString + "-" + url.lastPathComponent
            try FileManager.default.copyItem(at: url, to: trackDirectory.appending(path: trackName))
            try FileManager.default.createDirectory(at: soundDirectory, withIntermediateDirectories: true)
            let input = try AVAudioFile(forReading: url)
            guard input.processingFormat.sampleRate > 0 else { throw CocoaError(.fileReadCorruptFile) }
            let name = UUID().uuidString + ".caf"
            let destination = soundDirectory.appending(path: name)
            let output = try AVAudioFile(forWriting: destination, settings: input.processingFormat.settings)
            let limit = AVAudioFramePosition(input.processingFormat.sampleRate * 25)
            let buffer = AVAudioPCMBuffer(pcmFormat: input.processingFormat, frameCapacity: 4096)!
            var remaining = min(input.length, limit)
            while remaining > 0 {
                try input.read(into: buffer, frameCount: AVAudioFrameCount(min(remaining, 4096)))
                if buffer.frameLength == 0 { break }
                try output.write(from: buffer)
                remaining -= AVAudioFramePosition(buffer.frameLength)
            }
            var labels = defaults.dictionary(forKey: "soundLabels") as? [String: String] ?? [:]
            labels[name] = url.deletingPathExtension().lastPathComponent
            defaults.set(labels, forKey: "soundLabels")
            var trackMap = defaults.dictionary(forKey: "soundTracks") as? [String: String] ?? [:]
            trackMap[name] = trackName
            defaults.set(trackMap, forKey: "soundTracks")
            refreshSounds()
        } catch {
            refreshSounds()
            message = L10n.t("Import failed: ") + error.localizedDescription
        }
    }
    func play(_ name: String) {
        do {
            stop()
            try AVAudioSession.sharedInstance().setCategory(.playback)
            try AVAudioSession.sharedInstance().setActive(true)
            player = try AVAudioPlayer(contentsOf: soundDirectory.appending(path: name))
            player?.play()
        } catch { message = error.localizedDescription }
    }
    func stop() {
        player?.stop()
        player = nil
        ApplicationMusicPlayer.shared.pause()
    }
    func playAssociatedSong(_ entry: AlarmEntry) async {
        if let id = entry.musicID {
            guard await MusicAuthorization.request() == .authorized else {
                message = L10n.t("Music access denied.")
                return
            }
            do {
                let request = MusicCatalogResourceRequest<Song>(
                    matching: \.id, equalTo: MusicItemID(id))
                guard let song = try await request.response().items.first else {
                    message = L10n.t("This song is unavailable in your region.")
                    return
                }
                stop()
                ApplicationMusicPlayer.shared.queue = [song]
                try await ApplicationMusicPlayer.shared.play()
            } catch { message = error.localizedDescription }
        } else if let sound = entry.sound {
            let map = defaults.dictionary(forKey: "soundTracks") as? [String: String] ?? [:]
            if let track = map[sound] { playTrack(track) }
            else { message = L10n.t("The original track is unavailable.") }
        } else {
            message = L10n.t("Select a local sound or Apple Music song first.")
        }
    }
    func playTrack(_ name: String) {
        do {
            stop()
            try AVAudioSession.sharedInstance().setCategory(.playback)
            try AVAudioSession.sharedInstance().setActive(true)
            player = try AVAudioPlayer(contentsOf: trackDirectory.appending(path: name))
            player?.play()
        } catch { message = error.localizedDescription }
    }
}
