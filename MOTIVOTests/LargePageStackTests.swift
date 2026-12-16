import XCTest
import SwiftUI
@testable import Etudes

/// The three largest pages build their content in a body of its own.
///
/// Found 2026-11-29 on Device A: an unoptimised build made with Xcode 27.2
/// overflowed the main thread's 1 MB stack the first time the Timer
/// appeared. Measured on the simulator (main-thread stack high-water mark,
/// Debug): Timer 880 KB, entry editor 800 KB, review page 784 KB before;
/// 432 to 496 KB after. The simulator's own stack is 8 MB, so it never
/// crashes there: a device is the only place this shows.
final class LargePageStackTests: XCTestCase {

    /// A view with a kilobyte of stored values, standing in for a page's
    /// content.
    private struct Large: View {
        var payload: (Int64, Int64, Int64, Int64, Int64, Int64, Int64, Int64) = (0, 0, 0, 0, 0, 0, 0, 0)
        var more: (Large8, Large8, Large8, Large8, Large8, Large8, Large8, Large8, Large8, Large8, Large8, Large8, Large8, Large8, Large8) = (
            Large8(), Large8(), Large8(), Large8(), Large8(), Large8(), Large8(), Large8(),
            Large8(), Large8(), Large8(), Large8(), Large8(), Large8(), Large8())
        var body: some View { Color.clear }
    }
    private struct Large8 {
        var payload: (Int64, Int64, Int64, Int64, Int64, Int64, Int64, Int64) = (0, 0, 0, 0, 0, 0, 0, 0)
    }

    /// The mechanism: written inline, the content is part of its container
    /// by value; wrapped, the container holds only a closure.
    func testAContainerHoldsOnlyAClosureForContentBuiltInItsOwnBody() {
        XCTAssertGreaterThanOrEqual(MemoryLayout<Large>.size, 1024)
        XCTAssertGreaterThanOrEqual(MemoryLayout<VStack<Large>>.size, 1024, "inline, the container carries the content")

        let closure = MemoryLayout<() -> Void>.size
        XCTAssertEqual(MemoryLayout<BuiltInItsOwnBody<Large>>.size, closure)
        XCTAssertLessThan(MemoryLayout<VStack<BuiltInItsOwnBody<Large>>>.size, 64, "wrapped, it carries a closure")
        XCTAssertEqual(MemoryLayout<EntryEditorPage<Large, Large>>.size,
                       MemoryLayout<EntryEditorPage<EmptyView, EmptyView>>.size,
                       "The shared editor page must carry both its summary and content as closures")
    }

    func testTheTimerTheEditorAndTheReviewPageBuildTheirContentSeparately() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        func source(_ name: String) throws -> String {
            try String(contentsOf: root.appendingPathComponent("MOTIVO/\(name)"), encoding: .utf8)
        }

        let timer = try source("PracticeTimerView.swift")
        XCTAssertTrue(timer.contains("BuiltInItsOwnBody {\n                                        mainContent(sideBySide: sideBySide, listInColumn: listPlace == .column, short: short)"))
        XCTAssertTrue(timer.contains("BuiltInItsOwnBody {\n                                openSectionsPanel("))
        XCTAssertTrue(timer.contains("BuiltInItsOwnBody { listBeneathColumns }"))

        let page = try source("EntryEditorPage.swift")
        XCTAssertTrue(page.contains("BuiltInItsOwnBody { content() }"))
        for file in ["AddEditSessionView.swift", "PostRecordDetailsView.swift"] {
            XCTAssertTrue(try source(file).contains("EntryEditorPage("), file)
        }
    }
}
