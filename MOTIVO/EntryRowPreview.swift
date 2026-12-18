import SwiftUI

enum EntryRowNotes {
    /// Keep the Journal's short outline. A heading stands in for its
    /// following bullet list. Standalone list items still get a preview.
    static func preview(_ raw: String?) -> String {
        let text = DetailSessionInfo.readNotes(raw ?? "").text
        let bullets = CharacterSet(charactersIn: "•◦▪▫●○■□-–—*·")
        var lines: [String] = []
        var afterHeading = false
        for rawLine in text.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard let first = line.unicodeScalars.first else { continue }
            let isBullet = bullets.contains(first)
            if isBullet && afterHeading { continue }
            let stripped = line.drop(while: { $0.isWhitespace || $0.unicodeScalars.allSatisfy(bullets.contains) })
            guard !stripped.isEmpty else { continue }
            lines.append(isBullet ? "• \(stripped)" : String(stripped))
            afterHeading = !isBullet
            if lines.count == 3 { break }
        }
        return lines.joined(separator: "\n")
    }
}

/// Only shared Feed previews can supply a playable recording.
struct EntryRowPreview<Visual: View, Action: View>: View {
    let title: String?
    let info: DetailSessionInfo?
    let date: Date
    let seconds: Int?
    let notes: String
    let count: Int
    let hasVisual: Bool
    let audioTitle: String?
    var thread: String? = nil
    var filters: JournalRowActions? = nil
    var source: Theme.ResolvedTintSource = .off
    var accent: Color? = nil
    var recording: FeedRecordingStrip? = nil
    @ViewBuilder let visual: () -> Visual
    @ViewBuilder let action: () -> Action
    @ScaledMetric(relativeTo: .headline) private var titleSize: CGFloat = 18
    @Environment(\.dynamicTypeSize) private var type

    private var heading: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let title {
                HStack(spacing: 10) {
                    HStack(spacing: 6) {
                        if source == .activity, info?.activity.isEmpty == true, let accent {
                            JournalTintDot(accent: accent)
                        }
                        JournalRowTitle(title: title, activity: info?.generatedActivity, filters: filters)
                            .font(.system(size: titleSize, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    action()
                }
            }
            HStack(spacing: 8) {
                JournalRowMetadata(info: info, date: date, seconds: seconds,
                                   filters: filters, source: source, accent: accent)
                if title == nil { action() }
            }
        }
    }

    private var media: some View {
        VStack(alignment: .trailing, spacing: 6) {
            if hasVisual { visual() }
            attachmentCount
        }
    }

    var body: some View {
        let besideHeading = filters == nil && notes.isEmpty && hasVisual && !type.isAccessibilitySize
        let showMedia = count > 0 && audioTitle == nil && recording == nil
        VStack(alignment: .leading, spacing: filters == nil ? 10 : 12) {
            if besideHeading {
                HStack(alignment: .top, spacing: 14) {
                    heading
                    media
                }
            } else {
                heading
            }
            if !besideHeading && (thread != nil || !notes.isEmpty || showMedia) {
                let layout = type.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: 14))
                layout {
                    VStack(alignment: .leading, spacing: 8) {
                        if let thread, let filters {
                            filters.threadPill(thread, accent: source == .thread ? accent : nil)
                        }
                        if !notes.isEmpty {
                            Text(notes)
                                .font(.subheadline)
                                .foregroundStyle(Color.primary.opacity(0.76))
                                .lineSpacing(2)
                                .lineLimit(3)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("row.notesPreview")
                                .journalLink(filters)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if showMedia { media }
                }
            }
            if let recording {
                recording
            } else if let audioTitle {
                HStack(spacing: 10) {
                    Image(systemName: "waveform").accessibilityHidden(true)
                    Text(audioTitle).font(.subheadline.weight(.medium)).lineLimit(1)
                    Spacer(minLength: 0)
                    attachmentCount
                }
                .foregroundStyle(EntryStyle.link)
                .padding(.horizontal, 12).padding(.vertical, 10)
                .background(EntryStyle.link.opacity(0.065), in: RoundedRectangle(cornerRadius: 11))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var attachmentCount: some View {
        HStack(spacing: 3) {
            Image(systemName: "paperclip")
            Text("\(count)").monospacedDigit()
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(Color.primary.opacity(0.6))
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(count == 1 ? "1 attachment" : "\(count) attachments")
    }
}
