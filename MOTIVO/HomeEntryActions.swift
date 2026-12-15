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
    let open: (HomeEntryPresentation.Editor) -> Void

    private var ink: Color {
        scheme == .dark
            ? Color(red: 0.75, green: 0.84, blue: 0.93)
            : Color(red: 0.22, green: 0.33, blue: 0.43)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 27, style: .continuous)
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) {
                thought
                ink.opacity(0.24).frame(width: 0.5, height: 30)
                session
            }
            .lineLimit(1)
            VStack(spacing: 0) {
                thought
                ink.opacity(0.24).frame(height: 0.5).padding(.horizontal, 22)
                session
            }
        }
        .buttonStyle(.plain)
        .font(Theme.Text.body.weight(.medium))
        .foregroundStyle(ink)
        .background(scheme == .dark
                    ? Color(red: 0.13, green: 0.16, blue: 0.19)
                    : Color(red: 0.90, green: 0.91, blue: 0.91), in: shape)
        .overlay(shape.strokeBorder(ink.opacity(0.13), lineWidth: 0.75).allowsHitTesting(false))
    }

    private var thought: some View {
        Button { open(.thought) } label: {
            title("Write a thought", symbol: "square.and.pencil")
        }
        .accessibilityIdentifier("button.writeThought")
    }

    private var session: some View {
        Button { open(.session) } label: {
            title("Log session", symbol: "clock")
        }
        .accessibilityHint("Enter a session and its duration manually.")
        .accessibilityIdentifier("button.logSession")
    }

    private func title(_ text: LocalizedStringKey, symbol: String) -> some View {
        HStack(spacing: 9) {
            Image(systemName: symbol).accessibilityHidden(true)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 54)
        .contentShape(Rectangle())
    }
}
