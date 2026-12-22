#if DEBUG
import SwiftUI
import PDFKit
import PencilKit

#if DEBUG && !SYNCTEST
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

#endif

struct ScoreMarkupHeader: View {
    @Environment(\.colorScheme) private var scheme
    let page: Int
    let count: Int
    let reader: PDFScoreController
    let status: String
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
            Text(status)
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

#endif
