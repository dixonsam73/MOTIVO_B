import SwiftUI

/// Remember edges, never screen coordinates. A tall window centres the
/// panel without forgetting which side the musician chose in landscape.
struct VideoRecorderPanelLayout {
    struct Position: Equatable {
        var atTop = false
        var atRight = false

        func moved(by drag: CGSize, landscape: Bool) -> Self {
            var next = self
            // Allow for a little drift on a long horizontal or vertical drag.
            if !landscape || abs(drag.height) >= abs(drag.width) / 4 {
                next.atTop = VideoListeningLayout.snapToTop(fromTop: atTop, translation: drag.height)
            }
            if landscape && abs(drag.width) >= max(VideoListeningLayout.snapDistance, abs(drag.height) / 4) {
                next.atRight = drag.width > 0
            }
            return next
        }
    }

    let space: CGSize
    let landscape: Bool
    let scale: CGFloat
    let panel: CGSize

    init(space: CGSize, card: CGSize, landscape: Bool) {
        self.space = space
        self.landscape = landscape
        // Keep the recorder's original scale unless the window needs a smaller card.
        let handle = VideoControlHandle.height
        scale = max(0, min(landscape ? 0.82 * 0.9 : 0.82,
                           space.width / max(1, card.width),
                           (space.height - handle) / max(1, card.height)))
        panel = CGSize(width: card.width * scale, height: card.height * scale + handle)
    }

    func centre(at position: Position, drag: CGSize) -> CGPoint {
        let dx = max(0, (space.width - panel.width) / 2)
        let dy = max(0, (space.height - panel.height) / 2)
        let x = (position.atRight ? dx : -dx) + drag.width
        let y = (position.atTop ? -dy : dy) + drag.height
        return CGPoint(x: space.width / 2 + (landscape ? min(dx, max(-dx, x)) : 0),
                       y: space.height / 2 + min(dy, max(-dy, y)))
    }
}

struct VideoRecorderPanel<Buttons: View>: View {
    let isLandscape: Bool
    let title: String
    let time: String
    @ViewBuilder var buttons: () -> Buttons

    @State private var position = VideoRecorderPanelLayout.Position()
    @State private var cardSize = CGSize.zero
    @GestureState private var translation: CGSize?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { area in
            let layout = VideoRecorderPanelLayout(space: area.size, card: cardSize, landscape: isLandscape)
            card
                .fixedSize()
                .onGeometryChange(for: CGSize.self) { $0.size } action: { cardSize = $0 }
                .scaleEffect(layout.scale)
                .frame(width: layout.panel.width, height: cardSize.height * layout.scale)
                .padding(position.atTop ? .bottom : .top, VideoControlHandle.height)
                .overlay(alignment: position.atTop ? .bottom : .top) { handle }
                .position(layout.centre(at: position, drag: translation ?? .zero))
                .animation(reduceMotion || translation != nil ? nil : .snappy(duration: 0.24),
                           value: translation == nil ? position : nil)
        }
    }

    private var card: some View {
        VStack(spacing: isLandscape ? 2 : 6) {
            VStack(spacing: isLandscape ? 2 : 6) {
                if !isLandscape {
                    Text(title)
                        .font(.headline)
                        .accessibilityIdentifier("VideoRecorderView_Title")
                        .lineLimit(1)
                }
                Text(time)
                    .font(.system(.largeTitle, design: .rounded))
                    .monospacedDigit()
                    .accessibilityIdentifier("VideoRecorderView_Clock")
                    .lineLimit(1)
            }
            .contentShape(Rectangle())
            .gesture(drag)

            buttons()
        }
        .padding(.horizontal, isLandscape ? 4 : 6)
        .cardSurface(padding: isLandscape ? 10 : 12)
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .global)
            .updating($translation) { value, delta, _ in delta = value.translation }
            .onEnded { position = position.moved(by: $0.translation, landscape: isLandscape) }
    }

    private var handle: some View {
        let edge = position.atTop ? "Top" : "Bottom"
        let side = position.atRight ? "right" : "left"
        return VideoControlHandle()
            .gesture(drag)
            .accessibilityElement()
            .accessibilityLabel("Video controls")
            .accessibilityValue(isLandscape ? "\(edge) \(side)" : edge)
            .accessibilityAdjustableAction { position.atTop = $0 == .increment }
            .accessibilityActions {
                if isLandscape {
                    Button(position.atRight ? "Move left" : "Move right") { position.atRight.toggle() }
                }
            }
    }
}
