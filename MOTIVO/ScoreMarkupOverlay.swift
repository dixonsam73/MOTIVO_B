#if DEBUG && !SYNCTEST
import SwiftUI
import PDFKit
import PencilKit

@MainActor
@Observable
final class ScoreMarkupOverlay: NSObject, @MainActor PDFPageOverlayViewProvider, PKCanvasViewDelegate {
    final class Canvas: PKCanvasView {
        private let pageUndo = UndoManager()
        override var undoManager: UndoManager? { pageUndo }
        var number = 0
        // nil until the correct page is loaded. A failed read stays read-only.
        var captured: PKDrawing?
    }

    var editing = false { didSet { configure() } }
    var finger = UIDevice.current.userInterfaceIdiom != .pad { didSet { configure() } }
    var tool = DrawingTool.fine { didSet { configure() } }
    private(set) var canUndo = false
    private(set) var canRedo = false
    private(set) var preparing = false
    private(set) var unavailable = false
    private(set) var unreadable: Set<Int> = []
    private(set) var saveFailed = false
    @ObservationIgnored private(set) weak var viewer: PDFView?
    // Only the disposable sample keeps all its pages in memory (zero-based).
    @ObservationIgnored private(set) var pages: [Int: Data] = [:]
    private let visible = NSMapTable<PDFPage, Canvas>.weakToWeakObjects()
    private let sample: Bool
    @ObservationIgnored private var store: ScoreInkStore?
    @ObservationIgnored private var pending: [Int: PKDrawing] = [:]
    @ObservationIgnored private var autosave: Task<Void, Never>?
    @ObservationIgnored private var generation = 0
    private let writer = DispatchQueue(label: "etudes.score-ink", qos: .userInitiated)

    override init() {
        sample = true
        super.init()
    }

    init(scoreID: UUID, pdf: URL) {
        sample = false
        super.init()
        preparing = true
        let source = ScoreInkStore.Source(pdf)
        Task { [weak self] in
            let opened = await Task.detached(priority: .userInitiated) {
                ScoreInkStore(scoreID: scoreID, pdf: pdf, source: source)
            }.value
            guard let self else { return }
            store = opened
            unavailable = opened == nil || ScoreInkStore.Source(pdf) != source
            preparing = false
            for canvas in canvases { restore(canvas) }
            refreshHistory()
        }
    }

    var currentCanvas: Canvas? {
        guard let page = viewer?.currentPage else { return nil }
        return visible.object(forKey: page)
    }
    private var canvases: [Canvas] { visible.objectEnumerator()?.allObjects as? [Canvas] ?? [] }
    var history: UndoManager? { currentCanvas?.undoManager }

    func status(page: Int) -> String {
        if sample { return "Ink clears on close" }
        if saveFailed { return "Couldn’t save" }
        if unreadable.contains(page) { return "Read only" }
        return "Autosaves on this device"
    }

    func undo() { history?.undo(); refreshHistory() }
    func redo() { history?.redo(); refreshHistory() }

    @discardableResult
    func finishEditing() -> Bool {
        snapshot()
        guard !saveFailed else { return false }
        editing = false
        return true
    }

    func attach(to view: PDFView) {
        if viewer != nil { snapshot() }
        viewer?.pageOverlayViewProvider = nil
        visible.removeAllObjects()
        viewer = view
        view.pageOverlayViewProvider = self
        configure()
    }

    private func configure() {
        viewer?.isInMarkupMode = editing
        for canvas in canvases { configure(canvas) }
        refreshHistory()
    }

    private func configure(_ canvas: Canvas) {
        let enabled = editing && canvas.captured != nil
        canvas.isUserInteractionEnabled = enabled
        canvas.isDrawingEnabled = enabled
        canvas.drawingPolicy = finger ? .anyInput : .pencilOnly
        canvas.tool = tool.pencilKitTool
    }

    func pdfView(_ view: PDFView, overlayViewFor page: PDFPage) -> UIView? {
        guard view === viewer, let document = view.document else { return nil }
        if let existing = visible.object(forKey: page) { return existing }
        let index = document.index(for: page)
        guard index != NSNotFound else { return nil }
        let canvas = Canvas()
        canvas.number = index + 1
        canvas.isOpaque = false
        canvas.backgroundColor = .clear
        canvas.overrideUserInterfaceStyle = .light
        canvas.contentInsetAdjustmentBehavior = .never
        canvas.isScrollEnabled = false
        visible.setObject(canvas, forKey: page)
        restore(canvas)
        refreshHistory()
        return canvas
    }

    private func restore(_ canvas: Canvas) {
        defer { configure(canvas) }
        guard !preparing, !unavailable else { return }
        let page = canvas.number
        do {
            if sample {
                if let data = pages[page - 1] { canvas.drawing = try PKDrawing(data: data) }
            } else if let drawing = try pending[page] ?? store?.load(page: page) {
                canvas.drawing = drawing
            }
            canvas.captured = canvas.drawing
            canvas.undoManager?.removeAllActions()
            canvas.delegate = self
            if unreadable.contains(page) { unreadable.remove(page) }
        } catch {
            unreadable.insert(page)
        }
    }

    func pdfView(_ view: PDFView, willEndDisplayingOverlayView overlay: UIView, for page: PDFPage) {
        guard view === viewer, let canvas = visible.object(forKey: page), canvas === overlay else { return }
        capture(canvas)
        canvas.delegate = nil
        visible.removeObject(forKey: page)
        flush()
        refreshHistory()
    }

    /// Also sample the live drawing here. A final stroke or undo may not
    /// have delivered its delegate callback by the time the reader closes.
    func snapshot() {
        for canvas in canvases { capture(canvas) }
        flush()
    }

    private func capture(_ canvas: Canvas) {
        guard let previous = canvas.captured else { return }
        let drawing = canvas.drawing
        guard drawing != previous else { return }
        canvas.captured = drawing
        if sample {
            pages[canvas.number - 1] = drawing.strokes.isEmpty ? nil : drawing.dataRepresentation()
        } else {
            pending[canvas.number] = drawing
        }
    }

    func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
        refreshHistory()
        guard let canvas = canvasView as? Canvas, !sample else { return }
        capture(canvas)
        guard !pending.isEmpty, autosave == nil else { return }
        // Coalesce strokes without making a long run of writing wait for
        // the user to stop. Encode and write the value copy off the UI thread.
        autosave = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(350)) } catch { return }
            self?.saveSoon()
        }
    }

    private func saveSoon() {
        autosave = nil
        guard let store, !pending.isEmpty else { return }
        generation += 1
        let ticket = generation, changes = pending
        writer.async { [weak self] in
            let failed = Self.write(changes, to: store)
            DispatchQueue.main.async { [weak self] in
                guard let self, generation == ticket else { return }
                for (page, drawing) in changes where pending[page] == drawing && !failed.contains(page) {
                    pending.removeValue(forKey: page)
                }
                saveFailed = !failed.isEmpty
            }
        }
    }

    /// The same serial queue drains any older save before the last write.
    /// Failed pages stay editable in memory, even after PDFKit evicts them.
    private func flush() {
        autosave?.cancel()
        autosave = nil
        guard let store, !pending.isEmpty else { return }
        generation += 1
        let changes = pending
        let failed = writer.sync { Self.write(changes, to: store) }
        pending = changes.filter { failed.contains($0.key) }
        saveFailed = !failed.isEmpty
    }

    nonisolated private static func write(_ changes: [Int: PKDrawing], to store: ScoreInkStore) -> Set<Int> {
        var failed: Set<Int> = []
        for (page, drawing) in changes {
            do { try store.save(drawing, page: page) }
            catch { failed.insert(page) }
        }
        return failed
    }

    func refreshHistory() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.canUndo = self.history?.canUndo ?? false
            self.canRedo = self.history?.canRedo ?? false
        }
    }
}
#endif
