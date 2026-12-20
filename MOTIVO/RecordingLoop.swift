import SwiftUI

/// Seconds on the original timeline. A saved passage never starts playback
/// or carries a speed, zoom or playhead position into the next visit.
struct RecordingLoop: Hashable, Codable, Sendable {
    let a: Double
    let b: Double
    let duration: Double

    init?(_ passage: AudioPassage, duration: Double) {
        guard let range = passage.range, duration.isFinite,
              range.lowerBound >= 0, range.upperBound <= duration else { return nil }
        self.a = range.lowerBound
        self.b = range.upperBound
        self.duration = duration
    }

    func suspended(for seconds: Double) -> AudioPassage? {
        // A replacement may arrive from another device under the same ID.
        guard abs(seconds - duration) < 0.01, a >= 0, b <= seconds,
              b >= a + AudioPassage.minimum else { return nil }
        var passage = AudioPassage(isOpen: true)
        passage.move(.a, to: a, duration: seconds)
        passage.move(.b, to: b, duration: seconds)
        passage.toggleLoop()
        return passage
    }

    private init(a: Double, b: Double, duration: Double) {
        self.a = a
        self.b = b
        self.duration = duration
    }

    static func binding(for id: UUID, defaults: UserDefaults = .standard) -> Binding<Self?> {
        let key = "Journal.audioLoop.\(id.uuidString)"
        return Binding(get: {
            guard let values = defaults.array(forKey: key) as? [Double], values.count == 3 else { return nil }
            return Self(a: values[0], b: values[1], duration: values[2])
        }, set: { loop in
            if let loop {
                defaults.set([loop.a, loop.b, loop.duration], forKey: key)
            } else {
                defaults.removeObject(forKey: key)
            }
        })
    }

    static func save(_ attachments: [StagedAttachment], after attempt: AttachmentCommitAttempt,
                     defaults: UserDefaults = .standard) {
        for clip in attachments where clip.kind == .audio {
            guard let loop = clip.practiceLoop, let id = attempt.stagedToFinalID[clip.id] else { continue }
            binding(for: id, defaults: defaults).wrappedValue = loop
        }
    }
}

extension EnvironmentValues {
    /// The owner decides which recordings have a memory. Direct deliveries
    /// and Feed pages have no binding. A file preview holds its choice in RAM.
    @Entry var recordingLoops: [URL: Binding<RecordingLoop?>] = [:]
    @Entry var pauseForAudioEditor = false
}
