import SwiftUI

extension AddEditSessionView {
    var currentDetails: EntryDetailsDraft {
        EntryDetailsDraft(instrument: instrument, activity: activity, customName: selectedCustomName,
                          timestamp: timestamp, seconds: durationSeconds)
    }

    func applyDetails(_ draft: EntryDetailsDraft) {
        timestamp = draft.timestamp
        // A Thought's time editor must not consume a Session duration in Save…
        guard !isThoughtMode else { return }
        instrument = draft.instrument
        activity = draft.activity
        selectedCustomName = draft.customName
        durationSeconds = draft.seconds
        if draft.changedDuration {
            durationChosen = true
        }
        maybeUpdateActivityDetailFromDefaults()
    }

    // Home's writing-first Thought keeps its standalone time sheet.
    var startPicker: some View {
        NavigationStack {
            VStack {
                DatePicker("", selection: $tempDate, displayedComponents: [.date, .hourAndMinute])
                    .datePickerStyle(.wheel).labelsHidden()
                Spacer()
            }
            .navigationTitle("Start Time")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showStartPicker = false } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { timestamp = tempDate; showStartPicker = false }
                }
            }
        }
        .pickerSheetHeight(wheel: true)
    }
}
