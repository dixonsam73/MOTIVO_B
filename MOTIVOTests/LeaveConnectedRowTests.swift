//
//  LeaveConnectedRowTests.swift
//  MOTIVOTests
//
//  C-244. Leave Connected was offered only in the Account layout a current
//  member sees. Someone holding a sign-in without Connected access (lapsed,
//  or refused by the age check) saw the other layout, where the only way
//  out was Delete Account. The row now goes by the sign-in, in both layouts.
//

import XCTest
@testable import Etudes

final class LeaveConnectedRowTests: XCTestCase {
    private func profile() throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("MOTIVO/ProfileView.swift"), encoding: .utf8)
    }

    private func body(of name: String, in source: String) throws -> String {
        let start = try XCTUnwrap(source.range(of: "private var \(name): some View {"))
        let rest = source[start.upperBound...]
        let end = rest.range(of: "\n     }\n")?.lowerBound ?? rest.endIndex
        return String(rest[..<end])
    }

    /// Both Account layouts carry the one row, directly above the destructive button.
    func testBothAccountLayoutsShowTheRowAboveTheDestructiveButton() throws {
        let source = try profile()
        for layout in ["connectedPromoSection", "appSettingsSection"] {
            let text = try body(of: layout, in: source)
            XCTAssertTrue(text.contains("leaveConnectedRow\n\n                 eraseAllEtudesDataButton"), layout)
            XCTAssertEqual(text.components(separatedBy: "leaveConnectedRow").count - 1, 1, layout)
        }
        XCTAssertEqual(source.components(separatedBy: "Text(\"Leave Connected\")").count - 1, 1, "one shared row")
        XCTAssertEqual(source.components(separatedBy: ".alert(\"Leave Connected?\"").count - 1, 1, "one confirmation")
    }

    /// The row goes by the held sign-in alone: no membership, mode or age test.
    func testTheRowIsShownForAHeldSignInAndNothingElse() throws {
        let row = try body(of: "leaveConnectedRow", in: try profile())
        XCTAssertTrue(row.contains("if auth.hasConnectedIdentity {"))
        for gate in ["appModeManager", "isEntitled", "canViewFeed", "ConnectedAgeGate", "membershipStore"] {
            XCTAssertFalse(row.contains(gate), gate)
        }
        // Confirming leaves; cancelling does nothing.
        XCTAssertTrue(row.contains("Button(\"Leave Connected\") { auth.leaveConnected() }"))
        XCTAssertTrue(row.contains("Button(\"Cancel\", role: .cancel) {}"))
    }

    /// Account deletion is still decided by the sign-in, never by membership,
    /// so it stays available before leaving and becomes the local erase after.
    func testTheDestructiveButtonStillGoesByTheSignIn() throws {
        let source = try profile()
        XCTAssertTrue(source.contains("return auth.hasConnectedIdentity ? \"Delete Account & All Études Data\" : \"Erase All Études Data\""))
        XCTAssertTrue(source.contains("guard auth.hasConnectedIdentity else {"))
    }
}
