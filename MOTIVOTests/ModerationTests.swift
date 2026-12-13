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
    /// "device" (BlockList) given the same instance.
    @MainActor
    private final class FakeServer {
        var active: [String: [String: String]] = [:]      // account -> id -> label
        var removed: [String: Set<String>] = [:]          // account -> ids unblocked
        var missing: Set<String> = []                     // accounts that no longer exist
        var online = true
        /// false: the server answers, but B-51 is not deployed on it.
        var deployed = true
        var severed: [String] = []
        var severSucceeds = true
        var calls: [String] = []

        func backend(account: @escaping () -> String?, stored: String? = nil) -> BlockBackend {
            BlockBackend(
                account: account,
                storedAccount: { stored },
                block: { [unowned self] id, label, legacy in
                    await MainActor.run {
                        self.calls.append("block:\(id):\(legacy)")
                        guard self.online, let me = account() else { return .failure(URLError(.notConnectedToInternet)) }
                        guard self.deployed else { return .failure(ServerHasNoBlocks()) }
                        if self.missing.contains(id) { return .success(false) }
                        if legacy, self.active[me]?[id] != nil { return .success(true) }
                        if legacy, self.removed[me]?.contains(id) == true { return .success(false) }
                        self.removed[me]?.remove(id)
                        self.active[me, default: [:]][id] = label ?? self.active[me]?[id] ?? ""
                        return .success(true)
                    }
                },
                unblock: { [unowned self] id in
                    await MainActor.run {
                        self.calls.append("unblock:\(id)")
                        guard self.online, self.deployed, let me = account() else { return .failure(URLError(.notConnectedToInternet)) }
                        self.active[me]?.removeValue(forKey: id)
                        self.removed[me, default: []].insert(id)
                        return .success(())
                    }
                },
                fetch: { [unowned self] in
                    await MainActor.run {
                        guard self.online, self.deployed, let me = account() else { return .failure(URLError(.notConnectedToInternet)) }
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
        XCTAssertEqual(server.removed["me"], ["them"])
    }

    @MainActor
    func testB51_AnOldListIsImportedOnlyForTheAccountItWasMadeUnder() async throws {
        // Made by the earlier build: device keys only, no owner.
        func oldDevice() throws -> (UserDefaults, String) {
            let (d, s) = try scratchDefaults()
            d.set(["old-1": "Old One", "old-2": "Old Two"], forKey: "Moderation.blockedAccounts.v1")
            return (d, s)
        }
        let server = FakeServer()

        // Signed in as "me" when the new build first ran: imported.
        let (mine, s1) = try oldDevice(); defer { mine.removePersistentDomain(forName: s1) }
        let list = BlockList(defaults: mine, backend: server.backend(account: { "me" }, stored: "me"))
        XCTAssertTrue(list.isBlocked("old-1"), "still hidden before any import")
        await list.refresh()
        XCTAssertEqual(server.active["me"]?.keys.sorted(), ["old-1", "old-2"])
        XCTAssertEqual(server.active["me"]?["old-1"], "Old One")
        XCTAssertTrue(server.calls.contains("block:old-1:true"), "sent as a legacy import")
        XCTAssertNil(mine.dictionary(forKey: "Moderation.blockedAccounts.v1")?["old-1"], "moved off the device list")
        XCTAssertTrue(list.isBlocked("old-1"))

        // Nobody signed in when the new build first ran, and "other" signs in
        // later: never uploaded, still hidden here, and can be unblocked.
        let (unowned, s2) = try oldDevice(); defer { unowned.removePersistentDomain(forName: s2) }
        var account: String? = nil
        let later = BlockList(defaults: unowned, backend: server.backend(account: { account }, stored: nil))
        account = "other"
        await later.refresh()
        XCTAssertNil(server.active["other"], "an unowned old list is not attached to whoever signs in next")
        XCTAssertTrue(later.isBlocked("old-1"))
        later.unblock("old-1")
        await settle()
        XCTAssertFalse(later.isBlocked("old-1"))
        XCTAssertNil(server.removed["other"], "and unblocking it tells the server nothing")

        // The list was "me"'s, but "other" is signed in now: not imported.
        let (switched, s3) = try oldDevice(); defer { switched.removePersistentDomain(forName: s3) }
        let third = BlockList(defaults: switched, backend: server.backend(account: { "other" }, stored: "me"))
        await third.refresh()
        XCTAssertNil(server.active["other"])
    }

    @MainActor
    func testB51_AnOldListDoesNotUndoALaterUnblock() async throws {
        let server = FakeServer()
        // On a current device the member blocked, then deliberately unblocked.
        let (d1, s1) = try scratchDefaults(); defer { d1.removePersistentDomain(forName: s1) }
        let current = BlockList(defaults: d1, backend: server.backend(account: { "me" }, stored: "me"))
        await current.block("them", displayName: "T")
        current.unblock("them")
        await settle()
        XCTAssertEqual(server.removed["me"], ["them"])

        // An old device still lists them. It updates and refreshes.
        let (d2, s2) = try scratchDefaults(); defer { d2.removePersistentDomain(forName: s2) }
        d2.set(["them": "T", "gone": "G", "keep": "K"], forKey: "Moderation.blockedAccounts.v1")
        server.missing = ["gone"]
        let old = BlockList(defaults: d2, backend: server.backend(account: { "me" }, stored: "me"))
        await old.refresh()

        XCTAssertNil(server.active["me"]?["them"], "the stale block is not uploaded")
        XCTAssertFalse(old.isBlocked("them"), "and the old device drops it")
        XCTAssertFalse(old.isBlocked("gone"), "an account that no longer exists is dropped")
        XCTAssertTrue(old.isBlocked("keep"))
        XCTAssertNotNil(server.active["me"]?["keep"])
    }

    @MainActor
    func testB51_AnOldEntryUnblockedBeforeImportIsRecordedForTheAccount() async throws {
        let (d, s) = try scratchDefaults(); defer { d.removePersistentDomain(forName: s) }
        d.set(["them": "T"], forKey: "Moderation.blockedAccounts.v1")
        let server = FakeServer()
        server.online = false
        let list = BlockList(defaults: d, backend: server.backend(account: { "me" }, stored: "me"))
        list.unblock("them")           // offline, before the list was ever imported
        await settle()
        server.online = true
        await list.refresh()
        XCTAssertNil(server.active["me"]?["them"])
        XCTAssertEqual(server.removed["me"], ["them"], "so another old device cannot put it back")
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
