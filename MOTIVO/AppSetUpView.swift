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
    private enum Field { case name, instrument }
    @FocusState private var field: Field?
    @State private var showingRestore = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .title) private var titleSize: CGFloat = 30
    @ScaledMetric(relativeTo: .subheadline) private var labelSize: CGFloat = 14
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
                .onChange(of: field) { _, focused in
                    if focused == .instrument { revealContinue(proxy) }
                }
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
                    if field == .instrument { revealContinue(proxy) }
                }
                .onChange(of: profileInstruments.count) {
                    if field == .instrument { revealContinue(proxy) }
                }
        }
    }

    private func revealContinue(_ proxy: ScrollViewProxy) {
        // After the system's own scroll to the field, which would undo this.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            guard field == .instrument else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                // Just short of the bottom edge, so the button clears the keyboard.
                proxy.scrollTo(Self.continueID, anchor: UnitPoint(x: 0.5, y: 0.96))
            }
        }
    }

    private var page: some View {
        GeometryReader { area in
            let roomy = WideWindow.isRoomy
            let inset: CGFloat = roomy ? 22 : 18
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header(roomy: roomy)
                        .padding(.bottom, roomy ? 55 : showingRestore ? 25 : 43)

                    // C-151: the restore offer stays ahead of the set-up instructions.
                    // Only its presence affects the space given to the welcome mark.
                    VStack(spacing: 0) {
                        SyncTestRestoreCard(profileName: profile?.name ?? "")
                    }
                    .onGeometryChange(for: Bool.self) { $0.size.height > 0 } action: {
                        showingRestore = $0
                    }

                    Text("Start with your name and an instrument.\nYou can add more at any time.")
                        .font(roomy ? .callout : Theme.Text.body)
                        .lineSpacing(2)
                        .foregroundStyle(.primary.opacity(0.62))
                        .padding(.horizontal, inset)
                        .padding(.bottom, roomy ? 17 : 14)

                    fields(roomy: roomy, inset: inset)

                    if let msg = statusMessage, !msg.isEmpty {
                        Text(msg)
                            .font(Theme.Text.meta)
                            .foregroundStyle(Theme.Colors.secondaryText)
                            .padding(.horizontal, inset)
                            .padding(.top, 12)
                    }

                    primaryCTA
                        .id(Self.continueID)
                        .padding(.top, roomy ? 22 : 18)

                    Button("About Études") { showAboutEtudes = true }
                        .font(Theme.Text.body)
                        .foregroundStyle(Theme.Colors.accent)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .buttonStyle(.plain)
                        .padding(.top, roomy ? 19 : 13)

                    SyncTestRestoreCard(profileName: profile?.name ?? "", placement: .foot)
                }
                .frame(maxWidth: 464)
                .padding(.horizontal, roomy ? 32 : 22)
                .padding(.top, roomy ? 32 : 22)
                .padding(.bottom, max(12, (roomy ? 100 : 40) - area.safeAreaInsets.bottom))
                .frame(maxWidth: .infinity, minHeight: area.size.height)
            }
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

    private func header(roomy: Bool) -> some View {
        let compact = showingRestore && !roomy
        return VStack(spacing: 0) {
            EtudesRepeatMark()
                .aspectRatio(533.0 / 620.0, contentMode: .fit)
                .frame(height: roomy ? 71 : compact ? 41 : 54)
                .foregroundStyle(scheme == .dark ? .white.opacity(0.86) : Color(red: 0.30, green: 0.295, blue: 0.285))
                .accessibilityHidden(true)
                .padding(.bottom, roomy ? 28 : compact ? 15 : 22)

            Text("Welcome to Études")
                .font(.system(size: titleSize * (roomy ? 1.2 : 1), weight: .semibold))
                .tracking(-1)
                .accessibilityAddTraits(.isHeader)

            Text("A practice journal that grows with you.")
                .font(roomy ? .title3 : .body)
                .foregroundStyle(.primary.opacity(0.6))
                .padding(.top, roomy ? 10 : 8)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    private func fields(roomy: Bool, inset: CGFloat) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 10))
        let surface = RoundedRectangle(cornerRadius: 19, style: .continuous)
        return VStack(alignment: .leading, spacing: 0) {
            fieldRow(.name, label: "Your name", hint: "Display name", text: $name)
                .submitLabel(.next)
                .onSubmit { field = .instrument }
                .padding(.top, roomy ? 19 : 16)
                .padding(.bottom, roomy ? 14 : 11)
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                layout {
                    fieldRow(.instrument, label: "First instrument", hint: "e.g. Piano, Bass, Clarinet", text: $newInstrumentName)
                        .submitLabel(.done)
                    addButton
                }
                if !profileInstruments.isEmpty { addedInstruments }
            }
            .padding(.top, roomy ? 19 : 16)
            .padding(.bottom, roomy ? 14 : 11)
        }
        .padding(.horizontal, inset)
        .background(Theme.Colors.surface(scheme), in: surface)
        .overlay(surface.strokeBorder(Theme.Colors.cardStroke(scheme)))
    }

    private func fieldRow(_ target: Field, label: String, hint: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.system(size: labelSize, weight: .semibold))
                .foregroundStyle(field == target ? EntryStyle.privacy : Color.primary.opacity(0.71))
                .onTapGesture { field = target }
                .accessibilityHidden(true)
            TextField(hint, text: text, prompt: Text(hint).foregroundColor(Color.primary.opacity(0.5)))
                .textFieldStyle(.plain)
                .focused($field, equals: target)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .font(.body)
                .tint(EntryStyle.privacy)
                .frame(minHeight: 35)
                .accessibilityLabel(label)
                .accessibilityIdentifier(hint)
        }
    }

    private var addButton: some View {
        let empty = trimmedInstrument.isEmpty
        return Button {
            addInstrumentIfValid()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "plus").font(.footnote.weight(.semibold))
                Text("Add").font(Theme.Text.body.weight(.semibold))
            }
            .foregroundStyle(empty ? Color.primary.opacity(0.49) : Theme.Colors.accent)
            .padding(.horizontal, 12)
            .frame(minWidth: 72, minHeight: 34)
            .background(empty ? Color.primary.opacity(0.05) : EntryStyle.link.opacity(0.11), in: Capsule())
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(WelcomeButtonStyle())
        .fixedSize()
        .disabled(empty)
        .accessibilityLabel("Add")
    }

    private var addedInstruments: some View {
        let tints = [EntryStyle.privacy, EntryStyle.link, Color(red: 0.55, green: 0.36, blue: 0.17)]
        return VStack(alignment: .leading, spacing: 7) {
            Text("Added").font(Theme.Text.meta).foregroundStyle(.secondary)
            PillFlowLayout(spacing: 7) {
                ForEach(Array(profileInstruments.prefix(3).enumerated()), id: \.element.objectID) { index, instrument in
                    let tint = tints[index]
                    Text(instrument.name ?? "")
                        .font(.system(size: labelSize, weight: .semibold))
                        .foregroundStyle(tint)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(tint.opacity(0.11), in: RoundedRectangle(cornerRadius: 15))
                }
            }
        }
        .padding(.bottom, 5)
    }

    private var primaryCTA: some View {
        let enabled = canContinue && !isCompleting
        return Button {
            completeIfPossible()
        } label: {
            Text("Continue")
                .font(.headline)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: WideWindow.isRoomy ? 54 : 52)
                .foregroundStyle(enabled ? .white : EntryStyle.privacy.opacity(0.82))
                .background(enabled ? Theme.Colors.primaryAction : EntryStyle.privacy.opacity(0.115),
                            in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(WelcomeButtonStyle())
        .disabled(!enabled)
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

/// The disabled colours already include their tint. PlainButtonStyle would dim them again.
private struct WelcomeButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.65 : 1)
    }
}

/// The repeat sign in the app icon, without the icon's surrounding square.
private struct EtudesRepeatMark: Shape {
    func path(in rect: CGRect) -> Path {
        // Coordinates relative to the 533 × 620 px mark in the 1024 px artwork.
        var path = Path()
        for y: CGFloat in [89, 380] {
            path.addEllipse(in: CGRect(x: 0, y: y, width: 133, height: 133))
        }
        let corners = CGSize(width: 34, height: 34)
        path.addRoundedRect(in: CGRect(x: 243, y: 0, width: 113, height: 620), cornerSize: corners)
        path.addRoundedRect(in: CGRect(x: 422, y: 0, width: 111, height: 620), cornerSize: corners)
        return path.applying(CGAffineTransform(scaleX: rect.width / 533, y: rect.height / 620))
    }
}
