import SwiftUI

struct JournalYearMonthRow: View {
    let row: JournalYearMonthRowModel
    let isFirstInYear: Bool

    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(StatsVisibility.key) private var showStreaksAndTotals = StatsVisibility.defaultValue

    private var showsMetadata: Bool {
        showStreaksAndTotals && row.hasSessions && row.metadataText != nil
    }

    private var accent: Color? {
        ContentViewJournalTintResolver.accent(
            source: row.tintSource, owner: row.ownerUserID, scheme: colorScheme,
            instrument: row.dominantInstrumentLabel, activity: row.dominantActivityLabel,
            thread: row.dominantThreadLabel)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !isFirstInYear { Divider() }
            VStack(alignment: .leading, spacing: 2) {
                if row.hasSessions && showStreaksAndTotals {
                    HStack(spacing: 9) {
                        Text(row.monthLabel).font(.callout.weight(.semibold))
                        if row.tintSource == .thread, let thread = row.dominantThreadLabel {
                            ThreadMetaPill(title: thread, isSelected: false, accent: accent)
                        }
                        Spacer(minLength: 0)
                        Text(StatsHelper.formatDuration(row.totalSeconds))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .fixedSize()
                    }
                    if showsMetadata, let details = row.metadataText {
                        Text(details).font(.footnote).foregroundStyle(.secondary)
                    }
                    JournalDurationBar(fraction: row.widthFraction, accent: accent)
                        .padding(.top, 4)
                } else {
                    Text(row.monthLabel)
                        .font(.subheadline.weight(row.hasSessions ? .semibold : .regular))
                        .foregroundStyle(Color.primary.opacity(row.hasSessions ? 1 : row.isFutureMonth ? 0.4 : 0.55))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 9)
        }
        .padding(.horizontal, 14)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(row.hasSessions ? .isButton : [])
    }
}
