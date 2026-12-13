//
//  JournalEmptyResult.swift
//  MOTIVO
//
//  The line shown when the journal or feed has content but nothing matches
//  (C-230). It names what was asked for (sessions, Thoughts, or both) and
//  what narrowed it (search, filters, or both).
//

import Foundation

enum JournalEmptyResult {

    static func message(content: ContentFilter, scope: FeedScope, hasSearch: Bool, hasFilters: Bool) -> String {
        let noun: String
        switch content {
        case .all: noun = (scope == .mine) ? "entries" : "posts"
        case .sessions: noun = "sessions"
        case .thoughts: noun = "Thoughts"
        }
        switch (hasSearch, hasFilters) {
        case (true, true): return "No \(noun) match your search and filters."
        case (true, false): return "No \(noun) match your search."
        case (false, true): return "No \(noun) match your filters."
        case (false, false): return "No \(noun) yet."
        }
    }
}
