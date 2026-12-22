#if DEBUG && !SYNCTEST
import XCTest
import PencilKit
import PDFKit
@testable import Etudes

@MainActor
final class ScoreInkTests: XCTestCase {
    private let id = UUID()
    private var root: URL!
    private var pdf: URL!

    override func setUp() async throws {
        try await super.setUp()
        // The backup flag on tmp is not representative of Documents.
        root = URL.documentsDirectory.appendingPathComponent("InkTests-\(id)")
        let scores = root.appendingPathComponent("Scores")
        try FileManager.default.createDirectory(at: scores, withIntermediateDirectories: true)
        pdf = scores.appendingPathComponent("score.pdf")
        try FileManager.default.moveItem(at: ScoreMarkupSample.make(), to: pdf)
    }

    override func tearDown() async throws {
        try FileManager.default.removeItem(at: root)
        try await super.tearDown()
    }

    private func open(_ url: URL, as scoreID: UUID) throws -> ScoreInkStore {
        try XCTUnwrap(ScoreInkStore(scoreID: scoreID, pdf: url, source: .init(url)))
    }

    private func stroke(_ y: CGFloat, color: UIColor = .black, width: CGFloat = 3) -> PKDrawing {
        let points = [30.0, 60.0, 90.0].map { x in
            PKStrokePoint(location: CGPoint(x: x, y: y), timeOffset: x / 1000,
                          size: CGSize(width: width, height: width), opacity: 1, force: 1,
                          azimuth: 0, altitude: .pi / 2)
        }
        let path = PKStrokePath(controlPoints: points, creationDate: Date())
        return PKDrawing(strokes: [PKStroke(ink: PKInk(.monoline, color: color), path: path)])
    }

    private func reader(page number: Int) async throws -> (ScoreMarkupOverlay, PDFView, ScoreMarkupOverlay.Canvas) {
        let ink = ScoreMarkupOverlay(scoreID: id, pdf: pdf)
        let view = PDFView()
        ink.attach(to: view)
        let doc = try XCTUnwrap(PDFDocument(url: pdf))
        view.document = doc
        let page = try XCTUnwrap(doc.page(at: number - 1))
        let canvas = try XCTUnwrap(ink.pdfView(view, overlayViewFor: page) as? ScoreMarkupOverlay.Canvas)
        for _ in 0..<100 where ink.preparing { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertFalse(ink.preparing || ink.unavailable)
        return (ink, view, canvas)
    }

    func testIdleAutosaveAndImmediateDoneReopenWithEditableInkAndKeepPDFUnchanged() async throws {
        let original = try Data(contentsOf: pdf)
        let store = try open(pdf, as: id)
        let (ink, view, canvas) = try await reader(page: 3)
        defer { withExtendedLifetime(view) {} }
        XCTAssertFalse(canvas.isDrawingEnabled)
        ink.editing = true
        canvas.drawing = stroke(100)
        ink.canvasViewDrawingDidChange(canvas)
        for _ in 0..<100 where !FileManager.default.fileExists(atPath: store.file(page: 3).path) {
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTAssertEqual(try store.load(page: 3)?.strokes.count, 1)
        canvas.drawing = canvas.drawing.appending(stroke(200))
        // Done can beat the change callback.
        XCTAssertTrue(ink.finishEditing())
        let (reopened, freshView, restored) = try await reader(page: 3)
        defer { withExtendedLifetime(freshView) {} }
        XCTAssertFalse(restored.isDrawingEnabled)
        XCTAssertEqual(restored.drawing.strokes.count, 2)
        XCTAssertEqual(restored.drawing.strokes.last?.path.first?.location.y, 200)
        XCTAssertFalse(restored.undoManager?.canUndo ?? true)
        reopened.editing = true
        XCTAssertTrue(restored.isDrawingEnabled)
        restored.drawing = PKDrawing()
        reopened.canvasViewDrawingDidChange(restored)
        XCTAssertTrue(reopened.finishEditing())
        try await Task.sleep(for: .milliseconds(450))
        let (_, _, erased) = try await reader(page: 3)
        XCTAssertTrue(erased.drawing.strokes.isEmpty)
        XCTAssertEqual(try store.load(page: 3)?.strokes.count, 0)
        XCTAssertNil(try store.load(page: 1))
        XCTAssertEqual(try Data(contentsOf: pdf), original)
    }

    func testPageExitAndBackgroundFlushSurviveReopenOnSeparatePages() async throws {
        let (ink, view, canvas) = try await reader(page: 1)
        ink.editing = true
        canvas.drawing = stroke(101)
        let first = try XCTUnwrap(view.document?.page(at: 0))
        ink.pdfView(view, willEndDisplayingOverlayView: canvas, for: first)
        let other = try XCTUnwrap(view.document?.page(at: 3))
        let next = try XCTUnwrap(ink.pdfView(view, overlayViewFor: other) as? ScoreMarkupOverlay.Canvas)
        next.drawing = stroke(404)
        ink.snapshot()
        let store = try open(pdf, as: id)
        XCTAssertTrue(ink.pages.isEmpty, "A real score should release saved pages")
        XCTAssertEqual(try store.load(page: 1)?.strokes.first?.path.first?.location.y, 101)
        XCTAssertEqual(try store.load(page: 4)?.strokes.first?.path.first?.location.y, 404)
        XCTAssertNil(try store.load(page: 2))
    }

    func testFailureKeepsOldFileAndLatestDrawingThroughEvictionAndRetry() async throws {
        let store = try open(pdf, as: id)
        try store.save(stroke(10), page: 1)
        let file = store.file(page: 1)
        let original = try Data(contentsOf: file)
        let (ink, view, canvas) = try await reader(page: 1)
        let blocker = file.appendingPathExtension("pending")
        try FileManager.default.createDirectory(at: blocker, withIntermediateDirectories: false)
        ink.editing = true
        canvas.drawing = canvas.drawing.appending(stroke(80))
        XCTAssertFalse(ink.finishEditing())
        XCTAssertTrue(ink.editing && ink.saveFailed)
        XCTAssertEqual(try Data(contentsOf: file), original)
        let page = try XCTUnwrap(view.document?.page(at: 0))
        ink.pdfView(view, willEndDisplayingOverlayView: canvas, for: page)
        let reloaded = try XCTUnwrap(ink.pdfView(view, overlayViewFor: page) as? ScoreMarkupOverlay.Canvas)
        XCTAssertEqual(reloaded.drawing.strokes.count, 2)
        try FileManager.default.removeItem(at: blocker)
        XCTAssertTrue(ink.finishEditing())
        XCTAssertEqual(try open(pdf, as: id).load(page: 1)?.strokes.count, 2)
    }

    func testInterruptedReplacementRecoversTheNewestDrawingIncludingAnErasure() throws {
        let store = try open(pdf, as: id)
        try store.save(stroke(10), page: 2)
        let pending = store.file(page: 2).appendingPathExtension("pending")
        for newer in [stroke(20).appending(stroke(80)), PKDrawing()] {
            let previous = try Data(contentsOf: store.file(page: 2))
            try store.save(newer, page: 2)
            try FileManager.default.moveItem(at: store.file(page: 2), to: pending)
            try previous.write(to: store.file(page: 2), options: .atomic)
            XCTAssertEqual(try open(pdf, as: id).load(page: 2)?.strokes.count, newer.strokes.count)
            XCTAssertFalse(FileManager.default.fileExists(atPath: pending.path))
            XCTAssertEqual(try store.load(page: 2)?.strokes.count, newer.strokes.count)
        }
    }

    func testUnreadableInkNeverBecomesAnEditableBlank() async throws {
        let store = try open(pdf, as: id)
        try store.save(stroke(10), page: 2)
        let file = store.file(page: 2)
        let damaged = Data("unreadable drawing".utf8)
        try damaged.write(to: file)
        let (ink, view, canvas) = try await reader(page: 2)
        defer { withExtendedLifetime(view) {} }
        ink.editing = true
        XCTAssertTrue(ink.unreadable.contains(2))
        XCTAssertFalse(canvas.isDrawingEnabled)
        canvas.drawing = stroke(90)
        ink.snapshot()
        XCTAssertEqual(try Data(contentsOf: file), damaged)
    }

    func testChangedBytesOrWrongStrokeCountCannotPassAsSavedInk() throws {
        let store = try open(pdf, as: id)
        XCTAssertEqual(store.directory.lastPathComponent, JournalAssetHash.hash(of: pdf))
        try store.save(stroke(80), page: 1)
        let file = store.file(page: 1)
        let original = try Data(contentsOf: file)
        let record = try XCTUnwrap(PropertyListSerialization.propertyList(from: original, format: nil) as? [String: Any])
        for key in ["data", "strokeCount"] {
            var changed = record
            if key == "data" { changed[key] = stroke(90).dataRepresentation() }
            else { changed[key] = 0 }
            let broken = try PropertyListSerialization.data(fromPropertyList: changed, format: .binary, options: 0)
            try broken.write(to: file, options: .atomic)
            XCTAssertThrowsError(try store.load(page: 1))
            XCTAssertEqual(try Data(contentsOf: file), broken)
        }
    }

    func testRenameCopiedContainerDuplicateAndReplacementUseTheRightMarks() throws {
        let suite = "ink-\(id)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let scores = root.appendingPathComponent("Library/Scores")
        let library = ScoreLibraryStore(defaults: defaults, scoresDirectory: scores)
        let item = try library.importPDF(from: pdf)
        let url = library.url(for: item)
        let first = try open(url, as: item.id)
        try first.save(stroke(100), page: 1)
        XCTAssertEqual(BackupPolicy.isExcluded(first.file(page: 1)), false)
        library.rename(item, to: "New title")
        let copy = try library.importPDF(from: pdf, displayName: "New title")
        XCTAssertNil(try open(library.url(for: copy), as: copy.id).load(page: 1))

        let moved = root.appendingPathComponent("RestoredScores")
        try FileManager.default.copyItem(at: scores, to: moved)
        let restored = ScoreLibraryStore(defaults: defaults, scoresDirectory: moved)
        let renamed = try XCTUnwrap(restored.items.first { $0.id == item.id })
        XCTAssertEqual(renamed.title, "New title")
        let local = restored.url(for: renamed)
        XCTAssertEqual(try open(local, as: item.id).load(page: 1)?.strokes.count, 1)
        let source = ScoreInkStore.Source(local)
        let replacement = try ScoreMarkupSample.make(pageCount: 1)
        defer { try? FileManager.default.removeItem(at: replacement) }
        try Data(contentsOf: replacement).write(to: local, options: .atomic)
        XCTAssertNil(ScoreInkStore(scoreID: item.id, pdf: local, source: source))
        let different = try open(local, as: item.id)
        XCTAssertNil(try different.load(page: 1))
        try different.save(stroke(200), page: 1)
        try Data(contentsOf: pdf).write(to: local, options: .atomic)
        XCTAssertEqual(try open(local, as: item.id).load(page: 1)?.strokes.first?.path.first?.location.y, 100)
    }

    func testPrivateMarksAreOnlyForTheOwnersJournalEvenOnTheirOwnFeedPost() {
        XCTAssertTrue(SessionDetailOrigin.journal.isOwnJournal(viewerIsOwner: false, canViewFeed: false))
        XCTAssertTrue(SessionDetailOrigin.journal.isOwnJournal(viewerIsOwner: true, canViewFeed: true))
        XCTAssertFalse(SessionDetailOrigin.journal.isOwnJournal(viewerIsOwner: false, canViewFeed: true))
        for owner in [false, true] {
            for connected in [false, true] {
                XCTAssertFalse(SessionDetailOrigin.connectedFeed.isOwnJournal(viewerIsOwner: owner, canViewFeed: connected))
            }
        }
    }

    func testNewAndLegacySessionLinksFollowOnlyTheSameLocalScoreAndSurviveRemoval() throws {
        let suite = "journal-\(id)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let scores = root.appendingPathComponent("Library/Scores")
        let library = ScoreLibraryStore(defaults: defaults, scoresDirectory: scores)
        library.attachmentContext = { nil } // Retain the attached file (C-138).
        let item = try library.importPDF(from: pdf)
        let url = library.url(for: item)
        let duplicate = try library.importPDF(from: pdf)
        let new = UUID(), legacy = UUID()
        library.linkScore(url, to: new)
        let link = try XCTUnwrap(library.journalScore(for: url, attachmentID: new))
        XCTAssertEqual(link.id, item.id)
        XCTAssertTrue(link.canEdit)
        library.rename(item, to: "A different title")
        XCTAssertEqual(library.journalScore(for: url, attachmentID: legacy), link)
        XCTAssertNil(library.journalScore(for: library.url(for: duplicate), attachmentID: new))
        let unrelated = root.appendingPathComponent(item.fileName)
        try FileManager.default.copyItem(at: url, to: unrelated)
        XCTAssertNil(library.journalScore(for: unrelated, attachmentID: new))
        try open(url, as: item.id).save(stroke(88), page: 2)
        library.delete(item)
        let reopened = ScoreLibraryStore(defaults: defaults, scoresDirectory: scores)
        for attachment in [new, legacy] {
            let removed = try XCTUnwrap(reopened.journalScore(for: url, attachmentID: attachment))
            XCTAssertFalse(removed.canEdit)
            XCTAssertEqual(removed.id, item.id)
            XCTAssertEqual(try open(removed.pdf, as: removed.id).load(page: 2)?.strokes.count, 1)
        }
        XCTAssertNil(try open(library.url(for: duplicate), as: duplicate.id).load(page: 2))
    }

    /// The page and ink are rendered separately. Measure both actual images,
    /// so a correctly positioned mark on a clipped or shifted page fails too.
    func testThumbnailMarkLandsOnPrintedNoteAtAllRotations() async throws {
        func center(_ image: UIImage, red: Bool) throws -> CGPoint {
            let raw = try XCTUnwrap(image.cgImage)
            let w = raw.width, h = raw.height
            let context = try XCTUnwrap(CGContext(data: nil, width: w, height: h, bitsPerComponent: 8,
                bytesPerRow: 4 * w, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.draw(raw, in: CGRect(x: 0, y: 0, width: w, height: h))
            let pixels = try XCTUnwrap(context.data?.assumingMemoryBound(to: UInt8.self))
            var x = 0, y = 0, count = 0
            for i in 0..<(w * h) {
                let p = pixels.advanced(by: i * 4)
                if p[1] < 128 && p[red ? 0 : 2] > 160 && p[red ? 2 : 0] < 90 {
                    x += i % w
                    y += i / w
                    count += 1
                }
            }
            let divisor = try XCTUnwrap(count > 0 ? CGFloat(count) * image.scale : nil,
                                        red ? "Missing ink" : "Printed note clipped out")
            return CGPoint(x: CGFloat(x) / divisor, y: CGFloat(y) / divisor)
        }

        let angles = [0, 90, 180, 270]
        for width in [600, 840] {
            let bounds = CGRect(x: 0, y: 0, width: width, height: 1440 - width)
            let url = root.appendingPathComponent("Scores/Notes-\(width).pdf")
            let data = UIGraphicsPDFRenderer(bounds: bounds).pdfData { renderer in
                for _ in angles {
                    renderer.beginPage()
                    renderer.cgContext.setFillColor(UIColor.blue.cgColor)
                    renderer.cgContext.fillEllipse(in: CGRect(x: 65, y: 110, width: 20, height: 20))
                }
            }
            let document = try XCTUnwrap(PDFDocument(data: data))
            for i in angles.indices {
                let page = try XCTUnwrap(document.page(at: i))
                page.setBounds(bounds.insetBy(dx: 12, dy: 16).offsetBy(dx: 3, dy: -4), for: .cropBox)
                page.rotation = angles[i]
            }
            XCTAssertTrue(document.write(to: url))
            let score = JournalScore(id: UUID(), pdf: url, canEdit: true)
            let store = try open(url, as: score.id)
            let previews = JournalScoreThumbnails()
            for i in angles.indices {
                // The crop starts 15 points from the left and 20 from the top.
                try store.save(stroke(100, color: .red, width: 12), page: i + 1)
                for size in [CGSize(width: 164, height: 164), CGSize(width: 240, height: 320)] {
                    let clean = try XCTUnwrap(AttachmentStore.generatePDFThumbnail(url: url, size: size, page: i + 1))
                    let marked = await previews.marked(score, page: i + 1, size: size)
                    let note = try center(clean, red: false)
                    let ink = try center(XCTUnwrap(marked), red: true)
                    XCTAssertEqual(note.x, ink.x, accuracy: 1, "Rotation \(angles[i])°")
                    XCTAssertEqual(note.y, ink.y, accuracy: 1, "Rotation \(angles[i])°")
                }
            }
        }
    }

    func testPrivateThumbnailFollowsEditsAndErasureWithoutChangingTheSharedThumbnail() async throws {
        let store = try open(pdf, as: id)
        let score = JournalScore(id: id, pdf: pdf, canEdit: true)
        let size = CGSize(width: 240, height: 320)
        let previews = JournalScoreThumbnails()
        let original = try Data(contentsOf: pdf)
        let document = try XCTUnwrap(CGPDFDocument(pdf as CFURL))
        let bounds = CGRect(origin: .zero, size: size)
        for page in 1...5 {
            let clean = try XCTUnwrap(AttachmentStore.generatePDFThumbnail(url: pdf, size: size, page: page)?.pngData())
            try store.save(stroke(161, color: .red), page: page)
            let marked = await previews.marked(score, page: page, size: size)
            let ref = try XCTUnwrap(document.page(at: page))
            let crop = ref.getBoxRect(.cropBox)
            let target = CGPoint(x: crop.minX + 60, y: crop.maxY - 161)
                .applying(ref.getDrawingTransform(.mediaBox, rect: bounds, rotate: 0, preserveAspectRatio: true))
            let context = try XCTUnwrap(CGContext(data: nil, width: 9, height: 9, bitsPerComponent: 8,
                bytesPerRow: 36, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.translateBy(x: 4.5 - target.x * 3, y: 4.5 - target.y * 3)
            context.scaleBy(x: 3, y: 3)
            context.draw(try XCTUnwrap(marked?.cgImage), in: bounds)
            let pixels = try XCTUnwrap(context.data?.assumingMemoryBound(to: UInt8.self))
            XCTAssertTrue((0..<81).contains { pixels[4 * $0] > 150 && pixels[4 * $0 + 1] < 115 },
                          "Missing or displaced mark on page \(page)")
            XCTAssertEqual(AttachmentStore.generatePDFThumbnail(url: pdf, size: size, page: page)?.pngData(), clean)
            try store.save(PKDrawing(), page: page)
            let pending = store.file(page: page).appendingPathExtension("pending")
            try FileManager.default.moveItem(at: store.file(page: page), to: pending)
            let erased = await previews.marked(score, page: page, size: size)
            XCTAssertNil(erased, "An erased page uses the clean original")
            XCTAssertTrue(FileManager.default.fileExists(atPath: pending.path))
        }
        XCTAssertEqual(try Data(contentsOf: pdf), original)
    }
}
#endif
