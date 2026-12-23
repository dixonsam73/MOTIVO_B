#if DEBUG && !SYNCTEST
import MusicKit
import SwiftUI

struct MusicTrack {
    let title: String
    let credits: String
    let artwork: Artwork?
    @Bindable var playback: MusicPractice
    @Binding var timeline: MusicTimeline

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

    func labels(_ size: CGFloat, creditsSize: CGFloat, leading: Bool = false) -> some View {
        VStack(alignment: leading ? .leading : .center, spacing: 4) {
            Text(title)
                .font(.system(size: size, weight: .semibold))
                .tracking(leading ? -0.45 : -0.9)
                .lineLimit(leading ? 1 : 2)
            Text(credits)
                .font(.system(size: creditsSize))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .minimumScaleFactor(0.8)
        .multilineTextAlignment(leading ? .leading : .center)
        .accessibilityElement(children: .combine)
    }

    func header(_ side: CGFloat, titleSize: CGFloat, creditsSize: CGFloat = 15) -> some View {
        HStack(spacing: side < 50 ? 10 : 16) {
            cover(side)
            labels(titleSize, creditsSize: creditsSize, leading: true)
        }
    }
}

/// The transport stays put. Reserve space for the wheel first, then fit
/// the artwork, clock and single time bar in the space above it.
@MainActor
struct MusicLayout {
    let size: CGSize
    let loop: Bool
    let wheel: Bool
    var landscape: Bool { size.height < 460 }
    var short: Bool { !landscape && size.height < 535 }
    var deck: CGFloat { size.height - (landscape ? 36 : short ? 98 : 122) }
    var room: CGFloat { deck - (wheel ? PlaybackSpeedWheel.height + (short ? 42 : 52) : 40) }
    var inlineHeader: Bool { wheel && room < 276 }
    var bar: CGFloat {
        if landscape {
            if !loop { return deck * (wheel ? 0.44 : 0.606) }
            return deck * (wheel ? 0.383 : 0.472)
        }
        if !loop { return room * (wheel ? 0.783 : 0.80) }
        return min(room * (wheel ? 0.567 : 0.699), points - 78)
    }
    var clock: CGFloat {
        if landscape { return deck * (wheel ? 0.136 : 0.145) }
        if inlineHeader { return 24 }
        return min(room * (wheel ? 0.366 : 0.557), bar - 64)
    }
    var points: CGFloat {
        if landscape { return wheel ? bar + 35 : deck * 0.70 }
        return wheel ? min(room - 22, max(room * 0.829, 162)) : room * 0.89
    }
    var wheelCentre: CGFloat {
        landscape ? deck * (loop ? 0.735 : 0.70) : room + PlaybackSpeedWheel.height / 2
    }
    var wheelSize: CGSize {
        let w = size.width
        if landscape {
            return CGSize(width: min(722, w * (w < 704 ? 0.91 : 0.90)), height: 87)
        }
        return CGSize(width: min(346, w - 28), height: PlaybackSpeedWheel.height)
    }

    var margin: CGFloat {
        landscape ? (size.width < 704 ? 37 : 66) : size.width * 0.07
    }

    var touchArea: MusicTouchArea {
        guard loop else { return MusicTouchArea(side: 22, above: 22, below: 22) }
        if landscape {
            // With the wheel open the point buttons sit over the centre of
            // the band. Keep both sides available for a finger or pinch.
            return MusicTouchArea(side: margin - 12,
                                  above: min(wheel ? 56 : 82, max(48, bar - clock - 27)),
                                  below: wheel ? min(81, wheelCentre - wheelSize.height / 2 - bar) : min(55, points - 22 - bar))
        }
        return MusicTouchArea(side: max(22, margin - 5),
                              above: min(wheel ? 58 : 62, max(48, bar - clock - 15)),
                              below: min(wheel ? 74 : 83, points - 24 - bar))
    }
}

extension ListeningPlayer {
    func musicLayout(_ track: MusicTrack) -> some View {
        let wheel = speedWheelTarget.wrappedValue != nil
        return GeometryReader { proxy in
            let layout = MusicLayout(size: proxy.size, loop: passage.isOpen, wheel: wheel)
            if wheel {
                Color.clear.contentShape(Rectangle()).onTapGesture { speedWheelTarget.wrappedValue = nil }
            }
            if proxy.size.width > 0, layout.deck > 0 {
                if layout.landscape {
                    landscapeSong(track, layout)
                } else {
                    portraitSong(track, layout)
                }
            }
        }
    }

    @ViewBuilder
    private func portraitSong(_ track: MusicTrack, _ layout: MusicLayout) -> some View {
        let w = layout.size.width
        let mid = w / 2
        let room = layout.room
        if !layout.loop && !layout.wheel {
            VStack(spacing: w * 0.065) {
                track.cover(min(w * 0.64, room * 0.46))
                track.labels(26, creditsSize: 17)
            }
            .frame(width: w * 0.9)
            .position(x: mid, y: room * 0.351)
            .allowsHitTesting(false)
        } else if layout.inlineHeader {
            HStack {
                track.header(40, titleSize: 17, creditsSize: 14)
                if layout.loop {
                    Spacer(minLength: 6)
                    musicClock(18, track.timeline)
                }
            }
            .frame(width: w * 0.91)
            .position(x: mid, y: 24)
            .allowsHitTesting(false)
        } else if layout.loop && layout.wheel {
            track.header(min(79, room * 0.211), titleSize: 21)
                .frame(width: w * 0.90)
                .position(x: mid, y: room * 0.149)
                .allowsHitTesting(false)
        } else {
            let top: CGFloat = layout.loop ? 15 : 12
            let height = (layout.loop ? layout.clock - 21 : layout.bar - 26) - top
            let side = layout.loop ? min(w * 0.463, layout.clock - 116) : min(w * 0.40, layout.bar - 122)
            VStack(spacing: min(18, room * 0.045)) {
                track.cover(max(44, side))
                track.labels(layout.loop ? 23 : 22, creditsSize: 16)
            }
            .frame(width: w * 0.90, height: max(1, height), alignment: .top)
            .position(x: mid, y: top + height / 2)
            .allowsHitTesting(false)
        }
        timeBar(track, layout)
        if layout.loop {
            if !layout.inlineHeader {
                musicClock(25, track.timeline).position(x: mid, y: layout.clock)
            }
            MusicZoomMenu(timeline: track.$timeline, playback: track.playback, loop: passage.range)
                .position(x: mid, y: layout.bar + 33)
            musicPoints(track.timeline, inline: false).frame(width: min(336, w - 36))
                .position(x: mid, y: layout.points)
        }
        if layout.wheel {
            PlaybackSpeedWheel(rate: track.$playback.rate, layout: .song)
                .frame(width: layout.wheelSize.width, height: layout.wheelSize.height)
                .position(x: mid, y: layout.wheelCentre)
                .accessibilityAction(.escape) { speedWheelTarget.wrappedValue = nil }
        }
        transport(wide: false, compact: false)
            .frame(width: min(w - 40, 400))
            .position(x: mid, y: layout.deck)
        HStack(spacing: 13) {
            speed(103)
            loopButton(wide: false, song: true)
        }
        .position(x: mid, y: layout.size.height - (layout.short ? 33 : 42))
    }

    @ViewBuilder
    private func landscapeSong(_ track: MusicTrack, _ layout: MusicLayout) -> some View {
        let w = layout.size.width
        let mid = w / 2
        let narrow = w < 704
        let margin = layout.margin
        if !layout.loop && !layout.wheel {
            let side = min(w * (narrow ? 0.28 : 0.26), layout.deck * 0.655)
            let centre = w * (narrow ? 0.712 : 0.681)
            let width = w * (narrow ? 0.456 : 0.439)
            track.cover(side)
                .position(x: w * (narrow ? 0.14 : 0.13) + side / 2, y: layout.deck * 0.446)
            track.labels(narrow ? 23 : 25, creditsSize: narrow ? 15 : 17)
                .frame(width: width)
                .position(x: centre, y: layout.deck * 0.34)
            timeBar(track, layout, width: width, centre: centre)
        } else {
            timeBar(track, layout)
            if layout.loop {
                HStack(spacing: 12) {
                    track.header(min(layout.deck * 0.157, narrow ? 45 : 54),
                                 titleSize: narrow ? 18 : 20, creditsSize: narrow ? 14 : 15)
                    // Reserve space for the zoom menu in the navigation bar.
                    Spacer(minLength: 120)
                    musicClock(narrow ? 20 : 24, track.timeline)
                        .frame(minWidth: narrow ? 80 : 100, alignment: .trailing)
                }
                .padding(.leading, narrow ? 81 : 111)
                .padding(.trailing, margin)
                .frame(width: w)
                .position(x: mid, y: layout.clock)
                .allowsHitTesting(false)
                musicPoints(track.timeline, inline: layout.wheel)
                    .frame(width: layout.wheel ? min(296, w - 190) : 360)
                    .position(x: mid, y: layout.points)
            } else {
                track.header(min(72, layout.deck * 0.21), titleSize: 22, creditsSize: 16)
                    .frame(width: w - (narrow ? 160 : 222))
                    .position(x: mid, y: layout.deck * 0.188)
                    .allowsHitTesting(false)
            }
            if layout.wheel {
                PlaybackSpeedWheel(rate: track.$playback.rate, layout: .songLandscape)
                    .frame(width: layout.wheelSize.width, height: layout.wheelSize.height)
                    .position(x: mid, y: layout.wheelCentre)
                    .accessibilityAction(.escape) { speedWheelTarget.wrappedValue = nil }
            }
        }
        HStack(spacing: w < 530 ? 6 : 14) {
            speed(w < 530 ? 74 : 98)
            transport(wide: false, compact: true)
            loopButton(wide: false, width: w < 530 ? 78 : 108, song: true)
        }
        .position(x: mid, y: layout.deck)
    }

    private func timeBar(_ track: MusicTrack, _ layout: MusicLayout, width: CGFloat? = nil,
                         centre: CGFloat? = nil) -> some View {
        let area = layout.touchArea
        let rail = width ?? (layout.size.width - 2 * layout.margin)
        return MusicTimeBar(area: area, duration: duration, position: position, passage: $passage,
                            timeline: track.$timeline, scrub: scrub)
            .frame(width: rail + 2 * area.side)
            .position(x: centre ?? layout.size.width / 2, y: layout.bar + area.height / 2 - area.above)
    }

    private func musicClock(_ size: CGFloat, _ timeline: MusicTimeline) -> some View {
        let time = timeline.edit?.time ?? position
        return Text(AudioWindow.practiceTime(time))
            .font(.system(size: size, weight: .medium).monospacedDigit())
            .tracking(-size * 0.025)
            .foregroundStyle(timeline.edit != nil ? green : timeline.inspecting ? ink : Color.primary.opacity(0.88))
            .fixedSize()
            .allowsHitTesting(false)
            .accessibilityLabel("Elapsed time")
            .accessibilityValue(PlaybackAccessibility.spokenDuration(time))
    }

    private func musicPoints(_ timeline: MusicTimeline, inline: Bool) -> some View {
        let preview = timeline.preview(passage, duration: duration)
        return HStack(spacing: 9) {
            musicPoint(.a, time: preview.a, inline: inline)
            musicPoint(.b, time: preview.b, inline: inline)
            Button { passage = AudioPassage() } label: {
                Text("Clear").foregroundStyle(ink)
                    .frame(width: inline ? 64 : 62, height: 44).contentShape(Rectangle())
            }
            .disabled(passage.a == nil)
            .accessibilityLabel("Clear loop")
        }
        .font(.system(size: 14.5, weight: .medium).monospacedDigit())
        .buttonStyle(.plain)
    }

    private func musicPoint(_ point: AudioPassage.Point, time: Double?, inline: Bool) -> some View {
        let start = point == .a
        let label = start ? "Set start" : "Set end"
        let tint = time == nil ? ink : green
        let fill = time == nil ? ListeningStyle.mist(scheme) : green.opacity(0.09)
        return Button { mark(point) } label: {
            HStack(spacing: 8) {
                Text(start ? "A" : "B").font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 21, height: 21)
                    .background(tint, in: RoundedRectangle(cornerRadius: 6))
                Text(time.map(AudioWindow.practiceTime) ?? label)
                    .lineLimit(1).minimumScaleFactor(0.72)
                    .foregroundStyle(tint)
            }
            .frame(maxWidth: .infinity).frame(height: 44)
            .background(inline ? Color.clear : fill, in: Capsule())
            .contentShape(Rectangle())
        }
        .disabled(!passage.canMark(point, at: position, duration: duration))
        .accessibilityLabel(label)
        .accessibilityValue(time.map(AudioWindow.practiceTime) ?? "")
    }
}
#endif
