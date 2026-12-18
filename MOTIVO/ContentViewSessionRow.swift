import SwiftUI
import CryptoKit
import CoreData
import Combine
#if canImport(UIKit)
import UIKit
#endif
#if canImport(Photos)
import Photos
#endif

struct SessionRow: View {
    @ObservedObject var session: Session
    let scope: FeedScope
    @Binding var selectedThread: String?
    @Binding var activeUserFilterUserID: String?
    let activeEnsembleMemberUserIDs: Set<String>
    @Binding var filtersExpanded: Bool

    @Environment(\.managedObjectContext) private var ctx
    @EnvironmentObject private var auth: AuthManager
    @EnvironmentObject private var appModeManager: AppModeManager

    // Force refresh when any Attachment belonging to this session changes (e.g., isThumbnail toggled in Add/Edit)
    @State private var _refreshTick: Int = 0

    //@State private var showDetailFromComment: Bool = false // replaced per instructions
    @State private var isCommentsPresented: Bool = false
    @State private var showPeek: Bool = false
    @State private var isSavedLocal: Bool = false
    @AppStorage("hasSeenSaveHint_v1") private var hasSeenSaveHint: Bool = false
    @State private var showSaveHint: Bool = false
    @State private var saveHintToken = UUID()
    @State private var isShareSheetPresented: Bool = false
    @State private var isSharing: Bool = false
    @State private var errorLine: String? = nil

    #if canImport(UIKit)
    @State private var remoteAvatar: UIImage? = nil
    #endif
    @State private var likeCountLocal: Int = 0
    @State private var commentCountLocal: Int = 0
    @ObservedObject private var commentsStore = CommentsStore.shared
    @ObservedObject private var commentPresence = CommentPresenceStore.shared

    init(
        session: Session,
        scope: FeedScope,
        selectedThread: Binding<String?>,
        activeUserFilterUserID: Binding<String?>,
        activeEnsembleMemberUserIDs: Set<String>,
        filtersExpanded: Binding<Bool>
    ) {
        self._session = ObservedObject(initialValue: session)
        self.scope = scope
        self._selectedThread = selectedThread
        self._activeUserFilterUserID = activeUserFilterUserID
        self.activeEnsembleMemberUserIDs = activeEnsembleMemberUserIDs
        self._filtersExpanded = filtersExpanded
    }

    private var feedTitle: String { SessionActivity.feedTitle(for: session) }
    private var feedSubtitle: String { SessionActivity.feedSubtitle(for: session) }

    private var subtitleParts: [String] {
        // Split the existing subtitle by commas, trimming whitespace
        feedSubtitle
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private var dateTimeLine: String? {
        guard let date = session.value(forKey: "timestamp") as? Date else { return nil }
        return "\(Self.sessionRowDateFormatter.string(from: date)) at \(Self.sessionRowTimeFormatter.string(from: date))"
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

    private var journalThreadLabel: String? {
        ThreadLabelSanitizer.sanitize(session.threadLabel ?? "", maxLength: 32)
    }

    private var accessibilitySummary: String {
        [feedTitle, instrumentActivityLine, dateTimeLine].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ". ")
    }

    private static let sessionRowDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = .current
        f.setLocalizedDateFormatFromTemplate("d MMMM yyyy")
        return f
    }()

    private static let sessionRowTimeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = .current
        f.setLocalizedDateFormatFromTemplate("j:mm")
        return f
    }()

    private var sessionUUID: UUID? { session.value(forKey: "id") as? UUID }
    private var isPrivatePost: Bool { session.isPublic == false }

    private var sessionIDForComments: UUID? {
        if let real = sessionUUID { return real }
        let uri = session.objectID.uriRepresentation().absoluteString
        return stableUUID(from: uri)
    }

    private var commentsCount: Int {
        guard let id = sessionIDForComments else { return 0 }
        return commentsStore.comments(for: id).count
    }

    var hasComments: Bool {
        guard let id = sessionIDForComments else { return false }
        if auth.isConnected {
            return CommentPresenceStore.shared.hasComments(postID: id)
        }
        return commentsCount > 0
    }

    /// Effective viewer ID, respecting DEBUG override, then Auth, then PersistenceController.
    private var viewerUserID: String? {
        #if DEBUG
        if let override = UserDefaults.standard.string(forKey: "Debug.currentUserIDOverride"),
           !override.isEmpty {
            return override
        }
        #endif

        // Local sessions are keyed by the Apple (local) user ID, not the Supabase UUID.
        // Using backendUserID here causes SessionRow to treat the owner as a non-owner in connected mode.
        if let authID = auth.currentUserID?.trimmingCharacters(in: .whitespacesAndNewlines),
           !authID.isEmpty {
            return authID
        }

        // Fallback (mirrors legacy behavior when AuthManager hasn't populated currentUserID yet)
        return PersistenceController.shared.currentUserID
    }

    private func stableUUID(from string: String) -> UUID {
        // Deterministic UUID v5-like using SHA256 first 16 bytes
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

    private var attachments: [Attachment] {
        (session.attachments as? Set<Attachment>).map { Array($0) } ?? []
    }

    // Attachments included with the post (non-private). The feed thumbnail must come from this set.
    private var includedAttachments: [Attachment] {
        attachments.filter { !isPrivate($0) }
    }

    /// Owner's local Feed card uses only the shared preview, even for a private star.
    private var favoriteAttachment: Attachment? {
        pickFavoriteAttachment(from: includedAttachments)
    }

    // Visible attachments for the current viewer (owner sees all; others see non-private only)
    private var visibleAttachments: [Attachment] {
        if viewerIsOwner { return attachments }
        return attachments.filter { !isPrivate($0) }
    }

    private var extraAttachmentCount: Int {
        visibleAttachments.count
    }

    private var viewerIsOwner: Bool {
        // Compare session.ownerUserID to the effective viewer ID, if available
        guard let viewer = viewerUserID, let owner = session.ownerUserID else { return false }
        return viewer == owner
    }

    private var activeHeaderFilterOwnerID: String? {
        let owner = (session.ownerUserID ?? (viewerIsOwner ? viewerUserID : nil))?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let owner, !owner.isEmpty else { return nil }
        return owner
    }

    private var isHeaderFilterActive: Bool {
        guard scope == .all else { return false }
        return isActiveUserFilter(activeHeaderFilterOwnerID, activeUserFilterUserID: activeUserFilterUserID)
            || isActiveEnsembleMember(activeHeaderFilterOwnerID, activeEnsembleMemberUserIDs: activeEnsembleMemberUserIDs)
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

    private func isPrivate(_ att: Attachment) -> Bool {
        let id = att.value(forKey: "id") as? UUID
        // Resolve a stable URL if possible
        let url = attachmentFileURL(att)
        return AttachmentPrivacy.isPrivate(id: id, url: url)
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            VStack(alignment: .leading, spacing: 6) {
                // Identity header
                if scope != .mine,
                   let ownerIDNonEmpty = activeHeaderFilterOwnerID,
                   !ownerIDNonEmpty.isEmpty {
                    HStack(alignment: .center, spacing: 8) {
                        HStack(alignment: .center, spacing: 8) {
                            // Avatar 32pt circle
                            Button(action: { showPeek = true }) {
                            Group {
                                #if canImport(UIKit)
                                let ownerAvatarKey = viewerIsOwner ? (auth.backendAvatarKey?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "") : ""
                                let ownerAvatarCacheKey = "avatars|\(ownerAvatarKey)"

                                if let img = ProfileStore.avatarImage(for: ownerIDNonEmpty) {
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFill()
                                } else if viewerIsOwner, !ownerAvatarKey.isEmpty, let cached = RemoteAvatarImageCache.get(ownerAvatarCacheKey) {
                                    Image(uiImage: cached)
                                        .resizable()
                                        .scaledToFill()
                                } else if viewerIsOwner, !ownerAvatarKey.isEmpty, let remoteAvatar {
                                    Image(uiImage: remoteAvatar)
                                        .resizable()
                                        .scaledToFill()
                                } else {
                                    // If viewer is owner, derive initials from Profile.name; else show a neutral 'U'
                                    let initials: String = {
                                        if viewerIsOwner {
                                            let req: NSFetchRequest<Profile> = Profile.fetchRequest()
                                            req.fetchLimit = 1
                                            if let ctx = session.managedObjectContext,
                                               let p = try? ctx.fetch(req).first,
                                               let n = p.name, !n.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                                let words = n.trimmingCharacters(in: .whitespacesAndNewlines)
                                                    .components(separatedBy: .whitespacesAndNewlines)
                                                    .filter { !$0.isEmpty }
                                                if words.count == 1 { return String(words[0].prefix(1)).uppercased() }
                                                let first = words.first?.first.map { String($0).uppercased() } ?? ""
                                                let last = words.last?.first.map { String($0).uppercased() } ?? ""
                                                let combo = (first + last)
                                                return combo.isEmpty ? "Y" : combo
                                            }
                                            return "Y"
                                        } else {
                                            return "U"
                                        }
                                    }()
                                    ZStack {
                                        Circle().fill(Color.gray.opacity(0.2))
                                        Text(initials)
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundStyle(Theme.Colors.secondaryText)
                                    }
                                    .task(id: ownerAvatarKey) {
                                        guard viewerIsOwner, !ownerAvatarKey.isEmpty else {
                                            remoteAvatar = nil
                                            return
                                        }
                                        if RemoteAvatarImageCache.get(ownerAvatarCacheKey) != nil { return }
                                        if let ui = await RemoteAvatarPipeline.fetchAvatarImageIfNeeded(avatarKey: ownerAvatarKey) {
                                            remoteAvatar = ui
                                        }
                                    }
                                }
                                #else
                                ZStack {
                                    Circle().fill(Color.gray.opacity(0.2))
                                    Text("U").font(.system(size: 12, weight: .bold)).foregroundStyle(.secondary)
                                }
                                #endif
                            }
                            .frame(width: 32, height: 32)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(.black.opacity(0.06), lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        // Name and optional location on one line
                        let realName: String = {
                            // Source of truth: Core Data Profile.name for current device's user only.
                            // For other users (future), fallback to a neutral label.
                            if viewerIsOwner {
                                let req: NSFetchRequest<Profile> = Profile.fetchRequest()
                                req.fetchLimit = 1
                                if let ctx = session.managedObjectContext,
                                   let p = try? ctx.fetch(req).first,
                                   let n = p.name, !n.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    return n
                                }
                                return "You"
                            } else {
                                return "User"
                            }
                        }()

                        let loc: String = {
                            if viewerIsOwner {
                                let local = ProfileStore.location(for: ownerIDNonEmpty).trimmingCharacters(in: .whitespacesAndNewlines)
                                if !local.isEmpty { return local }

                                let canonicalOwner = auth.backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                                if !canonicalOwner.isEmpty {
                                    if let acct = BackendFeedStore.shared.directoryAccountsByUserID[canonicalOwner],
                                       let s = acct.location?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines), !s.isEmpty {
                                        return s
                                    }
                                    let lower = canonicalOwner.lowercased()
                                    if let acct = BackendFeedStore.shared.directoryAccountsByUserID[lower],
                                       let s = acct.location?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines), !s.isEmpty {
                                        return s
                                    }
                                }
                                return ""
                            }
                            if let acct = BackendFeedStore.shared.directoryAccountsByUserID[ownerIDNonEmpty],
                               let s = acct.location?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines), !s.isEmpty {
                                return s
                            }
                            let lower = ownerIDNonEmpty.lowercased()
                            if let acct = BackendFeedStore.shared.directoryAccountsByUserID[lower],
                               let s = acct.location?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines), !s.isEmpty {
                                return s
                            }
                            return ""
                        }()

                        VStack(alignment: .leading, spacing: 2) {
                            Text(realName)
                                .font(.subheadline.weight(.semibold))
                            if !loc.isEmpty {
                                Text(loc)
                                    .font(.footnote)
                                    .foregroundStyle(Theme.Colors.secondaryText)
                            }
                        }
                        

                        }
                        .background(
                            identityHeaderHighlight
                                .padding(.trailing, -12)
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            toggleHeaderUserFilter(ownerID: ownerIDNonEmpty)
                        }
                        .accessibilityLabel(isHeaderFilterActive ? "Clear user filter" : "Filter feed to this user")

                        Spacer(minLength: 0)
                    }
                    .padding(.bottom, 0) // tighter feed identity-to-title spacing
                }

                if scope != .mine, let dt = dateTimeLine {
                    Text(dt)
                        .font(.caption2)
                        .foregroundStyle(Theme.Colors.secondaryText)
                        .lineLimit(1)
                        .padding(.bottom, 1)
                        .accessibilityLabel("Date and time")
                        .accessibilityIdentifier("row.datetime")
                }

                if scope != .mine && session.isThought {
                    if let header = session.thoughtHeader {
                        let splitHeader = splitThoughtLead(header)
                        (
                            Text(splitHeader.lead)
                                .font(Theme.Text.body.weight(.semibold))
                                .foregroundColor(Color.primary.opacity(0.86))
                            +
                            Text(splitHeader.remainder)
                                .font(Theme.Text.body)
                                .foregroundColor(Color.primary.opacity(0.78))
                        )
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("row.title")
                    }

                    if let body = session.thoughtBodyPreview {
                        Text(body)
                            .font(Theme.Text.body)
                            .foregroundStyle(Theme.Colors.secondaryText.opacity(0.88))
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 1)
                            .accessibilityIdentifier("row.subtitle")
                    }

                    if let fav = favoriteAttachment {
                        HStack(alignment: .center, spacing: 8) {
                            SingleAttachmentPreview(attachment: fav)
                            Spacer(minLength: 0)
                        }
                        .padding(.top, 6)

                        if let sid = sessionUUID {
                            interactionRow(sessionID: sid, attachmentCount: extraAttachmentCount)
                                .padding(.top, 6)
                        }
                    } else if let sid = sessionUUID {
                        interactionRow(sessionID: sid, attachmentCount: extraAttachmentCount)
                            .padding(.top, 6)
                    }
                } else {
                    // Title only (paperclip removed)
                    Text(feedTitle)
                        .font(.headline)
                        .lineLimit(2)
                        .truncationMode(.tail)
                        .accessibilityIdentifier("row.title")

                    // Instrument / Activity subtitle (metadata) — Thread pill when present (local-only)
                    let metaLine = instrumentActivityLine
                    let thread = journalThreadLabel

                    if let thread, !thread.isEmpty {
                        HStack(alignment: .firstTextBaseline, spacing: 7) {
                            Button {
                                if selectedThread == thread {
                                    selectedThread = nil
                                } else {
                                    selectedThread = thread
                                }
                            } label: {
                                Text(thread)
                                    .font(Theme.Text.body)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(Color(uiColor: selectedThread == thread ? .systemGray2 : .tertiarySystemFill),
                                                in: Capsule())
                            }
                            .buttonStyle(.plain)

                            if !metaLine.isEmpty {
                                Text("·")
                                    .font(Theme.Text.body)

                                Text(metaLine)
                                    .font(Theme.Text.body)
                                    .lineLimit(2)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(.top, 3)
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("Instrument and activity")
                        .accessibilityIdentifier("row.subtitle")
                    } else if !metaLine.isEmpty {
                        Text(metaLine)
                            .font(Theme.Text.body)
                            .lineLimit(2)
                            .padding(.top, 3)
                            .accessibilityLabel("Instrument and activity")
                            .accessibilityIdentifier("row.subtitle")
                    }

                    if let fav = favoriteAttachment, viewerIsOwner || !isPrivate(fav) {
                        HStack(spacing: 8) {
                            SingleAttachmentPreview(attachment: fav)
                            Spacer()
                        }
                        .padding(.top, 2)
                    }
                    if let sid = sessionUUID {
                        interactionRow(sessionID: sid, attachmentCount: extraAttachmentCount)
                            .padding(.top, 6)
                    }
                }
            }
        }
        .padding(.vertical, !attachments.isEmpty ? 10 : 6)
        .id(_refreshTick)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityIdentifier("row.openDetail")
        .onReceive(NotificationCenter.default.publisher(for: .NSManagedObjectContextObjectsDidChange)) { note in
            guard let updates = note.userInfo?[NSUpdatedObjectsKey] as? Set<NSManagedObject> else { return }
            if updates.contains(where: { ($0 as? Attachment)?.session == self.session }) {
                _refreshTick &+= 1
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification).receive(on: RunLoop.main)) { _ in
            _refreshTick &+= 1
            // The favourite lives in UserDefaults; a change made elsewhere
            // (another screen, or a sync import) must show without rebuilding the row.
            if let sid = sessionUUID, let vid = viewerUserID {
                let now = FeedInteractionStore.isSaved(sid, viewerUserID: vid)
                if now != isSavedLocal { isSavedLocal = now }
            }
        }
        .task(id: sessionUUID) {
            if let sid = sessionUUID {
                if let vid = viewerUserID {
                isSavedLocal = FeedInteractionStore.isSaved(sid, viewerUserID: vid)
            } else {
                isSavedLocal = false
            }
                // 8H-A: no counts
                commentCountLocal = FeedInteractionStore.commentCount(sid)
            }
        }
        .onReceive(commentsStore.objectWillChange) { _ in
            // Update only when we can resolve a stable comments ID
            if let sid = sessionIDForComments {
                commentCountLocal = commentsStore.comments(for: sid).count
            }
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
        .sheet(isPresented: $showPeek) {
            let viewer = viewerUserID ?? ""
            let owner = session.ownerUserID ?? ""
            // Invariant: self-peek must never render follow gating in any mode.
            let ownerForPeek = (owner.isEmpty || owner == viewer) ? (viewer.isEmpty ? owner : viewer) : owner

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

    @ViewBuilder
    private func interactionRow(sessionID: UUID, attachmentCount: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if showSaveHint {
                saveHintView
            }

            HStack(alignment: .firstTextBaseline, spacing: 16) {
            // Like
            Button(action: {
                #if canImport(UIKit)
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                #endif
                let vid = viewerUserID ?? "unknown"
                let newState = FeedInteractionStore.toggleSaved(sessionID, viewerUserID: vid)
                isSavedLocal = newState
                if !hasSeenSaveHint {
                    presentSaveHint()
                    hasSeenSaveHint = true
                }
                // 8H-A: no counts

            }) {
                HStack(spacing: 6) {
                    Image(systemName: isSavedLocal ? "heart.fill" : "heart")
                        .foregroundStyle(isSavedLocal ? Color.red.opacity(0.75) : Theme.Colors.secondaryText)
                }
                .font(.system(size: 18, weight: .semibold))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isSavedLocal ? "Remove from Favourites" : "Add to Favourites")

            if scope != .mine {
                if appModeManager.canComment {
                    // Comment (opens comments sheet)
                    Button(action: {
                        // 9D.2: gate comment entry points based on backend follow state (until comments are server-backed)
                        if sessionIDForComments != nil {
                            if viewerIsOwner {
                                isCommentsPresented = true
                            } else if let owner = session.ownerUserID, FollowStore.shared.isFollowing(owner) {
                                isCommentsPresented = true
                            } else {
                                // Fail closed: do nothing.
                            }
                        }
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: hasComments ? "text.bubble" : "bubble.right")
                                .foregroundStyle(Theme.Colors.secondaryText)
                        }
                        .font(.system(size: 18, weight: .semibold))

                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Comments")
                }

                // Share (owner-only)
                if appModeManager.canForwardPost && viewerIsOwner {
                    Button(action: {
                        isShareSheetPresented = true
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "square.and.arrow.up")
                                .foregroundStyle(Theme.Colors.secondaryText)
                        }
                        .contentShape(Rectangle())
                        .font(.system(size: 18, weight: .semibold))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Share")
                }
            }

            Spacer(minLength: 0)

            if attachmentCount > 0 {
                AttachmentCountBadge(count: attachmentCount)
            }
        }
        .padding(.top, -2)
        .font(.subheadline)
        .accessibilityElement(children: .contain)
        .sheet(isPresented: $isShareSheetPresented) {
            ShareToFollowerSheet(postID: sessionID, isPresented: $isShareSheetPresented)
        }
        }
    }

    private func shareText() -> String {
        let title = SessionActivity.feedTitle(for: session)
        return "Check out my session: \(title) — via Études"
    }
}
