// CHANGE-ID: 20260622_185500_SCORES_PHASE7_ROLLBACK_FIX
// SCOPE: Scores V1 Phase 7 rollback hardening — protect Documents/Scores files from all attachment deletion helpers; no UI/schema/backend changes.
// SEARCH-TOKEN: 20260622_185500_SCORES_PHASE7_ROLLBACK_FIX

// CHANGE-ID: 20260622_175900_SCORES_PHASE7_V2
// SCOPE: Scores V1 Phase 7 v2 — persist used score PDFs as normal session Attachment rows from PRDV save path; reference Documents/Scores originals; persist selected-page metadata; no UI/schema/backend changes.
// SEARCH-TOKEN: 20260622_175900_SCORES_PHASE7_V2

// CHANGE-ID: 20260610_1718_PDFThumbnailSelection
// SCOPE: PDF Scores Phase 2B — page-selection-aware PDF thumbnail generation and cache keys; preserve page-1 behaviour for entire-document PDFs.
// SEARCH-TOKEN: 20260610_1718-PDF-THUMBNAIL-SELECTION
// CHANGE-ID: 20260607_1115_AttachmentDisplayName
// SCOPE: Attachment display names for imported PDFs/files; persist optional Attachment.displayName and use it in SessionDetailView.
// SEARCH-TOKEN: 20260607_1115-ATTACHMENT-DISPLAY-NAME
// CHANGE-ID: 20260303_095600_DeleteAccountV2_Stage3_FileWipes
// SCOPE: Delete Account v2 Stage 3 — file wipes helpers (Documents media). No behavior changes unless invoked by LocalFactoryReset.
// SEARCH-TOKEN: 20260303_095600-DELETE-ACCOUNT-V2-STAGE3

///
///  AttachmentStore.swift
//  MOTIVO
//

// CHANGE-ID: 20260815_PHASE2_U3_PERMANENT_MEDIA_BACKUP_PARTICIPATION
// SCOPE: Phase 2 (C-4) unit 3 — persisted attachment media participates in Apple backup.
// Reverses 20260222_200155_LH_FileHygiene_AttachmentStore_BackupExclusion Fix4, which
// excluded it as collateral in a hygiene commit with no durability rationale recorded.
// SEARCH-TOKEN: 20260815_PHASE2_U3_PERMANENT_MEDIA_BACKUP_PARTICIPATION

import Foundation
import CoreData
import UniformTypeIdentifiers
import AVFoundation
#if canImport(UIKit)
import UIKit
#endif
#if canImport(PDFKit)
import PDFKit
#endif

enum AttachmentKind: String {
    case audio, video, image, file, pdf
}

struct AttachmentStore {

    // MARK: - Lightweight video poster generation (in-memory cache)
    #if canImport(UIKit)
    private final class _PosterCache {
        static let shared = _PosterCache()
        let cache = NSCache<NSString, UIImage>()
        let remoteDurations = NSCache<NSString, NSNumber>()
        private init() {}
    }

    private final class _PDFThumbnailCache {
        static let shared = _PDFThumbnailCache()
        let cache = NSCache<NSString, UIImage>()
        private init() {}
    }
    #endif

    #if canImport(UIKit)
    /// Reuse the duration already read for the poster. Never fetch a video
    /// just to label its thumbnail.
    static func posterDuration(for url: URL) -> Double? {
        _PosterCache.shared.remoteDurations.object(forKey: url.path as NSString)?.doubleValue
    }

    static func cachedVideoPoster(for url: URL) -> UIImage? {
        _PosterCache.shared.cache.object(forKey: url.path as NSString)
    }

    /// Generates and caches a video poster. Call off the main thread.
    static func generateVideoPoster(url: URL, at seconds: Double = 0.5) -> UIImage? {
        let key = url.path as NSString
        if let cached = cachedVideoPoster(for: url) { return cached }
        let asset = AVURLAsset(url: url)
        let gen = AVAssetImageGenerator(asset: asset)
        gen.appliesPreferredTrackTransform = true
        gen.requestedTimeToleranceBefore = .zero
        gen.requestedTimeToleranceAfter = .zero
        let duration = asset.duration.seconds
        let clamped = min(max(seconds, 0), max(duration * 0.5, 0.5))
        do {
            let cg = try gen.copyCGImage(at: CMTime(seconds: clamped, preferredTimescale: 600), actualTime: nil)
            let img = UIImage(cgImage: cg)
            if !url.isFileURL, duration.isFinite, duration > 0 {
                _PosterCache.shared.remoteDurations.setObject(NSNumber(value: duration), forKey: key)
            }
            _PosterCache.shared.cache.setObject(img, forKey: key)
            return img
        } catch {
            return nil
        }
    }
    #endif

    /// Generates (and caches) a thumbnail for a local PDF URL.
    /// - Parameter page: Human-visible PDF page number. `nil` preserves existing page-1 behaviour.
    /// - Note: Synchronous renderer is intended to be called off-main by callers.
    #if canImport(UIKit) && canImport(PDFKit)
    static func generatePDFThumbnail(url: URL, size: CGSize = CGSize(width: 256, height: 256), page: Int? = nil) -> UIImage? {
        let pageNumber = normalizedPDFThumbnailPage(page)
        // Keyed by the file AS IT IS NOW, not by its path alone: sync
        // replaces a manuscript sketch under a path used before, and by
        // path the old picture came back until the app restarted (C-202).
        let key = "pdf-url:\(url.path):\(pdfFileStamp(url)):page:\(pageNumber):\(Int(size.width))x\(Int(size.height))" as NSString
        if let cached = _PDFThumbnailCache.shared.cache.object(forKey: key) { return cached }
        guard let document = PDFDocument(url: url), let pdfPage = document.page(at: pageNumber - 1) else { return nil }
        let image = renderPDFPage(pdfPage, size: size)
        _PDFThumbnailCache.shared.cache.setObject(image, forKey: key)
        return image
    }

    /// What tells one version of a file at a path from another, cheaply: its
    /// size and when it was last written. A file replaced in place has a
    /// new stamp; an untouched one keeps its stamp and its cached picture.
    static func pdfFileStamp(_ url: URL) -> String {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path) else { return "missing" }
        let size = (attributes[.size] as? NSNumber)?.int64Value ?? -1
        let written = (attributes[.modificationDate] as? Date)?.timeIntervalSinceReferenceDate ?? -1
        return "\(size)-\(written)"
    }

    /// The edit time of a saved attachment, as part of the identity of the
    /// view task that draws its thumbnail. Sync and the pad both set it when
    /// the file changes, so a thumbnail on screen is drawn again even when
    /// the file keeps its path.
    static func editStamp(of attachment: NSManagedObject) -> String {
        guard attachment.entity.attributesByName["userModifiedAt"] != nil,
              let edited = attachment.value(forKey: "userModifiedAt") as? Date else { return "0" }
        return String(edited.timeIntervalSinceReferenceDate)
    }

    /// The part of a staged PDF's thumbnail identity that stands for its
    /// content, for the view task that draws the thumbnail. A manuscript
    /// sketch is redrawn under the same id and page, and two drawings can be
    /// the same length, so a sketch is identified by its bytes. Any other
    /// staged PDF never changes under its id; its length is enough, and a
    /// large score is not hashed every time its tile is laid out.
    static func stagedPDFContentIdentity(_ data: Data, isSketch: Bool) -> String {
        isSketch ? ContentFingerprint.of(data) : String(data.count)
    }

    /// Generates (and caches) a thumbnail for staged PDF data.
    /// - Parameter page: Human-visible PDF page number. `nil` preserves existing page-1 behaviour.
    /// - Note: Synchronous renderer is intended to be called off-main by callers.
    static func generatePDFThumbnail(data: Data, cacheKey: String, size: CGSize = CGSize(width: 256, height: 256), page: Int? = nil) -> UIImage? {
        let pageNumber = normalizedPDFThumbnailPage(page)
        // Keyed by what the bytes ARE, not how many there are: a manuscript
        // sketch drawn on again keeps its id and can keep its length.
        let key = "pdf-data:\(cacheKey):\(ContentFingerprint.of(data)):page:\(pageNumber):\(Int(size.width))x\(Int(size.height))" as NSString
        if let cached = _PDFThumbnailCache.shared.cache.object(forKey: key) { return cached }
        guard let document = PDFDocument(data: data), let pdfPage = document.page(at: pageNumber - 1) else { return nil }
        let image = renderPDFPage(pdfPage, size: size)
        _PDFThumbnailCache.shared.cache.setObject(image, forKey: key)
        return image
    }

    private static func normalizedPDFThumbnailPage(_ page: Int?) -> Int {
        max(page ?? 1, 1)
    }

    private static func renderPDFPage(_ page: PDFPage, size: CGSize) -> UIImage {
        let bounds = page.bounds(for: .mediaBox)
        // PDFKit rotates when drawing. Fit and centre the displayed page
        // using its rotated dimensions, keeping the original media origin.
        let displayed = page.rotation % 180 == 0 ? bounds.size : CGSize(width: bounds.height, height: bounds.width)
        let scale = min(size.width / max(displayed.width, 1), size.height / max(displayed.height, 1))
        let drawSize = CGSize(width: displayed.width * scale, height: displayed.height * scale)
        let origin = CGPoint(x: (size.width - drawSize.width) / 2, y: (size.height - drawSize.height) / 2)

        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            // Paper is white in either appearance. A page with no background
            // of its own would otherwise show whatever colour this thread
            // resolved, which can be black (C-286).
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))

            context.cgContext.saveGState()
            context.cgContext.translateBy(x: origin.x, y: origin.y + drawSize.height)
            context.cgContext.scaleBy(x: scale, y: -scale)
            context.cgContext.translateBy(x: -bounds.origin.x, y: -bounds.origin.y)
            page.draw(with: .mediaBox, to: context.cgContext)
            context.cgContext.restoreGState()
        }
    }
    #endif

    // MARK: - Public API

    static func saveData(_ data: Data, suggestedName: String, ext: String) throws -> String {
        let dir = try ensureDocumentsDir()
        let filename = uniqueFilename(base: suggestedName, ext: ext, in: dir)
        let url = dir.appendingPathComponent(filename, isDirectory: false)
        try data.write(to: url, options: [.atomic])
        applyPermanentMediaBackupPolicy(url)
        return url.path
    }

    /// Writes data to Documents and returns (path, rollback) where rollback removes the file if invoked.
    static func saveDataWithRollback(_ data: Data, suggestedName: String, ext: String) throws -> (path: String, rollback: () -> Void) {
        #if DEBUG
        if UnitTestHost.isActive, let fault = unitTestWriteFault, let error = fault(suggestedName, ext) { throw error }
        #endif
        let dir = try ensureDocumentsDir()
        let filename = uniqueFilename(base: suggestedName, ext: ext, in: dir)
        let url = dir.appendingPathComponent(filename, isDirectory: false)
        try data.write(to: url, options: [.atomic])
        applyPermanentMediaBackupPolicy(url)
        let rollback = { removeIfExists(path: url.path) }
        return (url.path, rollback)
    }

    
    /// Phase 2 (C-4): persisted attachment media now participates in ordinary Apple
    /// device backup.
    ///
    /// This used to set `isExcludedFromBackup = true` on every persisted attachment. That
    /// arrived in `5c845e2` — "Local Attachment Deletion & Filesystem Hygiene Hardening" —
    /// grouped with four orphan/tmp cleanup fixes and declared "no behavior changes". No
    /// rationale for excluding permanent user media was recorded anywhere. It was never a
    /// durability decision; it was collateral in a hygiene commit, and the consequence was
    /// that a device restore returned a journal whose media was all missing.
    ///
    /// Deliberately left as a call site rather than deleted outright, so the reversal is
    /// findable from the four places that used to exclude.
    private static func applyPermanentMediaBackupPolicy(_ url: URL) {
        BackupPolicy.include(url)
    }

// Best-effort removal helper (safe no-op if missing)
    static func removeIfExists(path: String) {
        let fm = FileManager.default
        // Resolve rather than trusting the stored absolute path. On the rollback paths
        // that call this the path is always current, so step 1 of the resolver hits and
        // nothing changes; after a restore it is what stops the removal silently missing.
        let target = (AttachmentPathResolver.resolve(path) ?? URL(fileURLWithPath: path)).standardizedFileURL

        if isProtectedScoreLibraryURL(target) {
            #if DEBUG
            print("[AttachmentStore] removeIfExists — protected score-library file from rollback deletion: \(target.path)")
            #endif
            return
        }

        if fm.fileExists(atPath: target.path) {
            try? fm.removeItem(at: target)
        }
    }

    #if DEBUG
    static func fileSize(atURL url: URL) -> Int64 {
        if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path), let size = attrs[.size] as? NSNumber {
            return size.int64Value
        }
        return 0
    }

    static func fileSize(atPath path: String) -> Int64 {
        return fileSize(atURL: URL(fileURLWithPath: path))
    }
    #endif

    /// Delete a single attachment file on disk.
    /// - Note: Best-effort, constrained to the app's Documents directory for safety.
    static func deleteAttachmentFile(at url: URL) {
        let fm = FileManager.default

        guard let docs = try? ensureDocumentsDir().standardizedFileURL else {
            #if DEBUG
            print("[AttachmentStore] deleteAttachmentFile — unable to resolve Documents directory")
            #endif
            return
        }

        let normalized = url.standardizedFileURL
        let rootPath = docs.path.hasSuffix("/") ? docs.path : docs.path + "/"

        // Safety guard: refuse to delete anything outside Documents.
        guard normalized.path.hasPrefix(rootPath) else {
            #if DEBUG
            print("[AttachmentStore] deleteAttachmentFile — refusing to delete outside Documents: \(normalized.path)")
            #endif
            return
        }

        // Score-library PDFs are source documents, not attachment-owned media.
        // Phase 7 score attachments reference Documents/Scores originals directly;
        // attachment cleanup paths must never remove those source PDFs.
        if isProtectedScoreLibraryURL(normalized) {
            #if DEBUG
            print("[AttachmentStore] deleteAttachmentFile — protected score-library file from attachment deletion: \(normalized.path)")
            #endif
            return
        }

        if fm.fileExists(atPath: normalized.path) {
            do {
                try fm.removeItem(at: normalized)
            } catch {
                #if DEBUG
                print("[AttachmentStore] deleteAttachmentFile — failed to remove \(normalized.path): \(error)")
                #endif
            }
        } else {
            #if DEBUG
            print("[AttachmentStore] deleteAttachmentFile — file not found at path: \(normalized.path)")
            #endif
        }
    }

    /// Convenience overload for Core Data `fileURL` String attributes.
    ///
    /// **Phase 2 (C-4): this resolves before deleting.** Every deletion path in the app
    /// arrives here holding a raw `Attachment.fileURL` value, and that value is an
    /// absolute path containing the app container's UUID — which changes on restore. Left
    /// as a raw path, `deleteAttachmentFile(at:)` finds no file, returns silently, and the
    /// media is orphaned on disk forever with nothing in the UI to show for it. The defect
    /// was unreachable before C-4 only because the media never survived a restore at all.
    static func deleteAttachmentFile(atPath path: String) {
        guard let resolved = AttachmentPathResolver.resolve(path) else {
            #if DEBUG
            print("[AttachmentStore] deleteAttachmentFile — unresolved stored path; nothing deleted")
            #endif
            return
        }
        deleteAttachmentFile(at: resolved)
    }

    /// Batch helper for URL-based deletions.
    static func deleteAttachmentFiles(at urls: [URL]) {
        urls.forEach { deleteAttachmentFile(at: $0) }
    }

    /// Batch helper for String path deletions.
    static func deleteAttachmentFiles(atPaths paths: [String]) {
        paths.forEach { deleteAttachmentFile(atPath: $0) }
    }

    /// Creates and attaches a Core Data `Attachment` to a session.
    /// NOTE: We ONLY set the inverse (`att.session = session`). Core Data keeps the other side in sync.
    @MainActor
    @discardableResult
    static func addAttachment(kind: AttachmentKind,
                              filePath: String,
                              to session: Session,
                              isThumbnail: Bool,
                              displayName: String? = nil,
                              ctx: NSManagedObjectContext) throws -> Attachment {
        let att = Attachment(context: ctx)
        if att.value(forKey: "id") == nil { att.setValue(UUID(), forKey: "id") }
        if att.value(forKey: "createdAt") == nil { att.setValue(Date(), forKey: "createdAt") }

        att.setValue(kind.rawValue, forKey: "kind")
        att.setValue(filePath,      forKey: "fileURL")
        att.setValue(isThumbnail,   forKey: "isThumbnail")
        if let displayName {
            let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                att.setValue(trimmed, forKey: "displayName")
            }
        }

        // Inverse relationship is enough; avoid assigning to session.attachments directly.
        att.setValue(session,       forKey: "session")

        // 🔐 V4 hardening: ensure ownerUserID is stamped
        if let uid = PersistenceController.shared.currentUserID, !uid.isEmpty {
            att.setValue(uid, forKey: "ownerUserID")
        } else if let sid = (session.value(forKey: "ownerUserID") as? String), !sid.isEmpty {
            // Inherit from session if available
            att.setValue(sid, forKey: "ownerUserID")
        }
        // (If neither branch applies, PersistenceController's WillSave observer/backfill will still cover it.)

        return att
    }

    // MARK: - Replace / Adopt Temp Export

    /// Atomically replace an existing attachment file with a new exported temp file.
    /// - Parameters:
    ///   - tempURL: A file URL in a temporary location (e.g., /tmp) returned by the trimmer/exporter.
    ///   - existingPath: The current attachment's file path (Documents) to be replaced.
    ///   - kind: The attachment kind (used to choose extension and poster regeneration for video).
    /// - Returns: The final path (String) of the adopted file inside Documents.
    /// - Behavior:
    ///   1. Moves the temp file into Documents atomically (unique filename if needed).
    ///   2. Deletes the old/original file.
    ///   3. Clears any cached poster for the old path and regenerates for the new path (video only).
    ///   4. Returns the new file path.
    /// - Notes:
    ///   - This method is constrained to Documents for safety.
    static func replaceAttachmentFile(withTempURL tempURL: URL, forExistingPath existingPath: String, kind: AttachmentKind) throws -> String {
        let fm = FileManager.default
        let docs = try ensureDocumentsDir()

        // Determine extension from kind, but preserve incoming extension if present.
        let incomingExt = tempURL.pathExtension
        let defaultExt: String
        switch kind {
        case .audio: defaultExt = incomingExt.isEmpty ? "m4a" : incomingExt
        case .video: defaultExt = incomingExt.isEmpty ? "mp4" : incomingExt
        case .image: defaultExt = incomingExt.isEmpty ? "jpg" : incomingExt
        case .file:  defaultExt = incomingExt.isEmpty ? (tempURL.pathExtension.isEmpty ? "dat" : tempURL.pathExtension) : incomingExt
        case .pdf:   defaultExt = incomingExt.isEmpty ? "pdf" : incomingExt
        }

        // Target filename: reuse base name from existingPath when possible to avoid churn.
        let existingURL = URL(fileURLWithPath: existingPath)
        let base = existingURL.deletingPathExtension().lastPathComponent
        let candidateName = base.isEmpty ? UUID().uuidString : base
        let finalFilename = uniqueFilename(base: candidateName, ext: defaultExt, in: docs)
        let finalURL = docs.appendingPathComponent(finalFilename, isDirectory: false)

        #if DEBUG
        let originalSize = fileSize(atPath: existingPath)
        let tempSize = fileSize(atURL: tempURL)
        print("[AttachmentStore] replace begin\n  original=\(existingPath) size=\(originalSize)\n  temp=\(tempURL.path) size=\(tempSize)\n  final=\(finalURL.path)")
        #endif

        // Move temp into Documents (atomic move removes tempURL path on success).
        try fm.moveItem(at: tempURL, to: finalURL)
        applyPermanentMediaBackupPolicy(finalURL)

        // Delete old/original file (best-effort, restricted to Documents).
        deleteAttachmentFile(atPath: existingPath)

        // Invalidate poster cache for old path and prewarm for new video path.
        #if canImport(UIKit)
        if kind == .video {
            _PosterCache.shared.cache.removeObject(forKey: existingURL.path as NSString)
            _ = generateVideoPoster(url: finalURL)
        }
        #endif

        #if DEBUG
        let finalSize = fileSize(atURL: finalURL)
        print("[AttachmentStore] replace done\n  final=\(finalURL.path) size=\(finalSize)")
        #endif

        return finalURL.path
    }

    /// C-283. Give a save attempt its own permanent path. Keep the export
    /// available for retry and leave the saved recording untouched.
    static func prepareClipReplacement(draft: URL, original: URL) throws -> URL {
        let fm = FileManager.default
        let docs = try ensureDocumentsDir()
        let name = uniqueFilename(base: original.deletingPathExtension().lastPathComponent,
                                  ext: draft.pathExtension, in: docs)
        let result = docs.appendingPathComponent(name)
        do { try fm.linkItem(at: draft, to: result) }
        catch { try fm.copyItem(at: draft, to: result) }
        applyPermanentMediaBackupPolicy(result)
        return result
    }

    /// Adopt a temp export as a new file in Documents (used for Save-as-New flows).
    /// - Returns: Final path in Documents.
    static func adoptTempExport(_ tempURL: URL, suggestedName: String, kind: AttachmentKind) throws -> String {
        let docs = try ensureDocumentsDir()
        // C-77 — the temp export's own extension is the truth when it has one;
        // otherwise the kind's container, from the one place that decides it.
        //
        // **ONE DISCLOSED BEHAVIOUR CHANGE:** this fallback previously said
        // `mp4` for video and now says `mov`, because that is the app's own
        // video container everywhere else. It is reachable only when a temp
        // export carries NO extension, which the export paths always set, so it
        // is effectively dead — but it is a change, and it is recorded rather
        // than absorbed.
        let ext = tempURL.pathExtension.isEmpty
            ? AttachmentImportPolicy.defaultExtension(for: kind)
            : tempURL.pathExtension
        let filename = uniqueFilename(base: suggestedName, ext: ext, in: docs)
        let finalURL = docs.appendingPathComponent(filename, isDirectory: false)
        try FileManager.default.moveItem(at: tempURL, to: finalURL)
        applyPermanentMediaBackupPolicy(finalURL)
        #if canImport(UIKit)
        if kind == .video { _ = generateVideoPoster(url: finalURL) }
        #endif
        return finalURL.path
    }

    // MARK: - Helpers

    /// Whether `url` is a Scores-library PDF (`Documents/Scores`), which no
    /// attachment cleanup may remove: a score attached from the library points
    /// at the library's own file (C-138).
    static func isLibraryScoreFile(_ url: URL) -> Bool { isProtectedScoreLibraryURL(url) }

    private static func isProtectedScoreLibraryURL(_ url: URL) -> Bool {
        guard let documents = try? ensureDocumentsDir().standardizedFileURL else { return false }
        let target = url.standardizedFileURL
        let scoresDirectory = documents.appendingPathComponent("Scores", isDirectory: true).standardizedFileURL
        let scoresRoot = scoresDirectory.path.hasSuffix("/") ? scoresDirectory.path : scoresDirectory.path + "/"
        return target.path.hasPrefix(scoresRoot)
    }

    #if DEBUG
    /// P6-I-01 — TEST-ONLY. A permanent-media root used ONLY inside a hosted
    /// unit-test run (`UnitTestHost.isActive`); ignored in every ordinary Debug
    /// launch and absent from Release. Same shape and same restrictions as
    /// `StagingStore.unitTestRootOverride`: process-global, so it is set and
    /// cleared by one test class at a time and never while its writes could
    /// still run.
    ///
    /// It exists so a write fault can be established against a disposable
    /// directory. Without it, the only way to make `saveDataWithRollback` throw
    /// would be to interfere with the real Documents directory.
    nonisolated(unsafe) static var unitTestDocumentsRootOverride: URL?

    /// P6-I-01 — TEST-ONLY write fault, same shape and restrictions as
    /// `StagingStore.unitTestRefsHook`. Returning an error from it makes that one
    /// `saveDataWithRollback` call throw, which is the only way to exercise
    /// "the THIRD attachment fails" — a read-only directory fails all of them,
    /// and `uniqueFilename` renames around a pre-placed obstacle rather than
    /// colliding with it.
    ///
    /// The read-only-directory fault is still used as the control that proves
    /// the real filesystem path throws too, so this hook is never the only
    /// evidence that a failure is reachable.
    nonisolated(unsafe) static var unitTestWriteFault: ((_ suggestedName: String, _ ext: String) -> Error?)?
    #endif

    private static func ensureDocumentsDir() throws -> URL {
        #if DEBUG
        if UnitTestHost.isActive, let root = unitTestDocumentsRootOverride { return root }
        #endif
        guard let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            throw NSError(domain: "AttachmentStore", code: 1, userInfo: [NSLocalizedDescriptionKey: "Documents directory missing"])
        }
        return url
    }

    /// The stem is often a member-typed audio title, so it must be made safe for
    /// one path component. A "/" used to reach `data.write` unchanged — a title
    /// like "Bach 1/2" pointed the write into a directory that does not exist,
    /// and every save of that session failed. Also strips control characters,
    /// leading dots (hidden files) and caps the length well under NAME_MAX.
    static func safeFilenameStem(_ base: String) -> String {
        var s = String(base.unicodeScalars.map { scalar -> Character in
            if scalar == "/" || scalar == ":" { return "-" }
            if CharacterSet.controlCharacters.contains(scalar) { return " " }
            return Character(scalar)
        })
        s = s.trimmingCharacters(in: .whitespacesAndNewlines)
        while s.hasPrefix(".") { s.removeFirst() }
        // 200 bytes leaves room for "-NNN.ext" inside the 255-byte limit.
        while s.utf8.count > 200 { s.removeLast() }
        s = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return s.isEmpty ? UUID().uuidString : s
    }

    private static func uniqueFilename(base: String, ext: String, in dir: URL) -> String {
        let safeBase = safeFilenameStem(base)
        var candidate = "\(safeBase).\(ext)"
        var idx = 1
        while FileManager.default.fileExists(atPath: dir.appendingPathComponent(candidate).path) {
            candidate = "\(safeBase)-\(idx).\(ext)"
            idx += 1
        }
        return candidate
    }

    // MARK: - Delete Account v2 (Local Factory Reset)

    /// The one authoritative extension set for every factory-reset file sweep.
    ///
    /// C-28: this used to be a literal here and a SECOND, SHORTER literal in
    /// `LocalFactoryReset.wipeTemporaryMediaArtifactsBestEffort`. The tmp list
    /// omitted `pdf`, so a received PDF exported via Save to Files — which
    /// copies into `tmp/` first — survived Erase All, as did every page subset
    /// written by `PDFSubsetExporter`. Two lists that must agree and no reason
    /// for them to differ is a drift defect waiting to happen; one set removes
    /// the class rather than re-aligning the instance.
    ///
    /// Scope is deliberate: this constrains the sweep to media and documents
    /// Études itself writes, so a reset cannot delete unrelated user files that
    /// happen to share a directory.
    static let factoryResetSweepExtensions: Set<String> = [
        "m4a", "mp4", "mov", "m4v", "jpg", "jpeg", "png",
        "heic", "wav", "aif", "aiff", "caf", "dat", "pdf"
    ]

    /// Best-effort wipe of attachment media persisted in the app's Documents directory.
    /// - Important: Constrained to common media extensions to avoid deleting unrelated user documents.
    static func wipeDocumentsAttachmentsForFactoryReset() {
        let fm = FileManager.default
        guard let docs = fm.urls(for: .documentDirectory, in: .userDomainMask).first?.standardizedFileURL else {
            print("[AttachmentStore] wipeDocumentsAttachmentsForFactoryReset — unable to resolve Documents directory")
            return
        }

        let exts = factoryResetSweepExtensions
        guard let items = try? fm.contentsOfDirectory(at: docs, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]) else {
            print("[AttachmentStore] wipeDocumentsAttachmentsForFactoryReset — unable to list Documents")
            return
        }

        for url in items {
            let ext = url.pathExtension.lowercased()
            guard exts.contains(ext) else { continue }
            do {
                try fm.removeItem(at: url)
            } catch {
                print("[AttachmentStore] wipeDocumentsAttachmentsForFactoryReset — failed to remove \(url.lastPathComponent): \(error)")
            }
        }
    }

}
