import SwiftUI

struct FocusCircleView: View {
    static let baseFocusColor = Color(red: 0.33, green: 0.45, blue: 0.58)

    let storedFocusValue: Int?
    let normalizedOverride: CGFloat?
    let size: CGFloat

    init(storedFocusValue: Int?, size: CGFloat = 30) {
        self.storedFocusValue = storedFocusValue
        self.normalizedOverride = nil
        self.size = size
    }

    init(normalizedFocus: CGFloat?, size: CGFloat = 30) {
        self.storedFocusValue = nil
        if let normalizedFocus {
            self.normalizedOverride = max(0, min(1, normalizedFocus))
        } else {
            self.normalizedOverride = nil
        }
        self.size = size
    }

    var body: some View {
        // The same lighting scales from the collapsed picker to Insights.
        // Composite first so the whole orb softens together as Focus falls.
        ZStack {
            RadialGradient(stops: [
                .init(color: Color(red: 0.74, green: 0.82, blue: 0.88).opacity(0.77), location: 0),
                .init(color: Color(red: 0.54, green: 0.68, blue: 0.78).opacity(0.82), location: 0.31),
                .init(color: Color(red: 0.31, green: 0.49, blue: 0.63).opacity(0.90), location: 0.59),
                .init(color: Color(red: 0.22, green: 0.37, blue: 0.52).opacity(0.93), location: 0.75),
                .init(color: Color(red: 0.45, green: 0.59, blue: 0.68).opacity(0.82), location: 0.89)
            ], center: UnitPoint(x: 0.37, y: 0.30), startRadius: 0, endRadius: size * 0.94)

            EllipticalGradient(stops: [
                .init(color: .white.opacity(0.76), location: 0),
                .init(color: .white.opacity(0.40), location: 0.31),
                .init(color: .white.opacity(0.04), location: 0.73),
                .init(color: .clear, location: 1)
            ], center: UnitPoint(x: 0.32, y: 0.23), endRadiusFraction: 0.5)

            EllipticalGradient(colors: [
                Color(red: 0.82, green: 0.93, blue: 0.95).opacity(0.77),
                Color(red: 0.70, green: 0.83, blue: 0.87).opacity(0.45), .clear
            ], endRadiusFraction: 0.5)
            .frame(width: size, height: size * 0.66)
            .offset(x: size * 0.15, y: size * 0.46)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .compositingGroup()
        .opacity(renderOpacity)
        .scaleEffect(renderScale)
        .blur(radius: renderBlur)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Focus")
        .accessibilityValue(accessibilityValue)
    }

    static func visualFocusValue(forStoredFocusValue storedValue: Int?) -> Int? {
        guard let storedValue else { return nil }

        switch storedValue {
        case 0...4:
            return storedValue + 1
        case 5:
            return nil
        case 6...10:
            return storedValue
        case 11:
            return 10
        default:
            return nil
        }
    }

    static func storedFocusValue(forVisualFocusValue visualValue: Int) -> Int {
        let clampedVisual = max(1, min(10, visualValue))

        switch clampedVisual {
        case 1...5:
            return clampedVisual - 1
        case 6...9:
            return clampedVisual
        default:
            return 11
        }
    }

    private var normalizedFocus: CGFloat? {
        if let normalizedOverride { return normalizedOverride }
        guard let visualValue = Self.visualFocusValue(forStoredFocusValue: storedFocusValue) else { return nil }
        return CGFloat(visualValue - 1) / 9.0
    }

    private var resolvedFocus: CGFloat {
        normalizedFocus ?? 0.0
    }

    private var renderBlur: CGFloat {
        guard normalizedFocus != nil else { return 3.8 }
        let clarity = pow(resolvedFocus, 0.66)
        return Self.lerp(3.8, 0.0, clarity)
    }

    private var renderOpacity: Double {
        guard normalizedFocus != nil else { return 0.22 }
        return 0.396 + 0.531 * pow(Double(resolvedFocus), 0.87)
    }

    private var renderScale: CGFloat {
        guard normalizedFocus != nil else { return 1.035 }
        let scaleProgress = pow(resolvedFocus, 0.86)
        return Self.lerp(1.035, 0.97, scaleProgress)
    }

    private var accessibilityValue: String {
        if let visualValue = Self.visualFocusValue(forStoredFocusValue: storedFocusValue) {
            return "\(visualValue) of 10"
        }
        return "Unset"
    }

    private static func lerp(_ start: CGFloat, _ end: CGFloat, _ t: CGFloat) -> CGFloat {
        start + (end - start) * t
    }

}
