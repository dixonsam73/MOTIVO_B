//
//  SyncRecoveryCopy.swift
//  MOTIVO — private iCloud sync.
//
//  C-237. The words on the list of copies sync kept. Wording only: what
//  is kept, for how long, and what Restore and Dismiss do are unchanged.
//

import Foundation

enum SyncRecoveryCopy {
    static let title = "Other versions"
    static let intro = "Copies kept during sync. Restore one to use it. Dismiss removes a copy from this list."
    static let restored = "Restored"

    /// The short line under a card's heading.
    static func label(restore: String?, winner: String) -> String {
        guard let restore else { return winner == "deleted" ? "Deleted on another device" : "Edited on two devices" }
        if restore.hasPrefix("deleted") { return "Deleted on another device" }
        if restore.hasPrefix("score:") { return "Renamed on two devices" }
#if DEBUG
        if restore.hasPrefix("ink:") { return "Marked on two devices" }
#endif
        if restore.hasPrefix("media:") || restore.hasPrefix("avatar:") || restore == "profile" { return "Changed on two devices" }
        return "Edited on two devices"
    }

    struct Question: Equatable {
        let title: String
        let message: String
    }

    /// What Restore asks first, or nil when it replaces nothing: a deleted
    /// entry or attachment simply goes back.
    static func restoreQuestion(restore: String?, hasWholeVersion: Bool) -> Question? {
        guard let restore, !restore.hasPrefix("deleted") else { return nil }
#if DEBUG
        if restore.hasPrefix("ink:") {
            return Question(title: "Restore these markings?", message: "This replaces the current markings on this page only.")
        }
#endif
        if restore.hasPrefix("session:") {
            return hasWholeVersion
                ? Question(title: "Restore this version?", message: "It replaces the entry now in your journal.")
                : Question(title: "Restore this version?", message: "It replaces the title and notes now in your journal.")
        }
        if restore.hasPrefix("attachment:") {
            return Question(title: "Restore these details?", message: "They replace the attachment’s current name and settings.")
        }
        if restore.hasPrefix("media:") {
            return Question(title: "Restore this file?", message: "It replaces the one now in the entry.")
        }
        if restore == "profile" {
            return Question(title: "Restore these details?", message: "They replace the ones now on your profile.")
        }
        if restore.hasPrefix("avatar:") {
            return Question(title: "Restore this photo?", message: "It replaces your current profile photo.")
        }
        if restore.hasPrefix("score:") {
            return Question(title: "Restore this title?", message: "It replaces the score’s current title.")
        }
        return nil
    }

    /// A field's caption without "(this device)" or "(other device)". Kept
    /// in full if dropping it would make two captions on one card the same.
    static func caption(for key: String, among keys: [String]) -> String {
        let short = shortened(key)
        return keys.filter { shortened($0) == short }.count > 1 ? key : short
    }

    private static func shortened(_ key: String) -> String {
        for suffix in [" (this device)", " (other device)"] where key.hasSuffix(suffix) {
            return String(key.dropLast(suffix.count))
        }
        return key
    }
}
