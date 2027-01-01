// CHANGE-ID: 20260717_ConnectedAttachmentUserFacingName_UI
// SCOPE: Generate meaningful PDF attachment names from the score title and selected pages, pass them through Connected sharing, and prefer them in recipient presentation. No storage, export, routing or lifecycle changes.
// SEARCH-TOKEN: 20260717_ConnectedAttachmentUserFacingName_UI
//
// CHANGE-ID: 20260717_ConnectedAttachmentSharing_VisualPolish
// SCOPE: Visual-only refinement of Connected attachment destination, page scope, person and Ensemble selection using established Études cards, typography and PeopleUserRow presentation. No sharing, transport, persistence, recipient, navigation or backend behaviour changes.
// SEARCH-TOKEN: 20260717_ConnectedAttachmentSharing_VisualPolish
//
// CHANGE-ID: 20260716_M8C_ConnectedSessionAttachmentSharing_UI
// SCOPE: Reuse the existing Connected destination/recipient flow for saved-session PDF, photo, audio and video attachments while preserving score page selection and native iOS Share.
// SEARCH-TOKEN: 20260716_M8C_ConnectedSessionAttachmentSharing_UI
//
// CHANGE-ID: 20260715_ConnectedAttachmentNotifications_OpenToClear
// SCOPE: Mark an unread received Connected attachment viewed when its existing detail view opens.
// No UI, navigation, rendering, save, delete, transport, or sharing changes.
//
// CHANGE-ID: 20260714_ConnectedAttachmentSharing_Phase1_UI
// SCOPE: Reusable PDF attachment destination/page/recipient flow and recipient PDF detail UI.
// No post, feed, messaging, or AttachmentViewerView integration.

import SwiftUI
import PDFKit
import UIKit
import UniformTypeIdentifiers
import Photos

struct ConnectedScoreShareRequest: Identifiable {
    let id = UUID()
    let scoreID: UUID
    let title: String
    let url: URL
    let currentPage: Int
#if DEBUG
    var ink: ScoreInkStore?
#endif
}

/// The presentation retains the temporary export until iOS finishes with it.
enum NativeAttachmentFile: Identifiable {
    case file(URL)
#if DEBUG
    case annotated(AnnotatedScorePDF)
#endif
    var id: URL { url }
    var url: URL {
        switch self {
        case .file(let url): url
#if DEBUG
        case .annotated(let pdf): pdf.url
#endif
        }
    }
}

struct ConnectedSessionAttachmentShareRequest: Identifiable {
    let id = UUID()
    let title: String
    let url: URL
    let mimeType: String
    let pageCount: Int
    /// The recording's automatic (date) title, where the member gave it no
    /// name. For the sender's own screens only: it is never sent, so a
    /// recipient does not learn when something was recorded.
    var automaticTitle: String? = nil

    /// The member's own name for it. Empty when the title is only the
    /// file's name, which for a video or photo is its id, or only a
    /// recording's automatic date title (C-326).
    var memberName: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if UUID(uuidString: (trimmed as NSString).deletingPathExtension) != nil { return "" }
        return RecordingAutoTitles.isAutomatic(trimmed) ? "" : trimmed
    }

    /// What the sender sees it called: their own name for it, else its
    /// automatic title, else nothing (it reads by its kind). Never the id.
    var senderName: String {
        guard memberName.isEmpty else { return memberName }
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let automatic = automaticTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return automatic.isEmpty && RecordingAutoTitles.isAutomatic(trimmed) ? trimmed : automatic
    }
}

struct NativeActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct ScoreAttachmentShareFlow: View {
    let request: ConnectedScoreShareRequest
    let connectedEnabled: Bool
    let onIOSShare: (NativeAttachmentFile) -> Void

    var body: some View {
        ConnectedAttachmentShareFlow(
            request: .score(request),
            connectedEnabled: connectedEnabled,
            onIOSShare: onIOSShare
        )
    }
}

struct SessionAttachmentShareFlow: View {
    let request: ConnectedSessionAttachmentShareRequest
    let connectedEnabled: Bool
    let onIOSShare: (URL) -> Void
    /// C-241: set where the caller can trim this attachment. Offered when
    /// it is too large to send; the caller trims a copy and shares again.
    var onTrimInstead: (() -> Void)? = nil

    var body: some View {
        ConnectedAttachmentShareFlow(
            request: .sessionAttachment(request),
            connectedEnabled: connectedEnabled,
            onIOSShare: { onIOSShare($0.url) },
            onTrimInstead: onTrimInstead
        )
    }
}

struct ListAttachmentShareFlow: View {
    let request: ConnectedListShareRequest
    let connectedEnabled: Bool

    var body: some View {
        ConnectedAttachmentShareFlow(request: .list(request), connectedEnabled: connectedEnabled, onIOSShare: { _ in })
    }
}

enum DeliveryRoute {
    case destination, pageScope, person, ensemble

    func previous(forScore: Bool) -> Self? {
        switch self {
        case .pageScope: nil
        case .destination: forScore ? .pageScope : nil
        case .person, .ensemble: .destination
        }
    }
}

private struct ConnectedAttachmentShareFlow: View {
    enum Request {
        case score(ConnectedScoreShareRequest)
        case sessionAttachment(ConnectedSessionAttachmentShareRequest)
        case list(ConnectedListShareRequest)

        var url: URL? {
            switch self {
            case .score(let request): return request.url
            case .sessionAttachment(let request): return request.url
            case .list: return nil
            }
        }

        var title: String {
            switch self {
            case .score(let request): return request.title
            case .sessionAttachment(let request): return request.title
            case .list(let request): return request.payload.name
            }
        }

        var requiresPageScope: Bool {
            if case .score = self { return true }
            return false
        }
    }

    let request: Request
    let connectedEnabled: Bool
    let onIOSShare: (NativeAttachmentFile) -> Void
    var onTrimInstead: (() -> Void)? = nil

    /// C-241: the file that will be sent, made and measured once a Connected
    /// destination is chosen and before anyone is picked. A score sent with
    /// only some pages is measured as that smaller file.
    @State private var preparedForSend: ConnectedAttachmentUploadPayload?
    @State private var tooLarge: OversizedShareItem?

    @Environment(\.dismiss) private var dismiss
    @State private var senderID = AuthManager.canonicalBackendUserID()

    @State private var route: DeliveryRoute

    init(request: Request, connectedEnabled: Bool, onIOSShare: @escaping (NativeAttachmentFile) -> Void,
         onTrimInstead: (() -> Void)? = nil) {
        self.request = request
        self.connectedEnabled = connectedEnabled
        self.onIOSShare = onIOSShare
        self.onTrimInstead = onTrimInstead
        _route = State(initialValue: request.requiresPageScope ? .pageScope : .destination)
    }
    @State private var selectedPages: [Int]? = nil
#if DEBUG
    @State private var version = ScoreShareVersion()
#endif
    @State private var delivery: DirectDelivery?
    @State private var recipientError: String?
    private var isSending: Bool { delivery?.isSending == true }
    /// A video's copy for another app, while it is being made.
    @State private var preparingVideo: Task<Void, Never>?
    @State private var errorMessage: String?
    @State private var showPageSelection = false

    private var previousRoute: DeliveryRoute? { route.previous(forScore: request.requiresPageScope) }

    private var pageCount: Int {
        switch request {
        case .score(let score):
            return max(PDFDocument(url: score.url)?.pageCount ?? 1, 1)
        case .sessionAttachment(let item):
            return item.pageCount
        case .list: return 0
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                switch route {
                case .destination: destinationView
                case .pageScope: pageScopeView
                case .person, .ensemble: recipientView
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(previousRoute == nil ? "Cancel" : "Back") {
                        if delivery?.group != nil {
                            delivery?.chooseGroup(nil)
                        } else if let previousRoute {
                            delivery?.close()
                            delivery = nil
                            recipientError = nil
                            preparedForSend = nil
#if DEBUG
                            if previousRoute == .pageScope { version = ScoreShareVersion() }
#endif
                            route = previousRoute
                        } else {
                            dismiss()
                        }
                    }
                    .disabled(isSending)
                }
            }
        }
        .overlay {
            if preparingVideo != nil {
                PreparingVideoOverlay { preparingVideo?.cancel(); preparingVideo = nil }
            }
        }
        .interactiveDismissDisabled(isSending || preparingVideo != nil)
        .onDisappear { delivery?.close(); preparingVideo?.cancel() }
        .sheet(isPresented: $showPageSelection, onDismiss: {
            if let selectedPages, !selectedPages.isEmpty { route = .destination }
        }) {
            PDFPageSelectionSheet(pageCount: pageCount, selectedPages: $selectedPages)
        }
        .sheet(item: $tooLarge) { item in
            OversizedShareList(
                items: [item],
                limitBytes: Int(ConnectedUploadLimit.bytes),
                onTrim: onTrimInstead.map { trim in { _ in
                    tooLarge = nil
                    dismiss()
                    trim()
                } },
                onShareVia: { _ in
                    // The file that was measured: the chosen pages only.
                    let measured = preparedForSend?.localURL
                    tooLarge = nil
                    shareOutside(measured: measured)
                },
                onCancel: { tooLarge = nil })
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .alert("Couldn’t Share", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "Please try again.")
        }
    }

    private var navigationTitle: String {
        switch route {
        case .destination: return "Choose destination"
        case .pageScope: return "Choose content"
        case .person: return "Person"
        case .ensemble: return "Ensemble"
        }
    }

    private var destinationView: some View {
        ScrollView {
#if DEBUG
            if case .score(let score) = request, score.ink != nil {
                scoreVersionPicker(score)
                    .padding(.horizontal, Theme.Spacing.l)
                    .padding(.top, Theme.Spacing.m)
                    .wideWindowColumn()
            }
#endif
            if connectedEnabled {
                VStack(spacing: Theme.Spacing.l) {
                    DeliveryItemCard(item: deliveryItem)
                    VStack(spacing: 0) {
                        destinationRow(
                            title: "Person",
                            systemImage: "person"
                        ) {
                            choose(.person)
                        }

                        Divider()
                            .padding(.leading, 56)

                        destinationRow(
                            title: "Ensemble",
                            systemImage: "person.3"
                        ) {
                            choose(.ensemble)
                        }
                    }
                    .cardSurface(padding: 0)
                    if request.url != nil {
                        outsideRow.cardSurface(padding: 0)
                    }
                }
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.top, Theme.Spacing.m)
                .padding(.bottom, Theme.Spacing.xxl)
                .wideWindowColumn()
            } else if request.url != nil {
                outsideRow.connectedShareCard()
                    .padding(.horizontal, Theme.Spacing.l)
                    .padding(.top, Theme.Spacing.m)
                    .padding(.bottom, Theme.Spacing.xxl)
            }
        }
        .appBackground()
    }

    private var outsideRow: some View {
        destinationRow(title: "Outside Études", systemImage: "square.and.arrow.up") { shareOutside() }
    }

#if DEBUG
    private func scoreVersionPicker(_ score: ConnectedScoreShareRequest) -> some View {
        @Bindable var version = version
        return VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text(selectedPages.map(ScoreShareName.pages) ?? "Entire document")
                .font(.callout.weight(.semibold))
            Picker("PDF version", selection: $version.includeMarks) {
                Text("Original").tag(false)
                Text("Annotated").tag(true)
            }
            .pickerStyle(.segmented)
            Group {
                if let message = version.error {
                    Text(message)
                } else if !version.ready {
                    ProgressView("Preparing PDF…")
                } else {
                    Text(version.includeMarks ? "Includes your marks in a separate PDF." : "Your marks stay private.")
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
        .task(id: version.includeMarks) {
            await version.prepare(score, pages: selectedPages)
        }
        .onChange(of: version.includeMarks) { preparedForSend = nil }
    }
#endif

    private func destinationRow(
        title: String,
        systemImage: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.m) {
                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(connectedEnabled ? EntryStyle.link : Color.primary)
                    .frame(width: 28, height: 28)

                Text(title)
                    .font(Theme.Text.body)
                    .foregroundStyle(Color.primary)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(connectedEnabled ? EntryStyle.link : Theme.Colors.secondaryText.opacity(0.7))
            }
            .padding(.horizontal, Theme.Spacing.m)
            .padding(.vertical, connectedEnabled ? 11 : Theme.Spacing.s)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
#if DEBUG
        .disabled(!version.ready)
#endif
    }

    /// C-75 step 6: a video leaves as a copy made for another app, with no
    /// location or device details and nothing from outside what it plays.
    /// If the copy cannot be made, nothing leaves.
    private func shareVideoOutside(_ url: URL, name: String) {
        preparingVideo = Task {
            do {
                let file = try await OutsideVideoShare.file(for: url, name: name)
                preparingVideo = nil
                onIOSShare(.file(file))
                dismiss()
            } catch {
                preparingVideo = nil
                errorMessage = OversizedShareCopy.outsideVideoError(error)
            }
        }
    }

    /// The system share sheet, for another app. Marks nothing in Connected.
    private func shareOutside(measured: URL? = nil) {
        guard let url = request.url else { return }
        // C-75 step 6: a video never takes the route below, which hands a
        // file over as it is, whatever was measured.
        if case .sessionAttachment(let item) = request, Self.kind(forMIMEType: item.mimeType) == .video {
            shareVideoOutside(url, name: item.memberName)
            return
        }
        do {
            func file() throws -> NativeAttachmentFile {
#if DEBUG
                if case .score(let score) = request,
                   let pdf = try version.export(for: score, pages: selectedPages, measured: measured) {
                    return .annotated(pdf)
                }
#endif
                // C-272: a score with pages chosen leaves as those pages only.
                let file = try OversizedShareVia.fileForOutsideShare(
                    original: url, selectedPages: selectedPages, measured: measured, scoreTitle: request.title)
                // A photo or recording whose file is called by its id, or by
                // the date it was recorded (C-326), leaves under the member's
                // name for it, else as "Photo" or "Recording", or not at
                // all. A file with a name of its own is left as it is.
                if case .sessionAttachment(let item) = request,
                   [.image, .audio].contains(Self.kind(forMIMEType: item.mimeType)),
                   RecordingAutoTitles.fileNameMustNotLeave(file) {
                    return .file(try OversizedShareVia.renamed(
                        file, as: item.memberName,
                        generic: OversizedShareCopy.genericNameForOthers(Self.kind(forMIMEType: item.mimeType))))
                }
                return .file(file)
            }
            onIOSShare(try file())
            dismiss()
        } catch {
#if DEBUG
            if version.includeMarks {
                errorMessage = error.localizedDescription
                return
            }
#endif
            if error is OversizedShareVia.CouldNotRename, case .sessionAttachment(let item) = request {
                errorMessage = OversizedShareCopy.couldNotPrepare(Self.kind(forMIMEType: item.mimeType))
                return
            }
            errorMessage = error is PhotoShareCopy.Failure ? error.localizedDescription
                : selectedPages?.isEmpty == false
                ? "These pages couldn't be prepared for sharing."
                : "This sketch couldn't be prepared for sharing."
        }
    }

    /// C-241: makes the file that will be sent and measures it. False when it
    /// is too large (the card is shown) or could not be made.
    private func measureForSend() -> Bool {
        if case .list = request { return true }
        do {
            let payload = try preparedPayload()
            preparedForSend = payload
            let kind = Self.kind(forMIMEType: payload.mimeType)
            // C-75: a video is sent as its prepared copy, so it is judged by
            // its length. The original's size says nothing about the copy's.
            if kind == .video {
                guard let refusal = ConnectedVideoSend.refusal(forVideoAt: payload.localURL) else { return true }
                tooLarge = OversizedShareItem(id: UUID(), kind: kind, name: refusedName,
                                              refusal: refusal, fileURL: request.url)
                return false
            }
            let bytes = (try? payload.localURL.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            guard Int64(bytes) > ConnectedUploadLimit.bytes else { return true }
            // Trim works on the original; a score, the only kind with chosen
            // pages, cannot be trimmed, so its row holds the file to be sent.
            tooLarge = OversizedShareItem(id: UUID(), kind: kind,
                                          name: refusedName, refusal: .tooLarge(bytes: bytes),
                                          fileURL: kind == .pdf ? payload.localURL : request.url)
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// The name on the refused row. An attachment the member never named is
    /// known by its file's id, which is not shown: the row reads "Video".
    private var refusedName: String {
        guard case .sessionAttachment(let item) = request else { return shareTitle }
        return item.senderName
    }

    static func kind(forMIMEType mime: String) -> AttachmentKind {
        let m = mime.lowercased()
        if m.hasPrefix("video/") { return .video }
        if m.hasPrefix("audio/") { return .audio }
        if m.hasPrefix("image/") { return .image }
        return m == "application/pdf" ? .pdf : .file
    }

    private func choose(_ destination: AttachmentShareDestination) {
        guard measureForSend() else { return }
        route = destination == .ensemble ? .ensemble : .person
    }

    private var pageScopeView: some View {
        ScrollView {
            VStack(spacing: 0) {
                Button {
                    selectedPages = nil
                    route = .destination
                } label: {
                    scopeRow("Entire document")
                }

                Divider()
                    .padding(.leading, 56)

                Button {
                    if case .score(let score) = request {
                        selectedPages = [max(score.currentPage, 1)]
                    }
                    route = .destination
                } label: {
                    scopeRow("Current page")
                }

                Divider()
                    .padding(.leading, 56)

                Button {
                    selectedPages = nil
                    showPageSelection = true
                } label: {
                    scopeRow("Selected pages…")
                }
            }
            .connectedShareCard()
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.top, Theme.Spacing.m)
            .padding(.bottom, Theme.Spacing.xxl)
        }
        .appBackground()
    }

    private func scopeRow(_ title: String) -> some View {
        HStack(spacing: Theme.Spacing.s) {
            Image(systemName: "circle")
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(Theme.Colors.secondaryText.opacity(0.75))
                .frame(width: 28, height: 28)

            Text(title)
                .font(Theme.Text.body)
                .foregroundStyle(Color.primary)

            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.m)
        .padding(.vertical, Theme.Spacing.m)
        .contentShape(Rectangle())
    }

    private var shareTitle: String {
#if DEBUG
        if version.includeMarks { return request.title + " — Annotated" }
#endif
        return request.title
    }

    private var deliveryItem: DeliveryItem {
        switch request {
        case .score:
            return DeliveryItem(title: shareTitle, kind: .pdf, pages: selectedPages)
        case .sessionAttachment(let attachment):
            let kind = Self.kind(forMIMEType: attachment.mimeType)
            let own = kind == .video || kind == .audio ? attachment.senderName : ""
            return DeliveryItem(title: own.isEmpty ? sessionAttachmentName(for: attachment) : own, kind: kind,
                                mediaURL: kind == .audio || kind == .video ? attachment.url : nil)
        case .list(let list):
            return DeliveryItem(title: list.payload.name, kind: .file, isList: true)
        }
    }

    @ViewBuilder
    private var recipientView: some View {
        if let delivery {
            DeliveryRecipientPage(item: deliveryItem, delivery: delivery, person: route == .person) {
                Task { await send(delivery) }
            }
        } else {
            ScrollView {
                VStack(spacing: Theme.Spacing.l) {
                    DeliveryItemCard(item: deliveryItem)
                    if let recipientError {
                        ContentUnavailableView {
                            Label("Couldn’t check recipients", systemImage: "person.2")
                        } description: {
                            Text(recipientError)
                        } actions: {
                            Button("Try again") { self.recipientError = nil }
                                .tint(EntryStyle.link)
                        }
                    } else {
                        ProgressView("Checking recipients…")
                            .padding(.vertical, Theme.Spacing.xxl)
                            .task {
                                do {
                                    let roster = try await currentRoster()
                                    guard !Task.isCancelled else { return }
                                    delivery = DirectDelivery(roster: roster) { file in
                                        UnusedDeliveryUploads.shared.remember(file, owner: roster.owner)
                                        UnusedDeliveryUploads.shared.retry()
                                    }
                                } catch {
                                    if !Task.isCancelled { recipientError = DeliveryMessage.loading(error) }
                                }
                            }
                    }
                }
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.vertical, Theme.Spacing.m)
                .wideWindowColumn()
            }
            .appBackground()
        }
    }

    private func currentRoster() async throws -> DeliveryRoster {
        guard connectedEnabled, route == .person || route == .ensemble else {
            throw ConnectedAttachmentError.missingUserID
        }
        return try await DeliveryRoster.load(owner: senderID, destination: route == .person ? .person : .ensemble)
    }

    private func preparedPayload() throws -> ConnectedAttachmentUploadPayload {
        switch request {
        case .score(let score):
#if DEBUG
            if let pdf = try version.export(for: score, pages: selectedPages) { return pdf.payload }
#endif
            let preparedURL: URL
            let preparedPageCount: Int
            // Either way a manuscript sketch goes without its editable drawing.
            if let pages = selectedPages, !pages.isEmpty {
                let exported = try PDFSubsetExporter.export(from: score.url, selectedPages: pages)
                preparedURL = try ManuscriptSketchFile.urlForAnotherPerson(exported)
                preparedPageCount = pages.count
            } else {
                preparedURL = try ManuscriptSketchFile.urlForAnotherPerson(score.url)
                preparedPageCount = pageCount
            }
            let name = ScoreShareName.filename(title: score.title, selectedPages: selectedPages)
            let original = score.title.lowercased().hasSuffix(".pdf") ? score.title : score.title + ".pdf"
            return ConnectedAttachmentUploadPayload(
                localURL: preparedURL,
                filename: selectedPages?.isEmpty == false ? name : original,
                attachmentName: name,
                mimeType: "application/pdf",
                pageCount: preparedPageCount
            )

        case .sessionAttachment(let item):
            return ConnectedAttachmentUploadPayload(
                localURL: try ManuscriptSketchFile.urlForAnotherPerson(item.url),
                // One the member never named is sent as "Video" or
                // "Recording", not under its file's id.
                filename: item.memberName.isEmpty ? sessionAttachmentName(for: item) : item.title,
                attachmentName: sessionAttachmentName(for: item),
                mimeType: item.mimeType,
                pageCount: item.pageCount
            )
        case .list:
            throw ConnectedAttachmentError.invalidAttachment

        }
    }

    private func sessionAttachmentName(for item: ConnectedSessionAttachmentShareRequest) -> String {
        let trimmed = item.title.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        let mime = item.mimeType.lowercased()

        // Not the file's id, and not a recording's automatic date title (C-326).
        func isMeaningfulTitle(_ title: String) -> Bool {
            !title.isEmpty && !item.memberName.isEmpty
        }

        if mime.hasPrefix("image/") {
            return "Photo"
        }

        if mime.hasPrefix("video/") {
            return isMeaningfulTitle(trimmed) ? trimmed : "Video"
        }

        if mime.hasPrefix("audio/") {
            return isMeaningfulTitle(trimmed) ? trimmed : "Recording"
        }

        return trimmed
    }

    private func send(_ choice: DirectDelivery) async {
        guard choice === delivery else { return }
        let service = BackendEnvironment.shared.connectedAttachments
        do {
            let sent = try await choice.send(refresh: currentRoster, upload: {
                if case .list(let list) = request {
                    return try await ConnectedListUpload.upload(list.payload, using: service)
                }
                let payload = try preparedForSend ?? preparedPayload()
                // C-75: a video goes as its prepared copy, never as the original.
                if ConnectedVideoSend.isVideo(mimeType: payload.mimeType) {
                    return try await ConnectedVideoSend.upload(payload, using: service)
                }
                return try await service.upload(payload).get()
            }, deliver: { reference, recipients in
                try await service.deliver(reference, to: recipients).get()
            })
            if sent { dismiss() }
        } catch {
            errorMessage = DeliveryMessage.sending(error)
        }
    }
}


private extension View {
    func connectedShareCard() -> some View {
        self
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Color.white.opacity(0.6))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            )
    }
}


private struct ConnectedAttachmentFileExporter: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        UIDocumentPickerViewController(forExporting: [url], asCopy: true)
    }

    func updateUIViewController(
        _ uiViewController: UIDocumentPickerViewController,
        context: Context
    ) {}
}

struct ReceivedConnectedAttachmentDetailView: View {
    let attachment: ConnectedAttachment

    @Environment(\.dismiss) private var dismiss
    @StateObject private var store =
        ReceivedConnectedAttachmentStore.shared

    @State private var localURL: URL?
    @State private var listPayload: ConnectedListPayload?
    @State private var listOwnerScope: String?
    @State private var listLoadFailed = false
    @State private var isDeleting = false
    @State private var errorMessage: String?
    @State private var successMessage: String?
    @State private var showDeleteConfirmation = false
    @State private var fileExportURL: URL?
    @State private var showFileExporter = false

    var body: some View {
        Group {
            if attachment.isList {
                if let listPayload {
                    ReceivedListPreview(payload: listPayload)
                } else if listLoadFailed {
                    VStack(spacing: Theme.Spacing.m) {
                        Text("This list could not be opened.").font(Theme.Text.body)
                        Button("Try Again") { Task { await loadAttachment() } }
                    }
                } else {
                    ProgressView("Downloading…")
                }
            } else if let localURL {
                AttachmentViewerView(
                    imageURLs: attachmentKind == .image ? [localURL] : [],
                    startIndex: 0,
                    videoURLs: attachmentKind == .video ? [localURL] : [],
                    audioURLs: attachmentKind == .audio ? [localURL] : [],
                    pdfURLs: attachmentKind == .pdf ? [localURL] : [],
                    titleForURL: { _, _ in
                        attachment.attachmentName ?? attachment.filename
                    },
                    isReadOnly: true,
                    canShare: false,
                    showsDismissButton: false,
                    listeningMode: attachmentKind == .audio ? .standalone : nil
                )
            } else {
                ProgressView("Downloading…")
            }
        }
        .navigationTitle(listPayload?.name ?? attachment.attachmentName ?? attachment.filename)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if let adoptionAction {
                    Button(adoptionAction.title) {
                        Task {
                            await performAdoptionAction(adoptionAction)
                        }
                    }
                    .disabled(isDeleting || (attachment.isList && listPayload == nil))
                }

                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    Image(systemName: "trash")
                }
                .disabled(isDeleting)
                .accessibilityLabel(attachment.isList ? "Delete received list" : "Delete attachment")
            }
        }
        .task {
            if attachment.viewedAt == nil {
                await store.markViewed(attachment)
            }

            await loadAttachment()
        }
        .sheet(isPresented: $showFileExporter) {
            if let fileExportURL {
                ConnectedAttachmentFileExporter(url: fileExportURL)
            }
        }
        .confirmationDialog(
            attachment.isList ? "Delete this received list?" : "Delete this shared attachment?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                Task {
                    isDeleting = true
                    defer { isDeleting = false }
                    if await store.delete(attachment) {
                        dismiss()
                    } else {
                        errorMessage = store.errorMessage
                    }
                }
            }
        } message: {
            if attachment.isList {
                Text("This removes the received delivery only. The sender’s original and any copy you saved to Lists are kept.")
            }
        }
        .alert(
            attachment.isList ? "Couldn’t Complete List Action" : "Couldn’t Open Attachment",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: {
                    if !$0 {
                        errorMessage = nil
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "Please try again.")
        }
        .alert(
            "Saved",
            isPresented: Binding(
                get: { successMessage != nil },
                set: {
                    if !$0 {
                        successMessage = nil
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(successMessage ?? "")
        }
    }

    private enum AdoptionAction {
        case scores
        case photos
        case files
        case lists

        var title: String {
            switch self {
            case .scores: return "Add to Scores"
            case .photos: return "Save to Photos"
            case .files: return "Save to Files"
            case .lists: return "Save to Lists"
            }
        }
    }

    private var adoptionAction: AdoptionAction? {
        if attachment.isList { return .lists }
        switch attachmentKind {
        case .pdf: return .scores
        case .image, .video: return .photos
        case .audio: return .files
        case .file: return nil
        }
    }

    private var attachmentKind: AttachmentKind {
        let mime = attachment.mimeType.lowercased()
        if mime == "application/pdf" { return .pdf }
        if mime.hasPrefix("image/") { return .image }
        if mime.hasPrefix("audio/") { return .audio }
        if mime.hasPrefix("video/") { return .video }

        switch URL(fileURLWithPath: attachment.filename).pathExtension.lowercased() {
        case "pdf": return .pdf
        case "jpg", "jpeg", "png", "heic", "heif", "gif": return .image
        case "m4a", "mp3", "wav", "wave", "aiff", "aif", "flac", "caf": return .audio
        case "mov", "mp4", "m4v": return .video
        default: return .file
        }
    }

    private func performAdoptionAction(_ action: AdoptionAction) async {
        switch action {
        case .scores:
            await saveToScores()
        case .photos:
            await saveToPhotos()
        case .files:
            await saveToFiles()
        case .lists:
            saveToLists()
        }
    }

    private var currentListOwnerScope: String {
        if let id = PersistenceController.shared.currentUserID,
           !id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return id }
        return "device"
    }

    private func loadAttachment() async {
        listLoadFailed = false
        let owner = currentListOwnerScope
        do {
            let url = try await store.localURL(for: attachment)
            if attachment.isList {
                guard currentListOwnerScope == owner else { throw ConnectedAttachmentError.missingUserID }
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard size <= ConnectedListPayload.maxBytes else { throw ConnectedListError.tooLarge }
                listPayload = try ConnectedListPayload.decode(Data(contentsOf: url))
                listOwnerScope = owner
            }
            localURL = url
        } catch {
            listLoadFailed = true
            errorMessage = error.localizedDescription
        }
    }

    private func saveToLists() {
        do {
            guard let listPayload, let listOwnerScope, listOwnerScope == currentListOwnerScope else {
                throw ConnectedListError.invalidList
            }
            _ = try SavedListLibrary.adopt(listPayload, sourceSendID: attachment.id, ownerScope: listOwnerScope)
            // Adoption is local and private. No saved-to-Scores marker or sender progress.
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func resolvedLocalURL() async throws -> URL {
        if let localURL {
            return localURL
        }

        return try await store.localURL(for: attachment)
    }

    private func saveToScores() async {
        do {
            let url = try await resolvedLocalURL()

            _ = try ScoreLibraryStore.shared.importPDF(
                from: url,
                displayName: attachment.attachmentName ?? attachment.filename,
                sourceAttachmentID: attachment.id // C-5
            )

            await store.markSavedToScores(attachment)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func saveToPhotos() async {
        do {
            let url = try await resolvedLocalURL()
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)

            guard status == .authorized || status == .limited else {
                throw ConnectedAttachmentAdoptionError.photoLibraryAccessDenied
            }

            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                PHPhotoLibrary.shared().performChanges {
                    switch attachmentKind {
                    case .image:
                        PHAssetChangeRequest.creationRequestForAssetFromImage(
                            atFileURL: url
                        )
                    case .video:
                        PHAssetChangeRequest.creationRequestForAssetFromVideo(
                            atFileURL: url
                        )
                    default:
                        break
                    }
                } completionHandler: { success, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else if success {
                        continuation.resume(returning: ())
                    } else {
                        continuation.resume(
                            throwing: ConnectedAttachmentAdoptionError.photoSaveFailed
                        )
                    }
                }
            }

            successMessage = attachmentKind == .video
                ? "Video saved to Photos."
                : "Photo saved to Photos."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func saveToFiles() async {
        do {
            let sourceURL = try await resolvedLocalURL()

            let rawName = attachment.attachmentName?.trimmingCharacters(in: .whitespacesAndNewlines)
            let displayName = (rawName?.isEmpty == false)
                ? rawName!
                : sourceURL.deletingPathExtension().lastPathComponent

            let exportURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(displayName)
                .appendingPathExtension(sourceURL.pathExtension)

            if FileManager.default.fileExists(atPath: exportURL.path) {
                try? FileManager.default.removeItem(at: exportURL)
            }

            try FileManager.default.copyItem(at: sourceURL, to: exportURL)

            fileExportURL = exportURL
            showFileExporter = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private enum ConnectedAttachmentAdoptionError: LocalizedError {
    case photoLibraryAccessDenied
    case photoSaveFailed

    var errorDescription: String? {
        switch self {
        case .photoLibraryAccessDenied:
            return "Études doesn’t have permission to add items to your Photos library."
        case .photoSaveFailed:
            return "The attachment couldn’t be saved to Photos."
        }
    }
}


private struct ReceivedListPreview: View {
    let payload: ConnectedListPayload

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(payload.items.enumerated()), id: \.offset) { index, line in
                    HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.s) {
                        if line.type == .item {
                            Image(systemName: "circle")
                                .foregroundStyle(Theme.Colors.secondaryText)
                                .accessibilityHidden(true)
                        }
                        Text(line.text.isEmpty ? " " : line.text)
                            .font(line.type == .header ? Theme.Text.body.weight(.medium) : Theme.Text.body)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityAddTraits(line.type == .header ? .isHeader : [])
                    }
                    .padding(Theme.Spacing.m)
                    if index < payload.items.count - 1 { Divider().padding(.horizontal, Theme.Spacing.m) }
                }
            }
            .connectedShareCard()
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.top, Theme.Spacing.m)
            .padding(.bottom, Theme.Spacing.xxl)
        }
        .appBackground()
    }
}
