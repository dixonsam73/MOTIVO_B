//
//  SaveSharingCopy.swift
//  MOTIVO
//
//  C-236. The Save button says where the entry goes: "Save Privately" or
//  "Save & Share". Where sharing is not available it keeps its plain
//  wording. Under it, one line about attachments, only when the entry is
//  being shared and has attachments. Wording only: the switch, its
//  defaults and what Save does are unchanged.
//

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

    /// Nil when the whole entry is private, when it has no attachments, or
    /// when sharing is not available.
    static func attachmentLine(sharingAvailable: Bool, isShared: Bool, total: Int, shared: Int) -> String? {
        guard sharingAvailable, isShared, total > 0 else { return nil }
        let shared = min(max(shared, 0), total)
        let kept = total - shared
        if shared == 0 { return total == 1 ? "Attachment stays private" : "Attachments stay private" }
        // Before Save nothing has been shared yet, so the line says what
        // Save will do.
        let toShare = "\(shared) attachment\(shared == 1 ? "" : "s") to share"
        return kept == 0 ? toShare : "\(toShare) · \(kept) private"
    }

    /// Only for an entry that was shared when the editor opened and whose
    /// switch is now off.
    static func showsWithdrawalWarning(sharingAvailable: Bool, wasShared: Bool, isShared: Bool) -> Bool {
        sharingAvailable && wasShared && !isShared
    }
}

/// The attachment line, pinned under the bar that holds Save. The page
/// scrolls beneath that bar, so the line sits on its own backing: without
/// one it was unreadable over the rows passing under it (seen at the
/// largest text size).
struct SaveAttachmentLine: View {
    let text: String?

    var body: some View {
        if let text {
            Text(text)
                .font(.footnote)
                .foregroundStyle(Theme.Colors.secondaryText)
                .multilineTextAlignment(.trailing)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.vertical, 2)
                .accessibilityIdentifier("label.saveAttachmentLine")
        }
    }
}
