import SwiftUI
import UIKit

// Reject vertical pans before they begin. Filtering after a SwiftUI drag
// starts is too late to hand that touch back to the enclosing ScrollView.
private struct InsightHorizontalPan: UIGestureRecognizerRepresentable {
    let moved: (CGFloat) -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return false }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y)
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        pan.maximumNumberOfTouches = 1
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        if pan.state == .began || pan.state == .changed || pan.state == .ended {
            moved(context.converter.localLocation.x)
        }
    }
}

/// Keep vertical pans available to the Insights scroll view. Both the chart
/// and recording waveform also accept an individual tap.
extension View {
    func insightScrub(width: CGFloat, action: @escaping (_ fraction: CGFloat, _ tap: Bool) -> Void) -> some View {
        func fraction(_ x: CGFloat) -> CGFloat { min(1, max(0, x / max(1, width))) }
        return contentShape(Rectangle())
            .onTapGesture { point in action(fraction(point.x), true) }
            .gesture(InsightHorizontalPan { x in action(fraction(x), false) })
    }
}

struct InsightHistoryChart: View {
    let timeline: InsightTimeline
    var category: String?
    var tint: Color?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var type
    @State private var selection: Int?
    @State private var revealed = false

    private var colour: Color {
        tint ?? (scheme == .light ? Color(red: 0.404, green: 0.498, blue: 0.596)
                                  : Color(red: 0.588, green: 0.729, blue: 0.808))
    }

    private var heading: (String, String) {
        if let selection, timeline.periods.indices.contains(selection) {
            let period = timeline.periods[selection]
            let date = period.start
            let name: String
            switch timeline.range {
            case .week: name = date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
            case .month: name = date.formatted(.dateTime.day().month(.abbreviated).year())
            case .year, .total:
                name = timeline.unit == .year ? date.formatted(.dateTime.year())
                    : date.formatted(.dateTime.month(.abbreviated).year())
            }
            return (name, period.detail)
        }
        let summary = StatsHelper.sessionCountText(timeline.sessions) + " · " + StatsHelper.dayCountText(timeline.days)
        return (category == nil ? "Practice over time" : summary, timeline.frequency)
    }

    private func tick(_ index: Int) -> String {
        let date = timeline.periods[index].start
        let last = timeline.periods.count - 1
        switch timeline.range {
        case .week: return date.formatted(.dateTime.weekday(.abbreviated))
        case .month:
            return index == 0 || index == last || (index + 1).isMultiple(of: 5) && index < last - 2
                ? date.formatted(.dateTime.day()) : ""
        case .year: return date.formatted(.dateTime.month(.narrow))
        case .total:
            let step = max(1, Int((Double(last) / 4).rounded()))
            guard index == last || index.isMultiple(of: step) && last - index > step / 2 else { return "" }
            return timeline.unit == .year ? date.formatted(.dateTime.year()) : date.formatted(.dateTime.month(.abbreviated))
        }
    }

    var body: some View {
        let (title, value) = heading
        let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 3))
            : AnyLayout(HStackLayout(spacing: 5))
        VStack(alignment: .leading, spacing: 7) {
            layout {
                Text(title)
                    .font(category == nil ? .subheadline.weight(.medium) : .footnote.weight(.medium))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(value).font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(minHeight: 20)
            GeometryReader { proxy in
                let periods = timeline.periods
                let peak = max(1, periods.map(\.seconds).max() ?? 0)
                let slot = proxy.size.width / CGFloat(max(1, periods.count))
                let height = proxy.size.height - 18
                let width = min(18, slot * 0.57)
                ZStack(alignment: .topLeading) {
                    ForEach(periods.indices, id: \.self) { index in
                        let period = periods[index]
                        let x = (CGFloat(index) + 0.5) * slot
                        let h = max(2, height * CGFloat(period.seconds) / CGFloat(peak))
                        let selected = selection == index
                        if period.count > 0 || !period.upcoming {
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(selected ? colour.mix(with: .primary, by: 0.27) : colour)
                                .frame(width: width, height: h)
                                .opacity(selected ? 1 : selection != nil ? 0.22 : period.count == 0 ? 0.28 : 1)
                                .scaleEffect(y: reduceMotion || revealed ? 1 : 0.09, anchor: .bottom)
                                .position(x: x, y: height - h / 2)
                        }
                        Text(tick(index)).font(.system(size: 11)).foregroundStyle(.secondary)
                            .fixedSize()
                            .position(x: min(max(x, 13), proxy.size.width - 13), y: height + 12)
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
                .insightScrub(width: proxy.size.width) { fraction, tap in
                    let index = min(periods.count - 1, Int(fraction * CGFloat(periods.count)))
                    selection = tap && selection == index ? nil : index
                }
            }
            .frame(height: category == nil ? 84 : 68)
        }
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 1.1)) { revealed = true }
        }
        .onChange(of: timeline) { selection = nil }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(category.map { "History for \($0)" } ?? "Practice over time")
        .accessibilityValue("\(title), \(value)")
        .accessibilityAdjustableAction { direction in
            let last = timeline.periods.count - 1
            switch direction {
            case .increment: selection = min(last, (selection ?? -1) + 1)
            case .decrement: selection = max(0, (selection ?? (last + 1)) - 1)
            @unknown default: break
            }
        }
        .accessibilityAction { selection = nil }
    }
}
