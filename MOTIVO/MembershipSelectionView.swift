//
//  MembershipSelectionView.swift
//  MOTIVO
//
//  M9B: User-facing Études Connected membership selection and StoreKit actions.
//

import SwiftUI
import StoreKit

struct MembershipSelectionView: View {
    @EnvironmentObject private var membershipStore: ConnectedMembershipStore
    @EnvironmentObject private var auth: AuthManager
    @EnvironmentObject private var attestation: MembershipAttestationCoordinator
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase

    let onAuthenticationRequired: () -> Void
    let onJoinComplete: () -> Void

    @State private var selectedProductID: String?
    @State private var notice: MembershipNotice?

    /// Holds the server-issued binding token and whose it is, and runs the
    /// step between Continue and StoreKit. The token is **never generated
    /// here** — it is the server's to issue (B-24), and a client-minted value
    /// would be a token nobody recorded.
    @StateObject private var preparation = PurchasePreparation()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.xxl) {
                membershipOptions
                actionSection
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.top, Theme.Spacing.xxl)
            .padding(.bottom, Theme.Spacing.xxl)
            .frame(maxWidth: .infinity, alignment: .leading)
            // The same column as the page before it, where the window is wide.
            .wideWindowColumn()
        }
        .appBackground()
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Études Connected")
                    .font(Theme.Text.pageTitle)
                    .foregroundStyle(.primary)
            }
        }
        .onAppear {
            selectDefaultProductIfNeeded()

            if membershipStore.isEntitled {
                DispatchQueue.main.async {
                    onJoinComplete()
                }
                return
            }

            // Fetch the binding token now, so it is in hand before the member
            // taps Subscribe. Doing it here rather than inside the purchase
            // keeps a network round trip off the purchase path -- C-13's hazard
            // is exactly a purchase that stalls behind something else.
            Task { await loadBindingToken() }

            // FOUNDING 500. Offers and eligibility are re-asked every time this
            // screen opens. Apple's answer changes when the customer subscribes,
            // and a cached `true` promises a free year to somebody who will be
            // charged -- so it is refreshed here rather than trusted from launch.
            Task { await membershipStore.refreshOffers() }
        }
        .onChange(of: scenePhase) { _, phase in
            // And on return to the foreground, since a subscription can be
            // started elsewhere -- the App Store page, Settings, another device --
            // while this screen sits open behind them.
            guard phase == .active else { return }
            Task { await membershipStore.refreshOffers() }
        }
        .onChange(of: membershipStore.products.map(\.id)) { _, _ in
            selectDefaultProductIfNeeded()
        }
        // C-218. Leaving stops a preparation that has not reached StoreKit.
        .onDisappear { preparation.cancel() }
        // A token belongs to the account it was issued to.
        .onChange(of: auth.backendUserID) { _, _ in preparation.discardBinding() }
        .alert(item: $notice) { notice in
            // C-218. No backend account on this device: trying again cannot
            // help, signing in again can.
            if notice.offersSignIn {
                return Alert(
                    title: Text(notice.title),
                    message: Text(notice.message),
                    primaryButton: .default(Text("Sign In Again")) { onAuthenticationRequired() },
                    secondaryButton: .cancel(Text("Not Now"))
                )
            }
            return Alert(
                title: Text(notice.title),
                message: Text(notice.message),
                dismissButton: .default(Text("OK"))
            )
        }
    }

    @ViewBuilder
    private var membershipOptions: some View {
        if let monthlyProduct = membershipStore.monthlyProduct,
           let annualProduct = membershipStore.annualProduct {
            VStack(spacing: Theme.Spacing.l) {
                membershipOption(
                    product: monthlyProduct,
                    cadence: "per month"
                )

                membershipOption(
                    product: annualProduct,
                    cadence: "per year"
                )
            }
        } else if membershipStore.isLoadingProducts {
            HStack {
                Spacer()
                ProgressView()
                Spacer()
            }
            .frame(minHeight: 180)
        } else {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Text("Membership options are unavailable.")
                    .font(Theme.Text.body.weight(.semibold))
                    .foregroundStyle(.primary)

                if let error = membershipStore.productLoadError {
                    Text(error.localizedDescription)
                        .font(Theme.Text.meta)
                        .foregroundStyle(Theme.Colors.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.Spacing.card)
            .background(Color(.systemBackground))
            .clipShape(
                RoundedRectangle(
                    cornerRadius: Theme.Radius.card,
                    style: .continuous
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: Theme.Radius.card,
                    style: .continuous
                )
                .stroke(
                    Theme.Colors.stroke(colorScheme).opacity(0.72),
                    lineWidth: 1
                )
            }
        }
    }

    private func membershipOption(
        product: Product,
        cadence: String
    ) -> some View {
        let isSelected = selectedProductID == product.id

        return Button {
            selectedProductID = product.id
        } label: {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.m) {
                    Text(product.displayName)
                        .font(Theme.Text.pageTitle)
                        .foregroundStyle(.primary)

                    Spacer()

                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(
                            isSelected
                            ? Theme.Colors.primaryAction
                            : Theme.Colors.secondaryText
                        )
                        .accessibilityHidden(true)
                }

                // FOUNDING 500. Apple's introductory offer, described honestly:
                // a free period is never shown without the price, cadence,
                // renewal and cancellation that follow it.
                switch ConnectedOfferPresentation.copy(
                    for: product,
                    isEligible: membershipStore.isEligibleForIntroOffer,
                    cadence: cadence
                ) {
                case let .standard(price, cadence, renewalNotice, cancellationNotice):
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Text(price)
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.primary)

                        Text(cadence)
                            .font(Theme.Text.body)
                            .foregroundStyle(Theme.Colors.secondaryText)

                        Text(renewalNotice)
                            .font(Theme.Text.meta)
                            .foregroundStyle(Theme.Colors.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(cancellationNotice)
                            .font(Theme.Text.meta)
                            .foregroundStyle(Theme.Colors.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                case let .freeTrial(duration, thenPrice, cadence, renewalNotice, cancellationNotice):
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Text("Free for \(duration)")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.primary)

                        Text("then \(thenPrice) \(cadence)")
                            .font(Theme.Text.body)
                            .foregroundStyle(Theme.Colors.secondaryText)

                        Text(renewalNotice)
                            .font(Theme.Text.meta)
                            .foregroundStyle(Theme.Colors.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(cancellationNotice)
                            .font(Theme.Text.meta)
                            .foregroundStyle(Theme.Colors.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.Spacing.card)
            .background(Color(.systemBackground))
            .clipShape(
                RoundedRectangle(
                    cornerRadius: Theme.Radius.card,
                    style: .continuous
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: Theme.Radius.card,
                    style: .continuous
                )
                .stroke(
                    isSelected
                    ? Theme.Colors.primaryAction.opacity(0.72)
                    : Theme.Colors.stroke(colorScheme).opacity(0.72),
                    lineWidth: isSelected ? 1.5 : 1
                )
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
    }

    private var actionSection: some View {
        VStack(spacing: Theme.Spacing.l) {
            Button {
                purchaseSelectedProduct()
            } label: {
                Group {
                    if membershipStore.isPurchasing || preparation.isPreparing {
                        ProgressView()
                            .tint(Theme.Colors.primaryAction)
                    } else {
                        Text("Continue")
                    }
                }
                .font(Theme.Text.body.weight(.semibold))
                .foregroundStyle(Theme.Colors.primaryAction.opacity(0.92))
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(
                    RoundedRectangle(
                        cornerRadius: Theme.Radius.control,
                        style: .continuous
                    )
                    .fill(Theme.Colors.primaryAction.opacity(0.18))
                )
            }
            .buttonStyle(.plain)
            // `isLoadingProducts` joins the condition deliberately: during a
            // reload the prices and eligibility on screen are the OLD ones, and
            // eligibility has already been invalidated to false. Letting a
            // purchase start there would charge against copy that is mid-flight.
            .disabled(
                selectedProduct == nil
                || preparation.isPreparing
                || membershipStore.isPurchasing
                || membershipStore.isRestoringPurchases
                || membershipStore.isLoadingProducts
            )
            .opacity(
                selectedProduct == nil || membershipStore.isLoadingProducts ? 0.55 : 1
            )

            Button {
                restorePurchases()
            } label: {
                Group {
                    if membershipStore.isRestoringPurchases {
                        ProgressView()
                    } else {
                        Text("Restore Purchases")
                    }
                }
                .font(Theme.Text.body.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .disabled(
                membershipStore.isPurchasing
                || membershipStore.isRestoringPurchases
            )

            LegalLinksFooter()
        }
    }

    private var selectedProduct: Product? {
        guard let selectedProductID else { return nil }

        if membershipStore.monthlyProduct?.id == selectedProductID {
            return membershipStore.monthlyProduct
        }

        if membershipStore.annualProduct?.id == selectedProductID {
            return membershipStore.annualProduct
        }

        return nil
    }

    private func selectDefaultProductIfNeeded() {
        guard selectedProduct == nil else { return }

        selectedProductID = membershipStore.monthlyProduct?.id
            ?? membershipStore.annualProduct?.id
    }

    /// Obtains this identity's server-issued binding token.
    ///
    /// Fetched when the screen appears so the token is in hand before the member
    /// taps Subscribe -- keeping a network round trip off the purchase path,
    /// which is exactly C-13's hazard.
    private func loadBindingToken() async {
        await preparation.preload(currentOwner: { connectedOwner }, fetchToken: { await fetchBindingToken() })
    }

    /// The Connected account on this device now, as the binding service
    /// would see it; nil when there is none.
    private var connectedOwner: String? {
        guard auth.hasConnectedIdentity else { return nil }
        return auth.backendUserID?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func fetchBindingToken() async -> UUID? {
        if case .success(let token) = await MembershipBindingService.ensureBindingToken(
            auth: auth, reason: "membershipSelection"
        ) {
            return token
        }
        return nil
    }

    /// **THE GATE. A NEW PURCHASE WITHOUT A BINDING TOKEN IS NOT PERMITTED.**
    ///
    /// Pure and static so "no token means no StoreKit call" is a unit-testable
    /// fact rather than a claim about control flow.
    ///
    /// Corrected 2026-08-23: an earlier revision purchased anyway and let the
    /// server's legacy-claim path bind it later. **The legacy path exists for
    /// subscriptions that PREDATE bound purchase, not as a fallback for new
    /// ones** — its safety argument is that the token-less population is finite
    /// and shrinking, and minting new members into it makes that population
    /// unbounded and permanent.
    ///
    /// Blocking costs a second tap. **No purchase is initiated, so no money
    /// moves**, which is why the earlier "lost sale" framing was wrong.
    ///
    /// Since C-218 the paywall decides through
    /// `PurchasePreparation.readiness`, which adds whose token it is and
    /// whether the person has left; this is the same rule for a bare token.
    static func purchaseReadiness(bindingToken: UUID?) -> PurchaseReadiness {
        guard let bindingToken else { return .blockedNoBindingToken }
        return .ready(bindingToken)
    }

    /// Calm, retryable, and explicit that nothing was charged — because nothing
    /// was: StoreKit is never reached in this state.
    static func bindingUnavailableNotice() -> MembershipNotice {
        MembershipNotice(
            title: "Setup unavailable",
            message: "We couldn't finish preparing your membership. Nothing has been charged — please check your connection and try again."
        )
    }

    /// C-218. Sign in with Apple succeeded but the account sign-in behind it
    /// did not, so this device holds no backend account. Trying again cannot
    /// work; a fresh sign-in can.
    static func signInIncompleteNotice() -> MembershipNotice {
        MembershipNotice(
            title: "Sign-in didn’t finish",
            message: "Nothing has been charged. Check your connection, then sign in again.",
            offersSignIn: true
        )
    }

    /// What to say when a purchase is blocked for want of a binding token.
    static func blockedNotice(hasConnectedIdentity: Bool) -> MembershipNotice {
        hasConnectedIdentity ? bindingUnavailableNotice() : signInIncompleteNotice()
    }

    private func purchaseSelectedProduct() {
        guard let selectedProduct else { return }

        Task {
            // Waits for a sign-in still in flight, makes sure the token is
            // this account's, and stops if the paywall has been left
            // (`PurchasePreparation`). The button is busy meanwhile.
            let readiness = await preparation.prepare(
                isSigningIn: { auth.isSigningIn },
                currentOwner: { connectedOwner },
                fetchToken: { await fetchBindingToken() }
            )

            switch readiness {
            case .abandoned:
                // The person left, or a preparation was already running.
                // RETURNS BEFORE STOREKIT, and says nothing.
                return
            case .blockedNoBindingToken:
                // RETURNS BEFORE STOREKIT. No purchase is attempted, no money
                // moves, and the member can tap again or sign in again.
                notice = Self.blockedNotice(hasConnectedIdentity: auth.hasConnectedIdentity)
                return
            case .ready:
                break
            }
            guard case .ready(let token) = readiness else { return }

            let outcome = await membershipStore.purchase(
                selectedProduct,
                appAccountToken: token
            )

            switch outcome {
            case .verified:
                // F10. THE PURCHASE SUCCEEDED. Attestation tells the SERVER about
                // it, and whatever the server says, the purchase is not undone
                // and must never be reported as having failed.
                await attestation.attestIfNeeded(
                    auth: auth,
                    isLocallyEntitled: membershipStore.isEntitled,
                    reason: "purchase",
                    force: true
                )
                if let pending = Self.postPurchaseNotice(for: attestation.lastOutcome) {
                    notice = pending
                }
                await MainActor.run {
                    onJoinComplete()
                }

            case .unverified:
                notice = MembershipNotice(
                    title: "Purchase unavailable",
                    message: "The purchase could not be verified."
                )

            case .pending:
                notice = MembershipNotice(
                    title: "Purchase pending",
                    message: "Your purchase is pending. Études will update when it is approved."
                )

            case .userCancelled:
                break

            case .failed(let error):
                notice = MembershipNotice(
                    title: "Purchase unavailable",
                    message: error.localizedDescription
                )
            }
        }
    }

    private func restorePurchases() {
        Task {
            await membershipStore.restorePurchases()

            if let error = membershipStore.restoreError {
                notice = MembershipNotice(
                    title: "Restore unavailable",
                    message: error.localizedDescription
                )
            } else if membershipStore.isEntitled {
                // A restore is user-initiated, so it forces attestation past the
                // cooldown: this is exactly the returning member the server may
                // not know about yet.
                await attestation.attestIfNeeded(
                    auth: auth,
                    isLocallyEntitled: true,
                    reason: "restorePurchases",
                    force: true
                )
                await MainActor.run {
                    onJoinComplete()
                }
            } else {
                notice = MembershipNotice(
                    title: "No membership found",
                    message: "No active Études Connected membership was found."
                )
            }
        }
    }
}

extension MembershipSelectionView {
    /// F10 — WHAT THE MEMBER IS TOLD AFTER A **SUCCESSFUL** PURCHASE.
    ///
    /// Pure and static so the mapping is unit-testable without StoreKit, a
    /// network or a view.
    ///
    /// **`nil` MEANS SAY NOTHING, AND IT IS THE COMMON CASE.** The purchase
    /// worked and membership was established; interrupting that with an alert
    /// would be noise. Only two situations earn a word, and neither is phrased
    /// as a failure:
    ///
    ///   - **pending** — Apple accepted the binding and has not surfaced it yet.
    ///     This finishes by itself on a later attestation, which runs on every
    ///     foreground. **It is propagation, not an error**, so it gets a calm
    ///     sentence and no action to take. Inventing destructive or alarming
    ///     semantics for a delay is exactly what this row exists to prevent.
    ///   - **conflict / terminal refusal** — the subscription is bound to a
    ///     different Etudes account, or Apple will never bind it. The member
    ///     cannot fix this alone and must not be told to try again.
    ///
    /// Everything else -- transport failures, Apple briefly unavailable -- is
    /// silent: the next foreground retries, and the member has nothing to do.
    static func postPurchaseNotice(
        for outcome: MembershipAttestationService.Outcome?
    ) -> MembershipNotice? {
        switch outcome {
        case .pending:
            return MembershipNotice(
                title: "Finishing setup",
                message: "Your membership is being confirmed. This completes on its own — no action needed."
            )
        case .conflict:
            return MembershipNotice(
                title: "Membership already in use",
                message: "This subscription is already linked to a different Études account. Your purchase is safe. Please contact support so we can sort it out."
            )
        case .terminalRefusal, .claimRefused(_, terminal: true):
            return MembershipNotice(
                title: "We couldn't link this subscription",
                message: "Your purchase is safe. Please contact support so we can link it to your Études account."
            )
        default:
            // Includes established, alreadyEstablished, appleUnavailable,
            // transport, ineligible and nil. Nothing to say and nothing to do.
            return nil
        }
    }
}

/// Whether a NEW Connected purchase may be initiated at all.
enum PurchaseReadiness: Equatable {
    case ready(UUID)
    /// The server-issued binding token is absent. **StoreKit must not be
    /// called.** Recoverable: the member retries and nothing has been charged.
    case blockedNoBindingToken
    /// The person left the paywall while it was preparing, or a preparation
    /// was already running. **StoreKit must not be called**, and nothing is
    /// shown.
    case abandoned
}

struct MembershipNotice: Identifiable {
    let id = UUID()
    let title: String
    let message: String
    /// The alert offers "Sign In Again" (C-218).
    var offersSignIn: Bool = false
}
