import SwiftUI

struct MonthThoughtRow: View {
    @ObservedObject var session: Session
    let filters: JournalRowActions
    let source: Theme.ResolvedTintSource
    @Environment(\.colorScheme) private var scheme

    private var writtenHeader: String? {
        let header = session.thoughtHeader?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return header.isEmpty ? nil : header
    }

    /// With no written heading, a media thought is named by its first attachment.
    private var audioSummary: ThoughtMediaSummary? {
        writtenHeader == nil ? ThoughtMediaSummaryBuilder.summary(for: session) : nil
    }

    /// A written heading or a member-given recording title; nil for an unnamed
    /// media thought, which then has no heading at all.
    private var titleText: String? {
        if let writtenHeader { return writtenHeader }
        if let audioSummary { return audioSummary.title }
        return "Thought"
    }

    /// The date line carries the count when there are several attachments.
    private var timestampText: String {
        let stamp = JournalRowDate.text(session.timestamp ?? Date(), includesYear: false)
        guard let count = audioSummary?.countText else { return stamp }
        return stamp + " · " + count
    }

    /// One quiet kind indicator, on the date line, only when there is no heading.
    private var showsKindIndicator: Bool {
        titleText == nil
    }

    private var visualAttachment: Attachment? {
        let attachments = (session.attachments as? Set<Attachment>).map { Array($0) } ?? []
        return pickFavoriteVisualAttachment(from: attachments)
    }

    /// C-177: a recording title lives in UserDefaults; one written by another
    /// screen or a sync import must show without rebuilding the row.
    @State private var _refreshTick: Int = 0

    var body: some View {
        let _ = _refreshTick
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                if let titleText {
                    Text(titleText)
                        .font(.callout.weight(.semibold))
                        .lineLimit(2)
                        .accessibilityIdentifier("monthThought.title")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .journalLink(filters)
                }
                PillFlowLayout(spacing: 6) {
                    HStack(spacing: 5) {
                        if showsKindIndicator, let audioSummary {
                            Image(systemName: audioSummary.systemImage)
                                .accessibilityLabel(audioSummary.spokenKind)
                        }
                        Text(timestampText).accessibilityIdentifier("monthThought.datetime")
                    }
                    .font(.footnote)
                    .foregroundStyle(Color.primary.opacity(0.62))
                    .journalLink(filters)
                    if let thread = ContentViewJournalTintResolver.threadLabel(for: session) {
                        let accent = source == .thread ? Theme.ThreadTint.visibleAccentColor(
                            for: thread, ownerID: session.ownerUserID, scheme: scheme) : nil
                        filters.threadPill(thread, accent: accent)
                    }
                }
            }
            if let visualAttachment {
                SingleAttachmentPreview(attachment: visualAttachment, visualSize: 46, journal: true)
                    .id(visualAttachment.objectID)
                    .accessibilityIdentifier("monthThought.visualAttachment")
            }
        }
        // Received on the main run loop: a sync import writes from its own queue.
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification).receive(on: RunLoop.main)) { _ in
            _refreshTick &+= 1
        }
    }
}

private func pickFavoriteVisualAttachment(from attachments: [Attachment]) -> Attachment? {
    let visualAttachments = attachments.filter { attachmentVisualKind($0) != nil }

    if let flagged = visualAttachments.first(where: { attachmentHasTrueFlag($0, keys: ["isThumbnail", "thumbnail", "isFavorite", "favorite", "isStarred", "starred", "isPrimary", "isCover"]) }) {
        return flagged
    }

    if let firstImage = visualAttachments.first(where: { attachmentVisualKind($0) == "image" }) {
        return firstImage
    }

    if let firstVideo = visualAttachments.first(where: { attachmentVisualKind($0) == "video" }) {
        return firstVideo
    }

    return nil
}

private func attachmentHasTrueFlag(_ attachment: Attachment, keys: [String]) -> Bool {
    let properties = attachment.entity.propertiesByName

    for key in keys where properties[key] != nil {
        if let number = attachment.value(forKey: key) as? NSNumber, number.boolValue {
            return true
        }

        if let bool = attachment.value(forKey: key) as? Bool, bool {
            return true
        }
    }

    return false
}

private func attachmentVisualKind(_ attachment: Attachment) -> String? {
    let properties = attachment.entity.propertiesByName

    func stringValue(_ key: String) -> String? {
        guard properties[key] != nil else { return nil }
        return attachment.value(forKey: key) as? String
    }

    let typeString = (stringValue("type") ?? stringValue("kind") ?? stringValue("mimeType") ?? "").lowercased()
    if typeString.contains("image") { return "image" }
    if typeString.contains("video") { return "video" }
    if typeString.contains("audio") || typeString.contains("pdf") || typeString.contains("document") {
        return nil
    }

    let urlString = (stringValue("url") ?? stringValue("fileURL") ?? stringValue("path") ?? "").lowercased()
    if urlString.hasSuffix(".png") || urlString.hasSuffix(".jpg") || urlString.hasSuffix(".jpeg") || urlString.hasSuffix(".heic") {
        return "image"
    }
    if urlString.hasSuffix(".mp4") || urlString.hasSuffix(".mov") || urlString.hasSuffix(".m4v") {
        return "video"
    }

    return nil
}
