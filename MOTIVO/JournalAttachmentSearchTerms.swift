//
//  JournalAttachmentSearchTerms.swift
//  MOTIVO
//
//  What the Journal's search can match in an entry's attachments: the name
//  the person sees on each one.
//
//  A recording's title is kept by its id in the local title stores, and
//  falls back to its file's name. A sketch, PDF or other file is named on
//  its record (`Attachment.displayName`); with no name of its own it offers
//  nothing, because its file's name is not something the person chose (a
//  sketch's is an id).
//

import Foundation

enum JournalAttachmentSearchTerms {

    static func term(kind: String?,
                     id: UUID?,
                     displayName: String?,
                     fileURL: String?,
                     audioTitles: [String: String],
                     videoTitles: [String: String]) -> String? {
        let kind = (kind ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        guard kind == "audio" || kind == "video" else {
            let name = (displayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return name.isEmpty ? nil : name
        }

        guard let id else { return nil }
        let titles = kind == "audio" ? audioTitles : videoTitles
        let persisted = (titles[id.uuidString] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !persisted.isEmpty { return persisted }

        guard let fileURL else { return nil }
        let parsed = URL(string: fileURL)
        let url = ((parsed?.scheme?.isEmpty == false) ? parsed : nil) ?? URL(fileURLWithPath: fileURL, isDirectory: false)
        let stem = url.deletingPathExtension().lastPathComponent.trimmingCharacters(in: .whitespacesAndNewlines)
        return stem.isEmpty ? nil : stem
    }
}
