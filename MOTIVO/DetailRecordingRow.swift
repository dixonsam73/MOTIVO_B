import AVFoundation
import SwiftUI

/// The disc controls this row. Everything else opens the full player.
struct DetailRecordingRow: View {
    let key: String
    let title: String
    @ObservedObject var playback: DetailAudioPlayback
    var file: URL? = nil
    var preview: String? = nil
    var shared = false
    var remoteURL: (@MainActor () async -> URL?)? = nil
    let open: () -> Void

    @State private var localPeaks: RecordingWaveform?
    @State private var localDuration: Double = 0
    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var horizontal
    @Environment(\.dynamicTypeSize) private var type

    private var roomy: Bool { horizontal == .regular }
    private var current: Bool { playback.selected == key }
    private var playing: Bool { current && playback.isPlaying }
    private var loading: Bool { playback.pending == key }
    private var slate: Color { ListeningStyle.slate(scheme) }
    private var paused: Color {
        scheme == .light ? Color(red: 0.55, green: 0.29, blue: 0.07) : Color(red: 1, green: 0.80, blue: 0.55)
    }
    private var accent: Color { playing ? ListeningStyle.green(scheme) : paused }

    var body: some View {
        let waveform = localPeaks ?? RecordingWaveform.fromFeed(preview)
        let length = current && playback.duration > 0 ? playback.duration : waveform?.duration ?? localDuration
        HStack(spacing: roomy ? 12 : 6) {
            Button {
                let local = file, fetch = remoteURL
                playback.toggle(key) {
                    if let local { return local }
                    return await fetch?()
                }
            } label: {
                disc.frame(width: 46, height: 54).contentShape(Rectangle())
            }
            .accessibilityLabel("\(loading ? "Cancel loading" : playing ? "Pause" : current ? "Resume" : "Play") \(title)")
            .accessibilityIdentifier("detail.play")
            .disabled(file == nil && remoteURL == nil)

            Button(action: open) {
                TimelineView(.periodic(from: .now, by: playing ? 0.1 : 3600)) { _ in
                    let position = current ? playback.position : 0
                    VStack(alignment: .leading, spacing: roomy ? 5 : 3) {
                        let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 7))
                        layout {
                            Text(title).font(roomy ? .body.weight(.medium) : .callout.weight(.medium))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .fixedSize(horizontal: false, vertical: true)
                            if shared {
                                Image(systemName: "eye").font(.footnote.weight(.medium))
                                    .foregroundStyle(EntryStyle.privacy).accessibilityLabel("Included in post")
                            }
                            if playback.failed == key {
                                Image(systemName: "exclamationmark.circle").foregroundStyle(.secondary)
                                    .accessibilityLabel("Unable to play recording")
                            } else if length > 0 || current {
                                HStack(spacing: 3) {
                                    if current {
                                        Text(Self.clock(position)).foregroundStyle(accent)
                                        if length > 0 { Text("/") }
                                    }
                                    if length > 0 { Text(Self.clock(length)) }
                                }
                                .foregroundStyle(.secondary)
                                .font(.footnote.monospacedDigit()).fixedSize()
                            }
                        }
                        GeometryReader { proxy in
                            let x = length > 0 ? min(1, position / length) * proxy.size.width : 0
                            PeakBars(waveform: waveform, slice: 0...1, wide: roomy, playhead: current ? x : nil,
                                     playedTint: playing ? ListeningStyle.green(scheme) : slate,
                                     remainingTint: scheme == .light ? Color(red: 0.51, green: 0.62, blue: 0.71) : nil)
                            if current {
                                Capsule().fill(.primary).frame(width: 2)
                                    .overlay(Capsule().stroke(Theme.Colors.surface(scheme), lineWidth: 0.8))
                                    .offset(x: x - 1)
                            }
                        }
                        .frame(height: roomy ? 28 : 23)
                    }
                }
                .padding(.vertical, 10)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("Open audio clip \(title)")
            .accessibilityHint("Opens the full player")
        }
        .buttonStyle(.plain)
        .frame(minHeight: roomy ? 85 : 71)
        .task(id: file) {
            localPeaks = nil
            localDuration = 0
            guard let file, file.isFileURL else { return }
            let length = (try? await AVURLAsset(url: file).load(.duration).seconds) ?? 0
            guard !Task.isCancelled else { return }
            if length.isFinite, length > 0 { localDuration = length }
            let peaks = try? await RecordingWaveform.local(url: file, duration: localDuration)
            guard !Task.isCancelled else { return }
            localPeaks = peaks
        }
        .task(id: playing && remoteURL != nil) {
            while playing && remoteURL != nil && !Task.isCancelled {
                playback.checkForFailure()
                try? await Task.sleep(for: .milliseconds(350))
            }
        }
    }

    private var disc: some View {
        let orange = scheme == .light ? TimerPanelStyle.reset.fill.color : Color(red: 0.34, green: 0.22, blue: 0.12)
        let fill = playing ? ListeningStyle.green(scheme) : current ? orange : ListeningStyle.mist(scheme)
        let ink = playing ? (scheme == .light ? Color.white : .black) : current ? paused : slate
        return Circle().fill(fill).frame(width: roomy ? 40 : 36, height: roomy ? 40 : 36)
            .overlay {
                if loading {
                    ProgressView().controlSize(.small)
                } else {
                    Image(systemName: playing ? "pause.fill" : "play.fill")
                        .font(.system(size: 15, weight: .medium)).foregroundStyle(ink)
                        .offset(x: playing ? 0 : 1)
                }
            }
    }

    static func clock(_ seconds: Double) -> String {
        let s = Int(exactly: max(0, seconds).rounded(.down)) ?? 0
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}
