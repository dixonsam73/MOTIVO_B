#if DEBUG && !SYNCTEST
import SwiftUI
import PDFKit
import PencilKit

/// A disposable session. Neither the active score nor the library's page memory is involved.
struct ScoreMarkupProbe: View {
    enum Source: Identifiable, Hashable {
        case sample, library(URL)
        var id: Self { self }
    }

    let source: Source
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @StateObject private var ink = ScoreMarkupOverlay()
    @State private var reader = PDFScoreController()
    @State private var url: URL?
    @State private var index = 0
    @State private var count = 0
    @State private var preview: FlatPage?
    @State private var error: String?

    private var tint: Color {
        scheme == .dark ? Color(red: 0.60, green: 0.83, blue: 0.69) : Theme.Colors.primaryAction
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Close") { dismiss() }
                    .accessibilityLabel("Close markup test")
                Spacer()
                VStack(spacing: 1) {
                    Text(ink.editing ? (ink.finger ? "Finger drawing" : "Apple Pencil") : "Markup test")
                        .font(.subheadline.bold())
                    Text("Ink clears on close").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button(ink.editing ? "Done" : "Markup") { ink.editing.toggle() }
                    .fontWeight(.semibold)
                    .disabled(count == 0)
            }
            .frame(minHeight: 50)
            .padding(.horizontal)
            .clearOfWindowControls()

            if let url {
                PDFScoreRepresentable(
                    url: url, selectedPages: nil, controller: reader,
                    pageIndex: $index, pageCount: $count, initialPage: index + 1,
                    onPageChange: { _ in ink.refreshHistory() },
                    onFailure: { error = "Couldn’t open this score." }, markupTest: ink
                )
                .id(ObjectIdentifier(reader))
                .background(Color(uiColor: .systemGray5))
            } else {
                Spacer()
                ProgressView()
                Spacer()
            }

            HStack(spacing: 0) {
                Button { _ = reader.goToPage(index) } label: {
                    icon("chevron.left", "Previous page")
                }.disabled(index == 0)
                Spacer(minLength: 0)
                if ink.editing {
                    tools
                } else {
                    Button("Reload") {
                        ink.snapshot()
                        reader.viewDidDisappear()
                        reader = PDFScoreController()
                    }
                    Spacer(minLength: 2)
                    Text("\(index + 1) / \(count)").font(.subheadline.monospacedDigit())
                    Spacer(minLength: 2)
                    Button("Preview") { showPreview() }
                        .accessibilityHint("Make a flattened PDF of this page only")
                }
                Spacer(minLength: 0)
                Button { _ = reader.goToPage(index + 2) } label: {
                    icon("chevron.right", "Next page")
                }.disabled(index + 1 >= count)
            }
            .frame(maxWidth: 540, minHeight: 52)
            .disabled(count == 0)
        }
        .appBackground()
        .tint(tint)
        .task {
            guard url == nil else { return }
            switch source {
            case .sample:
                do { url = try ScoreMarkupSample.make() }
                catch { self.error = "Couldn’t prepare the test score." }
            case .library(let original): url = original
            }
        }
        .onDisappear {
            reader.viewDidDisappear()
            if case .sample = source, let url { try? FileManager.default.removeItem(at: url) }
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

    @ViewBuilder private var tools: some View {
        ForEach(ScoreMarkupOverlay.Tool.allCases, id: \.self) { tool in
            Button { ink.tool = tool } label: {
                icon(tool.rawValue, tool.label)
                    .background(ink.tool == tool ? tint.opacity(0.17) : .clear, in: Circle())
            }
        }
        Button { ink.history?.undo() } label: { icon("arrow.uturn.backward", "Undo") }
            .disabled(!ink.canUndo)
        Button { ink.history?.redo() } label: { icon("arrow.uturn.forward", "Redo") }
            .disabled(!ink.canRedo)
        if UIDevice.current.userInterfaceIdiom == .pad {
            Button { ink.finger.toggle() } label: {
                icon(ink.finger ? "hand.draw.fill" : "hand.draw", "Draw with finger")
            }
            .accessibilityValue(ink.finger ? "On" : "Off")
        }
    }

    private func icon(_ symbol: String, _ label: String) -> some View {
        Image(systemName: symbol).font(.title3)
            .frame(minWidth: 34, idealWidth: 44, maxWidth: 48, minHeight: 44)
            .contentShape(Rectangle()).accessibilityLabel(label)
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

@MainActor
final class ScoreMarkupOverlay: NSObject, ObservableObject, @MainActor PDFPageOverlayViewProvider, PKCanvasViewDelegate {
    enum Tool: String, CaseIterable {
        case pen = "pencil.tip", highlight = "highlighter", erase = "eraser"
        var label: String {
            switch self {
            case .pen: "Pen"
            case .highlight: "Highlighter"
            case .erase: "Eraser"
            }
        }
        var pkTool: PKTool {
            switch self {
            case .pen: ManuscriptPadTool.pen(width: ManuscriptPadTool.penWidths[0]).pencilKitTool
            case .highlight: PKInkingTool(.marker, color: UIColor.systemYellow.withAlphaComponent(0.55), width: 18)
            case .erase: ManuscriptPadTool.eraser.pencilKitTool
            }
        }
    }

    final class Canvas: PKCanvasView {
        private let pageUndo = UndoManager()
        override var undoManager: UndoManager? { pageUndo }
    }

    @Published var editing = false { didSet { configure() } }
    @Published var finger = UIDevice.current.userInterfaceIdiom != .pad { didSet { configure() } }
    @Published var tool = Tool.pen { didSet { configure() } }
    @Published private(set) var canUndo = false
    @Published private(set) var canRedo = false
    private(set) weak var viewer: PDFView?
    private(set) var pages: [Int: Data] = [:]
    // PDFKit owns the views. Only encoded PencilKit data survives eviction or Reload.
    private let visible = NSMapTable<PDFPage, Canvas>.weakToWeakObjects()
    var currentCanvas: Canvas? {
        guard let page = viewer?.currentPage else { return nil }
        return visible.object(forKey: page)
    }
    var history: UndoManager? { currentCanvas?.undoManager }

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
        canvas.tool = tool.pkTool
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
