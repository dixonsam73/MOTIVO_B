import CoreData

/// The key includes the instrument so two uses of the same thread never
/// compare recordings made on different instruments.
struct InsightRecordingPair: Identifiable, Equatable, Sendable {
    struct Key: Hashable, Sendable {
        let thread: String
        let instrument: String
    }

    struct Clip: Equatable, Sendable {
        let date: Date
        let url: URL
        var key: String { url.path }
    }

    struct Candidate: Sendable {
        let group: Key
        let date: Date
        let created: Date
        let path: String
    }

    let id: Key
    let earlier: Clip
    let later: Clip
    let months: Int

    // “Now” belongs to the selected period. “Then” can come from the
    // whole journal, even for a week or month shorter than the minimum gap.
    static func visible(_ pairs: [Self], in range: StatsRange, now: Date = .now,
                        calendar: Calendar = .current) -> [Self] {
        let bounds = StatsHelper.dateBounds(for: range, now: now, cal: calendar)
        guard let start = bounds.start, let end = bounds.end else { return pairs }
        return pairs.filter { start <= $0.later.date && $0.later.date < end }
    }

    /// Only cross the context boundary with values. No relationship faults or
    /// media lookups are needed when changing the selected Insights period.
    @MainActor
    static func candidates(in context: NSManagedObjectContext, owner: String,
                           instrument: (Session) -> String?) -> [Candidate] {
        guard !owner.isEmpty else { return [] }
        let request = NSFetchRequest<Attachment>(entityName: "Attachment")
        request.predicate = NSPredicate(format: "kind == 'audio' AND session.ownerUserID == %@", owner)
        request.relationshipKeyPathsForPrefetching = ["session"]
        return ((try? context.fetch(request)) ?? []).compactMap { attachment in
            guard let session = attachment.session, !session.isThought,
                  attachment.ownerUserID?.isEmpty != false || attachment.ownerUserID == owner,
                  let date = session.timestamp, let path = attachment.fileURL,
                  path.hasPrefix("/") || path.hasPrefix("file:"),
                  let thread = session.threadLabel?.trimmingCharacters(in: .whitespacesAndNewlines), !thread.isEmpty,
                  let label = instrument(session), !label.isEmpty else { return nil }
            return Candidate(group: .init(thread: thread, instrument: label), date: date,
                             created: attachment.createdAt ?? date, path: path)
        }
    }

    static func available(from candidates: [Candidate], calendar: Calendar = .current) async -> [Self] {
        var pairs: [Self] = []
        for (group, options) in Dictionary(grouping: candidates, by: \.group) where options.count > 1 {
            guard !Task.isCancelled else { return [] }
            let ordered = options.sorted { ($0.date, $0.created, $0.path) < ($1.date, $1.created, $1.path) }
            func clip(_ candidate: Candidate) -> Clip? {
                guard let url = AttachmentPathResolver.resolve(candidate.path)?.standardizedFileURL,
                      let file = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
                      file.isRegularFile == true, (file.fileSize ?? 0) > 0 else { return nil }
                return Clip(date: candidate.date, url: url)
            }
            guard let earlier = ordered.lazy.compactMap(clip).first,
                  let later = ordered.reversed().lazy.compactMap(clip).first(where: { $0.url != earlier.url }) else { continue }
            let start = calendar.startOfDay(for: earlier.date)
            let end = calendar.startOfDay(for: later.date)
            let months = calendar.dateComponents([.month], from: start, to: end).month ?? 0
            guard months >= 1 else { continue }
            pairs.append(Self(id: group, earlier: earlier, later: later, months: months))
        }
        return pairs.sorted {
            if $0.later.date != $1.later.date { return $0.later.date > $1.later.date }
            return ($0.id.thread, $0.id.instrument) < ($1.id.thread, $1.id.instrument)
        }
    }
}
