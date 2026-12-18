import AVFoundation
import SwiftUI

struct InsightRecordingCard: View {
    let pairs: [InsightRecordingPair]
    let range: StatsRange
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var type
    @State private var selected: InsightRecordingPair.Key?
    @StateObject private var playback = DetailAudioPlayback()
    @State private var cue: RecordingCue?

    var body: some View {
        if let pair = pairs.first(where: { $0.id == selected }) ?? pairs.first {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Then and now").font(.headline).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    Text(range == .week || range == .month ? "All time" :
                            pair.months == 1 ? "1 month apart" : "\(pair.months) months apart")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
                }
                pairing(pair.id)
                InsightRecordingRow(clip: pair.earlier, playback: playback, cue: $cue)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
                Divider()
                InsightRecordingRow(clip: pair.later, playback: playback, cue: $cue)
                    .padding(.top, 14)
                    .padding(.bottom, 2)
            }
            .cardSurface(padding: 17)
            .onChange(of: range) { stop() }
            .onChange(of: pair) { stop() }
            .onDisappear { stop() }
        }
    }

    private func stop() {
        playback.stop()
        cue = nil
    }

    private func pairing(_ key: InsightRecordingPair.Key) -> some View {
        let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 1))
            : AnyLayout(HStackLayout(spacing: 9))
        let tag = HStack(spacing: 6) {
            Image(systemName: "point.3.connected.trianglepath.dotted").accessibilityHidden(true)
            Text(key.thread).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            if pairs.count > 1 {
                Image(systemName: "chevron.down").font(.caption2.weight(.semibold)).accessibilityHidden(true)
            }
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(scheme == .light ? Color(red: 0.2, green: 0.365, blue: 0.27)
                                        : Color(red: 0.76, green: 0.88, blue: 0.79))
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(scheme == .light ? Color(red: 0.89, green: 0.93, blue: 0.91)
                                     : Color(red: 0.196, green: 0.28, blue: 0.23), in: Capsule())
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        return layout {
            if pairs.count > 1 {
                Menu {
                    ForEach(pairs) { pair in
                        Button {
                            selected = pair.id
                        } label: {
                            let title = pair.id.thread + " · " + pair.id.instrument
                            if pair.id == key { Label(title, systemImage: "checkmark") } else { Text(title) }
                        }
                    }
                } label: { tag }
                .buttonStyle(.plain)
                .accessibilityLabel("Recording thread, \(key.thread)")
            } else {
                tag
            }
            Text(key.instrument).font(.subheadline).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A waveform can be cued before the user starts either player.
private struct RecordingCue {
    let key: String
    let seconds: Double
}

private struct InsightRecordingRow: View {
    let clip: InsightRecordingPair.Clip
    @ObservedObject var playback: DetailAudioPlayback
    @Binding var cue: RecordingCue?
    @State private var waveform: RecordingWaveform?
    @State private var duration = 0.0
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var type

    private var current: Bool { playback.selected == clip.key }
    private var playing: Bool { current && playback.isPlaying }
    private var pending: Bool { playback.pending == clip.key }
    private var position: Double { current ? playback.position : cue?.key == clip.key ? cue?.seconds ?? 0 : 0 }
    private var length: Double { current && playback.duration > 0 ? playback.duration : duration }
    private var date: String { clip.date.formatted(.dateTime.day().month(.abbreviated).year()) }
    private var action: String { pending ? "Cancel loading" : playing ? "Pause" : current || position > 0 ? "Resume" : "Play" }
    private var ink: Color {
        if playing { return ListeningStyle.green(scheme) }
        if current || position > 0 {
            return scheme == .light ? Color(red: 0.65, green: 0.32, blue: 0.06) : Color(red: 1, green: 0.8, blue: 0.55)
        }
        return ListeningStyle.slate(scheme)
    }

    var body: some View {
        HStack(spacing: 8) {
            Button {
                let start = position < length ? position : 0
                cue = nil
                playback.toggle(clip.key, from: start) { clip.url }
            } label: {
                Circle().fill(ink.opacity(0.12)).frame(width: 38, height: 38)
                    .overlay {
                        if pending {
                            ProgressView().controlSize(.small)
                        } else {
                            Image(systemName: playing ? "pause.fill" : "play.fill")
                                .font(.system(size: 15, weight: .medium)).foregroundStyle(ink)
                                .offset(x: playing ? 0 : 1)
                        }
                    }
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(action) \(date)")

            TimelineView(.periodic(from: .now, by: playing ? 0.1 : 3600)) { _ in
                let time = position
                let total = DetailRecordingRow.clock(length)
                let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 3))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 6))
                VStack(spacing: 3) {
                    layout {
                        Text(date).font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if playback.failed == clip.key {
                            Image(systemName: "exclamationmark.circle").foregroundStyle(.secondary)
                                .accessibilityLabel("Unable to play recording")
                        } else if length > 0 {
                            Text(current || time > 0 ? "\(DetailRecordingRow.clock(time)) / \(total)" : total)
                                .font(.caption.monospacedDigit()).foregroundStyle(.secondary).fixedSize()
                        }
                    }
                    GeometryReader { area in
                        let x = length > 0 ? min(1, time / length) * area.size.width : 0
                        PeakBars(waveform: waveform, slice: 0...1, wide: true, playhead: x, playedTint: ink,
                                 remainingTint: scheme == .light ? Color(red: 0.51, green: 0.62, blue: 0.71) : nil)
                    }
                    .frame(height: 25)
                }
                .overlay {
                    GeometryReader { area in
                        Color.clear.insightScrub(width: area.size.width) { fraction, _ in seek(fraction * length) }
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Seek \(date)")
                .accessibilityValue(playback.failed == clip.key ? "Unable to play recording" :
                                     "\(DetailRecordingRow.clock(time)) of \(total)")
                .accessibilityAdjustableAction { direction in seek(time + (direction == .increment ? 5 : -5)) }
            }
        }
        .task(id: clip.url) {
            duration = 0
            waveform = nil
            guard let seconds = try? await AVURLAsset(url: clip.url).load(.duration).seconds,
                  !Task.isCancelled, seconds.isFinite, seconds > 0 else { return }
            duration = seconds
            let peaks = try? await RecordingWaveform.local(url: clip.url, duration: seconds)
            guard !Task.isCancelled else { return }
            waveform = peaks
        }
    }

    private func seek(_ seconds: Double) {
        guard length > 0 else { return }
        let seconds = min(length, max(0, seconds))
        if current && seconds < length {
            playback.seekLocal(clip.key, to: seconds)
        } else {
            if playback.selected != nil || playback.pending != nil || playback.failed != nil { playback.stop() }
            cue = RecordingCue(key: clip.key, seconds: seconds)
        }
    }
}
