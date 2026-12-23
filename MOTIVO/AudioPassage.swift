import Foundation

enum AudioListeningMode {
    enum AttachmentSource { case timer, editor }

    case journal
    /// A single local file whose presenter supplies the navigation and title.
    case standalone
    case attachment(AttachmentSource)
    case feed([URL: String])

    var hasEditingTools: Bool {
        if case .attachment = self { return true }
        return false
    }

    func usesLocalPlayer(for url: URL) -> Bool {
        switch self {
        case .journal, .standalone, .attachment: return url.isFileURL
        case .feed: return false
        }
    }

    // The Feed shares the video controls, never the local media analysis.
    func usesVideoLayout(for url: URL) -> Bool {
        if case .feed = self { return true }
        return usesLocalPlayer(for: url)
    }

    func allowsLoop(for url: URL) -> Bool {
        switch self {
        case .journal, .standalone, .attachment(.timer): return url.isFileURL
        case .attachment(.editor), .feed: return false
        }
    }

    func preview(for url: URL) -> RecordingWaveform? {
        guard case let .feed(previews) = self else { return nil }
        return RecordingWaveform.fromFeed(previews[url])
    }
}

/// A listening selection belongs to a single open page. Its positions are
/// seconds in the original recording, independent of zoom and playback speed.
struct AudioPassage: Equatable {
    enum Point { case a, b }
    static let minimum = 0.1
    var isOpen = false
    // The waveform previews each movement. The stretched player commits a
    // new decoding range once, when the finger leaves the marker.
    var movingMarker = false
    private(set) var a: Double?
    private(set) var b: Double?
    private(set) var isSuspended = false

    var range: Range<Double>? {
        guard let a, let b, a < b else { return nil }
        return a..<b
    }

    /// Only the active range constrains seeking or schedules a return to A.
    var repeatingRange: Range<Double>? { isSuspended ? nil : range }

    mutating func toggleLoop() {
        if range != nil {
            isSuspended.toggle()
        } else {
            self = AudioPassage(isOpen: !isOpen)
        }
    }

    func canMark(_ point: Point, at time: Double, duration: Double) -> Bool {
        guard isOpen, time >= 0, time <= duration else { return false }
        switch point {
        case .a: return time <= (b ?? duration) - Self.minimum
        case .b: return a.map { time >= $0 + Self.minimum } ?? false
        }
    }

    mutating func move(_ point: Point, to time: Double, duration: Double) {
        guard isOpen, duration >= Self.minimum, time.isFinite else { return }
        switch point {
        case .a:
            a = max(0, min(time, (b ?? duration) - Self.minimum))
        case .b:
            guard let a else { return }
            b = min(duration, max(time, a + Self.minimum))
        }
    }

    func playbackPosition(_ seconds: Double) -> Double {
        guard let range = repeatingRange, !range.contains(seconds) else { return seconds }
        return range.lowerBound
    }
}

struct AudioWindow: Equatable {
    static let minimumSpan = 10.0
    private(set) var detail: ClosedRange<Double>?

    func visible(_ duration: Double) -> ClosedRange<Double> {
        detail ?? 0...max(duration, 0)
    }

    /// Derive every update from the two fingers' original positions, not
    /// from the previous frame. Moving the midpoint also moves the detail.
    struct Pinch {
        let anchor: Double
        let span: Double
        let distance: Double

        init(visible: ClosedRange<Double>, midpoint: Double, distance: Double) {
            span = visible.upperBound - visible.lowerBound
            anchor = visible.lowerBound + span * midpoint
            self.distance = max(1, distance)
        }
    }

    mutating func magnify(_ pinch: Pinch, midpoint: Double, distance: Double, duration: Double,
                          minimumSpan: Double = AudioWindow.minimumSpan) {
        let span = max(minimumSpan, pinch.span * pinch.distance / max(1, distance))
        set(start: pinch.anchor - span * midpoint, span: span, duration: duration)
    }

    private mutating func set(start: Double, span: Double, duration: Double) {
        guard duration > span else { detail = nil; return }
        let left = min(duration - span, max(0, start))
        detail = left...min(duration, left + span)
    }

    /// Double-tap keeps the one-minute shortcut on longer recordings.
    mutating func zoom(around time: Double, duration: Double, span requested: Double? = nil) {
        let span = requested ?? (duration > 60 ? 60 : max(Self.minimumSpan, duration / 2))
        set(start: time - span / 2, span: span, duration: duration)
    }

    mutating func centre(on time: Double, duration: Double) {
        guard let detail else { return }
        let span = detail.upperBound - detail.lowerBound
        set(start: time - span / 2, span: span, duration: duration)
    }

    /// Return to both markers, widening only if the loop exceeds the current zoom.
    mutating func reveal(_ passage: Range<Double>, duration: Double) {
        guard let detail, passage.lowerBound < detail.lowerBound || passage.upperBound > detail.upperBound else { return }
        let length = passage.upperBound - passage.lowerBound
        let span = max(detail.upperBound - detail.lowerBound, length)
        set(start: passage.lowerBound - (span - length) / 2, span: span, duration: duration)
    }

    mutating func follow(_ time: Double, duration: Double) {
        if let detail, !detail.contains(time) { centre(on: time, duration: duration) }
    }

    static func timestamp(_ seconds: Double) -> String {
        let s = Int(max(0, seconds))
        guard s >= 3600 else { return String(format: "%02d:%02d", s / 60, s % 60) }
        return String(format: "%d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60)
    }
}
