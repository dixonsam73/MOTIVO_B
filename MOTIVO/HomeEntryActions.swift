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

/// The two ways to start an entry without timing it. These are button
/// titles, so hiding the captions under the tools leaves them in place.
struct HomeEntryActions: View {
    @Environment(\.colorScheme) private var scheme
    @ScaledMetric(relativeTo: .subheadline) private var pillWidth: CGFloat = 192
    let open: (HomeEntryPresentation.Editor) -> Void

    private var ink: Color {
        scheme == .dark
            ? Color(red: 0.75, green: 0.84, blue: 0.93)
            : Color(red: 0.22, green: 0.33, blue: 0.43)
    }

    var body: some View {
        // Same gap as the Manuscript, List and Scores buttons above.
        VStack(spacing: Theme.Spacing.m) {
            Button { open(.thought) } label: {
                pill("Add a thought")
            }
            .accessibilityIdentifier("button.writeThought")
            .accessibilityHint("Opens a new Thought ready to type.")

            Button { open(.session) } label: {
                pill("Log a past session")
            }
            .accessibilityHint("Enter the date and duration manually.")
            .accessibilityIdentifier("button.logSession")
        }
        .frame(maxWidth: pillWidth)
        .buttonStyle(.plain)
        .font(Theme.Text.body.weight(.medium))
        .foregroundStyle(ink)
    }

    private func pill(_ title: LocalizedStringKey) -> some View {
        let shape = Capsule()
        return Text(title)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(scheme == .dark
                        ? Color(red: 0.13, green: 0.16, blue: 0.19)
                        : Color(red: 0.90, green: 0.91, blue: 0.91), in: shape)
            .overlay(shape.strokeBorder(ink.opacity(0.13), lineWidth: 0.75).allowsHitTesting(false))
            .contentShape(Rectangle())
    }
}
