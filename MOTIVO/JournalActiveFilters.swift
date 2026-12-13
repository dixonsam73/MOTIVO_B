//
//  JournalActiveFilters.swift
//  MOTIVO
//
//  The pills under the journal's search field: one for each detailed
//  filter in force, in the order of their rows ("Practice ×", "Bach ×").
//  A pill removes its own filter; "Clear filters" removes them all. The
//  search text is not a filter here: it stays in its own field, with its
//  own clear button, and never becomes a pill.
//

import SwiftUI

enum JournalActiveFilters {

    enum Kind: String, CaseIterable {
        case instrument, activity, thread, ensemble, content, favourites, person
    }

    struct Pill: Equatable, Identifiable {
        let kind: Kind
        let label: String
        var id: Kind { kind }
    }

    static let personLabel = "One person"

    static func pills(instrument: String?, activity: String?, thread: String?, ensemble: String?,
                      content: ContentFilter, favourites: Bool, person: Bool) -> [Pill] {
        var out: [Pill] = []
        let named: [(Kind, String?)] = [(.instrument, instrument), (.activity, activity),
                                         (.thread, thread), (.ensemble, ensemble)]
        for (kind, value) in named {
            let text = (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty { out.append(Pill(kind: kind, label: text)) }
        }
        if content != .all { out.append(Pill(kind: .content, label: content.label)) }
        if favourites { out.append(Pill(kind: .favourites, label: "Favourites")) }
        if person { out.append(Pill(kind: .person, label: personLabel)) }
        return out
    }

    /// With one pill its own × already clears everything, so "Clear
    /// filters" appears from two.
    static func showsClearAll(pillCount: Int) -> Bool { pillCount >= 2 }

    static func removeLabel(_ pill: Pill) -> String { "Remove \(pill.label) filter" }
}

/// The wrapping row of pills, with "Clear filters" at the right of the
/// last line, or on a line of its own when there is no room.
struct JournalFilterPills: View {
    let pills: [JournalActiveFilters.Pill]
    let onRemove: (JournalActiveFilters.Kind) -> Void
    let onClearAll: () -> Void

    private var showsClearAll: Bool { JournalActiveFilters.showsClearAll(pillCount: pills.count) }

    var body: some View {
        PillFlowLayout(spacing: Theme.Spacing.s, lastIsTrailing: showsClearAll) {
            ForEach(pills) { pill in
                Button { onRemove(pill.kind) } label: {
                    HStack(spacing: 6) {
                        Text(pill.label)
                            .foregroundStyle(.primary)
                        Image(systemName: "xmark")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Theme.Colors.secondaryText)
                    }
                    .font(.footnote)
                    .padding(.leading, 12)
                    .padding(.trailing, 10)
                    .padding(.vertical, 6)
                    .background(Capsule(style: .continuous).fill(Theme.Colors.accent.opacity(0.14)))
                    .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(JournalActiveFilters.removeLabel(pill))
            }

            if showsClearAll {
                Button("Clear filters") { onClearAll() }
                    .font(.footnote)
                    .foregroundStyle(Theme.Colors.accent)
                    .buttonStyle(.plain)
                    .padding(.vertical, 6)
                    .padding(.leading, Theme.Spacing.xs)
            }
        }
    }
}

/// Left-to-right wrapping. A pill wider than the line is given the line's
/// width, so its text wraps and is never cut. With `lastIsTrailing` the
/// last subview sits at the right edge of its line.
struct PillFlowLayout: Layout {
    var spacing: CGFloat = 8
    var lastIsTrailing = false

    struct Placement: Equatable { var x: CGFloat; var y: CGFloat; var width: CGFloat; var height: CGFloat }

    /// The arithmetic, apart from SwiftUI so it can be tested. `sizes` are
    /// the subviews' sizes when offered `width`.
    static func place(sizes: [CGSize], width: CGFloat, spacing: CGFloat, lastIsTrailing: Bool) -> [Placement] {
        var out: [Placement] = []
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0
        var lineStart = 0
        func centreLine(_ range: Range<Int>, height: CGFloat) {
            for i in range { out[i].y += (height - out[i].height) / 2 }
        }
        for size in sizes {
            let w = min(size.width, width)
            if x > 0, x + w > width {
                centreLine(lineStart..<out.count, height: lineHeight)
                y += lineHeight + spacing; x = 0; lineHeight = 0; lineStart = out.count
            }
            out.append(Placement(x: x, y: y, width: w, height: size.height))
            x += w + spacing
            lineHeight = max(lineHeight, size.height)
        }
        centreLine(lineStart..<out.count, height: lineHeight)
        if lastIsTrailing, let last = out.indices.last { out[last].x = max(out[last].x, width - out[last].width) }
        return out
    }

    private func sizes(_ subviews: Subviews, width: CGFloat) -> [CGSize] {
        subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)) }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .greatestFiniteMagnitude
        let placed = Self.place(sizes: sizes(subviews, width: width), width: width, spacing: spacing, lastIsTrailing: false)
        let height = placed.map { $0.y + $0.height }.max() ?? 0
        let used = placed.map { $0.x + $0.width }.max() ?? 0
        return CGSize(width: proposal.width ?? used, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let placed = Self.place(sizes: sizes(subviews, width: bounds.width), width: bounds.width,
                                spacing: spacing, lastIsTrailing: lastIsTrailing)
        for (subview, p) in zip(subviews, placed) {
            subview.place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), anchor: .topLeading,
                          proposal: ProposedViewSize(width: p.width, height: p.height))
        }
    }
}
