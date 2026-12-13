//
//  Moderation.swift
//  MOTIVO
//
//  App Review Guideline 1.2: filter objectionable content, report it, block
//  abusive users, and publish a contact address.
//
//  Deliberately small. A block belongs to the Connected account (B-51): one
//  server call records it and removes the follow in both directions, so it
//  holds on every device the member signs in to, and the blocked person cannot
//  ask to follow again or send a private reply. This device then hides their
//  requests, comments, posts and sends. What it does not do: hide the member
//  from search, or take back anything the other person already received.
//  Reports are emails to support, so Samuel is notified without a backend.
//

import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum Moderation {
    static let supportEmail = "support@etudes.app"

    static func normalizedID(_ id: String?) -> String {
        (id ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}

// MARK: - Block list

/// The server answered, and it has no block functions: B-51 is not deployed
/// there (or was withdrawn). Not a connection failure.
struct ServerHasNoBlocks: Error {}

/// The instruction belonged to one account and the device is now signed in
/// as another (or as nobody). Nothing was carried out.
struct BlockAccountChanged: Error {}

/// A block that was decided before the moment it is sent: one retried after
/// a failed send, one made before the server could hold blocks, or an entry
/// from a list made by an earlier build (no time known). The server never
/// lets it override a decision it already holds, unless `decidedAt` shows it
/// was made after the unblock it meets.
struct EarlierBlock: Equatable {
    var decidedAt: Date?
}

/// What the block list needs from outside, so tests can stand in for it.
/// Every server call names the account the instruction belongs to, and is
/// refused if the device is signed in as anyone else when it is carried out.
struct BlockBackend {
    /// The Connected account whose blocks the server holds, or nil when this
    /// build is not talking to the server as a member (then blocks stay on
    /// the device, as they always did).
    var account: @MainActor () -> String?
    /// Records the block and removes both follows in one call. `earlier` is
    /// nil for a block the member is making now. `true` means the block is
    /// active; `false` means the server holds no block (the account is gone,
    /// or an earlier block met a later unblock).
    var block: (_ account: String, _ id: String, _ label: String?, _ earlier: EarlierBlock?) async -> Result<Bool, Error>
    var unblock: (_ account: String, _ id: String) async -> Result<Void, Error>
    /// Active blocks: account id to the name stored with it (may be empty).
    var fetch: (_ account: String) async -> Result<[String: String], Error>
    /// Remove the follow in both directions, the way it was done before the
    /// server held blocks.
    var sever: (String) async -> Bool
    /// Called after the server changed, so follow state is read again.
    var didChange: () async -> Void = {}

    static func deviceOnly(sever: @escaping (String) async -> Bool) -> BlockBackend {
        BlockBackend(account: { nil },
                     block: { _, _, _, _ in .success(true) }, unblock: { _, _ in .success(()) },
                     fetch: { _ in .success([:]) }, sever: sever)
    }
}

/// Blocked accounts, keyed by backend user id, with the display name at the
/// time of blocking so the Blocked list can show who it is.
///
/// For a Connected member the server is the record (B-51) and this is a copy
/// of it, kept per account, plus what the server has not been told yet: a
/// block that could not be sent (`unconfirmed`), a block made before the
/// server could hold one, and an unblock that could not be sent. `refresh()`
/// sends those and then takes the server's list, so a block or unblock made
/// on another device arrives here. Queued work is kept under the account
/// that made it and is only ever sent as that account.
///
/// A list made by an earlier build has no owner, and nothing on the device
/// says whose it was. It goes on hiding those people here, as it always did.
/// The member is asked once whether to add it to the account they are signed
/// in to (`oldListQuestion`); only a yes uploads it, and the server refuses
/// any entry it already holds a decision for.
///
/// Stored in UserDefaults, so it is removed by Erase All (the factory reset
/// wipes the whole defaults domain).
@MainActor
final class BlockList: ObservableObject {
    static let shared = BlockList()

    private static let storageKey = "Moderation.blockedAccounts.v1"
    private static let unconfirmedKey = "Moderation.blockUnconfirmed.v1"
    private static let oldListDecisionKey = "Moderation.oldListDecision.v1"
    private static let accountKeyPrefix = "Moderation.accountBlocks.v2."
    private static let attachPrefix = "attach:"
    private static let keepOnDevice = "device"

    private struct AccountState: Codable, Equatable {
        var blocked: [String: String] = [:]
        var unconfirmed: Set<String> = []
        var pendingUnblock: Set<String> = []
        /// Blocked, and both follows removed the old way, on a server that
        /// has no block functions yet. Sent as soon as it has.
        var notUploaded: Set<String> = []
        /// When each block not yet on the server was made here.
        var decidedAt: [String: Date] = [:]

        init() {}
        /// Every field is optional on disk, so a state saved by an earlier
        /// build still loads.
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            blocked = try c.decodeIfPresent([String: String].self, forKey: .blocked) ?? [:]
            unconfirmed = try c.decodeIfPresent(Set<String>.self, forKey: .unconfirmed) ?? []
            pendingUnblock = try c.decodeIfPresent(Set<String>.self, forKey: .pendingUnblock) ?? []
            notUploaded = try c.decodeIfPresent(Set<String>.self, forKey: .notUploaded) ?? []
            decidedAt = try c.decodeIfPresent([String: Date].self, forKey: .decidedAt) ?? [:]
        }
    }

    /// Asked once, when this device holds blocks that belong to no account
    /// and a Connected account is signed in. An empty list asks nothing.
    struct OldListQuestion: Equatable {
        let account: String
        let count: Int
    }

    private let defaults: UserDefaults
    private let backend: BlockBackend
    private let now: () -> Date
    private var refreshing = false

    @Published private(set) var blocked: [String: String] = [:]
    /// C-104. Blocked here, but the server has not confirmed it, so the person
    /// may still see shared sessions. Retried from the Blocked list, when
    /// People opens and when the app comes forward.
    @Published private(set) var unconfirmed: Set<String> = []
    @Published private(set) var oldListQuestion: OldListQuestion? = nil

    init(defaults: UserDefaults = .standard, backend: BlockBackend = .live, now: @escaping () -> Date = Date.init) {
        self.defaults = defaults
        self.backend = backend
        self.now = now
        reloadFromDefaults()
    }

    /// Device-only list: no account, follows removed through `sever`.
    convenience init(defaults: UserDefaults, sever: @escaping (String) async -> Bool) {
        self.init(defaults: defaults, backend: .deviceOnly(sever: sever))
    }

    func isBlocked(_ userID: String?) -> Bool {
        let id = Moderation.normalizedID(userID)
        return !id.isEmpty && blocked[id] != nil
    }

    func isUnconfirmed(_ userID: String?) -> Bool {
        unconfirmed.contains(Moderation.normalizedID(userID))
    }

    /// Records the block here, then on the server. Returns false if the
    /// server did not confirm it; the person is hidden here either way.
    @discardableResult
    func block(_ userID: String, displayName: String?) async -> Bool {
        let id = Moderation.normalizedID(userID)
        guard !id.isEmpty else { return false }
        let trimmed = (displayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let name = trimmed.isEmpty ? "Blocked account" : trimmed

        if let account = backend.account() {
            var state = accountState(account)
            state.blocked[id] = name
            state.decidedAt[id] = now()
            state.unconfirmed.insert(id)
            state.notUploaded.remove(id)
            state.pendingUnblock.remove(id)
            saveAccountState(state, account)
            publish()
            return await send(id, as: account, madeNow: true)
        }
        var (list, pending) = deviceList()
        list[id] = name
        pending.insert(id)
        saveDeviceList(list, pending)
        publish()
        return await confirmRemoval(of: id)
    }

    /// The member asks again for a block the server has not confirmed.
    @discardableResult
    func confirmRemoval(of userID: String) async -> Bool {
        let id = Moderation.normalizedID(userID)
        if let account = backend.account(), accountState(account).blocked[id] != nil {
            return await send(id, as: account, madeNow: true)
        }

        var (list, pending) = deviceList()
        guard list[id] != nil else { return true }
        // An old entry that is not this account's is hidden here and nothing more.
        guard backend.account() == nil else { return !pending.contains(id) }
        let ok = await backend.sever(id)
        (list, pending) = deviceList()
        if ok || list[id] == nil { pending.remove(id) }
        saveDeviceList(list, pending)
        publish()
        return ok
    }

    func retryUnconfirmed() async {
        if let account = backend.account() {
            for id in accountState(account).unconfirmed.sorted() {
                guard backend.account() == account else { return }
                await send(id, as: account, madeNow: false)
            }
            return
        }
        for id in deviceList().1.sorted() {
            await confirmRemoval(of: id)
        }
    }

    func unblock(_ userID: String) {
        let id = Moderation.normalizedID(userID)
        guard blocked[id] != nil else { return }
        let account = backend.account()

        var (list, pending) = deviceList()
        let wasOnDevice = list.removeValue(forKey: id) != nil
        pending.remove(id)
        saveDeviceList(list, pending)

        if let account {
            var state = accountState(account)
            let wasOnAccount = state.blocked.removeValue(forKey: id) != nil
            state.unconfirmed.remove(id)
            state.notUploaded.remove(id)
            state.decidedAt.removeValue(forKey: id)
            // Tell the server, so no other device can put the block back.
            if wasOnAccount || (wasOnDevice && oldListAccount() == account) {
                state.pendingUnblock.insert(id)
            }
            saveAccountState(state, account)
        }
        publish()
        if let account { Task { await sendPendingUnblocks(account) } }
    }

    /// The member's answer about the old list. `attach` adds it to the
    /// account the question named; otherwise it stays on this device only.
    func answerOldListQuestion(attach: Bool) async {
        guard let question = oldListQuestion else { return }
        defaults.set(attach ? Self.attachPrefix + question.account : Self.keepOnDevice, forKey: Self.oldListDecisionKey)
        publish()
        if attach { await refresh() }
    }

    /// Sends what the server has not been told, adds an old list the member
    /// agreed to add, then takes the server's list. Safe to call often.
    func refresh() async {
        guard !refreshing else { return }
        refreshing = true
        defer { refreshing = false }
        // Again if the account changed meanwhile, so the new one is not
        // left with the list it had before.
        var started: String?
        repeat {
            started = backend.account()
            await refreshOnce(started)
        } while backend.account() != started
    }

    private func refreshOnce(_ account: String?) async {
        publish()
        guard let account else {
            await retryUnconfirmed()
            return
        }
        await sendPendingUnblocks(account)
        for id in accountState(account).unconfirmed.sorted() {
            guard backend.account() == account else { break }
            await send(id, as: account, madeNow: false)
        }
        await uploadBlocksMadeBeforeTheServerHadThem(account)
        if oldListAccount() == account {
            await importDeviceList(into: account)
        }

        // The answer is only this account's list if it was this account
        // both when asked and when answered.
        guard backend.account() == account else { publish(); return }
        let result = await backend.fetch(account)
        guard backend.account() == account else { publish(); return }
        if case .success(let server) = result {
            var state = accountState(account)
            var merged: [String: String] = [:]
            for (rawID, label) in server {
                let id = Moderation.normalizedID(rawID)
                guard !id.isEmpty, !state.pendingUnblock.contains(id) else { continue }
                let name = label.trimmingCharacters(in: .whitespacesAndNewlines)
                merged[id] = name.isEmpty ? (state.blocked[id] ?? "Blocked account") : name
            }
            state.unconfirmed = state.unconfirmed.filter { merged[$0] == nil && state.blocked[$0] != nil }
            state.notUploaded = state.notUploaded.filter { merged[$0] == nil && state.blocked[$0] != nil }
            let waiting = state.unconfirmed.union(state.notUploaded)
            for id in waiting { merged[id] = state.blocked[id] }
            state.decidedAt = state.decidedAt.filter { waiting.contains($0.key) }
            state.blocked = merged
            saveAccountState(state, account)
        }
        publish()
    }

    /// Called after Erase All has wiped the defaults domain.
    func reloadFromDefaults() {
        publish()
    }

    // MARK: Server steps

    /// One block, sent as `account` and recorded under `account`, whoever is
    /// signed in by the time the answer comes back. `madeNow` is false for a
    /// retry the app makes by itself, which must not override a later unblock.
    @discardableResult
    private func send(_ id: String, as account: String, madeNow: Bool) async -> Bool {
        guard backend.account() == account else { return false }
        let before = accountState(account)
        guard let label = before.blocked[id] else { return true }
        let earlier = madeNow ? nil : EarlierBlock(decidedAt: before.decidedAt[id])
        let result = await backend.block(account, id, label, earlier)

        var state = accountState(account)   // read again: the await may have outlived an unblock
        let ok: Bool
        switch result {
        case .success(true):
            state.unconfirmed.remove(id)
            state.notUploaded.remove(id)
            state.decidedAt.removeValue(forKey: id)
            ok = true
        case .success(false):
            // The account no longer exists, or a later unblock stands.
            state.unconfirmed.remove(id)
            state.notUploaded.remove(id)
            state.decidedAt.removeValue(forKey: id)
            state.blocked.removeValue(forKey: id)
            ok = true
        case .failure(let error) where error is ServerHasNoBlocks:
            // Until B-51 is on the server: remove the follows as before, and
            // keep the block to send later. Only while still this account.
            guard backend.account() == account else { ok = false; break }
            let severed = await backend.sever(id)
            state = accountState(account)
            if severed {
                state.unconfirmed.remove(id)
                if state.blocked[id] != nil { state.notUploaded.insert(id) }
            }
            ok = severed || state.blocked[id] == nil
        case .failure:
            ok = state.blocked[id] == nil
        }
        saveAccountState(state, account)
        publish()
        if ok { await backend.didChange() }
        return ok
    }

    private func sendPendingUnblocks(_ account: String) async {
        for id in accountState(account).pendingUnblock.sorted() {
            // Checked before every request, not once: the device may change
            // account while an earlier one is in flight.
            guard backend.account() == account else { return }
            guard case .success = await backend.unblock(account, id) else { continue }
            var state = accountState(account)
            state.pendingUnblock.remove(id)
            saveAccountState(state, account)
        }
    }

    private func uploadBlocksMadeBeforeTheServerHadThem(_ account: String) async {
        for id in accountState(account).notUploaded.sorted() {
            guard backend.account() == account else { return }
            await send(id, as: account, madeNow: false)
        }
    }

    private func importDeviceList(into account: String) async {
        for (id, name) in deviceList().0.sorted(by: { $0.key < $1.key }) {
            guard backend.account() == account else { break }
            let result = await backend.block(account, id, name, EarlierBlock(decidedAt: nil))
            guard case .success(let active) = result else { continue }   // try again next time
            var (list, pending) = deviceList()
            guard list.removeValue(forKey: id) != nil else { continue }  // unblocked meanwhile
            pending.remove(id)
            saveDeviceList(list, pending)
            if active {
                var state = accountState(account)
                if !state.pendingUnblock.contains(id) { state.blocked[id] = name }
                saveAccountState(state, account)
            }
        }
        publish()
    }

    // MARK: Storage

    /// The account the member agreed to add the old list to, if they did.
    private func oldListAccount() -> String? {
        guard let decision = defaults.string(forKey: Self.oldListDecisionKey),
              decision.hasPrefix(Self.attachPrefix) else { return nil }
        return String(decision.dropFirst(Self.attachPrefix.count))
    }

    private func deviceList() -> ([String: String], Set<String>) {
        (defaults.dictionary(forKey: Self.storageKey) as? [String: String] ?? [:],
         Set(defaults.stringArray(forKey: Self.unconfirmedKey) ?? []))
    }

    private func saveDeviceList(_ list: [String: String], _ pending: Set<String>) {
        defaults.set(list, forKey: Self.storageKey)
        defaults.set(Array(pending).sorted(), forKey: Self.unconfirmedKey)
    }

    private func accountState(_ account: String) -> AccountState {
        guard let data = defaults.data(forKey: Self.accountKeyPrefix + account),
              let state = try? JSONDecoder().decode(AccountState.self, from: data) else { return AccountState() }
        return state
    }

    private func saveAccountState(_ state: AccountState, _ account: String) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: Self.accountKeyPrefix + account)
    }

    private func publish() {
        var (list, pending) = deviceList()
        var question: OldListQuestion? = nil
        if let account = backend.account() {
            if !list.isEmpty, defaults.string(forKey: Self.oldListDecisionKey) == nil {
                question = OldListQuestion(account: account, count: list.count)
            }
            let state = accountState(account)
            list.merge(state.blocked) { _, mine in mine }
            pending = pending.filter { state.blocked[$0] == nil }.union(state.unconfirmed)
        }
        if list != blocked { blocked = list }
        if pending != unconfirmed { unconfirmed = pending }
        if question != oldListQuestion { oldListQuestion = question }
    }
}

// MARK: - Content filter

/// Refuses a small list of slurs and strong profanity in text that will be
/// shared with other people. It never touches private text.
enum SharedTextFilter {
    /// Whole words only, so ordinary words that contain these letters pass.
    static let blockedWords: Set<String> = [
        "cunt", "cunts", "twat", "twats", "wanker", "wankers",
        "cocksucker", "cocksuckers", "whore", "whores", "slut", "sluts",
        "nigger", "niggers", "nigga", "niggas", "faggot", "faggots", "fag", "fags",
        "kike", "kikes", "spic", "spics", "chink", "chinks", "wetback", "wetbacks",
        "tranny", "trannies",
    ]

    /// Any word starting with one of these roots (fuck, fucking, fucker…).
    static let blockedRoots: [String] = ["fuck", "motherfuck"]

    static func isAllowed(_ text: String) -> Bool {
        words(in: text).allSatisfy { word in
            !blockedWords.contains(word) && !blockedRoots.contains(where: { word.hasPrefix($0) })
        }
    }

    static func areAllowed(_ texts: [String?]) -> Bool {
        texts.allSatisfy { isAllowed($0 ?? "") }
    }

    /// C-105. A save is refused only when the text will actually be shared:
    /// Connected sharing is available AND Share is on. Solo saves, including
    /// edits of sessions that were shared before, are never filtered.
    static func refusesSave(sharingAvailable: Bool, isShared: Bool, texts: [String?]) -> Bool {
        sharingAvailable && isShared && !areAllowed(texts)
    }

    static let refusalMessage =
        "This contains language that can’t be shared with other members. Edit it, or turn off Share to keep it private."

    private static let leet: [Character: Character] = [
        "0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "@": "a", "$": "s",
    ]

    private static func words(in text: String) -> [String] {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        let mapped = String(folded.map { leet[$0] ?? $0 })
        return mapped
            .components(separatedBy: CharacterSet.letters.inverted)
            .filter { !$0.isEmpty }
    }
}

// MARK: - Reports

struct ModerationReport {
    enum Kind: String {
        case post = "Post"
        case comment = "Comment"
        case account = "Account"
    }

    let kind: Kind
    let reportedUserID: String
    let reportedDisplayName: String?
    let reporterUserID: String?
    var postID: UUID? = nil
    var commentID: UUID? = nil
    var excerpt: String? = nil

    var subject: String { "Report: \(kind.rawValue)" }

    var body: String {
        var lines = [
            "Please tell us what's wrong (optional):",
            "",
            "",
            "---",
            "Reported: \(kind.rawValue)",
            "Account: \(reportedDisplayName ?? "Unknown") (\(Moderation.normalizedID(reportedUserID)))",
        ]
        if let postID { lines.append("Post: \(postID.uuidString.lowercased())") }
        if let commentID { lines.append("Comment: \(commentID.uuidString.lowercased())") }
        if let excerpt, !excerpt.isEmpty { lines.append("Text: \(String(excerpt.prefix(300)))") }
        lines.append("Reported by: \(Moderation.normalizedID(reporterUserID))")
        return lines.joined(separator: "\n")
    }

    var mailtoURL: URL? {
        var c = URLComponents()
        c.scheme = "mailto"
        c.path = Moderation.supportEmail
        c.queryItems = [
            URLQueryItem(name: "subject", value: subject),
            URLQueryItem(name: "body", value: body),
        ]
        return c.url
    }
}

enum ModerationMail {
    /// Opens the default mail app. Returns false when there is none, so the
    /// caller can show the address instead.
    @MainActor
    static func open(_ url: URL?) async -> Bool {
        #if canImport(UIKit)
        guard let url else { return false }
        return await UIApplication.shared.open(url)
        #else
        return false
        #endif
    }

    static var supportURL: URL? { URL(string: "mailto:\(Moderation.supportEmail)") }

    static let noMailMessage =
        "No mail app is set up on this device. Please email \(Moderation.supportEmail) — the address has been copied."

    static func copySupportAddress() {
        #if canImport(UIKit)
        UIPasteboard.general.string = Moderation.supportEmail
        #endif
    }
}

// MARK: - Shared UI

/// Adds the Report/Block confirmation and failure alerts to a view. Callers set
/// `pendingBlock` to ask for confirmation, and call `report(_:)` to send.
@MainActor
final class ModerationActions: ObservableObject {
    struct PendingBlock: Identifiable {
        let userID: String
        let displayName: String?
        var id: String { userID }
    }

    @Published var pendingBlock: PendingBlock? = nil
    @Published var message: String? = nil
    @Published var messageTitle: String = "Report"
    /// C-104. Set when the server did not confirm the block.
    @Published var unfinishedBlock: PendingBlock? = nil

    func report(_ report: ModerationReport) {
        Task {
            if !(await ModerationMail.open(report.mailtoURL)) {
                ModerationMail.copySupportAddress()
                messageTitle = "Report"
                message = ModerationMail.noMailMessage
            }
        }
    }

    func confirmBlock(userID: String, displayName: String?) {
        pendingBlock = PendingBlock(userID: userID, displayName: displayName)
    }

    /// Blocks and waits for the server. Returns true only when access is
    /// confirmed revoked; otherwise offers a retry.
    func block(_ pending: PendingBlock) async -> Bool {
        let ok = await BlockList.shared.block(pending.userID, displayName: pending.displayName)
        if !ok { unfinishedBlock = pending }
        return ok
    }

    func retryBlock(_ pending: PendingBlock) async -> Bool {
        let ok = await BlockList.shared.confirmRemoval(of: pending.userID)
        if !ok { unfinishedBlock = pending }
        return ok
    }

    static let unfinishedBlockMessage =
        "They’re hidden on this device, but we couldn’t reach Études to finish the block, so they may still see your shared sessions. Check your connection and try again. You can also retry from People → Blocked."
}

struct ModerationAlerts: ViewModifier {
    @ObservedObject var actions: ModerationActions
    var onBlocked: (() -> Void)? = nil

    func body(content: Content) -> some View {
        content
            .confirmationDialog(
                blockTitle,
                isPresented: Binding(get: { actions.pendingBlock != nil },
                                     set: { if !$0 { actions.pendingBlock = nil } }),
                titleVisibility: .visible,
                presenting: actions.pendingBlock
            ) { pending in
                Button("Block", role: .destructive) {
                    actions.pendingBlock = nil
                    Task {
                        if await actions.block(pending) { onBlocked?() }
                    }
                }
                Button("Cancel", role: .cancel) { actions.pendingBlock = nil }
            } message: { _ in
                Text("They won’t be able to see your shared sessions, and you won’t see their posts, comments or requests. They aren’t notified. You can unblock them in People.")
            }
            .alert("Block Not Finished",
                   isPresented: Binding(get: { actions.unfinishedBlock != nil },
                                        set: { if !$0 { actions.unfinishedBlock = nil } }),
                   presenting: actions.unfinishedBlock) { pending in
                Button("Try Again") {
                    actions.unfinishedBlock = nil
                    Task {
                        if await actions.retryBlock(pending) { onBlocked?() }
                    }
                }
                Button("Not Now", role: .cancel) { actions.unfinishedBlock = nil }
            } message: { _ in
                Text(ModerationActions.unfinishedBlockMessage)
            }
            .alert(actions.messageTitle, isPresented: Binding(get: { actions.message != nil },
                                                  set: { if !$0 { actions.message = nil } })) {
                Button("OK", role: .cancel) { actions.message = nil }
            } message: {
                Text(actions.message ?? "")
            }
    }

    private var blockTitle: String {
        let name = (actions.pendingBlock?.displayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "Block this account?" : "Block \(name)?"
    }
}

extension View {
    func moderationAlerts(_ actions: ModerationActions, onBlocked: (() -> Void)? = nil) -> some View {
        modifier(ModerationAlerts(actions: actions, onBlocked: onBlocked))
    }
}
