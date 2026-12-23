#if DEBUG
import Foundation

/// A deletion with offline work needs its PDF as well as the drawings.
/// Nothing here is scanned for upload. Restore creates a new library item
/// so a replay of the old deletion cannot remove the restored score.
@MainActor
enum JournalDeletedScore {
    static let prefix = "deleted-score:"

    private struct Copy: Codable, Equatable {
        let item: ScoreLibraryItem
        let pdf: String
        let pages: [Int: String]
    }

    static func folder(_ entry: JournalSyncConflict, store: JournalSyncStateStore) -> URL {
        store.fileURL.deletingLastPathComponent().appendingPathComponent("Held/score-\(entry.id)", isDirectory: true)
    }

    /// Compare actual files, including an interrupted save. The next scan
    /// may not have happened yet. A read or write failure defers deletion.
    static func protect(_ item: ScoreLibraryItem, library: ScoreLibraryStore, store: JournalSyncStateStore) throws {
        let pdf = library.url(for: item)
        guard !ScoreMarkupOverlay.isEditing(scoreID: item.id) else { throw CocoaError(.fileWriteUnknown) }
        let manager = FileManager.default
        let root = ScoreInkStore.folder(for: item.id, in: library.snapshot().directory)
        let versions: [String]
        do { versions = try manager.contentsOfDirectory(atPath: root.path) }
        catch CocoaError.fileReadNoSuchFile { return }
        guard !versions.isEmpty else { return }
        let state = store.state
        guard let (hash, _) = JournalScoreInkSync.pdfVersion(pdf, id: item.id, cached: state.fileStampCache["inkPDF-\(item.id)"]) else {
            throw CocoaError(.fileReadUnknown)
        }
        guard versions.contains(hash) else { return }
        let directory = root.appendingPathComponent(hash, isDirectory: true)
        let files = Set(try manager.contentsOfDirectory(atPath: directory.path))
        var pages: [Int: String] = [:]
        var changed = false
        for file in files where file.hasSuffix(".drawing") || file.hasSuffix(".drawing.pending") {
            guard let page = Int(file.prefix(while: \.isNumber)), pages[page] == nil else { continue }
            let name = "ink-\(item.id).\(hash).\(page)"
            let target = directory.appendingPathComponent("\(page).drawing")
            if !files.contains("\(page).drawing.pending"), let stamp = JournalScoreInkSync.stamp(target),
               let known = state.assetHashes[name], state.fileStampCache[name] == stamp + "|" + known {
                pages[page] = known
                continue
            }
            guard let digest = try ScoreInkStore.read(target)?.hash else { throw CocoaError(.fileReadUnknown) }
            pages[page] = digest
            if state.assetHashes[name] != digest { changed = true }
        }
        guard changed else { return }
        let copy = Copy(item: item, pdf: hash, pages: pages)
        let name = JournalSyncRecordType.scoreName(for: item.id.uuidString)
        // Restart between committing the recovery entry and retiring the original.
        for old in state.conflicts where old.recordName == name && old.resolvedAt == nil && old.restore == prefix + hash {
            if let data = old.losingRecord, (try? JSONDecoder().decode(Copy.self, from: data)) == copy,
               (try? verify(copy, at: folder(old, store: store))) != nil { return }
        }
        var entry = JournalSyncConflict(at: Date(), recordName: name, recordType: JournalSyncRecordType.score,
                                        winner: "deleted", localUserModifiedAt: nil, serverUserModifiedAt: nil,
                                        losingTitle: nil, losingNotes: nil)
        entry.restore = prefix + hash
        entry.subject = item.title
        entry.losingRecord = try JSONEncoder().encode(copy)
        entry.displaced["This device"] = "Score with unsynced markings"
        let held = folder(entry, store: store)
        try manager.createDirectory(at: held, withIntermediateDirectories: true)
        do {
            try manager.copyItem(at: pdf, to: held.appendingPathComponent("score.pdf"))
            try manager.copyItem(at: directory, to: held.appendingPathComponent("pages"))
            try verify(copy, at: held)
            guard store.update({ $0.conflicts.append(entry) }) else { throw CocoaError(.fileWriteUnknown) }
        } catch {
            try? manager.removeItem(at: held)
            throw error
        }
    }

    private static func verify(_ copy: Copy, at folder: URL) throws {
        let url = folder.appendingPathComponent("score.pdf")
        guard JournalAssetHash.hash(of: url) == copy.pdf else { throw CocoaError(.fileReadCorruptFile) }
        for (page, hash) in copy.pages {
            let target = folder.appendingPathComponent("pages/\(page).drawing")
            guard try ScoreInkStore.read(target)?.hash == hash else { throw CocoaError(.fileReadCorruptFile) }
        }
    }

    static func restore(_ entry: JournalSyncConflict, store: JournalSyncStateStore, library: ScoreLibraryStore) -> JournalRecovery.Outcome {
        guard !library.indexDamaged, let data = entry.losingRecord,
              let copy = try? JSONDecoder().decode(Copy.self, from: data),
              entry.restore == prefix + copy.pdf, !copy.pages.isEmpty,
              entry.recordName == JournalSyncRecordType.scoreName(for: copy.item.id.uuidString) else {
            return .failed("The saved score could not be read.")
        }
        let held = folder(entry, store: store)
        let source = copy.item
        // A previous attempt may have stopped after creating the files
        // but before publishing the index. Never overwrite those paths.
        let item = ScoreLibraryItem(title: source.title, fileName: "\(UUID()).pdf",
                                    pageCount: source.pageCount, thumbnailPage: source.thumbnailPage,
                                    isFavourite: source.isFavourite, lastViewedPage: source.lastViewedPage)
        let pdf = library.url(for: item)
        let root = ScoreInkStore.folder(for: item.id, in: library.snapshot().directory)
        let manager = FileManager.default
        do {
            try verify(copy, at: held)
            guard !library.items.contains(where: { $0.id == item.id || $0.fileName == item.fileName }),
                  !manager.fileExists(atPath: root.path) else { throw CocoaError(.fileWriteFileExists) }
            try manager.copyItem(at: held.appendingPathComponent("score.pdf"), to: pdf)
            do {
                try manager.createDirectory(at: root, withIntermediateDirectories: true)
                try manager.copyItem(at: held.appendingPathComponent("pages"), to: root.appendingPathComponent(copy.pdf))
                BackupPolicy.include(pdf)
                BackupPolicy.include(root)
                guard library.applyImported(item) else { throw CocoaError(.fileWriteUnknown) }
            } catch {
                try? manager.removeItem(at: pdf)
                try? manager.removeItem(at: root)
                throw error
            }
            JournalScoreMirror.changed(.library)
            return .restored("Score restored")
        } catch {
            return .failed("Couldn’t restore the score and its markings. The saved copy is still here.")
        }
    }
}
#endif
