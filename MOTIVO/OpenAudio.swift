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

struct OpenAudioPresentation: ViewModifier {
    @Binding var picking: Bool
    @State private var opening = false
    @State private var audio: OpenedAudio?
    @State private var failed = false

    func body(content: Content) -> some View {
        content
            .disabled(opening)
            .overlay {
                if opening { ProgressView("Opening audio…").cardSurface() }
            }
            .fileImporter(isPresented: $picking, allowedContentTypes: MediaFormat.audioContentTypes) { result in
                opening = true
                Task {
                    defer { opening = false }
                    do { audio = try await OpenedAudio.prepare(result.get()) }
                    catch { failed = true }
                }
            }
            .alert("Couldn’t open audio", isPresented: $failed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Choose a playable MP3, WAV, AIFF, M4A or FLAC file.")
            }
            .fullScreenCover(item: $audio) { item in
                OpenAudioPlayer(audio: item)
            }
    }
}

private struct OpenAudioPlayer: View {
    let audio: OpenedAudio
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        AttachmentViewerView(
            imageURLs: [], startIndex: 0, audioURLs: [audio.url],
            isReadOnly: true, canShare: false, showsDismissButton: false, listeningMode: .standalone
        )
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
                Text(audio.title)
                    .font(.body.weight(.semibold))
                    .lineLimit(1).truncationMode(.middle)
                    .frame(maxWidth: .infinity)
                Color.clear.frame(width: 44, height: 44)
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.top, Theme.Spacing.m)
            .clearOfWindowControls()
        }
    }
}
