import SwiftUI

struct EntryFocusCard: View {
    @Binding var selectedDotIndex: Int?
    @Binding var expanded: Bool
    @State private var liveFocusProgress: CGFloat?
    @State private var lastHapticDot: Int?
    private let focusSnapCount = 10

    func storedFocusValue(forVisualFocusValue visualValue: Int) -> Int {
        FocusCircleView.storedFocusValue(forVisualFocusValue: visualValue)
    }

    func visualFocusValue(forStoredFocusValue storedValue: Int?) -> Int? {
        FocusCircleView.visualFocusValue(forStoredFocusValue: storedValue)
    }

    func updateFocusFromTrack(locationX: CGFloat, width: CGFloat) {
        guard width > 0 else { return }

        let clampedX = max(0, min(locationX, width))
        let progress = clampedX / width
        let visualValue = visualFocusValue(forProgress: progress)
        let storedValue = storedFocusValue(forVisualFocusValue: visualValue)

        liveFocusProgress = progress
        selectedDotIndex = storedValue

        if lastHapticDot != visualValue {
            lastHapticDot = visualValue
            #if canImport(UIKit)
            UISelectionFeedbackGenerator().selectionChanged()
            #endif
        }
    }

    func visualFocusValue(forProgress progress: CGFloat) -> Int {
        max(1, min(focusSnapCount, Int(round(progress * CGFloat(focusSnapCount - 1))) + 1))
    }

    func progressForVisualFocusValue(_ visualValue: Int?) -> CGFloat? {
        guard let visualValue else { return nil }
        return CGFloat(max(1, min(focusSnapCount, visualValue)) - 1) / CGFloat(focusSnapCount - 1)
    }

    func settleFocusTrackAfterDrag() {
        let snappedProgress = progressForVisualFocusValue(visualFocusValue(forStoredFocusValue: selectedDotIndex))
        withAnimation(.easeOut(duration: 0.16)) {
            liveFocusProgress = snappedProgress
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            liveFocusProgress = nil
        }
    }


    var body: some View {
        VStack(spacing: 0) {
            Button {
                expanded.toggle()
            } label: {
                HStack(spacing: 8) {
                    Text("Focus").font(Theme.Text.body.weight(.medium))
                    Spacer()
                    if !expanded {
                        Text(selectedDotIndex == nil ? "Optional" : "Set")
                            .font(.subheadline)
                            .foregroundStyle(Theme.Colors.secondaryText)
                        if let progress = progressForVisualFocusValue(visualFocusValue(forStoredFocusValue: selectedDotIndex)) {
                            FocusCircleView(normalizedFocus: progress, size: 18)
                        }
                    }
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.footnote)
                        .foregroundStyle(Theme.Colors.secondaryText)
                }
                .frame(minHeight: 54)
                .contentShape(Rectangle())
            }
            .accessibilityIdentifier("button.focus")
            .accessibilityValue(selectedDotIndex == nil ? "Unset" : "Set")
            if expanded {
                track
                Button("Clear Focus") {
                    selectedDotIndex = nil
                    liveFocusProgress = nil
                    lastHapticDot = nil
                }
                .frame(minWidth: 44, minHeight: 44)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(EntryStyle.privacy)
                .padding(.vertical, Theme.Spacing.xs)
                // Reserve its space while choosing a value so the slider
                // does not move under the finger when Clear first appears.
                .opacity(selectedDotIndex == nil ? 0 : 1)
                .disabled(selectedDotIndex == nil)
                .accessibilityHidden(selectedDotIndex == nil)
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Theme.Spacing.l)
        .cardSurface(padding: 0)
        .id(EntryEditorSection.focus)
    }

    private var track: some View {
        VStack(spacing: Theme.Spacing.s) {
            FocusCircleView(normalizedFocus: liveFocusProgress ?? progressForVisualFocusValue(visualFocusValue(forStoredFocusValue: selectedDotIndex)), size: 74)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 2)

            GeometryReader { geo in
                let width = geo.size.width
                let visualValue = visualFocusValue(forStoredFocusValue: selectedDotIndex)
                let progress = liveFocusProgress ?? progressForVisualFocusValue(visualValue)
                let knobSize: CGFloat = 18
                let knobX = progress.map { min(max($0 * width, knobSize * 0.5), width - knobSize * 0.5) }

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(FocusCircleView.baseFocusColor.opacity(0.08))
                        .frame(height: 5)
                        .frame(maxWidth: .infinity)

                    if let progress {
                        Capsule()
                            .fill(FocusCircleView.baseFocusColor.opacity(0.105))
                            .frame(width: max(0, width * progress), height: 5)
                    }

                    if let knobX {
                        Circle()
                            .fill(FocusCircleView.baseFocusColor.opacity(0.34))
                            .overlay(
                                Circle()
                                    .stroke(FocusCircleView.baseFocusColor.opacity(0.15), lineWidth: 1)
                            )
                            .frame(width: knobSize, height: knobSize)
                            .position(x: knobX, y: 18)
                            .accessibilityHidden(true)
                    }
                }
                .frame(height: 36)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            updateFocusFromTrack(locationX: value.location.x, width: width)
                        }
                        .onEnded { _ in
                            settleFocusTrackAfterDrag()
                            lastHapticDot = nil
                        }
                )
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Focus")
                .accessibilityIdentifier("slider.focus")
                .accessibilityValue(visualValue.map { "\($0) of 10" } ?? "Unset")
                .accessibilityAdjustableAction { direction in
                    let currentVisual = visualFocusValue(forStoredFocusValue: selectedDotIndex) ?? 5
                    let nextVisual: Int
                    switch direction {
                    case .increment:
                        nextVisual = min(focusSnapCount, currentVisual + 1)
                    case .decrement:
                        nextVisual = max(1, currentVisual - 1)
                    @unknown default:
                        return
                    }
                    selectedDotIndex = storedFocusValue(forVisualFocusValue: nextVisual)
                    liveFocusProgress = progressForVisualFocusValue(nextVisual)
                }
            }
            .frame(height: 36)

            HStack {
                Text("Unfocused")
                Spacer()
                Text("Focused")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
            .opacity(0.72)
        }
    }
}
