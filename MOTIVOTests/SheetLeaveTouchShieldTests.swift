//
//  SheetLeaveTouchShieldTests.swift
//  MOTIVOTests
//
//  C-238. A tap just after Done or Cancel on a picker sheet closed the
//  editor beneath it. Touches are ignored until the sheet has gone.
//

import XCTest
import UIKit
@testable import Etudes

@MainActor
final class SheetLeaveTouchShieldTests: XCTestCase {

    private var windows: [UIWindow] {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
    }

    override func tearDown() async throws {
        SheetLeaveTouchShield.end()
    }

    func testTouchesAreIgnoredFromBeginUntilEnd() throws {
        let before = windows.filter(\.isUserInteractionEnabled)
        try XCTSkipIf(before.isEmpty, "no window in this test host")
        SheetLeaveTouchShield.begin()
        XCTAssertTrue(SheetLeaveTouchShield.isHolding)
        XCTAssertTrue(before.allSatisfy { !$0.isUserInteractionEnabled }, "a tap now reaches nothing")
        SheetLeaveTouchShield.end()
        XCTAssertFalse(SheetLeaveTouchShield.isHolding)
        XCTAssertTrue(before.allSatisfy(\.isUserInteractionEnabled))
    }

    func testAWindowAlreadyOffIsLeftOff() throws {
        let w = UIWindow(frame: .zero)
        w.isUserInteractionEnabled = false
        SheetLeaveTouchShield.begin()
        SheetLeaveTouchShield.end()
        XCTAssertFalse(w.isUserInteractionEnabled)
    }

    func testTheShieldLetsGoByItselfIfTheSheetNeverReports() throws {
        let before = windows.filter(\.isUserInteractionEnabled)
        try XCTSkipIf(before.isEmpty, "no window in this test host")
        SheetLeaveTouchShield.begin()
        let done = expectation(description: "cap")
        DispatchQueue.main.asyncAfter(deadline: .now() + SheetLeaveTouchShield.capSeconds + 0.3) { done.fulfill() }
        wait(for: [done], timeout: SheetLeaveTouchShield.capSeconds + 2)
        XCTAssertFalse(SheetLeaveTouchShield.isHolding, "the app is never left ignoring touches")
        XCTAssertTrue(before.allSatisfy(\.isUserInteractionEnabled))
        XCTAssertLessThanOrEqual(SheetLeaveTouchShield.capSeconds, 1.5)
    }

    func testAnEarlierCapDoesNotCutShortALaterHold() throws {
        let before = windows.filter(\.isUserInteractionEnabled)
        try XCTSkipIf(before.isEmpty, "no window in this test host")
        SheetLeaveTouchShield.begin()
        SheetLeaveTouchShield.end()
        let later = expectation(description: "second hold begins")
        DispatchQueue.main.asyncAfter(deadline: .now() + SheetLeaveTouchShield.capSeconds - 0.3) {
            SheetLeaveTouchShield.begin(); later.fulfill()
        }
        wait(for: [later], timeout: 3)
        let afterFirstCap = expectation(description: "first cap passed")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { afterFirstCap.fulfill() }
        wait(for: [afterFirstCap], timeout: 3)
        XCTAssertTrue(SheetLeaveTouchShield.isHolding)
    }

    // Both editors: every picker sheet reports when it has gone, and the
    // page starts the shield when one is told to close.
    func testBothEditorsShieldTheirPickerSheets() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for file in ["AddEditSessionView.swift", "PostRecordDetailsView.swift"] {
            let s = try String(contentsOf: root.appendingPathComponent("MOTIVO/\(file)"), encoding: .utf8)
            for flag in ["showInstrumentPicker", "showActivityPicker", "showThreadPicker", "showStartPicker", "showDurationPicker"] {
                XCTAssertTrue(s.contains(".sheet(isPresented: $\(flag), onDismiss: { SheetLeaveTouchShield.end() })"), "\(file) \(flag)")
            }
            XCTAssertTrue(s.contains("""
            .shieldsTouchesWhilePickerSheetLeaves(
            """), file)
            XCTAssertTrue(s.contains("pickerUp: showInstrumentPicker || showActivityPicker || showThreadPicker || showStartPicker || showDurationPicker"), file)
        }
    }
}
