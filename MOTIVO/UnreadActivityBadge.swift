import SwiftUI

/// The same unread items lead from Home to Feed to People. The containing
/// control announces the full count even when the visual badge is capped.
struct UnreadActivityBadge: View {
    @Environment(\.colorScheme) private var colorScheme
    let count: Int

    static func display(_ count: Int) -> String {
        count > 99 ? "99+" : String(count)
    }

    var body: some View {
        if count > 0 {
            Text(Self.display(count))
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Theme.Colors.accent)
                .padding(.horizontal, count > 9 ? 6 : 5)
                .frame(minWidth: 20, minHeight: 18)
                .background(Theme.Colors.accent.opacity(colorScheme == .dark ? 0.20 : 0.13), in: Capsule())
                .overlay(Capsule().stroke(Theme.Colors.accent.opacity(0.28), lineWidth: 0.8))
                .accessibilityHidden(true)
                .allowsHitTesting(false)
        }
    }
}
