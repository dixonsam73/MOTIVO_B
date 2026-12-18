//
//  SyncTestProfileSection.swift
//  MOTIVO — private iCloud sync. Compiled in every configuration; nothing
//  here runs until the person turns sync on (see JournalSyncCoordinator).
//
//  The person-facing Sync rows on the Profile screen: the on/off control
//  (off by default; on asks once, then creates the state file; off is the
//  stage E unlink), status, the per-device mobile-data option, what waits for
//  Wi-Fi, the recovery view when something was displaced, scores without a
//  file, and
//  (DEBUG) the diagnostics screen. Shown only by a build that can sync
//  (`JournalSyncCapability`). The Status row is `JournalSyncStatusSummary`:
//  restoring with progress, what still waits to upload, offline and paused in
//  plain words, and what the person can do (signed out, a different account,
//  storage full, Low Data Mode); "Up to date" only when nothing waits.
//

import SwiftUI

struct SyncTestProfileSection: View {
    @ObservedObject private var status = JournalSyncCoordinator.shared.status
    @ObservedObject private var library = ScoreLibraryStore.shared
    @State private var syncOn = JournalSyncCoordinator.shared.isEnabled
    @State private var switchOn = JournalSyncCoordinator.shared.isEnabled
    @State private var allowMobileData = JournalMediaPreference.allowsMobileData()
    @State private var recoverable = 0
    @State private var confirmingTurnOn = false

    var body: some View {
        Section(header: Text("iCloud sync").sectionHeader()) {
            // The switch moves to on only once the person has confirmed: what
            // turning sync on does to a journal already here (C-197) is said at
            // that moment, not in permanent small print (Samuel, 2026-11-20).
            // `switchOn` is what the switch shows and `syncOn` is what is true:
            // the switch is on behind the question and goes back on Cancel.
            Toggle(isOn: $switchOn) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sync with iCloud").font(Theme.Text.body)
                    Text("Keeps your private journal, scores, profile and settings the same on your own devices. Not part of Connected.")
                        .font(Theme.Text.meta).foregroundStyle(Theme.Colors.secondaryText)
                }
            }
            .onChange(of: switchOn) { _, wanted in
                guard wanted != syncOn else { return }
                if wanted { confirmingTurnOn = true; return }
                syncOn = false
                if JournalSyncCoordinator.shared.isEnabled { Task { await JournalSyncCoordinator.shared.disable(); reload() } }
            }
            .alert("Turn on iCloud sync?", isPresented: $confirmingTurnOn) {
                Button("Turn On") {
                    syncOn = JournalSyncCoordinator.shared.enable(persistence: PersistenceController.shared.container)
                    switchOn = syncOn
                }
                Button("Cancel", role: .cancel) { switchOn = false }
            } message: {
                Text("This device’s journal will be combined with the one in iCloud. Where an entry differs, the other version is kept under Other versions. Something deleted on only one device may come back.")
            }
            if syncOn { syncRows }
            #if DEBUG
            NavigationLink("Sync Test diagnostics") { SyncTestDiagnosticsView() }
            #endif
        }
        .onAppear(perform: reload)
        .onReceive(status.objectWillChange) { _ in reload() }
    }

    @ViewBuilder
    private var syncRows: some View {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text("Status").font(Theme.Text.body)
                    Spacer()
                    Text(status.summary.headline).font(Theme.Text.meta)
                        .foregroundStyle(status.summary.kind == .attention ? Theme.Colors.accent : Theme.Colors.secondaryText)
                        .multilineTextAlignment(.trailing)
                }
                if let detail = status.summary.detail {
                    Text(detail).font(Theme.Text.meta).foregroundStyle(Theme.Colors.secondaryText)
                }
                if let action = status.summary.action {
                    Text(action).font(Theme.Text.meta).foregroundStyle(Theme.Colors.secondaryText)
                }
            }
            Toggle(isOn: $allowMobileData) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Use mobile data for media").font(Theme.Text.body)
                    Text("When off, photos, recordings and scores sync on Wi-Fi only.")
                        .font(Theme.Text.meta).foregroundStyle(Theme.Colors.secondaryText)
                }
            }
            .onChange(of: allowMobileData) { _, newValue in JournalMediaPreference.setAllowsMobileData(newValue) }
            // What waits for Wi-Fi and the storage-full line are in the summary
            // when they decide the status; shown here too when something else does.
            if let waiting = status.mediaWaiting, status.summary.kind != .mediaHeld {
                Text(waiting).font(Theme.Text.meta).foregroundStyle(Theme.Colors.secondaryText)
            }
            if let full = status.storageFullSummary, status.summary.kind != .attention {
                Text(full).font(Theme.Text.meta).foregroundStyle(Theme.Colors.secondaryText)
            }
            if !library.missingFileIDs.isEmpty {
                Text("\(library.missingFileIDs.count) score\(library.missingFileIDs.count == 1 ? "" : "s") unavailable on this device (file missing; not synced from here)")
                    .font(Theme.Text.meta).foregroundStyle(Theme.Colors.secondaryText)
            }
            // Shown only when there is something to look at (Samuel, 2026-11-20).
            if recoverable > 0 {
                NavigationLink {
                    SyncRecoveryView()
                } label: {
                    HStack {
                        Text(SyncRecoveryCopy.title).font(Theme.Text.body)
                        Spacer()
                        Text("\(recoverable)").font(Theme.Text.meta).foregroundStyle(Theme.Colors.secondaryText)
                    }
                }
            }
    }

    private func reload() {
        let enabled = JournalSyncCoordinator.shared.isEnabled
        if syncOn != enabled { syncOn = enabled }
        // Not while the question is up: the switch is on there, sync is not yet.
        if !confirmingTurnOn, switchOn != enabled { switchOn = enabled }
        allowMobileData = JournalMediaPreference.allowsMobileData()
        if let store = JournalSyncCoordinator.shared.store { recoverable = JournalRecovery.entries(store: store).count }
    }
}

/// C-151: what the set-up screen shows ABOVE the name field. After a
/// device-only removal the binding is kept, so the restoration is offered
/// first; while the first complete fetch is pending the screen says so, and a
/// name typed meanwhile is provisional (kept on the Displaced by sync list if
/// a cloud profile arrives). The decision is `JournalRestoreOffer.decide`.
struct SyncTestRestoreCard: View {
    /// Where on the set-up screen this copy sits. A restoration (offered,
    /// running, waiting, nothing found) stays above the name field. The offer
    /// to turn sync on for the first time is a quiet link at the foot, under
    /// About Études: most people setting up are new and have no other device
    /// (Samuel, 2026-11-20).
    enum Placement { case aboveName, foot }

    @ScaledMetric(relativeTo: .subheadline) private var footerSize: CGFloat = 14
    @Environment(\.colorScheme) private var scheme
    @ObservedObject private var status = JournalSyncCoordinator.shared.status
    /// The Profile row's name as the set-up screen sees it.
    let profileName: String
    let placement: Placement
    @State private var offer: JournalRestoreOffer

    /// Each placement keeps its own copy of the decision, so an action in one
    /// tells the other: the link at the foot turns sync on, and the card that
    /// then says "Restoring…" is the copy above the name.
    private static let didAct = Notification.Name("SyncTestRestoreCard.didAct")

    /// C-175: decided at creation. A `.none` start renders an empty view, and
    /// SwiftUI never calls `onAppear` for one, so a reload there never ran
    /// and a fresh install got no "turn on" card (seen on the iPad and the
    /// simulator, 2026-11-04). The trial never noticed because a running
    /// sync's status changes triggered the reload instead.
    init(profileName: String, placement: Placement = .aboveName) {
        self.profileName = profileName
        self.placement = placement
        _offer = State(initialValue: Self.currentOffer(profileName: profileName, pausedReason: JournalSyncCoordinator.shared.status.pausedReason))
    }

    var body: some View {
        Group {
            switch (offer, placement) {
            case (.none, _), (.turnOn, .aboveName):
                EmptyView()
            case (.turnOn, .foot):
                Button {
                    JournalSyncCoordinator.shared.enable(persistence: PersistenceController.shared.container)
                    acted()
                } label: {
                    let link = Text("Turn on iCloud sync").fontWeight(.medium).foregroundStyle(Theme.Colors.accent)
                    Text("Already using Études? \(link)")
                        .foregroundStyle(.primary.opacity(0.56))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .font(.system(size: footerSize))
                .buttonStyle(.plain)
            case (_, .foot):
                EmptyView()
            case (.offer(let removed), .aboveName):
                card("Restore from iCloud",
                     removed
                     ? "Your journal is still in iCloud. Restore it here and skip set-up."
                     : "Sync is off on this device. Turn it on to bring your journal back.",
                     button: "Restore from iCloud") {
                    JournalSyncCoordinator.shared.reenable()
                    acted()
                }
            case (.restoring(let failure), .aboveName):
                card("Restoring from iCloud…",
                     "Looking for your journal. If you’re offline, you can set up now."
                     + (status.restoreProgress.map { "\n\n\($0.text)" } ?? "")
                     + (failure.map { "\n\n\($0)" } ?? ""),
                     button: failure == nil ? nil : "Try again") {
                    Task { await JournalSyncCoordinator.shared.engine?.fetchNow(); acted() }
                }
            case (.waiting(let reason), .aboveName):
                let copy = Self.pausedCopy(reason: reason)
                card(copy.title, copy.text, button: nil) {}
            case (.nothingFound, .aboveName):
                card("Nothing to restore", "iCloud holds no profile for this journal yet. Set up below.", button: nil) {}
            }
        }
        .onAppear(perform: reload)
        .onChange(of: profileName) { _, _ in reload() }
        // `objectWillChange` fires before the value moves: read after the turn.
        .onReceive(status.objectWillChange) { _ in reloadSoon() }
        .onReceive(NotificationCenter.default.publisher(for: JournalProfileSync.didApplyNotification).receive(on: RunLoop.main)) { _ in reloadSoon() }
        .onReceive(NotificationCenter.default.publisher(for: Self.didAct).receive(on: RunLoop.main)) { _ in reload() }
    }

    private func card(_ title: String, _ text: String, button: String?, action: @escaping () -> Void) -> some View {
        let surface = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return VStack(alignment: .leading, spacing: 7) {
            Label(title, systemImage: "icloud.and.arrow.down")
                .font(.callout.weight(.semibold))
                .foregroundStyle(EntryStyle.link)
                .accessibilityAddTraits(.isHeader)
            Text(text)
                .font(Theme.Text.body)
                .foregroundStyle(.primary.opacity(0.67))
                .fixedSize(horizontal: false, vertical: true)
            if let button {
                Button(action: action) {
                    Text(button)
                        .font(Theme.Text.body.weight(.semibold))
                        .foregroundStyle(EntryStyle.link)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 18)
        .padding(.top, 15)
        .padding(.bottom, button == nil ? 15 : 8)
        .background(EntryStyle.link.opacity(0.10), in: surface)
        .background(Theme.Colors.surface(scheme), in: surface)
        .overlay(surface.strokeBorder(EntryStyle.link.opacity(0.12)))
        .padding(.bottom, 23)
    }

    /// What the card says while sync is refused. The engine's reason is its
    /// own wording and is not shown here (the Profile status row and the
    /// diagnostics keep it); it is sorted the way `JournalSyncStatusSummary`
    /// sorts it, with the same markers.
    static func pausedCopy(reason: String) -> (title: String, text: String) {
        if reason.contains(JournalSyncStatusSummary.differentAccountMarker) {
            return ("Different iCloud account", "Your journal is in another iCloud account. Sign in to that account in Settings, or set up now.")
        }
        if reason.hasPrefix(JournalSyncStatusSummary.signedOutMarker) {
            return ("Signed out of iCloud", "Sign in to iCloud in Settings to bring your journal here, or set up now.")
        }
        if reason.hasPrefix(JournalSyncStatusSummary.waitingMarker) {
            return ("Checking iCloud…", "You can set up now. Your journal comes back when iCloud is ready.")
        }
        return ("iCloud not available", "You can set up now. Your journal comes back when sync resumes.")
    }

    private func reloadSoon() { DispatchQueue.main.async(execute: reload) }

    private func acted() { NotificationCenter.default.post(name: Self.didAct, object: nil) }

    private func reload() { offer = Self.currentOffer(profileName: profileName, pausedReason: status.pausedReason) }

    /// The set-up screen's decision. `coordinator` is a parameter so a test
    /// can drive this exact path with a coordinator of its own.
    static func currentOffer(profileName: String, pausedReason: String?,
                             coordinator: JournalSyncCoordinator = .shared) -> JournalRestoreOffer {
        let state = coordinator.store?.state
        return JournalRestoreOffer.decide(started: state != nil, supported: coordinator.supportsSync, unlinked: state?.unlinked ?? false,
                                          localCopyRemoved: state?.localCopyRemoved ?? false,
                                          localRemovalInProgress: state?.localRemovalInProgress ?? false,
                                          pausedReason: pausedReason, initialFetchComplete: state?.initialFetchComplete ?? false,
                                          lastCatchUp: state?.lastCatchUp, profileName: profileName)
    }
}
