import SwiftUI
import Foundation
import AVFoundation
import PhotosUI
import CoreTransferable
import UniformTypeIdentifiers

enum L10n {
    static let chinese: [String: String] = [
        "Music Alarm": "音乐闹钟", "Alarms": "闹钟", "Add": "添加",
        "System alarms use short sounds. Full songs require opening the app.": "系统闹钟使用短音频。播放全曲需要打开应用。",
        "Play full song": "播放全曲", "Edit": "编辑", "Enabled": "启用",
        "Local sounds": "本地声音", "Import audio": "导入音频",
        "Import video from Photos": "从照片导入视频", "Preview": "试听",
        "Stop preview": "停止试听", "Full local songs": "本地完整歌曲",
        "Stop playback": "停止播放", "Apple Music search": "搜索 Apple Music",
        "Stop all playback": "停止全部播放", "Edit alarm": "编辑闹钟",
        "Time": "时间", "Label": "名称", "Purpose / notes": "用途 / 备注",
        "Repeat weekly": "每周重复", "No days selected schedules the next occurrence.": "不选择星期时仅在下次该时间响铃一次。",
        "Sound": "铃声", "System default": "系统默认", "Full-song playback": "全曲播放",
        "Choose Apple Music song": "选择 Apple Music 歌曲",
        "Remove Apple Music selection": "移除 Apple Music 选择",
        "Open the app and tap play beside the alarm to play the full song.": "打开应用并轻点闹钟旁的播放按钮即可播放全曲。",
        "The system alert uses the Sound setting above.": "系统响铃使用上方选择的铃声。",
        "Snooze for 9 minutes": "稍后提醒（9 分钟）", "Cancel": "取消",
        "Save": "保存", "Unable to save": "无法保存", "OK": "确定",
        "Apple Music": "Apple Music", "Song or artist": "歌曲或歌手",
        "Search catalog": "搜索曲库", "Use selected song": "使用所选歌曲",
        "Play selected song": "播放所选歌曲", "Pause": "暂停", "Done": "完成",
        "Apple Music playback requires authorization and may require a subscription. Start playback here after opening the app.": "Apple Music 播放需要授权，可能需要订阅。请打开应用后在此播放。",
        "Music access denied.": "未获音乐访问权限。", "No songs found.": "没有找到歌曲。",
        "Playing": "正在播放",
        "Alarm permission is required. Enable it in Settings.": "需要闹钟权限，请在设置中开启。",
        "Invalid alarm time or weekdays.": "闹钟时间或星期无效。",
        "The selected sound is missing. Choose another sound.": "所选铃声不存在，请重新选择。",
        "This song is unavailable in your region.": "此歌曲在你的地区不可用。",
        "The original track is unavailable.": "原始音轨不可用。",
        "Select a local sound or Apple Music song first.": "请先选择本地铃声或 Apple Music 歌曲。",
        "Stop": "停止", "Snooze": "稍后提醒", "Snoozing": "稍后提醒中",
        "Paused": "已暂停", "Resume": "继续", "Language": "语言",
        "Settings": "设置", "Updates": "软件更新", "Update feed URL": "更新源网址",
        "Check for updates": "检查更新", "Download update": "下载更新",
        "No update available": "没有可用更新", "Share update": "分享更新",
        "Update feed must use HTTPS.": "更新源必须使用 HTTPS。",
        "Invalid update response.": "更新信息无效。",
        "Downloaded. Use the share menu to open your signing tool.": "下载完成。请通过分享菜单打开签名工具。",
        "Update available": "发现新版本", "Checking": "正在检查",
        "Downloading": "正在下载", "Importing media": "正在导入媒体",
        "Video has no audio track.": "视频没有音轨。",
        "Cannot export audio from this video.": "无法从此视频导出音频。",
        "Import failed: ": "导入失败：",
        "Automatic checks run when the app opens. Configure a trusted HTTPS JSON feed.": "配置可信的 HTTPS JSON 更新源后，应用会在打开时自动检查。"
    ]
    static func t(_ key: String) -> String {
        UserDefaults.standard.string(forKey: "appLanguage") == "zh-Hans" ? chinese[key] ?? key : key
    }
}

struct ImportedVideo: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { received in
            let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let destination = directory.appending(path: received.file.lastPathComponent)
            try FileManager.default.copyItem(at: received.file, to: destination)
            return ImportedVideo(url: destination)
        }
    }
    func cleanUp() { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
}

struct UpdateManifest: Codable {
    let version: String
    let ipaURL: String
    let notes: String
}

@MainActor
final class UpdateService: ObservableObject {
    @Published var available: UpdateManifest?
    @Published var status = ""
    @Published var downloaded: URL?
    @Published var busy = false
    private var feed: URL? {
        guard let url = URL(string: UserDefaults.standard.string(forKey: "updateFeed") ?? ""),
              url.scheme?.lowercased() == "https", url.host != nil else { return nil }
        return url
    }
    func check(automatic: Bool = false) async {
        guard !busy else { return }
        guard let feed else {
            if !automatic { status = L10n.t("Update feed must use HTTPS.") }
            return
        }
        busy = true
        defer { busy = false }
        do {
            let (data, response) = try await URLSession.shared.data(from: feed)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
                  http.url?.scheme == "https", data.count < 1_000_000 else { throw URLError(.badServerResponse) }
            let manifest = try JSONDecoder().decode(UpdateManifest.self, from: data)
            let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
            if manifest.version.compare(current, options: .numeric) == .orderedDescending {
                available = manifest
                status = L10n.t("Update available") + " " + manifest.version
            } else {
                available = nil
                status = L10n.t("No update available")
            }
        } catch { if !automatic { status = error.localizedDescription } }
    }
    func download() async {
        guard !busy, let available, let feed,
              let url = URL(string: available.ipaURL, relativeTo: feed)?.absoluteURL,
              url.scheme?.lowercased() == "https", url.host != nil else {
            status = L10n.t("Invalid update response.")
            return
        }
        busy = true
        defer { busy = false }
        do {
            let (temporary, response) = try await URLSession.shared.download(from: url)
            defer { try? FileManager.default.removeItem(at: temporary) }
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
                  http.url?.scheme == "https" else { throw URLError(.badServerResponse) }
            let handle = try FileHandle(forReadingFrom: temporary)
            let magic = try handle.read(upToCount: 4)
            try handle.close()
            guard magic == Data([0x50, 0x4b, 0x03, 0x04]) else { throw URLError(.cannotDecodeContentData) }
            let folder = URL.documentsDirectory.appending(path: "Updates", directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let destination = folder.appending(path: "MusicAlarm-update.ipa")
            if FileManager.default.fileExists(atPath: destination.path) { try FileManager.default.removeItem(at: destination) }
            try FileManager.default.moveItem(at: temporary, to: destination)
            downloaded = destination
            status = L10n.t("Downloaded. Use the share menu to open your signing tool.")
        } catch { status = error.localizedDescription }
    }
}

struct SettingsView: View {
    @AppStorage("appLanguage") private var language = "en"
    @AppStorage("updateFeed") private var feed = ""
    @EnvironmentObject var updates: UpdateService
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                Picker(L10n.t("Language"), selection: $language) {
                    Text("English").tag("en")
                    Text("简体中文").tag("zh-Hans")
                }
                Section(L10n.t("Updates")) {
                    TextField(L10n.t("Update feed URL"), text: $feed)
                        .textInputAutocapitalization(.never).keyboardType(.URL)
                        .autocorrectionDisabled()
                    Text(L10n.t("Automatic checks run when the app opens. Configure a trusted HTTPS JSON feed."))
                        .font(.footnote)
                    Button(L10n.t("Check for updates")) { Task { await updates.check() } }
                    if let available = updates.available {
                        Text(available.version + " · " + available.notes)
                        Button(L10n.t("Download update")) { Task { await updates.download() } }
                    }
                    if updates.busy { ProgressView() }
                    Text(updates.status).font(.footnote)
                    if let file = updates.downloaded {
                        ShareLink(item: file) { Text(L10n.t("Share update")) }
                    }
                }.disabled(updates.busy)
            }
            .navigationTitle(L10n.t("Settings"))
            .toolbar { Button(L10n.t("Done")) { dismiss() } }
        }
    }
}
