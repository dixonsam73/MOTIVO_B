// CHANGE-ID: 20260521_153000_ContentViewJournalTintResolverPass3
// SCOPE: ContentView Pass 3 — Journal tint derivation only. No UI, filtering, routing, backend, navigation, or state ownership changes.
// SEARCH-TOKEN: 20260521_153000_ContentViewJournalTintResolverPass3

import SwiftUI

struct ContentViewJournalTintResolver {
    static func instrumentLabel(for session: Session) -> String? {
        let explicitLabel = (session.value(forKey: "userInstrumentLabel") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let explicitLabel, !explicitLabel.isEmpty {
            return explicitLabel
        }

        let fallbackName = session.instrument?.name?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let fallbackName, !fallbackName.isEmpty {
            return fallbackName
        }

        return nil
    }

    static func activityLabel(for session: Session) -> String? {
        SessionActivity.name(for: session)
    }

    static func instrumentCounts(in sessions: [Session]) -> [String: Int] {
        Theme.usageCounts(
            labels: sessions.compactMap {
                Theme.InstrumentTint.normalizedLabel(instrumentLabel(for: $0))
            }
        )
    }

    static func activityCounts(in sessions: [Session]) -> [String: Int] {
        Theme.usageCounts(
            labels: sessions.compactMap {
                Theme.ActivityTint.normalizedLabel(activityLabel(for: $0))
            }
        )
    }

    static func threadLabel(for session: Session) -> String? {
        let raw = ((session.value(forKey: "threadLabel") as? String) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let sanitized = ThreadLabelSanitizer.sanitize(raw, maxLength: 32),
              !sanitized.isEmpty else {
            return nil
        }

        return sanitized
    }

    static func threadCounts(in sessions: [Session]) -> [String: Int] {
        Theme.usageCounts(
            labels: sessions.compactMap {
                Theme.ThreadTint.normalizedLabel(threadLabel(for: $0))
            }
        )
    }

    static func resolvedTintSource(
        in sessions: [Session],
        tintMode: Theme.TintMode,
        assigningSlotsFor ownerID: String? = nil
    ) -> Theme.ResolvedTintSource {
        let instruments = instrumentCounts(in: sessions)
        let threads = threadCounts(in: sessions)
        let source = Theme.resolvedTintSource(
            tintMode: tintMode,
            instrumentCounts: instruments,
            activityCounts: activityCounts(in: sessions),
            threadCounts: threads,
            persistAutoSource: false
        )
        // Prepare the existing palette from the unfiltered Journal. The first
        // visible row and a later change of lens must use the same colours.
        if let ownerID {
            switch source {
            case .thread:
                Theme.ThreadTint.primeWeightedSlots(threadCounts: threads, ownerID: ownerID)
            case .instrument:
                for name in instruments.keys.sorted() {
                    _ = Theme.InstrumentTint.slot(for: name, ownerID: ownerID)
                }
            case .activity, .off: break
            }
        }
        return source
    }

    static func accent(
        source: Theme.ResolvedTintSource, owner: String?, scheme: ColorScheme,
        instrument: String?, activity: String?, thread: String?
    ) -> Color? {
        Theme.ResolvedTint(source: source, instrumentLabel: instrument,
                           activityLabel: activity, threadLabel: thread)
            .accent(ownerID: owner, scheme: scheme)
    }
}
