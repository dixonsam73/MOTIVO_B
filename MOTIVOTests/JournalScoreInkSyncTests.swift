#if DEBUG
import XCTest
import CloudKit
import CoreData
import PDFKit
import PencilKit
@testable import Etudes

/// Two isolated libraries, state files and on-disk assets. Exercise the
/// production record builders and receivers without creating a CKContainer.
@MainActor
final class JournalScoreInkSyncTests: XCTestCase {
    private var root: URL!
    private var a: ScoreLibraryStore!
    private var b: ScoreLibraryStore!
    private var left: JournalSyncStateStore!
    private var right: JournalSyncStateStore!
    private var item: ScoreLibraryItem!
    private var uploads: [CKRecord] = []
    private var suites: [String] = []
    private let time = Date(timeIntervalSince1970: 1_700_000_000)

    override func setUp() async throws {
        try await super.setUp()
        root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        func library(_ label: String) -> ScoreLibraryStore {
            let suite = "ink-\(root.lastPathComponent)-\(label)"
            suites.append(suite)
            let library = ScoreLibraryStore(defaults: UserDefaults(suiteName: suite)!,
                                            scoresDirectory: root.appendingPathComponent("\(label)/Scores"))
            library.attachmentContext = { nil }
            return library
        }
        a = library("A")
        b = library("B")
        left = JournalSyncStateStore(fileURL: root.appendingPathComponent("A/state.json"))
        right = JournalSyncStateStore(fileURL: root.appendingPathComponent("B/state.json"))
        let url = root.appendingPathComponent("piece.pdf")
        try UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 400, height: 600)).writePDF(to: url) { c in
            for _ in 1...3 { c.beginPage() }
        }
        item = try a.importPDF(from: url)
        _ = scan(a, left)
    }

    override func tearDown() async throws {
        for record in uploads { _ = JournalScoreInkSync.finishUpload(record) }
        for name in suites { UserDefaults.standard.removePersistentDomain(forName: name) }
        try? FileManager.default.removeItem(at: root)
        try await super.tearDown()
    }

    private func ink(_ library: ScoreLibraryStore) throws -> ScoreInkStore {
        let url = library.url(for: item)
        return try XCTUnwrap(ScoreInkStore(scoreID: item.id, pdf: url, source: .init(url)))
    }

    private func mark(_ y: CGFloat) -> PKDrawing {
        let points = [40.0, 60.0, 80.0].map { x in
            PKStrokePoint(location: CGPoint(x: x, y: y), timeOffset: x / 1000, size: .init(width: 8, height: 8),
                          opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2)
        }
        return PKDrawing(strokes: [PKStroke(ink: .init(.monoline, color: .red), path: .init(controlPoints: points, creationDate: time))])
    }

    private func scan(_ library: ScoreLibraryStore, _ state: JournalSyncStateStore) -> [JournalSyncPendingChange] {
        JournalScoreSync.scan(snapshot: library.snapshot(), store: state, positions: false)
    }

    private func send(_ library: ScoreLibraryStore, _ state: JournalSyncStateStore, page: Int) throws -> CKRecord {
        let name = try XCTUnwrap(state.state.outbox.first { ScoreInkKey($0.recordName)?.page == page }?.recordName)
        let record = try XCTUnwrap(JournalScoreSync.record(for: name, snapshot: library.snapshot(), store: state))
        uploads.append(record)
        return record
    }

    @discardableResult
    private func receive(_ record: CKRecord, on library: ScoreLibraryStore, _ state: JournalSyncStateStore) -> JournalScoreSync.Outcome {
        JournalScoreSync.apply([record], store: state, library: library, log: { _ in })
    }

    private func sendPDF() throws {
        let record = try XCTUnwrap(JournalScoreSync.record(for: JournalSyncRecordType.scoreName(for: item.id.uuidString),
                                                           snapshot: a.snapshot(), store: left))
        receive(record, on: b, right)
        XCTAssertEqual(b.items.first?.id, item.id)
    }

    func testPageBeforePDFDistinctEditsOffOnAndExplicitClear() throws {
        let pdf = try Data(contentsOf: a.url(for: item))
        XCTAssertTrue(JournalLocalRemoval.unlink(store: left))
        try ink(a).save(mark(70), page: 2, at: time)
        XCTAssertEqual(scan(a, left).map(\.recordType), ["ScoreInk"])
        XCTAssertTrue(scan(a, left).isEmpty)
        left = JournalSyncStateStore(fileURL: left.fileURL)
        XCTAssertTrue(left.state.unlinked)
        XCTAssertTrue(JournalLocalRemoval.reenable(store: left))
        let first = try send(a, left, page: 2)
        let name = first.recordID.recordName
        let count = JournalSyncPendingCounts.count(outbox: left.state.outbox.filter { $0.recordName == name },
                                                   mediaWaitingUpload: [:], fileStampCache: left.state.fileStampCache)
        XCTAssertEqual(count.bytes, try JournalAssetHash.stamp(of: ink(a).file(page: 2))?.size)
        XCTAssertNil(JournalSyncRecordType.scoreRecord(fromName: name))
        XCTAssertTrue(JournalAssetPolicy.carriesFile(recordType: first.recordType))
        XCTAssertTrue(JournalScoreInkSync.needsAsset(first, directory: b.snapshot().directory))
        receive(first, on: b, right)
        XCTAssertTrue(b.items.isEmpty)
        right = JournalSyncStateStore(fileURL: right.fileURL)
        try sendPDF()
        XCTAssertFalse(JournalScoreInkSync.needsAsset(first, directory: b.snapshot().directory))
        XCTAssertEqual(try ink(b).load(page: 2)?.strokes.first?.path.first?.location.y, 70)
        XCTAssertTrue(scan(b, right).filter { $0.recordType == "ScoreInk" }.isEmpty)
        receive(first, on: a, left)
        try ink(b).save(mark(120), page: 3, at: time.addingTimeInterval(1))
        try ink(a).save(PKDrawing(), page: 2, at: time.addingTimeInterval(1))
        XCTAssertEqual(scan(b, right).map(\.recordType), ["ScoreInk"])
        XCTAssertEqual(scan(a, left).map(\.recordName), [name])
        let clear = try send(a, left, page: 2)
        let third = try send(b, right, page: 3)
        receive(clear, on: b, right)
        receive(third, on: a, left)
        XCTAssertEqual(try ink(b).load(page: 2)?.strokes.count, 0)
        XCTAssertEqual(try ink(a).load(page: 3)?.strokes.count, 1)
        XCTAssertNil(try ink(b).load(page: 1))
        XCTAssertTrue(right.state.conflicts.isEmpty)
        XCTAssertEqual(try Data(contentsOf: b.url(for: item)), pdf)
        XCTAssertEqual(try Data(contentsOf: a.url(for: item)), pdf)
    }

    func testCleanPageAcceptsAnEarlierClockEraseAndDirtyPageRejectsBaseReplay() throws {
        try sendPDF()
        try ink(a).save(mark(91), page: 2, at: time)
        _ = scan(a, left)
        let base = try send(a, left, page: 2)
        receive(base, on: a, left)
        receive(base, on: b, right)
        try ink(b).save(PKDrawing(), page: 2, at: time.addingTimeInterval(-3600))
        XCTAssertEqual(receive(base, on: b, right).resend.count, 1)
        let clear = try send(b, right, page: 2)
        XCTAssertEqual(receive(clear, on: a, left).applied, 1)
        XCTAssertEqual(try ink(a).load(page: 2)?.strokes.count, 0)
        XCTAssertTrue(left.state.conflicts.isEmpty)
        XCTAssertFalse(left.state.outbox.contains { $0.recordName == base.recordID.recordName })
        XCTAssertTrue(scan(a, left).filter { $0.recordName == base.recordID.recordName }.isEmpty)
    }

    private func unreferencedLibrary() throws {
        let container = NSPersistentContainer(name: "MOTIVO")
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        description.shouldAddStoreAsynchronously = false
        container.persistentStoreDescriptions = [description]
        var failure: Error?
        container.loadPersistentStores { _, error in failure = error }
        if let failure { throw failure }
        b.attachmentContext = { container.viewContext }
        try sendPDF()
        XCTAssertFalse(b.isReferencedByAttachment(b.url(for: item), scoreID: item.id))
    }

    func testUnscannedOfflineMarkSurvivesDeletionAndRestoresAsIndependentScore() throws {
        try unreferencedLibrary()
        let pdf = try Data(contentsOf: b.url(for: item))
        try ink(b).save(mark(125), page: 1, at: time)
        _ = scan(b, right)
        let first = try send(b, right, page: 1)
        receive(first, on: b, right)
        try ink(b).save(PKDrawing(), page: 2, at: time)
        try ink(b).save(mark(194), page: 3, at: time)
        let interrupted = try ink(b).file(page: 3)
        try FileManager.default.moveItem(at: interrupted, to: interrupted.appendingPathExtension("pending"))
        let deleted = [first.recordID.recordName, JournalSyncRecordType.scoreName(for: item.id.uuidString)]
        XCTAssertEqual(JournalScoreSync.applyDeletions(deleted, store: right, library: b, log: { _ in }), 1)
        XCTAssertTrue(b.items.isEmpty)
        XCTAssertEqual(JournalScoreSync.applyDeletions(deleted, store: right, library: b, log: { _ in }), 0)
        right = JournalSyncStateStore(fileURL: right.fileURL)
        let entries = JournalRecovery.entries(store: right)
        XCTAssertEqual(entries.count, 1)
        let entry = try XCTUnwrap(entries.first)
        guard case .restored = JournalRecovery.restore(entry, store: right, library: b) else {
            return XCTFail("The deleted score should restore")
        }
        let recovered = try XCTUnwrap(b.items.first)
        XCTAssertNotEqual(recovered.id, item.id)
        XCTAssertEqual(recovered.title, item.title)
        let url = b.url(for: recovered)
        XCTAssertEqual(try Data(contentsOf: url), pdf)
        let pages = try XCTUnwrap(ScoreInkStore(scoreID: recovered.id, pdf: url, source: .init(url)))
        XCTAssertEqual(try pages.load(page: 1)?.strokes.count, 1)
        XCTAssertEqual(try pages.load(page: 2)?.strokes.count, 0)
        XCTAssertEqual(try pages.load(page: 3)?.strokes.first?.path.first?.location.y, 194)
        XCTAssertTrue(JournalRecovery.entries(store: right).isEmpty)
        XCTAssertEqual(scan(b, right).filter { ScoreInkKey($0.recordName)?.id == recovered.id }.count, 3)
        XCTAssertEqual(JournalScoreSync.applyDeletions(deleted, store: right, library: b, log: { _ in }), 0)
        XCTAssertEqual(b.items.map(\.id), [recovered.id])
        XCTAssertFalse(right.state.outbox.contains { ScoreInkKey($0.recordName)?.id == item.id })
    }

    func testSyncedMarksDoNotUndoDeletionOrProduceRecoveryWhenPageDeletionComesFirst() throws {
        try unreferencedLibrary()
        try ink(b).save(mark(70), page: 1, at: time)
        _ = scan(b, right)
        let base = try send(b, right, page: 1)
        receive(base, on: b, right)
        let pdf = b.url(for: item)
        let page = try ink(b).file(page: 1)
        XCTAssertEqual(JournalScoreSync.applyDeletions([base.recordID.recordName], store: right, library: b, log: { _ in }), 0)
        XCTAssertFalse(scan(b, right).contains { $0.recordName == base.recordID.recordName })
        let deletion = JournalSyncRecordType.scoreName(for: item.id.uuidString)
        XCTAssertEqual(JournalScoreSync.applyDeletions([deletion], store: right, library: b, log: { _ in }), 1)
        XCTAssertFalse(FileManager.default.fileExists(atPath: pdf.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: page.path))
        XCTAssertTrue(JournalRecovery.entries(store: right).isEmpty)
    }

    func testDeletionWaitsForDoneAndSuccessfulRecoveryWriteThenDismissCleansUp() async throws {
        try unreferencedLibrary()
        let pdf = b.url(for: item)
        let overlay = ScoreMarkupOverlay(scoreID: item.id, pdf: pdf)
        for _ in 0..<100 where overlay.preparing { try await Task.sleep(for: .milliseconds(10)) }
        overlay.editing = true
        let deletion = JournalSyncRecordType.scoreName(for: item.id.uuidString)
        func remove() -> Int? { JournalScoreSync.applyDeletions([deletion], store: right, library: b, log: { _ in }) }
        XCTAssertNil(remove())
        XCTAssertEqual(b.items.first?.id, item.id)
        try ink(b).save(mark(84), page: 2, at: time)
        XCTAssertTrue(overlay.finishEditing())
        _ = scan(b, right)
        let block = right.fileURL.deletingLastPathComponent().appendingPathComponent("Held")
        try Data([1]).write(to: block)
        XCTAssertNil(remove())
        XCTAssertEqual(try ink(b).load(page: 2)?.strokes.count, 1)
        right = JournalSyncStateStore(fileURL: right.fileURL)
        XCTAssertTrue(right.state.deferredScoreDeletions.contains(item.id))
        let queued = try XCTUnwrap(right.state.outbox.first { ScoreInkKey($0.recordName)?.page == 2 })
        XCTAssertNil(JournalScoreSync.record(for: queued.recordName, snapshot: b.snapshot(), store: right))
        XCTAssertTrue(JournalRecovery.entries(store: right).isEmpty)
        try FileManager.default.removeItem(at: block)
        XCTAssertEqual(remove(), 1)
        XCTAssertTrue(right.state.deferredScoreDeletions.isEmpty)
        XCTAssertFalse(right.state.outbox.contains { ScoreInkKey($0.recordName)?.id == item.id })
        let entry = try XCTUnwrap(JournalRecovery.entries(store: right).first)
        let kept = JournalDeletedScore.folder(entry, store: right)
        XCTAssertTrue(FileManager.default.fileExists(atPath: kept.path))
        try Data([0]).write(to: kept.appendingPathComponent("pages/2.drawing"))
        guard case .failed = JournalRecovery.restore(entry, store: right, library: b) else {
            return XCTFail("Never restore a blank score over unreadable markings")
        }
        XCTAssertTrue(b.items.isEmpty)
        XCTAssertEqual(JournalRecovery.entries(store: right).count, 1)
        JournalRecovery.dismiss(entry, store: right)
        XCTAssertFalse(FileManager.default.fileExists(atPath: kept.path))
        XCTAssertTrue(JournalRecovery.entries(store: right).isEmpty)
    }

    func testSamePageConflictBeforeScanPreservesLoserAndRestoreIsNewEdit() throws {
        try sendPDF()
        try ink(a).save(mark(80), page: 1, at: time)
        _ = scan(a, left)
        let initial = try send(a, left, page: 1)
        receive(initial, on: b, right)
        receive(initial, on: a, left)
        try ink(b).save(mark(123), page: 1, at: time.addingTimeInterval(1))
        try ink(a).save(PKDrawing(), page: 1, at: time.addingTimeInterval(2))
        _ = scan(a, left)
        let clear = try send(a, left, page: 1)
        receive(clear, on: b, right)
        receive(clear, on: b, right)
        XCTAssertEqual(try ink(b).load(page: 1)?.strokes.count, 0)
        right = JournalSyncStateStore(fileURL: right.fileURL)
        let entries = JournalRecovery.entries(store: right)
        XCTAssertEqual(entries.count, 1)
        let entry = try XCTUnwrap(entries.first)
        XCTAssertEqual(entry.winner, "server")
        XCTAssertNotNil(SyncRecoveryCopy.restoreQuestion(restore: entry.restore, hasWholeVersion: false))
        XCTAssertEqual(JournalRecovery.restore(entry, store: right, library: b), .restored("Page markings restored"))
        XCTAssertTrue(JournalRecovery.entries(store: right).isEmpty)
        XCTAssertEqual(try ink(b).load(page: 1)?.strokes.first?.path.first?.location.y, 123)
        XCTAssertEqual(scan(b, right).map(\.recordName), [clear.recordID.recordName])
        let restored = try send(b, right, page: 1)
        receive(clear, on: a, left)
        receive(restored, on: a, left)
        XCTAssertEqual(try ink(a).load(page: 1)?.strokes.first?.path.first?.location.y, 123)
        XCTAssertTrue(left.state.conflicts.isEmpty)
    }

    func testLocalWinnerKeepsRemoteClearOnceAndInFlightPageIsImmutable() throws {
        try sendPDF()
        try ink(b).save(mark(91), page: 3, at: time.addingTimeInterval(1))
        _ = scan(b, right)
        let first = try send(b, right, page: 3)
        let before = try XCTUnwrap(right.state.outbox.first { $0.recordName == first.recordID.recordName })
        try ink(b).save(mark(192), page: 3, at: time.addingTimeInterval(1.1))
        _ = scan(b, right)
        let next = try XCTUnwrap(right.state.outbox.first { $0.recordName == first.recordID.recordName })
        XCTAssertGreaterThan(next.revision, before.revision)
        let url = try XCTUnwrap((first["file"] as? CKAsset)?.fileURL)
        XCTAssertEqual(try ScoreInkStore.read(url)?.drawing.strokes.first?.path.first?.location.y, 91)
        try ink(a).save(PKDrawing(), page: 3, at: time)
        _ = scan(a, left)
        let clear = try send(a, left, page: 3)
        XCTAssertEqual(receive(clear, on: b, right).resend.count, 1)
        receive(clear, on: b, right)
        XCTAssertEqual(try ink(b).load(page: 3)?.strokes.first?.path.first?.location.y, 192)
        XCTAssertEqual(right.state.conflicts.count, 1)
        let lost = try XCTUnwrap(right.state.conflicts.first)
        XCTAssertEqual(lost.winner, "local")
        XCTAssertEqual(JournalRecovery.restore(lost, store: right, library: b), .restored("Page markings restored"))
        XCTAssertEqual(try ink(b).load(page: 3)?.strokes.count, 0)
    }

    func testBlockedRecoveryWriteAndCorruptOrMissingAssetPreserveLocalPage() throws {
        try sendPDF()
        try ink(b).save(mark(100), page: 1, at: time)
        try ink(a).save(mark(300), page: 1, at: time.addingTimeInterval(1))
        _ = scan(a, left)
        let newer = try send(a, left, page: 1)
        let asset = try XCTUnwrap(newer["file"] as? CKAsset)
        newer["file"] = nil
        XCTAssertEqual(receive(newer, on: b, right).held, 1)
        newer["file"] = CKAsset(fileURL: a.url(for: item))
        XCTAssertEqual(receive(newer, on: b, right).held, 1)
        newer["file"] = asset
        let blocked = right.fileURL.deletingLastPathComponent().appendingPathComponent("Held")
        try Data([0]).write(to: blocked)
        XCTAssertEqual(receive(newer, on: b, right).held, 1)
        XCTAssertEqual(try ink(b).load(page: 1)?.strokes.first?.path.first?.location.y, 100)
        XCTAssertEqual(right.state.awaitingMedia, [newer.recordID.recordName])
        try FileManager.default.removeItem(at: blocked)
        XCTAssertEqual(receive(newer, on: b, right).applied, 1)
        XCTAssertTrue(right.state.awaitingMedia.isEmpty)
        XCTAssertEqual(try ink(b).load(page: 1)?.strokes.first?.path.first?.location.y, 300)
    }

    func testOpenEditorDefersIncomingUntilDoneThenReaderUpdates() async throws {
        try sendPDF()
        try ink(a).save(mark(120), page: 2, at: time)
        _ = scan(a, left)
        let record = try send(a, left, page: 2)
        let url = b.url(for: item)
        let overlay = ScoreMarkupOverlay(scoreID: item.id, pdf: url)
        let view = PDFView()
        overlay.attach(to: view)
        view.document = PDFDocument(url: url)
        let page = try XCTUnwrap(view.document?.page(at: 1))
        let canvas = try XCTUnwrap(overlay.pdfView(view, overlayViewFor: page) as? ScoreMarkupOverlay.Canvas)
        for _ in 0..<100 where overlay.preparing { try await Task.sleep(for: .milliseconds(10)) }
        overlay.editing = true
        XCTAssertEqual(receive(record, on: b, right).held, 1)
        XCTAssertTrue(canvas.drawing.strokes.isEmpty)
        XCTAssertTrue(overlay.finishEditing())
        XCTAssertEqual(receive(record, on: b, right).applied, 1)
        XCTAssertEqual(canvas.drawing.strokes.count, 1)
        XCTAssertTrue(right.state.awaitingMedia.isEmpty)
    }

    func testBadNamesWrongPDFAndDuplicateNeverAdoptMarks() throws {
        try sendPDF()
        try ink(a).save(mark(50), page: 2, at: time)
        _ = scan(a, left)
        let record = try send(a, left, page: 2)
        let name = record.recordID.recordName
        XCTAssertNil(ScoreInkKey(name + "/.."))
        XCTAssertNil(ScoreInkKey(String(name.dropLast()) + "0"))
        let duplicate = try b.importPDF(from: b.url(for: item))
        let url = b.url(for: item)
        try UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 123, height: 100)).writePDF(to: url) { $0.beginPage() }
        receive(record, on: b, right)
        XCTAssertNil(try ink(b).load(page: 2))
        let other = b.url(for: duplicate)
        let copy = try XCTUnwrap(ScoreInkStore(scoreID: duplicate.id, pdf: other, source: .init(other)))
        XCTAssertNil(try copy.load(page: 2))
        XCTAssertTrue(scan(b, right).allSatisfy { $0.recordType != "ScoreInk" })
        XCTAssertEqual(JournalScoreSync.applyDeletions([name], store: right, library: b, log: { _ in }), 0)
        XCTAssertEqual(b.items.count, 2)
    }

    func testSyncedAttachmentUsesLibraryInkAndChecksBothPDFsBeforeEditing() async throws {
        try sendPDF()
        try ink(a).save(mark(88), page: 1, at: time)
        _ = scan(a, left)
        receive(try send(a, left, page: 1), on: b, right)
        let id = UUID(), directory = b.snapshot().directory
        let url = directory.deletingLastPathComponent().appendingPathComponent("\(id).pdf")
        try FileManager.default.copyItem(at: b.url(for: item), to: url)
        XCTAssertNil(b.journalScore(for: url, attachmentID: id))
        ScoreLibraryStore.applyLink(item.id, to: id, defaults: UserDefaults(suiteName: suites[1])!)
        let score = try XCTUnwrap(b.journalScore(for: url, attachmentID: id))
        let preview = await JournalScoreThumbnails().marked(score, page: 1, size: CGSize(width: 164, height: 164))
        XCTAssertNotNil(preview)
        let journal = ScoreMarkupOverlay(scoreID: item.id, pdf: url, journal: score)
        let view = PDFView()
        journal.attach(to: view)
        view.document = PDFDocument(url: url)
        for _ in 0..<100 where journal.preparing { try await Task.sleep(for: .milliseconds(10)) }
        let edit = try XCTUnwrap(journal.editor(library: b))
        XCTAssertEqual(edit.score.pdf, b.url(for: item))
        XCTAssertEqual(edit.page, 1)
        XCTAssertTrue(edit.ink.finishEditing())
        try Data([42]).write(to: b.url(for: item), options: .atomic)
        XCTAssertNil(journal.editor(library: b))
        b.delete(item)
        let retained = try XCTUnwrap(b.journalScore(for: url, attachmentID: id))
        XCTAssertFalse(retained.canEdit)
        let last = await JournalScoreThumbnails().marked(retained, page: 1, size: CGSize(width: 164, height: 164))
        XCTAssertNotNil(last)
    }

    func testOldDrawingAndInterruptedSaveWhileOfflineNeverBecomeAnImplicitErase() throws {
        try sendPDF()
        let page = try ink(a).file(page: 1)
        try ink(a).save(mark(146), page: 1, at: time)
        var legacy = try XCTUnwrap(PropertyListSerialization.propertyList(from: Data(contentsOf: page), format: nil) as? [String: Any])
        legacy.removeValue(forKey: "userModifiedAt")
        let data = try PropertyListSerialization.data(fromPropertyList: legacy, format: .binary, options: 0)
        try data.write(to: page)
        _ = scan(a, left)
        let record = try send(a, left, page: 1)
        XCTAssertNil(record[JournalScoreKeys.stamp])
        receive(record, on: b, right)
        receive(record, on: a, left)
        XCTAssertEqual(try ink(b).load(page: 1)?.strokes.count, 1)
        try ink(a).save(PKDrawing(), page: 1, at: time.addingTimeInterval(10))
        try FileManager.default.moveItem(at: page, to: page.appendingPathExtension("pending"))
        XCTAssertEqual(scan(a, left).map(\.recordName), [record.recordID.recordName])
        receive(try send(a, left, page: 1), on: b, right)
        XCTAssertEqual(try ink(b).load(page: 1)?.strokes.count, 0)
        try FileManager.default.removeItem(at: page)
        XCTAssertTrue(scan(a, left).isEmpty)
        XCTAssertFalse(left.state.outbox.contains { $0.op == .delete })
    }

    func testRemovingAnAttachedScoreBeforeTheScanStillSendsItsLastOfflineMark() throws {
        try sendPDF()
        try ink(a).save(mark(126), page: 1, at: time)
        a.delete(item)
        let changes = scan(a, left)
        XCTAssertTrue(a.items.isEmpty)
        XCTAssertEqual(changes.filter { $0.recordType == "ScoreInk" }.map(\.op), [.save])
        let page = try send(a, left, page: 1)
        let deletion = JournalSyncRecordType.scoreName(for: item.id.uuidString)
        XCTAssertEqual(JournalScoreSync.applyDeletions([deletion], store: right, library: b, log: { _ in }), 1)
        receive(page, on: b, right)
        XCTAssertTrue(b.items.isEmpty)
        XCTAssertEqual(try ink(b).load(page: 1)?.strokes.first?.path.first?.location.y, 126)
        XCTAssertTrue(scan(b, right).isEmpty)
    }
}
#endif
