import SwiftUI
import AVFoundation
import AVKit

extension View {
    @ViewBuilder
    func mediaTrimSheet<Item: Identifiable, Editor: View>(item: Binding<Item?>, onDismiss: (() -> Void)? = nil,
                                                         @ViewBuilder content: @escaping (Item) -> Editor) -> some View {
        if UIDevice.current.userInterfaceIdiom == .pad {
            fullScreenCover(item: item, onDismiss: onDismiss, content: content)
        } else {
            sheet(item: item, onDismiss: onDismiss, content: content)
        }
    }
}

struct TrimLayout {
    enum Arrangement { case audio, sideAudio, video, sideVideo, wideVideo }
    let size: CGSize
    let large: Bool
    let compact: Bool
    let tallClip: Bool
    let arrangement: Arrangement

    init(size: CGSize, videoAspect: CGFloat?) {
        self.size = size
        large = WideWindow.isRoomy(size)
        let landscape = size.width > size.height && size.width >= 540
        compact = landscape && !large
        tallClip = (videoAspect ?? 1) < 1
        if videoAspect == nil {
            arrangement = compact ? .sideAudio : .audio
        } else if compact || (landscape && tallClip) {
            arrangement = .sideVideo
        } else if landscape && size.width >= 920 {
            arrangement = .wideVideo
        } else {
            arrangement = .video
        }
    }
}

private struct TrimPreviewBounds: PreferenceKey {
    static var defaultValue: Anchor<CGRect>? { nil }
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        if let next = nextValue() { value = next }
    }
}

/// C-321: a trim of an audio recording is saved as AAC. For a lossless
/// recording that is a loss, so its trim is only ever a new copy and the
/// original is never replaced.
enum TrimLossless {
    static let note = "Trimming may reduce audio quality. Your lossless original will be kept."

    static func isLossless(_ format: AudioFormatID) -> Bool {
        [kAudioFormatLinearPCM, kAudioFormatAppleLossless, kAudioFormatFLAC].contains(format)
    }

    /// Whether any of the file's sound is lossless; nil when that cannot
    /// be read, and then Replace is not offered either.
    static func holdsLosslessSound(_ asset: AVAsset) async -> Bool? {
        guard let tracks = try? await asset.loadTracks(withMediaType: .audio), !tracks.isEmpty else { return nil }
        var formats: [AudioFormatID] = []
        for track in tracks {
            guard let descriptions = try? await track.load(.formatDescriptions) else { return nil }
            formats += descriptions.map { CMFormatDescriptionGetMediaSubType($0) }
        }
        return formats.isEmpty ? nil : formats.contains(where: isLossless)
    }

    /// Replace for an audio recording: only once its sound is known not to
    /// be lossless.
    static func canReplace(audioIsLossless: Bool?) -> Bool { audioIsLossless == false }
}

public struct MediaTrimView: View {
    public enum MediaType { case audio, video }

    public let assetURL: URL
    public let mediaType: MediaType
    public let onCancel: () -> Void
    public let onSaveAsNewAttachment: (URL, MediaType) -> Void
    public let onReplaceAttachment: (URL, URL, MediaType) -> Void
    /// C-241: opened from the too-large list, the trimmer only saves a
    /// copy (never replaces the original) and says what saving will do.
    public let copyOnly: Bool
    public let copyNote: String?

    /// A video being trimmed to share is going through Connected, which
    /// takes up to 1:15 (C-75, step 4).
    private var shareLength: TrimShareLength? {
        copyOnly && mediaType == .video ? .connectedVideo : nil
    }
    private var fitsShare: Bool { shareLength?.fits(model.selection.length) ?? true }
    /// C-321: a lossless recording's trim is a new copy only.
    private var losslessOriginal: Bool { mediaType == .audio && model.losslessSound == true }
    private var canReplace: Bool { mediaType == .video || TrimLossless.canReplace(audioIsLossless: model.losslessSound) }
    private var note: String? {
        shareLength?.note(length: model.selection.length) ?? copyNote
            ?? (losslessOriginal && !copyOnly ? TrimLossless.note : nil)
    }

    @StateObject private var model = Model()
    @Environment(\.colorScheme) private var colorScheme

    public init(assetURL: URL,
                mediaType: MediaType,
                onCancel: @escaping () -> Void,
                onSaveAsNewAttachment: @escaping (URL, MediaType) -> Void,
                onReplaceAttachment: @escaping (URL, URL, MediaType) -> Void,
                copyOnly: Bool = false,
                copyNote: String? = nil) {
        self.copyOnly = copyOnly
        self.copyNote = copyNote
        self.assetURL = assetURL
        self.mediaType = mediaType
        self.onCancel = onCancel
        self.onSaveAsNewAttachment = onSaveAsNewAttachment
        self.onReplaceAttachment = onReplaceAttachment
    }

    public var body: some View {
        GeometryReader { geo in
            let layout = TrimLayout(size: geo.size, videoAspect: mediaType == .video ? model.aspect : nil)
            let minimum: CGFloat = layout.compact ? 328 : 510
            let required = minimum + (note == nil ? 0 : 48)
            Group {
                if geo.size.height < required {
                    ScrollView {
                        editor(layout).frame(height: required)
                    }
                } else {
                    editor(layout)
                }
            }
            .interactiveDismissDisabled(layout.compact || model.isExporting)
            .disabled(model.isExporting)
            .overlay {
                if model.isExporting { ExportOverlay(progress: model.exportProgress) }
            }
        }
        .appBackground()
        .task(id: assetURL) { await model.load(url: assetURL, mediaType: mediaType, opening: shareLength?.opening) }
        .onDisappear { model.teardown() }
        .alert(item: $model.alert) { alert in
            Alert(title: Text(alert.title), message: Text(alert.message), dismissButton: .default(Text("OK")))
        }
    }

    private var slate: Color { ListeningStyle.slate(colorScheme) }
    private var green: Color { ListeningStyle.green(colorScheme) }

    private func editor(_ layout: TrimLayout) -> some View {
        VStack(spacing: 0) {
            header(layout)
            Group {
                switch layout.arrangement {
                case .audio: audio(layout)
                case .sideAudio: sideAudio(layout)
                case .video: video(layout)
                case .sideVideo: sideVideo(layout)
                case .wideVideo: wideVideo(layout)
                }
            }
            .disabled(model.duration <= 0)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Keep a single video surface attached while the controls change
        // layout. A new layer during rotation can lose the paused frame.
        .overlayPreferenceValue(TrimPreviewBounds.self) { bounds in
            if let bounds {
                GeometryReader { geo in
                    let box = geo[bounds]
                    picture(layout, in: box)
                }
            }
        }
    }

    private func header(_ layout: TrimLayout) -> some View {
        ZStack {
            Text(mediaType == .video ? "Trim Video" : "Trim Audio")
                .font(.system(size: layout.large ? 23 : 18, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            HStack {
                Button("Cancel", action: onCancel)
                    .font(.system(size: layout.large ? 21 : 17, weight: .medium))
                    .foregroundStyle(slate)
                    .frame(minHeight: 44)
                    .accessibilityHint("Close without trimming")
                Spacer()
                if mediaType == .video {
                    roundButton("rotate.right", size: layout.large ? 48 : 40, action: model.rotateVideoClockwise)
                        .accessibilityLabel("Rotate video")
                        .accessibilityHint("Rotate the exported video 90 degrees clockwise")
                }
            }
            .clearOfWindowControls()
        }
        .frame(height: layout.compact ? 44 : 51)
        .padding(.horizontal, layout.large ? 35 : layout.compact ? 8 : 20)
        .padding(.top, layout.large ? 4 : layout.compact ? 7 : 12)
    }

    // MARK: Audio

    private func audio(_ layout: TrimLayout) -> some View {
        let large = layout.large
        let portrait = layout.size.height > layout.size.width
        let short = layout.size.height < (large ? 740 : 675)
        let inset: CGFloat = large ? (portrait ? 52 : 90) : 23
        return VStack(spacing: 0) {
            Spacer(minLength: 8)
            clock(large ? (portrait ? 80 : 76) : 52)
                .padding(.bottom, short ? 22 : large && portrait ? 95 : 48)
            timeline(layout, height: large ? (portrait ? 206 : short ? 118 : 168) : short ? 96 : 126)
            readouts(layout)
                .padding(.top, short ? 17 : large && portrait ? 49 : 30)
            transport(layout)
                .padding(.top, short ? 24 : large && portrait ? 65 : 46)
            Spacer(minLength: 12)
            actions(layout)
                .frame(maxWidth: large ? (portrait ? 438 : 420) : .infinity)
        }
        .padding(.horizontal, inset)
        .padding(.bottom, short ? 6 : large ? (portrait ? 56 : 34) : 14)
    }

    private func sideAudio(_ layout: TrimLayout) -> some View {
        HStack(spacing: 30) {
            VStack(spacing: 0) {
                clock(37).padding(.bottom, 20)
                timeline(layout, height: 108)
                readouts(layout).padding(.top, 11)
            }
            .padding(.leading, 8)
            VStack(spacing: 34) {
                transport(layout)
                actions(layout)
            }
            .frame(width: min(294, layout.size.width * 0.42))
        }
        .padding(.horizontal, 10)
        .frame(maxHeight: .infinity)
    }

    // MARK: Video

    private func video(_ layout: TrimLayout) -> some View {
        let large = layout.large
        let tight = layout.tallClip || layout.size.height < 700 || note != nil
        let inset: CGFloat = large ? 52 : 23
        return VStack(spacing: 0) {
            pictureSpace
                .padding(.horizontal, large ? 22 : 8)
                .padding(.vertical, large ? 18 : tight ? 5 : 10)
            clock(large ? 35 : 22)
                .padding(.bottom, large ? 19 : tight ? 7 : 10)
            timeline(layout, height: large ? 92 : tight ? 52 : 62)
                .padding(.horizontal, inset)
            readouts(layout)
                .padding(.horizontal, inset)
                .padding(.top, large ? 23 : 12)
            transport(layout)
                .padding(.top, large ? 23 : tight ? 14 : 23)
            actions(layout)
                .frame(maxWidth: large ? 438 : .infinity)
                .padding(.horizontal, 22)
                .padding(.top, large || tight ? 20 : 27)
        }
        .padding(.bottom, large ? 10 : tight ? 0 : 14)
    }

    /// On a sideways phone, or for a vertical movie on a sideways iPad.
    private func sideVideo(_ layout: TrimLayout) -> some View {
        let large = layout.large
        let short = layout.size.height < (large ? 735 : 365) || note != nil
        let panel = large ? layout.size.width * 0.48 : min(324, layout.size.width * 0.45)
        return HStack(spacing: large ? layout.size.width * 0.04 : 25) {
            pictureSpace
                .padding(.vertical, large ? 18 : 5)
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                clock(large ? 62 : 20)
                    .padding(.bottom, large ? (short ? 23 : 60) : 6)
                timeline(layout, height: large ? (short ? 94 : 125) : short ? 46 : 59)
                    .padding(.horizontal, large ? 0 : 6)
                readouts(layout)
                    .padding(.horizontal, large ? 0 : 6)
                    .padding(.top, large ? 26 : short ? 6 : 11)
                Spacer(minLength: large ? 16 : 5)
                transport(layout)
                actions(layout)
                    .frame(maxWidth: large ? 400 : .infinity)
                    .padding(.top, large ? (short ? 20 : 51) : short ? 8 : 17)
            }
            .frame(width: panel)
        }
        .padding(.leading, large ? layout.size.width * 0.05 : 6)
        .padding(.trailing, large ? layout.size.width * 0.06 : 7)
        .padding(.bottom, large ? 32 : 3)
    }

    /// A horizontal movie on a sideways iPad keeps the entire middle of
    /// the screen for the picture and the full width for the time axis.
    private func wideVideo(_ layout: TrimLayout) -> some View {
        let inset: CGFloat = layout.size.width < 1040 ? 24 : 42
        let groupWidth = min(370, (layout.size.width - inset * 2) * 0.32)
        return VStack(spacing: 0) {
            pictureSpace.padding(.vertical, 10)
            clock(30).padding(.bottom, 14)
            HStack(spacing: 27) {
                scaleLabel(0, large: true)
                TrimTimeline(model: model, large: true).frame(height: 76)
                scaleLabel(model.duration, large: true)
            }
            HStack(spacing: 0) {
                readouts(layout).frame(width: groupWidth)
                Spacer(minLength: 0)
                transport(layout)
                Spacer(minLength: 0)
                actions(layout).frame(width: groupWidth)
            }
            .padding(.top, 33)
        }
        .padding(.horizontal, inset)
        .padding(.bottom, 6)
    }

    private var pictureSpace: some View {
        Color.clear.anchorPreference(key: TrimPreviewBounds.self, value: .bounds) { $0 }
    }

    @ViewBuilder
    private func picture(_ layout: TrimLayout, in box: CGRect) -> some View {
        if let player = model.player, model.duration > 0 {
            let w = min(box.width, box.height * model.aspect)
            let h = w / model.aspect
            VideoPlayer(player: player)
                .frame(width: model.turned ? h : w, height: model.turned ? w : h)
                .rotationEffect(.degrees(Double(model.videoRotationDegrees)))
                .frame(width: w, height: h)
                .clipShape(RoundedRectangle(cornerRadius: layout.large ? 22 : 15, style: .continuous))
                .position(x: box.midX, y: box.midY)
                .accessibilityHidden(true)
        } else {
            ProgressView().position(x: box.midX, y: box.midY)
        }
    }

    // MARK: Shared controls

    private func clock(_ size: CGFloat) -> some View {
        Text(TrimSelection.clock(model.scrubPosition))
            .font(.system(size: size, weight: .medium))
            .tracking(-size * 0.03)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }

    private func timeline(_ layout: TrimLayout, height: CGFloat) -> some View {
        VStack(spacing: layout.large ? 18 : 13) {
            TrimTimeline(model: model, large: layout.large)
                .frame(height: height)
            HStack {
                scaleLabel(0, large: layout.large)
                Spacer()
                scaleLabel(model.duration, large: layout.large)
            }
        }
    }

    private func scaleLabel(_ time: Double, large: Bool) -> some View {
        Text(TrimSelection.clock(time))
            .font(.system(size: large ? 18 : 13))
            .monospacedDigit()
            .foregroundStyle(.secondary)
    }

    private func readouts(_ layout: TrimLayout) -> some View {
        let size: CGFloat = layout.large ? (layout.arrangement == .wideVideo ? 21 : 23) : layout.compact ? 17 : 19
        func value(_ label: String, _ seconds: Double, _ alignment: HorizontalAlignment, _ active: Bool, tooLong: Bool = false) -> some View {
            VStack(alignment: alignment, spacing: 4) {
                Text(label)
                    .font(.system(size: layout.large ? 17 : 14, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(TrimSelection.clock(seconds, tenths: true))
                    .font(.system(size: size, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(tooLong ? Color.orange : active ? green : slate)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
            .accessibilityElement(children: .combine)
        }
        return HStack(spacing: 3) {
            value("Start", model.startTime, .leading, model.activeHandle == .start)
            value("Length", model.selection.length, .center, true, tooLong: !fitsShare)
            value("End", model.endTime, .trailing, model.activeHandle == .end)
        }
    }

    private func transport(_ layout: TrimLayout) -> some View {
        let small: CGFloat = layout.large ? 56 : 49
        let big: CGFloat = layout.large ? 70 : layout.compact ? 54 : 63
        let gap: CGFloat = layout.large ? 35 : layout.compact ? 26 : 32
        return HStack(spacing: gap) {
            roundButton("gobackward.10", size: small) { model.skip(-10) }
                .accessibilityLabel("Back 10 seconds")
            roundButton(model.isPlaying ? "pause.fill" : "play.fill", size: big, primary: true, action: model.togglePlayPause)
                .accessibilityLabel(model.isPlaying ? "Pause" : "Play")
                .accessibilityHint("Toggles playback")
            roundButton("goforward.10", size: small) { model.skip(10) }
                .accessibilityLabel("Forward 10 seconds")
        }
    }

    private func roundButton(_ symbol: String, size: CGFloat, primary: Bool = false,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * (primary ? 0.4 : 0.5), weight: .medium))
                .foregroundStyle(primary ? Color.white : slate)
                .offset(x: symbol == "play.fill" ? 1.5 : 0)
                .frame(width: size, height: size)
                .background(primary ? Theme.Colors.primaryAction : Theme.Colors.surface(colorScheme), in: Circle())
                .shadow(color: .black.opacity(0.11), radius: 6, y: 2)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
    }

    private func actions(_ layout: TrimLayout) -> some View {
        let height: CGFloat = layout.large ? 54 : layout.compact ? 44 : 48
        return VStack(spacing: 8) {
            if let note {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(fitsShare ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.orange))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: layout.large ? 16 : 13) {
                Button {
                    model.export(mode: .saveAsNew) { url in onSaveAsNewAttachment(url, mediaType) }
                } label: {
                    Text(copyOnly ? OversizedShareCopy.trimSave : "Save as new")
                        .frame(maxWidth: .infinity, minHeight: height)
                        .foregroundStyle(green)
                        .background(TrimTimeline.selectionFill(colorScheme), in: Capsule())
                        .contentShape(Capsule())
                }
                .accessibilityHint("Export a trimmed duplicate and keep the original")
                .disabled(!fitsShare)
                .opacity(fitsShare ? 1 : 0.45)

                if !copyOnly && !losslessOriginal {
                    Button {
                        model.export(mode: .replaceOriginal) { url in onReplaceAttachment(assetURL, url, mediaType) }
                    } label: {
                        Text("Replace")
                            .frame(maxWidth: .infinity, minHeight: height)
                            .foregroundStyle(slate)
                            .overlay(Capsule().strokeBorder(slate.opacity(0.45)))
                            .contentShape(Capsule())
                    }
                    .accessibilityLabel("Replace original")
                    .accessibilityHint("Overwrite the original with the trimmed version")
                    // Until the recording's sound has been read (C-321).
                    .disabled(!canReplace)
                    .opacity(canReplace ? 1 : 0.45)
                }
            }
            .font(.system(size: layout.large ? 19 : 16, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
        }
    }
}

private struct ExportOverlay: View {
    let progress: Double
    var body: some View {
        ZStack {
            Color.black.opacity(0.2).ignoresSafeArea()
            VStack(spacing: 12) {
                ProgressView(value: progress)
                Text("Exporting…")
                    .font(.callout)
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 12).fill(.regularMaterial))
        }
    }
}

// MARK: - View Model

extension MediaTrimView {
    final class Model: ObservableObject {
        @Published private(set) var selection = TrimSelection(duration: 0)
        @Published private(set) var activeHandle: TrimSelection.Part?
        @Published private(set) var isPlaying = false
        @Published private(set) var scrubPosition: Double = 0
        @Published private(set) var waveform: RecordingWaveform?
        @Published private(set) var loadingWaveform = true
        @Published private(set) var waveformFailed = false
        @Published private(set) var videoRotationDegrees = 0
        @Published private(set) var isExporting = false
        @Published private(set) var exportProgress: Double = 0
        /// C-321: whether an audio recording's sound is lossless; nil until
        /// it has been read, or if it cannot be.
        @Published private(set) var losslessSound: Bool?
        @Published var alert: ModelAlert?

        var duration: Double { selection.duration }
        var startTime: Double { selection.start }
        var endTime: Double { selection.end }
        var turned: Bool { videoRotationDegrees % 180 != 0 }
        var aspect: CGFloat { turned ? 1 / originalAspect : originalAspect }

        private var originalAspect: CGFloat = 16.0 / 9
        private var asset: AVAsset?
        private(set) var player: AVPlayer?
        private var timeObserver: Any?
        private var rateObserver: NSKeyValueObservation?
        private var loopObserver: Any?
        private var lastSeekTime: Date = .distantPast
        private var currentURL: URL?
        private var currentType: MediaTrimView.MediaType = .audio

        struct ModelAlert: Identifiable { let id = UUID(); let title: String; let message: String }

        // MARK: Lifecycle

        @MainActor
        func load(url: URL, mediaType: MediaType, opening: Double? = nil) async {
            teardown()
            currentURL = url
            currentType = mediaType
            videoRotationDegrees = 0
            originalAspect = 16.0 / 9
            loadingWaveform = true
            losslessSound = nil

            let asset = AVURLAsset(url: url)
            self.asset = asset
            let player = AVPlayer(playerItem: AVPlayerItem(asset: asset))
            self.player = player
            observeTime(player: player)

            do {
                var seconds = (try? await asset.load(.duration).seconds) ?? 0
                if !seconds.isFinite || seconds <= 0.01 {
                    try await Task.sleep(for: .milliseconds(250))
                    seconds = try await asset.load(.duration).seconds
                }
                guard seconds.isFinite, seconds > 0 else { throw AVError(.invalidSourceMedia) }
                var aspect: CGFloat = 16.0 / 9
                if mediaType == .video,
                   let track = try? await asset.loadTracks(withMediaType: .video).first,
                   let (size, transform) = try? await track.load(.naturalSize, .preferredTransform) {
                    let dimensions = size.applying(transform)
                    if dimensions.width != 0, dimensions.height != 0 {
                        aspect = abs(dimensions.width / dimensions.height)
                    }
                }
                let lossless = mediaType == .audio ? await TrimLossless.holdsLosslessSound(asset) : nil
                guard !Task.isCancelled, self.player === player else { return }
                originalAspect = aspect
                losslessSound = lossless
                selection = TrimSelection(duration: seconds, opening: opening)

                let peaks = try? await RecordingWaveform.local(url: url, duration: seconds, movieTimeline: mediaType == .video)
                guard !Task.isCancelled, self.player === player else { return }
                waveform = peaks
                // Silent movies still have a usable, flat time axis.
                waveformFailed = peaks == nil && mediaType == .audio
                loadingWaveform = false
            } catch {
                guard !Task.isCancelled, self.player === player else { return }
                loadingWaveform = false
                alert = ModelAlert(title: "Unable to load media", message: error.localizedDescription)
            }
        }

        func teardown() {
            pause()
            rateObserver?.invalidate()
            rateObserver = nil
            if let timeObserver { player?.removeTimeObserver(timeObserver) }
            if let loopObserver { NotificationCenter.default.removeObserver(loopObserver) }
            timeObserver = nil
            loopObserver = nil
            player = nil
            asset = nil
            waveform = nil
            waveformFailed = false
            selection = TrimSelection(duration: 0)
            activeHandle = nil
            scrubPosition = 0
            exportProgress = 0
            isExporting = false
        }

        // MARK: Playback

        private func observeTime(player: AVPlayer) {
            // The native video controls are still available on a picture
            // tap. Keep the transport in step with their Play and Pause.
            if currentType == .video {
                rateObserver = player.observe(\.rate, options: [.new]) { [weak self] player, _ in
                    DispatchQueue.main.async {
                        guard let self, self.player === player, self.duration > 0 else { return }
                        let playing = player.rate != 0
                        guard playing != self.isPlaying else { return }
                        let time = player.currentTime().seconds
                        // Reaching the trim boundary also sets rate to zero.
                        // The item-end notification below owns that restart.
                        if !playing && time >= self.endTime - 0.002 { return }
                        self.isPlaying = playing
                        if playing { self.prepareSelection(from: time) }
                    }
                }
            }
            let interval = CMTime(seconds: 0.05, preferredTimescale: 600)
            timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self, weak player] time in
                guard let self, let player, self.player === player, self.isPlaying, time.seconds.isFinite else { return }
                self.scrubPosition = min(self.endTime, max(self.startTime, time.seconds))
            }
            loopObserver = NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime, object: player.currentItem, queue: .main
            ) { [weak self, weak player] _ in
                guard let self, let player, self.player === player, self.isPlaying else { return }
                self.adjust(.playhead, to: self.startTime)
                player.play()
            }
        }

        func togglePlayPause() {
            if isPlaying { pause() } else { play() }
        }

        func pause() {
            isPlaying = false
            player?.pause()
        }

        func play() {
            guard let player, duration > 0 else { return }
            prepareSelection(from: scrubPosition)
            isPlaying = true
            player.play()
        }

        private func prepareSelection(from time: Double) {
            if time < startTime || time >= endTime { adjust(.playhead, to: startTime) }
            player?.currentItem?.forwardPlaybackEndTime = CMTime(seconds: endTime, preferredTimescale: 600)
        }

        func rotateVideoClockwise() {
            guard currentType == .video else { return }
            videoRotationDegrees = (videoRotationDegrees + 90) % 360
        }

        func skip(_ seconds: Double) {
            let target = scrubPosition + seconds
            adjust(.playhead, to: isPlaying && target >= endTime ? startTime : target)
        }

        func adjust(_ part: TrimSelection.Part, to time: Double, dragging: Bool = false) {
            guard duration > 0, time.isFinite else { return }
            let handle = dragging && part != .playhead ? part : nil
            if handle != activeHandle { activeHandle = handle }
            scrubPosition = selection.adjust(part, to: time)
            if part == .end { player?.currentItem?.forwardPlaybackEndTime = .invalid }
            // Keep the readout under the finger even if decoding a frame
            // takes longer. Always make the exact final seek on release.
            let now = Date()
            guard !dragging || now.timeIntervalSince(lastSeekTime) > 0.15 else { return }
            lastSeekTime = now
            let position = CMTime(seconds: scrubPosition, preferredTimescale: 600)
            player?.seek(to: position, toleranceBefore: .zero, toleranceAfter: .zero)
        }

        // MARK: Export
        enum ExportMode { case saveAsNew, replaceOriginal }

        func export(mode: ExportMode, completion: @escaping (URL) -> Void) {
            guard let asset else { return }
            // C-321: whatever the screen shows, a lossless original is never replaced.
            if mode == .replaceOriginal, currentType == .audio,
               !TrimLossless.canReplace(audioIsLossless: losslessSound) { return }
            isExporting = true
            exportProgress = 0

            let start = CMTime(seconds: startTime, preferredTimescale: 600)
            let end = CMTime(seconds: endTime, preferredTimescale: 600)
            let range = CMTimeRange(start: start, end: end)

            let fm = FileManager.default
            let tmpDir = fm.temporaryDirectory
            let ext = (currentType == .audio) ? "m4a" : "mp4"
            let tempURL = tmpDir.appendingPathComponent(UUID().uuidString).appendingPathExtension(ext)
            // Clean any pre-existing (unlikely)
            try? fm.removeItem(at: tempURL)
            let normalizedRotation = ((videoRotationDegrees % 360) + 360) % 360
            let shouldApplyVideoRotation = (currentType == .video && normalizedRotation != 0)

            // Choose preset. Rotation requires re-encoding because passthrough ignores video composition transforms.
            var preset = AVAssetExportPresetPassthrough
            if currentType == .audio {
                if !AVAssetExportSession.exportPresets(compatibleWith: asset).contains(preset) {
                    preset = AVAssetExportPresetAppleM4A
                }
            } else {
                let compatiblePresets = AVAssetExportSession.exportPresets(compatibleWith: asset)
                if shouldApplyVideoRotation || !compatiblePresets.contains(preset) {
                    let boundedFallbacks: [String] = [
                        AVAssetExportPresetHEVC1920x1080,
                        AVAssetExportPreset1920x1080,
                        AVAssetExportPreset1280x720,
                        AVAssetExportPresetMediumQuality
                    ]
                    if let chosen = boundedFallbacks.first(where: { compatiblePresets.contains($0) }) {
                        preset = chosen
                    } else if let chosen = compatiblePresets.first(where: { $0 != AVAssetExportPresetHighestQuality && $0 != AVAssetExportPresetPassthrough }) ?? compatiblePresets.first(where: { $0 != AVAssetExportPresetPassthrough }) {
                        // Last-resort fallback: choose the first compatible non-passthrough preset if possible.
                        preset = chosen
                    } else {
                        isExporting = false
                        alert = ModelAlert(title: "Export failed", message: "No compatible export preset available for this video.")
                        return
                    }
                }
            }

            guard let exporter = AVAssetExportSession(asset: asset, presetName: preset) else {
                isExporting = false
                alert = ModelAlert(title: "Export failed", message: "Unable to create export session")
                return
            }
            exporter.timeRange = range
            exporter.outputURL = tempURL
            exporter.shouldOptimizeForNetworkUse = true
            exporter.outputFileType = currentType == .audio ? .m4a : .mp4

            if shouldApplyVideoRotation {
                guard let composition = makeVideoRotationComposition(for: asset, rotationDegrees: normalizedRotation) else {
                    isExporting = false
                    alert = ModelAlert(title: "Export failed", message: "Unable to prepare video rotation.")
                    removeIfExists(tempURL)
                    return
                }
                exporter.videoComposition = composition
            }

            // Debug
            if let inputURL = currentURL {
                print("[Trim] inputURL=\(inputURL.path) size=\(fileSize(at: inputURL))")
            }
            print("[Trim] export tempURL=\(tempURL.path)")

            let timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] t in
                guard let self else { return }
                self.exportProgress = exporter.progress.isFinite ? Double(exporter.progress) : 0
                if !self.isExporting { t.invalidate() }
            }
            RunLoop.main.add(timer, forMode: .common)

            exporter.exportAsynchronously { [weak self] in
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.isExporting = false
                    timer.invalidate()

                    func finishWithCleanup(_ urlToReturn: URL?) {
                        // If returning nil (failure), remove temp
                        if urlToReturn == nil {
                            self.removeIfExists(tempURL)
                        }
                    }

                    switch exporter.status {
                    case .completed:
                        let exportedSize = self.fileSize(at: tempURL)
                        print("[Trim] export completed tempURL size=\(exportedSize)")

                        switch mode {
                        case .saveAsNew:
                            // Caller is expected to move this file into permanent storage and then delete the temp.
                            completion(tempURL)
                            // Do not delete temp here; caller owns it now.

                        case .replaceOriginal:
                            // The caller owns the export. For a saved entry it
                            // remains a draft until the entry save succeeds.
                            // Log before returning; also ensure that if caller fails, our temp is still cleaned by their path or Step-0A sweep.
                            let originalURL = self.currentURL
                            let originalSize = originalURL.map { self.fileSize(at: $0) } ?? 0
                            print("[Trim] replaceOriginal originalURL=\(originalURL?.path ?? "nil") size=\(originalSize)")

                            completion(tempURL)
                        }

                    case .failed, .cancelled:
                        print("[Trim] export \(exporter.status == .failed ? "failed" : "cancelled") error=\(exporter.error?.localizedDescription ?? "none")")
                        self.alert = ModelAlert(title: "Export failed", message: exporter.error?.localizedDescription ?? "Unknown error")
                        finishWithCleanup(nil)

                    default:
                        // Unknown state; cleanup temp to be safe
                        finishWithCleanup(nil)
                    }
                }
            }
        }

        private func makeVideoRotationComposition(for asset: AVAsset, rotationDegrees: Int) -> AVMutableVideoComposition? {
            guard let track = asset.tracks(withMediaType: .video).first else { return nil }

            let naturalSize = track.naturalSize
            let baseTransform = track.preferredTransform
            let baseRect = CGRect(origin: .zero, size: naturalSize).applying(baseTransform)
            let baseSize = CGSize(width: abs(baseRect.width), height: abs(baseRect.height))

            let radians = CGFloat(rotationDegrees) * .pi / 180
            let rotation = CGAffineTransform(rotationAngle: radians)
            let rotatedRect = CGRect(origin: .zero, size: baseSize).applying(rotation)
            let renderSize = CGSize(width: abs(rotatedRect.width), height: abs(rotatedRect.height))

            var transform = baseTransform
            transform = transform.concatenating(CGAffineTransform(translationX: -baseRect.minX, y: -baseRect.minY))
            transform = transform.concatenating(rotation)
            transform = transform.concatenating(CGAffineTransform(translationX: -rotatedRect.minX, y: -rotatedRect.minY))

            let instruction = AVMutableVideoCompositionInstruction()
            instruction.timeRange = CMTimeRange(start: .zero, duration: asset.duration)

            let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: track)
            layerInstruction.setTransform(transform, at: .zero)
            instruction.layerInstructions = [layerInstruction]

            let composition = AVMutableVideoComposition()
            composition.instructions = [instruction]
            composition.renderSize = renderSize
            composition.frameDuration = CMTime(value: 1, timescale: 30)

            return composition
        }

        private func fileSize(at url: URL) -> Int64 {
            let fm = FileManager.default
            if let attrs = try? fm.attributesOfItem(atPath: url.path), let size = attrs[.size] as? NSNumber {
                return size.int64Value
            }
            return 0
        }

        private func removeIfExists(_ url: URL) {
            let fm = FileManager.default
            if fm.fileExists(atPath: url.path) {
                try? fm.removeItem(at: url)
            }
        }
    }
}

// MARK: - Previews

struct MediaTrimView_Previews: PreviewProvider {
    static var previews: some View {
        VStack {
            MediaTrimView(assetURL: URL(fileURLWithPath: "/dev/null"), mediaType: .audio, onCancel: {}, onSaveAsNewAttachment: { _, _ in }, onReplaceAttachment: { _, _, _ in })
                .frame(height: 480)
            MediaTrimView(assetURL: URL(fileURLWithPath: "/dev/null"), mediaType: .video, onCancel: {}, onSaveAsNewAttachment: { _, _ in }, onReplaceAttachment: { _, _, _ in })
                .frame(height: 480)
        }
        .padding()
    }
}
