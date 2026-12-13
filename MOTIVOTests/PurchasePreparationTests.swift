import XCTest
@testable import Etudes

/// C-218. Between Continue and StoreKit: nothing starts after the person
/// leaves, and a token is only ever used for the account it was issued to.
@MainActor
final class PurchasePreparationTests: XCTestCase {
    private let a = "aaaaaaaa-0000-0000-0000-000000000001"
    private let b = "bbbbbbbb-0000-0000-0000-000000000002"
    private let tokenA = UUID()
    private let tokenB = UUID()

    // MARK: The gate

    func testGate() {
        let held = OwnedBindingToken(token: tokenA, owner: a)
        XCTAssertEqual(PurchasePreparation.readiness(binding: held, currentOwner: a, isCancelled: false), .ready(tokenA))
        XCTAssertEqual(PurchasePreparation.readiness(binding: nil, currentOwner: a, isCancelled: false), .blockedNoBindingToken)
        XCTAssertEqual(PurchasePreparation.readiness(binding: held, currentOwner: b, isCancelled: false), .blockedNoBindingToken,
                       "another account's token is no token")
        XCTAssertEqual(PurchasePreparation.readiness(binding: held, currentOwner: nil, isCancelled: false), .blockedNoBindingToken,
                       "signed out")
        XCTAssertEqual(PurchasePreparation.readiness(binding: held, currentOwner: a, isCancelled: true), .abandoned,
                       "left: not even with a good token")
    }

    // MARK: Leaving during preparation

    func testLeavingWhileSignInIsStillRunningNeverReachesReady() async {
        let prep = PurchasePreparation()
        var signingIn = true
        var fetches = 0
        async let result = prep.prepare(
            isSigningIn: { signingIn },
            currentOwner: { self.a },
            fetchToken: { fetches += 1; return self.tokenA },
            pollNanoseconds: 5_000_000, maxPolls: 2_000)
        await waitUntil { prep.isPreparing }
        prep.cancel()               // the paywall's onDisappear
        signingIn = false           // sign-in finishes after the person left
        let readiness = await result
        XCTAssertEqual(readiness, .abandoned)
        XCTAssertEqual(fetches, 0, "no token is fetched for a paywall nobody is on")
        XCTAssertFalse(prep.isPreparing)
    }

    func testLeavingWhileTheTokenIsBeingFetchedNeverReachesReady() async {
        let prep = PurchasePreparation()
        var release: CheckedContinuation<Void, Never>?
        async let result = prep.prepare(
            isSigningIn: { false },
            currentOwner: { self.a },
            fetchToken: {
                await withCheckedContinuation { release = $0 }
                return self.tokenA
            })
        await waitUntil { release != nil }
        prep.cancel()
        release?.resume()
        let readiness = await result
        XCTAssertEqual(readiness, .abandoned, "the token arrived, the person had gone")
    }

    // MARK: Identity

    func testATokenFetchedForAIsNotKeptOnceBIsSignedIn() async {
        let prep = PurchasePreparation()
        var owner: String? = a
        await prep.preload(currentOwner: { owner }, fetchToken: {
            owner = self.b          // the account changes while the request is out
            return self.tokenA
        })
        XCTAssertNil(prep.binding, "a stale result is dropped")
    }

    func testAHeldTokenForAIsReplacedBeforePurchasingAsB() async {
        let prep = PurchasePreparation()
        var owner: String? = a
        await prep.preload(currentOwner: { owner }, fetchToken: { self.tokenA })
        XCTAssertEqual(prep.binding, OwnedBindingToken(token: tokenA, owner: a))

        owner = b
        let readiness = await prep.prepare(isSigningIn: { false }, currentOwner: { owner },
                                           fetchToken: { self.tokenB })
        XCTAssertEqual(readiness, .ready(tokenB), "B buys with B's token, never A's")
    }

    func testAHeldTokenForAIsRefusedWhenBsCannotBeFetched() async {
        let prep = PurchasePreparation()
        var owner: String? = a
        await prep.preload(currentOwner: { owner }, fetchToken: { self.tokenA })
        owner = b
        let readiness = await prep.prepare(isSigningIn: { false }, currentOwner: { owner }, fetchToken: { nil })
        XCTAssertEqual(readiness, .blockedNoBindingToken)
    }

    func testIdentityChangingDuringTheFinalFetchIsRefused() async {
        let prep = PurchasePreparation()
        var owner: String? = a
        let readiness = await prep.prepare(isSigningIn: { false }, currentOwner: { owner }, fetchToken: {
            owner = self.b
            return self.tokenA
        })
        XCTAssertEqual(readiness, .blockedNoBindingToken)
    }

    func testSignedOutIsRefusedWithoutFetching() async {
        let prep = PurchasePreparation()
        var fetches = 0
        let readiness = await prep.prepare(isSigningIn: { false }, currentOwner: { nil },
                                           fetchToken: { fetches += 1; return self.tokenA })
        XCTAssertEqual(readiness, .blockedNoBindingToken)
        XCTAssertEqual(fetches, 0)
    }

    // MARK: One at a time

    func testASecondTapWhilePreparingDoesNothing() async {
        let prep = PurchasePreparation()
        var release: CheckedContinuation<Void, Never>?
        var fetches = 0
        async let first = prep.prepare(isSigningIn: { false }, currentOwner: { self.a }, fetchToken: {
            fetches += 1
            await withCheckedContinuation { release = $0 }
            return self.tokenA
        })
        await waitUntil { release != nil }
        let second = await prep.prepare(isSigningIn: { false }, currentOwner: { self.a },
                                        fetchToken: { fetches += 1; return self.tokenB })
        XCTAssertEqual(second, .abandoned)
        release?.resume()
        let firstResult = await first
        XCTAssertEqual(firstResult, .ready(tokenA))
        XCTAssertEqual(fetches, 1)
    }

    // MARK: Wiring

    func testThePaywallGoesThroughThePreparationAndStopsItOnLeaving() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/MembershipSelectionView.swift"), encoding: .utf8)
        XCTAssertTrue(source.contains(".onDisappear { preparation.cancel() }"))
        XCTAssertTrue(source.contains("|| preparation.isPreparing"), "busy and disabled while preparing")
        let prepare = try XCTUnwrap(source.range(of: "await preparation.prepare("))
        let purchase = try XCTUnwrap(source.range(of: "await membershipStore.purchase("))
        XCTAssertLessThan(prepare.lowerBound, purchase.lowerBound)
        XCTAssertEqual(source.components(separatedBy: "membershipStore.purchase(").count - 1, 1,
                       "one purchase call, after the preparation")
        let between = source[prepare.upperBound..<purchase.lowerBound]
        XCTAssertTrue(between.contains("guard case .ready(let token) = readiness else { return }"))
    }

    private func waitUntil(_ condition: @MainActor () -> Bool) async {
        for _ in 0..<2_000 where !condition() { await Task.yield(); try? await Task.sleep(nanoseconds: 1_000_000) }
        XCTAssertTrue(condition(), "timed out")
    }
}
