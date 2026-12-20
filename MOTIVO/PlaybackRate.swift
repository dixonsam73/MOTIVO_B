import Foundation

/// One wheel division is 1/20 of normal speed. An integer position makes
/// 1× an exact, repeatable switch between Signalsmith and native playback.
struct PlaybackRate: Hashable, CaseIterable, Identifiable, Sendable {
    static let divisions = 20
    static let limits = 10...40
    static let allCases = limits.map { PlaybackRate(tick: $0) }
    static let half = PlaybackRate(tick: 10)
    static let threeQuarters = PlaybackRate(tick: 15)
    static let normal = PlaybackRate(tick: divisions)
    static let oneAndAHalf = PlaybackRate(tick: 30)
    static let double = PlaybackRate(tick: 40)
    static let `default` = normal
    static let shortcuts: [PlaybackRate] = [.half, .threeQuarters, .normal]

    let tick: Int
    var id: Int { tick }
    var rawValue: Double { Double(tick) / Double(Self.divisions) }
    var playerRate: Float { Float(rawValue) }

    init(tick: Int) {
        self.tick = min(Self.limits.upperBound, max(Self.limits.lowerBound, tick))
    }

    func offset(by steps: Int) -> Self { Self(tick: tick + steps) }

    var number: String {
        tick.isMultiple(of: Self.divisions) ? String(tick / Self.divisions) : String(rawValue)
    }
    var displayLabel: String { number + "×" }
    var accessibilityValue: String { number + " times" }
    static let accessibilityLabel = "Playback speed"
    static let accessibilityHint = "Choose a playback speed"

    /// The scale moves under a fixed index. A tap brings the chosen mark
    /// to the index, whereas dragging left reveals faster speeds.
    func wheelPosition(translation: CGFloat, width: CGFloat) -> CGFloat {
        let offset = translation / Self.spacing(width)
        return min(CGFloat(Self.limits.upperBound), max(CGFloat(Self.limits.lowerBound), CGFloat(tick) - offset))
    }

    static func spacing(_ width: CGFloat) -> CGFloat { max(1, width / 12.4) }

    func wheelSelection(translation: CGFloat, width: CGFloat) -> Self {
        Self(tick: Int(wheelPosition(translation: translation, width: width).rounded()))
    }

    func tapped(at location: CGFloat, width: CGFloat) -> Self {
        wheelSelection(translation: width / 2 - location, width: width)
    }

    /// Round the cumulative source position once, including across blocks
    /// that span a fractional number of source frames.
    struct InputFrames {
        private var remainder = divisions / 2

        mutating func consume(output: Int, rate: PlaybackRate) -> Int {
            let units = output * rate.tick + remainder
            remainder = units % divisions
            return units / divisions
        }
    }
}
