import Foundation
import CoreData

/// What the Journal asks before it deletes an entry (C-215).
///
/// Deleting is permanent: the entry goes, its media files go after the save,
/// a shared post is deleted from Connected, and with iCloud sync on the entry
/// goes from the person's other devices. There is no undo, so the swipe only
/// asks, and the alert says what will happen.
struct JournalDeleteConfirmation: Equatable {
    let objectID: NSManagedObjectID
    let title: String
    let message: String

    init(objectID: NSManagedObjectID, entryTitle: String?, isThought: Bool,
         attachmentCount: Int, isShared: Bool, syncIsOn: Bool) {
        self.objectID = objectID
        self.title = Self.title(entryTitle: entryTitle, isThought: isThought)
        self.message = Self.message(attachmentCount: attachmentCount, isShared: isShared, syncIsOn: syncIsOn)
    }

    static func title(entryTitle: String?, isThought: Bool) -> String {
        let name = (entryTitle ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty { return "Delete “\(name)”?" }
        return isThought ? "Delete this thought?" : "Delete this entry?"
    }

    static func message(attachmentCount: Int, isShared: Bool, syncIsOn: Bool) -> String {
        var parts: [String] = []
        if attachmentCount == 1 { parts.append("Its attachment is deleted too.") }
        if attachmentCount > 1 { parts.append("Its \(attachmentCount) attachments are deleted too.") }
        if isShared { parts.append("It is removed from Connected.") }
        if syncIsOn { parts.append("It is deleted on your other devices.") }
        parts.append("This can’t be undone.")
        return parts.joined(separator: " ")
    }
}
