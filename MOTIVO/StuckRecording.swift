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
                StuckRecordingCopy.title(name: shown?.name ?? ""),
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
