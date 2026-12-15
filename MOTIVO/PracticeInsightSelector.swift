// CHANGE-ID: 20260603_115800_PracticeInsightExplicitSuppression
// SCOPE: Practice Insight cleanup — remove collapsedText constructor usage and migrate all insight families to explicit suppression keys. No selection/UI/backend/schema changes.
// SEARCH-TOKEN: 20260603_115800_PracticeInsightExplicitSuppression

import Foundation
import CoreData

enum PracticeInsightSelector {
    private static let focusWindowSize = 10
    private static let minimumFocusLeaderCount = 5
    private static let minimumFocusLeaderMargin = 2
    private static let totalHourThresholds = [10, 25, 50, 100, 250, 500, 1000]
    private static let observationWindowSize = 8
    private static let minimumPracticeWindowObservationSessions = 6
    private static let minimumSessionShapeObservationSessions = 6

    static func select(
        forNewlySavedSession session: Session,
        in context: NSManagedObjectContext,
        excludingInsightKey excludedKey: String?
    ) -> PracticeInsight? {
        selectCandidates(
            forNewlySavedSession: session,
            in: context,
            excludingInsightKey: excludedKey
        ).first
    }

    static func selectCandidates(
        forNewlySavedSession session: Session,
        in context: NSManagedObjectContext,
        excludingInsightKey excludedKey: String?
    ) -> [PracticeInsight] {

        guard isEligiblePracticeSession(session) else { return [] }

        let sessions = fetchEligibleSessions(in: context, for: session)
        guard sessions.isEmpty == false else { return [] }

        let candidates: [PracticeInsight] =
            archiveInsights(for: session, sessions: sessions) +
            observationInsights(for: session, sessions: sessions) +
            [
                threadInsight(for: session, sessions: sessions),
                instrumentInsight(for: session, sessions: sessions),
                activityInsight(for: session, sessions: sessions)
            ].compactMap { $0 }

        return candidates
            .filter { $0.suppressionKey != excludedKey }
    }


    private static func observationInsights(for session: Session, sessions: [Session]) -> [PracticeInsight] {
        var insights: [PracticeInsight] = []

        if let practiceWindow = practiceWindowObservation(for: session, sessions: sessions) {
            insights.append(practiceWindow)
        }

        if let sessionShape = sessionShapeObservation(for: session, sessions: sessions) {
            insights.append(sessionShape)
        }

        return insights
    }

    private static func practiceWindowObservation(for session: Session, sessions: [Session]) -> PracticeInsight? {
        let recentSessions = Array(sessions.prefix(observationWindowSize))
        guard recentSessions.count >= minimumPracticeWindowObservationSessions else { return nil }
        guard recentSessions.contains(where: { $0.objectID == session.objectID }) else { return nil }

        let previousRecentSessions = Array(
            sessions
                .filter { $0.objectID != session.objectID }
                .prefix(observationWindowSize)
        )

        let currentWindow = InsightEngine.insights(from: recentSessions).practiceWindow
        let previousWindow = previousRecentSessions.count >= minimumPracticeWindowObservationSessions
            ? InsightEngine.insights(from: previousRecentSessions).practiceWindow
            : PracticeWindowInsight.insufficientData

        guard currentWindow != previousWindow else { return nil }

        switch currentWindow {
        case .mornings:
            return PracticeInsight(
                kind: .observation,
                expandedText: randomText([
                    "You've been more active in the mornings recently.",
                    "More of your recent activity has been happening in the mornings."
                ]),
                suppressionKey: "observation.practiceWindow.morning"
            )

        case .afternoons:
            return PracticeInsight(
                kind: .observation,
                expandedText: randomText([
                    "Afternoon activity has been happening more often lately.",
                    "You've been spending more time working in the afternoons recently."
                ]),
                suppressionKey: "observation.practiceWindow.afternoon"
            )

        case .evenings:
            return PracticeInsight(
                kind: .observation,
                expandedText: randomText([
                    "You've been more active in the evenings recently.",
                    "More of your recent activity has been happening in the evenings."
                ]),
                suppressionKey: "observation.practiceWindow.evening"
            )

        case .spreadThroughDay, .insufficientData:
            return nil
        }
    }

    private static func sessionShapeObservation(for session: Session, sessions: [Session]) -> PracticeInsight? {
        let recentSessions = Array(sessions.prefix(observationWindowSize))
        guard recentSessions.count >= minimumSessionShapeObservationSessions else { return nil }
        guard recentSessions.contains(where: { $0.objectID == session.objectID }) else { return nil }

        let recentSessionsWithDuration = recentSessions.filter { Int($0.durationSeconds) > 0 }
        guard recentSessionsWithDuration.count >= minimumSessionShapeObservationSessions else { return nil }

        let previousRecentSessions = Array(
            sessions
                .filter { $0.objectID != session.objectID }
                .prefix(observationWindowSize)
        )
        let previousRecentSessionsWithDuration = previousRecentSessions.filter { Int($0.durationSeconds) > 0 }

        let currentShape = InsightEngine.insights(from: recentSessions).sessionShape
        let previousShape = previousRecentSessionsWithDuration.count >= minimumSessionShapeObservationSessions
            ? InsightEngine.insights(from: previousRecentSessions).sessionShape
            : SessionShapeInsight.insufficientData

        guard currentShape == .consistent else { return nil }
        guard previousShape != .consistent else { return nil }

        return PracticeInsight(
            kind: .observation,
            expandedText: "Recent sessions have settled into a similar length",
            suppressionKey: "observation.sessionShape.consistent"
        )
    }

    private static func threadInsight(for session: Session, sessions: [Session]) -> PracticeInsight? {
        guard let label = normalized(session.value(forKey: "threadLabel") as? String) else { return nil }
        let count = sessions.filter {
            normalized($0.value(forKey: "threadLabel") as? String)?.caseInsensitiveCompare(label) == .orderedSame
        }.count
        let threadKey = normalizedKey(label) ?? label.lowercased()

        switch count {
        case 2:
            return PracticeInsight(
                kind: .thread,
                expandedText: randomText(["You've returned to the \(label) thread.", "You've been working on the \(label) thread again."]),
                suppressionKey: "thread.appearedAgain.\(threadKey)"
            )

        case 3:
            return PracticeInsight(
                kind: .thread,
                expandedText: randomText(["You've been spending more time on the \(label) thread lately.", "The \(label) thread has been a regular focus recently."]),
                suppressionKey: "thread.regular.\(threadKey)"
            )

        case 10:
            return PracticeInsight(
                kind: .thread,
                expandedText: "You've logged ten entries in the \(label) thread.",
                suppressionKey: "thread.sessions.10.\(threadKey)"
            )

        case 25:
            return PracticeInsight(
                kind: .thread,
                expandedText: randomText(["More of your recent activity has centred on the \(label) thread.", "You've been spending a lot of time on the \(label) thread lately."]),
                suppressionKey: "thread.sessions.25.\(threadKey)"
            )

        case 50:
            return PracticeInsight(
                kind: .thread,
                expandedText: "You've logged fifty entries in the \(label) thread.",
                suppressionKey: "thread.sessions.50.\(threadKey)"
            )

        case 100:
            return PracticeInsight(
                kind: .thread,
                expandedText: "You've logged one hundred entries in the \(label) thread.",
                suppressionKey: "thread.sessions.100.\(threadKey)"
            )

        case 200:
            return PracticeInsight(
                kind: .thread,
                expandedText: "You've logged two hundred entries in the \(label) thread.",
                suppressionKey: "thread.sessions.200.\(threadKey)"
            )

        case 300:
            return PracticeInsight(
                kind: .thread,
                expandedText: "You've logged three hundred entries in the \(label) thread.",
                suppressionKey: "thread.sessions.300.\(threadKey)"
            )

        default:
            return nil
        }
    }

    private static func instrumentInsight(for session: Session, sessions: [Session]) -> PracticeInsight? {
        guard let shift = focusShift(in: sessions, labelFor: instrumentLabel(for:)) else { return nil }
        let text = instrumentInsightText(for: shift.displayLabel)

        return PracticeInsight(
            kind: .instrument,
            expandedText: text,
            suppressionKey: "instrument.recurrence.\(shift.key)"
        )
    }

    private static func activityInsight(for session: Session, sessions: [Session]) -> PracticeInsight? {
        guard let shift = focusShift(in: sessions, labelFor: activityLabel(for:)) else { return nil }
        let text = activityInsightText(for: shift.displayLabel)

        return PracticeInsight(
            kind: .activity,
            expandedText: text,
            suppressionKey: "activity.recurrence.\(shift.key)"
        )
    }

    private static func instrumentInsightText(for label: String) -> String {
        let variants: [String] = [
            "You've been spending more time on \(label) lately",
            "\(label) has become a greater focus recently",
            "You've been playing more \(label) recently"
        ]

        return variants.randomElement() ?? variants[0]
    }

    private static func activityInsightText(for label: String) -> String {
        let variants: [String]

        switch normalizedKey(label) {
        case "practice":
            variants = [
                "You've been practicing more lately",
                "Practice has been showing up more often recently"
            ]

        case "rehearsal":
            variants = [
                "You've been rehearsing more lately",
                "Rehearsal has been showing up more often recently"
            ]

        case "recording":
            variants = [
                "You've been recording more lately",
                "You've been spending more time recording recently"
            ]

        case "lesson":
            variants = [
                "You've been having more lessons recently",
                "You've been logging more lessons lately"
            ]

        case "performance":
            variants = [
                "You've been performing more lately",
                "You've been spending more time performing recently"
            ]

        case "writing":
            variants = [
                "You've been writing more lately",
                "You've been spending more time writing recently"
            ]

        default:
            variants = [
                "You've been spending more time on \(label) lately",
                "You've been logging more \(label) recently"
            ]
        }

        return variants.randomElement() ?? variants[0]
    }

    private static func archiveInsights(for session: Session, sessions: [Session]) -> [PracticeInsight] {
        var insights: [PracticeInsight] = []

        if let existingArchive = archiveInsight(for: session, sessions: sessions) {
            insights.append(existingArchive)
        }

        if let longestSession = longestSessionMilestone(for: session, sessions: sessions) {
            insights.append(longestSession)
        }

        insights.append(contentsOf: totalHoursMilestones(for: session, sessions: sessions))

     

        if let instrumentLeader = durationLeadershipMilestone(
            for: session,
            sessions: sessions,
            labelFor: instrumentLabel(for:),
            family: .instrument
        ) {
            insights.append(instrumentLeader)
        }

        if let activityLeader = durationLeadershipMilestone(
            for: session,
            sessions: sessions,
            labelFor: activityLabel(for:),
            family: .activity
        ) {
            insights.append(activityLeader)
        }

        return insights
    }

    private static func archiveInsight(for session: Session, sessions: [Session]) -> PracticeInsight? {
        if let firstThreadInsight = firstThreadMilestone(for: session, sessions: sessions) {
            return firstThreadInsight
        }

        let count = sessions.count

        if count == 1 {
            return PracticeInsight(
                kind: .archive,
                expandedText: "Your practice journal has begun.",
                suppressionKey: "archive.sessions.1"
            )
        }

        if count == 5 {
            return PracticeInsight(
                kind: .archive,
                expandedText: "You've logged five entries in your journal.",
                suppressionKey: "archive.sessions.5"
            )
        }

        if count == 10 {
            return PracticeInsight(
                kind: .archive,
                expandedText: "You've logged ten entries in your journal.",
                suppressionKey: "archive.sessions.10"
            )
        }

        if count == 25 {
            return PracticeInsight(
                kind: .archive,
                expandedText: "You've logged twenty-five entries in your journal.",
                suppressionKey: "archive.sessions.25"
            )
        }

        if count == 50 {
            return PracticeInsight(
                kind: .archive,
                expandedText: "You've logged fifty entries in your journal.",
                suppressionKey: "archive.sessions.50"
            )
        }

        return nil
    }

    private static func longestSessionMilestone(for session: Session, sessions: [Session]) -> PracticeInsight? {
        let currentDuration = Int(session.durationSeconds)
        guard currentDuration > 0 else { return nil }

        // Recent entries can disprove a record, but cannot establish one.
        guard !sessions.contains(where: {
            $0.objectID != session.objectID && $0.durationSeconds >= session.durationSeconds
        }), let context = session.managedObjectContext else { return nil }

        let request = sessionRequest(for: session)
        request.fetchLimit = 2  // The newly saved session may itself be the longest.
        request.sortDescriptors = [NSSortDescriptor(key: "durationSeconds", ascending: false)]
        guard let previous = try? context.fetch(request).first(where: { $0.objectID != session.objectID }),
              previous.durationSeconds > 0, session.durationSeconds > previous.durationSeconds else { return nil }

        return PracticeInsight(
            kind: .archive,
            expandedText: "That last session was your longest yet.",
            suppressionKey: "archive.longestSession.\(currentDuration)"
        )
    }

    private static func totalHoursMilestones(for session: Session, sessions: [Session]) -> [PracticeInsight] {
        let currentDuration = Int(session.durationSeconds)
        guard currentDuration > 0 else { return [] }

        let totalSeconds = sessions.reduce(0) { $0 + max(0, Int($1.durationSeconds)) }
        let previousTotalSeconds = max(0, totalSeconds - currentDuration)

        return totalHourThresholds.compactMap { threshold in
            let thresholdSeconds = threshold * 60 * 60
            guard previousTotalSeconds < thresholdSeconds,
                  totalSeconds >= thresholdSeconds else {
                return nil
            }

            return totalHoursMilestone(for: threshold)
        }
    }

    private static func totalHoursMilestone(for threshold: Int) -> PracticeInsight {
        switch threshold {
        case 10:
            return PracticeInsight(
                kind: .archive,
                expandedText: "You've logged ten hours of activity.",
                suppressionKey: "archive.totalHours.10"
            )

        case 25:
            return PracticeInsight(
                kind: .archive,
                expandedText: "You've logged twenty-five hours of activity.",
                suppressionKey: "archive.totalHours.25"
            )

        case 50:
            return PracticeInsight(
                kind: .archive,
                expandedText: "You've logged fifty hours of activity.",
                suppressionKey: "archive.totalHours.50"
            )

        case 100:
            return PracticeInsight(
                kind: .archive,
                expandedText: "You've logged one hundred hours of activity.",
                suppressionKey: "archive.totalHours.100"
            )

        case 250:
            return PracticeInsight(
                kind: .archive,
                expandedText: "You've logged two hundred and fifty hours of activity.",
                suppressionKey: "archive.totalHours.250"
            )

        case 500:
            return PracticeInsight(
                kind: .archive,
                expandedText: "You've logged five hundred hours of activity.",
                suppressionKey: "archive.totalHours.500"
            )

        case 1000:
            return PracticeInsight(
                kind: .archive,
                expandedText: "You've logged one thousand hours of activity.",
                suppressionKey: "archive.totalHours.1000"
            )

        default:
            return PracticeInsight(
                kind: .archive,
                expandedText: "You've logged \(threshold) hours of activity.",
                suppressionKey: "archive.totalHours.\(threshold)"
            )
        }
    }

   

    private enum DurationLeadershipFamily {
        case instrument
        case activity
    }

    private static func durationLeadershipMilestone(
        for session: Session,
        sessions: [Session],
        labelFor: (Session) -> String?,
        family: DurationLeadershipFamily
    ) -> PracticeInsight? {
        let previousSessions = sessions.filter { $0.objectID != session.objectID }

        guard let currentLeader = durationLeader(in: sessions, labelFor: labelFor),
              let previousLeader = durationLeader(in: previousSessions, labelFor: labelFor),
              currentLeader.key != previousLeader.key else {
            return nil
        }

        switch family {
        case .instrument:
            return PracticeInsight(
                kind: .archive,
                expandedText: instrumentLeadershipText(for: currentLeader.displayLabel),
                suppressionKey: "archive.instrumentLeader.\(currentLeader.key).\(currentLeader.seconds)"
            )

        case .activity:
            return PracticeInsight(
                kind: .archive,
                expandedText: activityLeadershipText(for: currentLeader.displayLabel),
                suppressionKey: "archive.activityLeader.\(currentLeader.key).\(currentLeader.seconds)"
            )
        }
    }

    private static func instrumentLeadershipText(for label: String) -> String {
        randomText([
            "You've spent more time playing \(label) than any other instrument.",
            "More of your time has been spent playing \(label) than any other instrument."
        ])
    }

    private static func activityLeadershipText(for label: String) -> String {
        let phrase = activityLeadershipPhrase(for: label)
        return randomText([
            "You've spent more time \(phrase) than any other activity.",
            "More of your time has been spent \(phrase) than any other activity."
        ])
    }

    private static func activityLeadershipPhrase(for label: String) -> String {
        switch normalizedKey(label) {
        case "practice": return "practicing"
        case "rehearsal": return "rehearsing"
        case "recording": return "recording"
        case "lesson": return "having lessons"
        case "performance": return "performing"
        case "writing": return "writing"
        default: return "on \(label)"
        }
    }

    private struct DurationLeader {
        let key: String
        let displayLabel: String
        let seconds: Int
    }

    private static func durationLeader(in sessions: [Session], labelFor: (Session) -> String?) -> DurationLeader? {
        var totals: [String: (displayLabel: String, seconds: Int)] = [:]

        for session in sessions {
            guard let label = normalized(labelFor(session)),
                  let key = normalizedKey(label) else {
                continue
            }

            let seconds = max(0, Int(session.durationSeconds))
            guard seconds > 0 else { continue }

            if let existing = totals[key] {
                totals[key] = (displayLabel: existing.displayLabel, seconds: existing.seconds + seconds)
            } else {
                totals[key] = (displayLabel: label, seconds: seconds)
            }
        }

        return totals
            .map { key, value in
                DurationLeader(
                    key: key,
                    displayLabel: value.displayLabel,
                    seconds: value.seconds
                )
            }
            .sorted { lhs, rhs in
                if lhs.seconds != rhs.seconds {
                    return lhs.seconds > rhs.seconds
                }

                return lhs.displayLabel.localizedCaseInsensitiveCompare(rhs.displayLabel) == .orderedAscending
            }
            .first
    }

    private static func firstThreadMilestone(for session: Session, sessions: [Session]) -> PracticeInsight? {
        guard normalized(session.value(forKey: "threadLabel") as? String) != nil else { return nil }

        let threadTaggedSessions = sessions.filter {
            normalized($0.value(forKey: "threadLabel") as? String) != nil
        }

        guard threadTaggedSessions.count == 1 else { return nil }

        return PracticeInsight(
            kind: .archive,
            expandedText: "You've started your first thread.",
            suppressionKey: "archive.firstThread"
        )
    }

    private struct FocusLeader {
        let key: String
        let displayLabel: String
        let count: Int
    }

    private static func focusShift(in sessions: [Session], labelFor: (Session) -> String?) -> FocusLeader? {
        guard let currentShift = focusShiftSnapshot(in: sessions, labelFor: labelFor) else { return nil }

        let priorSessions = Array(sessions.dropFirst())
        if let priorShift = focusShiftSnapshot(in: priorSessions, labelFor: labelFor),
           priorShift.key == currentShift.key {
            return nil
        }

        return currentShift
    }

    private static func focusShiftSnapshot(in sessions: [Session], labelFor: (Session) -> String?) -> FocusLeader? {
        guard sessions.count > focusWindowSize else { return nil }

        let currentWindow = Array(sessions.prefix(focusWindowSize))
        let historicalWindow = Array(sessions.dropFirst(focusWindowSize))

        guard currentWindow.count == focusWindowSize,
              historicalWindow.isEmpty == false else {
            return nil
        }

        guard let currentLeader = focusLeader(in: currentWindow, labelFor: labelFor),
              let historicalLeader = focusLeader(in: historicalWindow, labelFor: labelFor) else {
            return nil
        }

        guard currentLeader.key != historicalLeader.key else { return nil }

        return currentLeader
    }

    private static func focusLeader(in window: [Session], labelFor: (Session) -> String?) -> FocusLeader? {
        var counts: [String: (displayLabel: String, count: Int)] = [:]

        for session in window {
            guard let label = normalized(labelFor(session)),
                  let key = normalizedKey(label) else {
                continue
            }

            if let existing = counts[key] {
                counts[key] = (displayLabel: existing.displayLabel, count: existing.count + 1)
            } else {
                counts[key] = (displayLabel: label, count: 1)
            }
        }

        let ranked: [(key: String, displayLabel: String, count: Int)] = counts.map { key, value in
            (key: key, displayLabel: value.displayLabel, count: value.count)
        }
        .sorted { lhs, rhs in
            if lhs.count != rhs.count {
                return lhs.count > rhs.count
            }

            return lhs.displayLabel.localizedCaseInsensitiveCompare(rhs.displayLabel) == .orderedAscending
        }

        guard let leader = ranked.first else { return nil }

        let secondPlaceCount = ranked.dropFirst().first?.count ?? 0

        guard leader.count >= minimumFocusLeaderCount else { return nil }
        guard leader.count - secondPlaceCount >= minimumFocusLeaderMargin else { return nil }

        return FocusLeader(
            key: leader.key,
            displayLabel: leader.displayLabel,
            count: leader.count
        )
    }

    private static func sessionRequest(for session: Session) -> NSFetchRequest<Session> {
        let request: NSFetchRequest<Session> = Session.fetchRequest()
        if let ownerUserID = normalized(session.ownerUserID) {
            request.predicate = NSPredicate(format: "ownerUserID == %@", ownerUserID)
        }
        return request
    }

    private static func fetchEligibleSessions(in context: NSManagedObjectContext, for session: Session) -> [Session] {
        let request = sessionRequest(for: session)
        request.fetchLimit = 500
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]

        do {
            return try context.fetch(request).filter { isEligiblePracticeSession($0) }
        } catch {
            return []
        }
    }

    private static func isEligiblePracticeSession(_ session: Session) -> Bool {
        if let title = session.value(forKey: "title") as? String,
           title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           Int(session.durationSeconds) == 0 {
            return false
        }

        if let activityDetail = session.value(forKey: "activityDetail") as? String,
           activityDetail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           Int(session.durationSeconds) == 0 {
            return false
        }

        return Int(session.durationSeconds) > 0
    }

    private static func instrumentLabel(for session: Session) -> String? {
        if let local = normalized(session.value(forKey: "userInstrumentLabel") as? String) {
            return local
        }
        return normalized(session.instrument?.name)
    }

    private static func activityLabel(for session: Session) -> String? {
        if let custom = normalized(session.value(forKey: "userActivityLabel") as? String) {
            return custom
        }

        if let raw = session.value(forKey: "activityType") as? Int16 {
            return activityName(for: raw)
        }

        if let number = session.value(forKey: "activityType") as? NSNumber {
            return activityName(for: number.int16Value)
        }

        return nil
    }

    private static func activityName(for raw: Int16) -> String? {
        switch raw {
        case 0: return "Practice"
        case 1: return "Rehearsal"
        case 2: return "Recording"
        case 3: return "Lesson"
        case 4: return "Performance"
        default: return nil
        }
    }

    private static func randomText(_ variants: [String]) -> String {
        variants.randomElement() ?? variants.first ?? ""
    }

    private static func normalizedKey(_ value: String?) -> String? {
        normalized(value)?.lowercased()
    }

    private static func normalized(_ value: String?) -> String? {
        guard var value else { return nil }
        value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        value = value.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        return value.isEmpty ? nil : value
    }
}
