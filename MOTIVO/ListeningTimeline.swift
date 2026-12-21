import SwiftUI

struct ListeningTimeline: View {
    let waveform: RecordingWaveform?
    let duration: Double
    let position: Double
    let zoomEnabled: Bool
    let wide: Bool
    let waveHeight: CGFloat
    @Binding var passage: AudioPassage
    @Binding var window: AudioWindow
    @Binding var pinch: AudioWindow.Pinch?
    let scrub: (Double, Bool) -> Void
    var compact = false
    var changeRulerZoom: (() -> Void)? = nil
    private var suspendedRuler: Bool { changeRulerZoom != nil && passage.isSuspended }
    // Video and the recorder already show time outside the waveform.
    private var barTop: CGFloat { compact ? max(6, (44 - waveHeight) / 2) : 48 }

    @State private var dragging: (point: AudioPassage.Point, original: Double)?
    @State private var touchStart: CGPoint?
    @State private var seekOrigin: Double?
    @Environment(\.colorScheme) private var scheme
    private var visible: ClosedRange<Double> { window.visible(duration) }
    private var span: Double { max(0.001, visible.upperBound - visible.lowerBound) }
    private var canZoom: Bool { zoomEnabled && duration > AudioWindow.minimumSpan }

    // MusicKit gives us seconds but no audio samples. Anchor the ticks to
    // the song clock so they stay put as the listener pans and zooms.
    private var timeRuler: some View {
        let start = visible.lowerBound
        let length = span
        let ink = ListeningStyle.slate(scheme)
        return Canvas { context, size in
            let step = [0.1, 0.2, 0.4, 1, 2, 5, 10, 20, 30, 60, 120].first {
                $0 * 50 >= length
            } ?? ceil(length / 30)
            let centre = size.height / 2
            let axis = CGRect(x: 0, y: centre - 1, width: size.width, height: 2)
            context.fill(Path(axis), with: .color(ink.opacity(0.45)))
            for tick in Int(start / step)...Int((start + length) / step) {
                let x = (Double(tick) * step - start) / length * size.width
                let major = tick.isMultiple(of: 5)
                let h = size.height * (major ? 0.64 : 0.24)
                let mark = CGRect(x: x, y: centre - h / 2, width: major ? 2 : 1, height: h)
                context.fill(Path(mark), with: .color(ink.opacity(major ? 0.85 : 0.5)))
            }
        }
    }

    private func fraction(_ time: Double) -> CGFloat {
        CGFloat((time - visible.lowerBound) / span)
    }

    private func time(_ x: CGFloat, _ width: CGFloat) -> Double {
        visible.lowerBound + min(1, max(0, x / max(1, width))) * span
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let scale = max(0.001, duration)
            let slice = visible.lowerBound / scale ... visible.upperBound / scale
            let a = passage.a.map { fraction($0) * w }
            let b = passage.b.map { fraction($0) * w }
            let x = min(1, max(0, fraction(position))) * w
            ZStack(alignment: .topLeading) {
                if let a, let b {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(suspendedRuler ? ListeningStyle.slate(scheme).opacity(0.115) :
                                ListeningStyle.green(scheme).opacity(passage.isSuspended ? 0.055 : 0.12))
                        .frame(width: max(0, min(b, w) - max(a, 0)), height: waveHeight + 10)
                        .offset(x: max(a, 0), y: barTop - 5)
                }
                Group {
                    if changeRulerZoom != nil {
                        timeRuler
                    } else {
                        PeakBars(waveform: waveform, slice: slice, wide: wide, playhead: x,
                                 a: passage.isSuspended ? nil : a, b: passage.isSuspended ? nil : b)
                    }
                }
                .frame(width: w, height: waveHeight).offset(y: barTop)
                if let a, (0...w).contains(a) {
                    marker(.a, at: a, other: b, width: w)
                }
                if let b, (0...w).contains(b) {
                    marker(.b, at: b, other: a, width: w)
                }
                Capsule().fill(Color.primary.opacity(0.88))
                    .frame(width: 2, height: waveHeight + (compact ? 7 : 16))
                    .background(Theme.Colors.surface(scheme), in: Capsule().inset(by: -1))
                    .position(x: x, y: barTop + waveHeight / 2)
                Circle().fill(scheme == .dark ? Color.white : Color(red: 0.14, green: 0.22, blue: 0.28))
                    .frame(width: 8, height: 8)
                    .overlay { Circle().stroke(Theme.Colors.surface(scheme), lineWidth: 1.2) }
                    .position(x: x, y: barTop + waveHeight + (compact ? 3 : 8))
            }
            .frame(width: w, height: compact ? waveHeight + barTop * 2 : waveHeight + 60, alignment: .topLeading)
            .contentShape(Rectangle())
            // The recorder and Feed respond immediately to one finger.
            .highPriorityGesture(DragGesture(minimumDistance: 0)
                .onChanged { if duration > 0 { scrub(time($0.location.x, w), false) } }
                .onEnded { if duration > 0 { scrub(time($0.location.x, w), true) } },
                isEnabled: !zoomEnabled)
            .highPriorityGesture(touches(w, a: a, b: b), isEnabled: zoomEnabled)
            .simultaneousGesture(SpatialTapGesture(count: 2).exclusively(before: SpatialTapGesture())
                .onEnded { tap in
                    switch tap {
                    case .first(let double) where canZoom:
                        if let changeRulerZoom { changeRulerZoom() }
                        else if window.detail == nil { window.zoom(around: time(double.location.x, w), duration: duration) }
                        else { window = AudioWindow() }
                    case .first(let single), .second(let single):
                        if duration > 0 { scrub(time(single.location.x, w), true) }
                    }
                }, isEnabled: zoomEnabled)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(changeRulerZoom == nil ? PlaybackAccessibility.scrubLabel : "Time ruler")
            .accessibilityValue(PlaybackAccessibility.scrubValue(elapsed: position, duration: duration))
            .accessibilityAdjustableAction { adjustment in
                scrub(max(0, min(duration, position + (adjustment == .increment ? 1 : -1))), true)
            }
            .accessibilityActions {
                if canZoom && window.detail == nil {
                    Button("Zoom in") { window.zoom(around: position, duration: duration) }
                }
                if let a = passage.a {
                    Button("Move start earlier") { passage.move(.a, to: a - 0.1, duration: duration) }
                    Button("Move start later") { passage.move(.a, to: a + 0.1, duration: duration) }
                }
                if let b = passage.b {
                    Button("Move end earlier") { passage.move(.b, to: b - 0.1, duration: duration) }
                    Button("Move end later") { passage.move(.b, to: b + 0.1, duration: duration) }
                }
            }

            if !compact {
                HStack {
                    Text(AudioWindow.timestamp(visible.lowerBound.rounded()))
                    Spacer()
                    Text(AudioWindow.timestamp(visible.upperBound.rounded()))
                }
                .font(.system(size: wide ? 15 : 13).monospacedDigit())
                .foregroundStyle(.secondary)
                .position(x: w / 2, y: waveHeight + (wide ? 82 : 73))
                .accessibilityHidden(true)
                if let changeRulerZoom {
                    Button(action: changeRulerZoom) {
                        Text("\(Int(span.rounded())) s")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(ListeningStyle.slate(scheme))
                            .frame(minWidth: 60, minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!canZoom)
                    .accessibilityLabel("Change ruler zoom")
                    .accessibilityValue("\(Int(span.rounded())) seconds")
                    .position(x: w / 2, y: waveHeight + 74)
                }
                if wide {
                    ForEach(ticks, id: \.self) { tick in
                        Text(AudioWindow.timestamp(tick))
                            .font(.system(size: 15).monospacedDigit())
                            .foregroundStyle(.secondary)
                            .position(x: fraction(tick) * w, y: waveHeight + 82)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
    }

    private var ticks: [Double] {
        let step = [1.0, 2, 5, 10, 15, 30, 60, 120, 240, 300, 600, 900, 1800, 3600]
            .first { $0 >= span / 5.5 } ?? span / 5
        return Array(stride(from: visible.lowerBound + step, to: visible.upperBound - span * 0.09, by: step))
    }

    private func badgeX(_ point: AudioPassage.Point, at x: CGFloat, other: CGFloat?, width: CGFloat) -> CGFloat {
        // Keep the two handles distinct, even for a short phrase in a long take.
        let gap: CGFloat = wide ? (duration >= 3600 ? 124 : 94) : 26
        let middle = min(width - gap, max(gap, (x + (other ?? x)) / 2))
        if let other, abs(x - other) < (compact ? 22 : gap * 1.5) {
            return middle + (point == .a ? -gap / 2 : gap / 2)
        }
        return compact ? x : min(width - gap / 2, max(gap / 2, x))
    }

    @ViewBuilder
    private func marker(_ point: AudioPassage.Point, at x: CGFloat, other: CGFloat?, width: CGFloat) -> some View {
        let first = point == .a
        let seconds = (first ? passage.a : passage.b) ?? 0
        let badge: CGFloat = wide ? (seconds >= 3600 ? 120 : 90) : 22
        let labelX = badgeX(point, at: x, other: other, width: width)
        if compact {
            // The time chips already identify A and B. Separate nearby knobs
            // while keeping each line over its exact position in the movie.
            let knob = other.map { abs(x - $0) < 22 } == true ? labelX : x
            ZStack(alignment: .topLeading) {
                Capsule().frame(width: 2, height: waveHeight + 6)
                    .position(x: x, y: barTop + waveHeight / 2)
                Circle().frame(width: 7, height: 7).position(x: knob, y: barTop - 3)
            }
            .foregroundStyle(ListeningStyle.green(scheme))
            .opacity(passage.isSuspended ? 0.65 : 1)
        } else {
            ZStack(alignment: .topLeading) {
                Capsule().fill(suspendedRuler ? ListeningStyle.slate(scheme) : ListeningStyle.green(scheme))
                    .frame(width: 2.4, height: waveHeight + 15)
                    .position(x: x, y: 46 + waveHeight / 2)
                HStack(spacing: 6) {
                    Text(first ? "A" : "B").font(.system(size: 13, weight: .bold))
                        .frame(width: 22, height: 22)
                        .background(Color.white.opacity(wide ? 0.16 : 0), in: RoundedRectangle(cornerRadius: 6))
                    if wide {
                        Text(AudioWindow.timestamp(seconds)).font(.system(size: 15, weight: .medium).monospacedDigit())
                    }
                }
                .foregroundStyle(.white)
                .frame(width: badge, height: wide ? 32 : 22)
                .background(suspendedRuler ? ListeningStyle.slate(scheme) : Theme.Colors.primaryAction,
                            in: RoundedRectangle(cornerRadius: wide ? 10 : 7))
                .position(x: labelX, y: wide ? 22 : 30)
            }
            .opacity(passage.isSuspended && !suspendedRuler ? 0.65 : 1)
        }
    }

    // Track both fingers together. A pinch never becomes a scrub when the
    // first finger lifts, and moving its midpoint keeps the same audio under it.
    private func touches(_ width: CGFloat, a: CGFloat?, b: CGFloat?) -> some Gesture {
        SpatialEventGesture()
            .onChanged { events in
                let active = events.filter { $0.phase == .active }
                if active.count >= 2, canZoom {
                    let p = active[0].location, q = active[1].location
                    let midpoint = (p.x + q.x) / (2 * max(width, 1))
                    let distance = hypot(p.x - q.x, p.y - q.y)
                    if pinch == nil {
                        if let seekOrigin { scrub(seekOrigin, true); self.seekOrigin = nil }
                        if let dragging {
                            passage.move(dragging.point, to: dragging.original, duration: duration)
                            passage.movingMarker = false
                            self.dragging = nil
                        }
                        pinch = AudioWindow.Pinch(visible: visible, midpoint: midpoint, distance: distance)
                    }
                    if let pinch {
                        window.magnify(pinch, midpoint: midpoint, distance: distance, duration: duration)
                    }
                    return
                }
                guard pinch == nil, let finger = active.first, duration > 0 else { return }
                let location = finger.location
                guard let start = touchStart else { touchStart = location; return }
                let delta = location.x - start.x
                if seekOrigin == nil && dragging == nil {
                    guard abs(delta) > 4 else { return }
                    let flag = start.y <= (compact ? barTop + 5 : 45)
                    let radius: CGFloat = flag ? (wide ? 62 : 22) : 9
                    func distance(_ point: AudioPassage.Point, _ x: CGFloat?, _ other: CGFloat?) -> CGFloat {
                        guard let x, (0...width).contains(x) else { return .infinity }
                        return abs((flag ? badgeX(point, at: x, other: other, width: width) : x) - start.x)
                    }
                    let da = distance(.a, a, b), db = distance(.b, b, a)
                    if min(da, db) <= radius, let origin = da < db ? passage.a : passage.b {
                        dragging = (da < db ? .a : .b, origin)
                    } else { seekOrigin = position }
                }
                if let dragging {
                    var preview = passage
                    preview.movingMarker = true
                    preview.move(dragging.point, to: dragging.original + delta / max(1, width) * span, duration: duration)
                    passage = preview
                } else { scrub(time(location.x, width), false) }
            }
            .onEnded { events in
                if let seekOrigin {
                    let end = events.first { $0.phase == .ended }
                    scrub(end.map { time($0.location.x, width) } ?? seekOrigin, true)
                }
                touchStart = nil
                if dragging != nil { passage.movingMarker = false }
                dragging = nil
                seekOrigin = nil
                pinch = nil
            }
    }
}

/// Re-bin only when the take, scale or view width changes. A playhead tick
/// draws a few hundred columns without scanning the source samples.
struct PeakBars: View {
    let waveform: RecordingWaveform?
    let slice: ClosedRange<Double>
    let wide: Bool
    var playhead: CGFloat? = nil
    var a: CGFloat? = nil
    var b: CGFloat? = nil
    var trim: ClosedRange<CGFloat>? = nil
    var playedTint: Color? = nil
    var remainingTint: Color? = nil
    @State private var bars: [UInt8] = []
    @Environment(\.colorScheme) private var scheme

    private struct Input: Equatable {
        let waveform: RecordingWaveform?
        let count: Int
        let slice: ClosedRange<Double>
    }

    var body: some View {
        GeometryReader { geo in
            let pitch: CGFloat = wide ? 3.1 : 2.37
            let count = max(1, Int(geo.size.width / pitch))
            // Read state while building the Canvas. Its renderer can run after
            // the view update, including the very first frame of the overview.
            Canvas { [bars] context, size in
                let played = playedTint ?? ListeningStyle.slate(scheme)
                let remaining = remainingTint ?? (scheme == .dark ? Color.white.opacity(0.32) : Color(red: 0.63, green: 0.69, blue: 0.74))
                if bars.isEmpty || wide {
                    let axis = CGRect(x: 0, y: size.height / 2, width: size.width, height: bars.isEmpty ? 3 : 1)
                    context.fill(Path(axis), with: .color(remaining.opacity(0.65)))
                }
                let step = size.width / CGFloat(max(1, bars.count))
                let thickness = step * (wide ? 0.71 : 0.82)
                for (i, level) in bars.enumerated() {
                    let x = (CGFloat(i) + 0.5) * step
                    let seen = x < (playhead ?? 0)
                    var color = seen ? played : remaining
                    if let a, let b {
                        color = x < a || x > b ? remaining :
                            ListeningStyle.green(scheme).opacity(seen ? 1 : 0.74)
                    } else if let trim, !trim.contains(x) {
                        color = remaining.opacity(0.46)
                    }
                    let height = max(3, size.height * CGFloat(level) / 255)
                    let rect = CGRect(x: x - thickness / 2, y: (size.height - height) / 2,
                                      width: thickness, height: height)
                    context.fill(Path(roundedRect: rect, cornerRadius: thickness / 2), with: .color(color))
                }
            }
            .onChange(of: Input(waveform: waveform, count: count, slice: slice), initial: true) { _, input in
                bars = input.waveform?.bars(count: input.count, in: input.slice) ?? []
            }
        }
    }
}

struct RecordingOverview: View {
    let waveform: RecordingWaveform?
    let duration: Double
    let wide: Bool
    @Binding var window: AudioWindow
    let scrub: (Double, Bool) -> Void

    var body: some View {
        HStack(spacing: wide ? 36 : 14) {
            GeometryReader { geo in
                let width = geo.size.width
                PeakBars(waveform: waveform, slice: 0...1, wide: false)
                    .frame(height: wide ? 31 : 22)
                    .overlay(alignment: .leading) {
                        if let detail = window.detail, duration > 0 {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Theme.Colors.accent.opacity(0.15))
                                .stroke(Theme.Colors.accent)
                                .frame(width: width * (detail.upperBound - detail.lowerBound) / duration, height: wide ? 42 : 32)
                                .offset(x: width * detail.lowerBound / duration)
                        }
                    }
                    .frame(height: geo.size.height)
                    .contentShape(Rectangle())
                    .highPriorityGesture(DragGesture(minimumDistance: 0)
                        .onChanged {
                            let t = min(1, max(0, $0.location.x / max(1, width))) * duration
                            window.centre(on: t, duration: duration)
                            scrub(t, false)
                        }
                        .onEnded { scrub(min(1, max(0, $0.location.x / max(1, width))) * duration, true) })
            }
            FullTakeButton(window: $window, wide: wide)
        }
    }
}

private struct FullTakeButton: View {
    @Binding var window: AudioWindow
    let wide: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button { window = AudioWindow() } label: {
            Label("Full take", systemImage: "arrow.up.left.and.arrow.down.right")
                .font(.system(size: wide ? 15 : 13, weight: .medium))
                .foregroundStyle(ListeningStyle.slate(scheme))
                .padding(.horizontal, wide ? 17 : 12)
                .frame(height: wide ? 42 : 31)
                .background(ListeningStyle.mist(scheme), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}
