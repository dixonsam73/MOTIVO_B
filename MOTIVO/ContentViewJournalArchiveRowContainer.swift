import SwiftUI

/// Keep the same track and scale for every row, even when the tint is off.
struct JournalDurationBar: View {
    let fraction: CGFloat
    let accent: Color?

    var body: some View {
        Capsule()
            .fill(Color.primary.opacity(0.075))
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule().fill(accent ?? Color.primary.opacity(0.33))
                        .saturation(accent == nil ? 1 : 2)
                        .brightness(accent == nil ? 0 : -0.20)
                        .frame(width: proxy.size.width * fraction)
                }
            }
            .frame(height: 4)
            .accessibilityHidden(true)
    }
}

/// Draw a single month card from independent List rows so that each entry
/// retains its own swipe actions and full-width hit area.
struct JournalArchiveRowContainerModifier: ViewModifier {
    let first: Bool
    let last: Bool
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let top: CGFloat = first ? Theme.Radius.card : 0
        let bottom: CGFloat = last ? Theme.Radius.card : 0
        let shape = UnevenRoundedRectangle(topLeadingRadius: top, bottomLeadingRadius: bottom,
                                            bottomTrailingRadius: bottom, topTrailingRadius: top)
        content
            .padding(.horizontal, 14)
            .padding(.top, first ? 12 : 9)
            .padding(.bottom, last ? 12 : 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.Colors.surface(scheme), in: shape)
            .overlay {
                shape.strokeBorder(Theme.Colors.cardStroke(scheme), lineWidth: 1)
                    .padding(.top, first ? 0 : -2)
                    .padding(.bottom, last ? 0 : -2)
                    .clipped()
            }
            .overlay(alignment: .bottom) {
                if !last { Divider().padding(.horizontal, 14) }
            }
    }
}
