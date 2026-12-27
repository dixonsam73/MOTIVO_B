// CHANGE-ID: 20260716_M8C_ConnectedSessionAttachmentSharing_AVV
// SCOPE: Make AttachmentViewerView a producer of existing Connected attachment sharing for saved-session PDFs, photos, audio and video while preserving its native iOS Share payload and all viewer behaviour.
// SEARCH-TOKEN: 20260716_M8C_ConnectedSessionAttachmentSharing_AVV
//
// CHANGE-ID: 20260610_1430_PDFPhase2A
// SCOPE: PDF Scores Phase 2A — metadata-only PDF page selection; staged-to-persisted UUID migration; selected-page viewer routing and display labels.
// SEARCH-TOKEN: 20260610_1430-PDF-PAGE-SELECTION
// CHANGE-ID: 20260609_203500_AVV_NoPDFTrim
// SCOPE: AttachmentViewerView — hide MediaTrimView scissors control for PDF attachments; preserve PDF centre rename and all audio/video trim behaviour.
// SEARCH-TOKEN: 20260609_203500_AVV_NoPDFTrim
// CHANGE-ID: 20260609_201500_AVV_PDFRenameCenter
// SCOPE: AttachmentViewerView — enable PDF score renaming with centred top pencil while preserving existing chrome.
// SEARCH-TOKEN: 20260609_201500_AVV_PDFRenameCenter

// CHANGE-ID: 20260523_130000_AVV_StateHardening_B1
// SCOPE: AttachmentViewerView state hardening — remove favourite seeding mutation from body evaluation and run it from lifecycle/index-change paths only. No UI, playback, trim, storage, ordering, navigation, backend, or schema changes.
// SEARCH-TOKEN: 20260523_130000_AVV_StateHardening_B1

// CHANGE-ID: 20260423_162500_AVV_MediaControlsRefinedx
// SCOPE: AttachmentViewerView media player polish — unify AirPlay chrome with other floating controls, keep portrait trayless controls, move landscape video controls onto the viewer background surface, and remove duplicate paused-state play button from the video transport row. No playback/scrub/routing logic changes.
// SEARCH-TOKEN: 20260423_162500_AVV_MediaControlsRefined

// CHANGE-ID: 20260222_195930_LH_FileHygiene_AVV_TempTrimCleanup
// SCOPE: Local filesystem hygiene hardening (Fix 3): if MediaTrimView export adoption/replacement fails in AttachmentViewerView, best-effort delete the temp export in tmp. No UI or behavior changes.
// SEARCH-TOKEN: 20260222_195930_LH_FileHygiene_AVV_TempTrimCleanup

// CHANGE-ID: 20260220_213530_AAVAudioTransportParity_ControlsPosition
// SCOPE: AAV AudioPage — add transport controls parity with VideoPage (scrubber, ±10s, mute, AirPlay) and remove hidden waveform scrub gesture; preserve natural-end reset and position-preserving pause; no waveform redesign or routing/backend changes.
// SEARCH-TOKEN: 20260220_213530_AAVAudioTransportParity_ControlsPosition

// CHANGE-ID: 20260220_181209_AAVAudioWaveformEndReset_cc3cbb
// SCOPE: AAV AudioPage — on natural playback end, stop waveform timer, reset playhead/progress to 0, and reset waveform to hard-left; manual pause preserves position (bugfix only; no waveform redesign)
// SEARCH-TOKEN: 20260220_181209_AAVAudioWaveformEndReset_cc3cbb

// CHANGE-ID: 20260220_072500_AAVVideoEndReset_530c66
// SCOPE: AAV VideoPage — on natural playback end, seek to 0 and reset paused/ready state (no UI redesign; manual pause preserves position)
// SEARCH-TOKEN: 20260206_100245_AVVKeysImmutable_079028

// CHANGE-ID: 20260206_095420_AVVInitKeys_1cd203
// SCOPE: Fix AttachmentViewerView initializers to fully initialize new stable-key title properties (audio/video keys + title maps). No UI/layout changes.
// SEARCH-TOKEN: 20260206_095420_AVVInitKeys_1cd203

// CHANGE-ID: 20260206_092154_AttachDisplayNames_94a0e8
// SCOPE: Remote attachment display-name parity: viewer resolves audio/video titles by stable attachment key (not signed URL).
// SEARCH-TOKEN: 20260206_092154_AttachDisplayNames_94a0e8

// CHANGE-ID: 20260114_172800_9F_URLRefresh
// SCOPE: Step 9F Option A — viewer detects signed URL failures and offers calm tap-to-retry which requests a fresh signed URL via injected closure (no backend/schema/social changes).

// CHANGE-ID: 20260114_120500_9E_FIX2
// SCOPE: Fix infinite recursion crash in AttachmentViewerView audio stopPlayback (triggered by rename / stopAllPlayersToggle)

// CHANGE-ID: 20260105_181300-avv-include-thumb-invariant-fix3
// SCOPE: Enforce attachment inclusion↔thumbnail invariants in AttachmentViewerView (⭐ implies 👁; private clears ⭐; per-item optimistic state; eye-slash only in control panel). No UI/layout, backend, schema, or publish/sync changes.

// CHANGE-ID: 20260114_103700_9E
// SCOPE: 9E allow audio/video/image playback from signed HTTPS URLs

// CHANGE-ID: 20260310_000001_AVV_RemoteAudioWaveformParity
// SCOPE: Restore audio playback animation in AttachmentViewerView for remote/signed-URL audio (BSDV path) by driving waveform active state and timer for both local and remote playback; preserve all existing UI, routing, and owner/local behavior.
// SEARCH-TOKEN: 20260310_000001_AVV_RemoteAudioWaveformParity

// CHANGE-ID: 20260310_140700_AVV_RenameSheet_ThemeParity
// SCOPE: Visual-only polish — restyle AttachmentViewerView rename sheet to match InstrumentListView theme parity (remove default iOS blue; no logic changes).
// SEARCH-TOKEN: 20260310_140700_AVV_RenameSheet_ThemeParity

import SwiftUI
import AVKit
import os
import AVFoundation
import PDFKit
import UniformTypeIdentifiers
#if canImport(UIKit)
import UIKit
#endif

// CHANGE-ID: 20260424_161900_AVV_ImmersiveChromeRevealFix
// SCOPE: AttachmentViewerView immersive video playback follow-up only — fade top viewer chrome with immersive playback chrome and make full immersive video surface tap-to-reveal controls. Non-immersive video, audio, playback logic, and attachment actions unchanged.
// SEARCH-TOKEN: 20260424_161900_AVV_ImmersiveChromeRevealFix

// CHANGE-ID: 20260423_175900_AVV_VideoPlacementDensityFix
// SCOPE: AttachmentViewerView VideoPage layout correction only — use viewer orientation to drive dense mode, keep paused and playing video in one shared placement container, prevent portrait top-pinning for landscape-shot video, and tighten landscape video chrome so the video surface dominates. Audio and playback logic unchanged.
// SEARCH-TOKEN: 20260423_175900_AVV_VideoPlacementDensityFix

// CHANGE-ID: 20260201_170000_AttachmentPlaybackRouteFix
// SCOPE: Fix AttachmentViewer audio playback to respect current output route (e.g., AirPods) by using .playback without speaker override.
// NOTE: No other UI/logic changes.

/// A replace changes the file the viewer plays, never which attachment it
/// is. Presenters resolve an item from the URL they opened it with.
struct PresenterURLs {
    private var opened: [URL: URL] = [:]

    func url(for current: URL) -> URL { opened[current] ?? current }

    mutating func replace(_ current: URL, with new: URL) {
        let original = url(for: current)
        opened[current] = nil
        if new != original { opened[new] = original }
    }
}

struct AttachmentViewerView: View {
    let imageURLs: [URL]
    let pdfURLs: [URL]
    let audioKeys: [String]
    let audioTitlesByKey: [String: String]
    let videoKeys: [String]
    let videoTitlesByKey: [String: String]
    let audioTitles: [String]?
    let pdfSelectedPagesForURL: ((URL) -> [Int]?)?
    let isReadOnly: Bool
    let canShare: Bool
    let connectedShareEnabled: Bool
    let showsDismissButton: Bool
    // The presenter supplies the context, independently of editing and sharing.
    private let listeningMode: AudioListeningMode?
    @Environment(\.entryAudio) private var entryAudio

    // Only the audio-only galleries opened by a detail card supply a handoff.
    private func detailAudioKey(at index: Int) -> String? {
        guard entryAudio != nil, audioURLs.indices.contains(index) else { return nil }
        return audioKeys.indices.contains(index) ? audioKeys[index] : audioURLs[index].absoluteString
    }
    @Environment(\.colorScheme) private var colorScheme

    private let topButtonSize: CGFloat = 40
    private let fillOpacityLight: CGFloat = 0.96
    private let fillOpacityDark: CGFloat = 0.88
    private let headerSpacing: CGFloat = Theme.Spacing.l

    @State var videoURLs: [URL]
    @State var audioURLs: [URL]
    @State var startIndex: Int
    var themeBackground: Color = Color.clear // inherits app background

    @Environment(\.dismiss) private var dismiss
    @State private var currentIndex: Int = 0
    @State private var isPagerInteractable = false
    @State private var pendingDragTranslation: CGFloat = 0
    @State private var hasCommittedOnce: Bool = false
    @State private var localPrivateByKey: [String: Bool] = [:]
    @State private var localFavouriteKey: String? = nil
    @State private var suppressedFavouriteKeys: Set<String> = []
    @State private var cachedURL: URL? = nil
    @State private var isAnyPlayerActive = false
    /// P5-M. Playback speed for THIS viewer session only. Deliberately not
    /// persisted: it dies with the viewer and starts again at 1×, while
    /// surviving paging between attachments inside the session.
    @State private var playbackRate: PlaybackRate = .default
    @State private var stopAllPlayersToggle = false
    // The presentation must have the clip and the copy-only rule on its
    // very first frame, including after paging to another attachment.
    private struct TrimRequest: Identifiable {
        let id = UUID()
        let url: URL
        let kind: AttachmentKind
        let forShare: Bool
    }
    @State private var trimRequest: TrimRequest?
    @State private var returningFromTrim = false
    @State private var mediaMutationTick: Int = 0
    @State private var immersivePlaybackChromeVisible: Bool = true
    @State private var isImmersiveVideoPlaybackActive: Bool = false
    @State private var videoPlacements: [URL: VideoListeningLayout.Placement] = [:]

    // Storage Safety: Track any temp surrogate files created by the viewer (e.g., posters, exported shares)
    @State private var tempFilesToCleanup: Set<URL> = []
    @State private var sharePayload: SharePayload? = nil
    @State private var pendingIOSSharePayload: IOSSharePayload? = nil
    @State private var activeShareTemporaryURL: URL? = nil
    @State private var isPreparingShare: Bool = false
    @State private var isRenaming: Bool = false
    @State private var renameTargetURL: URL? = nil
    @State private var renameTargetKind: AttachmentKind? = nil
    @State private var renameText: String = ""

    // Viewer-first title overrides so the UI updates immediately after rename.
    @State private var localTitleOverrides: [URL: String] = [:]

    // Replace gives the item a new file. The presenter still knows it by
    // the URL it opened, so every callback about the item uses that one.
    @State private var presenterURLs = PresenterURLs()
    private func host(_ url: URL) -> URL { presenterURLs.url(for: url) }

    /// The presenter takes a staged export into its own storage and may
    /// remove it. The viewer plays its own link to the same bytes.
    private func playableCopy(of export: URL) -> URL {
        guard let copy = Self.linkedCopy(of: export) else { return export }
        registerTemp(copy)
        return copy
    }

    static func linkedCopy(of file: URL) -> URL? {
        let fm = FileManager.default
        let copy = fm.temporaryDirectory
            .appendingPathComponent("viewer-" + UUID().uuidString)
            .appendingPathExtension(file.pathExtension)
        if (try? fm.linkItem(at: file, to: copy)) == nil, (try? fm.copyItem(at: file, to: copy)) == nil {
            return nil
        }
        return copy
    }

    // New enum for replace strategy
    enum ReplaceStrategy { case immediate, deferred }
    var replaceStrategy: ReplaceStrategy = .immediate

    private func registerTemp(_ url: URL?) {
        guard let url else { return }
        if url.isFileURL { tempFilesToCleanup.insert(url) }
    }

    private func cleanupTempFiles() {
        let fm = FileManager.default
        for url in tempFilesToCleanup {
            if fm.fileExists(atPath: url.path) {
                do { try fm.removeItem(at: url) } catch { /* idempotent: ignore */ }
                #if DEBUG
                print("[AttachmentViewer] Removed temp surrogate: \(url.lastPathComponent)")
                #endif
            }
        }
        tempFilesToCleanup.removeAll()
    }

    var onDelete: ((URL) -> Void)? = nil
    /// Optional title resolver used for viewer display + rename prefill.
    /// Must honor existing app title stores (caller responsibility).
    var titleForURL: ((URL, AttachmentKind) -> String?)? = nil
    /// Display and restore only. Never used to construct a share payload.
    var automaticTitleForURL: ((URL) -> String?)? = nil
    /// Preferred rename callback (viewer-first). Empty string means "clear title" for video.
    var onRename: ((URL, String, AttachmentKind) -> Void)? = nil
    /// Legacy callback kept for compatibility during rollout.
    var onRenameLegacy: ((URL, String) -> Void)? = nil
    var onFavourite: ((URL) -> Void)? = nil
    var isFavourite: ((URL) -> Bool)? = nil
    var onTogglePrivacy: ((URL) -> Void)? = nil
    var isPrivate: ((URL) -> Bool)? = nil
    var onReplaceAttachment: ((URL, URL, AttachmentKind) -> Void)? = nil
    var onSaveAsNewAttachment: ((URL, AttachmentKind) -> Void)? = nil
    var onSaveAsNewAttachmentFromSource: ((URL, URL, AttachmentKind) -> Void)? = nil
    /// Entry editing and Review consume the export and return their own playable file.
    private var stageTrimmedCopy: ((URL, URL, AttachmentKind) -> URL?)? = nil

    /// Step 9F (Option A): Ask the presenter/store for a fresh signed URL when remote load/playback fails.
    /// Contract: viewer supplies the AttachmentKind and the *original* URL it was given; the presenter may map that URL
    /// back to its attachment reference (bucket/path) and return a new signed URL.
    var onRequestFreshURL: ((AttachmentKind, URL) async -> Result<URL, Error>)? = nil

    // Step 9F local resilience state (viewer-owned; no backend state)
    @State private var failedKeys: Set<String> = []
    @State private var isRefreshingKeys: Set<String> = []
    @State private var errorMessageByKey: [String: String] = [:]
    @State private var refreshedURLByKey: [String: URL] = [:]

    private func effectiveURL(for original: URL) -> URL {
        refreshedURLByKey[urlKey(original)] ?? original
    }

    private func markFailed(_ original: URL, message: String? = nil) {
        let k = urlKey(original)
        failedKeys.insert(k)
        if let m = message, !m.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errorMessageByKey[k] = m
        }
    }

    private func clearFailure(_ original: URL) {
        let k = urlKey(original)
        failedKeys.remove(k)
        errorMessageByKey.removeValue(forKey: k)
    }

    private func isFailed(_ original: URL) -> Bool {
        failedKeys.contains(urlKey(original))
    }

    private func isRefreshing(_ original: URL) -> Bool {
        isRefreshingKeys.contains(urlKey(original))
    }

    private func errorMessage(_ original: URL) -> String? {
        errorMessageByKey[urlKey(original)]
    }

    private func requestFreshURL(for original: URL, kind: AttachmentKind) {
        guard let onRequestFreshURL else { return }
        let k = urlKey(original)
        guard !isRefreshingKeys.contains(k) else { return }

        isRefreshingKeys.insert(k)

        Task { @MainActor in
            let result = await onRequestFreshURL(kind, original)
            switch result {
            case .success(let newURL):
                refreshedURLByKey[k] = newURL
                clearFailure(original)
                mediaMutationTick &+= 1 // force page re-render
            case .failure(let err):
                markFailed(original, message: String(describing: err))
            }
            isRefreshingKeys.remove(k)
        }
    }


    
    init(
        imageURLs: [URL],
        videoURLs: [URL],
        audioURLs: [URL],
        pdfURLs: [URL] = [],
        startIndex: Int,
        audioKeys: [String] = [],
        audioTitlesByKey: [String: String] = [:],
        videoKeys: [String] = [],
        videoTitlesByKey: [String: String] = [:],
        audioTitles: [String]? = nil,
        pdfSelectedPagesForURL: ((URL) -> [Int]?)? = nil,
        isReadOnly: Bool,
        canShare: Bool,
        connectedShareEnabled: Bool = false,
        showsDismissButton: Bool = true,
        themeBackground: Color = Color.clear,
        onDelete: ((URL) -> Void)? = nil,
        titleForURL: ((URL, AttachmentKind) -> String?)? = nil,
        onRename: ((URL, String, AttachmentKind) -> Void)? = nil,
        onRenameLegacy: ((URL, String) -> Void)? = nil,
        onFavourite: ((URL) -> Void)? = nil,
        isFavourite: ((URL) -> Bool)? = nil,
        onTogglePrivacy: ((URL) -> Void)? = nil,
        isPrivate: ((URL) -> Bool)? = nil,
        onReplaceAttachment: ((URL, URL, AttachmentKind) -> Void)? = nil,
        onSaveAsNewAttachment: ((URL, AttachmentKind) -> Void)? = nil,
        onSaveAsNewAttachmentFromSource: ((URL, URL, AttachmentKind) -> Void)? = nil,
        onRequestFreshURL: ((AttachmentKind, URL) async -> Result<URL, Error>)? = nil,
        listeningMode: AudioListeningMode? = nil
    ) {
        self.listeningMode = listeningMode
        self.imageURLs = imageURLs
        self.pdfURLs = pdfURLs
        self.audioKeys = audioKeys
        self.audioTitlesByKey = audioTitlesByKey
        self.videoKeys = videoKeys
        self.videoTitlesByKey = videoTitlesByKey
        self.audioTitles = audioTitles
        self.pdfSelectedPagesForURL = pdfSelectedPagesForURL
        self.isReadOnly = isReadOnly
        self.canShare = canShare
        self.connectedShareEnabled = connectedShareEnabled
        self.showsDismissButton = showsDismissButton
        self.themeBackground = themeBackground

        self.onDelete = onDelete
        self.titleForURL = titleForURL
        self.onRename = onRename
        self.onRenameLegacy = onRenameLegacy
        self.onFavourite = onFavourite
        self.isFavourite = isFavourite
        self.onTogglePrivacy = onTogglePrivacy
        self.isPrivate = isPrivate
        self.onReplaceAttachment = onReplaceAttachment
        self.onSaveAsNewAttachment = onSaveAsNewAttachment
        self.onSaveAsNewAttachmentFromSource = onSaveAsNewAttachmentFromSource
        self.onRequestFreshURL = onRequestFreshURL

        self._videoURLs = State(initialValue: videoURLs)
        self._audioURLs = State(initialValue: audioURLs)
        self._startIndex = State(initialValue: startIndex)
    }

/// The file of the attachment on screen, whatever its kind. This read
    /// the photos only, so Trim was never offered for a recording or video
    /// that was too long or large to send (C-325).
    private func currentURL() -> URL? {
        media.indices.contains(currentIndex) ? media[currentIndex].url : nil
    }


    private func urlKey(_ url: URL) -> String {
        // URL is our stable handle inside the viewer (hosts can map URL→ID however they like).
        url.absoluteString
    }

    private func seedPrivacy(for url: URL) {
        localPrivateByKey[urlKey(url)] = isPrivate?(host(url)) ?? true
    }

    private func optimisticIsPrivate(_ url: URL) -> Bool {
        localPrivateByKey[urlKey(url)] ?? (isPrivate?(host(url)) ?? true)
    }

    private func setOptimisticPrivacy(_ isPrivate: Bool, for url: URL) {
        localPrivateByKey[urlKey(url)] = isPrivate
    }

    private func seedFavouriteIfNeeded() {
        guard localFavouriteKey == nil else { return }
        // Seed from host once so the star reflects whatever the presenter considers "thumbnail".
        // Respect any local suppression (the star was turned off in the viewer).
        for item in media {
            let k = urlKey(item.url)
            if suppressedFavouriteKeys.contains(k) { continue }
            if (isFavourite?(host(item.url)) ?? false) {
                localFavouriteKey = k
                break
            }
        }
    }

    private func optimisticIsFavourite(_ url: URL) -> Bool {
        let k = urlKey(url)
        if suppressedFavouriteKeys.contains(k) { return false }
        if let key = localFavouriteKey {
            return key == k
        }
        return isFavourite?(host(url)) ?? false
    }


    private var currentAttachmentKind: AttachmentKind {
        guard media.indices.contains(currentIndex) else { return .file }
        return media[currentIndex].kind
    }


    // MARK: - Capability gating
    private var canDelete: Bool {
        !isReadOnly && onDelete != nil
    }
    private var canPrivacy: Bool {
        guard !isReadOnly else { return false }
        return (isPrivate != nil) && (onTogglePrivacy != nil)
    }
    private var canFavourite: Bool {
        guard !isReadOnly else { return false }
        return (isFavourite != nil) && (onFavourite != nil)
    }
    /// Whether this PDF is a manuscript sketch. A file's answer never changes
    /// (an edited sketch is a new file), so it is worked out once per path.
    private func isSketch(_ url: URL) -> Bool {
        guard url.isFileURL else { return false }
        if let known = Self.sketchByPath[url.path] { return known }
        let answer = ManuscriptSketchFile.carriesSketch(url)
        Self.sketchByPath[url.path] = answer
        return answer
    }
    private static var sketchByPath: [String: Bool] = [:]

    private func canRename(for kind: AttachmentKind, url: URL) -> Bool {
        guard !isReadOnly else { return false }
        guard kind == .audio || kind == .video || kind == .pdf else { return false }
        // Require both a title source and a rename handler (either modern or legacy)
        let hasTitleSource = (titleForURL != nil)
        let hasRenameHandler = (onRename != nil) || (onRenameLegacy != nil)
        return hasTitleSource && hasRenameHandler
    }
    private func canTrim(for kind: AttachmentKind) -> Bool {
        guard !isReadOnly else { return false }
        guard kind == .audio || kind == .video else { return false }
        return onReplaceAttachment != nil || onSaveAsNewAttachment != nil || stageTrimmedCopy != nil
    }

    func playbackURLForTrimmedCopy(source: URL, export: URL, kind: AttachmentKind) -> URL? {
        if let stageTrimmedCopy {
            guard let kept = stageTrimmedCopy(source, export, kind),
                  let size = try? kept.resourceValues(forKeys: [.fileSizeKey]).fileSize,
                  size > 0 else { return nil }
            return kept
        }
        guard onSaveAsNewAttachment != nil || onSaveAsNewAttachmentFromSource != nil else { return nil }
        let name = source.deletingPathExtension().lastPathComponent
        guard let path = try? AttachmentStore.adoptTempExport(
            export, suggestedName: name.isEmpty ? "Trimmed" : name, kind: kind
        ) else { return nil }
        return URL(fileURLWithPath: path)
    }
    private var canShowShare: Bool { canShare }

    /// C-241: nil where this viewer cannot save a trimmed copy. The original
    /// is kept: the trimmer opened this way has no Replace, which is why it
    /// is offered on the read-only entry page too, the one place an
    /// attachment is sent to a person from.
    private var trimInsteadOfSharing: (() -> Void)? {
        guard currentAttachmentKind == .audio || currentAttachmentKind == .video,
              onSaveAsNewAttachment != nil || onSaveAsNewAttachmentFromSource != nil,
              let url = currentURL() else { return nil }
        let kind = currentAttachmentKind
        return {
            // After the share sheet has gone.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                trimRequest = TrimRequest(url: url, kind: kind, forShare: true)
                stopAllPlayersToggle.toggle()
            }
        }
    }

    private func prepareShare(for url: URL, kind: AttachmentKind) {
        guard !isPreparingShare else { return }
        isPreparingShare = true
        stopAllPlayersToggle.toggle()

        let title = resolvedShareTitle(for: url, kind: kind)
        let mimeType = resolvedMIMEType(for: url, kind: kind)
        let automaticTitle = normalizedTitle(automaticTitleForURL?(host(url)))

        do {
            if kind == .pdf, let selectedPages = PDFSelectedPagesStore.sanitized(pdfSelectedPagesForURL?(url)) {
                let exportURL = try PDFSubsetExporter.export(from: url, selectedPages: selectedPages)
                registerTemp(exportURL)
                activeShareTemporaryURL = exportURL
                sharePayload = SharePayload(
                    url: exportURL,
                    temporaryURL: exportURL,
                    title: title,
                    mimeType: mimeType,
                    pageCount: selectedPages.count
                )
            } else {
                activeShareTemporaryURL = nil
                let pageCount = kind == .pdf ? max(PDFDocument(url: url)?.pageCount ?? 1, 1) : 0
                sharePayload = SharePayload(
                    url: url,
                    temporaryURL: nil,
                    title: title,
                    mimeType: mimeType,
                    pageCount: pageCount,
                    automaticTitle: automaticTitle
                )
            }
        } catch {
            #if DEBUG
            print("[AttachmentViewer] PDF subset export failed; sharing original PDF: \(error)")
            #endif
            activeShareTemporaryURL = nil
            sharePayload = SharePayload(
                url: url,
                temporaryURL: nil,
                title: title,
                mimeType: mimeType,
                pageCount: kind == .pdf ? max(PDFDocument(url: url)?.pageCount ?? 1, 1) : 0,
                automaticTitle: automaticTitle
            )
        }

        isPreparingShare = false
    }

    private func resolvedShareTitle(for url: URL, kind: AttachmentKind) -> String {
        let resolved = resolvedTitle(for: url, kind: kind)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !resolved.isEmpty { return resolved }
        let filename = url.lastPathComponent.trimmingCharacters(in: .whitespacesAndNewlines)
        if !filename.isEmpty { return filename }
        switch kind {
        case .pdf: return "Shared Score.pdf"
        case .image: return "Shared Photo"
        case .audio: return "Shared Audio"
        case .video: return "Shared Video"
        case .file: return "Shared Attachment"
        }
    }

    private func resolvedMIMEType(for url: URL, kind: AttachmentKind) -> String {
        if let type = UTType(filenameExtension: url.pathExtension), let mimeType = type.preferredMIMEType {
            return mimeType
        }
        switch kind {
        case .pdf: return "application/pdf"
        case .image: return "image/jpeg"
        case .audio: return "audio/mp4"
        case .video: return "video/quicktime"
        case .file: return "application/octet-stream"
        }
    }

    private func cleanupSharePayload() {
        if let temporaryURL = activeShareTemporaryURL {
            let fm = FileManager.default
            if fm.fileExists(atPath: temporaryURL.path) {
                do { try fm.removeItem(at: temporaryURL) } catch { /* best-effort cleanup */ }
            }
            tempFilesToCleanup.remove(temporaryURL)
        }
        activeShareTemporaryURL = nil
        sharePayload = nil
    }

    private func beginRename(url: URL, kind: AttachmentKind) {
        renameTargetURL = url
        renameTargetKind = kind

        switch kind {
        case .video:
            renameText = resolvedTitle(for: url, kind: .video) ?? ""
        case .pdf:
            renameText = resolvedTitle(for: url, kind: .pdf)
                ?? url.lastPathComponent
        case .audio:
            renameText = resolvedTitle(for: url, kind: .audio)
                ?? url.deletingPathExtension().lastPathComponent
        case .image, .file:
            renameText = ""
        }

        isRenaming = true
        stopAllPlayersToggle.toggle()
    }

    private var renamePlaceholder: String {
        guard currentAttachmentKind == .video else { return "Name" }
        return automaticTitleForURL?(host(media[currentIndex].url)) ?? "Name"
    }

    private func resetRenameState() {
        isRenaming = false
        renameTargetURL = nil
        renameTargetKind = nil
        renameText = ""
    }

    
    // MARK: - Initializers

    /// Preferred initializer (viewer-first) with explicit defaults to avoid memberwise ordering traps.
    init(
        imageURLs: [URL],
        startIndex: Int,
        themeBackground: Color = Color.clear,
        videoURLs: [URL] = [],
        audioURLs: [URL] = [],
        pdfURLs: [URL] = [],
        audioKeys: [String] = [],
        audioTitlesByKey: [String: String] = [:],
        videoKeys: [String] = [],
        videoTitlesByKey: [String: String] = [:],
        audioTitles: [String]? = nil,
        pdfSelectedPagesForURL: ((URL) -> [Int]?)? = nil,
        onDelete: ((URL) -> Void)? = nil,
        automaticTitleForURL: ((URL) -> String?)? = nil,
        titleForURL: ((URL, AttachmentKind) -> String?)? = nil,
        onRename: ((URL, String, AttachmentKind) -> Void)? = nil,
        onRenameLegacy: ((URL, String) -> Void)? = nil,
        onFavourite: ((URL) -> Void)? = nil,
        isFavourite: ((URL) -> Bool)? = nil,
        onTogglePrivacy: ((URL) -> Void)? = nil,
        isPrivate: ((URL) -> Bool)? = nil,
        onReplaceAttachment: ((URL, URL, AttachmentKind) -> Void)? = nil,
        onSaveAsNewAttachment: ((URL, AttachmentKind) -> Void)? = nil,
        onSaveAsNewAttachmentFromSource: ((URL, URL, AttachmentKind) -> Void)? = nil,
        stageTrimmedCopy: ((URL, URL, AttachmentKind) -> URL?)? = nil,
        isReadOnly: Bool = false,
        canShare: Bool = true,
        connectedShareEnabled: Bool = false,
        showsDismissButton: Bool = true,
        replaceStrategy: ReplaceStrategy = .immediate,
        listeningMode: AudioListeningMode? = nil
    ) {
        self.listeningMode = listeningMode
        self.imageURLs = imageURLs
        self.pdfURLs = pdfURLs
        self._videoURLs = State(initialValue: videoURLs)
        self._audioURLs = State(initialValue: audioURLs)
        self.audioKeys = audioKeys
        self.audioTitlesByKey = audioTitlesByKey
        self.videoKeys = videoKeys
        self.videoTitlesByKey = videoTitlesByKey
        self.audioTitles = audioTitles
        self.pdfSelectedPagesForURL = pdfSelectedPagesForURL
        self._startIndex = State(initialValue: startIndex)
        self._currentIndex = State(initialValue: startIndex)
        self.themeBackground = themeBackground
        self.onDelete = onDelete
        self.automaticTitleForURL = automaticTitleForURL
        self.titleForURL = titleForURL
        self.onRename = onRename
        self.onRenameLegacy = onRenameLegacy
        self.onFavourite = onFavourite
        self.isFavourite = isFavourite
        self.onTogglePrivacy = onTogglePrivacy
        self.isPrivate = isPrivate
        self.onReplaceAttachment = onReplaceAttachment
        self.onSaveAsNewAttachment = onSaveAsNewAttachment
        self.onSaveAsNewAttachmentFromSource = onSaveAsNewAttachmentFromSource
        self.stageTrimmedCopy = stageTrimmedCopy
        self.isReadOnly = isReadOnly
        self.canShare = canShare
        self.connectedShareEnabled = connectedShareEnabled
        self.showsDismissButton = showsDismissButton
        self.replaceStrategy = replaceStrategy
    }

    /// Legacy initializer kept during rollout (2-arg onRename).
    init(
        imageURLs: [URL],
        startIndex: Int,
        themeBackground: Color = Color.clear,
        videoURLs: [URL] = [],
        audioURLs: [URL] = [],
        pdfURLs: [URL] = [],
        audioKeys: [String] = [],
        audioTitlesByKey: [String: String] = [:],
        videoKeys: [String] = [],
        videoTitlesByKey: [String: String] = [:],
        audioTitles: [String]? = nil,
        pdfSelectedPagesForURL: ((URL) -> [Int]?)? = nil,
        onDelete: ((URL) -> Void)? = nil,
        onRename: ((URL, String) -> Void)? = nil,
        onFavourite: ((URL) -> Void)? = nil,
        isFavourite: ((URL) -> Bool)? = nil,
        onTogglePrivacy: ((URL) -> Void)? = nil,
        isPrivate: ((URL) -> Bool)? = nil,
        onReplaceAttachment: ((URL, URL, AttachmentKind) -> Void)? = nil,
        onSaveAsNewAttachment: ((URL, AttachmentKind) -> Void)? = nil,
        onSaveAsNewAttachmentFromSource: ((URL, URL, AttachmentKind) -> Void)? = nil,
        replaceStrategy: ReplaceStrategy = .immediate
    ) {
        self.init(
            imageURLs: imageURLs,
            startIndex: startIndex,
            themeBackground: themeBackground,
            videoURLs: videoURLs,
            audioURLs: audioURLs,
            pdfURLs: pdfURLs,
            audioKeys: audioKeys,
            audioTitlesByKey: audioTitlesByKey,
            videoKeys: videoKeys,
            videoTitlesByKey: videoTitlesByKey,
            audioTitles: audioTitles,
            pdfSelectedPagesForURL: pdfSelectedPagesForURL,
            onDelete: onDelete,
            titleForURL: nil,
            onRename: nil,

            onRenameLegacy: onRename,
            onFavourite: onFavourite,
            isFavourite: isFavourite,
            onTogglePrivacy: onTogglePrivacy,
            isPrivate: isPrivate,
            onReplaceAttachment: onReplaceAttachment,
            onSaveAsNewAttachment: onSaveAsNewAttachment,
            onSaveAsNewAttachmentFromSource: onSaveAsNewAttachmentFromSource,
            isReadOnly: false,
            canShare: true,
            connectedShareEnabled: false,
            replaceStrategy: replaceStrategy
        )
    }

    struct MediaAttachment: Identifiable {
        let id = UUID()
        let kind: AttachmentKind
        let url: URL
    }

    private struct SharePayload: Identifiable {
        let id = UUID()
        let url: URL
        let temporaryURL: URL?
        let title: String
        let mimeType: String
        let pageCount: Int
        var automaticTitle: String? = nil
    }

    private struct IOSSharePayload: Identifiable {
        let id = UUID()
        let url: URL
        let temporaryURL: URL?
    }

    private var media: [MediaAttachment] {
        var items: [MediaAttachment] = []
        items.append(contentsOf: imageURLs.map { MediaAttachment(kind: .image, url: $0) })
        items.append(contentsOf: videoURLs.map { MediaAttachment(kind: .video, url: $0) })
        items.append(contentsOf: audioURLs.map { MediaAttachment(kind: .audio, url: $0) })
        items.append(contentsOf: pdfURLs.map { MediaAttachment(kind: .pdf, url: $0) })
        return items
    }


    // Proxy to resolve audio title from arrays passed into the viewer
    static func resolvedAudioTitleProxy(url: URL, audioURLs: [URL], audioTitles: [String]?) -> String? {
        guard let titles = audioTitles, titles.count == audioURLs.count,
              let idx = audioURLs.firstIndex(of: url) else { return nil }
        let t = titles[idx].trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }


    

    private static func resolvedTitleByStableKey(
        url: URL,
        kind: AttachmentKind,
        urls: [URL],
        keys: [String]?,
        titlesByKey: [String: String]?
    ) -> String? {
        guard let keys, let titlesByKey else { return nil }
        guard keys.count == urls.count, let idx = urls.firstIndex(of: url) else { return nil }
        let key = keys[idx]
        let t = (titlesByKey[key] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }

// MARK: - Title resolution

    private func normalizedTitle(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }

    /// Resolve a display title for a given URL + kind.
    /// Order:
    /// 1) local override (just edited)
    /// 2) titleForURL callback (caller-supplied source of truth)
    /// 3) legacy audioTitles proxy (audio only)
    /// 4) nil (no title) — video has no fallback by design
    private func resolvedTitle(for url: URL, kind: AttachmentKind) -> String? {
        // An explicit clear must also override the title the sheet opened with.
        if let override = localTitleOverrides[url] { return normalizedTitle(override) }

        if let t = normalizedTitle(titleForURL?(host(url), kind)) { return t }

        if kind == .audio, let t = normalizedTitle(Self.resolvedTitleByStableKey(url: url, kind: kind, urls: audioURLs, keys: audioKeys, titlesByKey: audioTitlesByKey)) { return t }
        if kind == .video, let t = normalizedTitle(Self.resolvedTitleByStableKey(url: url, kind: kind, urls: videoURLs, keys: videoKeys, titlesByKey: videoTitlesByKey)) { return t }

        if kind == .audio, let t = normalizedTitle(
            Self.resolvedAudioTitleProxy(url: url, audioURLs: audioURLs, audioTitles: audioTitles)
        ) { return t }

        return nil
    }

    private func videoTitle(for url: URL) -> String? {
        guard let title = resolvedTitle(for: url, kind: .video) else {
            guard listeningMode?.usesLocalPlayer(for: url) == true else { return nil }
            return automaticTitleForURL?(host(url)) ?? (canRename(for: .video, url: url) ? "Add title" : nil)
        }
        let name = title as NSString
        return ["mp4", "mov", "m4v", "avi"].contains(name.pathExtension.lowercased())
            ? name.deletingPathExtension : title
    }

    private var listeningTitle: String? {
        guard let listeningMode, media.indices.contains(currentIndex) else { return nil }
        if case .standalone = listeningMode { return nil }
        let item = media[currentIndex]
        if item.kind == .video, listeningMode.usesVideoLayout(for: item.url) {
            return videoTitle(for: item.url)
        }
        guard item.kind == .audio else { return nil }
        let url = item.url
        return resolvedTitle(for: url, kind: .audio) ?? (url.isFileURL
            ? url.deletingPathExtension().lastPathComponent : "Recording")
    }

    private var headerInk: Color {
        listeningTitle == nil && !listeningVideo ? Theme.Colors.secondaryText : ListeningStyle.slate(colorScheme)
    }

    private var listeningVideo: Bool {
        guard currentAttachmentKind == .video else { return false }
        return listeningMode?.usesVideoLayout(for: media[currentIndex].url) == true
    }

    private var videoPlacement: VideoListeningLayout.Placement? {
        guard listeningVideo else { return nil }
        return videoPlacements[media[currentIndex].url]
    }

    private var hideHeader: Bool {
        (listeningVideo || isImmersiveVideoPlaybackActive) && !immersivePlaybackChromeVisible
    }

    @ViewBuilder
    private func playerTitle(_ title: String, for item: MediaAttachment) -> some View {
        let overVideo = videoPlacement == .sides || videoPlacement == .overPicture || videoPlacement == .floating
        let label = Text(title)
            .font(.system(size: UIDevice.current.userInterfaceIdiom == .pad ? 19 : 17, weight: .semibold))
            .lineLimit(1)
            .truncationMode(.middle)
            .padding(.horizontal, overVideo ? 12 : 0)
            .padding(.vertical, overVideo ? 6 : 0)
            .background {
                if overVideo { Capsule().fill(.regularMaterial) }
            }

        if canRename(for: item.kind, url: item.url) {
            // Keep the tap target separate from the waveform, including in landscape.
            GeometryReader { bar in
                let count = 2 + (canFavourite ? 1 : 0) + (canPrivacy ? 1 : 0)
                let trailing = CGFloat(count) * (topButtonSize + headerSpacing)
                let below = bar.size.width < 460
                let leading = min(trailing, max(54, bar.size.width - trailing - 160))
                Button {
                    beginRename(url: item.url, kind: item.kind)
                } label: {
                    label
                        .padding(.horizontal, 8)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(title)
                .accessibilityHint("Rename attachment")
                .accessibilityIdentifier("button.renameRecording")
                .frame(maxWidth: .infinity)
                .padding(.leading, below ? 0 : leading)
                .padding(.trailing, below ? 0 : trailing)
                .padding(.top, below ? topButtonSize + 2 : 0)
            }
            .frame(height: topButtonSize + 46)
        } else {
            label.padding(.horizontal, 54).allowsHitTesting(false)
        }
    }

    var body: some View {
        ZStack {
            Color.clear.appBackground().ignoresSafeArea()

            GeometryReader { proxy in
                // Read the viewport once, before the pager builds its individual pages.
                let viewerSize = proxy.size
                let viewerCentreY = proxy.frame(in: .global).midY
                TabView(selection: $currentIndex) {
                    ForEach(media.indices, id: \.self) { i in
                        MediaPage(
                            attachment: media[i],
                            isAnyPlayerActive: $isAnyPlayerActive,
                            playbackRate: $playbackRate,
                            onRequestStopAll: $stopAllPlayersToggle,
                            immersivePlaybackChromeVisible: $immersivePlaybackChromeVisible,
                            isImmersiveVideoPlaybackActive: $isImmersiveVideoPlaybackActive,
                            background: themeBackground,
                            listeningMode: listeningMode,
                            detailKey: detailAudioKey(at: i),
                            audioURLs: audioURLs,
                            audioTitles: audioTitles,
                            titleForURL: { url, kind in
                                if kind == .video, listeningMode?.usesVideoLayout(for: url) == true {
                                    return videoTitle(for: url)
                                }
                                return resolvedTitle(for: url, kind: kind)
                            },
                            selectedPagesForURL: { url in
                                pdfSelectedPagesForURL?(url)
                            },
                            effectiveURL: { original in
                                effectiveURL(for: original)
                            },
                            isFailed: { original in
                                isFailed(original)
                            },
                            isRefreshing: { original in
                                isRefreshing(original)
                            },
                            errorMessage: { original in
                                errorMessage(original)
                            },
                            markFailed: { original, message in
                                markFailed(original, message: message)
                            },
                            clearFailure: { original in
                                clearFailure(original)
                            },
                            requestFreshURL: { original, kind in
                                requestFreshURL(for: original, kind: kind)
                            }
                        )
                        .frame(width: viewerSize.width, height: viewerSize.height)
                        .clipped()
                        .modifier(VideoPageAlignment(
                            enabled: media[i].kind == .video && listeningMode?.usesVideoLayout(for: media[i].url) == true,
                            centreY: viewerCentreY
                        ))
                        .tag(i)
                    }
                }
                .id(mediaMutationTick)
                .frame(width: viewerSize.width, height: viewerSize.height)
                .contentShape(Rectangle()) // full-area swipe target
                .tabViewStyle(.page(indexDisplayMode: .never))
                .keepsScreenOnForScore(currentAttachmentKind == .pdf, owner: ScoreReaderScreenHold.attachmentOwner)
                .allowsHitTesting(isPagerInteractable)
                .onChange(of: currentIndex) { oldValue, newValue in
                    guard !media.isEmpty else {
                        currentIndex = 0
                        return
                    }
                    let upper = media.count - 1
                    let clamped = min(max(newValue, 0), upper)
                    if clamped != newValue {
                        currentIndex = clamped
                        return
                    }
                    DispatchQueue.main.async {
                        if currentIndex == clamped {
                            currentIndex = clamped
                        }
                        hasCommittedOnce = true
                    }
                    prefetchNeighbors(around: clamped)
                    // The Feed pager initially moves from zero to the requested clip.
                    // That's not a swipe away from the inline recording.
                    if entryAudio == nil || isPagerInteractable { stopAllPlayersToggle.toggle() }
                    immersivePlaybackChromeVisible = true
                    isImmersiveVideoPlaybackActive = false
                    if media.indices.contains(clamped) {
                        let url = media[clamped].url
                        cachedURL = url
                        seedPrivacy(for: url)
                        seedFavouriteIfNeeded()
                        // Note: Private items should not be considered as default thumbnail candidates by the presenter.
                    }
                }
                .onAppear {
                    // Full-screen Trim covers the pager on iPad. Return to the
                    // edited clip (or its new copy), even after paging.
                    let index = returningFromTrim ? currentIndex : startIndex
                    returningFromTrim = false
                    let idx: Int
                    if media.isEmpty {
                        idx = 0
                    } else {
                        let upper = media.count - 1
                        idx = min(max(index, 0), upper)
                    }
                    currentIndex = idx
                    DispatchQueue.main.async { currentIndex = idx }
                    prefetchNeighbors(around: idx)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        currentIndex = idx
                        isPagerInteractable = true
                    }
                    if media.indices.contains(idx) {
                        let url = media[idx].url
                        cachedURL = url
                        seedPrivacy(for: url)
                        seedFavouriteIfNeeded()
                    }
                }
            }
            .ignoresSafeArea(.container, edges: listeningVideo ? .all : [])
            .onPreferenceChange(VideoPlacementKey.self) { videoPlacements = $0 }

            // Top controls
            VStack {
                ZStack(alignment: listeningMode?.hasEditingTools == true ? .top : .center) {
                    HStack {
                        if showsDismissButton {
                            Button {
                                if let key = detailAudioKey(at: currentIndex) {
                                    entryAudio?.returnFromViewer(key)
                                } else {
                                    stopAllPlayersToggle.toggle()
                                }
                                dismiss()
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(.thinMaterial)
                                        .opacity(colorScheme == .dark ? fillOpacityDark : fillOpacityLight)
                                        .shadow(
                                            color: .black.opacity(colorScheme == .dark ? 0.35 : 0.15),
                                            radius: 2,
                                            y: 1
                                        )
                                    Image(systemName: "chevron.left")
                                        .font(.system(size: 17, weight: .semibold))
                                        .foregroundStyle(headerInk)
                                }
                                .frame(width: topButtonSize, height: topButtonSize)
                                .contentShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Close attachment")
                        }

                        Spacer()

                        if media.indices.contains(currentIndex) {
                        let currentURL = media[currentIndex].url
                        let isFav = optimisticIsFavourite(currentURL)
                        let isPriv = optimisticIsPrivate(currentURL)
                        let currentAttachmentKind = media[currentIndex].kind

                        HStack(spacing: headerSpacing) {
                            if canFavourite {
                                Button {
                                    let url = currentURL
                                    let key = urlKey(url)
                                    let isFavNow = optimisticIsFavourite(url)

                                    if isFavNow {
                                        localFavouriteKey = nil
                                        suppressedFavouriteKeys.insert(key)
                                        onFavourite?(host(url))
                                    } else {
                                        // The star never changes privacy (C-270).

                                        // Optimistically set as the current favourite.
                                        suppressedFavouriteKeys.remove(key)

                                        localFavouriteKey = key
                                        onFavourite?(host(url))
                                    }
                                } label: {
                                    ZStack {
                                        Circle()
                                            .fill(.thinMaterial)
                                            .opacity(colorScheme == .dark ? fillOpacityDark : fillOpacityLight)
                                            .shadow(
                                                color: .black.opacity(colorScheme == .dark ? 0.35 : 0.15),
                                                radius: 2,
                                                y: 1
                                            )
                                        Image(systemName: isFav ? "star.fill" : "star")
                                            .font(.system(size: 17, weight: .semibold))
                                            .foregroundStyle(Theme.Colors.secondaryText)
                                    }
                                    .frame(width: topButtonSize, height: topButtonSize)
                                    .contentShape(Circle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(isFav ? "Unfavourite attachment" : "Favourite attachment")
                            }

                            if canPrivacy && !isReadOnly {
                                Button {
                                    let url = currentURL
                                    let wasPrivate = optimisticIsPrivate(url)
                                    // Privacy never changes the star (C-270).
                                    setOptimisticPrivacy(!wasPrivate, for: url)
                                    onTogglePrivacy?(host(url))
                                } label: {
                                    ZStack {
                                        Circle()
                                            .fill(.thinMaterial)
                                            .opacity(colorScheme == .dark ? fillOpacityDark : fillOpacityLight)
                                            .shadow(
                                                color: .black.opacity(colorScheme == .dark ? 0.35 : 0.15),
                                                radius: 2,
                                                y: 1
                                            )
                                        Image(systemName: isPriv ? "eye.slash" : "eye")
                                            .font(.system(size: 17, weight: .semibold))
                                            .foregroundStyle(Theme.Colors.secondaryText)
                                    }
                                    .frame(width: topButtonSize, height: topButtonSize)
                                    .contentShape(Circle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(isPriv ? "Only visible to you" : "Included in post")
                            }

                            if canTrim(for: currentAttachmentKind) {
                                Button {
                                    trimRequest = TrimRequest(url: currentURL, kind: currentAttachmentKind, forShare: false)
                                    stopAllPlayersToggle.toggle()
                                } label: {
                                    ZStack {
                                        Circle()
                                            .fill(.thinMaterial)
                                            .opacity(
                                                colorScheme == .dark ? fillOpacityDark : fillOpacityLight
                                            )
                                            .shadow(
                                                color: .black.opacity(
                                                    colorScheme == .dark ? 0.35 : 0.15
                                                ),
                                                radius: 2,
                                                y: 1
                                            )
                                        Image(systemName: "scissors")
                                            .font(.system(size: 17, weight: .semibold))
                                            .foregroundStyle(Theme.Colors.secondaryText)
                                    }
                                    .frame(width: topButtonSize, height: topButtonSize)
                                    .contentShape(Circle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(currentAttachmentKind == .video ? "Trim video" : "Trim audio")
                                .accessibilityHint("Open trimmer to shorten this recording")
                            }

                            if canDelete {
                                Button {
                                    let url = currentURL
                                    onDelete?(host(url))
                                    stopAllPlayersToggle.toggle()
                                    dismiss()
                                } label: {
                                    ZStack {
                                        Circle()
                                            .fill(.thinMaterial)
                                            .opacity(colorScheme == .dark ? fillOpacityDark : fillOpacityLight)
                                            .shadow(
                                                color: .black.opacity(colorScheme == .dark ? 0.35 : 0.15),
                                                radius: 2,
                                                y: 1
                                            )
                                        Image(systemName: "trash")
                                            .font(.system(size: 17, weight: .semibold))
                                            .foregroundStyle(Theme.Colors.secondaryText)
                                    }
                                    .frame(width: topButtonSize, height: topButtonSize)
                                    .contentShape(Circle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Delete attachment")
                            }

                            if canShowShare {
                                Button {
                                    prepareShare(for: currentURL, kind: currentAttachmentKind)
                                } label: {
                                    ZStack {
                                        Circle()
                                            .fill(.thinMaterial)
                                            .opacity(colorScheme == .dark ? fillOpacityDark : fillOpacityLight)
                                            .shadow(
                                                color: .black.opacity(colorScheme == .dark ? 0.35 : 0.15),
                                                radius: 2,
                                                y: 1
                                            )
                                        Image(systemName: "square.and.arrow.up")
                                            .font(.system(size: 17, weight: .semibold))
                                            .foregroundStyle(headerInk)
                                    }
                                    .frame(width: topButtonSize, height: topButtonSize)
                                    .contentShape(Circle())
                                }
                                .buttonStyle(.plain)
                                .contentShape(Rectangle())
                                .disabled(isPreparingShare)
                                .accessibilityLabel("Share attachment")
                            }
                        }
                        }
                    }

                    if let title = listeningTitle, videoPlacement != .floating || listeningMode?.hasEditingTools == true {
                        playerTitle(title, for: media[currentIndex])
                    }

                    if media.indices.contains(currentIndex) {
                        let currentURL = media[currentIndex].url
                        let currentAttachmentKind = media[currentIndex].kind

                        // On a manuscript sketch a pencil reads as "draw", and it was
                        // taken that way on a device (2026-11-21). Naming a sketch is
                        // the text symbol; drawing is done in the pad, which the entry
                        // editor opens from the thumbnail.
                        let nameWithTextSymbol = currentAttachmentKind == .pdf && isSketch(currentURL)
                        if currentAttachmentKind == .pdf, canRename(for: currentAttachmentKind, url: currentURL) {
                            Button {
                                beginRename(url: currentURL, kind: currentAttachmentKind)
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(.thinMaterial)
                                        .opacity(colorScheme == .dark ? fillOpacityDark : fillOpacityLight)
                                        .shadow(
                                            color: .black.opacity(colorScheme == .dark ? 0.35 : 0.15),
                                            radius: 2,
                                            y: 1
                                        )
                                    Image(systemName: nameWithTextSymbol ? "character.cursor.ibeam" : "pencil")
                                        .font(.system(size: 17, weight: .semibold))
                                        .foregroundStyle(Theme.Colors.secondaryText)
                                }
                                .frame(width: topButtonSize, height: topButtonSize)
                                .contentShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(nameWithTextSymbol ? "Rename sketch" : "Rename score")
                        }
                    }
                }
                .padding(.horizontal, videoPlacement == .floating ? 20 : Theme.Spacing.l)
                .padding(.top, videoPlacement == .overPicture ? 0 : videoPlacement == .floating ? 23 : Theme.Spacing.m)
                .clearOfWindowControls()

                // Video title (presentation-only)
                if media.indices.contains(currentIndex) {
                    let att = media[currentIndex]
                    if att.kind == .video, !listeningVideo {
                        if let display = videoTitle(for: att.url) {
                            Text(display)
                                .font(.callout)
                                .foregroundStyle(Theme.Colors.secondaryText)
                                .lineLimit(1)
                                .truncationMode(.tail)
                                .frame(maxWidth: .infinity)
                                .multilineTextAlignment(.center)
                                .padding(.top, 6)
                                .padding(.horizontal, Theme.Spacing.l)
                                .accessibilityLabel("Video title: \(display)")
                        }
                    }
                }

                Spacer()
            }
            .ignoresSafeArea(.container, edges: videoPlacement == .floating ? .horizontal : [])
            .opacity(hideHeader ? 0 : 1)
            .allowsHitTesting(!hideHeader)
            .accessibilityHidden(hideHeader)
            .animation(.easeInOut(duration: 0.22), value: immersivePlaybackChromeVisible)
            .zIndex(2) // ensure buttons are above the pager
        }
        .modifier(PlaybackSpeedPresentation(rate: $playbackRate, page: currentIndex))
        .statusBarHidden(listeningVideo && hideHeader)
        .onAppear {
            // A running inline track already owns this session and its route.
            guard entryAudio?.isPlaying != true else { return }
            // CHANGE-ID: 20260201_170000_AttachmentPlaybackRouteFix
            // SCOPE: Attachment audio playback should respect current output route (e.g., AirPods) and never force speaker.
            // Use a playback session without speaker override; keep behaviour otherwise unchanged.
            do {
                try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.allowBluetoothA2DP, .allowAirPlay])
                try AVAudioSession.sharedInstance().setActive(true)
            } catch {
                // Non-fatal: fall back silently
            }
        }
        .onDisappear {
            if trimRequest != nil {
                returningFromTrim = true
                return
            }
            if entryAudio?.returningKey == nil && entryAudio?.isPlaying != true {
                try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
            }
            // Storage Safety: Ensure any temp surrogates created by the viewer are removed on dismiss
            cleanupTempFiles()
        }
        .sheet(item: $sharePayload, onDismiss: {
            if pendingIOSSharePayload == nil {
                cleanupSharePayload()
            }
        }) { payload in
            SessionAttachmentShareFlow(
                request: ConnectedSessionAttachmentShareRequest(
                    title: payload.title,
                    url: payload.url,
                    mimeType: payload.mimeType,
                    pageCount: payload.pageCount,
                    automaticTitle: payload.automaticTitle
                ),
                connectedEnabled: connectedShareEnabled,
                onIOSShare: { url in
                    pendingIOSSharePayload = IOSSharePayload(
                        url: url,
                        temporaryURL: payload.temporaryURL
                    )
                },
                onTrimInstead: trimInsteadOfSharing
            )
        }
        .sheet(item: $pendingIOSSharePayload, onDismiss: {
            cleanupSharePayload()
        }) { payload in
            ActivityView(activityItems: [payload.url])
        }
        .sheet(isPresented: $isRenaming, onDismiss: {
            resetRenameState()
        }) {
            NavigationStack {
                Form {
                    Section(header: Text("Attachment Name").sectionHeader()) {
                        TextField(renamePlaceholder, text: $renameText)
                            .font(Theme.Text.body)
                            .textInputAutocapitalization(.words)
                    }

                    Section {
                        Button("Save") {
                            guard let target = renameTargetURL else {
                                resetRenameState()
                                return
                            }

                            let kind = renameTargetKind ?? currentAttachmentKind
                            var trimmed = renameText.trimmingCharacters(in: .whitespacesAndNewlines)

                            // Audio stores its default as the title. A video has only a
                            // local label until the member supplies an actual name.
                            if kind == .audio, trimmed.isEmpty {
                                guard let original = automaticTitleForURL?(host(target)) else {
                                    resetRenameState()
                                    return
                                }
                                trimmed = original
                            }

                            // Optimistic UI update
                            if trimmed.isEmpty, kind != .video {
                                localTitleOverrides.removeValue(forKey: target)
                            } else {
                                localTitleOverrides[target] = trimmed
                            }

                            if let cb = onRename {
                                cb(host(target), trimmed, kind)
                            } else if let cbLegacy = onRenameLegacy {
                                cbLegacy(host(target), trimmed)
                            }

                            resetRenameState()
                        }
                        .font(Theme.Text.body)
                        .foregroundStyle(Theme.Colors.accent)
                    }
                }
                .navigationTitle("Rename Attachment")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Text("Rename Attachment")
                            .font(Theme.Text.pageTitle)
                            .foregroundStyle(.primary)
                    }
                    ToolbarItem(placement: .cancellationAction) {
                        Button(action: {
                            resetRenameState()
                        }) {
                            Image(systemName: "chevron.backward")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.primary)
                        }
                        .accessibilityLabel("Close rename attachment")
                    }
                }
                .appBackground()
            }
        }

        .mediaTrimSheet(item: $trimRequest) { request in
            let url = request.url, kind = request.kind, trimForShare = request.forShare
            MediaTrimView(
                    assetURL: url,
                    mediaType: kind == .audio ? .audio : .video,
                    onCancel: { trimRequest = nil },
                    onSaveAsNewAttachment: { tempURL, _ in
                        guard let currentMediaIndex = media.firstIndex(where: { $0.url == url }) else {
                            trimRequest = nil
                            return
                        }
                        let globalKind: AttachmentKind = kind
                        if let newURL = playbackURLForTrimmedCopy(source: host(url), export: tempURL, kind: kind) {
                            switch kind {
                            case .video:
                                var newVideos = videoURLs
                                let insertIndex = currentMediaIndex - imageURLs.count
                                if insertIndex >= 0 && insertIndex <= newVideos.count {
                                    newVideos.insert(newURL, at: insertIndex + 1)
                                } else {
                                    newVideos.append(newURL)
                                }
                                self.videoURLs = newVideos
                                currentIndex = currentIndex + 1
                            case .audio:
                                var newAudios = audioURLs
                                let insertIndex = currentMediaIndex - imageURLs.count - videoURLs.count
                                if insertIndex >= 0 && insertIndex <= newAudios.count {
                                    newAudios.insert(newURL, at: insertIndex + 1)
                                } else {
                                    newAudios.append(newURL)
                                }
                                self.audioURLs = newAudios
                                currentIndex = currentIndex + 1
                            case .image: break
                            case .file, .pdf: break
                            }
                            cachedURL = newURL
                            stopAllPlayersToggle.toggle()
                            #if canImport(UIKit)
                            if kind == .video {
                                _ = AttachmentStore.generateVideoPoster(url: newURL)
                            }
                            #endif
                            mediaMutationTick += 1

                            if let cb2 = onSaveAsNewAttachmentFromSource {
                                cb2(host(url), newURL, globalKind)
                            }
                            if let cb = onSaveAsNewAttachment {
                                cb(newURL, globalKind)
                            }
                            // C-241: the copy was made in order to send it.
                            if trimForShare {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                                    prepareShare(for: newURL, kind: globalKind)
                                }
                            }
                        } else {
                            // The copy could not be staged or adopted. Stay on the original.
                            let fm = FileManager.default
                            let tmpRoot = fm.temporaryDirectory.standardizedFileURL
                            let candidate = tempURL.standardizedFileURL
                            if candidate.path.hasPrefix(tmpRoot.path) {
                                try? fm.removeItem(at: candidate)
                            }
                        }
                        trimRequest = nil
                    },
                    onReplaceAttachment: { originalURL, tempURL, _ in
                        guard onReplaceAttachment != nil else { return }
                        guard let currentMediaIndex = media.firstIndex(where: { $0.url == originalURL }),
                              originalURL.isFileURL else {
                            trimRequest = nil
                            return
                        }
                        let originalPath = originalURL.path
                        let globalKind: AttachmentKind = kind

                        switch replaceStrategy {
                        case .immediate:
                            if let finalPath = try? AttachmentStore.replaceAttachmentFile(
                                withTempURL: tempURL,
                                forExistingPath: originalPath,
                                kind: globalKind
                            ) {
                                let storedURL = URL(fileURLWithPath: finalPath)
                                let finalURL = playableCopy(of: storedURL)
                                switch kind {
                                case .video:
                                    var newVideos = videoURLs
                                    let videoIndex = currentMediaIndex - imageURLs.count
                                    if videoIndex >= 0 && videoIndex < newVideos.count {
                                        newVideos[videoIndex] = finalURL
                                    }
                                    self.videoURLs = newVideos
                                    let upper = media.count - 1
                                    currentIndex = min(max(currentIndex, 0), max(upper, 0))
                                case .audio:
                                    var newAudios = audioURLs
                                    if currentMediaIndex - imageURLs.count - videoURLs.count < newAudios.count {
                                        let audioIndex = currentMediaIndex - imageURLs.count - videoURLs.count
                                        if audioIndex >= 0 && audioIndex < newAudios.count {
                                            newAudios[audioIndex] = finalURL
                                        }
                                    }
                                    self.audioURLs = newAudios
                                    let upper = media.count - 1
                                    currentIndex = min(max(currentIndex, 0), max(upper, 0))
                                case .image: break
                            case .file, .pdf: break
                                }
                                cachedURL = finalURL
                                onReplaceAttachment?(host(url), storedURL, globalKind)
                                presenterURLs.replace(url, with: finalURL)
                                stopAllPlayersToggle.toggle()
                                #if canImport(UIKit)
                                if kind == .video {
                                    _ = AttachmentStore.generateVideoPoster(url: finalURL)
                                }
                                #endif
                                mediaMutationTick += 1
                            } else {
                                // File hygiene hardening: if replacement fails, remove temp export (best-effort).
                                let fm = FileManager.default
                                let tmpRoot = fm.temporaryDirectory.standardizedFileURL
                                let candidate = tempURL.standardizedFileURL
                                if candidate.path.hasPrefix(tmpRoot.path) {
                                    try? fm.removeItem(at: candidate)
                                }
                            }
                        
                        case .deferred:
                            // AESV owns the export until the entry is saved or
                            // discarded. It can also consume it immediately for
                            // a new staged clip. The viewer plays its own link.
                            let finalURL = playableCopy(of: tempURL)
                            switch kind {
                            case .video:
                                let index = currentMediaIndex - imageURLs.count
                                if videoURLs.indices.contains(index) { videoURLs[index] = finalURL }
                            case .audio:
                                let index = currentMediaIndex - imageURLs.count - videoURLs.count
                                if audioURLs.indices.contains(index) { audioURLs[index] = finalURL }
                            case .image, .file, .pdf: break
                            }
                            cachedURL = finalURL
                            onReplaceAttachment?(host(url), tempURL, globalKind)
                            presenterURLs.replace(url, with: finalURL)
                            stopAllPlayersToggle.toggle()
                            #if canImport(UIKit)
                            if kind == .video {
                                _ = AttachmentStore.generateVideoPoster(url: finalURL)
                            }
                            #endif
                            mediaMutationTick += 1
                        }

                        trimRequest = nil
                    },
                    copyOnly: trimForShare
            )
        }
    }

    /// Prefetch only image thumbnails around given index to improve scroll performance
    private func prefetchNeighbors(around index: Int) {
        guard !media.isEmpty else { return }
        let neighbors = [index - 1, index, index + 1].filter { media.indices.contains($0) }
        for i in neighbors {
            guard media.indices.contains(i), media[i].kind == .image else { continue }
            let url = media[i].url as NSURL
            if _ImageCache.shared.cache.object(forKey: url) != nil { continue }
            Task(priority: .background) {
                do {
                    let (data, _) = try await URLSession.shared.data(from: url as URL)
                    if let img = UIImage(data: data) {
                        _ImageCache.shared.cache.setObject(img, forKey: url)
                    }
                } catch {
                    // ignore prefetch failures
                }
            }
        }
    }
}

private final class _ImageCache {
    static let shared = _ImageCache()
    let cache = NSCache<NSURL, UIImage>()
}


// MARK: - Async URL Image Loader (no blocking on main)
private struct URLImageView: View {
    let url: URL
    var background: Color = Color.clear
    var onFailure: (() -> Void)? = nil
    var onSuccess: (() -> Void)? = nil
    @State private var uiImage: UIImage?
    @State private var isLoading = false
    @State private var loadTask: Task<Void, Never>? = nil

    var body: some View {
        Group {
            if let uiImage {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task {
            // Track the load task so we can cancel on disappear/reuse
            loadTask = Task { await loadIfNeeded() }
            await loadTask?.value
        }
        .onDisappear {
            loadTask?.cancel()
            loadTask = nil
        }
        .background(Color.clear)
        .ignoresSafeArea()
    }

    @MainActor
    private func setImage(_ image: UIImage?) {
        self.uiImage = image
    }

    private func loadIfNeeded() async {
        if Task.isCancelled { return }
        if uiImage != nil || isLoading { return }
        isLoading = true
        let key = url as NSURL
        if let cached = _ImageCache.shared.cache.object(forKey: key) {
            setImage(cached)
            if Task.isCancelled { return }
            isLoading = false
            return
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if Task.isCancelled { return }
            if let img = UIImage(data: data) {
                setImage(img)
                _ImageCache.shared.cache.setObject(img, forKey: key)
                onSuccess?()
            } else {
                setImage(UIImage(systemName: "photo"))
                onFailure?()
            }
        } catch {
            setImage(UIImage(systemName: "photo"))
            onFailure?()
        }
        isLoading = false
    }
}

// MARK: - Media Router & Pages

/// Keep the button independent of playback time. The viewer draws the wheel
/// above the pager so its horizontal drag cannot swipe to another recording.
struct PlaybackSpeedMenu: View {
    @Binding var rate: PlaybackRate
    let url: URL
    var compact: Bool = false
    var pillWidth: CGFloat? = nil
    @Environment(\.colorScheme) private var scheme
    @Environment(\.speedWheelTarget) private var target
    @Environment(\.speedWheelClearance) private var clearance

    var body: some View {
        let open = target.wrappedValue == url
        Button {
            target.wrappedValue = open ? nil : url
        } label: {
            if let pillWidth {
                let small = pillWidth < 90
                HStack(spacing: small ? 4 : 9) {
                    Text(rate.displayLabel).monospacedDigit().lineLimit(1).minimumScaleFactor(0.8)
                    if pillWidth >= 65 {
                        Image(systemName: open ? "chevron.up" : "chevron.down")
                            .font(.system(size: small ? 10 : 12, weight: .semibold))
                    }
                }
                .font(.system(size: pillWidth > 110 ? 16 : small ? 14 : 15, weight: .semibold))
                .foregroundStyle(ListeningStyle.slate(scheme))
                .frame(width: pillWidth, height: pillWidth > 110 ? 46 : small ? 36 : 44)
                .background(ListeningStyle.mist(scheme), in: Capsule())
                .frame(minHeight: 44)
                .contentShape(Capsule())
            } else {
                ZStack {
                    Circle()
                        .fill(.thinMaterial)
                        .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                    Text(rate.displayLabel)
                        .font(.system(size: compact ? 12 : 13, weight: .semibold))
                        .monospacedDigit()
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .padding(.horizontal, 2)
                        .foregroundStyle(Theme.Colors.secondaryText)
                }
                .frame(width: compact ? 36 : 40, height: compact ? 36 : 40)
                .contentShape(Circle())
            }
        }
        .buttonStyle(.plain)
        .anchorPreference(key: SpeedButtonAnchor.self, value: .bounds) {
            open ? SpeedButtonAnchor.Location(button: $0, clearance: clearance) : nil
        }
        .accessibilityLabel(PlaybackRate.accessibilityLabel)
        .accessibilityValue(rate.accessibilityValue)
        .accessibilityHint(PlaybackRate.accessibilityHint)
    }
}

private struct MediaPage: View {
    let attachment: AttachmentViewerView.MediaAttachment
    @Binding var isAnyPlayerActive: Bool
    /// P5-M. Viewer-session playback speed, owned by `AttachmentViewerView` so it
    /// survives paging between attachments and dies with the viewer.
    @Binding var playbackRate: PlaybackRate
    @Binding var onRequestStopAll: Bool
    @Binding var immersivePlaybackChromeVisible: Bool
    @Binding var isImmersiveVideoPlaybackActive: Bool
    var background: Color
    let listeningMode: AudioListeningMode?
    let detailKey: String?
    @Environment(\.entryAudio) private var entryAudio
    let audioURLs: [URL]
    let audioTitles: [String]?
    let titleForURL: ((URL, AttachmentKind) -> String?)?
    let selectedPagesForURL: (URL) -> [Int]?

    // Step 9F: resilience hooks
    let effectiveURL: (URL) -> URL
    let isFailed: (URL) -> Bool
    let isRefreshing: (URL) -> Bool
    let errorMessage: (URL) -> String?
    let markFailed: (URL, String?) -> Void
    let clearFailure: (URL) -> Void
    let requestFreshURL: (URL, AttachmentKind) -> Void

    var body: some View {
        let original = attachment.url
        let kind = attachment.kind

        if isFailed(original) {
            RetryPane(
                isRefreshing: isRefreshing(original),
                message: errorMessage(original),
                onRetry: { requestFreshURL(original, kind) }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(background)
        } else {
            switch kind {
            case .image:
                ImagePage(
                    url: effectiveURL(original),
                    background: background
                )
            case .video:
                let videoURL = effectiveURL(original)
                let displayTitle: String? = {
                    let raw = titleForURL?(original, .video)
                    let t = (raw ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    return t.isEmpty ? nil : t
                }()

                VideoPage(
                    url: videoURL,
                    displayTitle: displayTitle,
                    listeningMode: listeningMode,
                    isAnyPlayerActive: $isAnyPlayerActive,
                    playbackRate: $playbackRate,
                    onRequestStopAll: $onRequestStopAll,
                    immersivePlaybackChromeVisible: $immersivePlaybackChromeVisible,
                    isImmersiveVideoPlaybackActive: $isImmersiveVideoPlaybackActive,
                    onFailure: { markFailed(original, "Video failed to load") }
                )
            case .audio:
                let displayTitle: String? = {
                    let raw = titleForURL?(original, .audio)
                    let t = (raw ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    return t.isEmpty ? nil : t
                }()
                let initial = entryAudio?.track(for: detailKey)
                AudioPage(
                    url: effectiveURL(original),
                    isAnyPlayerActive: $isAnyPlayerActive,
                    playbackRate: $playbackRate,
                    onRequestStopAll: $onRequestStopAll,
                    displayTitle: displayTitle,
                    listeningMode: listeningMode,
                    preview: listeningMode?.preview(for: original),
                    onFailure: { markFailed(original, "Audio failed to load") },
                    detailKey: detailKey,
                    audioController: initial?.local ?? AudioPlayerController(),
                    remoteController: initial?.remote ?? RemoteAudioPlayerController()
                )
            case .pdf:
                PDFScoreView(
                    url: effectiveURL(original),
                    selectedPages: selectedPagesForURL(original),
                    background: background,
                    onFailure: { markFailed(original, "PDF failed to load") }
                )
            case .file:
                EmptyView()
            }
        }
    }
}

private struct RetryPane: View {
    let isRefreshing: Bool
    let message: String?
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Spacer()
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Theme.Colors.secondaryText)
            Text(isRefreshing ? "Refreshing…" : "Failed to load — tap to retry")
                .font(Theme.Text.meta.weight(.semibold))
                .foregroundStyle(Theme.Colors.secondaryText)
            if let m = message, !m.isEmpty {
                Text(m)
                    .font(Theme.Text.meta)
                    .foregroundStyle(Theme.Colors.secondaryText)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .padding(.horizontal, Theme.Spacing.l)
            }
            Button(action: onRetry) {
                Text(isRefreshing ? "Refreshing…" : "Retry")
                    .font(Theme.Text.meta.weight(.semibold))
                    .foregroundStyle(Theme.Colors.accent)
            }
            .buttonStyle(.plain)
            .disabled(isRefreshing)
            Spacer()
        }
        .padding(.vertical, Theme.Spacing.l)
    }
}

private struct ImagePage: View {
    let url: URL
    var background: Color
    var body: some View { URLImageView(url: url, background: background) }
}

private struct VideoPage: View {
    @Environment(\.feedVideoToPlay) private var feedVideoToPlay
    @Environment(\.postVideoLinks) private var postVideoLinks
    @State private var linkRequest: Task<Void, Never>?
    @State private var postVideoFailed = false
    @State private var failedLink: URL?
    @State private var startedFromFeed = false
    let url: URL
    let displayTitle: String?
    let listeningMode: AudioListeningMode?
    private var usesLocalPlayer: Bool { listeningMode?.usesLocalPlayer(for: url) == true }
    private var usesVideoLayout: Bool { listeningMode?.usesVideoLayout(for: url) == true }
    @Binding var isAnyPlayerActive: Bool
    @Binding var playbackRate: PlaybackRate
    @Binding var onRequestStopAll: Bool
    @Binding var immersivePlaybackChromeVisible: Bool
    @Binding var isImmersiveVideoPlaybackActive: Bool
    var onFailure: (() -> Void)? = nil
    @State private var player: AVPlayer? = nil
    @State private var isMuted: Bool = false
    @State private var poster: UIImage? = nil
    @State private var playRequested: Bool = false
    @State private var videoAspectRatio: CGFloat? = nil

    // Added state and observers tracking
    @State private var isPlayingState: Bool = false
    @State private var rateObserver: NSKeyValueObservation? = nil
    @State private var endObserver: Any? = nil

    @State private var overlayTapGuard: Bool = false

    @State private var ignoreStopBroadcastUntil: Date? = nil

    @State private var currentTime: Double = 0
    @State private var duration: Double = 0
    @State private var isScrubbing: Bool = false
    @State private var timeObserverToken: Any? = nil
    // The player that issued the token. AVPlayer throws when asked to remove
    // another player's observer.
    @State private var timeObserverPlayer: AVPlayer? = nil
    @State private var itemStatusObserver: NSKeyValueObservation? = nil
    @State private var chromeHideWorkItem: DispatchWorkItem? = nil
    @Environment(\.speedWheelTarget) private var speedWheelTarget
    @State private var touchingVideoControls = false
    @State private var waveform: RecordingWaveform?
    @State private var passage = AudioPassage()
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    var body: some View {
        GeometryReader { proxy in
            let isLandscapeViewer = proxy.size.width > proxy.size.height
            let aspectRatio = max(videoAspectRatio ?? 16.0 / 9.0, 0.1)
            let isLandscapeAsset = aspectRatio > 1.05
            let shouldUseImmersiveVideoPlayback = isLandscapeViewer && isLandscapeAsset && isPlayingState
            let useDenseLandscapeChrome = isLandscapeViewer
            let controlCompact = useDenseLandscapeChrome
            let controlsSpacing: CGFloat = useDenseLandscapeChrome ? 0 : 8
            let transportHeight: CGFloat = useDenseLandscapeChrome ? 36 : 64
            let horizontalPadding: CGFloat = useDenseLandscapeChrome ? Theme.Spacing.xs : Theme.Spacing.l
            let bottomPadding: CGFloat = useDenseLandscapeChrome ? 6 : Theme.Spacing.l
            let transportButtonSpacing: CGFloat = useDenseLandscapeChrome ? 10 : 16
            let interSectionSpacing: CGFloat = useDenseLandscapeChrome ? 4 : 10
            let mediaTopInset: CGFloat = useDenseLandscapeChrome ? 6 : 18
            let mediaBottomInset: CGFloat = useDenseLandscapeChrome ? 4 : 14

            Group {
                if postVideoFailed {
                    RetryPane(isRefreshing: linkRequest != nil, message: nil, onRetry: toggleVideo)
                } else if usesVideoLayout {
                    listeningVideoPlayer(aspectRatio: aspectRatio)
                        .overlay {
                            if linkRequest != nil { ProgressView().controlSize(.large) }
                        }
                } else if shouldUseImmersiveVideoPlayback {
                    immersiveVideoPlaybackLayout(
                        aspectRatio: aspectRatio,
                        controlCompact: controlCompact,
                        transportButtonSpacing: transportButtonSpacing
                    )
                } else {
                    VStack(spacing: 0) {
                        videoPlacementContainer(
                            aspectRatio: aspectRatio,
                            isLandscapeViewer: isLandscapeViewer
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.top, mediaTopInset)
                        .padding(.bottom, mediaBottomInset)
                        .layoutPriority(1)
                        
                 

                        videoTransportControls(
                            controlCompact: controlCompact,
                            controlsSpacing: controlsSpacing,
                            transportHeight: transportHeight,
                            transportButtonSpacing: transportButtonSpacing,
                            revealsImmersiveChrome: false
                        )
                        .padding(.top, interSectionSpacing)
                        .padding(.horizontal, horizontalPadding)
                        .padding(.bottom, bottomPadding)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .onChange(of: shouldUseImmersiveVideoPlayback) { _, isImmersive in
                guard !usesVideoLayout else { return }
                isImmersiveVideoPlaybackActive = isImmersive
                if isImmersive {
                    revealPlaybackChrome(shouldAutoHide: true)
                } else {
                    cancelChromeHide()
                    immersivePlaybackChromeVisible = true
                }
            }
            .onChange(of: isPlayingState) { _, isPlaying in
                if usesVideoLayout {
                    revealPlaybackChrome(shouldAutoHide: isPlaying, delay: 0.4)
                } else if shouldUseImmersiveVideoPlayback && isPlaying {
                    revealPlaybackChrome(shouldAutoHide: true)
                } else if !isPlaying {
                    cancelChromeHide()
                    immersivePlaybackChromeVisible = true
                }
            }
        }
        .onAppear {
            // Only a direct tap on this Feed thumbnail requests playback.
            guard !startedFromFeed, feedVideoToPlay == url else { return }
            startedFromFeed = true
            requestPlay()
        }
        .onChange(of: onRequestStopAll) { _, _ in
            if let until = ignoreStopBroadcastUntil, Date() < until {
                // Ignore self-originated broadcast
                return
            }
            stop()
            if usesLocalPlayer { resetLocalVideo() }
        }
        .onChange(of: speedWheelTarget.wrappedValue == url) { _, open in
            revealPlaybackChrome(shouldAutoHide: !open, delay: 3)
        }
        .onChange(of: playbackRate) { _, _ in
            // P5-M. Takes effect at once while playing; while paused it is stored
            // and applied by the next resume, without starting playback.
            applyPlaybackRateIfPlaying()
        }
        .onDisappear {
            // Stop playback and reset to start so revisiting begins from the beginning
            cancelChromeHide()
            immersivePlaybackChromeVisible = true
            isImmersiveVideoPlaybackActive = false
            stop()
            if usesLocalPlayer {
                resetLocalVideo()
            } else if usesVideoLayout {
                // Dropping the stream resets this page without requesting its first frame again.
                currentTime = 0
                touchingVideoControls = false
            } else if let player {
                player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero)
            }
            removeTimeObservation()
            stopObservingPlayer()
            if usesVideoLayout {
                player = nil
                waveform = nil
            }
        }
    }

    private func videoSpeedMenu(compact: Bool = false, width: CGFloat? = nil) -> some View {
        PlaybackSpeedMenu(rate: $playbackRate, url: url, compact: compact, pillWidth: width)
    }

    private func listeningVideoPlayer(aspectRatio: CGFloat) -> some View {
        ListeningPlayer(
            waveform: waveform, duration: duration, position: currentTime,
            playing: isPlayingState, muted: isMuted, allowsZoom: usesLocalPlayer,
            allowsLoop: listeningMode?.allowsLoop(for: url) == true, passage: $passage,
            togglePlayback: toggleVideo, toggleMute: toggleMute,
            jump: { scrubVideo(to: currentTime + $0, finished: true) },
            scrub: scrubVideo, activate: repeatVideo,
            speed: { videoSpeedMenu(width: $0) },
            route: RoutePickerView(videoTint: ListeningStyle.slate(scheme)),
            video: ListeningVideo(
                url: url, title: displayTitle,
                player: player, poster: poster, aspectRatio: aspectRatio,
                hasEditingTools: listeningMode?.hasEditingTools == true,
                controlsVisible: immersivePlaybackChromeVisible,
                tap: {
                    if immersivePlaybackChromeVisible && !voiceOver {
                        cancelChromeHide()
                        immersivePlaybackChromeVisible = false
                    } else {
                        revealPlaybackChrome(shouldAutoHide: true, delay: 3)
                    }
                },
                interacting: { touching in
                    guard touchingVideoControls != touching else { return }
                    touchingVideoControls = touching
                    if touching { cancelChromeHide() }
                    else { revealPlaybackChrome(shouldAutoHide: true, delay: 3) }
                }
            )
        )
        .task(id: url) {
            if usesLocalPlayer {
                await prepareLocalVideo()
            } else {
                // The Feed thumbnail has already loaded these. Even a neighbouring
                // page can appear here, so never open an asset to fill in a gap.
                poster = AttachmentStore.cachedVideoPoster(for: url)
                if let size = poster?.size, size.height > 0, videoAspectRatio == nil {
                    videoAspectRatio = size.width / size.height
                }
                if duration == 0 { duration = AttachmentStore.posterDuration(for: url) ?? 0 }
            }
        }
        .onChange(of: passage.repeatingRange) { _, range in
            setVideoEnd(range)
            if let range, !range.contains(currentTime) {
                scrubVideo(to: range.lowerBound, finished: true)
            }
        }
        .onChange(of: passage.isOpen && passage.b == nil) { _, choosing in
            revealPlaybackChrome(shouldAutoHide: !choosing, delay: 0.65)
        }
        .onChange(of: voiceOver) { _, enabled in
            if enabled { revealPlaybackChrome(shouldAutoHide: false) }
        }
    }

    private func prepareLocalVideo() async {
        // Prepare before the first tap so even a paused seek shows its frame.
        let prepared: AVPlayer
        if let player, (player.currentItem?.asset as? AVURLAsset)?.url == url {
            // A repeated preparation with no disappearance between keeps the
            // player, so the position, the passage and its observers stand.
            prepared = player
        } else {
            // Observers belong to the player that registered them: release
            // them before it is replaced (crash of 2026-12-17, build 2207).
            removeTimeObservation()
            stopObservingPlayer()
            prepared = makeRatePreservingPlayer(url: url)
            player = prepared
            prepared.isMuted = isMuted
            startObservingPlayerIfNeeded()
            setupTimeObservationIfNeeded()
        }
        guard let asset = prepared.currentItem?.asset else { return }
        if let track = try? await asset.loadTracks(withMediaType: .video).first,
           let (size, transform) = try? await track.load(.naturalSize, .preferredTransform) {
            let dimensions = size.applying(transform)
            guard !Task.isCancelled else { return }
            if dimensions.height != 0 { videoAspectRatio = abs(dimensions.width / dimensions.height) }
        }
        guard let seconds = try? await asset.load(.duration).seconds,
              seconds.isFinite, seconds > 0, !Task.isCancelled else { return }
        duration = seconds
        let result = try? await RecordingWaveform.local(url: url, duration: seconds, movieTimeline: true)
        guard !Task.isCancelled, player === prepared else { return }
        waveform = result
    }

    private func toggleVideo() {
        if isPlayingState { stop(); return }
        if player == nil, let resolve = postVideoLinks[url] {
            // The post can sit open past expiry. Keep the original page identity
            // and check the cached link only when starting a new stream.
            guard linkRequest == nil else { return }
            linkRequest = Task { @MainActor in
                let link = await resolve(failedLink)
                guard !Task.isCancelled else { return }
                linkRequest = nil
                guard let link else {
                    postVideoFailed = true
                    immersivePlaybackChromeVisible = true
                    return
                }
                postVideoFailed = false
                failedLink = nil
                requestPlay(using: link)
            }
            return
        }
        if !usesLocalPlayer, player == nil { requestPlay(); return }
        if duration > 0, currentTime >= duration { seekVideo(to: passage.repeatingRange?.lowerBound ?? 0) }
        playVideo()
    }

    private func playVideo() {
        guard let player else { return }
        playRequested = true
        isPlayingState = true
        isAnyPlayerActive = true
        player.playImmediately(atRate: playbackRate.playerRate)
    }

    private func seekVideo(to seconds: Double) {
        currentTime = min(duration, max(0, seconds))
        let time = CMTime(seconds: currentTime, preferredTimescale: 60_000)
        player?.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
    }

    private func scrubVideo(to seconds: Double, finished: Bool) {
        if !usesLocalPlayer {
            if finished, duration > 0 { seekVideo(to: seconds) }
            return
        }
        if !isScrubbing {
            isScrubbing = true
            player?.pause()
        }
        seekVideo(to: finished ? passage.playbackPosition(seconds) : seconds)
        guard finished else { return }
        isScrubbing = false
        if playRequested { playVideo() }
    }

    // AVPlayer stops the picture and soundtrack together at B. Its ordinary
    // end notification then handles both a passage and the end of the movie.
    private func setVideoEnd(_ range: Range<Double>?) {
        player?.currentItem?.forwardPlaybackEndTime = range.map {
            CMTime(seconds: $0.upperBound, preferredTimescale: 60_000)
        } ?? .invalid
    }

    private func repeatVideo() {
        guard let range = passage.repeatingRange else { return }
        setVideoEnd(range)
        seekVideo(to: range.lowerBound)
        playVideo()
    }

    private func resetLocalVideo() {
        touchingVideoControls = false
        isScrubbing = false
        passage = AudioPassage()
        setVideoEnd(nil)
        seekVideo(to: 0)
    }

    @ViewBuilder
    private func immersiveVideoPlaybackLayout(
        aspectRatio: CGFloat,
        controlCompact: Bool,
        transportButtonSpacing: CGFloat
    ) -> some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                Spacer(minLength: 18)

                videoSurface(aspectRatio: aspectRatio, allowsBackgroundToggle: false)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            videoTransportControls(
                controlCompact: controlCompact,
                controlsSpacing: 4,
                transportHeight: 36,
                transportButtonSpacing: transportButtonSpacing,
                revealsImmersiveChrome: true
            )
            .padding(.horizontal, Theme.Spacing.m)
            .padding(.bottom, 10)
            .opacity(immersivePlaybackChromeVisible ? 1 : 0)
            .allowsHitTesting(immersivePlaybackChromeVisible)
            .animation(.easeInOut(duration: 0.22), value: immersivePlaybackChromeVisible)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            revealPlaybackChrome(shouldAutoHide: true)
        }
    }
    @ViewBuilder
    private func videoTransportControls(
        controlCompact: Bool,
        controlsSpacing: CGFloat,
        transportHeight: CGFloat,
        transportButtonSpacing: CGFloat,
        revealsImmersiveChrome: Bool
    ) -> some View {
        VStack(spacing: controlsSpacing) {
            Slider(
                value: Binding(
                    get: {
                        min(
                            max(currentTime, 0),
                            duration > 0 ? duration : 0
                        )
                    },
                    set: { newValue in
                        currentTime = newValue
                        if let player {
                            let cm = CMTime(
                                seconds: max(0, min(newValue, duration)),
                                preferredTimescale: CMTimeScale(NSEC_PER_SEC)
                            )
                            player.seek(
                                to: cm,
                                toleranceBefore: .zero,
                                toleranceAfter: .zero
                            )
                        }
                    }
                ),
                in: 0...(duration > 0 ? duration : 1),
                onEditingChanged: { began in
                    if began {
                        isScrubbing = true
                        if revealsImmersiveChrome { revealPlaybackChrome(shouldAutoHide: false) }
                    } else {
                        commitSeek()
                        if revealsImmersiveChrome { revealPlaybackChrome(shouldAutoHide: true) }
                    }
                }
            )
            .tint(Theme.Colors.accent)
            // C-67: unlabelled, this announced only "Slider".
            .accessibilityLabel(PlaybackAccessibility.scrubLabel)
            .accessibilityValue(PlaybackAccessibility.scrubValue(elapsed: currentTime, duration: duration))
            .onTapGesture {
                if revealsImmersiveChrome { revealPlaybackChrome(shouldAutoHide: true) }
            }

            ZStack {
                HStack {
                    mediaControlButton(compact: controlCompact, action: {
                        if revealsImmersiveChrome { revealPlaybackChrome(shouldAutoHide: true) }
                        toggleMute()
                    }) {
                        Image(systemName: isMuted ? "speaker.slash" : "speaker.wave.2.fill")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Theme.Colors.secondaryText)
                    }
                    .accessibilityLabel(isMuted ? "Unmute" : "Mute")

                    Spacer(minLength: 0)

                    routePickerControl(compact: controlCompact)
                        .onTapGesture {
                            if revealsImmersiveChrome { revealPlaybackChrome(shouldAutoHide: true) }
                        }
                }

                HStack(spacing: transportButtonSpacing) {
                    mediaControlButton(compact: controlCompact, action: {
                        if revealsImmersiveChrome { revealPlaybackChrome(shouldAutoHide: true) }
                        seek(by: -10)
                    }) {
                        Image(systemName: "gobackward.10")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Theme.Colors.secondaryText)
                    }
                    .accessibilityLabel("Skip back 10 seconds")

                    if isPlayingState {
                        mediaControlButton(compact: controlCompact, action: {
                            if revealsImmersiveChrome { revealPlaybackChrome(shouldAutoHide: false) }
                            togglePlayPause()
                        }) {
                            Image(systemName: "pause.fill")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Theme.Colors.secondaryText)
                        }
                        // Pause-only by construction: when not playing this slot
                        // is Color.clear and play is the centre overlay button,
                        // which already carries its own label.
                        .accessibilityLabel("Pause")
                    } else {
                        Color.clear
                            .frame(width: controlCompact ? 36 : 40, height: controlCompact ? 36 : 40)
                    }

                    mediaControlButton(compact: controlCompact, action: {
                        if revealsImmersiveChrome { revealPlaybackChrome(shouldAutoHide: true) }
                        seek(by: 10)
                    }) {
                        Image(systemName: "goforward.10")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Theme.Colors.secondaryText)
                    }
                    .accessibilityLabel("Skip forward 10 seconds")

                    videoSpeedMenu(compact: controlCompact)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: transportHeight)
        }
    }

    @ViewBuilder
    private func videoPlacementContainer(aspectRatio: CGFloat, isLandscapeViewer: Bool) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: isLandscapeViewer ? 0 : 0)

            videoSurface(aspectRatio: aspectRatio)
                .frame(maxWidth: .infinity)

            Spacer(minLength: isLandscapeViewer ? 0 : 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    @ViewBuilder
    private func videoSurface(aspectRatio: CGFloat, allowsBackgroundToggle: Bool = true) -> some View {
        ZStack {
            Group {
                if let poster {
                    Image(uiImage: poster)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    Image(systemName: "film")
                        .imageScale(.large)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .task(id: url) { await generatePoster() }

            if let player {
                AttachmentPlayerLayer(player: player)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if !isPlayingState {
                Button(action: {
                    overlayTapGuard = true
                    defer {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { overlayTapGuard = false }
                    }
                    requestPlay()
                }) {
                    ZStack {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .frame(width: 56, height: 56)
                        Image(systemName: "play.fill")
                            .font(.system(size: 20, weight: .semibold))
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Play video")
            }
        }
        .aspectRatio(aspectRatio, contentMode: .fit)
    }

    private func revealPlaybackChrome(shouldAutoHide: Bool, delay: Double = 2) {
        cancelChromeHide()
        immersivePlaybackChromeVisible = true
        guard shouldAutoHide, isPlayingState, speedWheelTarget.wrappedValue != url else { return }
        if usesVideoLayout && (voiceOver || touchingVideoControls || (passage.isOpen && passage.b == nil)) { return }
        let workItem = DispatchWorkItem {
            if isPlayingState, speedWheelTarget.wrappedValue != url {
                immersivePlaybackChromeVisible = false
            }
        }
        chromeHideWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
    }

    private func cancelChromeHide() {
        chromeHideWorkItem?.cancel()
        chromeHideWorkItem = nil
    }

    private func requestPlay(using playbackURL: URL? = nil) {
        onRequestStopAll.toggle()
        ignoreStopBroadcastUntil = Date().addingTimeInterval(0.15)
        if player == nil { player = makeRatePreservingPlayer(url: playbackURL ?? url) }
        guard let player else { return }
        startObservingPlayerIfNeeded()
        setupTimeObservationIfNeeded()
        if let item = player.currentItem {
            let dur = item.duration.seconds
            if dur.isFinite && dur > 0 { duration = dur }
        }
        player.isMuted = isMuted
        if usesVideoLayout {
            // Feed playback is lazy, including a start point chosen before Play.
            if currentTime > 0, currentTime < duration { seekVideo(to: currentTime) }
            playVideo()
            return
        }
        // Ensure we start/resume playback from the current position consistently
        let current = player.currentTime()
        player.seek(to: current, toleranceBefore: .zero, toleranceAfter: .zero)
        // P5-M FIX. THE PATH THAT WAS MISSED. `requestPlay()` is reached from the
        // BIG CENTRE PLAY BUTTON, which is how a video is normally started — and
        // `play()` sets rate to 1.0, so the chosen speed was honoured only from
        // the small transport button. Device-observed: "video ignores the
        // selected rate regardless".
        player.playImmediately(atRate: playbackRate.playerRate)
        isAnyPlayerActive = true
        revealPlaybackChrome(shouldAutoHide: true)
    }

    private func stop() {
        linkRequest?.cancel()
        linkRequest = nil
        playRequested = false
        player?.pause()
        isAnyPlayerActive = false
        isPlayingState = false
        cancelChromeHide()
        immersivePlaybackChromeVisible = true
    }

    private func toggleMute() {
        isMuted.toggle()
        player?.isMuted = isMuted
    }

    private func generatePoster() async {
        await withCheckedContinuation { cont in
            DispatchQueue.global(qos: .userInitiated).async {
                let asset = AVURLAsset(url: url)
                var resolvedAspectRatio: CGFloat? = nil
                if let track = asset.tracks(withMediaType: .video).first {
                    let transformed = track.naturalSize.applying(track.preferredTransform)
                    let size = CGSize(width: abs(transformed.width), height: abs(transformed.height))
                    if size.width > 0, size.height > 0 {
                        resolvedAspectRatio = size.width / size.height
                    }
                }

                let img = AttachmentStore.generateVideoPoster(url: url)
                if resolvedAspectRatio == nil, let img {
                    let size = img.size
                    if size.width > 0, size.height > 0 {
                        resolvedAspectRatio = size.width / size.height
                    }
                }

                DispatchQueue.main.async {
                    self.poster = img
                    if let resolvedAspectRatio {
                        self.videoAspectRatio = resolvedAspectRatio
                    }
                    cont.resume()
                }
            }
        }
    }



    /// P5-M. Builds the player with the pitch-preserving algorithm set on its
    /// item. `.spectral` is explicit rather than relying on the iOS 15+ default
    /// of `.timeDomain`.
    private func makeRatePreservingPlayer(url: URL) -> AVPlayer {
        let item = AVPlayerItem(url: url)
        item.audioTimePitchAlgorithm = .spectral
        return AVPlayer(playerItem: item)
    }

    /// P5-M. Applies a rate change made while playing. While paused, nothing is
    /// done here — `togglePlayPause` resumes at the current rate, so a change
    /// made while paused takes effect on the next resume without starting
    /// playback.
    private func applyPlaybackRateIfPlaying() {
        guard let player, player.rate != 0 else { return }
        player.rate = playbackRate.playerRate
    }

    private func togglePlayPause() {
        if player == nil { player = makeRatePreservingPlayer(url: url) }
        startObservingPlayerIfNeeded()
        setupTimeObservationIfNeeded()
        if (player?.rate ?? 0) == 0 {
            // P5-M. NOT `play()`: it sets rate to 1.0 and would silently discard
            // the chosen speed on every resume.
            player?.playImmediately(atRate: playbackRate.playerRate)
            isAnyPlayerActive = true
            revealPlaybackChrome(shouldAutoHide: true)
        } else {
            player?.pause()
            isAnyPlayerActive = false
            cancelChromeHide()
            immersivePlaybackChromeVisible = true
        }
        player?.isMuted = isMuted
        isPlayingState = ((player?.rate ?? 0) > 0)
    }

    private func seek(by seconds: Double) {
        guard let player else { return }
        let current = player.currentTime()
        let target = CMTimeGetSeconds(current) + seconds
        let newTime = CMTime(
            seconds: max(0, target),
            preferredTimescale: current.timescale
        )
        player.seek(to: newTime, toleranceBefore: .zero, toleranceAfter: .zero)
        currentTime = CMTimeGetSeconds(newTime)
    }

    private func togglePlayPauseFromBackgroundTap() {
        if player == nil { player = makeRatePreservingPlayer(url: url) }
        startObservingPlayerIfNeeded()
        setupTimeObservationIfNeeded()
        // If currently playing, pause immediately
        if isPlayingState {
            togglePlayPause()
            return
        }
        // If paused, defer slightly; if the overlay button handled play, isPlayingState will be true and we won't double-trigger
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            if !isPlayingState {
                requestPlay()
            }
        }
    }

    // Added helper methods for KVO and notifications
    private func startObservingPlayerIfNeeded() {
        guard let player else { return }
        // Observe rate changes to reflect playing/paused state
        rateObserver = player.observe(\.rate, options: [.initial, .new]) { _, _ in
            DispatchQueue.main.async {
                guard self.player === player else { return }
                if usesLocalPlayer {
                    // Programmatic pauses while scrubbing or turning around at B
                    // must not dismiss the controls or cancel the intended resume.
                    guard !isScrubbing else { return }
                    if player.rate == 0, playRequested, let range = passage.repeatingRange,
                       player.currentTime().seconds >= range.upperBound - 0.03 { return }
                    playRequested = player.rate > 0
                }
                self.isPlayingState = (player.rate > 0)
            }
        }
        // Observe end of item to set state to paused
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: player.currentItem,
            queue: .main
        ) { notification in
            guard let player = self.player, notification.object as? AVPlayerItem === player.currentItem else { return }
            if usesLocalPlayer {
                guard !isScrubbing else { return }
                if passage.repeatingRange != nil {
                    if playRequested { repeatVideo() }
                    return
                }
                playRequested = false
            }
            // Natural end only: reset to start and leave paused/ready (do not auto-play).
            self.isPlayingState = false
            self.isAnyPlayerActive = false
            self.isScrubbing = false
            self.currentTime = 0

            player.pause()
            let zero = CMTime(seconds: 0, preferredTimescale: 600)
            player.seek(to: zero, toleranceBefore: .zero, toleranceAfter: .zero) { _ in
                DispatchQueue.main.async {
                    self.currentTime = 0
                }
            }
        }
        if let item = player.currentItem {
            itemStatusObserver = item.observe(\.status, options: [.initial, .new]) { item, _ in
                if item.status == .failed {
                    DispatchQueue.main.async {
                        guard self.player?.currentItem === item else { return }
                        if postVideoLinks[url] != nil {
                            stop()
                            removeTimeObservation()
                            stopObservingPlayer()
                            self.player = nil
                            failedLink = (item.asset as? AVURLAsset)?.url
                            postVideoFailed = true
                        } else if usesLocalPlayer || feedVideoToPlay == url {
                            onFailure?()
                        }
                    }
                }
                if item.status == .readyToPlay {
                    let dur = item.duration.seconds
                    if dur.isFinite && dur > 0 {
                        DispatchQueue.main.async { self.duration = dur }
                    }
                }
            }
        }
    }

    private func stopObservingPlayer() {
        rateObserver?.invalidate()
        rateObserver = nil
        itemStatusObserver?.invalidate()
        itemStatusObserver = nil
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
        endObserver = nil
    }

    private func setupTimeObservationIfNeeded() {
        guard let player else { return }
        if timeObserverPlayer !== player { removeTimeObservation() }
        guard timeObserverToken == nil else { return }
        timeObserverPlayer = player
        // Update roughly every 0.1s
        let interval = CMTime(seconds: usesLocalPlayer ? 0.05 : 0.1, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        timeObserverToken = player.addPeriodicTimeObserver(
            forInterval: interval,
            queue: .main
        ) { time in
            guard self.player === player else { return }
            let seconds = CMTimeGetSeconds(time)
            if !isScrubbing && seconds.isFinite { currentTime = seconds }
            if let item = player.currentItem {
                if usesVideoLayout && !usesLocalPlayer {
                    let size = item.presentationSize
                    if size.width > 0, size.height > 0, videoAspectRatio != size.width / size.height {
                        videoAspectRatio = size.width / size.height
                    }
                }
                let dur = item.duration.seconds
                if dur.isFinite && dur > 0 { duration = dur }
            }
        }
    }

    private func removeTimeObservation() {
        if let token = timeObserverToken {
            timeObserverPlayer?.removeTimeObserver(token)
        }
        timeObserverToken = nil
        timeObserverPlayer = nil
    }

    private func commitSeek() {
        guard let player else { return }
        isScrubbing = false
        let target = max(0, min(currentTime, duration))
        let cm = CMTime(
            seconds: target,
            preferredTimescale: CMTimeScale(NSEC_PER_SEC)
        )
        player.seek(to: cm, toleranceBefore: .zero, toleranceAfter: .zero)
    }

    @ViewBuilder
    private func mediaControlButton<Label: View>(compact: Bool = false, action: @escaping () -> Void, @ViewBuilder label: () -> Label) -> some View {
        let buttonSize: CGFloat = compact ? 36 : 40

        Button(action: action) {
            ZStack {
                Circle()
                    .fill(.thinMaterial)
                    .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                label()
            }
            .frame(width: buttonSize, height: buttonSize)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func routePickerControl(compact: Bool = false) -> some View {
        let buttonSize: CGFloat = compact ? 36 : 40
        let iconSize: CGFloat = compact ? 18 : 20

        ZStack {
            Circle()
                .fill(.thinMaterial)
                .shadow(color: .black.opacity(0.15), radius: 2, y: 1)

            RoutePickerView()
                .frame(width: iconSize, height: iconSize)
        }
        .frame(width: buttonSize, height: buttonSize)
        .contentShape(Circle())
    }

}

struct RoutePickerView: UIViewRepresentable {
    var audioTint: Color? = nil
    var videoTint: Color? = nil

    func makeUIView(context: Context) -> AVRoutePickerView {
        let view = AVRoutePickerView()
        view.prioritizesVideoDevices = audioTint == nil
        view.tintColor = UIColor.label
        view.activeTintColor = UIColor.label
        return view
    }
    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {
        if let tint = audioTint ?? videoTint {
            uiView.tintColor = UIColor(tint)
            uiView.activeTintColor = UIColor(Theme.Colors.primaryAction)
        }
    }
}

struct AttachmentPlayerLayer: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerView {
        let v = PlayerView()
        v.player = player
        return v
    }

    func updateUIView(_ uiView: PlayerView, context: Context) {
        if uiView.player !== player {
            uiView.player = player
        }
    }

    final class PlayerView: UIView {
        override static var layerClass: AnyClass { AVPlayerLayer.self }

        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }

        var player: AVPlayer? {
            get { playerLayer.player }
            set { playerLayer.player = newValue }
        }

        override init(frame: CGRect) {
            super.init(frame: frame)
            commonInit()
        }

        required init?(coder: NSCoder) {
            super.init(coder: coder)
            commonInit()
        }

        private func commonInit() {
            // Match SwiftUI's scaledToFit behavior
            playerLayer.videoGravity = .resizeAspect
            // No controls are added here; AVPlayerLayer draws video only
            backgroundColor = .clear
        }
    }
}

// MARK: - Audio player + waveform

@MainActor
final class AudioPlayerController: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var isPlaying = false
    @Published var didFail = false
    @Published var currentLevel: Float = 0
    var onNaturalEnd: (() -> Void)?

    private var player: AVAudioPlayer?
    private var buffered: StretchPlayback?
    private var speedChange: Task<Void, Never>?
    private let transitionObservers = AudioNotificationObservers()
    // The device clock can briefly read behind a new seek while output
    // starts. Keep the displayed position at the cue until it catches up.
    private var nativeCue: Double = 0
    private func cueNative(_ seconds: Double) {
        nativeCue = seconds
        player?.currentTime = seconds
    }

    var usesSignalsmith: Bool { buffered?.usesSignalsmith == true }
    private var boundary: Timer?

    var passage: Range<Double>? {
        didSet {
            if passage != oldValue, isPlaying { start(at: currentTime) }
        }
    }

    // A timer is needed only if a file cannot use the sample-based loop.
    private func scheduleBoundary() {
        boundary?.invalidate()
        boundary = nil
        guard isPlaying, buffered == nil, player != nil, let passage else { return }
        let delay = (passage.upperBound - currentTime) / rate.rawValue
        let timer = Timer(timeInterval: max(0.005, delay), repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.buffered == nil, let passage = self.passage,
                      self.isPlaying, let player = self.player else { return }
                if player.currentTime >= passage.upperBound {
                    player.volume = 0
                    self.cueNative(passage.lowerBound)
                    player.setVolume(self.volume, fadeDuration: StretchRenderer.fadeDuration)
                }
                self.scheduleBoundary()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        boundary = timer
    }

    // Mute belongs to the listener. Never read the gain of a fading player
    // back as the volume for its successor.
    var volume: Float = 1 {
        didSet {
            player?.volume = volume
            buffered?.volume = volume
        }
    }

    var canResume: Bool { player != nil }
    var duration: TimeInterval { player?.duration ?? 0 }
    var currentTime: TimeInterval { buffered?.position ?? max(nativeCue, player?.currentTime ?? 0) }

    func setCurrentTime(_ time: TimeInterval) {
        guard let player else { return }
        let clamped = max(0, min(time, player.duration))
        if buffered != nil || speedChange != nil {
            if currentTime != clamped || speedChange != nil { start(at: clamped) }
        } else {
            cueNative(clamped)
            scheduleBoundary()
        }
    }

    var rate: PlaybackRate = .default {
        didSet {
            guard rate != oldValue, isPlaying, speedChange == nil else { return }
            guard volume > 0 else {
                start(at: currentTime)
                return
            }
            let fade = StretchRenderer.fadeDuration
            let quantum = AVAudioSession.sharedInstance().ioBufferDuration
            if let buffered {
                guard buffered.fadeOut() else { start(at: currentTime); return }
            } else {
                guard let player, player.isPlaying else { return }
                // The new stream won't own interruption handling until it starts.
                transitionObservers.observePlaybackPauses { [weak self] in self?.pause() }
                player.setVolume(0, fadeDuration: fade)
            }
            // Allow for an in-flight buffer. Further taps select the final
            // rate without adding more delayed restarts.
            let delay = quantum + (buffered == nil ? fade : max(quantum, fade))
            speedChange = Task { @MainActor [weak self] in
                do { try await Task.sleep(for: .seconds(delay)) } catch { return }
                guard let self, !Task.isCancelled, self.isPlaying else { return }
                self.speedChange = nil
                if self.buffered == nil, self.player?.isPlaying != true {
                    self.transitionObservers.removeAll()
                    return
                }
                self.start(at: self.currentTime)
            }
        }
    }

    private func cancelSpeedChange() {
        speedChange?.cancel()
        speedChange = nil
        transitionObservers.removeAll()
    }

    func play(url: URL, rate: PlaybackRate, from start: Double = 0, muted: Bool = false) {
        stop()
        self.rate = rate
        do {
            player = try AVAudioPlayer(contentsOf: url)
            player?.delegate = self
            volume = muted ? 0 : 1
            player?.isMeteringEnabled = true
            // Native playback handles ordinary 1× listening and is a fallback for files
            // outside the processor's format range. Enable rate before prepare.
            player?.enableRate = true
            self.start(at: start)
        } catch {
            isPlaying = false
            currentLevel = 0
        }
    }

    private func start(at seconds: Double, nativeOnly: Bool = false) {
        cancelSpeedChange()
        guard let native = player else { return }
        let fadeIn = isPlaying
        let position: Double
        if let passage, !passage.contains(seconds) { position = passage.lowerBound }
        else { position = seconds >= native.duration ? 0 : max(0, seconds) }
        buffered?.stop()
        buffered = nil
        if native.isPlaying { native.pause() }
        if (rate != .normal || passage != nil), !nativeOnly, let url = native.url {
            let stream = StretchPlayback(url: url, rate: rate, start: position, end: native.duration,
                                         loop: passage, fadeIn: fadeIn) { [weak self] event in
                guard let self else { return }
                switch event {
                case .interrupted: self.pause()
                case .failed:
                    let source = self.usesSignalsmith ? "Signalsmith" : "1× loop"
                    Logger(subsystem: Bundle.main.bundleIdentifier ?? "Etudes", category: "Audio").warning(
                        "\(source, privacy: .public) failed at \(self.rate.rawValue, privacy: .public)×. Continuing with AVAudioPlayer.")
                    self.start(at: self.currentTime, nativeOnly: true)
                case .ended:
                    self.cancelSpeedChange()
                    self.buffered?.stop()
                    self.buffered = nil
                    self.isPlaying = false
                    self.currentLevel = 0
                    self.cueNative(0)
                    self.onNaturalEnd?()
                }
            }
            buffered = stream
            stream.volume = volume
            isPlaying = true
            stream.play()
        } else {
            native.prepareToPlay()
            native.rate = rate.playerRate
            cueNative(position)
            native.volume = fadeIn ? 0 : volume
            isPlaying = player?.play() == true
            if fadeIn { native.setVolume(volume, fadeDuration: StretchRenderer.fadeDuration) }
        }
        scheduleBoundary()
    }

    func pause() {
        cancelSpeedChange()
        if let buffered {
            let position = buffered.position
            buffered.stop()
            self.buffered = nil
            cueNative(position)
        }
        player?.pause()
        isPlaying = false
        scheduleBoundary()
        currentLevel = 0
    }

    func resume() {
        guard !isPlaying else { return }
        start(at: currentTime)
    }

    func stop() {
        cancelSpeedChange()
        buffered?.stop()
        buffered = nil
        player?.stop()
        player = nil
        nativeCue = 0
        isPlaying = false
        scheduleBoundary()
        currentLevel = 0
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async {
            guard self.player === player, self.isPlaying, self.buffered == nil else { return }
            self.cancelSpeedChange()
            if flag, let passage = self.passage {
                self.start(at: passage.lowerBound, nativeOnly: true)
                return
            }
            self.nativeCue = 0
            self.isPlaying = false
            self.currentLevel = 0
            self.onNaturalEnd?()
        }
    }

    func sampleLevel() {
        guard let player, isPlaying else { currentLevel = 0; return }
        player.updateMeters()
        let db = buffered?.power ?? player.averagePower(forChannel: 0)
        currentLevel = db.isFinite ? max(0, min(1, (db + 60) / 60)) : 0
    }
}


final class RemoteAudioPlayerController: NSObject, ObservableObject {
    @Published var isPlaying: Bool = false


    var onNaturalEnd: (() -> Void)?

    private var player: AVPlayer?
    var failed: Bool { player?.currentItem?.status == .failed || player?.status == .failed }

    var volume: Float {
        get { player?.volume ?? 1.0 }
        set { player?.volume = newValue }
    }
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var currentURL: URL?

    var canResume: Bool { player != nil }

    private(set) var duration: TimeInterval = 0
    private(set) var currentTime: TimeInterval = 0

    deinit {
        if let obs = timeObserver, let p = player {
            p.removeTimeObserver(obs)
        }
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
    }

    /// C-69 — the viewer-session rate is a REQUIRED input. It used to arrive
    /// only through `AudioPage`'s `.onChange(of: playbackRate)`, which does not
    /// fire for a page created after the rate was chosen, so such a page played
    /// at 1×. Taking it here means starting playback cannot omit it.
    func toggle(url: URL, rate: PlaybackRate) {
        self.rate = rate
        if player == nil || currentURL != url {
            prepare(url: url)
            play()
            return
        }
        if isPlaying {
            pause()
        } else {
            play()
        }
    }

    func prepare(url: URL) {
        currentURL = url

        // Clear any previous end observer so it never leaks across items.
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }

        let item = AVPlayerItem(url: url)
        // P5-M. Explicit rather than relying on the iOS 15+ default of
        // `.timeDomain`: Apple documents `.spectral` as "often the best choice …
        // assuming that it is desirable to maintain a constant pitch", which is
        // exactly a musician reviewing their own playing.
        item.audioTimePitchAlgorithm = .spectral
        let p = AVPlayer(playerItem: item)
        player = p
        attachTimeObserver(to: p)

        // Natural-end handler: pause/ready + notify view layer (which performs the reset).
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            self.isPlaying = false
            self.onNaturalEnd?()
        }

        duration = 0
        currentTime = 0
    }

    /// P5-M. Viewer-session rate. Changing it while playing takes effect at
    /// once; while paused it is stored and applied on the next resume.
    var rate: PlaybackRate = .default {
        didSet {
            guard let player, isPlaying else { return }
            player.rate = rate.playerRate
        }
    }

    func play() {
        guard let player else { return }
        // P5-M. NOT `player.play()`: that sets the rate to 1.0 and would silently
        // discard the chosen speed on every resume.
        player.playImmediately(atRate: rate.playerRate)
        isPlaying = true
    }

    func pause() {
        guard let player else { return }
        player.pause()
        isPlaying = false
    }

    func stop() {
        guard let player else { return }
        player.pause()
        isPlaying = false
    }

    func setCurrentTime(_ time: TimeInterval) {
        guard let player else { return }
        let d = duration > 0 ? duration : max(time, 0)
        let clamped = max(0, min(time, d))
        let cm = CMTime(seconds: clamped, preferredTimescale: 600)
        player.seek(to: cm, toleranceBefore: .zero, toleranceAfter: .zero)
        currentTime = clamped
    }

    private func attachTimeObserver(to player: AVPlayer) {
        if let obs = timeObserver {
            player.removeTimeObserver(obs)
            timeObserver = nil
        }

        let interval = CMTime(seconds: 0.1, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] t in
            guard let self else { return }
            self.currentTime = t.seconds

            if let item = player.currentItem {
                let dur = item.duration.seconds
                if dur.isFinite && dur > 0 {
                    self.duration = dur
                }
            }
        }
    }
}

typealias PostVideoLink = @MainActor (_ failedLink: URL?) async -> URL?

// Only SessionDetailView and BackendSessionDetailView install this value, and
// only on audio galleries. A row and the selected page use the same players.
extension EnvironmentValues {
    @Entry var entryAudio: DetailAudioPlayback? = nil
    @Entry var feedVideoToPlay: URL? = nil
    @Entry var postVideoLinks: [URL: PostVideoLink] = [:]
}

@MainActor
final class DetailAudioPlayback: ObservableObject {
    @MainActor fileprivate final class Track {
        let key: String
        let local: AudioPlayerController
        let remote: RemoteAudioPlayerController

        init(_ key: String, local: AudioPlayerController, remote: RemoteAudioPlayerController) {
            self.key = key
            self.local = local
            self.remote = remote
        }

        var playing: Bool { local.isPlaying || remote.isPlaying }
        var seconds: Double { remote.canResume ? remote.currentTime : local.currentTime }
        var duration: Double { remote.canResume ? remote.duration : local.duration }

        func stop() {
            local.onNaturalEnd = nil
            remote.onNaturalEnd = nil
            local.stop()
            remote.stop()
        }
    }

    @Published private(set) var selected: String?
    @Published private(set) var pending: String?
    @Published private(set) var failed: String?
    private var active: Track?
    private var opening: Track?
    private var request: Task<Void, Never>?
    private var requestedStart: Double = 0
    fileprivate private(set) var returningKey: String?

    // During presentation the same player belongs to the viewer. Only
    // selected rows show progress, so the hidden row doesn't poll its clock.
    var isPlaying: Bool { (active ?? opening)?.playing == true }
    var position: Double { max(0, (active ?? opening)?.seconds ?? 0) }
    var duration: Double { (active ?? opening)?.duration ?? 0 }

    func returnFromViewer(_ key: String) {
        returningKey = key
    }

    private func observe(_ track: Track) {
        active = track
        let end: () -> Void = { [weak self, weak track] in
            guard let self, self.active === track else { return }
            self.stop()
        }
        track.local.onNaturalEnd = end
        track.remote.onNaturalEnd = end
        selected = track.key
    }

    func seekLocal(_ key: String, to seconds: Double) {
        guard let active, active.key == key, active.local.canResume else { return }
        active.local.setCurrentTime(seconds)
        objectWillChange.send()
    }

    /// Dragging while the signed URL is loading updates the cue without
    /// cancelling the request or issuing a new one on every movement.
    func playFeedRecording(_ key: String, from seconds: Double, resolve: @escaping @MainActor () async -> URL?) {
        if pending == key {
            requestedStart = seconds
        } else if let active, active.key == key, active.remote.canResume {
            active.remote.setCurrentTime(seconds)
            if !active.playing { active.remote.play() }
            objectWillChange.send()
        } else {
            toggle(key, from: seconds, resolve: resolve)
        }
    }

    func toggle(_ key: String, from start: Double = 0, resolve: @escaping @MainActor () async -> URL?) {
        if pending == key { stop(); return }
        if let active, active.key == key {
            if active.playing {
                active.local.pause()
                active.remote.pause()
            } else if active.remote.canResume {
                active.remote.play()
            } else {
                active.local.resume()
            }
            objectWillChange.send()
            return
        }
        stop()
        requestedStart = start
        pending = key
        request = Task { [weak self] in
            let url = await resolve()
            guard !Task.isCancelled, let self, self.pending == key else { return }
            self.pending = nil
            self.request = nil
            guard let url else { self.failed = key; return }
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.playback, mode: .default, options: [.allowBluetoothA2DP, .allowAirPlay])
            try? session.setActive(true)
            let track = Track(key, local: AudioPlayerController(), remote: RemoteAudioPlayerController())
            self.observe(track)
            if url.isFileURL {
                track.local.play(url: url, rate: .default, from: self.requestedStart)
            } else {
                track.remote.prepare(url: url)
                if self.requestedStart > 0 { track.remote.setCurrentTime(self.requestedStart) }
                track.remote.play()
            }
            if !track.playing { self.stop(); self.failed = key }
        }
    }

    func checkForFailure() {
        guard let track = active, track.remote.failed else { return }
        stop()
        failed = track.key
    }

    func stop() {
        request?.cancel()
        request = nil
        pending = nil
        failed = nil
        guard let active else { return }
        active.stop()
        self.active = nil
        selected = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    func openViewer(_ key: String) {
        returningKey = nil
        opening = nil
        if let active, active.key == key {
            // Release row ownership before the cover hides the detail view.
            opening = active
            self.active = nil
            selected = nil
        }
        stop()
    }

    fileprivate func track(for key: String?) -> Track? {
        opening?.key == key ? opening : nil
    }

    fileprivate func returnToEntry(key: String, local: AudioPlayerController, remote: RemoteAudioPlayerController) {
        opening = nil
        returningKey = nil
        let track = Track(key, local: local, remote: remote)
        if track.playing || track.seconds > 0 {
            observe(track)
            if track.playing { return }
        }
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }
}

private struct AudioPage: View {
    let url: URL
    @Environment(\.recordingLoops) private var recordingLoops
    @Environment(\.pauseForAudioEditor) private var pauseForAudioEditor
    @Binding var isAnyPlayerActive: Bool
    @Binding var playbackRate: PlaybackRate
    @Binding var onRequestStopAll: Bool
    let displayTitle: String?
    let listeningMode: AudioListeningMode?
    let preview: RecordingWaveform?
    var onFailure: (() -> Void)? = nil
    let detailKey: String?
    @Environment(\.entryAudio) private var entryAudio
    @StateObject var audioController: AudioPlayerController
    @StateObject var remoteController: RemoteAudioPlayerController
    @State private var waveform: RecordingWaveform?
    @State private var passage = AudioPassage()
    @Environment(\.colorScheme) private var scheme

    // Waveform ring buffer
    @State private var waveformSamples: [CGFloat] = Array(repeating: 0.1, count: 120)
    @State private var waveformWriteIndex: Int = 0
    @State private var waveformHasWrapped: Bool = false
    @State private var waveformTimer: Timer?

    // New state for scrubbing and playback progress
    @State private var audioDuration: TimeInterval = 0
    @State private var legacyDuration: TimeInterval?
    @State private var audioCurrentTime: TimeInterval = 0
    @State private var wasPlayingBeforeScrub: Bool = false
    @State private var isScrubbing: Bool = false

    @State private var isMuted: Bool = false
    @State private var lastVolume: Float = 1.0


    private var isRemoteURL: Bool {
        let s = url.scheme?.lowercased()
        return s == "http" || s == "https"
    }

    private var isPlaybackPlaying: Bool { isRemoteURL ? remoteController.isPlaying : audioController.isPlaying }
    private var playbackDuration: TimeInterval { isRemoteURL ? remoteController.duration : audioController.duration }
    private var playbackCurrentTime: TimeInterval { isRemoteURL ? remoteController.currentTime : audioController.currentTime }

    private func stopPlayback() {
        isScrubbing = false
        passage = recordingLoops[url]?.wrappedValue?.suspended(for: audioDuration, legacyDuration: legacyDuration) ?? AudioPassage()
        if isRemoteURL {
            remoteController.stop()
            if listeningMode != nil { remoteController.setCurrentTime(0) }
        } else {
            audioController.stop()
        }
        audioController.passage = nil
    }

    private func setPlaybackTime(_ time: TimeInterval) {
        if isRemoteURL {
            remoteController.setCurrentTime(time)
        } else {
            audioController.setCurrentTime(time)
        }
    }


    private func speedMenu(width: CGFloat? = nil) -> some View {
        PlaybackSpeedMenu(rate: $playbackRate, url: url, pillWidth: width)
    }

    var body: some View {
        Group {
            if let listeningMode {
                ListeningPlayer(
                    waveform: waveform ?? preview,
                    duration: audioDuration,
                    position: audioCurrentTime,
                    playing: isPlaybackPlaying, muted: isMuted,
                    allowsZoom: listeningMode.usesLocalPlayer(for: url),
                    allowsLoop: listeningMode.allowsLoop(for: url),
                    passage: Binding(get: { passage }, set: { updated in
                        // Write only user changes. Paging away and tearing down
                        // the player are not user requests to clear a passage.
                        if !updated.movingMarker && (passage.movingMarker || passage.range != updated.range) {
                            recordingLoops[url]?.wrappedValue = RecordingLoop(updated, duration: audioDuration)
                        }
                        passage = updated
                    }),
                    togglePlayback: togglePlayback, toggleMute: toggleMute, jump: jump,
                    scrub: scrub, activate: activatePassage,
                    speed: { speedMenu(width: $0) },
                    route: RoutePickerView(audioTint: ListeningStyle.slate(scheme))
                )
                .task(id: url) { await loadRecording() }
            } else {
                standardPlayer
            }
        }
        .contentShape(Rectangle())
        .onAppear {
            if entryAudio?.track(for: detailKey) != nil {
                audioCurrentTime = playbackCurrentTime
                audioDuration = playbackDuration
                isAnyPlayerActive = isPlaybackPlaying
            }
            audioController.onNaturalEnd = {
                handleNaturalEnd()
            }
            remoteController.onNaturalEnd = {
                handleNaturalEnd()
            }
        }
        .onChange(of: pauseForAudioEditor) { _, editing in
            if editing && isPlaybackPlaying { togglePlayback() }
        }
        .onChange(of: passage) { _, selection in
            guard !selection.movingMarker else { return }
            let range = selection.repeatingRange
            audioController.passage = range
            if let range, !range.contains(audioCurrentTime) {
                audioCurrentTime = range.lowerBound
                setPlaybackTime(audioCurrentTime)
            }
        }
        .onChange(of: onRequestStopAll) { _, _ in
            stopPlayback()
            audioCurrentTime = 0
            stopWaveform()
            resetWaveformToStart()
            isAnyPlayerActive = false
        }
        .onChange(of: playbackRate) { _, newRate in
            audioController.rate = newRate
            remoteController.rate = newRate
        }
        .onDisappear {
            audioController.onNaturalEnd = nil
            remoteController.onNaturalEnd = nil
            if let detailKey, let entryAudio, entryAudio.returningKey == detailKey {
                // Loop, mute and rate belong to the full viewer. Never unmute a
                // playing track as an incidental effect of pressing Back.
                if isMuted { audioController.pause(); remoteController.pause() }
                audioController.rate = .default
                audioController.passage = nil
                remoteController.rate = .default
                audioController.volume = 1
                remoteController.volume = 1
                entryAudio.returnToEntry(key: detailKey, local: audioController, remote: remoteController)
            } else {
                stopPlayback()
            }
            audioCurrentTime = 0
            stopWaveform()
            resetWaveformToStart()
            isAnyPlayerActive = false
        }
        .task(id: isPlaybackPlaying) {
            guard isPlaybackPlaying else { return }
            let refresh: Duration = listeningMode != nil && !isRemoteURL ? .milliseconds(33) : .milliseconds(100)
            while !Task.isCancelled {
                if !isScrubbing {
                    let dur = playbackDuration
                    if dur.isFinite && dur > 0 { audioDuration = dur }
                    let t = playbackCurrentTime
                    if t.isFinite { audioCurrentTime = max(0, t) }
                }
                try? await Task.sleep(for: refresh)
            }
        }
    }


    private func loadRecording() async {
        waveform = nil
        if isRemoteURL {
            audioDuration = preview?.duration ?? 0
            return
        }
        guard let file = resolveAudioURL(url) else { return }
        let timeline = await RecordingTimeline.load(file, saved: recordingLoops[url]?.wrappedValue)
        guard !Task.isCancelled else { return }
        legacyDuration = timeline.legacyDuration
        if timeline.duration > 0 { audioDuration = timeline.duration }
        if !passage.isOpen, let restored = recordingLoops[url]?.wrappedValue?.suspended(
            for: audioDuration, legacyDuration: timeline.legacyDuration) {
            passage = restored
        }
        let result = try? await RecordingWaveform.local(url: file, duration: audioDuration)
        guard !Task.isCancelled else { return }
        waveform = result
        if audioDuration == 0 { audioDuration = result?.duration ?? 0 }
    }

    private func togglePlayback() {
        if isPlaybackPlaying {
            if isRemoteURL { remoteController.pause() } else { audioController.pause() }
            if playbackCurrentTime.isFinite { audioCurrentTime = max(0, playbackCurrentTime) }
            stopWaveform()
        } else {
            let target = passage.playbackPosition(audioCurrentTime >= audioDuration ? 0 : audioCurrentTime)
            if isRemoteURL {
                if entryAudio != nil && remoteController.canResume {
                    remoteController.rate = playbackRate
                    remoteController.play()
                } else {
                    if listeningMode != nil && !remoteController.canResume {
                        remoteController.prepare(url: url)
                        if target > 0 { remoteController.setCurrentTime(target) }
                        remoteController.volume = isMuted ? 0 : 1
                    }
                    remoteController.toggle(url: url, rate: playbackRate)
                }
            } else if audioController.canResume {
                if target != audioCurrentTime || target == 0 { audioController.setCurrentTime(target) }
                audioController.resume()
            } else {
                guard let file = resolveAudioURL(url) else { return }
                audioController.play(url: file, rate: playbackRate,
                                     from: listeningMode == nil ? 0 : target, muted: listeningMode != nil && isMuted)
            }
            if playbackDuration.isFinite, playbackDuration > 0 { audioDuration = playbackDuration }
            if listeningMode == nil { startWaveform() }
        }
        isAnyPlayerActive = isPlaybackPlaying
    }

    // Preview the position continuously, but issue just one seek on release.
    private func scrub(to seconds: Double, finished: Bool) {
        if !isScrubbing {
            isScrubbing = true
            wasPlayingBeforeScrub = isPlaybackPlaying
            if wasPlayingBeforeScrub {
                if isRemoteURL { remoteController.pause() } else { audioController.pause() }
            }
        }
        audioCurrentTime = seconds
        guard finished else { return }
        isScrubbing = false
        audioCurrentTime = passage.playbackPosition(seconds)
        setPlaybackTime(audioCurrentTime)
        if wasPlayingBeforeScrub { togglePlayback() }
    }

    private func activatePassage() {
        guard let range = passage.repeatingRange else { return }
        audioController.passage = range
        audioCurrentTime = range.lowerBound
        setPlaybackTime(audioCurrentTime)
        if !isPlaybackPlaying { togglePlayback() }
    }

    private var standardPlayer: some View {
        VStack(spacing: 16) {

            Text(displayTitle ?? url.deletingPathExtension().lastPathComponent)
                .font(.callout)
                .foregroundStyle(Theme.Colors.secondaryText)
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.horizontal, Theme.Spacing.l)

            AttachmentWaveformView(
                samples: renderBars(),
                isPlaying: isPlaybackPlaying
            )
            .frame(height: 60)
            .padding(.horizontal, Theme.Spacing.l)
            .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                VStack(spacing: 8) {
                    Slider(
                        value: Binding(
                            get: {
                                let maxV = audioDuration > 0 ? audioDuration : max(audioCurrentTime, 1)
                                return min(max(audioCurrentTime, 0), maxV)
                            },
                            set: { newValue in
                                let maxV = audioDuration > 0 ? audioDuration : max(audioCurrentTime, 1)
                                let clamped = max(0, min(newValue, maxV))
                                audioCurrentTime = clamped
                                setPlaybackTime(clamped)
                            }
                        ),
                        in: 0...(audioDuration > 0 ? audioDuration : max(audioCurrentTime, 1)),
                        onEditingChanged: { began in
                            if began {
                                wasPlayingBeforeScrub = isPlaybackPlaying
                                isScrubbing = true
                                stopWaveform()
                            } else {
                                isScrubbing = false
                                resetWaveformToStart()
                                if wasPlayingBeforeScrub {
                                    startWaveform()
                                }
                            }
                        }
                    )
                    .tint(Theme.Colors.accent)
                    // C-67: unlabelled, this announced only "Slider".
                    .accessibilityLabel(PlaybackAccessibility.scrubLabel)
                    .accessibilityValue(PlaybackAccessibility.scrubValue(elapsed: audioCurrentTime, duration: audioDuration))
                }

                ZStack {
                    HStack {
                        mediaControlButton(action: { toggleMute() }) {
                            Image(systemName: isMuted ? "speaker.slash" : "speaker.wave.2.fill")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Theme.Colors.secondaryText)
                        }
                        .accessibilityLabel(isMuted ? "Unmute" : "Mute")

                        Spacer(minLength: 0)

                        routePickerControl()
                    }

                    HStack(spacing: 16) {
                        mediaControlButton(action: { jump(by: -10) }) {
                            Image(systemName: "gobackward.10")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Theme.Colors.secondaryText)
                        }
                        .accessibilityLabel("Skip back 10 seconds")

                        mediaControlButton(action: togglePlayback) {
                            Image(systemName: isPlaybackPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Theme.Colors.secondaryText)
                        }
                        .accessibilityLabel(isPlaybackPlaying ? "Pause" : "Play")

                        mediaControlButton(action: { jump(by: 10) }) {
                            Image(systemName: "goforward.10")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Theme.Colors.secondaryText)
                        }
                        .accessibilityLabel("Skip forward 10 seconds")

                        speedMenu()
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 64)
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.bottom, Theme.Spacing.l)
            }
        }
    }

    @ViewBuilder
    private func mediaControlButton<Label: View>(action: @escaping () -> Void, @ViewBuilder label: () -> Label) -> some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(.thinMaterial)
                    .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                label()
            }
            .frame(width: 40, height: 40)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func routePickerControl() -> some View {
        ZStack {
            Circle()
                .fill(.thinMaterial)
                .shadow(color: .black.opacity(0.15), radius: 2, y: 1)

            RoutePickerView()
                .frame(width: 20, height: 20)
        }
        .frame(width: 40, height: 40)
        .contentShape(Circle())
    }

    private func resolveAudioURL(_ src: URL) -> URL? {
        let fm = FileManager.default
        if fm.fileExists(atPath: src.path) { return src }
        let filename = src.lastPathComponent
        let dirs: [URL] = [
            fm.urls(for: .documentDirectory, in: .userDomainMask).first!,
            fm.urls(for: .cachesDirectory, in: .userDomainMask).first!,
            fm.urls(for: .libraryDirectory, in: .userDomainMask).first!,
            fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!,
            fm.temporaryDirectory
        ]
        for base in dirs {
            let candidate = base.appendingPathComponent(filename)
            if fm.fileExists(atPath: candidate.path) { return candidate }
        }
        return nil
    }

    private func resetWaveformToStart() {
        waveformSamples = Array(repeating: 0.1, count: waveformSamples.count)
        waveformWriteIndex = 0
        waveformHasWrapped = false
    }
private func toggleMute() {
    if isMuted {
        let restore = lastVolume > 0.0001 ? lastVolume : 1.0
        audioController.volume = restore
        remoteController.volume = restore
        isMuted = false
    } else {
        let current = isRemoteURL ? remoteController.volume : audioController.volume
        let candidate = current > 0.0001 ? current : (lastVolume > 0.0001 ? lastVolume : 1.0)
        lastVolume = candidate
        audioController.volume = 0
        remoteController.volume = 0
        isMuted = true
    }
}

private func jump(by seconds: TimeInterval) {
    guard audioDuration > 0 else { return }
    let wasPlaying = isPlaybackPlaying
    let target = passage.playbackPosition(max(0, min(audioCurrentTime + seconds, audioDuration)))
    audioCurrentTime = target
    setPlaybackTime(target)
    guard listeningMode == nil else { return }

    resetWaveformToStart()
    if wasPlaying {
        stopWaveform()
        startWaveform()
    }
}


    private func handleNaturalEnd() {
        // Natural completion resets to start (manual pause does NOT).
        stopWaveform()
        setPlaybackTime(0)
        audioCurrentTime = 0
        resetWaveformToStart()
        isAnyPlayerActive = false
    }

    // MARK: Waveform helpers

    private func startWaveform() {
        stopWaveform()
        waveformTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { _ in
            MainActor.assumeIsolated {
                if isRemoteURL {
                    writeWaveformSample(remoteWaveformLevel(at: playbackCurrentTime))
                } else {
                    audioController.sampleLevel()
                    writeWaveformSample(audioController.currentLevel)
                }
                if !isScrubbing {
                    let dur = playbackDuration
                    if dur.isFinite && dur > 0 { audioDuration = dur }
                    audioCurrentTime = playbackCurrentTime
                }
            }
        }
        if let waveformTimer {
            RunLoop.main.add(waveformTimer, forMode: .common)
        }
    }

    private func remoteWaveformLevel(at phase: TimeInterval) -> Float {
        let p = max(0, phase)
        let a = (sin(p * 5.2) + 1) * 0.5
        let b = (sin(p * 8.7 + 1.1) + 1) * 0.5
        let c = (sin(p * 13.3 + 2.4) + 1) * 0.5
        let mixed = (a * 0.5) + (b * 0.3) + (c * 0.2)
        return Float(max(0.08, min(0.95, mixed)))
    }

    private func stopWaveform() {
        waveformTimer?.invalidate()
        waveformTimer = nil
    }

    private func writeWaveformSample(_ value: Float) {
        let clamped = CGFloat(max(0, min(1, value)))
        waveformSamples[waveformWriteIndex] = clamped
        waveformWriteIndex += 1
        if waveformWriteIndex >= waveformSamples.count {
            waveformWriteIndex = 0
            waveformHasWrapped = true
        }
    }

    private func renderBars() -> [CGFloat] {
        guard !waveformSamples.isEmpty else { return [] }
        if waveformHasWrapped {
            let head = waveformSamples[waveformWriteIndex..<waveformSamples.count]
            let tail = waveformSamples[0..<waveformWriteIndex]
            return Array(head + tail)
        } else {
            return waveformSamples
        }
    }

    
}

/// MARK: - Waveform view

private struct AttachmentWaveformView: View {
    let samples: [CGFloat]
    let isPlaying: Bool

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let count = max(samples.count, 1)

            // Bars now tile the width with no gaps.
            let barWidth = max(width / CGFloat(count), 1)

            HStack(alignment: .center, spacing: 0) {
                ForEach(samples.indices, id: \.self) { i in
                    let s = samples[i]
                    Capsule()
                        .frame(
                            width: barWidth,
                            height: max(height * boosted(s), 2)
                        )
                        .foregroundStyle(color)
                }
            }
        }
    }

    private func boosted(_ s: CGFloat) -> CGFloat {
        let minHeight: CGFloat = 0.015
        let boosted = (exp(s * 3) - 1) / (exp(3) - 1)
        return max(minHeight, boosted)
    }

    private var color: Color {
        isPlaying
        ? Theme.Colors.primaryAction.opacity(0.45)
        : Theme.Colors.secondaryText.opacity(0.35)
    }
}
#if canImport(UIKit)
private struct ActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) { }
}
#endif

// MARK: - Helpers
private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

