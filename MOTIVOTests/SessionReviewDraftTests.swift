//
//  SessionReviewDraftTests.swift
//  MOTIVOTests
//
//  C-245 — going Back to Timer from Session Review and finishing again keeps
//  the notes privacy and the Thread, not only the text and the sharing choice.
//  C-246 — a sharing choice made in one timing session's review is never
//  restored into another's.
//
//  `SessionReviewDraft` runs here against its own defaults suite. The review
//  page and the timer are SwiftUI state, so their use of it is pinned on the
//  source, comments stripped.
//

import XCTest
@testable import Etudes

final class SessionReviewDraftTests: XCTestCase {

    private var suiteName = ""
    private var defaults: UserDefaults!
    private var draft: SessionReviewDraft!

    override func setUp() {
        super.setUp()
        suiteName = "SessionReviewDraftTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        draft = SessionReviewDraft(defaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    // MARK: - C-245: the same review, reopened

    func testBackToTimerAndFinishAgainKeepsSharingNotesPrivacyAndThread() {
        draft.claim(for: "A")
        draft.setSharingChoice(true)
        draft.setNotesPrivate(true)
        draft.setThread("Bach", timerThread: nil)

        // Finish again: a new review page, the same timing session.
        let reopened = SessionReviewDraft(defaults: defaults)
        reopened.claim(for: "A")
        XCTAssertEqual(reopened.sharingChoice, true)
        XCTAssertEqual(reopened.restoredNotesPrivacy(draftText: "private thoughts"), true)
        XCTAssertEqual(reopened.restoredThread(timerThread: nil), .init(label: "Bach"))
    }

    func testNotesMadeVisibleStayVisible() {
        draft.claim(for: "A")
        draft.setNotesPrivate(false)
        XCTAssertEqual(draft.restoredNotesPrivacy(draftText: "for everyone"), false)
    }

    func testKeptTextOfUnknownPrivacyComesBackPrivate() {
        // An older build kept the text and no privacy beside it.
        draft.claim(for: "A")
        XCTAssertEqual(draft.restoredNotesPrivacy(draftText: "from an older build"), true)
        XCTAssertNil(draft.restoredNotesPrivacy(draftText: nil), "no text, nothing to protect")
        XCTAssertNil(draft.restoredNotesPrivacy(draftText: "  \n"))
    }

    func testThreadSetToNoneInReviewIsRestoredAsNone() {
        draft.claim(for: "A")
        draft.setThread(nil, timerThread: "Bach")
        XCTAssertEqual(draft.restoredThread(timerThread: "Bach"), .init(label: nil))
    }

    func testAThreadChangedOnTheTimerSinceWins() {
        draft.claim(for: "A")
        draft.setThread("Bach", timerThread: nil)
        XCTAssertNil(draft.restoredThread(timerThread: "Scales"))
        XCTAssertEqual(draft.restoredThread(timerThread: nil), .init(label: "Bach"), "unchanged timer still restores")
    }

    func testNoThreadChoiceRestoresNothing() {
        draft.claim(for: "A")
        XCTAssertNil(draft.restoredThread(timerThread: nil))
        XCTAssertNil(draft.restoredThread(timerThread: "Bach"))
    }

    // MARK: - C-246: a new timing session

    func testANewTimingSessionInheritsNoChoice() {
        draft.claim(for: "A")
        draft.setSharingChoice(true)
        draft.setNotesPrivate(false)
        draft.setThread("Bach", timerThread: nil)

        draft.claim(for: "B")
        XCTAssertNil(draft.sharingChoice, "the caller falls back to eligibility and the default posting preference")
        XCTAssertNil(draft.restoredThread(timerThread: nil))
        XCTAssertEqual(draft.restoredNotesPrivacy(draftText: "left over"), true, "left-over text is private")

        // And going back to the old identity does not bring it back.
        draft.claim(for: "A")
        XCTAssertNil(draft.sharingChoice)
    }

    func testASharingChoiceWithNoRecordedOwnerIsDropped() {
        // What a build before this one left behind.
        defaults.set(true, forKey: SessionReviewDraft.isPublicKey)
        draft.claim(for: "A")
        XCTAssertNil(draft.sharingChoice)
    }

    func testNoTimingIdentityRestoresNoChoice() {
        draft.claim(for: "A")
        draft.setSharingChoice(true)
        draft.claim(for: nil)
        XCTAssertNil(draft.sharingChoice)
        draft.setSharingChoice(true)
        draft.claim(for: "")
        XCTAssertNil(draft.sharingChoice)
    }

    func testClaimingTwiceForTheSameSessionKeepsTheChoice() {
        draft.claim(for: "A")
        draft.setSharingChoice(false)
        draft.claim(for: "A")
        XCTAssertEqual(draft.sharingChoice, false, "a choice to keep it private is a choice too")
    }

    func testSavingClearsTheSharingChoiceAndTheRest() {
        draft.claim(for: "A")
        draft.setSharingChoice(true)
        draft.setNotesPrivate(true)
        draft.setThread("Bach", timerThread: nil)
        draft.clearSharingChoice()
        draft.clearNotesPrivacyAndThread()
        XCTAssertNil(draft.sharingChoice)
        XCTAssertNil(draft.restoredNotesPrivacy(draftText: nil))
        XCTAssertNil(draft.restoredThread(timerThread: nil))
    }

    private func timerDetails() -> SessionReviewDraft.Details {
        .init(instrumentID: UUID(), activity: 0, customName: "", start: Date(timeIntervalSince1970: 1_800_000_000),
              seconds: 42, editedTitle: nil)
    }

    func testDetailsOnlyReturnToTheirOwnSessionIncludingAnExplicitlyClearedInstrument() {
        let timer = timerDetails()
        var edited = timer
        edited.instrumentID = nil
        edited.activity = 1
        edited.start.addTimeInterval(-3_600)
        edited.seconds = 1_500
        edited.editedTitle = "Friday rehearsal"
        draft.claim(for: "A")
        draft.setDetails(edited, over: timer, sessionID: "A")
        let reopened = SessionReviewDraft(defaults: defaults)
        reopened.claim(for: "A")
        XCTAssertEqual(reopened.restoredDetails(over: timer), edited)
        reopened.claim(for: "B")
        XCTAssertNil(reopened.restoredDetails(over: timer))
        draft.setDetails(edited, over: timer, sessionID: "A")
        XCTAssertNil(reopened.restoredDetails(over: timer), "A late dismissal cannot write into a new session")
    }

    func testResumingAndChangingInstrumentOnlySupersedesThoseFields() {
        let timer = timerDetails()
        var edited = timer
        edited.instrumentID = UUID()
        edited.customName = "Duo"
        edited.start.addTimeInterval(-60)
        edited.seconds = 1_500
        draft.claim(for: "A")
        draft.setDetails(edited, over: timer, sessionID: "A")
        var later = timer
        later.seconds = 170
        later.instrumentID = UUID()
        later.start.addTimeInterval(0.000001)
        edited.instrumentID = later.instrumentID
        edited.seconds = later.seconds
        XCTAssertEqual(draft.restoredDetails(over: later), edited)
        later.customName = "Quartet"
        later.start.addTimeInterval(60)
        XCTAssertEqual(draft.restoredDetails(over: later), later)
        draft.clearNotesPrivacyAndThread()
        XCTAssertNil(draft.restoredDetails(over: timer))
    }

    func testARepeatUntimedFinishDoesNotDisplaceTheChosenDate() {
        var timer = timerDetails()
        timer.seconds = 0
        var edited = timer
        edited.start.addTimeInterval(-86_400)
        draft.claim(for: "A")
        draft.setDetails(edited, over: timer, sessionID: "A")
        timer.start.addTimeInterval(15)
        XCTAssertEqual(draft.restoredDetails(over: timer)?.start, edited.start)
        draft.setDetails(timer, over: timer, sessionID: "A")
        XCTAssertNil(draft.restoredDetails(over: timer))
    }

    func testTheSharingKeyIsTheOneEarlierBuildsWrote() {
        XCTAssertEqual(SessionReviewDraft.isPublicKey, "PostRecordDetailsView.draft.isPublic_v1")
    }

    // MARK: - Wiring (source, comments stripped)

    private func source(_ name: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let text = try String(contentsOf: root.appendingPathComponent("MOTIVO/\(name)"), encoding: .utf8)
        return text.split(separator: "\n", omittingEmptySubsequences: false)
            .map { line -> String in
                guard let r = line.range(of: "//") else { return String(line) }
                return String(line[..<r.lowerBound])
            }
            .joined(separator: "\n")
    }

    private func body(of signature: String, in text: String) throws -> String {
        let start = try XCTUnwrap(text.range(of: signature), "missing \(signature)")
        let rest = text[start.upperBound...]
        let end = rest.range(of: "\n    }\n")?.lowerBound ?? rest.endIndex
        return String(rest[..<end])
    }

    func testTheReviewReadsItsSharingChoiceOnlyThroughTheClaim() throws {
        let prdv = try source("PostRecordDetailsView.swift")
        XCTAssertFalse(prdv.contains("draft.isPublic_v1"), "no second reader of the sharing key")
        let load = try body(of: "func loadDraftIsPublicIfNeeded()", in: prdv)
        let claim = try XCTUnwrap(load.range(of: "reviewDraft.claim(for: currentSessionID())"))
        let read = try XCTUnwrap(load.range(of: "reviewDraft.sharingChoice"))
        XCTAssertLessThan(claim.lowerBound, read.lowerBound, "claimed for this session before it is read")
        XCTAssertTrue(load.contains("ConnectedAgeGate.shareDefaultOn("), "a new session still starts from the preference")
    }

    func testTheReviewKeepsAndRestoresNotesPrivacyAndThread() throws {
        let prdv = try source("PostRecordDetailsView.swift")
        XCTAssertTrue(prdv.contains(".onChange(of: areNotesPrivate)"))
        XCTAssertTrue(prdv.contains("reviewDraft.setThread(new, timerThread: timerThreadLabel)"))
        XCTAssertTrue(prdv.contains("reviewDraft.restoredThread(timerThread: timerThreadLabel)"))
        let load = try body(of: "func loadDraftIfAvailable()", in: prdv)
        let privacy = try XCTUnwrap(load.range(of: "areNotesPrivate = isPrivate"))
        let text = try XCTUnwrap(load.range(of: "notes = draft"))
        XCTAssertLessThan(privacy.lowerBound, text.lowerBound, "privacy is set before the text returns")
    }

    func testEveryFinishHasATimingIdentity() throws {
        let timer = try source("PracticeTimerView.swift")
        let finish = try body(of: "private func finish()", in: timer)
        let seed = try XCTUnwrap(finish.range(of: "ud.set(UUID().uuidString, forKey: currentSessionIDKey)"))
        let present = try XCTUnwrap(finish.range(of: "showReviewSheet = true"))
        XCTAssertLessThan(seed.lowerBound, present.lowerBound)
        // Not only for an untimed Finish: the seed sits after that branch closes.
        let untimed = try XCTUnwrap(finish.range(of: "resolvedStart = finishTappedAt\n        }"))
        XCTAssertLessThan(untimed.upperBound, seed.lowerBound)
        // Reset, in both forms, ends the identity the review's choices hang on.
        XCTAssertTrue(try body(of: "func reset()", in: timer).contains("clearTimingIdentity()"))
        XCTAssertTrue(try body(of: "func resetTimerOnly()", in: timer).contains("clearTimingIdentity()"))
    }
}
