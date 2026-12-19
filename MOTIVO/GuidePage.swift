import SwiftUI

/// Use the available width, including when About is presented in the setup sheet.
struct GuidePage<Content: View>: View {
    let title: String
    @ViewBuilder var content: (Bool) -> Content
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        GeometryReader { space in
            let wide = space.size.width >= 650 && type < .xxLarge
            ScrollView {
                VStack(alignment: .leading, spacing: wide ? 32 : 26) {
                    content(wide)
                }
                .font(wide ? .body : .callout)
                .frame(maxWidth: wide ? 660 : 480, alignment: .leading)
                .padding(.horizontal, wide ? 36 : 21)
                .padding(.top, 20)
                .padding(.bottom, 44)
                .frame(maxWidth: .infinity)
                .environment(\.wideGuide, wide)
            }
        }
        .appBackground()
        .tint(Theme.Colors.accent)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(title).font(Theme.Text.pageTitle).foregroundStyle(.primary)
            }
        }
    }
}

extension EnvironmentValues {
    @Entry var wideGuide = false
}

struct GuideSection<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Divider().padding(.bottom, 11)
            Text(title)
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }
}

/// Keep reading order on a phone. Only the wider layout puts the illustration alongside the text.
struct GuidePair<Content: View>: View {
    let figure: GuideFigure
    var pictureFirst = false
    @ViewBuilder var content: () -> Content
    @Environment(\.wideGuide) private var wide

    @ViewBuilder private var picture: some View {
        if figure == .sharing {
            GuideSharingPreview()
        } else {
            GuidePicture(figure: figure)
        }
    }

    var body: some View {
        let layout = wide ? AnyLayout(HStackLayout(spacing: 32))
                          : AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
        layout {
            if pictureFirst { picture }
            VStack(alignment: .leading, spacing: 14) { content() }
                .frame(maxWidth: .infinity, alignment: .leading)
            if !pictureFirst { picture }
        }
    }
}

func guideText(_ text: LocalizedStringKey) -> some View {
    Text(text)
        .foregroundStyle(Color.primary.opacity(0.76))
        .lineSpacing(3)
        .fixedSize(horizontal: false, vertical: true)
}

func guideIcon(_ name: String) -> Text {
    Text(Image(systemName: name)).foregroundColor(EntryStyle.link)
}

struct GuideMembershipNote: View {
    var body: some View {
        Text("Connected is an optional paid membership for musicians aged 18 and over.")
            .font(.subheadline)
            .lineSpacing(2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
