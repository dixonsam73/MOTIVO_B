#if DEBUG && !SYNCTEST
import SwiftUI

extension AudioWindow {
    static func practiceTime(_ time: Double) -> String {
        let tenths = Int(max(0, time) * 10 + 0.000001)
        return timestamp(Double(tenths / 10)) + ".\(tenths % 10)"
    }
}

/// Scrolling and zooming change only the time in view. Keep that view
/// steady across playback updates, even when a loop wraps under it.
struct MusicTimeline {
    static let minimumSpan = 2.0
    private(set) var window = AudioWindow()
    private var start: CGPoint?
    private var panCentre: Double?
    private var detached = false
    private var pinch: AudioWindow.Pinch?
    private(set) var edit: Edit?
    private(set) var consumedTap = false

    struct Edit: Equatable {
        let point: AudioPassage.Point
        let time: Double
    }

    func preview(_ passage: AudioPassage, duration: Double) -> AudioPassage {
        guard let edit else { return passage }
        var result = passage
        result.move(edit.point, to: edit.time, duration: duration)
        return result
    }

    var touching: Bool { start != nil || pinch != nil }
    var inspecting: Bool { pinch != nil || panCentre != nil }
    var zoomed: Bool { window.detail != nil }

    enum Zoom: Hashable {
        case song, seconds(Int), fit
        static let presets = [60, 20, 10, 5]
    }

    var spanLabel: String {
        guard let detail = window.detail else { return "Song" }
        let span = detail.upperBound - detail.lowerBound
        return span.formatted(.number.precision(.fractionLength(0...1))) + " s"
    }

    private static func fitted(_ loop: Range<Double>, duration: Double) -> AudioWindow {
        let length = loop.upperBound - loop.lowerBound
        // Leave 8% on each side and round up to a visible tenth of a second.
        let span = max(minimumSpan, ceil(length * 10 / 0.84 - 0.00001) / 10)
        var window = AudioWindow()
        window.zoom(around: loop.lowerBound + length / 2, duration: duration, span: span)
        return window
    }

    func selection(loop: Range<Double>?, duration: Double) -> Zoom? {
        guard let detail = window.detail else { return .song }
        if let loop, window == Self.fitted(loop, duration: duration) { return .fit }
        let span = detail.upperBound - detail.lowerBound
        return Zoom.presets.first { abs(Double($0) - span) < 0.001 }.map(Zoom.seconds)
    }

    mutating func select(_ zoom: Zoom, at position: Double, loop: Range<Double>?, duration: Double) {
        switch zoom {
        case .song:
            window = AudioWindow()
        case .fit:
            guard let loop else { return }
            window = Self.fitted(loop, duration: duration)
        case .seconds(let seconds):
            let span = Double(seconds)
            var centre = position
            if detached, let detail = window.detail {
                centre = (detail.lowerBound + detail.upperBound) / 2
            } else if let loop, loop.contains(position), loop.upperBound - loop.lowerBound < span {
                centre = (loop.lowerBound + loop.upperBound) / 2
            }
            window.zoom(around: centre, duration: duration, span: span)
            detached = detached && zoomed
            return
        }
        detached = false
    }

    mutating func open(at position: Double, duration: Double) {
        detached = false
        window.zoom(around: position, duration: duration, span: 10)
    }

    mutating func toggleZoom(at position: Double, loop: Range<Double>?, duration: Double) {
        let target: Zoom = zoomed ? .song : (loop == nil ? .seconds(10) : .fit)
        select(target, at: position, loop: loop, duration: duration)
    }

    mutating func update(from old: AudioPassage, to next: AudioPassage, position: Double, duration: Double) {
        if old.isOpen != next.isOpen {
            self = MusicTimeline()
            if next.isOpen { open(at: position, duration: duration) }
        }
        // Only the first B fits the passage. Edits and resuming keep the chosen scale.
        if old.b == nil, let loop = next.range {
            select(.fit, at: position, loop: loop, duration: duration)
        } else if old.isSuspended, let loop = next.repeatingRange {
            follow(to: loop.lowerBound, duration: duration)
        }
    }

    mutating func follow(from previous: Double? = nil, to time: Double, duration: Double) {
        if let previous {
            guard !touching, !detached, window.detail?.contains(previous) == true else { return }
        } else {
            detached = false
        }
        window.follow(time, duration: duration)
    }

    /// The flags can move apart, but the stems stay at the actual times.
    struct Scale {
        let visible: ClosedRange<Double>
        let width: CGFloat
        var span: Double { max(0.001, visible.upperBound - visible.lowerBound) }

        func x(_ time: Double) -> CGFloat { (time - visible.lowerBound) / span * width }

        func time(_ x: CGFloat) -> Double {
            visible.lowerBound + min(1, max(0, x / max(1, width))) * span
        }

        func handle(_ point: AudioPassage.Point, in passage: AudioPassage) -> CGFloat? {
            guard let time = point == .a ? passage.a : passage.b, visible.contains(time) else { return nil }
            if let a = passage.a, let b = passage.b, visible.contains(a), visible.contains(b), x(b) - x(a) < 44 {
                let mid = min(width - 22, max(22, (x(a) + x(b)) / 2))
                return mid + (point == .a ? -22 : 22)
            }
            return x(time)
        }

        func marker(at location: CGPoint, in passage: AudioPassage) -> AudioPassage.Point? {
            guard (0...44).contains(location.y) else { return nil }
            for point in [AudioPassage.Point.a, .b] {
                if let centre = handle(point, in: passage), abs(centre - location.x) <= 22 {
                    return point
                }
            }
            return nil
        }

        /// Integer tenths keep marks aligned to song time at fractional zooms.
        func divisions(editing: Bool) -> (major: Int, half: Int, minor: Int) {
            let steps = [1, 2, 5, 10, 20, 50, 100, 150, 300, 600, 1200, 3000, 6000]
            let pitch = Double(max(1, width)) / (span * 10)
            let major = steps.first { Double($0) * pitch >= 33 } ?? Int(ceil(33 / pitch))
            let half = steps.first { Double($0) * pitch >= 10 && major.isMultiple(of: $0) } ?? major
            let minor = editing ? steps.first { Double($0) * pitch >= 4.5 && half.isMultiple(of: $0) } : nil
            return (major, half, minor ?? half)
        }
    }

    mutating func move(_ finger: CGPoint, second: CGPoint?, width: CGFloat,
                       duration: Double, passage: AudioPassage) {
        guard width > 0, duration > 0 else { return }
        if !touching { start = finger; consumedTap = false }
        let scale = Scale(visible: window.visible(duration), width: width)
        if let second {
            edit = nil
            consumedTap = true
            let midpoint = (finger.x + second.x) / (2 * width)
            let distance = max(5, hypot(finger.x - second.x, finger.y - second.y))
            let initial = pinch ?? AudioWindow.Pinch(visible: scale.visible, midpoint: midpoint, distance: distance)
            pinch = initial
            window.magnify(initial, midpoint: midpoint, distance: distance, duration: duration,
                           minimumSpan: Self.minimumSpan)
            detached = zoomed
            return
        }
        // The last finger to lift after a pinch must not start another edit.
        guard pinch == nil, let start else { return }
        let delta = finger.x - start.x
        guard hypot(delta, finger.y - start.y) >= 4 || consumedTap else { return }
        consumedTap = true
        if panCentre == nil, let point = scale.marker(at: start, in: passage),
           let original = point == .a ? passage.a : passage.b {
            var preview = passage
            let time = min(scale.visible.upperBound, max(scale.visible.lowerBound, original + delta / width * scale.span))
            preview.move(point, to: time, duration: duration)
            edit = Edit(point: point, time: (point == .a ? preview.a : preview.b) ?? original)
        } else {
            // Resolve every move against the original window, not the last frame.
            let centre = panCentre ?? (scale.visible.lowerBound + scale.visible.upperBound) / 2
            panCentre = centre
            window.centre(on: centre - delta / width * scale.span, duration: duration)
            detached = zoomed
        }
    }

    @discardableResult
    mutating func finish() -> Edit? {
        defer { start = nil; panCentre = nil; pinch = nil; edit = nil }
        return edit
    }
}

struct MusicZoomMenu: View {
    @Binding var timeline: MusicTimeline
    // Changing the menu's inputs on every clock tick can invalidate its
    // actions while it's open. Read the playhead only when a choice is made.
    let playback: MusicPractice
    let loop: Range<Double>?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Menu {
            option(.song, "Whole song")
            ForEach(MusicTimeline.Zoom.presets, id: \.self) { seconds in
                option(.seconds(seconds), "\(seconds) seconds")
                    .disabled(Double(seconds) >= playback.duration)
            }
            Divider()
            option(.fit, "Fit loop").disabled(loop == nil)
        } label: {
            HStack(spacing: 6) {
                Text(timeline.spanLabel).monospacedDigit()
                Image(systemName: "chevron.down").font(.system(size: 11, weight: .semibold))
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(ListeningStyle.slate(scheme))
            .padding(.horizontal, 10)
            .frame(minWidth: 74, minHeight: 30)
            .background(ListeningStyle.mist(scheme), in: Capsule())
            .frame(minWidth: 80, minHeight: 44)
            .contentShape(Rectangle())
        }
        .menuIndicator(.hidden)
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityLabel("Timeline zoom")
        .accessibilityValue(timeline.zoomed ? timeline.spanLabel : "Whole song")
    }

    func select(_ zoom: MusicTimeline.Zoom) {
        timeline.select(zoom, at: playback.position, loop: loop, duration: playback.duration)
    }

    private func option(_ zoom: MusicTimeline.Zoom, _ title: String) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.375)) { select(zoom) }
        } label: {
            if zoom == timeline.selection(loop: loop, duration: playback.duration) {
                Label(title, systemImage: "checkmark")
            } else if zoom == .fit {
                Label(title, systemImage: "arrow.left.and.right")
            } else {
                Text(title)
            }
        }
    }
}

/// Keep the gesture surface independent of the width of the visible line.
/// The flags and stems are drawn with the line at y = 48.
struct MusicTouchArea {
    let side: CGFloat
    let above: CGFloat
    let below: CGFloat

    var height: CGFloat { above + below }

    func local(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x - side, y: point.y - above + 48)
    }
}

struct MusicTimeBar: View {
    let area: MusicTouchArea
    let duration: Double
    let position: Double
    @Binding var passage: AudioPassage
    @Binding var timeline: MusicTimeline
    let scrub: (Double, Bool) -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var ink: Color { ListeningStyle.slate(scheme) }
    private var tint: Color { passage.isSuspended ? ink : ListeningStyle.green(scheme) }
    private var visible: ClosedRange<Double> { timeline.window.visible(duration) }

    var body: some View {
        GeometryReader { proxy in
            let w = max(1, proxy.size.width - 2 * area.side)
            let scale = MusicTimeline.Scale(visible: visible, width: w)
            let preview = timeline.preview(passage, duration: duration)
            let x = scale.x(position)
            ZStack(alignment: .topLeading) {
                Capsule().fill(Color(red: 0.835, green: 0.843, blue: 0.835))
                    .frame(width: w, height: 4.4).position(x: w / 2, y: 48)
                let played = min(w, max(0, x))
                Capsule().fill(ink).frame(width: played, height: 4.4)
                    .position(x: played / 2, y: 48)
                if passage.isOpen {
                    if timeline.zoomed { divisions(scale) }
                    if let range = preview.range {
                        let left = max(0, scale.x(range.lowerBound))
                        let right = min(w, scale.x(range.upperBound))
                        if right > left {
                            RoundedRectangle(cornerRadius: 2).fill(tint)
                                .frame(width: max(1, right - left), height: 6.2)
                                .background(tint.opacity(0.10), in: Capsule().inset(by: -3.4))
                                .position(x: (left + right) / 2, y: 48)
                        }
                    }
                    flag(.a, on: scale, passage: preview)
                    flag(.b, on: scale, passage: preview)
                }
                if visible.contains(position) {
                    Circle().fill(ink).frame(width: 11, height: 11)
                        .background(.white, in: Circle().inset(by: -1.2))
                        .position(x: x, y: 48)
                }
                HStack {
                    Text(label(passage.isOpen ? visible.lowerBound : position, scale: scale))
                    Spacer()
                    Text(label(visible.upperBound, scale: scale))
                }
                .font(.system(size: 13.5).monospacedDigit())
                .foregroundStyle(.secondary)
                .position(x: w / 2, y: passage.isOpen ? 81 : 71)
            }
            .frame(width: w, height: 96)
            .position(x: proxy.size.width / 2, y: area.above)
            .allowsHitTesting(false)

            Color.clear.contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { if duration > 0 { scrub(scale.time(area.local($0.location).x), false) } }
                    .onEnded { if duration > 0 { scrub(scale.time(area.local($0.location).x), true) } },
                    isEnabled: !passage.isOpen)
                .gesture(touches(width: w), isEnabled: passage.isOpen)
                .simultaneousGesture(taps(scale), isEnabled: passage.isOpen)
                .onChange(of: proxy.size) { _, _ in timeline.finish() }
        }
        .frame(height: area.height)
        .onDisappear { timeline.finish() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(PlaybackAccessibility.scrubLabel)
        .accessibilityValue(PlaybackAccessibility.scrubValue(elapsed: position, duration: duration))
        .accessibilityAdjustableAction { direction in
            scrub(min(duration, max(0, position + (direction == .increment ? 1 : -1))), true)
        }
        .accessibilityActions {
            if passage.isOpen && duration > MusicTimeline.minimumSpan {
                Button(timeline.zoomed ? "Show whole song" : "Zoom in") { toggleZoom() }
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
    }

    private func label(_ time: Double, scale: MusicTimeline.Scale) -> String {
        let precise = scale.span < 9.999 || (timeline.inspecting && scale.span <= 60)
        return precise ? AudioWindow.practiceTime(time) : AudioWindow.timestamp(time)
    }

    private func divisions(_ scale: MusicTimeline.Scale) -> some View {
        let steps = scale.divisions(editing: timeline.edit != nil)
        let first = Int(ceil((scale.visible.lowerBound * 10 - 0.00001) / Double(steps.minor))) * steps.minor
        let last = Int(scale.visible.upperBound * 10 + 0.00001)
        let slate = ink
        return Canvas { context, _ in
            for tick in stride(from: first, through: last, by: steps.minor) {
                let major = tick.isMultiple(of: steps.major)
                let half = tick.isMultiple(of: steps.half)
                let x = scale.x(Double(tick) / 10)
                let width: CGFloat = major ? 1.35 : 1
                let rect = CGRect(x: x - width / 2, y: 0, width: width, height: major ? 7 : half ? 4 : 3)
                context.fill(Path(roundedRect: rect, cornerRadius: 1),
                             with: .color(slate.opacity(major ? 0.48 : half ? 0.35 : 0.22)))
            }
        }
        .frame(width: scale.width, height: 8).offset(y: 57)
    }

    @ViewBuilder
    private func flag(_ point: AudioPassage.Point, on scale: MusicTimeline.Scale, passage: AudioPassage) -> some View {
        if let handle = scale.handle(point, in: passage), let time = point == .a ? passage.a : passage.b {
            let x = scale.x(time)
            let moving = timeline.edit?.point == point
            Capsule().fill(tint).frame(width: 2, height: 27).position(x: x, y: 35.5)
            Capsule().fill(tint).frame(width: abs(handle - x) + 1, height: 2)
                .position(x: (handle + x) / 2, y: 23)
            Text(point == .a ? "A" : "B").font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(.white).frame(width: 24, height: 23)
                .background(tint, in: RoundedRectangle(cornerRadius: 7))
                .scaleEffect(moving ? 1.1 : 1)
                .position(x: handle, y: moving ? 18 : 22)
        }
    }

    private func toggleZoom() {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.375)) {
            timeline.toggleZoom(at: position, loop: passage.range, duration: duration)
        }
    }

    private func taps(_ scale: MusicTimeline.Scale) -> some Gesture {
        SpatialTapGesture(count: 2).exclusively(before: SpatialTapGesture()).onEnded { tap in
            guard !timeline.consumedTap else { return }
            switch tap {
            case .first:
                toggleZoom()
            case .second(let single):
                let point = area.local(single.location)
                guard scale.marker(at: point, in: passage) == nil else { return }
                scrub(scale.time(point.x), true)
            }
        }
    }

    private func touches(width: CGFloat) -> some Gesture {
        SpatialEventGesture()
            .onChanged { events in
                let active = events.filter { $0.phase == .active }
                guard let first = active.first else { return }
                timeline.move(area.local(first.location), second: active.dropFirst().first.map { area.local($0.location) },
                              width: width, duration: duration, passage: passage)
            }
            .onEnded { events in
                guard let edit = timeline.finish(), events.contains(where: { $0.phase == .ended }) else { return }
                passage.move(edit.point, to: edit.time, duration: duration)
            }
    }
}
#endif
