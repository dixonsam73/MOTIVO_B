#if DEBUG
import Foundation
import PencilKit
import CryptoKit

/// An original, one-based PDF page, independent of the score title, the
/// current container path and any pages selected for sharing. No library
/// index changes are needed. The Scores tree already participates in backup
/// and belongs to ScoreLibraryStore during a confirmed local reset.
struct ScoreInkStore: Sendable {
    struct Source: Equatable, Sendable {
        let file: UInt64
        let size: UInt64
        let modified: Date

        init?(_ url: URL) {
            guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
                  let file = attributes[.systemFileNumber] as? UInt64,
                  let size = attributes[.size] as? UInt64,
                  let modified = attributes[.modificationDate] as? Date else { return nil }
            self.file = file
            self.size = size
            self.modified = modified
        }
    }

    static func folder(for id: UUID, in scores: URL) -> URL {
        scores.appendingPathComponent("Ink", isDirectory: true)
            .appendingPathComponent(id.uuidString, isDirectory: true)
    }

    let directory: URL
    let source: Source
    let scoreID: UUID
    private static let io = NSLock()

    /// Hash the entire source off the UI thread, once per open. A replacement
    /// during the read must not bind the displayed pages to the new file.
    init?(scoreID: UUID, pdf: URL, source: Source?, scores: URL? = nil) {
        guard let source, let handle = try? FileHandle(forReadingFrom: pdf) else { return nil }
        defer { try? handle.close() }
        // Use the same SHA-256 as JournalAssetHash, without its stamp cache
        // or treating a failed / short read as the end of a complete PDF.
        var digest = SHA256()
        do {
            while let chunk = try handle.read(upToCount: 1 << 20), !chunk.isEmpty { digest.update(data: chunk) }
            guard try handle.offset() == source.size, Source(pdf) == source else { return nil }
        } catch { return nil }
        let hash = digest.finalize().map { String(format: "%02x", $0) }.joined()
        self.source = source
        self.scoreID = scoreID
        directory = Self.folder(for: scoreID, in: scores ?? pdf.deletingLastPathComponent())
            .appendingPathComponent(hash, isDirectory: true)
    }

    func file(page: Int) -> URL {
        directory.appendingPathComponent("\(page).drawing")
    }

    // PencilKit can return a valid, empty drawing for damaged bytes (seen
    // on iPadOS 26.4). Only an intentional erase may reopen as empty.
    struct Page: Codable {
        let data: Data
        let digest: Data
        let strokeCount: Int
        // Part of the same atomic write, even with sync off. Older local
        // drawings have no clock and lose a tie to an actual edit.
        let userModifiedAt: Date?

        init(_ drawing: PKDrawing, at date: Date) {
            userModifiedAt = date
            strokeCount = drawing.strokes.count
            data = (strokeCount == 0 ? PKDrawing() : drawing).dataRepresentation()
            digest = Data(SHA256.hash(data: data))
        }

        func drawing() throws -> PKDrawing {
            guard !data.isEmpty, Data(SHA256.hash(data: data)) == digest else {
                throw CocoaError(.fileReadCorruptFile)
            }
            let drawing = try PKDrawing(data: data)
            guard drawing.strokes.count == strokeCount else { throw CocoaError(.fileReadCorruptFile) }
            return drawing
        }
    }

    /// A missing file is a blank page. A file we cannot read or decode must
    /// never make a blank canvas that could overwrite the original strokes.
    func load(page: Int, recover: Bool = true) throws -> PKDrawing? {
        try Self.read(file(page: page), recover: recover)?.drawing
    }

    struct Version {
        let bytes: Data
        let page: Page
        let drawing: PKDrawing
        var hash: String { SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined() }

        init(_ bytes: Data) throws {
            self.bytes = bytes
            page = try PropertyListDecoder().decode(Page.self, from: bytes)
            drawing = try page.drawing()
        }
    }

    static func read(_ target: URL, recover: Bool = true) throws -> Version? {
        try io.withLock {
            let pending = target.appendingPathExtension("pending")
            if let version = try readIfPresent(pending) {
                if recover { try? promote(pending, to: target) }
                return version
            }
            return try readIfPresent(target)
        }
    }

    private static func readIfPresent(_ url: URL) throws -> Version? {
        do { return try Version(Data(contentsOf: url)) }
        catch CocoaError.fileReadNoSuchFile { return nil }
    }

    func save(_ drawing: PKDrawing, page: Int, at date: Date = Date()) throws {
        let data = try PropertyListEncoder().encode(Page(drawing, at: date))
        try Self.write(Version(data), to: file(page: page))
        Task { @MainActor in JournalScoreMirror.changed(.library) }
    }

    /// Import the exact same bytes and clock without firing the local edit hook.
    static func write(_ version: Version, to target: URL) throws {
        let directory = target.deletingLastPathComponent()
        let manager = FileManager.default
        if !manager.fileExists(atPath: directory.path) {
            try manager.createDirectory(at: directory, withIntermediateDirectories: true)
            var folder = directory
            for _ in 0..<4 { // PDF hash, score UUID, Ink, Scores
                BackupPolicy.include(folder)
                folder.deleteLastPathComponent()
            }
        }
        // An erasure is a real change. Store an explicit empty drawing so
        // recovery after an interruption can't bring the old strokes back.
        let pending = target.appendingPathExtension("pending")
        try io.withLock {
            try version.bytes.write(to: pending, options: .atomic)
            BackupPolicy.include(pending)
            try promote(pending, to: target)
        }
    }

    /// Same directory, one rename. Never unlink the last good copy first.
    private static func promote(_ pending: URL, to target: URL) throws {
        guard rename(pending.path, target.path) == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
    }
}
#endif
