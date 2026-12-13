import Foundation

/// A binding token and the Connected account it was issued to (C-218).
struct OwnedBindingToken: Equatable {
    let token: UUID
    let owner: String
}

/// What the paywall does between the tap on Continue and StoreKit (C-218).
///
/// It waits for a sign-in still in flight, makes sure it holds the binding
/// token of the account signed in *now*, and says whether a purchase may
/// start. It never calls StoreKit. The rule it keeps: no valid binding
/// token, no purchase; and nothing starts after the person has left.
@MainActor
final class PurchasePreparation: ObservableObject {
    /// True from the tap until the answer; the button shows it and is disabled.
    @Published private(set) var isPreparing = false
    /// The token in hand, with whose it is.
    private(set) var binding: OwnedBindingToken?

    private var task: Task<PurchaseReadiness, Never>?

    /// The Connected account on this device now; nil when there is none.
    typealias Owner = @MainActor () -> String?

    /// Fetched when the paywall opens, so the round trip is off the purchase
    /// path. A result for an account that is no longer the one signed in is
    /// dropped.
    func preload(currentOwner: Owner,
                 fetchToken: @MainActor () async -> UUID?) async {
        guard let owner = currentOwner() else { return }
        guard let token = await fetchToken() else { return }
        guard currentOwner() == owner else { return }
        binding = OwnedBindingToken(token: token, owner: owner)
    }

    /// One preparation at a time: a second tap while one runs gets `.abandoned`
    /// and changes nothing.
    func prepare(isSigningIn: @escaping @MainActor () -> Bool,
                 currentOwner: @escaping Owner,
                 fetchToken: @escaping @MainActor () async -> UUID?,
                 pollNanoseconds: UInt64 = 250_000_000,
                 maxPolls: Int = 40) async -> PurchaseReadiness {
        guard !isPreparing else { return .abandoned }
        isPreparing = true
        let work = Task { @MainActor [weak self] () -> PurchaseReadiness in
            guard let self else { return .abandoned }
            // The account sign-in that follows Sign in with Apple may still
            // be running when Continue is tapped.
            var polls = 0
            while isSigningIn(), polls < maxPolls {
                do { try await Task.sleep(nanoseconds: pollNanoseconds) } catch { return .abandoned }
                polls += 1
            }
            if Task.isCancelled { return .abandoned }

            // A token issued to another account is not this account's.
            if let held = self.binding, held.owner != currentOwner() { self.binding = nil }
            if self.binding == nil {
                await self.preload(currentOwner: currentOwner, fetchToken: fetchToken)
            }
            // Checked last, immediately before the caller reaches StoreKit.
            return Self.readiness(binding: self.binding,
                                  currentOwner: currentOwner(),
                                  isCancelled: Task.isCancelled)
        }
        task = work
        let result = await work.value
        task = nil
        isPreparing = false
        return result
    }

    /// Leaving the paywall stops a preparation that has not answered yet. A
    /// purchase already handed to StoreKit is not this object's and is not
    /// touched.
    func cancel() {
        task?.cancel()
    }

    /// Forget the token: the account changed, or signed out.
    func discardBinding() {
        binding = nil
    }

    /// **The gate.** Pure, so each refusal is a unit-testable fact.
    static func readiness(binding: OwnedBindingToken?,
                          currentOwner: String?,
                          isCancelled: Bool) -> PurchaseReadiness {
        if isCancelled { return .abandoned }
        guard let binding, let currentOwner, binding.owner == currentOwner else {
            return .blockedNoBindingToken
        }
        return .ready(binding.token)
    }
}
