// CHANGE-ID: 20260623_151500_ManualScoreAttach
// SCOPE: AESV score-reference attachment helpers: score card UI, page selection state, existing score detection, and commit-by-reference path.
// SEARCH-TOKEN: 20260623_MANUAL_SCORE_ATTACH_AESV_ATTACHMENTS

// CHANGE-ID: 20260610_1430_PDFPhase2A
// SCOPE: PDF Scores Phase 2A — metadata-only PDF page selection; staged-to-persisted UUID migration; selected-page viewer routing and display labels.
// SEARCH-TOKEN: 20260610_1430-PDF-PAGE-SELECTION
// CHANGE-ID: 20260609_205400_AESVPersistedPDFThumbnailURL
// SCOPE: AESV — restore persisted PDF attachment thumbnails by using existing file URLs before staged data fallback.
// SEARCH-TOKEN: 20260609_205400_AESVPersistedPDFThumbnailURL
// CHANGE-ID: 20260609_201500_AESV_PDFTitleEditing
// SCOPE: AESV — route PDF score titles through existing AttachmentViewer rename metadata flow.
// SEARCH-TOKEN: 20260609_201500_AESV_PDFTitleEditing
// CHANGE-ID: 20260607_1115_AttachmentDisplayName
// SCOPE: Attachment display names for imported PDFs/files; persist optional Attachment.displayName and use it in SessionDetailView.
// SEARCH-TOKEN: 20260607_1115-ATTACHMENT-DISPLAY-NAME
// CHANGE-ID: 20260605_192500_AESV_AttachmentPass1
// SCOPE: AddEditSessionView — extract attachment viewer/plumbing into AddEditSessionView+Attachments without UI or logic changes.
// SEARCH-TOKEN: 20260605_192500_AESV_AttachmentPass1

import SwiftUI
import CoreData
import PhotosUI
import UniformTypeIdentifiers
import AVFoundation
import UIKit

// MARK: - Attachment Viewer Request (AESV)
// CHANGE-ID: 20260607_1820_PDFViewerParity
// SCOPE: Include staged PDFs in AESV visual viewer request so they open in PDFScoreView.
// SEARCH-TOKEN: 20260607_1820-PDF-VIEWER-PARITY
// Atomic presentation payload for AttachmentViewerView.
// This is AESV-scoped and matches PRDV’s launch contract: visual (images+videos) vs audio-only.
struct AESVAttachmentViewerRequest: Identifiable {
    enum Mode {
        case visual
        case audio
    }

    let id = UUID()
    let mode: Mode
    let startIndex: Int

    let imageURLs: [URL]
    let videoURLs: [URL]
    let audioURLs: [URL]
    let pdfURLs: [URL]
    let viewerAttachmentIDs: [UUID]
}

/// A manuscript sketch opened from the editor to be drawn on again.
struct AESVSketchEditRequest: Identifiable {
    /// The attachment's id.
    let id: UUID
    let sketch: ManuscriptSketch
    let title: String
    let recovery: ManuscriptSketchRecovery.Opening
}

struct AESVScorePageSelection {
    var pages: [Int]?
    var hasSelection: Bool
}

extension AddEditSessionView {

    // MARK: - Score Attachments (first-class score references)

    var scoreAttachmentItems_AESV: [ScoreLibraryItem] {
        let lookup = Dictionary(uniqueKeysWithValues: ScoreLibraryStore.shared.items.map { ($0.id, $0) })
        var seen = Set<UUID>()
        return attachedScoreIDs_AESV.compactMap { id in
            guard seen.insert(id).inserted else { return nil }
            return lookup[id]
        }
    }

    func attachScore_AESV(_ score: ScoreLibraryItem) {
        guard !attachedScoreIDs_AESV.contains(score.id) else { return }
        attachedScoreIDs_AESV.append(score.id)
    }

    func selectedPagesForScore_AESV(_ id: UUID) -> [Int]? {
        PDFSelectedPagesStore.sanitized(scorePageSelections_AESV[id]?.pages)
    }

    func setSelectedPagesForScore_AESV(_ pages: [Int]?, id: UUID) {
        scorePageSelections_AESV[id] = AESVScorePageSelection(
            pages: PDFSelectedPagesStore.sanitized(pages),
            hasSelection: true
        )
    }

    func selectionSummaryForScore_AESV(_ id: UUID) -> String? {
        guard let selection = scorePageSelections_AESV[id], selection.hasSelection else { return nil }
        return PDFSelectedPagesFormatter.summary(for: selection.pages)
    }

    func isScoreSelection_AESV(_ id: UUID, matching pages: [Int]?) -> Bool {
        guard let selection = scorePageSelections_AESV[id], selection.hasSelection else {
            return PDFSelectedPagesStore.sanitized(pages) == nil
        }
        return PDFSelectedPagesStore.sanitized(selection.pages) == PDFSelectedPagesStore.sanitized(pages)
    }

    @ViewBuilder
    func scoreSelectionOption_AESV(title: String, pages: [Int]?, id: UUID) -> some View {
        Button {
            setSelectedPagesForScore_AESV(pages, id: id)
        } label: {
            HStack(spacing: Theme.Spacing.m) {
                Image(systemName: isScoreSelection_AESV(id, matching: pages) ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(
                        isScoreSelection_AESV(id, matching: pages)
                        ? AnyShapeStyle(Theme.Colors.accent)
                        : AnyShapeStyle(Theme.Colors.secondaryText.opacity(0.65))
                    )
                    .frame(width: 22, height: 22)

                Text(title)
                    .font(.footnote)
                    .foregroundStyle(Theme.Colors.secondaryText)

                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    func scoreCustomSelectionOption_AESV(_ score: ScoreLibraryItem) -> some View {
        Button {
            scorePageSelectionRequest_AESV = PDFPageSelectionRequest(
                id: score.id,
                pageCount: max(score.pageCount, 1)
            )
        } label: {
            HStack(spacing: Theme.Spacing.m) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Colors.secondaryText.opacity(0.65))
                    .frame(width: 22, height: 22)

                Text("Custom…")
                    .font(.footnote)
                    .foregroundStyle(Theme.Colors.secondaryText)

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.Colors.secondaryText.opacity(0.55))
            }
            .contentShape(Rectangle())
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    func scoreAttachmentRow_AESV(_ score: ScoreLibraryItem) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(score.title)
                        .font(Theme.Text.body)

                    if let summary = selectionSummaryForScore_AESV(score.id) {
                        Text(summary)
                            .font(.footnote)
                            .foregroundStyle(Theme.Colors.secondaryText)
                    }
                }

                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: 2) {
                scoreSelectionOption_AESV(title: "Entire document", pages: nil, id: score.id)
                scoreCustomSelectionOption_AESV(score)
            }
        }
        .padding(.vertical, 2)
    }

    var scoreAttachmentsSection_AESV: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("Scores").sectionHeader()

            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                ForEach(scoreAttachmentItems_AESV) { score in
                    scoreAttachmentRow_AESV(score)
                }
            }
        }
    }

    func scoreLibraryItemMatchingURL_AESV(_ url: URL) -> ScoreLibraryItem? {
        let targetPath = url.standardizedFileURL.path
        return ScoreLibraryStore.shared.items.first { item in
            ScoreLibraryStore.shared.url(for: item).standardizedFileURL.path == targetPath
        }
    }

    func commitScoreAttachments_AESV(to session: Session, ctx: NSManagedObjectContext) {
        pendingScoreFinalisations_AESV.removeAll()
        let fileManager = FileManager.default
        var committedScoreIDs = Set<UUID>()

        for score in scoreAttachmentItems_AESV {
            guard committedScoreIDs.insert(score.id).inserted else { continue }

            if let existingAttachmentID = existingScoreAttachmentIDsByScoreID_AESV[score.id] {
                let url = ScoreLibraryStore.shared.url(for: score)
                // P6-I-01 — DEFERRED. Writing privacy and pages for an already
                // persisted score here would edit durable state during an attempt
                // that may yet fail.
                pendingScoreFinalisations_AESV.append((existingAttachmentID, url, selectedPagesForScore_AESV(score.id), nil))
                continue
            }

            let url = ScoreLibraryStore.shared.url(for: score)
            guard fileManager.fileExists(atPath: url.path) else {
                #if DEBUG
                print("AESV manual score attach skipped missing score PDF: \(url.path)")
                #endif
                continue
            }

            do {
                let created = try AttachmentStore.addAttachment(
                    kind: .pdf,
                    filePath: url.path,
                    to: session,
                    isThumbnail: false,
                    displayName: score.title,
                    ctx: ctx
                )

                if let finalID = created.value(forKey: "id") as? UUID {
                    // P6-I-01 — DEFERRED, and this one is a RETRY defect.
                    //
                    // `existingScoreAttachmentIDsByScoreID_AESV[score.id] = finalID`
                    // used to run here. If the save then failed, the row was
                    // undone but the map still held its final id — so the retry
                    // took the "already attached" branch above and SKIPPED
                    // recreating it, and the session saved without the score.
                    // The map is now written in finalise, after the save.
                    pendingScoreFinalisations_AESV.append((finalID, url, selectedPagesForScore_AESV(score.id), score.id))
                }
            } catch {
                #if DEBUG
                print("AESV manual score attach failed: \(error)")
                #endif
            }
        }
    }

    // MARK: - Attachments (preload, stage & commit)

    /// Preload existing Core Data attachments so they appear in the grid during Edit (no duplication on save).
    func preloadExistingAttachments() {
        guard let s = session else { return }
        // Try to fetch via relationship; fall back to fetch request if needed.
        var existing: [Attachment] = []
        if let set = s.value(forKey: "attachments") as? Set<Attachment> {
            existing = Array(set)
        } else {
            let req: NSFetchRequest<Attachment> = Attachment.fetchRequest()
            req.predicate = NSPredicate(format: "session == %@", s.objectID)
            existing = (try? viewContext.fetch(req)) ?? []
        }

        // Sort by createdAt if available for stable order
        existing.sort {
            let a = ($0.value(forKey: "createdAt") as? Date) ?? .distantPast
            let b = ($1.value(forKey: "createdAt") as? Date) ?? .distantPast
            return a < b
        }

        // Map Core Data attachments into staged rows (image data for previews; icons for others).
        for a in existing {
            let kindStr = (a.value(forKey: "kind") as? String) ?? "file"
            let kind = AttachmentKind(rawValue: kindStr) ?? .file
            let id = (a.value(forKey: "id") as? UUID) ?? UUID()

            if let path = a.value(forKey: "fileURL") as? String, !path.isEmpty {
                if let url = resolveStoredFileURL(at: path) {
                    existingAttachmentURLMap[id] = url
                    if kind == .pdf, ManuscriptSketchFile.carriesSketch(url) { sketchAttachmentIDs_AESV.insert(id) }

                    if kind == .pdf, let score = scoreLibraryItemMatchingURL_AESV(url) {
                        if !attachedScoreIDs_AESV.contains(score.id) {
                            attachedScoreIDs_AESV.append(score.id)
                        }
                        existingScoreAttachmentIDsByScoreID_AESV[score.id] = id
                        scorePageSelections_AESV[score.id] = AESVScorePageSelection(
                            pages: PDFSelectedPagesStore.sanitized(PDFSelectedPagesStore.pages(for: id)),
                            hasSelection: PDFSelectedPagesStore.sanitized(PDFSelectedPagesStore.pages(for: id)) != nil
                        )
                        continue
                    }
                }
            }


            // For audio attachments, populate the temporary names map used for captions
            if kind == .audio {
                if let path = a.value(forKey: "fileURL") as? String, !path.isEmpty {
                    let filename = (path as NSString).lastPathComponent
                    let stem = (filename as NSString).deletingPathExtension
                    if !stem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        let key = "stagedAudioNames_temp"
                        var dict = UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:]
                        dict[id.uuidString] = stem
                        UserDefaults.standard.set(dict, forKey: key)
                    }
                }
            }

            var data = Data()
            if kind == .image, let path = a.value(forKey: "fileURL") as? String, !path.isEmpty {
                if let d = loadImageData(at: path) { data = d }
            }

            // Stage item and remember it's existing to avoid duplication on save.
            let staged = StagedAttachment(id: id, data: data, kind: kind, selectedPages: PDFSelectedPagesStore.pages(for: id))
            stagedAttachments.append(staged)
            existingAttachmentIDs.insert(id)

            if (a.value(forKey: "isThumbnail") as? Bool) == true {
                // Do not surface an invalid thumbnail if the attachment is private.
                let storedPath = (a.value(forKey: "fileURL") as? String) ?? ""
                let resolvedURL = resolveStoredFileURL(at: storedPath)
                if !isPrivate(id: id, url: resolvedURL) {
                    selectedThumbnailID = id
                }
            }
        }
    }

    
    /// Resolves a stored Attachment.fileURL string into a valid on-disk file URL.
    /// Mirrors the resolution strategy used by loadImageData(at:), but returns URL without loading bytes.
    func resolveStoredFileURL(at pathOrURLString: String) -> URL? {
        AttachmentPathResolver.resolve(pathOrURLString)
    }

/// Reads image bytes for a stored Attachment.fileURL value.
    /// Phase 2 (C-4): location is decided by the canonical resolver; this only loads bytes.
    func loadImageData(at pathOrURLString: String) -> Data? {
        guard let url = AttachmentPathResolver.resolve(pathOrURLString) else { return nil }
        if let ui = UIImage(contentsOfFile: url.path),
           let jpg = ui.jpegData(compressionQuality: 0.85) {
            return jpg
        }
        return try? Data(contentsOf: url)
    }

    @discardableResult
    func stageData(_ data: Data, kind: AttachmentKind, displayName: String? = nil, sourceFormat: MediaFormat? = nil) -> UUID {
        let id = UUID()
        // For staged videos (e.g. imported from the photo library), write a temporary
        // surrogate file so that VideoPosterView can resolve a real URL and generate
        // a poster frame while we are still in edit mode. This uses the same
        // extension mapping as the persisted attachments.
        if kind == .video {
            // UNIT 1: prefer the validated source format over the kind default.
            let ext: String = sourceFormat?.fileExtension
                ?? AttachmentImportPolicy.defaultExtension(for: kind)
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(id.uuidString)
                .appendingPathExtension(ext)
            try? data.write(to: tempURL, options: .atomic)
        }
        // C-78 — an imported audio file keeps its name, from the shared rule.
        // Seeded before the append so the first render already sees it.
        AttachmentImportPolicy.seedImportedAudioTitle(stagedID: id, kind: kind, displayName: displayName)
        stagedAttachments.append(StagedAttachment(id: id, data: data, kind: kind, sourceFormat: sourceFormat))
        if kind == .pdf, ManuscriptSketchFile.carriesSketch(data: data) { sketchAttachmentIDs_AESV.insert(id) }

        if kind == .file || kind == .pdf {
            let trimmed = (displayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                let displayNamesKey = "stagedAttachmentDisplayNames_temp"
                var displayNames = (UserDefaults.standard.dictionary(forKey: displayNamesKey) as? [String: String]) ?? [:]
                displayNames[id.uuidString] = trimmed
                UserDefaults.standard.set(displayNames, forKey: displayNamesKey)
            }
        }

        // No auto-thumbnail: thumbnail is set only via explicit user intent (⭐).
        return id
    }

    // MARK: Manuscript sketches

    func openSketchForEditing_AESV(_ att: StagedAttachment) {
        let saved = existingAttachmentIDs.contains(att.id)
        // A sketch this editor already holds from the pad keeps its copy. A
        // saved one has one copy per attachment, so an edit lost when the app
        // stopped is found again here. Anything else starts a copy of its own.
        let heldKey = sketchRecovery_AESV.key(for: att.id)
        let recovery = ManuscriptSketchRecovery.Opening.reopening(
            key: heldKey ?? (saved ? ManuscriptSketchRecovery.key(forSaved: att.id) : ManuscriptSketchRecovery.newKey()),
            attachment: saved ? att.id : nil,
            held: heldKey != nil)
        do {
            let sketch: ManuscriptSketch
            if saved, let url = existingAttachmentURLMap[att.id] {
                sketch = try ManuscriptSketchFile.read(url)
            } else {
                sketch = try ManuscriptSketchFile.read(data: att.data)
            }
            sketchEdit_AESV = AESVSketchEditRequest(id: att.id, sketch: sketch, title: sketchTitle_AESV(att.id), recovery: recovery)
        } catch {
            consentState.present(notice: "This sketch can't be opened for editing.")
        }
    }

    /// A sketch's name, from where the editor keeps a PDF attachment's name:
    /// the saved record, or the staged names for one not saved yet.
    func sketchTitle_AESV(_ id: UUID) -> String {
        var name: String?
        if existingAttachmentIDs.contains(id) {
            let req: NSFetchRequest<Attachment> = Attachment.fetchRequest()
            req.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            req.fetchLimit = 1
            name = (try? viewContext.fetch(req).first)?.value(forKey: "displayName") as? String
        } else {
            name = (UserDefaults.standard.dictionary(forKey: "stagedAttachmentDisplayNames_temp") as? [String: String])?[id.uuidString]
        }
        let trimmed = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? ManuscriptPadView.defaultTitle : trimmed
    }

    /// Names a sketch, exactly as the viewer's Rename names a PDF attachment
    /// here: a saved one on its record at once, a staged one in the staged names.
    func renameSketch_AESV(_ id: UUID, to newTitle: String) {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if existingAttachmentIDs.contains(id) {
            let req: NSFetchRequest<Attachment> = Attachment.fetchRequest()
            req.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            req.fetchLimit = 1
            if let hit = try? viewContext.fetch(req).first {
                hit.setValue(trimmed.isEmpty ? nil : trimmed, forKey: "displayName")
                viewContext.processPendingChanges()
                do { try viewContext.save() } catch { print("Sketch title save error: \(error)") }
            }
        } else {
            var dict = (UserDefaults.standard.dictionary(forKey: "stagedAttachmentDisplayNames_temp") as? [String: String]) ?? [:]
            if trimmed.isEmpty { dict.removeValue(forKey: id.uuidString) } else { dict[id.uuidString] = trimmed }
            UserDefaults.standard.set(dict, forKey: "stagedAttachmentDisplayNames_temp")
        }
        attachmentTitlesRefreshTick &+= 1
    }

    /// Takes the pad's finished PDF for a sketch already attached here. One
    /// not yet saved with the entry is replaced in memory; a SAVED one goes
    /// through `ManuscriptSketchEdits`, which never overwrites it.
    func applyEditedSketch_AESV(_ data: Data, id: UUID) throws {
        if existingAttachmentIDs.contains(id), let current = existingAttachmentURLMap[id] {
            let newPath = try sketchEdits_AESV.place(data, for: id, currentPath: current.path)
            existingAttachmentURLMap[id] = URL(fileURLWithPath: newPath)
        } else if let index = stagedAttachments.firstIndex(where: { $0.id == id }) {
            let old = stagedAttachments[index]
            stagedAttachments[index] = StagedAttachment(id: old.id, data: data, kind: old.kind,
                                                        selectedPages: old.selectedPages, sourceFormat: old.sourceFormat)
            if let surrogate = existingSurrogateURL_edit(id: id, kind: .pdf) { try? data.write(to: surrogate, options: .atomic) }
        }
    }

    /// After the entry's durable save, or on Cancel (`ManuscriptSketchEdits`).
    func settleReplacedSketches_AESV(saved: Bool) {
        guard saved else { return sketchEdits_AESV.settleAfterCancel() }
        sketchEdits_AESV.settleAfterSave { id in
            let req: NSFetchRequest<Attachment> = Attachment.fetchRequest()
            req.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            req.fetchLimit = 1
            guard let rows = try? viewContext.fetch(req) else { return .unknown }
            guard let row = rows.first else { return .gone }
            guard let url = resolveStoredFileURL(at: row.fileURL ?? "") else { return .unknown }
            return .names(url.path)
        }
    }

    func removeStagedAttachment(_ a: StagedAttachment) {
        // A sketch removed here is discarded on purpose: no copy is kept to offer back.
        sketchRecovery_AESV.discarded(a.id)
        PDFSelectedPagesStore.setPages(nil, for: a.id)
        // If this staged item corresponds to an existing Core Data Attachment, mark it for deletion on save.
        if existingAttachmentIDs.contains(a.id) {
            deletedExistingAttachmentIDs.insert(a.id)
        }

        stagedAttachments.removeAll { $0.id == a.id }
        existingAttachmentIDs.remove(a.id)
        if selectedThumbnailID == a.id {
            // No auto-reassign: removing the thumbnail clears it.
            selectedThumbnailID = nil
        }
        cleanupTempArtifacts_AESV_bestEffort(for: a.id, kind: a.kind)
    }


    func localFileSizeBytes(_ url: URL) -> Int64? {
        // Attempt resource values first (works for many URLs, including security-scoped ones if access is granted).
        if let values = try? url.resourceValues(forKeys: [.fileSizeKey]),
           let fileSize = values.fileSize {
            return Int64(fileSize)
        }

        // Fallback to file attributes.
        if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
           let size = attrs[.size] as? NSNumber {
            return size.int64Value
        }

        return nil
    }

    func handleFileImport(_ result: Result<[URL], Error>) {
        if case .success(let urls) = result {
            for url in urls {
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                do {
                    // Preflight publish cap warning (do not block local attach).
                    let limit = Self.publishUploadLimitBytes
                    if let size = localFileSizeBytes(url), size > limit {
                        // UNIT 1b: the size decision now happens at SHARE time,
                        // over the explicitly share-enabled set, where it can
                        // offer a real choice. Warning at import would fire for
                        // attachments the member never intends to share.
                        _ = limit
                    }

                    // UNIT 1 — REFUSE HONESTLY. An unsupported file could never
                    // publish, so accepting it silently only defers the failure
                    // to a publish the member believes succeeded (C-63).
                    guard let format = AttachmentImportPolicy.classify(fileURL: url) else {
                        consentState.present(notice: AttachmentImportPolicy.unsupportedFileMessage)
                        continue
                    }
                    let data = try Data(contentsOf: url)
                    let displayName = userFacingDisplayName(for: url)
                    stageData(data, kind: format.kind, displayName: displayName, sourceFormat: format)
                } catch { print("File import failed for \(url): \(error)") }
            }
        }
    }

    /// C-77 — defers to the shared policy, so both import paths answer from
    /// one place. Unit 1a fixed this view alone and left the other with the old
    /// extension lists; a second copy of the rules was the defect.
    func kindForURL(_ url: URL) -> AttachmentKind {
        AttachmentImportPolicy.kind(forFileURL: url)
    }

    func userFacingDisplayName(for url: URL) -> String? {
        let stem = url.deletingPathExtension().lastPathComponent
        let trimmedStem = stem.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedStem.isEmpty { return trimmedStem }

        let fallback = url.lastPathComponent.trimmingCharacters(in: .whitespacesAndNewlines)
        return fallback.isEmpty ? nil : fallback
    }
    // --- PATCH 8G-AESV: migrate staged privacy → persisted attachment keys ---
    // SEARCH-ANCHOR: func migratePrivacy_AESV(
    func migratePrivacy_AESV(
        fromStagedID stagedID: UUID,
        stagedURL: URL?,
        toNewID newID: UUID,
        newURL: URL?
    ) {
        // Read staged privacy (default=true → private unless explicitly included)
        let stagedIsPrivate = AttachmentPrivacy.isPrivate(id: stagedID, url: stagedURL)

        // Write onto persisted attachment keys so backend publish can see it
        if newID != stagedID {
            AttachmentPrivacy.setPrivate(id: newID, url: newURL, stagedIsPrivate)
        }

        // Keep AESV local cache coherent
        privacyMap = AttachmentPrivacy.currentMap()
    }
    // --- end PATCH 8G-AESV ---

    /// Adds only newly staged attachments (not those that originated from Core Data) and updates thumbnail flags for all.
    /// Returns staged → saved ids for the attachments this commit CREATED
    /// (C-82). Attachments saved before this edit never enter it.
    /// P6-I-01 — PHASE A, a thin wrapper over `AttachmentCommitService`.
    ///
    /// This editor commits only items NOT already persisted, and honours a
    /// renamed audio stem for audio alone. Those two rules are the whole of its
    /// difference from the other editor, and they stay here.
    func commitStagedAttachments(to session: Session, ctx: NSManagedObjectContext) throws -> AttachmentCommitAttempt {
        let audioNames = (UserDefaults.standard.dictionary(forKey: "stagedAudioNames_temp") as? [String: String]) ?? [:]
        let displayNames = (UserDefaults.standard.dictionary(forKey: "stagedAttachmentDisplayNames_temp") as? [String: String]) ?? [:]
        let chosenThumbID = selectedThumbnailID

        let newItems = stagedAttachments.filter { existingAttachmentIDs.contains($0.id) == false }

        let attempt = try AttachmentCommitService.commit(
            .init(staged: newItems,
                  chosenThumbnailID: chosenThumbID,
                  suggestedName: { att in
                      guard att.kind == .audio else { return att.id.uuidString }
                      let raw = (audioNames[att.id.uuidString] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                      return raw.isEmpty ? att.id.uuidString : raw
                  },
                  displayName: { displayNames[$0.id.uuidString] }),
            to: session, ctx: ctx)

        // The flag is applied against FINAL ids. An already persisted attachment
        // keeps its id; a newly staged one (an import, or media carried in from
        // the timer) is translated through this attempt's map — keyed on the
        // staged id alone, the row created with `isThumbnail` was cleared again.
        AttachmentCommitService.applyThumbnailFlags(
            finalThumbnailID: TimerThoughtHandoffBuilder.finalThumbnailID(chosen: chosenThumbID, attempt: attempt),
            to: session, ctx: ctx)

        // NOTHING STAGED IS CLEARED HERE. `stagedAttachments.removeAll()` used to
        // run on the way out whether or not the loop had failed, and before the
        // caller had saved anything — so a failure emptied the editor.
        return attempt
    }

    /// P6-I-01 — PHASE C. Runs ONLY after the caller's `viewContext.save()` has
    /// succeeded. Everything here consumes staged state and none of it is
    /// reversible.
    func finaliseStagedAttachmentCommit(_ attempt: AttachmentCommitAttempt) {
        let displayNamesKey = "stagedAttachmentDisplayNames_temp"
        let stagedByID = Dictionary(uniqueKeysWithValues: stagedAttachments.map { ($0.id, $0) })

        for stagedID in attempt.committedStagedIDs {
            guard let newID = attempt.stagedToFinalID[stagedID] else { continue }
            let staged = stagedByID[stagedID]
            migratePrivacy_AESV(
                fromStagedID: stagedID,
                stagedURL: staged.flatMap { surrogateURL(for: $0) },
                toNewID: newID,
                newURL: attempt.stagedToFinalURL[stagedID]
            )
            PDFSelectedPagesStore.migratePages(from: stagedID, stagedPages: staged?.selectedPages, to: newID)
        }

        // P6-I-01 — the deferred score state, applied only now that the save is
        // durable. `scoreID` is non-nil only for scores this attempt CREATED, so
        // a retry after a failure still sees them as unattached and recreates them.
        for (attachmentID, url, pages, scoreID) in pendingScoreFinalisations_AESV {
            AttachmentPrivacy.setPrivate(id: attachmentID, url: url, false)
            PDFSelectedPagesStore.setPages(pages, for: attachmentID)
            if let scoreID { existingScoreAttachmentIDsByScoreID_AESV[scoreID] = attachmentID }
        }
        pendingScoreFinalisations_AESV.removeAll()
        privacyMap = AttachmentPrivacy.currentMap()

        // Titles, keyed by the final id, through the shared writer (C-47) — the
        // migration post-record details already had. A renamed clip or a titled
        // video survives save and reopen.
        StagedTitleMigration.writeFinalTitles(for: attempt, kind: { stagedByID[$0]?.kind })

        UserDefaults.standard.removeObject(forKey: "stagedAudioNames_temp")
        UserDefaults.standard.removeObject(forKey: StagedTitleMigration.stagedVideoTitlesKey)
        UserDefaults.standard.removeObject(forKey: displayNamesKey)
        stagedAttachments.removeAll()
        existingAttachmentIDs.removeAll()
    }

    // Added helpers for attachment viewer integration:


    func selectedPages(forPDFID id: UUID) -> [Int]? {
        if let staged = stagedAttachments.first(where: { $0.id == id }) {
            return PDFSelectedPagesStore.sanitized(staged.selectedPages ?? PDFSelectedPagesStore.pages(for: id))
        }
        return PDFSelectedPagesStore.pages(for: id)
    }

    func setSelectedPages(_ pages: [Int]?, forPDFID id: UUID) {
        let sanitized = PDFSelectedPagesStore.sanitized(pages)
        if let idx = stagedAttachments.firstIndex(where: { $0.id == id }) {
            stagedAttachments[idx].selectedPages = sanitized
        }
        if existingAttachmentIDs.contains(id) {
            PDFSelectedPagesStore.setPages(sanitized, for: id)
        } else {
            PDFSelectedPagesStore.setPages(sanitized, for: id)
        }
        attachmentTitlesRefreshTick &+= 1
    }

    func stagedIndexForAttachment_edit(_ target: StagedAttachment) -> Int {
        let images = stagedAttachments.filter { $0.kind == .image }
        let videos = stagedAttachments.filter { $0.kind == .video }
        let audios = stagedAttachments.filter { $0.kind == .audio }
        let combined: [StagedAttachment] = images + videos + audios
        return combined.firstIndex(where: { $0.id == target.id }) ?? -1
    }

    func ensureSurrogateFilesExistForViewer_edit() {
        for att in stagedAttachments {
            // Only create a surrogate when we don't already have a real on-disk URL (existing attachments).
            if existingAttachmentURLMap[att.id] == nil {
                _ = guaranteedSurrogateURL_edit(for: att)
            }
        }
    }

    func viewerURLArrays_edit() -> (images: [URL], videos: [URL], audios: [URL], pdfs: [URL]) {
        let imageURLs: [URL] = stagedAttachments.filter { $0.kind == .image }.compactMap { viewerResolvedURL_edit(for: $0) }
        let videoURLs: [URL] = stagedAttachments.filter { $0.kind == .video }.compactMap { viewerResolvedURL_edit(for: $0) }
        let audioURLs: [URL] = stagedAttachments.filter { $0.kind == .audio }.compactMap { viewerResolvedURL_edit(for: $0) }
        let pdfURLs: [URL] = stagedAttachments.filter { $0.kind == .pdf }.compactMap { viewerResolvedURL_edit(for: $0) }
        return (imageURLs, videoURLs, audioURLs, pdfURLs)
    }
    func formatClipDuration(_ seconds: Double) -> String {
        let totalSeconds = Int(seconds.rounded())
        let minutes = totalSeconds / 60
        let secs = totalSeconds % 60
        return String(format: "%d:%02d", minutes, secs)
    }

    func audioDurationText_edit(for att: StagedAttachment) -> String? {
        guard let url = surrogateURL(for: att) else { return nil }
        let fm = FileManager.default
        if !fm.fileExists(atPath: url.path) {
            try? att.data.write(to: url, options: .atomic)
        }
        let asset = AVURLAsset(url: url)
        let seconds = CMTimeGetSeconds(asset.duration)
        guard seconds.isFinite, seconds > 0 else { return nil }
        return formatClipDuration(seconds)
    }


    func ensureCameraAuthorized(onAuthorized: @escaping () -> Void) {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            onAuthorized()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async { granted ? onAuthorized() : { self.showCameraDeniedAlert = true }() }
            }
        default:
            self.showCameraDeniedAlert = true
        }
    }
    
    @ViewBuilder
    func AttachmentTileContent(att: StagedAttachment) -> some View {
        switch att.kind {
        case .image:
            if let ui = UIImage(data: att.data) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                Image(systemName: "photo").imageScale(.large).foregroundStyle(.secondary)
            }
        case .audio:
            VStack(spacing: 6) {
                Image(systemName: "waveform").imageScale(.large).foregroundStyle(.secondary)
                // Use the same temporary names map seeded during review/timer if present
                let namesDict = (UserDefaults.standard.dictionary(forKey: "stagedAudioNames_temp") as? [String: String]) ?? [:]
                let persistedTitles = loadPersistedAudioTitles()
                let override = (persistedTitles[att.id.uuidString] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let staged = (namesDict[att.id.uuidString] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let caption = !override.isEmpty ? override : staged
                if !caption.isEmpty {
                    Text(caption)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .padding(.horizontal, 6)
                }
            }
        case .video:
            ZStack {
                VideoPosterView(url: surrogateURL(for: att))
                    .allowsHitTesting(false)
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(radius: 2)
            }
        case .file:
            Image(systemName: "doc").imageScale(.large).foregroundStyle(.secondary)
        case .pdf:
            // CHANGE-ID: 20260610_1718_PDFThumbnailSelection
            // SCOPE: PDF Scores Phase 2B — use first selected PDF page for staged/existing PDF thumbnails; preserve entire-document thumbnail behaviour.
            // SEARCH-TOKEN: 20260610_1718-PDF-THUMBNAIL-SELECTION
            // CHANGE-ID: 20260609_211900_AESVPersistedPDFThumbnailMap
            // SCOPE: Prefer the persisted attachment URL map for existing PDFs in AESV edit mode; keep temp-surrogate fallback for staged PDFs.
            // A sketch not saved yet is drawn from the bytes the editor
            // holds: its temporary file keeps one path however often the
            // sketch is redrawn, and a thumbnail cached by path would be the
            // old picture. A saved sketch gets a new file with every edit.
            let isSketch = sketchAttachmentIDs_AESV.contains(att.id)
            PDFStagedThumbnailView(
                att: att,
                sourceURL: existingAttachmentURLMap[att.id]
                    ?? (isSketch ? nil : existingSurrogateURL_edit(id: att.id, kind: att.kind)),
                isSketch: isSketch
            )
        }
    }

    func surrogateURL(for att: StagedAttachment) -> URL? {
        if let existing = existingSurrogateURL_edit(id: att.id, kind: att.kind) {
            return existing
        }
        let ext: String = att.sourceFormat?.fileExtension
            ?? AttachmentImportPolicy.defaultExtension(for: att.kind)
        return FileManager.default.temporaryDirectory.appendingPathComponent("\(att.id.uuidString).\(ext)")
    }

    // MARK: - Trim Persistence Canonicalization (Byte-backed, no-hybrid)
    // Search token: TRIM_NOORPHANS_20260224_125814_TrimPersist_NoOrphans

    func kindScopedTmpExtensions_edit(for kind: AttachmentKind) -> [String] {
        switch kind {
        case .video:
            return ["mov", "mp4"]
        case .audio:
            return ["m4a"]
        case .image:
            return ["jpg"]
        case .file:
            return ["dat"]
        case .pdf:
            return ["pdf"]
        }
    }

    func existingSurrogateURL_edit(id: UUID, kind: AttachmentKind) -> URL? {
        let fm = FileManager.default
        let tmp = fm.temporaryDirectory
        for ext in kindScopedTmpExtensions_edit(for: kind) {
            let url = tmp.appendingPathComponent("\(id.uuidString).\(ext)")
            if fm.fileExists(atPath: url.path) {
                return url
            }
        }
        return nil
    }

    func cleanupSurrogateSiblings_tmpOnly_edit(id: UUID, keepExt: String, kind: AttachmentKind) {
        let fm = FileManager.default
        let tmp = fm.temporaryDirectory
        let keep = keepExt.lowercased()
        for ext in kindScopedTmpExtensions_edit(for: kind) {
            let e = ext.lowercased()
            guard e != keep else { continue }
            let url = tmp.appendingPathComponent("\(id.uuidString).\(e)")
            if fm.fileExists(atPath: url.path) {
                try? fm.removeItem(at: url)
            }
        }
    }

    /// Paths that must never be deleted because a persisted attachment still references them.
    ///
    /// **Phase 2 (C-4): these are RESOLVED paths, not raw stored ones.** This guard used to
    /// collect `Attachment.fileURL` verbatim and compare it against a live candidate URL.
    /// After a restore the container UUID differs, so a stored path never equals the live
    /// path, the guard concludes "not protected", and `bestEffortDeleteNewURLIfSafe_edit`
    /// deletes a file a persisted attachment still points at. A guard that fails *open* is
    /// worse than no guard, because the calling code was written trusting it.
    func protectedPersistedAttachmentPaths_edit(for session: Session?) -> Set<String> {
        guard let session else { return [] }
        var out: Set<String> = []
        if let set = session.attachments as? Set<Attachment> {
            for a in set {
                guard let path = a.value(forKey: "fileURL") as? String, !path.isEmpty else { continue }
                if let resolved = AttachmentPathResolver.resolve(path) {
                    out.insert(resolved.resolvingSymlinksInPath().path)
                }
                // Keep the raw value too: it costs nothing and preserves the pre-Phase-2
                // behaviour on the common path where the stored path is already current.
                out.insert(path)
            }
        }
        // Also protect any currently-adopted URLs in existingAttachmentURLMap (cheap)
        for (_, url) in existingAttachmentURLMap {
            out.insert(url.resolvingSymlinksInPath().path)
        }
        return out
    }

    func bestEffortDeleteNewURLIfSafe_edit(_ newURL: URL, surrogateTarget: URL, protectedPaths: Set<String>) {
        let candidate = newURL.resolvingSymlinksInPath()
        let target = surrogateTarget.resolvingSymlinksInPath()
        guard candidate.path != target.path else { return }
        guard !protectedPaths.contains(candidate.path) else { return }
        try? FileManager.default.removeItem(at: candidate)
    }



    // Local filesystem hygiene hardening (AESV tmp artifacts)
    // - Surrogate URLs: tmp/<attachmentID>.(jpg|mov|m4a|dat)
    // - Audio viewer aliases: tmp/<attachmentID>.m4a (same naming contract)
    // Best-effort only: failures must not affect user-visible behavior.
    func cleanupTempArtifacts_AESV_bestEffort(for id: UUID, kind: AttachmentKind?) {
        let fm = FileManager.default
        let tmp = fm.temporaryDirectory

        // Limit deletions to tmp only (defensive).
        func tryRemove(_ url: URL) {
            guard url.standardizedFileURL.path.hasPrefix(tmp.standardizedFileURL.path) else { return }
            if fm.fileExists(atPath: url.path) { try? fm.removeItem(at: url) }
        }

        if let k = kind {
            let ext: String = (k == .image ? "jpg" : k == .audio ? "m4a" : k == .video ? "mov" : "dat")
            tryRemove(tmp.appendingPathComponent(id.uuidString).appendingPathExtension(ext))
            // For extra safety, remove the audio alias path (same as surrogate when kind == .audio; harmless otherwise).
            tryRemove(tmp.appendingPathComponent(id.uuidString).appendingPathExtension("m4a"))
        } else {
            // Unknown kind: attempt common media extensions (still confined to tmp).
            tryRemove(tmp.appendingPathComponent(id.uuidString).appendingPathExtension("jpg"))
            tryRemove(tmp.appendingPathComponent(id.uuidString).appendingPathExtension("mov"))
            tryRemove(tmp.appendingPathComponent(id.uuidString).appendingPathExtension("m4a"))
            tryRemove(tmp.appendingPathComponent(id.uuidString).appendingPathExtension("dat"))
        }
    }

    func cleanupAllTempArtifacts_AESV_bestEffort() {
        for att in stagedAttachments {
            cleanupTempArtifacts_AESV_bestEffort(for: att.id, kind: att.kind)
        }
    }

    func cancelAndCleanup_AESV_bestEffort() {
        cleanupAllTempArtifacts_AESV_bestEffort()
        // A saved sketch edited here and not saved: its previous file stands.
        settleReplacedSketches_AESV(saved: false)
        // Leaving without saving discards this editor's unsaved sketches.
        sketchRecovery_AESV.editorCancelled()
        dismiss()
    }



    // Step 6A — Viewer population hardening:
    // Ensure a real file exists at the surrogate URL before passing it into AttachmentViewerView.
    
    
    // Step 6D — Viewer alias URL for AESV audio rename contract:
    // AttachmentViewerView maps URL → UUID via URL stem. Existing persisted audio file names may not be UUIDs,
    // so we provide a stable temp alias named <att.id>.m4a that points to the real on-disk file.
    // This is INTERNAL ONLY and must not affect displayed titles.
    func viewerAliasURLForAudio_edit(for att: StagedAttachment) -> URL? {
        guard att.kind == .audio else { return viewerResolvedURL_edit(for: att) }
        guard let source = viewerResolvedURL_edit(for: att) else { return nil }

        let fm = FileManager.default
        let alias = FileManager.default.temporaryDirectory
            .appendingPathComponent(att.id.uuidString)
            .appendingPathExtension("m4a")

        // If alias already exists and is non-empty, reuse it.
        if fm.fileExists(atPath: alias.path) {
            if let attrs = try? fm.attributesOfItem(atPath: alias.path),
               let n = attrs[.size] as? NSNumber,
               n.intValue > 0 {
                return alias
            }
            try? fm.removeItem(at: alias)
        }

        // If the source is already the alias, we're done.
        if source.standardizedFileURL == alias.standardizedFileURL { return alias }

        // Best-effort copy to the alias path so the viewer URL stem remains the staged UUID.
        do {
            try fm.copyItem(at: source, to: alias)
            return alias
        } catch {
            // Fallback: allow playback from the real URL, but rename mapping may not work.
            return source
        }
    }

// Step 6C — Viewer URL resolution for AESV edit mode:
    // Prefer the persisted on-disk file URL for existing attachments; fall back to a guaranteed surrogate for staged bytes.
    func viewerResolvedURL_edit(for att: StagedAttachment) -> URL? {
        if let existing = existingAttachmentURLMap[att.id], FileManager.default.fileExists(atPath: existing.path) {
            return existing
        }
        return guaranteedSurrogateURL_edit(for: att)
    }

func guaranteedSurrogateURL_edit(for att: StagedAttachment) -> URL? {
        guard let url = surrogateURL(for: att) else { return nil }
        let fm = FileManager.default
        if !fm.fileExists(atPath: url.path) {
            switch att.kind {
            case .image, .video, .audio, .pdf:
                do {
                    try att.data.write(to: url, options: .atomic)
                } catch {
                    return nil
                }

            case .file:
                return nil
            }
        }
        return fm.fileExists(atPath: url.path) ? url : nil
    }


    // CHANGE-ID: 20251229_175900-canShareAESV-typecheckHelper
    // SCOPE: Policy — disable AttachmentViewer share when launched from AddEditSessionView (AESV) by passing canShare: false.
    @ViewBuilder
    func attachmentViewer_AESV(
        imageURLs: [URL],
        startIndex: Int,
        videoURLs: [URL],
        audioURLs: [URL],
        pdfURLs: [URL],
        audioTitles: [String],
        req: AESVAttachmentViewerRequest
    ) -> some View {

        AttachmentViewerView(
            imageURLs: imageURLs,
            startIndex: startIndex,
            themeBackground: Color(.systemBackground),
            videoURLs: videoURLs,
            audioURLs: audioURLs,
            pdfURLs: pdfURLs,
            audioTitles: audioTitles,
            pdfSelectedPagesForURL: { url in
                let all = imageURLs + videoURLs + audioURLs + pdfURLs
                guard let idx = all.firstIndex(where: { $0 == url }) else { return nil }
                let ids = req.viewerAttachmentIDs
                guard idx >= 0, idx < ids.count else { return nil }
                return selectedPages(forPDFID: ids[idx])
            },
            onDelete: { url in
                                        // Map by staged id from surrogate URL stem
                                        let stem = url.deletingPathExtension().lastPathComponent
                                        if let idx = stagedAttachments.firstIndex(where: { $0.id.uuidString == stem }) {
                                            let removed = stagedAttachments.remove(at: idx)
                                            cleanupTempArtifacts_AESV_bestEffort(for: removed.id, kind: removed.kind)
                                            existingAttachmentIDs.remove(removed.id)
                                            if selectedThumbnailID == removed.id {
                                                // No auto-reassign: removing the thumbnail clears it.
                                                selectedThumbnailID = nil
                                            }
                                        }
                                    },
                                    titleForURL: { url, kind in
                                        let _ = attachmentTitlesRefreshTick
                                        let stem = url.deletingPathExtension().lastPathComponent
                                        switch kind {
                                        case .audio:
                                            let namesDict = (UserDefaults.standard.dictionary(forKey: "stagedAudioNames_temp") as? [String: String]) ?? [:]
                                            let persistedTitles = loadPersistedAudioTitles()
                                            let indexInCombined: Int? = {
                                                let all = imageURLs + videoURLs + audioURLs + pdfURLs
                                                return all.firstIndex(where: { $0 == url })
                                            }()
                                            guard let idx = indexInCombined, idx >= 0, idx < req.viewerAttachmentIDs.count else {
                                                if let persisted = persistedTitles[stem] {
                                                    let t = persisted.trimmingCharacters(in: .whitespacesAndNewlines)
                                                    return t.isEmpty ? nil : t
                                                }
                                                if let raw = namesDict[stem] {
                                                    let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                                                    return t.isEmpty ? nil : t
                                                }
                                                return nil
                                            }
                                            let attID = req.viewerAttachmentIDs[idx]
                                            if let persisted = persistedTitles[attID.uuidString] {
                                                let t = persisted.trimmingCharacters(in: .whitespacesAndNewlines)
                                                return t.isEmpty ? nil : t
                                            }
                                            if let raw = namesDict[attID.uuidString] {
                                                let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                                                return t.isEmpty ? nil : t
                                            }
                                            if let persisted = persistedTitles[stem] {
                                                let t = persisted.trimmingCharacters(in: .whitespacesAndNewlines)
                                                return t.isEmpty ? nil : t
                                            }
                                            if let raw = namesDict[stem] {
                                                let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                                                return t.isEmpty ? nil : t
                                            }
                                            return nil
                                        case .video:
                                            let persistedVideoTitles = loadPersistedVideoTitles()
                                            // Determine the index of this URL within the viewer's video section
                                            // The AttachmentViewerView provides (url, kind) but not index directly; infer index within the combined sequence we passed.
                                            // We built `req.viewerAttachmentIDs` to match the order of (imageURLs + videoURLs + audioURLs + pdfURLs).
                                            let indexInCombined: Int? = {
                                                let all = imageURLs + videoURLs + audioURLs + pdfURLs
                                                return all.firstIndex(where: { $0 == url })
                                            }()
                                            guard let idx = indexInCombined, idx >= 0, idx < req.viewerAttachmentIDs.count else { return nil }
                                            let attID = req.viewerAttachmentIDs[idx]
                                            
                                            if existingAttachmentIDs.contains(attID) {
                                                if let persisted = persistedVideoTitles[attID.uuidString] {
                                                    let t = persisted.trimmingCharacters(in: .whitespacesAndNewlines)
                                                    return t.isEmpty ? nil : t
                                                }
                                                return nil
                                            } else {
                                                let videoDict = (UserDefaults.standard.dictionary(forKey: "stagedVideoTitles_temp") as? [String: String]) ?? [:]
                                                if let raw = videoDict[attID.uuidString] {
                                                    let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                                                    return t.isEmpty ? nil : t
                                                }
                                                return nil
                                            }
                                        case .pdf:
                                            let indexInCombined: Int? = {
                                                let all = imageURLs + videoURLs + audioURLs + pdfURLs
                                                return all.firstIndex(where: { $0 == url })
                                            }()
                                            let ids = req.viewerAttachmentIDs
                                            let attID = (indexInCombined != nil && indexInCombined! >= 0 && indexInCombined! < ids.count) ? ids[indexInCombined!] : UUID(uuidString: stem)
                                            if let attID {
                                                if existingAttachmentIDs.contains(attID) {
                                                    let req = NSFetchRequest<Attachment>(entityName: "Attachment")
                                                    req.predicate = NSPredicate(format: "id == %@", attID as CVarArg)
                                                    req.fetchLimit = 1
                                                    if let hit = try? viewContext.fetch(req).first,
                                                       let stored = hit.value(forKey: "displayName") as? String {
                                                        let t = stored.trimmingCharacters(in: .whitespacesAndNewlines)
                                                        if !t.isEmpty { return t }
                                                    }
                                                } else {
                                                    let displayNamesDict = (UserDefaults.standard.dictionary(forKey: "stagedAttachmentDisplayNames_temp") as? [String: String]) ?? [:]
                                                    if let raw = displayNamesDict[attID.uuidString] {
                                                        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                                                        if !t.isEmpty { return t }
                                                    }
                                                }
                                            }
                                            let fileName = url.lastPathComponent.trimmingCharacters(in: .whitespacesAndNewlines)
                                            return fileName.isEmpty ? "PDF Document" : fileName
                                        case .image, .file:
                                            return nil
                                        }
                                    }, onRename: { url, newTitle, kind in
                                        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                                        switch kind {
                                        case .audio:
                                            // Resolve attachment identity by viewer index → ID, then write to staged/persisted stores.
                                            // This avoids relying on URL stem being a UUID (it often isn't once filenames are user-named).
                                            let indexInCombined: Int? = {
                                                let all = imageURLs + videoURLs + audioURLs + pdfURLs
                                                return all.firstIndex(where: { $0 == url })
                                            }()
                                            let ids = req.viewerAttachmentIDs
                                            guard let idx = indexInCombined, idx >= 0, idx < ids.count else { return }
                                            let attID = ids[idx]

                                            // Trim user input
                                            let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)

                                            // Always keep staged map in sync (used for unsaved items and local viewer titles)
                                            var staged = (UserDefaults.standard.dictionary(forKey: "stagedAudioNames_temp") as? [String: String]) ?? [:]
                                            if trimmed.isEmpty { staged.removeValue(forKey: attID.uuidString) }
                                            else { staged[attID.uuidString] = trimmed }
                                            UserDefaults.standard.set(staged, forKey: "stagedAudioNames_temp")

                                            // For existing attachments, also persist under final attachment UUID so publish can round-trip display_name
                                            if existingAttachmentIDs.contains(attID) {
                                                // C-47 — the shared, id-keyed writer.
                                                AttachmentTitlePersistenceKeys.writeLocalTitle(trimmed, kind: .audio, attachmentID: attID)
                                            }

                                            attachmentTitlesRefreshTick &+= 1
                                        case .video:
                                            // Resolve attachment identity by viewer index → ID, then route to persisted or staged store only.
                                            let indexInCombined: Int? = {
                                                let all = imageURLs + videoURLs + audioURLs + pdfURLs
                                                return all.firstIndex(where: { $0 == url })
                                            }()
                                            let ids = req.viewerAttachmentIDs
                                            if let idx = indexInCombined, idx >= 0, idx < ids.count {
                                                let attID = ids[idx]
                                                if existingAttachmentIDs.contains(attID) {
                                                    // C-47 — the shared, id-keyed writer.
                                                    AttachmentTitlePersistenceKeys.writeLocalTitle(trimmed, kind: .video, attachmentID: attID)
                                                    attachmentTitlesRefreshTick &+= 1
                                                } else {
                                                    // Staged (unsaved): write/remove only in stagedVideoTitles_temp
                                                    var videoDict = (UserDefaults.standard.dictionary(forKey: "stagedVideoTitles_temp") as? [String: String]) ?? [:]
                                                    if trimmed.isEmpty { videoDict.removeValue(forKey: attID.uuidString) }
                                                    else { videoDict[attID.uuidString] = trimmed }
                                                    UserDefaults.standard.set(videoDict, forKey: "stagedVideoTitles_temp")
                                                    attachmentTitlesRefreshTick &+= 1
                                                }
                                            }
                                            return
                                        case .pdf:
                                            let indexInCombined: Int? = {
                                                let all = imageURLs + videoURLs + audioURLs + pdfURLs
                                                return all.firstIndex(where: { $0 == url })
                                            }()
                                            let ids = req.viewerAttachmentIDs
                                            guard let idx = indexInCombined, idx >= 0, idx < ids.count else { return }
                                            let attID = ids[idx]

                                            if existingAttachmentIDs.contains(attID) {
                                                let req = NSFetchRequest<Attachment>(entityName: "Attachment")
                                                req.predicate = NSPredicate(format: "id == %@", attID as CVarArg)
                                                req.fetchLimit = 1
                                                if let hit = try? viewContext.fetch(req).first {
                                                    if trimmed.isEmpty {
                                                        hit.setValue(nil, forKey: "displayName")
                                                    } else {
                                                        hit.setValue(trimmed, forKey: "displayName")
                                                    }
                                                    viewContext.processPendingChanges()
                                                    do { try viewContext.save() } catch { print("PDF title save error: \(error)") }
                                                }
                                            } else {
                                                var dict = (UserDefaults.standard.dictionary(forKey: "stagedAttachmentDisplayNames_temp") as? [String: String]) ?? [:]
                                                if trimmed.isEmpty { dict.removeValue(forKey: attID.uuidString) }
                                                else { dict[attID.uuidString] = trimmed }
                                                UserDefaults.standard.set(dict, forKey: "stagedAttachmentDisplayNames_temp")
                                            }

                                            attachmentTitlesRefreshTick &+= 1
                                            return
                                        case .image, .file:
                                            return
                                        }
                                    },
                                    onFavourite: { url in
                                        // Resolve attachment identity by viewer index first, fallback to UUID-from-stem
                                        let all = imageURLs + videoURLs + audioURLs + pdfURLs
                                        let attID: UUID? = {
                                            if let idx = all.firstIndex(where: { $0 == url }),
                                               idx >= 0,
                                               idx < req.viewerAttachmentIDs.count {
                                                return req.viewerAttachmentIDs[idx]
                                            }
                                            let stem = url.deletingPathExtension().lastPathComponent
                                            return UUID(uuidString: stem)
                                        }()
                                        guard let id = attID else { return }
                                        if let att = stagedAttachments.first(where: { $0.id == id }) {
                                            // PRDV parity: toggle ⭐ on/off from viewer.
                                            if selectedThumbnailID == att.id {
                                                // Toggle OFF
                                                selectedThumbnailID = nil
                                            } else {
                                                // ⭐ implies 👁 — starring auto-includes.
                                                let fileURL: URL? = surrogateURL(for: att)
                                                let privNow = isPrivate(id: att.id, url: fileURL)
                                                if privNow {
                                                    setPrivate(id: att.id, url: fileURL, false)
                                                }
                                                // Toggle ON
                                                selectedThumbnailID = att.id
                                            }
                                        }
                                    },
                                    isFavourite: { url in
                                        let all = imageURLs + videoURLs + audioURLs + pdfURLs
                                        let attID: UUID? = {
                                            if let idx = all.firstIndex(where: { $0 == url }),
                                               idx >= 0,
                                               idx < req.viewerAttachmentIDs.count {
                                                return req.viewerAttachmentIDs[idx]
                                            }
                                            let stem = url.deletingPathExtension().lastPathComponent
                                            return UUID(uuidString: stem)
                                        }()
                                        guard let id = attID else { return false }
                                        guard stagedAttachments.contains(where: { $0.id == id }) else { return false }
                                        return selectedThumbnailID == id
                                    },
            onTogglePrivacy: appModeManager.canUseAttachmentPrivacy ? { url in
// Resolve attachment identity by viewer index first (matches imageURLs+videoURLs+audioURLs),
// falling back to UUID-from-stem when possible.
let attID: UUID? = {
let all = imageURLs + videoURLs + audioURLs + pdfURLs
if let idx = all.firstIndex(where: { $0 == url }),
idx >= 0,
idx < req.viewerAttachmentIDs.count {
return req.viewerAttachmentIDs[idx]
}
let stem = url.deletingPathExtension().lastPathComponent
return UUID(uuidString: stem)
}()
guard let id = attID else { return }
let priv = isPrivate(id: id, url: url)
let newPriv = !priv
if newPriv, selectedThumbnailID == id {
// Making thumbnail private clears ⭐.
selectedThumbnailID = nil
}
setPrivate(id: id, url: url, newPriv)
} : nil,
isPrivate: { url in
let attID: UUID? = {
let all = imageURLs + videoURLs + audioURLs + pdfURLs
if let idx = all.firstIndex(where: { $0 == url }),
idx >= 0,
idx < req.viewerAttachmentIDs.count {
return req.viewerAttachmentIDs[idx]
}
let stem = url.deletingPathExtension().lastPathComponent
return UUID(uuidString: stem)
}()
// Default is private when identity cannot be resolved.
guard let id = attID else { return true }
return isPrivate(id: id, url: url)
},

                                    onReplaceAttachment: { originalURL, newURL, kind in
                                        // Replace should preserve attachment identity.

                                        if let (attID, _) = existingAttachmentURLMap.first(where: { $0.value.standardizedFileURL == originalURL.standardizedFileURL }) {
                                            existingAttachmentURLMap[attID] = newURL
        
                                            // Persistence deferred to save() to avoid SessionDetailView dismissal.
                                            /*
                                            // Persist the new file path to Core Data so future loads resolve correctly.
                                            let req = NSFetchRequest<Attachment>(entityName: "Attachment")
                                            req.predicate = NSPredicate(format: "id == %@", attID as CVarArg)
                                            req.fetchLimit = 1
                                            if let hit = try? viewContext.fetch(req).first {
                                                hit.fileURL = newURL.path
                                                viewContext.processPendingChanges()
                                            }
        
                                            #if canImport(UIKit)
                                            if kind == .video {
                                                _ = AttachmentStore.generateVideoPoster(url: newURL)
                                            }
                                            #endif
                                            */
                                        } else {
                                            // Fallback: this may be a newly-staged (not-yet-persisted) item. Update staged bytes by id-stem.
                                            let stem = originalURL.deletingPathExtension().lastPathComponent
                                            if let idx = stagedAttachments.firstIndex(where: { $0.id.uuidString == stem }) {
                                                let protectedPaths = protectedPersistedAttachmentPaths_edit(for: session)

                                                guard let data = try? Data(contentsOf: newURL) else { return }
                                                let old = stagedAttachments[idx]

                                                let extCandidate = newURL.pathExtension.lowercased()
                                                let ext: String
                                                if !extCandidate.isEmpty {
                                                    ext = extCandidate
                                                } else {
                                                    ext = AttachmentImportPolicy.defaultExtension(for: old.kind)
                                                }

                                                let surrogateTarget = FileManager.default.temporaryDirectory.appendingPathComponent("\(old.id.uuidString).\(ext)")

                                                // Ordering: read bytes (above) → write surrogate successfully → update staged state → cleanup → delete newURL (if safe)
                                                do {
                                                    try data.write(to: surrogateTarget, options: .atomic)
                                                } catch {
                                                    return
                                                }

                                                // C-85 — the trim's real container travels with the bytes.
                                                stagedAttachments[idx] = StagedAttachment(
                                                    id: old.id, data: data, kind: old.kind,
                                                    sourceFormat: AttachmentImportPolicy.format(forTrimOutput: newURL, kind: old.kind, previous: old.sourceFormat))

                                                cleanupSurrogateSiblings_tmpOnly_edit(id: old.id, keepExt: ext, kind: old.kind)
                                                bestEffortDeleteNewURLIfSafe_edit(newURL, surrogateTarget: surrogateTarget, protectedPaths: protectedPaths)
                                            }
                                        }
        
                                    },
                                    onSaveAsNewAttachment: { newURL, kind in
                                        let protectedPaths = protectedPersistedAttachmentPaths_edit(for: session)

                                        // Append a new staged item of provided kind after current index section-wise
                                        let newID = UUID()
                                        guard let data = try? Data(contentsOf: newURL) else { return }

                                        let extCandidate = newURL.pathExtension.lowercased()
                                        let ext: String
                                        if !extCandidate.isEmpty {
                                            ext = extCandidate
                                        } else {
                                            ext = AttachmentImportPolicy.defaultExtension(for: kind)
                                        }

                                        let surrogateTarget = FileManager.default.temporaryDirectory.appendingPathComponent("\(newID.uuidString).\(ext)")

                                        // Ordering: read bytes (above) → write surrogate successfully → insert staged state → cleanup → delete newURL (if safe)
                                        do {
                                            try data.write(to: surrogateTarget, options: .atomic)
                                        } catch {
                                            return
                                        }

                                        // Naming-only: for Audio "Save as new", retain the source title and append an incrementing suffix.
                                        /// This seeds stagedAudioNames_temp for the new staged UUID so both AESV inline list and AVV show the right name.
                                        if kind == .audio {
                                            if let req = viewerRequest,
                                               req.mode == .audio,
                                               req.startIndex >= 0,
                                               req.startIndex < req.viewerAttachmentIDs.count {
                                                let sourceID = req.viewerAttachmentIDs[req.startIndex]
                                                let sourceKey = sourceID.uuidString

                                                let namesKey = "stagedAudioNames_temp"
                                                var namesDict = (UserDefaults.standard.dictionary(forKey: namesKey) as? [String: String]) ?? [:]
                                                let persistedTitles = loadPersistedAudioTitles()

                                                let baseRaw: String? = {
                                                    if let p = persistedTitles[sourceKey] { return p }
                                                    if let s = namesDict[sourceKey] { return s }
                                                    return nil
                                                }()
                                                if let baseRaw {
                                                    let base = baseRaw.trimmingCharacters(in: .whitespacesAndNewlines)
                                                    if !base.isEmpty {
                                                        let existingTitles = Set(namesDict.values.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) })
                                                        var n = 1
                                                        var candidate = "\(base)_\(n)"
                                                        while existingTitles.contains(candidate) {
                                                            n += 1
                                                            candidate = "\(base)_\(n)"
                                                        }
                                                        namesDict[newID.uuidString] = candidate
                                                        UserDefaults.standard.set(namesDict, forKey: namesKey)
                                                        attachmentTitlesRefreshTick &+= 1
                                                    }
                                                }
                                            }
                                        }


// C-85 — a saved-as-new trim names its real container too.
let newAtt = StagedAttachment(id: newID, data: data, kind: kind,
                              sourceFormat: AttachmentImportPolicy.format(forTrimOutput: newURL, kind: kind, previous: nil))

                                        #if canImport(UIKit)
                                        if kind == .video {
                                            _ = AttachmentStore.generateVideoPoster(url: surrogateTarget)
                                        }
                                        #endif

switch kind {
                                        case .image:
                                            if let splitIndex = stagedAttachments.firstIndex(where: { $0.kind != .image }) {
                                                stagedAttachments.insert(newAtt, at: splitIndex)
                                            } else { stagedAttachments.append(newAtt) }
                                        case .video:
                                            let lastVideoIndex = stagedAttachments.lastIndex(where: { $0.kind == .video })
                                            if let lastVideoIndex { stagedAttachments.insert(newAtt, at: lastVideoIndex + 1) }
                                            else if let lastImageIndex = stagedAttachments.lastIndex(where: { $0.kind == .image }) { stagedAttachments.insert(newAtt, at: lastImageIndex + 1) }
                                            else { stagedAttachments.append(newAtt) }
                                        case .audio:
                                            let lastAudioIndex = stagedAttachments.lastIndex(where: { $0.kind == .audio })
                                            if let lastAudioIndex { stagedAttachments.insert(newAtt, at: lastAudioIndex + 1) } else { stagedAttachments.append(newAtt) }
                                        case .file, .pdf:
                                            stagedAttachments.append(newAtt)
                                        }
                                        cleanupSurrogateSiblings_tmpOnly_edit(id: newID, keepExt: ext, kind: kind)
                                        bestEffortDeleteNewURLIfSafe_edit(newURL, surrogateTarget: surrogateTarget, protectedPaths: protectedPaths)

                                    },
                                    canShare: false,
                                    replaceStrategy: .deferred
                                )
    }
}
#if canImport(UIKit)
import AVKit
fileprivate struct VideoPosterView: View {
    let url: URL?
    @State private var poster: UIImage? = nil
    @State private var isPresenting = false

    var body: some View {
        ZStack {
            if let poster {
                Image(uiImage: poster)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
            } else {
                Image(systemName: "film")
                    .imageScale(.large)
                    .foregroundStyle(.secondary)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            Task { if await resolvedPlayableURL() != nil { isPresenting = true } }
        }
        .sheet(isPresented: $isPresenting) {
            TaskView { // lightweight wrapper to bridge async URL resolution into the sheet
                if let u = await resolvedPlayableURL() { VideoPlayerSheet_AE(url: u) }
            }
        }
        .task(id: url) {
            if poster == nil, let u = await resolvedPlayableURL() {
                await generatePoster(u)
            }
        }
    }

    // Prefer the surrogate temp URL if it exists on disk; otherwise fall back to the persisted file URL if available.
    func resolvedPlayableURL() async -> URL? {
        // The surrogate itself, when it exists, is the right thing to play in edit mode.
        if let u = url, FileManager.default.fileExists(atPath: u.path) { return u }
        // Otherwise derive the persisted attachment from the staged id embedded in the
        // surrogate path (..../<uuid>.mov) and resolve it canonically. Phase 2 (C-4): this
        // used to search Caches and tmp as well, which is unsafe here of all places — the
        // surrogate this method exists to fall back FROM is itself `tmp/<uuid>.<ext>`.
        if let u = url, let id = UUID(uuidString: u.deletingPathExtension().lastPathComponent) {
            let ctx = PersistenceController.shared.container.viewContext
            let req: NSFetchRequest<Attachment> = Attachment.fetchRequest()
            req.fetchLimit = 1
            req.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            if let match = try? ctx.fetch(req).first,
               let stored = match.value(forKey: "fileURL") as? String,
               let resolved = AttachmentPathResolver.resolve(stored) {
                return resolved
            }
        }
        return url // last resort
    }

    func generatePoster(_ url: URL) async {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let img = AttachmentStore.generateVideoPoster(url: url)
                DispatchQueue.main.async {
                    self.poster = img
                    continuation.resume()
                }
            }
        }
    }
}

// Async-to-View bridge for sheet content
fileprivate struct TaskView<Content: View>: View {
    @ViewBuilder var content: () async -> Content
    @State private var built: Content? = nil
    var body: some View {
        Group { if let built { built } else { ProgressView() } }
            .task { built = await content() }
    }
}

fileprivate struct VideoPlayerSheet_AE: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let vc = AVPlayerViewController()
        vc.player = AVPlayer(url: url)
        vc.player?.isMuted = true
        return vc
    }
    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {}
}

fileprivate struct PDFStagedThumbnailView: View {
    let att: StagedAttachment
    let sourceURL: URL?
    var isSketch: Bool = false

    @State private var thumbnail: UIImage? = nil

    var body: some View {
        Group {
            if let thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "doc")
                    .imageScale(.large)
                    .foregroundStyle(.secondary)
            }
        }
        .task(id: thumbnailTaskID) {
            thumbnail = nil
            await generateThumbnailIfNeeded()
        }
    }

    private var selectedThumbnailPage: Int? {
        PDFSelectedPagesStore.sanitized(att.selectedPages ?? PDFSelectedPagesStore.pages(for: att.id))?.first
    }

    private var thumbnailTaskID: String {
        // The file and the content are part of the identity: a manuscript
        // sketch drawn on again keeps its id and page, and can keep its
        // length, but is a different picture.
        "\(att.id.uuidString)-page-\(selectedThumbnailPage ?? 1)-\(sourceURL?.lastPathComponent ?? "")-\(AttachmentStore.stagedPDFContentIdentity(att.data, isSketch: isSketch))"
    }

    private func generateThumbnailIfNeeded() async {
        if thumbnail != nil { return }
        let cacheKey = att.id.uuidString
        let data = att.data
        let url = sourceURL
        let page = selectedThumbnailPage

        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let img: UIImage?
                if let url {
                    img = AttachmentStore.generatePDFThumbnail(url: url, page: page)
                        ?? AttachmentStore.generatePDFThumbnail(data: data, cacheKey: cacheKey, page: page)
                } else {
                    img = AttachmentStore.generatePDFThumbnail(data: data, cacheKey: cacheKey, page: page)
                }

                DispatchQueue.main.async {
                    self.thumbnail = img
                    continuation.resume()
                }
            }
        }
    }
}

#endif




// MARK: - UNIT 1b — the pre-queue Connected share decision

import AVFoundation

extension AddEditSessionView {

    /// The explicitly share-enabled attachments, as preflight candidates.
    ///
    /// **ONLY the share-enabled set.** Attachments are default-private and the
    /// member turns the private-eye off per attachment, so a private 500 MB
    /// video is never inspected here — it is not a Connected candidate at all.
    ///
    /// Duration comes from `AVAudioPlayer`, which reads it cheaply and
    /// synchronously, so the Save action does not become asynchronous for a
    /// decision that is arithmetic.
    func connectedShareCandidates() -> [ConnectedSharePreflight.Candidate] {
        var out: [ConnectedSharePreflight.Candidate] = []

        // Only the attachments NOT SAVED YET are judged by the bytes held
        // here. The row this editor keeps for a saved attachment is a
        // placeholder with no bytes (only a picture's are loaded): judged by
        // it, a saved PDF had no page to draw and was left out of the post
        // (C-203). A saved attachment is judged from its file, below.
        for att in stagedAttachments where existingAttachmentIDs.contains(att.id) == false {
            let url = surrogateURL(for: att)
            guard !isPrivate(id: att.id, url: url) else { continue }
            out.append(ConnectedSharePreflight.candidate(forStaged: att.id,
                                                        data: att.data,
                                                        kind: att.kind,
                                                        sourceFormat: att.sourceFormat))
        }

        if let existing = session?.attachments as? Set<NSManagedObject> {
            for a in existing {
                guard let id = a.value(forKey: "id") as? UUID,
                      let path = a.value(forKey: "fileURL") as? String,
                      let url = resolveStoredFileURL(at: path) else { continue }
                // One removed in this edit is not going into the post.
                guard !deletedExistingAttachmentIDs.contains(id) else { continue }
                guard !isPrivate(id: id, url: url) else { continue }
                // C-73 — the same rules as a staged attachment, from one place.
                // This was built inline here: a second copy of the rules.
                out.append(ConnectedSharePreflight.candidate(forPersisted: id, url: url))
            }
        }

        return out
    }

    /// Runs the decision, then either saves or asks.
    ///
    /// **The dialog must be raised BEFORE `save()`**, because `save()` publishes
    /// and then dismisses the view — an alert after it could never appear.
    func attemptSaveWithConnectedPreflight() {
        // Not sharing? Then there is no Connected decision to make at all.
        guard isPublic, appModeManager.canShareWithFollowers else {
            save()
            return
        }

        let needing = ConnectedSharePreflight.requiringConsent(
            connectedShareCandidates(),
            limitBytes: AddEditSessionView.publishUploadLimitBytesInt)

        guard needing.isEmpty == false else {
            save()
            return
        }

        // C-241: the choice is asked by the too-large sheet, which names each
        // attachment; the consent state still carries the ids.
        consentState.present(consentFor: needing.map(\.id))
        oversizedItems = oversizedShareItems_AESV()
    }

    /// "Share Without It": proceed with exactly the authorised set.
    func confirmShareWithoutOmittedAttachments() {
        authorisedOmissions = consentState.pendingOmissions
        consentState.dismiss()
        oversizedItems = []
        save()
    }
}
