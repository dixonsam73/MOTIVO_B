import AVFoundation
import CoreData
import XCTest
@testable import Etudes

@MainActor
final class InsightRecordingTests: XCTestCase {
    private func silentClip() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).wav")
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 8_000, channels: 1))
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 80_000))
        buffer.frameLength = buffer.frameCapacity
        try XCTUnwrap(buffer.floatChannelData)[0].update(repeating: 0, count: Int(buffer.frameLength))
        try file.write(from: buffer)
        return url
    }

    func testOnlyOwnersLocalAudioFromSessionsIsConsidered() throws {
        let store = PersistenceController(inMemory: true)
        let context = store.container.viewContext
        func insert(_ user: String = "artist", kind: String = "audio", thread: String = " Etude ",
                    path: String = "/clip.m4a", thought: Bool = false) -> Attachment {
            let session = NSEntityDescription.insertNewObject(forEntityName: "Session", into: context) as! Session
            session.timestamp = Date()
            session.ownerUserID = user
            session.durationSeconds = thought ? 0 : 120
            session.threadLabel = thread
            session.notes = "Sample"
            let attachment = NSEntityDescription.insertNewObject(forEntityName: "Attachment", into: context) as! Attachment
            attachment.session = session
            attachment.kind = kind
            attachment.fileURL = path
            return attachment
        }
        _ = insert()
        _ = insert("someone else")
        _ = insert(thread: " ")
        _ = insert(kind: "video")
        _ = insert(thought: true)
        _ = insert(path: "https://example.invalid/audio.m4a")
        insert().ownerUserID = "someone else"
        context.processPendingChanges()
        let candidates = InsightRecordingPair.candidates(in: context, owner: "artist") { _ in "Bass" }
        XCTAssertEqual(candidates.map(\.group.thread), ["Etude"])
        XCTAssertTrue(InsightRecordingPair.candidates(in: context, owner: "artist") { _ in nil }.isEmpty)
        XCTAssertTrue(InsightRecordingPair.candidates(in: context, owner: "") { _ in "Bass" }.isEmpty)
    }

    func testRequiresOneCalendarMonthAndTwoAvailableClipsOnSameThreadAndInstrument() async throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/London")!
        let first = try silentClip()
        let last = try silentClip()
        defer {
            try? FileManager.default.removeItem(at: first)
            try? FileManager.default.removeItem(at: last)
        }
        let missing = first.deletingLastPathComponent().appendingPathComponent(UUID().uuidString)
        func candidate(_ month: Int, _ day: Int, _ url: URL, _ instrument: String = "Bass", _ thread: String = "A") -> InsightRecordingPair.Candidate {
            let date = cal.date(from: DateComponents(year: 2026, month: month, day: day))!
            return .init(group: .init(thread: thread, instrument: instrument), date: date, created: date, path: url.path)
        }
        var clips = [candidate(2, 15, first), candidate(3, 14, last), candidate(4, 6, last, "Guitar"),
                     candidate(1, 1, missing), candidate(4, 8, missing), candidate(6, 1, last, "Bass", "B")]
        let tooSoon = await InsightRecordingPair.available(from: clips, calendar: cal)
        XCTAssertTrue(tooSoon.isEmpty)
        clips.append(candidate(3, 15, last))
        let eligible = await InsightRecordingPair.available(from: clips.reversed(), calendar: cal)
        XCTAssertEqual(eligible.count, 1)
        let pair = try XCTUnwrap(eligible.first)
        XCTAssertEqual(pair.earlier.date, clips[0].date)
        XCTAssertEqual(pair.later.date, clips.last?.date)
        XCTAssertEqual(pair.months, 1)
        let sameFile = await InsightRecordingPair.available(from: [clips[0], candidate(6, 1, first)], calendar: cal)
        XCTAssertTrue(sameFile.isEmpty)
    }

    func testSelectedPeriodAppliesToNewerSessionOnlyAndFiltersThreadChoices() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
            calendar.date(from: DateComponents(year: year, month: month, day: day))!
        }
        let now = date(2026, 12, 18)
        func pair(_ thread: String, _ recent: Date) -> InsightRecordingPair {
            let first = calendar.date(byAdding: .month, value: -12, to: recent)!
            return .init(id: .init(thread: thread, instrument: "Bass"),
                         earlier: .init(date: first, url: URL(fileURLWithPath: "/first.m4a")),
                         later: .init(date: recent, url: URL(fileURLWithPath: "/recent.m4a")), months: 12)
        }
        let week = pair("Monday", date(2026, 12, 14))
        let month = pair("December", date(2026, 12, 1))
        let year = pair("January", date(2026, 1, 1))
        let older = pair("Last year", date(2025, 12, 31))
        let pairs = [week, month, year, older]
        func visible(_ range: StatsRange) -> [InsightRecordingPair] {
            InsightRecordingPair.visible(pairs, in: range, now: now, calendar: calendar)
        }
        XCTAssertEqual(visible(.week), [week])
        XCTAssertEqual(visible(.month), [week, month])
        XCTAssertEqual(visible(.year), [week, month, year])
        XCTAssertEqual(visible(.total), pairs)
        XCTAssertTrue(InsightRecordingPair.visible([year, older], in: .month, now: now, calendar: calendar).isEmpty)
        let nextMonday = pair("Next week", date(2026, 12, 21))
        XCTAssertTrue(InsightRecordingPair.visible([nextMonday], in: .week, now: now, calendar: calendar).isEmpty)
    }

    func testCuePlaybackSeekPauseAndSwitchBetweenRecordings() async throws {
        let first = try silentClip()
        let last = try silentClip()
        let playback = DetailAudioPlayback()
        defer {
            playback.stop()
            try? FileManager.default.removeItem(at: first)
            try? FileManager.default.removeItem(at: last)
        }
        playback.toggle(first.path, from: 2) { first }
        // The audio device can report a slightly earlier position while the
        // output buffer fills. Wait for the clock to cross the cue.
        for _ in 0..<40 where playback.position < 2.05 { try await Task.sleep(for: .milliseconds(25)) }
        XCTAssertTrue(playback.isPlaying)
        XCTAssertGreaterThanOrEqual(playback.position, 2.05)
        XCTAssertLessThan(playback.position, 3)
        playback.toggle(first.path) { first }
        XCTAssertFalse(playback.isPlaying)
        playback.seekLocal(first.path, to: 4)
        playback.seekLocal(last.path, to: 0)
        XCTAssertEqual(playback.position, 4, accuracy: 0.02)
        playback.toggle(first.path) { first }
        XCTAssertTrue(playback.isPlaying)
        playback.toggle(last.path) { last }
        for _ in 0..<80 where playback.pending != nil { try await Task.sleep(for: .milliseconds(25)) }
        XCTAssertEqual(playback.selected, last.path)
        XCTAssertLessThan(playback.position, 1)
        playback.stop()
        XCTAssertNil(playback.selected)
        XCTAssertFalse(playback.isPlaying)
    }
}
