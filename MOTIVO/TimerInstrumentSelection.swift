import Foundation

/// Which instrument the Timer shows.
///
/// The instrument the person picks for the session in hand is remembered
/// until that session is saved, reset or discarded, so returning to the app,
/// or relaunching it, does not put the default instrument back (C-210).
/// With no pick, the profile's default instrument is used.
enum TimerInstrumentSelection {
    static let pickedInstrumentIDKey = "PracticeTimer.pickedInstrumentID"

    struct Candidate: Equatable {
        let id: UUID?
        let name: String
    }

    /// The index to select, or nil when there are no instruments.
    /// Order: the session's pick, the profile's default, what is selected
    /// now, the first instrument.
    static func index(
        in candidates: [Candidate],
        pickedID: UUID?,
        primaryName: String?,
        currentID: UUID?
    ) -> Int? {
        guard !candidates.isEmpty else { return nil }
        if let pickedID, let idx = candidates.firstIndex(where: { $0.id == pickedID }) {
            return idx
        }
        let primary = primaryName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !primary.isEmpty,
           let idx = candidates.firstIndex(where: { $0.name.caseInsensitiveCompare(primary) == .orderedSame }) {
            return idx
        }
        if let currentID, let idx = candidates.firstIndex(where: { $0.id == currentID }) {
            return idx
        }
        return 0
    }

    static func pickedID(in defaults: UserDefaults = .standard) -> UUID? {
        defaults.string(forKey: pickedInstrumentIDKey).flatMap(UUID.init(uuidString:))
    }

    static func rememberPick(_ id: UUID?, in defaults: UserDefaults = .standard) {
        if let id {
            defaults.set(id.uuidString, forKey: pickedInstrumentIDKey)
        } else {
            defaults.removeObject(forKey: pickedInstrumentIDKey)
        }
    }

    static func forgetPick(in defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: pickedInstrumentIDKey)
    }

    /// A list that is exactly what a template filled in, with nothing typed
    /// or ticked, may be swapped for another instrument's template. Anything
    /// the person has touched is theirs and is kept.
    static func listIsUntouchedTemplate(
        lines: [(id: UUID, text: String, isDone: Bool)],
        autoTexts: [UUID: String]
    ) -> Bool {
        lines.allSatisfy { !$0.isDone && autoTexts[$0.id] == $0.text }
    }
}
