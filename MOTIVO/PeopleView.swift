// CHANGE-ID: 20260718_ConnectedAttachmentSwipeDelete
// SCOPE: Add a compact custom swipe-to-delete reveal to received attachment rows in Shared with you, using the existing recipient delete path. No resting-layout, navigation, lifecycle, persistence, notification, or other PeopleView changes.
// SEARCH-TOKEN: 20260718_ConnectedAttachmentSwipeDelete
//
// CHANGE-ID: 20260717_ConnectedAttachmentUserFacingName_People
// SCOPE: Prefer optional Connected attachment_name in Shared with you rows, with filename fallback for historical records. No layout or behaviour changes.
// SEARCH-TOKEN: 20260717_ConnectedAttachmentUserFacingName_People
//
// CHANGE-ID: 20260717_ConnectedAttachmentSharing_VisualPolish
// SCOPE: Visual-only refinement of Shared with you attachment rows so sender identity is primary and attachment type is a supporting glyph. No recipient lifecycle, navigation, persistence, notification, save or delete behaviour changes.
// SEARCH-TOKEN: 20260717_ConnectedAttachmentSharing_VisualPolish
//
// CHANGE-ID: 20260518_223800_RelationalUnseenCountCentralization
// SCOPE: Use shared SharedWithYouStore instance for centralized relational unseen count derivation. No UI or semantics changes. the same circular material chevron treatment used in ProfileView. No other UI, layout, or logic changes.
// SEARCH-TOKEN: 20260518_223800_RelationalUnseenCountCentralization

// CHANGE-ID: 20260317_115600_PeopleView_BackChevronAndInset_Fix
// SCOPE: PeopleView — align People header inset with card rhythm and replace swipe-only dismissal with explicit back chevron, correctly scoped to PeopleView only. Visual/navigation only.
// SEARCH-TOKEN: 20260317_115600_PeopleView_BackChevronAndInset_Fix

// CHANGE-ID: 20260216_214800_PeopleView_Responses_NoDuplicateClose
// SCOPE: PeopleView — Responses: when pushing CommentsView via NavigationLink, suppress CommentsView's modal close X so only the system back chevron appears. UI-only.
// SEARCH-TOKEN: 20260216_214800_PeopleView_Responses_NoDuplicateClose

// CHANGE-ID: 20260215_101500_PeopleView_SharedWithYouRowParity_cc2c5330
// SCOPE: PeopleView — Shared-with-you rows: render with PeopleUserRow + trailing timestamp to match Responses row layout. UI-only; no behavior changes.
// SEARCH-TOKEN: 20260215_101500_PeopleView_SharedWithYouRowParity_cc2c5330

// CHANGE-ID: 20260215_171007_PeopleView_ResponsesIdentity_bf5de905
// SCOPE: PeopleView — Responses: normalize latestAuthorUserID UUID casing to lowercase for directory hydration (display name + avatar). No UI/layout changes.
// SEARCH-TOKEN: 20260215_171007_PeopleView_ResponsesIdentity_bf5de905

// CHANGE-ID: 20260215_152200_PeopleView_Responses_ToComments
// SCOPE: PeopleView — Responses: tap navigates to CommentsView (not detail), row uses PeopleUserRow (commenter identity) and subtitle uses post activity description; time label matches CommentsView (HH:mm).
// SEARCH-TOKEN: 20260215_152200_PeopleView_Responses_ToComments

// CHANGE-ID: 20260215_145500_PeopleView_ResponsesSection_FixBraces
// SCOPE: PeopleView — fix section helper scoping (close sharedWithYouSection, keep responsesSection at type scope). No UI/logic changes.
// SEARCH-TOKEN: 20260215_145500_PeopleView_ResponsesSection_FixBraces

// CHANGE-ID: 20260212_115900_OwnerShare_PeopleView_SharedWithYou
// SCOPE: PeopleView — add quiet 'Shared with you' section (recipient-side pointers) using Theme tokens. No other UI/layout changes.
// SEARCH-TOKEN: 20260212_115900_OwnerShare_PeopleView_SharedWithYou

// CHANGE-ID: 20260210_211128_P15_Avatars_PeopleLists
// SCOPE: PeopleView: plumb avatar_key into PeopleUserRow for directory search results + follow requests. No UI/layout changes.
// SEARCH-TOKEN: 20260210_211128_P15_Avatars_PeopleLists

//
//  PeopleView.swift
//  MOTIVO
//
//  Created by Samuel Dixon on 16/01/2026.
//
// CHANGE-ID: 20260120_113200_Phase12C_PeopleView_DirectorySearch
// SCOPE: Phase 12C — Wire People "Find" to backend account_directory RPC (search_account_directory). UI remains explicit-query only; no discovery.
// SEARCH-TOKEN: 20260120_113200_Phase12C_PeopleView_DirectorySearch

// CHANGE-ID: 20260117_122600_Phase10D_PeopleView_RequestFilter_LookupStyle
// SCOPE: Phase 10D.1 + 10D.3 — Defensive incoming-requests filtering and remove remaining system-default controls in PeopleView.
// SEARCH-TOKEN: 20260117_122600_Phase10D_PeopleView_RequestFilter_LookupStyle

// CHANGE-ID: 20260121_203420_Phase141_PeopleView_RequestIdentityWiring
// SCOPE: Phase 14.1 — Reuse directory batch resolver for Requests rows; avoid UI fallback to opaque user IDs.
// SEARCH-TOKEN: 20260121_203420_Phase141_PeopleView_RequestIdentityWiring

// CHANGE-ID: 20260205_065749_LocParity_d2c43ded
// SCOPE: Identity data parity — pass optional directory location into ProfilePeekView from People search results.
// SEARCH-TOKEN: 20260205_065749_LocParity_d2c43ded

import SwiftUI

/// Phase 10B — People Hub
/// Requests (conditional) · Intentional lookup (directory) · Connections
/// No counts. No discovery. Calm, ContentView-aligned UI.
struct PeopleView: View {

    @ObservedObject private var followStore = FollowStore.shared
    @ObservedObject private var blockList = BlockList.shared
    @ObservedObject private var unreadCommentsStore = UnreadCommentsStore.shared


    // Owner-Only Share — unread share pointers (recipient-side)
    @StateObject private var sharedWithYouStore = SharedWithYouStore.shared
    @StateObject private var receivedAttachmentStore = ReceivedConnectedAttachmentStore.shared
    @State private var shareOwnerDirectory: [String: DirectoryAccount] = [:]
    @State private var attachmentSenderDirectory: [String: DirectoryAccount] = [:]
    @State private var attachmentDeleteError: String?
    @State private var responseAuthorDirectory: [String: DirectoryAccount] = [:]

    @ObservedObject private var backendFeedStore: BackendFeedStore = BackendFeedStore.shared
    @EnvironmentObject private var auth: AuthManager
    @Environment(\.dismiss) private var dismiss


    @State private var searchText: String = ""
    @State private var searchResults: [DirectoryAccount] = []
    @State private var searchError: String? = nil
    @State private var requestDirectory: [String: DirectoryAccount] = [:]

    @State private var isSearching: Bool = false
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.l) {

                Text("People")
                    .sectionHeader()
                    .padding(.horizontal, Theme.Spacing.l)
                
                // Shared with you (quiet, conditional)
                if !sharedWithYouStore.unreadShares.isEmpty || !receivedAttachmentStore.items.isEmpty {
                    sharedWithYouSection
                }

                // Responses (unread private comments; quiet, conditional)
                if !unreadCommentsStore.unreadGroups.isEmpty {
                    responsesSection
                }

                // Incoming requests (defensive: never surface outgoing requests here)
                if !incomingRequestIDs.isEmpty {
                    requestsSection
                }

                // Intentional lookup (directory-backed)
                lookupSection

                // Connections
                connectionsSection

                // Blocked accounts (only when there are any)
                if !blockList.blocked.isEmpty {
                    blockedSection
                }
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.top, Theme.Spacing.m)
        }
        
        .appBackground()
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                }
                .accessibilityLabel("Close People")
            }
        }
        .alert("Couldn’t Delete Item", isPresented: Binding(
            get: { attachmentDeleteError != nil },
            set: { if !$0 { attachmentDeleteError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(attachmentDeleteError ?? "Please try again.")
        }
        .task {
            // In Backend Preview, this keeps requests/following fresh when opening People.
            await followStore.refreshFromBackendIfPossible()
            // B-51: send anything the server hasn't been told and take its list,
            // so a block or unblock made on another device shows here.
            await blockList.refresh()
        }
        .task {
            await unreadCommentsStore.refresh(force: true)
        }
        .task {
            await sharedWithYouStore.refreshUnreadShares()
        }
        .task {
            await receivedAttachmentStore.refresh()
        }
        .task(id: attachmentSenderIDs) {
            let ids = attachmentSenderIDs
            guard !ids.isEmpty else {
                attachmentSenderDirectory = [:]
                return
            }
            let result = await AccountDirectoryService.shared.resolveAccounts(userIDs: ids)
            if case .success(let map) = result {
                attachmentSenderDirectory = map
            }
        }
        .task(id: shareOwnerIDs) {
            let ids = shareOwnerIDs
            guard !ids.isEmpty else {
                shareOwnerDirectory = [:]
                return
            }
            let result = await AccountDirectoryService.shared.resolveAccounts(userIDs: ids)
            if case .success(let map) = result {
                shareOwnerDirectory = map
            }
        }
        .task(id: responseAuthorIDsTaskToken) {
            let ids = responseAuthorIDs
            guard !ids.isEmpty else {
                responseAuthorDirectory = [:]
                return
            }
            let result = await AccountDirectoryService.shared.resolveAccounts(userIDs: ids)
            if case .success(let map) = result {
                responseAuthorDirectory = map
            }
        }
        .task(id: incomingRequestIDs) {
            let ids = incomingRequestIDs
            guard !ids.isEmpty else {
                requestDirectory = [:]
                return
            }
            let result = await AccountDirectoryService.shared.resolveAccounts(userIDs: ids)
            if case .success(let map) = result {
                requestDirectory = map
            }
        }
    }

    // MARK: - Sections

    /// Unread share pointers — we resolve owner identities for a calm, minimal label.
    private var shareOwnerIDs: [String] {
        Array(Set(sharedWithYouStore.unreadShares.map { $0.ownerUserID }))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .sorted()
    }

    private var attachmentSenderIDs: [String] {
        Array(Set(receivedAttachmentStore.items.map { $0.senderUserID.lowercased() }))
            .filter { !$0.isEmpty }
            .sorted()
    }

    private var responseAuthorIDs: [String] {
        // IMPORTANT: normalize to lowercase so String keys match account_directory.user_id casing.
        // UUID().uuidString is uppercase by default; backend IDs are typically lowercase.
        let ids = unreadCommentsStore.unreadGroups
            .compactMap { $0.latestAuthorUserID?.uuidString.lowercased() }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return Array(Set(ids)).sorted()
    }

    private var responseAuthorIDsTaskToken: String {
        responseAuthorIDs.joined(separator: ",")
    }

    private var effectiveBackendUserID: String {
        #if DEBUG
        if BackendEnvironment.shared.isConnected == false,
           let o = UserDefaults.standard.string(forKey: "Debug.backendUserIDOverride")?
                .trimmingCharacters(in: .whitespacesAndNewlines),
           !o.isEmpty {
            return o.lowercased()
        }
        #endif

        return (auth.backendUserID ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }

    private var sharedWithYouSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("Shared with you").sectionHeader()

            ForEach(receivedAttachmentStore.items
                .filter { !blockList.isBlocked($0.senderUserID) }
                .sorted(by: { $0.createdAt > $1.createdAt }), id: \.id) { attachment in
                let senderID = attachment.senderUserID.lowercased()
                let acct = attachmentSenderDirectory[senderID]

                SwipeRevealRow(deleteAccessibilityLabel: attachment.isList ? "Delete received list" : "Delete attachment") {
                    PeopleUserRow(
                        userID: senderID,
                        overrideDisplayName: acct?.displayName ?? "Connected musician",
                        overrideSubtitle: attachment.attachmentName ?? attachment.filename,
                        overrideAvatarKey: acct?.avatarKey,
                        overrideAvatarVersion: acct?.avatarVersion
                    ) {
                        ReceivedConnectedAttachmentDetailView(attachment: attachment)
                    } trailing: {
                        HStack(spacing: Theme.Spacing.s) {
                            Image(systemName: attachmentTypeGlyph(for: attachment))
                                .font(.system(size: 14, weight: .regular))
                                .foregroundStyle(Theme.Colors.secondaryText)
                                .frame(width: 20, height: 20)

                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.Colors.secondaryText.opacity(0.7))
                        }
                    }
                } onDelete: {
                    if !(await receivedAttachmentStore.delete(attachment)) {
                        attachmentDeleteError = receivedAttachmentStore.errorMessage
                    }
                }
            }

            ForEach(sharedWithYouStore.unreadShares
                .filter { !blockList.isBlocked($0.ownerUserID) }
                .sorted(by: { $0.createdAt > $1.createdAt }), id: \.id) { share in
                let acct = shareOwnerDirectory[share.ownerUserID]

                PeopleUserRow(
                    userID: share.ownerUserID,
                    overrideDisplayName: acct?.displayName ?? "Shared post",
                    overrideSubtitle: "Shared a post",
                    overrideAvatarKey: acct?.avatarKey,
                    overrideAvatarVersion: acct?.avatarVersion
                ) {
                    SharedPostDetailHost(
                        share: share,
                        viewerUserID: effectiveBackendUserID,
                        backendFeedStore: backendFeedStore
                    ) {
                        Task { await sharedWithYouStore.markViewed(shareID: share.id) }
                    }
                } trailing: {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(responsesTimeLabel(from: share.createdAt))
                            .font(Theme.Text.meta)
                            .foregroundStyle(Theme.Colors.secondaryText)

                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.Colors.secondaryText.opacity(0.7))
                    }
                }
            }
        }
        .cardSurface()
    }

    private func attachmentTypeGlyph(for attachment: ConnectedAttachment) -> String {
        let mimeType = attachment.mimeType.lowercased()

        if attachment.isList { return "checklist" }
        if mimeType == "application/pdf" { return "doc.richtext" }
        if mimeType.hasPrefix("image/") { return "photo" }
        if mimeType.hasPrefix("audio/") { return "waveform" }
        if mimeType.hasPrefix("video/") { return "video" }

        switch URL(fileURLWithPath: attachment.filename).pathExtension.lowercased() {
        case "pdf":
            return "doc.richtext"
        case "jpg", "jpeg", "png", "heic", "heif", "gif":
            return "photo"
        case "m4a", "mp3", "wav", "wave", "aiff", "aif", "flac", "caf":
            return "waveform"
        case "mov", "mp4", "m4v":
            return "video"
        default:
            return "doc"
        }
    }

    private var responsesSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("Responses").sectionHeader()

            ForEach(unreadCommentsStore.unreadGroups.sorted(by: { $0.latestUnreadAt > $1.latestUnreadAt }), id: \.id) { group in
                let authorID = group.latestAuthorUserID?.uuidString.lowercased() ?? ""
                let acct = responseAuthorDirectory[authorID]
                let subtitle = responsePostSubtitle(postID: group.postID)

                PeopleUserRow(
                    userID: authorID,
                    overrideDisplayName: acct?.displayName,
                    overrideSubtitle: subtitle,
                    overrideAvatarKey: acct?.avatarKey,
                    overrideAvatarVersion: acct?.avatarVersion
                ) {
                    ResponsesCommentsHost(
                        postID: group.postID,
                        ownerUserID: effectiveBackendUserID,
                        viewerUserID: effectiveBackendUserID
                    ) {
                        Task { await unreadCommentsStore.markViewed(postID: group.postID) }
                    }
                } trailing: {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(responsesTimeLabel(from: group.latestUnreadAt))
                            .font(Theme.Text.meta)
                            .foregroundStyle(Theme.Colors.secondaryText)

                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.Colors.secondaryText.opacity(0.7))
                    }
                }

            }
        }
        .cardSurface()
    }

    private func responsePostSubtitle(postID: UUID) -> String {
        // Prefer activity detail (defaults to session title), then activity label.
        if let match = backendFeedStore.minePosts.first(where: { $0.id == postID }) ??
            backendFeedStore.allPosts.first(where: { $0.id == postID }) {
            return match.activityDetail ?? match.activityLabel ?? "Session"
        }
        return "Session"
    }

    private static let responsesTimeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB_POSIX")
        f.calendar = Calendar(identifier: .iso8601)
        f.timeZone = TimeZone.current
        f.dateFormat = "HH:mm"
        return f
    }()

    private func responsesTimeLabel(from date: Date) -> String {
        Self.responsesTimeFormatter.string(from: date)
    }

    private struct ResponsesCommentsHost: View {
        let postID: UUID
        let ownerUserID: String
        let viewerUserID: String
        let onAppearMarkViewed: () -> Void

        init(postID: UUID, ownerUserID: String, viewerUserID: String, onAppearMarkViewed: @escaping () -> Void) {
            self.postID = postID
            self.ownerUserID = ownerUserID
            self.viewerUserID = viewerUserID
            self.onAppearMarkViewed = onAppearMarkViewed
        }

        var body: some View {
            CommentsView(postID: postID, ownerUserID: ownerUserID, viewerUserID: viewerUserID, showsCloseButton: false)
                .task { onAppearMarkViewed() }
        }
    }

    /// Phase 10D.1: Incoming requests only (defensive filter).
    /// Requests UI must never surface outgoing requests.
    private var incomingRequestIDs: [String] {
        Array(followStore.requests.subtracting(followStore.outgoingRequests))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !blockList.isBlocked($0) }
            .sorted()
    }

    private var requestsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("Requests").sectionHeader()

            ForEach(incomingRequestIDs, id: \.self) { userID in
                let acct = requestDirectory[userID]
                PeopleUserRow(
                    userID: userID,
                    overrideDisplayName: acct?.displayName,
                    overrideSubtitle: DirectorySubtitle.text(for: acct),
                    overrideAvatarKey: acct?.avatarKey,
                    overrideAvatarVersion: acct?.avatarVersion
                ) {
                    ProfilePeekView(
                        ownerID: userID,
                        directoryDisplayName: acct?.displayName,
                        directoryLocation: acct?.location,
                        directoryAvatarKey: acct?.avatarKey,
                        directoryAvatarVersion: acct?.avatarVersion,
                        directoryInstruments: acct?.instruments,
                    )
                } trailing: {
                    HStack(spacing: Theme.Spacing.s) {
                        Button {
                            _ = followStore.approveFollow(from: userID)
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(.thinMaterial)
                                    .opacity(colorScheme == .dark ? 0.12 : 0.85)
                                    .shadow(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.15), radius: 2, y: 1)
                                Image(systemName: "checkmark")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Theme.Colors.secondaryText)
                            }
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Accept follow request")

                        Button {
                            _ = followStore.declineFollow(from: userID)
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(.thinMaterial)
                                    .opacity(colorScheme == .dark ? 0.12 : 0.85)
                                    .shadow(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.15), radius: 2, y: 1)

                                Image(systemName: "xmark")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Theme.Colors.secondaryText)
                            }
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Decline follow request")
                    }
                    .frame(width: 96, alignment: .trailing)
                }
            }
        }
        .cardSurface()
    }

    private var lookupSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("Find").sectionHeader()

            HStack(spacing: Theme.Spacing.s) {
                TextField("Search by name or instrument", text: $searchText)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .font(Theme.Text.meta)
                    .foregroundStyle(Color.primary)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(.thinMaterial)
                            .opacity(colorScheme == .dark ? 0.12 : 0.85)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.secondary.opacity(colorScheme == .dark ? 0.20 : 0.12), lineWidth: 0.7)
                    )

                Button {
                    Task { await performLookup() }
                } label: {
                    ZStack {
                        Circle()
                            .fill(.thinMaterial)
                            .opacity(colorScheme == .dark ? 0.12 : 0.85)
                            .shadow(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.15), radius: 2, y: 1)
                        if isSearching {
                            ProgressView()
                                .progressViewStyle(.circular)
                        } else {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Theme.Colors.secondaryText)
                        }
                    }
                    .frame(width: 40, height: 40)
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(isSearching || searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityLabel("Lookup user")
            }

            if let err = searchError {
                Text(err)
                    .font(Theme.Text.meta)
                    .foregroundStyle(Theme.Colors.secondaryText)
            } else {
                ForEach(searchResults, id: \.userID) { acct in
                    PeopleUserRow(
                        userID: acct.userID,
                        overrideDisplayName: acct.displayName,
                        overrideSubtitle: DirectorySubtitle.text(for: acct),
                        overrideAvatarKey: acct.avatarKey,
                        overrideAvatarVersion: acct.avatarVersion
                    ) {
                        ProfilePeekView(
                            ownerID: acct.userID,
                            directoryDisplayName: acct.displayName,
                            directoryLocation: acct.location,
                            directoryAvatarKey: acct.avatarKey,
                            directoryAvatarVersion: acct.avatarVersion,
                            directoryInstruments: acct.instruments,
                        )
                    }
                }
            }
        }
        .cardSurface()
    }

    private var connectionsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("Your connections").sectionHeader()

            NavigationLink {
                FollowingListView()
            } label: {
                rowLinkLabel("Following")
            }

            NavigationLink {
                FollowersListView()
            } label: {
                rowLinkLabel("Followers")
            }
        }
        .cardSurface()
    }

    private var blockedSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("Blocked").sectionHeader()

            ForEach(blockList.blocked.sorted(by: { $0.value.localizedCaseInsensitiveCompare($1.value) == .orderedAscending }), id: \.key) { entry in
                HStack {
                    Text(entry.value)
                        .font(Theme.Text.body)
                        .lineLimit(1)
                    Spacer()
                    // C-104: the server has not confirmed the follow removal yet.
                    if blockList.isUnconfirmed(entry.key) {
                        Button("Retry") {
                            Task { await blockList.confirmRemoval(of: entry.key) }
                        }
                        .font(Theme.Text.meta.weight(.semibold))
                        .buttonStyle(.plain)
                        .accessibilityHint("Not finished. They may still see your shared sessions.")
                    }
                    Button("Unblock") {
                        blockList.unblock(entry.key)
                    }
                    .font(Theme.Text.meta.weight(.semibold))
                    .foregroundStyle(Theme.Colors.secondaryText)
                    .buttonStyle(.plain)
                }
                .frame(minHeight: 44)
            }

            // B-51: blocks made before they belonged to an account. Asked once.
            if let question = blockList.oldListQuestion,
               question.account == Moderation.normalizedID(auth.backendUserID) {
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Text(Self.oldListPrompt(count: question.count, accountName: auth.displayName))
                        .font(Theme.Text.meta)
                    HStack(spacing: Theme.Spacing.l) {
                        Button("Add to Account") {
                            Task { await blockList.answerOldListQuestion(attach: true) }
                        }
                        Button("Keep on This Device") {
                            Task { await blockList.answerOldListQuestion(attach: false) }
                        }
                        .foregroundStyle(Theme.Colors.secondaryText)
                    }
                    .font(Theme.Text.meta.weight(.semibold))
                    .buttonStyle(.plain)
                    .frame(minHeight: 44)
                }
            }

            if !blockList.unconfirmed.isEmpty {
                Text("Retry means blocking isn’t finished: we couldn’t reach Études yet, so they may still see your shared sessions.")
                    .font(Theme.Text.meta)
                    .foregroundStyle(Theme.Colors.secondaryText)
            }

            Text("Blocked accounts can’t see your shared sessions, and you won’t see their posts, comments or requests. Unblocking doesn’t restore a follow.")
                .font(Theme.Text.meta)
                .foregroundStyle(Theme.Colors.secondaryText)
        }
        .cardSurface()
        .task { await blockList.refresh() }
    }

    static func oldListPrompt(count: Int, accountName: String?) -> String {
        let name = (accountName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let whose = name.isEmpty ? "your Connected account" : "the Connected account “\(name)”"
        let what = count == 1 ? "1 account was blocked" : "\(count) accounts were blocked"
        return "\(what) on this device earlier. Add to \(whose), so the block applies on all your devices?"
    }

    // MARK: - Helpers

    private func performLookup() async {
        searchError = nil
        searchResults = []

        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else {
            return
        }

        isSearching = true
        defer { isSearching = false }

        let result = await AccountDirectoryService.shared.search(query: q)
        switch result {
        case .success(let rows):
            let visible = rows.filter { !blockList.isBlocked($0.userID) }
            searchResults = visible
            searchError = visible.isEmpty ? "No results." : nil
        case .failure(let error):
            // B-37. A budget refusal and a fault are DIFFERENT outcomes and must
            // not share copy: an empty list reading as "nobody matched" is a
            // worse lie than saying the search was throttled. A counter fault
            // stays on the ordinary message, because it is not the member's
            // doing and there is no duration to offer.
            //
            // `searchText` is deliberately left alone, so the query survives and
            // the member can simply tap again. No countdown, no disabled state.
            if case DirectorySearchError.rateLimited(let retryAfterSeconds) = error {
                searchError = DirectorySearchThrottleCopy.message(retryAfterSeconds: retryAfterSeconds)
            } else {
                searchError = "Search unavailable."
            }
        }
    }

    private func rowLinkLabel(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(Theme.Text.body)
                .foregroundStyle(Color.primary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .padding(6)
                .background(.ultraThinMaterial, in: Circle())
                .foregroundStyle(Theme.Colors.secondaryText)
        }
        .contentShape(Rectangle())
        .padding(.vertical, Theme.Spacing.s)
    }

    // MARK: - Derived

    /// Defensive: requests must be incoming-only.
    /// If local simulation or future wiring ever accidentally mixes sets, we still never show outgoing here.

}


// MARK: - Shared Post Detail Host (PeopleView navigation)


private struct SwipeRevealRow<Content: View>: View {
    private let revealWidth: CGFloat = 80
    private let content: Content
    private let onDelete: () async -> Void
    private let deleteAccessibilityLabel: String

    @State private var settledOffset: CGFloat = 0
    @GestureState private var dragOffset: CGFloat = 0
    @State private var isDeleting: Bool = false

    init(
        deleteAccessibilityLabel: String = "Delete attachment",
        @ViewBuilder content: () -> Content,
        onDelete: @escaping () async -> Void
    ) {
        self.content = content()
        self.onDelete = onDelete
        self.deleteAccessibilityLabel = deleteAccessibilityLabel
    }

    private var effectiveOffset: CGFloat {
        min(0, max(-revealWidth, settledOffset + dragOffset))
    }

    var body: some View {
        content
            .offset(x: effectiveOffset)
            .allowsHitTesting(effectiveOffset == 0)
            .overlay(alignment: .trailing) {
                Button(role: .destructive) {
                    guard isDeleting == false else { return }
                    isDeleting = true

                    Task {
                        await onDelete()
                        isDeleting = false
                    }
                } label: {
                    Group {
                        if isDeleting {
                            ProgressView()
                                .progressViewStyle(.circular)
                                .tint(.white)
                        } else {
                            Text("Delete")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.red)
                    .contentShape(Rectangle())
                }
                .frame(width: revealWidth)
                .buttonStyle(.plain)
                .disabled(isDeleting)
                .offset(x: revealWidth + effectiveOffset)
                .accessibilityLabel(deleteAccessibilityLabel)
            }
            .contentShape(Rectangle())
            .clipped()
            .highPriorityGesture(
                DragGesture(minimumDistance: 10, coordinateSpace: .local)
                    .updating($dragOffset) { value, state, _ in
                        guard abs(value.translation.width) > abs(value.translation.height) else {
                            return
                        }
                        state = value.translation.width
                    }
                    .onEnded { value in
                        guard abs(value.translation.width) > abs(value.translation.height) else {
                            return
                        }

                        let projectedOffset = settledOffset + value.predictedEndTranslation.width
                        let shouldOpen = projectedOffset < -(revealWidth * 0.4)

                        withAnimation(.easeOut(duration: 0.2)) {
                            settledOffset = shouldOpen ? -revealWidth : 0
                        }
                    }
            )
    }
}

private struct SharedPostDetailHost: View {
    let share: BackendPostSharePointer
    let viewerUserID: String
    let backendFeedStore: BackendFeedStore
    let onMarkViewed: () -> Void

    @State private var didMarkViewed: Bool = false

    private var resolvedPost: BackendPost? {
        backendFeedStore.allPosts.first(where: { $0.id == share.postID })
        ?? backendFeedStore.minePosts.first(where: { $0.id == share.postID })
    }

    var body: some View {
        Group {
            if let post = resolvedPost {
                BackendSessionDetailView(
                    model: BackendSessionViewModel(
                        post: post,
                        currentUserID: viewerUserID
                    )
                )
            } else {
                VStack(spacing: Theme.Spacing.m) {
                    Text("Not available")
                        .font(Theme.Text.sectionHeader)
                        .foregroundStyle(Color.primary)

                    Text("This shared post isn’t available right now.")
                        .font(Theme.Text.body)
                        .foregroundStyle(Theme.Colors.secondaryText)
                        .multilineTextAlignment(.center)
                }
                .padding(Theme.Spacing.l)
                .appBackground()
            }
        }
        .task {
            guard didMarkViewed == false else { return }
            didMarkViewed = true
            onMarkViewed()
        }
    }
}
