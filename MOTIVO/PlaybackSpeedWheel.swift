import SwiftUI

extension EnvironmentValues {
    @Entry var speedWheelTarget: Binding<URL?> = .constant(nil)
    @Entry var speedWheelClearance: CGFloat = 16
}

struct SpeedButtonAnchor: PreferenceKey {
    static let transportGap: CGFloat = 110
    struct Location {
        let button: Anchor<CGRect>
        let clearance: CGFloat
    }

    static var defaultValue: Location? { nil }

    static func reduce(value: inout Location?, nextValue: () -> Location?) {
        value = value ?? nextValue()
    }
}

/// Draw one panel for the active page, outside the horizontal page gesture.
/// Resolve the anchor on each layout so a floating video bar can move.
struct PlaybackSpeedPresentation: ViewModifier {
    @Binding var rate: PlaybackRate
    let page: Int
    @State private var target: URL?

    func body(content: Content) -> some View {
        content
            .environment(\.speedWheelTarget, $target)
            .simultaneousGesture(TapGesture().onEnded { target = nil }, isEnabled: target != nil)
            .overlayPreferenceValue(SpeedButtonAnchor.self) { anchor in
                if let anchor, target != nil {
                    GeometryReader { proxy in
                        let button = proxy[anchor.button]
                        let size = proxy.size
                        let width = max(1, min(346, size.width - 28))
                        let half = PlaybackSpeedWheel.height / 2
                        let centre = anchor.clearance > 16 ? size.width / 2 : button.midX
                        let x = max(14 + width / 2, min(centre, size.width - 14 - width / 2))
                        let y = button.midY > size.height / 2
                            ? button.minY - anchor.clearance - half
                            : button.maxY + anchor.clearance + half
                        PlaybackSpeedWheel(rate: $rate)
                            .frame(width: width, height: 2 * half)
                            .accessibilityAction(.escape) { target = nil }
                            .position(x: x, y: max(half + 6, min(y, size.height - half - 6)))
                    }
                }
            }
            .onChange(of: page) { target = nil }
            .onDisappear { target = nil }
    }
}

struct PlaybackSpeedWheel: View {
    static let height: CGFloat = 176

    @Binding var rate: PlaybackRate
    @Environment(\.colorScheme) private var scheme
    @GestureState private var translation: CGFloat = 0
    private var ink: Color { ListeningStyle.slate(scheme) }
    private var green: Color { ListeningStyle.green(scheme) }
    private var soft: Color { ListeningStyle.mist(scheme).opacity(0.65) }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let position = rate.wheelPosition(translation: translation, width: width)
            let selected = PlaybackRate(tick: Int(position.rounded()))
            VStack(spacing: 4) {
                HStack {
                    stepButton(-1)
                    Spacer()
                    Text(selected.displayLabel)
                        .font(.system(size: 30, weight: .semibold)).monospacedDigit()
                        .foregroundStyle(.primary)
                        .accessibilityHidden(true)
                    Spacer()
                    stepButton(1)
                }
                scale(position: position)
                    .frame(height: 56)
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 3)
                        .updating($translation) { value, offset, _ in offset = value.translation.width }
                        .onEnded { value in
                            // A rate change rebuilds the local player. Only the
                            // final selection crosses the playback binding.
                            choose(rate.wheelSelection(translation: value.translation.width, width: width))
                        }
                        .exclusively(before: SpatialTapGesture().onEnded { value in
                            choose(rate.tapped(at: value.location.x, width: width))
                        }))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Speed wheel")
                    .accessibilityValue(selected.accessibilityValue)
                    .accessibilityAdjustableAction { direction in
                        choose(rate.offset(by: direction == .increment ? 1 : -1))
                    }
                HStack(spacing: 7) {
                    ForEach(PlaybackRate.shortcuts) { option in
                        let picked = selected == option
                        Button { choose(option) } label: {
                            Text(option.displayLabel)
                                .font(.system(size: 15, weight: .semibold)).monospacedDigit()
                                .foregroundStyle(picked ? green : ink)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(picked ? green.opacity(0.10) : soft,
                                            in: RoundedRectangle(cornerRadius: 15))
                                .overlay {
                                    if picked {
                                        RoundedRectangle(cornerRadius: 15).strokeBorder(green.opacity(0.5))
                                    }
                                }
                                .contentShape(Rectangle())
                        }
                        .accessibilityAddTraits(picked ? .isSelected : [])
                    }
                }
            }
            .sensoryFeedback(.selection, trigger: selected)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .buttonStyle(.plain)
        .background {
            RoundedRectangle(cornerRadius: 24)
                .fill(Theme.Colors.surface(scheme))
                .shadow(color: .black.opacity(0.10), radius: 11, y: 5)
        }
        .contentShape(RoundedRectangle(cornerRadius: 24))
        .accessibilityElement(children: .contain)
    }

    private func choose(_ selection: PlaybackRate) {
        if selection != rate { rate = selection }
    }

    private func stepButton(_ step: Int) -> some View {
        Button { choose(rate.offset(by: step)) } label: {
            Image(systemName: step == 1 ? "plus" : "minus")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(ink)
                .frame(width: 36, height: 36)
                .background(soft, in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .disabled(rate.offset(by: step) == rate)
        .accessibilityLabel(step == 1 ? "Increase speed" : "Decrease speed")
        .accessibilityValue(rate.accessibilityValue)
    }

    private func scale(position: CGFloat) -> some View {
        Canvas { context, size in
            let spacing = PlaybackRate.spacing(size.width)
            let mid = size.width / 2
            for mark in PlaybackRate.allCases {
                let x = mid + (CGFloat(mark.tick) - position) * spacing
                guard x >= -spacing, x <= size.width + spacing else { continue }
                let major = mark.tick.isMultiple(of: 5)
                if abs(x - mid) > 2 {
                    let h: CGFloat = major ? 25 : 15
                    let line = CGRect(x: x - 0.9, y: 22 - h/2, width: 1.8, height: h)
                    context.fill(Path(roundedRect: line, cornerRadius: 1),
                                 with: .color(ink.opacity(major ? 0.94 : 0.64)))
                }
                if mark != .double {
                    let half = CGRect(x: x + spacing / 2 - 0.5, y: 18, width: 1, height: 8)
                    context.fill(Path(half), with: .color(ink.opacity(0.4)))
                }
                if major {
                    let number = Text(mark.number).font(.system(size: 11, weight: .medium))
                        .monospacedDigit().foregroundColor(.secondary)
                    context.draw(number, at: CGPoint(x: x, y: 45))
                }
            }
            var index = Path(roundedRect: CGRect(x: mid - 1.5, y: 5, width: 3, height: 32), cornerRadius: 1.5)
            index.move(to: CGPoint(x: mid - 5, y: 1))
            index.addLine(to: CGPoint(x: mid, y: 8))
            index.addLine(to: CGPoint(x: mid + 5, y: 1))
            index.closeSubpath()
            context.fill(index, with: .color(green))
        }
        .mask(LinearGradient(stops: [
            .init(color: .clear, location: 0), .init(color: .black, location: 0.08),
            .init(color: .black, location: 0.92), .init(color: .clear, location: 1)
        ], startPoint: .leading, endPoint: .trailing))
    }
}
