import SwiftUI

/// Both detail surfaces read the same session fields. Thoughts have no session heading.
struct DetailSessionInfo: Equatable {
    let title: String
    let instrument: String
    let activity: String
    /// Only an exact day-part title has a separate activity target in the Journal.
    let generatedActivity: String?
    let duration: String
    let focus: Int?

    init(title: String?, instrument: String?, activity: String, seconds: Int, focus: Int?) {
        let description = (title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let activity = activity.trimmingCharacters(in: .whitespacesAndNewlines)
        self.instrument = (instrument ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        self.title = description.isEmpty ? activity : description
        let generated = ["Morning", "Afternoon", "Evening", "Late Night"].contains {
            description.localizedCaseInsensitiveCompare("\($0) \(activity)") == .orderedSame
        }
        let titleIsActivity = self.title.localizedCaseInsensitiveCompare(activity) == .orderedSame
        generatedActivity = generated && !activity.isEmpty ? activity : nil
        self.activity = generated || activity == "—" || titleIsActivity ? "" : activity
        let hours = seconds / 3600, minutes = seconds % 3600 / 60
        if let short = StatsHelper.underOneMinute(seconds) {
            duration = short
        } else if hours == 0 {
            duration = "\(minutes) min"
        } else {
            duration = minutes == 0 ? "\(hours) h" : "\(hours) h \(minutes) min"
        }
        self.focus = FocusCircleView.visualFocusValue(forStoredFocusValue: focus) == nil ? nil : focus
    }
}

extension DetailSessionInfo {
    /// Both the local store and older Connected posts can carry a Focus token in the notes.
    static func readNotes(_ notes: String) -> (focus: Int?, text: String) {
        for token in ["FocusDotIndex:", "StateIndex:"] {
            guard let marker = notes.range(of: token) else { continue }
            let end = notes[marker.upperBound...].firstIndex(of: "\n") ?? notes.endIndex
            let raw = notes[marker.upperBound..<end].trimmingCharacters(in: .whitespacesAndNewlines)
            guard let n = Int(raw) else { continue }
            let legacy = token == "StateIndex:"
            guard (legacy ? 0...3 : 0...11).contains(n) else { continue }
            var text = notes
            text.removeSubrange(marker.lowerBound..<(end == notes.endIndex ? end : notes.index(after: end)))
            return (legacy ? [1, 4, 7, 10][n] : n, text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return (nil, notes)
    }
}

struct DetailDateTitle: View {
    let date: Date

    var body: some View {
        VStack(spacing: 0) {
            Text(date, format: .dateTime.day().month(.abbreviated).year())
                .font(.callout.weight(.semibold))
            Text(date, format: .dateTime.hour(.twoDigits(amPM: .abbreviated)).minute(.twoDigits))
                .font(.footnote.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .accessibilityElement(children: .combine)
    }
}

struct DetailAuthor: View {
    let name: String
    let location: String

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(name)
                .font(.callout.weight(.semibold))
                .accessibilityIdentifier("detail.displayName")
            if !location.isEmpty {
                Text(location)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("detail.location")
            }
        }
    }
}

struct DetailWriting: View {
    let info: DetailSessionInfo?
    let notes: String
    var thread: String? = nil
    var tint: Theme.ResolvedTint? = nil
    var owner: String? = nil
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.horizontalSizeClass) private var horizontal
    private var roomy: Bool { horizontal == .regular }
    @ScaledMetric(relativeTo: .title3) private var compactTitle: CGFloat = 21
    @ScaledMetric(relativeTo: .title2) private var largeTitle: CGFloat = 25
    @ScaledMetric(relativeTo: .body) private var largeBody: CGFloat = 18

    private var accent: Color? {
        tint?.accent(ownerID: owner, scheme: scheme, shouldAssignIfNeeded: false)
    }

    static func threadForeground(for accent: Color?) -> Color {
        // Thread colours are pastels meant for surfaces. Keep the hue in the label.
        accent?.mix(with: .primary, by: 0.5) ?? EntryStyle.link
    }

    var body: some View {
        let text = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if info != nil || thread != nil || !text.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                if let info {
                    let layout = type.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                        : AnyLayout(HStackLayout(alignment: .center, spacing: 6))
                    layout {
                        heading(info)
                        if let focus = info.focus {
                            HStack(spacing: roomy ? 10 : 7) {
                                Text("Focus").font(roomy ? .subheadline : .footnote).foregroundStyle(.secondary)
                                    .accessibilityHidden(true)
                                FocusCircleView(storedFocusValue: focus, size: roomy ? 30 : 24)
                            }
                            .fixedSize()
                        }
                    }
                }
                if let thread {
                    HStack(spacing: 6) {
                        Image(systemName: "point.3.connected.trianglepath.dotted").accessibilityHidden(true)
                        Text(thread).fontWeight(.bold).fixedSize(horizontal: false, vertical: true)
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Self.threadForeground(for: tint?.source == .thread ? accent : nil))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(threadFill, in: Capsule())
                    .padding(.top, info == nil ? 0 : 11)
                    .accessibilityLabel("Thread, \(thread)")
                }
                if !text.isEmpty {
                    if info != nil { Divider().padding(.vertical, 14) }
                    Text(text)
                        .font(roomy ? .system(size: largeBody) : .body)
                        .lineSpacing(info == nil ? 4 : 3)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, info == nil && thread != nil ? 14 : 0)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, roomy ? 26 : 17)
            .padding(.vertical, roomy ? 24 : 17)
            .cardSurface(padding: 0)
        }
    }

    private var threadFill: Color {
        guard let tint, tint.source == .thread else { return EntryStyle.link.opacity(0.10) }
        return tint.fill(ownerID: owner, scheme: scheme, strength: .pickerStrong, shouldAssignIfNeeded: false)
    }

    private func heading(_ info: DetailSessionInfo) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(info.title)
                .font(.system(size: roomy ? largeTitle : compactTitle, weight: .semibold))
                .foregroundStyle(tint?.source == .activity && info.activity.isEmpty ? accent ?? .primary : .primary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(metadata(info))
                .font(roomy ? .callout : .subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func metadata(_ info: DetailSessionInfo) -> AttributedString {
        var line = AttributedString()
        func append(_ value: String, source: Theme.ResolvedTintSource) {
            guard !value.isEmpty else { return }
            if !line.characters.isEmpty { line += AttributedString("  ·  ") }
            var field = AttributedString(value)
            if source != .off, tint?.source == source { field.foregroundColor = accent }
            line += field
        }
        append(info.instrument, source: .instrument)
        append(info.activity, source: .activity)
        append(info.duration, source: .off)
        return line
    }
}

struct DetailMediaCard<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var horizontal
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, horizontal == .regular ? 23 : 12)
            .padding(.vertical, horizontal == .regular ? 20 : 12)
            .cardSurface(padding: 0)
    }
}

enum DetailMediaLayout {
    static func columns(count: Int, pages: Bool) -> Int {
        if count <= 1 { return 1 }
        return pages || count == 2 ? 2 : 3
    }
}

struct DetailMediaGrid<Content: View>: View {
    let count: Int
    var pages = false
    @ViewBuilder let content: Content
    @Environment(\.horizontalSizeClass) private var horizontal
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let columns = type.isAccessibilitySize && pages ? 1 : DetailMediaLayout.columns(count: count, pages: pages)
        let gap: CGFloat = horizontal == .regular ? (pages ? 22 : 13) : (columns == 3 ? 7 : 11)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: gap, alignment: .top), count: columns),
                  spacing: gap) {
            content
        }
        .frame(maxWidth: count == 1 && pages ? (horizontal == .regular ? 552 : 320) : .infinity)
        .frame(maxWidth: .infinity)
    }
}

struct DetailThumbnail: View {
    let image: UIImage?
    var video = false
    var single = false
    var title: String? = nil
    var starred = false
    var shared = false
    @Environment(\.horizontalSizeClass) private var horizontal

    var body: some View {
        let ratio: CGFloat = single ? image.map { $0.size.width / max(1, $0.size.height) } ?? 1 : 1
        VStack(spacing: 6) {
            Color.secondary.opacity(0.07)
                .aspectRatio(ratio, contentMode: .fit)
                .overlay {
                    if let image {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Image(systemName: video ? "video" : "photo").foregroundStyle(.secondary)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay {
                    if video {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 31, weight: .medium))
                            .foregroundStyle(.white).shadow(radius: 3)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    DetailBadges(starred: starred, shared: shared).padding(single ? 8 : 5)
                }
                .frame(maxWidth: single && ratio <= 1 ? (horizontal == .regular ? 490 : 258) : .infinity)
            if let title, !title.isEmpty {
                Text(title).font(.footnote.weight(.medium)).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}

struct DetailBadges: View {
    let starred: Bool
    let shared: Bool

    var body: some View {
        HStack(spacing: 5) {
            if starred {
                Image(systemName: "star.fill")
                    .font(.system(size: 14)).foregroundStyle(Color(red: 0.68, green: 0.45, blue: 0.10))
                    .frame(width: 28, height: 28)
                    .background(.regularMaterial, in: Circle())
                    .accessibilityLabel("Thumbnail")
            }
            if shared {
                Image(systemName: "eye")
                    .font(.system(size: 14, weight: .medium)).foregroundStyle(EntryStyle.privacy)
                    .frame(width: 31, height: 25)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityLabel("Included in post")
            }
        }
    }
}

struct DetailActionDivider: View {
    var body: some View { Divider().frame(height: 19).accessibilityHidden(true) }
}
