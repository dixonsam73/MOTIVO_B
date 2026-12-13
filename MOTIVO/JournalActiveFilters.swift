//
//  JournalActiveFilters.swift
//  MOTIVO
//
//  The quiet line under the journal's search field that names the detailed
//  filters in force, in the order of their rows ("Cello · Thoughts ·
//  Favourites"). The search text is not a filter here: it is in view in
//  its own field and has its own clear button.
//

import Foundation

enum JournalActiveFilters {

    static let separator = " · "
    static let personLabel = "One person"

    static func labels(instrument: String?, activity: String?, thread: String?, ensemble: String?,
                       content: ContentFilter, favourites: Bool, person: Bool) -> [String] {
        var out: [String] = []
        for value in [instrument, activity, thread, ensemble] {
            let text = (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty { out.append(text) }
        }
        if content != .all { out.append(content.label) }
        if favourites { out.append("Favourites") }
        if person { out.append(personLabel) }
        return out
    }
}
