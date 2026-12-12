//
//  Stats.swift
//  MOTIVO
//
//  Created by Samuel Dixon on 10/09/2025.
//

import Foundation
import CoreData

enum Stats {
    // Streak days are the person's own calendar days, like every other
    // statistic (`StatsHelper.dateBounds`). They were counted in London
    // time for everyone (C-211): a session at 9 pm in New York fell on the
    // next day, and one after midnight in Tokyo on the day before.

    /// Current streak using end-of-next-day expiry.
    /// A streak remains alive for the whole calendar day after the most recent practice day,
    /// and expires only once the gap reaches 2 or more calendar days.
    static func currentStreakDays(sessions: [Session], now: Date = Date(), cal: Calendar = .current) -> Int {
        currentStreakDays(dates: sessions.compactMap(\.timestamp), now: now, cal: cal)
    }

    static func currentStreakDays(dates: [Date], now: Date = Date(), cal: Calendar = .current) -> Int {
        let dayKeys = Set(dates.map { cal.startOfDay(for: $0) })
        guard let mostRecentDay = dayKeys.max() else { return 0 }

        let todayKey = cal.startOfDay(for: now)
        let gap = cal.dateComponents([.day], from: mostRecentDay, to: todayKey).day ?? 0
        guard gap <= 1 else { return 0 }

        var streak = 0
        var cursor = mostRecentDay
        while dayKeys.contains(cursor) {
            streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = cal.startOfDay(for: prev)
        }
        return streak
    }

    /// Best (longest) streak across all history.
    static func bestStreakDays(sessions: [Session], cal: Calendar = .current) -> Int {
        bestStreakRange(sessions: sessions, cal: cal)?.days ?? 0
    }

    /// Best (longest) streak across all history, with its first and last day.
    /// Returns nil when there are no sessions.
    static func bestStreakRange(sessions: [Session], cal: Calendar = .current) -> (days: Int, start: Date, end: Date)? {
        bestStreakRange(dates: sessions.compactMap(\.timestamp), cal: cal)
    }

    static func bestStreakRange(dates: [Date], cal: Calendar = .current) -> (days: Int, start: Date, end: Date)? {
        let keys = Set(dates.map { cal.startOfDay(for: $0) }).sorted()
        guard !keys.isEmpty else { return nil }

        var bestDays = 1
        var bestStart = keys[0]
        var bestEnd = keys[0]

        var runStart = keys[0]
        var runDays = 1

        for i in 1..<keys.count {
            // Compare days, not instants: a day is 23 or 25 hours long when
            // the clocks change.
            if let next = cal.date(byAdding: .day, value: 1, to: keys[i - 1]), cal.isDate(next, inSameDayAs: keys[i]) {
                runDays += 1
            } else {
                if runDays > bestDays {
                    bestDays = runDays
                    bestStart = runStart
                    bestEnd = keys[i - 1]
                }
                runStart = keys[i]
                runDays = 1
            }
        }

        if runDays > bestDays {
            bestDays = runDays
            bestStart = runStart
            bestEnd = keys.last ?? runStart
        }
        return (days: bestDays, start: bestStart, end: bestEnd)
    }

    /// "3 Dec – 12 Dec" in the person's own date order, with the year when
    /// it is not this one, and a single date for a one-day streak.
    static func streakRangeText(
        start: Date,
        end: Date,
        now: Date = Date(),
        cal: Calendar = .current,
        locale: Locale = .current
    ) -> String {
        let currentYear = cal.component(.year, from: now)
        func format(_ d: Date) -> String {
            let df = DateFormatter()
            df.locale = locale
            df.calendar = cal
            df.timeZone = cal.timeZone
            df.setLocalizedDateFormatFromTemplate(
                cal.component(.year, from: d) == currentYear ? "dMMM" : "dMMMyyyy"
            )
            return df.string(from: d)
        }
        if cal.isDate(start, inSameDayAs: end) { return format(start) }
        return "\(format(start)) – \(format(end))"
    }
}
