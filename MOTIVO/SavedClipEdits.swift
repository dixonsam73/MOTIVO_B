import CoreData
import Foundation

/// C-283. The editor owns only temporary exports. An entry save owns
/// separate permanent files until Core Data commits or the attempt fails.
struct SavedClipEdits {
    private(set) var drafts: [UUID: URL] = [:]

    mutating func stage(_ export: URL, for id: UUID) {
        let fm = FileManager.default
        guard export.isFileURL,
              export.deletingLastPathComponent().standardizedFileURL.path == fm.temporaryDirectory.standardizedFileURL.path
        else { return }
        if let previous = drafts.updateValue(export, forKey: id), previous != export {
            try? fm.removeItem(at: previous)
        }
    }

    mutating func discard() {
        for url in drafts.values { try? FileManager.default.removeItem(at: url) }
        drafts.removeAll()
    }

    struct Attempt {
        private var files: [UUID: (original: URL, replacement: URL)] = [:]

        /// Runs inside the entry's undo group. A missing source, a failed
        /// fetch or a failed file write must fail the whole save.
        mutating func prepare(_ edits: SavedClipEdits, originals: [UUID: URL], keeping ids: Set<UUID>,
                              session: Session, in context: NSManagedObjectContext) throws {
            for (id, draft) in edits.drafts where ids.contains(id) {
                let request: NSFetchRequest<Attachment> = Attachment.fetchRequest()
                request.predicate = NSPredicate(format: "session == %@ AND id == %@", session, id as CVarArg)
                guard let row = try context.fetch(request).first,
                      let original = originals[id],
                      AttachmentPathResolver.storedPath(row.fileURL, refersTo: original),
                      let size = try draft.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > 0
                else { throw CocoaError(.fileReadCorruptFile) }
                let replacement = try AttachmentStore.prepareClipReplacement(draft: draft, original: original)
                files[id] = (original, replacement)
                row.fileURL = replacement.path
            }
        }

        /// A failed save undoes the row changes separately. Keep every
        /// draft for retry and remove only files made by this attempt.
        mutating func rollback() {
            for file in files.values { AttachmentStore.deleteAttachmentFile(at: file.replacement) }
            files.removeAll()
        }

        /// Only after a successful save. Check the persisted paths, including
        /// any other attachment that might still use the previous recording.
        mutating func finish(in context: NSManagedObjectContext) {
            guard !files.isEmpty else { return }
            // The committed trim has a different time origin. Cancel and
            // failed saves leave the original recording and its markers alone.
            for id in files.keys { RecordingLoop.binding(for: id).wrappedValue = nil }
            defer { files.removeAll() }
            let request = NSFetchRequest<NSDictionary>(entityName: "Attachment")
            request.resultType = .dictionaryResultType
            request.propertiesToFetch = ["id", "fileURL"]
            request.includesPendingChanges = false
            // Old container prefixes can differ. Resolve only candidate
            // paths, including legacy file URLs with escaped characters.
            let matches = files.values.map { NSPredicate(format: "fileURL CONTAINS %@", $0.original.lastPathComponent) }
            request.predicate = NSCompoundPredicate(orPredicateWithSubpredicates: matches + [
                NSPredicate(format: "id IN %@", Array(files.keys)),
                NSPredicate(format: "fileURL BEGINSWITH[c] 'file:'")
            ])
            guard let rows = try? context.fetch(request) else { return }
            for (id, file) in files {
                guard rows.contains(where: { ($0["id"] as? UUID) == id && ($0["fileURL"] as? String) == file.replacement.path }),
                      FileManager.default.fileExists(atPath: file.replacement.path),
                      !rows.contains(where: { AttachmentPathResolver.storedPath($0["fileURL"] as? String, refersTo: file.original) })
                else { continue }
                AttachmentStore.deleteAttachmentFile(at: file.original)
            }
        }
    }
}
