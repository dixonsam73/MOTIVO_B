// CHANGE-ID: 20260518_212100_RelationalUnseenStaticChips
// SCOPE: Add one-time ContentView feed launch override state for relational unseen routing; no route enum or navigation architecture changes.
// SEARCH-TOKEN: 20260518_212100_RelationalUnseenStaticChips

// CHANGE-ID: 20260313_202600_RecorderHygiene_App_7c3e8c3a
// SCOPE: Recorder hygiene hardening — targeted launch sweep for motivo_rec_*.m4a and motivo_vid_*.mov; remove staging-wide ephemeral cleanup side effect.
// SEARCH-TOKEN: 20260313_202600_RecorderHygiene_App_7c3e8c3a

// CHANGE-ID: 20260303_090700_DeleteAccountV2_Stage1_ResetScaffold_9825aed1
// SCOPE: Delete Account v2 Stage 1 — add LocalFactoryReset scaffold + hook from ProfileView; gate foreground liveness; no wipe yet.
// SEARCH-TOKEN: 20260303_090700_DeleteAccountV2_Stage1_ResetScaffold_9825aed1

//
//  MOTIVOApp.swift
//  MOTIVO
//
//  Created by Samuel Dixon on 09/09/2025.
//

// CHANGE-ID: 20260129_133308_14_3H_B5_ForegroundGuard
// SCOPE: Phase 14.3H (B5) — Skip launch/foreground liveness refresh while AuthManager sign-in is in-flight (prevents missing-refresh-token signOut race).
// SEARCH-TOKEN: 20260129_133308_14_3H_B5_ForegroundGuard

// CHANGE-ID: 20260129_213500_14_3H_B3_InitMirrorCurrentUserID
// SCOPE: Phase 14.3H (B3) — Mirror initial AuthManager.currentUserID into PersistenceController during app init (pre-onReceive).
// SEARCH-TOKEN: 20260129_213500_14_3H_B3_InitMirrorCurrentUserID
// SEARCH-TOKEN: 20260129_090937_14_3H_SignOutFeedReset_SignInReliability

import SwiftUI
import CoreData
import Foundation

enum AppRoute {
    case timer
    case content
}

final class AppRouteStore: ObservableObject {
    @Published var route: AppRoute = .timer
    @Published var isProfilePresented: Bool = false
    @Published var pendingContentLaunchScopeOverride: String? = nil
}

// CHANGE-ID: 20251203_BackendIdentityHandshakeStep5
// SCOPE: Step 5 — Inject LocalStubIdentityService into AuthManager (no behaviour/UI changes)

// CHANGE-ID: 20251230_Step7_BackendConfigApplyAtLaunch

// CHANGE-ID: 20260122_113000_Phase142_ConnectedBootstrap_Liveness_Guardrails
// SCOPE: Phase 14.2 — Non-DEBUG backend config bootstrap, app-foreground connected liveness (apply+feed refresh+queue flush)
// SEARCH-TOKEN: 20260122_113000_Phase142_AppBootstrap_Liveness
// CHANGE-ID: 20260122_173200_Phase1421_DefaultConnectedMode
// SCOPE: Phase 14.2.1 — In non-DEBUG builds, default backendMode_v1 to backendConnected when missing (fresh install) so queue can flush without DebugViewer.
// SEARCH-TOKEN: 20260122_173200_Phase1421_DefaultConnectedMode

// CHANGE-ID: 20260127_130352_AppAuthLiveness_LaunchForeground
// SCOPE: Phase 14.2.2 — Ensure Supabase session refresh on launch + foreground before connected liveness calls; no UI changes.
// SEARCH-TOKEN: 20260127_130352_AppAuthLiveness_LaunchForeground
// SCOPE: Step 7 — Apply BackendConfig at app launch so NetworkManager.baseURL/authToken are configured before backend services select simulated vs HTTP

// CHANGE-ID: 20260324_171200_app_root_to_practicetimer
// SCOPE: Visible root routing only — launch to PracticeTimerView in home mode while preserving all backend/bootstrap/liveness behavior.
// SEARCH-TOKEN: 20260324_171200_app_root_to_practicetimer

@main
struct MOTIVOApp: App {
    // The private sync's silent-push path (stage J). Pushes are asked for only
    // once an engine exists (`JournalSyncCoordinator.registerForPush`), so with
    // sync off this delegate never hears anything.
    @UIApplicationDelegateAdaptor(SyncTestAppDelegate.self) private var syncTestDelegate
    let persistenceController = PersistenceController.shared
    private let identityService: IdentityService
    @StateObject private var auth: AuthManager
    @StateObject private var appRoute = AppRouteStore()
    // C-44 — TN3194's manual-revocation fallback notice. Owned here, and
    // presented from the root ZStack below, because ProfileView (where deletion
    // is initiated) is a conditional overlay driven by appRoute.isProfilePresented
    // and can legitimately be gone by the time the notice is due. The root
    // WindowGroup content is never destroyed while the app runs.
    @StateObject private var appleRevocationNotice = AppleRevocationNotice.shared
    @StateObject private var appModeManager: AppModeManager
    @StateObject private var connectedMembershipStore: ConnectedMembershipStore
    /// U5f — owns the attestation invariant and the duplicate suppression.
    @StateObject private var attestation = MembershipAttestationCoordinator()
    @Environment(\.scenePhase) private var scenePhase
    /// C-114. The last backend user id delivered (`nil` = none yet), so a lost
    /// Connected identity is acted on once, not on every redraw.
    @State private var lastDeliveredBackendUserID: String?? = nil
    /// The adult-only gate's automatic check (launch, foreground, sign-in).
    @StateObject private var connectedAgeRecheck = ConnectedAgeRecheck()
    // NO `@Environment(\.requestAgeRange)` HERE, DELIBERATELY. It presents system
    // UI and needs a presentation context; read from `App` scope it established
    // nothing on device (2026-09-08). It is read in a View instead --
    // `ConnectedAgeRecheckTrigger`, attached below via `.connectedAgeRecheck(...)`.
    private let ephemeralMediaFlagKey = "ephemeralSessionHasMedia_v1"

    init() {
        // Step 7: ensure live HTTP configuration is applied before any backend services initialize
        // Phase 14.2: Non-DEBUG bootstrap of backend config for fresh installs (Info.plist / xcconfig injected)
        // Bootstrap bundled backend configuration for every build configuration.
        // Debug must also recover correctly on a clean install or after factory reset.
        BackendConfig.bootstrapFromBundleIfNeededForFactoryReset()

        // Milestone 6: AppMode activation is now the production owner of Connected runtime enablement.
        // Start from the local backend runtime before AuthManager initializes so stored Apple sign-in
        // state alone cannot establish Connected identity. The activation path below will re-enable
        // the Connected runtime when an existing Supabase-backed Connected presence is present.
        setBackendMode(.localSimulation)
        BackendConfig.apply()

        let identityService = LocalStubIdentityService()
        self.identityService = identityService
        let authManager = AuthManager(identityService: identityService)
        let membershipStore = ConnectedMembershipStore()
        _auth = StateObject(wrappedValue: authManager)
        _connectedMembershipStore = StateObject(wrappedValue: membershipStore)
        _appModeManager = StateObject(
            wrappedValue: AppModeManager(
                mode: AppModeManager.resolvedActivationMode(
                    auth: authManager,
                    isEntitled: membershipStore.isEntitled
                )
            )
        )

        // Phase 14.3H (B3): Ensure PersistenceController mirrors the initial AuthManager.currentUserID
        // even when AuthManager initializes from Keychain before SwiftUI onReceive subscribers attach.
        let pc = persistenceController
        pc.currentUserID = authManager.currentUserID
        if let id = authManager.currentUserID {
            Task { await pc.runOneTimeBackfillIfNeeded(for: id) }
        }

        // [ROLLBACK ANCHOR] v7.8 pre-hotfix — launch stall (profile-id backfill)

        // Backfill: ensure all Profile rows have a non-nil UUID `id`
        let ctx = persistenceController.container.viewContext
        ctx.perform {
            let req = NSFetchRequest<NSManagedObject>(entityName: "Profile")
            req.predicate = NSPredicate(format: "id == nil")
            if let rows = try? ctx.fetch(req), !rows.isEmpty {
                for row in rows {
                    row.setValue(UUID(), forKey: "id")
                }
                do { try ctx.save() } catch {
                    // Non-fatal: we’ll also set IDs when creating a new Profile in ProfileView
                }
            }
        }

        LegacyDefaultsPurge.runOnce()

        // Phase 2 (C-4): apply the directory-level backup policy from its owner, rather
        // than inheriting it as a side effect of the staged-video migration below.
        BackupPolicy.applyDirectoryPolicyAtLaunch()

        // Phase 2 (C-4): move the privacy map out of the excluded scratch directory. Must
        // happen at launch, not only on first read — otherwise a user who upgrades and
        // backs up before opening a session with attachments still loses their choices.
        AttachmentPrivacy.migrateStorageLocationIfNeeded()

        // Phase 2 (C-4): make permanent media that already exists on this device
        // backup-eligible. Runs off the main actor, once per install. U3 only affects
        // files written from now on, so without this an existing user's whole library
        // would stay excluded forever.
        BackupReconciliation.runIfNeeded()

        // Migrate oversized PracticeTimer.stagedVideo from UserDefaults to file store (no-op if already migrated)
        _ = PracticeTimerStore.loadStagedVideo()

        cleanupEphemeralMediaIfNeeded()

        #if DEBUG
        logBigDefaults()
        #endif
    }

    #if DEBUG
    private func logBigDefaults(threshold: Int = 3_000_000) {
        let d = UserDefaults.standard.dictionaryRepresentation()
        for (key, value) in d {
            if let data = try? PropertyListSerialization.data(fromPropertyList: value, format: .binary, options: 0), data.count >= threshold {
                #if DEBUG
                print("[App] Large UserDefaults key: \(key) size: \(data.count) bytes")
                #endif
            }
        }
    }
    #endif

    private func cleanupEphemeralMediaIfNeeded() {
        let d = UserDefaults.standard
        let didLaunchWithEphemeralFlag = d.bool(forKey: ephemeralMediaFlagKey)

        #if DEBUG
        if didLaunchWithEphemeralFlag {
            print("[EphemeralCleanup] Launch cleanup triggered")
        }
        #endif

        sweepAbandonedAudioRecorderFilesInTemporaryDirectory()
        VideoRecorderController.sweepAbandonedCaptureFilesInDocuments()

        if didLaunchWithEphemeralFlag {
            d.set(false, forKey: ephemeralMediaFlagKey)
            #if DEBUG
            print("[EphemeralCleanup] Flag reset to false")
            #endif
        }
    }

    private func sweepAbandonedAudioRecorderFilesInTemporaryDirectory() {
        let fm = FileManager.default
        let tmp = fm.temporaryDirectory

        guard let urls = try? fm.contentsOfDirectory(
            at: tmp,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return
        }

        for url in urls {
            let name = url.lastPathComponent.lowercased()
            guard name.hasPrefix("motivo_rec_"), url.pathExtension.lowercased() == "m4a" else { continue }
            try? fm.removeItem(at: url)
        }
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                Group {
                    switch appRoute.route {
                    case .timer:
                        // C-90 — a hosted unit-test process does not build the timer
                        // screen, so its launch cleanup and store reconciliation never
                        // touch a store a test is using. Ordinary launches are unchanged.
                        if UnitTestHost.isActive {
                            Color.clear
                        } else {
                            PracticeTimerView(
                                isPresented: .constant(false),
                                presentationMode: .home
                            )
                        }
                    case .content:
                        ContentView()
                    }
                }

                if appRoute.isProfilePresented {
                    ProfileView(onClose: {
                        appRoute.isProfilePresented = false
                    }, onEraseComplete: {
                        // C-49: this overlay sits above BOTH routes, so dismissing
                        // it reveals whatever `route` already held. Opened from the
                        // journal that is `.content`, where the first-launch
                        // onboarding gate does not exist — it lives only inside the
                        // `.timer` branch above. Without this the user lands on an
                        // emptied journal after a successful erase and sees
                        // onboarding only after a force-quit.
                        appRoute.route = .timer
                    })
                    .zIndex(1)
                    .transition(.identity)
                }
            }
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                // C-44 — TN3194 step 2: "Direct the user to manually revoke
                // access for your client." Shown only when revocation did not
                // succeed and deletion did, so it never contradicts itself by
                // pointing at an entry that is no longer there. Attached to the
                // root so it survives the navigation hierarchy being reset.
                .alert(
                    "Remove Études from your Apple Account",
                    isPresented: $appleRevocationNotice.isPending
                ) {
                    Button("OK", role: .cancel) { }
                } message: {
                    Text("Your Études account and data have been deleted.\n\nWe couldn’t remove Études from your Apple Account automatically. To finish, open Settings → your name → Sign in with Apple, select Études, and choose Stop using Apple Account.")
                }
                .environmentObject(auth)
                .environmentObject(appRoute)
                .environmentObject(appModeManager)
                .environmentObject(connectedMembershipStore)
                .environmentObject(attestation)
                .environmentObject(connectedAgeRecheck)
                // The adult-only gate's checks, in a VIEW so that
                // `requestAgeRange` has a presentation context. See
                // `ConnectedAgeRecheckTrigger`.
                .connectedAgeRecheck(connectedAgeRecheck, auth: auth) {
                    if !UnitTestHost.isActive { appModeManager.applyActivation(auth: auth, isEntitled: connectedMembershipStore.isEntitled) } // C-100
                }
                .onAppear {
                    // P6-I-03 / C1. Replay any saved sharing choice the queue never
                    // took, BEFORE anything can be dispatched. Local only — Core Data
                    // and the queue file — so it needs no identity or network.
                    if !UnitTestHost.isActive { SharingHandoffRecovery.run(reason: "launch") }
                    if !UnitTestHost.isActive {
                        // Private sync, off by default: with no state file this
                        // builds nothing and registers for no pushes (the
                        // registration runs only when an engine is made).
                        JournalSyncCoordinator.shared.registerForPush = { UIApplication.shared.registerForRemoteNotifications() }
                        JournalSyncCoordinator.shared.auth = auth
                        JournalSyncCoordinator.shared.startIfNeeded(persistence: persistenceController.container)
                    }
                    if !UnitTestHost.isActive { connectedMembershipStore.start() } // C-100
                    if !UnitTestHost.isActive { appModeManager.applyActivation(auth: auth, isEntitled: connectedMembershipStore.isEntitled) } // C-100

                    // M7B: AppMode activation must complete before a pending Études avatar can
                    // be promoted into the Connected namespace/backend. AuthManager may discover
                    // the identity before the runtime has switched to Connected, so retry here.
                    Task {
                        await auth.syncPendingLocalAvatarToConnectedIfNeeded(reason: "appOnAppearAfterActivation")
                    }

                    // Phase 14.2.2: Session liveness — refresh Supabase session only when the Connected runtime is allowed.
                    Task {
                        guard appModeManager.canViewFeed else { return }
                        if auth.isSigningIn {
                            #if DEBUG
                            NSLog("[App] launch: sign-in in flight; skipping ensureValidSession")
                            #endif
                        } else {
                            _ = await auth.ensureValidSession(reason: "launch")
                        }
                    }

                    // Ensure staging area exists early and exclude from backups
                    try? StagingStore.bootstrap()

                    // C-45: Sign in with Apple is the only authentication
                    // mechanism, so a revoked or missing credential leaves
                    // nothing that could justify the authenticated state.
                    // Observe the notification and check at launch; the monitor
                    // self-guards against deletion and factory reset.
                    AppleCredentialStateMonitor.shared.start(auth: auth)
                    Task {
                        await AppleCredentialStateMonitor.shared.check(auth: auth, reason: "launch")
                    }

                    // U5f — ATTESTATION AT LAUNCH.
                    //
                    // Deliberately its own Task, and deliberately NOT inside the
                    // Connected-liveness block above, which returns early on
                    // `canViewFeed`. The invariant is
                    // `(locally entitled AND hasConnectedIdentity)` and nothing
                    // more: a dormant pre-cutover subscriber sits in Solo
                    // precisely BECAUSE the server does not know them yet, so a
                    // mode gate here would exclude the member the whole mechanism
                    // exists to rescue (G11).
                    //
                    // Entitlement resolves asynchronously, so this launch call
                    // usually finds it unknown and returns immediately; the
                    // membershipState trigger below is what actually fires on a
                    // cold launch. It is kept because the entitlement may already
                    // be resolved on a warm re-appear, and the coordinator
                    // collapses the duplicate either way.
                    Task {
                        await attestation.attestIfNeeded(
                            auth: auth,
                            isLocallyEntitled: connectedMembershipStore.isEntitled,
                            reason: "launch"
                        )
                    }
                }
                .onChange(of: scenePhase) { _, phase in
                    guard phase == .active else { return }
                    // Delete Account v2: avoid running liveness work during an in-progress local factory reset.
                    guard !LocalFactoryReset.isInProgress else { return }
                    // P6-I-03 / C1. Before the network guards below, so the dispatch
                    // barrier opens even when they return early — every flush,
                    // including a member's immediate publish, waits on it.
                    if !UnitTestHost.isActive { SharingHandoffRecovery.run(reason: "foreground") }

                    // B-51: blocks made or lifted on another device arrive here.
                    if !UnitTestHost.isActive { Task { await BlockList.shared.refresh() } }

                    // C-45: re-check on every foreground. Apple documents no
                    // notification for the account-deleted case on native apps,
                    // so the polled check is required rather than redundant.
                    Task {
                        await AppleCredentialStateMonitor.shared.check(auth: auth, reason: "foreground")
                    }

                    // U5f — ATTESTATION ON EVERY FOREGROUND, outside the
                    // Connected-liveness Task below for the same reason as at
                    // launch. This is also what makes a legacy claim's second
                    // pass invisible to the member: a propagation delay resolves
                    // here without anybody being told to do anything.
                    Task {
                        await attestation.attestIfNeeded(
                            auth: auth,
                            isLocallyEntitled: connectedMembershipStore.isEntitled,
                            reason: "foreground"
                        )
                    }

                    Task {
                        // StoreKit remains the entitlement authority. Refresh whenever the app becomes active
                        // so a genuine expiry does not depend solely on a transaction update.
                        await connectedMembershipStore.refreshEntitlement()

                        // Phase 14.2: Connected-mode liveness trigger (idempotent apply + lightweight refresh/flush)
                        guard appModeManager.canViewFeed else { return }
                        BackendConfig.apply()
                        guard BackendEnvironment.shared.isConnected,
                              BackendConfig.isConfigured,
                              NetworkManager.shared.baseURL != nil else { return }

                        // Phase 14.3H (B5): Avoid racing foreground liveness refresh against an in-flight sign-in.
                        guard !auth.isSigningIn else {
                            #if DEBUG
                            NSLog("[App] foreground: sign-in in flight; skipping ensureValidSession")
                            #endif
                            return
                        }

                        // Phase 14.2.2: Session liveness — refresh before issuing connected requests.
                        let ok = await auth.ensureValidSession(reason: "foreground")
                        guard ok else { return }
                        _ = await BackendEnvironment.shared.publish.fetchFeed(scope: "all")
                        // P6-I-02 Unit 2d-1. ONE attempt, once per transition to active,
                        // to save any sharing choice held only in memory — inside the
                        // guards above, before the flush. No loop, no timer. Not run in a
                        // hosted unit-test process, where tests latch the store on purpose.
                        if !UnitTestHost.isActive {
                            SessionSyncQueue.shared.recoverIfNeeded(reason: "foreground")
                            // P6-I-03 / C1. Again after any store recovery: a replay
                            // blocked by a halted store can complete now.
                            SharingHandoffRecovery.run(reason: "foreground-before-flush")
                        }
                        await SessionSyncQueue.shared.flushNow()
                    }
                }
                .onReceive(connectedMembershipStore.$membershipState.removeDuplicates()) { state in
                    handleMembershipState(state)
                }
                .onReceive(auth.$currentUserID.removeDuplicates()) { uid in
                    if !UnitTestHost.isActive { appModeManager.applyActivation(auth: auth, isEntitled: connectedMembershipStore.isEntitled) } // C-100
                    persistenceController.currentUserID = uid
                    if let id = uid {
                        Task { await persistenceController.runOneTimeBackfillIfNeeded(for: id) }
                    }
                }
                .onReceive(auth.$backendUserID.removeDuplicates()) { backendUserID in
                    if !UnitTestHost.isActive { appModeManager.applyActivation(auth: auth, isEntitled: connectedMembershipStore.isEntitled) } // C-100

                    // C-114. A withdrawal now keeps `currentUserID`, so the loss of
                    // the Connected identity is seen here. Only on a real change:
                    // this is re-delivered on every root redraw (C-55, `927c336`).
                    let previous = lastDeliveredBackendUserID
                    if previous != .some(backendUserID) {
                        lastDeliveredBackendUserID = .some(backendUserID)
                        // B-51: a different account has a different block list.
                        if !UnitTestHost.isActive { Task { await BlockList.shared.refresh() } }
                    }
                    if case .some(.some) = previous, backendUserID == nil {
                        // Phase 14.3H (A): sign-out must clear retained feed/follow
                        // state. In-memory only, so safe after the switch to Solo.
                        BackendFeedStore.shared.resetForSignOut()
                        FollowStore.shared.resetForSignOut()

                        // U5f — the next attestation concerns a DIFFERENT identity
                        // and must not be throttled by this one's cooldown, nor
                        // inherit its recorded outcome.
                        attestation.reset()
                    }

                    // U5f — the identity half of the invariant just became true.
                    // Covers the member who was already entitled and has only now
                    // signed in, which is the ordinary shape of a new join.
                    Task {
                        await attestation.attestIfNeeded(
                            auth: auth,
                            isLocallyEntitled: connectedMembershipStore.isEntitled,
                            reason: "identityAvailable"
                        )
                    }

                    // M7B: backend identity publication is the sign-in transition where the
                    // Connected runtime becomes available. Run the pending avatar promotion only
                    // after activation so AuthManager's Connected guard can succeed.
                    guard backendUserID != nil else { return }
                    Task {
                        await auth.syncPendingLocalAvatarToConnectedIfNeeded(reason: "backendUserIDAfterActivation")
                    }
                }
                .preferredColorScheme(.light)
        }
    }

    private func handleMembershipState(_ state: ConnectedMembershipStore.MembershipState) {
        // C-1: the client governs access, and only access. A negative entitlement
        // read withdraws the Connected experience and does nothing else — a
        // reversible decision, which the next read restores if the read was wrong.
        // Irreversible membership-expiry cleanup is the server's responsibility,
        // via App Store Server Notifications (Phase 3). The client no longer has
        // the authority to delete a Connected account on its own evidence.
        switch state {
        case .unknown, .loading:
            return

        case .entitled:
            if !UnitTestHost.isActive { appModeManager.applyActivation(auth: auth, isEntitled: true) } // C-100

            // U5f — the entitlement half of the invariant just became true. On a
            // cold launch this is the trigger that actually fires, because
            // StoreKit resolves after onAppear has run.
            Task {
                await attestation.attestIfNeeded(
                    auth: auth,
                    isLocallyEntitled: true,
                    reason: "entitlementResolved"
                )
            }

        case .notEntitled:
            if !UnitTestHost.isActive { appModeManager.applyActivation(auth: auth, isEntitled: false) } // C-100
        }
    }
}
