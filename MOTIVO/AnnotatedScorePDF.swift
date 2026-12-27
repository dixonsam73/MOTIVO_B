#if DEBUG
import PDFKit
import PencilKit
import Observation

/// Each visit to Choose destination starts on Original. Opting in freezes
/// one PDF for every route, including Share Outside Études after a size refusal.
@MainActor @Observable
final class ScoreShareVersion {
    var includeMarks = false {
        didSet {
            guard includeMarks != oldValue else { return }
            pdf = nil
            error = nil
        }
    }
    private var pdf: AnnotatedScorePDF?
    private(set) var error: String?
    var ready: Bool { !includeMarks || pdf != nil }

    func prepare(_ score: ConnectedScoreShareRequest, pages: [Int]?) async {
        guard includeMarks, pdf == nil else { return }
        error = nil
        let revision = JournalScoreChanges.shared.revisions[score.scoreID]
        do {
            let file = try await AnnotatedScorePDF.make(for: score, pages: pages)
            guard includeMarks, !Task.isCancelled else { return }
            guard revision == JournalScoreChanges.shared.revisions[score.scoreID] else {
                throw AnnotatedScorePDF.Failure.changed
            }
            pdf = file
        } catch {
            guard includeMarks, !Task.isCancelled else { return }
            self.error = (error as? AnnotatedScorePDF.Failure ?? .export).localizedDescription
        }
    }

    /// Only a deliberate Original choice may return nil.
    func export(for score: ConnectedScoreShareRequest, pages: [Int]?, measured: URL? = nil) throws -> AnnotatedScorePDF? {
        guard includeMarks else { return nil }
        guard let pdf else { throw AnnotatedScorePDF.Failure.export }
        try pdf.check(for: score, pages: pages, measured: measured)
        return pdf
    }
}

/// A single, immutable export. Keep the file alive while the recipient picker,
/// size warning or system share sheet is using it. Never own the source URL.
final class AnnotatedScorePDF: Sendable {
    enum Failure: LocalizedError {
        case changed, unreadable(Int), unmarked, export

        var errorDescription: String? {
            switch self {
            case .changed: "The score changed. Reopen it before sharing."
            case .unreadable(let page): "Couldn’t read the marks on page \(page). Check that page in Scores."
            case .unmarked: "There are no marks on these pages. Choose Original or select other pages."
            case .export: "Couldn’t prepare the annotated PDF. Check your available storage and try again."
            }
        }
    }

    let url: URL
    private let pageCount: Int
    private let folder: URL
    private let requestID: UUID
    private let selection: [Int]?

    private init(folder: URL, url: URL, pageCount: Int, requestID: UUID, selection: [Int]?) {
        self.folder = folder
        self.url = url
        self.pageCount = pageCount
        self.requestID = requestID
        self.selection = selection
    }

    deinit { try? FileManager.default.removeItem(at: folder) }

    var payload: ConnectedAttachmentUploadPayload {
        ConnectedAttachmentUploadPayload(localURL: url, filename: url.lastPathComponent,
            attachmentName: url.lastPathComponent, mimeType: "application/pdf", pageCount: pageCount)
    }

    func check(for score: ConnectedScoreShareRequest, pages: [Int]?, measured: URL? = nil) throws {
        guard score.id == requestID, pages == selection, measured == nil || measured == url,
              FileManager.default.fileExists(atPath: url.path) else { throw Failure.export }
    }

    /// Read only the selected original pages. Missing ink and intentional
    /// erasures are blank. A damaged drawing aborts the entire share.
    @concurrent
    static func make(for score: ConnectedScoreShareRequest, pages: [Int]?) async throws -> AnnotatedScorePDF {
        try Task.checkCancellation()
        guard let ink = score.ink, ink.scoreID == score.scoreID,
              ScoreInkStore.Source(score.url) == ink.source,
              let source = PDFDocument(url: score.url), !source.isLocked, source.pageCount > 0
        else { throw Failure.changed }
        let numbers = pages.map { Set($0).sorted() } ?? Array(1...source.pageCount)
        guard !numbers.isEmpty, numbers.allSatisfy({ (1...source.pageCount).contains($0) })
        else { throw Failure.changed }

        let manager = FileManager.default
        let folder = manager.temporaryDirectory.appendingPathComponent("ScoreShare-\(UUID())", isDirectory: true)
        let name = ScoreShareName.annotatedFilename(title: score.title, selectedPages: pages)
        let url = folder.appendingPathComponent(name)
        try manager.createDirectory(at: folder, withIntermediateDirectories: false)
        do {
            try write(source, numbers: numbers, ink: ink, to: url)
            try Task.checkCancellation()
            guard ScoreInkStore.Source(score.url) == ink.source else { throw Failure.changed }
            guard let result = CGPDFDocument(url as CFURL), result.numberOfPages == numbers.count,
                  !ManuscriptSketchFile.carriesSketch(url) else { throw Failure.export }
            return AnnotatedScorePDF(folder: folder, url: url, pageCount: numbers.count,
                                     requestID: score.id, selection: pages)
        } catch {
            try? manager.removeItem(at: folder)
            throw error
        }
    }

    private static func write(_ document: PDFDocument, numbers: [Int], ink: ScoreInkStore, to url: URL) throws {
        guard let context = CGContext(url as CFURL, mediaBox: nil, nil) else { throw Failure.export }
        defer { context.closePDF() }
        var marked = false
        for number in numbers {
            try Task.checkCancellation()
            try autoreleasepool {
                guard let page = document.page(at: number - 1) else { throw Failure.changed }
                let drawing: PKDrawing?
                do { drawing = try ink.load(page: number, recover: false) }
                catch { throw Failure.unreadable(number) }
                if try ScoreInkRenderer.writePage(page, drawing: drawing, to: context) { marked = true }
            }
        }
        guard marked else { throw Failure.unmarked }
    }
}
#endif
