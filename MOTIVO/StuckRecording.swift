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

import SwiftUI

/// The publish stopped before anything was sent: this recording's
/// converted copy is over the limit.
struct PublishStuckRecordingError: Error, Equatable {
    let attachmentID: UUID
    /// The person's name for it, or empty.
    let name: String
    let bytes: Int
}

enum StuckRecordingCopy {
    static let shareWithout = OversizedShareCopy.shareWithout(count: 1)
    static let openEntry = "Open Entry"
    static let notNow = "Not Now"

    static func title(name: String) -> String {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "A recording is too large to share." : "“\(name)” is too large to share."
    }
}

/// Shows the queue's notice, one entry at a time, over the page it is
/// attached to.
private struct StuckRecordingNoticeModifier: ViewModifier {
    @ObservedObject private var queue = SessionSyncQueue.shared
    /// Opens the saved entry, or returns false when it is not there to open.
    let openEntry: (UUID) -> Void
    let canOpenEntry: (UUID) -> Bool

    private var notice: SessionSyncQueue.StuckRecordingNotice? { queue.stuckRecordingNotices.first }

    func body(content: Content) -> some View {
        content.alert(
            StuckRecordingCopy.title(name: notice?.name ?? ""),
            isPresented: Binding(get: { notice != nil },
                                 set: { if !$0, let notice { queue.dismissStuckRecording(notice) } }),
            presenting: notice
        ) { notice in
            Button(StuckRecordingCopy.shareWithout) {
                if queue.shareWithoutStuckRecording(notice) {
                    Task { await queue.flushNow() }
                }
            }
            if let sessionID = notice.sessionID, canOpenEntry(sessionID) {
                Button(StuckRecordingCopy.openEntry) {
                    queue.dismissStuckRecording(notice)
                    openEntry(sessionID)
                }
            }
            Button(StuckRecordingCopy.notNow, role: .cancel) {
                queue.dismissStuckRecording(notice)
            }
        }
    }
}

extension View {
    func stuckRecordingNotice(canOpenEntry: @escaping (UUID) -> Bool,
                              openEntry: @escaping (UUID) -> Void) -> some View {
        modifier(StuckRecordingNoticeModifier(openEntry: openEntry, canOpenEntry: canOpenEntry))
    }
}
