import SwiftUI

/// The repeat sign in the app icon, without the icon's surrounding square.
struct EtudesRepeatMark: Shape {
    static let warmCharcoal = Color(red: 0.30, green: 0.295, blue: 0.285)

    static var homeIcon: some View {
        EtudesRepeatMark()
            .fill(warmCharcoal)
            .frame(width: 17.2, height: 20)
            .offset(x: -1.15) // Balance the heavier bars on the right.
            .accessibilityHidden(true)
    }

    func path(in rect: CGRect) -> Path {
        // Coordinates relative to the 533 × 620 px mark in the 1024 px artwork.
        var path = Path()
        for y: CGFloat in [89, 380] {
            path.addEllipse(in: CGRect(x: 0, y: y, width: 133, height: 133))
        }
        let corners = CGSize(width: 34, height: 34)
        path.addRoundedRect(in: CGRect(x: 243, y: 0, width: 113, height: 620), cornerSize: corners)
        path.addRoundedRect(in: CGRect(x: 422, y: 0, width: 111, height: 620), cornerSize: corners)
        return path.applying(CGAffineTransform(scaleX: rect.width / 533, y: rect.height / 620))
    }
}
