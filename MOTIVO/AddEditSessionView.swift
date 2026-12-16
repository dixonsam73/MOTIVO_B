// CHANGE-ID: 20260623_151500_ManualScoreAttach
// SCOPE: AESV/Thought first-class manual score references via ScoresLibraryView attach mode. Adds score state/sheets/buttons and commits score-library PDFs by reference, not staged generic PDFs.
// SEARCH-TOKEN: 20260623_MANUAL_SCORE_ATTACH_AESV

// CHANGE-ID: 20260610_1759_AESVPDFPageCountSource
// SCOPE: AESV PDF page-count source fix; only use URL page-count paths when the underlying file exists, otherwise fall back to staged PDF data.
// SEARCH-TOKEN: 20260610_1759-AESV-PDF-PAGECOUNT-SOURCE
// CHANGE-ID: 20260610_1430_PDFPhase2A
// SCOPE: PDF Scores Phase 2A — metadata-only PDF page selection; staged-to-persisted UUID migration; selected-page viewer routing and display labels.
// SEARCH-TOKEN: 20260610_1430-PDF-PAGE-SELECTION
// CHANGE-ID: 20260609_203500_AESVPDFCardTitleRestore
// SCOPE: AddEditSessionView — restore AESV PDF attachment-card caption resolution after viewer rename; custom title/displayName first, then imported filename, then generic PDF fallback.
// SEARCH-TOKEN: 20260609_203500_AESVPDFCardTitleRestore
// CHANGE-ID: 20260607_222700_AESV_PDF_CAPTION_PARITY
// SCOPE: AddEditSessionView — move staged PDF display-name caption inside the AESV attachment tile cell so it renders below the thumbnail.
// SEARCH-TOKEN: 20260607_222700_AESV_PDF_CAPTION_PARITY

// CHANGE-ID: 20260607_213500_AESVPDFDisplayName
// SCOPE: AddEditSessionView — render staged PDF display names below AESV thumbnail tiles only; no persistence/import/viewer/backend changes.
// SEARCH-TOKEN: 20260607_213500_AESV_PDF_DISPLAY_NAME

// CHANGE-ID: 20260606_171500_AESVDocumentAttachmentCardParity
// SCOPE: AddEditSessionView — include document attachments (.file and .pdf) in AESV attachment card grid. No persistence/import/viewer/backend changes.
// SEARCH-TOKEN: 20260606_171500_AESVDocumentAttachmentCardParity

// CHANGE-ID: 20260605_201500_AESV_PickerExtract
// SCOPE: AddEditSessionView — extract picker sheet/view-builder helpers into AddEditSessionView+Pickers without UI or logic changes.
// SEARCH-TOKEN: 20260605_201500_AESV_PickerExtract

// CHANGE-ID: 20260604_204500_SelectorCards_AESV
// SCOPE: Replace AESV instrument/activity wheel pickers with card-sheet selector rows only. No persistence/model/date/duration changes.
// SEARCH-TOKEN: 20260604_204500_SelectorCards_AESV

// CHANGE-ID: 20260517_173800_AESV_FloatingMetadataParity
// SCOPE: AddEditSessionView visual-only — port PRDV floating metadata row language to AESV/Thought mode; remove metadata card/tint treatment while preserving Focus/Notes/Attachments/save behaviours.
// SEARCH-TOKEN: 20260517_173800_AESV_FloatingMetadataParity

// CHANGE-ID: 20260513_081900_AESV_ThoughtThreadSupport
// SCOPE: AddEditSessionView — allow optional Thread selection in Thought mode and preserve Thought threadLabel on save. No analytics/filter/UI redesign changes.
// SEARCH-TOKEN: 20260513_081900_AESV_ThoughtThreadSupport

// CHANGE-ID: 20260501_224500_AESV_ShareToggleInline
// SCOPE: AESV visibility card — remove redundant “On” label and place Share with followers inline with the toggle. No logic or persistence changes.
// SEARCH-TOKEN: 20260501_224500_AESV_ShareToggleInline

// CHANGE-ID: 20260317_183800_AESV_AutoDescriptionReplaceOnFocus
// SCOPE: AddEditSessionView — make untouched auto description clear on first focus and restore current auto description on blur if left empty. No other UI or logic changes.
// SEARCH-TOKEN: 20260317_183800_AESV_AutoDescriptionReplaceOnFocus

// CHANGE-ID: 20260304_144500_Threads_S6_1_AESV_ThreadSuggestions
// SCOPE: Threads v1 Stage 6.1 — provide existing local thread suggestions to ThreadPickerView when launched from AESV. No other UI/logic changes.
// SEARCH-TOKEN: 20260304_144500_Threads_S6_1_AESV_ThreadSuggestions

// CHANGE-ID: 20260304_124500_Threads_S4R2_AESV_TypecheckFix
// SCOPE: AESV Threads v1 — Fix SwiftUI type-check timeout by extracting body content stack into a @ViewBuilder computed property. No UI/logic changes beyond Stage 4 Threads scope.
// SEARCH-TOKEN: 20260304_124500_Threads_S4R2_AESV_TypecheckFix
// CHANGE-ID: 20260304_122500_Threads_S4R_AESV_ThreadCardVisibleAndPersist
// SCOPE: AESV Threads v1 — add visible Thread selector card under Description; bind to Session.threadLabel on hydrate+save; present ThreadPickerView. No other UI/logic changes.
// SEARCH-TOKEN: 20260304_122500_Threads_S4R_AESV_ThreadCardVisibleAndPersist

// CHANGE-ID: 20260227_223900_AESV_desc_pencil_focusDismiss
// SCOPE: AESV visual-only — add pencil affordance to Description editable line (hide while editing) + dismiss keyboard/focus for Description + Notes on tap/scroll. No other UI/logic changes.
// SEARCH-TOKEN: 20260227_223900_AESV_desc_pencil_focusDismiss

// CHANGE-ID: 20260225_122845_AESV_ThumbIconParity_00e0df34
// SCOPE: AESV attachment thumbnails — overlay icon parity with PRDV (eye/eye.slash indicators; hide privacy only when starred; audio star toggles). UI-only; no other logic changes.
// SEARCH-TOKEN: 20260225_122845_AESV_ThumbIconParity_00e0df34

// CHANGE-ID: 20260225_093600_aesv_audio_saveas_titles
// SCOPE: AESV: seed stagedAudioNames_temp for audio Save-as-New to retain title + _n suffix; naming-only
// SEARCH-TOKEN: TRIM_NOORPHANS_20260224_135000_AESV_HELPER_FIX
// CHANGE-ID: 20260224_125814_TrimPersist_NoOrphans
// SCOPE: Trim Persistence Canonicalization — eliminate duplicate/orphan container siblings (PRDV + AESV staged-byte paths only)
// SEARCH-TOKEN: 20260224_095210_AESV_AudioReplacePersistFix_v2_Token

// CHANGE-ID: 20260222_195620_AESV_TmpHygieneHardening
// SCOPE: Local filesystem hygiene hardening — best-effort cleanup of AESV tmp surrogate/alias files on remove, cancel, and successful save. No UI/behavior changes.
// SEARCH-TOKEN: 20260222_195620_AESV_TmpHygieneHardening

// CHANGE-ID: 20260222_141200_AESV_DeletePersist_Warn50MB
// SCOPE: AESV: persist local attachment deletions on save (existing Core Data attachments) + warn on Files-picker attachments >50MB that they will remain local and not publish. No UI/layout changes beyond a single alert.
// SEARCH-TOKEN: 20260222_141200_AESV_DeletePersist_Warn50MB

// CHANGE-ID: 20260209_123100_AESV_StarPersistParity_7c2d3f
// SCOPE: AESV: allow clearing ⭐ to persist (no forced single-image thumbnail); AVV favourite toggle now mirrors AESV toggle + ⭐⇒👁; no UI/layout changes.
// SEARCH-TOKEN: 20260209_113255_AESV_StarToggle_VisualGrid

// CHANGE-ID: 20260130_155652_ShareTogglePersist
// SCOPE: AESV: pass isPublic into PostPublishPayload and always publish on save; Share toggle only sets visibility.
// SEARCH-TOKEN: AESV_VISUAL_PARITY_20260106_214417

// CHANGE-ID: 20260105_183654-aesv-thumb-inclusion-invariants-3109c299
// SCOPE: AESV: remove auto-thumbnail defaults; enforce ⭐⇒👁; privacy→private clears thumbnail; suppress eye badge when starred; gate invalid persisted thumbnails
// CHANGE-ID: 20260103_205708
// SCOPE: Fix AESV AttachmentViewer privacy sync by resolving attachment ID via viewer index (handles persisted URLs). Default unknown => private.

// CHANGE-ID: 20251228_210200-aesv-videoTitleParityFix-01
// SCOPE: AESV video title routing: staged temp titles only for unsaved videos; persisted videos read/write canonical persistedVideoTitles_v1 only; no other logic/UI changes.

// CHANGE-ID: 20251227_163900-aesv-renamewire-audioAliasURL-01
// SCOPE: Wire AttachmentViewer rename callbacks for AESV staged audio/video titles (UserDefaults temp maps) + refresh tick; no other UI/logic changes.
// CHANGE-ID: 20251219_160900-aesv-replace-urlmap-01
// SCOPE: Fix Replace mapping for existing attachments (update Core Data fileURL + URL map); no UI changes.
// CHANGE-ID: 20251218_211500-aesv-attachviewerfixAB-7bbd
// SCOPE: Scope A+B — Harden viewer URL population for staged audio/video + wire audio row controls
// CHANGE-ID: 20251008_172540_aa2f1
// SCOPE: Visual-only — tint add buttons to light grey; remove notes placeholder; hide empty attachments message
// CHANGE-ID: 20260421_191200_AESV_TintResolver_6d2a
// SCOPE: AESV — replace instrument-only metadata card tint path with shared tint resolver. No layout, flow, persistence, or non-tint logic changes.
// SEARCH-TOKEN: 20260421_191200_AESV_TintResolver_6d2a

//  AddEditSessionView.swift
//  MOTIVO
//
//  [ROLLBACK ANCHOR] v7.8 DesignLite — pre
//
//  v7.8 — Edit thumbnails: preload existing images safely
//  - Preload uses only known fields (id, kind, fileURL, isThumbnail).
//  - Image bytes resolved from: absolute path → file:// URL → relative-in-Documents.
//  - Avoids duplicating existing attachments on Save; updates cover flag.
//  - No schema/migrations. No other behaviour changes.
//

// CHANGE-ID: 20260605_192500_AESV_AttachmentPass1
// SCOPE: AddEditSessionView — extract attachment viewer/plumbing into AddEditSessionView+Attachments without UI or logic changes.
// SEARCH-TOKEN: 20260605_192500_AESV_AttachmentPass1

import SwiftUI
import CoreData
import PhotosUI
import AVFoundation
import UIKit
import UniformTypeIdentifiers

// MARK: - Threads v1 Stage 6.1 (AESV) — local suggestions
fileprivate enum ThreadLabelSanitizer_Stage6_1_AESV {
    static let maxLength: Int = 32

    static func sanitize(_ s: String) -> String? {
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        let collapsed = trimmed.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        if collapsed.isEmpty { return nil }
        if collapsed.count <= maxLength { return collapsed }
        let idx = collapsed.index(collapsed.startIndex, offsetBy: maxLength)
        return String(collapsed[..<idx])
    }
}

fileprivate func uniqueSortedThreadOptions_Stage6_1_AESV(_ raw: [String]) -> [String] {
    var seen = Set<String>()
    var out: [String] = []
    out.reserveCapacity(min(raw.count, 32))
    for s in raw {
        guard let clean = ThreadLabelSanitizer_Stage6_1_AESV.sanitize(s) else { continue }
        let key = clean.lowercased()
        if seen.contains(key) { continue }
        seen.insert(key)
        out.append(clean)
    }
    out.sort { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    return out
}







struct AddEditSessionView: View {
    @Environment(\.managedObjectContext) var viewContext
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject var appModeManager: AppModeManager

    // Editing existing session or creating new
    var session: Session? = nil
    var onSuccessfulSave: (() -> Void)? = nil
    /// Thought or session. Fixed for every editor except the one Save…
    /// opens, where the person chooses (`untimedDetails`).
    @State private var entryIsThought: Bool
    var isThoughtMode: Bool { entryIsThought }
    var threadLabelPrefill: String? = nil
    /// Set only by the home page's Save…: the editor offers Thought / Session
    /// and starts private (UntimedSave.swift).
    var untimedDetails: UntimedSaveDetails? = nil
    private var openedBySave: Bool { untimedDetails != nil }
    private let expandDetailsOnOpen: Bool
    @State private var detailsDraft: EntryDetailsDraft?
    @State private var didOpenDetails = false
    @State var durationChosen = false

    // Save thought from the Practice Timer (TimerThoughtHandoff.swift). All
    // optional with empty defaults, so every other caller is unaffected.
    /// Staged media carried in from the timer, seeded ONCE per presentation.
    var prefillAttachments: [StagedAttachment] = []
    var prefillAudioTitles: [UUID: String] = [:]
    var prefillVideoTitles: [UUID: String] = [:]
    var prefillThumbnailID: UUID? = nil
    /// The durable-local-commit callback: the committed staged ids, delivered
    /// inside the save's finalisation — after the Core Data save, before and
    /// independent of the sharing choice and its alert. `onSuccessfulSave`
    /// stays for navigation.
    var onLocalCommit: (([UUID]) -> Void)? = nil
    /// The saved entry's identity, delivered just before `onSuccessfulSave`, so a
    /// caller can offer "View" without owning the save.
    var onSavedEntry: ((NSManagedObjectID) -> Void)? = nil
    /// Layout only: true for the whole presentation when media came in from the
    /// timer, so removing it all does not reflow the page.
    private var arrivedWithAttachments: Bool { !prefillAttachments.isEmpty }
    /// The staged ids that came from the timer; their removal here is "Remove
    /// from thought" (the timer keeps them), not a delete.
    @State var prefilledStagedIDs: Set<UUID> = []
    @State private var didSeedPrefill = false
    /// What the editor held once it had loaded (C-217).
    @State private var draftBaseline: EditorDraftFingerprint?
    @State private var showDiscardChangesDialog = false
    /// Set once a local save has committed, so a second tap cannot create a
    /// second thought behind a pending sharing alert or a slow dismissal.
    @State var didCommitLocally = false

    // Form state
    @State var instruments: [Instrument] = []
    @State var instrument: Instrument?
    @State var timestamp: Date = Date()
    @State var durationSeconds: Int = 0
    @State var activity: SessionActivityType = .practice

    /// P6-I-01 — a save that could not complete must say so. Non-nil presents
    /// the alert; the editor keeps its staged attachments and nothing is removed.
    @State var attachmentSaveErrorMessage: String? = nil
    /// P6-I-02 Unit 2d-1. Holds the editor's finish while the member answers a
    /// "sharing change not saved" alert; runs it exactly once.
    @StateObject private var sharingSaveGate = SharingChoiceSaveGate()

    // Activity description (short detail) + defaulting logic
    @State private var activityDetail: String = ""
    @State private var lastAutoActivityDetail: String = ""     // tracks the last generated default
    @State private var userEditedActivityDetail: Bool = false  // breaks auto-sync once user types

    // User-local activities + selection
    @State var userActivities: [UserActivity] = []
    /// If user picked a custom activity, hold its name separately (do NOT store in activityDetail)
    @State var selectedCustomName: String = ""

    // Threads v1 (owner-only metadata)
    @State private var threadLabel: String? = nil
    @State private var showThreadPicker: Bool = false

    private var existingThreadOptions: [String] {
        guard let uid = PersistenceController.shared.currentUserID, !uid.isEmpty else { return [] }
        let req = NSFetchRequest<Session>(entityName: "Session")
        req.predicate = NSPredicate(format: "ownerUserID == %@ AND threadLabel != nil AND threadLabel != ''", uid)
        req.fetchLimit = 500
        do {
            let results = try viewContext.fetch(req)
            let raw = results.compactMap { $0.threadLabel }
            return uniqueSortedThreadOptions_Stage6_1_AESV(raw)
        } catch {
            return []
        }
    }


    // CP-3: initialises FALSE so the pre-derivation window is protective.
    @State var isPublic: Bool = false
    /// C-236: the entry was shared when this editor opened, so turning the
    /// switch off withdraws a post. Says so beside the switch.
    @State var wasSharedAtOpen: Bool = false
    @State private var notes: String = ""
    @State private var areNotesPrivate_edit: Bool = false

    // Focus (UI-only) — used to dismiss cursor/keyboard on tap away
    @FocusState private var isActivityDetailFocused: Bool
    @FocusState private var isNotesFocused: Bool
    private let writingFromHome: Bool
    @State private var didFocusOnOpen = false
    @State private var notesKeyboardInset: CGFloat = 0
    /// Where Notes is on screen, for the page's tap. A reference, so that
    /// scrolling the page redraws nothing.
    @State private var notesFrame = NotesTap.Frame()

    // Wheels
    @State var showStartPicker = false
    @State var tempDate = Date()

    // Attachments
    @State var stagedAttachments: [StagedAttachment] = []
    @State var selectedThumbnailID: UUID? = nil
    @State var showPhotoPicker = false
    @State var showFileImporter = false
    @State var showCamera = false
    @State var photoPickerItem: PhotosPickerItem?
    @State var showCameraDeniedAlert = false
    /// ONE presenter for every attachment notice AND the Connected share
    /// consent.
    ///
    /// **UNIT 1 reused it rather than adding a second**: `body` is already at
    /// the type-checker's limit here, and a fourth `.alert` — even extracted
    /// into a `ViewModifier` — produced "unable to type-check this expression in
    /// reasonable time". Unit 1b generalises it rather than adding another.
    @State var consentState = ConnectedShareConsentState()
    /// C-241: what the too-large sheet lists; empty when it is not up.
    @State var oversizedItems: [OversizedShareItem] = []

    /// UNIT 1b — the omissions the member authorised for THIS publish. Never
    /// persisted to the attachment's privacy state; it travels in the payload.
    @State var authorisedOmissions: [UUID] = []

    static let publishUploadLimitBytesInt = Int(publishUploadLimitBytes)

    @State var publishLimitAlertMessage: String = ""


    @State var viewerRequest: AESVAttachmentViewerRequest? = nil
    @State var pdfPageSelectionRequest: PDFPageSelectionRequest? = nil
    @State var scorePageSelectionRequest_AESV: PDFPageSelectionRequest? = nil
    @State var attachmentTitlesRefreshTick: Int = 0
    @State var showScoreAttachLibrary: Bool = false
    @State var showSketchPad: Bool = false
    /// Which of this entry's PDF attachments are manuscript sketches (they carry a drawing).
    @State var sketchAttachmentIDs_AESV: Set<UUID> = []
    @State var sketchEdit_AESV: AESVSketchEditRequest? = nil
    /// Saved sketches edited in this editor and not yet saved with the entry.
    @State var sketchEdits_AESV = ManuscriptSketchEdits()
    /// Recovery copies of sketches the pad has handed to this editor and the entry has not saved yet.
    @State var sketchRecovery_AESV = ManuscriptSketchRecoveryLedger()
    @State var attachedScoreIDs_AESV: [UUID] = []
    @State var scorePageSelections_AESV: [UUID: AESVScorePageSelection] = [:]
    @State var existingScoreAttachmentIDsByScoreID_AESV: [UUID: UUID] = [:]

    /// P6-I-01 — score finalisations held until the save is durable.
    /// `(attachmentID, scoreURL, selectedPages, scoreIDIfCreatedByThisAttempt)`.
    @State var pendingScoreFinalisations_AESV: [(UUID, URL, [Int]?, UUID?)] = []

    // UI stability (instruments empty-state)
    @State private var instrumentsGateArmed = false
    @State private var instrumentsReady = false

    // Track which staged attachments came from Core Data (existing) to prevent duplication on save
    @State var existingAttachmentIDs: Set<UUID> = []

    // Track existing (Core Data) attachment IDs that were deleted in AESV so we can delete them from Core Data on save.
    @State var deletedExistingAttachmentIDs: Set<UUID> = []

    static let publishUploadLimitBytes: Int64 = ConnectedUploadLimit.bytes


    // Map existing (Core Data) attachment IDs to their resolved on-disk URLs so the viewer can play audio/video without relying on staged bytes.
    @State var existingAttachmentURLMap: [UUID: URL] = [:]

    // Primary Activity persisted ref
    @AppStorage("primaryActivityRef") var primaryActivityRef: String = "core:0"
    @AppStorage("appSettings_tintMode") private var tintModeRawValue: String = Theme.TintMode.auto.rawValue
    @State private var cachedMetadataCardTint: Theme.ResolvedTint = Theme.ResolvedTint(source: .off, instrumentLabel: nil, activityLabel: nil)

    @State private var selectedDotIndex_edit: Int?

    // ---- Privacy cache & helpers (ID-first, URL-fallback) ----
    @State var privacyMap: [String: Bool] = [:]

    func privacyKey(id: UUID?, url: URL?) -> String? {
        if let id { return "id://\(id.uuidString)" }
        if let url { return url.absoluteString }
        return nil
    }

    func loadPrivacyMap() {
        privacyMap = (UserDefaults.standard.dictionary(forKey: AttachmentPrivacy.mapKey) as? [String: Bool]) ?? [:]
    }

    func isPrivate(id: UUID?, url: URL?) -> Bool {
        if let key = privacyKey(id: id, url: url) {
            if let v = privacyMap[key] { return v }
            return AttachmentPrivacy.isPrivate(id: id, url: url)
        }
        return true
    }

    func setPrivate(id: UUID?, url: URL?, _ value: Bool) {
        guard let key = privacyKey(id: id, url: url) else { return }
        // Update local cache first for instant UI
        privacyMap[key] = value
        // Persist via centralized helper (also posts didChange notification)
        AttachmentPrivacy.setPrivate(id: id, url: url, value)
    }
    // ---- end privacy helpers ----

    // Persisted audio title overrides (existing store)
    let persistedAudioTitlesKey = "persistedAudioTitles_v1"
    func loadPersistedAudioTitles() -> [String: String] {
        (UserDefaults.standard.dictionary(forKey: persistedAudioTitlesKey) as? [String: String]) ?? [:]
    }

    // Persisted video title overrides (existing store)
    let persistedVideoTitlesKey = "persistedVideoTitles_v1"
    func loadPersistedVideoTitles() -> [String: String] {
        (UserDefaults.standard.dictionary(forKey: persistedVideoTitlesKey) as? [String: String]) ?? [:]
    }

    /// Remove the `FocusDotIndex:` and `StateIndex:` lines from `notes` for clean UI display.
    private func stripFocusTokensFromNotes_edit() {
        let tokens = ["FocusDotIndex:", "StateIndex:"]
        for t in tokens {
            while let r = notes.range(of: t) {
                let tail = notes[r.upperBound...]
                let end = tail.firstIndex(of: "\n") ?? notes.endIndex
                notes.removeSubrange(r.lowerBound..<end)
                if notes.hasSuffix("\n\n") { notes.removeLast() }
            }
        }
        notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Preselect from notes if a FocusDotIndex or legacy StateIndex exists
    private func preselectFocusFromNotesIfNeeded_edit() {
        guard selectedDotIndex_edit == nil, !notes.isEmpty else { return }

        if let r = notes.range(of: "FocusDotIndex:") {
            let tail = notes[r.upperBound...]
            let line = tail.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false).first ?? ""
            if let n = Int(line.trimmingCharacters(in: .whitespacesAndNewlines)), (0...11).contains(n) {
                selectedDotIndex_edit = n
                stripFocusTokensFromNotes_edit()
                return
            }
        }

        // Back-compat from legacy StateIndex: 0–3 → center dots
        if let r = notes.range(of: "StateIndex:") {
            let tail = notes[r.upperBound...]
            let line = tail.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false).first ?? ""
            if let n = Int(line.trimmingCharacters(in: .whitespacesAndNewlines)), (0...3).contains(n) {
                let centers = [1, 4, 7, 10]
                selectedDotIndex_edit = centers[n]
                stripFocusTokensFromNotes_edit()
            }
        }
    }

    /// Preselect from the structural Session.effort value when no note token exists.
    private func preselectFocusFromSessionEffortIfNeeded_edit(_ session: Session?) {
        guard selectedDotIndex_edit == nil else { return }
        guard let session else { return }
        guard session.entity.attributesByName.keys.contains("effort") else { return }

        let effortDot = Int(session.effort)
        selectedDotIndex_edit = (effortDot == 5) ? nil : effortDot
    }

    /// Apply/replace the FocusDotIndex line before saving
    private func applyFocusToNotesBeforeSave_edit() {
        // Notes must remain user-entered text only.
        // Focus is stored structurally (Session.effort / publish payload effort).
        stripFocusTokensFromNotes_edit()
    }

    init(
        session: Session? = nil,
        isThoughtMode: Bool = false,
        focusNotesOnOpen: Bool = false,
        expandDetailsOnOpen: Bool = false,
        threadLabelPrefill: String? = nil,
        untimedDetails: UntimedSaveDetails? = nil,
        prefillAttachments: [StagedAttachment] = [],
        prefillAudioTitles: [UUID: String] = [:],
        prefillVideoTitles: [UUID: String] = [:],
        prefillThumbnailID: UUID? = nil,
        onLocalCommit: (([UUID]) -> Void)? = nil,
        onSavedEntry: ((NSManagedObjectID) -> Void)? = nil,
        onSuccessfulSave: (() -> Void)? = nil
    ) {
        self.session = session
        self.expandDetailsOnOpen = expandDetailsOnOpen && session == nil && untimedDetails == nil && !isThoughtMode
        self.onSuccessfulSave = onSuccessfulSave
        writingFromHome = focusNotesOnOpen && isThoughtMode && session == nil
            && untimedDetails == nil && prefillAttachments.isEmpty
        if let untimedDetails, session == nil {
            _entryIsThought = State(initialValue: !untimedDetails.startsAsSession)
        } else {
            _entryIsThought = State(initialValue: isThoughtMode || (session?.isThought ?? false))
        }
        self.untimedDetails = session == nil ? untimedDetails : nil
        self.threadLabelPrefill = threadLabelPrefill
        self.prefillAttachments = prefillAttachments
        self.prefillAudioTitles = prefillAudioTitles
        self.prefillVideoTitles = prefillVideoTitles
        self.prefillThumbnailID = prefillThumbnailID
        self.onLocalCommit = onLocalCommit
        self.onSavedEntry = onSavedEntry
        // Seed time-related fields on edit so they don’t flash empty
        if let s = session {
            if let ts = s.timestamp { _timestamp = State(initialValue: ts) }
            _durationSeconds = State(initialValue: Int(s.durationSeconds))

            // Threads v1 (owner-only metadata)
            if s.entity.attributesByName.keys.contains("threadLabel") {
                let raw = (s.value(forKey: "threadLabel") as? String) ?? ""
                _threadLabel = State(initialValue: sanitizeThreadLabel_v1(raw))
            }
        } else if let clean = sanitizeThreadLabel_v1(threadLabelPrefill) {
            _threadLabel = State(initialValue: clean)
        }
    }

    private var isEdit: Bool { session != nil }
    private var hasNoInstruments: Bool { instruments.isEmpty }
    private var hasMultipleInstruments: Bool { instruments.count > 1 }

    private var aesvTintMode: Theme.TintMode {
        Theme.TintMode(rawValue: tintModeRawValue) ?? .auto
    }

    private var effectiveInstrumentTintLabel: String? {
        if let selectedName = instrument?.name,
           let normalized = Theme.InstrumentTint.normalizedLabel(selectedName) {
            return normalized
        }

        if hasMultipleInstruments,
           let fallbackName = instrument?.name ?? instruments.first?.name,
           let normalized = Theme.InstrumentTint.normalizedLabel(fallbackName) {
            return normalized
        }

        if let onlyName = instruments.first?.name,
           let normalized = Theme.InstrumentTint.normalizedLabel(onlyName) {
            return normalized
        }

        return nil
    }

    private var effectiveActivityTintLabel: String? {
        let trimmedCustom = selectedCustomName.trimmingCharacters(in: .whitespacesAndNewlines)
        let display = trimmedCustom.isEmpty ? activity.label : trimmedCustom
        return Theme.ActivityTint.normalizedLabel(display)
    }

    private var tintOwnerID: String? {
        #if DEBUG
        if let override = UserDefaults.standard.string(forKey: "Debug.currentUserIDOverride")?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !override.isEmpty {
            return override
        }
        #endif

        if let persistenceID = PersistenceController.shared.currentUserID?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !persistenceID.isEmpty {
            return persistenceID
        }

        return nil
    }

    private func normalizedInstrumentLabel(for item: Session) -> String? {
        if let label = item.userInstrumentLabel,
           let normalized = Theme.InstrumentTint.normalizedLabel(label) {
            return normalized
        }

        if let instrument = item.instrument,
           let name = instrument.name,
           let normalized = Theme.InstrumentTint.normalizedLabel(name) {
            return normalized
        }

        return nil
    }

    private func normalizedActivityLabel(for item: Session) -> String? {
        let trimmedCustom = (item.userActivityLabel ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedCustom.isEmpty,
           let normalized = Theme.ActivityTint.normalizedLabel(trimmedCustom) {
            return normalized
        }

        if let activity = SessionActivityType(rawValue: item.activityType),
           let normalized = Theme.ActivityTint.normalizedLabel(activity.label) {
            return normalized
        }

        return nil
    }

    private func recomputeMetadataCardTintIfNeeded() {
        let currentInstrument = effectiveInstrumentTintLabel
        let currentActivity = effectiveActivityTintLabel

        guard let ownerID = tintOwnerID else {
            cachedMetadataCardTint = Theme.resolvedTint(
                instrument: currentInstrument,
                activity: currentActivity,
                tintMode: aesvTintMode,
                instrumentCounts: [:],
                activityCounts: [:]
            )
            return
        }

        let request = NSFetchRequest<Session>(entityName: "Session")
        request.predicate = NSPredicate(format: "ownerUserID == %@", ownerID)
        request.fetchBatchSize = 256

        do {
            let sessions = try viewContext.fetch(request)

            var instrumentCounts: [String: Int] = [:]
            instrumentCounts.reserveCapacity(16)
            var activityCounts: [String: Int] = [:]
            activityCounts.reserveCapacity(16)

            for item in sessions {
                if let instrumentLabel = normalizedInstrumentLabel(for: item) {
                    instrumentCounts[instrumentLabel, default: 0] += 1
                }
                if let activityLabel = normalizedActivityLabel(for: item) {
                    activityCounts[activityLabel, default: 0] += 1
                }
            }

            cachedMetadataCardTint = Theme.resolvedTint(
                instrument: currentInstrument,
                activity: currentActivity,
                tintMode: aesvTintMode,
                instrumentCounts: instrumentCounts,
                activityCounts: activityCounts
            )
        } catch {
            cachedMetadataCardTint = Theme.resolvedTint(
                instrument: currentInstrument,
                activity: currentActivity,
                tintMode: aesvTintMode,
                instrumentCounts: [:],
                activityCounts: [:]
            )
        }
    }

    private var instrumentCardFillColor: Color {
        guard cachedMetadataCardTint.source == .instrument else {
            return Theme.Colors.surface(colorScheme)
        }

        return cachedMetadataCardTint.fill(
            ownerID: tintOwnerID,
            scheme: colorScheme,
            strength: .cardMedium
        )
    }

    private var instrumentCardStrokeColor: Color {
        guard cachedMetadataCardTint.source == .instrument else {
            return Theme.Colors.cardStroke(colorScheme)
        }

        return cachedMetadataCardTint.stroke(
            ownerID: tintOwnerID,
            scheme: colorScheme,
            strength: .cardMedium
        )
    }

    private var activityCardFillColor: Color {
        guard cachedMetadataCardTint.source == .activity else {
            return Theme.Colors.surface(colorScheme)
        }

        return cachedMetadataCardTint.fill(
            ownerID: tintOwnerID,
            scheme: colorScheme,
            strength: .cardMedium
        )
    }

    private var activityCardStrokeColor: Color {
        guard cachedMetadataCardTint.source == .activity else {
            return Theme.Colors.cardStroke(colorScheme)
        }

        return cachedMetadataCardTint.stroke(
            ownerID: tintOwnerID,
            scheme: colorScheme,
            strength: .cardMedium
        )
    }

    private var editorPage: some View {
        ScrollView {
            // In a body of its own: inline, the editor's content was copied
            // through every container around it (`BuiltInItsOwnBody`).
            BuiltInItsOwnBody { contentStack }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.top, Theme.Spacing.m)
            .padding(.bottom, Theme.Spacing.xl)
            // A centred column where the editor fills a wide, tall window;
            // the whole width still scrolls.
            .wideWindowColumn()
        }
        .scrollDismissesKeyboard(.interactively)
    }

    var body: some View {
    NavigationStack {
        editorPage
        // Keep the current audience visible alongside Save.
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 0) {
                if appModeManager.canShareWithFollowers {
                    EntrySharingSummary(audience: audience)
                }
                oversizedPresenter_AESV
            }
        }
        .safeAreaInset(edge: .bottom) {
            Color.clear
                .frame(height: isNotesFocused && !writingFromHome ? notesKeyboardInset : 0)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notification in
            guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else {
                return
            }

            // The window, not the screen: equal on iPhone, not on the unfolded Duo.
            notesKeyboardInset = WindowMetrics.keyboardOverlap(keyboardFrameInScreen: frame)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            notesKeyboardInset = 0
        }
        // A tap on the page puts the keyboard away. A tap inside Notes is
        // the person placing the cursor, so Notes keeps the keyboard (C-255).
        .simultaneousGesture(
            SpatialTapGesture(coordinateSpace: .global).onEnded { tap in
                isActivityDetailFocused = false
                if NotesTap.dismissesKeyboard(at: tap.location, notesFrame: notesFrame.rect) {
                    isNotesFocused = false
                }
            }
        )
        .navigationTitle(editorTitle)
        .navigationBarTitleDisplayMode(.inline)
        // Where the editor opens as a sheet in a roomy window (a new entry on
        // iPad), a page-sized sheet, not the small panel that needed scrolling
        // to reach Save. No effect on iPhone, where a sheet fills the width.
        .presentationSizing(ColumnPageSizing())
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    if detailsDraft != nil {
                        detailsDraft = nil
                        return
                    }
                    // C-217. Cancel throws away notes and new attachments:
                    // it asks first when there is something to lose.
                    if EditorDraftFingerprint.shouldConfirmDiscard(
                        baseline: draftBaseline, current: currentDraftFingerprint) {
                        showDiscardChangesDialog = true
                    } else {
                        cancelAndCleanup_AESV_bestEffort()
                    }
                }
                .font(.body.weight(.medium))
                .foregroundStyle(Color.primary)
                .confirmationDialog("Discard changes?", isPresented: $showDiscardChangesDialog,
                                    titleVisibility: .visible) {
                    Button("Discard Changes", role: .destructive) { cancelAndCleanup_AESV_bestEffort() }
                    Button("Keep Editing", role: .cancel) { }
                }
            }
            // The one save action, in the same place for a session and a
            // thought (2026-11-21): always reachable, however much sits above
            // the notes, and with the keyboard up. A session's used to be a
            // button at the foot of the page.
            ToolbarItem(placement: .confirmationAction) {
                if let detailsDraft {
                    Button("Done") {
                        applyDetails(detailsDraft)
                        self.detailsDraft = nil
                    }
                    .disabled(!isThoughtMode && detailsDraft.invalidDuration)
                    .foregroundStyle(detailsDraft.invalidDuration ? Theme.Colors.secondaryText : EntryStyle.privacy)
                    .accessibilityIdentifier("button.doneDetails")
                } else {
                    // Disabled reads quiet: secondary colour, lower opacity, same place.
                    let saveEnabled = canSaveEntry && !sharingSaveGate.isAwaitingDecision && !didCommitLocally
                    // The action is the Connected preflight and nothing else
                    // (pinned by ConsentAtBothPublishSitesTests).
                    Button(action: { attemptSaveWithConnectedPreflight() }) {
                        Text(saveButtonTitle)
                    }
                        .font(.body.weight(saveEnabled ? .semibold : .regular))
                        .foregroundStyle(saveEnabled ? EntryStyle.privacy : Theme.Colors.secondaryText)
                        .opacity(saveEnabled ? 1.0 : 0.6)
                        .disabled(!saveEnabled)
                        .accessibilityLabel(saveButtonTitle)
                        .accessibilityIdentifier(isThoughtMode ? "button.saveThought" : "button.saveSession")
                }
            }
        }
        .sheet(isPresented: $showThreadPicker, onDismiss: { SheetLeaveTouchShield.end() }) { ThreadPickerView(selectedThread: $threadLabel, recentThreads: existingThreadOptions) }
        .sheet(isPresented: $showStartPicker, onDismiss: { SheetLeaveTouchShield.end() }) { startPicker }
        .photosPicker(isPresented: $showPhotoPicker,
                      selection: $photoPickerItem,
                      matching: .any(of: [.images, .videos]))
        .task(id: photoPickerItem) {
            guard let item = photoPickerItem else { return }
            if let contentType = item.supportedContentTypes.first {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    // UNIT 1 — the validated format comes from the item's own
                    // UTType, so an iPhone HEIC is stored as `.heic` rather than
                    // renamed `.jpg`. Device-measured before this change: an
                    // ordinary camera photo was stored `.jpg`.
                    if let format = AttachmentImportPolicy.classify(pickerType: contentType) {
                        stageData(data, kind: format.kind, sourceFormat: format)
                    } else {
                        consentState.present(notice: AttachmentImportPolicy.unsupportedItemMessage)
                    }
                }
            } else {
                consentState.present(notice: AttachmentImportPolicy.unsupportedItemMessage)
            }
        }
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: AttachmentImportPolicy.importerContentTypes, allowsMultipleSelection: true, onCompletion: handleFileImport)
        .fullScreenCover(isPresented: $showSketchPad) {
            // A finished sketch is staged like an imported PDF; it carries its own drawing.
            // Until this entry is saved the sketch exists only here in memory,
            // so its recovery copy is kept and noted against the staged item.
            ManuscriptPadView(recovery: .new(excluding: sketchRecovery_AESV.held)) { result in
                let stagedID = stageData(result.data, kind: .pdf, displayName: result.title)
                sketchRecovery_AESV.handedOver(key: result.recoveryKey, for: stagedID)
            }
        }
        .fullScreenCover(item: $sketchEdit_AESV) { request in
            // An attached sketch's title is its own: it changes when it is typed, as in the viewer.
            ManuscriptPadView(existing: request.sketch, title: request.title, recovery: request.recovery,
                              onRename: { renameSketch_AESV(request.id, to: $0) }) { result in
                try applyEditedSketch_AESV(result.data, id: request.id)
                sketchRecovery_AESV.handedOver(key: result.recoveryKey, for: request.id)
            }
        }
        .sheet(isPresented: $showScoreAttachLibrary) {
            ScoresLibraryView(
                mode: .attach,
                onAttachScore: { score in
                    attachScore_AESV(score)
                }
            )
        }
        .sheet(item: $scorePageSelectionRequest_AESV) { request in
            PDFPageSelectionSheet(
                pageCount: request.pageCount,
                selectedPages: Binding(
                    get: { selectedPagesForScore_AESV(request.id) },
                    set: { setSelectedPagesForScore_AESV($0, id: request.id) }
                )
            )
        }
        .sheet(isPresented: $showCamera) {
            CameraCaptureView { image in
                if let data = image.jpegData(compressionQuality: 0.8) { stageData(data, kind: .image) }
            }
        }
        .alert("Camera access denied",
               isPresented: $showCameraDeniedAlert,
               actions: {
                   Button("OK", role: .cancel) {}
                   Button("Open Settings") {
                       if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                   }
               },
               message: { Text("Enable camera access in Settings → Privacy → Camera to take photos.") })
        .modifier(AttachmentSaveErrorAlert(message: $attachmentSaveErrorMessage))
        .modifier(SharingChoiceSaveAlertModifier(gate: sharingSaveGate))
        .alert(consentState.title,
               isPresented: Binding(get: { consentState.isPresented && !consentState.requiresChoice },
                                    set: { if !$0 { consentState.dismiss() } }),
               actions: {
                   if consentState.requiresChoice {
                       // Cancel returns to the editor: the dialog was raised BY
                       // pressing Save, so "go back" is the least surprising
                       // meaning, and it avoids leaving a session saved locally
                       // with Share ON while nothing was ever queued.
                       Button("Cancel", role: .cancel) { consentState.dismiss() }
                       Button("Share Without It") { confirmShareWithoutOmittedAttachments() }
                   } else {
                       Button("OK", role: .cancel) { consentState.dismiss() }
                   }
               },
               message: { Text(consentState.message) })
        .fullScreenCover(item: $viewerRequest) { req in
            let imageURLs: [URL] = (req.mode == .visual) ? req.imageURLs : []
            let videoURLs: [URL] = (req.mode == .visual) ? req.videoURLs : []
            let audioURLs: [URL] = (req.mode == .audio) ? req.audioURLs : []
            let pdfURLs: [URL] = (req.mode == .visual) ? req.pdfURLs : []
            let combined = imageURLs + videoURLs + audioURLs + pdfURLs
            let startIndex = min(max(req.startIndex, 0), max(combined.count - 1, 0))

            let viewerAttachmentIDs: [UUID] = req.viewerAttachmentIDs

            let namesDict = (UserDefaults.standard.dictionary(forKey: "stagedAudioNames_temp") as? [String: String]) ?? [:]
            let persistedTitles = loadPersistedAudioTitles()
            let audioTitles: [String] = audioURLs.enumerated().map { index, u in
                let fallbackStem = u.deletingPathExtension().lastPathComponent
                guard index < viewerAttachmentIDs.count else { return fallbackStem }
                let attID = viewerAttachmentIDs[index]

                // Prefer persisted override; then staged map; finally fall back to stem
                let persisted = (persistedTitles[attID.uuidString] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                if !persisted.isEmpty { return persisted }
                let staged = (namesDict[attID.uuidString] ?? fallbackStem).trimmingCharacters(in: .whitespacesAndNewlines)
                return staged.isEmpty ? fallbackStem : staged
            }

attachmentViewer_AESV(imageURLs: imageURLs, startIndex: startIndex, videoURLs: videoURLs, audioURLs: audioURLs, pdfURLs: pdfURLs, audioTitles: audioTitles, req: req)
        }
        .task {
            hydrate()
            if expandDetailsOnOpen && !didOpenDetails {
                didOpenDetails = true
                detailsDraft = currentDetails
            }
            // Only the direct writing action asks for a keyboard, once.
            if writingFromHome && !didFocusOnOpen {
                didFocusOnOpen = true
                isNotesFocused = true
            }
        }
        // With unsaved changes a swipe down must not close the sheet: it
        // would discard them without asking. Cancel asks.
        .interactiveDismissDisabled(
            detailsDraft != nil ||
            EditorDraftFingerprint.shouldConfirmDiscard(baseline: draftBaseline, current: currentDraftFingerprint)
        )
        // A tap as a picker sheet leaves must not close the editor (C-238).
        .shieldsTouchesWhilePickerSheetLeaves(
            pickerUp: showThreadPicker || showStartPicker
        )
        .onAppear {
            preselectFocusFromNotesIfNeeded_edit()
            loadPrivacyMap()
            // Ensure token is hidden in Notes whenever view appears
            stripFocusTokensFromNotes_edit()
        }
        .onAppear {
            recomputeMetadataCardTintIfNeeded()
        }
        .onReceive(NotificationCenter.default.publisher(for: AttachmentPrivacy.didChangeNotification)) { _ in
            loadPrivacyMap()
        }
        .onChange(of: activity) { _, _ in
            maybeUpdateActivityDetailFromDefaults()
        }
        .onChange(of: timestamp) { _, _ in
            maybeUpdateActivityDetailFromDefaults()
        }
        .onChange(of: tintModeRawValue) {
            recomputeMetadataCardTintIfNeeded()
        }
        .onChange(of: instrument) {
            recomputeMetadataCardTintIfNeeded()
        }
        .onChange(of: activity) {
            recomputeMetadataCardTintIfNeeded()
        }
        .onChange(of: selectedCustomName) {
            recomputeMetadataCardTintIfNeeded()
        }
            .onChange(of: isActivityDetailFocused) { oldValue, newValue in
                if oldValue == false && newValue == true {
                    let trimmed = activityDetail.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !userEditedActivityDetail,
                       !trimmed.isEmpty,
                       activityDetail == lastAutoActivityDetail {
                        activityDetail = ""
                    }
                }

                if oldValue == true && newValue == false {
                    let trimmed = activityDetail.trimmingCharacters(in: .whitespacesAndNewlines)
                    if trimmed.isEmpty {
                        let autoDesc = editorDefaultDescription(
                            timestamp: timestamp,
                            activity: activity,
                            customName: selectedCustomName
                        )
                        activityDetail = autoDesc
                        lastAutoActivityDetail = autoDesc
                        userEditedActivityDetail = false
                    }
                }
            }
        .onChange(of: activityDetail) { old, new in
            let trimmed = new.trimmingCharacters(in: .whitespacesAndNewlines)
            userEditedActivityDetail = (!trimmed.isEmpty && trimmed != lastAutoActivityDetail)
        }
        .onAppear {
            instrumentsGateArmed = false
            instrumentsReady = false
            // Give instruments a breath to bind if they’re coming from Core Data
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                instrumentsGateArmed = true
                // If they’re already non-empty by now, mark ready
                if !instruments.isEmpty { instrumentsReady = true }
            }
        }
        .onChange(of: instruments.count) { _, newCount in
            // As soon as instruments arrive, it's safe to render their section
            if newCount > 0 { instrumentsReady = true }
        }
        .appBackground()
    }
}

    // MARK: - Editor layout
    private var editorTitle: String {
        if detailsDraft != nil && isThoughtMode { return "Time" }
        if expandDetailsOnOpen && (detailsDraft == nil || durationSeconds == 0) { return "Log session" }
        if detailsDraft != nil { return "Details" }
        if openedBySave { return "Save…" }
        if writingFromHome { return "Thought" }
        if isThoughtMode { return isEdit ? "Edit Thought" : "Add Thought" }
        return isEdit ? "Edit Session" : "Add Session"
    }

    private var contentStack: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            if openedBySave {
                entryTypeChoice
                    .inactiveDuringDetails(detailsDraft != nil)
            }
            if (openedBySave || (isThoughtMode && arrivedWithAttachments)) && !stagedAttachments.isEmpty {
                attachmentsGridSection
                    .inactiveDuringDetails(detailsDraft != nil)
            }
            if !isThoughtMode && hasNoInstruments && instrumentsGateArmed && !instrumentsReady {
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Text("No instruments found").sectionHeader()
                    Text("Add an instrument in your Profile to save this session.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.Colors.secondaryText)
                }
                .cardSurface()
            }
            if writingFromHome {
                notesCard
                writingDetails
            } else {
                detailsCard
                if !isThoughtMode && !openedBySave {
                    visibilityRow.inactiveDuringDetails(detailsDraft != nil)
                }
                notesCard.inactiveDuringDetails(detailsDraft != nil)
            }
            Group {
                if isThoughtMode || openedBySave { visibilityRow }
                if !scoreAttachmentItems_AESV.isEmpty {
                    scoreAttachmentsSection_AESV.cardSurface()
                }
                if !openedBySave && !(isThoughtMode && arrivedWithAttachments) {
                    attachmentsGridSection
                }
                if !isThoughtMode {
                    EntryFocusCard(selectedDotIndex: $selectedDotIndex_edit)
                }
                if openedBySave || (isThoughtMode && arrivedWithAttachments) {
                    addAttachmentControls.cardSurface(padding: Theme.Spacing.m)
                }
            }
            .inactiveDuringDetails(detailsDraft != nil)
        }
    }

    private var detailsCard: some View {
        EntryDetailsCard(
            current: currentDetails, draft: $detailsDraft, title: $activityDetail,
            titleFocus: $isActivityDetailFocused, previewTitle: { value in
                if userEditedActivityDetail { return activityDetail }
                return editorDefaultDescription(timestamp: value.timestamp, activity: value.activity,
                                                customName: value.customName)
            },
            instruments: instruments, activityChoices: EntryDetailsDraft.activityChoices(
                primary: normalizedPrimary(), custom: userActivities.compactMap(\.displayName)),
            thread: threadLabel, openThread: { showThreadPicker = true }, isThought: isThoughtMode,
            showDurationError: UntimedSave.showsDurationError(
                openedBySave: openedBySave || expandDetailsOnOpen, seconds: durationSeconds, chosen: durationChosen))
    }

    /// Thought or Session, in the editor Save… opens. It changes which
    /// fields show and what Save writes; every field keeps its value.
    @ViewBuilder
    private var entryTypeChoice: some View {
        Picker("Entry type", selection: $entryIsThought) {
            Text("Thought").tag(true)
            Text("Session").tag(false)
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("picker.entryType")
    }

    /// Keep both pickers within reach above the keyboard. A long Thread
    /// or larger text gets the full rows so neither value is truncated.
    private var writingDetails: some View {
        let time = formattedDate(timestamp)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: Theme.Spacing.m) {
                Button {
                    showThreadPicker = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "point.3.connected.trianglepath.dotted")
                        Text(threadLabel ?? "Thread")
                        Image(systemName: "chevron.right").imageScale(.small)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .foregroundStyle(Theme.Colors.accent)
                .accessibilityLabel("Thread")
                .accessibilityValue(threadLabel ?? "None")
                .accessibilityIdentifier("picker.thread")
                Spacer(minLength: 0)
                Button {
                    tempDate = timestamp
                    showStartPicker = true
                } label: {
                    HStack(spacing: 6) {
                        Text(time)
                        Image(systemName: "chevron.right").imageScale(.small)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .foregroundStyle(.secondary)
                .accessibilityLabel("Time")
                .accessibilityValue(time)
            }
            .font(Theme.Text.meta.weight(.medium))
            .buttonStyle(.plain)
            .lineLimit(1)
            detailsCard
        }
    }

    /// C-236. Wording only; see `SaveSharingCopy`.
    private var saveButtonTitle: String {
        SaveSharingCopy.buttonTitle(sharingAvailable: appModeManager.canShareWithFollowers,
                                    isShared: isPublic, isThought: isThoughtMode)
    }

    private var withdrawing: Bool {
        SaveSharingCopy.showsWithdrawalWarning(sharingAvailable: appModeManager.canShareWithFollowers,
                                               wasShared: wasSharedAtOpen, isShared: isPublic)
    }

    private var audience: EntryAudience {
        let scores = scoreAttachmentItems_AESV.count
        return EntryAudience(
            shared: isPublic, thought: isThoughtMode, withdrawing: withdrawing,
            hasNotes: !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            privateNotes: areNotesPrivate_edit, focus: selectedDotIndex_edit != nil, thread: threadLabel != nil,
            files: stagedAttachments.count + scores,
            privateFiles: stagedAttachments.filter { isPrivate(id: $0.id, url: surrogateURL(for: $0)) }.count,
            recordingsOnly: scores == 0 && stagedAttachments.allSatisfy { $0.kind == .audio })
    }

    @ViewBuilder private var visibilityRow: some View {
        if appModeManager.canShareWithFollowers {
            EntrySharingToggle(isPublic: $isPublic, withdrawing: withdrawing)
        }
    }

    private var notesHeight: CGFloat {
        if writingFromHome { return 120 }
        if openedBySave { return 64 }
        if expandDetailsOnOpen { return detailsDraft != nil && notes.isEmpty ? 68 : 116 }
        return isThoughtMode ? 206 : 92
    }

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            EntryNotesHeading(canChoosePrivacy: appModeManager.canUseNotesPrivacy,
                              isPublic: isPublic, privateNotes: $areNotesPrivate_edit)
            if writingFromHome { Spacer().frame(height: Theme.Spacing.s) }
            ZStack(alignment: .topLeading) {
                if notes.isEmpty && !writingFromHome {
                    Text("Add a note…")
                        .foregroundStyle(.tertiary)
                        .padding(.top, 8)
                        .allowsHitTesting(false)
                }
                    TextEditor(text: $notes)
                        .focused($isNotesFocused)
                        .scrollContentBackground(.hidden)
                        .font(Theme.Text.body)
                        .frame(minHeight: notesHeight)
                        .accessibilityLabel("Notes")
                        // A Thought written from Home keeps its cursor
                        // above the keyboard, wherever in the text it is.
                        .background {
                            if writingFromHome { CursorFollower() }
                        }
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                            notesFrame.rect = $0
                        }
            }
            .padding(.horizontal, writingFromHome ? 0 : -5)
        }
        .cardSurface()
        .padding(.bottom, writingFromHome ? Theme.Spacing.s : 0)
    }

    /// The attachments card with its page-selection sheet.
    @ViewBuilder
    private var attachmentsGridSection: some View {
                // Attachments grid
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    if stagedAttachments.isEmpty { Text("Attachments").sectionHeader() }
                    if !stagedAttachments.isEmpty {
                        let visuals = stagedAttachments.filter { $0.kind != .audio }
                        let audioOnly = stagedAttachments.filter { $0.kind == .audio }

                        if !visuals.isEmpty {
                            let columns = [GridItem(.adaptive(minimum: 128), spacing: 12)]
                            LazyVGrid(columns: columns, spacing: 12) {
                                                            ForEach(visuals) { att in
                                                                VStack(alignment: .leading, spacing: 4) {
                                                                    ZStack(alignment: .topTrailing) {
                                                                        // Tile content
                                                                        AttachmentTileContent(att: att)
                                                                            .frame(width: 128, height: 128)
                                                                            .background(Color.secondary.opacity(0.08))
                                                                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                                                            .overlay(
                                                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                                                    .stroke(.secondary.opacity(0.15), lineWidth: 1)
                                                                            )
    
                                                                        // Right-side vertical controls: Star, Privacy, Delete
                                                                        VStack(spacing: 6) {
                                                                            // A manuscript sketch is starred here like a photo; other
                                                                            // PDFs keep their star in the viewer, as before.
                                                                            if att.kind == .image || att.kind == .audio || att.kind == .video
                                                                                || sketchAttachmentIDs_AESV.contains(att.id) {
                                                                                Image(systemName: selectedThumbnailID == att.id ? "star.fill" : "star")
                                                                                    .font(.system(size: 16))
                                                                                    .foregroundStyle(EntryStyle.link)
                                                                                    .padding(8)
                                                                                    .background(.ultraThinMaterial, in: Circle())
                                                                                    .onTapGesture {
                                                                                        let fileURL: URL? = surrogateURL(for: att)
                                                                                        let privNow: Bool = isPrivate(id: att.id, url: fileURL)
                                                                                        if selectedThumbnailID == att.id {
                                                                                            // Toggle OFF
                                                                                            selectedThumbnailID = nil
                                                                                        } else {
                                                                                            if privNow {
                                                                                                // ⭐ implies 👁 — starring auto-includes.
                                                                                                setPrivate(id: att.id, url: fileURL, false)
                                                                                            }
                                                                                            // Toggle ON
                                                                                            selectedThumbnailID = att.id
                                                                                        }
                                                                                    }
                                                                                    .accessibilityLabel(selectedThumbnailID == att.id ? "Thumbnail (selected)" : "Set as Thumbnail")
                                                                            }
    
                                                                            if appModeManager.canUseAttachmentPrivacy {
                                                                            let fileURL: URL? = surrogateURL(for: att)
                                                                            let priv: Bool = isPrivate(id: att.id, url: fileURL)
                                                                            Button {
                                                                                let newPriv = !priv
                                                                                if newPriv, selectedThumbnailID == att.id {
                                                                                    // Making thumbnail private clears ⭐.
                                                                                    selectedThumbnailID = nil
                                                                                }
                                                                                setPrivate(id: att.id, url: fileURL, newPriv)
                                                                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                                                            } label: {
                                                                                // Quiet Mode: show badge only when included (not private)
                                                                                ZStack {
                                                                                    Image(systemName: !isPublic || priv ? "eye.slash" : "eye")
                                                                                        .foregroundStyle(EntryStyle.privacy)
                                                                                        .font(.system(size: 16, weight: .semibold))
                                                                                        .padding(8)
                                                                                        .background(.ultraThinMaterial, in: Circle())
                                                                                }
                                                                                .opacity((selectedThumbnailID == att.id) ? 0 : 1)
                                                                            }
                                                                            .buttonStyle(.plain)
                                                                            .accessibilityLabel(priv ? "Mark attachment public" : "Mark attachment private")
                                                                            .disabled(!isPublic)
                                                                            }
    
                                                                            Button {
                                                                                // Preserve existing persistent delete behavior for items sourced from Core Data
                                                                                if existingAttachmentIDs.contains(att.id), let s = session {
                                                                                    let req: NSFetchRequest<Attachment> = Attachment.fetchRequest()
                                                                                    req.predicate = NSPredicate(format: "session == %@ AND id == %@", s.objectID, att.id as CVarArg)
                                                                                    req.fetchLimit = 1
                                                                                    if let match = try? viewContext.fetch(req).first {
                                                                                        if let path = match.value(forKey: "fileURL") as? String, !path.isEmpty {
                                                                                            AttachmentStore.deleteAttachmentFile(atPath: path)
                                                                                        }
                                                                                        viewContext.delete(match)
                                                                                        do { try viewContext.save() } catch { print("Delete save error: \(error)") }
                                                                                    }
                                                                                }
                                                                                removeStagedAttachment(att)
                                                                            } label: {
                                                                                Image(systemName: "trash")
                                                                                    .foregroundStyle(EntryStyle.destructive)
                                                                                    .font(.system(size: 16, weight: .semibold))
                                                                                    .padding(8)
                                                                                    .background(.ultraThinMaterial, in: Circle())
                                                                            }
                                                                            .buttonStyle(.plain)
                                                                            .accessibilityLabel(removalAccessibilityLabel(for: att))
                                                                        }
                                                                        .padding(6)
                                                                    }
                                                                    .contextMenu {
                                                                        if att.kind == .image || att.kind == .audio || att.kind == .video {
                                                                            Button("Set as Thumbnail") {
                                                                                let fileURL: URL? = surrogateURL(for: att)
                                                                                let privNow: Bool = isPrivate(id: att.id, url: fileURL)
                                                                                if selectedThumbnailID == att.id {
                                                                                    // Toggle OFF
                                                                                    selectedThumbnailID = nil
                                                                                } else {
                                                                                    if privNow {
                                                                                        // ⭐ implies 👁 — starring auto-includes.
                                                                                        setPrivate(id: att.id, url: fileURL, false)
                                                                                    }
                                                                                    // Toggle ON
                                                                                    selectedThumbnailID = att.id
                                                                                }
                                                                            }
                                                                        }
                                                                        Button(role: .destructive) {
                                                                            if existingAttachmentIDs.contains(att.id), let s = session {
                                                                                let req: NSFetchRequest<Attachment> = Attachment.fetchRequest()
                                                                                req.predicate = NSPredicate(format: "session == %@ AND id == %@", s.objectID, att.id as CVarArg)
                                                                                req.fetchLimit = 1
                                                                                if let match = try? viewContext.fetch(req).first {
                                                                                    if let path = match.value(forKey: "fileURL") as? String, !path.isEmpty {
                                                                                        AttachmentStore.deleteAttachmentFile(atPath: path)
                                                                                    }
                                                                                    viewContext.delete(match)
                                                                                    do { try viewContext.save() } catch { print("Delete save error: \(error)") }
                                                                                }
                                                                            }
                                                                            removeStagedAttachment(att)
                                                                        } label: { Text(removalMenuTitle(for: att)) }
                                                                    }
                                                                    .contentShape(Rectangle())
                                                                    .onTapGesture {
                                                                        // A manuscript sketch is edited by drawing: here, where
                                                                        // everything is being edited, its thumbnail opens the pad.
                                                                        if sketchAttachmentIDs_AESV.contains(att.id) {
                                                                            openSketchForEditing_AESV(att)
                                                                            return
                                                                        }
                                                                        // Visual gallery: images + videos + PDFs (audio/generic files excluded)
                                                                        ensureSurrogateFilesExistForViewer_edit()
    
                                                                        let imageURLs: [URL] = visuals.compactMap { item in
                                                                            guard item.kind == .image else { return nil }
                                                                            return viewerResolvedURL_edit(for: item)
                                                                        }
    
                                                                        let videoURLs: [URL] = visuals.compactMap { item in
                                                                            guard item.kind == .video else { return nil }
                                                                            return viewerResolvedURL_edit(for: item)
                                                                        }
    
                                                                        let pdfURLs: [URL] = visuals.compactMap { item in
                                                                            guard item.kind == .pdf else { return nil }
                                                                            return viewerResolvedURL_edit(for: item)
                                                                        }
    
                                                                        let orderedVisualIDs: [UUID] = {
                                                                            let imageIDs: [UUID] = visuals.compactMap { item in
                                                                                guard item.kind == .image else { return nil }
                                                                                return item.id
                                                                            }
                                                                            let videoIDs: [UUID] = visuals.compactMap { item in
                                                                                guard item.kind == .video else { return nil }
                                                                                return item.id
                                                                            }
                                                                            let pdfIDs: [UUID] = visuals.compactMap { item in
                                                                                guard item.kind == .pdf else { return nil }
                                                                                return item.id
                                                                            }
                                                                            return imageIDs + videoIDs + pdfIDs
                                                                        }()
    
                                                                        let startIndex: Int = {
                                                                            switch att.kind {
                                                                            case .image:
                                                                                let idx = visuals.filter { $0.kind == .image }.firstIndex(where: { $0.id == att.id }) ?? 0
                                                                                return idx
                                                                            case .video:
                                                                                let idx = visuals.filter { $0.kind == .video }.firstIndex(where: { $0.id == att.id }) ?? 0
                                                                                return imageURLs.count + idx
                                                                            case .pdf:
                                                                                let idx = visuals.filter { $0.kind == .pdf }.firstIndex(where: { $0.id == att.id }) ?? 0
                                                                                return imageURLs.count + videoURLs.count + idx
                                                                            default:
                                                                                return 0
                                                                            }
                                                                        }()
    
                                                                        viewerRequest = AESVAttachmentViewerRequest(
                                                                            mode: .visual,
                                                                            startIndex: startIndex,
                                                                            imageURLs: imageURLs,
                                                                            videoURLs: videoURLs,
                                                                            audioURLs: [],
                                                                            pdfURLs: pdfURLs,
                                                                            viewerAttachmentIDs: orderedVisualIDs
                                                                        )
                                                                    }
                                                                    if att.kind == .pdf {
                                                                        let displayName: String = {
                                                                            if existingAttachmentIDs.contains(att.id), let s = session {
                                                                                let req: NSFetchRequest<Attachment> = Attachment.fetchRequest()
                                                                                req.predicate = NSPredicate(format: "session == %@ AND id == %@", s.objectID, att.id as CVarArg)
                                                                                req.fetchLimit = 1
                                                                                if let match = try? viewContext.fetch(req).first,
                                                                                   let stored = match.value(forKey: "displayName") as? String {
                                                                                    let t = stored.trimmingCharacters(in: .whitespacesAndNewlines)
                                                                                    if !t.isEmpty { return t }
                                                                                }
                                                                            }

                                                                            if let staged = ((UserDefaults.standard.dictionary(forKey: "stagedAttachmentDisplayNames_temp") as? [String: String])?[att.id.uuidString]?.trimmingCharacters(in: .whitespacesAndNewlines)),
                                                                               !staged.isEmpty {
                                                                                return staged
                                                                            }

                                                                            if let existingURL = existingAttachmentURLMap[att.id] {
                                                                                let filename = existingURL.lastPathComponent.trimmingCharacters(in: .whitespacesAndNewlines)
                                                                                if !filename.isEmpty { return filename }
                                                                            }

                                                                            return "PDF Document"
                                                                        }()

                                                                        Text(displayName)
                                                                            .font(.caption2)
                                                                            .foregroundStyle(Theme.Colors.secondaryText)
                                                                            .lineLimit(1)
                                                                            .truncationMode(.tail)
                                                                            .frame(width: 128, alignment: .leading)

                                                                        // A sketch is one page: no page controls, just its name.
                                                                        if !sketchAttachmentIDs_AESV.contains(att.id) {
                                                                        Text(PDFSelectedPagesFormatter.summary(for: selectedPages(forPDFID: att.id)))
                                                                            .font(.caption2)
                                                                            .foregroundStyle(Theme.Colors.secondaryText)
                                                                            .lineLimit(1)
                                                                            .truncationMode(.tail)
                                                                            .frame(width: 128, alignment: .leading)

                                                                        Button("Select pages") {
                                                                            let pageCount: Int = {
                                                                                if let existingURL = existingAttachmentURLMap[att.id],
                                                                                   FileManager.default.fileExists(atPath: existingURL.path) {
                                                                                    return PDFSelectedPagesStore.pageCount(for: existingURL)
                                                                                }

                                                                                if let stagedURL = surrogateURL(for: att),
                                                                                   FileManager.default.fileExists(atPath: stagedURL.path) {
                                                                                    return PDFSelectedPagesStore.pageCount(for: stagedURL)
                                                                                }

                                                                                return PDFSelectedPagesStore.pageCount(for: att.data)
                                                                            }()
                                                                            pdfPageSelectionRequest = PDFPageSelectionRequest(id: att.id, pageCount: pageCount)
                                                                        }
                                                                        .font(.caption2)
                                                                        .buttonStyle(.plain)
                                                                        }
                                                                    }
                                                                }
                                                                .frame(width: 128, alignment: .leading)
                                                            }
                            }
                            .padding(.vertical, 4)
                        }

                        if !audioOnly.isEmpty {
                            // Titles for staged audio (keyed by staged id UUID string)
                            let _ = attachmentTitlesRefreshTick
                            let namesDict = (UserDefaults.standard.dictionary(forKey: "stagedAudioNames_temp") as? [String: String]) ?? [:]
                            let persistedTitles = loadPersistedAudioTitles()

                            VStack(alignment: .leading, spacing: 0) {
                                ForEach(audioOnly) { att in
                                    // Prefer persisted override by attachment UUID; fallback to staged map; then default label
                                    let persisted = (persistedTitles[att.id.uuidString] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                                    let staged = (namesDict[att.id.uuidString] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                                    let displayTitle = !persisted.isEmpty ? persisted : (!staged.isEmpty ? staged : "Audio clip")

                                    let url = surrogateURL(for: att)

                                    if att.id != audioOnly.first?.id { Divider() }
                                    EntryRecordingRow(
                                        title: displayTitle, byteCount: att.data.count,
                                        recordingURL: { viewerResolvedURL_edit(for: att) },
                                        thumbnail: selectedThumbnailID == att.id,
                                        canChoosePrivacy: appModeManager.canUseAttachmentPrivacy,
                                        isPublic: isPublic, privateFile: isPrivate(id: att.id, url: url),
                                        open: {
                                                ensureSurrogateFilesExistForViewer_edit()

                                                let audioItems: [(UUID, URL)] = audioOnly.compactMap { item in
                                                    guard let url = (viewerResolvedURL_edit(for: item) ?? guaranteedSurrogateURL_edit(for: item)) else { return nil }
                                                    return (item.id, url)
                                                }
                                                let audioURLs: [URL] = audioItems.map { $0.1 }
                                                let orderedAudioIDs: [UUID] = audioItems.map { $0.0 }
                                                let startIndex = audioItems.firstIndex(where: { $0.0 == att.id }) ?? 0

                                                viewerRequest = AESVAttachmentViewerRequest(
                                                    mode: .audio,
                                                    startIndex: startIndex,
                                                    imageURLs: [],
                                                    videoURLs: [],
                                                    audioURLs: audioURLs,
                                                    pdfURLs: [],
                                                    viewerAttachmentIDs: orderedAudioIDs
                                                )
                                        },
                                        star: {
                                            selectedThumbnailID = selectedThumbnailID == att.id ? nil : att.id
                                        },
                                        togglePrivacy: {
                                            setPrivate(id: att.id, url: url, !isPrivate(id: att.id, url: url))
                                        },
                                        remove: { removeStagedAttachment(att) },
                                        removalLabel: removalAccessibilityLabel(for: att))
                                }
                            }
                        }
                    }
                    if !openedBySave && !(isThoughtMode && arrivedWithAttachments) {
                        if !stagedAttachments.isEmpty { Divider() }
                        addAttachmentControls
                    }
                }
                .cardSurface(padding: Theme.Spacing.m)
                .accessibilityLabel("Attachments")
                .sheet(item: $pdfPageSelectionRequest) { request in
                    PDFPageSelectionSheet(
                        pageCount: request.pageCount,
                        selectedPages: Binding(
                            get: { selectedPages(forPDFID: request.id) },
                            set: { setSelectedPages($0, forPDFID: request.id) }
                        )
                    )
                }
    }

    private var addAttachmentControls: some View {
        EntryAttachmentTools(
            photo: { showPhotoPicker = true }, file: { showFileImporter = true },
            score: { showScoreAttachLibrary = true }, sketch: { showSketchPad = true })
    }

    // MARK: - Data hydration

    private func hydrate() {
        instruments = fetchInstruments()

        if let s = session {
            // Edit mode
            instrument = s.instrument
            timestamp = s.timestamp ?? Date()
            durationSeconds = Int(s.durationSeconds)
            isPublic = s.isPublic
            wasSharedAtOpen = s.isPublic
            notes = s.notes ?? ""
            if s.entity.attributesByName.keys.contains("areNotesPrivate") {
                areNotesPrivate_edit = (s.value(forKey: "areNotesPrivate") as? Bool) == true
            } else {
                areNotesPrivate_edit = false
            }
            // Preselect focus from notes before stripping token so the dots reflect persisted state
            preselectFocusFromNotesIfNeeded_edit()
            preselectFocusFromSessionEffortIfNeeded_edit(s)
            // Ensure the token is not visible in the Notes UI on edit hydrate
            stripFocusTokensFromNotes_edit()

            let raw = Int16(s.value(forKey: "activityType") as? Int ?? 0)
            activity = SessionActivityType(rawValue: raw) ?? .practice
            activityDetail = (s.value(forKey: "activityDetail") as? String) ?? ""

            // Reconcile auto vs custom on edit hydrate: keep auto-updates alive if detail equals the computed default.
            do {
                let expectedAuto = editorDefaultDescription(timestamp: timestamp, activity: activity, customName: ((s.value(forKey: "userActivityLabel") as? String) ?? selectedCustomName))
                if activityDetail.trimmingCharacters(in: .whitespacesAndNewlines) == expectedAuto.trimmingCharacters(in: .whitespacesAndNewlines) {
                    lastAutoActivityDetail = activityDetail
                    userEditedActivityDetail = false
                } else {
                    userEditedActivityDetail = true
                }
            }

            selectedCustomName = (s.value(forKey: "userActivityLabel") as? String) ?? "" // remains blank unless user selects a custom in the picker

            // Threads v1 (owner-only metadata)
            if s.entity.attributesByName.keys.contains("threadLabel") {
                let raw = (s.value(forKey: "threadLabel") as? String) ?? ""
                threadLabel = sanitizeThreadLabel_v1(raw)
            } else {
                threadLabel = nil
            }
        } else {
            // New mode defaults
            timestamp = Date()
            durationSeconds = 0
            isPublic = UntimedSave.sharingStartsOn(
                openedBySave: openedBySave,
                isThought: isThoughtMode,
                sessionDefaultOn: ConnectedAgeGate.shareDefaultOn(
                    adultConfirmed: ConnectedAgeGate.isConfirmedOnThisDevice(),
                    defaultPostingIsPrivate: fetchDefaultPostingIsPrivate()))

            // Threads v1 (owner-only metadata)
            threadLabel = sanitizeThreadLabel_v1(threadLabelPrefill)

            if instrument == nil {
                if let primaryName = fetchPrimaryInstrumentName(),
                   let match = instruments.first(where: { ($0.name ?? "").caseInsensitiveCompare(primaryName) == .orderedSame }) {
                    instrument = match
                } else if instruments.count == 1 {
                    instrument = instruments.first
                }
            }
        }

        // Prefetch customs and align choice
        loadUserActivities()
        applyPrimaryActivityRefIfNeeded()
        applyUntimedDetailsIfNeeded()

        // Seed default description if blank (new session) or if coming from a state with empty detail
        if activityDetail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let auto = editorDefaultDescription(timestamp: timestamp, activity: activity, customName: selectedCustomName)
            lastAutoActivityDetail = auto
            activityDetail = auto
            userEditedActivityDetail = false
        }
        // If we loaded a non-empty description that differs from the last auto, treat it as user-customized
        else if activityDetail != lastAutoActivityDetail {
            userEditedActivityDetail = true
        }

        // Preload existing attachments for edit mode (only once to avoid duplicates)
        if session != nil, stagedAttachments.isEmpty {
            preloadExistingAttachments()
        }

        seedPrefilledAttachmentsIfNeeded()

        // The baseline Cancel compares against, taken once, after the
        // observers that settle the loaded values have run.
        if draftBaseline == nil {
            DispatchQueue.main.async {
                if draftBaseline == nil { draftBaseline = currentDraftFingerprint }
            }
        }
    }

    private var currentDraftFingerprint: EditorDraftFingerprint {
        EditorDraftFingerprint(
            instrument: instrument?.objectID.uriRepresentation(),
            timestamp: timestamp,
            durationSeconds: durationSeconds,
            activity: activity.rawValue,
            activityDetail: activityDetail,
            customActivityName: selectedCustomName,
            threadLabel: threadLabel,
            isShared: isPublic,
            notes: notes,
            notesArePrivate: areNotesPrivate_edit,
            focus: selectedDotIndex_edit,
            attachmentIDs: stagedAttachments.map(\.id),
            attachmentSizes: stagedAttachments.map(\.data.count),
            removedAttachmentIDs: deletedExistingAttachmentIDs,
            thumbnailID: selectedThumbnailID,
            scoreIDs: attachedScoreIDs_AESV,
            editedSketches: sketchEdits_AESV.replaced.mapValues(\.edited),
            isThought: isThoughtMode
        )
    }

    /// Save thought: the timer's media, seeded ONCE per presentation. A later
    /// appearance or hydration neither duplicates an item nor brings back one
    /// the member removed. Notes are not focused; the keyboard stays down.
    private func seedPrefilledAttachmentsIfNeeded() {
        guard !didSeedPrefill, session == nil, !prefillAttachments.isEmpty else { return }
        didSeedPrefill = true
        let present = Set(stagedAttachments.map(\.id))
        let incoming = prefillAttachments.filter { !present.contains($0.id) }
        // A video needs its tmp surrogate so the poster and player resolve a URL,
        // exactly as `stageData` does for an import.
        for att in incoming where att.kind == .video || att.kind == .pdf {
            if let url = surrogateURL(for: att), !FileManager.default.fileExists(atPath: url.path) {
                try? att.data.write(to: url, options: .atomic)
            }
        }
        // A sketch drawn on the timer arrives as its PDF and is a sketch
        // here too: tapping it reopens the pad, exactly as for one drawn here.
        for att in incoming where att.kind == .pdf && ManuscriptSketchFile.carriesSketch(data: att.data) {
            sketchAttachmentIDs_AESV.insert(att.id)
        }
        StagedTitleMigration.seedStagedTitles(audio: prefillAudioTitles, video: prefillVideoTitles)
        prefilledStagedIDs = Set(incoming.map(\.id))
        stagedAttachments.append(contentsOf: incoming)
        if let t = prefillThumbnailID, incoming.contains(where: { $0.id == t && $0.kind == .image }) {
            selectedThumbnailID = t
        }
        attachmentTitlesRefreshTick &+= 1
    }

    /// "Remove from thought" for media the timer still holds; "Delete attachment"
    /// for everything else.
    func removalAccessibilityLabel(for att: StagedAttachment) -> String {
        prefilledStagedIDs.contains(att.id) ? (isThoughtMode ? "Remove from thought" : "Remove from session") : "Delete attachment"
    }

    func removalMenuTitle(for att: StagedAttachment) -> String {
        prefilledStagedIDs.contains(att.id) ? (isThoughtMode ? "Remove from thought" : "Remove from session") : "Remove"
    }

    /// Save…: the home page's instrument, activity and description, so a
    /// session saved this way starts from what the person had chosen there.
    private func applyUntimedDetailsIfNeeded() {
        guard session == nil, let details = untimedDetails else { return }
        if let id = details.instrumentID, let match = instruments.first(where: { $0.objectID == id }) {
            instrument = match
        }
        activity = SessionActivityType(rawValue: details.activityTypeRaw) ?? activity
        let custom = details.customActivityName.trimmingCharacters(in: .whitespacesAndNewlines)
        selectedCustomName = userActivities.contains(where: { ($0.displayName ?? "") == custom }) ? custom : ""
        let detail = details.activityDetail.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !detail.isEmpty else { return }
        activityDetail = detail
        // A description that is still the automatic one keeps following the
        // activity and time; one the person wrote is theirs.
        if detail == editorDefaultDescription(timestamp: timestamp, activity: activity, customName: selectedCustomName) {
            lastAutoActivityDetail = detail
        }
    }

    private func applyPrimaryActivityRefIfNeeded() {
        // Only seed from Primary when creating a new session and no explicit activity set
        guard session == nil else { return }
        let raw = primaryActivityRef.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.hasPrefix("core:") {
            if let v = Int(raw.split(separator: ":").last ?? "0"),
               let t = SessionActivityType(rawValue: Int16(v)) {
                activity = t
                selectedCustomName = ""
                return
            }
        } else if raw.hasPrefix("custom:") {
            let name = String(raw.dropFirst("custom:".count))
            if userActivities.contains(where: { ($0.displayName ?? "") == name }) {
                activity = .practice
                selectedCustomName = name
                return
            }
        }
        // fallback → practice
        activity = .practice
        selectedCustomName = ""
    }

    
    // MARK: - Threads v1 helpers

    private func sanitizeThreadLabel_v1(_ raw: String?) -> String? {
        guard let raw else { return nil }
        // Trim and collapse internal whitespace.
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return nil }
        while s.contains("  ") { s = s.replacingOccurrences(of: "  ", with: " ") }
        if s.count > 32 {
            s = String(s.prefix(32))
            s = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if s.isEmpty { return nil }
        }
        return s
    }

// MARK: - Actions

    /// Whether the entry can be saved: a thought by its own rule, a session
    /// with a duration and an instrument.
    private var canSaveEntry: Bool {
        UntimedSave.canSave(isThought: isThoughtMode, hasThoughtContent: canSaveThought,
                            durationSeconds: durationSeconds, hasInstrument: instrument != nil)
    }

    private var canSaveThought: Bool {
        !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !stagedAttachments.isEmpty || !scoreAttachmentItems_AESV.isEmpty
    }

    /// UNIT 1b: internal rather than private so the Connected share decision,
    /// which lives in the attachments extension, can call it after the member
    /// chooses. No other access changed.
    func save() {
        if isThoughtMode && !canSaveThought { return }
        // One local save per editor: once the commit has succeeded, a second tap
        // must not create a second entry.
        if didCommitLocally { return }
        // Guideline 1.2: shared text is read by other members. Private text is never checked.
        if SharedTextFilter.refusesSave(sharingAvailable: appModeManager.canShareWithFollowers,
                                       isShared: isPublic,
                                       texts: [activityDetail, areNotesPrivate_edit ? nil : notes]) {
            attachmentSaveErrorMessage = SharedTextFilter.refusalMessage
            return
        }
        let shouldGeneratePracticeInsight = (session == nil && isThoughtMode == false)
        // P6-I-01 — THE ATTEMPT BOUNDARY OPENS HERE, BEFORE THE FIRST MUTATION,
        // so it covers the session insert or edit, every scalar write, the
        // replacement URLs, the pending deletions of existing attachments, the
        // score commit and the staged commit. A group opened later would register
        // all of those OUTSIDE itself and could not undo them.
        let undoTicket: AttemptScopedUndo.Ticket
        do { undoTicket = try AttemptScopedUndo.open(in: viewContext) }
        catch {
            // Nothing has been mutated yet, so there is nothing to undo.
            attachmentSaveErrorMessage = (error as? LocalizedError)?.errorDescription
                ?? "This session could not be saved right now. Nothing has been changed — please try again."
            return
        }
        let s = session ?? Session(context: viewContext)
        if (s.value(forKey: "id") as? UUID) == nil {
            s.setValue(UUID(), forKey: "id")
        }
        let trimmedDetail = activityDetail.trimmingCharacters(in: .whitespacesAndNewlines)
        let effectiveDurationSeconds = isThoughtMode ? 0 : durationSeconds

        if isThoughtMode {
            s.instrument = nil
            s.title = ""
        } else {
            s.instrument = instrument
            // Title = activityDetail (trimmed) or fallback
            s.title = trimmedDetail.isEmpty ? defaultTitle(for: instrument, activity: activity) : trimmedDetail
        }

        s.timestamp = timestamp
        s.durationSeconds = Int64(effectiveDurationSeconds)
        s.isPublic = isPublic
        // Persist focus structurally (do NOT encode into notes)
        if s.entity.attributesByName.keys.contains("effort") {
            if isThoughtMode {
                s.setValue(Int16(5), forKey: "effort")
            } else if let idx = selectedDotIndex_edit {
                s.setValue(Int16(idx), forKey: "effort")
            } else {
                // Treat nil as "unset" (default effort = 5)
                s.setValue(Int16(5), forKey: "effort")
            }
        }

        if !isThoughtMode, selectedDotIndex_edit != nil {
            applyFocusToNotesBeforeSave_edit()
        } else {
            // No focus selected — ensure tokens are not persisted
            stripFocusTokensFromNotes_edit()
        }
        if s.entity.attributesByName.keys.contains("areNotesPrivate") {
            s.setValue(areNotesPrivate_edit, forKey: "areNotesPrivate")
        }
        s.notes = notes

        // Persist activity type + detail
        let trimmedCustom = selectedCustomName.trimmingCharacters(in: .whitespacesAndNewlines)
        if isThoughtMode {
            s.setValue(activity.rawValue, forKey: "activityType")
            s.setValue("", forKey: "activityDetail")
            s.setValue(nil, forKey: "userActivityLabel")
        } else {
            s.setValue(activity.rawValue, forKey: "activityType")
            s.setValue(trimmedDetail, forKey: "activityDetail")

            // If a custom name is selected, stamp userActivityLabel; otherwise clear any previous custom label
            if !trimmedCustom.isEmpty {
                s.setValue(trimmedCustom, forKey: "userActivityLabel")
            } else {
                s.setValue(nil, forKey: "userActivityLabel")
            }
        }

        // Threads v1 (owner-only metadata)
        if s.entity.attributesByName.keys.contains("threadLabel") {
            s.setValue(sanitizeThreadLabel_v1(threadLabel), forKey: "threadLabel")
        }

        // Owner stamp
        #if DEBUG
        let __dbgID = UserDefaults.standard.string(forKey: "Debug.currentUserIDOverride")
        let __effectiveUID = __dbgID ?? PersistenceController.shared.currentUserID
#else
        let __effectiveUID = PersistenceController.shared.currentUserID
#endif
        if let uid = __effectiveUID, !uid.isEmpty {
            s.setValue(uid, forKey: "ownerUserID")
        }
        
        // Apply pending replacements for existing attachments (defer persistence to save-time).
        // This avoids SessionDetailView dismissal caused by intermediate saves on replacement.
        do {
            let req: NSFetchRequest<Attachment> = Attachment.fetchRequest()
            req.predicate = NSPredicate(format: "session == %@", s.objectID)
            let attachments = try viewContext.fetch(req)
            for attachment in attachments {
                if let id = attachment.value(forKey: "id") as? UUID,
                   let newURL = existingAttachmentURLMap[id] {
                    // The map holds EVERY existing attachment's resolved URL (filled
                    // at load), not only replacements. Writing it back unconditionally
                    // rewrote the stored path after each reinstall (the container path
                    // moves), which the sync trial saw as a content change of every
                    // attachment in the session (2026-10-21). Only a different file is
                    // a replacement.
                    let current = resolveStoredFileURL(at: attachment.fileURL ?? "")?.standardizedFileURL
                    if current != newURL.standardizedFileURL {
                        attachment.fileURL = newURL.path
                    }
                }
            }
        } catch {
            print("Failed to apply replacement URLs before save: \(error)")
        }

        
        // Apply pending deletions for existing attachments.
        //
        // P6-I-01 — THE CORE DATA DELETE HAPPENS NOW; THE FILE DELETE DOES NOT.
        //
        // This used to call `AttachmentStore.removeIfExists` here, before the
        // save. If the save then failed, `viewContext.rollback()` restored the
        // Attachment rows — pointing at files that had already been destroyed,
        // so the member was left with rows whose media was permanently gone and
        // no way to notice until they opened one. The paths are collected here
        // and the files are removed only once the save is durable.
        var pendingFileDeletions: [String] = []
        if !deletedExistingAttachmentIDs.isEmpty {
            do {
                let req: NSFetchRequest<Attachment> = Attachment.fetchRequest()
                req.predicate = NSPredicate(format: "session == %@ AND id IN %@", s, Array(deletedExistingAttachmentIDs) as NSArray)
                let matches = try viewContext.fetch(req)
                for a in matches {
                    if let path = a.value(forKey: "fileURL") as? String, !path.isEmpty {
                        pendingFileDeletions.append(path)
                    }
                    viewContext.delete(a)
                }
            } catch {
                print("Failed to delete existing attachments before save: \(error)")
            }
        }

// Commit staged attachments (skip existing to avoid duplicates; update thumbnail flags)

        // Snapshot AESV tmp surrogate/alias targets before commit clears stagedAttachments.
        // Cleanup runs only after a successful save (hardening; no user-visible behavior changes).
        let __tmpCleanupSnapshot: [(UUID, AttachmentKind)] = stagedAttachments.map { ($0.id, $0.kind) }

        commitScoreAttachments_AESV(to: s, ctx: viewContext)

        // P6-I-01 — the commit → save → finalise ORDER lives in
        // `AttachmentCommitTransaction`, shared with PostRecordDetailsView and
        // driven directly by the tests.
        // P6-I-03 / C1. The sharing choice is prepared INSIDE the save step — after
        // the commit has mapped staged ids to saved ones, before `save()` — and
        // written into the session's handoff marker, so the marker commits in the
        // same transaction as `isPublic` or not at all. A failed save's undo group
        // takes it back with everything else.
        var attemptForChoice: AttachmentCommitAttempt = .empty
        var preparedChoice: SessionSyncQueue.PostPublishPayload? = nil
        let outcome = AttachmentCommitTransaction.run(.init(
            commit: {
                let attempt = try commitStagedAttachments(to: s, ctx: viewContext)
                attemptForChoice = attempt
                return attempt
            },
            save: {
                preparedChoice = nil
                if appModeManager.canShareWithFollowers, let sid = s.id {
                    // C-82 — the map THIS editor's commit returned, not rebuilt.
                    let stagedToFinal = attemptForChoice.stagedToFinalID
                    let focusValue: Int? = isThoughtMode ? nil : selectedDotIndex_edit

                    let activityTypeString = trimmedCustom.isEmpty ? activity.label : trimmedCustom
                    let instLabel =
                        (s.userInstrumentLabel?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 }
                        ?? s.instrument?.name

                    let payload = SessionSyncQueue.PostPublishPayload(
                        id: sid,
                        sessionID: sid,
                        sessionTimestamp: timestamp,
                        title: isThoughtMode ? nil : s.title,
                        durationSeconds: effectiveDurationSeconds,
                        activityType: isThoughtMode ? nil : activityTypeString,
                        activityDetail: isThoughtMode ? nil : trimmedDetail,
                        instrumentLabel: isThoughtMode ? nil : instLabel,
                        mood: nil,
                        effort: focusValue,
                        isPublic: isPublic,
                        notes: notes,
                        areNotesPrivate: areNotesPrivate_edit,
                        // UNIT 1b — durable consent travels with the publish, so a
                        // retry omits exactly what the member authorised and never
                        // re-prompts. The private-eye state is untouched.
                        // C-82 — translated to the SAVED ids the flush matches.
                        authorisedOmissions: ConnectedSharePreflight.persistedOmissions(authorisedOmissions, stagedToFinal: stagedToFinal)
                    )
                    let choice = PublishService.shared.prepareSharingChoice(
                        payload: payload, session: s, shouldPublish: isPublic)
                    // Throws on failure, which fails THIS save: never a choice
                    // saved without its marker.
                    try SharingHandoff.stage(choice, on: s)
                    preparedChoice = choice
                }
                try viewContext.save()
            },
            finalise: { attempt in
                AttemptScopedUndo.release(undoTicket)
                finaliseStagedAttachmentCommit(attempt)
                // The removals are durable now, so their files may go. Not before:
                // a failed save restores the rows, and they must not point at
                // media that has already been destroyed.
                for path in pendingFileDeletions { AttachmentStore.removeIfExists(path: path) }
                // Likewise a sketch edited here: its previous file goes only now
                // that the saved record names the new one.
                settleReplacedSketches_AESV(saved: true)
                // And the sketches the pad handed over are part of the saved
                // entry now: their recovery copies have done their job.
                sketchRecovery_AESV.entrySaved()
                didCommitLocally = true
                // Save thought: the timer consumes exactly these — here, after the
                // durable local save and before the sharing choice is queued or
                // its alert can delay the finish.
                if let onLocalCommit {
                    onLocalCommit(attempt.committedStagedIDs.filter { prefilledStagedIDs.contains($0) })
                }
            },
            discardAttempt: {
                // Attempt-local, by undo group rather than by heuristic. No
                // `viewContext.rollback()` (which would discard unrelated pending
                // changes) and no `isTemporaryID` guessing (which is not
                // provenance). An EDITED session keeps its identity and its
                // pre-attempt values; a deleted existing attachment comes back.
                AttemptScopedUndo.undoAndRelease(undoTicket)
                pendingScoreFinalisations_AESV.removeAll()
            }
        ))

        switch outcome {
        case .commitFailed(let error):
            attachmentSaveErrorMessage = (error as? AttachmentCommitFailure)?.errorDescription
                ?? "Your recording could not be saved to this session. Nothing has been removed — please try saving again."
            print("Save aborted before commit (Add/Edit): \(error)")
            return
        case .saveFailed(let error):
            attachmentSaveErrorMessage = "This session could not be saved. Your recordings are still here — please try again."
            print("Save error (Add/Edit): \(error)")
            return
        case .committed:
            break
        }

        do {
            // Phase C has already run inside the transaction, BEFORE the tmp
            // hygiene sweep below — deliberately, because finalisation reads each
            // staged item's tmp surrogate to resolve its privacy and that sweep
            // deletes exactly those files.

            // AESV tmp hygiene: best-effort delete surrogate/alias files created in tmp during this edit session.
            for (id, kind) in __tmpCleanupSnapshot {
                cleanupTempArtifacts_AESV_bestEffort(for: id, kind: kind)
            }


            deletedExistingAttachmentIDs.removeAll()

            // ===== v7.12A • Publish hook after successful save =====
            guard let sid = s.id else {
                print("Publish skipped: missing Session.id")
                return
            }

            // P6-I-02 Unit 2d-1. What happened to the sharing choice, if one was made.
            var sharingSaveResult: SharingChoiceSaveResult = .saved
            if let preparedChoice {
                // P4-U2b. SHARED-ONLY UPLOADS. `shouldPublish` controls EXISTENCE
                // on the server and `isPublic` controls follower visibility, and
                // they are now the same answer -- because invariant 2 says if
                // nobody else can see it, it does not belong on Supabase.
                //
                // This was `shouldPublish: true` from ec75a3c (2026-01-30) until
                // now, so EVERY saved session reached the server and the Share
                // toggle only set a column. A Thought went up too.
                //
                // CORRECTED 2026-09-05 (P4-U8). That sentence used to read
                // "`isPublic` is unconditionally false in thought mode", which
                // describes the INITIALISER, not the state. `:1829` sets it
                // false FOR A THOUGHT, and the Share toggle is still offered --
                // Thoughts are DEFAULT-private, deliberately, not structurally
                // private. Read literally, the old wording invites someone to
                // "simplify" by removing the toggle, which would delete an
                // intended capability: a Thought is a diary entry by default,
                // and the owner may deliberately publish one (an update, a gig,
                // an instrument for sale). See "Thoughts" under Settled
                // decisions in CLAUDE.md.
                //
                // `false` is not "do nothing": it enqueues an `op: .unshare`
                // that demotes then deletes, and converges across offline and
                // restarts. See C-60 and C-61.
                //
                // P6-I-03 / C1. The choice queued here is the one PREPARED BEFORE
                // THE SAVE and written into the session's handoff marker in that
                // same save. Once the queue has durably taken it, the marker is
                // cleared — only if it still holds this token.
                sharingSaveResult = PublishService.shared.publishPrepared(
                    preparedChoice,
                    objectID: s.objectID,
                    shouldPublish: isPublic
                )
                // A fresh choice from this install replaces whatever marker blocked
                // this post.
                SessionSyncQueue.shared.unblockHandoffPost(sid)
                if sharingSaveResult != .notSaved, let token = preparedChoice.choiceToken {
                    SharingHandoff.clearIfMatches(objectID: s.objectID, token: token,
                                                  container: PersistenceController.shared.container)
                }
            }

            viewContext.processPendingChanges()
            if shouldGeneratePracticeInsight {
                PracticeInsightSessionStore.shared.generateInsight(forNewlySavedSession: s, in: viewContext)
            }
            // P6-I-02 Unit 2d-1. The editor finishes EXACTLY ONCE: now, or — if the
            // sharing choice could not be saved — when the member answers the alert.
            // Everything above has already happened and is not repeated.
            let savedObjectID = s.objectID
            let finishEditor: () -> Void = {
                onSavedEntry?(savedObjectID)
                if let onSuccessfulSave {
                    onSuccessfulSave()
                } else {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { dismiss() }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { dismiss() }
                }
            }
            sharingSaveGate.handle(sharingSaveResult, stoppingSharing: !isPublic, finalise: finishEditor)
        }
        // P6-I-01 — THE SAVE-FAILURE BRANCH HAS MOVED into the transaction's
        // `.saveFailed` case above. The `objectID.isTemporaryID` sweep went with
        // it: it was never provenance, so it could both miss this attempt's
        // files and delete somebody else's.
    }

    // MARK: - Pinned activity list + helpers

    func normalizedPrimary() -> String? {
        let raw = primaryActivityRef.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.hasPrefix("core:") {
            if let v = Int(raw.split(separator: ":").last ?? "0"),
               SessionActivityType(rawValue: Int16(v)) != nil {
                return "core:\(v)"
            }
            return "core:0"
        } else if raw.hasPrefix("custom:") {
            let name = String(raw.dropFirst("custom:".count))
            if userActivities.contains(where: { ($0.displayName ?? "") == name }) {
                return "custom:\(name)"
            }
            return "core:0"
        } else {
            return "core:0"
        }
    }

    private func loadUserActivities() {
        do {
            userActivities = try PersistenceController.shared.fetchUserActivities(in: viewContext)
        } catch {
            userActivities = []
        }
    }

    // MARK: - Default description logic

    private func editorDefaultDescription(timestamp: Date, activity: SessionActivityType, customName: String) -> String {
        EntryDetailsDraft.defaultDescription(timestamp: timestamp, activity: activity, customName: customName)
    }

    /// Update activityDetail only if it's empty OR still equal to the last auto-generated default
    func maybeUpdateActivityDetailFromDefaults() {
        let newDefault = editorDefaultDescription(timestamp: timestamp, activity: activity, customName: selectedCustomName)
        if activityDetail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || activityDetail == lastAutoActivityDetail {
            lastAutoActivityDetail = newDefault
            activityDetail = newDefault
            userEditedActivityDetail = false
        }
    }


    // MARK: - Fetches & misc helpers

    private func fetchInstruments() -> [Instrument] {
        let req: NSFetchRequest<Instrument> = Instrument.fetchRequest()
        req.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        return (try? viewContext.fetch(req)) ?? []
    }

    private func fetchPrimaryInstrumentName() -> String? {
        let req = NSFetchRequest<NSManagedObject>(entityName: "Profile")
        req.fetchLimit = 1
        do {
            if let profile = try viewContext.fetch(req).first {
                let name = profile.value(forKey: "primaryInstrument") as? String
                let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines)
                return (trimmed?.isEmpty == false) ? trimmed : nil
            }
        } catch {
            print("Profile fetch failed: \(error)")
        }
        return nil
    }

    private func fetchDefaultPostingIsPrivate() -> Bool {
        let req = NSFetchRequest<NSManagedObject>(entityName: "Profile")
        req.fetchLimit = 1
        do {
            if let profile = try viewContext.fetch(req).first {
                return (profile.value(forKey: "defaultPrivacy") as? Bool) ?? false
            }
        } catch {
            print("Profile fetch failed: \(error)")
        }
        return false
    }

    private func defaultTitle(for inst: Instrument? = nil, activity: SessionActivityType) -> String {
        if let name = (inst ?? instrument)?.name, !name.isEmpty { return "\(name) : \(activity.label)" }
        return activity.label
    }

    private func formattedDate(_ date: Date) -> String {
        let f = DateFormatter(); f.doesRelativeDateFormatting = true
        f.dateStyle = .medium; f.timeStyle = .short
        return f.string(from: date)
    }


//  [ROLLBACK ANCHOR] v7.8 DesignLite — post
}
