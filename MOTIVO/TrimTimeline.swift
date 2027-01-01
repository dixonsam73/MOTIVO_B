import SwiftUI

/// Keep the edit in the clip's own time. The labels round to tenths, but
/// neither laying out the waveform nor turning the device rounds the cut.
struct TrimSelection: Equatable {
    enum Part { case start, end, playhead }
    let duration: Double
    private(set) var start: Double = 0
    private(set) var end: Double
    var length: Double { end - start }

    /// `opening` is the length first selected, from the start, where the
    /// trimmer is opened to make something short enough to share.
    init(duration: Double, opening: Double? = nil) {
        self.duration = duration
        end = opening.map { min(duration, max(0.1, $0)) } ?? duration
    }

    mutating func adjust(_ part: Part, to seconds: Double) -> Double {
        switch part {
        case .start:
            start = max(0, min(end - 0.1, seconds))
            return start
        case .end:
            end = min(duration, max(start + 0.1, seconds))
            return end
        case .playhead:
            return min(end, max(start, seconds))
        }
    }

    static func clock(_ seconds: Double, tenths: Bool = false) -> String {
        let ticks = Int((seconds * (tenths ? 10 : 1)).rounded())
        let whole = tenths ? ticks / 10 : ticks
        let time = String(format: "%02d:%02d", whole / 60, whole % 60)
        return tenths ? "\(time).\(ticks % 10)" : time
    }
}

/// The length a trimmer works to when it is opened to share a video
/// through Connected: it opens on the encouraged length and will not save
/// a copy longer than the maximum, which would only be refused again.
struct TrimShareLength: Equatable {
    let opening: Double
    let maximum: Double

    static let connectedVideo = TrimShareLength(opening: VideoShareCopy.encouragedSeconds,
                                                maximum: VideoShareCopy.maximumSeconds)

    /// Judged as the Length readout shows it, to a tenth of a second, so a
    /// selection that reads 01:15.0 is never refused.
    func fits(_ length: Double) -> Bool {
        (length * 10).rounded() / 10 <= maximum
    }

    func note(length: Double) -> String {
        let limit = OversizedShareCopy.clock(maximum)
        return fits(length) ? "Connected videos can be up to \(limit). Only the trimmed copy will be shared."
                            : "Shorten this to \(limit) or less to share it."
    }
}

/// Preserve two distinct targets even if the selection is shorter than a bar.
struct TrimTrack {
    let width: CGFloat
    let selection: TrimSelection
    let grip: CGFloat

    func x(_ time: Double) -> CGFloat {
        selection.duration > 0 ? width * time / selection.duration : 0
    }

    var handles: ClosedRange<CGFloat> {
        let start = x(selection.start), end = x(selection.end)
        let shift = max(0, (grip + 2 - (end - start)) / 2)
        return (start - shift)...(end + shift)
    }

    func target(at x: CGFloat) -> TrimSelection.Part {
        let left = abs(x - handles.lowerBound), right = abs(x - handles.upperBound)
        if min(left, right) > 22 { return .playhead }
        return left <= right ? .start : .end
    }
}

struct TrimTimeline: View {
    @ObservedObject var model: MediaTrimView.Model
    let large: Bool
    @Environment(\.colorScheme) private var scheme
    @GestureState private var touching = false
    @State private var drag: Drag?

    private struct Drag {
        let part: TrimSelection.Part
        let origin: Double
        let resume: Bool
    }

    static func selectionFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.145, green: 0.247, blue: 0.204) :
            Color(red: 0.863, green: 0.914, blue: 0.878)
    }

    var body: some View {
        GeometryReader { geo in
            let height = geo.size.height
            let track = TrimTrack(width: geo.size.width, selection: model.selection, grip: large ? 19 : 15)
            let left = track.x(model.startTime), right = track.x(model.endTime)
            let cursor = track.x(model.scrubPosition)
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Self.selectionFill(scheme).opacity(0.88))
                    .frame(width: right - left)
                    .offset(x: left)
                PeakBars(waveform: model.waveform, slice: 0...1, wide: large,
                         playhead: cursor, trim: left...right)
                    .padding(.vertical, height * 0.07)
                    .accessibilityElement()
                    .accessibilityLabel("Playback position")
                    .accessibilityValue(TrimSelection.clock(model.scrubPosition, tenths: true))
                    .accessibilityAdjustableAction { direction in
                        model.skip(direction == .increment ? 1 : -1)
                    }

                if model.loadingWaveform {
                    ProgressView().accessibilityLabel("Loading waveform")
                        .frame(maxWidth: .infinity)
                } else if model.waveformFailed {
                    Text("Waveform unavailable")
                        .font(.footnote)
                        .padding(5)
                        .background(Theme.Colors.background(scheme))
                        .frame(maxWidth: .infinity)
                }

                let ink = scheme == .dark ? Color.white : Color(red: 0.13, green: 0.21, blue: 0.27)
                Capsule()
                    .fill(ink)
                    .stroke(Theme.Colors.background(scheme), lineWidth: 1)
                    .frame(width: large ? 4 : 3, height: height + 9)
                    .overlay(alignment: .bottom) {
                        Circle().fill(ink)
                            .stroke(Theme.Colors.background(scheme), lineWidth: 1)
                            .frame(width: large ? 12 : 9, height: large ? 12 : 9)
                            .offset(y: 4)
                    }
                    .position(x: cursor, y: height / 2)
                    .accessibilityHidden(true)
                handle(.start, at: track.handles.lowerBound, track: track, height: height)
                handle(.end, at: track.handles.upperBound, track: track, height: height)
            }
            .frame(width: track.width, height: height)
            .contentShape(Rectangle().inset(by: -12))
            .highPriorityGesture(gesture(track))
            .onChange(of: touching) { _, active in
                // A sheet or system gesture can cancel a drag without onEnded.
                if !active, let drag { finish(drag) }
            }
            .onDisappear {
                if let drag { finish(drag) }
            }
        }
        .disabled(model.duration <= 0)
    }

    private func handle(_ part: TrimSelection.Part, at x: CGFloat, track: TrimTrack, height: CGFloat) -> some View {
        let start = part == .start
        let time = start ? model.startTime : model.endTime
        let color = scheme == .dark ? Color(red: 0.35, green: 0.65, blue: 0.50) : Theme.Colors.primaryAction
        return RoundedRectangle(cornerRadius: large ? 8 : 6)
            .fill(color)
            .stroke(color.opacity(model.activeHandle == part ? 0.2 : 0), lineWidth: 8)
            .overlay {
                Capsule().fill(.white).frame(width: 3, height: large ? 29 : height < 80 ? 19 : 24)
            }
            .frame(width: track.grip, height: height + 2)
            .frame(width: 44)
            .position(x: x, y: height / 2)
            .accessibilityElement()
            .accessibilityLabel(start ? "Start Handle" : "End Handle")
            .accessibilityValue(TrimSelection.clock(time, tenths: true))
            .accessibilityAdjustableAction { direction in
                model.pause()
                model.adjust(part, to: time + (direction == .increment ? 0.1 : -0.1))
            }
    }

    private func gesture(_ track: TrimTrack) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($touching) { _, active, _ in active = true }
            .onChanged { value in
                if drag == nil {
                    let part = track.target(at: value.startLocation.x)
                    let origin = part == .start ? model.startTime : model.endTime
                    drag = Drag(part: part, origin: origin, resume: part == .playhead && model.isPlaying)
                    model.pause()
                }
                guard let drag, track.width > 0 else { return }
                let scale = model.duration / track.width
                let time = drag.part == .playhead ? value.location.x * scale : drag.origin + value.translation.width * scale
                model.adjust(drag.part, to: time, dragging: true)
            }
            .onEnded { _ in
                if let drag { finish(drag) }
            }
    }

    private func finish(_ drag: Drag) {
        self.drag = nil
        model.adjust(.playhead, to: model.scrubPosition)
        if drag.resume { model.play() }
    }
}
