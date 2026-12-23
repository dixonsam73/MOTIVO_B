#if DEBUG
import CloudKit
import CoreData
import Foundation

/// A page is independent of the PDF, title, reading position and other pages.
/// The record name also selects the on-disk folder. No arbitrary paths come
/// from CloudKit. Older clients never parse an ink deletion as a score deletion.
struct ScoreInkKey: Hashable {
    let id: UUID
    let pdf: String
    let page: Int

    var name: String { "ink-\(id.uuidString).\(pdf).\(page)" }

    init?(_ name: String) {
        guard name.hasPrefix("ink-") else { return nil }
        let fields = name.dropFirst(4).split(separator: ".")
        guard fields.count == 3, let id = UUID(uuidString: String(fields[0])),
              fields[1].utf8.count == 64, fields[1].allSatisfy({ $0.isHexDigit && !$0.isUppercase }),
              let page = Int(fields[2]), page > 0 else { return nil }
        self.id = id
        pdf = String(fields[1])
        self.page = page
        guard self.name == name else { return nil }
    }

    func url(in directory: URL) -> URL {
        ScoreInkStore.folder(for: id, in: directory).appendingPathComponent(pdf, isDirectory: true)
            .appendingPathComponent("\(page).drawing")
    }

    var save: JournalSyncPendingChange {
        .init(recordName: name, recordType: JournalScoreInkSync.type, op: .save)
    }
}

enum JournalScoreInkSync {
    static let type = "ScoreInk"
    static let link = "scoreID"

    /// Pre-markup sessions on the originating device have an exact library
    /// path. Send the link once through attachment metadata. Never infer it
    /// from a title or file hash (two imports may be byte-identical).
    static func linkExisting(_ snapshot: ScoreLibrarySnapshot, context: NSManagedObjectContext,
                             store: JournalSyncStateStore, defaults: UserDefaults = .standard) {
        guard !snapshot.indexDamaged, !store.state.scoreLinksScanned, !store.state.localRemovalInProgress else { return }
        var changes: [JournalSyncPendingChange] = []
        let ok = context.performAndWait {
            let request = NSFetchRequest<NSManagedObject>(entityName: JournalSyncRecordType.attachment)
            request.predicate = NSPredicate(format: "kind == %@", AttachmentKind.pdf.rawValue)
            guard let rows = try? context.fetch(request) else { return false }
            for row in rows {
                guard let id = row.value(forKey: "id") as? UUID,
                      let file = AttachmentPathResolver.resolve(row.value(forKey: "fileURL") as? String),
                      file.deletingLastPathComponent().standardizedFileURL.path == snapshot.directory.standardizedFileURL.path,
                      let score = snapshot.items.first(where: { $0.fileName == file.lastPathComponent }) else { continue }
                if let linked = ScoreLibraryStore.linkedID(for: id, defaults: defaults), linked != score.id { continue }
                ScoreLibraryStore.applyLink(score.id, to: id, defaults: defaults)
                changes.append(.init(recordName: JournalSyncRecordType.metaName(for: id.uuidString),
                                     recordType: JournalSyncRecordType.attachmentMeta, op: .save, metadataOnly: true))
            }
            return true
        }
        if ok {
            store.update {
                JournalChangeTracker.merge(changes, into: &$0)
                $0.scoreLinksScanned = true
            }
        }
    }

    // Each autosave replaces the file. Use the inode as well as precise
    // time and size so two edits in the same second cannot look identical.
    static func stamp(_ url: URL) -> String? {
        guard let source = ScoreInkStore.Source(url) else { return nil }
        // JournalSyncPendingCounts reads the byte count from the first field.
        return "\(source.size)|\(source.file)|\(source.modified.timeIntervalSinceReferenceDate)"
    }

    static func pdfVersion(_ url: URL, id: UUID, cached: String?) -> (hash: String, entry: String)? {
        guard let source = stamp(url) else { return nil }
        let prefix = source + "|"
        if let cached, cached.hasPrefix(prefix) {
            return (String(cached.dropFirst(prefix.count)), cached)
        }
        guard let opened = ScoreInkStore(scoreID: id, pdf: url, source: .init(url)) else { return nil }
        let hash = opened.directory.lastPathComponent
        return (hash, prefix + hash)
    }

    /// No page missing from disk ever implies an erasure. Only the removal
    /// of an entire, unreferenced score can delete its private page records.
    static func scan(_ snapshot: ScoreLibrarySnapshot, store: JournalSyncStateStore) -> [JournalSyncPendingChange] {
        let state = store.state
        guard !snapshot.indexDamaged, !state.localRemovalInProgress else { return [] }
        let manager = FileManager.default
        var changes: [JournalSyncPendingChange] = []
        var stamps: [String: String] = [:]
        let pending = Set(state.outbox.filter { $0.op == .save }.map(\.recordName))
        var sources = snapshot.items.map { ($0.id, snapshot.url(for: $0), $0.pageCount) }
        for (id, file) in snapshot.retainedPDFs where !snapshot.items.contains(where: { $0.id == id }) {
            sources.append((id, snapshot.directory.appendingPathComponent(file), Int.max))
        }
        for (id, url, count) in sources {
            let folder = ScoreInkStore.folder(for: id, in: snapshot.directory)
            guard manager.fileExists(atPath: folder.path) else { continue }
            // Hash a large PDF only when it has marks and its file changed.
            let cacheKey = "inkPDF-\(id)"
            let cached = state.fileStampCache[cacheKey]
            guard let (hash, entry) = pdfVersion(url, id: id, cached: cached) else { continue }
            if entry != cached { stamps[cacheKey] = entry }
            let directory = folder.appendingPathComponent(hash, isDirectory: true)
            guard let files = try? manager.contentsOfDirectory(atPath: directory.path) else { continue }
            let pages = Set(files.compactMap { file -> Int? in
                guard file.hasSuffix(".drawing") || file.hasSuffix(".drawing.pending") else { return nil }
                return Int(file.prefix(while: \.isNumber))
            })
            for page in pages where page > 0 && page <= count {
                guard let key = ScoreInkKey("ink-\(id).\(hash).\(page)") else { continue }
                let target = key.url(in: snapshot.directory)
                let name = key.name
                let staged = target.appendingPathExtension("pending")
                let current = stamp(staged) ?? stamp(target)
                if let current, let cached = state.fileStampCache[name], cached.hasPrefix(current + "|"),
                   pending.contains(name) || cached == current + "|" + (state.assetHashes[name] ?? "") { continue }
                guard let version = try? ScoreInkStore.read(target), let current else { continue }
                let hash = version.hash
                stamps[name] = current + "|" + hash
                if hash != state.assetHashes[name] { changes.append(key.save) }
            }
        }
        let removed = Set(state.scoreFingerprints.keys).subtracting(snapshot.items.map { $0.id.uuidString })
        if !removed.isEmpty {
            for name in Set(state.assetHashes.keys).union(pending) {
                guard let key = ScoreInkKey(name), removed.contains(key.id.uuidString),
                      !manager.fileExists(atPath: ScoreInkStore.folder(for: key.id, in: snapshot.directory).path) else { continue }
                changes.append(.init(recordName: name, recordType: type, op: .delete))
            }
        }
        guard !changes.isEmpty || !stamps.isEmpty else { return [] }
        let saved = store.update { next in
            next.fileStampCache.merge(stamps) { _, new in new }
            for change in changes where change.op == .delete {
                next.fileStampCache.removeValue(forKey: change.recordName)
                next.assetHashes.removeValue(forKey: change.recordName)
            }
            for id in removed { next.fileStampCache.removeValue(forKey: "inkPDF-\(id)") }
            JournalChangeTracker.merge(changes, into: &next)
        }
        return saved ? changes : []
    }

    static func record(_ key: ScoreInkKey, snapshot: ScoreLibrarySnapshot, store: JournalSyncStateStore) -> CKRecord? {
        guard !snapshot.indexDamaged, !store.state.deferredScoreDeletions.contains(key.id) else { return nil }
        let pdf: URL
        if let item = snapshot.items.first(where: { $0.id == key.id }) {
            guard key.page <= item.pageCount else { return nil }
            pdf = snapshot.url(for: item)
        } else if let file = snapshot.retainedPDFs[key.id] {
            pdf = snapshot.directory.appendingPathComponent(file)
        } else { return nil }
        guard let source = stamp(pdf) else { return nil }
        if store.state.fileStampCache["inkPDF-\(key.id)"] != "\(source)|\(key.pdf)" {
            // A remote edit can reach an offline local change before the
            // first scan. Check the PDF now rather than requiring that scan.
            guard ScoreInkStore(scoreID: key.id, pdf: pdf, source: .init(pdf))?.directory.lastPathComponent == key.pdf
            else { return nil }
        }
        guard let local = try? ScoreInkStore.read(key.url(in: snapshot.directory)) else { return nil }
        let base = store.state.lastKnownRecords[key.name].flatMap(JournalSyncStateStore.recordFromSystemFields)
        let record = base ?? CKRecord(recordType: type, recordID: .init(recordName: key.name, zoneID: JournalRecordMapping.zoneID))
        guard record.recordType == type, record.recordID.recordName == key.name else { return nil }
        // CKAsset reads asynchronously. A later Pencil stroke must never
        // change the bytes under the hash and clock already in this batch.
        let hash = local.hash
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("ink-\(UUID()).drawing")
        do { try local.bytes.write(to: url, options: .atomic) } catch { return nil }
        record[JournalRecordMapping.assetKey] = CKAsset(fileURL: url)
        record[JournalRecordMapping.fileHashKey] = hash as CKRecordValue
        record[JournalScoreKeys.stamp] = local.page.userModifiedAt.map { $0 as CKRecordValue }
        return record
    }

    static func finishUpload(_ record: CKRecord) -> Int64 {
        guard let url = (record[JournalRecordMapping.assetKey] as? CKAsset)?.fileURL else { return 0 }
        let size = JournalAssetHash.stamp(of: url)?.size ?? 0
        if url.deletingLastPathComponent().standardizedFileURL == FileManager.default.temporaryDirectory.standardizedFileURL,
           url.lastPathComponent.hasPrefix("ink-"), url.pathExtension == "drawing" {
            try? FileManager.default.removeItem(at: url)
        }
        return size
    }

    static func needsAsset(_ record: CKRecord, directory: URL) -> Bool {
        guard let key = ScoreInkKey(record.recordID.recordName) else { return false }
        guard let hash = record[JournalRecordMapping.fileHashKey] as? String,
              let local = try? ScoreInkStore.read(key.url(in: directory)) else { return true }
        return local.hash != hash
    }

    /// The versioned folder is also a durable landing place when the page
    /// arrives before its PDF. Only an exact ID + PDF match can open it.
    @MainActor
    static func apply(_ record: CKRecord, store: JournalSyncStateStore, library: ScoreLibraryStore,
                      log: (String) -> Void) -> JournalScoreSync.Outcome {
        var result = JournalScoreSync.Outcome()
        let name = record.recordID.recordName
        guard let key = ScoreInkKey(name), record.recordType == type else { return result }
        let snapshot = library.snapshot()
        let target = key.url(in: snapshot.directory)
        let state = store.state
        func retry() -> JournalScoreSync.Outcome {
            // CKAsset URLs are temporary. Retry by name through the existing
            // held-media path, including after a restart or a full disk.
            store.update { $0.awaitingMedia = JournalMediaHold.adding([name], to: $0.awaitingMedia) }
            result.held = 1
            return result
        }
        guard !state.localRemovalInProgress,
              !state.outbox.contains(where: { $0.recordName == name && $0.op == .delete }) else { return result }
        guard !snapshot.indexDamaged, !ScoreMarkupOverlay.isEditing(target),
              let hash = record[JournalRecordMapping.fileHashKey] as? String else { return retry() }
        do {
            let local = try ScoreInkStore.read(target)
            let localHash = local?.hash
            let known = state.assetHashes[name]
            var keepLocal = false
            if localHash != hash {
                guard let url = (record[JournalRecordMapping.assetKey] as? CKAsset)?.fileURL else { return retry() }
                let remote = try ScoreInkStore.Version(Data(contentsOf: url))
                guard remote.hash == hash else { return retry() }
                result.assetBytes = Int64(remote.bytes.count)
                if let local {
                    let localDate = local.page.userModifiedAt
                    let remoteDate = remote.page.userModifiedAt
                    let dirty = localHash != known
                    // Only two changes from the shared base compete. An unchanged
                    // copy yields even if the other device's clock runs behind.
                    keepLocal = dirty && (hash == known ||
                        JournalConflictRule.decide(localUserModifiedAt: localDate, serverUserModifiedAt: remoteDate) == .local)
                    if dirty, hash != known, local.page.digest != remote.page.digest {
                        let losing = keepLocal ? remote : local
                        let title = snapshot.items.first { $0.id == key.id }?.title ?? "Score"
                        try keep(losing, key: key, title: title, localWins: keepLocal, local: localDate, server: remoteDate, store: store)
                    }
                }
                if !keepLocal {
                    try ScoreInkStore.write(remote, to: target)
                    result.applied = 1
                    result.bytesWritten = result.assetBytes
                    ScoreMarkupOverlay.imported(key.id, target: target)
                }
            }
            let saved = store.update { next in
                next.lastKnownRecords[name] = JournalSyncStateStore.encodeSystemFields(record)
                next.assetHashes[name] = hash
                next.fileStampCache[name] = stamp(target).map { $0 + "|" + (keepLocal ? localHash ?? "" : hash) }
                next.awaitingMedia.removeAll { $0 == name }
                if keepLocal {
                    JournalChangeTracker.merge([key.save], into: &next)
                } else {
                    next.outbox.removeAll { $0.recordName == name && $0.op == .save }
                }
            }
            guard saved else { return retry() }
            if keepLocal { result.resend = [key.save] } else { result.settled = [name] }
        } catch {
            log("Score marks on page \(key.page) could not be applied. Both copies kept for retry.")
            return retry()
        }
        return result
    }

    /// Keep the losing bytes outside the frequently rewritten JSON state.
    /// The normal confirmed local removal already clears this directory.
    static func copyURL(_ entry: JournalSyncConflict, store: JournalSyncStateStore) -> URL {
        store.fileURL.deletingLastPathComponent().appendingPathComponent("Held", isDirectory: true)
            .appendingPathComponent("ink-\(entry.id).drawing")
    }

    private static func keep(_ losing: ScoreInkStore.Version, key: ScoreInkKey, title: String, localWins: Bool,
                             local: Date?, server: Date?, store: JournalSyncStateStore) throws {
        let restore = "ink:" + losing.hash
        if store.state.conflicts.contains(where: { $0.recordName == key.name && $0.restore == restore && $0.resolvedAt == nil
            && FileManager.default.fileExists(atPath: copyURL($0, store: store).path) }) { return }
        var entry = JournalSyncConflict(at: Date(), recordName: key.name, recordType: type, winner: localWins ? "local" : "server",
                                        localUserModifiedAt: local, serverUserModifiedAt: server, losingTitle: nil, losingNotes: nil)
        entry.subject = "\(title) · Page \(key.page)"
        entry.restore = restore
        entry.displaced[localWins ? "Other device" : "This device"] = losing.page.strokeCount == 0 ? "Marks erased" : "Page markings"
        let url = copyURL(entry, store: store)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try losing.bytes.write(to: url, options: .atomic)
        guard store.update({ $0.conflicts.append(entry) }) else { throw CocoaError(.fileWriteUnknown) }
    }

    @MainActor
    static func restore(_ entry: JournalSyncConflict, store: JournalSyncStateStore, library: ScoreLibraryStore) -> JournalRecovery.Outcome {
        guard let key = ScoreInkKey(entry.recordName), let item = library.items.first(where: { $0.id == key.id }),
              key.page <= item.pageCount else { return .failed("That score is no longer in the library.") }
        let pdf = library.url(for: item)
        guard let ink = ScoreInkStore(scoreID: item.id, pdf: pdf, source: .init(pdf)),
              ink.directory.lastPathComponent == key.pdf else { return .failed("The score’s PDF has changed.") }
        let target = ink.file(page: key.page)
        guard !ScoreMarkupOverlay.isEditing(target) else { return .failed("Finish marking the score first.") }
        do {
            let saved = try ScoreInkStore.Version(Data(contentsOf: copyURL(entry, store: store)))
            guard entry.restore == "ink:" + saved.hash else { return .failed("The saved page could not be read.") }
            let stamp = try ScoreInkStore.read(target)?.page.userModifiedAt ?? .distantPast
            try ink.save(saved.drawing, page: key.page, at: max(Date(), stamp.addingTimeInterval(0.001)))
            ScoreMarkupOverlay.imported(item.id, target: target)
            return .restored("Page markings restored")
        } catch { return .failed("The page markings could not be restored.") }
    }
}
#endif
