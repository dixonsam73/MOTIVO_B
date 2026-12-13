//
//  UntimedSave.swift
//  MOTIVO
//
//  SAVE… — material captured on the home page with the timer not started can
//  be saved as a Thought or as a Session with a duration the person enters.
//  The editor opens through the existing hand-off (`TimerThoughtHandoff`) and
//  offers the choice inside it; the rules that choice follows are here, pure,
//  so they can be tested without the view.
//

import Foundation
import CoreData

/// What the home page carries into the editor that Save… opens, beyond the
/// captured material itself. Present only for that editor.
struct UntimedSaveDetails {
    /// "+ → Add session" with material waiting opens the same draft with
    /// Session already chosen.
    var startsAsSession: Bool = false
    var instrumentID: NSManagedObjectID? = nil
    var activityTypeRaw: Int16 = 0
    var customActivityName: String = ""
    var activityDetail: String = ""
}

enum UntimedSave {

    /// Whether sharing starts on in a new entry. Anything opened by Save…
    /// starts private, whichever type it is saved as (Samuel, 2026-12-13):
    /// a tap that says nothing about sharing must not turn it on. After
    /// that the switch is the person's, and changing type leaves it alone.
    static func sharingStartsOn(openedBySave: Bool, isThought: Bool, sessionDefaultOn: Bool) -> Bool {
        if openedBySave || isThought { return false }
        return sessionDefaultOn
    }

    /// The duration row reads "Add duration" until one has been chosen. It
    /// is never filled from a recording's length or time spent in the app.
    static func showsAddDuration(openedBySave: Bool, seconds: Int, chosen: Bool) -> Bool {
        openedBySave && seconds == 0 && !chosen
    }

    /// No error before the person has acted: the line appears only once a
    /// duration has been chosen and is zero. Other editors are unchanged.
    static func showsDurationError(openedBySave: Bool, seconds: Int, chosen: Bool) -> Bool {
        guard seconds == 0 else { return false }
        return openedBySave ? chosen : true
    }

    /// A thought by its own rule; a session with a duration and an instrument.
    static func canSave(isThought: Bool, hasThoughtContent: Bool, durationSeconds: Int, hasInstrument: Bool) -> Bool {
        isThought ? hasThoughtContent : (durationSeconds != 0 && hasInstrument)
    }

    /// The custom activity's name in the home page's "custom:<name>" choice.
    static func customActivityName(fromChoice choice: String) -> String {
        let trimmed = choice.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("custom:") else { return "" }
        return String(trimmed.dropFirst("custom:".count))
    }

    static func savedNoticeText(isThought: Bool) -> String {
        isThought ? "Thought saved" : "Session saved"
    }
}
