import SwiftUI

/// Both buttons share a single sheet. The first tap owns it until dismissal.
struct HomeEntryPresentation {
    enum Editor: Identifiable {
        case thought, session
        var id: Self { self }
    }

    var editor: Editor?

    mutating func open(_ choice: Editor, idle: Bool, captureBusy: Bool) {
        guard editor == nil, idle, !captureBusy else { return }
        editor = choice
    }
}

/// The two ways to start an entry without timing it.
struct HomeEntryActions: View {
    let showToolLabels: Bool
    let iconColor: Color
    let step: CGFloat
    let open: (HomeEntryPresentation.Editor) -> Void

    var body: some View {
        VStack(spacing: 0) {
            action(.thought, "Add a thought", id: "button.writeThought",
                   hint: "Opens a new Thought ready to type.") {
                Image(systemName: "lightbulb.max")
                    .symbolRenderingMode(.monochrome)
                    .font(.system(size: 22, weight: .semibold))
            }
            .frame(minHeight: step, alignment: .top)

            action(.session, "Log a past session", id: "button.logSession",
                   hint: "Enter the date and duration manually.") {
                PastSessionIcon()
            }
        }
        .toolTypeCap()
    }

    private func action(_ editor: HomeEntryPresentation.Editor, _ title: LocalizedStringKey,
                        id: String, hint: LocalizedStringKey, @ViewBuilder icon: () -> some View) -> some View {
        VStack(spacing: Theme.Spacing.xs) {
            Button { open(editor) } label: {
                icon()
                    .foregroundStyle(iconColor)
                    .frame(width: 48, height: 48)
                    .contentShape(Circle())
            }
            .buttonStyle(.bordered)
            .accessibilityLabel(Text(title))
            .accessibilityIdentifier(id)
            .accessibilityHint(Text(hint))

            // Each caption has the whole row and keeps its space when hidden.
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.Colors.secondaryText)
                .fixedSize()
                .opacity(showToolLabels ? 1 : 0)
                .accessibilityHidden(true)
        }
    }
}

struct PastSessionIcon: View {
    private typealias G = ManuscriptIconGeometry

    var body: some View {
        let centre = CGPoint(x: 10, y: 10)
        let pencilOffset = CGSize(width: 2, height: 3)
        Path { path in
            // Leave the lower right of the clock open for the Manuscript pencil.
            path.addArc(center: centre, radius: 9, startAngle: .degrees(96),
                        endAngle: .degrees(338), clockwise: false)
            path.move(to: CGPoint(x: 10, y: 4.69))
            path.addLine(to: centre)
            path.addLine(to: CGPoint(x: 13.38, y: 11.95))
            path.addPath(ManuscriptIconShape.pencilPath,
                         transform: CGAffineTransform(translationX: pencilOffset.width, y: pencilOffset.height))
        }
        .stroke(style: StrokeStyle(lineWidth: G.stroke, lineCap: .round, lineJoin: .round))
        .frame(width: G.box.width + pencilOffset.width, height: G.box.height + pencilOffset.height)
        .accessibilityHidden(true)
    }
}
