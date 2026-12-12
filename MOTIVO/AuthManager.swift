// CHANGE-ID: 20260714_M7_LocalSessionConnectedAdoption
// SCOPE: Adopt ownerless device-local Études sessions and their attachments into the first authenticated Connected identity. No session content, UI, publishing, backend, or unrelated persistence changes.
// SEARCH-TOKEN: 20260714_M7_LOCAL_SESSION_CONNECTED_ADOPTION

////
//  AuthManager.swift
//  MOTIVO
//
//  Created by Samuel Dixon on 22/09/2025.
//

// CHANGE-ID: 20260213_210205_ConnectedOfflineResilience
// SCOPE: Connected-mode Offline Resilience — do not sign out on offline/transient refresh failures; preserve zombie fix for true auth invalidation.
// SEARCH-TOKEN: 20260213_210205_OfflineNotSignOut

// CHANGE-ID: 20260129_133308_14_3H_B5_SignInRaceGuard
// SCOPE: Phase 14.3H (B5) — Prevent foreground/launch session refresh from signing out during in-flight Supabase sign-in (missing refresh token race).
// SEARCH-TOKEN: 20260129_133308_14_3H_B5_SignInRaceGuard

// CHANGE-ID: 20260122_113000_Phase142_IgnoreBackendOverrideInConnected
// SCOPE: Phase 14.2 — Ignore Debug.backendUserIDOverride when BackendEnvironment.isConnected == true
// SEARCH-TOKEN: 20260122_113000_Phase142_AuthIgnoreOverride

// CHANGE-ID: 20260127_130352_AuthLiveness_RefreshRetry
// SCOPE: Phase 14.2.2 — Fix zombie auth by persisting refresh token, refreshing on launch/foreground, and supporting 401/403 refresh+retry once; no UI changes.
// SEARCH-TOKEN: 20260127_130352_AuthLiveness_RefreshRetry

// CHANGE-ID: 20260128_194500_14_3A_AuthMainActor
// SCOPE: Phase 14.3A — AuthManager: enforce MainActor for published state to eliminate background-thread publishing warnings; no UI changes.
// SEARCH-TOKEN: 20260128_194500_14_3A_AuthMainActor


// CHANGE-ID: 20260128_190000_14_3B_BackendOwnerID
// SCOPE: Phase 14.3B — Connected-mode owner identity: never fall back to Apple ID for backend ownership; hydrate backendUserID from stored Supabase access token when possible; no UI/layout changes.
// SEARCH-TOKEN: 20260128_190000_14_3B_BackendOwnerID


// CHANGE-ID: 20260302_093339_ProfileHydrateDirectory_3b1f
// SCOPE: Profile privacy hydration — on sign-in/session restore, fetch account_directory self row and hydrate ProfileStore discoveryMode/account_id to match backend (fresh install consistency). No UI changes.
// SEARCH-TOKEN: 20260302_093339_ProfileHydrateDirectory_3b1f

// CHANGE-ID: 20260303_104100_DeleteAccountV2_Stage4B_AuthHydrationGuard
// SCOPE: Delete Account v2 Stage 4b — prevent directory hydration/ProfileStore writes during factory reset; cancel hydration task on signOut. No UI changes.
// SEARCH-TOKEN: 20260303_104100_DeleteAccountV2_AuthHydrationGuard


// CHANGE-ID: 20260303_172000_DeleteAccountV2_FinalHardening_AuthGuards
// SCOPE: Delete Account v2 final hardening — add guardrails in AuthManager to suppress backend identity/session/directory hydration work during/after LocalFactoryReset when BackendConfig is not configured. Prevents post-reset background tasks from emitting errors or mutating state. No UI changes.
// SEARCH-TOKEN: 20260303_172000_DeleteAccountV2_FinalHardening_AuthManagerGuards

// CHANGE-ID: 20260308_201400_MultiDeviceBootstrap_AuthManager
// SCOPE: Multi-device bootstrap hardening — track backend bootstrap state and hydrate canonical display_name/location/instruments from account_directory before setup gating on fresh second-device sign-in. No UI/layout changes.
// SEARCH-TOKEN: 20260308_201400_MultiDeviceBootstrap_AuthManager

import Foundation
import AuthenticationServices
import CryptoKit
import Combine
import CoreData
import os
#if canImport(UIKit)
import UIKit
#endif

// CHANGE-ID: 20260112_131015_9A_backend_identity_canonicalisation
// SCOPE: Step 9A — Canonicalise backend user identity lookup (single source for backend principal; DEBUG override key)
// UNIQUE-TOKEN: 20260112_131015_backend_id_canon

#if canImport(Supabase)
import Supabase
#endif

// CHANGE-ID: 20251230_Step7_SupabaseAuthBridge_193205-8f3c_fix1
// SCOPE: Step 7 — bridge native Sign in with Apple to Supabase Auth (native idToken flow); clarify missing module diagnostics (Supabase product needed for SupabaseClient)

// MARK: - Keychain helper

enum Keychain {
    static func set(_ value: String, for key: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }

    static func get(_ key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let str = String(data: data, encoding: .utf8) else {
            return nil
        }
        return str
    }

    static func delete(_ key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - Auth Manager

@MainActor
final class AuthManager: NSObject, ObservableObject {
    enum BackendBootstrapState {
        case unknown
        case checking
        case existingAccount
        case newAccount
    }

    @Published private(set) var currentUserID: String?
    @Published private(set) var displayName: String?
    /// C-70. EVERY assignment is an identity transition, and the write
    /// coordinator's clock is advanced HERE rather than at each of the eight
    /// assignment sites -- one of which is exactly what a future change would
    /// forget. A `didSet` cannot be bypassed by a new site, which is the
    /// property being bought.
    ///
    /// Only a real CHANGE counts: re-asserting the same identity is not a
    /// transition and must not invalidate writes that are legitimately in
    /// flight.
    @Published private(set) var backendUserID: String? {
        didSet {
            let before = oldValue?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let after = backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard before != after else { return }
            DirectoryWriteCoordinator.shared.noteIdentityTransition()
        }
    }
    @Published private(set) var backendAvatarKey: String?
    /// P5-I / C-34 R2: bumped whenever this device's copy of the owner's avatar
    /// is replaced or removed to follow the backend, so the Profile redraws —
    /// `backendAvatarKey` alone never changes, because the key is fixed.
    @Published private(set) var ownAvatarRevision: Int = 0
    @Published private(set) var isSigningIn: Bool = false
    @Published private(set) var backendBootstrapState: BackendBootstrapState = .unknown

    /// **F3. Narrowly scoped evidence that a directory row was ABSENT, and for
    /// WHOM.**
    ///
    /// `backendBootstrapState` cannot answer this. Its owner guard runs BEFORE
    /// `await fetchSelfRow` and `.newAccount` is set after it with no fresh
    /// check, so its value can describe a fetch whose identity has since been
    /// replaced. It is therefore not proof about the current identity, it is not
    /// changed by F3, and four other consumers keep reading it unaffected.
    ///
    /// This value carries the owner and the directory generation the fetch was
    /// STARTED under, and is published only when both still hold when it
    /// returns — so a stale fetch neither asserts an absence nor clears one.
    ///
    /// **A RETRY HINT, NEVER A PERMISSION.** It says the row was missing, not
    /// that writing one is allowed; the server decides that on the request, and
    /// its band and membership refusals are reported exactly as before.
    @Published private(set) var directoryRowAbsence: DirectoryRowAbsence?

    struct DirectoryRowAbsence: Equatable {
        let owner: String
        let directoryGeneration: Int
    }

    // MARK: - CP-3 · age band and privacy state

    /// The band to establish once an identity exists, held BEFORE Sign in with
    /// Apple runs.
    ///
    /// IN MEMORY ONLY. It is never written to disk and never sent anywhere until
    /// an authenticated identity exists to attach it to. Only a confirmed adult
    /// sets it (always `band_18_plus`), so no state is created for anyone the
    /// adult-only gate refused.
    var pendingAgeBand: AgeBand?

    /// TRUE when Sign in with Apple minted an identity but the band could not be
    /// established. A REAL, REACHABLE STATE: the identity outlives the failure,
    /// so it cannot be modelled as "nothing happened". While set, directory
    /// publication is suppressed and Connected setup is incomplete.
    @Published private(set) var connectedSetupIncomplete: Bool = false

    /// Server-authoritative privacy state, including the EFFECTIVE values. Nil
    /// means unknown, which every consumer must treat protectively.
    @Published private(set) var accountPrivacyState: AccountPrivacyService.SelfState?

    /// Re-reads privacy state after an explicit preference change, so the UI
    /// shows what the SERVER holds rather than what the control was set to.
    @discardableResult
    func refreshAccountPrivacyState(reason: String) async -> AccountPrivacyService.SelfState? {
        switch await AccountPrivacyService.fetchSelf(auth: self, reason: reason) {
        case .success(let state):
            accountPrivacyState = state
            ProfileStore.setDiscoveryModeRaw(state.lookupEffective ? 1 : 0, for: backendUserID)
            return state
        case .failure:
            return nil
        }
    }

    /// Establishes or reconciles the band. Returns true only when the server
    /// holds one.
    ///
    /// Safe to call repeatedly: an existing row short-circuits HERE, in this
    /// function, before the writer is reached at all.
    ///
    /// **The writer is NOT insert-if-absent** -- that description was wrong and is
    /// corrected (P5-G, 2026-09-08). `account_privacy_upsert_v1` is an upsert whose
    /// `on conflict` sets `age_band = excluded.age_band`, stamping `band_updated_at`
    /// only when the band actually CHANGES. It never writes a second row and never
    /// rewrites a preference. So a retry after an ambiguous failure returns the
    /// surviving row, and an unchanged band leaves `band_updated_at` and every
    /// preference exactly where they were -- both true, but they follow from the
    /// `on conflict` clause, NOT from the writer refusing to update.
    ///
    /// The distinction is live, not pedantic: the server CAN move a band, and
    /// P5-G/Q1 decided that periodic re-derivation SHOULD move it, bidirectionally.
    /// The reason no band moves today is this fetch-first short-circuit.
    @discardableResult
    func ensureAgeBandEstablished(reason: String) async -> Bool {
        switch await AccountPrivacyService.fetchSelf(auth: self, reason: "\(reason)-check") {
        case .success(let state):
            accountPrivacyState = state
            pendingAgeBand = nil
            connectedSetupIncomplete = false
            return true
        case .failure(.noBandEstablished):
            break                     // expected on a first join; fall through to write
        case .failure:
            return false              // transport/session trouble is NOT "no band"
        }

        guard let band = pendingAgeBand else { return false }
        switch await AccountPrivacyService.upsertBand(band, auth: self, reason: reason) {
        case .success(let state):
            accountPrivacyState = state
            pendingAgeBand = nil
            connectedSetupIncomplete = false
            return true
        case .failure:
            return false
        }
    }

    /// Incremented whenever a Sign in with Apple flow completes successfully.
    /// Observers must key off this rather than a change of `currentUserID`: the
    /// Keychain survives app deletion, so on a reinstall the Apple user ID is
    /// already restored and re-authenticating with the same identity changes no
    /// published value at all (C-24).
    @Published private(set) var signInCompletionCount: Int = 0

    // Profile privacy hydration (fresh install consistency)
    private var directoryHydrationTask: Task<Void, Never>?
    #if canImport(UIKit)
    /// The Connected profile's avatar. The network in the app; tests put one in memory.
    lazy var avatarBackend: AvatarBackend = NetworkAvatarBackend()
    /// What this device still owes each member's avatar folder (unfinished
    /// publications, images to delete), one record per backend user.
    private var avatarLedgers: [String: AvatarWorkLedger] = [:]
    func avatarLedger(for backendUserID: String) -> AvatarWorkLedger {
        let uid = backendUserID.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let ledger = avatarLedgers[uid] { return ledger }
        let ledger = AvatarWorkLedger(userID: uid, fileURL: ProfileStore.avatarWorkFileURL(forBackendUser: uid))
        avatarLedgers[uid] = ledger
        return ledger
    }
    #endif
    /// C-192: the last queued avatar promotion (see `syncPendingLocalAvatarToConnectedIfNeeded`).
    private var avatarPromotionTail: Task<Void, Never>?
    /// C-192: the one pending second look at a backend avatar change (`scheduleOwnAvatarRecheck`).
    private var ownAvatarRecheckTask: Task<Void, Never>?
    /// C-192: listens for the owner's directory row being evidenced (`directoryRowWasEvidenced`).
    private var ownRowAppliedObserver: NSObjectProtocol?
    private var lastHydratedDirectoryUserID: String?

    /// The user id whose directory hydration is running right now.
    ///
    /// THIS IS WHAT CUTS THE REFRESH/HYDRATION CYCLE'S EDGE, and it is
    /// deliberately not the same thing as `lastHydratedDirectoryUserID`.
    /// That field is assigned ONLY in the row-exists branch, so an identity
    /// with no `account_directory` row never sets it — which is exactly why
    /// the fresh CP-3 identity looped and the established one did not. A
    /// re-entrant schedule used to cancel the running hydration and start
    /// another, which both spun and produced the "Already Used" collisions.
    private var directoryHydrationInFlightUserID: String?



    // CHANGE-ID: 20260129_221500_14_3H_B4_fixTokenGuard
    // SCOPE: Phase 14.3H (B4) — Provide explicit, truth-based helpers for UI gating:
    //  - isConnected mirrors BackendEnvironment.shared.isConnected
    //  - hasSupabaseAccessToken checks for a non-empty stored Supabase access token in Keychain
    var isConnected: Bool { BackendEnvironment.shared.isConnected }

    var hasSupabaseAccessToken: Bool {
        guard let token = Keychain.get(Self.supabaseAccessTokenKeychainKey) else { return false }
        return token.isEmpty == false
    }

    private var currentNonce: String?
    private let identityService: IdentityService

    private static let backendUserDefaultsKey = "backendUserID_v1"

    // Step 7: Supabase session persistence (dev-only; no refresh logic yet)
    private static let supabaseAccessTokenKeychainKey = "supabaseAccessToken_v1"
    private static let supabaseUserIDDefaultsKey = "supabaseUserID_v1"
    private static let supabaseRefreshTokenKeychainKey = "supabaseRefreshToken_v1"

    /// Canonical backend principal used for all backend/RLS calls.
    ///
    /// Order:
    /// 1) DEBUG override ("Debug.backendUserIDOverride")
    /// 2) Supabase user ID ("supabaseUserID_v1")
    /// 3) Legacy backend stub ID ("backendUserID_v1")
    ///
    /// Returns a trimmed, lowercased string, or nil if unavailable.
    static func canonicalBackendUserID() -> String? {
        #if DEBUG
        if BackendEnvironment.shared.isConnected == false,
           let override = UserDefaults.standard.string(forKey: "Debug.backendUserIDOverride")?.trimmingCharacters(in: .whitespacesAndNewlines),
           !override.isEmpty {
            return override.lowercased()
        }
        #endif

        let raw = (UserDefaults.standard.string(forKey: Self.supabaseUserIDDefaultsKey) ??
                   UserDefaults.standard.string(forKey: Self.backendUserDefaultsKey) ??
                   "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return raw.isEmpty ? nil : raw.lowercased()
    }

    override convenience init() {
        self.init(identityService: LocalStubIdentityService())
    }

    init(identityService: IdentityService) {
        self.identityService = identityService
        super.init()

        self.currentUserID = Keychain.get("appleUserID")
        self.displayName = Keychain.get("displayName")

        // C-192: a photo waiting for a directory row is attached when one is evidenced.
        ownRowAppliedObserver = NotificationCenter.default.addObserver(
            forName: AccountDirectoryService.ownRowAppliedNotification, object: nil, queue: .main
        ) { [weak self] note in
            let owner = note.userInfo?["owner"] as? String
            Task { @MainActor [weak self] in await self?.directoryRowWasEvidenced(owner: owner) }
        }

        // Prefer Supabase user ID if present (Step 7). Otherwise fall back to Step 5 stub.
        if let supaUserID = UserDefaults.standard.string(forKey: Self.supabaseUserIDDefaultsKey), !supaUserID.isEmpty {
            self.backendUserID = supaUserID
            UserDefaults.standard.set(supaUserID, forKey: Self.backendUserDefaultsKey) // keep legacy key in sync
        } else {
            self.backendUserID = UserDefaults.standard.string(forKey: Self.backendUserDefaultsKey)
        }

        // If we have a stored Supabase access token, apply it to NetworkManager for RLS-protected calls.
        if let token = Keychain.get(Self.supabaseAccessTokenKeychainKey), !token.isEmpty {
            NetworkManager.shared.setBearerToken(token)

            // Phase 14.3B — If backendUserID is missing but we have a Supabase access token,
            // derive the user UUID from the JWT subject ("sub") so backend ownership checks
            // never fall back to the Apple ID.
            if (self.backendUserID ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               let derived = Self.supabaseUserIDFromAccessToken(token)?.lowercased() {
                UserDefaults.standard.set(derived, forKey: Self.supabaseUserIDDefaultsKey)
                UserDefaults.standard.set(derived, forKey: Self.backendUserDefaultsKey)
                self.backendUserID = derived
            }
        
        // Phase 14.2.2 — Auth/session liveness: allow NetworkManager to challenge auth on 401.
        // This is intentionally lightweight: refresh once, retry once; otherwise withdraw.
        //
        // `force: true` IS LOAD-BEARING. The server has just rejected this token,
        // and a token can be rejected while still unexpired by our clock —
        // server-side revocation, a signing-key rotation, clock skew. Without the
        // force the expiry gate would see an unexpired token, rotate nothing, and
        // hand the retry the very token that was refused: a guaranteed second 401,
        // and the 401 recovery path silently dead.
        NetworkManager.shared.onAuthChallenge = { [weak self] in
            guard let self else { return false }
            return await self.ensureValidSession(reason: "network-auth-challenge", force: true)
        }

        // Milestone 5C: do not establish or hydrate Connected identity from AuthManager init.
        // Connected identity hydration/backfill is started by Connected-mode orchestration
        // through explicit session refresh/sign-in paths.

}

        // Existing users (signed in before Step 5): perform a one-time handshake
        // if we already have an Apple user ID but no backend ID yet.
        if let appleID = currentUserID, backendUserID == nil {
            ensureBackendIdentityIfNeeded(for: appleID)
        }
    }

    var isSignedIn: Bool { currentUserID != nil }

    /// True when this device holds a Connected identity it could authenticate with:
    /// an Apple credential, a stored Supabase access token, and a resolved backend
    /// user id. Synchronous and side-effect free — it describes what we hold, not
    /// whether the session still works. Liveness is established separately by
    /// `ensureValidSessionForConnectedAccountCleanup`, which refreshes.
    ///
    /// DELIBERATELY ENTITLEMENT-FREE, AND IT MUST STAY THAT WAY.
    ///
    /// Membership governs *access* to Connected; it is not what makes an identity
    /// real. C-35 existed because account deletion was gated on AppMode, and
    /// `ProductionAppModeActivation.resolve` folds in `isEntitled` — so a lapsed
    /// member holding a full backend account was shown a local-only wipe and had
    /// to re-subscribe before they could delete their account. Apple requires an
    /// in-app deletion path, and paying to reach it is not one.
    ///
    /// Adding an entitlement term here reintroduces that defect. `resolve` composes
    /// this with `isEntitled` precisely so the two questions stay separable.
    var hasConnectedIdentity: Bool {
        guard isSignedIn else { return false }
        guard hasSupabaseAccessToken else { return false }
        let backendID = backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return !backendID.isEmpty
    }


    // MARK: - M7B Avatar promotion

    /// Is the named avatar image known to be gone, so the delete this device
    /// owes for it (`AvatarWorkLedger`) can come off the record?
    ///
    /// True for an outright success, and for a response that says the object
    /// was not there to begin with (another device, or an earlier request of
    /// this one, already deleted it).
    ///
    /// **Observed on the local stack, 2026-11-12 (storage-api v1.80.2,
    /// `supabase/tests/b48/rehearse.sh`):** a DELETE of a missing object
    /// answers HTTP 400 with the body `{"statusCode":"404","error":"not_found",
    /// "message":"Object not found","code":"NoSuchKey"}`; a DELETE the policy
    /// refuses answers `"statusCode":"403"`, "Access denied", which is NOT
    /// read as gone. The hosted service was not probed, so the body check
    /// stays a defensive superset (a bare 404 counts too). Everything else —
    /// transport failures, 401/403, 5xx — is treated as "still there", which
    /// is the safe direction: the deletion stays owed and is retried.
    static func avatarObjectIsAbsent(after result: Result<Void, Error>) -> Bool {
        switch result {
        case .success:
            return true
        case .failure(let error):
            guard case NetworkManager.NetworkError.httpError(let status, let body) = error else {
                return false
            }
            if status == 404 { return true }
            let haystack = (body ?? "").lowercased()
            return haystack.contains("not_found") || haystack.contains("not found") || haystack.contains("\"404\"")
        }
    }

    /// Best-effort promotion of a pending Études avatar change into the active Connected scope.
    /// The pending marker is retained on any unavailable/offline/backend failure so a later
    /// authentication refresh or ProfileView appearance can retry safely.
    ///
    /// C-192: ONE AT A TIME. A photo change can reach this device as a removal
    /// and then the new image. Two promotions running together could upload
    /// the image and then delete the object, leaving a key that points at
    /// nothing; in a queue the second starts from the marker as it then is.
    ///
    /// The key patch must match a directory row or the marker is kept (see
    /// `AvatarKeyNoRowMatched`). While this session knows the owner has NO
    /// row, nothing is attempted, so a member who never gets one does not
    /// upload the image again after every request; `afterFirstRow` is the
    /// call made when a write has just evidenced the row
    /// (`directoryRowWasEvidenced`).
    func syncPendingLocalAvatarToConnectedIfNeeded(reason: String, afterFirstRow: Bool = false) async {
        guard ProfileStore.hasPendingLocalAvatarSync() else { return }
        let previous = avatarPromotionTail
        let task = Task { @MainActor [weak self] in
            await previous?.value
            await self?.promotePendingLocalAvatar(reason: reason, afterFirstRow: afterFirstRow)
        }
        avatarPromotionTail = task
        await task.value
    }

    private func promotePendingLocalAvatar(reason: String, afterFirstRow: Bool) async {
        // The marker and its number, read together: what this promotion
        // publishes and what it may clear are the same marking.
        let pending = ProfileStore.pendingLocalAvatarSnapshot()
        guard let pendingState = pending.state else { return }
        if !afterFirstRow, let absence = directoryRowAbsence,
           absence.owner == backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
           absence.directoryGeneration == DirectoryWriteCoordinator.shared.identityGeneration { return }
        // Cleared at the end only if nothing marked the avatar again meanwhile.
        let marking = pending.generation
        guard !LocalFactoryReset.isInProgress else { return }
        guard BackendEnvironment.shared.isConnected else { return }
        guard BackendConfig.isConfigured else { return }
        guard hasSupabaseAccessToken else { return }
        guard let connectedStorageID = currentUserID?.trimmingCharacters(in: .whitespacesAndNewlines),
              !connectedStorageID.isEmpty else { return }
        guard let backendID = backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines),
              !backendID.isEmpty else { return }

        if pendingState == "delete" {
            #if canImport(UIKit)
            // A second look only when the server refuses the reference write
            // because the reference has been written since this one.
            for _ in 0..<2 {
                // Third pass: a removal is published only when the profile still
                // shows the picture this device removed (`AvatarRemovalGuard`).
                // If the look fails, nothing is published and the marker stays.
                guard let probe = await avatarBackend.probe(userID: backendID, withImage: true), probe.rowExists else { return }
                let seenVersion = OwnAvatarSync.normalized(probe.avatarVersion)
                let backendHasAvatar = !(probe.avatarKey ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                if backendHasAvatar, probe.image == nil { return }
                let showsTheRemovedPicture: Bool? = probe.image.flatMap { image in
                    ProfileStore.removedAvatarThumbnail().map { OwnAvatarSync.samePicture(thumbnail: $0, image) }
                }
                if AvatarRemovalGuard.decide(backendHasAvatar: backendHasAvatar,
                                             backendShowsTheRemovedPicture: showsTheRemovedPicture) == .yieldToBackend {
                    // The profile shows a photo this removal is not about. Withdraw
                    // the removal and take that photo instead; it enters the journal
                    // clocked just after the removal, so the journal's own copy of a
                    // newer photo still wins when it arrives.
                    guard ProfileStore.clearPendingLocalAvatarSync(ifUnchangedSince: marking) else { return }
                    backendAvatarKey = probe.avatarKey?.trimmingCharacters(in: .whitespacesAndNewlines)
                    let image = probe.image
                    await syncOwnAvatarFromBackend(avatarKey: probe.avatarKey, avatarVersion: probe.avatarVersion) { _, _ in image }
                    return
                }

                // THE REFERENCE FIRST, CONDITIONALLY; THEN THE EXACT IMAGE IT HELD.
                //
                // The look above and the writes below are separate requests,
                // and another of the owner's devices can publish a new photo
                // between them. So the reference is cleared with a write the
                // server makes only if `avatar_version` is still what the look
                // read (fourth pass). If another device has written the
                // reference since, the server refuses, nothing has been
                // deleted, and this device looks again (the photo now shown is
                // not the one this removal removes, so the removal is
                // withdrawn above).
                //
                // The image is then deleted BY THE NAME THE REFERENCE HELD, and
                // only once the server has accepted the write that displaced
                // it. Every upload has its own name, so however late that
                // delete arrives it cannot reach a photo published since
                // (2026-11-12; with one fixed name it could, and did). The
                // name is on record before the write is sent
                // (`AvatarWorkLedger`): if the write's outcome is never heard,
                // nothing is deleted until a read of the row settles it, and a
                // delete that fails is tried again.
                //
                // C-33's order stays reversed (reference, then image): a failed
                // delete leaves an image nothing points at until the retry.
                let ledger = avatarLedger(for: backendID)
                // Whatever earlier attempts left: settled on this read.
                await ledger.settle(rowExists: true, key: probe.avatarKey, version: probe.avatarVersion, backend: avatarBackend)
                var publishedVersion = probe.avatarVersion
                if backendHasAvatar {
                    let held = (probe.avatarKey ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    // Not sent unless it is on record in the file first: the
                    // marker stays and the removal is tried again later.
                    guard let record = ledger.willWrite(pointingAt: nil, displacing: held, expected: seenVersion) else { return }
                    let write = await avatarBackend.setKey(nil, userID: backendID, ifVersionIs: seenVersion)
                    if write == .notMatched {
                        ledger.writeWasRefused(pointingAt: nil, recorded: record.displaced)
                        continue
                    }
                    guard case .written(let version) = write else {
                        #if DEBUG
                        NSLog("[Auth] pending local avatar deletion retry retained user=%@ reason=%@", backendID, reason)
                        #endif
                        return
                    }
                    publishedVersion = version
                    // The server's answer is the read: the image is displaced.
                    await ledger.settle(rowExists: true, key: nil, version: version, backend: avatarBackend)
                }
                // The reference is clear: already (another device, or an earlier
                // attempt of this one whose answer was lost), or just now.
                backendAvatarKey = nil
                // Not if the avatar was marked again since the snapshot: an image
                // the sync wrote meanwhile is not this removal's to delete, and the
                // promotion queued for that marking publishes it.
                guard ProfileStore.deleteAvatarForPendingDeletion(for: connectedStorageID, ifUnchangedSince: marking) else { return }
                // The marker is what brings this device back: kept while an
                // image this removal displaced is still to be deleted.
                guard !ledger.owesDeletion else {
                    #if DEBUG
                    NSLog("[Auth] pending local avatar object delete retry retained user=%@ reason=%@", backendID, reason)
                    #endif
                    return
                }
                ProfileStore.noteOwnAvatarPublished(version: publishedVersion, for: connectedStorageID)
                ProfileStore.clearPendingLocalAvatarSync(ifUnchangedSince: marking)
                #if DEBUG
                NSLog("[Auth] promoted local avatar deletion user=%@ reason=%@", backendID, reason)
                #endif
                return
            }
            #endif
            return
        }

        #if canImport(UIKit)
        guard pendingState == "upload",
              let localAvatar = ProfileStore.avatarImage(for: nil),
              let jpegData = localAvatar.jpegData(compressionQuality: 0.9) else { return }

        // C-192: an avatar the private sync applied is already in both scopes,
        // byte for byte. Rewriting the identity's copy would re-encode it, and
        // the sync would send that to the other devices as a new image.
        if !ProfileStore.avatarScopesHoldTheSameFile(for: connectedStorageID) {
            ProfileStore.saveAvatarDerivedFromConnectedHydration(localAvatar, for: connectedStorageID)
            if let localOriginal = ProfileStore.avatarOriginalImage(for: nil) {
                ProfileStore.saveAvatarOriginal(localOriginal, for: connectedStorageID)
            } else {
                ProfileStore.saveAvatarOriginal(localAvatar, for: connectedStorageID)
            }
        }

        guard case .published(let avatarKey, let publishedVersion) = await AvatarPublication.publish(jpeg: jpegData, userID: backendID, backend: avatarBackend,
                                                                                                   ledger: avatarLedger(for: backendID)) else {
            #if DEBUG
            NSLog("[Auth] pending local avatar upload retry retained user=%@ reason=%@", backendID, reason)
            #endif
            return
        }

        await invalidateAvatarCaches(avatarKey: avatarKey)
        backendAvatarKey = avatarKey
        ProfileStore.noteOwnAvatarPublished(version: publishedVersion, for: connectedStorageID)
        ProfileStore.clearPendingLocalAvatarSync(ifUnchangedSince: marking)
        #if DEBUG
        NSLog("[Auth] promoted local avatar upload user=%@ reason=%@", backendID, reason)
        #endif
        #endif
    }

    /// P5-I / C-34 R2 (B1). The backend avatar and version are authoritative for
    /// the Connected profile **when this device has no unsynced local avatar
    /// change** — the existing pending flag, which a Connected edit always sets
    /// and only a fully successful sync clears. The decision is
    /// `OwnAvatarSync.decide`; this only carries it out.
    ///
    /// C-192, second pass: an echo is recorded and nothing is written; a real
    /// change is applied at once with sync off, and once it has stood for
    /// `OwnAvatarSync.settleInterval` with sync on. See `OwnAvatarSync`.
    ///
    /// `syncIsOn` and `fetchImage` default to the real switch and the real
    /// download; tests pass their own so the paths run without a backend.
    func syncOwnAvatarFromBackend(avatarKey: String?, avatarVersion: String?,
                                  syncIsOn syncOverride: Bool? = nil,
                                  fetchImage: ((String, String?) async -> UIImage?)? = nil) async {
        guard let storageID = currentUserID?.trimmingCharacters(in: .whitespacesAndNewlines),
              !storageID.isEmpty else { return }
        #if DEBUG
        let syncIsOn = syncOverride ?? syncIsOnOverrideForTesting ?? JournalSyncCoordinator.shared.isEnabled
        #else
        let syncIsOn = syncOverride ?? JournalSyncCoordinator.shared.isEnabled
        #endif
        // Every marking of the avatar (an iCloud import, an edit) moves this
        // number. Whatever this read-back decides is carried out only if it has
        // not moved, and that check is made together with the write
        // (`ProfileStore.applyAvatarFromBackend`, `.removeAvatarFromBackend`).
        let generation = ProfileStore.pendingLocalAvatarGeneration
        let key = avatarKey?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let incoming = OwnAvatarSync.normalized(avatarVersion)
        let appliedAtStart = ProfileStore.ownAvatarAppliedVersion(for: storageID)

        /// The version is now the one this device holds; nothing is waited on.
        func record() {
            ProfileStore.setOwnAvatarAppliedVersion(incoming, for: storageID)
            ProfileStore.setOwnAvatarBackendChangeSeen(nil, for: storageID)
        }
        /// With sync on, a real change waits until it has stood; false = keep waiting.
        func hasSettled() -> Bool {
            guard syncIsOn else { return true }
            let result = OwnAvatarSync.settle(seen: ProfileStore.ownAvatarBackendChangeSeen(for: storageID),
                                              version: incoming, now: Date())
            ProfileStore.setOwnAvatarBackendChangeSeen(result.seen, for: storageID)
            if !result.settled {
                let remaining = OwnAvatarSync.settleInterval - Date().timeIntervalSince(result.seen.at)
                scheduleOwnAvatarRecheck(after: max(remaining, 1))
            }
            return result.settled
        }

        switch OwnAvatarSync.decide(lastApplied: appliedAtStart,
                                    backendVersion: avatarVersion,
                                    backendHasAvatar: !key.isEmpty,
                                    hasPendingLocalChange: ProfileStore.hasPendingLocalAvatarSync()) {
        case .none:
            return
        case .recordOnly:
            record()
        case .remove:
            // Nothing here to remove: the removal is already this device's state
            // (its own publication, or another device publishing what the
            // journal delivered here). An echo.
            guard ProfileStore.avatarImage(for: storageID) != nil else {
                if ProfileStore.pendingLocalAvatarGeneration == generation { record() }
                return
            }
            guard hasSettled() else { return }
            guard ProfileStore.removeAvatarFromBackend(for: storageID, ifUnchangedSince: generation, journalIsOn: syncIsOn) else { return }
            record()
            ownAvatarRevision &+= 1
        case .refresh:
            #if canImport(UIKit)
            // The version registry treats a first sight as "no change", so drop
            // the cached image first or a stale one could be handed back.
            await RemoteAvatarPipeline.invalidateAvatarCaches(avatarKey: key)
            // Not recorded on failure, so the next hydration tries again.
            let fetched: UIImage?
            if let fetchImage { fetched = await fetchImage(key, avatarVersion) }
            else { fetched = await RemoteAvatarPipeline.fetchAvatarImageIfNeeded(avatarKey: key, version: avatarVersion) }
            guard let image = fetched else { return }
            // The member may have edited during the fetch, or this device may
            // have published meanwhile: never overwrite either.
            guard !ProfileStore.hasPendingLocalAvatarSync(),
                  ProfileStore.pendingLocalAvatarGeneration == generation,
                  currentUserID?.trimmingCharacters(in: .whitespacesAndNewlines) == storageID,
                  ProfileStore.ownAvatarAppliedVersion(for: storageID) == appliedAtStart else { return }
            // The picture this device already holds, published by this owner
            // from somewhere: an echo. Writing it would re-encode the file and
            // the private sync would send that on as a new image.
            if let local = ProfileStore.avatarImage(for: storageID), OwnAvatarSync.samePicture(local, image) {
                record()
                return
            }
            // A different picture replacing one this device holds is a real
            // change; filling an absent one needs no wait.
            if ProfileStore.avatarImage(for: storageID) != nil {
                guard hasSettled() else { return }
            }
            guard ProfileStore.applyAvatarFromBackend(image, for: storageID, ifUnchangedSince: generation, journalIsOn: syncIsOn) else { return }
            record()
            ownAvatarRevision &+= 1
            #endif
        }
    }

    /// Looks at the backend avatar again once a change this sync-on device is
    /// waiting on could have settled. One pending check at a time; a relaunch
    /// in between is covered by the stored first sighting.
    private func scheduleOwnAvatarRecheck(after seconds: TimeInterval) {
        #if DEBUG
        if UnitTestHost.isActive && Self.unitTestSuppressesPostSessionScheduling { return }
        #endif
        guard let bid = backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines), !bid.isEmpty else { return }
        ownAvatarRecheckTask?.cancel()
        ownAvatarRecheckTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64((seconds + 1) * 1_000_000_000))
            guard !Task.isCancelled, let self,
                  self.backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines) == bid,
                  BackendEnvironment.shared.isConnected, !LocalFactoryReset.isInProgress else { return }
            guard case .success(let row?) = await AccountDirectoryService.shared.fetchSelfRow(userID: bid),
                  self.backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines) == bid else { return }
            self.backendAvatarKey = row.avatarKey?.trimmingCharacters(in: .whitespacesAndNewlines)
            await self.syncOwnAvatarFromBackend(avatarKey: row.avatarKey, avatarVersion: row.avatarVersion)
        }
    }

    #if canImport(UIKit)
    /// Applies one read of the owner's row to the avatar storage work on
    /// record, and makes the deletions it allows. Only as that owner, Connected.
    func settleAvatarWork(owner: String, key: String?, version: String?) async {
        let uid = owner.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !uid.isEmpty, !LocalFactoryReset.isInProgress, BackendEnvironment.shared.isConnected,
              BackendConfig.isConfigured, hasSupabaseAccessToken,
              backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == uid else { return }
        await avatarLedger(for: uid).settle(rowExists: true, key: key, version: version, backend: avatarBackend)
    }
    #endif

    private func invalidateAvatarCaches(avatarKey: String) async {
        let trimmed = avatarKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let cacheKey = "avatars|\(trimmed)"
        await RemoteAvatarSignedURLCache.shared.invalidate(cacheKey)
        #if canImport(UIKit)
        RemoteAvatarImageCache.invalidate(cacheKey)
        #endif
    }


    // MARK: - Directory hydration (ProfileStore defaults)

    /// Releases the in-flight claim, but only if it is still ours.
    ///
    /// A cancelled task still runs its `defer`, and cancellation here is
    /// cooperative — the old task may not exit until after a NEW claim has been
    /// staked for a different identity. Clearing unconditionally would then
    /// release somebody else's claim and quietly stop the guard guarding, which
    /// is the failure mode that would look exactly like the guard not existing.
    private func releaseDirectoryHydrationClaim(_ userID: String) {
        if directoryHydrationInFlightUserID == userID {
            directoryHydrationInFlightUserID = nil
        }
    }

    /// Hydrate local ProfileStore values (discovery mode + account handle) from the backend account_directory row.
    /// This keeps Profile privacy UI consistent on fresh installs / new devices.
    private func scheduleDirectoryHydrationIfNeeded(reason: String) {
        #if DEBUG
        if UnitTestHost.isActive && Self.unitTestSuppressesPostSessionScheduling { return }   // C-98 test-only
        #endif
        // Delete Account v2: do not schedule hydration during/after factory reset or when backend not configured.
        guard !LocalFactoryReset.isInProgress else { return }
        guard BackendEnvironment.shared.isConnected else { return }
        guard BackendConfig.isConfigured else { return }
        guard self.currentUserID != nil else { return }

        guard let bid = backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines), !bid.isEmpty else { return }

        // RE-ENTRANCY GUARD. Hydration reads `account_privacy`, that read
        // preflights a session refresh, and a successful refresh schedules
        // hydration -- so hydration can re-enter its own scheduler. Cancelling
        // and restarting made that a spin; treating it as already-scheduled
        // makes it a no-op. This is a STRUCTURAL cut: it does not depend on
        // which session helper the privacy preflight happens to call, so
        // re-pointing that preflight cannot silently restore the loop.
        guard SessionRefreshPolicy.shouldBeginDirectoryHydration(
                inFlightUserID: directoryHydrationInFlightUserID,
                targetUserID: bid) else {
            #if DEBUG
            NSLog("[Auth] directory hydration already in flight user=%@ reason=%@", bid, reason)
            #endif
            return
        }

        if lastHydratedDirectoryUserID == bid {
            directoryHydrationTask?.cancel()
            directoryHydrationInFlightUserID = bid
            directoryHydrationTask = Task { [weak self] in
                guard let self else { return }
                defer { self.releaseDirectoryHydrationClaim(bid) }
                await self.syncPendingLocalAvatarToConnectedIfNeeded(reason: "\(reason)-alreadyHydrated")
                await self.publishLocalProfileSnapshotToDirectoryIfPossible(userID: bid, reason: "\(reason)-alreadyHydrated")
            }
            return
        }

        self.backendBootstrapState = .checking
        directoryHydrationTask?.cancel()
        directoryHydrationInFlightUserID = bid
        directoryHydrationTask = Task { [weak self] in
            guard let self else { return }
            defer { self.releaseDirectoryHydrationClaim(bid) }
            await self.syncPendingLocalAvatarToConnectedIfNeeded(reason: reason)
            await self.hydrateDirectoryStateFromBackend(userID: bid, reason: reason)
        }
    }

    /// F3. The ONE place `directoryRowAbsence` is written from a fetch result.
    ///
    /// The fetch's own scope must still be current in BOTH respects. A stale
    /// result is dropped entirely: it neither asserts an absence for an identity
    /// it does not describe, nor clears one that a newer identity established.
    func applyDirectoryRowAbsence(_ scope: DirectoryRowAbsence, absent: Bool) {
        let current = backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard current == scope.owner,
              DirectoryWriteCoordinator.shared.identityGeneration == scope.directoryGeneration
        else { return }
        directoryRowAbsence = absent ? scope : nil
    }

    private func hydrateDirectoryStateFromBackend(userID: String, reason: String) async {
        // If backend config is not available (e.g., after factory reset), do not attempt hydration.
        guard BackendConfig.isConfigured else {
            #if DEBUG
            NSLog("[Auth] directory hydration skipped user=%@ reason=%@ (BackendConfig not configured)", userID, reason)
            #endif
            return
        }

        // Skip during factory reset or when signed out; avoids mutating ProfileStore/Core Data after wipe.
        guard !LocalFactoryReset.isInProgress else {
            #if DEBUG
            NSLog("[Auth] directory hydration skipped user=%@ reason=%@ (factory reset in progress)", userID, reason)
            #endif
            return
        }
        guard self.backendUserID == userID else { return }

        // Avoid spamming on repeated refreshes.
        guard lastHydratedDirectoryUserID != userID else { return }

        // F3. CAPTURED BEFORE THE FETCH. The guard above runs before this
        // suspension, so re-reading afterwards would prove nothing: an A→B→A
        // transition across the fetch leaves `backendUserID` equal to A again.
        let absenceScope = DirectoryRowAbsence(
            owner: userID.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            directoryGeneration: DirectoryWriteCoordinator.shared.identityGeneration)

        let result = await AccountDirectoryService.shared.fetchSelfRow(userID: userID)
        switch result {
        case .failure(let error):
            // Offline/not-configured is not fatal — leave local defaults as-is.
            #if DEBUG
            NSLog("[Auth] directory hydration skipped user=%@ reason=%@ err=%@", userID, reason, String(describing: error))
            #endif
        case .success(let row):
            guard let row else {
                self.backendBootstrapState = .newAccount
                self.backendAvatarKey = nil
                // F3. Published only if the session that started the fetch is
                // still the current one.
                self.applyDirectoryRowAbsence(absenceScope, absent: true)
                // CP-3 ORDERING INVARIANT. The FIRST account_directory INSERT
                // happens here -- before binding, before purchase, before
                // AppSetUpView. CP-1's trigger refuses it when no account_privacy
                // row exists, and the failure branch below logs only under
                // #if DEBUG, so an unguarded attempt fails INVISIBLY and leaves a
                // Connected member with no directory row. Suppressing the publish
                // is the difference between a known incomplete setup and an
                // invisible one.
                guard await ensureAgeBandEstablished(reason: reason) else {
                    self.connectedSetupIncomplete = true
                    return
                }
                self.connectedSetupIncomplete = false
                // C-192: the promotion at the top of this hydration ran before
                // the row existed, so its key patch matched nothing and kept the
                // marker. Whichever write creates the row, here or elsewhere,
                // `directoryRowWasEvidenced` then attaches the photo.
                await publishLocalProfileSnapshotToDirectoryIfPossible(userID: userID, reason: reason)
                #if DEBUG
                NSLog("[Auth] directory hydration no-row user=%@ reason=%@", userID, reason)
                #endif
                return
            }

            // CP-3: hydrate discoverability from account_privacy, NOT from
            // account_directory.lookup_enabled, which CP-2 made a dead column.
            // The EFFECTIVE value is used, so the child-safety override is never
            // reimplemented on the client, where drift would fail permissive.
            if case .success(let privacy) = await AccountPrivacyService.fetchSelf(auth: self, reason: "hydrate") {
                ProfileStore.setDiscoveryModeRaw(privacy.lookupEffective ? 1 : 0, for: userID)
                self.accountPrivacyState = privacy
            } else {
                self.accountPrivacyState = nil
            }

            self.backendAvatarKey = row.avatarKey?.trimmingCharacters(in: .whitespacesAndNewlines)
            // P5-I / C-34 R2: follow a replacement made on another device.
            Task { await self.syncOwnAvatarFromBackend(avatarKey: row.avatarKey, avatarVersion: row.avatarVersion) }
            #if canImport(UIKit)
            // The first read of the row after launch: finish whatever avatar
            // storage work an earlier run left (an interrupted publication, a
            // delete that failed). Decided on this read; see `AvatarWorkLedger`.
            Task { await self.settleAvatarWork(owner: userID, key: row.avatarKey, version: row.avatarVersion) }
            #endif

            let viewContext = PersistenceController.shared.container.viewContext
            ProfileStore.hydrateMissingLocalIdentity(
                displayName: row.displayName,
                location: row.location,
                instruments: row.instruments,
                for: userID,
                in: viewContext
            )

            lastHydratedDirectoryUserID = userID
            self.backendBootstrapState = .existingAccount
            // F3. A STALE row-found must not clear a NEWER identity's absence
            // evidence — the same guard, in the other direction.
            self.applyDirectoryRowAbsence(absenceScope, absent: false)
            // An existing directory row is not blocked by CP-1's trigger (it
            // fires BEFORE INSERT only, and an upsert onto an existing row is an
            // update in effect), so publishing may proceed. The band is still
            // reconciled, because Apple owns ageing and may report a new range.
            _ = await ensureAgeBandEstablished(reason: reason)
            await publishLocalProfileSnapshotToDirectoryIfPossible(userID: userID, reason: reason)
            #if DEBUG
            NSLog("[Auth] directory hydration applied user=%@ reason=%@ lookup=%@",
                  userID, reason, row.lookupEnabled ? "1" : "0")
            #endif
        }
    }

    private func publishLocalProfileSnapshotToDirectoryIfPossible(userID: String, reason: String) async {
        // M7 local-first profile polish: entering Connected should publish the current
        // local profile snapshot once, so instruments/profile edits made in Études mode
        // become the Connected public account copy without requiring a dummy Profile edit.
        guard BackendEnvironment.shared.isConnected else { return }
        guard BackendConfig.isConfigured else { return }
        guard hasSupabaseAccessToken else { return }
        guard backendUserID == userID else { return }

        let viewContext = PersistenceController.shared.container.viewContext
        var localDisplayName = ""
        var localInstruments: [String] = []

        // C-20 — read directly, NOT inside `viewContext.performAndWait`. This
        // method runs on the main actor and `viewContext` is the main-queue
        // context, so `performAndWait` only ran the block inline here; its
        // `@Sendable` block made every main-actor reference inside it a Swift 6
        // isolation error. Behaviour is identical.
        let profileRequest: NSFetchRequest<Profile> = Profile.fetchRequest()
        profileRequest.fetchLimit = 1
        if let profile = try? viewContext.fetch(profileRequest).first {
            localDisplayName = (profile.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        }

        let userInstruments = (try? PersistenceController.shared.fetchUserInstruments(includeHidden: true, in: viewContext)) ?? []
        let visibleLocalInstruments = userInstruments
            .filter { $0.isVisibleOnProfile }
            .compactMap { $0.displayName?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if userInstruments.isEmpty {
            let instrumentRequest: NSFetchRequest<Instrument> = Instrument.fetchRequest()
            instrumentRequest.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
            let instruments = (try? viewContext.fetch(instrumentRequest)) ?? []
            localInstruments = instruments
                .compactMap { $0.name?.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        } else {
            localInstruments = visibleLocalInstruments
        }

        let displayNameToPublish = localDisplayName.isEmpty
            ? (displayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            : localDisplayName
        guard !displayNameToPublish.isEmpty else { return }

        // C-193: the choice between the two keys lives in `ProfileStore`, with
        // the rule that keeps it from publishing an older value.
        let locationToPublish = ProfileStore.locationForBackgroundPublish(for: userID)
        let locationOrNil: String? = locationToPublish.isEmpty ? nil : locationToPublish

        let instrumentsToPublish = localInstruments
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }

        let outcome = await AccountDirectoryService.shared.upsertSelfRow(
            userID: userID,
            displayName: displayNameToPublish,
            location: locationOrNil,
            instruments: instrumentsToPublish
        )

        // C-70. This is the BACKGROUND snapshot publish and it has no UI of its
        // own, so a non-success is logged and nothing else -- deliberately
        // unchanged. What DID change is that "success" now means the server
        // returned this owner's row carrying the values that were sent, rather
        // than merely that the request did not throw.
        switch outcome.outcome {
        case .applied:
            #if DEBUG
            NSLog("[Auth] published local profile snapshot user=%@ reason=%@ instruments=%d", userID, reason, instrumentsToPublish.count)
            #endif
        default:
            #if DEBUG
            NSLog("[Auth] local profile snapshot publish unconfirmed user=%@ reason=%@ outcome=%@", userID, reason, String(describing: outcome))
            #endif
        }
    }


    // MARK: - Session liveness

    private var sessionRefreshInFlight: Task<Bool, Never>?

    /// Ensures the Supabase session is valid for connected-mode network calls.
    /// - Returns: true if a valid bearer token is available after the check.
    func ensureValidSession(reason: String, force: Bool = false) async -> Bool {
        // Delete Account v2: suppress auth/identity work during a local factory reset.
        guard !LocalFactoryReset.isInProgress else {
            #if DEBUG
            NSLog("[Auth] %@ skipped (factory reset in progress) reason=%@", #function, reason)
            #endif
            return false
        }

        // Only meaningful in Connected mode.
        guard BackendEnvironment.shared.isConnected else {
            return self.isSignedIn
        }

        // If the user is not locally signed in, nothing to refresh.
        guard self.currentUserID != nil else {
            return false
        }

        // If a sign-in is currently in-flight, do not attempt a refresh.
        // This avoids racing foreground/launch liveness refresh against the initial Supabase sign-in.
        guard !self.isSigningIn else {
            #if DEBUG
            NSLog("[Auth] ensureValidSession: sign-in in flight; skipping refresh. reason=%@", reason)
            #endif
            return false
        }

        // If backend isn't configured, collapse state (prevents zombie UI in Connected builds).
        // WITHDRAWAL, NOT SIGN-OUT: an unconfigured backend is not something the
        // user asked for, and `signOut()` would additionally destroy the
        // per-user attachment title mappings. Same rule as the refresh path.
        guard BackendConfig.isConfigured else {
            #if DEBUG
            NSLog("[Auth] ensureValidSession: BackendConfig not configured; withdrawing identity. reason=%@", reason)
            #endif
            await MainActor.run { self.clearConnectedIdentity(reason: "session-backend-unconfigured") }
            return false
        }

        // Coalesce concurrent refresh attempts.
        // A forced refresh must not be answered by an in-flight coalesced one:
        // that attempt may have begun before the token was rejected, so its
        // success would not clear the challenge.
        if !force, let existing = sessionRefreshInFlight {
            #if DEBUG
            unitTestReachSlot(.coalesced(reason))
            #endif
            return await existing.value
        }

        let task = Task<Bool, Never> { [weak self] in
            guard let self else { return false }
            return await self.refreshSupabaseSession(reason: reason, force: force)
        }
        sessionRefreshInFlight = task
        #if DEBUG
        unitTestReachSlot(.startedNew(reason))
        #endif
        let ok = await task.value
        #if DEBUG
        unitTestReachSlot(.finished(reason))
        #endif
        // C-98 — release only a slot this caller still owns. A forced refresh can
        // replace the slot while this task is in flight; clearing it unconditionally
        // let a later caller start another refresh instead of joining the newer one.
        if sessionRefreshInFlight == task { sessionRefreshInFlight = nil }
        return ok
    }

// `isOfflineOrTransientNetworkError` MOVED to SessionRefreshPolicy.swift, unchanged,
// so the `ignore` disposition is testable with a real URLError.

    /// Refreshes the stored Supabase session, and is the ONLY place a refresh
    /// token is spent.
    ///
    /// **IT USED TO ROTATE UNCONDITIONALLY, AND THAT CLOSED A FEEDBACK LOOP.**
    /// A successful refresh schedules directory hydration; CP-3 made hydration
    /// read `account_privacy`; that read preflights through
    /// `ensureValidBackendSession`, which lands back here. Measured on Device A
    /// on 2026-09-07: **34 rotations in 20.5 seconds**. The `shouldRefresh`
    /// gate below starves it — a re-entrant pass finds a valid token and
    /// rotates nothing — and `scheduleDirectoryHydrationIfNeeded`'s
    /// in-flight guard cuts the cycle's edge outright.
    private func refreshSupabaseSession(reason: String, force: Bool = false) async -> Bool {
        // Delete Account v2: suppress refresh during a local factory reset.
        guard !LocalFactoryReset.isInProgress else {
            #if DEBUG
            NSLog("[Auth] refreshSupabaseSession skipped (factory reset in progress) reason=%@", reason)
            #endif
            return false
        }

        #if canImport(Supabase)
        guard let refreshToken = Keychain.get(Self.supabaseRefreshTokenKeychainKey), !refreshToken.isEmpty else {
            if self.isSigningIn {
                #if DEBUG
                NSLog("[Auth] refreshSupabaseSession: missing refresh token while sign-in in flight; withdrawing nothing. reason=%@", reason)
                #endif
                return false
            }
            #if DEBUG
            NSLog("[Auth] refreshSupabaseSession: missing refresh token; withdrawing identity. reason=%@", reason)
            #endif
            await MainActor.run { self.clearConnectedIdentity(reason: "refresh-missing-token") }
            return false
        }

        // (A) DO NOT SPEND A TOKEN THAT DOES NOT NEED SPENDING.
        // A still-valid access token is a valid session; rotating it buys
        // nothing and, re-entrantly, cost 34 rotations in 20.5s. This path
        // deliberately schedules NO hydration: nothing changed, so there is
        // nothing new to hydrate from, and scheduling here would re-form the
        // loop without the rotation.
        let heldAccessToken = Keychain.get(Self.supabaseAccessTokenKeychainKey)
        if !force,
           !SessionRefreshPolicy.shouldRefresh(
                accessTokenExpiry: SessionRefreshPolicy.accessTokenExpiry(heldAccessToken),
                now: Date()),
           let heldAccessToken, !heldAccessToken.isEmpty {
            // The bearer may be unset on a cold launch even though the token is
            // good, so apply it before reporting the session usable.
            NetworkManager.shared.setBearerToken(heldAccessToken)

            // A USABLE SESSION SCHEDULES HYDRATION EVEN WHEN NOTHING ROTATED.
            //
            // The first version of this gate returned here without scheduling,
            // on the reasoning that "nothing changed". Measured wrong on Device
            // A on 2026-09-07: a member who signs in while unentitled and
            // subscribes later, without re-authenticating, holds a valid token
            // throughout -- so nothing rotates, nothing schedules, and no
            // directory row is ever published until the token ages out.
            // Eligibility changed even though the token did not, and no token
            // event reports that.
            //
            // Safe only because of the re-entrancy guard, which turns the
            // hydration-preflight's re-entry into a no-op rather than a spin.
            if SessionRefreshPolicy.schedulesDirectoryHydration(after: .alreadyValid) {
                await MainActor.run {
                    self.scheduleDirectoryHydrationIfNeeded(reason: "\(reason)-alreadyValid")
                }
            }

            #if DEBUG
            NSLog("[Auth] refreshSupabaseSession: access token still valid; no rotation. reason=%@", reason)
            #endif
            return true
        }

        guard let url = BackendConfig.apiBaseURL, let key = BackendConfig.apiToken else {
            #if DEBUG
            NSLog("[Auth] refreshSupabaseSession: BackendConfig missing URL/key; withdrawing identity. reason=%@", reason)
            #endif
            await MainActor.run { self.clearConnectedIdentity(reason: "refresh-backend-unconfigured") }
            return false
        }

        do {
            let supabase = SupabaseClient(supabaseURL: url, supabaseKey: key)
            let session = try await supabase.auth.refreshSession(refreshToken: refreshToken)

            let accessToken = session.accessToken
            let newRefresh = session.refreshToken
            let supaUserID = session.user.id.uuidString

            // C-98 — COMMIT ONLY IF THE TOKEN WE PRESENTED IS STILL THE PERSISTED ONE.
            // The await above is a window: a sign-out, an identity withdrawal, a newer
            // sign-in or a forced refresh can all replace or delete the persisted token
            // while this response is in flight. Writing regardless resurrected tokens,
            // the bearer and the backend user id after sign-out, and overwrote a newer
            // session. The check and every write below run in ONE main-actor segment,
            // with no suspension between them. A discarded result writes and schedules
            // nothing; it reports only whether the session that replaced it is usable.
            // A guard against persisted-token change, not proof that every lifecycle
            // transition changes the token.
            let persistedRefreshToken = Keychain.get(Self.supabaseRefreshTokenKeychainKey)
            guard persistedRefreshToken == refreshToken else {
                #if DEBUG
                NSLog("[Auth] refreshSupabaseSession: presented token no longer current; discarding result. reason=%@", reason)
                #endif
                return self.changedSessionIsUsable(presentedRefreshToken: refreshToken,
                                                   persistedRefreshToken: persistedRefreshToken,
                                                   persistedAccessToken: Keychain.get(Self.supabaseAccessTokenKeychainKey),
                                                   now: Date())
            }

            Keychain.set(accessToken, for: Self.supabaseAccessTokenKeychainKey)
            Keychain.set(newRefresh, for: Self.supabaseRefreshTokenKeychainKey)
            UserDefaults.standard.set(supaUserID, forKey: Self.supabaseUserIDDefaultsKey)
            UserDefaults.standard.set(supaUserID, forKey: Self.backendUserDefaultsKey)

            NetworkManager.shared.setBearerToken(accessToken)

            self.backendUserID = supaUserID
            self.backendAvatarKey = nil
            self.scheduleDirectoryHydrationIfNeeded(reason: "refreshSupabaseSession")

            #if DEBUG
            NSLog("[Auth] refreshSupabaseSession OK user=%@ reason=%@", supaUserID, reason)
            #endif
            return true
        } catch {
            #if DEBUG
            NSLog("[Auth] refreshSupabaseSession FAILED: %@ reason=%@", String(describing: error), reason)
            #endif

            // (B) A FAILED REFRESH IS A FOUR-WAY DISPOSITION, NOT A BOOLEAN.
            // The boolean is what forced the false choice between "carry on"
            // and "destroy everything". Reconciliation evidence is re-read
            // HERE, after the failure, because a concurrent refresh that won
            // the race will have replaced the token we presented.
            let persistedRefreshToken = Keychain.get(Self.supabaseRefreshTokenKeychainKey)
            let persistedAccessToken = Keychain.get(Self.supabaseAccessTokenKeychainKey)
            let now = Date()
            let reconciliation = SessionRefreshPolicy.SessionReconciliation(
                attemptedRefreshToken: refreshToken,
                persistedRefreshToken: persistedRefreshToken,
                persistedAccessTokenExpiry: SessionRefreshPolicy.accessTokenExpiry(persistedAccessToken),
                now: now)

            // C-98 — A FAILURE MAY ONLY WITHDRAW THE SESSION IT PRESENTED. If the persisted
            // token changed while this request was in flight, that newer state is not this
            // refresh's to delete; report only whether it is usable (the reconciliation's
            // own skew-0 rule, for a locally signed-in identity).
            let presentedTokenIsCurrent = persistedRefreshToken == refreshToken
            let changedSessionIsUsable = self.changedSessionIsUsable(presentedRefreshToken: refreshToken,
                                                                     persistedRefreshToken: persistedRefreshToken,
                                                                     persistedAccessToken: persistedAccessToken,
                                                                     now: now)

            switch SessionRefreshPolicy.refreshFailureDisposition(error, reconciliation: reconciliation) {
            case .ignore:
                // Offline / transient transport. Withdraw nothing. Unchanged.
                #if DEBUG
                NSLog("[Auth] refreshSupabaseSession: offline/transient failure; withdrawing nothing. reason=%@", reason)
                #endif
                return false

            case .recoverWithNewerSession:
                // Our token was superseded and a newer usable session is
                // actually present — the race was lost, not the credential.
                // C-98: adopted only while a locally signed-in identity holds it.
                guard changedSessionIsUsable, let recovered = persistedAccessToken, !recovered.isEmpty else {
                    #if DEBUG
                    NSLog("[Auth] refreshSupabaseSession: superseded token, but no signed-in usable session to adopt. reason=%@", reason)
                    #endif
                    return false
                }
                NetworkManager.shared.setBearerToken(recovered)
                // Same rule as the early return: a usable session schedules.
                if SessionRefreshPolicy.schedulesDirectoryHydration(after: .recoveredNewerSession) {
                    self.scheduleDirectoryHydrationIfNeeded(reason: "\(reason)-recovered")
                }
                #if DEBUG
                NSLog("[Auth] refreshSupabaseSession: superseded token; adopted newer session. reason=%@", reason)
                #endif
                return true

            case .withdrawIdentity:
                // Could not confirm authentication and found nothing newer.
                // NOT `signOut()` — see clearConnectedIdentity's own rule.
                guard presentedTokenIsCurrent else {
                    #if DEBUG
                    NSLog("[Auth] refreshSupabaseSession: unconfirmed, but the persisted session changed; withdrawing nothing. reason=%@", reason)
                    #endif
                    return changedSessionIsUsable
                }
                #if DEBUG
                NSLog("[Auth] refreshSupabaseSession: unconfirmed session; withdrawing identity. reason=%@", reason)
                #endif
                self.clearConnectedIdentity(reason: "refresh-unconfirmed")
                return false

            case .terminal:
                guard presentedTokenIsCurrent else {
                    #if DEBUG
                    NSLog("[Auth] refreshSupabaseSession: terminal, but the persisted session changed; withdrawing nothing. reason=%@", reason)
                    #endif
                    return changedSessionIsUsable
                }
                #if DEBUG
                NSLog("[Auth] refreshSupabaseSession: terminal credential failure; withdrawing identity. reason=%@", reason)
                #endif
                self.clearConnectedIdentity(reason: "refresh-terminal")
                return false
            }
        }
        #else
        // If Supabase is not linked we cannot refresh. Withdraw the identity to
        // avoid zombie UI — but withdraw it, never erase content.
        #if DEBUG
        NSLog("[Auth] refreshSupabaseSession: Supabase module missing; withdrawing identity. reason=%@", reason)
        #endif
        await MainActor.run { self.clearConnectedIdentity(reason: "refresh-supabase-missing") }
        return false
        #endif
    }


    /// C-98 — whether a session that REPLACED the refresh token a refresh presented is
    /// usable now: a locally signed-in identity, non-empty persisted tokens, and the
    /// reconciliation's own positive-evidence rule (changed token, unexpired at skew 0).
    /// Deliberately NOT the preflight's 60 s skew: a session valid for 30 s is usable.
    private func changedSessionIsUsable(presentedRefreshToken: String,
                                        persistedRefreshToken: String?,
                                        persistedAccessToken: String?,
                                        now: Date) -> Bool {
        guard self.currentUserID != nil else { return false }
        guard let persistedAccessToken, !persistedAccessToken.isEmpty else { return false }
        return SessionRefreshPolicy.SessionReconciliation(
            attemptedRefreshToken: presentedRefreshToken,
            persistedRefreshToken: persistedRefreshToken,
            persistedAccessTokenExpiry: SessionRefreshPolicy.accessTokenExpiry(persistedAccessToken),
            now: now).hasNewerUsableSession
    }

    /// Refreshes the stored Connected session **independently of the current app
    /// mode**, and does nothing else.
    ///
    /// F6 — WHY THIS EXISTS UNDER THIS NAME.
    ///
    /// `ensureValidSession` is gated on `BackendEnvironment.shared.isConnected`
    /// and returns early in Solo. That is right for its callers — feed refresh,
    /// queue flush — and **wrong for membership attestation**, whose settled
    /// invariant is `(locally entitled ∧ hasConnectedIdentity)` and which must
    /// therefore be able to run while the visible experience is Solo.
    ///
    /// **The behaviour was already available and only under a misleading name.**
    /// `ensureValidSessionForConnectedAccountCleanup` is mode-independent, but it
    /// names a *caller's motive* rather than what the function does — which is
    /// precisely the defect C-25 was filed for, and reusing it for attestation
    /// would have re-committed it. This is that body, named for its behaviour;
    /// the cleanup function is now a thin alias over it, so the two are provably
    /// identical rather than similar.
    ///
    /// **IT IS NOT AUTHORITY AND IT DESTROYS NOTHING.** An unconfigured backend
    /// returns `false` here; it deliberately does **not** sign the user out, which
    /// `ensureValidSession` does. A liveness helper that can revoke a session is
    /// the wrong shape for a path that runs on every foreground.
    ///
    /// **C-70 — `force` DEFAULTS TO `false`, so every existing caller is unchanged.**
    /// A forced refresh is needed on exactly one path: a 401 on owner profile
    /// maintenance while the app is in Solo. The server has just refused the
    /// token, and a token can be refused while still unexpired by our clock, so
    /// the expiry gate would otherwise rotate nothing and hand the retry the very
    /// token that was refused. This mirrors `ensureValidSession(reason:force:)`
    /// exactly — including that a forced refresh must NOT be answered by an
    /// in-flight coalesced one, which may have started before the refusal.
    ///
    /// **It is NOT the global `onAuthChallenge` callback**, which is unchanged and
    /// remains `ensureValidSession(reason:force:true)`.
    func ensureValidBackendSession(reason: String, force: Bool = false) async -> Bool {
        guard !LocalFactoryReset.isInProgress else {
            #if DEBUG
            NSLog("[Auth] %@ skipped (factory reset in progress) reason=%@", #function, reason)
            #endif
            return false
        }

        guard self.currentUserID != nil else {
            return false
        }

        guard !self.isSigningIn else {
            #if DEBUG
            NSLog("[Auth] backend session refresh skipped: sign-in in flight. reason=%@", reason)
            #endif
            return false
        }

        guard BackendConfig.isConfigured else {
            #if DEBUG
            NSLog("[Auth] backend session refresh skipped: BackendConfig not configured. reason=%@", reason)
            #endif
            return false
        }

        // C-70. A forced refresh must not be answered by an in-flight coalesced
        // one: that refresh may have begun BEFORE the server refused the token,
        // so joining it would return the refused token and guarantee a second
        // 401. Same rule as `ensureValidSession`.
        if !force, let existing = sessionRefreshInFlight {
            #if DEBUG
            unitTestReachSlot(.coalesced(reason))
            #endif
            return await existing.value
        }

        let task = Task<Bool, Never> { [weak self] in
            guard let self else { return false }
            return await self.refreshSupabaseSession(reason: reason, force: force)
        }
        sessionRefreshInFlight = task
        #if DEBUG
        unitTestReachSlot(.startedNew(reason))
        #endif
        let ok = await task.value
        #if DEBUG
        unitTestReachSlot(.finished(reason))
        #endif
        // C-98 — release only a slot this caller still owns. A forced refresh can
        // replace the slot while this task is in flight; clearing it unconditionally
        // let a later caller start another refresh instead of joining the newer one.
        if sessionRefreshInFlight == task { sessionRefreshInFlight = nil }
        return ok
    }

    /// Ensures the authenticated Supabase session is valid for a Connected account lifecycle operation,
    /// even after the visible app experience has already returned to local Études.
    ///
    /// **A THIN ALIAS SINCE U5e, and deliberately not deleted.** Its call sites are
    /// the account-deletion and revocation paths, whose reasoning in
    /// `AccountDeletionTransaction` and C-44/C-45 refers to it by this name.
    /// Delegating rather than renaming keeps that reasoning findable and makes the
    /// behaviour provably unchanged.
    func ensureValidSessionForConnectedAccountCleanup(reason: String) async -> Bool {
        await ensureValidBackendSession(reason: reason)
    }

    /// Clears Connected authentication and backend identity, and nothing else.
    /// Device-local Études content, profile fields and attachment metadata remain
    /// untouched. This is authentication-state withdrawal, not erasure.
    ///
    /// C-114. **The Apple user ID is KEPT.** It is also the local journal's owner
    /// key (sessions, Lists, threads, instruments), so deleting it here hid the
    /// whole journal after any withdrawal (Device B, 2026-10-16). Without the
    /// Supabase session `hasConnectedIdentity` is false, so the app is Solo; only
    /// Erase All and Delete Account (`signOut()` inside `LocalFactoryReset`) drop
    /// the local owner. Leave Connected, the person's own choice, comes here too.
    ///
    /// RENAMED 2026-08-13 (closes C-25). It was
    /// `clearConnectedIdentityAfterMembershipExpiry`, which named a caller's motive
    /// rather than what the function does — and it has just acquired a caller whose
    /// motive is not membership expiry at all.
    ///
    /// **PREFER THIS OVER `signOut()` FOR ANY NON-USER-INITIATED WITHDRAWAL.**
    /// The two are identical except that `signOut()` additionally removes the
    /// per-user attachment *title* mappings (`:880-883`). Those titles are content
    /// the user typed, so destroying them in response to an external signal —
    /// Apple revoking a credential, a server-side expiry — would be silent data
    /// loss the user never asked for. `signOut()` remains correct only inside
    /// `LocalFactoryReset`, where everything is going anyway (C-114).
    ///
    /// C-1 still holds and is unchanged in substance: **no client-side entitlement
    /// path may reach this.** The client governs access only, and a negative
    /// StoreKit read is not authority to destroy a session. It is no longer
    /// uncalled — C-45's credential-state monitor calls it on `.revoked` /
    /// `.notFound`, which is an authoritative signal from Apple about the
    /// credential itself, not an inference from entitlement. Phase 3's
    /// server-authoritative expiry flow will be its second caller.
    func clearConnectedIdentity(reason: String) {
        #if DEBUG
        NSLog("[Auth] clearConnectedIdentity reason=%@", reason)
        #endif
        // P6-I-02. The identity beneath the queue has changed, so a flush already
        // running must not acknowledge anything against the previous one. The
        // queue's CONTENTS are deliberately retained: a withdrawal is owed to the
        // member and must survive signing out and back in.
        SessionSyncQueue.shared.noteIdentityChanged(reason: "clearConnectedIdentity:\(reason)")
        // C-27: leaving Connected is not leaving Études, so the local profile keeps the
        // location this identity presented. View-independent; `ProfileView` does the same
        // when mounted, and still runs afterwards. Never during a factory reset.
        if !LocalFactoryReset.isInProgress { ProfileStore.carryPresentedLocationToLocal(from: backendUserID) }

        directoryHydrationTask?.cancel()
        directoryHydrationTask = nil
        directoryHydrationInFlightUserID = nil
        lastHydratedDirectoryUserID = nil

        Keychain.delete(Self.supabaseAccessTokenKeychainKey)
        Keychain.delete(Self.supabaseRefreshTokenKeychainKey)
        UserDefaults.standard.removeObject(forKey: Self.supabaseUserIDDefaultsKey)
        UserDefaults.standard.removeObject(forKey: Self.backendUserDefaultsKey)
        NetworkManager.shared.clearBearerToken()

        self.backendUserID = nil
        self.backendAvatarKey = nil
        self.isSigningIn = false
        self.backendBootstrapState = .unknown
        self.directoryRowAbsence = nil
    }

    // Configure SwiftUI Sign in with Apple button
    func configure(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = Self.randomNonceString()
        currentNonce = nonce
        request.requestedScopes = [.fullName, .email]
        request.nonce = Self.sha256(nonce)
    }

    // Handle SwiftUI button completion
    func handle(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .failure:
            return
        case .success(let authorization):
            // Ensure we publish on MainActor (UI updates)
            Task { @MainActor in
                self.process(authorization)
            }
        }
    }

    /// C-114. Profile's Leave Connected: the person's own choice, but still only
    /// a withdrawal. The journal stays, and signing in again restores Connected.
    func leaveConnected() {
        clearConnectedIdentity(reason: "leaveConnected")
    }

    /// Drops the local owner as well as the Connected identity. C-114: ONLY for
    /// `LocalFactoryReset`, where the journal is going too. Anything else that
    /// called this would hide the member's journal.
    /// Private sync. A copied or imported journal carries the owner key its
    /// sessions were written under, and the Keychain (where that key lives) is
    /// not part of a container copy or a sync. Adopt it so the journal filter
    /// shows those sessions. This sets the key and nothing else: no Supabase
    /// session, no backend id, no re-owning of ownerless sessions, so
    /// `hasConnectedIdentity` stays false and no Connected service starts.
    func adoptOwnerForSyncTest(_ userID: String) {
        guard Keychain.get("appleUserID") == nil else { return }
        Keychain.set(userID, for: "appleUserID")
        self.currentUserID = userID
        PersistenceController.shared.currentUserID = userID
        Logger(subsystem: "com.samueldixon.motivo.synctest", category: "JournalSync")
            .notice("Adopted local owner key from the journal (Solo; no Connected services)")
    }

    /// Stage H: the private sync wrote or removed the avatar files; the screens
    /// key their redraw on this revision (as a Connected replacement does).
    func noteAvatarChangedBySync() { ownAvatarRevision &+= 1 }

    #if DEBUG
    /// Test-only: whether the private sync counts as on, where a test cannot
    /// turn the real one on.
    var syncIsOnOverrideForTesting: Bool?
    #endif

    #if DEBUG
    /// Test-only: stands in for this identity's completed first directory
    /// hydration, which needs a backend to answer.
    func markDirectoryHydratedForTesting() { lastHydratedDirectoryUserID = backendUserID }
    #endif

    /// The server has just returned this owner's directory row for a profile
    /// write (`AccountDirectoryService.ownRowAppliedNotification`). A photo
    /// still waiting is attached now: at a first join it was uploaded before
    /// any row existed, and the row may have been created by the hydration,
    /// the Profile screen or set-up.
    func directoryRowWasEvidenced(owner: String?) async {
        guard let owner, !owner.isEmpty,
              owner == backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              ProfileStore.hasPendingLocalAvatarSync() else { return }
        await syncPendingLocalAvatarToConnectedIfNeeded(reason: "directory-row-evidenced", afterFirstRow: true)
    }

    /// C-192 (policy, 2026-11-11): Études has one shared profile. A profile
    /// change the private sync applied on this device (made on any of the
    /// owner's devices, a Solo one included) is published to the SAME owner's
    /// Connected profile: the avatar through the pending-marker promotion, the
    /// name, location and instruments through the background snapshot.
    ///
    /// Nothing here gives a device an identity. Every gate below and inside the
    /// two calls is the existing one (Connected mode, configured backend, a
    /// held token, this backend user), so a Solo device does nothing at all.
    ///
    /// No loop: neither call writes the profile stores the sync scans (an
    /// imported avatar is uploaded from the file as it arrived, and the two
    /// location keys already agree), and a publication read back from the
    /// backend is recognised as an echo and written nowhere (`OwnAvatarSync`).
    func publishProfileAppliedBySync() async {
        guard !LocalFactoryReset.isInProgress else { return }
        guard BackendEnvironment.shared.isConnected, BackendConfig.isConfigured, hasSupabaseAccessToken else { return }
        guard let bid = backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines), !bid.isEmpty else { return }
        // A hydration already running reads the stores the import just wrote
        // only if it had not reached them yet, so let it finish and publish
        // again under the same claim the scheduler uses. The claim also makes
        // the publish's own session preflight a no-op instead of a second pass.
        await directoryHydrationTask?.value
        guard backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines) == bid else { return }
        // Before this identity's first hydration (a launch whose catch-up
        // import lands first), the hydration does both steps itself, in the
        // order the first directory INSERT needs (CP-3: the age band first).
        // Publishing here instead would also hold the claim it has to take.
        guard lastHydratedDirectoryUserID == bid else {
            scheduleDirectoryHydrationIfNeeded(reason: "sync-import")
            return
        }
        guard SessionRefreshPolicy.shouldBeginDirectoryHydration(inFlightUserID: directoryHydrationInFlightUserID,
                                                                 targetUserID: bid) else { return }
        directoryHydrationInFlightUserID = bid
        defer { releaseDirectoryHydrationClaim(bid) }
        await syncPendingLocalAvatarToConnectedIfNeeded(reason: "sync-import")
        await publishLocalProfileSnapshotToDirectoryIfPossible(userID: bid, reason: "sync-import")
    }

    /// Sync Test diagnostics only (the DEBUG screen). The Keychain outlives an
    /// uninstall, so a fresh Sync Test install would otherwise start with the
    /// previous trial's owner. Refused while a Connected identity is held.
    @discardableResult
    func clearOwnerForSyncTest() -> Bool {
        guard !hasConnectedIdentity else { return false }
        Keychain.delete("appleUserID")
        self.currentUserID = nil
        PersistenceController.shared.currentUserID = nil
        return true
    }

    func signOut() {
        // P6-I-02. See `clearConnectedIdentity`. Queue retained, acknowledgements
        // from the previous identity voided.
        SessionSyncQueue.shared.noteIdentityChanged(reason: "signOut")
        // Cancel any in-flight hydration so it can't write into stores after sign-out/reset.
        // C-27: leaving Connected is not leaving Études, so the local profile keeps the
        // location this identity presented. View-independent; `ProfileView` does the same
        // when mounted, and still runs afterwards. Never during a factory reset.
        if !LocalFactoryReset.isInProgress { ProfileStore.carryPresentedLocationToLocal(from: backendUserID) }

        directoryHydrationTask?.cancel()
        directoryHydrationTask = nil
        directoryHydrationInFlightUserID = nil
        lastHydratedDirectoryUserID = nil

        // C-47 — attachment titles are NOT removed here. They describe local
        // Journal attachments, and leaving Connected is not leaving Études.
        // `LocalFactoryReset` still removes them, because that is the member
        // asking for everything to go.

        Keychain.delete("appleUserID")
        Keychain.delete("displayName")

        // Step 7: clear Supabase session (dev-only)
        Keychain.delete(Self.supabaseAccessTokenKeychainKey)
        Keychain.delete(Self.supabaseRefreshTokenKeychainKey)
        UserDefaults.standard.removeObject(forKey: Self.supabaseUserIDDefaultsKey)
        NetworkManager.shared.clearBearerToken()

        UserDefaults.standard.removeObject(forKey: Self.backendUserDefaultsKey)

        self.currentUserID = nil
        self.displayName = nil
        self.backendUserID = nil
        self.backendAvatarKey = nil
        self.isSigningIn = false
        self.backendBootstrapState = .unknown
        self.directoryRowAbsence = nil
    }

    // MARK: - Internal processing

    private func process(_ authorization: ASAuthorization) {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else { return }

        // Persist stable Apple user ID (always present)
        let userID = credential.user

        guard applyLocalSignIn(userID: userID) else { return }

        // Apple only provides fullName on the very first authorization.
        // On subsequent sign-ins it's usually nil — handle safely without force unwraps.
        if let fullName = credential.fullName {
            let given = fullName.givenName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let family = fullName.familyName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let name = [given, family].filter { !$0.isEmpty }.joined(separator: " ")
            if !name.isEmpty {
                Keychain.set(name, for: "displayName")
                self.displayName = name
            } else if let existing = Keychain.get("displayName") {
                self.displayName = existing
            }
        } else {
            self.displayName = Keychain.get("displayName")
        }

        // Step 7: If backend config is present, bridge Apple → Supabase Auth (native idToken flow).
        if BackendConfig.isConfigured {
            self.isSigningIn = true
            Task {
                await self.signInToSupabaseIfPossible(credential: credential)
            }
        }

        // Step 5 fallback: Backend identity handshake (local stub): performed only if we don't already have a backendUserID.
        ensureBackendIdentityIfNeeded(for: userID)

        // C-24: signal completion here — the same point at which `currentUserID`
        // is assigned above — so observers no longer depend on that value having
        // changed. Deliberately not deferred to the Supabase exchange: a failed
        // exchange already unwinds the sign-in navigation today, and narrowing
        // that is a separate decision.
        noteSignInCompleted()
    }

    /// The local half of a sign-in, before any Apple name or backend work. False
    /// when C-114 refuses, in which case nothing is changed.
    @discardableResult
    func applyLocalSignIn(userID: String) -> Bool {
        // C-114. The kept local owner is another Apple Account's, and its journal
        // is still here: refuse, so one person's journal is never claimed by (and
        // shared under) someone else's Connected account. Nothing is changed.
        let storedOwner = Keychain.get("appleUserID")
        if Self.refusesSignIn(storedOwner: storedOwner, incoming: userID,
                              storedOwnerHasLocalJournal: storedOwner.map(Self.hasLocalJournal(ownedBy:)) ?? false) {
            Logger(subsystem: "com.sdsongs.etudes", category: "auth")
                .notice("signIn refused: journal belongs to another Apple Account")
            signInRefusal = Self.anotherAccountRefusalMessage
            return false
        }
        signInRefusal = nil

        Keychain.set(userID, for: "appleUserID")
        self.currentUserID = userID

        // First Connected activation: retain the existing device-local Études journal
        // by adopting only ownerless local sessions into this authenticated identity.
        PersistenceController.shared.currentUserID = userID
        PersistenceController.shared.adoptOwnerlessLocalSessionsIfNeeded(for: userID)
        // C-116. Lists, list settings, ensembles, tint maps and saves made before
        // the first sign-in are looked up under "no owner" scopes; move them with
        // the owner, once, never overwriting (mirror of C-114's kept owner).
        for note in LocalOwnerStoreMigration.mergeNoOwnerStoresIfNeeded(into: userID) {
            Logger(subsystem: "com.sdsongs.etudes", category: "auth").notice("C-116 \(note, privacy: .public)")
        }
        EnsembleStore.shared.load()
        return true
    }

    /// C-114. Shown on the sign-in sheet when `process` refuses.
    @Published var signInRefusal: String?

    static let anotherAccountRefusalMessage = "This device’s journal belongs to a different Apple Account. To use Connected, sign in with that Apple Account in Settings, or erase this device’s Études data first."

    /// PURE. C-114. A different Apple Account may sign in only when the kept
    /// owner has no journal here (for example after a reinstall, where the
    /// Keychain outlives the app's data).
    nonisolated static func refusesSignIn(storedOwner: String?, incoming: String,
                                          storedOwnerHasLocalJournal: Bool) -> Bool {
        let stored = storedOwner?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !stored.isEmpty, stored != incoming else { return false }
        return storedOwnerHasLocalJournal
    }

    /// Any session or saved List owned by `owner` on this device.
    static func hasLocalJournal(ownedBy owner: String) -> Bool {
        let request = NSFetchRequest<NSManagedObject>(entityName: "Session")
        request.predicate = NSPredicate(format: "ownerUserID == %@", owner)
        request.fetchLimit = 1
        let sessions = (try? PersistenceController.shared.container.viewContext.count(for: request)) ?? 0
        if sessions > 0 { return true }
        return SavedListLibrary.hasContent(ownerScope: owner)
    }

    private func noteSignInCompleted() {
        signInCompletionCount &+= 1
    }

    private func ensureBackendIdentityIfNeeded(for appleID: String) {
        // Delete Account v2: never attempt identity handshake during/after a factory reset.
        guard !LocalFactoryReset.isInProgress else {
            #if DEBUG
            NSLog("[Auth] ensureBackendIdentityIfNeeded skipped (factory reset in progress)")
            #endif
            return
        }
        // If the app is not in a Connected backend context, do not establish backend identity.
        guard BackendEnvironment.shared.isConnected else {
            #if DEBUG
            NSLog("[Auth] ensureBackendIdentityIfNeeded skipped (not connected)")
            #endif
            return
        }
        // If backend config is not configured (e.g., after factory reset), do not attempt backend identity.
        guard BackendConfig.isConfigured else {
            #if DEBUG
            NSLog("[Auth] ensureBackendIdentityIfNeeded skipped (BackendConfig not configured)")
            #endif
            return
        }

        guard backendUserID == nil else { return }

        Task { [weak self] in
            guard let self else { return }
            let identity = await self.identityService.ensureBackendIdentity(appleSubject: appleID)
            let backendID = identity.backendUserID
            UserDefaults.standard.set(backendID, forKey: Self.backendUserDefaultsKey)
            await MainActor.run {
                self.backendUserID = backendID
                self.backendAvatarKey = nil
                self.scheduleDirectoryHydrationIfNeeded(reason: "ensureBackendIdentityIfNeeded")
            }
        }
    }

    // MARK: - Supabase Auth (native idToken flow)

    private func signInToSupabaseIfPossible(credential: ASAuthorizationAppleIDCredential) async {
        defer { self.isSigningIn = false }
        guard let nonce = currentNonce, !nonce.isEmpty else {
            #if DEBUG
            NSLog("[Auth] Supabase sign-in skipped: missing nonce")
            #endif
            return
        }
        guard let tokenData = credential.identityToken,
              let idToken = String(data: tokenData, encoding: .utf8),
              !idToken.isEmpty else {
            #if DEBUG
            NSLog("[Auth] Supabase sign-in skipped: missing identityToken")
            #endif
            return
        }
        guard let url = BackendConfig.apiBaseURL, let key = BackendConfig.apiToken else {
            #if DEBUG
            NSLog("[Auth] Supabase sign-in skipped: BackendConfig not configured")
            #endif
            return
        }

        #if canImport(Supabase)
        do {
            let supabase = SupabaseClient(supabaseURL: url, supabaseKey: key)

            let session = try await supabase.auth.signInWithIdToken(
                credentials: OpenIDConnectCredentials(
                    provider: .apple,
                    idToken: idToken,
                    nonce: nonce
                )
            )

            let accessToken = session.accessToken
            let supaUserID = session.user.id.uuidString

            Keychain.set(accessToken, for: Self.supabaseAccessTokenKeychainKey)
            Keychain.set(session.refreshToken, for: Self.supabaseRefreshTokenKeychainKey)
            UserDefaults.standard.set(supaUserID, forKey: Self.supabaseUserIDDefaultsKey)
            UserDefaults.standard.set(supaUserID, forKey: Self.backendUserDefaultsKey)

            NetworkManager.shared.setBearerToken(accessToken)

            await MainActor.run {
                self.backendUserID = supaUserID
                self.backendAvatarKey = nil
                self.scheduleDirectoryHydrationIfNeeded(reason: "supabaseSignIn")
            }

            #if DEBUG
            NSLog("[Auth] Supabase sign-in success user=%@", supaUserID)
            #endif
        } catch {
            // C-218. Readable in a Release build: this failure is why the
            // paywall then offers "Sign In Again".
            Logger(subsystem: "com.sdsongs.etudes", category: "auth")
                .error("C-218 account sign-in failed: \((error as NSError).domain, privacy: .public) \((error as NSError).code, privacy: .public)")
        }
        #else
        // You have supabase-swift installed, but the MOTIVO target is missing the *Supabase* product/library.
        // In Xcode: Package Dependencies → supabase-swift → add the "Supabase" product to the MOTIVO target
        // (often below the visible list—scroll).
        #if DEBUG
        NSLog("[Auth] Supabase module not present. Add supabase-swift product 'Supabase' to the MOTIVO app target (not just 'Auth'), then rebuild.")
        #endif
        #endif
    }

    
    // MARK: - Token parsing (hydration)

    /// Best-effort: derive the Supabase user UUID from a stored Supabase access token (JWT).
    /// This avoids transient nil backendUserID during cold launch when the access token is present
    /// but the user ID defaults key is missing.
    /// P6-I-02 Unit 2b. Widened from `private` so the bound transport can read a
    /// token's subject without a second JWT parser. PURE, hence `nonisolated`:
    /// it reads nothing but its argument. It does not verify the signature — it
    /// answers which identity a token WE hold claims; the server still verifies.
    nonisolated static func supabaseUserIDFromAccessToken(_ accessToken: String) -> String? {
        let parts = accessToken.split(separator: ".")
        guard parts.count >= 2 else { return nil }

        var payload = String(parts[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")

        // Pad base64 string to a multiple of 4.
        let remainder = payload.count % 4
        if remainder != 0 {
            payload += String(repeating: "=", count: 4 - remainder)
        }

        guard let data = Data(base64Encoded: payload) else { return nil }
        guard let obj = try? JSONSerialization.jsonObject(with: data, options: []),
              let dict = obj as? [String: Any] else { return nil }

        guard let sub = dict["sub"] as? String else { return nil }
        guard UUID(uuidString: sub) != nil else { return nil }
        return sub
    }


// MARK: - Nonce helpers

    private static func sha256(_ input: String) -> String {
        let data = Data(input.utf8)
        let hashed = SHA256.hash(data: data)
        return hashed.compactMap { String(format: "%02x", $0) }.joined()
    }

    private static func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)
        let charset: [Character] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remaining = length

        while remaining > 0 {
            var randoms = [UInt8](repeating: 0, count: 16)
            guard SecRandomCopyBytes(kSecRandomDefault, randoms.count, &randoms) == errSecSuccess else {
                fatalError("Unable to generate nonce.")
            }
            for random in randoms {
                if remaining == 0 { break }
                if random < charset.count {
                    result.append(charset[Int(random)])
                    remaining -= 1
                }
            }
        }
        return result
    }
}

#if DEBUG
/// C-98 — TEST-ONLY observation of the session-refresh slot. Recorded
/// synchronously; the hook changes no slot or token state and starts no work.
enum AuthRefreshSlotEvent: Equatable {
    case coalesced(String)    // this caller joined an existing sessionRefreshInFlight
    case startedNew(String)   // this caller installed a new task in the slot
    case finished(String)     // this caller's awaited task returned (before the slot line)
}

extension AuthManager {
    /// C-98 — TEST-ONLY. Honoured only when `UnitTestHost.isActive`; defaults to false.
    static var unitTestSuppressesPostSessionScheduling = false
    /// C-98 — TEST-ONLY. Nil outside a hosted unit test that sets it.
    static var unitTestRefreshSlotHook: ((AuthRefreshSlotEvent) -> Void)?

    fileprivate func unitTestReachSlot(_ event: AuthRefreshSlotEvent) {
        if UnitTestHost.isActive { Self.unitTestRefreshSlotHook?(event) }
    }
}
#endif
