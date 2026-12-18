import SwiftUI

struct InsightTimeSlice: Equatable {
    let name: String
    let seconds: Int
    var isRemainder = false
    var history: InsightTimeline?
}

/// Both marks use the same unrounded times. When a single item dominates,
/// scale all the row bars down together to fit beside the labels.
struct InsightTimeScale {
    let total: Int
    let largest: Int

    init(_ slices: [InsightTimeSlice]) {
        total = slices.reduce(0) { $0 + $1.seconds }
        largest = slices.map(\.seconds).max() ?? 0
    }

    func fraction(_ seconds: Int) -> CGFloat {
        total > 0 ? CGFloat(seconds) / CGFloat(total) : 0
    }

    func percentage(_ seconds: Int) -> String {
        let rounded = Int((fraction(seconds) * 100).rounded())
        return rounded == 0 && seconds > 0 ? "<1%" : "\(rounded)%"
    }

    func rowWidth(_ seconds: Int, available: CGFloat, limit: CGFloat) -> CGFloat {
        guard seconds > 0, largest > 0 else { return 0 }
        let unit = min(available / CGFloat(total), limit / CGFloat(largest))
        return min(limit, max(1, CGFloat(seconds) * unit))
    }
}

struct InsightTimeCard: View {
    let title: String
    let slices: [InsightTimeSlice]
    let leader: String?
    let width: CGFloat
    let reader: ScrollViewProxy
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .subheadline) private var percentWidth = 38
    @State private var selection: Int?

    private static let colours: [Color] = [
        rgb(68, 109, 145), rgb(93, 169, 139), rgb(222, 155, 77), rgb(163, 121, 190), rgb(215, 117, 102),
        rgb(229, 193, 69), rgb(213, 120, 161), rgb(52, 159, 160), rgb(141, 132, 107), rgb(158, 117, 85)
    ]

    private static func rgb(_ red: Double, _ green: Double, _ blue: Double) -> Color {
        Color(red: red / 255, green: green / 255, blue: blue / 255)
    }

    private func colour(_ index: Int) -> Color {
        slices[index].isRemainder
            ? Color(red: 0.73, green: 0.74, blue: 0.76)
            : Self.colours[index % Self.colours.count]
    }

    var body: some View {
        let scale = InsightTimeScale(slices)
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            if scale.total > 0 {
                GeometryReader { area in
                    HStack(spacing: 0) {
                        ForEach(slices.indices, id: \.self) { index in
                            Rectangle()
                                .fill(colour(index))
                                .frame(width: area.size.width * scale.fraction(slices[index].seconds))
                                .opacity(selection == nil || selection == index ? 1 : 0.23)
                        }
                    }
                    .clipShape(Capsule())
                }
                .frame(height: 12)
                .padding(.vertical, 16)
                .overlay {
                    if selection != nil {
                        Button {
                            select(nil)
                        } label: {
                            Color.clear.contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Clear highlight for \(title.lowercased())")
                        .transition(.identity)
                    }
                }
            }

            ForEach(slices.indices, id: \.self) { index in
                VStack(spacing: 0) {
                    row(at: index, scale: scale)
                    if selection == index, let history = slices[index].history {
                        InsightHistoryChart(timeline: history, category: slices[index].name, tint: colour(index))
                            .padding(.horizontal, 3)
                            .padding(.top, 7)
                            .padding(.bottom, 12)
                        Divider()
                    }
                }
                .id("\(title)-\(index)")
            }
        }
        .padding(.horizontal, 17)
        .padding(.top, 17)
        .padding(.bottom, 12)
        .cardSurface(padding: 0)
        .onChange(of: slices) { selection = nil }
        .onChange(of: selection) { _, index in
            guard let index else { return }
            // Scroll only as far as needed to see the row and its new chart.
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                reader.scrollTo("\(title)-\(index)")
            }
        }
    }

    private func select(_ index: Int?) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.14)) {
            selection = index
        }
    }

    private func row(at index: Int, scale: InsightTimeScale) -> some View {
        let item = slices[index]
        let tint = colour(index)
        let active = selection == index
        let opacity = selection == nil || active ? 1.0 : 0.48
        let percent = scale.percentage(item.seconds)
        let duration = StatsHelper.formatDuration(item.seconds)
        let leader = item.name == self.leader && !item.isRemainder
        let stacked = type >= .xxLarge || width < 310
        let flow = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 5))
            : AnyLayout(HStackLayout(spacing: 9))
        let available = max(0, width - 34)
        let limit = min(95, available * 0.19)
        return Button {
            select(active ? nil : index)
        } label: {
            HStack(spacing: 8) {
                Circle().fill(tint).frame(width: 8, height: 8).opacity(opacity)
                flow {
                    Text(item.name)
                        .font(.callout.weight(leader ? .semibold : .regular))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 9) {
                        if leader || active {
                            Text(duration).font(.footnote).foregroundStyle(.secondary)
                        }
                        if stacked { Spacer(minLength: 0) }
                        Capsule().fill(tint)
                            .frame(width: scale.rowWidth(item.seconds, available: available, limit: limit), height: 5)
                            .frame(width: limit, alignment: .leading)
                            .opacity(opacity)
                        Text(percent)
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(minWidth: percentWidth, alignment: .trailing)
                    }
                    .fixedSize(horizontal: !stacked, vertical: true)
                }
            }
            .multilineTextAlignment(.leading)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tint.opacity(active ? 0.10 : 0))
                    .padding(.horizontal, -8)
                    .padding(.vertical, 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.name)
        .accessibilityValue("\(duration), \(percent)")
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}
