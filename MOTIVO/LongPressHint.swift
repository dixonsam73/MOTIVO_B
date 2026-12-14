//
//  LongPressHint.swift
//  MOTIVO
//
//  When the three "Touch and hold" hints show: Drone, Metronome, and the
//  metronome's beat grouping (Samuel, 2026-12-14).
//
//  A hint shows at most once per visit to the timer screen, and comes back
//  on a later visit until the person has used that long press. Then it stops
//  for good. The older "seen" flags only recorded that a hint had appeared,
//  so they are not read: an existing install starts again from "not used".
//  Independent of Show Tool Labels.
//

import Foundation

enum LongPressHint: String, CaseIterable {
    case drone, metronome, beatGrouping

    /// How long a hint stays before it fades.
    static let visibleSeconds: Double = 6

    var gestureUsedKey: String { "longPressHint_\(rawValue)_gestureUsed_v1" }

    func gestureUsed(in defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: gestureUsedKey)
    }

    func markGestureUsed(in defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: gestureUsedKey)
    }
}

/// What has been shown during one visit to the screen. Held in view state;
/// `begin()` starts the next visit.
struct LongPressHintVisit: Equatable {
    private(set) var shown: Set<LongPressHint> = []

    /// True when the hint should show now, and records that it has.
    mutating func claim(_ hint: LongPressHint, defaults: UserDefaults = .standard) -> Bool {
        guard !hint.gestureUsed(in: defaults), !shown.contains(hint) else { return false }
        shown.insert(hint)
        return true
    }

    mutating func begin() {
        shown = []
    }
}
