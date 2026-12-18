// CHANGE-ID: 20260520_211500_ContentViewRowExtractionPass1
// SCOPE: ContentView RemotePostRowTwin extraction only; moved unchanged from ContentView except file-scope access required for separate compilation.
// SEARCH-TOKEN: 20260520_211500_ContentViewRowExtractionPass1

import SwiftUI
import CoreData
import Combine
#if canImport(UIKit)
import UIKit
#endif
#if canImport(Photos)
import Photos
#endif

struct RemotePostRowTwin: View {
    let post: BackendPost
    let scope: FeedScope
    let viewerUserID: String?
    @Binding var activeUserFilterUserID: String?
    let activeEnsembleMemberUserIDs: Set<String>
    let playback: FeedPlayback
    let open: () -> Void

    @Environment(\.managedObjectContext) private var ctx
    @EnvironmentObject private var auth: AuthManager
    @ObservedObject private var backendFeedStore: BackendFeedStore = BackendFeedStore.shared

    @State private var showPeek: Bool = false
    @State private var isSavedLocal: Bool = false
    @AppStorage("hasSeenSaveHint_v1") private var hasSeenSaveHint: Bool = false
    @State private var showSaveHint: Bool = false
    @State private var saveHintToken = UUID()
    @State private var isRemoteCommentsPresented: Bool = false
    @State private var video: FeedVideoPlayer?
    /// Moves when a preview turns out to be unavailable, so the row chooses again.
    @State private var unavailablePreviewTick: Int = 0

    /// The post's attachment list, or nil while it is not known. A known
    /// list always decides what the row shows, an empty one included.
    private var knownAttachmentRefs: [BackendSessionViewModel.BackendAttachmentRef]? {
        post.attachments == nil ? nil : model.attachmentRefs
    }

    /// What the row shows for attachments (C-270). A preview known to be
    /// unavailable is passed over for the next shared attachment.
    private var attachmentLane: RemotePostAttachmentMetaCache.Meta {
        _ = unavailablePreviewTick
        return RemotePostAttachmentMetaCache.resolve(
            refs: knownAttachmentRefs,
            updatedAt: post.updatedAt,
            cached: RemotePostAttachmentMetaCache.shared.get(post.id),
            isUnavailable: { ref in
                RemotePreviewUnavailable.shared.contains(
                    RemotePreviewCache.key(postID: post.id, bucket: ref.bucket, path: ref.path, postUpdatedAt: post.updatedAt))
            })
    }

    private var effectiveHasAttachments: Bool { attachmentLane.hasAny }

    private var effectiveFavAttachmentRef: BackendSessionViewModel.BackendAttachmentRef? { attachmentLane.fav }

    private var effectiveExtraAttachmentCount: Int { attachmentLane.extraCount }

    /// Records what a known list shows, so it replaces whatever was held
    /// for an earlier edit of the post. An unknown list records nothing.
    private func updateAttachmentMetaCacheIfNeeded() {
        guard knownAttachmentRefs != nil else { return }
        RemotePostAttachmentMetaCache.shared.set(post.id, attachmentLane)
    }

    @ViewBuilder
    private func attachmentLanePlaceholder(size: CGFloat = FEED_IMAGE_VIDEO_THUMB) -> some View {
        RoundedRectangle(cornerRadius: FEED_THUMB_CORNER, style: .continuous)
            .fill(Color.secondary.opacity(0.08))
            .frame(width: size, height: size)
            .overlay(
                RoundedRectangle(cornerRadius: FEED_THUMB_CORNER, style: .continuous)
                    .strokeBorder(Color.secondary.opacity(0.06), lineWidth: 1)
            )
            .accessibilityHidden(true)
    }


    private var viewerIsOwner: Bool {
        guard let viewer = viewerUserID?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              let owner = post.ownerUserID?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              !viewer.isEmpty, !owner.isEmpty else { return false }
        return viewer == owner
    }

    private var isHeaderFilterActive: Bool {
        guard scope == .all else { return false }
        return isActiveUserFilter(ownerIDNonEmpty, activeUserFilterUserID: activeUserFilterUserID)
            || isActiveEnsembleMember(ownerIDNonEmpty, activeEnsembleMemberUserIDs: activeEnsembleMemberUserIDs)
    }

    private func toggleHeaderUserFilter(ownerID: String) {
        guard scope == .all else { return }
        if isActiveUserFilter(ownerID, activeUserFilterUserID: activeUserFilterUserID) {
            activeUserFilterUserID = nil
        } else {
            activeUserFilterUserID = ownerID
        }
    }

    private var identityHeaderHighlight: some View {
        Capsule(style: .continuous)
            .fill(isHeaderFilterActive ? Color(uiColor: .systemGray5) : .clear)
    }

    private var ownerIDNonEmpty: String? {
        if let o = post.ownerUserID, !o.isEmpty { return o }
        return viewerIsOwner ? (viewerUserID ?? nil) : nil
    }

    private var resolvedDirectoryAccount: DirectoryAccount? {
        // Resolve reactively from BackendFeedStore so the row updates when directory hydration completes.
        if let ownerRaw = post.ownerUserID?.trimmingCharacters(in: .whitespacesAndNewlines),
           !ownerRaw.isEmpty {
            if let exact = backendFeedStore.directoryAccountsByUserID[ownerRaw] { return exact }
            let lower = ownerRaw.lowercased()
            if let byLower = backendFeedStore.directoryAccountsByUserID[lower] { return byLower }
        }
        return nil
    }

    private var model: BackendSessionViewModel {
        BackendSessionViewModel(post: post, currentUserID: (viewerUserID ?? ""))
    }

    private var isThoughtPost: Bool {
        BackendThoughtRules.isThought(post: post, model: model)
    }

    private var thoughtDateTimeLine: String {
        JournalRowDate.text(timestampDate, includesYear: true)
    }

    private var activityName: String {
        if let label = post.activityLabel?.trimmingCharacters(in: .whitespacesAndNewlines),
           !label.isEmpty {
            return label
        }
        if let type = post.activityType?.trimmingCharacters(in: .whitespacesAndNewlines),
           !type.isEmpty {
            return type
        }
        return "Practice"
    }

    private var postDescription: String {
        post.activityDetail?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private var instrumentName: String {
        if let inst = post.instrumentLabel?.trimmingCharacters(in: .whitespacesAndNewlines),
           !inst.isEmpty {
            return inst
        }
        return "Instrument"
    }

    private var timestampDate: Date {
        FeedRowItem.parseBackendDate(post.sessionTimestamp)
            ?? FeedRowItem.parseBackendDate(post.createdAt)
            ?? Date()
    }

    private var defaultDescription: String {
        "\(dayPart(for: timestampDate)) \(activityName)"
    }

    private var recognizedDefaultDescriptions: [String] {
        let parts = ["Morning", "Afternoon", "Evening", "Late Night"]
        return parts.map { "\($0) \(activityName)" }
    }

    private var isUsingDefaultDescription: Bool {
        let desc = postDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !desc.isEmpty else { return false }
        if desc.caseInsensitiveCompare(defaultDescription) == .orderedSame { return true }
        return recognizedDefaultDescriptions.contains { desc.caseInsensitiveCompare($0) == .orderedSame }
    }

    private var feedTitle: String {
        // Mirror SessionActivity.feedTitle(for:) rules for BackendPost.
        let d = postDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        if d.isEmpty { return "\(instrumentName) : \(activityName)" }
        if isUsingDefaultDescription { return d }
        return d
    }

    private var feedSubtitle: String {
        // Mirror SessionActivity.feedSubtitle(for:) rules for BackendPost.
        let (timeStr, dateStr) = timeAndDateStrings(for: timestampDate)
        let d = postDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        if d.isEmpty {
            return [timeStr, dateStr].joined(separator: ", ")
        }

        let titleAlreadyContainsActivity = feedTitle
            .range(of: activityName, options: [.caseInsensitive, .diacriticInsensitive]) != nil

        if titleAlreadyContainsActivity {
            return [instrumentName, timeStr, dateStr].joined(separator: ", ")
        } else {
            return [instrumentName, activityName, timeStr, dateStr].joined(separator: ", ")
        }
    }

    private var subtitleParts: [String] {
        // Split the existing subtitle by commas, trimming whitespace
        feedSubtitle
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private var dateTimeLine: String? {
        // Expect last two parts to be time then date; produce 'DATE at TIME'
        let parts = subtitleParts
        guard parts.count >= 2 else { return nil }
        let time = parts[parts.count - 2]
        let date = parts[parts.count - 1]
        return "\(date) at \(time)"
    }

    private var instrumentActivityLine: String {
        // Everything except the last two parts (time/date)
        let parts = subtitleParts
        if parts.count <= 2 {
            return parts.dropLast(max(0, parts.count - 2)).joined(separator: ", ")
        } else {
            return parts.dropLast(2).joined(separator: ", ")
        }
    }

    private func dayPart(for date: Date) -> String {
        // Local time components
        let cal = Calendar.current
        let comps = cal.dateComponents([.hour], from: date)
        let hour = comps.hour ?? 0
        switch hour {
        case 0...4: return "Late Night"
        case 5...11: return "Morning"
        case 12...17: return "Afternoon"
        default: return "Evening" // 18...23
        }
    }

    private func timeAndDateStrings(for date: Date) -> (String, String) {
        let dateFormatter = DateFormatter()
        dateFormatter.doesRelativeDateFormatting = true
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .none

        let timeFormatter = DateFormatter()
        timeFormatter.dateStyle = .none
        timeFormatter.timeStyle = .short

        return (timeFormatter.string(from: date), dateFormatter.string(from: date))
    }

    private var extraAttachmentCount: Int {
        model.attachmentRefs.count
    }

    private var favAttachmentRef: BackendSessionViewModel.BackendAttachmentRef? {
        model.attachmentRefs.first
    }

    @ViewBuilder
    private var identity: some View {
        HStack(spacing: 8) {
            if scope != .mine, let owner = ownerIDNonEmpty {
                Button(action: { showPeek = true }) {
                    DirectoryAvatarCircle(
                        ownerID: owner,
                        displayName: (resolvedDirectoryAccount?.displayName ?? (viewerIsOwner ? "You" : "User")),
                        directoryAvatarKey: (viewerIsOwner ? auth.backendAvatarKey : resolvedDirectoryAccount?.avatarKey),
                        // A: this argument was MISSING, so the version was always nil here and
                        // the component's `.task(id:)` keyed on "<key>|" forever. `avatar_key`
                        // does not change on a replacement — that is C-34's whole premise — so
                        // a same-key replacement never re-ran the pipeline at this site.
                        // Owner is nil to match `directoryAvatarKey` above: the owner's avatar
                        // resolves from the local file first and needs no version.
                        directoryAvatarVersion: (viewerIsOwner ? nil : resolvedDirectoryAccount?.avatarVersion)
                    )
                    .frame(width: 32, height: 32)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(.black.opacity(0.06), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("View profile")

                let realName: String = {
                    if viewerIsOwner {
                        // Owner precedence:
                        // 1) Local Profile.name (Core Data)
                        // 2) resolvedDirectoryAccount.displayName
                        // 3) "You"
                        let req: NSFetchRequest<Profile> = Profile.fetchRequest()
                        req.fetchLimit = 1
                        if let p = try? ctx.fetch(req).first,
                           let nRaw = p.name {
                            let n = nRaw.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !n.isEmpty { return n }
                        }

                        if let acct = resolvedDirectoryAccount {
                            let dn = acct.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !dn.isEmpty { return dn }
                        }

                        return "You"
                    }

                    if let acct = resolvedDirectoryAccount {
                        let dn = acct.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !dn.isEmpty { return dn }
                    }

                    return "User"
                }()
                let loc: String = {
                    if viewerIsOwner {
                        if let canonicalOwner = auth.backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines),
                           !canonicalOwner.isEmpty {
                            let canonicalLocal = ProfileStore.location(for: canonicalOwner).trimmingCharacters(in: .whitespacesAndNewlines)
                            if !canonicalLocal.isEmpty { return canonicalLocal }
                        }

                        let local = ProfileStore.location(for: owner).trimmingCharacters(in: .whitespacesAndNewlines)
                        if !local.isEmpty { return local }

                        if let acct = resolvedDirectoryAccount,
                           let s = acct.location?.trimmingCharacters(in: .whitespacesAndNewlines),
                           !s.isEmpty {
                            return s
                        }

                        if let canonicalOwner = auth.backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines),
                           !canonicalOwner.isEmpty {
                            if let acct = backendFeedStore.directoryAccountsByUserID[canonicalOwner],
                               let s = acct.location?.trimmingCharacters(in: .whitespacesAndNewlines),
                               !s.isEmpty {
                                return s
                            }

                            let lower = canonicalOwner.lowercased()
                            if let acct = backendFeedStore.directoryAccountsByUserID[lower],
                               let s = acct.location?.trimmingCharacters(in: .whitespacesAndNewlines),
                               !s.isEmpty {
                                return s
                            }
                        }

                        return ""
                    }
                    if let acct = backendFeedStore.directoryAccountsByUserID[owner],
                       let s = acct.location?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty {
                        return s
                    }
                    let lower = owner.lowercased()
                    if let acct = backendFeedStore.directoryAccountsByUserID[lower],
                       let s = acct.location?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty {
                        return s
                    }
                    return ""
                }()

                Button {
                    toggleHeaderUserFilter(ownerID: owner)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(realName).font(.subheadline.weight(.semibold))
                        if !loc.isEmpty {
                            Text(loc).font(.footnote).foregroundStyle(Theme.Colors.secondaryText)
                        }
                    }
                    .multilineTextAlignment(.leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .background(identityHeaderHighlight.padding(.horizontal, -8).padding(.vertical, -4))
                .accessibilityLabel(isHeaderFilterActive ? "Clear user filter" : "Filter feed to this user")
                .accessibilityValue(realName)
            }
            Spacer(minLength: 0)
            if !viewerIsOwner {
                HStack(spacing: 0) { actions(postID: post.id) }
                    .padding(.trailing, -10)
                    .padding(.vertical, -5)
            }
        }
    }

    @ViewBuilder
    private var ownerContent: some View {
        if let dt = dateTimeLine {
            Text(isThoughtPost ? thoughtDateTimeLine : dt)
                .font(.caption2)
                .foregroundStyle(Theme.Colors.secondaryText)
                .lineLimit(1)
                .padding(.bottom, 1)
                .accessibilityLabel("Date and time")
                .accessibilityIdentifier("row.datetime")
        }

        if isThoughtPost {
            if let header = post.thoughtHeader {
                let splitHeader = splitThoughtLead(header)
                (
                    Text(splitHeader.lead)
                        .font(.headline.weight(.semibold))
                        .foregroundColor(Color.primary.opacity(0.86))
                    +
                    Text(splitHeader.remainder)
                        .font(.headline.weight(.regular))
                        .foregroundColor(Color.primary.opacity(0.78))
                )
                .lineLimit(2)
                .accessibilityLabel("Thought")
                .accessibilityIdentifier("row.title")
            }

            if let body = post.thoughtBodyPreview {
                Text(body)
                    .font(Theme.Text.body)
                    .foregroundStyle(Theme.Colors.secondaryText)
                    .lineLimit(2)
                    .padding(.top, 3)
                    .accessibilityIdentifier("row.subtitle")
            }
        } else {
            // Title only (paperclip removed)
            Text(feedTitle)
                .font(.headline)
                .lineLimit(2)
                .accessibilityLabel("Session title")
                .accessibilityIdentifier("row.title")

            // Activity subtitle (metadata)
            if !instrumentActivityLine.isEmpty {
                Text(instrumentActivityLine)
                    .font(Theme.Text.body)
                    .lineLimit(2)
                    .padding(.top, 3)
                    .accessibilityLabel(instrumentActivityLine)
                    .accessibilityIdentifier("row.subtitle")
            }
        }

        // Attachment preview (twin placement to SessionRow)
        if effectiveHasAttachments {
            HStack(alignment: .center, spacing: 8) {
                if let fav = effectiveFavAttachmentRef {
                    RemoteAttachmentPreview(ref: fav, postID: post.id, postUpdatedAt: post.updatedAt,
                                            onUnavailable: { _ in unavailablePreviewTick &+= 1 })
                } else {
                    attachmentLanePlaceholder()
                }
                Spacer()
            }
            .padding(.top, 2)

            interactionRow(postID: post.id, attachmentCount: effectiveExtraAttachmentCount)
                .padding(.top, 6)
        } else {
            interactionRow(postID: post.id, attachmentCount: effectiveExtraAttachmentCount)
                .padding(.top, 6)
        }
    }

    /// Use only the post payload and the preview cache for this edit.
    /// Local Journal material is never consulted for a follower's preview.
    private var sharedContent: some View {
        let model = self.model
        let thought = BackendThoughtRules.isThought(post: post, model: model)
        let info = thought ? nil : DetailSessionInfo(title: model.activityDetail, instrument: model.instrumentLabel,
                                                     activity: model.activityLabel, seconds: model.durationSeconds ?? 0, focus: nil)
        let lane = attachmentLane
        let recording = lane.fav.flatMap { ref -> FeedRecordingStrip? in
            guard ref.kind == .audio else { return nil }
            return FeedRecordingStrip(feed: playback, postID: post.id, preview: ref,
                                      attachments: model.attachmentRefs, count: lane.totalCount, open: openPost)
        }
        return EntryRowPreview(
            title: thought ? model.thoughtHeader : info?.title,
            info: info, date: timestampDate, seconds: thought ? nil : model.durationSeconds,
            notes: thought ? model.thoughtBodyPreview ?? "" : EntryRowNotes.preview(model.notes),
            count: lane.totalCount, hasVisual: lane.hasAny && recording == nil,
            audioTitle: nil, recording: recording
        ) {
            if let fav = lane.fav {
                let thumbnail = RemoteAttachmentPreview(
                    ref: fav, postID: post.id, postUpdatedAt: post.updatedAt, visualSize: 74,
                    playableVideo: fav.kind == .video, onUnavailable: { _ in unavailablePreviewTick &+= 1 })
                if fav.kind == .video {
                    Button {
                        playback.stop()
                        video = FeedVideoPlayer(ref: fav)
                    } label: { thumbnail }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Play video \(fav.displayName ?? "")")
                    .accessibilityIdentifier("feed.video")
                } else {
                    thumbnail
                }
            } else {
                attachmentLanePlaceholder(size: 74)
            }
        } action: { EmptyView() }
    }

    private func openPost() {
        playback.openDetail(post.id, hasStrip: !viewerIsOwner && effectiveFavAttachmentRef?.kind == .audio)
        open()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: viewerIsOwner ? 6 : 12) {
            identity
            if viewerIsOwner {
                ownerContent
            } else {
                sharedContent
                if showSaveHint { saveHintView }
            }
        }
        .padding(.vertical, viewerIsOwner ? (effectiveHasAttachments ? 10 : 6) : 0)
        .contentShape(Rectangle())
        .onTapGesture(perform: openPost)
        .fullScreenCover(item: $video) { $0 }
        .onDisappear { playback.leaveRow(post.id) }
        .onChange(of: showPeek || isRemoteCommentsPresented) { _, presented in
            if presented { playback.stop() }
        }
        .onAppear {
            updateAttachmentMetaCacheIfNeeded()
            // Keep initial saved state in sync for this viewer + post.
            let vid = (viewerUserID ?? "unknown")
            isSavedLocal = FeedInteractionStore.isSaved(post.id, viewerUserID: vid)
        }
        .onChange(of: model.attachmentRefs) { _, _ in
            playback.leaveRow(post.id)
            updateAttachmentMetaCacheIfNeeded()
        }
        .onChange(of: post.updatedAt) { _, _ in
            playback.leaveRow(post.id)
            updateAttachmentMetaCacheIfNeeded()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("row.openDetail")
        .sheet(isPresented: $showPeek) {
            let viewer = viewerUserID ?? ""
            let owner = post.ownerUserID ?? ""
            // Invariant: self-peek must never render follow gating in any mode.
            let ownerForPeek = (owner.isEmpty || owner == viewer) ? (viewer.isEmpty ? owner : viewer) : owner

            // CHANGE-ID: 20260211_142500_ContentView_PPV_RemotePeek_InjectDirectoryIdentity
            // SCOPE: Feed remote row ProfilePeekView must receive directory identity (name/location/avatar/instruments) to avoid "User •" fallback; no UI/layout changes.
            let acct = BackendFeedStore.shared.directoryAccountsByUserID[ownerForPeek]
                    ?? BackendFeedStore.shared.directoryAccountsByUserID[ownerForPeek.lowercased()]

            ProfilePeekView(
                ownerID: ownerForPeek,
                directoryDisplayName: acct?.displayName,
                directoryLocation: acct?.location,
                directoryAvatarKey: acct?.avatarKey,
                directoryAvatarVersion: acct?.avatarVersion,
                directoryInstruments: acct?.instruments
            )
                .environment(\.managedObjectContext, ctx)
                .environmentObject(auth)
                .profilePeekPanel()
        }
        .sheet(isPresented: $isRemoteCommentsPresented) {
            let owner = (post.ownerUserID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
            let viewer = (viewerUserID ?? auth.backendUserID ?? auth.currentUserID)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !owner.isEmpty, !viewer.isEmpty {
                CommentsView(
                    postID: post.id,
                    ownerUserID: owner,
                    viewerUserID: viewer,
                    ownerDisplayName: resolvedDirectoryAccount?.displayName,
                    placeholderAuthor: "You"
                )
                .environment(\.managedObjectContext, ctx)
                .environmentObject(auth)
            } else {
                EmptyView()
            }
        }

    }


// CHANGE-ID: 20260304_165600_FeedFilter_ThreadParityMenuSize_7c1a
// SCOPE: Feed Filter: keep strict parity; increase selector closed-state size to match prior Picker.menu label
// SEARCH-TOKEN: 20260210_181900_Phase15_Step2_AvatarRenderCache_DIR_AVATAR_VIEW
#if canImport(UIKit)
private struct DirectoryAvatarCircle: View {
    let ownerID: String
    let displayName: String
    let directoryAvatarKey: String?
    /// C-34: `account_directory.avatar_version`.
    ///
    /// A: REQUIRED, deliberately — and it is `let` for that reason, not `var`.
    ///
    /// It was `var … = nil` so that call sites "need no change", and the one
    /// call site this component has then omitted it, silently, for as long as
    /// the version signal has existed. **Dropping the `= nil` alone would not
    /// have fixed that:** the memberwise initialiser gives an Optional `var` an
    /// implicit nil default, so the argument would still be omittable. A `let`
    /// with no initial value is what makes omission a COMPILE ERROR — verified
    /// with a standalone compiler probe, not assumed. Pass nil explicitly for
    /// the owner, whose avatar resolves from the local file first.
    let directoryAvatarVersion: String?

    @State private var remoteAvatar: UIImage? = nil

    var body: some View {
        let key = directoryAvatarKey?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let cacheKey = "avatars|\(key)"

        return Group {
            if let img = ProfileStore.avatarImage(for: ownerID) {
                Image(uiImage: img).resizable().scaledToFill()
            } else if !key.isEmpty, let cached = RemoteAvatarImageCache.get(cacheKey) {
                Image(uiImage: cached).resizable().scaledToFill()
            } else if !key.isEmpty, let remoteAvatar {
                Image(uiImage: remoteAvatar).resizable().scaledToFill()
            } else {
                ZStack {
                    Circle().fill(Color.gray.opacity(0.2))
                    Text(initials(from: displayName))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.Colors.secondaryText)
                }
            }
        }
        // C-34: version is part of the identity, and the cache pre-check is
        // REMOVED — it read the cache before the pipeline could invalidate it, so
        // a replacement would have returned the stale image for the life of this
        // long-lived feed row, which is the worst site in the register.
        .task(id: "\(key)|\(directoryAvatarVersion ?? "")") {
            guard !key.isEmpty else {
                remoteAvatar = nil
                return
            }
            if let ui = await RemoteAvatarPipeline.fetchAvatarImageIfNeeded(
                avatarKey: key, version: directoryAvatarVersion) {
                remoteAvatar = ui
            }
        }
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
}
#endif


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

    private var controlColor: Color {
        viewerIsOwner ? Theme.Colors.secondaryText : EntryStyle.link
    }

    @ViewBuilder
    private func actions(postID: UUID) -> some View {
        // Save (viewer-local)
        Button(action: {
            #if canImport(UIKit)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            #endif
            let vid = viewerUserID ?? "unknown"
            let newState = FeedInteractionStore.toggleSaved(postID, viewerUserID: vid)
            isSavedLocal = newState
            if !hasSeenSaveHint {
                presentSaveHint()
                hasSeenSaveHint = true
            }
        }) {
            HStack(spacing: 6) {
                Image(systemName: isSavedLocal ? "heart.fill" : "heart")
                    .foregroundStyle(isSavedLocal ? Color.red.opacity(0.75) : controlColor)
            }
            .font(.system(size: 18, weight: .semibold))
            .frame(width: viewerIsOwner ? nil : 44, height: viewerIsOwner ? nil : 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isSavedLocal ? "Remove from Favourites" : "Add to Favourites")

        // Comment
        Button(action: {
            let owner = (post.ownerUserID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
            let viewer = (viewerUserID ?? auth.backendUserID ?? auth.currentUserID)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !owner.isEmpty, !viewer.isEmpty else { return }
            isRemoteCommentsPresented = true
        }) {
            HStack(spacing: 6) {
                Image(systemName: CommentPresenceStore.shared.hasComments(postID: post.id) ? "text.bubble" : "bubble.right")
                    .foregroundStyle(controlColor)
            }
            .font(.system(size: 18, weight: .semibold))
            .frame(width: viewerIsOwner ? nil : 44, height: viewerIsOwner ? nil : 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Comments")
    }

    private func interactionRow(postID: UUID, attachmentCount: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if showSaveHint { saveHintView }
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                actions(postID: postID)
                Spacer(minLength: 0)
                if attachmentCount > 0 { AttachmentCountBadge(count: attachmentCount) }
            }
            .padding(.top, -2)
            .font(.subheadline)
            .accessibilityElement(children: .contain)
        }
    }

    private func shareText() -> String {
        // Keep this conservative: title + date only.
        var out: [String] = [feedTitle]
        if let dt = dateTimeLine { out.append(dt) }
        return out.joined(separator: "\n")
    }
}
