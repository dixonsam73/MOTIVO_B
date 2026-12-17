//
//  AppSetUpView.swift
//  MOTIVO
//
//  // CHANGE-ID: 20260226_154500_AppSetupViewFix_73226c
//  // SCOPE: New blocking setup view to require display name + at least one instrument before entering the main app.
//  // NOTE: Uses existing Core Data Profile + Instrument sources-of-truth and mirrors instruments to UserInstrument via PersistenceController.
//
//  Created by Samuel Dixon on 2026-02-26.
//

import SwiftUI
import CoreData

struct AppSetUpView: View {
    @Environment(\.managedObjectContext) private var context
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var auth: AuthManager
    @EnvironmentObject private var appModeManager: AppModeManager

    // Fetch the single local Profile row (create if missing).
    @FetchRequest(
        entity: Profile.entity(),
        sortDescriptors: [],
        animation: .default
    ) private var profiles: FetchedResults<Profile>

    // Fetch all instruments; we filter to the current profile in-memory.
    @FetchRequest(
        entity: Instrument.entity(),
        sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)],
        animation: .default
    ) private var allInstruments: FetchedResults<Instrument>

    let onComplete: () -> Void

    @State private var name: String = ""
    @State private var newInstrumentName: String = ""
    @State private var statusMessage: String? = nil
    @State private var isEnsuringProfile: Bool = false
    @State private var isCompleting: Bool = false
    @State private var showAboutEtudes: Bool = false
    @FocusState private var instrumentFieldFocused: Bool
    private static let continueID = "setup.continue"

    private var profile: Profile? {
        profiles.first
    }

    private var profileInstruments: [Instrument] {
        guard let p = profile else { return [] }
        return allInstruments.filter { $0.profile == p }
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedInstrument: String {
        newInstrumentName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var listedInstrumentNames: [String] {
        profileInstruments.map { $0.name ?? "" }
    }

    /// C-229: an instrument still typed in the field counts; Continue adds it.
    private var canContinue: Bool {
        SetupInstrumentEntry.canContinue(name: name, typed: newInstrumentName, existing: listedInstrumentNames)
    }

    var body: some View {
        ScrollViewReader { proxy in
            page
                // C-239: the keyboard only keeps the field it serves in view,
                // which on a small phone left Continue underneath it. With the
                // instrument field in use, Continue is brought above the keyboard.
                .onChange(of: instrumentFieldFocused) { _, focused in
                    if focused { revealContinue(proxy) }
                }
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
                    if instrumentFieldFocused { revealContinue(proxy) }
                }
        }
    }

    private func revealContinue(_ proxy: ScrollViewProxy) {
        // After the system's own scroll to the field, which would undo this.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            guard instrumentFieldFocused else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                // Just short of the bottom edge, so the button clears the keyboard.
                proxy.scrollTo(Self.continueID, anchor: UnitPoint(x: 0.5, y: 0.96))
            }
        }
    }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.section) {
                header

                // C-151: a restoration is offered before a name is asked for.
                // Nothing is shown by a build that cannot sync.
                SyncTestRestoreCard(profileName: profile?.name ?? "")

                nameCard

                instrumentCard

                if let msg = statusMessage, !msg.isEmpty {
                    Text(msg)
                        .font(Theme.Text.meta)
                        .foregroundStyle(Theme.Colors.secondaryText)
                        .padding(.horizontal, Theme.Spacing.l)
                }

                primaryCTA
                    .id(Self.continueID)

                Button("About Études") {
                    showAboutEtudes = true
                }
                .font(Theme.Text.body)
                .foregroundStyle(Theme.Colors.accent)
                .frame(maxWidth: .infinity, minHeight: 44)
                .buttonStyle(.plain)

                // Turning sync on for the first time is a quiet link here, not
                // a card above the name: most people setting up are new.
                SyncTestRestoreCard(profileName: profile?.name ?? "", placement: .foot)
            }
            .padding(.vertical, Theme.Spacing.xl)
            .padding(.horizontal, Theme.Spacing.l)
            .wideWindowColumn()
        }
        .appBackground()
        .tint(Theme.Colors.accent)
        .sheet(isPresented: $showAboutEtudes) {
            NavigationStack {
                AboutEtudesView {
                    ConnectedIntroductionView()
                }
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showAboutEtudes = false }
                        }
                    }
            }
        }
        .onAppear {
            ensureProfileExistsIfNeeded()
            seedFieldsIfNeeded()
        }
        // C-151: a cloud profile that arrives while this screen is up fills the
        // name from it (the gate closes by itself once its instrument is here).
        .onReceive(NotificationCenter.default.publisher(for: JournalProfileSync.didApplyNotification).receive(on: RunLoop.main)) { _ in
            let restored = JournalProfileSync.currentValues(context: context, scope: .local).name
            guard !restored.isEmpty, restored != trimmedName else { return }
            name = restored
            statusMessage = "Your name was restored from iCloud."
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("Welcome to Études")
                .font(Theme.Text.pageTitle)
                .foregroundStyle(Color.primary)

            Text("A practice journal that grows with you.")
                .font(Theme.Text.body)
                .foregroundStyle(Theme.Colors.secondaryText)

            Text("Start with your name and an instrument. You can add more at any time.")
                .font(Theme.Text.body)
                .foregroundStyle(Theme.Colors.secondaryText)
        }
        .padding(.horizontal, Theme.Spacing.l)
    }

    private var nameCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.inline) {
            Text("Your name").sectionHeader()

            TextField("Display name", text: $name)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .font(Theme.Text.body)
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(Theme.Colors.surface(scheme))
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                        .strokeBorder(Theme.Colors.stroke(scheme), lineWidth: 1)
                )
        }
        .cardSurface()
    }

    private var instrumentCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.inline) {
            Text("First instrument").sectionHeader()

            HStack(spacing: Theme.Spacing.s) {
                TextField("e.g. Piano, Bass, Clarinet", text: $newInstrumentName)
                    .focused($instrumentFieldFocused)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .font(Theme.Text.body)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 12)
                    .background(Theme.Colors.surface(scheme))
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                            .strokeBorder(Theme.Colors.stroke(scheme), lineWidth: 1)
                    )

                Button {
                    addInstrumentIfValid()
                } label: {
                    Text("Add")
                        .font(Theme.Text.body.weight(.semibold))
                        .frame(minWidth: 64, minHeight: 44)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 10)
                .background(Theme.Colors.surface(scheme))
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                        .strokeBorder(Theme.Colors.stroke(scheme), lineWidth: 1)
                )
                .disabled(trimmedInstrument.isEmpty)
                .opacity(trimmedInstrument.isEmpty ? 0.5 : 1.0)
            }

            if !profileInstruments.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Added")
                        .font(Theme.Text.meta)
                        .foregroundStyle(Theme.Colors.secondaryText)

                    ForEach(profileInstruments.prefix(3), id: \.objectID) { inst in
                        Text(inst.name ?? "")
                            .font(Theme.Text.body)
                            .foregroundStyle(Color.primary)
                    }
                }
                .padding(.top, Theme.Spacing.s)
            }
        }
        .cardSurface()
    }

    private var primaryCTA: some View {
        Button {
            completeIfPossible()
        } label: {
            Text("Continue")
                .font(Theme.Text.body.weight(.semibold))
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .foregroundStyle(Color.white)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                        .fill(Theme.Colors.primaryAction)
                )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Theme.Spacing.l)
        .disabled(!canContinue || isCompleting)
        .opacity((canContinue && !isCompleting) ? 1.0 : 0.5)
    }

    // MARK: - Actions

    private func ensureProfileExistsIfNeeded() {
        guard profiles.first == nil else { return }
        guard !isEnsuringProfile else { return }
        isEnsuringProfile = true

        let p = Profile(context: context)
        p.id = UUID()
        p.name = ""
        p.primaryInstrument = ""
        p.defaultPrivacy = false

        do {
            try context.save()
        } catch {
            statusMessage = "Couldn’t create your profile. Please try again."
            context.rollback()
        }

        isEnsuringProfile = false
    }

    private func seedFieldsIfNeeded() {
        guard let p = profiles.first else { return }
        // Only seed once (don’t overwrite user typing if view reappears).
        if name.isEmpty {
            name = p.name ?? ""
        }
    }

    /// Adds what is typed in the field. Returns false only when a new
    /// instrument could not be saved; an empty field or a name already listed
    /// adds nothing and is not a failure.
    @discardableResult
    private func addInstrumentIfValid() -> Bool {
        statusMessage = nil
        guard let p = profiles.first else {
            statusMessage = "Profile not ready yet. Please try again."
            return false
        }

        let candidate: String
        switch SetupInstrumentEntry.typed(newInstrumentName, existing: listedInstrumentNames) {
        case .nothing:
            return true
        case .alreadyListed:
            newInstrumentName = ""
            statusMessage = "That instrument is already listed."
            return true
        case .new(let name):
            candidate = name
        }

        let inst = Instrument(context: context)
        inst.id = UUID()
        inst.name = candidate
        inst.profile = p

        do {
            // Mirror into UserInstrument only while operating as Connected.
            // Études setup must remain fully local and must not require an authenticated owner.
            if appModeManager.canShareWithFollowers && BackendEnvironment.shared.isConnected {
                try PersistenceController.shared.fetchOrCreateUserInstrument(
                    named: candidate,
                    mapTo: inst,
                    visibleOnProfile: true,
                    in: context
                )
            }

            try context.save()
            newInstrumentName = ""
            return true
        } catch {
            statusMessage = "Couldn’t save that instrument. Please try again."
            context.rollback()
            return false
        }
    }

    private func completeIfPossible() {
        guard !isCompleting else { return }
        isCompleting = true

        Task { @MainActor in
            await completeIfPossibleAsync()
            isCompleting = false
        }
    }

    @MainActor
    private func completeIfPossibleAsync() async {
        guard canContinue else { return }
        // C-229: an instrument still in the field is added first, by the same
        // route as the Add button. A failed save stops here with its message.
        guard addInstrumentIfValid() else { return }
        statusMessage = nil
        guard let p = profiles.first else {
            statusMessage = "Profile not ready yet. Please try again."
            return
        }

        // Read from the store, not the fetch request, which may not have
        // delivered the instrument added a moment ago.
        let savedInstrumentNames: [String] = {
            let request = NSFetchRequest<Instrument>(entityName: "Instrument")
            request.predicate = NSPredicate(format: "profile == %@", p)
            return ((try? context.fetch(request)) ?? []).map { $0.name ?? "" }
        }()
        guard !savedInstrumentNames.isEmpty else { return }

        p.name = trimmedName

        do {
            try context.save()
        } catch {
            statusMessage = "Couldn’t save your details. Please try again."
            context.rollback()
            return
        }

        if appModeManager.canShareWithFollowers && BackendEnvironment.shared.isConnected {
            guard auth.hasSupabaseAccessToken else {
                statusMessage = "Couldn’t finish setup right now. Please try again."
                return
            }

            guard let backendID = auth.backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines), !backendID.isEmpty else {
                statusMessage = "Couldn’t finish setup right now. Please try again."
                return
            }

            let instrumentsSorted = savedInstrumentNames
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .sorted { a, b in
                    a.localizedCaseInsensitiveCompare(b) == .orderedAscending
                }

            let result = await AccountDirectoryService.shared.upsertSelfRow(
                userID: backendID,
                displayName: trimmedName,
                location: nil,
                instruments: instrumentsSorted
            )

            // C-70. Setup proceeds only on EVIDENCED success that is STILL THIS
            // SESSION'S. Without the freshness half, an `.applied` returning
            // after an identity transition would call `onComplete()` for the
            // session that REPLACED the one that asked -- and a stale failure
            // would post its message to that replacement's screen.
            //
            // **This is now the ONLY freshness gate on this path, and it is
            // sufficient because there is only one await left.** A second,
            // explicit `identityGeneration == capturedGeneration` check used to
            // sit below, re-establishing freshness across the handle-generation
            // await; that await is gone with the handle, so the check had no
            // suspension left to cover and `capturedGeneration` had no reader --
            // `mayApplyEffects` consumes the tokens the WRITE returned, not the
            // pre-write capture. Removed rather than left to warn.
            let isFresh = DirectoryWriteCoordinator.shared.mayApplyEffects(
                owner: backendID,
                capturedGeneration: result.generation,
                seq: result.seq)

            switch ConnectedSetupDecision.next(outcome: result.outcome, isFresh: isFresh) {
            case .abandonSilently:
                return
            case .reportFailure:
                statusMessage = "Couldn’t finish setup right now. Please try again."
                return
            case .completeSetup:
                break
            }
        }

        onComplete()
    }
}
