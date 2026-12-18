import SwiftUI

struct InsightFocusCard: View {
    let patterns: InsightFocusPatterns
    @State private var byLength = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var type

    private var labels: [String] {
        byLength ? ["Under 30 min", "30–59 min", "1 hr or more"] : ["Morning", "Afternoon", "Evening"]
    }

    var body: some View {
        let buckets = byLength ? patterns.lengths : patterns.times
        let columns = type.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 6))
        VStack(spacing: 0) {
            HStack {
                Text("Focus patterns").font(.headline).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                Text("\(patterns.count) rated sessions")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
            }
            Picker("Compare Focus ratings", selection: $byLength) {
                Text("Time of day").tag(false)
                Text("Session length").tag(true)
            }
            .pickerStyle(.segmented)
            .padding(.top, 14)

            columns {
                ForEach(buckets.indices, id: \.self) { index in
                    let bucket = buckets[index]
                    VStack(spacing: 5) {
                        InsightOrb(focus: CGFloat((bucket.average - 1) / 9), size: 39)
                            .padding(.bottom, 4)
                        Text(labels[index]).font(.subheadline.weight(.medium))
                        Text(StatsHelper.sessionCountText(bucket.count))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                    .accessibilityValue("Average focus \(bucket.average.formatted(.number.precision(.fractionLength(1)))) out of 10")
                }
            }
            .padding(.top, 17)
            .padding(.bottom, 12)

            if let best = InsightFocusPatterns.highest(in: buckets) {
                Divider()
                let prefix = byLength ? "Highest average focus · " : "Highest average focus "
                let detail = byLength ? ["under 30 minutes", "30–59 minutes", "an hour or more"][best]
                                      : ["in the morning", "in the afternoon", "in the evening"][best]
                Text("\(Text(prefix).foregroundStyle(.secondary))\(Text(detail).fontWeight(.semibold).foregroundStyle(ListeningStyle.slate(scheme)))")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .padding(.top, 12)
            }
        }
        .cardSurface(padding: 17)
    }
}
