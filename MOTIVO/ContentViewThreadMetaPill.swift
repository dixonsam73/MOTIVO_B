import SwiftUI

struct ThreadMetaPill: View {
    let title: String
    let isSelected: Bool
    var accent: Color? = nil

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "point.3.connected.trianglepath.dotted").accessibilityHidden(true)
            Text(title).fixedSize(horizontal: false, vertical: true)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(isSelected ? Color.primary : (accent == nil ? Color.primary.opacity(0.76) : DetailWriting.threadForeground(for: accent)))
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(isSelected ? Color(uiColor: .systemGray2) : (accent?.opacity(0.43) ?? Color.primary.opacity(0.065)),
                    in: Capsule())
        .accessibilityLabel("Thread, \(title)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
