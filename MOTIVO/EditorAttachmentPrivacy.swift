import Foundation

/// C-279. Eye taps belong to one presentation of the entry editor.
/// The queue and iCloud continue to see the saved choices until Save succeeds.
struct EditorAttachmentPrivacy {
    private var saved: [String: Bool]?
    private var changes: [UUID: Bool] = [:]

    /// Refresh untouched items when a stored value changes or the viewer closes.
    mutating func refresh() {
        saved = AttachmentPrivacy.currentMap()
    }

    subscript(id: UUID) -> Bool {
        get {
            if let value = changes[id] { return value }
            guard let key = AttachmentPrivacy.privacyKey(id: id, url: nil) else { return true }
            return (saved ?? AttachmentPrivacy.currentMap())[key] ?? true
        }
        set { changes[id] = newValue }
    }

    /// Called just BEFORE the entry's save. A saved attachment this draft
    /// makes private is stored as private now, and the ones stored are
    /// returned.
    ///
    /// The save also commits the sharing choice, which is replayed after a
    /// restart. If the app stopped between that save and `commit`, the
    /// replay would read the old stored choice and publish an attachment
    /// the member had just made private. Stored first, the worst a stop can
    /// leave is an attachment more private than saved, never less. A failed
    /// save puts them back with `release`.
    ///
    /// Not sent to iCloud here: `announce` does that once the save has held.
    ///
    /// THROWS if any of them could not be written, which fails the entry's
    /// save: the sharing choice is never committed while the file still
    /// calls a newly private attachment shared. Those written before the
    /// failure are put back first, so the store is as it was.
    func holdNewlyPrivate(existing: Set<UUID>) throws -> [UUID] {
        var held: [UUID] = []
        for (id, value) in changes where value && existing.contains(id) {
            guard !AttachmentPrivacy.isPrivate(id: id, url: nil) else { continue }
            guard AttachmentPrivacy.setPrivate(id: id, url: nil, true, mirror: false) else {
                Self.release(held)
                throw NotStored()
            }
            held.append(id)
        }
        return held
    }

    /// A privacy choice could not be written to the file.
    struct NotStored: Error {}

    /// The save failed: what `holdNewlyPrivate` stored is shared again, as
    /// it was. The draft still holds the member's choice for a retry.
    static func release(_ held: [UUID]) {
        for id in held { AttachmentPrivacy.setPrivate(id: id, url: nil, false, mirror: false) }
    }

    /// The save held: what `holdNewlyPrivate` stored without telling iCloud
    /// is sent now.
    static func announce(_ held: [UUID]) {
        for id in held { JournalMetadataMirror.attachmentChanged(id) }
    }

    /// Called only in the successful save's finalisation, before publication.
    /// Existing files keep their IDs. Newly staged files get new IDs at save.
    func commit(existing: Set<UUID>, attempt: AttachmentCommitAttempt) {
        for (id, value) in changes where existing.contains(id) {
            if AttachmentPrivacy.isPrivate(id: id, url: nil) != value {
                AttachmentPrivacy.setPrivate(id: id, url: nil, value)
            }
        }
        for id in attempt.committedStagedIDs {
            guard let finalID = attempt.stagedToFinalID[id] else { continue }
            AttachmentPrivacy.setPrivate(id: finalID, url: attempt.stagedToFinalURL[id], self[id])
        }
    }
}
