//
//  ConnectedSharePreflight.swift
//  MOTIVO
//
//  PHASE 5 · UNIT 1 — THE PRE-QUEUE DECISION.
//
//  **IT OPERATES ONLY ON EXPLICITLY SHARE-ENABLED ATTACHMENTS.** Attachments are
//  default-private and the member turns the private-eye off per attachment. A
//  private 500 MB video is irrelevant to Connected: it is never inspected, never
//  warned about, and never blocks a post.
//
//  **SIZE IS ARITHMETIC, NOT TRANSCODING.** Measured, 10 minutes of WAV takes
//  ~7 s to convert on a Mac and more on a device — so transcoding here would make
//  the member wait at Save. Instead the derivative's size is PREDICTED from
//  duration and the conversion happens later in the queue flush.
//
//  **THE PREDICTION IS AN OPTIMISATION, NEVER A SUBSTITUTE FOR VALIDATION.** The
//  real derivative is still checked against the real ceiling before upload.
//
//  **A VIDEO IS JUDGED BY ITS LENGTH (C-75).** Connected carries a prepared
//  copy at a fixed rate, so the original's size says nothing: a 41 second 4K
//  clip of 181 MB makes a 25 MB copy. Over `VideoShareCopy.maximumSeconds`
//  the member is asked here. The length is read from the file's own header,
//  not by opening it as media, so Save stays synchronous. The copy itself is
//  made, checked and measured at upload.
//
//  **C-73 TYPE 1 — PREPARABILITY.** An attachment that can NEVER be prepared for
//  upload must not be queued into a publish that can never succeed. A PDF is
//  checked with the SAME renderer and page the upload uses, so the verdicts
//  agree; audio that needs a derivative must at least open in `AVAudioPlayer`
//  — the best cheap signal, NOT exact parity with the flush-time converter (a
//  file that opens but still fails to convert remains a retry). Either failure
//  goes through the existing omission consent.
//
//  Pure and view-free so the decision can be tested directly.
//

import Foundation
import AVFoundation
#if canImport(UIKit)
import UIKit
#endif

enum ConnectedSharePreflight {

    struct Candidate {
        let id: UUID
        let format: MediaFormat?
        let localBytes: Int
        /// Known for audio and video; `nil` when it does not apply.
        let durationSeconds: Double?
        /// C-73: false when the attachment can never be prepared for upload.
        let preparable: Bool
        /// C-241: false for a PDF. A post carries a picture of one page, not
        /// the PDF, so the PDF's own size says nothing about the upload. The
        /// picture is still measured against the limit when it is uploaded.
        let uploadsOwnFile: Bool

        init(id: UUID, format: MediaFormat?, localBytes: Int, durationSeconds: Double? = nil,
             preparable: Bool = true, uploadsOwnFile: Bool = true) {
            self.id = id; self.format = format
            self.localBytes = localBytes; self.durationSeconds = durationSeconds
            self.preparable = preparable
            self.uploadsOwnFile = uploadsOwnFile
        }
    }

    enum Verdict: Equatable {
        /// Publishes as-is or via a derivative predicted to fit.
        case canShare
        /// Nothing Études can do automatically: the member must be asked.
        case needsConsent
    }

    /// The decision for ONE explicitly share-enabled attachment.
    static func verdict(for c: Candidate, limitBytes: Int) -> Verdict {
        refusal(for: c, limitBytes: limitBytes) == nil ? .canShare : .needsConsent
    }

    /// Why ONE explicitly share-enabled attachment cannot go, or nil when it
    /// can. The reason is the test that was actually applied, so what the
    /// member is told matches what refused it (C-241).
    static func refusal(for c: Candidate, limitBytes: Int) -> ShareRefusal? {
        // C-73: an attachment that can never be prepared would fail on every
        // flush forever. Ask now, through the same consent as oversize.
        guard c.preparable else { return .unreadable }
        guard c.uploadsOwnFile else { return nil }

        // Policy A: deliberate audio always publishes as an M4A/AAC derivative,
        // so the LOCAL size is irrelevant — a 200 MB WAV is not rejected for
        // being 200 MB. Only the predicted derivative decides.
        if let format = c.format, format.needsConnectedAudioDerivative {
            guard let seconds = c.durationSeconds, seconds > 0 else {
                // Duration unknown: fall back to the local size rather than
                // guessing that a derivative will fit.
                return c.localBytes <= limitBytes ? nil : .tooLarge(bytes: c.localBytes)
            }
            return ConnectedAudioDerivative.predictedBytes(durationSeconds: seconds) <= limitBytes
                ? nil : .tooLong(seconds: seconds)
        }

        // C-75: a video publishes as a prepared copy, so only its length
        // decides. Unknown length: the copy made at upload is the judge.
        if c.format?.kind == .video {
            guard let seconds = c.durationSeconds, seconds > 0 else { return nil }
            return VideoShareCopy.fitsConnected(seconds: seconds) ? nil : .tooLong(seconds: seconds)
        }

        // Everything else publishes from the local file, so its own size decides.
        return c.localBytes <= limitBytes ? nil : .tooLarge(bytes: c.localBytes)
    }

    /// The length a video file states for itself (its `mvhd` box), read from
    /// the header without opening the file as media. nil when it is not
    /// there to read.
    static func videoSeconds(in data: Data) -> Double? {
        func number(_ at: Int, _ bytes: Int) -> UInt64? {
            guard at >= 0, at + bytes <= data.count else { return nil }
            let from = data.startIndex + at
            return data[from..<(from + bytes)].reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
        }
        /// The body of the first box called `name` among those in [from, to).
        func box(_ name: String, from: Int, to: Int) -> Range<Int>? {
            let wanted = name.utf8.reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
            var at = from
            while at + 8 <= to {
                guard var size = number(at, 4), let kind = number(at + 4, 4) else { return nil }
                var header = 8
                if size == 1 {
                    guard let large = number(at + 8, 8) else { return nil }
                    size = large; header = 16
                } else if size == 0 {
                    size = UInt64(to - at)
                }
                guard size >= UInt64(header), size <= UInt64(to - at) else { return nil }
                if kind == wanted { return (at + header)..<(at + Int(size)) }
                at += Int(size)
            }
            return nil
        }
        guard let moov = box("moov", from: 0, to: data.count),
              let mvhd = box("mvhd", from: moov.lowerBound, to: moov.upperBound),
              let version = number(mvhd.lowerBound, 1) else { return nil }
        // Version 1 holds its dates and its length in 8 bytes, version 0 in 4.
        let wide = version == 1
        guard let scale = number(mvhd.lowerBound + (wide ? 20 : 12), 4),
              let length = number(mvhd.lowerBound + (wide ? 24 : 16), wide ? 8 : 4),
              scale > 0, length > 0, wide || length != UInt64(UInt32.max) else { return nil }
        return Double(length) / Double(scale)
    }

    /// Every attachment that cannot be shared automatically.
    static func requiringConsent(_ candidates: [Candidate], limitBytes: Int) -> [Candidate] {
        candidates.filter { verdict(for: $0, limitBytes: limitBytes) == .needsConsent }
    }

    /// Restrained copy: one alert however many attachments are involved, and no
    /// attachment-management surface.
    static func consentMessage(count: Int) -> String {
        count == 1
            ? "This attachment can’t be included in this Connected post. It will remain in your Journal."
            : "\(count) attachments can’t be included in this Connected post. They will remain in your Journal."
    }

    /// CAUSE-NEUTRAL (C-73): the same dialog now covers attachments that cannot be
    /// prepared as well as oversized ones, so it names no reason. It used to read
    /// "Attachment too large to share", which would be false for a PDF with no
    /// renderable page.
    static func consentTitle(count: Int) -> String {
        count == 1 ? "Attachment can’t be shared" : "Attachments can’t be shared"
    }

    /// Builds a candidate from a STAGED attachment.
    ///
    /// **Shared by BOTH publish call sites**, so the two views ask the same
    /// question of the same data rather than growing two consent models.
    /// Duration comes from `AVAudioPlayer`, which reads it cheaply and
    /// synchronously — the decision must not make Save async.
    static func candidate(forStaged id: UUID,
                          data: Data,
                          kind: AttachmentKind,
                          sourceFormat: MediaFormat?) -> Candidate {
        var seconds: Double?
        var preparable = true
        switch kind {
        case .audio:
            let player = try? AVAudioPlayer(data: data)
            seconds = player?.duration
            if (sourceFormat ?? .m4a).needsConnectedAudioDerivative { preparable = (player != nil) }
        case .pdf:
            #if canImport(UIKit)
            preparable = AttachmentStore.generatePDFThumbnail(
                data: data,
                cacheKey: "preflight-\(id.uuidString)",
                page: PDFSelectedPagesStore.pages(for: id)?.first) != nil
            #endif
        case .video:
            seconds = videoSeconds(in: data)
        case .image, .file:
            break
        }
        // C-241: the upload converts every audio file by its extension, and an
        // Études recording (no source format) is saved as .m4a. Judged without
        // a format it was measured by its own size, so a long recording passed
        // here and then could never upload. C-75: the same for a video.
        let format = sourceFormat ?? (kind == .audio ? .m4a : kind == .video ? .mov : nil)
        return Candidate(id: id, format: format, localBytes: data.count,
                         durationSeconds: seconds, preparable: preparable, uploadsOwnFile: kind != .pdf)
    }

    /// Builds a candidate from a PERSISTED attachment — the same rules as
    /// `candidate(forStaged:)`, read from the file. C-73: this used to be built
    /// inline in `AddEditSessionView`, a second copy of the rules.
    static func candidate(forPersisted id: UUID, url: URL) -> Candidate {
        let bytes = Int((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize)
                        ?? (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.intValue
                        ?? 0)
        let format = MediaFormat.from(url: url)
        var seconds: Double?
        var preparable = true
        switch format?.kind {
        case .audio?:
            let player = try? AVAudioPlayer(contentsOf: url)
            seconds = player?.duration
            if format?.needsConnectedAudioDerivative == true { preparable = (player != nil) }
        case .pdf?:
            #if canImport(UIKit)
            preparable = AttachmentStore.generatePDFThumbnail(
                url: url,
                page: PDFSelectedPagesStore.pages(for: id)?.first) != nil
            #endif
        case .video?:
            // Mapped, not read: only the header's few bytes are touched.
            seconds = (try? Data(contentsOf: url, options: .alwaysMapped)).flatMap(videoSeconds)
        default:
            break
        }
        return Candidate(id: id, format: format, localBytes: bytes,
                         durationSeconds: seconds, preparable: preparable, uploadsOwnFile: format?.kind != .pdf)
    }

    /// C-82 — THE ONE PLACE A CONSENT LIST CROSSES FROM STAGED IDS TO SAVED IDS.
    ///
    /// The member consents against the id the dialog saw. For a newly added
    /// attachment that is its STAGED id, and saving mints a new one
    /// (`AttachmentStore.addAttachment`) — while the flush matches saved ids.
    /// So each editor's commit returns staged → saved for the attachments it
    /// created, and the consent goes through here before it is queued.
    ///
    /// An id not in the map passes unchanged: that is an attachment saved
    /// before this edit, whose consent already names its saved id.
    static func persistedOmissions(_ omissions: [UUID], stagedToFinal: [UUID: UUID]) -> [UUID]? {
        guard !omissions.isEmpty else { return nil }
        return omissions.map { id in
            if let saved = stagedToFinal[id] {
                BackendLogger.notice("Consent omission • staged=\(id.uuidString) → saved=\(saved.uuidString)")
                return saved
            }
            BackendLogger.notice("Consent omission • saved=\(id.uuidString) unchanged")
            return id
        }
    }
}
