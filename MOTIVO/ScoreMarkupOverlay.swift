#if DEBUG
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
    private let visible = NSMapTable<PDFPage, UIView>.weakToWeakObjects()
    private let sample: Bool
    private(set) var journal: JournalScore?
    @ObservationIgnored private var store: ScoreInkStore?
    @ObservationIgnored private var originalStore: ScoreInkStore?
    private static let readers = NSHashTable<ScoreMarkupOverlay>.weakObjects()

    static func isEditing(scoreID: UUID) -> Bool {
        readers.allObjects.contains { $0.store?.scoreID == scoreID && ($0.editing || !$0.pending.isEmpty) }
    }

    static func isEditing(_ target: URL) -> Bool {
        readers.allObjects.contains {
            $0.store?.directory == target.deletingLastPathComponent() && ($0.editing || !$0.pending.isEmpty)
        }
    }

    static func imported(_ id: UUID, target: URL) {
        JournalScoreChanges.shared.edited(id)
        for reader in readers.allObjects where reader.store?.directory == target.deletingLastPathComponent() {
            reader.reloadJournal()
            for canvas in reader.canvases where reader.store?.file(page: canvas.number) == target {
                canvas.delegate = nil
                reader.restore(canvas)
            }
            reader.refreshHistory()
        }
    }
    @ObservationIgnored private var pending: [Int: PKDrawing] = [:]
    @ObservationIgnored private var autosave: Task<Void, Never>?
    @ObservationIgnored private var generation = 0
    private let writer = DispatchQueue(label: "etudes.score-ink", qos: .userInitiated)

    override init() {
        sample = true
        super.init()
    }

    init(scoreID: UUID, pdf: URL, journal: JournalScore? = nil) {
        sample = false
        super.init()
        self.journal = journal
        Self.readers.add(self)
        preparing = true
        let source = ScoreInkStore.Source(pdf)
        Task { [weak self] in
            let (opened, original) = await Task.detached(priority: .userInitiated) {
                let opened = ScoreInkStore(scoreID: scoreID, pdf: pdf, source: source, scores: journal?.scores)
                let original = journal?.original.flatMap { ScoreInkStore(scoreID: scoreID, pdf: $0, source: .init($0)) }
                return (opened, original)
            }.value
            guard let self else { return }
            store = opened
            originalStore = original
            unavailable = opened == nil || ScoreInkStore.Source(pdf) != source
            preparing = false
            for canvas in canvases { restore(canvas) }
            reloadJournal()
            refreshHistory()
        }
    }

    /// A separate full-document viewer uses the very same durable drawings.
    /// Reuse the verified source, never the excerpt's page numbers or canvases.
    private init(editing store: ScoreInkStore) {
        sample = false
        super.init()
        self.store = store
        Self.readers.add(self)
        editing = true
    }

    func originalPage(_ displayedPage: Int) -> Int? {
        guard let document = viewer?.document, displayedPage > 0, displayedPage <= document.pageCount else { return nil }
        if let excerpt = document as? ScorePageExcerpt {
            guard excerpt.originalPages.indices.contains(displayedPage - 1) else { return nil }
            return excerpt.originalPages[displayedPage - 1]
        }
        return displayedPage
    }

    func editor(library: ScoreLibraryStore) -> JournalScoreEditor.Request? {
        guard let journal, journal.canEdit, !unavailable, let store,
              let editable = journal.original == nil ? store : originalStore, editable.directory == store.directory,
              let page = viewer?.currentPage, let document = viewer?.document,
              let current = library.journalScore(for: journal.original ?? journal.pdf), current.id == journal.id, current.canEdit,
              ScoreInkStore.Source(current.pdf) == editable.source,
              ScoreInkStore.Source(journal.pdf) == store.source else { return nil }
        let index = document.index(for: page)
        guard index != NSNotFound, let number = originalPage(index + 1),
              !unreadable.contains(number) else { return nil }
        return .init(score: current, page: number, ink: ScoreMarkupOverlay(editing: editable))
    }

    func reloadJournal() {
        guard journal != nil else { return }
        for case let page as JournalInkView in overlays { restore(page) }
    }

    private func restore(_ page: JournalInkView) {
        guard !preparing, !unavailable, let store else { return }
        page.load(from: store) { [weak self, number = page.number] loaded in
            if loaded { self?.unreadable.remove(number) }
            else { self?.unreadable.insert(number) }
        }
    }

    var currentCanvas: Canvas? {
        guard let page = viewer?.currentPage else { return nil }
        return visible.object(forKey: page) as? Canvas
    }
    private var overlays: [UIView] { visible.objectEnumerator()?.allObjects as? [UIView] ?? [] }
    private var canvases: [Canvas] { overlays.compactMap { $0 as? Canvas } }
    var history: UndoManager? { currentCanvas?.undoManager }

    /// Sharing is available from the library reader after Done has flushed
    /// the last stroke. Reuse its verified PDF identity and saved drawings.
    var inkForSharing: ScoreInkStore? {
        guard journal == nil, !editing, !saveFailed, !unavailable, pending.isEmpty,
              let store, FileManager.default.fileExists(atPath: store.directory.path) else { return nil }
        return store
    }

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
        if let store, journal == nil {
            JournalScoreChanges.shared.edited(store.scoreID)
            JournalScoreMirror.onInkClosed?()
        }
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
        viewer?.isInMarkupMode = editing && journal == nil
        for canvas in canvases { configure(canvas) }
        refreshHistory()
    }

    private func configure(_ canvas: Canvas) {
        let enabled = journal == nil && editing && canvas.captured != nil
        canvas.isUserInteractionEnabled = enabled
        canvas.isDrawingEnabled = enabled
        canvas.drawingPolicy = finger ? .anyInput : .pencilOnly
        canvas.tool = tool.pencilKitTool
    }

    func pdfView(_ view: PDFView, overlayViewFor page: PDFPage) -> UIView? {
        guard view === viewer, let document = view.document else { return nil }
        if let existing = visible.object(forKey: page) { return existing }
        let index = document.index(for: page)
        guard index != NSNotFound, let number = originalPage(index + 1) else { return nil }
        if journal != nil {
            let overlay = JournalInkView(number: number, size: page.bounds(for: .cropBox).size)
            visible.setObject(overlay, forKey: page)
            restore(overlay)
            return overlay
        }
        let canvas = Canvas()
        canvas.number = number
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
        guard view === viewer, visible.object(forKey: page) === overlay else { return }
        visible.removeObject(forKey: page)
        guard let canvas = overlay as? Canvas else { return }
        capture(canvas)
        canvas.delegate = nil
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
        guard journal == nil, let previous = canvas.captured else { return }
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
