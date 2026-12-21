#if DEBUG && !SYNCTEST
import MusicKit
import SwiftUI

struct MusicTrack {
    let title: String
    let credits: String
    let artwork: Artwork?

    func cover(_ side: CGFloat) -> some View {
        Group {
            if let artwork {
                ArtworkImage(artwork, width: side, height: side)
            } else {
                Image(systemName: "music.note")
                    .font(.system(size: side * 0.38))
                    .foregroundStyle(.secondary)
                    .frame(width: side, height: side)
                    .background(.quaternary)
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: side * 0.12))
        .shadow(color: .black.opacity(side > 100 ? 0.13 : 0.05), radius: side * 0.04, y: side * 0.025)
        .accessibilityHidden(true)
    }

    func labels(small: Bool) -> some View {
        VStack(alignment: small ? .leading : .center, spacing: 4) {
            Text(title)
                .font(.system(size: small ? 19 : 26, weight: .semibold))
                .tracking(small ? -0.45 : -0.9)
                .lineLimit(small ? 1 : 2)
            Text(credits)
                .font(.system(size: small ? 15 : 17))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .minimumScaleFactor(0.8)
        .multilineTextAlignment(small ? .leading : .center)
        .accessibilityElement(children: .combine)
    }

    func header(_ side: CGFloat) -> some View {
        HStack(spacing: 16) {
            cover(side)
            labels(small: true)
        }
    }
}

extension AudioWindow {
    static func practiceTime(_ time: Double) -> String {
        let tenths = Int(max(0, time) * 10 + 0.000001)
        return timestamp(Double(tenths / 10)) + ".\(tenths % 10)"
    }

    /// Keep both flags in view for short phrases. For a longer passage
    /// stay with the playhead rather than zooming out automatically.
    mutating func focusSong(at time: Double, duration: Double, loop: Range<Double>?, span: Double = 20) {
        var centre = time
        if let loop, loop.upperBound - loop.lowerBound <= span * 0.86 {
            centre = (loop.lowerBound + loop.upperBound) / 2
        }
        zoom(around: centre.rounded(), duration: duration, span: span)
    }

    func nextSongSpan(duration: Double) -> Double {
        let range = visible(duration)
        let span = (range.upperBound - range.lowerBound).rounded()
        if span <= 10 { return 60 }
        if span <= 20 { return 10 }
        return 20
    }
}

extension ListeningPlayer {
    func musicLayout(_ track: MusicTrack) -> some View {
        let wheel = speedWheelTarget.wrappedValue != nil
        let practising = passage.isOpen || wheel
        return GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height
            let mid = w / 2
            if h < 460 {
                landscapeSong(track, size: proxy.size, wheel: wheel)
                HStack(spacing: 14) {
                    speed(91)
                    transport(wide: false, compact: true)
                    loopButton(wide: false, song: true)
                }
                .position(x: mid, y: h - 36)
            } else {
                // Keep the deck anchored when switching from the cover to the ruler.
                let available = h - 162
                if practising {
                    let room = wheel ? h - 64 - SpeedButtonAnchor.transportGap - PlaybackSpeedWheel.height : available
                    let wave = wheel ? min(86, max(30, room * 0.4 - 68)) : available * 0.147
                    track.header(min(w * (wheel ? 0.12 : 0.17), room * 0.13))
                        .frame(width: w * 0.9)
                        .position(x: mid, y: max(26, room * (wheel ? 0.082 : 0.098)))
                    musicClock(min(48, room * (wheel ? 0.125 : 0.09)))
                        .position(x: mid, y: room * (wheel ? 0.352 : 0.266))
                    songRuler(height: wave)
                        .frame(width: w * 0.868)
                        .position(x: mid, y: wheel ? room - wave / 2 - 64 : room * 0.5)
                    if !wheel {
                        songRail(overview: true)
                            .frame(width: w * 0.86)
                            .position(x: mid, y: room * 0.732)
                        musicPoints.frame(width: w * 0.85)
                            .position(x: mid, y: room * 0.885)
                    }
                } else {
                    VStack(spacing: w * 0.065) {
                        track.cover(min(w * 0.64, available * 0.46))
                        track.labels(small: false)
                    }
                    .frame(width: w * 0.9)
                    .position(x: mid, y: available * 0.351)
                    songRail(overview: false)
                        .frame(width: w * 0.86)
                        .position(x: mid, y: available * 0.80)
                }
                transport(wide: false, compact: false)
                    .frame(width: min(w - 40, 400))
                    .position(x: mid, y: h - 122)
                HStack(spacing: 13) {
                    speed(103)
                        .environment(\.speedWheelClearance, SpeedButtonAnchor.transportGap)
                    loopButton(wide: false, song: true)
                }
                .position(x: mid, y: h - 42)
            }
        }
        .onAppear {
            window.focusSong(at: position, duration: duration, loop: passage.repeatingRange)
        }
        .onChange(of: practising) { _, open in
            if open { window.centre(on: position.rounded(), duration: duration) }
        }
        .onChange(of: passage.repeatingRange != nil) { _, active in
            guard active, let loop = passage.repeatingRange else { return }
            let detail = window.visible(duration)
            window.focusSong(at: loop.lowerBound, duration: duration, loop: loop,
                             span: detail.upperBound - detail.lowerBound)
        }
    }

    private func landscapeSong(_ track: MusicTrack, size: CGSize, wheel: Bool) -> some View {
        let height = max(1, size.height - 80)
        let width = size.width
        return HStack(spacing: 26) {
            if wheel {
                // The shared speed wheel occupies the left of the compact player.
                Color.clear.frame(width: 346)
                VStack(spacing: 0) {
                    track.header(40)
                    musicClock(28)
                    songRuler(height: max(24, min(60, height - 180)))
                }
            } else if passage.isOpen {
                VStack(spacing: 14) {
                    track.header(46)
                    musicClock(34)
                    songRail(overview: true)
                }
                .frame(width: width * 0.36)
                VStack(spacing: 8) {
                    songRuler(height: max(30, min(70, height - 156)))
                    musicPoints
                }
            } else {
                track.cover(max(1, min(width * 0.31, height - 20)))
                VStack(spacing: 26) {
                    track.labels(small: false)
                    songRail(overview: false)
                }
            }
        }
        .padding(.horizontal, 24)
        .frame(width: width, height: height)
    }

    private func musicClock(_ size: CGFloat) -> some View {
        Text(passage.isOpen ? AudioWindow.practiceTime(position) : AudioWindow.timestamp(position))
            .font(.system(size: size, weight: .medium).monospacedDigit())
            .tracking(-size * 0.04)
            .foregroundStyle(Color.primary.opacity(0.88))
            .accessibilityLabel("Elapsed time")
            .accessibilityValue(PlaybackAccessibility.spokenDuration(position))
    }

    private func songRuler(height: CGFloat) -> some View {
        ListeningTimeline(waveform: nil, duration: duration, position: position, zoomEnabled: true,
                          wide: false, waveHeight: height, passage: $passage, window: $window,
                          pinch: $pinch, scrub: scrub, changeRulerZoom: {
            window.focusSong(at: position, duration: duration, loop: passage.repeatingRange,
                             span: window.nextSongSpan(duration: duration))
        })
        .frame(height: height + 96)
    }

    private func songRail(overview: Bool) -> some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let scale = width / max(0.001, duration)
            let x = min(width, max(0, position * scale))
            let dot: CGFloat = overview ? 9 : 12
            ZStack(alignment: .leading) {
                Capsule().fill(Color(red: 0.835, green: 0.843, blue: 0.835))
                    .frame(height: overview ? 3 : 4.4)
                Capsule().fill(ink).frame(width: x, height: overview ? 3 : 4.4)
                if overview, let detail = window.detail {
                    Capsule().fill(green.opacity(0.25))
                        .frame(width: max(4, scale * (detail.upperBound - detail.lowerBound)), height: 12)
                        .offset(x: scale * detail.lowerBound)
                }
                Circle().fill(ink).frame(width: dot, height: dot)
                    .overlay { Circle().stroke(.white, lineWidth: 1) }
                    .offset(x: x - dot / 2)
                HStack {
                    Text(AudioWindow.timestamp(overview ? 0 : position))
                    Spacer()
                    Text(AudioWindow.timestamp(duration))
                }
                .font(.system(size: 13).monospacedDigit())
                .foregroundStyle(.secondary)
                .offset(y: overview ? 19 : 23)
            }
            .frame(height: 44)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { seekSong($0.location.x / scale, finished: false) }
                .onEnded { seekSong($0.location.x / scale, finished: true) })
        }
        .frame(height: 44)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(overview ? "Whole song" : PlaybackAccessibility.scrubLabel)
        .accessibilityValue(PlaybackAccessibility.scrubValue(elapsed: position, duration: duration))
        .accessibilityAdjustableAction { direction in
            seekSong(position + (direction == .increment ? 1 : -1), finished: true)
        }
    }

    private func seekSong(_ time: Double, finished: Bool) {
        guard duration > 0 else { return }
        let target = min(duration, max(0, time))
        if passage.isOpen {
            window.centre(on: finished ? passage.playbackPosition(target) : target, duration: duration)
        }
        scrub(target, finished)
    }

    private var musicPoints: some View {
        HStack(spacing: 8) {
            musicPoint(.a)
            musicPoint(.b)
            Button { passage = AudioPassage() } label: {
                Text("Clear").foregroundStyle(ink)
                    .frame(width: 65, height: 44).contentShape(Rectangle())
            }
            .disabled(passage.a == nil)
            .accessibilityLabel("Clear loop")
        }
        .font(.system(size: 14.5, weight: .medium).monospacedDigit())
        .buttonStyle(.plain)
    }

    private func musicPoint(_ point: AudioPassage.Point) -> some View {
        let start = point == .a
        let label = start ? "Set start" : "Set end"
        let time = start ? passage.a : passage.b
        let tint = time == nil ? ink : green
        return Button { mark(point) } label: {
            HStack(spacing: 7) {
                Text(start ? "A" : "B").font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 21, height: 21)
                    .background(tint, in: RoundedRectangle(cornerRadius: 6))
                Text(time.map(AudioWindow.practiceTime) ?? label)
                    .lineLimit(1).minimumScaleFactor(0.72)
                    .foregroundStyle(tint)
            }
            .frame(maxWidth: .infinity).frame(height: 44)
            .background(time == nil ? ListeningStyle.mist(scheme) : green.opacity(0.09), in: Capsule())
        }
        .disabled(!passage.canMark(point, at: position, duration: duration))
        .accessibilityLabel(label)
        .accessibilityValue(time.map(AudioWindow.practiceTime) ?? "")
    }
}
#endif
