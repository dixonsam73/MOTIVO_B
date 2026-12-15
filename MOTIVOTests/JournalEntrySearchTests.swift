import CoreData
import XCTest
@testable import Etudes

@MainActor
final class JournalEntrySearchTests: XCTestCase {
    func testTimedDescriptionIsSearchableAlongsideStoredTitleAndNotes() {
        let context = PersistenceController(inMemory: true).container.viewContext
        let session = NSEntityDescription.insertNewObject(forEntityName: "Session", into: context) as! Session
        session.title = "Viola : Practice"
        session.durationSeconds = 60
        session.activityDetail = "Marigold"
        session.notes = "Bow speed"
        for query in ["Marigold", "RIGo", "viola", "speed"] {
            XCTAssertTrue(JournalEntrySearch.matchesText(query, in: session, scope: .mine, viewerID: nil), query)
        }
        XCTAssertFalse(JournalEntrySearch.matchesText("iris", in: session, scope: .mine, viewerID: nil))
        XCTAssertFalse(JournalEntrySearch.matchesText("marigold", in: session, scope: .all, viewerID: nil))
    }

    func testThoughtThreadUsesTheDisplayedLabelAndOnlyMatchesInItsOwnersJournal() {
        let context = PersistenceController(inMemory: true).container.viewContext
        let thought = NSEntityDescription.insertNewObject(forEntityName: "Session", into: context) as! Session
        thought.title = ""
        thought.notes = "Listen to the bow."
        thought.threadLabel = "  Glasshouse   recital "
        XCTAssertTrue(thought.isThought)
        func matches(_ query: String, _ viewerID: String?, scope: FeedScope = .mine) -> Bool {
            JournalEntrySearch.matchesText(query, in: thought, scope: scope, viewerID: viewerID)
        }
        XCTAssertTrue(matches("Glasshouse recital", nil))
        XCTAssertTrue(matches("ASSHou", nil))
        XCTAssertFalse(matches("Glasshouse", "me"))
        thought.ownerUserID = "me"
        XCTAssertTrue(matches("Glasshouse", "me"))
        XCTAssertFalse(matches("Glasshouse", nil))
        XCTAssertFalse(matches("Glasshouse", "other"))
        XCTAssertFalse(matches("Glasshouse", "me", scope: .all))
    }
}
