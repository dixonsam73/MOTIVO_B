import SwiftUI

extension PostRecordDetailsView {
    var currentDetails: EntryDetailsDraft {
        EntryDetailsDraft(instrument: instrument, activity: activity, customName: selectedCustomName,
                          timestamp: timestamp, seconds: durationSeconds)
    }

    func applyDetails(_ draft: EntryDetailsDraft) {
        timestamp = draft.timestamp
        instrument = draft.instrument
        activity = draft.activity
        selectedCustomName = draft.customName
        durationSeconds = draft.seconds
        refreshAutoTitleIfNeeded()
        maybeUpdateActivityDetailFromDefaults()
    }
}
