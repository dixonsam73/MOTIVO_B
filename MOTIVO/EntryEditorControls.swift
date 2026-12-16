import SwiftUI
import AVFoundation

enum EntryStyle {
    // Keep the editor accents local to these two pages.
    static let symbol = Color(UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(red: 0.61, green: 0.73, blue: 0.85, alpha: 1)
        : UIColor(red: 0.38, green: 0.48, blue: 0.59, alpha: 1) })
    static let link = Color(UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(red: 0.68, green: 0.80, blue: 0.93, alpha: 1)
        : UIColor(red: 0.25, green: 0.37, blue: 0.48, alpha: 1) })
    static let privacy = Color(UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(red: 0.59, green: 0.83, blue: 0.71, alpha: 1)
        : UIColor(red: 0.16, green: 0.38, blue: 0.29, alpha: 1) })
    static func audienceColor(hidden: Bool) -> Color { hidden ? link : privacy }
    static let destructive = Color(UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(red: 0.98, green: 0.62, blue: 0.55, alpha: 1)
        : UIColor(red: 0.72, green: 0.30, blue: 0.23, alpha: 1) })
}


struct EntrySharingToggle: View {
    @Binding var isPublic: Bool
    var withdrawing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Share with followers", isOn: $isPublic)
                .font(Theme.Text.body)
                .tint(Theme.Colors.accent)
            if withdrawing {
                Text(SaveSharingCopy.withdrawalWarning)
                    .font(.footnote)
                    .foregroundStyle(EntryStyle.destructive)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("label.withdrawalWarning")
            }
        }
        .padding(.horizontal, Theme.Spacing.s)
    }
}

struct EntryNotesHeading: View {
    let canChoosePrivacy: Bool
    let isPublic: Bool
    @Binding var privateNotes: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                             : AnyLayout(HStackLayout())
        layout {
            Text("Notes").sectionHeader()
            if !stacked { Spacer(minLength: 0) }
            if canChoosePrivacy {
                let hidden = !isPublic || privateNotes
                Button {
                    privateNotes.toggle()
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    HStack(spacing: 8) {
                        Text(hidden ? SaveSharingCopy.notesPrivate : "With followers")
                            .font(.footnote.weight(.medium))
                            .fixedSize(horizontal: false, vertical: true)
                        Image(systemName: hidden ? "eye.slash" : "eye")
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    }
                    .foregroundStyle(EntryStyle.audienceColor(hidden: hidden))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!isPublic)
                .accessibilityLabel(!isPublic ? "Notes are private" : hidden ? "Share Notes with followers" : "Make Notes private")
                .padding(.vertical, stacked ? 0 : -8)
            }
        }
    }
}

struct EntryAttachmentTools: View {
    let photo: () -> Void
    let file: () -> Void
    let score: () -> Void
    let sketch: (() -> Void)?

    var body: some View {
        HStack(spacing: 0) {
            tool("Add photo or video from library", action: photo) { Image(systemName: "photo.stack") }
            tool("Add file", action: file) { Image(systemName: "doc.badge.plus") }
            tool("Attach score", action: score) { Image(systemName: "book.closed") }
            if let sketch {
                tool("Add manuscript sketch", action: sketch) { ManuscriptIcon(pointSize: 24) }
            }
        }
    }

    private func tool(_ label: String, action: @escaping () -> Void, @ViewBuilder icon: () -> some View) -> some View {
        Button(action: action) {
            icon()
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(EntryStyle.symbol)
                .frame(width: 44, height: 44)
                .background(EntryStyle.symbol.opacity(0.13), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .frame(maxWidth: .infinity)
    }
}

struct EntryRecordingRow: View {
    let title: String
    let byteCount: Int
    let recordingURL: () -> URL?
    @State private var duration: String?
    let thumbnail: Bool
    let canChoosePrivacy: Bool
    let isPublic: Bool
    let privateFile: Bool
    let open: () -> Void
    let star: () -> Void
    let togglePrivacy: () -> Void
    let remove: () -> Void
    let removalLabel: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(spacing: 0))
        layout {
            Button(action: open) {
                HStack(spacing: 10) {
                    Image(systemName: "waveform")
                        .font(.title3)
                        .foregroundStyle(EntryStyle.symbol)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                            .font(.subheadline.weight(.medium))
                            .lineLimit(2)
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 3) {
                                if let duration { Text(duration) }
                                if duration != nil && canChoosePrivacy { Text("·") }
                                audience
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                if let duration { Text(duration) }
                                audience
                            }
                        }
                        .font(.footnote)
                        .foregroundStyle(Theme.Colors.secondaryText)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("Open audio clip \(title)")
            .accessibilityValue(canChoosePrivacy ? audienceLabel : "")
            HStack(spacing: 0) {
                action(thumbnail ? "star.fill" : "star", color: EntryStyle.link,
                       label: thumbnail ? "Unset as thumbnail" : "Set as thumbnail", perform: star)
                if canChoosePrivacy && !thumbnail {
                    action(!isPublic || privateFile ? "eye.slash" : "eye", color: EntryStyle.audienceColor(hidden: !isPublic || privateFile),
                           label: !isPublic ? "Recording is private" : privateFile ? "Share recording with followers" : "Make recording private",
                           perform: togglePrivacy)
                        .disabled(!isPublic)
                }
                action("trash", color: EntryStyle.destructive, label: removalLabel, perform: remove)
            }
            .padding(.trailing, -10)
        }
        .buttonStyle(.plain)
        .padding(.vertical, 4)
        // Only load the length when this clip appears or its bytes change.
        // A saved clip uses the viewer's real file, not the editor's empty placeholder.
        .task(id: byteCount) {
            duration = nil
            guard let url = recordingURL(),
                  let length = try? await AVURLAsset(url: url).load(.duration),
                  length.seconds.isFinite, length.seconds > 0, !Task.isCancelled else { return }
            let total = Int(length.seconds.rounded())
            duration = String(format: "%02d:%02d", total / 60, total % 60)
        }
    }

    private var audienceLabel: String { !isPublic || privateFile ? "Private" : "With followers" }

    @ViewBuilder private var audience: some View {
        if canChoosePrivacy { Text(audienceLabel).foregroundStyle(EntryStyle.audienceColor(hidden: !isPublic || privateFile)) }
    }

    private func action(_ symbol: String, color: Color, label: String, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Image(systemName: symbol)
                .font(.body)
                .foregroundStyle(color)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(label)
    }
}
