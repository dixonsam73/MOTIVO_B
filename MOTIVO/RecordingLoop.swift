import AVFoundation
import SwiftUI

/// All player controls use the same clock before and after Play. Build 2230
/// could also store the asset's packet-rounded duration before the first Play.
struct RecordingTimeline: Sendable {
    let duration: Double
    let legacyDuration: Double?

    static func load(_ file: URL, saved: RecordingLoop?) async -> Self {
        let playerSeconds = await Task.detached(priority: .userInitiated) {
            (try? AVAudioPlayer(contentsOf: file).duration) ?? 0
        }.value
        if playerSeconds.isFinite, playerSeconds > 0,
           saved == nil || saved?.suspended(for: playerSeconds) != nil {
            return Self(duration: playerSeconds, legacyDuration: nil)
        }
        let assetSeconds = try? await AVURLAsset(url: file).load(.duration).seconds
        let fallback = assetSeconds.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
        return Self(duration: playerSeconds.isFinite && playerSeconds > 0 ? playerSeconds : fallback ?? 0,
                    legacyDuration: fallback)
    }
}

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

    func suspended(for seconds: Double, legacyDuration: Double? = nil) -> AudioPassage? {
        // Match only a clock measured from THIS file. A trim or a different
        // recording must not inherit a loop just because it is a similar length.
        let legacyMatch = legacyDuration.map { abs($0 - duration) < 0.01 } ?? false
        guard seconds.isFinite, (abs(seconds - duration) < 0.01 || legacyMatch),
              a >= 0, b <= duration, min(b, seconds) >= a + AudioPassage.minimum else { return nil }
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
