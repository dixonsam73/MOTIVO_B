import SwiftUI

enum SaveSharingCopy {
    static let savePrivately = "Save Privately"
    static let saveAndShare = "Save & Share"
    static let notesPrivate = "Private"
    static let withdrawalWarning = "Saving removes the shared post and its comments."

    static func buttonTitle(sharingAvailable: Bool, isShared: Bool, isThought: Bool) -> String {
        guard sharingAvailable else { return isThought ? "Save Thought" : "Save Session" }
        return isShared ? saveAndShare : savePrivately
    }

    /// Only for an entry that was shared when the editor opened and whose
    /// switch is now off.
    static func showsWithdrawalWarning(sharingAvailable: Bool, wasShared: Bool, isShared: Bool) -> Bool {
        sharingAvailable && wasShared && !isShared
    }
}

/// Describe what the current choices include. The publishing preflight still
/// has the final say on whether an individual file can be sent.
struct EntryAudience {
    let shared: Bool
    let title: String
    let detail: String?

    init(shared: Bool, thought: Bool, withdrawing: Bool = false, hasNotes: Bool,
         privateNotes: Bool, focus: Bool, files: Int, privateFiles: Int,
         recordingsOnly: Bool) {
        self.shared = shared
        let kind = thought ? "thought" : "session"
        let noun = recordingsOnly ? "recording" : "attachment"
        func count(_ n: Int) -> String { "\(n) \(noun)" + (n == 1 ? "" : "s") }
        func joined(_ items: [String]) -> String {
            guard items.count > 1, let last = items.last else { return items.first ?? "" }
            return items.dropLast().joined(separator: ", ") + " and " + last
        }
        var hidden: [String] = []
        let kept = shared ? min(files, max(0, privateFiles)) : files
        if shared {
            var visible = thought ? [] : ["the session"]
            if hasNotes && !privateNotes { visible.append(thought ? "your text" : "Notes") }
            if focus && !thought { visible.append("Focus") }
            if files > kept { visible.append(count(files - kept)) }
            title = visible.isEmpty ? "Nothing to share yet"
                : (focus && !thought ? "The post includes " : "Followers will see ") + joined(visible)
        } else {
            title = withdrawing ? "This \(kind) will become private" : "Only you will see this \(kind)"
        }
        if hasNotes && (!shared || privateNotes) {
            hidden.append(shared && thought ? "Your text" : "Notes")
        }
        if kept > 0 {
            if !shared && kept == 1 {
                hidden.append((hidden.isEmpty ? "The " : "the ") + noun)
            } else if !shared && kept == 2 {
                hidden.append((hidden.isEmpty ? "Both " : "both ") + noun + "s")
            } else {
                hidden.append(count(kept))
            }
        }
        let singular = hidden.count == 1 && (kept == 1 || (shared && thought && hasNotes && privateNotes))
        detail = hidden.isEmpty || withdrawing ? nil : joined(hidden) + (singular ? " stays private." : " stay private.")
    }
}

/// Pinned alongside Save except at accessibility sizes, where the full text scrolls.
struct EntrySharingSummary: View {
    let audience: EntryAudience
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: audience.shared ? "person.2" : "lock")
                .foregroundStyle(EntryStyle.audienceColor(hidden: !audience.shared))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(audience.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(audience.shared ? EntryStyle.privacy : Color.primary)
                if let detail = audience.detail {
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(audience.shared ? EntryStyle.privacy : Theme.Colors.secondaryText)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(audience.shared ? EntryStyle.privacy.opacity(0.1) : Theme.Colors.surface(scheme),
                    in: RoundedRectangle(cornerRadius: Theme.Radius.card))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card)
            .stroke(audience.shared ? .clear : Theme.Colors.cardStroke(scheme)))
        .padding(.horizontal, Theme.Spacing.l)
        .padding(.vertical, 4)
        .wideWindowColumn()
        .background(Theme.Colors.background(scheme))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("label.saveAttachmentLine")
    }
}
