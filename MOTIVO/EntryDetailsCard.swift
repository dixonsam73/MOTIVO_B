import SwiftUI

/// Each selection updates the unsaved entry. Keep the original seconds for
/// the life of the expanded card so spinning back preserves a timed duration.
struct EntryDetailsDraft {
    enum Field { case instrument, activity, start, duration }
    var instrument: Instrument?
    var activity: SessionActivityType
    var customName: String
    var timestamp: Date
    let originalSeconds: Int
    var field: Field?
    var hours: Int { didSet { if oldValue != hours { changedDuration = true } } }
    var minutes: Int { didSet { if oldValue != minutes { changedDuration = true } } }
    private(set) var changedDuration = false

    var invalidDuration: Bool { (originalSeconds > 0 || changedDuration) && seconds == 0 }

    init(instrument: Instrument?, activity: SessionActivityType, customName: String,
         timestamp: Date, seconds: Int, field: Field? = nil) {
        self.instrument = instrument
        self.activity = activity
        self.customName = customName
        self.timestamp = timestamp
        originalSeconds = seconds
        hours = seconds / 3600
        minutes = seconds % 3600 / 60
        self.field = field
    }

    var seconds: Int {
        DurationPickerResult.seconds(original: originalSeconds, hours: hours, minutes: minutes)
    }

    var activityName: String {
        customName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? activity.label : customName
    }

    static func defaultDescription(timestamp: Date, activity: SessionActivityType, customName: String) -> String {
        let name = customName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? activity.label : customName
        let part: String
        switch Calendar.current.component(.hour, from: timestamp) {
        case 0...4: part = "Late Night"
        case 5...11: part = "Morning"
        case 12...17: part = "Afternoon"
        default: part = "Evening"
        }
        return "\(part) \(name)"
    }

    var activityKey: String {
        customName.isEmpty ? "core:\(activity.rawValue)" : "custom:\(customName)"
    }

    mutating func chooseActivity(_ key: String) {
        customName = UntimedSave.customActivityName(fromChoice: key)
        activity = key.hasPrefix("core:") ? SessionActivityType(rawValue: Int16(key.dropFirst(5)) ?? 0) ?? .practice : .practice
    }

    static func activityChoices(primary: String?, custom: [String]) -> [String] {
        var result = [String]()
        if let primary { result.append(primary) }
        for type in SessionActivityType.allCases {
            let key = "core:\(type.rawValue)"
            if !result.contains(key) { result.append(key) }
        }
        for name in custom {
            let value = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !value.isEmpty, !result.contains("custom:\(value)") { result.append("custom:\(value)") }
        }
        return result
    }

    var durationText: String {
        if UntimedSave.showsAddDuration(openedBySave: true, seconds: seconds, chosen: invalidDuration) {
            return "Add duration"
        }
        if let short = StatsHelper.underOneMinute(seconds) { return short }
        if hours == 0 { return "\(minutes) min" }
        return minutes == 0 ? "\(hours) hr" : "\(hours) hr \(minutes) min"
    }

    func timeText(compact: Bool = false) -> String {
        let calendar = Calendar.current
        let time = timestamp.formatted(.dateTime.hour(.twoDigits(amPM: .abbreviated)).minute(.twoDigits))
        if calendar.isDateInToday(timestamp) { return compact ? time : "Today at \(time)" }
        if calendar.isDateInYesterday(timestamp) { return "Yesterday at \(time)" }
        var style = Date.FormatStyle().weekday(.abbreviated).day().month(.abbreviated)
        if !calendar.isDate(timestamp, equalTo: .now, toGranularity: .year) { style = style.year() }
        return "\(timestamp.formatted(style)) at \(time)"
    }

    var summary: String {
        [instrument?.name ?? "Select instrument…", activityName, timeText(compact: true), durationText]
            .joined(separator: " · ")
    }
}

struct EntryDetailsCard: View {
    let current: EntryDetailsDraft
    @Binding var draft: EntryDetailsDraft?
    let applyDetails: (EntryDetailsDraft) -> Void
    @Binding var title: String
    var titleFocus: FocusState<Bool>.Binding
    let instruments: [Instrument]
    let activityChoices: [String]
    let thread: String?
    let openThread: () -> Void
    var isReview = false
    var isThought = false
    var showDurationError = false

    @ScaledMetric(relativeTo: .subheadline) private var reviewSummarySize: CGFloat = 14
    @ScaledMetric(relativeTo: .headline) private var titleSize: CGFloat = 19
    @Environment(\.dynamicTypeSize) private var typeSize

    private var editing: Bool { draft != nil }

    // UIKit can read its wheel binding again as SwiftUI removes the picker.
    // Keep the last value available during dismissal, and ignore late writes.
    private func editBinding(_ value: EntryDetailsDraft) -> Binding<EntryDetailsDraft> {
        Binding(get: { draft ?? value }, set: { newValue in
            guard let previous = draft, previous.field == value.field else { return }
            draft = newValue
            // Opening and closing a picker do not edit the entry.
            if previous.field == newValue.field { applyDetails(newValue) }
        })
    }

    var body: some View {
        VStack(spacing: 0) {
            if isThought {
                threadButton
                Divider()
                VStack(spacing: 0) {
                    Button {
                        // C-271: a wheel still turning lands first.
                        if editing { WheelSettling.whenSettled { draft = nil } }
                        else {
                            draft = current
                            draft?.field = .start
                        }
                    } label: {
                        rowLabel("Time", "clock", current.timeText(), expanded: editing)
                    }
                    .accessibilityIdentifier("picker.startTime")
                    if let value = draft { datePicker(editBinding(value).timestamp) }
                }
                .id(EntryDetailsDraft.Field.start)
            } else {
                titleRow
                if let value = draft {
                    Divider()
                    expandedFields(editBinding(value))
                } else {
                    Button {
                        draft = current
                        if current.seconds == 0 { draft?.field = .duration }
                    } label: {
                        HStack(spacing: 8) {
                            Text(current.summary)
                                .font(isReview ? .system(size: reviewSummarySize) : .subheadline)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                            chevron("down")
                        }
                        .foregroundStyle(isReview ? Theme.Colors.secondaryText : EntryStyle.link)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .accessibilityHint("Edit instrument, activity, start time and duration")
                    .accessibilityIdentifier("button.sessionDetails")
                }
                if draft?.invalidDuration == true || (showDurationError && (draft ?? current).seconds == 0) {
                    Text("Choose a duration longer than zero.")
                        .font(.footnote)
                        .foregroundStyle(EntryStyle.destructive)
                        .padding(.bottom, 8)
                }
                Divider()
                threadButton
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Theme.Spacing.l)
        .cardSurface(padding: 0)
        .id(EntryEditorSection.details)
    }

    private var titleRow: some View {
        HStack(spacing: 0) {
            Text(title.isEmpty ? "Activity description" : title)
                .font(.system(size: titleSize, weight: .semibold))
                .lineLimit(1)
                .frame(maxWidth: editing && !titleFocus.wrappedValue ? nil : .infinity)
                .hidden()
                .overlay {
                    TextField("Activity description", text: $title)
                        .focused(titleFocus)
                        .lineLimit(1)
                        .submitLabel(.done)
                        .onSubmit { titleFocus.wrappedValue = false }
                        .textInputAutocapitalization(isReview ? .never : .sentences)
                        .font(.system(size: titleSize, weight: .semibold))
                        .accessibilityLabel("Activity description")
                }
            if !titleFocus.wrappedValue {
                Button {
                    titleFocus.wrappedValue = true
                } label: {
                    Image(systemName: "pencil")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(EntryStyle.link)
                        .frame(width: 44, height: 44, alignment: editing ? .center : .trailing)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Edit description")
            }
            if editing {
                if !titleFocus.wrappedValue { Spacer(minLength: 0) }
                Button { WheelSettling.whenSettled { draft = nil } } label: {
                    chevron("up")
                        .foregroundStyle(EntryStyle.link)
                        .frame(width: 30, height: 30)
                        .background(EntryStyle.symbol.opacity(0.1), in: Circle())
                        .frame(width: 44, height: 48, alignment: .trailing)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Collapse session details")
                .accessibilityIdentifier("button.collapseDetails")
            }
        }
        .frame(minHeight: 44)
        .padding(.top, 2)
    }

    private var threadButton: some View {
        Button(action: openThread) {
            fieldLabel("Thread", "point.3.connected.trianglepath.dotted", thread ?? "None",
                       valueColor: thread == nil ? Theme.Colors.secondaryText : EntryStyle.link, direction: "right")
        }
        .accessibilityLabel("Thread")
        .accessibilityValue(thread ?? "None")
        .accessibilityIdentifier("picker.thread")
    }

    @ViewBuilder
    private func expandedFields(_ pending: Binding<EntryDetailsDraft>) -> some View {
        let value = pending.wrappedValue
        VStack(spacing: 0) {
            row(.instrument, "Instrument", "music.note", value.instrument?.name ?? "Select instrument…", pending)
            if value.field == .instrument {
                VStack(spacing: 0) {
                    choice("Select instrument…", selected: value.instrument == nil) {
                        pending.instrument.wrappedValue = nil
                        pending.field.wrappedValue = nil
                    }
                    ForEach(instruments, id: \.self) { instrument in
                        Divider()
                        choice(instrument.name ?? "Instrument", selected: instrument == value.instrument) {
                            pending.instrument.wrappedValue = instrument
                            pending.field.wrappedValue = nil
                        }
                    }
                }
                .entryChoiceList()
            }
        }
        .id(EntryDetailsDraft.Field.instrument)
        Divider().padding(.leading, 30)
        VStack(spacing: 0) {
            row(.activity, "Activity", "circle.grid.2x2", value.activityName, pending)
            if value.field == .activity {
                VStack(spacing: 0) {
                    ForEach(activityChoices, id: \.self) { key in
                        if key != activityChoices.first { Divider() }
                        choice(activityLabel(key), selected: key == value.activityKey) {
                            pending.wrappedValue.chooseActivity(key)
                            pending.field.wrappedValue = nil
                        }
                    }
                }
                .entryChoiceList()
            }
        }
        .id(EntryDetailsDraft.Field.activity)
        Divider().padding(.leading, 30)
        VStack(spacing: 0) {
            row(.start, "Start time", "clock", value.timeText(), pending)
            if value.field == .start { datePicker(pending.timestamp) }
        }
        .id(EntryDetailsDraft.Field.start)
        Divider().padding(.leading, 30)
        VStack(spacing: 0) {
            row(.duration, "Duration", "timer", value.durationText, pending)
            if value.field == .duration {
                HStack(spacing: 0) {
                    Picker("Hours", selection: pending.hours) {
                        ForEach(0...max(23, value.originalSeconds / 3600), id: \.self) { Text("\($0) hr").tag($0) }
                    }
                    Picker("Minutes", selection: pending.minutes) {
                        ForEach(0..<60, id: \.self) { Text("\($0) min").tag($0) }
                    }
                }
                .pickerStyle(.wheel)
                .frame(height: 144)
                .clipped()
            }
        }
        .id(EntryDetailsDraft.Field.duration)
    }

    private func datePicker(_ selection: Binding<Date>) -> some View {
        DatePicker("Date and time", selection: selection, displayedComponents: [.date, .hourAndMinute])
            .datePickerStyle(.wheel)
            .labelsHidden()
            .frame(maxWidth: .infinity)
            .frame(height: 150)
            .clipped()
    }

    private func row(_ field: EntryDetailsDraft.Field, _ label: String, _ icon: String,
                     _ value: String, _ pending: Binding<EntryDetailsDraft>) -> some View {
        let expanded = pending.wrappedValue.field == field
        return Button {
            WheelSettling.whenSettled { pending.field.wrappedValue = expanded ? nil : field }
        } label: {
            rowLabel(label, icon, value, expanded: expanded)
        }
        .accessibilityLabel(label)
        .accessibilityValue(value)
        .accessibilityIdentifier(field == .start ? "picker.startTime" : "picker.\(field)")
    }

    private func rowLabel(_ label: String, _ icon: String, _ value: String, expanded: Bool) -> some View {
        fieldLabel(label, icon, value, valueColor: EntryStyle.link, direction: expanded ? "up" : "down")
    }

    private func fieldLabel(_ label: String, _ icon: String, _ value: String,
                            valueColor: Color, direction: String) -> some View {
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                             : AnyLayout(HStackLayout(spacing: 10))
        return layout {
            HStack(spacing: 10) {
                symbol(icon)
                Text(label)
                    .foregroundStyle(direction == "right" || (isThought && !editing) ? Theme.Colors.secondaryText : .primary)
            }
            .layoutPriority(1)
            HStack(spacing: 10) {
                if !stacked { Spacer(minLength: 0) }
                Text(value)
                    .foregroundStyle(valueColor)
                    .fontWeight(direction == "up" ? .semibold : .medium)
                    .multilineTextAlignment(stacked ? .leading : .trailing)
                    .fixedSize(horizontal: false, vertical: true)
                if stacked { Spacer(minLength: 0) }
                chevron(direction)
                    .foregroundStyle(direction != "down" || isThought ? EntryStyle.link : Theme.Colors.secondaryText)
            }
        }
        .font(.subheadline)
        .padding(.vertical, stacked ? 8 : 0)
        .frame(minHeight: 48)
        .contentShape(Rectangle())
    }

    private func activityLabel(_ key: String) -> String {
        var item = current
        item.chooseActivity(key)
        return item.activityName
    }

    private func choice(_ name: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(name).multilineTextAlignment(.leading)
                Spacer()
                if selected { Image(systemName: "checkmark") }
            }
            .foregroundStyle(selected ? EntryStyle.privacy : Color.primary)
            .font(.subheadline.weight(selected ? .semibold : .regular))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .foregroundStyle(EntryStyle.symbol)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .frame(minWidth: 20)
            .accessibilityHidden(true)
    }

    private func chevron(_ direction: String) -> some View {
        Image(systemName: "chevron." + direction)
            .font(.caption.weight(.semibold))
            .accessibilityHidden(true)
    }
}

private extension View {
    func entryChoiceList() -> some View {
        padding(.horizontal, Theme.Spacing.m)
            .background(EntryStyle.symbol.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
            .padding(.bottom, Theme.Spacing.s)
    }
}
