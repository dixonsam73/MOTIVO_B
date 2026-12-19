import SwiftUI

struct GuideSharingPreview: View {
    @State private var showingExample = false

    var body: some View {
        Button { showingExample = true } label: {
            GuidePicture(figure: .sharing)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("guide." + GuideFigure.sharing.rawValue)
        .accessibilityHint("Open the interactive example")
        .sheet(isPresented: $showingExample) {
            NavigationStack {
                GuideSharingExample()
                    .appBackground()
                    .navigationTitle("Understand what’s shared")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showingExample = false }
                        }
                    }
            }
            .tint(Theme.Colors.accent)
        }
    }
}

/// The guide exercises the same audience summary as the editor. All the choices
/// are local to this example and there is no journal, account or send action.
private struct GuideSharingExample: View {
    @State private var share = true
    @State private var privateNotes = false
    @State private var hiddenTakes: Set<Int> = [1]
    @State private var preview: Int? = 2
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                EntrySharingSummary(audience: EntryAudience(
                    shared: share, thought: false, hasNotes: true, privateNotes: privateNotes,
                    focus: false, files: 2, privateFiles: hiddenTakes.count, recordingsOnly: true
                ))
                VStack(spacing: 16) {
                    EntrySharingToggle(isPublic: $share)
                    VStack(alignment: .leading, spacing: 8) {
                        EntryNotesHeading(canChoosePrivacy: share, privateNotes: $privateNotes)
                        Text("Here’s the intro with just bass and brushes. Does the piano come in too soon?")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .cardSurface(padding: 16)
                    VStack(spacing: 10) {
                        take(1, duration: "00:51")
                        Divider()
                        take(2, duration: "00:44")
                    }
                    .cardSurface(padding: 14)
                }
                .padding(.horizontal, 16)
            }
            .font(.callout)
            .frame(maxWidth: 500)
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity)
        }
    }

    private func take(_ number: Int, duration: String) -> some View {
        let hidden = hiddenTakes.contains(number)
        let starred = preview == number
        let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading))
                                              : AnyLayout(HStackLayout(spacing: 4))
        return layout {
            HStack(spacing: 10) {
                Image(systemName: "waveform").foregroundStyle(EntryStyle.symbol).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Intro, take \(number)").fontWeight(.medium)
                    HStack(spacing: 4) {
                        Text(duration).foregroundStyle(.secondary)
                        if share {
                            Text(hidden ? "· Private" : "· With followers")
                                .foregroundStyle(EntryStyle.audienceColor(hidden: hidden))
                        }
                    }
                    .font(.footnote)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 0) {
                Button { preview = starred ? nil : number } label: {
                    Image(systemName: starred ? "star.fill" : "star")
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .foregroundStyle(EntryStyle.link)
                .accessibilityLabel(starred ? "Remove take \(number) as preview" : "Use take \(number) as preview")
                if share {
                    Button {
                        if hidden { hiddenTakes.remove(number) } else { hiddenTakes.insert(number) }
                    } label: {
                        Image(systemName: hidden ? "eye.slash" : "eye")
                            .frame(width: 44, height: 44).contentShape(Rectangle())
                    }
                    .foregroundStyle(EntryStyle.audienceColor(hidden: hidden))
                    .accessibilityLabel(hidden ? "Share take \(number) with followers" : "Make take \(number) private")
                }
            }
            .buttonStyle(.plain)
        }
    }
}
