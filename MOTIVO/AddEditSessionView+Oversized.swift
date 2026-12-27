//
//  AddEditSessionView+Oversized.swift
//  MOTIVO
//
//  C-241: the entry editor's side of the too-large sheet (OversizedShare).
//  Nothing here publishes: the sheet either hands back to Save & Share with
//  the refused attachments left out, or returns to the editor.
//

import SwiftUI
import CoreData

extension AddEditSessionView {

    /// Sits beside the attachment line; presents the sheet while there is
    /// something refused.
    var oversizedPresenter_AESV: some View {
        OversizedPublishPresenter(
            items: oversizedItems,
            limitBytes: AddEditSessionView.publishUploadLimitBytesInt,
            onTrimmed: { item, newURL, kind in oversizedTrimmed_AESV(item, newURL: newURL, kind: kind) },
            onShareWithout: { confirmShareWithoutOmittedAttachments() },
            onCancel: { closeOversized_AESV() },
            currentFile: { item in
                stagedAttachments.first { $0.id == item.id }.flatMap { viewerResolvedURL_edit(for: $0) }
            })
    }

    func closeOversized_AESV() {
        consentState.dismiss()
        oversizedItems = []
    }

    /// The member's name for an attachment in this editor, or empty.
    func oversizedName_AESV(_ att: StagedAttachment) -> String {
        let key = att.id.uuidString
        func staged(_ defaultsKey: String) -> String? {
            (UserDefaults.standard.dictionary(forKey: defaultsKey) as? [String: String])?[key]
        }
        let raw: String?
        switch att.kind {
        case .audio: raw = loadPersistedAudioTitles()[key] ?? staged("stagedAudioNames_temp")
        case .video: raw = loadPersistedVideoTitles()[key] ?? staged(StagedTitleMigration.stagedVideoTitlesKey)
        case .pdf, .file: raw = staged("stagedAttachmentDisplayNames_temp")
        case .image: raw = nil
        }
        return (raw ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The share-enabled attachments that cannot go, each with its reason.
    func oversizedShareItems_AESV() -> [OversizedShareItem] {
        connectedShareCandidates().compactMap { candidate in
            guard let refusal = ConnectedSharePreflight.refusal(
                for: candidate, limitBytes: AddEditSessionView.publishUploadLimitBytesInt) else { return nil }
            guard let att = stagedAttachments.first(where: { $0.id == candidate.id }) else {
                return OversizedShareItem(id: candidate.id, kind: candidate.format?.kind ?? .file,
                                          name: "", refusal: refusal, fileURL: nil)
            }
            return OversizedShareItem(id: att.id, kind: att.kind, name: oversizedName_AESV(att),
                                      refusal: refusal, fileURL: viewerResolvedURL_edit(for: att))
        }
    }

    /// The trimmer saved a shorter copy. It is added to the entry and
    /// selected for sharing; the original is kept and made private. The
    /// copy is then measured like any other: if it fits and nothing else is
    /// refused, this returns to the editor, where Save & Share is still the
    /// member's to press. Otherwise the list shows what is still refused.
    func oversizedTrimmed_AESV(_ item: OversizedShareItem, newURL: URL, kind: AttachmentKind) {
        guard let newID = stageTrimmedCopy_AESV(from: newURL, kind: kind, sourceID: item.id) else { return }
        attachmentPrivacy[item.id] = true
        attachmentPrivacy[newID] = false

        let remaining = oversizedShareItems_AESV()
        if remaining.isEmpty {
            closeOversized_AESV()
        } else {
            consentState.present(consentFor: remaining.map(\.id))
            oversizedItems = remaining
        }
    }

    /// Stages the trimmer's output as a new attachment beside its source,
    /// under the source's name with " (trimmed)". The source is not touched.
    func stageTrimmedCopy_AESV(from newURL: URL, kind: AttachmentKind, sourceID: UUID) -> UUID? {
        guard let data = try? Data(contentsOf: newURL) else { return nil }
        let newID = UUID()
        let named = newURL.pathExtension.lowercased()
        let ext = named.isEmpty ? AttachmentImportPolicy.defaultExtension(for: kind) : named
        let surrogateTarget = FileManager.default.temporaryDirectory.appendingPathComponent("\(newID.uuidString).\(ext)")
        do { try data.write(to: surrogateTarget, options: .atomic) } catch { return nil }

        let source = stagedAttachments.first { $0.id == sourceID }
        let sourceName = source.map { oversizedName_AESV($0) } ?? ""
        if !sourceName.isEmpty, kind == .audio || kind == .video {
            let namesKey = kind == .audio ? "stagedAudioNames_temp" : StagedTitleMigration.stagedVideoTitlesKey
            var names = (UserDefaults.standard.dictionary(forKey: namesKey) as? [String: String]) ?? [:]
            names[newID.uuidString] = sourceName + OversizedShareCopy.trimmedSuffix
            UserDefaults.standard.set(names, forKey: namesKey)
            attachmentTitlesRefreshTick &+= 1
        }

        let copy = StagedAttachment(id: newID, data: data, kind: kind,
                                    sourceFormat: AttachmentImportPolicy.format(forTrimOutput: newURL, kind: kind, previous: nil))
        #if canImport(UIKit)
        if kind == .video { _ = AttachmentStore.generateVideoPoster(url: surrogateTarget) }
        #endif
        if let index = stagedAttachments.firstIndex(where: { $0.id == sourceID }) {
            stagedAttachments.insert(copy, at: index + 1)
        } else {
            stagedAttachments.append(copy)
        }
        cleanupSurrogateSiblings_tmpOnly_edit(id: newID, keepExt: ext, kind: kind)
        bestEffortDeleteNewURLIfSafe_edit(newURL, surrogateTarget: surrogateTarget,
                                          protectedPaths: protectedPersistedAttachmentPaths_edit(for: session))
        return newID
    }
}
