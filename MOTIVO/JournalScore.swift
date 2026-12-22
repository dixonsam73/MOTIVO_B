#if DEBUG
import SwiftUI
import PDFKit
import PencilKit

/// A library score opened from its owner's saved entry. The session owns
/// the page selection. Scores owns the drawing and all edits to it.
struct JournalScore: Equatable, Sendable {
    let id: UUID
    let pdf: URL
    let canEdit: Bool
    var scores: URL? = nil
    var original: URL? = nil

    @MainActor var previewID: String {
        "\(id)-\(JournalScoreChanges.shared.revisions[id, default: 0])"
    }
}

/// Refresh visible private previews without editing the session or marking
/// an already shared attachment as changed.
@MainActor @Observable
final class JournalScoreChanges {
    static let shared = JournalScoreChanges()
    private(set) var revisions: [UUID: Int] = [:]
    func edited(_ scoreID: UUID) { revisions[scoreID, default: 0] &+= 1 }
}

/// Many entries can reference one large scan. Hash it once per source
/// while scrolling. Keep only the verified location, never a drawing.
actor JournalScoreThumbnails {
    static let shared = JournalScoreThumbnails()
    private var stores: [URL: ScoreInkStore] = [:]

    func marked(_ score: JournalScore, page: Int, size: CGSize) -> UIImage? {
        let pdf = score.pdf
        let folder = ScoreInkStore.folder(for: score.id, in: score.scores ?? pdf.deletingLastPathComponent())
        guard !Task.isCancelled, page > 0, FileManager.default.fileExists(atPath: folder.path),
              let source = ScoreInkStore.Source(pdf) else { return nil }
        if stores[pdf]?.source != source || stores[pdf]?.scoreID != score.id {
            stores[pdf] = ScoreInkStore(scoreID: score.id, pdf: pdf, source: source, scores: score.scores)
        }
        // A preview must never rename the editor's pending save.
        guard !Task.isCancelled, let store = stores[pdf],
              let ink = try? store.load(page: page, recover: false), !ink.strokes.isEmpty,
              let document = CGPDFDocument(pdf as CFURL), let original = document.page(at: page),
              let clean = AttachmentStore.generatePDFThumbnail(url: pdf, size: size, page: page),
              ScoreInkStore.Source(pdf) == source else { return nil }
        // Composite onto a new image. The original thumbnail cache is
        // also used by Connected, and must never contain private marks.
        let bounds = CGRect(origin: .zero, size: size)
        let transform = original.getDrawingTransform(.mediaBox, rect: bounds, rotate: 0, preserveAspectRatio: true)
        let format = UIGraphicsImageRendererFormat()
        format.scale = clean.scale
        return UIGraphicsImageRenderer(size: size, format: format).image { renderer in
            clean.draw(in: bounds)
            let context = renderer.cgContext
            context.translateBy(x: 0, y: size.height)
            context.scaleBy(x: 1, y: -1)
            context.concatenate(transform)
            let scale = hypot(transform.a, transform.b) * format.scale
            try? ScoreInkRenderer.draw(ink, on: original, in: context, scale: scale)
        }
    }
}

/// The filtered reader has its own indices. Record only pages PDFKit
/// actually inserted, in display order. Page numbers here start at one.
final class ScorePageExcerpt: PDFDocument {
    var originalPages: [Int] = []
}

/// A passive PDFKit overlay. A disabled PencilKit canvas could show a
/// blank page even when a saved drawing was present (C-314).
final class JournalInkView: UIView {
    let number: Int
    private let size: CGSize
    private let marks = UIImageView()
    private var render: Task<Void, Never>?

    init(number: Int, size: CGSize) {
        self.number = number
        self.size = size
        super.init(frame: CGRect(origin: .zero, size: size))
        isUserInteractionEnabled = false
        addSubview(marks)
    }

    required init?(coder: NSCoder) { return nil }

    func load(from store: ScoreInkStore, completion: @escaping (Bool) -> Void) {
        render?.cancel()
        marks.image = nil
        render = Task { [weak self, number, size] in
            let result = await Task.detached(priority: .userInitiated) { () throws -> (CGImage, CGRect)? in
                guard let drawing = try store.load(page: number, recover: false) else { return nil }
                return try ScoreInkRenderer.render(drawing, size: size, scale: 3)
            }.result
            guard let self, !Task.isCancelled else { return }
            do {
                if let (image, area) = try result.get() {
                    marks.frame = area
                    marks.image = UIImage(cgImage: image)
                }
                completion(true)
            } catch { completion(false) }
        }
    }
}

struct JournalScoreEditor: View {
    struct Request: Identifiable {
        let score: JournalScore
        let page: Int
        let ink: ScoreMarkupOverlay
        var id: UUID { score.id }
    }

    let request: Request
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        PDFScoreView(url: request.score.pdf, initialPage: request.page,
                     background: Theme.Colors.background(scheme))
            .environment(request.ink)
            .keepsScreenOnForScore(owner: "score-editor-journal")
            .interactiveDismissDisabled()
            // Done turns editing off only after every page has saved.
            .onChange(of: request.ink.editing) { _, editing in
                if !editing { dismiss() }
            }
    }
}
#endif
