import XCTest
@testable import Etudes

/// Guideline 1.2 pieces: the shared-text filter, the report email and the
/// device-local block list.
final class ModerationTests: XCTestCase {

    // MARK: - Content filter

    func testOrdinaryTextIsAllowed() {
        XCTAssertTrue(SharedTextFilter.isAllowed("Scales in F#, slow bowing, felt good"))
        XCTAssertTrue(SharedTextFilter.isAllowed(""))
    }

    func testWordsThatMerelyContainABlockedWordAreAllowed() {
        // Whole-word matching: no Scunthorpe problem.
        XCTAssertTrue(SharedTextFilter.isAllowed("Scunthorpe gig, then cocktails"))
        XCTAssertTrue(SharedTextFilter.isAllowed("A niggling intonation issue in bar 12"))
        XCTAssertTrue(SharedTextFilter.isAllowed("Spicy tempo; the fagotto part (bassoon)"))
    }

    func testBlockedWordsAreRefused() {
        XCTAssertFalse(SharedTextFilter.isAllowed("what a cunt"))
        XCTAssertFalse(SharedTextFilter.isAllowed("Total WHORE"))
    }

    func testRootsCatchVariants() {
        XCTAssertFalse(SharedTextFilter.isAllowed("fucking hard passage"))
        XCTAssertFalse(SharedTextFilter.isAllowed("Motherfucker"))
    }

    func testCaseAccentsAndLeetspeakAreFolded() {
        XCTAssertFalse(SharedTextFilter.isAllowed("FÜCK"))
        XCTAssertFalse(SharedTextFilter.isAllowed("c0cksucker"))
        XCTAssertFalse(SharedTextFilter.isAllowed("wh0re"))
    }

    func testAreAllowedIgnoresNilAndChecksEveryText() {
        XCTAssertTrue(SharedTextFilter.areAllowed(["Etudes", nil]))
        XCTAssertFalse(SharedTextFilter.areAllowed(["Etudes", "fuck this"]))
    }

    // MARK: - Report email

    func testReportEmailIsAddressedToSupportAndCarriesIdentifiers() throws {
        let post = UUID()
        let comment = UUID()
        let report = ModerationReport(
            kind: .comment,
            reportedUserID: "  ABC-123 ",
            reportedDisplayName: "Some One",
            reporterUserID: "ME-1",
            postID: post,
            commentID: comment,
            excerpt: "offending text")

        let url = try XCTUnwrap(report.mailtoURL)
        XCTAssertEqual(url.scheme, "mailto")
        let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        XCTAssertEqual(components.path, Moderation.supportEmail)

        let items = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        XCTAssertEqual(items["subject"], "Report: Comment")
        let body = try XCTUnwrap(items["body"])
        XCTAssertTrue(body.contains("abc-123"))
        XCTAssertTrue(body.contains("Some One"))
        XCTAssertTrue(body.contains(post.uuidString.lowercased()))
        XCTAssertTrue(body.contains(comment.uuidString.lowercased()))
        XCTAssertTrue(body.contains("offending text"))
        XCTAssertTrue(body.contains("Reported by: me-1"))
    }

    // MARK: - C-105: the filter only applies to text that will be shared

    func testC105_SoloSaveIsNeverFiltered_EvenIfTheSessionWasShared() {
        XCTAssertFalse(SharedTextFilter.refusesSave(sharingAvailable: false, isShared: true,
                                                    texts: ["fucking hard passage"]))
    }

    func testC105_ConnectedSharedSaveIsFiltered() {
        XCTAssertTrue(SharedTextFilter.refusesSave(sharingAvailable: true, isShared: true,
                                                   texts: ["fucking hard passage"]))
        XCTAssertFalse(SharedTextFilter.refusesSave(sharingAvailable: true, isShared: true,
                                                    texts: ["slow scales"]))
    }

    func testC105_ConnectedPrivateSaveIsNotFiltered() {
        XCTAssertFalse(SharedTextFilter.refusesSave(sharingAvailable: true, isShared: false,
                                                    texts: ["fucking hard passage"]))
    }

    // MARK: - Block list

    /// Stand-in for the server's answer to "are both follow rows gone?".
    @MainActor
    private final class SeverSpy {
        var succeeds: Bool
        var calls: [String] = []
        init(succeeds: Bool) { self.succeeds = succeeds }
        func sever(_ id: String) async -> Bool { calls.append(id); return succeeds }
    }

    @MainActor
    func testBlockListPersistsNormalisedIDsAndUnblocks() async throws {
        let suite = "ModerationTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let spy = SeverSpy(succeeds: true)

        let list = BlockList(defaults: defaults, sever: spy.sever)
        XCTAssertFalse(list.isBlocked("ABC"))

        let ok = await list.block(" ABC ", displayName: "  ")
        XCTAssertTrue(ok)
        XCTAssertEqual(spy.calls, ["abc"])
        XCTAssertTrue(list.isBlocked("abc"))
        XCTAssertFalse(list.isUnconfirmed("abc"))
        XCTAssertEqual(list.blocked["abc"], "Blocked account")

        // A fresh instance reads the same storage, as after a relaunch.
        XCTAssertTrue(BlockList(defaults: defaults, sever: spy.sever).isBlocked("ABC"))

        list.unblock("abc")
        XCTAssertFalse(list.isBlocked("abc"))
        XCTAssertFalse(BlockList(defaults: defaults, sever: spy.sever).isBlocked("abc"))
    }

    /// C-104: a block whose follow removal the server did not confirm must say
    /// so, survive a relaunch as unfinished, and clear once a retry succeeds.
    @MainActor
    func testC104_UnconfirmedRemovalIsReportedPersistedAndRetried() async throws {
        let suite = "ModerationTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let spy = SeverSpy(succeeds: false)

        let list = BlockList(defaults: defaults, sever: spy.sever)
        let ok = await list.block("follower-1", displayName: "F")
        XCTAssertFalse(ok, "a failed removal is not reported as success")
        XCTAssertTrue(list.isBlocked("follower-1"), "still hidden locally")
        XCTAssertTrue(list.isUnconfirmed("follower-1"))

        let relaunched = BlockList(defaults: defaults, sever: spy.sever)
        XCTAssertTrue(relaunched.isUnconfirmed("follower-1"), "unfinished state survives a relaunch")

        spy.succeeds = true
        await relaunched.retryUnconfirmed()
        XCTAssertFalse(relaunched.isUnconfirmed("follower-1"))
        XCTAssertFalse(BlockList(defaults: defaults, sever: spy.sever).isUnconfirmed("follower-1"))
        XCTAssertEqual(spy.calls, ["follower-1", "follower-1"])
    }

    @MainActor
    func testC104_UnblockClearsUnfinishedState() async throws {
        let suite = "ModerationTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let spy = SeverSpy(succeeds: false)

        let list = BlockList(defaults: defaults, sever: spy.sever)
        await list.block("x", displayName: nil)
        list.unblock("x")
        XCTAssertFalse(list.isUnconfirmed("x"))
        await list.retryUnconfirmed()
        XCTAssertEqual(spy.calls, ["x"], "nothing retried after unblock")
    }

    @MainActor
    func testReloadAfterStorageWipeClearsTheList() async throws {
        let suite = "ModerationTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let spy = SeverSpy(succeeds: false)

        let list = BlockList(defaults: defaults, sever: spy.sever)
        await list.block("xyz", displayName: "X")
        defaults.removePersistentDomain(forName: suite)   // what Erase All does
        list.reloadFromDefaults()
        XCTAssertFalse(list.isBlocked("xyz"))
        XCTAssertFalse(list.isUnconfirmed("xyz"))
    }

    // MARK: - B-51: blocks belong to the account

    /// Stand-in for the server: one list per account, shared by every
    /// "device" (BlockList) given the same instance. Like the real functions
    /// it carries a request out as whoever is signed in when it arrives, and
    /// refuses one that names a different account.
    @MainActor
    private final class FakeServer {
        var active: [String: [String: String]] = [:]      // account -> id -> label
        var removed: [String: [String: Date]] = [:]       // account -> id -> when unblocked
        var missing: Set<String> = []                     // accounts that no longer exist
        var online = true
        /// false: the server answers, but B-51 is not deployed on it.
        var deployed = true
        var severed: [String] = []
        var severSucceeds = true
        var calls: [String] = []
        var clock = Date(timeIntervalSince1970: 1_000_000)
        /// Set to hold the next unblock until `release()`.
        var holdNextUnblock = false
        private var held: CheckedContinuation<Void, Never>?
        var isHolding: Bool { held != nil }
        func release() { held?.resume(); held = nil }

        func removedIDs(_ account: String) -> Set<String> { Set((removed[account] ?? [:]).keys) }

        func backend(account: @escaping () -> String?) -> BlockBackend {
            BlockBackend(
                account: account,
                block: { [unowned self] sentAs, id, label, earlier in
                    await MainActor.run {
                        self.calls.append("block:\(id):\(earlier != nil)")
                        guard self.online, let me = account() else { return .failure(URLError(.notConnectedToInternet)) }
                        guard self.deployed else { return .failure(ServerHasNoBlocks()) }
                        guard me == sentAs else { return .failure(BlockAccountChanged()) }
                        if self.missing.contains(id) { return .success(false) }
                        if let earlier {
                            if self.active[me]?[id] != nil { return .success(true) }
                            if let removedAt = self.removed[me]?[id] {
                                guard let decided = earlier.decidedAt, decided > removedAt else { return .success(false) }
                            }
                        }
                        self.removed[me]?.removeValue(forKey: id)
                        self.active[me, default: [:]][id] = label ?? self.active[me]?[id] ?? ""
                        return .success(true)
                    }
                },
                unblock: { [unowned self] sentAs, id in
                    if await MainActor.run(body: { self.holdNextUnblock }) {
                        await withCheckedContinuation { c in
                            Task { @MainActor in self.holdNextUnblock = false; self.held = c }
                        }
                    }
                    return await MainActor.run {
                        self.calls.append("unblock:\(id):as:\(account() ?? "nobody")")
                        guard self.online, self.deployed, let me = account() else { return .failure(URLError(.notConnectedToInternet)) }
                        guard me == sentAs else { return .failure(BlockAccountChanged()) }
                        self.active[me]?.removeValue(forKey: id)
                        if self.removed[me]?[id] == nil { self.removed[me, default: [:]][id] = self.clock }
                        return .success(())
                    }
                },
                fetch: { [unowned self] sentAs in
                    await MainActor.run {
                        guard self.online, self.deployed, let me = account() else { return .failure(URLError(.notConnectedToInternet)) }
                        guard me == sentAs else { return .failure(BlockAccountChanged()) }
                        return .success(self.active[me] ?? [:])
                    }
                },
                sever: { [unowned self] id in
                    await MainActor.run { self.severed.append(id); return self.severSucceeds }
                }
            )
        }
    }

    private func scratchDefaults() throws -> (UserDefaults, String) {
        let suite = "ModerationTests.\(UUID().uuidString)"
        return (try XCTUnwrap(UserDefaults(suiteName: suite)), suite)
    }

    /// Lets the Task that `unblock` starts reach the fake server.
    @MainActor
    private func settle() async {
        for _ in 0..<20 { await Task.yield() }
    }

    @MainActor
    func testB51_ABlockReachesAnotherSignedInDeviceOnRefresh() async throws {
        let (d1, s1) = try scratchDefaults(); defer { d1.removePersistentDomain(forName: s1) }
        let (d2, s2) = try scratchDefaults(); defer { d2.removePersistentDomain(forName: s2) }
        let server = FakeServer()
        let phone = BlockList(defaults: d1, backend: server.backend(account: { "me" }))
        let pad = BlockList(defaults: d2, backend: server.backend(account: { "me" }))

        let ok = await phone.block("Them", displayName: "Them Name")
        XCTAssertTrue(ok)
        XCTAssertFalse(phone.isUnconfirmed("them"))
        XCTAssertFalse(pad.isBlocked("them"), "not known on the other device until it refreshes")

        await pad.refresh()
        XCTAssertTrue(pad.isBlocked("them"))
        XCTAssertEqual(pad.blocked["them"], "Them Name", "the name travels with the block")

        pad.unblock("them")
        await settle()
        XCTAssertFalse(pad.isBlocked("them"))
        await phone.refresh()
        XCTAssertFalse(phone.isBlocked("them"), "an unblock elsewhere arrives too")
    }

    @MainActor
    func testB51_AFailedBlockIsNotReportedAsDoneAndIsRetried() async throws {
        let (d, s) = try scratchDefaults(); defer { d.removePersistentDomain(forName: s) }
        let server = FakeServer()
        server.online = false
        let list = BlockList(defaults: d, backend: server.backend(account: { "me" }))

        let ok = await list.block("them", displayName: "T")
        XCTAssertFalse(ok, "the server did not confirm, so it is not reported as blocked")
        XCTAssertTrue(list.isBlocked("them"), "hidden here meanwhile")
        XCTAssertTrue(list.isUnconfirmed("them"))
        XCTAssertNil(server.active["me"]?["them"])

        // Still unfinished after a relaunch, and a refresh that cannot reach
        // the server leaves it so.
        let relaunched = BlockList(defaults: d, backend: server.backend(account: { "me" }))
        await relaunched.refresh()
        XCTAssertTrue(relaunched.isUnconfirmed("them"))

        server.online = true
        await relaunched.refresh()
        XCTAssertFalse(relaunched.isUnconfirmed("them"))
        XCTAssertTrue(relaunched.isBlocked("them"))
        XCTAssertNotNil(server.active["me"]?["them"])
    }

    @MainActor
    func testB51_AnUnblockMadeOfflineIsSentLaterAndNotUndoneByARefresh() async throws {
        let (d, s) = try scratchDefaults(); defer { d.removePersistentDomain(forName: s) }
        let server = FakeServer()
        let list = BlockList(defaults: d, backend: server.backend(account: { "me" }))
        await list.block("them", displayName: "T")

        server.online = false
        list.unblock("them")
        await settle()
        XCTAssertFalse(list.isBlocked("them"))
        XCTAssertNotNil(server.active["me"]?["them"], "the server has not heard yet")

        server.online = true
        await list.refresh()
        XCTAssertFalse(list.isBlocked("them"), "the server's stale row does not bring the block back")
        XCTAssertNil(server.active["me"]?["them"])
        XCTAssertEqual(server.removedIDs("me"), ["them"])
    }

    /// Made by an earlier build: device keys only, no owner.
    private func oldDevice(_ list: [String: String] = ["old-1": "Old One", "old-2": "Old Two"]) throws -> (UserDefaults, String) {
        let (d, s) = try scratchDefaults()
        d.set(list, forKey: "Moderation.blockedAccounts.v1")
        return (d, s)
    }

    /// Samuel, 2026-12-13: an old list's owner is never inferred. It is
    /// uploaded only after the member says yes for the account named.
    @MainActor
    func testB51_AnOldListIsUploadedOnlyAfterTheMemberAgrees() async throws {
        let server = FakeServer()
        let (d, s) = try oldDevice(); defer { d.removePersistentDomain(forName: s) }
        let list = BlockList(defaults: d, backend: server.backend(account: { "me" }))

        XCTAssertEqual(list.oldListQuestion, .init(account: "me", count: 2))
        await list.refresh()
        XCTAssertNil(server.active["me"], "nothing is uploaded while the question is open")
        XCTAssertTrue(list.isBlocked("old-1"), "and the people stay hidden here meanwhile")
        XCTAssertFalse(server.calls.contains { $0.hasPrefix("block:") })

        await list.answerOldListQuestion(attach: true)
        XCTAssertNil(list.oldListQuestion)
        XCTAssertEqual(server.active["me"]?.keys.sorted(), ["old-1", "old-2"])
        XCTAssertEqual(server.active["me"]?["old-1"], "Old One")
        XCTAssertTrue(server.calls.contains("block:old-1:true"), "sent as an earlier decision")
        XCTAssertNil(d.dictionary(forKey: "Moderation.blockedAccounts.v1")?["old-1"], "moved off the device list")
        XCTAssertTrue(list.isBlocked("old-1"))

        // Not asked again, on this launch or the next.
        let relaunched = BlockList(defaults: d, backend: server.backend(account: { "me" }))
        XCTAssertNil(relaunched.oldListQuestion)
    }

    @MainActor
    func testB51_AnOldListKeptOnTheDeviceIsNeverUploadedAndStillHides() async throws {
        let server = FakeServer()
        let (d, s) = try oldDevice(); defer { d.removePersistentDomain(forName: s) }
        let list = BlockList(defaults: d, backend: server.backend(account: { "me" }))
        await list.answerOldListQuestion(attach: false)
        await list.refresh()
        XCTAssertNil(list.oldListQuestion)
        XCTAssertNil(server.active["me"])
        XCTAssertTrue(list.isBlocked("old-1"))

        list.unblock("old-1")
        await settle()
        XCTAssertFalse(list.isBlocked("old-1"))
        XCTAssertTrue(server.removedIDs("me").isEmpty, "unblocking a device-only entry tells the server nothing")
    }

    @MainActor
    func testB51_TheOldListQuestionNamesOneAccountAndAYesIsOnlyForThatAccount() async throws {
        let server = FakeServer()
        let (d, s) = try oldDevice(); defer { d.removePersistentDomain(forName: s) }
        var account: String? = nil
        let list = BlockList(defaults: d, backend: server.backend(account: { account }))
        XCTAssertNil(list.oldListQuestion, "nobody signed in: nothing to attach to")
        XCTAssertTrue(list.isBlocked("old-1"))

        account = "first"
        await list.refresh()
        XCTAssertEqual(list.oldListQuestion?.account, "first")
        await list.answerOldListQuestion(attach: true)
        XCTAssertNotNil(server.active["first"]?["old-1"])

        // A second old device says yes for "first"; "second" signs in before
        // the upload happens. Nothing goes to "second".
        let (d2, s2) = try oldDevice(["x": "X"]); defer { d2.removePersistentDomain(forName: s2) }
        account = "first"
        server.online = false
        let other = BlockList(defaults: d2, backend: server.backend(account: { account }))
        await other.answerOldListQuestion(attach: true)
        account = "second"
        server.online = true
        await other.refresh()
        XCTAssertNil(server.active["second"], "the yes was for the account that was named")
        XCTAssertNil(other.oldListQuestion, "and it is not asked again for another account")
        XCTAssertTrue(other.isBlocked("x"))
    }

    @MainActor
    func testB51_ANewInstallOrAnEmptyListIsAskedNothing() async throws {
        let (d, s) = try scratchDefaults(); defer { d.removePersistentDomain(forName: s) }
        let server = FakeServer()
        let list = BlockList(defaults: d, backend: server.backend(account: { "me" }))
        XCTAssertNil(list.oldListQuestion)
        await list.block("them", displayName: "T")
        await list.refresh()
        XCTAssertNil(list.oldListQuestion, "a block made on this build belongs to the account already")
        XCTAssertNil(d.dictionary(forKey: "Moderation.blockedAccounts.v1")?["them"])
    }

    func testB51_TheOldListPromptNamesTheAccount() {
        XCTAssertEqual(PeopleView.oldListPrompt(count: 2, accountName: " Ana "),
                       "2 accounts were blocked on this device earlier. Add to the Connected account “Ana”, so the block applies on all your devices?")
        XCTAssertEqual(PeopleView.oldListPrompt(count: 1, accountName: nil),
                       "1 account was blocked on this device earlier. Add to your Connected account, so the block applies on all your devices?")
    }

    @MainActor
    func testB51_AnOldListDoesNotUndoALaterUnblock() async throws {
        let server = FakeServer()
        // On a current device the member blocked, then deliberately unblocked.
        let (d1, s1) = try scratchDefaults(); defer { d1.removePersistentDomain(forName: s1) }
        let current = BlockList(defaults: d1, backend: server.backend(account: { "me" }))
        await current.block("them", displayName: "T")
        current.unblock("them")
        await settle()
        XCTAssertEqual(server.removedIDs("me"), ["them"])

        // An old device still lists them. It updates, and the member says yes.
        let (d2, s2) = try oldDevice(["them": "T", "gone": "G", "keep": "K"]); defer { d2.removePersistentDomain(forName: s2) }
        server.missing = ["gone"]
        let old = BlockList(defaults: d2, backend: server.backend(account: { "me" }))
        await old.answerOldListQuestion(attach: true)

        XCTAssertNil(server.active["me"]?["them"], "the stale block is not uploaded")
        XCTAssertFalse(old.isBlocked("them"), "and the old device drops it")
        XCTAssertFalse(old.isBlocked("gone"), "an account that no longer exists is dropped")
        XCTAssertTrue(old.isBlocked("keep"))
        XCTAssertNotNil(server.active["me"]?["keep"])
    }

    @MainActor
    func testB51_AnOldEntryUnblockedAfterAgreeingIsRecordedForTheAccount() async throws {
        let (d, s) = try oldDevice(["them": "T"]); defer { d.removePersistentDomain(forName: s) }
        let server = FakeServer()
        server.online = false
        let list = BlockList(defaults: d, backend: server.backend(account: { "me" }))
        await list.answerOldListQuestion(attach: true)   // offline: nothing imported yet
        list.unblock("them")
        await settle()
        server.online = true
        await list.refresh()
        XCTAssertNil(server.active["me"]?["them"])
        XCTAssertEqual(server.removedIDs("me"), ["them"], "so another old device cannot put it back")
    }

    // MARK: Codex's two reproductions at c619af4

    /// Two devices block X before B-51 is deployed. After deployment the
    /// first uploads its block and then unblocks. The second must not put
    /// the block back when it reconnects.
    @MainActor
    func testB51_ABlockWaitingForDeploymentDoesNotOverrideALaterUnblock() async throws {
        let (d1, s1) = try scratchDefaults(); defer { d1.removePersistentDomain(forName: s1) }
        let (d2, s2) = try scratchDefaults(); defer { d2.removePersistentDomain(forName: s2) }
        let server = FakeServer()
        server.deployed = false
        var time = Date(timeIntervalSince1970: 1_000)
        let phone = BlockList(defaults: d1, backend: server.backend(account: { "a" }), now: { time })
        let pad = BlockList(defaults: d2, backend: server.backend(account: { "a" }), now: { time })
        await phone.block("x", displayName: "X")
        await pad.block("x", displayName: "X")

        server.deployed = true
        await phone.refresh()
        XCTAssertNotNil(server.active["a"]?["x"])
        server.clock = Date(timeIntervalSince1970: 2_000)
        phone.unblock("x")
        await settle()
        XCTAssertNil(server.active["a"]?["x"])

        await pad.refresh()
        XCTAssertNil(server.active["a"]?["x"], "the waiting block is older than the unblock")
        XCTAssertFalse(pad.isBlocked("x"), "and the second device drops it")
        XCTAssertTrue(server.calls.contains("block:x:true"), "sent as an earlier decision, not a new one")

        // A deliberate new block is still possible, at once or after a failure.
        time = Date(timeIntervalSince1970: 3_000)
        let again = await pad.block("x", displayName: "X")
        XCTAssertTrue(again)
        XCTAssertNotNil(server.active["a"]?["x"])

        server.clock = Date(timeIntervalSince1970: 4_000)
        await phone.refresh()
        phone.unblock("x"); await settle()
        XCTAssertFalse(phone.isBlocked("x"))
        XCTAssertNil(server.active["a"]?["x"])
        time = Date(timeIntervalSince1970: 5_000)
        server.online = false
        let offline = await phone.block("x", displayName: "X")
        XCTAssertFalse(offline)
        server.online = true
        await phone.refresh()
        XCTAssertNotNil(server.active["a"]?["x"], "a block made after the unblock applies when it is retried")
    }

    /// The same, for a block that failed to send and is retried by itself:
    /// an unblock made elsewhere in between wins.
    @MainActor
    func testB51_AnAutomaticRetryDoesNotOverrideALaterUnblock() async throws {
        let (d1, s1) = try scratchDefaults(); defer { d1.removePersistentDomain(forName: s1) }
        let (d2, s2) = try scratchDefaults(); defer { d2.removePersistentDomain(forName: s2) }
        let server = FakeServer()
        let phone = BlockList(defaults: d1, backend: server.backend(account: { "a" }), now: { Date(timeIntervalSince1970: 1_000) })
        let pad = BlockList(defaults: d2, backend: server.backend(account: { "a" }), now: { Date(timeIntervalSince1970: 1_000) })
        server.online = false
        await phone.block("x", displayName: "X")          // could not be sent
        server.online = true
        await pad.block("x", displayName: "X")
        server.clock = Date(timeIntervalSince1970: 2_000)
        pad.unblock("x"); await settle()

        await phone.refresh()
        XCTAssertNil(server.active["a"]?["x"])
        XCTAssertFalse(phone.isBlocked("x"))
    }

    /// Account A has two unblocks waiting. While the first is in flight the
    /// device changes to account B. Nothing may be carried out as B, B's own
    /// blocks stay, and A's unfinished work is kept for A.
    @MainActor
    func testB51_QueuedUnblocksAreNeverCarriedOutAsAnotherAccount() async throws {
        let (d, s) = try scratchDefaults(); defer { d.removePersistentDomain(forName: s) }
        let server = FakeServer()
        server.active["b"] = ["x": "X", "y": "Y"]
        var account: String? = "a"
        let list = BlockList(defaults: d, backend: server.backend(account: { account }))
        await list.block("x", displayName: "X")
        await list.block("y", displayName: "Y")
        server.online = false
        list.unblock("x"); list.unblock("y")
        await settle()

        server.online = true
        server.calls = []
        server.holdNextUnblock = true
        let refresh = Task { await list.refresh() }
        while !server.isHolding { await Task.yield() }
        account = "b"                                   // changed while X's unblock is in flight
        server.release()
        await refresh.value

        XCTAssertEqual(server.active["b"]?.keys.sorted(), ["x", "y"], "B's blocks are untouched")
        XCTAssertTrue(server.removedIDs("b").isEmpty)
        XCTAssertEqual(server.calls.filter { $0.hasPrefix("unblock:") }, ["unblock:x:as:b"],
                       "the one in flight is refused, and no further request follows the change")
        XCTAssertTrue(list.isBlocked("x") && list.isBlocked("y"), "the list now shown is B's, taken from the server")

        // Back as A: its unblocks are still waiting, and are sent as A.
        account = "a"
        await list.refresh()
        XCTAssertNil(server.active["a"]?["x"])
        XCTAssertNil(server.active["a"]?["y"])
        XCTAssertEqual(server.removedIDs("a"), ["x", "y"])
        XCTAssertFalse(list.isBlocked("x") || list.isBlocked("y"))
        XCTAssertEqual(server.active["b"]?.keys.sorted(), ["x", "y"])
    }

    /// A block's answer that arrives after the account changed is recorded
    /// for the account that sent it, not the one now signed in.
    @MainActor
    func testB51_ALateAnswerIsFiledUnderTheAccountThatAsked() async throws {
        let (d, s) = try scratchDefaults(); defer { d.removePersistentDomain(forName: s) }
        let server = FakeServer()
        var account: String? = "a"
        var backend = server.backend(account: { account })
        let inner = backend.block
        backend.block = { sentAs, id, label, earlier in
            let result = await inner(sentAs, id, label, earlier)
            await MainActor.run { account = "b" }       // changes before the answer is handled
            return result
        }
        let list = BlockList(defaults: d, backend: backend)
        await list.block("x", displayName: "X")
        XCTAssertFalse(list.isBlocked("x"), "B did not block X")
        XCTAssertNil(server.active["b"])
        account = "a"
        await list.refresh()
        XCTAssertTrue(list.isBlocked("x"))
        XCTAssertFalse(list.isUnconfirmed("x"))
    }

    /// A state saved before `decidedAt` and `notUploaded` existed still loads.
    @MainActor
    func testB51_AStateSavedByAnEarlierBuildStillLoads() async throws {
        let (d, s) = try scratchDefaults(); defer { d.removePersistentDomain(forName: s) }
        d.set(Data(#"{"blocked":{"x":"X"},"unconfirmed":[],"pendingUnblock":[]}"#.utf8), forKey: "Moderation.accountBlocks.v2.me")
        let list = BlockList(defaults: d, backend: FakeServer().backend(account: { "me" }))
        XCTAssertTrue(list.isBlocked("x"))
    }

    /// A build with this code can reach testers before B-51 is in production.
    /// Blocking must then work as it did, and catch up once the server can.
    @MainActor
    func testB51_BeforeTheServerHasBlocksTheFollowsAreStillRemovedAndTheBlockIsSentLater() async throws {
        let (d, s) = try scratchDefaults(); defer { d.removePersistentDomain(forName: s) }
        let server = FakeServer()
        server.deployed = false
        let list = BlockList(defaults: d, backend: server.backend(account: { "me" }))

        let ok = await list.block("them", displayName: "T")
        XCTAssertTrue(ok, "access is cut off the old way, so it is reported as done")
        XCTAssertEqual(server.severed, ["them"])
        XCTAssertTrue(list.isBlocked("them"))
        XCTAssertFalse(list.isUnconfirmed("them"))

        await list.refresh()
        XCTAssertTrue(list.isBlocked("them"), "a refresh against the old server keeps it")
        XCTAssertNil(server.active["me"])

        server.deployed = true
        let relaunched = BlockList(defaults: d, backend: server.backend(account: { "me" }))
        await relaunched.refresh()
        XCTAssertEqual(server.active["me"]?["them"], "T", "sent once the server can hold it")
        XCTAssertTrue(relaunched.isBlocked("them"))

        // And if the old way fails too, it is not reported as done.
        server.deployed = false
        server.severSucceeds = false
        let (d2, s2) = try scratchDefaults(); defer { d2.removePersistentDomain(forName: s2) }
        let offline = BlockList(defaults: d2, backend: server.backend(account: { "me" }))
        let failed = await offline.block("other", displayName: "O")
        XCTAssertFalse(failed)
        XCTAssertTrue(offline.isUnconfirmed("other"))
    }

    func testB51_OnlyAMissingFunctionCountsAsNoBlocksOnTheServer() {
        typealias E = NetworkManager.NetworkError
        XCTAssertTrue(AccountBlocksService.isMissingFunction(E.httpError(status: 404, body: #"{"code":"PGRST202","message":"Could not find the function"}"#)))
        XCTAssertFalse(AccountBlocksService.isMissingFunction(E.httpError(status: 404, body: #"{"code":"PGRST205"}"#)))
        XCTAssertFalse(AccountBlocksService.isMissingFunction(E.httpError(status: 401, body: "PGRST202")))
        XCTAssertFalse(AccountBlocksService.isMissingFunction(E.httpError(status: 500, body: nil)))
        XCTAssertFalse(AccountBlocksService.isMissingFunction(URLError(.notConnectedToInternet)))
    }

    @MainActor
    func testB51_EachAccountHasItsOwnListOnOneDevice() async throws {
        let (d, s) = try scratchDefaults(); defer { d.removePersistentDomain(forName: s) }
        let server = FakeServer()
        var account: String? = "first"
        let list = BlockList(defaults: d, backend: server.backend(account: { account }))
        await list.block("them", displayName: "T")

        account = "second"
        await list.refresh()
        XCTAssertFalse(list.isBlocked("them"), "the second account did not block them")
        XCTAssertNil(server.active["second"])

        account = "first"
        await list.refresh()
        XCTAssertTrue(list.isBlocked("them"))
    }

    func testB51_ServerRowsParseToNormalisedIDs() {
        let rows: [[String: Any]] = [["blocked_user_id": "ABC-1", "label": "Name"],
                                     ["blocked_user_id": "def-2", "label": NSNull()],
                                     ["label": "no id"]]
        XCTAssertEqual(AccountBlocksService.parse(rows), ["abc-1": "Name", "def-2": ""])
    }

    /// The refresh points Samuel asked for, and the one write path.
    func testB51_RefreshPointsAndTheSingleServerWrite() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        func source(_ name: String) throws -> String {
            try String(contentsOf: root.appendingPathComponent("MOTIVO/\(name)"), encoding: .utf8)
        }
        let app = try source("MOTIVOApp.swift")
        XCTAssertEqual(app.components(separatedBy: "BlockList.shared.refresh()").count - 1, 2,
                       "on coming forward and on a change of account")
        let people = try source("PeopleView.swift")
        XCTAssertEqual(people.components(separatedBy: "blockList.refresh()").count - 1, 2,
                       "when People opens and when the Blocked list shows")
        let service = try source("AccountBlocks.swift")
        XCTAssertTrue(service.contains("rpc/\\(name)") && service.contains("\"block_account\""))
        XCTAssertEqual(service.components(separatedBy: "\"p_as\": account").count - 1, 2,
                       "both writes name the account they belong to")
        XCTAssertFalse(service.contains("method: \"DELETE\""), "blocks are never deleted directly")
    }

    // MARK: - C-104: both follow rows are removed, and failure is reported

    private final class FakeFollowService: BackendFollowService {
        var unfollowResult: Result<Void, Error> = .success(())
        var removeFollowerResult: Result<Void, Error> = .success(())
        var calls: [String] = []

        func fetchFollowingApproved() async -> Result<[String], Error> { .success([]) }
        func fetchFollowersApproved() async -> Result<[String], Error> { .success([]) }
        func fetchIncomingRequests() async -> Result<[String], Error> { .success([]) }
        func fetchOutgoingRequests() async -> Result<[String], Error> { .success([]) }
        func requestFollow(to targetUserID: String) async -> Result<Void, Error> { .success(()) }
        func approveFollow(from requesterUserID: String) async -> Result<Void, Error> { .success(()) }
        func declineFollow(from requesterUserID: String) async -> Result<Void, Error> {
            calls.append("decline:\(requesterUserID)"); return .success(())
        }
        func unfollow(_ targetUserID: String) async -> Result<Void, Error> {
            calls.append("unfollow:\(targetUserID)"); return unfollowResult
        }
        func removeFollower(_ followerUserID: String) async -> Result<Void, Error> {
            calls.append("removeFollower:\(followerUserID)"); return removeFollowerResult
        }
    }

    @MainActor
    func testC104_SeverRemovesBothDirections_AlreadyGoneCountsAsRemoved() async {
        let service = FakeFollowService()
        service.unfollowResult = .failure(FollowRelationshipError.notFound)
        let ok = await FollowStore.severRelationships(with: "abc", using: service)
        XCTAssertTrue(ok)
        XCTAssertEqual(service.calls, ["unfollow:abc", "removeFollower:abc"])
    }

    @MainActor
    func testC104_SeverReportsFailureWhenTheFollowerRowIsNotRemoved() async {
        let service = FakeFollowService()
        service.removeFollowerResult = .failure(URLError(.notConnectedToInternet))
        let ok = await FollowStore.severRelationships(with: "abc", using: service)
        XCTAssertFalse(ok)
    }

    @MainActor
    func testC104_SeverStillRemovesTheFollowerWhenUnfollowFails() async {
        let service = FakeFollowService()
        service.unfollowResult = .failure(URLError(.timedOut))
        let ok = await FollowStore.severRelationships(with: "abc", using: service)
        XCTAssertFalse(ok)
        XCTAssertEqual(service.calls, ["unfollow:abc", "removeFollower:abc"],
                       "the follower row is still attempted")
    }
}
