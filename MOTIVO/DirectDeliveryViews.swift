import SwiftUI
import AVFoundation

/// Keep the visible page selection and both sharing destinations in agreement.
enum ScoreShareName {
    static func pages(_ selection: [Int]) -> String {
        let numbers = Set(selection).sorted()
        if numbers.count == 1 { return "Page \(numbers[0])" }
        if let first = numbers.first, let last = numbers.last, last - first == numbers.count - 1 {
            return "Pages \(first)–\(last)"
        }
        if numbers.count > 6 { return "\(numbers.count) selected pages" }
        return "Pages " + numbers.map(String.init).joined(separator: ", ")
    }

    static func filename(title: String, selectedPages: [Int]?) -> String {
        if let selectedPages, !selectedPages.isEmpty {
            return stem(title: title, suffix: " — " + pages(selectedPages)) + ".pdf"
        }
        let base = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = base.lowercased().hasSuffix(".pdf") ? String(base.dropLast(4)) : base
        return (name.isEmpty ? "Score" : name) + ".pdf"
    }

#if DEBUG
    static func annotatedFilename(title: String, selectedPages: [Int]?) -> String {
        let selection = selectedPages.map { " — " + pages($0) } ?? ""
        return stem(title: title, suffix: " — Annotated" + selection) + ".pdf"
    }
#endif

    private static func stem(title: String, suffix: String) -> String {
        var title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if title.lowercased().hasSuffix(".pdf") { title.removeLast(4) }
        let invalid = CharacterSet(charactersIn: "/\\:?%*|\"<>").union(.controlCharacters)
        let clean = title.components(separatedBy: invalid).joined(separator: " ")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        // Keep the page description and extension intact for long, multibyte titles.
        var base = ""
        let budget = 240 - suffix.utf8.count - ".pdf".utf8.count
        for character in clean {
            guard base.utf8.count + character.utf8.count <= budget else { break }
            base.append(character)
        }
        base = base.trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        if base.isEmpty || UUID(uuidString: base) != nil { base = "Score" }
        return base + suffix
    }
}

struct DeliveryItem: Equatable {
    let title: String
    let kind: AttachmentKind
    var mediaURL: URL?
    var pages: [Int]?
    var isList = false

    var noun: String {
        switch kind {
        case .audio: "recording"
        case .video: "video"
        case .image: "photo"
        case .pdf: "PDF"
        case .file: isList ? "list" : "file"
        }
    }

    var symbol: String {
        switch kind {
        case .audio: "waveform"
        case .video: "video"
        case .image: "photo"
        case .pdf: "doc.richtext"
        case .file: isList ? "checklist" : "doc"
        }
    }

    var subtitle: String {
        if kind == .audio { return "Audio" }
        guard kind == .pdf else { return noun.capitalized }
        guard let pages, !pages.isEmpty else { return "PDF" }
        return "PDF · " + ScoreShareName.pages(pages)
    }
}

struct DeliveryItemCard: View {
    let item: DeliveryItem
    @State private var duration: String?

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            Image(systemName: item.symbol)
                .font(.title2)
                .foregroundStyle(EntryStyle.symbol)
                .frame(minWidth: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title).font(.callout.weight(.semibold))
                Text(item.subtitle + (duration.map { " · " + $0 } ?? ""))
                    .font(Theme.Text.meta)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .cardSurface()
        .accessibilityElement(children: .combine)
        .task(id: item.mediaURL) {
            duration = nil
            guard let url = item.mediaURL, url.isFileURL,
                  let time = try? await AVURLAsset(url: url).load(.duration),
                  time.seconds.isFinite, time.seconds > 0, !Task.isCancelled else { return }
            let total = Int(time.seconds.rounded())
            duration = String(format: "%02d:%02d", total / 60, total % 60)
        }
    }
}

struct DeliveryRecipientPage: View {
    let item: DeliveryItem
    let delivery: DirectDelivery
    let person: Bool
    let send: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    private var showsAction: Bool { person || delivery.group != nil }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                DeliveryItemCard(item: item)
                if delivery.needsConfirmation {
                    Label {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(showsAction ? "The recipients have changed" : "This Ensemble is no longer available")
                                .font(Theme.Text.sectionHeader)
                            Text(delivery.outcomeUnknown ? "The last delivery couldn’t be confirmed." :
                                    (showsAction ? "Nothing was sent. Check the updated list." : "Nothing was sent."))
                                .font(Theme.Text.meta)
                        }
                    } icon: {
                        Image(systemName: "info.circle")
                    }
                    .foregroundStyle(EntryStyle.link)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Theme.Spacing.m)
                    .background(EntryStyle.symbol.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
                    .accessibilityElement(children: .combine)
                }
                if let group = delivery.group {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(group.name).font(Theme.Text.pageTitle)
                        Text("\(group.countLabel) can receive this \(item.noun).")
                            .font(Theme.Text.meta)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 4)
                    people(group.members)
                } else if person {
                    sectionTitle("Your followers")
                    people(delivery.roster.people)
                } else {
                    sectionTitle("Your Ensembles")
                    ensembles
                }
                if showsAction && typeSize.isAccessibilitySize { sendBar }
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.vertical, Theme.Spacing.m)
            .wideWindowColumn()
        }
        .id(delivery.group?.id)
        .id(delivery.needsConfirmation)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if showsAction && !typeSize.isAccessibilitySize { sendBar }
        }
        .disabled(delivery.isSending)
        .appBackground()
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title).sectionHeader().padding(.horizontal, Theme.Spacing.s)
    }

    private var ensembles: some View {
        VStack(spacing: 0) {
            if delivery.roster.groups.isEmpty { empty("No Ensembles are available.") }
            ForEach(delivery.roster.groups) { group in
                if group.id != delivery.roster.groups.first?.id { Divider().padding(.leading, 64) }
                Button {
                    delivery.chooseGroup(group)
                } label: {
                    HStack(spacing: Theme.Spacing.m) {
                        Image(systemName: "person.3")
                            .foregroundStyle(EntryStyle.link)
                            .frame(minWidth: 36, minHeight: 36)
                            .background(EntryStyle.symbol.opacity(0.12), in: Circle())
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(group.name).font(Theme.Text.body)
                            Text(group.countLabel).font(Theme.Text.meta).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                            .foregroundStyle(EntryStyle.link)
                    }
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, Theme.Spacing.l)
                    .padding(.vertical, Theme.Spacing.m)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(group.eligible.isEmpty)
                .accessibilityHint("Review the recipients")
            }
        }
        .cardSurface(padding: 0)
    }

    private func people(_ ids: [String]) -> some View {
        VStack(spacing: 0) {
            if ids.isEmpty { empty("No Connected people are available.") }
            ForEach(ids, id: \.self) { id in
                if id != ids.first { Divider().padding(.leading, 60) }
                personRow(id)
            }
        }
        .cardSurface(padding: 0)
    }

    private func empty(_ message: String) -> some View {
        Text(message).font(Theme.Text.meta).foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading).padding()
    }

    private func personRow(_ id: String) -> some View {
        let account = delivery.roster.accounts[id]
        let name = account?.displayName ?? "Connected musician"
        let subtitle = DirectorySubtitle.text(for: account)
        let available = delivery.group?.eligible.contains(id) ?? (account != nil)
        let checked = delivery.selected.contains(id)
        let highlight = person && checked
        let stacked = typeSize.isAccessibilitySize && !available
        return Button { delivery.select(id) } label: {
            HStack(spacing: Theme.Spacing.m) {
                PeopleAvatar(userID: id, displayName: name, overrideAvatarKey: account?.avatarKey,
                             overrideAvatarVersion: account?.avatarVersion)
                VStack(alignment: .leading, spacing: 3) {
                    Text(name)
                        .font(Theme.Text.body.weight(highlight ? .semibold : .regular))
                        .foregroundStyle(available ? (highlight ? EntryStyle.privacy : Color.primary) : Theme.Colors.secondaryText)
                    if let subtitle {
                        Text(subtitle).font(Theme.Text.meta).foregroundStyle(.secondary)
                    }
                    if stacked { unavailable }
                }
                Spacer(minLength: 0)
                if !available {
                    if !stacked { unavailable }
                } else if checked {
                    Image(systemName: "checkmark.circle.fill").font(.title3).foregroundStyle(EntryStyle.privacy)
                } else if !person {
                    Image(systemName: "circle").font(.title3).foregroundStyle(EntryStyle.symbol)
                }
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.vertical, 11)
            .contentShape(Rectangle())
        }
        .buttonStyle(RecipientRowStyle())
        .disabled(!available)
        .background(highlight ? EntryStyle.privacy.opacity(0.10) : Color.clear)
        .accessibilityLabel([name, subtitle].compactMap { $0 }.joined(separator: ", "))
        .accessibilityValue(available ? (checked ? "Selected" : "Not selected") : "Unavailable")
        .accessibilityHint(available ? (person ? "Select recipient" : "Toggle for this delivery") : "")
    }

    private var unavailable: some View {
        Text("Unavailable").font(Theme.Text.meta).foregroundStyle(.secondary)
    }

    // Unavailable rows already use secondary text. Dimming the entire
    // disabled button a second time makes the name hard to read.
    private struct RecipientRowStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label.opacity(configuration.isPressed ? 0.65 : 1)
        }
    }

    private var sendBar: some View {
        let confirm = delivery.needsConfirmation
        return VStack(spacing: Theme.Spacing.m) {
            Text(confirm ? "Confirm the names before sending." : "Only the \(item.noun) will be sent.")
                .font(Theme.Text.meta).foregroundStyle(.secondary)
            Button {
                if confirm { delivery.confirmRecipients() } else { send() }
            } label: {
                let label = HStack {
                    if delivery.isSending { ProgressView().tint(EntryStyle.privacy) }
                    Text(delivery.isSending ? "Sending…" : delivery.actionTitle)
                        .font(.body.weight(.semibold))
                }
                .frame(maxWidth: .infinity, minHeight: 52)
                if confirm {
                    label.foregroundStyle(EntryStyle.link)
                        .background(EntryStyle.symbol.opacity(0.16), in: RoundedRectangle(cornerRadius: Theme.Radius.card))
                } else {
                    label.softAction(cornerRadius: Theme.Radius.card, enabled: !delivery.selected.isEmpty, emphasis: true)
                }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(confirm ? "button.confirmRecipients" : "button.sendDelivery")
            .disabled(delivery.selected.isEmpty)
            .opacity(confirm && delivery.selected.isEmpty ? 0.45 : 1)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, typeSize.isAccessibilitySize ? 0 : Theme.Spacing.l)
        .padding(.vertical, Theme.Spacing.m)
        .wideWindowColumn()
        .appBackground()
    }
}
