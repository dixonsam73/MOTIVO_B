import SwiftUI

enum ListeningStyle {
    static func slate(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.65, green: 0.78, blue: 0.90) : Color(red: 0.25, green: 0.37, blue: 0.48)
    }
    static func mist(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.10) : Color(red: 0.90, green: 0.91, blue: 0.91)
    }
    static func green(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.55, green: 0.82, blue: 0.67) : Theme.Colors.primaryAction
    }
}

/// The transport is tied to the existing viewer's playback session. The
/// waveform, loop and magnification add no editing or persistence actions.
struct ListeningPlayer<Speed: View, Route: View>: View {
    let waveform: RecordingWaveform?
    let duration: Double
    let position: Double
    let playing: Bool
    let muted: Bool
    let allowsZoom: Bool
    let allowsLoop: Bool
    @Binding var passage: AudioPassage
    let togglePlayback: () -> Void
    let toggleMute: (() -> Void)?
    let jump: (Double) -> Void
    let scrub: (Double, Bool) -> Void
    let activate: () -> Void
    let speed: (CGFloat) -> Speed
    let route: Route
    var video: ListeningVideo? = nil
    #if DEBUG && !SYNCTEST
    var music: MusicTrack? = nil
    #endif

    @State var window = AudioWindow()
    @State var pinch: AudioWindow.Pinch?
    @Environment(\.colorScheme) var scheme
    @Environment(\.speedWheelTarget) var speedWheelTarget
    var ink: Color { ListeningStyle.slate(scheme) }
    var green: Color { ListeningStyle.green(scheme) }

    @State var panelAtTop = false
    @GestureState var videoScrubTime: Double?

    var body: some View {
        Group {
            if let video {
                videoLayout(video)
            } else {
                #if DEBUG && !SYNCTEST
                if let music { musicLayout(music) } else { audioLayout }
                #else
                audioLayout
                #endif
            }
        }
        .onChange(of: position) { previous, t in
            // Do not snap a pinch away from a passage the listener is inspecting.
            guard pinch == nil, window.visible(duration).contains(previous) else { return }
            window.follow(t, duration: duration)
        }
        .onDisappear {
            pinch = nil
            window = AudioWindow()
            panelAtTop = false
        }
    }

    private var audioLayout: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height
            let compact = h < 460
            let wide = w >= 1060 && !compact
            let adjusting = speedWheelTarget.wrappedValue != nil && !wide && !compact
            let wheelTop = h - 64 - SpeedButtonAnchor.transportGap - PlaybackSpeedWheel.height
            let zoomed = window.detail != nil
            let largeOverview = !compact && w >= 740
            let mid = w / 2
            let timelineWidth = wide ? min(w - 116, 1026) : min(w - 44, 740)
            let deckY = wide ? h * 0.85 : h - (compact ? 36 : 122)
            let pointsY = deckY - min(100, h * 0.129)
            let overviewY = wide ? h * 0.65 : compact ? deckY - 54 : min(h * 0.64, pointsY - 52)
            let fullHeight = compact ? max(30, min(h * 0.15, zoomed ? 44 : 60)) :
                wide ? min(h * 0.21, zoomed ? 138 : 163) : min(h * 0.15, 118)
            let waveHeight = adjusting ? min(fullHeight, max(34, (wheelTop - 172) * 0.46)) : fullHeight
            let normalY = compact ? (h - 12) * 0.53 : wide ? h * 0.505 : h * 0.465
            let room = overviewY - waveHeight / 2 - (compact ? 57 : 74)
            let restingY = zoomed ? (wide ? h * 0.42 : min(normalY, room)) : normalY
            let waveY = adjusting ? min(normalY, wheelTop - waveHeight / 2 - 51) : restingY
            let clockY = compact ? 75 : wide ? h * (zoomed ? 0.19 : 0.23) :
                h * 0.265 - max(0, normalY - waveY) * 0.75

            Text(AudioWindow.timestamp(position))
                .font(.system(size: compact ? 29 : wide ? 69 : h < 630 ? 40 : 49, weight: .medium))
                .tracking(compact ? -0.8 : wide ? -2.45 : -1.85)
                .monospacedDigit()
                .foregroundStyle(Color.primary.opacity(0.88))
                .accessibilityLabel("Elapsed time")
                .accessibilityValue(PlaybackAccessibility.spokenDuration(position))
                .position(x: compact && passage.isOpen ? w * 0.20 : mid, y: clockY)
                .opacity(adjusting && wheelTop < 260 ? 0 : 1)
                .animation(.easeInOut(duration: 0.16), value: zoomed)

            ListeningTimeline(waveform: waveform, duration: duration, position: position,
                              zoomEnabled: allowsZoom, wide: wide, waveHeight: waveHeight,
                              passage: $passage, window: $window, pinch: $pinch, scrub: scrub)
                .frame(width: max(1, timelineWidth), height: waveHeight + 96)
                .position(x: mid, y: waveY)
                .opacity(adjusting && wheelTop < 214 ? 0 : 1)
                .animation(.easeInOut(duration: 0.16), value: zoomed)

            if zoomed && !adjusting {
                RecordingOverview(waveform: waveform, duration: duration, wide: largeOverview,
                                  window: $window, scrub: scrub)
                    .frame(width: timelineWidth, height: largeOverview ? 52 : 44)
                    .position(x: mid, y: overviewY)
            }

            if wide || compact {
                HStack(spacing: wide ? 51 : 14) {
                    speed(wide ? 119 : 91)
                    transport(wide: wide, compact: compact)
                    if allowsLoop {
                        loopButton(wide: wide)
                            .opacity(wide && passage.isOpen && passage.b == nil ? 0 : 1)
                            .accessibilityHidden(wide && passage.isOpen && passage.b == nil)
                            .overlay(alignment: .leading) {
                                if wide && passage.isOpen {
                                    if passage.b == nil {
                                        points(wide: true).frame(width: 306).offset(x: -34)
                                    } else {
                                        clear.offset(x: 136)
                                    }
                                }
                            }
                    }
                }
                .position(x: mid, y: deckY)
                if compact && passage.isOpen {
                    points(wide: false).frame(width: min(322, w * 0.58)).position(x: w * 0.66, y: 80)
                }
            } else {
                if passage.isOpen && !adjusting {
                    points(wide: false)
                        .frame(width: min(358, w - 36))
                        .position(x: mid, y: pointsY)
                }
                transport(wide: false, compact: false)
                    .frame(width: min(w - 40, 400))
                    .position(x: mid, y: deckY)
                HStack(spacing: 13) {
                    speed(103)
                        .environment(\.speedWheelClearance, SpeedButtonAnchor.transportGap)
                    if allowsLoop { loopButton(wide: false) }
                }
                .position(x: mid, y: h - 42)
            }
        }
    }

    func transport(wide: Bool, compact: Bool) -> some View {
        let outer: CGFloat = wide ? 49 : 44
        let skip: CGFloat = wide ? 55 : compact ? 44 : 49
        let main: CGFloat = wide ? 72 : compact ? 54 : 63
        return HStack(spacing: wide ? 24 : compact ? 10 : 0) {
            Group {
                if let toggleMute {
                    circle(muted ? "speaker.slash.fill" : "speaker.wave.2.fill", outer, action: toggleMute)
                        .accessibilityLabel(muted ? "Unmute" : "Mute")
                } else {
                    circle("backward.end.fill", outer) { jump(-duration) }
                        .accessibilityLabel("Return to start")
                }
            }
            .padding(.trailing, wide ? 8 : 0)
            if !wide && !compact { Spacer(minLength: 0) }
            circle("gobackward.10", skip) { jump(-10) }
                .accessibilityLabel("Skip back 10 seconds")
            if !wide && !compact { Spacer(minLength: 0) }
            circle(playing ? "pause.fill" : "play.fill", main, primary: true, action: togglePlayback)
                .accessibilityLabel(playing ? "Pause" : "Play")
            if !wide && !compact { Spacer(minLength: 0) }
            circle("goforward.10", skip) { jump(10) }
                .accessibilityLabel("Skip forward 10 seconds")
            if !wide && !compact { Spacer(minLength: 0) }
            route
                .frame(width: outer, height: outer)
                .background(Theme.Colors.surface(scheme), in: Circle())
                .shadow(color: .black.opacity(0.09), radius: 4, y: 2)
                .padding(.leading, wide ? 8 : 0)
        }
        .buttonStyle(.plain)
    }

    func circle(_ symbol: String, _ size: CGFloat, primary: Bool = false, flat: Bool = false,
                        action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * (primary ? 0.38 : 0.44), weight: .semibold))
                .foregroundStyle(primary ? .white : ink)
                .frame(width: size, height: size)
                .background(primary ? Theme.Colors.primaryAction : flat ? .clear : Theme.Colors.surface(scheme), in: Circle())
                .shadow(color: .black.opacity(0.09), radius: 4, y: 2)
                .contentShape(Circle())
        }
    }

    func loopButton(wide: Bool, width: CGFloat? = nil, song: Bool = false) -> some View {
        let open = passage.isOpen && !song
        let active = passage.repeatingRange != nil
        let selected = active || (song && passage.isOpen && passage.b == nil)
        let small = (width ?? 111) < 80
        return Button {
            passage.toggleLoop()
            if let range = passage.repeatingRange {
                if !song { window.reveal(range, duration: duration) }
                activate()
            }
        } label: {
            HStack(spacing: small ? 4 : 7) {
                if !small || !active { Image(systemName: "repeat") }
                Text(active ? "Looping" : "Loop").lineLimit(1).minimumScaleFactor(0.8)
            }
            .font(.system(size: wide ? 16 : small ? 14 : 15, weight: .semibold))
            .foregroundStyle(selected ? .white : open ? green : ink)
            .frame(width: width ?? (wide ? 119 : 111), height: wide ? 46 : width == nil || song ? 44 : 36)
            .background(selected ? Theme.Colors.primaryAction : open ?
                        green.opacity(0.07) : ListeningStyle.mist(scheme), in: Capsule())
            .overlay { if open && !active { Capsule().stroke(green.opacity(0.5)) } }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(duration < AudioPassage.minimum)
        .accessibilityHint(active ? "Stop repeating and keep the loop points" :
            passage.isSuspended ? "Resume repeating from the start of the passage" :
            passage.isOpen ? "Close loop controls" : "Show loop controls")
    }

    private var clear: some View {
        Button { passage = AudioPassage(isOpen: true) } label: {
            Text("Clear").font(.system(size: 15, weight: .medium))
                .foregroundStyle(ink)
                .frame(width: video != nil ? 50 : 58, height: video != nil ? 44 : 46).contentShape(Rectangle())
        }
        .disabled(passage.a == nil)
        .accessibilityLabel("Clear loop")
    }

    func points(wide: Bool) -> some View {
        HStack(spacing: video != nil ? 7 : wide ? 12 : 10) {
            point(.a, wide: wide)
            point(.b, wide: wide)
            if wide {
                Button { passage = AudioPassage() } label: {
                    Image(systemName: "xmark").foregroundStyle(ink).frame(width: 44, height: 46)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Close loop controls")
            } else { clear }
        }
        .buttonStyle(.plain)
    }

    func mark(_ point: AudioPassage.Point) {
        let firstEnd = point == .b && passage.b == nil
        passage.move(point, to: position, duration: duration)
        if firstEnd { activate() }
    }

    private func point(_ point: AudioPassage.Point, wide: Bool) -> some View {
        let start = point == .a
        let value = start ? passage.a : passage.b
        let label = start ? "Set start" : "Set end"
        let color = value == nil ? ink : green
        return Button { mark(point) } label: {
            HStack(spacing: video != nil ? 4 : 8) {
                Text(start ? "A" : "B")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: video != nil ? 19 : 23, height: video != nil ? 20 : 23)
                    .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 7))
                Text(value.map(AudioWindow.timestamp) ?? label)
                    .font(.system(size: video != nil ? 14 : value == nil ? 15 : 16, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(value == nil ? ink : .primary)
                    .lineLimit(1).minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity).frame(height: video != nil ? 44 : wide ? 46 : 48)
            .background(Theme.Colors.surface(scheme), in: RoundedRectangle(cornerRadius: 15))
            .overlay { RoundedRectangle(cornerRadius: 15).stroke(Theme.Colors.stroke(scheme)) }
        }
        .disabled(!passage.canMark(point, at: position, duration: duration))
        .accessibilityLabel(label)
        .accessibilityValue(value.map(PlaybackAccessibility.spokenDuration) ?? "")
    }
}
