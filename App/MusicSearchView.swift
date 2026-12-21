import SwiftUI
import MusicKit

struct MusicSearchView: View {
    @EnvironmentObject private var store: AlarmStore
    var onSelect: ((Song) -> Void)? = nil
    init(onSelect: ((Song) -> Void)? = nil) { self.onSelect = onSelect }
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var songs: [Song] = []
    @State private var selected: Song?
    @State private var status = ""
    var body: some View {
        NavigationStack {
            List {
                Text(L10n.t("Apple Music playback requires authorization and may require a subscription. Start playback here after opening the app."))
                    .font(.footnote)
                TextField(L10n.t("Song or artist"), text: $query)
                Button(L10n.t("Search catalog")) { Task { await search() } }
                if !status.isEmpty { Text(status).font(.footnote) }
                ForEach(songs) { song in
                    Button { selected = song } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(song.title)
                                Text(song.artistName).font(.caption)
                            }
                            if selected?.id == song.id { Image(systemName: "checkmark") }
                        }
                    }
                }
                if let selected {
                    if let onSelect {
                        Button(L10n.t("Use selected song")) {
                            onSelect(selected)
                            dismiss()
                        }
                    }
                    Button(L10n.t("Play selected song")) {
                        Task {
                            do {
                                store.stop()
                                ApplicationMusicPlayer.shared.queue = [selected]
                                try await ApplicationMusicPlayer.shared.play()
                                status = L10n.t("Playing")
                            } catch { status = error.localizedDescription }
                        }
                    }
                    Button(L10n.t("Pause")) { store.stop() }
                }
            }
            .navigationTitle(L10n.t("Apple Music"))
            .toolbar { Button(L10n.t("Done")) { dismiss() } }
        }
    }
    private func search() async {
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        guard await MusicAuthorization.request() == .authorized else {
            status = L10n.t("Music access denied.")
            return
        }
        do {
            var request = MusicCatalogSearchRequest(term: query, types: [Song.self])
            request.limit = 25
            songs = Array(try await request.response().songs)
            selected = nil
            status = songs.isEmpty ? L10n.t("No songs found.") : ""
        } catch { status = error.localizedDescription }
    }
}
