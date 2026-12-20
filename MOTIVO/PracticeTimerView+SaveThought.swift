//
//  PracticeTimerView+SaveThought.swift
//  MOTIVO
//
//  SAVE THOUGHT — a recording made on the timer before any practice has
//  started goes to the thought editor directly, without post-record details.
//  See `TimerThoughtHandoff.swift` for the rules; this file is the timer's
//  side: when the row shows, what a tap builds, and what a successful local
//  save consumes.
//

import SwiftUI

extension PracticeTimerView {

    // MARK: - Availability

    /// Save thought shows when practice has not started since the last reset
    /// (including never) and at least one attachment is staged. The same shared
    /// check gates the entry buttons and the timer card's transport mode.
    var isSaveThoughtAvailable: Bool {
        !hasStartedSinceReset && hasAttachments
    }

    /// Disabled, with a quiet reason, while the recorder is recording or any
    /// staging is still landing. Enabled once every clip is safely staged.
    var saveThoughtDisabledReason: String? {
        if isAudioRecorderRecording { return "Recording…" }
        if !pendingStagingOps.isEmpty { return "Preparing recording…" }
        return nil
    }

    var saveThoughtCountLabel: String {
        let n = stagedAudio.count + stagedVideos.count + stagedImages.count + stagedSketches.count
        if stagedImages.isEmpty && stagedSketches.isEmpty {
            return n == 1 ? "1 recording" : "\(n) recordings"
        }
        return n == 1 ? "1 attachment" : "\(n) attachments"
    }

    // MARK: - The row

    var saveThoughtRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                saveThoughtButton
                attachmentToggle
            }
            .lineLimit(1)
            VStack(spacing: Theme.Spacing.s) {
                saveThoughtButton
                attachmentToggle
            }
        }
        .font(Theme.Text.body.weight(.medium))
        .buttonStyle(.plain)
    }

    private var saveThoughtButton: some View {
        let reason = saveThoughtDisabledReason
        return Button {
            beginSaveThought()
        } label: {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) {
                    Text("Save").fontWeight(.semibold)
                    Text(reason ?? saveThoughtCountLabel).font(.caption)
                }
                .fixedSize()
                VStack(spacing: 4) {
                    Text("Save").fontWeight(.semibold)
                    Text(reason ?? saveThoughtCountLabel).font(.caption)
                }
                .multilineTextAlignment(.center)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 54)
            .softAction(cornerRadius: 27, enabled: reason == nil)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("Save")
        .accessibilityValue(reason ?? saveThoughtCountLabel)
        .accessibilityHint("Choose Thought or Session before saving.")
        .accessibilityIdentifier("button.saveUntimedDraft")
        .contextMenu {
            Button("Log session", systemImage: "clock") {
                beginSaveThought(asSession: true)
            }
        }
        .disabled(reason != nil)
    }

    private var attachmentToggle: some View {
        Button {
            isAttachmentsVisible.toggle()
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "paperclip").accessibilityHidden(true)
                Text("Attachments").lineLimit(1).minimumScaleFactor(0.75)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(colorScheme == .dark
                ? Color(red: 0.91, green: 0.81, blue: 0.68)
                : Color(red: 0.40, green: 0.30, blue: 0.18))
            .background(Color(red: 0.66, green: 0.58, blue: 0.46)
                .opacity(isAttachmentsVisible ? 0.22 : 0.1), in: RoundedRectangle(cornerRadius: 27, style: .continuous))
            .contentShape(Rectangle())
        }
        .accessibilityLabel(isAttachmentsVisible ? "Hide attachments" : "Show attachments")
    }

    // MARK: - The tap

    /// Builds the hand-off once per tap, after flushing pending title edits.
    /// Rechecks the shared gate at the moment of the tap; a failure shows an
    /// error and keeps the whole draft.
    func beginSaveThought(asSession: Bool = false) {
        guard isSaveThoughtAvailable else { return }
        guard saveThoughtDisabledReason == nil else { return }
        stopAttachmentPlayback()
        commitAudioTitleEditingBuffers()
        do {
            var handoff = try makeThoughtHandoff()
            handoff.startsAsSession = asSession
            thoughtHandoff = handoff
        } catch {
            saveThoughtErrorMessage = (error as? LocalizedError)?.errorDescription
                ?? "The recording could not be prepared. Nothing has been removed — please try again."
        }
    }

    func makeThoughtHandoff() throws -> TimerThoughtHandoff {
        // Video titles may come from either of the timer's two stores: the
        // persisted map, or the viewer's rename map.
        let viewerTitles = (UserDefaults.standard.dictionary(forKey: PracticeTimerView.ptvVideoTitlesDefaultsKey) as? [String: String]) ?? [:]
        var mergedVideoTitles = videoTitles
        for video in stagedVideos where mergedVideoTitles[video.id] == nil {
            if let t = viewerTitles[video.id.uuidString] { mergedVideoTitles[video.id] = t }
        }
        seedSketchDisplayNames()
        return try TimerThoughtHandoffBuilder.make(
            audio: stagedAudio,
            videos: stagedVideos,
            images: stagedImages,
            sketches: stagedSketches,
            audioTitles: audioTitles,
            videoTitles: mergedVideoTitles,
            thumbnailID: selectedThumbnailID,
            threadLabel: selectedProvisionalThreadLabelForReview,
            pendingStagingCount: pendingStagingOps.count)
    }

    // MARK: - The editor

    @ViewBuilder
    func thoughtHandoffEditor(for payload: TimerThoughtHandoff) -> some View {
        AddEditSessionView(
            isThoughtMode: true,
            threadLabelPrefill: payload.threadLabel,
            // Thought or Session is chosen in the editor; the home page's
            // instrument, activity and description go with it.
            untimedDetails: UntimedSaveDetails(
                startsAsSession: payload.startsAsSession,
                instrumentID: instrument?.objectID,
                activityTypeRaw: activity.rawValue,
                customActivityName: UntimedSave.customActivityName(fromChoice: activityChoice),
                activityDetail: activityDetail),
            prefillAttachments: payload.attachments,
            prefillAudioTitles: payload.audioTitles,
            prefillVideoTitles: payload.videoTitles,
            prefillThumbnailID: payload.thumbnailID,
            onLocalCommit: { committed in
                consumeStagedAttachmentsSavedAsThought(committed, sourceIDs: payload.sourceIDs)
            },
            onSavedEntry: { objectID in
                let saved = try? PersistenceController.shared.container.viewContext.existingObject(with: objectID) as? Session
                savedThoughtNotice = SavedThoughtNotice(objectID: objectID, isThought: saved?.isThought ?? true)
            },
            // Back to the timer, with any left-out clips and the rest of the
            // draft intact; the notice offers View.
            onSuccessfulSave: { thoughtHandoff = nil }
        )
    }

    // MARK: - Consumption

    /// Runs when the editor's Core Data save has succeeded — inside its
    /// finalisation, independent of the Connected upload or the sharing alert.
    /// Removes exactly the committed source ids from the store and from the
    /// draft (items, titles, durations, posters, thumbnail, persisted id
    /// arrays). Everything else is kept: left-out clips, list content, thread,
    /// activity, instrument. Never a reset, never a discard; safe to repeat;
    /// never a permanent file.
    func consumeStagedAttachmentsSavedAsThought(_ committed: [UUID], sourceIDs: [UUID]) {
        let stillStaged = Set(stagedAudio.map(\.id) + stagedVideos.map(\.id) + stagedImages.map(\.id) + stagedSketches.map(\.id))
        let ids = TimerThoughtHandoffBuilder.idsToConsume(committed: committed, sourceIDs: sourceIDs, stillStaged: stillStaged)
        guard !ids.isEmpty else { return }
        let doomed = Set(ids)

        stopAttachmentPlayback()

        // The timer's own tmp surrogates for these ids (viewer copies, posters).
        let fm = FileManager.default
        let tmp = fm.temporaryDirectory
        for id in ids {
            if let clip = stagedAudio.first(where: { $0.id == id }), let file = surrogateURL(for: clip) {
                try? fm.removeItem(at: file)
            }
            for name in ["\(id.uuidString).jpg", "\(id.uuidString).mov",
                         "\(id.uuidString).mp4", "\(id.uuidString)_poster.jpg"] {
                try? fm.removeItem(at: tmp.appendingPathComponent(name))
            }
        }

        stagedAudio.removeAll { doomed.contains($0.id) }
        audioTitles = audioTitles.filter { !doomed.contains($0.key) }
        audioAutoTitles = audioAutoTitles.filter { !doomed.contains($0.key) }
        audioDurations = audioDurations.filter { !doomed.contains($0.key) }
        audioTitleEditingBuffer = audioTitleEditingBuffer.filter { !doomed.contains($0.key) }

        stagedVideos.removeAll { doomed.contains($0.id) }
        videoThumbnails = videoThumbnails.filter { !doomed.contains($0.key) }
        videoTitles = videoTitles.filter { !doomed.contains($0.key) }
        var viewerTitles = (UserDefaults.standard.dictionary(forKey: PracticeTimerView.ptvVideoTitlesDefaultsKey) as? [String: String]) ?? [:]
        for id in ids { viewerTitles.removeValue(forKey: id.uuidString) }
        UserDefaults.standard.set(viewerTitles, forKey: PracticeTimerView.ptvVideoTitlesDefaultsKey)

        stagedImages.removeAll { doomed.contains($0.id) }
        // A sketch saved in the thought is the thought's now; the editor's
        // own save settled its recovery copy.
        stagedSketches.removeAll { doomed.contains($0.id) }
        sketchTitles = sketchTitles.filter { !doomed.contains($0.key) }
        if let t = selectedThumbnailID, doomed.contains(t) { selectedThumbnailID = nil }

        // The ONE staging removal on this path: these ids and no others. The
        // files behind saved attachments are permanent media, outside staging.
        StagingStore.removeMany(ids: ids)

        persistStagedAttachments()
        if !hasAttachments {
            UserDefaults.standard.set(false, forKey: ephemeralMediaFlagKey)
            isAttachmentsVisible = false
        }
    }
}
