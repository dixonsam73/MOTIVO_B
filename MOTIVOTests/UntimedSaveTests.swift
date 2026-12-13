import XCTest
@testable import Etudes

/// Save…: material captured with the timer not started can be saved as a
/// Thought or as a Session with a duration the person enters.
final class UntimedSaveTests: XCTestCase {

    // MARK: Sharing (Samuel, 2026-12-13)

    func testAnythingOpenedBySaveStartsPrivate() {
        for isThought in [true, false] {
            XCTAssertFalse(UntimedSave.sharingStartsOn(openedBySave: true, isThought: isThought, sessionDefaultOn: true))
        }
    }

    func testAddSessionWithNothingCapturedKeepsTheExistingPreference() {
        XCTAssertTrue(UntimedSave.sharingStartsOn(openedBySave: false, isThought: false, sessionDefaultOn: true))
        XCTAssertFalse(UntimedSave.sharingStartsOn(openedBySave: false, isThought: false, sessionDefaultOn: false))
    }

    func testAThoughtStillStartsPrivate() {
        XCTAssertFalse(UntimedSave.sharingStartsOn(openedBySave: false, isThought: true, sessionDefaultOn: true))
    }

    /// The starting value is read once, when the editor loads. Changing
    /// type afterwards must not write the switch.
    func testChangingTypeNeverWritesTheSharingSwitch() throws {
        let aesv = try source("AddEditSessionView.swift")
        XCTAssertEqual(aesv.components(separatedBy: " isPublic = ").count - 1, 2,
                       "isPublic is assigned only when the editor loads (an edit, a new entry)")
        XCTAssertFalse(aesv.contains("onChange(of: entryIsThought)"))
        XCTAssertFalse(aesv.contains("onChange(of: isThoughtMode)"))
    }

    // MARK: Duration

    func testDurationReadsAddDurationUntilOneIsChosen() {
        XCTAssertTrue(UntimedSave.showsAddDuration(openedBySave: true, seconds: 0, chosen: false))
        XCTAssertFalse(UntimedSave.showsAddDuration(openedBySave: true, seconds: 0, chosen: true))
        XCTAssertFalse(UntimedSave.showsAddDuration(openedBySave: true, seconds: 1500, chosen: true))
        XCTAssertFalse(UntimedSave.showsAddDuration(openedBySave: false, seconds: 0, chosen: false))
    }

    func testNoDurationErrorBeforeThePersonHasActed() {
        XCTAssertFalse(UntimedSave.showsDurationError(openedBySave: true, seconds: 0, chosen: false))
        XCTAssertTrue(UntimedSave.showsDurationError(openedBySave: true, seconds: 0, chosen: true))
        XCTAssertFalse(UntimedSave.showsDurationError(openedBySave: true, seconds: 60, chosen: true))
        // Add session with nothing captured is unchanged.
        XCTAssertTrue(UntimedSave.showsDurationError(openedBySave: false, seconds: 0, chosen: false))
    }

    func testASessionCannotBeSavedWithoutADurationAndAnInstrument() {
        XCTAssertFalse(UntimedSave.canSave(isThought: false, hasThoughtContent: true, durationSeconds: 0, hasInstrument: true))
        XCTAssertFalse(UntimedSave.canSave(isThought: false, hasThoughtContent: true, durationSeconds: 1500, hasInstrument: false))
        XCTAssertTrue(UntimedSave.canSave(isThought: false, hasThoughtContent: true, durationSeconds: 1500, hasInstrument: true))
        XCTAssertTrue(UntimedSave.canSave(isThought: true, hasThoughtContent: true, durationSeconds: 0, hasInstrument: false))
        XCTAssertFalse(UntimedSave.canSave(isThought: true, hasThoughtContent: false, durationSeconds: 1500, hasInstrument: true))
    }

    /// The duration is the person's: the only writes are loading an entry,
    /// the new-entry zero, and the picker's Done.
    func testDurationIsNeverTakenFromARecordingOrTheClock() throws {
        let aesv = try source("AddEditSessionView.swift")
        XCTAssertEqual(aesv.components(separatedBy: " durationSeconds = ").count - 1, 2)
        let pickers = try source("AddEditSessionView+Pickers.swift")
        XCTAssertEqual(pickers.components(separatedBy: "durationSeconds = ").count - 1, 1)
        XCTAssertTrue(pickers.contains("durationChosen = true"))
        let details = Mirror(reflecting: UntimedSaveDetails()).children.compactMap(\.label)
        XCTAssertFalse(details.contains(where: { $0.lowercased().contains("duration") }),
                       "the home page hands the editor no duration")
    }

    // MARK: Type

    func testSaveOpensAsAThoughtAndAddSessionWithMaterialAsASession() throws {
        XCTAssertFalse(UntimedSaveDetails().startsAsSession)
        let ptv = try source("PracticeTimerView.swift")
        XCTAssertTrue(ptv.contains("beginSaveThought(asSession: true)"))
        let st = try source("PracticeTimerView+SaveThought.swift")
        XCTAssertTrue(st.contains("handoff.startsAsSession = asSession"))
        XCTAssertTrue(st.contains("untimedDetails: UntimedSaveDetails("))
    }

    func testChangingTypeIsAChangeCancelAsksAbout() {
        let loaded = EditorDraftFingerprint(
            instrument: nil, timestamp: Date(timeIntervalSince1970: 1_800_000_000),
            durationSeconds: 0, activity: 0, activityDetail: "", customActivityName: "",
            threadLabel: nil, isShared: false, notes: "", notesArePrivate: false, focus: nil,
            attachmentIDs: [], attachmentSizes: [], removedAttachmentIDs: [],
            thumbnailID: nil, scoreIDs: [], editedSketches: [:], isThought: true)
        var switched = loaded
        switched.isThought = false
        XCTAssertTrue(EditorDraftFingerprint.shouldConfirmDiscard(baseline: loaded, current: switched))
        XCTAssertFalse(EditorDraftFingerprint.shouldConfirmDiscard(baseline: loaded, current: loaded))
    }

    func testTheCustomActivityNameComesFromTheHomePagesChoice() {
        XCTAssertEqual(UntimedSave.customActivityName(fromChoice: "custom:Rehearsal"), "Rehearsal")
        XCTAssertEqual(UntimedSave.customActivityName(fromChoice: "core:0"), "")
    }

    func testTheNoticeNamesWhatWasSaved() {
        XCTAssertEqual(UntimedSave.savedNoticeText(isThought: true), "Thought saved")
        XCTAssertEqual(UntimedSave.savedNoticeText(isThought: false), "Session saved")
    }

    private func source(_ name: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("MOTIVO/\(name)"), encoding: .utf8)
    }
}
