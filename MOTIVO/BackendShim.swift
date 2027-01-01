// CHANGE-ID: 20260610_204500_Phase3A_PDFThumbnailAsImage
// SCOPE: PDF Scores Phase 3A — publish local PDFs as generated selected-page JPEG thumbnails only; no PDF upload, no remote model/UI changes.
// SEARCH-TOKEN: 20260610_204500_Phase3A_PDFThumbnailAsImage

// CHANGE-ID: 20260430_161500_BackendShim_ThoughtPrivacyFeedGate
// SCOPE: BackendShim privacy only — keep owner-private backend posts out of all/feed results while preserving mine results; no schema/payload/rendering changes.
// SEARCH-TOKEN: 20260430_161500_BackendShim_ThoughtPrivacyFeedGate

// CHANGE-ID: 20260309_142900_OwnerStatsBackendFetch_protocolfix_e31a
// SCOPE: Add analytics-only full-history owner fetch to BackendPublishService and both conformers; no feed-store or publish-flow changes.
// SEARCH-TOKEN: 20260309_142900_OwnerStatsBackendFetch_protocolfix_e31a


// CHANGE-ID: 20260222_103500_PublishSkipOversizeWarningRoot_7d9c
// SCOPE: Post publish warning when oversized attachments are skipped (>50MB) using NotificationCenter; show alert in ContentView root. No publish logic changes.

extension Notification.Name {
    static let backendPublishSkippedOversizedAttachments = Notification.Name("backendPublishSkippedOversizedAttachments_v1")
}

// CHANGE-ID: 20260222_163858_PublishSkipOversize_OptionB
// SCOPE: Storage & Media Hygiene — Option B publish behavior: skip oversized attachments (>50MB) but publish remaining refs (no UI changes)
// SEARCH-TOKEN: 20260222_142900_DelPostStorageCleanup_50MB_1f3c

// CHANGE-ID: 20260222_123955_MediaHygieneCap50MB_9a1f
// SCOPE: Storage & Media Hygiene — Cap uploads at 50MB fail-closed before Data(contentsOf:) in BackendShim.uploadStorageObject
// SEARCH-TOKEN: 20260222_123955_MediaHygieneCap50MB_9a1f

// CHANGE-ID: 20260221_071500_NotesPrivacyClear_4c8a
// SCOPE: Notes privacy toggle (connected mode) — PATCH must clear posts.notes when notes are private or empty, so follower surfaces never show stale notes.
// SEARCH-TOKEN: 20260221_071500_NotesPrivacyClear_4c8a

// CHANGE-ID: 20260221_142658_FollowInfraFix_9f2c
// SCOPE: Follow infra hardening — enforce requests-off (account_directory), fix decline/remove follower delete semantics, add follower revoke swipe.
// SEARCH-TOKEN: 20260221_142658_FollowInfraFix_9f2c

// CHANGE-ID: 20260213_210205_ConnectedOfflineResilience_FeedSnapshot
// SCOPE: Connected-mode Offline Resilience — preserve last-known feed snapshot on refresh failure; no UI changes; no backend/schema changes.
// SEARCH-TOKEN: 20260213_210205_FeedSnapshotRetention

// CHANGE-ID: 20260213_074012_ab077a83
// SCOPE: Fix duplicate post_shares insert mapping: return typed .alreadyShared outcome (409/23505) and propagate to UI; no backend/schema changes.
// SEARCH-TOKEN: 20260213_070034_PostShares_DuplicateOutcome

// CHANGE-ID: 20260212_224356_PostShares_AlreadyShared
// SCOPE: Map duplicate post_shares insert (409/23505) to BackendPostShareAlreadySharedError for UI "Already shared." handling.
// SEARCH-TOKEN: 20260212_224356_PostShares_AlreadyShared

// CHANGE-ID: 20260212_083300_PostSharesService_GREEN
// SCOPE: Add post_shares service surface (fetch/insert/mark-viewed/delete) and fix BackendEnvironment.follow/shares property placement.
// SEARCH-TOKEN: 20260212_083300_PostSharesService_GREEN

// CHANGE-ID: 20260206_104437_BackendShim_DisplayNameFromCoreData_972b4909
// SCOPE: Include attachment display_name in backend posts.attachments, preferring Core Data Attachment.title; fall back to persisted per-ID store.
// SEARCH-TOKEN: 20260206_092154_AttachDisplayNames_94a0e8

// CHANGE-ID: 20260205_072955_LiveIdentityCache_f1a8c7
// SCOPE: Live directory identity cache updates (merge on upsert + force-refresh on directory fetch)
// SEARCH-TOKEN: 20260205_072955_LiveIdentityCache_f1a8c7

// CHANGE-ID: 20260203_081447_IdentityHydrationSmoothing
// SCOPE: Non-owner identity hydration smoothing: preserve directory cache during fetch; merge identities before publishing posts

// SEARCH-TOKEN: 20260128_192500_14_3A_MainActorPublishingFix


// SEARCH-TOKEN: 20260121_180200_Phase14_Step3_DirectoryBatchCache
// SEARCH-TOKEN: 20260121_124000_P13F_BackendFollowersFetch

// SEARCH-TOKEN: P13D1-CONNECTED-MODE-20260121_114321

// SEARCH-TOKEN: ACTIVITY-READ-PARITY-20260119

//
// SEARCH-TOKEN: 20260112_141800_Step9B_BackendFollowGraph_Fix1
//
// SEARCH-TOKEN: 20260112_140516_Step9B_BackendFollowGraph
//
// SEARCH-TOKEN: 20260109_121500_Step8G_Phase3_Fix_8G3A
//
// Prior CHANGE-ID retained below for provenance:
// UNIQUE-TOKEN: 20260112_131015_backendshim_id_canon

// SEARCH-TOKEN: ACTIVITY-READ-PARITY-20260119

// SEARCH-TOKEN: 20260122_113000_Phase142_BackendShimIgnoreOverride

// SEARCH-TOKEN: 20260129_090937_14_3H_SignOutFeedReset_SignInReliability

// CHANGE-ID: 20260130_155652_ShareTogglePersist
// SCOPE: BackendShim: ensure idempotent publish updates is_public via PATCH metadata on every uploadPost attempt (including 409 existing-post path).
import Foundation
import CoreData
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

public enum BackendKeys {
    public static let modeKey = "backendMode_v1"
}

@inline(__always)
public func setBackendMode(_ mode: BackendMode) {
    // C-55: write ONLY on an actual change. A UserDefaults write posts a
    // change notification even when the stored value is identical, and this
    // function is reached from `applyActivation`, which runs inside a root
    // `.onReceive` — so the redundant write invalidated the root body, which
    // re-delivered the publisher, which called this again on the next frame.
    // Measured on Device A as a per-frame loop off CA::Transaction::commit.
    // The guard removes the no-op write and nothing else: a genuine mode
    // change writes exactly as before.
    if UserDefaults.standard.string(forKey: BackendKeys.modeKey) == mode.rawValue { return }
    UserDefaults.standard.set(mode.rawValue, forKey: BackendKeys.modeKey)
}

public enum BackendMode: String, CaseIterable, Identifiable {
    case localSimulation
    case backendConnected
    case backendPreview

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .localSimulation: return "Local Simulation"
        case .backendConnected: return "Connected"
        case .backendPreview: return "Backend Preview"
        }
    }
}

public struct BackendPost: Codable, Identifiable, Hashable {
    public let id: UUID
    public let ownerUserID: String?
    public let sessionID: UUID?
    public let sessionTimestamp: String?
    public let durationSeconds: Int?
    public let createdAt: String?
    public let updatedAt: String?
    public let isPublic: Bool?
    public let activityLabel: String?
    public let activityType: String?
    public let activityDetail: String?
    public let instrumentLabel: String?
    public let effort: Int?

    // Step 12 (beta parity): notes
    public let notes: String?

    // Step 8G: attachments (jsonb)
    public let attachments: [[String: String]]?

    public enum CodingKeys: String, CodingKey {
        case id
        case ownerUserID = "owner_user_id"
        case sessionID = "session_id"
        case sessionTimestamp = "session_timestamp"
        case durationSeconds = "duration_seconds"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case isPublic = "is_public"
        case activityLabel = "activity_label"
        case activityType = "activity_type"
        case activityDetail = "activity_detail"
        case instrumentLabel = "instrument_label"
        case notes = "notes"
        case attachments = "attachments"
        case effort = "effort"
    }
}

@MainActor
public final class BackendFeedStore: ObservableObject {
    public static let shared = BackendFeedStore()

    @Published public private(set) var minePosts: [BackendPost] = []
    @Published public private(set) var allPosts: [BackendPost] = []

    // Phase 14 Step 3: Directory identity cache (viewer-side)
    @Published public private(set) var directoryAccountsByUserID: [String: DirectoryAccount] = [:]

    @Published public private(set) var lastRawCount: Int = 0
    @Published public private(set) var lastMineCount: Int = 0
    @Published public private(set) var lastOwnerKey: String? = nil
    @Published public private(set) var lastOwnerSamples: [String] = []
    @Published public private(set) var lastCreatedAtSamples: [String] = []

    @Published public private(set) var lastScope: String? = nil
    @Published public private(set) var lastAllCount: Int = 0
    @Published public private(set) var lastTargetOwnerCount: Int = 0
    @Published public private(set) var lastTargetOwnerSamples: [String] = []

    @Published public private(set) var isFetching: Bool = false
    @Published public private(set) var lastError: String? = nil
    @Published public private(set) var lastFetchAt: Date? = nil

    private init() {}

    // Phase 14.3H (A): Connected-mode sign-out must clear feed state.
    // This is a pure in-memory reset (no backend calls).
    public func resetForSignOut() {
        // NOTE: Do not clear directoryAccountsByUserID here.
        // Identity cache should survive in-flight refreshes to avoid non-owner name flips.

        lastRawCount = 0
        lastMineCount = 0
        lastOwnerKey = nil
        lastOwnerSamples = []
        lastCreatedAtSamples = []

        lastScope = nil
        lastAllCount = 0
        lastTargetOwnerCount = 0
        lastTargetOwnerSamples = []

        isFetching = false
        lastError = nil
        lastFetchAt = nil
    }


    public func beginFetch(ownerKey: String, scope: String, targetOwners: [String]) {
        isFetching = true
        lastError = nil

        lastOwnerKey = ownerKey
        lastScope = scope

        lastRawCount = 0
        lastMineCount = 0
        lastAllCount = 0

        lastOwnerSamples = []
        lastCreatedAtSamples = []

        lastTargetOwnerCount = targetOwners.count
        lastTargetOwnerSamples = Array(targetOwners.prefix(3))

        // NOTE: Do not clear directoryAccountsByUserID here.
        // Identity cache should survive in-flight refreshes to avoid non-owner name flips.
    }

    public func endFetchSuccess(rawPosts: [BackendPost], minePosts: [BackendPost], allPosts: [BackendPost]) {
        self.lastRawCount = rawPosts.count
        self.lastMineCount = minePosts.count
        self.lastAllCount = allPosts.count

        self.lastOwnerSamples = Array(rawPosts.prefix(3)).map { ($0.ownerUserID ?? "<nil>") }
        self.lastCreatedAtSamples = Array(rawPosts.prefix(3)).map { ($0.createdAt ?? "<nil>") }

        self.minePosts = minePosts
        self.allPosts = allPosts

        self.lastFetchAt = Date()
        self.isFetching = false
        self.lastError = nil
    }

    

    // Phase 14 Step 3: Merge directory accounts into the in-memory cache.
    public func mergeDirectoryAccounts(_ accounts: [String: DirectoryAccount]) {
        guard !accounts.isEmpty else { return }
        var merged = directoryAccountsByUserID
        for (k, v) in accounts { merged[k] = v }
        directoryAccountsByUserID = merged
    }
    public func endFetchFailure(_ error: Error) {
        isFetching = false
        lastError = error.localizedDescription
    }
    }


// MARK: - P6-I-02 Unit 2c — what a bound withdrawal actually established

/// What a bound withdrawal ESTABLISHED. There is deliberately no case meaning
/// "withdrawn": a publish whose outcome the client never learned can still
/// commit afterwards, and nothing the client observes can rule that out.
public enum WithdrawalOutcome: Equatable {
    /// The owner-scoped DELETE removed exactly the requested row — at that instant.
    case rowDeleted
    /// A validated `[]`: absent, not this owner's, or not yet committed. The
    /// client cannot tell which, so this is NOT proof of absence.
    case noRowMatched
    /// `SimulatedPublishService` answered: nothing was sent, nothing verified.
    /// REACHABLE WHENEVER HTTP CONFIG IS ABSENT — in backendPreview OR
    /// backendConnected mode (`BackendEnvironment.publish` falls back to the
    /// simulated service whenever `BackendConfig`/`NetworkManager.baseURL` is
    /// missing). It is NOT preview-only, and it is never proof of anything.
    case simulatedUnverified
}

/// The demote is a fail-safe, recorded and never decisive.
public enum DemoteOutcome: Equatable { case applied, notApplied, undetermined }

public enum WithdrawalResultError: Error, Equatable, CustomStringConvertible {
    /// A 2xx whose body is not `[]` and not exactly the requested row.
    case undetermined
    public var description: String { "WithdrawalResultError.undetermined" }
}

/// A 2xx representation for a request filtered to ONE post id. Either `[]`, or
/// exactly one object whose `id` is a UUID equal to the requested one. Anything
/// else — not JSON, not an array, several rows, a missing or foreign id — is
/// undetermined. "A well-formed array" is not enough, and neither is "≥1 row".
enum SingleRowRepresentation: Equatable {
    case zeroRows, theRequestedRow, undetermined

    static func classify(_ data: Data, requestedID: UUID) -> SingleRowRepresentation {
        guard let parsed = try? JSONSerialization.jsonObject(with: data),
              let rows = parsed as? [Any] else { return .undetermined }
        if rows.isEmpty { return .zeroRows }
        guard rows.count == 1,
              let row = rows[0] as? [String: Any],
              let raw = row["id"] as? String,
              let id = UUID(uuidString: raw),
              id == requestedID else { return .undetermined }
        return .theRequestedRow
    }
}

public protocol BackendPublishService {
    func uploadPost(_ payload: SessionSyncQueue.PostPublishPayload) async -> Result<Void, Error>
    func deletePost(_ postID: UUID) async -> Result<Void, Error>
    /// C-61 / P4-U2a-2: demote to private, then delete. See the HTTP service.
    func unsharePost(_ postID: UUID) async -> Result<Void, Error>
    /// P6-I-02 Unit 2b. The QUEUE's entry points: every request is sent as
    /// `binding.expectedOwner`, or not at all. The unbound methods above are
    /// unchanged and remain the direct-delete and test paths.
    /// S2b. `admission` is asked EXACTLY ONCE, immediately before the service's
    /// first transport call, after attachment preparation and body encoding. It
    /// answers "is this still the member's current intent?"; identity stays
    /// `binding`'s question, asked before every request. Callers with no queue
    /// revision use the compatibility overload below, which always admits.
    func uploadPost(_ payload: SessionSyncQueue.PostPublishPayload, binding: OperationBinding,
                    admission: @MainActor @escaping () -> Bool) async -> Result<Void, Error>
    /// P6-I-02 Unit 2c. Reports what the withdrawal ESTABLISHED — never "withdrawn".
    func unsharePost(_ postID: UUID, binding: OperationBinding) async -> Result<WithdrawalOutcome, Error>
    /// S1. The journal delete's direct delete, OWNER-BOUND. Same sequence as the
    /// unbound `deletePost` (refs, objects, row), but every request is sent as the
    /// binding's owner, owner-filtered, and the row DELETE is validated.
    /// A validated `[]` is `.noRowMatched`, which the caller treats as success:
    /// a never-shared entry produces exactly that.
    func deletePost(_ postID: UUID, binding: OperationBinding) async -> Result<WithdrawalOutcome, Error>
    func updatePost(_ postID: UUID) async -> Result<Void, Error>
    func fetchFeed(scope: String) async -> Result<Void, Error>
    func fetchAllOwnerPostsForAnalytics(ownerUserID: String, pageSize: Int) async -> Result<[BackendPost], Error>
}

public extension BackendPublishService {
    /// S2b compatibility: the pre-S2b bound signature, which always admits. It
    /// keeps callers that hold no queue revision (and existing tests) unchanged.
    func uploadPost(_ payload: SessionSyncQueue.PostPublishPayload, binding: OperationBinding) async -> Result<Void, Error> {
        await uploadPost(payload, binding: binding, admission: { true })
    }
}

public protocol BackendProfileService {}

/// C-43. Outcomes a relationship delete must be able to report distinctly.
public enum FollowRelationshipError: LocalizedError {
    /// The intended directional row did not exist. NOT a transport failure, and
    /// deliberately not reported as success: the previous implementation could
    /// not tell these apart, which is what made it destructive.
    case notFound
    /// A 2xx whose body could not be read as a row set. Refused rather than
    /// assumed to be a deletion.
    case undeterminedResult

    public var errorDescription: String? {
        switch self {
        case .notFound: return "That relationship no longer exists."
        case .undeterminedResult: return "The server did not confirm what was removed."
        }
    }
}

public protocol BackendFollowService {
    func fetchFollowingApproved() async -> Result<[String], Error>
    func fetchFollowersApproved() async -> Result<[String], Error>
    func fetchIncomingRequests() async -> Result<[String], Error>
    func fetchOutgoingRequests() async -> Result<[String], Error>

    func requestFollow(to targetUserID: String) async -> Result<Void, Error>
    func approveFollow(from requesterUserID: String) async -> Result<Void, Error>
    func declineFollow(from requesterUserID: String) async -> Result<Void, Error>
    func unfollow(_ targetUserID: String) async -> Result<Void, Error>
    /// C-43. DISTINCT FROM `unfollow`, and that distinction is the fix.
    /// `unfollow` deletes me→them; this deletes them→me. One function serving
    /// both directions is exactly how one action came to destroy two
    /// relationships.
    func removeFollower(_ followerUserID: String) async -> Result<Void, Error>
}

/// S2b. The publish was superseded by a newer intent while its attachments were
/// being prepared, so it was never admitted to the transport. ALWAYS a hold for the
/// queue: never success, never a duplicate-409.
public enum PublishAdmissionError: Error, Equatable, CustomStringConvertible {
    case supersededBeforeFirstSend
    public var description: String { "Superseded before the first send: nothing was sent." }
}

/// F-9. Why a simulated delete did nothing. Readable through both
/// `localizedDescription` and `String(describing:)`, which the Debug viewer uses.
public enum SimulatedPublishError: LocalizedError, CustomStringConvertible, Equatable {
    case deletionNotPerformed

    public var errorDescription: String? { description }

    public var description: String {
        switch self {
        case .deletionNotPerformed:
            return "Not deleted: the simulated backend performs no network deletion."
        }
    }
}

public final class SimulatedPublishService: BackendPublishService {
    /// P6-I-02 Unit 2b. Preview makes no identity-bearing request, so the bound
    /// entry points forward to the existing simulated behaviour unchanged.
    @MainActor
    public func uploadPost(_ payload: SessionSyncQueue.PostPublishPayload, binding: OperationBinding,
                           admission: @MainActor @escaping () -> Bool) async -> Result<Void, Error> {
        // S2b. Honoured here too: a refusal must not be reported as a simulated
        // success. Everything else about the simulated service is unchanged.
        guard admission() else { return .failure(PublishAdmissionError.supersededBeforeFirstSend) }
        return await uploadPost(payload)
    }
    public func unsharePost(_ postID: UUID, binding: OperationBinding) async -> Result<WithdrawalOutcome, Error> {
        // The simulated service verifies nothing; it says so, and is never
        // counted as evidence. Reached in ANY mode without HTTP config.
        await unsharePost(postID).map { .simulatedUnverified }
    }

    /// F-9 preserved: the simulated service performs NO network deletion, so a
    /// bound delete reports that nothing was deleted rather than a false success.
    public func deletePost(_ postID: UUID, binding: OperationBinding) async -> Result<WithdrawalOutcome, Error> {
        await deletePost(postID).map { .simulatedUnverified }
    }

    public init() {}

    @MainActor
    public func uploadPost(_ payload: SessionSyncQueue.PostPublishPayload) async -> Result<Void, Error> {
        await BackendDiagnostics.shared.simulatedCall("PublishService.uploadPost", meta: ["postID": payload.id.uuidString])
        return .success(())
    }

    /// F-9. The simulated service performs NO network deletion. It reports that
    /// nothing was deleted as a failure, so no caller (the Debug viewer renders any
    /// success as "Deleted") can present a deletion that did not happen, and a
    /// caller that deletes locally only after the server succeeds fails closed.
    @MainActor
    public func deletePost(_ postID: UUID) async -> Result<Void, Error> {
        await BackendDiagnostics.shared.simulatedCall("PublishService.deletePost", meta: ["postID": postID.uuidString])
        return .failure(SimulatedPublishError.deletionNotPerformed)
    }

    /// True when Storage is telling us the object is not there.
    static func isAlreadyAbsent(_ error: Error) -> Bool {
        guard let ne = error as? NetworkManager.NetworkError,
              case .httpError(let status, let body) = ne else { return false }
        if status == 404 { return true }
        guard let body else { return false }
        return body.contains("NoSuchKey")
            || body.contains("\"statusCode\":\"404\"")
            || body.localizedCaseInsensitiveContains("not_found")
    }


    @MainActor
    public func unsharePost(_ postID: UUID) async -> Result<Void, Error> {
        await BackendDiagnostics.shared.simulatedCall("PublishService.unsharePost", meta: ["postID": postID.uuidString])
        return .success(())
    }

    @MainActor
    public func updatePost(_ postID: UUID) async -> Result<Void, Error> {
        await BackendDiagnostics.shared.simulatedCall("PublishService.updatePost", meta: ["postID": postID.uuidString])
        return .success(())
    }

    @MainActor
    public func fetchFeed(scope: String) async -> Result<Void, Error> {
        await BackendDiagnostics.shared.simulatedCall("PublishService.fetchFeed", meta: ["scope": scope])
        return .success(())
    }

    @MainActor
    public func fetchAllOwnerPostsForAnalytics(ownerUserID: String, pageSize: Int = 500) async -> Result<[BackendPost], Error> {
        await BackendDiagnostics.shared.simulatedCall(
            "PublishService.fetchAllOwnerPostsForAnalytics",
            meta: ["ownerUserID": ownerUserID, "pageSize": String(pageSize)]
        )
        return .success([])
    }
}

public final class SimulatedProfileService: BackendProfileService { public init() {} }

public final class SimulatedFollowService: BackendFollowService {
    public init() {}

    @MainActor
    public func fetchFollowingApproved() async -> Result<[String], Error> {
        await BackendDiagnostics.shared.simulatedCall("FollowService.fetchFollowingApproved")
        return .success([])
    }

    @MainActor
    public func fetchFollowersApproved() async -> Result<[String], Error> {
        await BackendDiagnostics.shared.simulatedCall("FollowService.fetchFollowersApproved")
        return .success([])
    }

    @MainActor
    public func fetchIncomingRequests() async -> Result<[String], Error> {
        await BackendDiagnostics.shared.simulatedCall("FollowService.fetchIncomingRequests")
        return .success([])
    }

    @MainActor
    public func fetchOutgoingRequests() async -> Result<[String], Error> {
        await BackendDiagnostics.shared.simulatedCall("FollowService.fetchOutgoingRequests")
        return .success([])
    }

    @MainActor
    public func requestFollow(to targetUserID: String) async -> Result<Void, Error> {
        await BackendDiagnostics.shared.simulatedCall("FollowService.requestFollow", meta: ["to": targetUserID])
        return .success(())
    }

    @MainActor
    public func approveFollow(from requesterUserID: String) async -> Result<Void, Error> {
        await BackendDiagnostics.shared.simulatedCall("FollowService.approveFollow", meta: ["from": requesterUserID])
        return .success(())
    }

    @MainActor
    public func declineFollow(from requesterUserID: String) async -> Result<Void, Error> {
        await BackendDiagnostics.shared.simulatedCall("FollowService.declineFollow", meta: ["from": requesterUserID])
        return .success(())
    }

    @MainActor
    public func unfollow(_ targetUserID: String) async -> Result<Void, Error> {
        await BackendDiagnostics.shared.simulatedCall("FollowService.unfollow", meta: ["target": targetUserID])
        return .success(())
    }

    @MainActor
    public func removeFollower(_ followerUserID: String) async -> Result<Void, Error> {
        await BackendDiagnostics.shared.simulatedCall("FollowService.removeFollower", meta: ["follower": followerUserID])
        return .success(())
    }
}




public final class HTTPBackendFollowService: BackendFollowService {
    public init() {}

    private func currentBackendUserID() -> String? {
        #if DEBUG
        if BackendEnvironment.shared.isConnected == false,
           let override = UserDefaults.standard.string(forKey: "Debug.backendUserIDOverride")?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines),
           !override.isEmpty {
            return override.lowercased()
        }
        #endif

        // Prefer Supabase user ID if present; fall back to legacy backendUserID.
        if let supa = UserDefaults.standard.string(forKey: "supabaseUserID_v1")?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines),
           !supa.isEmpty {
            return supa.lowercased()
        }
        if let legacy = UserDefaults.standard.string(forKey: "backendUserID_v1")?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines),
           !legacy.isEmpty {
            return legacy.lowercased()
        }
        return nil
    }

    private func headers(apiKey: String) -> [String: String] {
        [
            "apikey": apiKey,
                        "Prefer": "return=minimal"
        ]
    }

    public func fetchFollowingApproved() async -> Result<[String], Error> {
        guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
        }
        guard let me = currentBackendUserID(), !me.isEmpty else {
            return .success([])
        }

        let path = "rest/v1/follows?select=followed_user_id&follower_user_id=eq.\(me)&status=eq.approved"
        let result = await NetworkManager.shared.request(path: path, method: "GET", headers: headers(apiKey: apiKey))

        switch result {
        case .success(let data):
            do {
                let obj = try JSONSerialization.jsonObject(with: data, options: [])
                let rows = obj as? [[String: Any]] ?? []
                let ids = rows.compactMap { ($0["followed_user_id"] as? String)?.lowercased() }
                return .success(ids)
            } catch {
                return .failure(error)
            }

        case .failure(let e):
            return .failure(e)
        }
    }

    
public func fetchFollowersApproved() async -> Result<[String], Error> {
    guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
        return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
    }
    guard let me = currentBackendUserID(), !me.isEmpty else {
        return .success([])
    }

    let path = "rest/v1/follows?select=follower_user_id&followed_user_id=eq.\(me)&status=eq.approved"
    let result = await NetworkManager.shared.request(path: path, method: "GET", headers: headers(apiKey: apiKey))

    switch result {
    case .success(let data):
        do {
            let obj = try JSONSerialization.jsonObject(with: data, options: [])
            let rows = obj as? [[String: Any]] ?? []
            let ids = rows.compactMap { ($0["follower_user_id"] as? String)?.lowercased() }
            return .success(ids)
        } catch {
            return .failure(error)
        }

    case .failure(let e):
        return .failure(e)
    }
}

public func fetchIncomingRequests() async -> Result<[String], Error> {
        guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
        }
        guard let me = currentBackendUserID(), !me.isEmpty else {
            return .success([])
        }

        let path = "rest/v1/follows?select=follower_user_id&followed_user_id=eq.\(me)&status=eq.requested"
        let result = await NetworkManager.shared.request(path: path, method: "GET", headers: headers(apiKey: apiKey))

        switch result {
        case .success(let data):
            do {
                let obj = try JSONSerialization.jsonObject(with: data, options: [])
                let rows = obj as? [[String: Any]] ?? []
                let ids = rows.compactMap { ($0["follower_user_id"] as? String)?.lowercased() }
                return .success(ids)
            } catch {
                return .failure(error)
            }

        case .failure(let e):
            return .failure(e)
        }
    }

    public func fetchOutgoingRequests() async -> Result<[String], Error> {
        guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
        }
        guard let me = currentBackendUserID(), !me.isEmpty else {
            return .success([])
        }

        let path = "rest/v1/follows?select=followed_user_id&follower_user_id=eq.\(me)&status=eq.requested"
        let result = await NetworkManager.shared.request(path: path, method: "GET", headers: headers(apiKey: apiKey))

        switch result {
        case .success(let data):
            do {
                let obj = try JSONSerialization.jsonObject(with: data, options: [])
                let rows = obj as? [[String: Any]] ?? []
                let ids = rows.compactMap { ($0["followed_user_id"] as? String)?.lowercased() }
                return .success(ids)
            } catch {
                return .failure(error)
            }

        case .failure(let e):
            return .failure(e)
        }
    }

    public func requestFollow(to targetUserID: String) async -> Result<Void, Error> {
        guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
        }
        guard let me = currentBackendUserID(), !me.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 2, userInfo: [NSLocalizedDescriptionKey: "Missing backend user id"]))
        }

        let body: [String: Any] = [
            "follower_user_id": me,
            "followed_user_id": targetUserID.lowercased(),
            "status": "requested"
        ]
        do {
            let json = try JSONSerialization.data(withJSONObject: body, options: [])
            let result = await NetworkManager.shared.request(path: "rest/v1/follows", method: "POST", jsonBody: json, headers: headers(apiKey: apiKey))
            switch result {
            case .success:
                return .success(())
            case .failure(let e):
                // Idempotence: if already exists, treat as OK.
                if let ne = e as? NetworkManager.NetworkError, case .httpError(let status, _) = ne, status == 409 {
                    return .success(())
                }
                return .failure(e)
            }
        } catch {
            return .failure(error)
        }
    }

    public func approveFollow(from requesterUserID: String) async -> Result<Void, Error> {
        guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
        }
        guard let me = currentBackendUserID(), !me.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 2, userInfo: [NSLocalizedDescriptionKey: "Missing backend user id"]))
        }

        let patch: [String: Any] = [
            "status": "approved",
            "updated_at": ISO8601DateFormatter().string(from: Date())
        ]
        do {
            let json = try JSONSerialization.data(withJSONObject: patch, options: [])
            let path = "rest/v1/follows?follower_user_id=eq.\(requesterUserID.lowercased())&followed_user_id=eq.\(me)"
            let result = await NetworkManager.shared.request(path: path, method: "PATCH", jsonBody: json, headers: headers(apiKey: apiKey))
            switch result {
            case .success:
                return .success(())
            case .failure(let e):
                return .failure(e)
            }
        } catch {
            return .failure(error)
        }
    }

    /// C-43. Declining an incoming request deletes THEIR row only. My own
    /// outgoing follow of that person is separate state and survives.
    public func declineFollow(from requesterUserID: String) async -> Result<Void, Error> {
        guard let me = currentBackendUserID(), !me.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 2, userInfo: [NSLocalizedDescriptionKey: "Missing backend user id"]))
        }
        return await deleteFollowRow(follower: requesterUserID.lowercased(), followed: me)
    }

    /// C-43. Unfollowing deletes MY row only. Their follow of me survives.
    public func unfollow(_ targetUserID: String) async -> Result<Void, Error> {
        guard let me = currentBackendUserID(), !me.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 2, userInfo: [NSLocalizedDescriptionKey: "Missing backend user id"]))
        }
        return await deleteFollowRow(follower: me, followed: targetUserID.lowercased())
    }

    /// C-43. Removing a follower deletes THEIR row only. My own follow of them
    /// survives.
    public func removeFollower(_ followerUserID: String) async -> Result<Void, Error> {
        guard let me = currentBackendUserID(), !me.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 2, userInfo: [NSLocalizedDescriptionKey: "Missing backend user id"]))
        }
        return await deleteFollowRow(follower: followerUserID.lowercased(), followed: me)
    }

    /// C-43. ONE correctly-directed DELETE, with reliable evidence that the
    /// intended row was actually matched.
    ///
    /// ── WHY THE OLD CODE DELETED BOTH DIRECTIONS ──────────────────────────
    ///
    /// `headers(apiKey:)` sets `Prefer: return=minimal` globally, and PostgREST
    /// answers a zero-match DELETE with **204 and an empty body** under it. With
    /// no way to tell "deleted" from "matched nothing", the previous code fired
    /// BOTH directional deletes and reported success if either returned 2xx.
    /// **That made a directional action destroy the opposite relationship**, and
    /// it did so even when the intended row did not exist.
    ///
    /// ── THE REPLACEMENT, VERIFIED AGAINST THE INSTALLED STACK ─────────────
    ///
    /// `Prefer: return=representation` makes PostgREST return the deleted rows
    /// in the BODY, which `NetworkManager.request` already surfaces. Measured:
    /// a match returns `[{…}]`, a zero-match returns `[]`.
    ///
    /// `Prefer: count=exact` is deliberately NOT used: it reports through the
    /// `Content-Range` HEADER, which this client's signature does not expose.
    ///
    /// **Directional correctness must not be bought with silent success**, so a
    /// zero-match is a `notFound` failure rather than a cheerful no-op.
    private func deleteFollowRow(follower: String, followed: String) async -> Result<Void, Error> {
        guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
        }

        var h = headers(apiKey: apiKey)
        h["Prefer"] = "return=representation"

        let path = "rest/v1/follows?follower_user_id=eq.\(follower)&followed_user_id=eq.\(followed)"
        let result = await NetworkManager.shared.request(path: path, method: "DELETE", headers: h)

        switch result {
        case .failure(let e):
            return .failure(e)
        case .success(let data):
            // A 2xx alone is NOT evidence. The body is.
            guard let rows = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else {
                return .failure(FollowRelationshipError.undeterminedResult)
            }
            return rows.isEmpty ? .failure(FollowRelationshipError.notFound) : .success(())
        }
    }

}

public final class HTTPBackendPublishService: BackendPublishService {

    #if DEBUG
    /// S2b. TEST-ONLY, hosted runs only, and **main-actor isolated** — no global
    /// unsafe mutable state. Awaited immediately before the admission check, so a
    /// test can supersede the intent during "preparation" deterministically.
    /// Tests must clear it in teardown.
    @MainActor static var unitTestHoldBeforeFirstPublishSend: (() async -> Void)?
    /// C-242. TEST-ONLY: stands in for the audio conversion, so a test can
    /// make a converted copy of any size without a real recording. Returns
    /// the converted copy's size in bytes. Tests must clear it in teardown.
    @MainActor static var unitTestConnectedAudioDerivativeBytes: ((URL) -> Int)?
    /// C-75. TEST-ONLY: stands in for making a video's Connected copy.
    /// Returns the copy's size in bytes, or the failure. Tests must clear it
    /// in teardown, with `videoCopyRefusals`.
    @MainActor static var unitTestConnectedVideoCopy: ((URL) -> Result<Int, VideoShareCopy.Failure>)?
    #endif

    /// C-75. Videos whose copy was refused for good since launch, by
    /// attachment and file. A clip that cannot be shared is then not
    /// converted again on every flush; the person has been told once
    /// (C-242). In memory only: the next launch tries once more.
    @MainActor static var videoCopyRefusals: [String: VideoShareCopy.Failure] = [:]

    // MARK: P6-I-02 Unit 2b — one seam for every publish/unshare request

    /// With no binding this is exactly the ambient `request(...)` every call site
    /// used before — same path, same headers, same token, same refresh. With one,
    /// it is the bound transport.
    @MainActor
    private func send(path: String, method: String, jsonBody: Data? = nil,
                      headers: [String: String], binding: OperationBinding?) async -> Result<Data, Error> {
        guard let binding else {
            return await NetworkManager.shared.request(path: path, method: method, query: nil,
                                                       jsonBody: jsonBody, headers: headers)
        }
        return await NetworkManager.shared.boundRequest(path: path, method: method,
                                                        jsonBody: jsonBody, headers: headers, binding: binding)
    }

    /// Bound requests on `posts` are ALSO filtered to the expected owner. It
    /// narrows what a request can touch; it changes how nothing is interpreted,
    /// and a zero-row result is not read as proof of absence. Empty when unbound.
    private func ownerFilter(_ binding: OperationBinding?) -> String {
        binding.map { "&owner_user_id=eq.\($0.expectedOwner)" } ?? ""
    }

    public func uploadPost(_ payload: SessionSyncQueue.PostPublishPayload, binding: OperationBinding,
                           admission: @MainActor @escaping () -> Bool) async -> Result<Void, Error> {
        await uploadPostImpl(payload, binding: binding, admission: admission)
    }

    public func unsharePost(_ postID: UUID, binding: OperationBinding) async -> Result<WithdrawalOutcome, Error> {
        await unsharePostImpl(postID, binding: binding).flatMap { outcome in
            outcome.map { .success($0) } ?? .failure(WithdrawalResultError.undetermined)
        }
    }

    /// S1. The bound journal delete. It reuses `deletePostImpl` unchanged — no
    /// demotion PATCH, unlike the withdrawal — so the only difference from the
    /// unbound path is that every request is owner-bound, owner-filtered and the
    /// row DELETE is validated.
    public func deletePost(_ postID: UUID, binding: OperationBinding) async -> Result<WithdrawalOutcome, Error> {
        await deletePostImpl(postID, binding: binding).flatMap { outcome in
            outcome.map { .success($0) } ?? .failure(WithdrawalResultError.undetermined)
        }
    }
    public init() {}


// MARK: - Storage upload preflight (Media Hygiene)
private static let maxUploadBytes: Int64 = ConnectedUploadLimit.bytes

/// C-65. Raised when an attachment the member explicitly selected cannot be
/// prepared for remote publication. Returned BEFORE the post row is created, so
/// a publish that cannot carry its media publishes nothing at all rather than
/// reporting success on a partial post.
///
/// **Every case is treated as RETRYABLE by the durable queue**, which is correct
/// for a file that is temporarily unresolvable after a container rotation and
/// wrong for a permanently unrenderable one. That gap has its own finding; it is
/// deliberately NOT papered over here by dequeuing a failure.
private enum AttachmentPreparationError: LocalizedError {
    case cannotPrepareAttachment(id: UUID, kind: String)
    /// The arithmetic preflight passed but the REAL derivative did not fit.
    /// Unexpected by construction; it must never publish a partial post.
    case derivativeExceedsLimit(id: UUID, bytes: Int, limitBytes: Int)

    var errorDescription: String? {
        switch self {
        case .cannotPrepareAttachment(let id, let kind):
            return "Could not prepare \(kind) attachment \(id.uuidString) for upload"
        case .derivativeExceedsLimit(let id, let bytes, let limit):
            return "Connected representation of attachment \(id.uuidString) is \(bytes) bytes, over the \(limit) byte limit"
        }
    }
}

private enum StorageUploadPreflightError: LocalizedError {
    case cannotDetermineFileSize
    case fileTooLarge(actualBytes: Int64, limitBytes: Int64)

    var errorDescription: String? {
        switch self {
        case .cannotDetermineFileSize:
            return "Cannot determine file size for upload."
        case .fileTooLarge(let actual, let limit):
            return "File too large to upload (\(actual) bytes; limit \(limit) bytes)."
        }
    }
}

private func localFileSizeBytes(_ url: URL) -> Int64? {
    // Prefer URL resource values first.
    if let values = try? url.resourceValues(forKeys: [.fileSizeKey]),
       let size = values.fileSize {
        return Int64(size)
    }

    // Fallback to FileManager attributes.
    if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
       let num = attrs[.size] as? NSNumber {
        return num.int64Value
    }

    return nil
}

    @MainActor
    public func uploadPost(_ payload: SessionSyncQueue.PostPublishPayload) async -> Result<Void, Error> {
        await uploadPostImpl(payload, binding: nil)
    }

    @MainActor
    private func uploadPostImpl(_ payload: SessionSyncQueue.PostPublishPayload, binding: OperationBinding?,
                                admission: (@MainActor () -> Bool)? = nil) async -> Result<Void, Error> {
        guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
        }

        // P6-I-02 Unit 2b. BOUND: the owner is the one the work belongs to, fixed
        // at binding creation and never re-read — it names the row's
        // `owner_user_id`, every storage path and the title namespace below.
        // UNBOUND: exactly as before.
        let owner = binding?.expectedOwner ?? (AuthManager.canonicalBackendUserID() ?? "")

        if owner.isEmpty {
            return .failure(NSError(domain: "Backend", code: 2, userInfo: [NSLocalizedDescriptionKey: "Missing owner user id"]))
        }

        // C-65 — PREPARATION HAPPENS BEFORE THE POST ROW IS CREATED.
        //
        // It used to run AFTER the INSERT, so an attachment that could not be
        // prepared was skipped and the publish still returned `.success`: the
        // post went live without the media the member had explicitly selected,
        // and nothing told them. Failing at that old site would not have helped
        // — the row already existed, so the member would have had a partial
        // public post AND an unbounded retry.
        //
        // Preparing first makes failure atomic with respect to publication:
        // no row, no object, and the queue keeps the item because `.failure`
        // already means "stays queued, retry on the next foreground".
        var preparedUploads: [(item: LocalAttachmentUpload, prepared: PreparedAttachmentUpload)] = []

        // C-76 — EVERY exit from here on discards this invocation's temporaries.
        //
        // This used to be declared inside the `if let sessionID` block and called
        // only from the two PREPARATION failures, so preparation could succeed and
        // the attempt then fail at the JSON encode, at the `posts` INSERT (the
        // retry loop's own failure), at the metadata PATCH, or partway through the
        // uploads — and every one of those returned with prepared temporaries
        // still on disk. Each attempt writes a FRESH name
        // (`EtudesConnectedAudio-<id>-<uuid>`, `EtudesPDFRemoteThumbnail-<id>-<uuid>`),
        // so repeated failures ACCUMULATED rather than overwrote.
        //
        // `temporaryFileURL` is non-nil only where THIS call created the file in
        // `temporaryDirectory` — the audio derivative and the PDF thumbnail. Every
        // other attachment carries `nil` and its `fileURL` is the member's ORIGINAL,
        // which is why this can never reach user media. Nothing sweeps `tmp` and no
        // pre-existing residue is touched: only what this invocation made.
        //
        // The upload loop still deletes each temporary as soon as it has been sent;
        // this is the backstop, and is a no-op when that already happened.
        func discardTemporaries() {
            for done in preparedUploads {
                if let tmp = done.prepared.temporaryFileURL {
                    try? FileManager.default.removeItem(at: tmp)
                }
            }
        }
        defer { discardTemporaries() }

        if let sessionID = payload.sessionID {
            for item in loadIncludedAttachments(for: sessionID) {
                // UNIT 1 — durable consent. The member was told before this was
                // queued and chose "Share Without It", so omitting it here is
                // AUTHORISED rather than silent. The exclusion travels in the
                // payload, so a retry omits exactly this and nothing else.
                if payload.authorisedOmissions?.contains(item.id) == true {
                    BackendLogger.notice("Consent omission skipped at upload • postID=\(payload.id.uuidString) • attachment=\(item.id.uuidString)")
                    continue
                }

                // UNIT 1 / Policy A — Connected carries a DERIVED audio
                // representation. The local original is never touched.
                if let format = MediaFormat.from(fileExtension: item.ext), format.needsConnectedAudioDerivative {
                    do {
                        let derived = try await makeConnectedAudioDerivative(for: item)
                        preparedUploads.append((item, derived))
                    } catch AttachmentPreparationError.derivativeExceedsLimit(let id, let bytes, _) {
                        // C-242. Still nothing published and nothing left out;
                        // the queue is told WHICH recording, so the person can be.
                        return .failure(PublishStuckRecordingError(
                            attachmentID: id,
                            name: persistedDisplayNameForAttachment(
                                kind: item.kind, attachmentID: item.id,
                                namespaceUserID: AttachmentTitlePersistenceKeys.normalize(owner)) ?? "",
                            bytes: bytes))
                    } catch {
                        return .failure(error)
                    }
                    continue
                }

                // C-75 — Connected carries a prepared COPY of a video: 1080p,
                // about 5 Mbps, no location or device details, nothing from
                // outside what the file plays. The original is never sent, not
                // even when the copy cannot be made.
                if item.kind.lowercased() == "video" {
                    do {
                        preparedUploads.append((item, try await makeConnectedVideoCopy(for: item)))
                    } catch let failure as VideoShareCopy.Failure where !VideoShareCopy.isTemporary(failure) {
                        // Nothing published and nothing left out; the queue is
                        // told which video and why, so the person can be.
                        return .failure(Self.stuckVideo(failure, id: item.id, name: persistedDisplayNameForAttachment(
                            kind: item.kind, attachmentID: item.id,
                            namespaceUserID: AttachmentTitlePersistenceKeys.normalize(owner)) ?? ""))
                    } catch {
                        // Interrupted or cancelled: stays queued, tried again.
                        return .failure(error)
                    }
                    continue
                }

                // C-75 step 5 — a photo goes as its copy, or the entry stops
                // here, before the post exists, and says which photo.
                if item.kind.lowercased() == "image" || PhotoShareCopy.isPhoto(item.fileURL) {
                    switch makeConnectedPhotoCopy(for: item, name: item.displayName ?? "") {
                    case .success(let copy): preparedUploads.append((item, copy))
                    case .failure(let stuck): return .failure(stuck)
                    }
                    continue
                }

                guard let prepared = prepareAttachmentForRemoteUpload(item) else {
                    return .failure(AttachmentPreparationError.cannotPrepareAttachment(id: item.id, kind: item.kind))
                }
                preparedUploads.append((item, prepared))
            }
        }

        let createdAt = ISO8601DateFormatter().string(from: Date())
        var body: [String: Any] = [
            "id": payload.id.uuidString,
            "created_at": createdAt,
            "owner_user_id": owner,
            "is_public": payload.isPublic
        ]

        if let sid = payload.sessionID {
            body["session_id"] = sid.uuidString
        }
        if let ts = payload.sessionTimestamp {
            body["session_timestamp"] = ISO8601DateFormatter().string(from: ts)
        }
        if let title = payload.title {
            body["title"] = title
        }
        if let dur = payload.durationSeconds {
            body["duration_seconds"] = dur
        }
        if let at = payload.activityType {
            body["activity_type"] = at
        }
        if let ad = payload.activityDetail {
            body["activity_detail"] = ad
        }
        if let instr = payload.instrumentLabel {
            body["instrument_label"] = instr
        }
        if let mood = payload.mood {
            body["mood"] = mood
        }
        if let effort = payload.effort {
            body["effort"] = effort
        }

        // Step 12 parity: only publish notes when they are not marked private.
        // If notes are private (or empty), omit the key so the backend column remains NULL.
        if !payload.areNotesPrivate, let notes = payload.notes {
            let trimmed = notes.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            if !trimmed.isEmpty {
                body["notes"] = trimmed
            }
        }

        let jsonData: Data
        do {
            jsonData = try JSONSerialization.data(withJSONObject: body, options: [])
        } catch {
            return .failure(error)
        }

        let headers: [String: String] = [
            "apikey": apiKey,
            "Prefer": "return=minimal"
        ]

        // S2b. THE ADMISSION CHECK, asked ONCE, here: after attachment preparation
        // (which awaits, and can take seconds for an audio derivative) and after the
        // body is encoded, immediately before the FIRST transport call below.
        //
        // It is NOT atomic with bytes leaving the device: `send` may itself await
        // auth or a preflight, and a newer intent can land inside that. What it
        // guarantees is narrower and is the whole point: a publish superseded during
        // PREPARATION creates nothing — no row, no object, no refs — so it cannot
        // orphan anything. Once admitted, every later phase runs to completion
        // exactly as before, and the binding's identity gate still applies to every
        // request, refresh and retry.
        #if DEBUG
        await Self.unitTestHoldBeforeFirstPublishSend?()
        #endif
        if let admission, admission() == false {
            BackendLogger.notice("Publish not admitted • superseded during preparation • postID=\(payload.id.uuidString)")
            return .failure(PublishAdmissionError.supersededBeforeFirstSend)
        }

        let result = await send(path: "rest/v1/posts", method: "POST", jsonBody: jsonData,
                                headers: headers, binding: binding)

        switch result {
        case .success:
            break

        case .failure(let e):
            // Idempotence: if the post already exists (e.g. retry after attachment upload failure),
            // treat 409 as "created" and continue into attachment upload + PATCH.
            if let ne = e as? NetworkManager.NetworkError {
                if case .httpError(let status, _) = ne, status == 409 {
                    break
                }
            }
            return .failure(e)
        }

        
        // Keep metadata in sync on every publish attempt (including the idempotent 409 path).
        let metaPatch = await patchPostMetadata(postID: payload.id, payload: payload, binding: binding)
        switch metaPatch {
        case .success:
            break
        case .failure(let e):
            return .failure(e)
        }

// Step 8G Phase 3: upload included attachments (owner-only by default) and PATCH posts.attachments.
        // The BINDING is unused since C-65 moved loading and preparation above the
        // insert, but the GUARD still carries behaviour and must not be dropped
        // with it: a payload with no session reference returns here WITHOUT
        // patching, whereas a session with no included attachments falls through
        // and explicitly PATCHes `refs: []`. Those are different outcomes.
        guard payload.sessionID != nil else {
            // No local session reference → nothing to upload.
            return .success(())
        }

        let included = preparedUploads
        if included.isEmpty {
            // Keep backend row consistent: explicitly clear attachments.
            let patch = await patchPostAttachments(postID: payload.id, refs: [], binding: binding)
            switch patch {
            case .success:
                return .success(())
            case .failure(let e):
                return .failure(e)
            }
        }

        var refs: [[String: String]] = []
        refs.reserveCapacity(included.count)

        var skippedOversizedCount = 0
        // C-241: which ones, so the notice can name them.
        var skippedOversizedNames: [String] = []
        var skippedOversizedKinds: [String] = []

        // C-65: preparation already succeeded for EVERY item here, above, before
        // the post row existed. The old post-insert `guard let prepared … else
        // { continue }` is gone rather than left as dead code — its non-PDF arm
        // was already unreachable, since `prepareAttachmentForRemoteUpload`
        // returns nil only on the PDF branch.
        uploadLoop: for (item, prepared) in included {
            let objectPath = storageObjectPath(owner: owner, postID: payload.id, attachmentID: item.id, ext: prepared.ext)
            let upload = await uploadStorageObject(from: prepared.fileURL, bucket: "attachments", objectPath: objectPath, contentType: prepared.contentType, binding: binding)

            if let temporaryFileURL = prepared.temporaryFileURL {
                try? FileManager.default.removeItem(at: temporaryFileURL)
            }

            switch upload {
            case .success:
                var ref: [String: String] = [
                    "kind": prepared.remoteKind,
                    "bucket": "attachments",
                    "path": objectPath
                ]

                let titleNamespaceUserID = AttachmentTitlePersistenceKeys.normalize(owner)
                if let displayName = item.displayName ?? persistedDisplayNameForAttachment(kind: item.kind, attachmentID: item.id, namespaceUserID: titleNamespaceUserID) {
                    // C-326: a recording's automatic date title is not sent.
                    ref["display_name"] = RecordingAutoTitles.nameForOthers(displayName, kind: item.kind)
                }
                // C-270: the starred attachment is marked so a follower's Feed
                // shows it. Only an attachment that was uploaded gets here, so
                // a private or oversized star is never marked. A string, as
                // every value in this list is decoded as one.
                if item.isThumbnail, !refs.contains(where: { $0[BackendSessionViewModel.thumbnailKey] != nil }) {
                    ref[BackendSessionViewModel.thumbnailKey] = "true"
                }

                // Same inclusion and successful-upload gate as the file itself.
                if prepared.remoteKind == "audio", let waveform = prepared.waveform {
                    ref[RecordingWaveform.feedKey] = waveform
                }
                refs.append(ref)

            case .failure(let e):
                // Option B: skip oversized attachments, but keep the publish alive for valid ones.
                if let preflight = e as? StorageUploadPreflightError {
                    switch preflight {
                    case .fileTooLarge(let actualBytes, let limitBytes):
                        skippedOversizedCount += 1
                        skippedOversizedNames.append(item.displayName ?? persistedDisplayNameForAttachment(
                            kind: item.kind, attachmentID: item.id,
                            namespaceUserID: AttachmentTitlePersistenceKeys.normalize(owner)) ?? "")
                        skippedOversizedKinds.append(item.kind)
                        print("[BackendShim] Skipping attachment \(item.id.uuidString) — too large (\(actualBytes) > \(limitBytes) bytes)")
                        continue uploadLoop
                    case .cannotDetermineFileSize:
                        return .failure(e)
                    }
                }

                // Other errors remain fatal.
                return .failure(e)
            }
        }

        if skippedOversizedCount > 0 {
            print("[BackendShim] Publish completed with \(skippedOversizedCount) oversized attachment(s) skipped (kept local-only).")
        }

        let patch = await patchPostAttachments(postID: payload.id, refs: refs, binding: binding)
        switch patch {
        case .success:
            if skippedOversizedCount > 0 {
                NotificationCenter.default.post(
                    name: .backendPublishSkippedOversizedAttachments,
                    object: nil,
                    userInfo: ["count": skippedOversizedCount,
                               "names": skippedOversizedNames,
                               "kinds": skippedOversizedKinds]
                )
            }
            return .success(())
        case .failure(let e):
            return .failure(e)
        }
    }

    // MARK: - Step 8G Phase 3 helpers (p
    // MARK: - Display-name parity (remote attachments)

    /// Returns a user-facing display name for an attachment (audio/video only), or nil.
    /// Hard rule: never return file paths, sandbox URLs, or storage object keys as names.
    private func persistedDisplayNameForAttachment(kind: String, attachmentID: UUID, namespaceUserID: String?) -> String? {
        let k = kind.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).lowercased()
        let titleKind: AttachmentTitlePersistenceKeys.Kind

        switch k {
        case "audio":
            titleKind = .audio
        case "video":
            titleKind = .video
        default:
            return nil
        }

        let defaults = UserDefaults.standard
        let legacyKey = AttachmentTitlePersistenceKeys.legacyKey(for: titleKind)
        let legacy = (defaults.dictionary(forKey: legacyKey) as? [String: String]) ?? [:]

        let dict: [String: String]

        if let userID = namespaceUserID {
            let namespacedKey = AttachmentTitlePersistenceKeys.namespacedKey(for: titleKind, userID: userID)
            let namespaced = (defaults.dictionary(forKey: namespacedKey) as? [String: String]) ?? [:]

            // Merge for backwards compatibility.
            // Namespaced values take precedence where present.
            dict = legacy.merging(namespaced) { _, namespacedValue in
                namespacedValue
            }
        } else {
            dict = legacy
        }

        let raw = dict[attachmentID.uuidString]
        let trimmed = (raw ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    // MARK: - Publish-time Storage upload
    private struct LocalAttachmentUpload {
        let id: UUID
        let kind: String
        let fileURL: URL
        let ext: String
        let contentType: String
        let createdAt: Date?
        let displayName: String?
        /// The attachment starred as the entry's thumbnail (C-270).
        var isThumbnail: Bool = false
    }

    private struct PreparedAttachmentUpload {
        let fileURL: URL
        let ext: String
        let contentType: String
        let remoteKind: String
        let temporaryFileURL: URL?
        var waveform: String? = nil
    }


    /// Resolves a persisted `Attachment.fileURL` for the publish pipeline.
    ///
    /// **Phase 2 (C-4): this had no filename fallback, and it is the highest-impact of the
    /// stale-path consumers — not a deletion path at all.** Any stored value containing a
    /// slash was returned verbatim, so after a restore the caller's `fileExists` check
    /// fails and `loadIncludedAttachments` *silently skips the attachment rather than
    /// blocking publish*. The user shares a session and the post arrives with its media
    /// quietly missing, with no error anywhere.
    private func resolveLocalFileURL(from stored: String) -> URL? {
        AttachmentPathResolver.resolve(stored)
    }

    @MainActor
    private func loadIncludedAttachments(for sessionID: UUID) -> [LocalAttachmentUpload] {
        let context = PersistenceController.shared.container.viewContext

        let request = NSFetchRequest<NSManagedObject>(entityName: "Session")
        request.predicate = NSPredicate(format: "id == %@", sessionID as CVarArg)
        request.fetchLimit = 1

        guard let session = (try? context.fetch(request))?.first else { return [] }
        let attachments = session.value(forKey: "attachments") as? Set<NSManagedObject> ?? []

        var items: [LocalAttachmentUpload] = []
        items.reserveCapacity(attachments.count)

        for a in attachments {
            guard let id = a.value(forKey: "id") as? UUID else { continue }
            let kind = ((a.value(forKey: "kind") as? String) ?? "").trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            guard let filePath = a.value(forKey: "fileURL") as? String, !filePath.isEmpty else { continue }

            guard let url = resolveLocalFileURL(from: filePath) else { continue }

            // If the file no longer exists locally (e.g. user deleted storage), skip it rather than blocking publish.
            if !FileManager.default.fileExists(atPath: url.path) { continue }

            if AttachmentPrivacy.isPrivate(id: id, url: url) { continue }

            let ext = url.pathExtension.isEmpty ? defaultExtension(for: kind) : url.pathExtension.lowercased()
            let contentType = contentType(for: kind, ext: ext)
            let createdAt = a.value(forKey: "createdAt") as? Date
            let displayName: String?
            if isPDFAttachmentKind(kind) {
                displayName = localAttachmentDisplayName(from: a)
            } else {
                displayName = nil
            }

            items.append(LocalAttachmentUpload(id: id, kind: kind, fileURL: url, ext: ext, contentType: contentType, createdAt: createdAt, displayName: displayName,
                                               isThumbnail: (a.value(forKey: "isThumbnail") as? Bool) == true))
        }

        items.sort {
            let a = $0.createdAt ?? .distantPast
            let b = $1.createdAt ?? .distantPast
            if a != b { return a < b }
            return $0.id.uuidString < $1.id.uuidString
        }

        return items
    }

    private func storageObjectPath(owner: String, postID: UUID, attachmentID: UUID, ext: String) -> String {
        let safeOwner = owner.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        let safeExt = ext.isEmpty ? "" : ".\(ext)"
        return "users/\(safeOwner)/\(postID.uuidString)/\(attachmentID.uuidString)\(safeExt)"
    }

    /// UNIT 1 — builds the Connected M4A/AAC representation of a deliberate
    /// audio attachment, and VALIDATES ITS ACTUAL SIZE.
    ///
    /// **The arithmetic preflight is an optimisation, never permission to skip
    /// this.** The pre-queue estimate exists so the member does not wait at
    /// Save; if the real derivative nevertheless exceeds the ceiling it must not
    /// upload and must not silently disappear, so this throws and the queue
    /// keeps the item.
    private func makeConnectedAudioDerivative(for item: LocalAttachmentUpload) async throws -> PreparedAttachmentUpload {
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("EtudesConnectedAudio-\(item.id.uuidString)-\(UUID().uuidString)")
            .appendingPathExtension(MediaFormat.m4a.fileExtension)

        let result: ConnectedAudioDerivative.Output
        do {
            #if DEBUG
            if let fake = await Self.unitTestConnectedAudioDerivativeBytes {
                try Data().write(to: destination)
                result = (bytes: await MainActor.run { fake(item.fileURL) }, seconds: 0, elapsedMs: 0, waveform: nil)
            } else {
                result = try await ConnectedAudioDerivative.make(from: item.fileURL, to: destination)
            }
            #else
            result = try await ConnectedAudioDerivative.make(from: item.fileURL, to: destination)
            #endif
        } catch {
            // Operational reporting on a failure path, in the same family as the
            // C-28/C-48 outcome lines. Numbers and identifiers only — the
            // extension is a FORMAT, not a filename.
            BackendLogger.notice("Connected audio derivative FAILED • ext=\(item.ext) • \(error.localizedDescription)")
            try? FileManager.default.removeItem(at: destination)
            throw error
        }

        // Operational measurement only: duration, bytes, elapsed. No filename,
        // no title, no attachment name, no identity. Permanent by design, in the
        // family of the C-28/C-48 outcome lines rather than temporary
        // instrumentation.
        BackendLogger.notice("Connected audio derivative • \(Int(result.seconds))s • \(result.bytes)B • \(result.elapsedMs)ms")

        guard result.bytes <= Self.maxUploadBytes else {
            try? FileManager.default.removeItem(at: destination)
            throw AttachmentPreparationError.derivativeExceedsLimit(
                id: item.id, bytes: result.bytes, limitBytes: Int(Self.maxUploadBytes))
        }

        return PreparedAttachmentUpload(
            fileURL: destination,
            ext: MediaFormat.m4a.fileExtension,
            contentType: MediaFormat.m4a.mimeType,
            remoteKind: "audio",
            temporaryFileURL: destination,
            waveform: result.waveform
        )
    }

    /// C-75. What the queue is told when a video's copy is refused for good.
    static func stuckVideo(_ failure: VideoShareCopy.Failure, id: UUID, name: String) -> PublishStuckRecordingError {
        var bytes = 0
        let reason: PublishStuckRecordingError.Reason
        switch failure {
        case .tooLong: reason = .tooLong
        case .tooLarge(let size): reason = .tooLarge; bytes = size
        case .storageFull: reason = .storageFull
        case .interrupted, .noPicture, .soundUnusable, .failedChecks, .couldNotPrepare: reason = .cannotPrepare
        }
        return PublishStuckRecordingError(attachmentID: id, name: name, bytes: bytes, reason: reason, isVideo: true)
    }

    /// C-75. Makes the Connected copy of a video in the temporary folder.
    /// The caller's `discardTemporaries` removes it on every exit.
    private func makeConnectedVideoCopy(for item: LocalAttachmentUpload) async throws -> PreparedAttachmentUpload {
        let attributes = try? FileManager.default.attributesOfItem(atPath: item.fileURL.path)
        let stamp = (attributes?[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
        let size = (attributes?[.size] as? NSNumber)?.int64Value ?? 0
        let key = "\(item.id.uuidString)|\(item.fileURL.lastPathComponent)|\(size)|\(stamp)"
        if let refused = await Self.videoCopyRefusals[key] { throw refused }

        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("EtudesConnectedVideo-\(item.id.uuidString)-\(UUID().uuidString)")
            .appendingPathExtension(MediaFormat.mp4.fileExtension)
        let started = Date()
        do {
            let bytes: Int, seconds: Double
            #if DEBUG
            if let fake = await Self.unitTestConnectedVideoCopy {
                bytes = try await MainActor.run { fake(item.fileURL) }.get()
                seconds = 0
                try Data("test copy".utf8).write(to: destination)
            } else {
                let copy = try await VideoShareCopy.makeConnectedCopy(of: item.fileURL, to: destination)
                (bytes, seconds) = (copy.bytes, copy.seconds)
            }
            #else
            let copy = try await VideoShareCopy.makeConnectedCopy(of: item.fileURL, to: destination)
            (bytes, seconds) = (copy.bytes, copy.seconds)
            #endif
            // Numbers only, as for audio: no file name, title or identity.
            BackendLogger.notice("Connected video copy • \(Int(seconds))s • \(bytes)B • \(Int(Date().timeIntervalSince(started) * 1000))ms")
            return PreparedAttachmentUpload(
                fileURL: destination,
                ext: MediaFormat.mp4.fileExtension,
                contentType: MediaFormat.mp4.mimeType,
                remoteKind: "video",
                temporaryFileURL: destination)
        } catch {
            try? FileManager.default.removeItem(at: destination)
            BackendLogger.notice("Connected video copy FAILED • \(String(describing: error))")
            // Free space can change while the app is open, so that one is
            // tried again; every other refusal is the file's own.
            if let failure = error as? VideoShareCopy.Failure, !VideoShareCopy.isTemporary(failure), failure != .storageFull {
                await MainActor.run { Self.videoCopyRefusals[key] = failure }
            }
            throw error
        }
    }

    /// C-75 step 5 — the copy of a photo that Connected carries: the picture
    /// and nothing else, with no location, device, date or camera details.
    /// One that cannot be copied, or whose copy is over the limit (writing
    /// a picture again can make it larger), stops the entry before anything
    /// is sent, and the person is told which photo (C-242). The original is
    /// never what is sent. The caller's `discardTemporaries` removes the
    /// copy on every exit.
    private func makeConnectedPhotoCopy(for item: LocalAttachmentUpload, name: String) -> Result<PreparedAttachmentUpload, PublishStuckRecordingError> {
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("EtudesConnectedPhoto-\(item.id.uuidString)-\(UUID().uuidString)")
            .appendingPathExtension(item.ext)
        do {
            try PhotoShareCopy.makeCopy(of: item.fileURL, to: destination)
        } catch {
            BackendLogger.notice("Connected photo copy FAILED • \(String(describing: error))")
            return .failure(PublishStuckRecordingError(attachmentID: item.id, name: name, bytes: 0,
                                                       reason: .cannotPrepare, isPhoto: true))
        }
        let bytes = (try? destination.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        guard bytes > 0, Int64(bytes) <= ConnectedUploadLimit.bytes else {
            try? FileManager.default.removeItem(at: destination)
            BackendLogger.notice("Connected photo copy over the limit • \(bytes) bytes")
            return .failure(PublishStuckRecordingError(attachmentID: item.id, name: name, bytes: bytes,
                                                       reason: bytes > 0 ? .tooLarge : .cannotPrepare, isPhoto: true))
        }
        return .success(PreparedAttachmentUpload(
            fileURL: destination,
            ext: item.ext,
            contentType: item.contentType,
            remoteKind: item.kind,
            temporaryFileURL: destination))
    }

    private func prepareAttachmentForRemoteUpload(_ item: LocalAttachmentUpload) -> PreparedAttachmentUpload? {
        if isPDFAttachmentKind(item.kind) {
            return preparePDFThumbnailForRemoteUpload(item)
        }

        return PreparedAttachmentUpload(
            fileURL: item.fileURL,
            ext: item.ext,
            contentType: item.contentType,
            remoteKind: item.kind,
            temporaryFileURL: nil
        )
    }

    private func isPDFAttachmentKind(_ kind: String) -> Bool {
        kind.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).lowercased() == "pdf"
    }

    private func localAttachmentDisplayName(from attachment: NSManagedObject) -> String? {
        guard let raw = attachment.value(forKey: "displayName") as? String else { return nil }
        let trimmed = raw.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func preparePDFThumbnailForRemoteUpload(_ item: LocalAttachmentUpload) -> PreparedAttachmentUpload? {
        #if canImport(UIKit)
        let selectedPage = PDFSelectedPagesStore.pages(for: item.id)?.first
        let renderSize = CGSize(width: 1400, height: 1400)
        guard let image = AttachmentStore.generatePDFThumbnail(url: item.fileURL, size: renderSize, page: selectedPage),
              let data = image.jpegData(compressionQuality: 0.88) else {
            return nil
        }

        let temporaryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("EtudesPDFRemoteThumbnail-\(item.id.uuidString)-\(UUID().uuidString)")
            .appendingPathExtension("jpg")

        do {
            try data.write(to: temporaryURL, options: [.atomic])
            return PreparedAttachmentUpload(
                fileURL: temporaryURL,
                ext: "jpg",
                contentType: "image/jpeg",
                remoteKind: "image",
                temporaryFileURL: temporaryURL
            )
        } catch {
            return nil
        }
        #else
        return nil
        #endif
    }

    private func uploadStorageObject(from localURL: URL, bucket: String, objectPath: String, contentType: String,
                                     binding: OperationBinding? = nil) async -> Result<Void, Error> {
        let limit = Self.maxUploadBytes
        guard let size = localFileSizeBytes(localURL) else {
            return .failure(StorageUploadPreflightError.cannotDetermineFileSize)
        }

        if size > limit {
            return .failure(StorageUploadPreflightError.fileTooLarge(actualBytes: size, limitBytes: limit))
        }

        let data: Data
        do {
            data = try await Task.detached(priority: .userInitiated) {
                try Data(contentsOf: localURL)
            }.value
        } catch {
            return .failure(error)
        }

        let uploadPath = "storage/v1/object/\(bucket)/\(objectPath)"
        let result = await send(
            path: uploadPath,
            method: "POST",
            jsonBody: data,
            headers: [
                "Content-Type": contentType,
                // Allow safe retries (idempotent paths). If object already exists, overwrite.
                "x-upsert": "true"
            ],
            binding: binding
        )

        switch result {
        case .success:
            return .success(())
        case .failure(let e):
            return .failure(e)
        }
    }

    private
    /// PATCH post metadata that may change across re-publishes (e.g., visibility).
    /// This is required because uploadPost uses idempotent POST (409 on existing),
    /// and without a PATCH the existing row would keep stale values (notably is_public).
    func patchPostMetadata(postID: UUID, payload: SessionSyncQueue.PostPublishPayload,
                           binding: OperationBinding? = nil) async -> Result<Void, Error> {
        guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
        }

        var meta: [String: Any] = [
            "is_public": payload.isPublic
        ]

        // Keep these fields in sync when they are present.
        if let sid = payload.sessionID {
            meta["session_id"] = sid.uuidString
        }
        if let ts = payload.sessionTimestamp {
            meta["session_timestamp"] = ISO8601DateFormatter().string(from: ts)
        }
        if let title = payload.title {
            meta["title"] = title
        }
        if let dur = payload.durationSeconds {
            meta["duration_seconds"] = dur
        }
        if let at = payload.activityType {
            meta["activity_type"] = at
        }
        if let ad = payload.activityDetail {
            meta["activity_detail"] = ad
        }
        if let instr = payload.instrumentLabel {
            meta["instrument_label"] = instr
        }

        // Notes (connected mode):
        // - If notes are marked private → force-clear server notes (NULL) so followers cannot see stale notes.
        // - If notes are not private → publish trimmed notes, or clear (NULL) when empty.
        if payload.areNotesPrivate {
            meta["notes"] = NSNull()
        } else {
            let trimmed = (payload.notes ?? "").trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            if trimmed.isEmpty {
                meta["notes"] = NSNull()
            } else {
                meta["notes"] = trimmed
            }
        }

        let body: Data
        do {
            body = try JSONSerialization.data(withJSONObject: meta, options: [])
        } catch {
            return .failure(error)
        }

        let patchPath = "rest/v1/posts?id=eq.\(postID.uuidString)" + ownerFilter(binding)
        let result = await send(
            path: patchPath,
            method: "PATCH",
            jsonBody: body,
            headers: [
                "apikey": apiKey,
                "Prefer": "return=minimal"
            ],
            binding: binding
        )

        switch result {
        case .success:
            return .success(())
        case .failure(let e):
            return .failure(e)
        }
    }

    /// PURE. What a publish writes to the post once its attachments are
    /// uploaded: their references, and `updated_at`.
    ///
    /// Nothing else ever moves `updated_at` (the column only defaults at
    /// insert, and there is no trigger), and followers go by it to know a
    /// post's pictures have changed (C-204): an edited attachment is
    /// uploaded again under the same path, so the references alone are the
    /// same as before. Every publish of a post with a session ends here,
    /// with its references or with none.
    ///
    /// The time is written to the millisecond. Followers compare the string
    /// the server returns, so to the whole second two publishes in the same
    /// second were one edit time and the second picture was never fetched.
    static func attachmentsPatchPayload(refs: [[String: String]], now: Date = Date()) -> [String: Any] {
        let stamp = ISO8601DateFormatter()
        stamp.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return [
            "attachments": refs,
            "updated_at": stamp.string(from: now)
        ]
    }

func patchPostAttachments(postID: UUID, refs: [[String: String]],
                          binding: OperationBinding? = nil) async -> Result<Void, Error> {
        let payload = Self.attachmentsPatchPayload(refs: refs)

        let body: Data
        do {
            body = try JSONSerialization.data(withJSONObject: payload, options: [])
        } catch {
            return .failure(error)
        }

        let patchPath = "rest/v1/posts?id=eq.\(postID.uuidString)" + ownerFilter(binding)
        let result = await send(
            path: patchPath,
            method: "PATCH",
            jsonBody: body,
            headers: [
                    "Prefer": "return=minimal"
            ],
            binding: binding
        )

        switch result {
        case .success:
            return .success(())
        case .failure(let e):
            return .failure(e)
        }
    }

    private func defaultExtension(for kind: String) -> String {
        switch kind.lowercased() {
        case "image": return "jpg"
        case "video": return "mp4"
        case "audio": return "m4a"
        default: return ""
        }
    }

    /// UNIT 1 / C-74 — the MIME now describes the BYTES.
    ///
    /// It used to fall back WITHIN each kind, so `heif` (which had no branch at
    /// all), `gif`, `bmp` and `tiff` all declared `image/jpeg`, and every
    /// non-`m4a` audio declared `audio/m4a`. Those uploads SUCCEEDED while
    /// lying, because the declared types are bucket-allowed. The extension
    /// reaching this function is now the validated source format, so the answer
    /// comes from `MediaFormat` rather than from a per-kind default.
    private func contentType(for kind: String, ext: String) -> String {
        if let format = MediaFormat.from(fileExtension: ext) { return format.mimeType }
        // Unknown extension: fall back to the kind's conventional type rather
        // than octet-stream, which the bucket refuses outright.
        switch kind.lowercased() {
        case "image": return MediaFormat.jpeg.mimeType
        case "video": return MediaFormat.mov.mimeType
        case "audio": return MediaFormat.m4a.mimeType
        default: return "application/octet-stream"
        }
    }

    /// THE UNBOUND DIRECT-DELETE PATH. Unchanged since P6-I-02 Unit 2b: ambient
    /// token, ambient refresh, no owner filter, same requests in the same order.
    ///
    /// S1: its only remaining caller is `DebugViewerView`. `ContentView`'s journal
    /// delete now goes through `deletePost(_:binding:)`, which is owner-bound and
    /// owner-filtered.
    @MainActor
    public func deletePost(_ postID: UUID) async -> Result<Void, Error> {
        await deletePostImpl(postID, binding: nil).map { _ in () }
    }

    /// Unbound: `.success(nil)` on any 2xx, exactly as before. Bound: the
    /// validated outcome of the owner-scoped row DELETE (P6-I-02 Unit 2c).
    @MainActor
    private func deletePostImpl(_ postID: UUID, binding: OperationBinding?) async -> Result<WithdrawalOutcome?, Error> {
        guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
        }

        // 1) Fetch attachments refs first so we can delete storage objects (prevents orphans).
        let fetchPath = "rest/v1/posts?id=eq.\(postID.uuidString)&select=attachments" + ownerFilter(binding)
        let fetchHeaders: [String: String] = [
            "apikey": apiKey
        ]

        let fetchResult = await send(path: fetchPath, method: "GET", headers: fetchHeaders, binding: binding)

        switch fetchResult {
        case .success(let data):
            do {
                let decoder = JSONDecoder()
                let rows = try decoder.decode([PostAttachmentsRow].self, from: data)
                let refs: [AttachmentRef] = rows.first?.attachments.refs ?? []

                // 2) Delete storage objects (fail-closed). If any delete fails, do not delete the post row.
                for ref in refs {
                    guard !ref.bucket.isEmpty, !ref.path.isEmpty else { continue }
                    let delResult = await deleteStorageObject(apiKey: apiKey, bucket: ref.bucket, objectPath: ref.path, binding: binding)
                    if case .failure(let e) = delResult {
                        return .failure(e)
                    }
                }
            } catch {
                // Fail-closed: if we cannot decode attachment refs, do not proceed to delete the post row.
                return .failure(error)
            }

        case .failure(let e):
            // Fail-closed: if we cannot fetch refs, do not proceed to delete the post row.
            return .failure(e)
        }

        // 3) Delete the post row.
        // P6-I-02 Unit 2c, amended by S1. UNBOUND: `return=minimal`, any 2xx is
        // success. Its remaining caller is the DEBUG viewer; ContentView's journal
        // delete now uses the BOUND entry point. BOUND: ask for the removed rows
        // and VALIDATE them, so the caller is told what actually happened — and a
        // validated `[]` is `noRowMatched`, which the journal delete treats as
        // success, because a session that was never published produces exactly
        // that.
        let deletePath = "rest/v1/posts?id=eq.\(postID.uuidString)" + ownerFilter(binding)
            + (binding == nil ? "" : "&select=id")
        let deleteHeaders: [String: String] = [
            "apikey": apiKey,
            "Prefer": binding == nil ? "return=minimal" : "return=representation"
        ]

        let deleteResult = await send(path: deletePath, method: "DELETE", headers: deleteHeaders, binding: binding)

        switch deleteResult {
        case .success(let data):
            guard binding != nil else { return .success(nil) }
            switch SingleRowRepresentation.classify(data, requestedID: postID) {
            case .theRequestedRow: return .success(.rowDeleted)
            case .zeroRows: return .success(.noRowMatched)
            case .undetermined: return .failure(WithdrawalResultError.undetermined)
            }
        case .failure(let e):
            return .failure(e)
        }
    }

    private struct PostAttachmentsRow: Decodable {
        let attachments: AttachmentsField
    }

    private struct AttachmentsField: Decodable {
        let refs: [AttachmentRef]

        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()

            // Common case: attachments is a JSON array (jsonb column).
            if let direct = try? container.decode([AttachmentRef].self) {
                self.refs = direct
                return
            }

            // Fallback: attachments may arrive as an escaped JSON string.
            if let str = try? container.decode(String.self) {
                let data = Data(str.utf8)
                self.refs = (try? JSONDecoder().decode([AttachmentRef].self, from: data)) ?? []
                return
            }

            self.refs = []
        }
    }

    private struct AttachmentRef: Decodable {
        let kind: String?
        let bucket: String
        let path: String
        let display_name: String?

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            self.kind = try? c.decode(String.self, forKey: .kind)
            self.bucket = (try? c.decode(String.self, forKey: .bucket)) ?? ""
            self.path = (try? c.decode(String.self, forKey: .path)) ?? ""
            self.display_name = try? c.decode(String.self, forKey: .display_name)
        }

        private enum CodingKeys: String, CodingKey {
            case kind, bucket, path, display_name
        }
    }

    @MainActor
    private func deleteStorageObject(apiKey: String, bucket: String, objectPath: String,
                                     binding: OperationBinding? = nil) async -> Result<Void, Error> {
        let path = "storage/v1/object/\(bucket)/\(objectPath)"
        let headers: [String: String] = [
            "apikey": apiKey,
            "Prefer": "return=minimal"
        ]

        let result = await send(path: path, method: "DELETE", headers: headers, binding: binding)

        switch result {
        case .success:
            return .success(())
        case .failure(let e):
            // P6-I-02 Unit 2b. AN IDENTITY REFUSAL, OR A CANCELLATION, IS NEVER
            // "ALREADY GONE". It is
            // returned before the absence rule is consulted, so a request that was
            // never sent can never be counted as a successful deletion.
            if e is TransportIdentityError || e is CancellationError {
                return .failure(e)
            }
            // C-61 / P4-U2a-2. ALREADY GONE IS SUCCESS -- see
            // SimulatedPublishService.isAlreadyAbsent for the measurement. The
            // status is 400 with the 404 in the BODY, so a rule written against
            // the HTTP status would never fire, and a retry after a PARTIAL
            // deletion could never converge.
            if SimulatedPublishService.isAlreadyAbsent(e) {
                return .success(())
            }
            return .failure(e)
        }
    }

    /// C-61 / P4-U2a-2. THE DURABLE WITHDRAWAL: DEMOTE, THEN DELETE.
    ///
    /// Ordering is the whole point and it is not cosmetic.
    ///
    /// 1. `is_public = false` FIRST. Nothing on the unshare path used to write
    ///    that column at all -- `patchPostMetadata`'s only caller lives inside
    ///    `uploadPost`, which never runs here -- so a failed deletion left the
    ///    post PUBLICLY VISIBLE while the member believed it withdrawn. Demoting
    ///    first means the worst outcome of any later failure is a private row.
    ///
    /// 2. It also acts as an AUTHORISATION PROBE. Storage answers the same
    ///    "NoSuchKey" for an absent object, an RLS denial and a missing token,
    ///    so deletion cannot tell those apart. Because the PATCH runs first, a
    ///    broken session or a row we do not own fails before anything
    ///    destructive is attempted.
    ///
    /// 3. Then the existing `deletePost`, unchanged: objects first, fail-closed,
    ///    then the row.
    ///
    /// The caller dequeues only on `.success`, so every failure keeps the intent
    /// queued for the next launch/foreground flush.
    @MainActor
    public func unsharePost(_ postID: UUID) async -> Result<Void, Error> {
        await unsharePostImpl(postID, binding: nil).map { _ in () }
    }

    @MainActor
    private func unsharePostImpl(_ postID: UUID, binding: OperationBinding?) async -> Result<WithdrawalOutcome?, Error> {
        guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
        }

        let patchPath = "rest/v1/posts?id=eq.\(postID.uuidString)" + ownerFilter(binding)
            + (binding == nil ? "" : "&select=id")
        let headers: [String: String] = [
            "apikey": apiKey,
            "Content-Type": "application/json",
            "Prefer": binding == nil ? "return=minimal" : "return=representation"
        ]
        let body: [String: Any] = ["is_public": false]
        guard let jsonData = try? JSONSerialization.data(withJSONObject: body, options: []) else {
            return .failure(NSError(domain: "Backend", code: 3, userInfo: [NSLocalizedDescriptionKey: "Could not encode demotion"]))
        }

        let demote = await send(path: patchPath, method: "PATCH", jsonBody: jsonData,
                                headers: headers, binding: binding)

        if case .failure(let e) = demote {
            NSLog("[HTTPBackendPublishService] unshare demote FAILED • %@ | error=%@", postID.uuidString, String(describing: e))
            return .failure(e)
        }

        // P6-I-02 Unit 2c. THE DEMOTE IS RECORDED, NEVER DECISIVE. Whatever it
        // reports — applied, nothing matched (gated, absent or not owned), or an
        // unreadable body — the delete runs next: it is the operation, and
        // continuing is safe under every one of those causes.
        if binding != nil, case .success(let data) = demote {
            let demoteOutcome: DemoteOutcome
            switch SingleRowRepresentation.classify(data, requestedID: postID) {
            case .theRequestedRow: demoteOutcome = .applied
            case .zeroRows: demoteOutcome = .notApplied
            case .undetermined: demoteOutcome = .undetermined
            }
            BackendLogger.notice("Withdrawal demote • postID=\(postID.uuidString) • \(demoteOutcome)")
        }

        return await deletePostImpl(postID, binding: binding)
    }



    @MainActor
    public func updatePost(_ postID: UUID) async -> Result<Void, Error> {
        await BackendDiagnostics.shared.simulatedCall("HTTPBackendPublishService.updatePost", meta: ["postID": postID.uuidString])
        return .success(())
    }

    @MainActor
    public func fetchFeed(scope: String) async -> Result<Void, Error> {
        let normalized = scope.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).lowercased()
        guard normalized == "mine" || normalized == "all" else {
            return .failure(NSError(domain: "Backend", code: 10, userInfo: [NSLocalizedDescriptionKey: "Unsupported feed scope: \(scope)"]))
        }

        guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
        }

        let owner = (AuthManager.canonicalBackendUserID() ?? "")

        if owner.isEmpty {
            return .failure(NSError(domain: "Backend", code: 2, userInfo: [NSLocalizedDescriptionKey: "Missing owner user id"]))
        }

        let ownerLower = owner.lowercased()

        var targetOwnersLower: [String] = [ownerLower]
        if normalized == "all" {
            // Phase 9B: backend follow graph drives targetOwners in Backend Preview.
            if BackendEnvironment.shared.isPreview {
                await FollowStore.shared.refreshFromBackendIfPossible()
            }

            let following = FollowStore.shared.followingIDs()
            let normalizedFollowing = following.map { $0.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).lowercased() }
            var seen = Set<String>()
            var merged: [String] = []
            for id in ([ownerLower] + normalizedFollowing) {
                guard !id.isEmpty else { continue }
                if seen.insert(id).inserted { merged.append(id) }
            }
            targetOwnersLower = merged
        }

        await MainActor.run {
            BackendFeedStore.shared.beginFetch(ownerKey: owner, scope: normalized, targetOwners: targetOwnersLower)
        }

        let headers: [String: String] = [
            "apikey": apiKey,
            "Accept": "application/json"
        ]

        // Step 8C.1 sanity: Mine uses proper server-side filter + order.
        // NOTE: owner_user_id is uuid, so we MUST use eq., not ilike.
        let queryItems: [URLQueryItem]? = {
            if normalized == "mine" {
                return [
                    URLQueryItem(name: "select", value: "*"),
                    URLQueryItem(name: "owner_user_id", value: "eq.\(ownerLower)"),
                    URLQueryItem(name: "order", value: "created_at.desc")
                ]
            } else if normalized == "all" {
                // Phase 9C: rely on server-side RLS to enforce visibility for "All".
                return [
                    URLQueryItem(name: "select", value: "*"),
                    URLQueryItem(name: "order", value: "created_at.desc")
                ]
            } else {
                return nil
            }
        }()

        let result = await NetworkManager.shared.request(
            path: "rest/v1/posts",
            method: "GET",
            query: queryItems,
            jsonBody: nil,
            headers: headers
        )

        switch result {
        case .success(let data):
            do {
                let decoder = JSONDecoder()
                let rawPosts = try decoder.decode([BackendPost].self, from: data)

                let mine = rawPosts.filter { ($0.ownerUserID ?? "").lowercased() == ownerLower }

                let all: [BackendPost]
                if normalized == "all" {
                    // Defence-in-depth: Feed renders only explicitly public posts.
                    // Owner-private posts remain available through Mine, not Feed.
                    all = rawPosts.filter { $0.isPublic == true }
                } else {
                    all = mine
                }
             
                let iso = ISO8601DateFormatter()
                func sortByCreatedDesc(_ posts: [BackendPost]) -> [BackendPost] {
                    posts.sorted { a, b in
                        let da = a.createdAt.flatMap { iso.date(from: $0) } ?? Date.distantPast
                        let db = b.createdAt.flatMap { iso.date(from: $0) } ?? Date.distantPast
                        return da > db
                    }
                }

                let sortedMine = sortByCreatedDesc(mine)
                let sortedAll = sortByCreatedDesc(all)

                // Phase 14 Step 3: Batch-resolve directory identities for authors visible in the feed.
                // AccountDirectoryService expects [String] user IDs (uuid strings) matching the RPC signature (uuid[]).
                let uniqueAuthorUserIDs: [String] = Array(Set(rawPosts.compactMap { post in
                    guard let s = post.ownerUserID, UUID(uuidString: s) != nil else { return nil }
                    return s
                }))

                if !uniqueAuthorUserIDs.isEmpty {
                    let resolved = await AccountDirectoryService.shared.resolveAccounts(userIDs: uniqueAuthorUserIDs, forceRefresh: true)
                    if case .success(let map) = resolved {
                        await MainActor.run {
                            BackendFeedStore.shared.mergeDirectoryAccounts(map)
                        }
                    }
                }

                await MainActor.run {
                    BackendFeedStore.shared.endFetchSuccess(rawPosts: rawPosts, minePosts: sortedMine, allPosts: sortedAll)
                }


                // Blocker B Option 2: Prime viewer-local comment presence for the top feed slice.
                // This enables outline vs filled comments icon parity without opening CommentsView.
                let primeIDs: [UUID] = Array((normalized == "all" ? sortedAll : sortedMine).prefix(20)).map { $0.id }
                Task {
                    await CommentPresenceStore.shared.primePresence(postIDs: primeIDs, maxToCheck: 20, concurrency: 4)
                }

                return .success(())
            } catch {
                await MainActor.run {
                    BackendFeedStore.shared.endFetchFailure(error)
                }
                return .failure(error)
            }

        case .failure(let e):
            await MainActor.run {
                BackendFeedStore.shared.endFetchFailure(e)
            }
            return .failure(e)
        }
    }

    @MainActor
    public func fetchAllOwnerPostsForAnalytics(ownerUserID: String, pageSize: Int = 500) async -> Result<[BackendPost], Error> {
        let normalizedOwnerUserID = ownerUserID.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).lowercased()
        guard !normalizedOwnerUserID.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 2, userInfo: [NSLocalizedDescriptionKey: "Missing owner user id"]))
        }

        let clampedPageSize = max(1, min(pageSize, 1000))

        guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
        }

        let headers: [String: String] = [
            "apikey": apiKey,
            "Accept": "application/json"
        ]

        var allPosts: [BackendPost] = []
        var offset = 0
        let decoder = JSONDecoder()
        let iso = ISO8601DateFormatter()

        while true {
            let queryItems: [URLQueryItem] = [
                URLQueryItem(name: "select", value: "*"),
                URLQueryItem(name: "owner_user_id", value: "eq.\(normalizedOwnerUserID)"),
                URLQueryItem(name: "order", value: "created_at.desc"),
                URLQueryItem(name: "limit", value: String(clampedPageSize)),
                URLQueryItem(name: "offset", value: String(offset))
            ]

            let result = await NetworkManager.shared.request(
                path: "rest/v1/posts",
                method: "GET",
                query: queryItems,
                jsonBody: nil,
                headers: headers
            )

            switch result {
            case .success(let data):
                do {
                    let page = try decoder.decode([BackendPost].self, from: data)
                    allPosts.append(contentsOf: page)

                    if page.count < clampedPageSize {
                        let sortedPosts = allPosts.sorted { a, b in
                            let da = a.createdAt.flatMap { iso.date(from: $0) } ?? Date.distantPast
                            let db = b.createdAt.flatMap { iso.date(from: $0) } ?? Date.distantPast
                            return da > db
                        }
                        return .success(sortedPosts)
                    }

                    offset += page.count
                } catch {
                    return .failure(error)
                }

            case .failure(let error):
                return .failure(error)
            }
        }
    }
}



// MARK: - Post Shares (pointer-only "Shared with you")

public struct BackendPostSharePointer: Codable, Hashable, Identifiable {
    public let id: UUID
    public let postID: UUID
    public let ownerUserID: String
    public let recipientUserID: String
    public let createdAt: Date
    public let viewedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case postID = "post_id"
        case ownerUserID = "owner_user_id"
        case recipientUserID = "recipient_user_id"
        case createdAt = "created_at"
        case viewedAt = "viewed_at"
    }
}


// CHANGE-ID: 20260214_113225_8H_PersistComments
// SCOPE: Phase 8H persistence — backend comment service surface (fetch + RPC writes + delete). No counts; RLS + SECURITY DEFINER enforced server-side.
// SEARCH-TOKEN: 20260214_113225_8H_PersistComments_BackendPostCommentService

public struct BackendPostComment: Codable, Identifiable, Hashable {
    public let id: UUID
    public let postID: UUID
    public let ownerUserID: String
    public let authorUserID: String
    public let recipientUserID: String
    public let body: String
    public let createdAt: Date

    public enum CodingKeys: String, CodingKey {
        case id
        case postID = "post_id"
        case ownerUserID = "owner_user_id"
        case authorUserID = "author_user_id"
        case recipientUserID = "recipient_user_id"
        case body
        case createdAt = "created_at"
    }
}

public protocol BackendPostCommentService {
    func fetchComments(postID: UUID) async -> Result<[BackendPostComment], Error>

    // SECURITY DEFINER RPC writes
    func addPostComment(postID: UUID, body: String) async -> Result<Void, Error>
    func replyToCommenter(postID: UUID, recipientUserID: String, body: String) async -> Result<Void, Error>
    func respondToCommenters(postID: UUID, body: String) async -> Result<Void, Error>

    // RLS delete (author or owner)
    func deleteComment(commentID: UUID) async -> Result<Void, Error>
}

public struct SimulatedPostCommentService: BackendPostCommentService {
    public init() {}
    public func fetchComments(postID: UUID) async -> Result<[BackendPostComment], Error> { .success([]) }
    public func addPostComment(postID: UUID, body: String) async -> Result<Void, Error> { .success(()) }
    public func replyToCommenter(postID: UUID, recipientUserID: String, body: String) async -> Result<Void, Error> { .success(()) }
    public func respondToCommenters(postID: UUID, body: String) async -> Result<Void, Error> { .success(()) }
    public func deleteComment(commentID: UUID) async -> Result<Void, Error> { .success(()) }
}

public final class HTTPBackendPostCommentService: BackendPostCommentService {
    public init() {}

    private func decoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    public func fetchComments(postID: UUID) async -> Result<[BackendPostComment], Error> {
        let path = "/rest/v1/post_comments"
        let query: [URLQueryItem] = [
            URLQueryItem(name: "select", value: "*"),
            URLQueryItem(name: "post_id", value: "eq.\(postID.uuidString)"),
            URLQueryItem(name: "order", value: "created_at.asc")
        ]

        let result = await NetworkManager.shared.request(
            path: path,
            method: "GET",
            query: query,
            jsonBody: nil
        )

        switch result {
        case .success(let data):
            do {
                let rows = try decoder().decode([BackendPostComment].self, from: data)
                return .success(rows)
            } catch {
                return .failure(error)
            }
        case .failure(let e):
            return .failure(e)
        }
    }

    public func addPostComment(postID: UUID, body: String) async -> Result<Void, Error> {
        let payload: [String: Any] = [
            "p_post_id": postID.uuidString,
            "p_body": body
        ]

        do {
            let json = try JSONSerialization.data(withJSONObject: payload, options: [])
            let result = await NetworkManager.shared.request(
                path: "/rest/v1/rpc/add_post_comment",
                method: "POST",
                query: nil,
                jsonBody: json,
                headers: ["Prefer": "return=minimal"]
            )
            switch result {
            case .success:
                return .success(())
            case .failure(let e):
                return .failure(e)
            }
        } catch {
            return .failure(error)
        }
    }

    public func replyToCommenter(postID: UUID, recipientUserID: String, body: String) async -> Result<Void, Error> {
        let payload: [String: Any] = [
            "p_post_id": postID.uuidString,
            "p_recipient_user_id": recipientUserID,
            "p_body": body
        ]

        do {
            let json = try JSONSerialization.data(withJSONObject: payload, options: [])
            let result = await NetworkManager.shared.request(
                path: "/rest/v1/rpc/reply_to_commenter",
                method: "POST",
                query: nil,
                jsonBody: json,
                headers: ["Prefer": "return=minimal"]
            )
            switch result {
            case .success:
                return .success(())
            case .failure(let e):
                return .failure(e)
            }
        } catch {
            return .failure(error)
        }
    }

    public func respondToCommenters(postID: UUID, body: String) async -> Result<Void, Error> {
        let payload: [String: Any] = [
            "p_post_id": postID.uuidString,
            "p_body": body
        ]

        do {
            let json = try JSONSerialization.data(withJSONObject: payload, options: [])
            let result = await NetworkManager.shared.request(
                path: "/rest/v1/rpc/respond_to_commenters",
                method: "POST",
                query: nil,
                jsonBody: json,
                headers: ["Prefer": "return=minimal"]
            )
            switch result {
            case .success:
                return .success(())
            case .failure(let e):
                return .failure(e)
            }
        } catch {
            return .failure(error)
        }
    }

    public func deleteComment(commentID: UUID) async -> Result<Void, Error> {
        let path = "/rest/v1/post_comments"
        let query: [URLQueryItem] = [
            URLQueryItem(name: "id", value: "eq.\(commentID.uuidString)")
        ]

        let result = await NetworkManager.shared.request(
            path: path,
            method: "DELETE",
            query: query,
            jsonBody: nil,
            headers: ["Prefer": "return=minimal"]
        )

        switch result {
        case .success:
            return .success(())
        case .failure(let e):
            return .failure(e)
        }
    }
}


public protocol BackendPostShareService {
    func fetchUnreadShares() async -> Result<[BackendPostSharePointer], Error>
    func sharePost(postID: UUID, to recipientUserID: String) async -> Result<BackendPostShareOutcome, Error>
    func markShareViewed(shareID: UUID) async -> Result<Void, Error>
    func deleteShare(shareID: UUID) async -> Result<Void, Error>
}

public enum BackendPostShareOutcome: Equatable {
    case shared
    case alreadyShared
}

public struct BackendPostShareAlreadySharedError: LocalizedError {
    public init() {}
    public var errorDescription: String? { "Already shared." }
}


public struct SimulatedPostShareService: BackendPostShareService {
    public init() {}
    public func fetchUnreadShares() async -> Result<[BackendPostSharePointer], Error> { .success([]) }
    public func sharePost(postID: UUID, to recipientUserID: String) async -> Result<BackendPostShareOutcome, Error> { .success(.shared) }
    public func markShareViewed(shareID: UUID) async -> Result<Void, Error> { .success(()) }
    public func deleteShare(shareID: UUID) async -> Result<Void, Error> { .success(()) }
}

public final class HTTPBackendPostShareService: BackendPostShareService {
    public init() {}

    private func currentBackendUserID() -> String? {
        #if DEBUG
        if BackendEnvironment.shared.isConnected == false,
           let override = UserDefaults.standard.string(forKey: "Debug.backendUserIDOverride")?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines),
           !override.isEmpty {
            return override.lowercased()
        }
        #endif

        // Prefer Supabase user ID if present; fall back to legacy backendUserID.
        if let supa = UserDefaults.standard.string(forKey: "supabaseUserID_v1")?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines),
           !supa.isEmpty {
            return supa.lowercased()
        }
        if let legacy = UserDefaults.standard.string(forKey: "backendUserID_v1")?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines),
           !legacy.isEmpty {
            return legacy.lowercased()
        }
        return nil
    }

    private func decoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    public func fetchUnreadShares() async -> Result<[BackendPostSharePointer], Error> {
        guard let uid = currentBackendUserID(), !uid.isEmpty else {
            return .success([])
        }

        let path = "/rest/v1/post_shares"
        let query: [URLQueryItem] = [
            URLQueryItem(name: "select", value: "*"),
            URLQueryItem(name: "recipient_user_id", value: "eq.\(uid)"),
            URLQueryItem(name: "viewed_at", value: "is.null"),
            URLQueryItem(name: "order", value: "created_at.desc")
        ]

        let result = await NetworkManager.shared.request(
            path: path,
            method: "GET",
            query: query,
            jsonBody: nil
        )

        switch result {
        case .success(let data):
            do {
                let shares = try decoder().decode([BackendPostSharePointer].self, from: data)
                return .success(shares)
            } catch {
                return .failure(error)
            }
        case .failure(let e):
            return .failure(e)
        }
    }

    public func sharePost(postID: UUID, to recipientUserID: String) async -> Result<BackendPostShareOutcome, Error> {
        guard let uid = currentBackendUserID(), !uid.isEmpty else {
            return .failure(NSError(domain: "BackendPostShareService", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing user ID"]))
        }

        let payload: [String: Any] = [
            "post_id": postID.uuidString,
            "owner_user_id": uid,
            "recipient_user_id": recipientUserID.lowercased()
        ]

        do {
            let body = try JSONSerialization.data(withJSONObject: payload, options: [])
            let result = await NetworkManager.shared.request(
                path: "/rest/v1/post_shares",
                method: "POST",
                query: nil,
                jsonBody: body,
                headers: ["Prefer": "return=minimal"]
            )

            switch result {
            case .success:
                return .success(.shared)

            case .failure(let e):
                // Duplicate share attempts should surface as a non-fatal "Already shared." outcome.
                if case NetworkManager.NetworkError.httpError(let status, let bodyString) = e, status == 409 {
                    if let bodyString, let bodyData = bodyString.data(using: .utf8) {
                        if let obj = try? JSONSerialization.jsonObject(with: bodyData, options: []),
                           let dict = obj as? [String: Any] {
                            let code = dict["code"] as? String
                            let message = dict["message"] as? String
                            if code == "23505" || (message?.contains("post_shares_unique") == true) {
                                return .success(.alreadyShared)
                            }
                        }
                    }
                }

                return .failure(e)
            }
        } catch {
            return .failure(error)
        }
    }

    public func markShareViewed(shareID: UUID) async -> Result<Void, Error> {
        let payload: [String: Any] = [
            "viewed_at": ISO8601DateFormatter().string(from: Date())
        ]

        do {
            let body = try JSONSerialization.data(withJSONObject: payload, options: [])
            let result = await NetworkManager.shared.request(
                path: "/rest/v1/post_shares",
                method: "PATCH",
                query: [URLQueryItem(name: "id", value: "eq.\(shareID.uuidString)")],
                jsonBody: body,
                headers: ["Prefer": "return=minimal"]
            )

            switch result {
            case .success:
                return .success(())
            case .failure(let e):
                return .failure(e)
            }
        } catch {
            return .failure(error)
        }
    }

    public func deleteShare(shareID: UUID) async -> Result<Void, Error> {
        let result = await NetworkManager.shared.request(
            path: "/rest/v1/post_shares",
            method: "DELETE",
            query: [URLQueryItem(name: "id", value: "eq.\(shareID.uuidString)")],
            jsonBody: nil,
            headers: ["Prefer": "return=minimal"]
        )

        switch result {
        case .success:
            return .success(())
        case .failure(let e):
            return .failure(e)
        }
    }
}



public final class BackendEnvironment {
    public static let shared = BackendEnvironment()

    public var publish: BackendPublishService {
        let mode = currentBackendMode()
        let hasHTTPConfig = BackendConfig.isConfigured && (NetworkManager.shared.baseURL != nil)

        if (mode == .backendPreview || mode == .backendConnected) && hasHTTPConfig {
            return HTTPBackendPublishService()
        }
        return SimulatedPublishService()
    }

    public var profile: BackendProfileService { SimulatedProfileService() }

    public var follow: BackendFollowService {
        let mode = currentBackendMode()
        let hasHTTPConfig = BackendConfig.isConfigured && (NetworkManager.shared.baseURL != nil)
        if (mode == .backendPreview || mode == .backendConnected) && hasHTTPConfig {
            return HTTPBackendFollowService()
        }
        return SimulatedFollowService()
    }

    public var shares: BackendPostShareService {
        let mode = currentBackendMode()
        let hasHTTPConfig = BackendConfig.isConfigured && (NetworkManager.shared.baseURL != nil)
        if (mode == .backendPreview || mode == .backendConnected) && hasHTTPConfig {
            return HTTPBackendPostShareService()
        }
        return SimulatedPostShareService()
    }

    private init() {}

    @inline(__always)
    public var mode: BackendMode { currentBackendMode() }

    @inline(__always)
    public var isPreview: Bool { mode == .backendPreview }

    @inline(__always)
    public var isConnected: Bool { mode == .backendConnected }

    @inline(__always)
    public var isHTTPEnabled: Bool { (mode == .backendPreview || mode == .backendConnected) }
}

@inline(__always)
public func currentBackendMode() -> BackendMode {
    if let raw = UserDefaults.standard.string(forKey: BackendKeys.modeKey),
       let mode = BackendMode(rawValue: raw) {
        return mode
    }
    return .localSimulation
}
