//
//  ScoreReaderScreenHold.swift
//  MOTIVO
//
//  C-235. The screen stays on while a score is open in the reader, as a
//  musician reading from a stand expects. No setting and no timeout
//  (Samuel, 2026-12-13).
//
//  The hold is one more named holder on `RecordingIdleTimerGuard`, so it
//  cannot clear a recorder's hold and a recorder cannot clear it. It is
//  taken only while the reader is showing a score AND the app is in the
//  foreground, and released when either stops being true, including when
//  the reader goes away.
//

import SwiftUI

enum ScoreReaderScreenHold {
    /// The home page's reader and the attachment viewer are never on screen
    /// together, but they hold under their own names so neither can release
    /// the other's.
    static let homeOwner = "score-reader"
    static let attachmentOwner = "score-reader-attachment"

    static func shouldHold(showingScore: Bool, appActive: Bool) -> Bool {
        showingScore && appActive
    }
}

private struct ScoreReaderScreenHoldModifier: ViewModifier {
    let showingScore: Bool
    let owner: String
    @Environment(\.scenePhase) private var scenePhase

    private func apply() {
        RecordingIdleTimerGuard.setHolding(
            ScoreReaderScreenHold.shouldHold(showingScore: showingScore, appActive: scenePhase == .active),
            owner: owner
        )
    }

    func body(content: Content) -> some View {
        content
            .onAppear { apply() }
            .onChange(of: showingScore) { _, _ in apply() }
            .onChange(of: scenePhase) { _, _ in apply() }
            .onDisappear { RecordingIdleTimerGuard.release(owner) }
    }
}

extension View {
    /// Keeps the screen on while `showingScore` is true and this view is up.
    func keepsScreenOnForScore(_ showingScore: Bool = true, owner: String) -> some View {
        modifier(ScoreReaderScreenHoldModifier(showingScore: showingScore, owner: owner))
    }
}
