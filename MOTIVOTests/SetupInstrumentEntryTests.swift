//
//  SetupInstrumentEntryTests.swift
//  MOTIVOTests
//
//  C-229: Continue on the first-run page accepts an instrument still typed
//  in the field. These test the rule Add and Continue share; that Continue
//  calls it is one source check at the foot. Not seen: the tap on a screen.
//

import XCTest
@testable import Etudes

final class SetupInstrumentEntryTests: XCTestCase {

    func testEmptyOrSpacesIsNothing() {
        XCTAssertEqual(SetupInstrumentEntry.typed("", existing: []), .nothing)
        XCTAssertEqual(SetupInstrumentEntry.typed("  \n", existing: ["Piano"]), .nothing)
    }

    func testNewNameIsTrimmed() {
        XCTAssertEqual(SetupInstrumentEntry.typed("  Bass Guitar ", existing: ["Piano"]), .new("Bass Guitar"))
    }

    func testDuplicateIgnoresCaseAndSpaces() {
        XCTAssertEqual(SetupInstrumentEntry.typed("piano", existing: ["Piano"]), .alreadyListed)
        XCTAssertEqual(SetupInstrumentEntry.typed(" PIANO ", existing: ["Cello", "Piano "]), .alreadyListed)
    }

    func testContinueNeedsAName() {
        XCTAssertFalse(SetupInstrumentEntry.canContinue(name: " ", typed: "Piano", existing: []))
        XCTAssertFalse(SetupInstrumentEntry.canContinue(name: "", typed: "", existing: ["Piano"]))
    }

    func testContinueNeedsAnInstrumentListedOrTyped() {
        XCTAssertFalse(SetupInstrumentEntry.canContinue(name: "Ana", typed: "  ", existing: []))
        XCTAssertTrue(SetupInstrumentEntry.canContinue(name: "Ana", typed: "Piano", existing: []))
        XCTAssertTrue(SetupInstrumentEntry.canContinue(name: "Ana", typed: "", existing: ["Piano"]))
        XCTAssertTrue(SetupInstrumentEntry.canContinue(name: "Ana", typed: "piano", existing: ["Piano"]))
    }

    /// Continue adds the typed instrument by the Add button's own route,
    /// before it saves the name or finishes.
    func testContinueAddsTheTypedInstrumentFirst() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/AppSetUpView.swift"), encoding: .utf8)
        let body = try XCTUnwrap(source.range(of: "private func completeIfPossibleAsync() async {"))
        let rest = source[body.upperBound...]
        let add = try XCTUnwrap(rest.range(of: "guard addInstrumentIfValid() else { return }"))
        let saveName = try XCTUnwrap(rest.range(of: "p.name = trimmedName"))
        XCTAssertLessThan(add.lowerBound, saveName.lowerBound)
    }
}
