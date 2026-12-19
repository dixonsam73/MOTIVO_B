import XCTest
import SwiftUI
@testable import Etudes

/// The manuscript button's icon is a drawing, so its legibility is a matter
/// of its measurements. These pin the ones that matter at the button's size.
final class ManuscriptIconTests: XCTestCase {

    private typealias G = ManuscriptIconGeometry

    func testThereAreFiveStaveLinesEvenlySpaced() {
        XCTAssertEqual(G.lineYs.count, 5)
        XCTAssertEqual(G.lineEndXs.count, 5)
        let pitches = zip(G.lineYs.dropFirst(), G.lineYs).map { $0 - $1 }
        for pitch in pitches { XCTAssertEqual(pitch, pitches[0], accuracy: 0.001) }
    }

    /// The five lines must read as five at the button's real size. With
    /// less than a point and a half between them they begin to close up on
    /// an iPad, whose screen has two device pixels to the point.
    func testTheStaveLinesStayDistinctAtTheButtonsSize() {
        XCTAssertGreaterThanOrEqual(G.clearSpaceBetweenLines, 1.5)
        XCTAssertGreaterThanOrEqual(G.clearSpaceBetweenLines * 2, 3, "at least three clear device pixels on an iPad")
        // And the lines themselves are not hairlines beside the SF Symbols.
        XCTAssertGreaterThanOrEqual(G.stroke, 1.7)
    }

    /// The lines shorten down the stave, and each stops short of the pencil
    /// with clear space, round cap and both strokes allowed for.
    func testEachStaveLineStopsShortOfThePencil() {
        XCTAssertEqual(G.lineEndXs, G.lineEndXs.sorted(by: >), "longest at the top")

        let dx = G.pencilEnd.x - G.pencilTip.x, dy = G.pencilEnd.y - G.pencilTip.y
        let length = (dx * dx + dy * dy).squareRoot()
        let ux = dx / length, uy = dy / length
        // The pencil's stave-side edge: the axis moved half a width across.
        let edgeOrigin = CGPoint(x: G.pencilTip.x + uy * G.pencilHalfWidth, y: G.pencilTip.y - ux * G.pencilHalfWidth)

        for (y, endX) in zip(G.lineYs, G.lineEndXs) {
            let along = (y - edgeOrigin.y) / uy
            guard along >= 0, along <= length else { continue }   // above the pencil's far end
            let edgeX = edgeOrigin.x + ux * along
            let clear = (edgeX - G.stroke / 2) - (endX + G.stroke / 2)
            XCTAssertGreaterThanOrEqual(clear, 0.9, "the line at y \(y) keeps clear of the pencil")
        }
    }

    func testEverythingDrawnIsInsideTheIconsBox() {
        let half = G.stroke / 2
        XCTAssertGreaterThanOrEqual(G.lineStartX - half, 0)
        XCTAssertGreaterThanOrEqual((G.lineYs.min() ?? 0) - half, 0)
        XCTAssertLessThanOrEqual(G.pencilTip.y + half, G.box.height)
        // The pencil's far corner on the right.
        let dx = G.pencilEnd.x - G.pencilTip.x, dy = G.pencilEnd.y - G.pencilTip.y
        let length = (dx * dx + dy * dy).squareRoot()
        let rightmost = G.pencilEnd.x + (-dy / length) * G.pencilHalfWidth + half
        XCTAssertLessThanOrEqual(rightmost, G.box.width + 0.05)
    }

    /// About the size of the SF Symbols it sits beside at 22 pt.
    func testTheIconIsTheSizeOfItsNeighbours() {
        XCTAssertEqual(G.referencePointSize, 22)
        XCTAssertEqual(G.box.width, 26, accuracy: 2)
        XCTAssertEqual(G.box.height, 21, accuracy: 2)
    }

    func testBothManuscriptButtonsUseTheIconAndTheTimerLabelsItManuscript() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        // The Timer's second row of tools (2026-12-13; it was last on the recorder row).
        let row = try String(contentsOf: root.appendingPathComponent("MOTIVO/PracticeTimerView.swift"), encoding: .utf8)
        XCTAssertTrue(row.contains("ManuscriptIcon(pointSize: 22)"))
        XCTAssertTrue(row.contains("timerButtonCaption(\"Manuscript\")"), "named like the other tools")
        XCTAssertTrue(row.contains(".accessibilityLabel(\"Manuscript\")"))
        let editor = try String(contentsOf: root.appendingPathComponent("MOTIVO/AddEditSessionView.swift"), encoding: .utf8)
        let controls = try String(contentsOf: root.appendingPathComponent("MOTIVO/EntryEditorControls.swift"), encoding: .utf8)
        XCTAssertTrue(editor.contains("EntryAttachmentTools("))
        XCTAssertTrue(controls.contains("ManuscriptIcon(pointSize: 24)"))
        XCTAssertFalse(row.contains("pencil.and.scribble"))
        XCTAssertFalse(editor.contains("pencil.and.scribble"))
    }

    // MARK: - Names under the Timer's tools

    /// Samuel, 2026-12-13: every tool on the Timer is named, and the names
    /// stay until the person hides them with Show Tool Labels. (From
    /// 2026-11-21 each name went for good once its tool had been used.)
    /// The two entry buttons share the setting with the tools above them.
    func testEveryTimerToolIsNamedUntilThePersonHidesTheNames() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let timer = try String(contentsOf: root.appendingPathComponent("MOTIVO/PracticeTimerView.swift"), encoding: .utf8)
        for title in ["Details", "Drone", "Metronome", "Tuner", "Manuscript", "List", "Scores", "Attachments"] {
            XCTAssertTrue(timer.contains("timerButtonCaption(\"\(title)\""), title)
        }
        let actions = try String(contentsOf: root.appendingPathComponent("MOTIVO/HomeEntryActions.swift"), encoding: .utf8)
        XCTAssertTrue(timer.contains("HomeEntryActions(showToolLabels: showToolLabels"))
        XCTAssertTrue(actions.contains("\"Add a thought\""))
        XCTAssertTrue(actions.contains("\"Log a past session\""))
        // Drone and Metronome give their place to the long-press hint
        // while it is up (C-243), and to nothing else.
        XCTAssertEqual(timer.components(separatedBy: ", hint: .").count - 1, 2)

        let row = try String(contentsOf: root.appendingPathComponent("MOTIVO/MediaRecorderRowCard.swift"), encoding: .utf8)
        for title in ["Timer", "Audio", "Photo", "Video"] {
            XCTAssertTrue(row.contains("captureCaption(\"\(title)\")"), title)
        }
        // No name depends on whether its tool has been used.
        XCTAssertFalse(timer.contains("hasUsed"))
        XCTAssertFalse(row.contains("hasUsed"))
    }

    /// Home, Journal and Feed share one setting, on by default.
    /// The buttons keep their own accessibility labels.
    func testShowToolLabelsIsOnByDefaultAndHidingKeepsEachNamesSpace() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let folder = root.appendingPathComponent("MOTIVO")
        let declaration = "@AppStorage(\"appSettings_showToolLabels\") private var showToolLabels: Bool = true"
        var readers: [String] = []
        for file in try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            where file.pathExtension == "swift" {
            let source = try String(contentsOf: file, encoding: .utf8)
            if source.contains("appSettings_showToolLabels") {
                readers.append(file.lastPathComponent)
                XCTAssertTrue(source.contains(declaration), file.lastPathComponent)
            }
        }
        XCTAssertEqual(readers.sorted(), ["ContentView.swift", "MediaRecorderRowCard.swift", "PracticeTimerView.swift", "ProfileView.swift"])

        let profile = try String(contentsOf: folder.appendingPathComponent("ProfileView.swift"), encoding: .utf8)
        XCTAssertTrue(profile.contains("Toggle(isOn: $showToolLabels) {\n                     Text(\"Show Tool Labels\")"))

        for name in ["PracticeTimerView.swift", "MediaRecorderRowCard.swift", "HomeEntryActions.swift"] {
            let source = try String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)
            XCTAssertEqual(source.components(separatedBy: ".opacity(showToolLabels ? 1 : 0)").count - 1, 1, name)
            XCTAssertFalse(source.contains("if showToolLabels"), "\(name): a hidden name is not removed from the layout")
            XCTAssertEqual(source.components(separatedBy: "showToolLabels ").count - 1, 1,
                           "\(name): read once, for the names alone")
        }
    }

    // MARK: - Show Manuscript (Profile → Settings)

    /// Samuel, 2026-11-22: a setting like the Timer's other tool settings.
    /// On by default; off hides only the button that starts a NEW sketch on
    /// the Timer, and its name.
    func testShowManuscriptIsATimerToolSettingAndIsOnByDefault() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let profile = try String(contentsOf: root.appendingPathComponent("MOTIVO/ProfileView.swift"), encoding: .utf8)
        XCTAssertTrue(profile.contains("@AppStorage(\"appSettings_showManuscript\") private var showManuscript: Bool = true"))
        XCTAssertTrue(profile.contains("Toggle(isOn: $showManuscript) {\n                     Text(\"Show Manuscript\")"))

        let timer = try String(contentsOf: root.appendingPathComponent("MOTIVO/PracticeTimerView.swift"), encoding: .utf8)
        XCTAssertTrue(timer.contains("@AppStorage(\"appSettings_showManuscript\") private var showManuscriptButton: Bool = true"))
        // Hidden means no button and no name, and the row closes up.
        XCTAssertTrue(timer.contains("if showManuscriptButton {\n                    VStack(spacing: 4) {"))
    }

    /// Off touches nothing else: staged sketches stay on the Timer and open
    /// in the pad, the entry editor and the review page keep their own
    /// manuscript button.
    func testHidingTheButtonHidesNothingElse() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let folder = root.appendingPathComponent("MOTIVO")
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "swift" }
        var readers: [String] = []
        for file in files {
            let source = try String(contentsOf: file, encoding: .utf8)
            if source.contains("appSettings_showManuscript") { readers.append(file.lastPathComponent) }
        }
        XCTAssertEqual(readers.sorted(), ["PracticeTimerView.swift", "ProfileView.swift"])

        let timer = try String(contentsOf: folder.appendingPathComponent("PracticeTimerView.swift"), encoding: .utf8)
        let layout = "private var hasNotebookTools: Bool { showManuscriptButton || showTasksButton || showScoresButton }"
        XCTAssertTrue(timer.contains(layout), "Hiding the last tool also closes the row")
        let outsideLayout = timer.replacingOccurrences(of: layout, with: "")
        XCTAssertEqual(outsideLayout.components(separatedBy: "showManuscriptButton").count - 1, 2,
                       "Only the button and its row may depend on this setting")
    }
}
