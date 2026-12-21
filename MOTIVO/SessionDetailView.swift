// CHANGE-ID: 20260716_M8C_ConnectedSessionAttachmentSharing_SDV
// SCOPE: Enable Connected destinations for owner-opened saved-session attachments without changing attachment resolution, session persistence, privacy, playback or viewer behaviour.
// SEARCH-TOKEN: 20260716_M8C_ConnectedSessionAttachmentSharing_SDV
//
// CHANGE-ID: 20260610_1430_PDFPhase2A
// SCOPE: PDF Scores Phase 2A — metadata-only PDF page selection; staged-to-persisted UUID migration; selected-page viewer routing and display labels.
// SEARCH-TOKEN: 20260610_1430-PDF-PAGE-SELECTION
// CHANGE-ID: 20260609_201500_SDV_PDFTitleEditing
// SCOPE: SessionDetailView — allow persisted PDF score title editing via AttachmentViewer rename flow.
// SEARCH-TOKEN: 20260609_201500_SDV_PDFTitleEditing
// CHANGE-ID: 20260607_1115_AttachmentDisplayName
// SCOPE: Attachment display names for imported PDFs/files; persist optional Attachment.displayName and use it in SessionDetailView.
// SEARCH-TOKEN: 20260607_1115-ATTACHMENT-DISPLAY-NAME
// CHANGE-ID: 20260518_111500_SDV_ThreadChipMicroParity
// SCOPE: Visual-only — align SDV Thought thread chip typography with existing SDV session metadata chip; no layout, card, backend, or navigation changes.
// SEARCH-TOKEN: 20260518_111500_SDV_ThreadChipMicroParity
// CHANGE-ID: 20260517_202400_SDV_FinalVisualPolish
// SCOPE: Visual-only — reduce Focus card vertical mass, tighten editorial metadata stack spacing, and add slight Notes bottom breathing room. Preserve tint, actions, media, routing, and behaviour.
// SEARCH-TOKEN: 20260517_202400_SDV_FinalVisualPolish
// CHANGE-ID: 20260517_201900_SDV_CalibratedSemanticEmphasis
// SCOPE: Visual-only — calibrate SDV instrument/activity semantic tint emphasis while preserving editorial metadata structure and stabilized thread tint behaviour.
// SEARCH-TOKEN: 20260517_200400_SDV_StrongSemanticTintAnchor
// CHANGE-ID: 20260505_174500_SessionDetailView_SaveHint
// SCOPE: Add one-time inline Save helper above existing heart action rows only; no save/backend/layout behaviour changes.
// SEARCH-TOKEN: 20260505_174500_SessionDetailView_SaveHint
// CHANGE-ID: 20260424_124500_SDV_ActivityTintCardRouting
// SCOPE: Owner-only activity tint now routes to the activity description card when that card contains the visible activity label; instrument tint behaviour unchanged.
// SEARCH-TOKEN: 20260424_124500_SDV_ActivityTintCardRouting

// CHANGE-ID: 20260421_184800_SDV_ResolvedMetaTint
// SCOPE: Owner-only visual tint on the existing SessionDetailView metadata card now routes through shared resolved tint (instrument/activity/off). No other surfaces changed.
// SEARCH-TOKEN: 20260421_184800_SDV_ResolvedMetaTint

// CHANGE-ID: 20260417_201100_SDV_OwnerInstrumentMetaTint
// SCOPE: Owner-only visual tint on the existing SessionDetailView instrument/meta card; no other surfaces changed.
// SEARCH-TOKEN: 20260417_201100_SDV_OwnerInstrumentMetaTint

// CHANGE-ID: 20260304_204900_SDV_ThreadMetaPill
// SCOPE: Visual-only — render owner-only thread label as subtle capsule in meta line (SessionDetailView).
// SEARCH-TOKEN: 20260304_204900_SDV_ThreadMetaPill

// CHANGE-ID: 20260219_212900_SDV_AAV_TappedSelection_Fix
// SCOPE: Bugfix — SDV attachment tap opens AttachmentViewer on tapped item (first-tap fix) + PRDV-style two-gallery launch
// SEARCH-TOKEN: 20260219_205130_SDV_AAV_TappedSelection

// CHANGE-ID: 20260214_103700_Etudes_ShareTo_SDV_InlineNav
// SCOPE: SessionDetailView: ShareToFollowerSheet_SDV mirrors FollowingList nav (inline title + chevron back) and list background parity. No logic changes.
// SEARCH-TOKEN: 20260214_103700_Etudes_ShareTo_SDV_InlineNav

// CHANGE-ID: 20260213_124500_SharePicker_RecipientParity_SessionDetailView_FixResult
// SCOPE: Share picker recipient rows parity in SessionDetailView (fix resolveAccounts Result handling).
// SEARCH-TOKEN: 20260213_123800_SharePicker_RecipientParity_SessionDetailView

// CHANGE-ID: 20260213_124500_SharePicker_RecipientParity_SessionDetailView_FixResult
// SCOPE: Share picker recipient rows parity in SessionDetailView (fix resolveAccounts Result handling).
// SEARCH-TOKEN: 20260213_070034_PostShares_DuplicateOutcome

// CHANGE-ID: 20260213_124500_SharePicker_RecipientParity_SessionDetailView_FixResult
// SCOPE: Share picker recipient rows parity in SessionDetailView (fix resolveAccounts Result handling).
// SEARCH-TOKEN: 20260212_222413_SDV_CloseStage3_ShareToFollower

////////
//  SessionDetailView.swift
//  MOTIVO
//
//  [ROLLBACK ANCHOR] v7.8 Scope0 — pre-unify (detail view had local label/description logic)
//
//  Scope 0: Route all activity labels/titles/descriptions through SessionActivityHelpers.
//  No behavior changes expected; removes duplicate derivation logic.
//
//  v7.8 Stage 2 — Fix AddEditSessionView initializer call
//  - Replace outdated initializer that passed isPresented / onSaved with current form.
//
// CHANGE-ID: 20260213_124500_SharePicker_RecipientParity_SessionDetailView_FixResult
// SCOPE: Share picker recipient rows parity in SessionDetailView (fix resolveAccounts Result handling).
import SwiftUI
import CoreData
import UIKit
import Combine
import CryptoKit
import AVFoundation
import ImageIO

private func isPrivateAttachment(id: UUID?, url: URL?) -> Bool {
    return AttachmentPrivacy.isPrivate(id: id, url: url)
}

private func togglePrivacy(id: UUID?, url: URL?) {
    AttachmentPrivacy.toggle(id: id, url: url)
}

@MainActor
private func sessionDetailNamespaceUserID(auth: AuthManager) -> String? {
    if BackendEnvironment.shared.isConnected,
       let connected = AttachmentTitlePersistenceKeys.normalize(AuthManager.canonicalBackendUserID()) {
        return connected
    }
    if let local = AttachmentTitlePersistenceKeys.normalize(auth.currentUserID) {
        return local
    }
    if let fallback = AttachmentTitlePersistenceKeys.normalize(PersistenceController.shared.currentUserID) {
        return fallback
    }
    return nil
}

@MainActor
private func loadPersistedTitles(kind: AttachmentTitlePersistenceKeys.Kind, auth: AuthManager) -> [String: String] {
    let defaults = UserDefaults.standard
    let legacyKey = AttachmentTitlePersistenceKeys.legacyKey(for: kind)
    let legacy = (defaults.dictionary(forKey: legacyKey) as? [String: String]) ?? [:]

    guard let userID = sessionDetailNamespaceUserID(auth: auth) else {
        return legacy
    }

    let namespacedKey = AttachmentTitlePersistenceKeys.namespacedKey(for: kind, userID: userID)
    let namespaced = (defaults.dictionary(forKey: namespacedKey) as? [String: String]) ?? [:]

    // Preserve compatibility with older/current save paths that still write the legacy store.
    // Namespaced values win if both exist for the same attachment UUID.
    return legacy.merging(namespaced) { _, namespacedValue in namespacedValue }
}

@MainActor
private func persistedAudioTitle(for attachmentID: UUID, auth: AuthManager) -> String? {
    let raw = loadPersistedTitles(kind: .audio, auth: auth)[attachmentID.uuidString] ?? ""
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.isEmpty ? nil : trimmed
}

@MainActor
private func persistedVideoTitle(for attachmentID: UUID, auth: AuthManager) -> String? {
    let raw = loadPersistedTitles(kind: .video, auth: auth)[attachmentID.uuidString] ?? ""
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.isEmpty ? nil : trimmed
}

/// F: the surface a `SessionDetailView` was opened from.
///
/// Supplied by the TAP SITE, never inferred inside the view — so a new entry
/// point cannot acquire the Feed's identity row by accident, and the Journal
/// cannot lose its header-free layout by a change somewhere else.
enum SessionDetailOrigin: Equatable {
    /// Solo and Connected Journal, and every other non-Feed entry. Header-free
    /// (C-71): the Journal is the member's own local sessions, so showing them
    /// their own name and avatar back is redundant.
    case journal

    /// The Connected Feed. Shows the identity row, matching what
    /// `BackendSessionDetailView` already does for posts that route to it.
    case connectedFeed

    /// Even the author's own post in the Feed is the shared rendition.
    func isOwnJournal(viewerIsOwner: Bool, canViewFeed: Bool) -> Bool {
        self == .journal && (viewerIsOwner || !canViewFeed)
    }
}

struct SessionDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var auth: AuthManager
    @EnvironmentObject private var appModeManager: AppModeManager
    @AppStorage("appSettings_tintMode") private var tintModeRaw: String = Theme.TintMode.auto.rawValue

    @ObservedObject private var commentsStore = CommentsStore.shared
    @ObservedObject private var commentPresence = CommentPresenceStore.shared
    /// F: OBSERVED, not just referenced. The identity row reads the directory
    /// cache, which the Feed hydrates asynchronously — reading
    /// `BackendFeedStore.shared` directly would leave the header showing
    /// whatever was resolved at first render and never update when the name
    /// arrives or changes. `ContentViewRemotePostRowTwin` observes it the same
    /// way for the same reason.
    @ObservedObject private var backendFeedStore: BackendFeedStore = BackendFeedStore.shared

    let session: Session

    /// F: WHERE this detail screen was opened from, supplied by the tap site.
    ///
    /// The identity row is a property of the SURFACE, not of ownership (C-71):
    /// Solo and Connected **Journal** details are header-free, the Connected
    /// **Feed** detail shows it — including for the member's own post, which is
    /// what `BackendSessionDetailView` already does for the posts that route to
    /// it. A local row and a remote row opened from the same Feed must not look
    /// like two different products.
    ///
    /// **Defaulted to `.journal` deliberately**, so a call site that does not
    /// pass an origin keeps today's behaviour and no surface can acquire the
    /// header by accident.
    var origin: SessionDetailOrigin = .journal

    @State private var showEdit = false
    @State private var shouldDismissAfterEditSave = false
    @State private var editWasPresented: Bool = false
    @State private var previewURL: URL?
    @State private var isShowingPreview = false
    
    @State private var viewerRequest: SDVAttachmentViewerRequest? = nil
    @State private var isCommentsPresented: Bool = false
    @State private var isShareSheetPresented: Bool = false
    @State private var isSharing: Bool = false
    @State private var errorLine: String? = nil

    private enum ViewerGalleryMode {
        case visual
        case audio
        case pdf
    }


    private struct SDVAttachmentViewerRequest: Identifiable {
        let id: UUID = UUID()
        let mode: ViewerGalleryMode
        let tappedObjectID: NSManagedObjectID
#if DEBUG && !SYNCTEST
        var scoreInk: ScoreMarkupOverlay?
#endif
    }


    // 9D.2: Effective viewer ID for gating (DEBUG override → AuthManager).
    private var effectiveViewerUserID: String? {
        #if DEBUG
        if let override = UserDefaults.standard.string(forKey: "Debug.currentUserIDOverride"),
           !override.isEmpty {
            return override.lowercased()
        }
        #endif
        return auth.currentUserID?.lowercased()
    }

    private var viewerIsOwner: Bool {
        guard let viewer = effectiveViewerUserID,
              let owner = session.ownerUserID?.lowercased() else { return false }
        return viewer == owner
    }

    private var ownJournal: Bool {
        origin.isOwnJournal(viewerIsOwner: viewerIsOwner, canViewFeed: appModeManager.canViewFeed)
    }

    // MARK: - F: Connected Feed identity row

    /// F: the owner's directory row, looked up by the CANONICAL BACKEND id.
    ///
    /// **`session.ownerUserID` is a LOCAL Apple id** — `adoptOwnerlessLocalSessions
    /// IfNeeded` stamps it from `credential.user` — while `directoryAccountsByUserID`
    /// is keyed by the BACKEND uuid. Looking the owner up by the session's own
    /// value would therefore always miss. `ContentViewSessionRow` already resolves
    /// it this way; this mirrors it rather than inventing a second rule.
    ///
    /// This is a LOOKUP in an already-resolved cache, never a fetch: the Feed
    /// populates it (`BackendShim` resolves feed authors), and a detail screen
    /// must not issue directory traffic of its own.
    private func directoryAccountForFeedHeader() -> DirectoryAccount? {
        let key: String
        if viewerIsOwner {
            key = (auth.backendUserID ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            key = (session.ownerUserID ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        guard !key.isEmpty else { return nil }
        return backendFeedStore.directoryAccountsByUserID[key]
            ?? backendFeedStore.directoryAccountsByUserID[key.lowercased()]
    }

    /// F: whether the Connected Feed identity row is shown. PURE, and it is the
    /// expression the body actually evaluates — so a test of this is a test of
    /// the rendering rule, not a restatement of it.
    ///
    /// Both terms are load-bearing. `origin` alone would strand an identity row
    /// on a Solo surface if Connected ended while the screen was open;
    /// `canViewFeed` alone would put one on every Journal detail.
    static func showsFeedIdentityHeader(origin: SessionDetailOrigin,
                                        canViewFeed: Bool) -> Bool {
        origin == .connectedFeed && canViewFeed
    }

    /// The local Core Data profile name, which is what the Feed CARD shows for
    /// the owner. Owner-only by construction: it is this device's profile, so a
    /// non-owner row must never reach it.
    private func localProfileNameForOwner() -> String? {
        guard viewerIsOwner else { return nil }
        let req: NSFetchRequest<Profile> = Profile.fetchRequest()
        req.fetchLimit = 1
        guard let p = try? viewContext.fetch(req).first,
              let raw = p.name else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// N's precedence, SHARED rather than duplicated, so the Feed's two detail
    /// screens cannot drift apart: published directory name first, then the
    /// local fallback, then "You" — and "User" for anyone else.
    private var feedHeaderDisplayName: String {
        BackendSessionDetailView.resolvedDisplayName(
            viewerIsOwner: viewerIsOwner,
            directoryName: directoryAccountForFeedHeader()?.displayName,
            authName: localProfileNameForOwner() ?? auth.displayName)
    }

    /// Owner: the local Études location first (what the card presents), then the
    /// published one. Non-owner: the directory only — a stranger's row must never
    /// show this device's location.
    private var feedHeaderLocation: String {
        if viewerIsOwner {
            let local = ProfileStore.presentedLocation(for: auth.backendUserID)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !local.isEmpty { return local }
        }
        return (directoryAccountForFeedHeader()?.location ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    @ViewBuilder
    private func feedIdentityHeader() -> some View {
        let account = directoryAccountForFeedHeader()
        let name = feedHeaderDisplayName
        let avatarKey = (account?.avatarKey ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        HStack(alignment: .center, spacing: 8) {
            Group {
                // Owner: the local file, exactly as the Feed card resolves it.
                // Non-owner: the shared image cache only — NEVER this device's
                // local avatar, which belongs to the viewer and not to them.
                if viewerIsOwner, let img = ProfileStore.avatarImage(for: session.ownerUserID) {
                    Image(uiImage: img).resizable().scaledToFill()
                } else if !avatarKey.isEmpty,
                          let cached = RemoteAvatarImageCache.get("avatars|\(avatarKey)") {
                    Image(uiImage: cached).resizable().scaledToFill()
                } else {
                    ZStack {
                        Circle().fill(EntryStyle.privacy.opacity(0.11))
                        Text(feedHeaderInitials(from: name))
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(EntryStyle.privacy)
                    }
                }
            }
            .frame(width: 40, height: 40)
            .clipShape(Circle())

            DetailAuthor(name: name, location: feedHeaderLocation)
            Spacer(minLength: 0)
        }
    }

    /// F: initials for the placeholder. Same shape as the Feed's, kept local so
    /// this row does not depend on a private helper in another view.
    private func feedHeaderInitials(from name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "?" }
        let words = trimmed.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        if words.isEmpty { return "?" }
        if words.count == 1 { return String(words[0].prefix(1)).uppercased() }
        let first = words.first?.first.map { String($0).uppercased() } ?? ""
        let last = words.last?.first.map { String($0).uppercased() } ?? ""
        let combo = first + last
        return combo.isEmpty ? "U" : combo
    }

    private var canOpenComments: Bool {
        if viewerIsOwner { return true }
        if let owner = session.ownerUserID {
            return FollowStore.shared.isFollowing(owner)
        }
        return false
    }


    #if DEBUG
    @State private var isDebugPresented: Bool = false
    #endif
    #if DEBUG
    @State private var _debugJSONBuffer: String = ""
    #endif
    #if DEBUG
    @State private var debugTitle: String = "Session Debug"
    @State private var debugSessionRef: Session? = nil
    #endif

    @State private var privacyToken: Int = 0

    // Forces view refresh when attachments of this session change
    @State private var _refreshTick: Int = 0

    // Added state for local saved interaction state
    @State private var isSavedLocal: Bool = false
    @AppStorage("hasSeenSaveHint_v1") private var hasSeenSaveHint: Bool = false
    @State private var showSaveHint: Bool = false
    @State private var saveHintToken = UUID()
    @State private var cachedMetaCardTint: Theme.ResolvedTint = Theme.ResolvedTint(source: .off, instrumentLabel: nil, activityLabel: nil)


    @StateObject private var inlineAudio = DetailAudioPlayback()
    @Environment(\.horizontalSizeClass) private var horizontal

    private var activityDescriptionText: String {
        SessionActivity.description(for: session)
    }

    // Added private computed properties for session UUID and privacy
    private var sessionUUID: UUID? { session.value(forKey: "id") as? UUID }
    private var isPrivatePost: Bool { session.isPublic == false }
    private var showAttachmentPrivacy: Bool { appModeManager.canUseAttachmentPrivacy }
    private var areNotesPrivate: Bool {
        // Only touch KVC if the attribute exists on this entity; otherwise, default to false.
        let entity = session.entity
        if entity.attributesByName.keys.contains("areNotesPrivate") {
            return (session.value(forKey: "areNotesPrivate") as? Bool) == true
        }
        // Attribute not present in this store/model version → treat notes as public.
        return false
    }

    // Stable session ID for comments. Prefer real UUID if present; otherwise derive from Core Data objectID.
    private var sessionIDForComments: UUID? {
        if let real = sessionUUID { return real }
        #if canImport(CoreData)
        let uri = session.objectID.uriRepresentation().absoluteString
        return stableUUID(from: uri)
        #else
        return nil
        #endif
    }

    private var commentsCount: Int {
        guard let id = sessionIDForComments else { return 0 }
        return commentsStore.comments(for: id).count
    }

    var hasComments: Bool {
        guard let id = sessionIDForComments else { return false }
        if auth.isConnected {
            return commentPresence.hasComments(postID: id)
        }
        return commentsCount > 0
    }

    private func stableUUID(from string: String) -> UUID {
        let digest = SHA256.hash(data: Data(string.utf8))
        let bytes = Array(digest)
        let uuid = UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3],
            bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11],
            bytes[12], bytes[13], bytes[14], bytes[15]
        ))
        return uuid
    }

    // Added helper to build share text
    private func shareText() -> String {
        let title = SessionActivity.headerTitle(for: session)
        return "Check out my session: \(title) — via Études"
    }


    // Type-erased wrappers to help Xcode's type-checker on large view trees.
    private func mainContentErased() -> AnyView {
        AnyView(mainContent())
    }

    #if DEBUG
    private func debugSheetErased() -> AnyView {
        AnyView(NavigationStack {
                DebugViewerView(title: debugTitle, jsonString: $_debugJSONBuffer)
                    .onAppear {
                        guard let s = debugSessionRef else {
                            _debugJSONBuffer = "{\"error\":\"unavailable\"}"
                            return
                        }
                        DispatchQueue.main.async {
                            let json = DebugDump.dump(session: s)
                            NSLog("[DebugViewer] session dump = %@", json)
                            _debugJSONBuffer = json
                        }
                    }
            })
    }
    #endif

    private func attachmentViewerSheetErased(_ req: SDVAttachmentViewerRequest) -> AnyView {
        AnyView(attachmentViewerSheet(req))
    }

    // Extracted sheet content (kept identical) so it can be type-erased for compiler performance.
    private func attachmentViewerSheet(_ req: SDVAttachmentViewerRequest) -> some View {

            // Build URLs from the same source-of-truth order as thumbnails (mirrors PRDV two-gallery behaviour)
            let split = splitAttachments()
            let images = split.images
            let videos = split.videos
            let others = split.others

            let audioAttachments: [Attachment] = others.filter { ($0.kind ?? "") == "audio" }

            let imagePairs: [(Attachment, URL)] = images.compactMap { a in
                guard let u = resolveAttachmentURL(from: a.value(forKey: "fileURL") as? String) else { return nil }
                return (a, u)
            }
            let videoPairs: [(Attachment, URL)] = videos.compactMap { a in
                guard let u = resolveAttachmentURL(from: a.value(forKey: "fileURL") as? String) else { return nil }
                return (a, u)
            }
            let audioPairs: [(Attachment, URL)] = audioAttachments.compactMap { a in
                guard let u = resolveAttachmentURL(from: a.value(forKey: "fileURL") as? String) else { return nil }
                return (a, u)
            }
            let pdfPairs: [(Attachment, URL)] = others.compactMap { a in
                guard (a.kind ?? "") == "pdf",
                      let u = resolveAttachmentURL(from: a.value(forKey: "fileURL") as? String) else { return nil }
                return (a, u)
            }

            let imageURLs: [URL] = imagePairs.map { $0.1 }
            let videoURLs: [URL] = videoPairs.map { $0.1 }
            let audioURLs: [URL] = audioPairs.map { $0.1 }
            var loops: [URL: Binding<RecordingLoop?>] = [:]
            if origin == .journal && (viewerIsOwner || !appModeManager.canViewFeed) {
                for (clip, url) in audioPairs {
                    if let id = clip.id, loops[url] == nil || clip.objectID == req.tappedObjectID {
                        loops[url] = RecordingLoop.binding(for: id)
                    }
                }
            }
            let pdfURLs: [URL] = pdfPairs.map { $0.1 }

            let tappedID = req.tappedObjectID

            // PRDV-style: visual gallery = images then videos; audio gallery = audio only.
            let mode: ViewerGalleryMode = req.mode

        let startIndex: Int = {
            switch mode {
            case .audio:
                return audioPairs.firstIndex(where: { $0.0.objectID == tappedID }) ?? 0
            case .visual:
                if let i = imagePairs.firstIndex(where: { $0.0.objectID == tappedID }) { return i }
                if let v = videoPairs.firstIndex(where: { $0.0.objectID == tappedID }) { return imagePairs.count + v }
                return 0
            case .pdf:
                return 0
            }
            }()

            let finalImageURLs: [URL]
            let finalVideoURLs: [URL]
            let finalAudioURLs: [URL]
            let finalPdfURLs: [URL]
            switch mode {
            case .audio:
                finalImageURLs = []
                finalVideoURLs = []
                finalAudioURLs = audioURLs
                finalPdfURLs = []
            case .visual:
                finalImageURLs = imageURLs
                finalVideoURLs = videoURLs
                finalAudioURLs = []
                finalPdfURLs = []
            case .pdf:
                finalImageURLs = []
                finalVideoURLs = []
                finalAudioURLs = []
                if let selected = pdfPairs.first(where: { $0.0.objectID == tappedID })?.1 {
                    finalPdfURLs = [selected]
                } else if let first = pdfURLs.first {
                    finalPdfURLs = [first]
                } else {
                    finalPdfURLs = []
                }
            }

            let shouldShowAttachmentPrivacy = showAttachmentPrivacy

return AttachmentViewerView(
                imageURLs: finalImageURLs,
                startIndex: startIndex,
                videoURLs: finalVideoURLs,
                audioURLs: finalAudioURLs,
                pdfURLs: finalPdfURLs,
                pdfSelectedPagesForURL: { url in
#if DEBUG && !SYNCTEST
                    if req.scoreInk != nil,
                       let tapped = pdfPairs.first(where: { $0.0.objectID == tappedID && $0.1 == url }) {
                        return tapped.0.id.flatMap { PDFSelectedPagesStore.pages(for: $0) }
                    }
#endif
                    let set = (session.attachments as? Set<Attachment>) ?? []
                    if let match = set.first(where: { att in
                        guard let stored = att.value(forKey: "fileURL") as? String else { return false }
                        return resolveAttachmentURL(from: stored) == url
                    }), let attID = match.value(forKey: "id") as? UUID {
                        return PDFSelectedPagesStore.pages(for: attID)
                    }
                    return nil
                },
                onDelete: { url in
                    // Attempt to find the matching Attachment in this session by resolving stored fileURL strings
                    let set = (session.attachments as? Set<Attachment>) ?? []
                    if let match = set.first(where: { att in
                        guard let stored = att.value(forKey: "fileURL") as? String else { return false }
                        return resolveAttachmentURL(from: stored) == url
                    }) {
                        viewContext.delete(match)
                        do { try viewContext.save() } catch { print("Attachment delete error: \(error)") }
                    } else {
                        print("[AttachmentViewer] No matching attachment found for URL: \(url)")
                    }
                },
                automaticTitleForURL: { url in
                    guard origin == .journal, viewerIsOwner || !appModeManager.canViewFeed,
                          let id = videoPairs.first(where: { $0.1 == url })?.0.id else { return nil }
                    return RecordingAutoTitles.title(for: id)
                },
                titleForURL: { url, kind in
                    switch kind {
                    case .audio:
                        // Resolve the attachment by matching resolved fileURL strings as SDV already does elsewhere
                        let set = (session.attachments as? Set<Attachment>) ?? []
                        if let match = set.first(where: { att in
                            guard let stored = att.value(forKey: "fileURL") as? String else { return false }
                            return resolveAttachmentURL(from: stored) == url
                        }), let attID = match.value(forKey: "id") as? UUID {
                            if let persisted = persistedAudioTitle(for: attID, auth: auth) {
                                return persisted
                            }
                        }
                        // Fallback to existing behavior: use filename stem
                        let stem = url.deletingPathExtension().lastPathComponent
                        let trimmed = stem.trimmingCharacters(in: .whitespacesAndNewlines)
                        return trimmed.isEmpty ? nil : trimmed
                    case .video:
                        let set = (session.attachments as? Set<Attachment>) ?? []
                        if let match = set.first(where: { att in
                            guard let stored = att.value(forKey: "fileURL") as? String else { return false }
                            return resolveAttachmentURL(from: stored) == url
                        }), let attID = match.value(forKey: "id") as? UUID {
                            return persistedVideoTitle(for: attID, auth: auth)
                        }
                        return nil
                    case .pdf:
                        let set = (session.attachments as? Set<Attachment>) ?? []
                        if let match = set.first(where: { att in
                            guard let stored = att.value(forKey: "fileURL") as? String else { return false }
                            return resolveAttachmentURL(from: stored) == url
                        }) {
                            if let storedDisplayName = match.value(forKey: "displayName") as? String {
                                let trimmedDisplayName = storedDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
                                if !trimmedDisplayName.isEmpty { return trimmedDisplayName }
                            }
                        }
                        let filename = url.lastPathComponent.trimmingCharacters(in: .whitespacesAndNewlines)
                        return filename.isEmpty ? "PDF Document" : filename
                    case .image, .file:
                        return nil
                    }
                },
                onRename: { url, newTitle, kind in
                    if kind == .pdf {
                        let set = (session.attachments as? Set<Attachment>) ?? []
                        if let match = set.first(where: { att in
                            guard let stored = att.value(forKey: "fileURL") as? String else { return false }
                            return resolveAttachmentURL(from: stored) == url
                        }) {
                            let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                            if trimmed.isEmpty {
                                match.setValue(nil, forKey: "displayName")
                            } else {
                                match.setValue(trimmed, forKey: "displayName")
                            }
                            do { try viewContext.save() } catch { print("PDF title save error:", error) }
                            _refreshTick &+= 1
                        }
                        return
                    }
                    // C-47 — audio AND video persist, with or without a
                    // Connected identity. Audio used to return here, after the
                    // viewer had already shown the new title; video wrote only
                    // to a per-identity store that was absent for a Solo member
                    // and erased by sign-out.
                    guard kind == .audio || kind == .video else { return }
                    // Locate the attachment (match by stem to handle extension
                    // changes); the title is KEYED by its id, never by the stem.
                    let stem = url.deletingPathExtension().lastPathComponent
                    let set = (session.attachments as? Set<Attachment>) ?? []
                    if let match = set.first(where: { att in
                        guard let stored = att.value(forKey: "fileURL") as? String, !stored.isEmpty else { return false }
                        let storedStem = URL(fileURLWithPath: stored).deletingPathExtension().lastPathComponent
                        return storedStem == stem
                    }), let attID = match.value(forKey: "id") as? UUID {
                        AttachmentTitlePersistenceKeys.writeLocalTitle(newTitle,
                                                                       kind: kind == .audio ? .audio : .video,
                                                                       attachmentID: attID)
                        _refreshTick &+= 1
                    }
                },
                onFavourite: { url in
                    let set = (session.attachments as? Set<Attachment>) ?? []
                    if let match = set.first(where: { att in
                        guard let stored = att.value(forKey: "fileURL") as? String else { return false }
                        return resolveAttachmentURL(from: stored) == url
                    }) {
                        // Ensure only one favourite
                        for att in set { att.setValue(att == match, forKey: "isThumbnail") }
                        do { try viewContext.save() } catch { print("Favourite save error:", error) }
                    } else {
                        print("onFavourite: attachment not found for", url)
                    }
                },
                isFavourite: { url in
                    let set = (session.attachments as? Set<Attachment>) ?? []
                    if let a = set.first(where: { att in
                        guard let stored = att.value(forKey: "fileURL") as? String else { return false }
                        return resolveAttachmentURL(from: stored) == url
                    }) {
                        return (a.value(forKey: "isThumbnail") as? Bool) == true
                    }
                    return false
                },
                onTogglePrivacy: shouldShowAttachmentPrivacy ? { url in
                    let set = (session.attachments as? Set<Attachment>) ?? []
                    let match = set.first { att in
                        guard let stored = att.value(forKey: "fileURL") as? String else { return false }
                        return resolveAttachmentURL(from: stored) == url
                    }
                    togglePrivacy(id: (match?.value(forKey: "id") as? UUID), url: url)
                    _refreshTick &+= 1
                } : nil,
                isPrivate: shouldShowAttachmentPrivacy ? { url in
                    let set = (session.attachments as? Set<Attachment>) ?? []
                    let match = set.first { att in
                        guard let stored = att.value(forKey: "fileURL") as? String else { return false }
                        return resolveAttachmentURL(from: stored) == url
                    }
                    return isPrivateAttachment(id: (match?.value(forKey: "id") as? UUID), url: url)
                } : nil,
                onReplaceAttachment: { originalURL, newURL, kind in
                    // Match by stable basename (UUID-like) ignoring extension, since replace moves .mov -> .mp4
                    let originalStem = originalURL.deletingPathExtension().lastPathComponent
                    let set = (session.attachments as? Set<Attachment>) ?? []
                    if let match = set.first(where: { att in
                        guard let stored = att.value(forKey: "fileURL") as? String, !stored.isEmpty else { return false }
                        let storedLast = URL(fileURLWithPath: stored).deletingPathExtension().lastPathComponent
                        return storedLast == originalStem
                    }) {
                        match.setValue(newURL.path, forKey: "fileURL")
                        do { try viewContext.save() } catch { print("Replace attachment save error:", error) }
                        _refreshTick &+= 1
                    } else {
                        print("[AttachmentViewer] onReplaceAttachment: attachment not found (stem)", originalStem)
                    }
                },
                onSaveAsNewAttachment: { newURL, kind in
                    // Persist a new Attachment for this session; do not modify or delete the original
                    let finalPath = newURL.path
                    // Map AttachmentKind from viewer callback to storage kind
                    let storageKind: AttachmentKind = kind
                    do {
                        _ = try AttachmentStore.addAttachment(kind: storageKind,
                                                              filePath: finalPath,
                                                              to: session,
                                                              isThumbnail: false,
                                                              ctx: viewContext)
                        try viewContext.save()
                        _refreshTick &+= 1
                    } catch {
                        print("Save-as-new attachment error:", error)
                    }
                },
                isReadOnly: true,
                canShare: !appModeManager.canViewFeed || viewerIsOwner,
                connectedShareEnabled: appModeManager.canViewFeed && viewerIsOwner,
                listeningMode: origin == .journal && (viewerIsOwner || !appModeManager.canViewFeed)
                    ? .journal : .feed([:])
            )
            .environment(\.recordingLoops, loops)
#if DEBUG && !SYNCTEST
            .environment(req.scoreInk)
#endif
            .onDisappear { _refreshTick &+= 1 }
    }

    var body: some View {
        ScrollView {
            mainContentErased()
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.top, Theme.Spacing.m)
                .padding(.bottom, Theme.Spacing.xl)
                .wideWindowColumn()
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                DetailDateTitle(date: session.timestamp ?? Date())
            }
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    // Show Edit only when the current user owns the session
                    if viewerIsOwner || !appModeManager.canViewFeed {
                        Button("Edit") {
                            inlineAudio.stop()
                            showEdit = true
                        }
                        .fontWeight(.semibold)
                        .foregroundStyle(EntryStyle.privacy)
                    }
                }
            }
        }
        // ⬇️ Use fullScreenCover so nothing underneath flashes when we close parent
        .fullScreenCover(isPresented: $showEdit) {
            // [v7.8 Stage 2] Updated to match current AddEditSessionView initializer
            AddEditSessionView(session: session, isThoughtMode: session.isThought) {
                shouldDismissAfterEditSave = true
                showEdit = false
            }
        }
        .onChange(of: showEdit) { _, isPresented in
            guard !isPresented, shouldDismissAfterEditSave else { return }
            shouldDismissAfterEditSave = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
                dismiss()
            }
        }
        .sheet(isPresented: $isShowingPreview) {
            if let url = previewURL { QuickLookPreview(url: url) }
        }
        .sheet(isPresented: $isCommentsPresented) {
            if auth.isConnected, let postID = sessionUUID {
                let raw = (auth.backendUserID ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let viewerBackendID = raw.isEmpty ? nil : raw.lowercased()
                if let viewerBackendID {
                    CommentsView(
                        postID: postID,
                        ownerUserID: viewerBackendID,
                        viewerUserID: viewerBackendID,
                        ownerDisplayName: auth.displayName,
                        placeholderAuthor: "You"
                    )
                } else {
                    Text("Comments unavailable for this item.").padding()
                }
            } else if let id = sessionIDForComments {
                CommentsView(sessionID: id, placeholderAuthor: "You")
            } else {
                Text("Comments unavailable for this item.").padding()
            }
        }
        .sheet(isPresented: $isShareSheetPresented) {
            ShareToFollowerSheet_SDV(
                isPresented: $isShareSheetPresented,
                postID: sessionUUID,
                isSharing: $isSharing,
                errorLine: $errorLine
            )
        }
        #if DEBUG
        .sheet(isPresented: $isDebugPresented) {
            debugSheetErased()
        }
        #endif
        .fullScreenCover(item: $viewerRequest) { req in
            attachmentViewerSheetErased(req)
                .environment(\.entryAudio, req.mode == .audio ? inlineAudio : nil)
        }
        .onDisappear { inlineAudio.stop() }
        
        .onReceive(NotificationCenter.default.publisher(for: .NSManagedObjectContextObjectsDidChange)) { note in
            func touchesThisSession(_ set: Set<NSManagedObject>?) -> Bool {
                guard let set = set else { return false }
                for obj in set {
                    if let att = obj as? Attachment, att.session == self.session { return true }
                    if let ses = obj as? Session, ses.objectID == self.session.objectID { return true }
                }
                return false
            }

            let updated = note.userInfo?[NSUpdatedObjectsKey] as? Set<NSManagedObject>
            let inserted = note.userInfo?[NSInsertedObjectsKey] as? Set<NSManagedObject>
            let deleted = note.userInfo?[NSDeletedObjectsKey] as? Set<NSManagedObject>

            if touchesThisSession(updated) || touchesThisSession(inserted) || touchesThisSession(deleted) {
                _refreshTick &+= 1
            }

        }
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in
            _refreshTick &+= 1
            if let sid = sessionUUID {
                let now = FeedInteractionStore.isSaved(sid, viewerUserID: effectiveViewerUserID ?? "unknown")
                if now != isSavedLocal { isSavedLocal = now }
            }
        }
        .onAppear {
            if viewerIsOwner {
                recomputeMetaCardTintIfNeeded()
            }
        }
        .onChange(of: tintModeRaw) { _, _ in
            if viewerIsOwner {
                recomputeMetaCardTintIfNeeded()
            }
        }
        .appBackground()
        // Added task to hydrate local saved state on sessionUUID change
        .task(id: sessionUUID) {
            if let sid = sessionUUID {
                isSavedLocal = FeedInteractionStore.isSaved(sid, viewerUserID: effectiveViewerUserID ?? "unknown")
             
            }
        }
    }
    
    @ViewBuilder
    private func mainContent() -> some View {
        // The developer sheet remains available from both entry types.
        mainContentBody()
        #if DEBUG
            .onLongPressGesture(minimumDuration: 0.6) {
                debugSessionRef = session
                debugTitle = "Session Debug"
                isDebugPresented = true
            }
        #endif
    }

    @ViewBuilder
    private func mainContentBody() -> some View {
        let thought = session.isThought
        let (legacy, notes) = DetailSessionInfo.readNotes(session.notes ?? "")
        let isOwner = (session.ownerUserID ?? "") == (auth.currentUserID ?? "")
        let info = thought ? nil : DetailSessionInfo(
            title: activityDescriptionText, instrument: session.instrument?.name ?? session.userInstrumentLabel,
            activity: SessionActivity.name(for: session), seconds: Int(session.durationSeconds),
            focus: legacy ?? Int(session.effort)
        )
        VStack(alignment: .leading, spacing: horizontal == .regular ? 18 : 13) {
            if Self.showsFeedIdentityHeader(origin: origin, canViewFeed: appModeManager.canViewFeed) {
                feedIdentityHeader()
            }
            DetailWriting(info: info,
                          notes: thought ? (session.notes ?? "") : (areNotesPrivate && !isOwner ? "" : notes),
                          thread: threadLabelForDisplay,
                          tint: viewerIsOwner ? cachedMetaCardTint : nil, owner: auth.currentUserID)
            attachmentsCard()
            if let sid = sessionUUID { interactionRow(sessionID: sid) }
        }
    }

    @ViewBuilder private func attachmentsCard() -> some View {
        let (images, videos, others) = splitAttachments()
        let visuals = images + videos
        let pages = others.filter { $0.kind == "pdf" }
        let files = others.filter { $0.kind != "pdf" }
        if !visuals.isEmpty || !others.isEmpty {
            DetailMediaCard {
                if !visuals.isEmpty {
                    DetailMediaGrid(count: visuals.count) {
                        ForEach(Array(visuals.enumerated()), id: \.element.objectID) { index, item in
                            let video = item.kind == "video"
                            let url = resolveURL(item)
                            Button {
                                guard url != nil else { return }
                                showAttachment(.visual, item)
                            } label: {
                                LocalDetailThumbnail(attachment: item, url: url, single: visuals.count == 1,
                                                     title: video ? item.id.flatMap { persistedVideoTitle(for: $0, auth: auth) } : nil,
                                                     shared: includedInPost(item, url: url))
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("thumb.attachment.\(index)")
                            .accessibilityLabel(simpleThumbLabel(index: index, total: visuals.count, fileURLString: item.fileURL))
                        }
                    }
                }
                if !pages.isEmpty {
                    if !visuals.isEmpty { Divider().padding(.vertical, 13) }
                    DetailMediaGrid(count: pages.count, pages: true) {
                        ForEach(pages, id: \.objectID) { item in
                            let url = resolveURL(item)
                            Button { showAttachment(.pdf, item) } label: {
                                DetailPagePreview(attachment: item, url: url, shared: includedInPost(item, url: url),
                                                  journal: ownJournal)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if !files.isEmpty {
                    if !visuals.isEmpty || !pages.isEmpty { Divider().padding(.top, 13) }
                    VStack(spacing: 0) {
                        ForEach(Array(files.enumerated()), id: \.element.objectID) { index, item in
                            if index != 0 { Divider() }
                            let url = resolveURL(item)
                            let shared = includedInPost(item, url: url)
                            if item.kind == "audio" {
                                let saved = item.id.flatMap { persistedAudioTitle(for: $0, auth: auth) }
                                let name = saved ?? url?.deletingPathExtension().lastPathComponent ?? "Audio clip"
                                DetailRecordingRow(key: url?.absoluteString ?? item.objectID.uriRepresentation().absoluteString,
                                                   title: name, playback: inlineAudio, file: url, shared: shared) {
                                    guard let url else { return }
                                    inlineAudio.openViewer(url.absoluteString)
                                    viewerRequest = SDVAttachmentViewerRequest(mode: .audio, tappedObjectID: item.objectID)
                                }
                            } else {
                                Button {
                                    inlineAudio.stop()
                                    openQuickLook(item)
                                } label: {
                                    HStack {
                                        Label(detailFileName(item), systemImage: "doc")
                                        Spacer()
                                        DetailBadges(starred: item.isThumbnail, shared: shared)
                                    }
                                    .frame(minHeight: 48).contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 3)
                    .padding(.vertical, -5)
                }
            }
        }
    }

    private func showAttachment(_ mode: ViewerGalleryMode, _ item: Attachment) {
        inlineAudio.stop()
        var request = SDVAttachmentViewerRequest(mode: mode, tappedObjectID: item.objectID)
#if DEBUG && !SYNCTEST
        if mode == .pdf, ownJournal,
           let pdf = resolveURL(item),
           let score = ScoreLibraryStore.shared.journalScore(for: pdf, attachmentID: item.id) {
            request.scoreInk = ScoreMarkupOverlay(scoreID: score.id, pdf: score.pdf, journal: score)
        }
#endif
        viewerRequest = request
    }

    private func includedInPost(_ item: Attachment, url: URL?) -> Bool {
        showAttachmentPrivacy && viewerIsOwner && !AttachmentPrivacy.isPrivate(id: item.id, url: url)
    }

    private var threadLabelForDisplay: String? {
        guard session.ownerUserID == auth.currentUserID else { return nil }
        let raw = session.threadLabel?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard raw.isEmpty == false else { return nil }
        return raw
    }

    private var tintMode: Theme.TintMode {
        Theme.TintMode(rawValue: tintModeRaw) ?? .auto
    }

    private var ownerInstrumentLabelForTint: String? {
        let direct = session.userInstrumentLabel?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let direct, !direct.isEmpty { return direct }

        let related = session.instrument?.name?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let related, !related.isEmpty { return related }

        return nil
    }

    private var ownerActivityLabelForTint: String? {
        let direct = session.userActivityLabel?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let direct, !direct.isEmpty { return direct }

        if let raw = session.value(forKey: "activityType") as? Int16,
           let type = SessionActivityType(rawValue: raw) {
            let label = type.label.trimmingCharacters(in: .whitespacesAndNewlines)
            if !label.isEmpty { return label }
        }

        return nil
    }

    private var ownerThreadLabelForTint: String? {
        let direct = session.threadLabel?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let direct, !direct.isEmpty { return direct }

        return nil
    }

    private func normalizedInstrumentLabel(for item: Session) -> String? {
        let direct = item.userInstrumentLabel?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let direct, !direct.isEmpty {
            return Theme.InstrumentTint.normalizedLabel(direct)
        }

        let related = item.instrument?.name?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let related, !related.isEmpty {
            return Theme.InstrumentTint.normalizedLabel(related)
        }

        return nil
    }

    private func normalizedActivityLabel(for item: Session) -> String? {
        let direct = item.userActivityLabel?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let direct, !direct.isEmpty {
            return Theme.ActivityTint.normalizedLabel(direct)
        }

        if let raw = item.value(forKey: "activityType") as? Int16,
           let type = SessionActivityType(rawValue: raw) {
            return Theme.ActivityTint.normalizedLabel(type.label)
        }

        return nil
    }

    private func normalizedThreadLabel(for item: Session) -> String? {
        let direct = item.threadLabel?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let direct, !direct.isEmpty {
            return Theme.ThreadTint.normalizedLabel(direct)
        }

        return nil
    }

    private func recomputeMetaCardTintIfNeeded() {
        guard viewerIsOwner else { return }

        let owner = (session.ownerUserID ?? auth.currentUserID)?
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let ownerSessions: [Session]
        if let owner, !owner.isEmpty {
            let request: NSFetchRequest<Session> = Session.fetchRequest()
            request.sortDescriptors = []
            request.predicate = NSPredicate(format: "ownerUserID == %@", owner)

            do {
                let fetched = try viewContext.fetch(request)
                ownerSessions = fetched.isEmpty ? [session] : fetched
            } catch {
                ownerSessions = [session]
            }
        } else {
            ownerSessions = [session]
        }

        var instrumentCounts: [String: Int] = [:]
        var activityCounts: [String: Int] = [:]
        var threadCounts: [String: Int] = [:]

        for item in ownerSessions {
            if let instrument = normalizedInstrumentLabel(for: item) {
                instrumentCounts[instrument, default: 0] += 1
            }
            if let activity = normalizedActivityLabel(for: item) {
                activityCounts[activity, default: 0] += 1
            }
            if let thread = normalizedThreadLabel(for: item) {
                threadCounts[thread, default: 0] += 1
            }
        }

        let resolvedSource = Theme.resolvedTintSource(
            tintMode: tintMode,
            instrumentCounts: instrumentCounts,
            activityCounts: activityCounts,
            threadCounts: threadCounts,
            persistedAutoSource: nil,
            persistAutoSource: false
        )

        cachedMetaCardTint = Theme.ResolvedTint(
            source: resolvedSource,
            instrumentLabel: ownerInstrumentLabelForTint,
            activityLabel: ownerActivityLabelForTint,
            threadLabel: ownerThreadLabelForTint,
            threadCounts: [:]
        )
    }

    // MARK: - Attachments

    private func splitAttachments() -> (images: [Attachment], videos: [Attachment], others: [Attachment]) {
        let set = (session.attachments as? Set<Attachment>) ?? []
        let images = set.filter { ($0.kind ?? "") == "image" }.sorted { (a, b) in
            let da = (a.value(forKey: "createdAt") as? Date) ?? .distantPast
            let db = (b.value(forKey: "createdAt") as? Date) ?? .distantPast
            return da < db
        }
        let videos = set.filter { ($0.kind ?? "") == "video" }.sorted { (a, b) in
            let da = (a.value(forKey: "createdAt") as? Date) ?? .distantPast
            let db = (b.value(forKey: "createdAt") as? Date) ?? .distantPast
            return da < db
        }
        let others = set.filter { let k = ($0.kind ?? ""); return k != "image" && k != "video" }.sorted { (a, b) in
            let da = (a.value(forKey: "createdAt") as? Date) ?? .distantPast
            let db = (b.value(forKey: "createdAt") as? Date) ?? .distantPast
            return da < db
        }
        return (images, videos, others)
    }

    private func openQuickLook(_ a: Attachment) {
        guard let url = resolveURL(a) else { return }
        previewURL = url
        isShowingPreview = true
    }

    private func resolveURL(_ a: Attachment) -> URL? {
        AttachmentPathResolver.resolve(a.fileURL)
    }

    // Resolves legacy/new stored fileURL strings to actual local file URLs on disk.
    // Phase 2 (C-4): delegates to the canonical resolver. This used to search Caches,
    // Library, Application Support and tmp as well — tmp in particular is a guaranteed
    // collision source, because a persisted file and its viewer surrogate are written with
    // the same UUID stem and extension.
    private func resolveAttachmentURL(from stored: String?) -> URL? {
        AttachmentPathResolver.resolve(stored)
    }

    private func simpleThumbLabel(index: Int, total: Int, fileURLString: String?) -> String {
        let base = "Attachment \(index+1) of \(total)"
        guard let s = fileURLString, !s.isEmpty else { return base }
        let name = URL(fileURLWithPath: s).lastPathComponent
        return name.isEmpty ? base : "\(base), \(name)"
    }

    private var saveHintView: some View {
        VStack(spacing: 2) {
            Text("Added to Favourites")
                .font(Theme.Text.meta)
                .foregroundStyle(.primary)
            Text("Use the Favourites filter to find it again.")
                .font(.caption2)
                .foregroundStyle(Theme.Colors.secondaryText)
        }
        .transition(.opacity)
    }

    private func presentSaveHint() {
        let token = UUID()
        saveHintToken = token
        withAnimation(.easeInOut(duration: 0.15)) {
            showSaveHint = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            guard saveHintToken == token else { return }
            hideSaveHint()
        }
    }

    private func hideSaveHint() {
        withAnimation(.easeInOut(duration: 1.0)) {
            showSaveHint = false
        }
    }

    // Added interactionRow view builder for Like · Comment · Share
    @ViewBuilder
    private func interactionRow(sessionID: UUID) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if showSaveHint {
                saveHintView
            }

            HStack(spacing: 0) {
                // Like
                Button(action: {
                    #if canImport(UIKit)
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    #endif
                    let newState = FeedInteractionStore.toggleSaved(sessionID, viewerUserID: effectiveViewerUserID ?? "unknown")
                    isSavedLocal = newState
                    if !hasSeenSaveHint {
                        presentSaveHint()
                        hasSeenSaveHint = true
                    }
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: isSavedLocal ? "heart.fill" : "heart")
                            .font(.system(size: 21, weight: .regular))
                            .foregroundStyle(isSavedLocal ? Color.red.opacity(0.75) : EntryStyle.link)

                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                // C-11: this is the FAVOURITE control and it announced "Open
                // comments" — the genuine comments button's label, 23 lines below.
                // The label describes the action and follows the state; it is
                // object-neutral because this view renders Thoughts as well as
                // sessions (`session.isThought`).
                .accessibilityLabel(isSavedLocal ? "Remove from favourites" : "Add to favourites")


                if appModeManager.canComment {
                    DetailActionDivider()
                    // Comment
                    Button {
                        // 9D.2: gate comment entry points based on backend follow state (until comments are server-backed)
                        if sessionIDForComments != nil, canOpenComments {
                            inlineAudio.stop()
                            isCommentsPresented = true
                        } else {
                            // Fail closed: do nothing.
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: hasComments ? "text.bubble" : "bubble.right")
                                .font(.system(size: 21, weight: .regular))
                                .foregroundStyle(EntryStyle.link)

                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Open comments")
                }

                if appModeManager.canForwardPost {
                    // Share
                    Group {
                        let isOwner = (session.ownerUserID ?? "") == (auth.currentUserID ?? "")
                        if isOwner {
                            DetailActionDivider()
                            Button {
                                inlineAudio.stop()
                                isShareSheetPresented = true
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 21, weight: .regular))
                                        .foregroundStyle(EntryStyle.link)
                                }
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(session.isThought ? "Share thought" : "Share session")
                        }
                    }
                }
            }
            .frame(minHeight: 48)
            .frame(maxWidth: 310)
            .frame(maxWidth: .infinity, minHeight: 44)
            .accessibilityElement(children: .contain)
        }
    }
}




// MARK: - Journal previews

private func detailFileName(_ attachment: Attachment) -> String {
    let title = attachment.displayName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    if !title.isEmpty { return title }
    guard let path = attachment.fileURL else { return "File" }
    return URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
}

private struct DetailPagePreview: View {
    @ObservedObject var attachment: Attachment
    let url: URL?
    let shared: Bool
    let journal: Bool
    @State private var image: UIImage?
    @State private var sketch = false
    @ScaledMetric(relativeTo: .footnote) private var captionSize: CGFloat = 12.5
    @Environment(\.horizontalSizeClass) private var horizontal

    private var selection: [Int]? {
        attachment.id.flatMap { PDFSelectedPagesStore.pages(for: $0) }
    }

    private var pageLabel: String {
        guard let selection, !selection.isEmpty else { return "Entire document" }
        return ScoreShareName.pages(selection)
    }

#if DEBUG && !SYNCTEST
    private var journalScore: JournalScore? {
        guard journal, let url else { return nil }
        return ScoreLibraryStore.shared.journalScore(for: url, attachmentID: attachment.id)
    }
#endif

    private var thumbnailID: String {
        let key = "\(attachment.fileURL ?? "")-page-\(selection?.first ?? 1)-\(AttachmentStore.editStamp(of: attachment))"
#if DEBUG && !SYNCTEST
        if let score = journalScore { return key + score.previewID }
#endif
        return key
    }

    var body: some View {
        let roomy = horizontal == .regular
        VStack(alignment: .leading, spacing: roomy ? 13 : 9) {
            Color.white.aspectRatio(0.766, contentMode: .fit)
                .overlay {
                    if let image { Image(uiImage: image).resizable().scaledToFit() }
                    else { Image(systemName: "doc").foregroundStyle(.secondary) }
                }
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay { RoundedRectangle(cornerRadius: 6).stroke(.black.opacity(0.08), lineWidth: 0.8) }
                .shadow(color: .black.opacity(0.06), radius: 2, y: 1)
            HStack(spacing: 4) {
                VStack(alignment: .leading, spacing: roomy ? 4 : 2) {
                    Text(detailFileName(attachment))
                        .font(roomy ? .body.weight(.medium) : .callout.weight(.medium))
                    HStack(spacing: 5) {
                        if sketch {
                            ManuscriptIcon(pointSize: roomy ? 16 : 14)
                            Text("Manuscript sketch")
                        } else {
                            Image(systemName: "doc.text").accessibilityHidden(true)
                            Text("PDF · \(pageLabel)")
                        }
                    }
                    .font(roomy ? .subheadline : .system(size: captionSize))
                    .foregroundStyle(EntryStyle.link)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.caption.weight(.medium))
                    .foregroundStyle(.secondary).accessibilityHidden(true)
            }
        }
        .overlay(alignment: .topTrailing) {
            DetailBadges(starred: attachment.isThumbnail, shared: shared).padding(5)
        }
        .contentShape(Rectangle())
        .task(id: thumbnailID) {
            image = nil
            sketch = false
            guard let url else { return }
            let first = selection?.first
            let width: CGFloat = roomy ? 552 : 320
            let size = CGSize(width: width, height: width / 0.766)
#if DEBUG && !SYNCTEST
            if let score = journalScore,
               let marked = await JournalScoreThumbnails.shared.marked(score, page: first ?? 1, size: size) {
                if !Task.isCancelled { image = marked }
                return
            }
#endif
            let result = await Task.detached(priority: .userInitiated) {
                return (AttachmentStore.generatePDFThumbnail(url: url, size: size, page: first),
                        ManuscriptSketchFile.carriesSketch(url))
            }.value
            guard !Task.isCancelled else { return }
            (image, sketch) = result
        }
    }
}

private struct LocalDetailThumbnail: View {
    @ObservedObject var attachment: Attachment
    let url: URL?
    let single: Bool
    let title: String?
    let shared: Bool
    @State private var image: UIImage?

    var body: some View {
        let video = attachment.kind == "video"
        DetailThumbnail(image: image, video: video, single: single, title: title,
                        starred: attachment.isThumbnail, shared: shared)
            .task(id: "\(attachment.fileURL ?? "")-\(AttachmentStore.editStamp(of: attachment))") {
                image = nil
                guard let url else { return }
                let picture = await Task.detached(priority: .userInitiated) {
                    if video { return AttachmentStore.generateVideoPoster(url: url) }
                    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil as UIImage? }
                    let options: [CFString: Any] = [
                        kCGImageSourceCreateThumbnailFromImageAlways: true,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                        kCGImageSourceThumbnailMaxPixelSize: single ? 1440 : 768
                    ]
                    return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
                        .map { UIImage(cgImage: $0) }
                }.value
                if !Task.isCancelled { image = picture }
            }
    }
}

// MARK: - Share recipient picker (SessionDetailView)

// CHANGE-ID: 20260214_103700_Etudes_ShareTo_SDV_InlineNav
// SCOPE: ShareToFollowerSheet_SDV: mirror FollowingList nav chrome (inline title + chevron back) and list background parity.
// SEARCH-TOKEN: 20260214_103700_Etudes_ShareTo_SDV_InlineNav

fileprivate struct ShareToFollowerSheet_SDV: View {
    @Binding var isPresented: Bool
    let postID: UUID?

    @Binding var isSharing: Bool
    @Binding var errorLine: String?

    @State private var directory: [String: DirectoryAccount] = [:]
    @State private var didLoadDirectory: Bool = false

    private var followerIDs: [String] {
        Array(FollowStore.shared.followers)
    }

    private func foldedKey(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
    }

    private func sortTuple(for userID: String) -> (String, String) {
        let acct = directory[userID]
        let displayName = acct?.displayName ?? ""
        // Locked fallback order:
        // 1) display name
        // 2) stable internal ID (never rendered)
        //
        // The handle tier between them is gone with the feature; the UUID tier
        // that always broke the remaining ties is unchanged, so the order stays
        // total and stable.
        return (foldedKey(displayName), foldedKey(userID))
    }

    private var sortedFollowerIDs: [String] {
        followerIDs.sorted { a, b in
            let ka = sortTuple(for: a)
            let kb = sortTuple(for: b)
            if ka.0 != kb.0 { return ka.0 < kb.0 }
            return ka.1 < kb.1
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(sortedFollowerIDs, id: \.self) { followerID in
                    Button(action: {
                        guard !isSharing else { return }
                        errorLine = nil
                        isSharing = true
                        Task {
                            guard let postID else {
                                isSharing = false
                                errorLine = "Couldn’t share right now."
                                return
                            }
                            let result = await BackendEnvironment.shared.shares
                                .sharePost(postID: postID, to: followerID)
                            switch result {
                            case .success(let outcome):
                                switch outcome {
                                case .shared:
                                    isSharing = false
                                    isPresented = false
                                case .alreadyShared:
                                    isSharing = false
                                    errorLine = "Already shared."
                                }
                            case .failure:
                                isSharing = false
                                errorLine = "Couldn’t share right now."
                            }
                        }
                    }) {
                        let acct = directory[followerID]
                        PeopleUserRow(
                            userID: followerID,
                            overrideDisplayName: acct?.displayName ?? "User",
                            overrideSubtitle: DirectorySubtitle.text(for: acct),
                            overrideAvatarKey: acct?.avatarKey,
                            overrideAvatarVersion: acct?.avatarVersion
                        ) {
                            EmptyView()
                        }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .appBackground()
            .navigationTitle("Share to")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { isPresented = false }) {
                        Image(systemName: "chevron.left")
                    }
                }
            }
.overlay(alignment: .bottom) {
                if let errorLine {
                    Text(errorLine)
                        .font(.footnote)
                        .padding()
                }
            }
        }
        .onAppear {
            guard !didLoadDirectory else { return }
            didLoadDirectory = true
            Task {
                let ids = followerIDs
                guard !ids.isEmpty else { return }
                let result = await AccountDirectoryService.shared.resolveAccounts(userIDs: ids)
                if case .success(let map) = result {
                    await MainActor.run {
                        self.directory = map
                    }
                }
            }
        }
    }
}

