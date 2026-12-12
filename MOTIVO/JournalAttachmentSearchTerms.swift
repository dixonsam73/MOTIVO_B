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
//  A sketch nobody named is saved under the pad's own "Sketch", which the
//  pad itself treats as no title. That is not searched. Another PDF the
//  person called "Sketch" is: the name alone does not decide it, the file
//  does.
//

import Foundation

enum JournalAttachmentSearchTerms {

    static func term(kind: String?,
                     id: UUID?,
                     displayName: String?,
                     fileURL: String?,
                     audioTitles: [String: String],
                     videoTitles: [String: String],
                     isSketch: () -> Bool) -> String? {
        let kind = (kind ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        guard kind == "audio" || kind == "video" else {
            let name = (displayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if name.isEmpty { return nil }
            // Asked only for a PDF with exactly the pad's name, so a search
            // reads no other file.
            if kind == "pdf", name == ManuscriptPadView.defaultTitle, isSketch() { return nil }
            return name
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

    /// Whether the attachment's file on this device is a manuscript sketch.
    /// A file's answer never changes (an edited sketch is a new file), so it
    /// is worked out once per path; a file that is not here yet is asked
    /// about again.
    @MainActor
    static func isSketchFile(storedPath: String?) -> Bool {
        guard let url = AttachmentPathResolver.resolve(storedPath), url.isFileURL else { return false }
        if let known = sketchByPath[url.path] { return known }
        guard FileManager.default.fileExists(atPath: url.path) else { return false }
        let answer = ManuscriptSketchFile.carriesSketch(url)
        sketchByPath[url.path] = answer
        return answer
    }

    @MainActor private static var sketchByPath: [String: Bool] = [:]
}
