//  AttachmentPrivacy.swift
//  MOTIVO
//
//  Centralized helpers for attachment privacy state.
//  Uses a JSON file in Application Support as the single source of truth with ID-first, URL-fallback keys.

// CHANGE-ID: 20260103_203738
// SCOPE: Default attachments to owner-only: empty/missing map entry => private; reset map key to v2

// CHANGE-ID: 20260303_100900_DeleteAccountV2_Stage3_AttachmentPrivacyWipeFix
// SCOPE: Delete Account v2 Stage 3 — add AttachmentPrivacy.wipeOnDiskAndCacheForFactoryReset using existing queue+fileURL helpers. No other behavior changes.
// SEARCH-TOKEN: 20260303_100900-DELETE-ACCOUNT-V2-STAGE3-ATTACHMENTPRIVACY

import Foundation

public enum AttachmentPrivacy {
    public static let mapKey = "attachmentPrivacyMap_v2"
    public static let didChangeNotification = Notification.Name("AttachmentPrivacy.didChange")

    private static let queue = DispatchQueue(label: "AttachmentPrivacy.fileQueue", qos: .userInitiated)
    private static var cache: [String: Bool]?
    private static var legacyPurged = false

    private static let _earlyPurge: Void = { LegacyDefaultsPurge.runOnce() }()

#if DEBUG
    private static var didLogBigDefaults = false
    private static func logBigDefaults(threshold: Int = 3_000_000) {
        let d = UserDefaults.standard.dictionaryRepresentation()
        for (key, value) in d {
            if let data = try? PropertyListSerialization.data(fromPropertyList: value, format: .binary, options: 0), data.count >= threshold {
                print("[AttachmentPrivacy] Large UserDefaults key: \(key) size: \(data.count) bytes")
            }
        }
    }
#endif

    @inline(__always)
    public static func privacyKey(id: UUID?, url: URL?) -> String? {
        if let id { return "id://\(id.uuidString)" }
        if let url { return url.absoluteString }
        return nil
    }

    @inline(__always)
    public static func currentMap() -> [String: Bool] {
        queue.sync {
            _ = _earlyPurge
#if DEBUG
            if !didLogBigDefaults {
                didLogBigDefaults = true
                logBigDefaults()
            }
#endif
            if !legacyPurged {
                LegacyDefaultsPurge.runOnce()
                legacyPurged = true
            }
            if let cache = cache {
                return cache
            }
            let loaded = loadMap()
            cache = loaded
            return loaded
        }
    }

    @inline(__always)
    public static func isPrivate(id: UUID?, url: URL?) -> Bool {
        guard let key = privacyKey(id: id, url: url) else { return true }
        let map = currentMap()
        return map[key] ?? true
    }

    /// Returns whether the choice was written to the file.
    ///
    /// When the write fails nothing changes: the cache keeps what the file
    /// holds, no change is announced and iCloud is not told. The cache used
    /// to take the new value regardless, so the app showed a choice the
    /// file did not have, and the next launch went back to the file (C-279).
    @inline(__always)
    @discardableResult
    public static func setPrivate(id: UUID?, url: URL?, _ value: Bool, mirror: Bool = true) -> Bool {
        guard let key = privacyKey(id: id, url: url) else { return false }
        let written: Bool = queue.sync {
            var map = cache ?? loadMap()
            map[key] = value
            guard saveMap(map) else { return false }
            cache = map
            NotificationCenter.default.post(name: didChangeNotification, object: nil)
            return true
        }
        guard written else { return false }
        // Sync trial: a privacy choice is a user edit of the attachment.
        if mirror, let id { JournalMetadataMirror.attachmentChanged(id) }
        return true
    }

    #if DEBUG
    /// TEST-ONLY: while true, every write of the file is refused.
    nonisolated(unsafe) static var unitTestRefuseWrites = false
    #endif

    @inline(__always)
    public static func toggle(id: UUID?, url: URL?) {
        let current = isPrivate(id: id, url: url)
        setPrivate(id: id, url: url, !current)
    }

    // MARK: - Private Helpers

    private static func applicationSupportDirectory() -> URL? {
        do {
            let urls = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
            guard let appSupportURL = urls.first else { return nil }
            try FileManager.default.createDirectory(at: appSupportURL, withIntermediateDirectories: true)
            return appSupportURL
        } catch {
            return nil
        }
    }

    /// Phase 2 (C-4): the privacy map lives at the Application Support **root**, beside
    /// `CommentsStore.json`.
    ///
    /// It used to live in `Application Support/MOTIVO/`, which is excluded from backup —
    /// so a user's per-attachment privacy choices did not survive a device restore. The
    /// map is permanent user intent, not scratch, and it was only ever excluded by
    /// accident: `PracticeTimerStore` flagged the whole `MOTIVO/` directory as a side
    /// effect of a migration helper (see BackupPolicy).
    ///
    /// **It had to move rather than be exempted.** Exclusion resolves by ancestor walk and
    /// there is no per-item "include" override — a child of an excluded directory cannot
    /// be made backup-eligible in place. Establishing that empirically is what settled the
    /// design; the alternative of un-flagging `MOTIVO/` would have dragged staging, timer
    /// scratch and the pending publish queue into backups with it.
    ///
    /// Losing the map fails *closed* — `isPrivate` defaults to `true`, so a lost map means
    /// everything reads private rather than everything leaking. That is the right
    /// direction to fail, and it is why this was P3-shaped rather than urgent. It is still
    /// silent loss of a user's choices.
    private static func fileURL() -> URL? {
        applicationSupportDirectory()?.appendingPathComponent("AttachmentPrivacy.json")
    }

    /// The pre-Phase-2 location, read once so existing installs keep their choices.
    private static func legacyFileURL() -> URL? {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("MOTIVO", isDirectory: true)
            .appendingPathComponent("AttachmentPrivacy.json")
    }

    /// Moves the map out of the scratch directory, once.
    ///
    /// **Called at launch AND from `loadMap()`, and it must be both.** It was originally
    /// only lazy, on the reasoning that running inside `loadMap()` cannot race the first
    /// read. That reasoning was fine and the placement was still wrong: `loadMap()` only
    /// runs when something actually queries attachment privacy, so a user who upgraded and
    /// then backed up without opening a session with attachments would still have the map
    /// sitting in the excluded directory — unmigrated, and therefore still not backed up.
    /// Simulator QA caught it; a bare launch moved nothing.
    ///
    /// Idempotent and guarded by file existence, so calling it from both places is free.
    ///
    /// A pre-existing file at the new location always wins — if both exist, the new one is
    /// authoritative and the legacy copy is removed, so a half-completed earlier migration
    /// cannot resurrect stale choices.
    /// - Invariant: call only from **outside** `queue`. It takes the lock; the private
    ///   variant below is what the already-locked paths (`loadMap`) use.
    static func migrateStorageLocationIfNeeded() {
        queue.sync { migrateFromLegacyLocationIfNeeded() }
    }

    private static func migrateFromLegacyLocationIfNeeded() {
        let fm = FileManager.default
        guard let legacy = legacyFileURL(), fm.fileExists(atPath: legacy.path) else { return }
        guard let destination = fileURL() else { return }

        if !fm.fileExists(atPath: destination.path) {
            do {
                try fm.moveItem(at: legacy, to: destination)
                // D3: apply the include explicitly rather than relying on the legacy file
                // happening to carry no item-level exclusion attribute today. `moveItem`
                // preserves extended attributes, so if anything ever flagged the legacy
                // file the exclusion would ride into the new location — silently, and
                // outside the reconciliation pass's traversal roots, which cover only
                // Documents and Documents/Scores.
                BackupPolicy.include(destination)
                NSLog("[AttachmentPrivacy] migrated privacy map out of scratch storage")
                return
            } catch {
                // Retryable: the legacy copy is left untouched and the next launch tries
                // again. There is no completion flag, so migration state is derived from
                // the filesystem and cannot record a false success.
                NSLog("[AttachmentPrivacy] privacy map migration failed; leaving legacy copy in place")
                return
            }
        }

        // Destination already authoritative — drop the superseded legacy copy.
        BackupPolicy.include(destination)
        try? fm.removeItem(at: legacy)
    }

    private static func loadMap() -> [String: Bool] {
        migrateFromLegacyLocationIfNeeded()
        guard let url = fileURL() else { return [:] }
        guard FileManager.default.fileExists(atPath: url.path) else { return [:] }
        do {
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode([String: Bool].self, from: data)
            return decoded
        } catch {
            return [:]
        }
    }

    private static func saveMap(_ map: [String: Bool]) -> Bool {
        #if DEBUG
        if unitTestRefuseWrites { return false }
        #endif
        guard let url = fileURL() else { return false }
        do {
            let data = try JSONEncoder().encode(map)
            try data.write(to: url, options: .atomic)
            // D3, the other half of the invariant: **a permanent privacy map at the new
            // location is backup-eligible however it got there.** Migration covers the file
            // that moved; this covers one created here, which is the only other way a file
            // appears at this path. (A file arriving by restore was necessarily eligible
            // already — an excluded file is not in the backup to be restored from.)
            // `.atomic` writes via a replacement inode, so the flag is re-applied per write
            // rather than assumed to persist.
            BackupPolicy.include(url)
            return true
        } catch {
            NSLog("[AttachmentPrivacy] the privacy file could not be written: \(error)")
            return false
        }
    }

    // MARK: - Delete Account v2 (Local Factory Reset)

    /// Deletes the on-disk privacy map and clears the in-memory cache.
    /// Best-effort; safe to call multiple times.
    /// Phase 2 (C-4): wipes **both** the current and the legacy location.
    ///
    /// The current location follows `fileURL()` automatically, so the move alone would
    /// have kept this correct on any device where migration completed. Covering the legacy
    /// path too is the C-28 lesson applied rather than restated: a file sitting at a
    /// location no sweep reaches is exactly how received attachments and
    /// `CommentsStore.json` survived a full erase. A migration that failed once leaves a
    /// legacy copy behind, and it must not outlive Erase All.
    public static func wipeOnDiskAndCacheForFactoryReset() {
        queue.sync {
            cache = nil
        }
        for url in [fileURL(), legacyFileURL()].compactMap({ $0 }) {
            do {
                if FileManager.default.fileExists(atPath: url.path) {
                    try FileManager.default.removeItem(at: url)
                }
            } catch {
                // Best-effort
                NSLog("[AttachmentPrivacy] wipeOnDiskAndCacheForFactoryReset — failed to remove \(url.lastPathComponent): \(error)")
            }
        }
    }
}
