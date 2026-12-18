// CHANGE-ID: 20260517_215300_BSDV_EditorialParityRefinement
// SCOPE: BSDV visual-only parity with green SDV editorial spacing; no tint/thread introduction, backend, routing, media, or action changes.
// SEARCH-TOKEN: 20260517_215300_BSDV_EditorialParityRefinement
// CHANGE-ID: 20260505_174500_BackendSessionDetailView_SaveHint
// SCOPE: Add one-time inline Save helper above existing heart action rows only; no save/backend/layout behaviour changes.
// SEARCH-TOKEN: 20260505_174500_BackendSessionDetailView_SaveHint
// CHANGE-ID: 20260219_233200_BSDV_VideoThumbs_IDFix_a1f3
// SCOPE: BSDV — fix attachment thumbs grid duplicate IDs so videos render alongside images (no UI redesign; BSDV-only).
// INVARIANTS: No backend/schema/RLS/RPC changes. No attachment persistence changes. No UI redesign. Changes localized to BSDV viewer launch.

import SwiftUI
import Foundation
import UIKit


// MARK: - Backend detail signed URL cache (session-memory)
// Cache key must be stable (bucket|path), not the signed URL string (token changes).
// This prevents repeated /object/sign calls when revisiting the same post in a single session.
actor BackendDetailSignedURLCache {
    static let shared = BackendDetailSignedURLCache()

    private struct Entry {
        let url: URL
        let expiresAt: Date
    }

    private var cache: [String: Entry] = [:]
    private var inflight: [String: Task<URL?, Never>] = [:]

    private func key(bucket: String, path: String) -> String {
        "\(bucket)|\(path)"
    }

    func get(bucket: String, path: String, expiresInSeconds: Int, rejecting failedURL: URL? = nil,
             now: Date = Date(), fetcher: @Sendable @escaping () async -> URL?) async -> URL? {
        let k = key(bucket: bucket, path: path)

        if let entry = cache[k] {
            // A retry can reject the exact link the player failed to open.
            if entry.url != failedURL, entry.expiresAt.timeIntervalSince(now) > 5 {
                return entry.url
            } else {
                cache[k] = nil
            }
        }

        if let task = inflight[k] {
            return await task.value
        }

        let task = Task<URL?, Never> {
            let url = await fetcher()
            return url
        }
        inflight[k] = task

        let url = await task.value
        inflight[k] = nil

        if let url {
            cache[k] = Entry(url: url, expiresAt: now.addingTimeInterval(TimeInterval(expiresInSeconds)))
        }

        return url
    }
}


extension BackendSessionViewModel.BackendAttachmentRef {
    var playbackKey: String { "\(bucket)|\(path)" }

    func playbackURL(expiresInSeconds: Int = 120, rejecting failedURL: URL? = nil) async -> URL? {
        await BackendDetailSignedURLCache.shared.get(bucket: bucket, path: path, expiresInSeconds: expiresInSeconds,
                                                      rejecting: failedURL) {
            let result = await NetworkManager.shared.createSignedStorageObjectURL(
                bucket: bucket, path: path, expiresInSeconds: expiresInSeconds
            )
            if case .success(let url) = result { return url }
            return nil
        }
    }
}

/// Connected-mode detail view for backend posts (read-only).
/// Parity target: SessionDetailView (UI), with the only allowed differences:
/// - No Edit button / no edit flow when viewing non-owner posts.
/// - Identity header is display-name only (no avatar yet; Phase 15 later).
struct BackendSessionDetailView: View {
    let model: BackendSessionViewModel
    var feedPlayback: FeedPlayback? = nil

    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var auth: AuthManager

    @ObservedObject private var commentsStore = CommentsStore.shared
    @ObservedObject private var commentPresence = CommentPresenceStore.shared
    @StateObject private var moderation = ModerationActions()
    @Environment(\.dismiss) private var dismiss

    // Phase 14 directory (display-name only; no avatar until Phase 15)
    @State private var directoryAccount: DirectoryAccount? = nil
    @State private var isLoadingDirectory: Bool = false

    // Profile peek sheet (non-owner identity header tap)
    @State private var isProfilePeekPresented: Bool = false



    #if canImport(UIKit)
    @State private var remoteAvatar: UIImage? = nil
    #endif

    // Comments sheet
    @State private var isCommentsPresented: Bool = false

    // Attachment viewer state (request owns payload to avoid first-tap empty-cover race)
    private enum ViewerMode {
        case visual
        case audio
    }

    private struct ViewerPayload {
        let mode: ViewerMode
        let startIndex: Int

        let imageURLs: [URL]
        let videoURLs: [URL]
        let audioURLs: [URL]

        let audioKeys: [String]
        let audioTitlesByKey: [String: String]
        var audioPreviews: [URL: String] = [:]

        let videoKeys: [String]
        let videoTitlesByKey: [String: String]
        var videoLinks: [URL: PostVideoLink] = [:]
    }

    private struct ViewerRequest: Identifiable {
        let id = UUID()
        let payload: ViewerPayload
    }

    @State private var viewerRequest: ViewerRequest? = nil

    @State private var isLoadingAttachments: Bool = false
    @State private var attachmentLoadError: String? = nil
    @State private var thumbSignedURLs: [String: URL] = [:]

    // Mirrors SessionDetailView’s local interaction state
    @State private var isLikedLocal: Bool = false
    @AppStorage("hasSeenSaveHint_v1") private var hasSeenSaveHint: Bool = false
    @State private var showSaveHint: Bool = false
    @State private var saveHintToken = UUID()

    @StateObject private var standaloneAudio = DetailAudioPlayback()
    private var inlineAudio: DetailAudioPlayback { feedPlayback?.audio ?? standaloneAudio }
    @Environment(\.horizontalSizeClass) private var horizontal

    private var ownerUserID: String {
        model.ownerUserID.lowercased()
    }

    private var effectiveViewerUserID: String? {
        #if DEBUG
        if BackendEnvironment.shared.isConnected == false,
           let override = UserDefaults.standard.string(forKey: "Debug.backendUserIDOverride")?.trimmingCharacters(in: .whitespacesAndNewlines),
           !override.isEmpty {
            return override.lowercased()
        }
        #endif
        let raw = (auth.backendUserID ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return raw.isEmpty ? nil : raw.lowercased()
    }

    private var viewerIsOwner: Bool {
        guard let viewer = effectiveViewerUserID, !viewer.isEmpty else { return false }
        guard !ownerUserID.isEmpty else { return false }
        return viewer == ownerUserID
    }

    // MARK: - SessionActivity-style header + chip (parity with SessionDetailView)

    private var headerTitle: String {
        let instrument = (model.instrumentLabel ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let activity = model.activityLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        if !instrument.isEmpty && !activity.isEmpty {
            return "\(instrument): \(activity)"
        }
        return instrument.isEmpty ? activity : instrument
    }

    private var sessionDate: Date {
        parseBackendDate(model.sessionTimestampRaw) ??
        parseBackendDate(model.createdAtRaw) ??
        Date()
    }

    private var commentsCount: Int {
        commentsStore.comments(for: model.id).count
    }

    private var hasComments: Bool {
        if auth.isConnected {
            return commentPresence.hasComments(postID: model.id)
        }
        return commentsCount > 0
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            mainContentErased()
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.top, Theme.Spacing.m)
                .padding(.bottom, Theme.Spacing.xl)
                // The same column as the entry page for one's own entries.
                .wideWindowColumn()
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) { DetailDateTitle(date: sessionDate) }
        }
        .onAppear {
            isLikedLocal = FeedInteractionStore.isSaved(model.id, viewerUserID: effectiveViewerUserID ?? "unknown")
            Task {
                await loadThumbURLsIfNeeded()
                await loadDirectoryAccountIfNeeded()
            }
        }
        .sheet(isPresented: $isCommentsPresented) {
            if let viewer = effectiveViewerUserID, !viewer.isEmpty, !ownerUserID.isEmpty {
                CommentsView(postID: model.id, ownerUserID: ownerUserID, viewerUserID: viewer, ownerDisplayName: directoryAccount?.displayName)
            } else {
                Text("Comments unavailable.").padding()
            }
        }
.sheet(isPresented: $isProfilePeekPresented) {
    ProfilePeekView(
        ownerID: ownerUserID,
        directoryDisplayName: directoryAccount?.displayName,
        directoryLocation: directoryAccount?.location,
        directoryAvatarKey: directoryAccount?.avatarKey,
        directoryInstruments: directoryAccount?.instruments
    )
    .profilePeekPanel()
}
        .fullScreenCover(item: $viewerRequest) { req in
            let p = req.payload
            AttachmentViewerView(
                imageURLs: p.imageURLs,
                videoURLs: p.videoURLs,
                audioURLs: p.audioURLs,
                startIndex: p.startIndex,
                audioKeys: p.audioKeys,
                audioTitlesByKey: p.audioTitlesByKey,
                videoKeys: p.videoKeys,
                videoTitlesByKey: p.videoTitlesByKey,
                isReadOnly: true,
                canShare: false,
                listeningMode: .feed(p.audioPreviews)
            )
            .environment(\.entryAudio, p.mode == .audio ? inlineAudio : nil)
            .environment(\.postVideoLinks, p.videoLinks)
        }
        .moderationAlerts(moderation, onBlocked: { dismiss() })
        .appBackground()
        .onDisappear {
            // A Feed strip owns its player across the push and pop.
            if feedPlayback == nil { standaloneAudio.stop() }
        }
    }

    // Type-erased wrapper to help Xcode's type-checker on large view trees.
    private func mainContentErased() -> AnyView {
        AnyView(mainContent())
    }

    @ViewBuilder
    private func mainContent() -> some View {
        let (legacy, notes) = DetailSessionInfo.readNotes(model.notes ?? "")
        let info = model.isThought ? nil : DetailSessionInfo(
            title: model.activityDetail, instrument: model.instrumentLabel, activity: model.activityLabel,
            seconds: model.durationSeconds ?? 0, focus: legacy ?? model.effortDotIndex
        )
        VStack(alignment: .leading, spacing: horizontal == .regular ? 18 : 13) {
            identityHeader()
            DetailWriting(info: info, notes: model.isThought ? (model.notes ?? "") : notes)
            attachmentsCard()
            interactionRow()
        }
    }

    // MARK: - Identity header (display name only; Phase 15 adds avatar)

    @ViewBuilder
    private func identityHeader() -> some View {
                HStack(alignment: .center, spacing: 8) {
            // Avatar (owner uses local; non-owner uses directory avatar_key when available)
            #if canImport(UIKit)
            let avatarKey = directoryAccount?.avatarKey?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let cacheKey = "avatars|\(avatarKey)"

            Group {
                if viewerIsOwner, let img = ProfileStore.avatarImage(for: effectiveViewerUserID ?? "") {
                    Image(uiImage: img).resizable().scaledToFill()
                } else if !avatarKey.isEmpty, let cached = RemoteAvatarImageCache.get(cacheKey) {
                    Image(uiImage: cached).resizable().scaledToFill()
                } else if !avatarKey.isEmpty, let remoteAvatar = remoteAvatar {
                    Image(uiImage: remoteAvatar).resizable().scaledToFill()
                } else {
                    ZStack {
                        Circle().fill(EntryStyle.privacy.opacity(0.11))
                        Text(initials(from: displayName))
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(EntryStyle.privacy)
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                guard !viewerIsOwner else { return }
                inlineAudio.stop()
                    isProfilePeekPresented = true
            }
            .frame(width: 40, height: 40)
            .clipShape(Circle())
            // C-34: version is part of the identity — avatar_key does not change
            // on a replacement, so without it this .task never re-runs.
            .task(id: "\(avatarKey)|\(directoryAccount?.avatarVersion ?? "")") {
                guard !viewerIsOwner else {
                    remoteAvatar = nil
                    return
                }
                guard !avatarKey.isEmpty else {
                    remoteAvatar = nil
                    return
                }
                // C-34: the pre-check is REMOVED. It read the cache before the
                // pipeline could invalidate it, so a version bump would have
                // returned the stale image and never reached the refetch. The
                // pipeline already returns a valid cached entry itself.
                if let ui = await RemoteAvatarPipeline.fetchAvatarImageIfNeeded(
                    avatarKey: avatarKey, version: directoryAccount?.avatarVersion) {
                    remoteAvatar = ui
                }
            }
            #else
            ZStack {
                Circle().fill(Color.gray.opacity(0.2))
                Text("U").font(.system(size: 12, weight: .bold)).foregroundStyle(.secondary)
            }
            .frame(width: 40, height: 40)
            .clipShape(Circle())
            #endif

            DetailAuthor(name: displayName, location: locationText)
            Spacer(minLength: 0)
        }
        .padding(.bottom, 2)
    }

    private func initials(from name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "?" }
        let words = trimmed
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
        if words.isEmpty { return "?" }
        if words.count == 1 { return String(words[0].prefix(1)).uppercased() }
        let first = words.first?.first.map { String($0).uppercased() } ?? ""
        let last = words.last?.first.map { String($0).uppercased() } ?? ""
        let combo = (first + last)
        return combo.isEmpty ? "U" : combo
    }


    private var locationText: String {
        // Owner should match canonical backend-keyed identity on second devices.
        if viewerIsOwner {
            let canonicalOwner = (auth.backendUserID ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !canonicalOwner.isEmpty {
                let canonicalLocal = ProfileStore.location(for: canonicalOwner).trimmingCharacters(in: .whitespacesAndNewlines)
                if !canonicalLocal.isEmpty {
                    return canonicalLocal
                }
            }

            let viewer = effectiveViewerUserID ?? ""
            let legacyLocal = ProfileStore.location(for: viewer).trimmingCharacters(in: .whitespacesAndNewlines)
            if !legacyLocal.isEmpty {
                return legacyLocal
            }
        }

        if let account = directoryAccount,
           let s = account.location?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines),
           !s.isEmpty {
            return s
        }

        return ""
    }
    /// N: the name the Connected Feed detail shows, as a PURE function so the
    /// precedence is testable — the property below is private on a SwiftUI view
    /// and has no other seam.
    ///
    /// **The owner's published Études identity wins.** `directoryName` is
    /// `account_directory.display_name`: the name the member chose and the name
    /// every other member already sees on this same screen. `authName` is
    /// `auth.displayName`, which Apple supplies only at the FIRST authorization
    /// and which `ProfileView` cannot reach — so it may predate the published
    /// name indefinitely and must not outrank it. It is kept as a fallback, not
    /// removed, so an owner whose directory row has not resolved yet still sees
    /// a name instead of "You".
    ///
    /// The non-owner path is unchanged: directory, else "User".
    static func resolvedDisplayName(viewerIsOwner: Bool,
                                    directoryName: String?,
                                    authName: String?) -> String {
        let directory = (directoryName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !directory.isEmpty { return directory }

        guard viewerIsOwner else { return "User" }

        let auth = (authName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !auth.isEmpty { return auth }

        return "You"
    }

    private var displayName: String {
        Self.resolvedDisplayName(viewerIsOwner: viewerIsOwner,
                                 directoryName: directoryAccount?.displayName,
                                 authName: auth.displayName)
    }

    // MARK: - Attachments (parity layout with SessionDetailView)

    private func kindEnum(_ ref: BackendSessionViewModel.BackendAttachmentRef) -> BackendSessionViewModel.BackendAttachmentRef.Kind {
        ref.kind
    }

    private func filename(from path: String) -> String {
        let comps = path.split(separator: "/")
        return comps.last.map(String.init) ?? path
    }

    @ViewBuilder
    private func attachmentsCard() -> some View {
        let refs = model.attachmentRefs
        let visuals = refs.filter { $0.kind == .image } + refs.filter { $0.kind == .video }
        let audio = refs.filter { $0.kind == .audio }
        if !refs.isEmpty {
            DetailMediaCard {
                if !visuals.isEmpty {
                    DetailMediaGrid(count: visuals.count) {
                        ForEach(visuals, id: \.self) { ref in
                            Button {
                                inlineAudio.stop()
                                Task { await presentViewer(tapped: ref) }
                            } label: {
                                BackendThumbCell(
                                    kind: ref.kind, bucket: ref.bucket, path: ref.path,
                                    url: thumbSignedURLs[ref.playbackKey], single: visuals.count == 1,
                                    title: ref.kind == .video ? ref.displayName : nil,
                                    postUpdatedAt: model.updatedAtRaw
                                )
                                .id(model.updatedAtRaw)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if !audio.isEmpty {
                    if !visuals.isEmpty { Divider().padding(.top, 13) }
                    VStack(spacing: 0) {
                        ForEach(Array(audio.enumerated()), id: \.element) { index, ref in
                            if index != 0 { Divider() }
                            let stem = URL(fileURLWithPath: filename(from: ref.path)).deletingPathExtension().lastPathComponent
                            DetailRecordingRow(
                                key: ref.playbackKey, title: ref.displayName ?? (stem.isEmpty ? "Audio clip" : stem),
                                playback: inlineAudio, preview: ref.waveform, remoteURL: {
                                    await ref.playbackURL()
                                }, open: { Task { await presentViewer(tapped: ref) } }
                            )
                        }
                    }
                    .padding(.horizontal, 3)
                    .padding(.vertical, -5)
                }
                if let msg = attachmentLoadError {
                    Text(msg).font(Theme.Text.meta).foregroundStyle(.red).padding(.top, 6)
                }
            }
        }
    }

    private func presentViewer(tapped ref: BackendSessionViewModel.BackendAttachmentRef) async {
        guard !isLoadingAttachments else { return }
        isLoadingAttachments = true
        attachmentLoadError = nil
        defer { isLoadingAttachments = false }

        let refs = model.attachmentRefs
        guard !refs.isEmpty else {
            attachmentLoadError = "Unable to load attachment URLs."
            return
        }

        let tappedKind = kindEnum(ref)
        let tappedKey = ref.playbackKey

        let imagesAll = refs.filter { kindEnum($0) == .image }
        let videosAll = refs.filter { kindEnum($0) == .video }
        let audiosAll = refs.filter { kindEnum($0) == .audio }

        // Build the entire viewer payload locally first, then present with fullScreenCover(item:)
        // so the cover never sees an empty/default payload on first tap.
        if tappedKind == .audio {
            var audioURLs: [URL] = []
            var audioKeys: [String] = []
            var audioTitlesByKey: [String: String] = [:]
            var previews: [URL: String] = [:]

            for r in audiosAll {
                let key = r.playbackKey
                guard let url = await r.playbackURL() else { continue }
                audioURLs.append(url)
                previews[url] = r.waveform
                audioKeys.append(key)
                if let dn = r.displayName?.trimmingCharacters(in: .whitespacesAndNewlines), !dn.isEmpty {
                    audioTitlesByKey[key] = dn
                }
            }

            guard !audioURLs.isEmpty, let startIndex = audioKeys.firstIndex(of: tappedKey) else {
                attachmentLoadError = "Unable to load attachment URLs."
                return
            }

            let payload = ViewerPayload(
                mode: .audio,
                startIndex: startIndex,
                imageURLs: [],
                videoURLs: [],
                audioURLs: audioURLs,
                audioKeys: audioKeys,
                audioTitlesByKey: audioTitlesByKey,
                audioPreviews: previews,
                videoKeys: [],
                videoTitlesByKey: [:]
            )

            // A slow URL request may finish after Back, when the strip is
            // using this transport again.
            if let feedPlayback, feedPlayback.detailID != model.id { return }
            inlineAudio.openViewer(tappedKey)
            viewerRequest = ViewerRequest(payload: payload)
        } else {
            var imageURLs: [URL] = []
            var imageKeys: [String] = []

            for r in imagesAll {
                let key = r.playbackKey
                guard let url = await r.playbackURL() else { continue }
                imageURLs.append(url)
                imageKeys.append(key)
            }

            var videoURLs: [URL] = []
            var videoKeys: [String] = []
            var videoTitlesByKey: [String: String] = [:]
            var videoLinks: [URL: PostVideoLink] = [:]

            for r in videosAll {
                let key = r.playbackKey
                guard let url = await r.playbackURL() else { continue }
                videoURLs.append(url)
                videoKeys.append(key)
                videoLinks[url] = { failed in await r.playbackURL(rejecting: failed) }
                if let dn = r.displayName?.trimmingCharacters(in: .whitespacesAndNewlines), !dn.isEmpty {
                    videoTitlesByKey[key] = dn
                }
            }

            let startIndex: Int
            if tappedKind == .image {
                guard let idx = imageKeys.firstIndex(of: tappedKey) else {
                    attachmentLoadError = "Unable to load attachment URLs."
                    return
                }
                startIndex = idx
            } else if tappedKind == .video {
                guard let idx = videoKeys.firstIndex(of: tappedKey) else {
                    attachmentLoadError = "Unable to load attachment URLs."
                    return
                }
                startIndex = imageURLs.count + idx
            } else {
                // Unknown kind: fail closed rather than presenting an empty viewer.
                attachmentLoadError = "Unable to load attachment URLs."
                return
            }

            guard !(imageURLs.isEmpty && videoURLs.isEmpty) else {
                attachmentLoadError = "Unable to load attachment URLs."
                return
            }

            let payload = ViewerPayload(
                mode: .visual,
                startIndex: startIndex,
                imageURLs: imageURLs,
                videoURLs: videoURLs,
                audioURLs: [],
                audioKeys: [],
                audioTitlesByKey: [:],
                videoKeys: videoKeys,
                videoTitlesByKey: videoTitlesByKey,
                videoLinks: videoLinks
            )

            await MainActor.run {
                viewerRequest = nil
                viewerRequest = ViewerRequest(payload: payload)
            }
        }
    }

    private func loadThumbURLsIfNeeded() async {
        let refs = model.attachmentRefs.filter { kindEnum($0) == .image || kindEnum($0) == .video }
        guard !refs.isEmpty else { return }

        for ref in refs {
            let key = ref.playbackKey
            if thumbSignedURLs[key] != nil { continue }

            if let url = await ref.playbackURL(expiresInSeconds: 300) {
                thumbSignedURLs[key] = url
            }
        }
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

    // MARK: - Interactions row (must match SessionDetailView)

    private func interactionRow() -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if showSaveHint {
                saveHintView
            }

            HStack(spacing: 0) {
                Button(action: {
                    #if canImport(UIKit)
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    #endif
                    let newState = FeedInteractionStore.toggleSaved(model.id, viewerUserID: effectiveViewerUserID ?? "unknown")
                    isLikedLocal = newState
                    if !hasSeenSaveHint {
                        presentSaveHint()
                        hasSeenSaveHint = true
                    }
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: isLikedLocal ? "heart.fill" : "heart")
                            .font(.system(size: 21, weight: .regular))
                            .foregroundStyle(isLikedLocal ? Color.red.opacity(0.75) : EntryStyle.link)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isLikedLocal ? "Remove from favourites" : "Add to favourites")

                DetailActionDivider()
                Button {
                    inlineAudio.stop()
                    isCommentsPresented = true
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

                DetailActionDivider()
                if !viewerIsOwner {
                    Menu {
                        Button {
                            moderation.report(ModerationReport(
                                kind: .post,
                                reportedUserID: ownerUserID,
                                reportedDisplayName: directoryAccount?.displayName,
                                reporterUserID: effectiveViewerUserID,
                                postID: model.id,
                                excerpt: [headerTitle, model.notes ?? ""]
                                    .filter { !$0.isEmpty }.joined(separator: " — ")))
                        } label: {
                            Label("Report Post", systemImage: "flag")
                        }
                        Button(role: .destructive) {
                            moderation.confirmBlock(userID: ownerUserID, displayName: directoryAccount?.displayName)
                        } label: {
                            Label("Block", systemImage: "hand.raised")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 21, weight: .regular))
                            .foregroundStyle(EntryStyle.link)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("More actions")
                }

                if viewerIsOwner {
                    ShareLink(item: shareText()) {
                        HStack(spacing: 8) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 21, weight: .regular))
                                .foregroundStyle(EntryStyle.link)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(minHeight: 48)
            .frame(maxWidth: 310)
            .frame(maxWidth: .infinity, minHeight: 44)
            .accessibilityElement(children: .contain)
        }
    }

    private func shareText() -> String {
        let title = headerTitle
        return "Check out my session: \(title) — via Études"
    }

    // MARK: - Directory lookup (Phase 14)

    private func loadDirectoryAccountIfNeeded() async {
        guard !isLoadingDirectory else { return }
        guard !ownerUserID.isEmpty else { return }
        isLoadingDirectory = true
        defer { isLoadingDirectory = false }

        let result = await AccountDirectoryService.shared.resolveAccounts(userIDs: [ownerUserID])
        switch result {
        case .success(let map):
            directoryAccount = map[ownerUserID]
        case .failure:
            break
        }
    }

    // MARK: - Date parsing (unchanged)

    private func parseBackendDate(_ raw: String?) -> Date? {
        guard let s = raw?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines), !s.isEmpty else {
            return nil
        }

        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = iso.date(from: s) { return d }
        iso.formatOptions = [.withInternetDateTime]
        if let d = iso.date(from: s) { return d }

        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(secondsFromGMT: 0)

        df.dateFormat = "yyyy-MM-dd HH:mm:ssXXXXX"
        if let d = df.date(from: s) { return d }

        df.dateFormat = "yyyy-MM-dd HH:mm:ss.SSSSSSXXXXX"
        if let d = df.date(from: s) { return d }

        return nil
    }
}

// MARK: - BSDV decoded preview caches (app-lifetime)
//
// These caches intentionally key by stable attachment identity (bucket|path), NOT by signed URL (token changes).
// Purpose: prevent visible thumbnail/poster “reload” phases when BSDV is presented repeatedly during one app run.
fileprivate enum BackendDetailPreviewCache {
    static let imageThumbCache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 200
        return c
    }()

    static let videoPosterCache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 200
        return c
    }()
}



private struct BackendThumbCell: View {
    let kind: BackendSessionViewModel.BackendAttachmentRef.Kind
    let bucket: String
    let path: String
    let url: URL?
    let single: Bool
    let title: String?
    /// The post's `updated_at`: an attachment its author edited is uploaded
    /// again under the same path, and its picture must be fetched again
    /// (C-204).
    var postUpdatedAt: String? = nil

    @State private var imageThumb: UIImage? = nil
    @State private var poster: UIImage? = nil

    private var stableKey: NSString {
        "\(bucket)|\(path)|\(postUpdatedAt ?? "")" as NSString
    }

    var body: some View {
        let video = kind == .video
        let cached = video ? BackendDetailPreviewCache.videoPosterCache.object(forKey: stableKey)
            : BackendDetailPreviewCache.imageThumbCache.object(forKey: stableKey)
        DetailThumbnail(image: cached ?? (video ? poster : imageThumb), video: video,
                        single: single, title: title)
        .task(id: url) {
            switch kind {
            case .image:
                await hydrateImageThumbIfNeeded()
            case .video:
                await hydrateVideoPosterIfNeeded()
            case .audio:
                break
            }
        }
    }

    private func hydrateImageThumbIfNeeded() async {
        if BackendDetailPreviewCache.imageThumbCache.object(forKey: stableKey) != nil { return }
        if imageThumb != nil { return }
        guard let u = url else { return }

        do {
            let (data, _) = try await URLSession.shared.data(from: u)
            guard !Task.isCancelled, let img = UIImage(data: data) else { return }
            BackendDetailPreviewCache.imageThumbCache.setObject(img, forKey: stableKey)
            await MainActor.run { self.imageThumb = img }
        } catch {
            // Silent failure: keep neutral placeholder.
        }
    }

    private func hydrateVideoPosterIfNeeded() async {
        if BackendDetailPreviewCache.videoPosterCache.object(forKey: stableKey) != nil { return }
        if poster != nil { return }
        guard let u = url else { return }
        let img = await generatePoster(u)
        guard !Task.isCancelled, let img else { return }
        BackendDetailPreviewCache.videoPosterCache.setObject(img, forKey: stableKey)
        await MainActor.run { self.poster = img }
    }

    private func generatePoster(_ url: URL) async -> UIImage? {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let img = AttachmentStore.generateVideoPoster(url: url)
                continuation.resume(returning: img)
            }
        }
    }
}

