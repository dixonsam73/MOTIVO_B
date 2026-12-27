import Foundation
import Observation

enum DeliveryMessage {
    static let account = "Please check your Connected account and open Share again."

    static func loading(_ error: Error) -> String {
        if case ConnectedAttachmentError.missingUserID = error { return "Sign in to the same Connected account to continue." }
        return "Check your connection and try again."
    }

    static func sending(_ error: Error) -> String {
        if let failure = error as? VideoShareCopy.Failure { return ConnectedVideoSend.message(for: failure) }
        if case ConnectedAttachmentError.missingUserID = error { return account }
        if let error = error as? ConnectedAttachmentError { return error.localizedDescription }
        if DeliveryResponse.rejected(error) { return "Please check who can receive this file and try again." }
        return "We couldn’t confirm delivery. Use Send again here to retry."
    }
}

/// An insert is a single batch. Only the exact same batch can use a
/// duplicate-key reply as confirmation that the first request succeeded.
enum DeliveryResponse {
    private struct DatabaseError: Decodable {
        let code: String
        let message: String
    }

    static func alreadyDelivered(_ error: Error) -> Bool {
        guard case NetworkManager.NetworkError.httpError(409, let body?) = error,
              let reply = try? JSONDecoder().decode(DatabaseError.self, from: Data(body.utf8)) else { return false }
        return reply.code == "23505" &&
            reply.message.contains("\"connected_attachments_asset_recipient_unique\"")
    }

    static func rejected(_ error: Error) -> Bool {
        guard case NetworkManager.NetworkError.httpError(let status, let body?) = error,
              [400, 403, 409].contains(status),
              let reply = try? JSONDecoder().decode(DatabaseError.self, from: Data(body.utf8)) else { return false }
        return ["42501", "23514", "23502", "23503"].contains(reply.code)
    }
}

/// A snapshot for a single sheet. Eligibility requires both an approved
/// incoming follow and a current directory entry we can identify by name.
struct DeliveryRoster {
    struct Group: Identifiable {
        let id: String
        let name: String
        let members: [String]
        let eligible: Set<String>

        var countLabel: String {
            if members.isEmpty { return "No members" }
            if members.count == 1 && eligible.isEmpty { return "0 of 1 member" }
            if members.count == 1 && eligible.count == 1 { return "1 member" }
            if members.count == eligible.count { return "All \(members.count) members" }
            return "\(eligible.count) of \(members.count) members"
        }
    }

    let owner: String
    let people: [String]
    let accounts: [String: DirectoryAccount]
    let groups: [Group]

    init(owner: String, followers: [String], directory: [String: DirectoryAccount], ensembles: [Ensemble]) {
        self.owner = owner
        func ids(_ values: [String]) -> Set<String> {
            Set(values.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
                .subtracting(["", owner])
        }
        let known = directory.filter { id, row in
            id == row.userID.lowercased() && !row.displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        accounts = known
        let approved = ids(followers)
        people = approved.sorted()
        let eligible = approved.intersection(known.keys)
        groups = ensembles.map {
            let members = ids($0.memberUserIDs)
            return Group(id: $0.id, name: $0.name, members: members.sorted(),
                         eligible: members.intersection(eligible))
        }
    }

    @MainActor
    static func load(owner: String?, destination: AttachmentShareDestination) async throws -> Self {
        guard let owner, owner == AuthManager.canonicalBackendUserID(),
              BackendEnvironment.shared.isConnected, BackendConfig.isConfigured,
              NetworkManager.shared.baseURL != nil else { throw ConnectedAttachmentError.missingUserID }
        // The general FollowStore refresh can keep its last good values on
        // failure. Here a failed read must stop the send.
        let followers = try await BackendEnvironment.shared.follow.fetchFollowersApproved().get()
        try Task.checkCancellation()
        let ensembles = destination == .ensemble ? EnsembleStore.shared.ensembles : []
        let ids = destination == .ensemble ? ensembles.flatMap(\.memberUserIDs) : followers
        let directory = try await AccountDirectoryService.shared.resolveAccounts(
            userIDs: ids, requireFresh: true).get()
        try Task.checkCancellation()
        guard owner == AuthManager.canonicalBackendUserID(), BackendEnvironment.shared.isConnected else {
            throw ConnectedAttachmentError.missingUserID
        }
        return Self(owner: owner, followers: followers, directory: directory,
                    ensembles: destination == .ensemble ? EnsembleStore.shared.ensembles : [])
    }
}

/// Only the choice for this delivery changes. The saved Ensemble is read-only.
@MainActor @Observable
final class DirectDelivery {
    private(set) var roster: DeliveryRoster
    private(set) var group: DeliveryRoster.Group?
    private(set) var selected: Set<String> = []
    private(set) var needsConfirmation = false
    private(set) var isSending = false
    private var sent = false
    private var pending: ConnectedAttachmentUploadReference?
    private var attemptedRecipients: [String]?
    private var closed = false
    private let discardUnused: (ConnectedAttachmentUploadReference) -> Void

    var outcomeUnknown: Bool { attemptedRecipients != nil }

    init(roster: DeliveryRoster,
         discardUnused: @escaping (ConnectedAttachmentUploadReference) -> Void = { _ in }) {
        self.roster = roster
        self.discardUnused = discardUnused
    }

    func close() {
        closed = true
        if !isSending { abandonPending() }
    }

    private func abandonPending() {
        // A timeout can hide a successful delivery. Its file must never enter cleanup.
        if let pending, !outcomeUnknown { discardUnused(pending) }
        pending = nil
        attemptedRecipients = nil
    }

    func chooseGroup(_ group: DeliveryRoster.Group?) {
        guard !closed, !isSending, !sent else { return }
        if group?.id != self.group?.id { abandonPending() }
        self.group = group
        selected = group?.eligible ?? []
        needsConfirmation = false
    }

    func select(_ id: String) {
        guard !closed, !isSending, !sent, roster.accounts[id] != nil else { return }
        if let group {
            guard group.eligible.contains(id) else { return }
            if !selected.insert(id).inserted { selected.remove(id) }
        } else if roster.people.contains(id) {
            selected = [id]
        }
    }

    var actionTitle: String {
        if needsConfirmation { return "Confirm recipients" }
        guard let id = selected.first, let account = roster.accounts[id] else { return "Send" }
        if group != nil { return selected.count == 1 ? "Send to 1 person" : "Send to \(selected.count) people" }
        let name = account.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let first = name.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? name
        let duplicate = roster.people.contains {
            $0 != id && roster.accounts[$0]?.displayName.split(whereSeparator: \.isWhitespace).first?.lowercased() == first.lowercased()
        }
        return "Send to \(duplicate ? name : first)"
    }

    func confirmRecipients() {
        guard !isSending, !selected.isEmpty else { return }
        needsConfirmation = false
    }

    /// Check IDs, not counts. A changed set can remove a tick but can never
    /// add one. The sender must review the new names and tap Send again.
    private func matches(_ fresh: DeliveryRoster) throws -> Bool {
        guard fresh.owner == roster.owner else { throw ConnectedAttachmentError.missingUserID }
        let updated = group.flatMap { old in fresh.groups.first { $0.id == old.id } }
        let allowed = updated?.eligible ?? (group == nil ? Set(fresh.people).intersection(fresh.accounts.keys) : [])
        let unchanged = group?.eligible == updated?.eligible && selected.isSubset(of: allowed)
            && selected.allSatisfy { roster.accounts[$0]?.displayName == fresh.accounts[$0]?.displayName }
        guard !unchanged else { return true }
        roster = fresh
        group = updated
        selected.formIntersection(allowed)
        needsConfirmation = true
        return false
    }

    /// Check before uploading and again before delivery. If the second
    /// check stops us, this sheet can finish the same upload after review.
    func send(refresh: () async throws -> DeliveryRoster,
              upload: () async throws -> ConnectedAttachmentUploadReference,
              deliver: (ConnectedAttachmentUploadReference, [String]) async throws -> Void) async throws -> Bool {
        guard !closed, !sent, !isSending, !needsConfirmation, !selected.isEmpty else { return false }
        isSending = true
        defer {
            isSending = false
            if closed { abandonPending() }
        }
        let recipients = selected.sorted()
        guard try await matches(refresh()), !closed else { return false }
        if let attemptedRecipients, attemptedRecipients != recipients {
            // A different audience is a new delivery. The earlier request
            // may have committed even if its acknowledgement never arrived.
            abandonPending()
        }
        if pending == nil {
            pending = try await upload()
            guard !closed, try await matches(refresh()) else { return false }
        }
        guard let pending, !closed else { return false }
        try Task.checkCancellation()
        let retry = attemptedRecipients == recipients
        attemptedRecipients = recipients
        do {
            try await deliver(pending, recipients)
        } catch {
            if !retry && DeliveryResponse.rejected(error) { attemptedRecipients = nil }
            guard retry && DeliveryResponse.alreadyDelivered(error) else { throw error }
        }
        self.pending = nil
        attemptedRecipients = nil
        sent = true
        return true
    }
}
