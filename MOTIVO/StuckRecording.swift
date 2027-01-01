//
//  StuckRecording.swift
//  MOTIVO
//
//  C-242: a recording is converted before it is uploaded, and the size of
//  the converted copy is only known then. When it turns out over the
//  limit the entry is not published, and it stayed queued, failing the
//  same way on every attempt with nothing shown. The entry is still not
//  published and nothing is left out for the person; they are told which
//  recording it is and choose.
//
//  C-75: the same for a video. Its Connected copy is made at upload, and
//  one that is too long, comes out too large, or cannot be made at all
//  stops the entry in the same way, with wording for what went wrong.
//
//  C-75 step 5: and for a photo, whose copy without location or camera
//  details cannot be made or comes out over the limit.
//

import SwiftUI

/// The publish stopped before anything was sent: this recording's
/// converted copy is over the limit, or (a video) could not be made.
struct PublishStuckRecordingError: Error, Equatable {
    /// What stopped it. Trying the same file again would end the same way.
    enum Reason: String, Equatable {
        /// The converted copy is over the upload limit.
        case tooLarge
        /// A video longer than Connected carries.
        case tooLong
        /// No room on the device to make the copy.
        case storageFull
        /// The copy could not be made, or failed its checks.
        case cannotPrepare
    }

    let attachmentID: UUID
    /// The person's name for it, or empty.
    let name: String
    let bytes: Int
    var reason: Reason = .tooLarge
    var isVideo = false
    var isPhoto = false
}

enum StuckRecordingCopy {
    static let shareWithout = OversizedShareCopy.shareWithout(count: 1)
    static let openEntry = "Open Entry"
    static let notNow = "Not Now"

    static func title(name: String, reason: PublishStuckRecordingError.Reason = .tooLarge, isVideo: Bool = false,
                      isPhoto: Bool = false) -> String {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let what = name.isEmpty ? (isPhoto ? "a photo" : isVideo ? "a video" : "a recording") : "“\(name)”"
        let sentence: String
        switch reason {
        case .tooLarge: sentence = "\(what) is too large to share."
        case .tooLong: sentence = "\(what) is too long to share."
        case .storageFull: return "Not enough storage to share \(what)."
        case .cannotPrepare: sentence = "\(what) couldn’t be prepared for sharing."
        }
        return sentence.prefix(1).uppercased() + sentence.dropFirst()
    }

    /// The line under the title: what the person can do about it.
    static func message(reason: PublishStuckRecordingError.Reason, isVideo: Bool, isPhoto: Bool = false) -> String? {
        switch reason {
        // A photo has nothing to trim.
        case .tooLarge: return isPhoto ? "It’s still in your journal." : isVideo ? "Open the entry to trim it." : nil
        case .tooLong:
            return "Connected videos can be up to \(OversizedShareCopy.clock(VideoShareCopy.maximumSeconds)). Open the entry to trim it."
        case .storageFull: return "Free up space on this device. Études will try again."
        case .cannotPrepare: return "It’s still in your journal."
        }
    }
}

/// Shows the queue's notices, one entry at a time, over the page it is
/// attached to.
private struct StuckRecordingNoticeModifier: ViewModifier {
    @ObservedObject private var queue = SessionSyncQueue.shared
    let openEntry: (UUID) -> Void
    let canOpenEntry: (UUID) -> Bool
    /// True while an entry is open over the page; the next notice waits.
    let hold: Bool

    /// The one on screen. The alert closing never dismisses anything by
    /// itself: only a button acts, and only on the notice it was drawn for,
    /// so dealing with one cannot lose the next.
    @State private var shown: SessionSyncQueue.StuckRecordingNotice?

    func body(content: Content) -> some View {
        content
            .onChange(of: queue.stuckRecordingNotices, initial: true) { _, _ in advance() }
            .onChange(of: hold) { _, _ in advance() }
            .alert(
                StuckRecordingCopy.title(name: shown?.name ?? "", reason: shown?.reason ?? .tooLarge,
                                         isVideo: shown?.isVideo ?? false, isPhoto: shown?.isPhoto ?? false),
                isPresented: Binding(get: { shown != nil }, set: { if !$0 { shown = nil; advance() } }),
                presenting: shown
            ) { notice in
                Button(StuckRecordingCopy.shareWithout) {
                    if queue.shareWithoutStuckRecording(notice) {
                        Task { await queue.flushNow() }
                    }
                }
                if let sessionID = notice.sessionID, canOpenEntry(sessionID) {
                    Button(StuckRecordingCopy.openEntry) {
                        // Checked again at the tap: a stale notice opens nothing.
                        if let entry = queue.entryToOpenForStuckRecording(notice), entry == sessionID {
                            openEntry(entry)
                        }
                    }
                }
                Button(StuckRecordingCopy.notNow, role: .cancel) {
                    queue.dismissStuckRecording(notice)
                }
            } message: { notice in
                if let message = StuckRecordingCopy.message(reason: notice.reason, isVideo: notice.isVideo,
                                                            isPhoto: notice.isPhoto) {
                    Text(message)
                }
            }
    }

    /// Takes down a notice that was dealt with or no longer describes what
    /// is queued, and brings up the next one once the last has gone.
    private func advance() {
        if let shown {
            if queue.stuckRecordingNotices.contains(shown), queue.stuckRecordingIsCurrent(shown) { return }
            self.shown = nil
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            guard shown == nil, !hold else { return }
            shown = queue.currentStuckRecordingNotice
        }
    }
}

extension View {
    func stuckRecordingNotice(hold: Bool, canOpenEntry: @escaping (UUID) -> Bool,
                              openEntry: @escaping (UUID) -> Void) -> some View {
        modifier(StuckRecordingNoticeModifier(openEntry: openEntry, canOpenEntry: canOpenEntry, hold: hold))
    }
}
