// CHANGE-ID: 20260623_151500_ManualScoreAttach
// SCOPE: Scores Library attach mode for first-class score references from PRDV/AESV. Browse/open behaviour remains default; no storage/schema/backend changes.
// SEARCH-TOKEN: 20260623_MANUAL_SCORE_ATTACH

// CHANGE-ID: 20260614_163800_ScoresPhase2B_UnifiedActiveViewer
// SCOPE: Scores V1 Phase 2B — remove the library-owned PDF viewer path so first-open score selection hands off to the Timer-owned active-score viewer with Timer + Library controls immediately. No attachment PDF viewer, store, AppRoute, page restoration, PRDV/AESV/SDV changes.
// SEARCH-TOKEN: 20260614_163800_SCORES_PHASE2B_UNIFIED_ACTIVE_VIEWER

// CHANGE-ID: 20260614_154500_ScoresPhase2_LibraryViewer
// SCOPE: Scores V1 Phase 2 — tapping or resuming a library score marks it active and opens PDFScoreView; Close clears active score. No session attachment, AppRoute, or PDF page restoration changes.
// SEARCH-TOKEN: 20260614_154500_SCORES_PHASE2_LIBRARY_VIEWER

// CHANGE-ID: 20260614_145200_ScoresPhase1_LibraryView
// SCOPE: Scores V1 Phase 1 — dedicated local Scores Library UI with search, PDF import, Scan Music PDF creation, rename, favourite, delete, and active-score card shell. No session attachment, backend, AppRoute, or PDF viewer changes.
// SEARCH-TOKEN: 20260614_145200_SCORES_PHASE1_LIBRARY_VIEW

import SwiftUI
import UniformTypeIdentifiers
import UIKit
import VisionKit

enum ScoresLibraryMode {
    case browse
    case attach
}

/// Browsing gives the open score its own card. Search and Attach Score
/// both need the complete set of matching rows, in the store's order.
struct ScoreLibraryPresentation {
    let current: ScoreLibraryItem?
    let rows: [ScoreLibraryItem]
    let searching: Bool

    init(mode: ScoresLibraryMode, query: String, active: ScoreLibraryItem?, matches: [ScoreLibraryItem]) {
        searching = !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        current = mode == .browse && !searching ? active : nil
        if let current {
            rows = matches.filter { $0.id != current.id }
        } else {
            rows = matches
        }
    }

    var heading: String? {
        if searching { return "Search results" }
        if current == nil { return "Library" }
        return rows.isEmpty ? nil : "More scores"
    }

    static func position(_ item: ScoreLibraryItem) -> String {
        let count = max(1, item.pageCount)
        let page = min(count, max(1, item.lastViewedPage ?? 1))
        return "Page \(page) of \(count)"
    }
}

struct ScoresLibraryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var type
    @ScaledMetric(relativeTo: .headline) private var currentTitleSize: CGFloat = 19

    private let mode: ScoresLibraryMode
    private let onOpenActiveScore: ((ScoreLibraryItem) -> Void)?
    private let onAttachScore: ((ScoreLibraryItem) -> Void)?

    init(
        mode: ScoresLibraryMode = .browse,
        onOpenActiveScore: ((ScoreLibraryItem) -> Void)? = nil,
        onAttachScore: ((ScoreLibraryItem) -> Void)? = nil
    ) {
        self.mode = mode
        self.onOpenActiveScore = onOpenActiveScore
        self.onAttachScore = onAttachScore
    }

    @StateObject private var store = ScoreLibraryStore.shared

    @State private var searchText: String = ""
    @State private var showAddOptions: Bool = false
    @State private var showFileImporter: Bool = false
    @State private var showScanner: Bool = false
    @State private var scannedPDFDataPendingName: Data? = nil
    @State private var scannedScoreTitle: String = ""
    @State private var showScannedScoreNamePrompt: Bool = false
    @State private var renameTarget: ScoreLibraryItem? = nil
    @State private var renameDraft: String = ""
    @State private var deleteTarget: ScoreLibraryItem? = nil
    @State private var errorMessage: String? = nil
#if DEBUG && !SYNCTEST
    @State private var markupTest: ScoreMarkupProbe.Source?
#endif

    private var secondaryInk: Color {
        scheme == .dark ? Color(red: 0.71, green: 0.71, blue: 0.72) : Color(red: 0.42, green: 0.43, blue: 0.43)
    }

    private var green: Color {
        scheme == .dark ? Color(red: 0.60, green: 0.83, blue: 0.69) : Theme.Colors.primaryAction
    }

    var body: some View {
        let library = ScoreLibraryPresentation(mode: mode, query: searchText, active: store.activeItem,
                                               matches: store.filteredItems(matching: searchText))
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    searchField

#if DEBUG && !SYNCTEST
                    if mode == .browse {
                        Button {
                            markupTest = .sample
                        } label: {
                            Label("Try markup on a sample score", systemImage: "pencil.tip.crop.circle")
                                .foregroundStyle(green)
                        }
                    }
#endif
                    if store.indexDamaged {
                        damagedState
                    } else {
                        if let current = library.current {
                            activeScoreSection(current)
                        }
                        if let heading = library.heading {
                            scoreListSection(library, heading: heading)
                        }
                    }
                }
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.top, Theme.Spacing.xs)
                .padding(.bottom, Theme.Spacing.xl)
                .wideWindowColumn()
            }
            .appBackground()
            // In a roomy window: page-tall and column-wide, not the small panel.
            .presentationSizing(ColumnPageSizing())
            .navigationTitle(mode == .attach ? "Attach Score" : "Scores")
            .navigationBarTitleDisplayMode(.inline)
#if DEBUG && !SYNCTEST
            .fullScreenCover(item: $markupTest) { source in
                ScoreMarkupProbe(source: source)
            }
#endif
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddOptions = true
                    } label: {
                        Image(systemName: "plus")
                            .foregroundStyle(green)
                    }
                    .accessibilityLabel("Add score")
                    // On the button, so that on an iPad the choices open
                    // from it and not from the middle of the sheet. On an
                    // iPhone they are the same sheet from the bottom.
                    .confirmationDialog("Add Score", isPresented: $showAddOptions, titleVisibility: .visible) {
                        Button("Import PDF") {
                            showFileImporter = true
                        }

                        Button("Scan Music") {
                            showScanner = true
                        }

                        Button("Cancel", role: .cancel) { }
                    }
                }
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.pdf],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    do {
                        _ = try store.importPDF(from: url)
                    } catch {
                        errorMessage = (error as? ScoreLibraryError)?.errorDescription ?? "Couldn’t import that PDF."
                    }
                case .failure:
                    errorMessage = "Couldn’t import that PDF."
                }
            }
            .fullScreenCover(isPresented: $showScanner) {
                ScoreDocumentScanner(
                    onCancel: {
                        showScanner = false
                    },
                    onPDFCreated: { data in
                        showScanner = false
                        scannedPDFDataPendingName = data
                        scannedScoreTitle = ""
                        showScannedScoreNamePrompt = true
                    }
                )
                .ignoresSafeArea()
            }
            .alert("Name Score", isPresented: $showScannedScoreNamePrompt) {
                TextField("Score title", text: $scannedScoreTitle)
                    .textInputAutocapitalization(.words)

                Button("Cancel", role: .cancel) {
                    scannedPDFDataPendingName = nil
                    scannedScoreTitle = ""
                }

                Button("Save") {
                    saveScannedScore()
                }
                .disabled(scannedScoreTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            } message: {
                Text("Give this scanned score a library title.")
            }
            .alert("Rename Score", isPresented: renameBinding) {
                TextField("Score title", text: $renameDraft)
                    .textInputAutocapitalization(.words)

                Button("Cancel", role: .cancel) {
                    renameTarget = nil
                    renameDraft = ""
                }

                Button("Save") {
                    if let renameTarget {
                        store.rename(renameTarget, to: renameDraft)
                    }
                    renameTarget = nil
                    renameDraft = ""
                }
                .disabled(renameDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            } message: {
                Text("This changes the library title only. It does not rename the source file.")
            }
            .confirmationDialog(
                "Delete Score?",
                isPresented: deleteBinding,
                titleVisibility: .visible,
                presenting: deleteTarget
            ) { item in
                Button("Delete", role: .destructive) {
                    store.delete(item)
                    deleteTarget = nil
                }

                Button("Cancel", role: .cancel) {
                    deleteTarget = nil
                }
            } message: { item in
                Text("Remove \"\(item.title)\" from the Scores library? Journal attachments already saved elsewhere will not be affected.")
            }
            .alert("Scores", isPresented: errorBinding) {
                Button("OK", role: .cancel) {
                    errorMessage = nil
                }
            } message: {
                Text(errorMessage ?? "Something went wrong.")
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: Theme.Spacing.s) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(secondaryInk)

            TextField("Search scores", text: $searchText, prompt: Text("Search scores").foregroundColor(secondaryInk))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.Colors.secondaryText)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .font(.callout)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                .fill(Color.secondary.opacity(0.12))
        )
    }

    private func activeScoreSection(_ item: ScoreLibraryItem) -> some View {
        let fill = scheme == .dark ? Color(red: 0.16, green: 0.22, blue: 0.19)
                                   : Color(red: 0.92, green: 0.94, blue: 0.92)
        let flow = type.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 17))
        return flow {
            thumbnail(item, current: true)

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Text("Currently open")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(green)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                    scoreMenu(item)
                }
                .padding(.top, -10)
                .padding(.bottom, -6)
                scoreInfo(item, current: true)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 17) { activeActions(item) }.fixedSize()
                    VStack(alignment: .leading, spacing: 2) { activeActions(item) }
                }
                .padding(.top, 6)
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, 10)
        .padding(.vertical, 15)
        .cardSurface(padding: 0, fillColor: fill, strokeColor: green.opacity(0.14))
    }

    @ViewBuilder
    private func activeActions(_ item: ScoreLibraryItem) -> some View {
        Button {
            selectScore(item)
        } label: {
            HStack(spacing: 6) {
                Text("Resume")
                Image(systemName: "arrow.right").accessibilityHidden(true)
            }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .frame(minHeight: 39)
            .softAction(cornerRadius: 24)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)

        Button {
            store.clearActiveScore()
        } label: {
            Text("Close")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(secondaryInk)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func scoreListSection(_ library: ScoreLibraryPresentation, heading: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(heading).font(.headline).accessibilityAddTraits(.isHeader)
                Spacer()
                if !store.items.isEmpty {
                    Text("\(library.rows.count)").font(.subheadline).foregroundStyle(secondaryInk)
                }
            }
            .padding(.horizontal, 4)

            if library.rows.isEmpty {
                emptyState(searching: library.searching)
            } else {
                VStack(spacing: 0) {
                    ForEach(library.rows) { item in
                        if item.id != library.rows.first?.id {
                            Divider().padding(.leading, ScoreThumbnailView.rowSize.width + 15)
                        }
                        scoreRow(item)
                    }
                }
                .padding(.leading, 14)
                .padding(.trailing, 9)
                .cardSurface(padding: 0)
            }
        }
        .padding(.top, 6)
    }

    /// C-139: the saved index could not be read by this build. Nothing is
    /// replaced; the files stay where they are.
    private var damagedState: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(Theme.Colors.secondaryText)

            Text("Scores couldn’t be read")
                .font(Theme.Text.body.weight(.semibold))
                .foregroundStyle(.primary)

            Text("Your scores could not be read by this version of Études. Nothing has been replaced; your files are still on this device.")
                .font(Theme.Text.meta)
                .foregroundStyle(Theme.Colors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }

    private func emptyState(searching: Bool) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "book.closed")
                .font(.system(size: 26, weight: .medium))
                .foregroundStyle(secondaryInk)

            Text(searching ? "No matching scores" : "No scores yet")
                .font(.callout.weight(.semibold))

            Text(searching ? "Try another title or clear the search." :
                    "Import a PDF or scan printed music to create a local practice library.")
                .font(.subheadline)
                .foregroundStyle(secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .multilineTextAlignment(.center)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .cardSurface()
    }

    private func thumbnail(_ item: ScoreLibraryItem, current: Bool = false) -> some View {
        ScoreThumbnailView(url: store.url(for: item), page: item.thumbnailPage, current: current)
            .accessibilityHidden(true)
    }

    private func scoreRow(_ item: ScoreLibraryItem) -> some View {
        HStack(spacing: 10) {
            Button {
                selectScore(item)
            } label: {
                HStack(spacing: 15) {
                    thumbnail(item)
                    scoreInfo(item)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 11)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            scoreMenu(item)
        }
    }

    private func scoreInfo(_ item: ScoreLibraryItem, current: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: current ? 2 : 4) {
            HStack(spacing: 4) {
                Text(item.title)
                    .font(current ? .system(size: currentTitleSize, weight: .semibold) : .callout.weight(.semibold))
                    .lineLimit(type.isAccessibilitySize ? nil : 2)
                    .fixedSize(horizontal: false, vertical: true)
                if item.isFavourite {
                    Image(systemName: "star.fill")
                        .font(.footnote)
                        .foregroundStyle(scheme == .dark ? Color(red: 0.91, green: 0.73, blue: 0.41)
                                                        : Color(red: 0.69, green: 0.45, blue: 0.09))
                        .accessibilityLabel("Favourite")
                }
            }
            Text(current ? ScoreLibraryPresentation.position(item) : pageCountLabel(for: item))
                .font(.subheadline)
                .foregroundStyle(secondaryInk)

            if store.isFileMissing(item) {
                Label("Unavailable on this device — file missing", systemImage: "exclamationmark.triangle")
                    .font(Theme.Text.meta)
                    .foregroundStyle(secondaryInk)
                    .accessibilityLabel("Unavailable on this device, file missing")
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func scoreMenu(_ item: ScoreLibraryItem) -> some View {
        Menu {
#if DEBUG && !SYNCTEST
            if mode == .browse {
                Button {
                    markupTest = .library(store.url(for: item))
                } label: {
                    Label("Try markup with temporary ink", systemImage: "pencil.tip.crop.circle")
                }
            }
#endif
            Button {
                renameTarget = item
                renameDraft = item.title
            } label: {
                Label("Rename", systemImage: "pencil")
            }

            Button {
                store.toggleFavourite(item)
            } label: {
                Label(item.isFavourite ? "Remove Favourite" : "Favourite", systemImage: item.isFavourite ? "star.slash" : "star")
            }

            Button(role: .destructive) {
                deleteTarget = item
            } label: {
                Label("Delete", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(secondaryInk)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Score actions")
        .accessibilityValue(item.title)
    }

    private var renameBinding: Binding<Bool> {
        Binding(
            get: { renameTarget != nil },
            set: { isPresented in
                if !isPresented {
                    renameTarget = nil
                    renameDraft = ""
                }
            }
        )
    }

    private var deleteBinding: Binding<Bool> {
        Binding(
            get: { deleteTarget != nil },
            set: { isPresented in
                if !isPresented {
                    deleteTarget = nil
                }
            }
        )
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    errorMessage = nil
                }
            }
        )
    }

    private func selectScore(_ item: ScoreLibraryItem) {
        if store.isFileMissing(item) {
            errorMessage = "“\(item.title)” can’t be opened: its file isn’t on this device. The entry is kept; the file can arrive from another device or be imported again."
            return
        }
        switch mode {
        case .browse:
            openScore(item)
        case .attach:
            onAttachScore?(item)
            dismiss()
        }
    }

    private func openScore(_ item: ScoreLibraryItem) {
        store.markOpened(item)
        onOpenActiveScore?(item)
    }

    private func pageCountLabel(for item: ScoreLibraryItem) -> String {
        item.pageCount == 1 ? "1 page" : "\(item.pageCount) pages"
    }

    private func saveScannedScore() {
        guard let data = scannedPDFDataPendingName else { return }
        do {
            _ = try store.addScannedPDF(data: data, title: scannedScoreTitle)
            scannedPDFDataPendingName = nil
            scannedScoreTitle = ""
        } catch {
            errorMessage = (error as? ScoreLibraryError)?.errorDescription ?? "Couldn’t save that scanned score."
        }
    }
}

private struct ScoreThumbnailView: View {
    static let rowSize = CGSize(width: 47, height: 62)
    let url: URL
    let page: Int
    let current: Bool

    private var size: CGSize { current ? CGSize(width: 86, height: 119) : Self.rowSize }

    @State private var thumbnail: UIImage? = nil

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        ZStack {
            shape.fill(Color.secondary.opacity(0.10))
            if let thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "doc.text")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(Theme.Colors.secondaryText)
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(shape)
        .overlay(shape.stroke(Color.primary.opacity(0.12), lineWidth: 1))
        .shadow(color: .black.opacity(0.09), radius: 1.5, y: 2)
        .task(id: url.path + ":\(page)") {
            thumbnail = nil
            let targetURL = url
            let targetPage = page
            let image = await Task.detached(priority: .utility) {
                AttachmentStore.generatePDFThumbnail(
                    url: targetURL,
                    size: CGSize(width: 160, height: 220),
                    page: targetPage
                )
            }.value
            await MainActor.run {
                thumbnail = image
            }
        }
    }
}

private struct ScoreDocumentScanner: UIViewControllerRepresentable {
    let onCancel: () -> Void
    let onPDFCreated: (Data) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onCancel: onCancel, onPDFCreated: onPDFCreated)
    }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) { }

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let onCancel: () -> Void
        let onPDFCreated: (Data) -> Void

        init(onCancel: @escaping () -> Void, onPDFCreated: @escaping (Data) -> Void) {
            self.onCancel = onCancel
            self.onPDFCreated = onPDFCreated
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            onCancel()
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            onCancel()
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            let data = makePDFData(from: scan)
            onPDFCreated(data)
        }

        private func makePDFData(from scan: VNDocumentCameraScan) -> Data {
            let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)
            let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

            return renderer.pdfData { context in
                for pageIndex in 0..<scan.pageCount {
                    let image = scan.imageOfPage(at: pageIndex)
                    context.beginPage()

                    let imageSize = image.size
                    let scale = min(pageRect.width / max(imageSize.width, 1), pageRect.height / max(imageSize.height, 1))
                    let drawSize = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
                    let drawOrigin = CGPoint(
                        x: (pageRect.width - drawSize.width) / 2,
                        y: (pageRect.height - drawSize.height) / 2
                    )
                    image.draw(in: CGRect(origin: drawOrigin, size: drawSize))
                }
            }
        }
    }
}
