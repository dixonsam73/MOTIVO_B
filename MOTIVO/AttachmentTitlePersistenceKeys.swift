import Foundation

/// Device-local defaults for Timer recordings. Kept apart from the names used
/// for sharing and sync, even when the member renames a clip before saving it.
enum RecordingAutoTitles {
    static let stagedKey = "PracticeTimer.recordingAutoTitles"
    private static let savedKey = "Journal.recordingAutoTitles"

    static func stageVideo(_ title: String, id: UUID, defaults: UserDefaults = .standard) {
        var staged = defaults.dictionary(forKey: stagedKey) as? [String: String] ?? [:]
        staged[id.uuidString] = title
        defaults.set(staged, forKey: stagedKey)
    }

    static func updateDraft(audio: [UUID: String], videoIDs: Set<UUID>, defaults: UserDefaults = .standard) {
        let previous = defaults.dictionary(forKey: stagedKey) as? [String: String] ?? [:]
        var draft = Dictionary(uniqueKeysWithValues: audio.map { ($0.key.uuidString, $0.value) })
        for id in videoIDs { draft[id.uuidString] = previous[id.uuidString] }
        if draft != previous { defaults.set(draft, forKey: stagedKey) }
    }

    /// Same successful-save boundary as the member's titles. Imports and
    /// older videos have no Timer default and never acquire the save date.
    static func save(_ attempt: AttachmentCommitAttempt, defaults: UserDefaults = .standard) {
        guard !attempt.committedStagedIDs.isEmpty,
              let staged = defaults.dictionary(forKey: stagedKey) as? [String: String], !staged.isEmpty else { return }
        var additions: [String: String] = [:]
        for id in attempt.committedStagedIDs {
            guard let final = attempt.stagedToFinalID[id], let title = staged[id.uuidString] else { continue }
            additions[final.uuidString] = title
        }
        guard !additions.isEmpty else { return }
        let saved = defaults.dictionary(forKey: savedKey) as? [String: String] ?? [:]
        defaults.set(saved.merging(additions) { _, new in new }, forKey: savedKey)
    }

    static func title(for id: UUID, defaults: UserDefaults = .standard) -> String? {
        let key = id.uuidString
        return defaults.dictionary(forKey: stagedKey)?[key] as? String
            ?? defaults.dictionary(forKey: savedKey)?[key] as? String
    }

    // MARK: - C-326: what other people are told

    // A Timer recording the member never renames is saved under its
    // automatic title, the date and time it was made, and its file is
    // named after it. That stays as it is in the journal. Nobody else is
    // told it: wherever a recording leaves Études, such a name is replaced
    // by "Recording". Decided at sharing time; nothing stored is changed.

    /// Whether `title` is a Timer recording's automatic title
    /// (`2027jan01_18:52`), in any form it takes: as a file's name
    /// (`2027jan01_18-52`, with `-1` for a second file of that minute),
    /// with the `_1` a trimmed copy adds, and with a file extension. A
    /// name the member chose, such as "Bass exercise_1", is not one.
    static func isAutomatic(_ title: String) -> Bool {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
            .range(of: automatic, options: [.regularExpression, .caseInsensitive]) != nil
    }

    private static let automatic =
        #"^\d{4}(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)\d{2}_\d{2}[-: _]?\d{2}([-_]\d+)*(\.[a-z][a-z0-9]{1,4})?$"#

    /// A file called by its id or by a recording's automatic title: it
    /// leaves for another app under another name.
    static func fileNameMustNotLeave(_ file: URL) -> Bool {
        let stem = file.deletingPathExtension().lastPathComponent
        return UUID(uuidString: stem) != nil || isAutomatic(stem)
    }

    /// What a recording or video with no name of its own is called.
    static func generic(forKind kind: String) -> String? {
        switch kind.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "audio": return "Recording"
        case "video": return "Video"
        default: return nil
        }
    }

    /// The name other people are given: the member's own, or `generic`
    /// where there is none or it is only the automatic title.
    static func nameForOthers(_ name: String, generic: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || isAutomatic(trimmed) ? generic : trimmed
    }

    /// The same for a recording or video by its kind; any other kind keeps
    /// the name it has.
    static func nameForOthers(_ name: String, kind: String) -> String {
        generic(forKind: kind).map { nameForOthers(name, generic: $0) } ?? name
    }
}

enum AttachmentTitlePersistenceKeys {
    static let legacyAudioTitlesKey = "persistedAudioTitles_v1"
    static let legacyVideoTitlesKey = "persistedVideoTitles_v1"

    static let audioPrefix = "persistedAudioTitles_v1:"
    static let videoPrefix = "persistedVideoTitles_v1:"

    enum Kind {
        case audio
        case video
    }

    static func normalize(_ raw: String?) -> String? {
        let value = (raw ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return value.isEmpty ? nil : value
    }

    static func audioNamespacedKey(for userID: String) -> String {
        audioPrefix + normalize(userID)!
    }

    static func videoNamespacedKey(for userID: String) -> String {
        videoPrefix + normalize(userID)!
    }

    static func namespacedKey(for kind: Kind, userID: String) -> String {
        switch kind {
        case .audio: return audioNamespacedKey(for: userID)
        case .video: return videoNamespacedKey(for: userID)
        }
    }

    static func legacyKey(for kind: Kind) -> String {
        switch kind {
        case .audio: return legacyAudioTitlesKey
        case .video: return legacyVideoTitlesKey
        }
    }

    // MARK: - C-47 — the one place an attachment title is written

    /// **Attachment titles are local Journal data.** They are written to the
    /// SHARED (unscoped) store, keyed by the attachment's unique id — never by
    /// filename — so they persist with no Connected identity and survive
    /// sign-out. Factory reset still removes them.
    ///
    /// The readers merge per-identity OVER shared, so an older per-identity
    /// value for this attachment would hide the new one. This removes THAT ONE
    /// attachment's entry from every per-identity store of the kind; nothing
    /// else is touched and nothing is migrated.
    ///
    /// An empty title removes it everywhere.
    static func writeLocalTitle(_ title: String?,
                                kind: Kind,
                                attachmentID: UUID,
                                defaults: UserDefaults = .standard,
                                mirror: Bool = true) {
        let id = attachmentID.uuidString
        let trimmed = (title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        let sharedKey = legacyKey(for: kind)
        var shared = (defaults.dictionary(forKey: sharedKey) as? [String: String]) ?? [:]
        if trimmed.isEmpty {
            shared.removeValue(forKey: id)
        } else {
            shared[id] = trimmed
        }
        defaults.set(shared, forKey: sharedKey)

        let prefix = (kind == .audio) ? audioPrefix : videoPrefix
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix) {
            guard var scoped = defaults.dictionary(forKey: key) as? [String: String],
                  scoped[id] != nil else { continue }
            scoped.removeValue(forKey: id)
            defaults.set(scoped, forKey: key)
        }
        // Sync trial: the title also lands on Attachment.displayName, the
        // synced field. `mirror: false` is the import writing this store.
        if mirror { JournalMetadataMirror.titleChanged(attachmentID, title: trimmed) }
    }
}
