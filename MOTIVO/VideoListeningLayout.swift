import AVFoundation
import SwiftUI

struct ListeningVideo {
    let url: URL
    let title: String?
    let player: AVPlayer?
    let poster: UIImage?
    let aspectRatio: CGFloat
    let hasEditingTools: Bool
    let controlsVisible: Bool
    let tap: () -> Void
    let interacting: (Bool) -> Void
}

/// Size the picture first. Neither zoom, a loop nor the control panel can
/// take space away from the frame the musician is studying.
struct VideoListeningLayout {
    enum Placement { case overPicture, belowPicture, sides, floating }

    let size: CGSize
    let picture: CGRect
    let placement: Placement
    var wing: CGFloat { picture.minX }

    init(size: CGSize, aspect: CGFloat) {
        self.size = size
        let ratio = aspect.isFinite && aspect > 0 ? aspect : 16.0 / 9
        let w = min(size.width, size.height * ratio)
        let h = w / ratio
        picture = CGRect(x: (size.width - w) / 2, y: (size.height - h) / 2, width: w, height: h)
        if size.width > size.height && ratio > 1 {
            placement = .floating
        } else if size.width > size.height && picture.minX >= 206 {
            placement = .sides
        } else if ratio > 1 && picture.minY >= 298 {
            placement = .belowPicture
        } else {
            placement = .overPicture
        }
    }

    // A short deliberate drag suffices. The panel can only rest on an edge.
    static let snapDistance: CGFloat = 28

    static func snapToTop(fromTop: Bool, translation: CGFloat) -> Bool {
        abs(translation) < snapDistance ? fromTop : translation < 0
    }
}

// The pager can keep neighbours alive. Each page reports only its own layout.
struct VideoPlacementKey: PreferenceKey {
    static var defaultValue: [URL: VideoListeningLayout.Placement] { [:] }
    static func reduce(value: inout [URL: VideoListeningLayout.Placement],
                       nextValue: () -> [URL: VideoListeningLayout.Placement]) {
        value.merge(nextValue(), uniquingKeysWith: { _, latest in latest })
    }
}

/// The pager can inset each page vertically. Resolve the viewer's centre in
/// page coordinates so presentation scaling cannot shift the movie and controls.
struct VideoPageAlignment: ViewModifier {
    let enabled: Bool
    let centreY: CGFloat

    func body(content: Content) -> some View {
        if enabled {
            GeometryReader { page in
                let frame = page.frame(in: .global)
                let fraction = frame.height > 0 ? (centreY - frame.minY) / frame.height : 0.5
                content.position(x: page.size.width / 2, y: page.size.height * fraction)
            }
        } else {
            content
        }
    }
}

extension ListeningPlayer {
    func videoLayout(_ video: ListeningVideo) -> some View {
        GeometryReader { proxy in
            let layout = VideoListeningLayout(size: proxy.size, aspect: video.aspectRatio)
            ZStack {
                ZStack {
                    if let poster = video.poster {
                        Image(uiImage: poster)
                            .resizable().scaledToFit()
                    } else if video.player == nil && !allowsZoom {
                        Image(systemName: "film").imageScale(.large).foregroundStyle(.secondary)
                    }
                    if let player = video.player {
                        AttachmentPlayerLayer(player: player)
                    }
                }
                .frame(width: layout.picture.width, height: layout.picture.height)
                .clipShape(RoundedRectangle(cornerRadius: min(33, layout.picture.width * 0.075)))
                .frame(width: proxy.size.width, height: proxy.size.height)
                .contentShape(Rectangle())
                .onTapGesture(perform: video.tap)
                .accessibilityHidden(true)

                if video.controlsVisible {
                    videoControls(video, layout)
                        .buttonStyle(.plain)
                        .simultaneousGesture(SpatialEventGesture()
                            .onChanged { _ in video.interacting(true) }
                            .onEnded { _ in video.interacting(false) })
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .animation(.easeInOut(duration: 0.22), value: video.controlsVisible)
            .preference(key: VideoPlacementKey.self, value: [video.url: layout.placement])
        }
    }

    @ViewBuilder
    private func videoControls(_ video: ListeningVideo, _ layout: VideoListeningLayout) -> some View {
        switch layout.placement {
        case .overPicture:
            portraitPanel(width: min(526, layout.size.width - 24))
                .padding(.bottom, 23)
                .frame(maxHeight: .infinity, alignment: .bottom)
        case .belowPicture:
            belowPicture(layout)
        case .sides:
            sideControls(layout)
        case .floating:
            FloatingVideoControls(atTop: $panelAtTop, size: layout.size, clearEditingTools: video.hasEditingTools) {
                landscapeBar(video, width: max(1, min(960, layout.size.width - 150)))
            } extras: {
                if window.detail != nil || passage.isOpen {
                    VStack(spacing: 4) {
                        navigator
                        if passage.isOpen { points(wide: false) }
                    }
                    .frame(width: min(window.detail != nil ? 426 : 313, layout.size.width - 40))
                    .padding(5)
                    .videoGlass(radius: 21)
                }
            }
        }
    }

    @ViewBuilder
    private func videoTrack(height: CGFloat) -> some View {
        if allowsZoom {
            ListeningTimeline(waveform: waveform, duration: duration, position: position,
                              zoomEnabled: true, wide: false, waveHeight: height, passage: $passage,
                              window: $window, pinch: $pinch, scrub: scrub, compact: true)
                .frame(height: max(44, height + 12))
        } else {
            // Keep the preview in the gesture. Only a release seeks the stream.
            GeometryReader { proxy in
                let width = max(1, proxy.size.width)
                let elapsed = videoScrubTime ?? position
                let x = width * min(1, max(0, elapsed / max(0.001, duration)))
                let time = { (drag: DragGesture.Value) in
                    duration * min(1, max(0, drag.location.x / width))
                }
                ZStack(alignment: .leading) {
                    Capsule().fill(ink.opacity(0.24)).frame(height: 5)
                    Capsule().fill(green).frame(width: x, height: 5)
                    Circle().fill(ink).frame(width: 13, height: 13).offset(x: x - 6.5)
                }
                .frame(width: width, height: 44)
                .contentShape(Rectangle())
                .highPriorityGesture(DragGesture(minimumDistance: 0)
                    .updating($videoScrubTime) { drag, preview, _ in preview = time(drag) }
                    .onEnded { scrub(time($0), true) }, isEnabled: duration > 0)
            }
            .frame(height: 44)
            .padding(.horizontal, 7)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(PlaybackAccessibility.scrubLabel)
            .accessibilityValue(PlaybackAccessibility.scrubValue(elapsed: position, duration: duration))
            .accessibilityAdjustableAction { direction in
                scrub(max(0, min(duration, position + (direction == .increment ? 1 : -1))), true)
            }
        }
    }

    private func stamp(_ seconds: Double, size: CGFloat = 13) -> some View {
        Text(AudioWindow.timestamp(seconds))
            .font(.system(size: size).monospacedDigit())
            .foregroundStyle(.secondary)
            .fixedSize()
            .accessibilityHidden(true)
    }

    private func timeline(title: String? = nil, compact: Bool = false) -> some View {
        VStack(spacing: compact ? -5 : 3) {
            videoTrack(height: compact ? 24 : 40)
            HStack(spacing: 4) {
                stamp(videoScrubTime ?? position, size: compact ? 11 : 13)
                Spacer(minLength: 0)
                if let title {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1).truncationMode(.middle)
                    Spacer(minLength: 0)
                }
                stamp(duration, size: compact ? 11 : 13)
            }
        }
    }

    @ViewBuilder
    private var navigator: some View {
        if window.detail != nil {
            RecordingOverview(waveform: waveform, duration: duration, wide: false, window: $window, scrub: scrub)
                .frame(height: 44)
        }
    }

    private func portraitPanel(width: CGFloat) -> some View {
        let pill = min(86, max(48, (width - 16 - 4 * 44 - 52) / (allowsLoop ? 2 : 1)))
        return VStack(spacing: 5) {
            if passage.isOpen { points(wide: false).padding(.horizontal, 6) }
            HStack(spacing: 9) {
                stamp(videoScrubTime ?? position, size: 12)
                videoTrack(height: 30)
                stamp(duration, size: 12)
            }
            .padding(.horizontal, 7)
            navigator
            HStack(spacing: 0) {
                speed(pill)
                    .environment(\.speedWheelClearance, 61)
                Spacer(minLength: 0)
                if allowsLoop { mute(flat: true) }
                videoTransport(size: 52, flat: true)
                if allowsLoop {
                    videoRoute(flat: true)
                    Spacer(minLength: 0)
                    loopButton(wide: false, width: pill)
                } else {
                    Spacer(minLength: 0)
                    mute(flat: true)
                    videoRoute(flat: true)
                }
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 8)
        .frame(width: max(1, width))
        .videoGlass(radius: 29)
    }

    private func belowPicture(_ layout: VideoListeningLayout) -> some View {
        let tight = layout.picture.minY < (window.detail == nil ? 315 : 376)
        let adjusting = speedWheelTarget.wrappedValue != nil
        let spacing: CGFloat = tight ? 5 : 14
        let gap = 63 + spacing + 8
        let inset: CGFloat = tight ? 19 : 43
        // The wheel takes the timeline's place. Keep the picture fixed and
        // use the bottom margin first when the panel needs a little more room.
        let spare = layout.picture.minY - PlaybackSpeedWheel.height - gap - 44 - 6
        return VStack(spacing: spacing) {
            if !adjusting {
                timeline()
                navigator
                if passage.isOpen { points(wide: false).frame(maxWidth: 362) }
            }
            transport(wide: false, compact: false).frame(maxWidth: 400)
            HStack(spacing: 13) {
                speed(104)
                    .environment(\.speedWheelClearance, gap)
                if allowsLoop { loopButton(wide: false) }
            }
        }
        .frame(width: min(650, layout.size.width - 40))
        .padding(.bottom, adjusting ? min(inset, max(19, spare)) : inset)
        .frame(maxHeight: .infinity, alignment: .bottom)
    }

    private func sideControls(_ layout: VideoListeningLayout) -> some View {
        let width = min(layout.size.height > 500 ? 306 : 254, layout.wing - 24)
        let inset = max(12, (layout.wing - width) / 2 + min(10, (layout.wing - width) / 4))
        return HStack(spacing: 0) {
            VStack(spacing: 26) {
                videoTransport(size: 62, flat: false)
                HStack(spacing: 22) {
                    mute(flat: false)
                    speed(70)
                    videoRoute(flat: false)
                }
            }
            .frame(width: width)
            Spacer(minLength: 0)
            VStack(spacing: layout.size.height < 380 || window.detail != nil ? 7 : 16) {
                timeline().padding(.horizontal, 8)
                navigator
                if passage.isOpen { points(wide: false) }
                if allowsLoop { loopButton(wide: false) }
            }
            .frame(width: width)
        }
        .padding(.horizontal, inset)
    }

    private func landscapeBar(_ video: ListeningVideo, width: CGFloat) -> some View {
        let narrow = width < 620
        return HStack(spacing: narrow ? 0 : 4) {
            mute(flat: true)
            videoTransport(size: 50, flat: true)
            timeline(title: video.hasEditingTools ? nil : video.title, compact: true)
                .padding(.horizontal, narrow ? 4 : 8)
            videoRoute(flat: true)
            speed(narrow ? 56 : 70)
            if allowsLoop { loopButton(wide: false, width: narrow ? 64 : 95) }
        }
        .padding(.horizontal, 10)
        .frame(width: width, height: 67)
        .videoGlass(radius: 27)
    }

    private func videoTransport(size: CGFloat, flat: Bool) -> some View {
        HStack(spacing: flat ? 0 : 24) {
            circle("gobackward.10", 44, flat: flat) { jump(-10) }
                .accessibilityLabel("Skip back 10 seconds")
            circle(playing ? "pause.fill" : "play.fill", size, primary: true, action: togglePlayback)
                .accessibilityLabel(playing ? "Pause" : "Play")
            circle("goforward.10", 44, flat: flat) { jump(10) }
                .accessibilityLabel("Skip forward 10 seconds")
        }
    }

    private func mute(flat: Bool) -> some View {
        circle(muted ? "speaker.slash.fill" : "speaker.wave.2.fill", 44, flat: flat, action: toggleMute)
            .accessibilityLabel(muted ? "Unmute" : "Mute")
    }

    @ViewBuilder
    private func videoRoute(flat: Bool) -> some View {
        if flat {
            route.frame(width: 44, height: 44)
        } else {
            route.frame(width: 44, height: 44)
                .background(.background, in: Circle())
                .shadow(color: .black.opacity(0.09), radius: 4, y: 2)
        }
    }
}

private struct VideoGlass: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let radius: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return content
            .background(Theme.Colors.surface(scheme).opacity(0.62), in: shape)
            .background(.regularMaterial, in: shape)
            .overlay { shape.stroke(.white.opacity(0.3), lineWidth: 0.7).allowsHitTesting(false) }
            .shadow(color: .black.opacity(0.12), radius: 10, y: 3)
    }
}

private extension View {
    func videoGlass(radius: CGFloat) -> some View { modifier(VideoGlass(radius: radius)) }
}

struct VideoControlHandle: View {
    static let height: CGFloat = 44

    var body: some View {
        Capsule()
            .fill(.secondary)
            .frame(width: 40, height: 5)
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(.regularMaterial, in: Capsule())
            .frame(width: 100, height: Self.height)
            .contentShape(Rectangle())
    }
}

private struct FloatingVideoControls<Bar: View, Extras: View>: View {
    @Binding var atTop: Bool
    let size: CGSize
    let clearEditingTools: Bool
    @ViewBuilder var bar: () -> Bar
    @ViewBuilder var extras: () -> Extras
    @GestureState private var translation: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 6) {
            if !atTop { extras() }
            bar()
            if atTop { extras() }
        }
        .overlay(alignment: atTop ? .bottom : .top) { handle }
        .padding(.vertical, size.height > 500 ? 34 : 15)
        // In the editing viewer the top row extends into the bar's usual position.
        .padding(.top, atTop && clearEditingTools ? 68 : 0)
        .frame(maxHeight: .infinity, alignment: atTop ? .top : .bottom)
        .offset(y: atTop ? max(0, translation) : min(0, translation))
        .animation(reduceMotion ? nil : .snappy(duration: 0.24), value: atTop)
    }

    // The only vertical drag target is outside the waveform and A/B buttons.
    private var handle: some View {
        VideoControlHandle()
            .offset(y: atTop ? 34 : -34)
            .highPriorityGesture(DragGesture(minimumDistance: 4, coordinateSpace: .global)
                .updating($translation) { gesture, delta, _ in delta = gesture.translation.height }
                .onEnded { gesture in
                    atTop = VideoListeningLayout.snapToTop(fromTop: atTop, translation: gesture.translation.height)
                })
            .accessibilityElement()
            .accessibilityLabel("Video controls")
            .accessibilityValue(atTop ? "Top" : "Bottom")
            .accessibilityAdjustableAction { atTop = $0 == .increment }
    }
}
