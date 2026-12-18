import CoreData
import SwiftUI
import XCTest
@testable import Etudes

@MainActor
final class JournalRowPresentationTests: XCTestCase {
    private typealias Builder = ContentViewJournalSectionBuilder

    private func entry(_ context: NSManagedObjectContext, _ minutes: Int, instrument: String = "Bass Guitar",
                       activity: String = "Practice", thread: String? = nil, month: Int = 3) -> Session {
        let session = NSEntityDescription.insertNewObject(forEntityName: "Session", into: context) as! Session
        session.id = UUID()
        session.timestamp = Builder.groupingCalendar.date(from: DateComponents(year: 2025, month: month, day: 8))
        session.durationSeconds = Int64(minutes * 60)
        session.userInstrumentLabel = instrument
        session.userActivityLabel = activity
        session.threadLabel = thread
        session.activityDetail = "Back at it!"
        session.title = "Practice"
        return session
    }

    private func march(_ sessions: [Session], source: Theme.ResolvedTintSource = .thread) throws -> JournalYearMonthRowModel {
        let years = Builder.calendarYearSections(sessions: sessions, tintSource: source, fallbackOwnerUserID: nil)
        return try XCTUnwrap(years.first { $0.year == 2025 }?.rows.first {
            Builder.groupingCalendar.component(.month, from: $0.monthStart) == 3
        })
    }

    func testMonthAndYearBarsRepresentActualTime() throws {
        let ctx = PersistenceController(inMemory: true).container.viewContext
        let brief = entry(ctx, 6)
        let long = entry(ctx, 180, month: 4)
        let maxDuration = Builder.yearMaxDuration(for: [brief, long])
        XCTAssertEqual(Builder.yearSurfaceWidthFraction(for: brief, maxDuration: maxDuration), 1.0 / 30, accuracy: 0.0001)
        XCTAssertEqual(Builder.yearSurfaceWidthFraction(for: long, maxDuration: maxDuration), 1)
        XCTAssertEqual(Builder.yearSurfaceWidthFraction(for: brief, maxDuration: 0), 0)
        let row = try march([brief, long])
        XCTAssertEqual(row.widthFraction, 1.0 / 30, accuracy: 0.0001)
        XCTAssertEqual(row.metadataText, "1 session · Bass Guitar · Practice")
    }

    func testEveryLeaderUsesTimeAndCombinesCaseVariants() throws {
        let ctx = PersistenceController(inMemory: true).container.viewContext
        let entries = [entry(ctx, 8, thread: "Bach"), entry(ctx, 8, thread: "bach"),
                       entry(ctx, 5, instrument: "Piano", activity: "Writing", thread: "Sketch"),
                       entry(ctx, 5, instrument: "Piano", activity: "Writing", thread: "Sketch"),
                       entry(ctx, 5, instrument: "Piano", activity: "Writing", thread: "Sketch")]
        let row = try march(entries)
        XCTAssertEqual(row.dominantThreadLabel?.lowercased(), "bach")
        XCTAssertEqual(row.dominantActivityLabel, "Practice")
        XCTAssertEqual(row.dominantInstrumentLabel, "Bass Guitar")
        XCTAssertEqual(row.totalSeconds, 31 * 60)
        XCTAssertEqual(row.sessionCount, 5)
    }

    func testNoWinnerOnATieOrWhenUnlabelledTimeLeads() throws {
        let ctx = PersistenceController(inMemory: true).container.viewContext
        let a = entry(ctx, 12, thread: "Bach")
        let b = entry(ctx, 12, instrument: "Cello", activity: "Rehearsal", thread: "Quartet")
        let tied = try march([a, b])
        XCTAssertNil(tied.dominantInstrumentLabel)
        XCTAssertNil(tied.dominantActivityLabel)
        XCTAssertNil(tied.dominantThreadLabel)
        XCTAssertNil(try march([a, entry(ctx, 14)]).dominantThreadLabel)
        XCTAssertNil(try march([entry(ctx, 0, thread: "Bach")]).dominantThreadLabel)
    }

    func testOnlyGeneratedTitlesMoveTheActivityFilterIntoTheTitle() {
        let ctx = PersistenceController(inMemory: true).container.viewContext
        let session = entry(ctx, 30, activity: "Ear training")
        for part in ["Morning", "Afternoon", "Evening", "Late Night"] {
            session.activityDetail = "\(part) Ear training"
            let info = DetailSessionInfo(row: session)
            XCTAssertEqual(info.generatedActivity, "Ear training")
            XCTAssertEqual(info.activity, "")
        }
        session.activityDetail = nil
        XCTAssertEqual(DetailSessionInfo(row: session).generatedActivity, "Ear training")
        session.activityDetail = "Morning Ear training with Max"
        let custom = DetailSessionInfo(row: session)
        XCTAssertNil(custom.generatedActivity)
        XCTAssertEqual(custom.activity, "Ear training")
        session.activityDetail = "Back at it!"
        XCTAssertNil(DetailSessionInfo(row: session).generatedActivity)
    }

    func testTapsCombineAndEachTapRemovesOnlyItsOwnFilter() {
        var instrument: JournalInstrumentFilter?
        var activity = ActivityFilter.any
        var thread: String? = "Quartet"
        let filters = JournalRowActions(instrument: Binding(get: { instrument }, set: { instrument = $0 }),
                                        activity: Binding(get: { activity }, set: { activity = $0 }),
                                        thread: Binding(get: { thread }, set: { thread = $0 }), open: {})
        filters.toggleInstrument("Bass Guitar")
        filters.toggleActivity("Recording")
        XCTAssertTrue(filters.isInstrument("bass guitar"))
        XCTAssertTrue(filters.isActivity("recording"))
        XCTAssertEqual(activity, .core(.recording))
        filters.toggleInstrument("bass guitar")
        XCTAssertNil(instrument)
        XCTAssertTrue(filters.isActivity("Recording"))
        filters.toggleActivity("Recording")
        XCTAssertEqual(activity, .any)
        XCTAssertEqual(thread, "Quartet")
    }

    func testFiltersUseTheDisplayedNameIncludingLabelOnlyAndLegacyEntries() {
        let ctx = PersistenceController(inMemory: true).container.viewContext
        let row = entry(ctx, 6, instrument: " Viola ", activity: "Arranging")
        let viola = JournalInstrumentFilter.named("viola")
        XCTAssertTrue(viola.matches(row))
        XCTAssertFalse(JournalInstrumentFilter.named("piano").matches(row))
        XCTAssertTrue(ActivityFilter.named("Arranging").matches(row, journal: true))
        XCTAssertFalse(ActivityFilter.core(.practice).matches(row, journal: true))
        XCTAssertTrue(ActivityFilter.core(.practice).matches(row, journal: false))
        row.userInstrumentLabel = nil
        let instrument = NSEntityDescription.insertNewObject(forEntityName: "Instrument", into: ctx) as! Instrument
        instrument.name = "Viola"
        row.instrument = instrument
        row.activityType = 5
        row.userActivityLabel = nil
        XCTAssertTrue(viola.matches(row))
        XCTAssertTrue(JournalInstrumentFilter.instrument(instrument).matches(row))
        XCTAssertTrue(ActivityFilter.named("Writing").matches(row, journal: true))
        XCTAssertEqual(DetailSessionInfo(row: row).activity, "Writing")
        row.activityDetail = "Evening Writing"
        XCTAssertEqual(DetailSessionInfo(row: row).activity, "")
    }

    func testShortNotePreviewUsesOnlySuppliedText() {
        XCTAssertEqual(EntryRowNotes.preview(nil), "")
        XCTAssertEqual(EntryRowNotes.preview("FocusDotIndex: 7\nFirst\n\nSecond\nThird\nFourth"), "First\nSecond\nThird")
        XCTAssertEqual(EntryRowNotes.preview("Scales\n• C\n• D\nArpeggios"), "Scales\nArpeggios")
        XCTAssertEqual(ThoughtTextParts.parts(from: "Day four of heatwave.. Already hot").header, "Day four of heatwave..")
    }

    func testSharedTotalIncludesThePreviewAndForgetsRemovedAttachments() {
        let first = BackendSessionViewModel.BackendAttachmentRef(kind: .image, path: "photo")
        let clip = BackendSessionViewModel.BackendAttachmentRef(kind: .audio, path: "clip")
        let cached = RemotePostAttachmentMetaCache.resolve(refs: [first, clip], updatedAt: "1", cached: nil)
        XCTAssertEqual(cached.totalCount, 2)
        XCTAssertEqual(RemotePostAttachmentMetaCache.resolve(refs: [clip], updatedAt: "2", cached: cached).totalCount, 1)
        XCTAssertEqual(RemotePostAttachmentMetaCache.resolve(refs: [], updatedAt: "1", cached: cached).totalCount, 0)
        XCTAssertEqual(RemotePostAttachmentMetaCache.resolve(refs: nil, updatedAt: "2", cached: cached).totalCount, 0)
    }
}
