import CoreData
import XCTest
@testable import Etudes

@MainActor
final class PracticeInsightSelectorTests: XCTestCase {
    private func offersLongest(_ session: Session, in context: NSManagedObjectContext) -> Bool {
        PracticeInsightSelector.selectCandidates(
            forNewlySavedSession: session, in: context, excludingInsightKey: nil
        ).contains { $0.suppressionKey.hasPrefix("archive.longestSession.") }
    }

    private func entry(_ seconds: Int64, day: Int, owner: String? = nil,
                       in context: NSManagedObjectContext) -> Session {
        let session = NSEntityDescription.insertNewObject(forEntityName: "Session", into: context) as! Session
        session.id = UUID()
        session.timestamp = Date(timeIntervalSinceReferenceDate: Double(day) * 86_400)
        session.title = seconds > 0 ? "Practice" : ""
        session.notes = "Listening"
        session.ownerUserID = owner
        session.durationSeconds = seconds
        return session
    }

    func testLongestComparesWithTheWholeJournalIncludingTies() throws {
        let context = PersistenceController(inMemory: true).container.viewContext
        _ = entry(5_400, day: 0, in: context)
        for day in 1...499 {
            _ = entry(600, day: day, in: context)
        }
        let latest = entry(3_600, day: 500, in: context)
        try context.save()
        XCTAssertFalse(offersLongest(latest, in: context))

        latest.durationSeconds = 5_400
        try context.save()
        XCTAssertFalse(offersLongest(latest, in: context))

        latest.durationSeconds = 5_401
        try context.save()
        XCTAssertTrue(offersLongest(latest, in: context))
    }

    func testFirstTimedSessionDoesNotCountAndAnotherOwnersRecordIsIgnored() throws {
        let context = PersistenceController(inMemory: true).container.viewContext
        _ = entry(7_200, day: 0, owner: "other", in: context)
        _ = entry(0, day: 1, owner: "me", in: context)
        let first = entry(1_200, day: 2, owner: "me", in: context)
        try context.save()
        XCTAssertFalse(offersLongest(first, in: context))
        let next = entry(1_201, day: 3, owner: "me", in: context)
        try context.save()
        XCTAssertTrue(offersLongest(next, in: context))
    }
}
