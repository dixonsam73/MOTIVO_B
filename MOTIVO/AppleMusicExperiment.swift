#if DEBUG && !SYNCTEST
import MusicKit
import SwiftUI

/// A listening test. Selecting a result doesn't play it or create a journal entry.
struct AppleMusicExperiment: View {
    let begin: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var access = MusicAuthorization.currentStatus
    @State private var library = false
    @State private var search = ""
    @State private var songs: [Song] = []
    @State private var selection: Song?
    @State private var searching = false
    @State private var message: String?
    @State private var retry = 0

    private struct Query: Equatable {
        let term: String
        let library: Bool
        let retry: Int
    }

    var body: some View {
        NavigationStack {
            Group {
                switch access {
                case .authorized:
                    results
                case .notDetermined:
                    ProgressView("Requesting music access…")
                default:
                    ContentUnavailableView {
                        Label("Music access is off", systemImage: "music.note")
                    } description: {
                        Text("Allow Études Dev to access Media & Apple Music in Settings, then reopen Apple Music.")
                    } actions: {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            Link("Open Settings", destination: url)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.Colors.background(scheme))
            .navigationTitle("Apple Music")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .navigationDestination(item: $selection) { song in
                AppleMusicListeningView(song: song, library: library)
                    .onAppear(perform: begin)
            }
        }
        .tint(Theme.Colors.primaryAction)
        .task {
            if access == .notDetermined { access = await MusicAuthorization.request() }
        }
    }

    private var results: some View {
        let query = Query(term: search.trimmingCharacters(in: .whitespacesAndNewlines),
                          library: library, retry: retry)
        return VStack(spacing: 0) {
            Picker("Search in", selection: $library) {
                Text("Catalogue").tag(false)
                Text("My Library").tag(true)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 8)

            if searching {
                ProgressView("Finding songs…").frame(maxHeight: .infinity)
            } else if let message {
                ContentUnavailableView {
                    Label("Music unavailable", systemImage: "music.note")
                } description: {
                    Text(message)
                } actions: {
                    Button("Try again") { retry += 1 }
                }
            } else if songs.isEmpty {
                ContentUnavailableView {
                    Label(query.term.isEmpty ? "Choose a song" : "No playable songs found", systemImage: "music.note")
                } description: {
                    Text(query.term.isEmpty ? "Search by song or artist to listen, slow down and loop a passage." :
                            "Try another title or artist.")
                }
            } else {
                List(songs) { song in
                    Button { selection = song } label: {
                        HStack(spacing: 12) {
                            MusicSongLabel(song: song)
                            Spacer(minLength: 4)
                            Text(AudioWindow.timestamp(song.duration ?? 0))
                                .font(.footnote.monospacedDigit()).foregroundStyle(.secondary)
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Theme.Colors.surface(scheme))
                }
                .scrollContentBackground(.hidden)
                .scrollDismissesKeyboard(.immediately)
            }
        }
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Song or artist")
        .task(id: query) { await findSongs(query) }
    }

    @MainActor
    private func findSongs(_ query: Query) async {
        songs = []
        message = nil
        searching = !query.term.isEmpty
        guard searching else { return }
        defer { if !Task.isCancelled { searching = false } }
        do {
            try await Task.sleep(for: .milliseconds(350))
            let matches: MusicItemCollection<Song>
            if query.library {
                var request = MusicLibrarySearchRequest(term: query.term, types: [Song.self])
                request.limit = 25
                matches = try await request.response().songs
            } else {
                let subscription = try await MusicSubscription.current
                try Task.checkCancellation()
                guard subscription.canPlayCatalogContent else {
                    message = "Playing catalogue songs needs an Apple Music subscription. You can also search My Library."
                    return
                }
                var request = MusicCatalogSearchRequest(term: query.term, types: [Song.self])
                request.limit = 25
                matches = try await request.response().songs
            }
            try Task.checkCancellation()
            songs = matches.filter {
                guard let duration = $0.duration else { return false }
                return duration.isFinite && duration > 0 && $0.playParameters != nil
            }
        } catch {
            guard !Task.isCancelled else { return }
            if let problem = error as? MusicTokenRequestError {
                switch problem {
                case .developerTokenRequestFailed:
                    message = "Apple couldn’t authorise Études Dev. Check the MusicKit service on the development App ID or try My Library."
                case .userNotSignedIn, .privacyAcknowledgementRequired, .userTokenRevoked, .userTokenRequestFailed:
                    message = "Open Music and check your Apple Music account, then try again."
                case .permissionDenied:
                    access = MusicAuthorization.currentStatus
                    message = "Check music access for Études Dev in Settings."
                default:
                    message = problem.localizedDescription
                }
            } else {
                message = query.library ? "Couldn’t search your library. Check music access in Settings." :
                    "Couldn’t reach the Apple Music catalogue. Check your connection or try My Library."
            }
        }
    }
}

private extension Song {
    var credits: String {
        [artistName, albumTitle].compactMap { $0 }.joined(separator: " · ")
    }
}

private struct MusicSongLabel: View {
    let song: Song

    var body: some View {
        HStack(spacing: 12) {
            if let artwork = song.artwork {
                ArtworkImage(artwork, width: 46, height: 46)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(song.title).font(.headline)
                Text(song.credits)
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            .lineLimit(1)
        }
    }
}

private struct AppleMusicListeningView: View {
    let song: Song
    let library: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.verticalSizeClass) private var verticalSize
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var playback: MusicPractice
    @State private var passage = AudioPassage()
    @State private var timeline = MusicTimeline()
    @State private var wheelTarget: URL?

    init(song: Song, library: Bool) {
        self.song = song
        self.library = library
        _playback = State(initialValue: MusicPractice(output: MusicKitOutput(song: song),
                                                      duration: song.duration ?? 0,
                                                      loopMode: library ? .timedEntry : .seekInPlace))
    }

    var body: some View {
        let landscape = verticalSize == .compact
        // The shared wheel uses a URL to identify the visible page. A library
        // item may have no public link. This identity is never opened.
        let page = song.url ?? URL(string: "music://library")!.appending(path: song.id.rawValue)
        ListeningPlayer(
            waveform: nil, duration: playback.duration, position: playback.position,
            playing: playback.playing || playback.preparing, muted: false, allowsZoom: true, allowsLoop: true,
            passage: $passage, togglePlayback: playback.toggle, toggleMute: nil,
            jump: { seek(playback.position + $0, finished: true) },
            scrub: { seek($0, finished: $1, fromBar: true) },
            activate: { playback.select(passage, activate: true) },
            speed: { speedButton(width: $0, page: page) },
            route: RoutePickerView(audioTint: ListeningStyle.slate(scheme)),
            music: MusicTrack(title: song.title, credits: landscape ? landscapeCredits : song.credits,
                              artwork: song.artwork, playback: playback, timeline: $timeline)
        )
        // The wheel has a place in each layout. Keep it open while the
        // listener adjusts a loop, including across a rotation.
        .environment(\.speedWheelTarget, $wheelTarget)
        .ignoresSafeArea(.container, edges: landscape ? [.top, .horizontal] : [])
        .background(Theme.Colors.background(scheme).ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(landscape ? .hidden : .automatic, for: .navigationBar)
        .toolbar {
            if landscape && passage.isOpen {
                // The transparent navigation bar owns taps across the header.
                ToolbarItem(placement: .topBarTrailing) {
                    MusicZoomMenu(timeline: $timeline, playback: playback, loop: passage.range)
                        .padding(.trailing, 140)
                }
                .sharedBackgroundVisibility(.hidden)
            }
            ToolbarItem(placement: .principal) {
                if landscape {
                    // The song header shares this row with the native Back button.
                    EmptyView()
                } else if playback.preparing {
                    ProgressView("Opening song…").controlSize(.small)
                } else if let value = playback.reportedSpeed {
                    Text("MusicKit reports \(value.formatted())×")
                        .font(.subheadline.weight(.medium))
                } else {
                    Text(library ? "My Library" : "Apple Music").font(.headline)
                }
            }
        }
        .onChange(of: passage) { old, next in
            playback.select(next)
            let fit = old.b == nil && next.b != nil
            withAnimation(fit && !reduceMotion ? .easeInOut(duration: 0.375) : nil) {
                timeline.update(from: old, to: next, position: playback.position, duration: playback.duration)
            }
        }
        .onChange(of: playback.position) { old, new in
            if passage.isOpen { timeline.follow(from: old, to: new, duration: playback.duration) }
        }
        .onChange(of: phase) { _, next in
            if next != .active { timeline.finish() }
            if next == .background { playback.pause() }
        }
        .task {
            while !Task.isCancelled {
                playback.refresh()
                try? await Task.sleep(for: playback.refreshDelay)
            }
        }
        .onDisappear { playback.stop() }
        .alert("Couldn’t play song", isPresented: Binding(
            get: { playback.failure != nil },
            set: { if !$0 { playback.failure = nil } }
        )) { Button("OK", role: .cancel) {} } message: { Text(playback.failure ?? "") }
    }

    // The fill describes the open selector. The rate stays visible and
    // continues to apply when the listener closes it.
    private func speedButton(width: CGFloat, page: URL) -> some View {
        let open = wheelTarget == page
        let small = width < 90
        let slate = ListeningStyle.slate(scheme)
        return Button {
            wheelTarget = open ? nil : page
        } label: {
            HStack(spacing: small ? 3 : 8) {
                Text(playback.rate.displayLabel)
                    .font(.system(size: small ? 14 : width > 100 ? 15.7 : 15, weight: .semibold))
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.8)
                Image(systemName: "chevron.down")
                    .font(.system(size: small ? 10 : 12, weight: .bold))
                    .rotationEffect(.degrees(open ? 180 : 0))
            }
            .foregroundStyle(open ? Color.white : slate)
            .frame(width: width, height: small ? 39 : 44)
            .background(open ? slate : ListeningStyle.mist(scheme), in: Capsule())
            .frame(minHeight: 44)
            .contentShape(Capsule())
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.16), value: open)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(PlaybackRate.accessibilityLabel)
        .accessibilityValue(playback.rate.accessibilityValue)
        .accessibilityHint(open ? "Close speed controls and keep this speed" : "Show speed controls")
    }

    private func seek(_ time: Double, finished: Bool, fromBar: Bool = false) {
        if fromBar && finished {
            playback.seekOnTimeline(to: time, passage: &passage)
        } else {
            playback.scrub(to: time, finished: finished)
        }
        // An explicit jump should bring the playhead back after panning away.
        if finished { timeline.follow(to: playback.position, duration: playback.duration) }
    }

    private var landscapeCredits: String {
        if playback.preparing { return "Opening song…" }
        if let value = playback.reportedSpeed { return "MusicKit reports \(value.formatted())×" }
        return song.credits
    }
}
#endif
