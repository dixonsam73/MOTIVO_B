import AVFoundation
import SwiftUI

/// Only this object owns the scratch file. Neither the Files URL nor a
/// received attachment is ever passed to the recorder's move/delete path.
final class OpenedAudio: Identifiable, Sendable {
    let id = UUID()
    let url: URL
    let title: String
    let format: MediaFormat
    let duration: TimeInterval

    private init(copy: URL, title: String, format: MediaFormat, duration: TimeInterval) {
        self.url = copy
        self.title = title
        self.format = format
        self.duration = duration
    }

    deinit { try? FileManager.default.removeItem(at: url) }

    /// The editor takes a value. Only Attach creates a recoverable timer
    /// draft. The staging store moves its input, so give it a separate file.
    func clip(loop: RecordingLoop?, attach: Bool) async throws -> StagedAttachment {
        let data = try await Task.detached(priority: .userInitiated) { [url] in
            try Data(contentsOf: url, options: .mappedIfSafe)
        }.value
        var backing = url
        if attach {
            let copy = FileManager.default.temporaryDirectory.appendingPathComponent("attach-\(id)")
                .appendingPathExtension(format.fileExtension)
            try await Task.detached(priority: .userInitiated) { [url] in
                try FileManager.default.copyItem(at: url, to: copy)
            }.value
            defer { try? FileManager.default.removeItem(at: copy) }
            let ref = try await StagingStore.saveNew(from: copy, kind: .audio, duration: duration,
                                                      id: id, importedAudioTitle: title, practiceLoop: loop)
            backing = await StagingStore.absoluteURL(for: ref)
        }
        return StagedAttachment(id: id, data: data, kind: .audio, sourceFormat: format,
                                practiceLoop: loop, audioBackingFile: backing)
    }

    static func prepare(_ source: URL) async throws -> OpenedAudio {
        guard source.isFileURL, let format = AttachmentImportPolicy.classify(fileURL: source),
              format.kind == .audio else { throw CocoaError(.fileReadUnsupportedScheme) }
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }

        return try await Task.detached(priority: .userInitiated) {
            let fm = FileManager.default
            let copy = fm.temporaryDirectory.appendingPathComponent("etudes-listen-\(UUID())")
                .appendingPathExtension(format.fileExtension)
            let stem = source.deletingPathExtension().lastPathComponent
            let title = AttachmentImportPolicy.importedAudioTitle(kind: .audio, displayName: stem) ?? "Recording"
            var coordinationError: NSError?
            var result: Result<Void, Error>?
            NSFileCoordinator().coordinate(readingItemAt: source, options: .withoutChanges,
                                           error: &coordinationError) { file in
                result = Result {
                    let values = try file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
                    guard values.isRegularFile == true, values.isSymbolicLink != true else {
                        throw CocoaError(.fileReadCorruptFile)
                    }
                    try fm.copyItem(at: file, to: copy)
                }
            }
            do {
                if let coordinationError { throw coordinationError }
                guard let result else { throw CocoaError(.fileReadUnknown) }
                try result.get()
                let duration = try AVAudioPlayer(contentsOf: copy).duration
                guard duration.isFinite, duration > 0 else { throw CocoaError(.fileReadCorruptFile) }
                return OpenedAudio(copy: copy, title: title, format: format, duration: duration)
            } catch {
                try? fm.removeItem(at: copy)
                throw error
            }
        }.value
    }
}

/// A nil file means a recognised handoff could not be read. Home shows
/// the same error as the picker, including after first-launch setup.
struct IncomingAudio: Identifiable {
    let id = UUID()
    let file: OpenedAudio?
}

struct AudioDocumentHandoff: ViewModifier {
    @ObservedObject var routes: AppRouteStore
    @State private var source: URL?

    func body(content: Content) -> some View {
        content
            .onOpenURL { url in
                guard url.isFileURL, AttachmentImportPolicy.classify(fileURL: url)?.kind == .audio else { return }
                source = url
            }
            .task(id: source) {
                guard let source else { return }
                // Take our own copy while the provider grants access. Never
                // dismiss an editor or another player to present the result.
                let file = try? await OpenedAudio.prepare(source)
                while !Task.isCancelled {
                    if !routes.isProfilePresented,
                       let window = WindowMetrics.keyWindow, window.windowScene?.activationState == .foregroundActive,
                       let root = window.rootViewController, root.presentedViewController == nil {
                        routes.incomingAudio = IncomingAudio(file: file)
                        routes.route = .timer
                        self.source = nil
                        return
                    }
                    try? await Task.sleep(for: .milliseconds(250))
                }
            }
    }
}

extension PracticeTimerView {
    func openAudioPresentation(canReceive: Bool) -> some ViewModifier {
        OpenAudioPresentation(
            picking: $pickingAudio,
            failedToOpenRecording: $failedToOpenRecording,
            incoming: $appRoute.incomingAudio, canReceive: canReceive && !appRoute.isProfilePresented,
            timing: hasStartedSinceReset,
            details: UntimedSaveDetails(
                instrumentID: instrument?.objectID, activityTypeRaw: activity.rawValue,
                customActivityName: UntimedSave.customActivityName(fromChoice: activityChoice),
                activityDetail: activityDetail),
            begin: {
                stopAttachmentPlayback()
                killDroneAndMetronome()
            },
            attach: { audio, loop in
                guard hasStartedSinceReset else { throw CocoaError(.userCancelled) }
                pendingStagingOps.insert(audio.id)
                defer { pendingStagingOps.remove(audio.id) }
                let clip = try await audio.clip(loop: loop, attach: true)
                if !stagedAudio.contains(where: { $0.id == clip.id }) { stagedAudio.append(clip) }
                audioTitles[clip.id] = audio.title
                audioAutoTitles[clip.id] = audio.title
                audioDurations[clip.id] = Int(audio.duration.rounded())
                UserDefaults.standard.set(true, forKey: ephemeralMediaFlagKey)
                persistStagedAttachments()
            },
            finish: { attachedID, loop, notice in
                if let id = attachedID, let index = stagedAudio.firstIndex(where: { $0.id == id }) {
                    if stagedAudio[index].practiceLoop != loop {
                        stagedAudio[index].practiceLoop = loop
                        StagingStore.updatePracticeLoop(loop, id: id)
                    }
                    showAudioRecorder = false
                    isAttachmentsVisible = true
                }
                if let notice { savedThoughtNotice = notice }
            })
    }
}

private struct OpenAudioPresentation: ViewModifier {
    @Binding var picking: Bool
    @Binding var failedToOpenRecording: Bool
    @Binding var incoming: IncomingAudio?
    let canReceive: Bool
    let timing: Bool
    let details: UntimedSaveDetails
    let begin: () -> Void
    let attach: (OpenedAudio, RecordingLoop?) async throws -> Void
    let finish: (UUID?, RecordingLoop?, SavedThoughtNotice?) -> Void
    @State private var opening = false
    @State private var audio: OpenedAudio?
    @State private var failed = false
    @State private var attachedID: UUID?
    @State private var loop: RecordingLoop?
    @State private var notice: SavedThoughtNotice?

    #if DEBUG && !SYNCTEST
    @State private var pickingFile = false
    @State private var pickingMusic = false
    #endif

    private var readyRequest: UUID? {
        #if DEBUG && !SYNCTEST
        guard !pickingFile, !pickingMusic else { return nil }
        #endif
        return canReceive && !opening && !picking && !failed && audio == nil ? incoming?.id : nil
    }

    func body(content: Content) -> some View {
        #if DEBUG && !SYNCTEST
        let offersMusic = UIDevice.current.userInterfaceIdiom == .phone
        let files = offersMusic ? $pickingFile : $picking
        #else
        let files = $picking
        #endif
        content
            .onChange(of: readyRequest, initial: true) { _, id in
                guard id != nil, let request = incoming else { return }
                incoming = nil
                if let file = request.file { audio = file } else { failed = true }
            }
            .disabled(opening)
            .overlay {
                if opening { ProgressView("Opening audio…").cardSurface() }
            }
            #if DEBUG && !SYNCTEST
            .confirmationDialog("Open audio", isPresented: offersMusic ? $picking : .constant(false)) {
                Button("Files") { pickingFile = true }
                Button("Apple Music") { pickingMusic = true }
            }
            .fullScreenCover(isPresented: $pickingMusic) {
                AppleMusicExperiment(begin: begin)
            }
            #endif
            .fileImporter(isPresented: files, allowedContentTypes: MediaFormat.audioContentTypes) { result in
                opening = true
                Task {
                    defer { opening = false }
                    do { audio = try await OpenedAudio.prepare(result.get()) }
                    catch { failed = true }
                }
            }
            .alert("Couldn’t open audio", isPresented: $failedToOpenRecording) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("The recording is still attached. Please try again.")
            }
            .alert("Couldn’t open audio", isPresented: $failed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Choose a playable MP3, WAV, AIFF, M4A or FLAC file.")
            }
            .fullScreenCover(item: $audio, onDismiss: {
                finish(attachedID, loop, notice)
                attachedID = nil
                loop = nil
                notice = nil
            }) { item in
                OpenAudioPlayer(audio: item, timing: timing, details: details, attach: attach,
                                attachedID: $attachedID, loop: $loop, notice: $notice)
                    .onAppear(perform: begin)
            }
    }
}

private struct OpenAudioPlayer: View {
    let audio: OpenedAudio
    let timing: Bool
    let details: UntimedSaveDetails
    let attach: (OpenedAudio, RecordingLoop?) async throws -> Void
    @Binding var attachedID: UUID?
    @Binding var loop: RecordingLoop?
    @Binding var notice: SavedThoughtNotice?
    @State private var editor: StagedAttachment?
    @State private var working = false
    @State private var failed = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        AttachmentViewerView(
            imageURLs: [], startIndex: 0, audioURLs: [audio.url],
            isReadOnly: true, canShare: false, showsDismissButton: false, listeningMode: .standalone
        )
        .environment(\.recordingLoops, [audio.url: $loop])
        .environment(\.pauseForAudioEditor, editor != nil)
        .overlay(alignment: .top) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .background(.thinMaterial, in: Circle())
                        .shadow(color: .black.opacity(0.1), radius: 3, y: 1)
                }
                .foregroundStyle(ListeningStyle.slate(scheme))
                .accessibilityLabel("Close recording")
                .disabled(working)
                Text(audio.title)
                    .font(.body.weight(.semibold))
                    .lineLimit(1).truncationMode(.middle)
                    .frame(maxWidth: .infinity)
                Button(action: keep) {
                    if working {
                        ProgressView()
                    } else if attachedID != nil {
                        Label("Attached", systemImage: "checkmark")
                    } else {
                        Text(timing ? "Attach" : "Save…")
                    }
                }
                .font(.body.weight(.semibold))
                .foregroundStyle(ListeningStyle.green(scheme))
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(.thinMaterial, in: Capsule())
                .fixedSize()
                .disabled(working || attachedID != nil)
                .accessibilityIdentifier("button.keepAudio")
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.top, Theme.Spacing.m)
            .clearOfWindowControls()
        }
        .interactiveDismissDisabled(working)
        .sheet(item: $editor, onDismiss: {
            if notice != nil { dismiss() }
        }) { clip in
            AddEditSessionView(
                isThoughtMode: true, untimedDetails: details,
                prefillAttachments: [clip], prefillAudioTitles: [clip.id: audio.title],
                onSavedEntry: { objectID in
                    let saved = try? PersistenceController.shared.container.viewContext.existingObject(with: objectID) as? Session
                    notice = SavedThoughtNotice(objectID: objectID, isThought: saved?.isThought ?? true)
                },
                onSuccessfulSave: { editor = nil })
        }
        .alert(timing ? "Couldn’t attach audio" : "Couldn’t prepare audio", isPresented: $failed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your original file is unchanged. Please try again.")
        }
    }

    private func keep() {
        guard !working, attachedID == nil else { return }
        working = true
        Task {
            defer { working = false }
            do {
                if timing {
                    try await attach(audio, loop)
                    attachedID = audio.id
                } else {
                    editor = try await audio.clip(loop: loop, attach: false)
                }
            } catch { failed = true }
        }
    }
}
