import SwiftUI
import CoreData

/// Sessions and Thoughts share the Week card. Only the Journal can supply
/// local notes, private starred media, Threads and filters.
struct JournalWeekRow: View {
    @ObservedObject var session: Session
    let filters: JournalRowActions
    let source: Theme.ResolvedTintSource
    let viewerUserID: String?
    @Environment(\.colorScheme) private var scheme

    @State private var isSavedLocal = false
    @State private var refreshTick = 0
    @AppStorage("hasSeenSaveHint_v1") private var hasSeenSaveHint = false
    @State private var showSaveHint = false
    @State private var saveHintToken = UUID()

    private func preview(in attachments: [Attachment]) -> Attachment? {
        if session.isThought { return pickFavoriteAttachment(from: attachments) }
        let included = attachments.filter {
            !AttachmentPrivacy.isPrivate(id: $0.id, url: attachmentFileURL($0))
        }
        return pickJournalThumbnail(from: attachments, shared: included)
    }

    private var mediaTitle: String? {
        guard session.isThought, session.thoughtHeader == nil, session.thoughtBodyPreview == nil else { return nil }
        return ThoughtMediaSummaryBuilder.summary(for: session)?.title
    }

    var body: some View {
        let _ = refreshTick
        let info = session.isThought ? nil : DetailSessionInfo(row: session)
        let thread = ContentViewJournalTintResolver.threadLabel(for: session)
        let attachments = Array((session.attachments as? Set<Attachment>) ?? [])
        let fav = preview(in: attachments)
        let audio = fav.flatMap { attachmentKind($0) == "audio" ? $0 : nil }
        let accent = ContentViewJournalTintResolver.accent(
            source: info == nil && source != .thread ? .off : source, owner: session.ownerUserID ?? viewerUserID,
            scheme: scheme, instrument: info?.instrument, activity: info.map { _ in SessionActivity.name(for: session) },
            thread: thread)
        let recordingTitle = audio.flatMap { ThoughtMediaSummaryBuilder.title(for: $0, kind: .audio) }
        let title = info?.title ?? session.thoughtHeader ?? mediaTitle
        VStack(alignment: .leading, spacing: 8) {
            EntryRowPreview(
                title: title, info: info, date: session.timestamp ?? Date(),
                seconds: info == nil ? nil : Int(session.durationSeconds),
                notes: session.isThought ? session.thoughtBodyPreview ?? "" : EntryRowNotes.preview(session.notes),
                count: attachments.count, hasVisual: fav != nil && audio == nil,
                audioTitle: audio == nil ? nil : (recordingTitle == title ? nil : recordingTitle) ?? "Audio recording",
                thread: thread, filters: filters, source: source, accent: accent
            ) {
                if let fav {
                    SingleAttachmentPreview(attachment: fav, visualSize: 82, journal: true).id(fav.objectID)
                }
            } action: {
                if let id = session.id {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        isSavedLocal = FeedInteractionStore.toggleSaved(id, viewerUserID: viewerUserID ?? "unknown")
                        if !hasSeenSaveHint {
                            presentSaveHint()
                            hasSeenSaveHint = true
                        }
                    } label: {
                        Image(systemName: isSavedLocal ? "heart.fill" : "heart")
                            .font(.system(size: 19, weight: .medium))
                            .foregroundStyle(isSavedLocal ? Color.red.opacity(0.75) : EntryStyle.link)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(-11)
                    .accessibilityLabel(isSavedLocal ? "Remove from Favourites" : "Add to Favourites")
                }
            }
            if showSaveHint { saveHintView }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("row.openDetail")
        .task(id: session.id) { refreshSaved() }
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification).receive(on: RunLoop.main)) { _ in
            // Both the recording title and the favourite can change elsewhere.
            refreshTick &+= 1
            refreshSaved()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSManagedObjectContextObjectsDidChange,
                                                        object: session.managedObjectContext)) { note in
            guard let updates = note.userInfo?[NSUpdatedObjectsKey] as? Set<NSManagedObject> else { return }
            if updates.contains(where: { ($0 as? Attachment)?.session == session }) { refreshTick &+= 1 }
        }
    }

    private func refreshSaved() {
        guard let id = session.id, let viewerUserID else { isSavedLocal = false; return }
        isSavedLocal = FeedInteractionStore.isSaved(id, viewerUserID: viewerUserID)
    }

    private var saveHintView: some View {
        VStack(spacing: 2) {
            Text("Added to Favourites")
                .font(Theme.Text.meta)
                .foregroundStyle(.primary)
            Text("Use the Favourites filter to find it again.")
                .font(.caption2)
                .foregroundStyle(Theme.Colors.secondaryText)
        }
        .transition(.opacity)
    }

    private func presentSaveHint() {
        let token = UUID()
        saveHintToken = token
        withAnimation(.easeInOut(duration: 0.15)) {
            showSaveHint = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            guard saveHintToken == token else { return }
            hideSaveHint()
        }
    }

    private func hideSaveHint() {
        withAnimation(.easeInOut(duration: 1.0)) {
            showSaveHint = false
        }
    }

}
