import SwiftUI

/// One transport for the Feed. The row can disappear before its detail
/// appears, so ownership changes on the tap, not in either view's onAppear.
@MainActor
final class FeedPlayback {
    let audio = DetailAudioPlayback()
    private(set) var postID: UUID?
    private(set) var detailID: UUID?

    func select(_ post: UUID) {
        if postID != post {
            audio.stop()
            postID = post
        }
    }

    func openDetail(_ post: UUID, hasStrip: Bool) {
        guard hasStrip else { stop(); return }
        select(post)
        detailID = post
    }

    func returnToFeed() { detailID = nil }

    func leaveRow(_ post: UUID) {
        if postID == post && detailID == nil { stop() }
    }

    func stop() {
        postID = nil
        detailID = nil
        audio.stop()
    }
}

struct FeedRecordingStrip: View {
    typealias Ref = BackendSessionViewModel.BackendAttachmentRef
    let feed: FeedPlayback
    let postID: UUID
    let preview: Ref
    let attachments: [Ref]
    let count: Int
    let open: () -> Void
    @ObservedObject private var audio: DetailAudioPlayback
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var type

    init(feed: FeedPlayback, postID: UUID, preview: Ref, attachments: [Ref], count: Int, open: @escaping () -> Void) {
        self.feed = feed
        self.postID = postID
        self.preview = preview
        self.attachments = attachments
        self.count = count
        self.open = open
        self.audio = feed.audio
    }

    // If the listener changed takes in detail, show the one they brought
    // back. The starred preview remains the default when playback ends.
    private var recording: Ref {
        guard feed.postID == postID, let key = audio.selected ?? audio.pending ?? audio.failed else { return preview }
        return attachments.first { $0.kind == .audio && $0.playbackKey == key } ?? preview
    }

    var body: some View {
        let ref = recording
        let key = ref.playbackKey
        let title = ref.displayName ?? "Audio recording"
        let ours = feed.postID == postID
        let current = ours && audio.selected == key
        let pending = ours && audio.pending == key
        let playing = current && audio.isPlaying
        let tint = playing ? ListeningStyle.green(scheme) : current ? Color(red: 0.79, green: 0.46, blue: 0.17) : ListeningStyle.slate(scheme)
        let timeTint = playing ? tint : current ? Color(red: 0.61, green: 0.33, blue: 0.13) : Color.secondary
        let waveform = RecordingWaveform.fromFeed(ref.waveform)
        let verb = pending ? "Cancel loading" : playing ? "Pause" : current ? "Resume" : "Play"
        HStack(spacing: 7) {
            Button {
                feed.select(postID)
                audio.toggle(key) { await ref.playbackURL() }
            } label: {
                Circle().fill(current ? tint : ListeningStyle.mist(scheme))
                    .frame(width: 36, height: 36)
                    .overlay {
                        if pending {
                            ProgressView().controlSize(.small)
                        } else {
                            Image(systemName: playing ? "pause.fill" : "play.fill")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(current ? Color.white : tint)
                                .offset(x: playing ? 0 : 1)
                        }
                    }
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(verb) \(title)")
            .accessibilityIdentifier("feed.play")

            TimelineView(.periodic(from: .now, by: playing ? 0.1 : 3600)) { _ in
                let position = current ? audio.position : 0
                // Older posts may have no overview. The stream supplies its
                // duration after the first tick, without a separate download.
                let duration = current && audio.duration > 0 ? audio.duration : waveform?.duration ?? 0
                let length = DetailRecordingRow.clock(duration)
                let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 3))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 7))
                VStack(alignment: .leading, spacing: 3) {
                    // Keep the waveform's extended hit target out of the name.
                    Button(action: open) {
                        layout {
                            Text(title).font(.subheadline.weight(.medium)).lineLimit(type.isAccessibilitySize ? 2 : 1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            HStack(spacing: 7) {
                                if ours && audio.failed == key {
                                    Image(systemName: "exclamationmark.circle").accessibilityLabel("Unable to play recording")
                                } else if duration > 0 || current {
                                    let time = DetailRecordingRow.clock(position)
                                    Text(current ? (duration > 0 ? "\(time) / \(length)" : time) : length)
                                        .monospacedDigit().foregroundStyle(timeTint)
                                }
                                if count > 1 {
                                    Divider().frame(height: 13)
                                    HStack(spacing: 3) {
                                        Image(systemName: "paperclip")
                                        Text("\(count)").monospacedDigit()
                                    }
                                    .accessibilityElement(children: .ignore)
                                    .accessibilityLabel("\(count) attachments")
                                }
                            }
                            .font(.caption).foregroundStyle(.secondary).fixedSize()
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Opens the entry")
                    .accessibilityIdentifier("feed.recordingTitle")
                    GeometryReader { area in
                        let width = area.size.width
                        let x = duration > 0 ? min(1, position / duration) * width : 0
                        PeakBars(waveform: waveform, slice: 0...1, wide: true, playhead: x,
                                 playedTint: tint, remainingTint: Color(red: 0.51, green: 0.62, blue: 0.71))
                            .overlay(alignment: .leading) {
                                if waveform == nil && current {
                                    Capsule().fill(tint).frame(width: x, height: 3)
                                }
                            }
                            .insightScrub(width: width) { fraction, _ in
                                seek(ref, to: fraction * duration)
                            }
                    }
                    .frame(height: 21)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Seek \(title)")
                    .accessibilityValue("\(DetailRecordingRow.clock(position)) of \(length)")
                    .accessibilityAdjustableAction { direction in
                        seek(ref, to: min(duration, max(0, position + (direction == .increment ? 5 : -5))))
                    }
                }
            }
        }
        .padding(.leading, 5).padding(.trailing, 10).padding(.vertical, 8)
        .frame(maxWidth: UIDevice.current.userInterfaceIdiom == .pad ? 460 : .infinity)
        .background(EntryStyle.link.opacity(0.065), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("feed.recording")
        .task(id: playing) {
            while playing && !Task.isCancelled {
                audio.checkForFailure()
                try? await Task.sleep(for: .milliseconds(350))
            }
        }
    }

    private func seek(_ ref: Ref, to seconds: Double) {
        feed.select(postID)
        audio.playFeedRecording(ref.playbackKey, from: seconds) { await ref.playbackURL() }
    }
}

/// A tap opens only the selected shared video, using the normal read-only
/// viewer. Dismissing during signing cancels presentation of the result.
struct FeedVideoPlayer: View, Identifiable {
    let id = UUID()
    let ref: BackendSessionViewModel.BackendAttachmentRef
    @State private var url: URL?
    @State private var failed = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if let url {
            AttachmentViewerView(
                imageURLs: [], videoURLs: [url], audioURLs: [], startIndex: 0,
                videoKeys: [ref.playbackKey], videoTitlesByKey: ref.displayName.map { [ref.playbackKey: $0] } ?? [:],
                isReadOnly: true, canShare: false, listeningMode: .feed([:])
            )
            .environment(\.feedVideoToPlay, url)
        } else {
            NavigationStack {
                Group {
                    if failed { Text("Unable to load video.") }
                    else { ProgressView("Loading video…") }
                }
                .appBackground()
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                }
            }
            .task {
                let result = await ref.playbackURL()
                guard !Task.isCancelled else { return }
                url = result
                failed = result == nil
            }
        }
    }
}
