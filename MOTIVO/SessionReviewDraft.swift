//
//  SessionReviewDraft.swift
//  MOTIVO
//
//  The choices an unfinished Session Review keeps while the person goes Back
//  to Timer: Details, sharing, notes privacy and Thread. The notes text
//  and Focus are kept by `PostRecordDetailsView` under their own older keys.
//
//  Every choice here belongs to one timing session (`PracticeTimer.currentSessionID`).
//  `claim(for:)` drops the choices of any other session, so an old review can
//  never hand its sharing choice to a new one.
//

import Foundation

struct SessionReviewDraft {
    static let isPublicKey = "PostRecordDetailsView.draft.isPublic_v1"
    static let notesPrivateKey = "PostRecordDetailsView.draft.notesPrivate"
    static let threadKey = "PostRecordDetailsView.draft.thread"
    static let threadTimerKey = "PostRecordDetailsView.draft.threadTimer"
    static let ownerKey = "PostRecordDetailsView.draft.sessionID"
    private static let detailsKey = "PostRecordDetailsView.draft.details"

    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Call before reading. Choices recorded for another timing session, or
    /// by a build that recorded no owner, are removed. Safe to call repeatedly.
    func claim(for sessionID: String?) {
        let current = (sessionID?.isEmpty == false) ? sessionID : nil
        if let current, defaults.string(forKey: Self.ownerKey) == current { return }
        clearChoices()
        if let current {
            defaults.set(current, forKey: Self.ownerKey)
        } else {
            defaults.removeObject(forKey: Self.ownerKey)
        }
    }

    // MARK: Sharing

    /// The sharing choice already made in this review; nil when none was, so
    /// the caller applies the eligibility and default posting preference.
    var sharingChoice: Bool? {
        defaults.object(forKey: Self.isPublicKey) == nil ? nil : defaults.bool(forKey: Self.isPublicKey)
    }

    func setSharingChoice(_ isPublic: Bool) {
        defaults.set(isPublic, forKey: Self.isPublicKey)
    }

    func clearSharingChoice() {
        defaults.removeObject(forKey: Self.isPublicKey)
    }

    // MARK: Notes privacy

    /// The privacy to restore with the notes. Kept text whose privacy was
    /// never recorded (an older build's draft) comes back private.
    func restoredNotesPrivacy(draftText: String?) -> Bool? {
        if defaults.object(forKey: Self.notesPrivateKey) != nil {
            return defaults.bool(forKey: Self.notesPrivateKey)
        }
        let hasText = !(draftText ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return hasText ? true : nil
    }

    func setNotesPrivate(_ isPrivate: Bool) {
        defaults.set(isPrivate, forKey: Self.notesPrivateKey)
    }

    // MARK: Thread

    struct ThreadChoice: Equatable {
        /// nil is "None".
        let label: String?
    }

    /// The Thread chosen in this review, as long as the timer's own Thread is
    /// still the one it was chosen over. A Thread changed on the timer since
    /// is the newer choice and wins.
    func restoredThread(timerThread: String?) -> ThreadChoice? {
        guard let stored = defaults.string(forKey: Self.threadKey),
              defaults.string(forKey: Self.threadTimerKey) == (timerThread ?? "") else { return nil }
        return ThreadChoice(label: stored.isEmpty ? nil : stored)
    }

    func setThread(_ label: String?, timerThread: String?) {
        defaults.set(label ?? "", forKey: Self.threadKey)
        defaults.set(timerThread ?? "", forKey: Self.threadTimerKey)
    }

    // MARK: Details

    struct Details: Codable, Equatable {
        var instrumentID: UUID?
        var activity: Int16
        var customName: String
        var start: Date
        var seconds: Int
        var editedTitle: String?
    }

    private struct Changes: Codable {
        let timer: Details
        let review: Details
    }

    func setDetails(_ review: Details, over timer: Details, sessionID: String) {
        guard defaults.string(forKey: Self.ownerKey) == sessionID else { return }
        if review == timer {
            defaults.removeObject(forKey: Self.detailsKey)
        } else if let data = try? JSONEncoder().encode(Changes(timer: timer, review: review)) {
            defaults.set(data, forKey: Self.detailsKey)
        }
    }

    /// Restore each field independently. Resuming the timer changes the
    /// elapsed time, but shouldn't cost the person their instrument or title.
    func restoredDetails(over timer: Details) -> Details? {
        guard let data = defaults.data(forKey: Self.detailsKey),
              let saved = try? JSONDecoder().decode(Changes.self, from: data) else { return nil }
        let old = saved.timer
        var result = saved.review
        if timer.instrumentID != old.instrumentID { result.instrumentID = timer.instrumentID }
        if timer.activity != old.activity || timer.customName != old.customName {
            result.activity = timer.activity
            result.customName = timer.customName
        }
        // A repeat Finish can reconstruct the same date from an epoch value,
        // or supply a new "now" when there is no measured time.
        if old.start == result.start || (abs(timer.start.timeIntervalSince(old.start)) >= 1
            && (timer.seconds > 0 || old.seconds > 0)) {
            result.start = timer.start
        }
        if timer.seconds != old.seconds { result.seconds = timer.seconds }
        return result
    }

    // MARK: Clearing

    /// Details, notes privacy and Thread go with the notes text (a saved, discarded or
    /// new review). The sharing choice is cleared separately on save.
    func clearNotesPrivacyAndThread() {
        defaults.removeObject(forKey: Self.detailsKey)
        defaults.removeObject(forKey: Self.notesPrivateKey)
        defaults.removeObject(forKey: Self.threadKey)
        defaults.removeObject(forKey: Self.threadTimerKey)
    }

    func clearChoices() {
        clearSharingChoice()
        clearNotesPrivacyAndThread()
    }
}
