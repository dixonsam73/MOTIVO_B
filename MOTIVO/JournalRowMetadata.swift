import SwiftUI

/// The picker can select a relationship. An older entry may have only a label.
enum JournalInstrumentFilter {
    case instrument(Instrument)
    case named(String)

    var name: String? {
        switch self {
        case .instrument(let instrument): instrument.name
        case .named(let label): label
        }
    }

    func matches(_ session: Session) -> Bool {
        if case .instrument(let instrument) = self, session.instrument?.objectID == instrument.objectID {
            return true
        }
        guard let label = ContentViewJournalTintResolver.instrumentLabel(for: session) else { return false }
        return name?.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(label) == .orderedSame
    }
}

extension ActivityFilter {
    static func named(_ label: String) -> ActivityFilter {
        if let core = ActivityType.allCases.first(where: { $0.label.caseInsensitiveCompare(label) == .orderedSame }) {
            return .core(core)
        }
        return .custom(label)
    }

    func matches(_ session: Session, journal: Bool) -> Bool {
        if self == .any { return true }
        // A named activity can also carry the default practice code. Filter
        // by the name the person tapped, including Writing and custom names.
        if journal { return SessionActivity.name(for: session).caseInsensitiveCompare(label) == .orderedSame }
        switch self {
        case .any: return true
        case .core(let type): return session.activityType == type.rawValue
        case .custom(let name):
            return session.userActivityLabel?.caseInsensitiveCompare(name) == .orderedSame ||
                   session.activityDetail?.caseInsensitiveCompare(name) == .orderedSame
        }
    }
}

struct JournalRowActions {
    @Binding var instrument: JournalInstrumentFilter?
    @Binding var activity: ActivityFilter
    @Binding var thread: String?
    let open: () -> Void

    func isInstrument(_ value: String) -> Bool {
        instrument?.name?.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(value) == .orderedSame
    }

    func isActivity(_ value: String) -> Bool {
        activity != .any && activity.label.caseInsensitiveCompare(value) == .orderedSame
    }

    func toggleInstrument(_ value: String) {
        instrument = isInstrument(value) ? nil : .named(value)
    }

    func toggleActivity(_ value: String) {
        activity = isActivity(value) ? .any : .named(value)
    }

    func threadPill(_ value: String, accent: Color?) -> some View {
        let selected = thread?.caseInsensitiveCompare(value) == .orderedSame
        return Button { thread = selected ? nil : value } label: {
            ThreadMetaPill(title: value, isSelected: selected, accent: accent)
                .padding(.vertical, 5).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, -5)
        .accessibilityIdentifier("row.thread")
    }
}

extension View {
    /// Give text next to a filter its own target. Otherwise iOS extends the
    /// nearest small button into the title, date or note.
    @ViewBuilder
    func journalLink(_ actions: JournalRowActions?) -> some View {
        if let actions {
            Button(action: actions.open) {
                self.contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .multilineTextAlignment(.leading)
        } else {
            self
        }
    }
}

/// Keep the day part a link to the entry, even when the activity is selected.
struct JournalRowTitle: View {
    let title: String
    let activity: String?
    let filters: JournalRowActions?

    var body: some View {
        if let filters, let activity {
            let selected = filters.isActivity(activity)
            let day = title.dropLast(activity.count + 1)
            let label = title.suffix(activity.count)
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text(day)
                    .journalLink(filters)
                    .layoutPriority(1)
                    .accessibilityIdentifier("row.title")
                Button { filters.toggleActivity(activity) } label: {
                    Text(label)
                        .padding(.horizontal, 4).padding(.vertical, 2)
                        .background(selected ? Color(uiColor: .systemGray2) : .clear, in: Capsule())
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, -4).padding(.vertical, -2)
                .accessibilityLabel("Activity, \(activity)")
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("row.activity")
            }
            .lineLimit(2)
        } else {
            Text(title)
                .lineLimit(2)
                .journalLink(filters)
                .accessibilityIdentifier("row.title")
        }
    }
}

struct JournalRowMetadata: View {
    let info: DetailSessionInfo?
    let date: Date
    let seconds: Int?
    var compact = false
    var thread: String? = nil
    var filters: JournalRowActions? = nil
    var source: Theme.ResolvedTintSource = .off
    var accent: Color? = nil

    var body: some View {
        PillFlowLayout(spacing: filters == nil ? 5 : 8) {
            if compact {
                Text(date, format: .dateTime.day().month(.abbreviated)).journalLink(filters)
            }
            if let info {
                if !info.instrument.isEmpty {
                    value(info.instrument, instrument: true, separator: compact)
                }
                if !info.activity.isEmpty {
                    value(info.activity, instrument: false, separator: compact || !info.instrument.isEmpty)
                }
            } else {
                Text("Thought")
            }
            if compact {
                if let thread, let filters {
                    filters.threadPill(thread, accent: source == .thread ? accent : nil)
                }
            } else {
                HStack(spacing: 6) {
                    if info == nil || info?.instrument.isEmpty == false || info?.activity.isEmpty == false {
                        Text("·").accessibilityHidden(true)
                    }
                    Text(JournalRowDate.text(date, includesYear: false))
                        .accessibilityIdentifier("row.datetime")
                }
                .journalLink(filters)
                if let seconds {
                    HStack(spacing: 6) {
                        Text("·").accessibilityHidden(true)
                        Text(StatsHelper.formatDuration(seconds)).fontWeight(.semibold)
                    }
                    .journalLink(filters)
                }
            }
        }
        .font(.footnote)
        .foregroundStyle(Color.primary.opacity(0.62))
    }

    private func value(_ label: String, instrument: Bool, separator: Bool) -> some View {
        HStack(spacing: filters == nil ? 5 : 8) {
            if separator { Text("·").accessibilityHidden(true) }
            if let filters {
                let selected = instrument ? filters.isInstrument(label) : filters.isActivity(label)
                let marked = !compact && source == (instrument ? .instrument : .activity) && accent != nil
                Button {
                    if instrument { filters.toggleInstrument(label) }
                    else { filters.toggleActivity(label) }
                } label: {
                    HStack(spacing: 5) {
                        if marked, let accent {
                            JournalTintDot(accent: accent)
                        }
                        Text(label)
                            .fontWeight(marked ? .semibold : .regular)
                            .foregroundStyle(Color.primary.opacity(selected ? 1 : 0.62))
                    }
                    .padding(.horizontal, 5).padding(.vertical, 2)
                    .background(selected ? Color(uiColor: .systemGray2) : .clear, in: Capsule())
                    .padding(.vertical, 1)
                    .contentShape(Rectangle())
                }
                .padding(.horizontal, -5).padding(.vertical, -3)
                .buttonStyle(.plain)
                .accessibilityLabel("\(instrument ? "Instrument" : "Activity"), \(label)")
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier(instrument ? "row.instrument" : "row.activity")
            } else {
                Text(label)
            }
        }
    }
}

struct JournalTintDot: View {
    let accent: Color

    var body: some View {
        Circle().fill(accent).saturation(2).brightness(-0.20)
            .frame(width: 8, height: 8).accessibilityHidden(true)
    }
}

extension DetailSessionInfo {
    init(row session: Session) {
        let title = SessionActivity.description(for: session)
        self.init(title: title.isEmpty ? SessionActivity.defaultDescription(for: session) : title,
                  instrument: ContentViewJournalTintResolver.instrumentLabel(for: session),
                  activity: SessionActivity.name(for: session), seconds: Int(session.durationSeconds), focus: nil)
    }
}

struct JournalMonthSessionRow: View {
    @ObservedObject var session: Session
    let filters: JournalRowActions
    let source: Theme.ResolvedTintSource
    let fraction: CGFloat
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let info = DetailSessionInfo(row: session)
        let thread = ContentViewJournalTintResolver.threadLabel(for: session)
        let accent = ContentViewJournalTintResolver.accent(
            source: source, owner: session.ownerUserID, scheme: scheme, instrument: info.instrument,
            activity: SessionActivity.name(for: session), thread: thread)
        let seconds = Int(session.durationSeconds)
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                JournalRowTitle(title: info.title, activity: info.generatedActivity, filters: filters)
                    .font(.callout.weight(.semibold))
                Spacer(minLength: 0)
                Text(StatsHelper.formatDuration(seconds))
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .fixedSize()
                    .journalLink(filters)
            }
            JournalRowMetadata(info: info, date: session.timestamp ?? Date(), seconds: seconds,
                               compact: true, thread: thread, filters: filters, source: source, accent: accent)
            if seconds > 0 {
                JournalDurationBar(fraction: fraction, accent: accent).padding(.top, 4).journalLink(filters)
            }
        }
    }
}
