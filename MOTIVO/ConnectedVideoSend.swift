//
//  ConnectedVideoSend.swift
//  MOTIVO
//
//  C-75, step 3. A video sent to a Person or an Ensemble goes as the same
//  prepared copy as one shared to the Feed (`VideoShareCopy`): 1080p HEVC,
//  no location, device or date, nothing from outside what the file plays.
//
//  - Before anyone is picked, a video over the maximum length is refused
//    by its length, not by the original's size. A 4K clip of 40 seconds
//    is far over 50 MiB as recorded and well under it as a copy.
//  - At send, the copy is made and uploaded. If it cannot be made the
//    send fails with the reason. The original is never the fallback.
//  - The copy lives in a folder of its own that is removed when the
//    upload returns, whatever the result. Nothing is kept: a failed
//    upload makes the copy again on the next Send.
//

import Foundation

enum ConnectedVideoSend {

    static func isVideo(mimeType: String) -> Bool {
        mimeType.lowercased().hasPrefix("video/")
    }

    /// Before anyone is picked. The length is read from the file's header,
    /// as at Save & Share. One whose length cannot be read goes on: the
    /// copy judges it at send.
    static func refusal(forVideoAt url: URL) -> ShareRefusal? {
        guard let data = try? Data(contentsOf: url, options: .alwaysMapped),
              let seconds = ConnectedSharePreflight.videoSeconds(in: data), seconds > 0,
              !VideoShareCopy.fitsConnected(seconds: seconds) else { return nil }
        return .tooLong(seconds: seconds)
    }

    typealias MakeCopy = (_ source: URL, _ destination: URL, _ scratch: URL) async throws -> VideoShareCopy.Copy

    /// Makes the video's Connected copy and uploads that. The payload keeps
    /// its names; its file and type become the copy's.
    static func upload(_ payload: ConnectedAttachmentUploadPayload,
                       using service: BackendConnectedAttachmentService,
                       makeCopy: MakeCopy = { try await VideoShareCopy.makeConnectedCopy(of: $0, to: $1, scratch: $2) }
    ) async throws -> ConnectedAttachmentUploadReference {
        let fm = FileManager.default
        let folder = fm.temporaryDirectory
            .appendingPathComponent("EtudesConnectedSend-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }

        let destination = folder.appendingPathComponent("video.mp4")
        let started = Date()
        let copy: VideoShareCopy.Copy
        do {
            copy = try await makeCopy(payload.localURL, destination, folder)
        } catch {
            BackendLogger.notice("Connected video send copy FAILED • \(String(describing: error))")
            throw error
        }
        // Numbers only: no file name, title or identity.
        BackendLogger.notice("Connected video send copy • \(Int(copy.seconds))s • \(copy.bytes)B • \(Int(Date().timeIntervalSince(started) * 1000))ms")

        return try await service.upload(ConnectedAttachmentUploadPayload(
            localURL: destination,
            filename: payload.filename,
            attachmentName: payload.attachmentName,
            mimeType: MediaFormat.mp4.mimeType,
            pageCount: payload.pageCount)).get()
    }

    /// What the sender is told when the copy could not be made.
    static func message(for failure: VideoShareCopy.Failure) -> String {
        switch failure {
        case .interrupted:
            return "The video wasn’t sent. Keep Études open while it’s prepared, then send again."
        case .tooLong:
            return "Connected videos can be up to 1:15. Trim it, or use Outside Études."
        case .tooLarge:
            return "This video is too large to send. Trim it, or use Outside Études."
        case .storageFull:
            return "There isn’t enough storage to prepare the video. Free up space on this device and send again."
        case .noPicture, .soundUnusable, .failedChecks, .couldNotPrepare:
            return "This video couldn’t be prepared for sending. It’s still in your journal."
        }
    }
}
