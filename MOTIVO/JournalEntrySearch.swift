import Foundation

enum JournalEntrySearch {
    static func matchesText(_ query: String, in session: Session, scope: FeedScope, viewerID: String?) -> Bool {
        if session.title?.localizedCaseInsensitiveContains(query) == true ||
            session.notes?.localizedCaseInsensitiveContains(query) == true {
            return true
        }
        guard scope == .mine else { return false }

        // A timed session stores its visible Description separately from its title.
        if SessionActivity.description(for: session).localizedCaseInsensitiveContains(query),
           !session.isThought {
            return true
        }
        return threadLabel(for: session, viewerID: viewerID)?.localizedCaseInsensitiveContains(query) == true
    }

    // The same local owner rule applies to typing, selecting and listing Threads.
    static func threadLabel(for session: Session, viewerID: String?) -> String? {
        if let viewerID {
            guard session.ownerUserID == viewerID else { return nil }
        } else {
            guard (session.ownerUserID ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        }
        return ContentViewJournalTintResolver.threadLabel(for: session)
    }
}
