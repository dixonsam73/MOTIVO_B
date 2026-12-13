import Foundation

/// What the entry editor holds that Cancel would throw away (C-217).
///
/// Taken once when the editor has loaded and again when Cancel is tapped.
/// If the two differ, Cancel asks before discarding. Values the editor
/// writes straight to the store (attachment titles, attachment privacy) are
/// not here: Cancel does not undo them.
struct EditorDraftFingerprint: Equatable {
    var instrument: URL?
    var timestamp: Date
    var durationSeconds: Int
    var activity: Int16
    var activityDetail: String
    var customActivityName: String
    var threadLabel: String?
    var isShared: Bool
    var notes: String
    var notesArePrivate: Bool
    var focus: Int?
    var attachmentIDs: [UUID]
    var attachmentSizes: [Int]
    var removedAttachmentIDs: Set<UUID>
    var thumbnailID: UUID?
    var scoreIDs: [UUID]
    var editedSketches: [UUID: String]
    /// Thought or session: in the editor Save… opens the person can change
    /// it, and changing it is a change Cancel asks about.
    var isThought: Bool = false

    /// Cancel asks only when the editor loaded and something has changed
    /// since. An editor that never finished loading has nothing to lose.
    static func shouldConfirmDiscard(baseline: EditorDraftFingerprint?, current: EditorDraftFingerprint) -> Bool {
        guard let baseline else { return false }
        return baseline != current
    }
}
