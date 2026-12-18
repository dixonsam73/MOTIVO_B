import Foundation

/// A value snapshot of a session already included in the current Insights range.
struct InsightSample {
    let date: Date
    let seconds: Int
    var activity: String?
    var thread: String?
    var instrument: String?
    var visualFocus: Int?
}

struct InsightTimeline: Equatable {
    struct Period: Equatable {
        let start: Date
        let upcoming: Bool
        var seconds = 0
        var count = 0

        var detail: String {
            guard count > 0 else { return upcoming ? "Upcoming" : "No sessions" }
            return StatsHelper.formatDuration(seconds) + " · " + StatsHelper.sessionCountText(count)
        }
    }

    let range: StatsRange
    let unit: Calendar.Component
    let periods: [Period]
    let days: Int
    let sessions: Int

    var frequency: String {
        switch unit {
        case .day: "Daily"
        case .month: "Monthly"
        default: "Yearly"
        }
    }
}

/// Use one calendar axis for the whole range, including the empty intervals
/// before and after a particular activity, thread or instrument.
struct InsightHistory {
    private let range: StatsRange
    private let unit: Calendar.Component
    private let emptyPeriods: [InsightTimeline.Period]
    private let entries: [(sample: InsightSample, day: Date, index: Int)]

    init?(samples: [InsightSample], range: StatsRange, now: Date = .now, calendar: Calendar = .current) {
        guard let first = samples.map(\.date).min() else { return nil }
        let last = max(now, samples.map(\.date).max() ?? now)
        let bounds = StatsHelper.dateBounds(for: range, now: now, cal: calendar)
        let unit: Calendar.Component
        switch range {
        case .week, .month: unit = .day
        case .year: unit = .month
        case .total:
            let months = calendar.dateComponents([.month], from: first, to: last).month ?? 0
            unit = months >= 36 ? .year : .month
        }
        guard let start = bounds.start ?? calendar.dateInterval(of: unit, for: first)?.start,
              let end = bounds.end ?? calendar.dateInterval(of: unit, for: last)?.end,
              start < end else { return nil }

        var periods: [InsightTimeline.Period] = []
        var cursor = start
        while cursor < end {
            periods.append(.init(start: cursor, upcoming: cursor > now))
            guard let next = calendar.date(byAdding: unit, value: 1, to: cursor), next > cursor else { return nil }
            cursor = next
        }
        self.range = range
        self.unit = unit
        self.emptyPeriods = periods
        self.entries = samples.compactMap { sample in
            guard sample.date >= start, sample.date < end,
                  let index = calendar.dateComponents([unit], from: start, to: sample.date).value(for: unit),
                  periods.indices.contains(index) else { return nil }
            return (sample, calendar.startOfDay(for: sample.date), index)
        }
    }

    var summary: InsightTimeline { timeline(entries.indices) }

    private func timeline(_ indices: some Collection<Int>) -> InsightTimeline {
        var periods = emptyPeriods
        var days = Set<Date>()
        for index in indices {
            let entry = entries[index]
            days.insert(entry.day)
            periods[entry.index].count += 1
            periods[entry.index].seconds += max(0, entry.sample.seconds)
        }
        return InsightTimeline(range: range, unit: unit, periods: periods, days: days.count, sessions: indices.count)
    }

    func addHistories(to slices: inout [InsightTimeSlice], by field: KeyPath<InsightSample, String?>) {
        guard slices.count > 1 else { return }
        // A literal thread called “Other” is separate from the grouped tail.
        let named = Dictionary(uniqueKeysWithValues: slices.indices.filter { !slices[$0].isRemainder }
            .map { (slices[$0].name, $0) })
        let remainder = slices.firstIndex(where: \.isRemainder)
        var groups = Array(repeating: [Int](), count: slices.count)
        for index in entries.indices {
            let sample = entries[index].sample
            guard sample.seconds > 0, let name = sample[keyPath: field], !name.isEmpty,
                  let group = named[name] ?? remainder else { continue }
            groups[group].append(index)
        }
        for i in slices.indices where !groups[i].isEmpty {
            slices[i].history = timeline(groups[i])
        }
    }
}

struct InsightFocusPatterns {
    struct Bucket {
        private(set) var count = 0
        private var seconds = 0
        private var weighted = 0.0
        var average: Double { seconds > 0 ? weighted / Double(seconds) : 0 }

        mutating func add(_ focus: Int, seconds: Int) {
            count += 1
            self.seconds += seconds
            weighted += Double(focus) * Double(seconds)
        }
    }

    let times: [Bucket]
    let lengths: [Bucket]
    var count: Int { times.reduce(0) { $0 + $1.count } }

    init?(samples: [InsightSample], calendar: Calendar = .current) {
        var times = Array(repeating: Bucket(), count: 3)
        var lengths = times
        for sample in samples {
            guard let focus = sample.visualFocus, sample.seconds > 0 else { continue }
            let hour = calendar.component(.hour, from: sample.date)
            let time = PracticeWindowBucket(hour: hour).sortOrder
            let length = sample.seconds < 1800 ? 0 : sample.seconds < 3600 ? 1 : 2
            times[time].add(focus, seconds: sample.seconds)
            lengths[length].add(focus, seconds: sample.seconds)
        }
        guard (times + lengths).allSatisfy({ $0.count >= 3 }) else { return nil }
        self.times = times
        self.lengths = lengths
    }

    static func highest(in buckets: [Bucket]) -> Int? {
        let averages = buckets.map(\.average)
        guard let highest = averages.max(), averages.firstIndex(of: highest) == averages.lastIndex(of: highest) else { return nil }
        return averages.firstIndex(of: highest)
    }
}
