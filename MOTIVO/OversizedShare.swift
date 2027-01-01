//
//  OversizedShare.swift
//  MOTIVO
//
//  C-241: an attachment that cannot go into a shared post, or to a person,
//  is named, with its picture, why it was refused, and what can be done:
//  trim it, send it another way, or share without it. The limit itself is
//  unchanged.
//
//  C-75: a video in a shared post goes as a prepared copy and is judged by
//  its length. One that is too long is asked for as a highlight.
//
//  The wording is here, apart from the views, so it can be tested.
//

import SwiftUI
import AVFoundation
import PDFKit
#if canImport(UIKit)
import UIKit
#endif

/// The one limit on a file sent to Connected storage: 50 MiB, the same
/// figure as the `attachments` bucket's own (B-45).
enum ConnectedUploadLimit {
    static let bytes: Int64 = 50 * 1024 * 1024
}

/// Why an attachment cannot be shared: the test that actually refused it.
enum ShareRefusal: Equatable {
    /// The file that would be uploaded is over the limit.
    case tooLarge(bytes: Int)
    /// Audio and video for a post are converted first. The audio copy is
    /// estimated from the length, and a video has a longest length
    /// (`VideoShareCopy.maximumSeconds`); this one is too long.
    case tooLong(seconds: Double)
    /// It cannot be read or converted at all. Not a size failure.
    case unreadable

    var isSize: Bool { self != .unreadable }
}

struct OversizedShareItem: Identifiable, Equatable {
    let id: UUID
    let kind: AttachmentKind
    /// The member's name for it, or empty.
    let name: String
    let refusal: ShareRefusal
    /// The file on this device, for the picture, Trim and Share Outside Études.
    let fileURL: URL?

    var canTrim: Bool { fileURL != nil && refusal.isSize && (kind == .audio || kind == .video) }

    /// A video refused only for its length (C-75).
    var isLongVideo: Bool {
        if kind == .video, case .tooLong = refusal { return true }
        return false
    }

    /// The item with its file as it is at the moment of use (C-324). An
    /// unsaved attachment's file is a disposable temporary copy, which the
    /// timer clears whenever the app goes inactive; the editor makes it
    /// again on request. Nil from the editor leaves the item as listed.
    func withCurrentFile(_ currentFile: ((OversizedShareItem) -> URL?)?) -> OversizedShareItem {
        guard let url = currentFile?(self) else { return self }
        return OversizedShareItem(id: id, kind: kind, name: name, refusal: refusal, fileURL: url)
    }
}

enum OversizedShareCopy {

    static let trimNote = "Share the trimmed copy. Keep the original private."
    static let trimSave = "Save Trimmed Copy"
    static let trimmedSuffix = " (trimmed)"

    static let shareOutside = "Share Outside Études"
    static let highlightTitle = "Share a highlight"
    static let highlightNote = "Connected is for short clips. Aim for a minute or less: a favourite moment, a useful exercise or something you’d like feedback on."
    static let fullLengthNote = "To share the full recording, use Share Outside Études."

    /// Said when the file for another app could not be made.
    static func couldNotPrepare(_ kind: AttachmentKind) -> String {
        kind == .image ? (PhotoShareCopy.Failure.unreadable.errorDescription ?? "") : "This couldn’t be prepared for sharing."
    }

    static let preparingVideo = "Preparing video…"

    /// Said when a video's copy for another app could not be made; nil
    /// when the person cancelled it.
    static func outsideVideoError(_ error: Error) -> String? {
        if error is CancellationError { return nil }
        switch error as? VideoShareCopy.Failure {
        case .interrupted: return "Preparing the video was interrupted. Keep Études open and try again."
        case .storageFull: return "There isn’t enough storage to prepare this video."
        default: return "This video couldn’t be prepared for sharing."
        }
    }

    /// "Too large to share" only when every item is a size failure.
    static func title(_ refusals: [ShareRefusal]) -> String {
        refusals.allSatisfy(\.isSize) ? "Too large to share" : "Can’t be shared"
    }

    /// "Share a highlight" when the only thing refused is the length of a video.
    static func title(for items: [OversizedShareItem]) -> String {
        !items.isEmpty && items.allSatisfy(\.isLongVideo) ? highlightTitle : title(items.map(\.refusal))
    }

    /// The line under the title, when a video is too long.
    static func note(for items: [OversizedShareItem]) -> String? {
        items.contains(where: \.isLongVideo) ? highlightNote : nil
    }

    static func foot(count: Int) -> String {
        count == 1 ? "This will stay in your journal." : "These will stay in your journal."
    }

    static func foot(for items: [OversizedShareItem]) -> String {
        items.contains(where: \.isLongVideo) ? foot(count: items.count) + " " + fullLengthNote : foot(count: items.count)
    }

    static func shareWithout(count: Int) -> String {
        count == 1 ? "Share Without It" : "Share Without These"
    }

    static func kindLabel(_ kind: AttachmentKind) -> String {
        switch kind {
        case .video: return "Video"
        case .audio: return "Audio"
        case .image: return "Photo"
        case .pdf: return "PDF"
        case .file: return "File"
        }
    }

    /// The row's name: the member's own, or the kind when it has none.
    static func displayName(_ item: OversizedShareItem) -> String {
        let name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? kindLabel(item.kind) : name
    }

    /// The name its file leaves for another app under. The row may show a
    /// recording's automatic date title; its file does not carry it (C-326).
    static func nameForOthers(_ item: OversizedShareItem) -> String {
        [.audio, .video].contains(item.kind)
            ? RecordingAutoTitles.nameForOthers(item.name, generic: genericNameForOthers(item.kind)) : displayName(item)
    }

    /// What a file with no usable name of its own leaves as.
    static func genericNameForOthers(_ kind: AttachmentKind) -> String {
        kind == .audio ? "Recording" : kindLabel(kind)
    }

    // MARK: Sizes

    /// iOS counts 1,000,000 bytes to the MB (Files, Photos), so the limit of
    /// 52,428,800 bytes reads "52 MB". The limit is rounded down and a
    /// refused file up, and within a megabyte of each other both show one
    /// decimal, so the row never reads "52 MB · limit 52 MB".
    static func sizeAndLimit(bytes: Int, limitBytes: Int) -> (size: String, limit: String) {
        let size = Double(bytes) / 1_000_000, limit = Double(limitBytes) / 1_000_000
        if size.rounded() > limit.rounded(.down) && size - limit >= 0.5 {
            return (megabytes(size.rounded(), decimals: 0), megabytes(limit.rounded(.down), decimals: 0))
        }
        return (megabytes((size * 10).rounded(.up) / 10, decimals: 1),
                megabytes((limit * 10).rounded(.down) / 10, decimals: 1))
    }

    private static func megabytes(_ value: Double, decimals: Int) -> String {
        if value >= 1000 { return String(format: "%.1f GB", value / 1000) }
        return String(format: "%.\(decimals)f MB", value)
    }

    /// A length in whole minutes: a refused recording rounded up, the limit
    /// rounded down, so the two cannot read the same.
    static func minutes(_ seconds: Double, roundingUp: Bool) -> String {
        let m = Int((seconds / 60).rounded(roundingUp ? .up : .down))
        if m >= 60 { return m % 60 == 0 ? "\(m / 60) h" : "\(m / 60) h \(m % 60) min" }
        return "\(max(m, 1)) min"
    }

    static func clock(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
                         : String(format: "%d:%02d", s / 60, s % 60)
    }

    /// What refused it, with the limit that applied: "212 MB · limit 52 MB",
    /// "48 min · limit about 24 min", or that it could not be read.
    static func detail(_ refusal: ShareRefusal, kind: AttachmentKind, limitBytes: Int) -> String {
        switch refusal {
        case .tooLarge(let bytes):
            let pair = sizeAndLimit(bytes: bytes, limitBytes: limitBytes)
            return "\(pair.size) · limit \(pair.limit)"
        case .tooLong(let seconds) where kind == .video:
            return "\(clock(seconds)) · limit \(clock(VideoShareCopy.maximumSeconds))"
        case .tooLong(let seconds):
            let longest = ConnectedAudioDerivative.maxPredictedDurationSeconds(limitBytes: limitBytes)
            return "\(minutes(seconds, roundingUp: true)) · limit about \(minutes(longest, roundingUp: false))"
        case .unreadable:
            return kind == .pdf ? "No page could be read" : "Couldn’t be read"
        }
    }

    /// The line under the name. A video's length is added when known. One
    /// with no name is already called by its kind, which is not repeated.
    static func meta(_ item: OversizedShareItem, limitBytes: Int, videoSeconds: Double? = nil) -> String {
        var parts = displayName(item) == kindLabel(item.kind) ? [] : [kindLabel(item.kind)]
        // A video refused for its length already says how long it is.
        if item.kind == .video, let videoSeconds, videoSeconds > 0, item.refusal.isSize, !item.isLongVideo {
            parts.append(clock(videoSeconds))
        }
        parts.append(detail(item.refusal, kind: item.kind, limitBytes: limitBytes))
        return parts.joined(separator: " · ")
    }

    // MARK: Later, at upload

    static let laterTitle = "Too large to share"

    /// Names each attachment an upload refused. One with no name is called
    /// by its kind ("A video").
    static func laterNotice(names: [String], kinds: [String]) -> String {
        let labels: [String] = names.indices.map { i in
            let name = names[i].trimmingCharacters(in: .whitespacesAndNewlines)
            if !name.isEmpty { return "“\(name)”" }
            switch (i < kinds.count ? kinds[i] : "").lowercased() {
            case "video": return "a video"
            case "audio": return "a recording"
            case "image": return "a photo"
            default: return "an attachment"
            }
        }
        guard let last = labels.last else { return "An attachment wasn’t shared. It’s still in your journal." }
        var list = labels.count == 1 ? last : labels.dropLast().joined(separator: ", ") + " and " + last
        list = list.prefix(1).uppercased() + list.dropFirst()
        return labels.count == 1 ? "\(list) wasn’t shared. It’s still in your journal."
                                 : "\(list) weren’t shared. They’re still in your journal."
    }
}

// MARK: - The list

/// The list of refused attachments. Publishing shows Trim and Share Outside
/// Études on each row with "Share Without It" beneath; sending one
/// attachment to a person shows the same row with its actions as buttons,
/// and so does publishing when the one thing refused is a long video,
/// where Trim is the first thing to offer.
struct OversizedShareList: View {
    let items: [OversizedShareItem]
    let limitBytes: Int
    /// "Share Without It" / "… These"; nil when there is nothing to share without.
    var onShareWithout: (() -> Void)? = nil
    var onTrim: ((OversizedShareItem) -> Void)? = nil
    let onShareVia: (OversizedShareItem) -> Void
    let onCancel: () -> Void

    private var stacked: Bool { onShareWithout == nil || (items.count == 1 && items[0].isLongVideo) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(OversizedShareCopy.title(for: items))
                    .font(.title3.weight(.semibold))
                    .padding(.bottom, Theme.Spacing.m)
                    .accessibilityAddTraits(.isHeader)
                if let note = OversizedShareCopy.note(for: items) {
                    Text(note)
                        .font(.subheadline)
                        .foregroundStyle(Theme.Colors.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.bottom, Theme.Spacing.m)
                }

                ForEach(items) { item in
                    Divider()
                    OversizedShareRow(item: item, limitBytes: limitBytes,
                                      onTrim: stacked || !item.canTrim ? nil : onTrim.map { trim in { trim(item) } },
                                      onShareVia: stacked || item.fileURL == nil ? nil : { onShareVia(item) })
                }
                Divider()

                Text(OversizedShareCopy.foot(for: items))
                    .font(.footnote)
                    .foregroundStyle(Theme.Colors.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, Theme.Spacing.m)

                if stacked, let item = items.first {
                    if item.canTrim, let onTrim {
                        bigButton("Trim", primary: true) { onTrim(item) }
                    }
                    if item.fileURL != nil {
                        bigButton(OversizedShareCopy.shareOutside, primary: false) { onShareVia(item) }
                    }
                    if let onShareWithout {
                        bigButton(OversizedShareCopy.shareWithout(count: 1), primary: false, action: onShareWithout)
                    }
                } else if let onShareWithout {
                    bigButton(OversizedShareCopy.shareWithout(count: items.count), primary: true, action: onShareWithout)
                }
                bigButton("Cancel", primary: false, action: onCancel)
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.top, Theme.Spacing.l)
            .padding(.bottom, Theme.Spacing.m)
        }
        .accessibilityIdentifier("sheet.oversizedShare")
    }

    private func bigButton(_ title: String, primary: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.body.weight(.semibold))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 28)
                .padding(.vertical, 10)
                .padding(.horizontal, Theme.Spacing.m)
                .foregroundStyle(primary ? Color.white : Color.primary)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(primary ? Theme.Colors.accent : Color.primary.opacity(0.06)))
        }
        .buttonStyle(.plain)
        .padding(.top, Theme.Spacing.s)
    }
}

private struct OversizedShareRow: View {
    let item: OversizedShareItem
    let limitBytes: Int
    let onTrim: (() -> Void)?
    let onShareVia: (() -> Void)?

    @State private var videoSeconds: Double?

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.m) {
            OversizedShareThumb(item: item)
            VStack(alignment: .leading, spacing: 2) {
                Text(OversizedShareCopy.displayName(item))
                    .font(.body.weight(.semibold))
                Text(OversizedShareCopy.meta(item, limitBytes: limitBytes, videoSeconds: videoSeconds))
                    .font(.footnote)
                    .foregroundStyle(Theme.Colors.secondaryText)
                if onTrim != nil || onShareVia != nil {
                    HStack(spacing: Theme.Spacing.l) {
                        if let onTrim { Button("Trim", action: onTrim) }
                        if let onShareVia { Button(OversizedShareCopy.shareOutside, action: onShareVia) }
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.Colors.accent)
                    .buttonStyle(.plain)
                    .padding(.top, 6)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.vertical, Theme.Spacing.m)
        .task(id: item.id) {
            guard item.kind == .video, let url = item.fileURL else { return }
            if let duration = try? await AVURLAsset(url: url).load(.duration) { videoSeconds = duration.seconds }
        }
    }
}

private struct OversizedShareThumb: View {
    let item: OversizedShareItem
    #if canImport(UIKit)
    @State private var image: UIImage?
    #endif

    private var symbol: String {
        switch item.kind {
        case .video: return "play.fill"
        case .audio: return "waveform"
        case .image: return "photo"
        case .pdf: return "doc.richtext"
        case .file: return "doc"
        }
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.08))
            #if canImport(UIKit)
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            }
            #endif
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(hasPicture ? Color.white : Theme.Colors.secondaryText)
                .shadow(radius: hasPicture ? 2 : 0)
                .opacity(hasPicture && item.kind == .image ? 0 : 1)
        }
        .frame(width: 52, height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityHidden(true)
        #if canImport(UIKit)
        .task(id: item.id) { image = await Self.picture(for: item) }
        #endif
    }

    private var hasPicture: Bool {
        #if canImport(UIKit)
        return image != nil
        #else
        return false
        #endif
    }

    #if canImport(UIKit)
    private static func picture(for item: OversizedShareItem) async -> UIImage? {
        guard let url = item.fileURL else { return nil }
        switch item.kind {
        case .image:
            return await Task.detached(priority: .utility) {
                let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                                kCGImageSourceThumbnailMaxPixelSize: 208,
                                                kCGImageSourceCreateThumbnailWithTransform: true]
                guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                      let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
                return UIImage(cgImage: cg)
            }.value
        case .video:
            let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: 208, height: 208)
            guard let cg = try? await generator.image(at: .zero).image else { return nil }
            return UIImage(cgImage: cg)
        case .audio, .pdf, .file:
            return nil
        }
    }
    #endif
}

// MARK: - Publishing: the sheet an editor presents

/// The too-large sheet for a shared entry, with its own trimmer and share
/// sheet, so an editor adds one view and no modifiers of its own.
struct OversizedPublishSheet: View {
    let items: [OversizedShareItem]
    let limitBytes: Int
    /// The trimmer saved a shorter copy of `item` at the URL.
    let onTrimmed: (OversizedShareItem, URL, AttachmentKind) -> Void
    let onShareWithout: () -> Void
    let onCancel: () -> Void
    /// The attachment's file now, made again if it has been cleared.
    var currentFile: ((OversizedShareItem) -> URL?)? = nil

    @State private var trimming: OversizedShareItem?
    @State private var sharingVia: OversizedShareVia?
    /// Said when the file for another app could not be made.
    @State private var shareViaError: String?
    /// A video's copy for another app, while it is being made.
    @State private var preparingVideo: Task<Void, Never>?

    var body: some View {
        OversizedShareList(items: items, limitBytes: limitBytes,
                           onShareWithout: onShareWithout,
                           onTrim: { trimming = $0.withCurrentFile(currentFile) },
                           onShareVia: { chosen in
                               let item = chosen.withCurrentFile(currentFile)
                               // C-75 step 6: a video leaves as a copy made for another app.
                               if item.kind == .video, let source = item.fileURL {
                                   preparingVideo = Task {
                                       do {
                                           sharingVia = OversizedShareVia(url: try await OutsideVideoShare.file(
                                               for: source, name: OversizedShareCopy.nameForOthers(item)))
                                       } catch {
                                           shareViaError = OversizedShareCopy.outsideVideoError(error)
                                       }
                                       preparingVideo = nil
                                   }
                                   return
                               }
                               sharingVia = OversizedShareVia(item: item)
                               if sharingVia == nil { shareViaError = OversizedShareCopy.couldNotPrepare(item.kind) }
                           },
                           onCancel: onCancel)
            .overlay {
                if preparingVideo != nil {
                    PreparingVideoOverlay { preparingVideo?.cancel(); preparingVideo = nil }
                }
            }
            .interactiveDismissDisabled(preparingVideo != nil)
            .onDisappear { preparingVideo?.cancel() }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .alert(shareViaError ?? "", isPresented: Binding(get: { shareViaError != nil },
                                                             set: { if !$0 { shareViaError = nil } })) {
                Button("OK", role: .cancel) {}
            }
            .fullScreenCover(item: $trimming) { item in
                if let url = item.fileURL {
                    MediaTrimView(assetURL: url,
                                  mediaType: item.kind == .audio ? .audio : .video,
                                  onCancel: { trimming = nil },
                                  onSaveAsNewAttachment: { newURL, _ in
                                      trimming = nil
                                      onTrimmed(item, newURL, item.kind)
                                  },
                                  onReplaceAttachment: { _, _, _ in },
                                  copyOnly: true,
                                  copyNote: OversizedShareCopy.trimNote)
                }
            }
            #if canImport(UIKit)
            .sheet(item: $sharingVia) { via in
                NativeActivityView(activityItems: [via.url])
            }
            #endif
    }
}

/// The file handed to the system share sheet, under the member's name for
/// it where it has one. A link, not a second copy of a large file; if the
/// link cannot be made the file goes under its own name.
struct OversizedShareVia: Identifiable {
    let id = UUID()
    let url: URL

    /// A file already made for another app.
    init(url: URL) { self.url = url }

    init?(item: OversizedShareItem) {
        // A photo leaves as its cleaned copy, and a sketch without its
        // drawing; if that cannot be made, nothing leaves.
        guard let original = item.fileURL,
              let source = try? ManuscriptSketchFile.urlForAnotherPerson(original) else { return nil }
        let name = OversizedShareCopy.nameForOthers(item)
        if RecordingAutoTitles.fileNameMustNotLeave(source) {
            // Called by its id or by the date it was recorded: it leaves
            // under another name or not at all (C-326).
            guard let renamed = try? Self.renamed(
                source, as: name, generic: OversizedShareCopy.genericNameForOthers(item.kind)) else { return nil }
            url = renamed
        } else {
            url = Self.named(source, as: name)
        }
    }

    /// What leaves for another app when sending to a person. From the
    /// too-large card it is the file that was made and measured for
    /// sending, so pages the person did not choose never go. Otherwise the
    /// whole attachment, and a manuscript sketch without its editable
    /// drawing.
    static func fileForOutsideShare(original: URL, measured: URL?) throws -> URL {
        if let measured { return measured }
        return try ManuscriptSketchFile.urlForAnotherPerson(original)
    }

    enum ExcerptError: Error { case wrongPages }

    /// C-272: the same, for a score with only some pages chosen. The file
    /// holds exactly those pages, in page order, or this throws; the whole
    /// score is never the fallback.
    static func fileForOutsideShare(original: URL, selectedPages: [Int]?, measured: URL?,
                                    scoreTitle: String) throws -> URL {
        guard let selectedPages, !selectedPages.isEmpty else {
            return try fileForOutsideShare(original: original, measured: measured)
        }
        let chosen = Set(selectedPages)
        let excerpt = try measured ?? ManuscriptSketchFile.urlForAnotherPerson(
            PDFSubsetExporter.export(from: original, selectedPages: selectedPages))
        guard excerpt.standardizedFileURL != original.standardizedFileURL,
              chosen.allSatisfy({ $0 > 0 }),
              PDFDocument(url: excerpt)?.pageCount == chosen.count else { throw ExcerptError.wrongPages }
        let name = ScoreShareName.filename(title: scoreTitle, selectedPages: selectedPages)
        return try exportLink(excerpt, filename: name, allowCopy: true)
    }

    /// `name` with nothing a file name cannot hold.
    static func safe(_ name: String) -> String {
        name.components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>\n")).joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// `source` under `name` where that can be done, else `source` as it
    /// is. Only for a file whose own name may leave.
    static func named(_ source: URL, as name: String) -> URL {
        let safe = safe(name)
        guard !safe.isEmpty else { return source }
        let filename = source.pathExtension.isEmpty ? safe : safe + "." + source.pathExtension
        return (try? exportLink(source, filename: filename, allowCopy: false)) ?? source
    }

    /// C-326: a file whose own name must not leave could not be given
    /// another, so it does not leave.
    struct CouldNotRename: Error {}

    /// `source` under `name`, or under `generic` where `name` holds
    /// nothing a file name can (a recording renamed "?") or is itself an
    /// automatic date title. For a file whose own name must not leave
    /// Études: `source` itself is never the answer. It throws if neither
    /// a link nor a copy can be made.
    static func renamed(_ source: URL, as name: String, generic: String) throws -> URL {
        var stem = safe(name)
        if stem.isEmpty || RecordingAutoTitles.isAutomatic(stem) { stem = safe(generic) }
        guard !stem.isEmpty else { throw CouldNotRename() }
        let filename = source.pathExtension.isEmpty ? stem : stem + "." + source.pathExtension
        do {
            return try exportLink(source, filename: filename, allowCopy: true)
        } catch {
            throw CouldNotRename()
        }
    }

    private static func exportLink(_ source: URL, filename: String, allowCopy: Bool) throws -> URL {
        let fm = FileManager.default
        let folder = ShareTemporaries.newFolder()
        let target = folder.appendingPathComponent(filename)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        do {
            try fm.linkItem(at: source, to: target)
        } catch {
            guard allowCopy else { throw error }
            // A validated excerpt, or a file that must not leave under
            // its own name (C-326).
            try fm.copyItem(at: source, to: target)
        }
        return target
    }
}

// MARK: - What is made on the way out, and clearing it

/// The folders made in the temporary directory for a file on its way to
/// another person or app: `ShareVia-<id>` (a named link, or a video's copy
/// for another app) and `share-<id>` (a photo's copy, a sketch's clean
/// copy). Nothing in them is the journal's own: each is a copy or a link.
enum ShareTemporaries {
    static func newFolder(in directory: URL = FileManager.default.temporaryDirectory) -> URL {
        directory.appendingPathComponent("ShareVia-\(UUID().uuidString)", isDirectory: true)
    }

    /// Exactly the two names above: nothing else in the directory is ours
    /// to remove, and a copy being made for Connected sits beside them.
    static func isShareFolder(_ name: String) -> Bool {
        for prefix in ["ShareVia-", "share-"] where name.hasPrefix(prefix) {
            return UUID(uuidString: String(name.dropFirst(prefix.count))) != nil
        }
        return false
    }

    /// Removes them (C-75 step 6; nothing did). At launch, all of them: no
    /// share is under way. When another is made, only those `olderThan`
    /// this many seconds: the share sheet for the last one may still be
    /// open, or its file still waiting to be pasted.
    static func clear(olderThan seconds: TimeInterval = 0, in directory: URL = FileManager.default.temporaryDirectory,
                      now: Date = Date()) {
        let fm = FileManager.default
        guard let found = try? fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.isDirectoryKey, .creationDateKey]) else { return }
        for url in found where isShareFolder(url.lastPathComponent) {
            guard let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .creationDateKey]), values.isDirectory == true else { continue }
            if seconds > 0, let made = values.creationDate, now.timeIntervalSince(made) < seconds { continue }
            try? fm.removeItem(at: url)
        }
    }
}

/// A video's copy for another app (`VideoShareCopy.makeOutsideCopy`), in a
/// folder of its own under the member's name for it, or "Video".
enum OutsideVideoShare {
    static let keptSeconds: TimeInterval = 3600

    static func file(for source: URL, name: String) async throws -> URL {
        ShareTemporaries.clear(olderThan: keptSeconds)
        let folder = ShareTemporaries.newFolder()
        let safe = OversizedShareVia.safe(name)
        do {
            return try await VideoShareCopy.makeOutsideCopy(
                of: source, in: folder, name: safe.isEmpty ? OversizedShareCopy.kindLabel(.video) : safe).url
        } catch {
            try? FileManager.default.removeItem(at: folder)
            throw error
        }
    }
}

/// Shown over a share screen while a video's copy is made.
struct PreparingVideoOverlay: View {
    let onCancel: () -> Void

    var body: some View {
        ZStack {
            Color(.systemBackground).opacity(0.9).ignoresSafeArea()
            VStack(spacing: Theme.Spacing.m) {
                ProgressView(OversizedShareCopy.preparingVideo)
                Button("Cancel", role: .cancel, action: onCancel)
            }
        }
    }
}

/// A view with no size that presents the too-large sheet. It sits beside
/// the attachment line in each editor, whose own bodies are at the
/// type-checker's limit and take no further modifiers.
struct OversizedPublishPresenter: View {
    let items: [OversizedShareItem]
    let limitBytes: Int
    let onTrimmed: (OversizedShareItem, URL, AttachmentKind) -> Void
    let onShareWithout: () -> Void
    let onCancel: () -> Void
    var currentFile: ((OversizedShareItem) -> URL?)? = nil

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .sheet(isPresented: Binding(get: { !items.isEmpty }, set: { if !$0 { onCancel() } })) {
                OversizedPublishSheet(items: items, limitBytes: limitBytes,
                                      onTrimmed: onTrimmed, onShareWithout: onShareWithout, onCancel: onCancel,
                                      currentFile: currentFile)
            }
    }
}
