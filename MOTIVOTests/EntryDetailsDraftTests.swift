import XCTest
@testable import Etudes

final class EntryDetailsDraftTests: XCTestCase {
    func testChangingTheDayOrActivityDoesNotRoundTheTimerOrMutateTheEntry() {
        let original = EntryDetailsDraft(instrument: nil, activity: .practice, customName: "",
                                         timestamp: Date(timeIntervalSince1970: 1_800_000_000), seconds: 42)
        var draft = original
        draft.field = .start
        draft.timestamp = original.timestamp.addingTimeInterval(-86_400)
        draft.field = .activity
        draft.chooseActivity("custom:Quartet: rehearsal")
        XCTAssertEqual(draft.activityName, "Quartet: rehearsal")
        XCTAssertEqual(draft.activityKey, "custom:Quartet: rehearsal")
        XCTAssertEqual(draft.seconds, 42)
        XCTAssertEqual(draft.durationText, "<1m")
        draft.field = .duration
        draft.minutes = 25
        XCTAssertEqual(draft.seconds, 1_500)
        XCTAssertEqual(draft.durationText, "25 min")
        XCTAssertEqual(draft.timestamp, original.timestamp.addingTimeInterval(-86_400))
        XCTAssertEqual(original.seconds, 42)
        XCTAssertEqual(original.activityName, "Practice")
        XCTAssertNil(original.field)
    }

    func testThePrimaryActivityIsFirstAndAStandardChoiceClearsTheCustomName() {
        let keys = EntryDetailsDraft.activityChoices(primary: "custom:Warm up", custom: ["", "Warm up", "  Duo "])
        XCTAssertEqual(keys.first, "custom:Warm up")
        XCTAssertEqual(keys.last, "custom:Duo")
        XCTAssertEqual(keys.count, SessionActivityType.allCases.count + 2)
        var draft = EntryDetailsDraft(instrument: nil, activity: .practice, customName: "Warm up",
                                      timestamp: .now, seconds: 0)
        XCTAssertTrue(draft.summary.contains("Add duration"))
        for activity in SessionActivityType.allCases {
            let key = "core:\(activity.rawValue)"
            XCTAssertTrue(keys.contains(key))
            draft.chooseActivity(key)
            XCTAssertEqual(draft.activityName, activity.label)
            XCTAssertTrue(draft.customName.isEmpty)
        }
    }

    func testAnUntouchedBlankDurationDiffersFromDiallingBackToZero() {
        var draft = EntryDetailsDraft(instrument: nil, activity: .practice, customName: "",
                                      timestamp: .now, seconds: 0)
        XCTAssertFalse(draft.invalidDuration)
        draft.minutes = 20
        draft.minutes = 0
        XCTAssertTrue(draft.invalidDuration)
        XCTAssertEqual(draft.durationText, "0 min")
        draft.hours = 1
        XCTAssertFalse(draft.invalidDuration)
    }

    func testTheAutomaticTitleFollowsTheDayAndActivity() throws {
        let calendar = Calendar.current
        let morning = try XCTUnwrap(calendar.date(bySettingHour: 9, minute: 41, second: 0, of: .now))
        let evening = try XCTUnwrap(calendar.date(bySettingHour: 18, minute: 30, second: 0, of: .now))
        XCTAssertEqual(EntryDetailsDraft.defaultDescription(timestamp: morning, activity: .practice, customName: ""),
                       "Morning Practice")
        XCTAssertEqual(EntryDetailsDraft.defaultDescription(timestamp: evening, activity: .practice, customName: "Quartet"),
                       "Evening Quartet")
    }

    func testCompactSummaryStillIdentifiesAnEarlierDay() throws {
        let calendar = Calendar.current
        let yesterday = try XCTUnwrap(calendar.date(byAdding: .day, value: -1, to: .now))
        var draft = EntryDetailsDraft(instrument: nil, activity: .rehearsal, customName: "",
                                      timestamp: yesterday, seconds: 3_625)
        XCTAssertTrue(draft.summary.contains("Yesterday"))
        XCTAssertEqual(draft.seconds, 3_625)
        draft.timestamp = try XCTUnwrap(calendar.date(byAdding: .year, value: -1, to: yesterday))
        XCTAssertTrue(draft.summary.contains(draft.timestamp.formatted(.dateTime.year())))
    }

    func testStartTimeKeepsTheLeadingZeroOnBothFields() throws {
        let time = try XCTUnwrap(Calendar.current.date(bySettingHour: 6, minute: 1, second: 0, of: .now))
        let entry = EntryDetailsDraft(instrument: nil, activity: .practice, customName: "",
                                      timestamp: time, seconds: 61)
        for compact in [false, true] {
            let digits = entry.timeText(compact: compact).compactMap(\.wholeNumberValue)
            XCTAssertEqual(digits, [0, 6, 0, 1])
        }
    }

    // C-271: Save and the Details controls wait for a turning wheel.
    func testAWheelHasLandedOnlyWhenStillAndUnmoved() {
        XCTAssertFalse(WheelSettling.hasLanded(moving: true, previous: [40], current: [40]))
        XCTAssertFalse(WheelSettling.hasLanded(moving: false, previous: nil, current: [40]))
        XCTAssertFalse(WheelSettling.hasLanded(moving: false, previous: [38], current: [40]), "Still snapping to a row")
        XCTAssertTrue(WheelSettling.hasLanded(moving: false, previous: [40], current: [40]))
    }

    func testSaveAndTheDetailsControlsWaitForAWheel() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        func source(_ name: String) throws -> String {
            try String(contentsOf: root.appendingPathComponent("MOTIVO/\(name)"), encoding: .utf8)
        }
        for file in ["AddEditSessionView+Attachments.swift", "PostRecordDetailsView.swift"] {
            XCTAssertTrue(try source(file).contains(
                "func attemptSaveWithConnectedPreflight() {\n        WheelSettling.whenSettled { saveAfterConnectedPreflight() }"), file)
        }
        let card = try source("EntryDetailsCard.swift")
        XCTAssertEqual(card.components(separatedBy: "WheelSettling.whenSettled { draft = nil }").count - 1, 2)
        XCTAssertTrue(card.contains("WheelSettling.whenSettled { pending.field.wrappedValue = expanded ? nil : field }"))
    }
}
