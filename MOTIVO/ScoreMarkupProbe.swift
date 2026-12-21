#if DEBUG && !SYNCTEST
import SwiftUI
import PDFKit
import PencilKit

/// A disposable sample that exercises the same reader and controls as a
/// library score, without changing the active score or its page memory.
struct ScoreMarkupProbe: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var ink = ScoreMarkupOverlay()
    @State private var url: URL?
    @State private var page = 1
    @State private var reload = 0
    @State private var preview: FlatPage?
    @State private var error: String?

    var body: some View {
        Group {
            if let url {
                PDFScoreView(
                    url: url, initialPage: page, background: Theme.Colors.background(scheme),
                    onPageChange: { page = $0 },
                    onFailure: { error = "Couldn’t open the sample score." }
                )
                .environment(ink)
                .id(reload)
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .top) {
            if !ink.editing {
                HStack {
                    Button("Close") { dismiss() }
                        .accessibilityLabel("Close markup test")
                    Spacer()
                    Button("Reload") {
                        ink.snapshot()
                        reload += 1
                    }
                    Spacer()
                    Button("Preview") { showPreview() }
                        .accessibilityHint("Make a flattened PDF of this page only")
                    Spacer()
                    Button("Markup") { ink.editing = true }
                        .fontWeight(.semibold)
                }
                .frame(minHeight: 48)
                .padding(.horizontal)
                .clearOfWindowControls()
                .tint(ListeningStyle.green(scheme))
                .background(.thinMaterial)
            }
        }
        .appBackground()
        .task {
            guard url == nil else { return }
            do { url = try ScoreMarkupSample.make() }
            catch { self.error = "Couldn’t prepare the test score." }
        }
        .onDisappear {
            if let url { try? FileManager.default.removeItem(at: url) }
        }
        .sheet(item: $preview) { page in
            NavigationStack {
                page
                    .navigationTitle("Flattened page \(page.number)")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { Button("Close preview") { preview = nil } }
            }
            .presentationSizing(.page)
        }
        .alert("Markup test", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") {}
        } message: { Text(error ?? "") }
    }

    private func showPreview() {
        guard let page = ink.viewer?.currentPage, let number = page.document?.index(for: page),
              number != NSNotFound else { return }
        ink.snapshot()
        do {
            let data = try ScoreMarkupSample.flatten(page, strokes: ink.pages[number])
            guard let document = PDFDocument(data: data) else { throw CocoaError(.fileReadCorruptFile) }
            preview = FlatPage(number: number + 1, document: document)
        } catch {
            self.error = "Couldn’t make a flattened PDF of this page."
        }
    }

    private struct FlatPage: UIViewRepresentable, Identifiable {
        let id = UUID()
        let number: Int
        let document: PDFDocument
        func makeUIView(context: Context) -> PDFView {
            let view = PDFView()
            view.document = document
            view.autoScales = true
            return view
        }
        func updateUIView(_ view: PDFView, context: Context) {}
    }
}

struct ScoreMarkupHeader: View {
    @Environment(\.colorScheme) private var scheme
    let page: Int
    let count: Int
    let reader: PDFScoreController
    let jump: () -> Void
    let done: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button { _ = reader.goToPage(page - 1) } label: {
                Image(systemName: "chevron.left").frame(width: 44, height: 44)
            }
            .accessibilityLabel("Previous page")
            .disabled(page <= 1)
            Button(action: jump) {
                Text("\(page) / \(count)").font(.subheadline.monospacedDigit())
                    .lineLimit(1).minimumScaleFactor(0.7).frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Page \(page) of \(count)")
            .accessibilityHint("Tap to jump to a page")
            Button { _ = reader.goToPage(page + 1) } label: {
                Image(systemName: "chevron.right").frame(width: 44, height: 44)
            }
            .accessibilityLabel("Next page")
            .disabled(page >= count)
            Spacer(minLength: 4)
            Text("Ink clears on close")
                .font(.caption)
                .foregroundStyle(ListeningStyle.slate(scheme))
                .multilineTextAlignment(.center)
            Spacer(minLength: 8)
            Button("Done", action: done)
                .fontWeight(.semibold)
                .tint(ListeningStyle.green(scheme))
                .frame(minWidth: 44, minHeight: 44)
                .fixedSize()
        }
        .padding(.leading, 4)
        .padding(.trailing, 16)
        .padding(.vertical, 3)
        .tint(ListeningStyle.slate(scheme))
        .clearOfWindowControls()
    }
}

@MainActor
@Observable
final class ScoreMarkupOverlay: NSObject, @MainActor PDFPageOverlayViewProvider, PKCanvasViewDelegate {
    final class Canvas: PKCanvasView {
        private let pageUndo = UndoManager()
        override var undoManager: UndoManager? { pageUndo }
    }

    var editing = false { didSet { configure() } }
    var finger = UIDevice.current.userInterfaceIdiom != .pad { didSet { configure() } }
    var tool = DrawingTool.fine { didSet { configure() } }
    private(set) var canUndo = false
    private(set) var canRedo = false
    @ObservationIgnored private(set) weak var viewer: PDFView?
    @ObservationIgnored private(set) var pages: [Int: Data] = [:]
    // PDFKit owns the views. Only encoded PencilKit data survives eviction or Reload.
    private let visible = NSMapTable<PDFPage, Canvas>.weakToWeakObjects()
    var currentCanvas: Canvas? {
        guard let page = viewer?.currentPage else { return nil }
        return visible.object(forKey: page)
    }
    var history: UndoManager? { currentCanvas?.undoManager }

    func undo() { history?.undo(); refreshHistory() }
    func redo() { history?.redo(); refreshHistory() }

    func attach(to view: PDFView) {
        viewer?.pageOverlayViewProvider = nil
        visible.removeAllObjects()
        viewer = view
        view.pageOverlayViewProvider = self
        configure()
    }

    private func configure() {
        viewer?.isInMarkupMode = editing
        for case let canvas as Canvas in visible.objectEnumerator()?.allObjects ?? [] { configure(canvas) }
        refreshHistory()
    }

    private func configure(_ canvas: Canvas) {
        canvas.isUserInteractionEnabled = editing
        canvas.isDrawingEnabled = editing
        canvas.drawingPolicy = finger ? .anyInput : .pencilOnly
        canvas.tool = tool.pencilKitTool
    }

    func pdfView(_ view: PDFView, overlayViewFor page: PDFPage) -> UIView? {
        guard view === viewer, let document = view.document else { return nil }
        if let existing = visible.object(forKey: page) { return existing }
        let canvas = Canvas()
        canvas.isOpaque = false
        canvas.backgroundColor = .clear
        canvas.overrideUserInterfaceStyle = .light
        canvas.contentInsetAdjustmentBehavior = .never
        canvas.isScrollEnabled = false
        if let data = pages[document.index(for: page)], let drawing = try? PKDrawing(data: data) {
            canvas.drawing = drawing
        }
        canvas.delegate = self
        visible.setObject(canvas, forKey: page)
        configure(canvas)
        refreshHistory()
        return canvas
    }

    func pdfView(_ view: PDFView, willEndDisplayingOverlayView overlay: UIView, for page: PDFPage) {
        guard view === viewer, let canvas = visible.object(forKey: page), canvas === overlay else { return }
        capture(canvas, page)
        visible.removeObject(forKey: page)
        refreshHistory()
    }

    func snapshot() {
        for case let page as PDFPage in visible.keyEnumerator() {
            if let canvas = visible.object(forKey: page) { capture(canvas, page) }
        }
    }

    private func capture(_ canvas: Canvas, _ page: PDFPage) {
        guard let doc = viewer?.document, page.document === doc else { return }
        let drawing = canvas.drawing
        pages[doc.index(for: page)] = drawing.strokes.isEmpty ? nil : drawing.dataRepresentation()
    }

    func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) { refreshHistory() }

    func refreshHistory() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.canUndo = self.history?.canUndo ?? false
            self.canRedo = self.history?.canRedo ?? false
        }
    }
}
#endif
