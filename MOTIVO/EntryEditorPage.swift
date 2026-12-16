import SwiftUI

enum EntryEditorSection { case details, focus }

extension View {
    /// Keep the title centred even when the save action is wider than Cancel.
    @ViewBuilder func entryNavigationTitle(_ title: String) -> some View {
        if #available(iOS 27.2, *) {
            navigationTitle(title).toolbarTitleAlignment(.center)
        } else {
            navigationTitle(title)
        }
    }
}

/// The same scrollable column in Review and the entry editor. At accessibility
/// sizes the full audience text scrolls with the entry, leaving room to type.
struct EntryEditorPage<Summary: View, Content: View>: View {
    let details: EntryDetailsDraft?
    let focusExpanded: Bool
    @ViewBuilder let summary: () -> Summary
    @ViewBuilder let content: () -> Content
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                if typeSize.isAccessibilitySize { summary() }
                BuiltInItsOwnBody { content() }
                    .padding(.horizontal, Theme.Spacing.l)
                    .padding(.top, Theme.Spacing.m)
                    .padding(.bottom, Theme.Spacing.xl)
                    .wideWindowColumn()
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .top, spacing: 0) {
                if !typeSize.isAccessibilitySize { summary() }
            }
            // No anchor means the smallest scroll that exposes the control.
            // A wheel turning or a slider moving must not move the page.
            .onChange(of: details != nil) { _, open in
                if open && details?.field == nil {
                    withAnimation(animation) { reader.scrollTo(EntryEditorSection.details) }
                }
            }
            .onChange(of: details?.field) { _, field in
                if let field { withAnimation(animation) { reader.scrollTo(field) } }
            }
            .onChange(of: focusExpanded) { _, open in
                if open { withAnimation(animation) { reader.scrollTo(EntryEditorSection.focus) } }
            }
        }
    }

    private var animation: Animation? { reduceMotion ? nil : .easeOut(duration: 0.22) }
}
