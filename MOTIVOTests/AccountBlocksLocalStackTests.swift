//
//  AccountBlocksLocalStackTests.swift
//  MOTIVOTests
//
//  B-51. `BlockList` with the shipping backend, against the local Supabase
//  stack: the app's real requests, a real member session, the real functions
//  and policy. Skips when the stack is not running. Needs the B-51 migration
//  (`supabase migration up --local`).
//
//  LOCAL STACK ONLY. No production fixtures are used or touched.
//

import XCTest
import CryptoKit
@testable import Etudes

@MainActor
final class AccountBlocksLocalStackTests: XCTestCase {

    /// C-100: fails the test if the host app's launch activation writes the backend mode.
    private let activationSentinel = AppActivationWriteSentinel()

    private static let baseURLString = "http://127.0.0.1:54321"
    private static let jwtSecret = "super-secret-jwt-token-with-at-least-32-characters-long"
    /// Local-stack service role, used ONLY for fixture setup and read-back so
    /// the assertions do not depend on the same policy path under test.
    /// `follows_insert_requester` requires `follower_user_id = auth.uid()`, so
    /// seeding BOTH directions is impossible as either party.
    private static let serviceKey =
        "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9."
        + "eyJpc3MiOiJzdXBhYmFzZS1kZW1vIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImV4cCI6MTk4MzgxMjk5Nn0."
        + "EGIM96RAZx35lJzdJsyH-qQwv8Hdp7fsn3W0YpN81IU"

    private static let anonKey =
        "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9."
        + "eyJpc3MiOiJzdXBhYmFzZS1kZW1vIiwicm9sZSI6ImFub24iLCJleHAiOjE5ODM4MTI5OTZ9."
        + "CRXP1A7WOeoJeXxjNni43kdQwgnWNReilDMblYTn_I0"

    /// Dedicated B-51 identities. Never production ids.
    private static let A = "00000000-0000-0000-0000-00000000aaa5"
    private static let B = "00000000-0000-0000-0000-00000000bbb5"

    private func skipUnlessLocalStack() throws {
        guard URL(string: Self.baseURLString)!.host == "127.0.0.1" else { XCTFail("non-loopback"); return }
        guard Self.probe() else { throw XCTSkip("local Supabase stack not reachable — run `supabase start`") }
    }

    private static func probe() -> Bool {
        var r = URLRequest(url: URL(string: baseURLString + "/rest/v1/")!); r.timeoutInterval = 3
        r.setValue(anonKey, forHTTPHeaderField: "apikey")
        let sem = DispatchSemaphore(value: 0); var ok = false
        URLSession.shared.dataTask(with: r) { _, resp, _ in
            if let h = resp as? HTTPURLResponse { ok = h.statusCode < 500 }; sem.signal()
        }.resume()
        _ = sem.wait(timeout: .now() + 5)
        return ok
    }

    override func setUp() async throws {
        try await super.setUp()
        activationSentinel.start()
        BackendConfig.apiBaseURL = URL(string: Self.baseURLString)
        BackendConfig.apiToken = Self.anonKey
        NetworkManager.shared.baseURL = URL(string: Self.baseURLString)
        NetworkManager.shared.setBearerToken(Self.mintJWT(sub: Self.A))
        UserDefaults.standard.set(Self.A, forKey: "supabaseUserID_v1")
        setBackendMode(.backendConnected)
        // C-100: own disposable identities, and REALLY wired to the local stack,
        // or this test fails here. An unreachable stack still skips in the test.
        if LocalStackSupport.isReachable() {
            try await LocalStackSupport.ensureIdentities([Self.A, Self.B])
            try LocalStackSupport.requireRealBackend()
        }
        await Self.clearFixtures()
    }

    override func tearDown() async throws {
        activationSentinel.assertNoHostActivationWrites()
        await Self.clearFixtures()
        NetworkManager.shared.setBearerToken(nil)
        UserDefaults.standard.removeObject(forKey: "supabaseUserID_v1")
        try await super.tearDown()
    }


    // MARK: - The app's own calls against the real functions and policy

    private func scratch() throws -> UserDefaults {
        let suite = "AccountBlocksLocalStackTests.\(UUID().uuidString)"
        let d = try XCTUnwrap(UserDefaults(suiteName: suite))
        addTeardownBlock { d.removePersistentDomain(forName: suite) }
        return d
    }

    private static func blockRow() async -> (exists: Bool, removed: Bool, label: String?) {
        let (c, d) = await rest("rest/v1/account_blocks?blocker_user_id=eq.\(A)&blocked_user_id=eq.\(B)&select=removed_at,label", "GET")
        guard c == 200, let row = ((try? JSONSerialization.jsonObject(with: d)) as? [[String: Any]])?.first else {
            return (false, false, nil)
        }
        return (true, !(row["removed_at"] is NSNull), row["label"] as? String)
    }

    /// One member, two devices, the shipping backend: block on one, see it on
    /// the other, unblock there, see that back, and an old list cannot undo it.
    func testBlockUnblockAndLegacyImportThroughTheRealBackend() async throws {
        try skipUnlessLocalStack()
        try await Self.seed(aToB: "approved", bToA: "approved")
        let phone = BlockList(defaults: try scratch(), backend: .live)
        let pad = BlockList(defaults: try scratch(), backend: .live)

        let ok = await phone.block(Self.B, displayName: "B Name")
        XCTAssertTrue(ok, "the server confirmed the block")
        XCTAssertFalse(phone.isUnconfirmed(Self.B))
        let (aToB, bToA) = await Self.rows()
        XCTAssertNil(aToB, "my follow of them went with the block")
        XCTAssertNil(bToA, "and theirs of me")
        var row = await Self.blockRow()
        XCTAssertTrue(row.exists && !row.removed)
        XCTAssertEqual(row.label, "B Name")

        XCTAssertFalse(pad.isBlocked(Self.B))
        await pad.refresh()
        XCTAssertTrue(pad.isBlocked(Self.B), "the other device reads it through the member's own policy")
        XCTAssertEqual(pad.blocked[Self.B], "B Name")

        pad.unblock(Self.B)
        for _ in 0..<50 {
            row = await Self.blockRow()
            if row.removed { break }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        XCTAssertTrue(row.removed, "the unblock reached the server and the row is kept as removed")
        await phone.refresh()
        XCTAssertFalse(phone.isBlocked(Self.B), "the first device follows the unblock")

        let legacy = await AccountBlocksService.block(as: Self.A, Self.B, label: "old list", earlier: EarlierBlock(decidedAt: nil))
        guard case .success(let active) = legacy else { return XCTFail("legacy import call failed: \(legacy)") }
        XCTAssertFalse(active, "an old list does not block again after the unblock")
        let stale = await AccountBlocksService.block(as: Self.A, Self.B, label: "waiting",
                                                     earlier: EarlierBlock(decidedAt: Date().addingTimeInterval(-3600)))
        guard case .success(let staleActive) = stale else { return XCTFail("earlier block call failed: \(stale)") }
        XCTAssertFalse(staleActive, "nor does a block made before the unblock and sent after it")
        row = await Self.blockRow()
        XCTAssertTrue(row.removed)

        // An instruction that belongs to another account is refused by the
        // function itself, whatever the device believes.
        let asOther = await NetworkManager.shared.request(
            path: "/rest/v1/rpc/unblock_account", method: "POST", query: nil,
            jsonBody: try JSONSerialization.data(withJSONObject: ["p_user_id": Self.A, "p_as": Self.B]), headers: [:])
        guard case .failure(let refusal) = asOther else { return XCTFail("carried out as another account") }
        XCTAssertTrue(AccountBlocksService.isAccountChanged(refusal), "\(refusal)")
        let wrongOwner = await AccountBlocksService.block(as: Self.B, Self.A, label: nil, earlier: nil)
        guard case .failure(let stopped) = wrongOwner else { return XCTFail("sent as another account") }
        XCTAssertTrue(stopped is BlockAccountChanged)

        let again = await phone.block(Self.B, displayName: nil)
        XCTAssertTrue(again, "a deliberate block does")
        row = await Self.blockRow()
        XCTAssertTrue(row.exists && !row.removed)
        XCTAssertEqual(row.label, "Blocked account")
    }

    /// The honest-failure path with the real transport: no session, no block.
    func testABlockWithoutASessionIsNotReportedAsDone() async throws {
        try skipUnlessLocalStack()
        try await Self.seed(aToB: "approved", bToA: "approved")
        NetworkManager.shared.setBearerToken("not-a-token")
        let list = BlockList(defaults: try scratch(), backend: .live)

        let ok = await list.block(Self.B, displayName: "B")
        XCTAssertFalse(ok)
        XCTAssertTrue(list.isUnconfirmed(Self.B))
        let (aToB, bToA) = await Self.rows()
        XCTAssertEqual(aToB, "approved", "nothing was removed")
        XCTAssertEqual(bToA, "approved")
        let row = await Self.blockRow()
        XCTAssertFalse(row.exists)

        NetworkManager.shared.setBearerToken(Self.mintJWT(sub: Self.A))
        await list.refresh()
        XCTAssertFalse(list.isUnconfirmed(Self.B), "the retry finishes it")
        let after = await Self.rows()
        XCTAssertNil(after.0); XCTAssertNil(after.1)
    }

    // MARK: - Fixtures (local stack only)

    private static func seed(aToB: String?, bToA: String?) async throws {
        var rows: [[String: Any]] = []
        if let s = aToB { rows.append(["follower_user_id": A, "followed_user_id": B, "status": s]) }
        if let s = bToA { rows.append(["follower_user_id": B, "followed_user_id": A, "status": s]) }
        guard !rows.isEmpty else { return }
        let (code, body) = await restRaw("rest/v1/follows", "POST", rows)
        guard code == 201 || code == 200 else {
            throw NSError(domain: "fixture", code: code,
                          userInfo: [NSLocalizedDescriptionKey: "seed failed \(code): \(String(data: body, encoding: .utf8) ?? "")"])
        }
    }

    /// Reads back both directions. Uses the service role so the fixture check is
    /// independent of the policy path under test.
    private static func rows() async -> (String?, String?) {
        func status(_ f: String, _ t: String) async -> String? {
            let (c, d) = await rest("rest/v1/follows?follower_user_id=eq.\(f)&followed_user_id=eq.\(t)&select=status", "GET")
            guard c == 200,
                  let arr = (try? JSONSerialization.jsonObject(with: d)) as? [[String: Any]],
                  let first = arr.first else { return nil }
            return first["status"] as? String
        }
        return (await status(A, B), await status(B, A))
    }

    private static func clearFixtures() async {
        _ = await rest("rest/v1/account_blocks?blocker_user_id=eq.\(A)", "DELETE")
        _ = await rest("rest/v1/follows?follower_user_id=eq.\(A)&followed_user_id=eq.\(B)", "DELETE")
        _ = await rest("rest/v1/follows?follower_user_id=eq.\(B)&followed_user_id=eq.\(A)", "DELETE")
    }

    @discardableResult
    private static func rest(_ path: String, _ method: String) async -> (Int, Data) {
        await restRaw(path, method, nil)
    }

    private static func restRaw(_ path: String, _ method: String, _ body: Any?) async -> (Int, Data) {
        var r = URLRequest(url: URL(string: baseURLString + "/" + path)!)
        r.httpMethod = method
        r.setValue(serviceKey, forHTTPHeaderField: "apikey")
        r.setValue("Bearer " + serviceKey, forHTTPHeaderField: "Authorization")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let body { r.httpBody = try? JSONSerialization.data(withJSONObject: body) }
        guard let (d, resp) = try? await URLSession.shared.data(for: r) else { return (-1, Data()) }
        return ((resp as? HTTPURLResponse)?.statusCode ?? -1, d)
    }

    private static func mintJWT(sub: String) -> String {
        func b64(_ d: Data) -> String {
            d.base64EncodedString()
                .replacingOccurrences(of: "+", with: "-")
                .replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: "=", with: "")
        }
        let header = b64(Data(#"{"alg":"HS256","typ":"JWT"}"#.utf8))
        let exp = Int(Date().addingTimeInterval(3600).timeIntervalSince1970)
        let payload = b64(Data("{\"sub\":\"\(sub)\",\"role\":\"authenticated\",\"aud\":\"authenticated\",\"exp\":\(exp)}".utf8))
        let signing = "\(header).\(payload)"
        let sig = HMAC<SHA256>.authenticationCode(for: Data(signing.utf8),
                                                  using: SymmetricKey(data: Data(jwtSecret.utf8)))
        return "\(signing).\(b64(Data(sig)))"
    }
}
