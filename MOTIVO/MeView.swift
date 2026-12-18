// CHANGE-ID: 20260603_122700_MeView_PracticeWindowSpreadDots
// SCOPE: MeView-only Practice Window glyph polish: render three subtle delayed-fade dots for spread-through-day after the existing centre-out line reveal. No InsightEngine, data logic, card layout, timing, Theme, backend, Core Data, or other UI changes.
// SEARCH-TOKEN: 20260603_122700_MeView_PracticeWindowSpreadDots

// CHANGE-ID: 20260517_224800_MeView_VisualRhythmOnly
// SCOPE: MeView visual rhythm only — tighten compact stat-card padding and lower-page grid spacing; no data, animation, tint, ordering, backend, schema, or behaviour changes.
// SEARCH-TOKEN: 20260517_224800_MeView_VisualRhythmOnly

// CHANGE-ID: 20260429_152800_MeView_ThreadCardsTint
// SCOPE: MeView — apply existing card tint treatment to thread-specific insight cards when resolved tint source is Thread only; preserve instrument/activity tint behaviour.
// SEARCH-TOKEN: 20260429_152800_MeView_ThreadCardsTint

// CHANGE-ID: 20260429_143500_MeView_ThreadTintMode
// SCOPE: MeView tint handling only — add Thread tint source support after Theme enum expansion; preserve all insight/layout/data behaviour.
// SEARCH-TOKEN: 20260429_143500_MeView_ThreadTintMode

// CHANGE-ID: 20260428_092600_practice_window_delayed_dot_fade
// SCOPE: MeView-only PracticeWindowGlyph timing polish: keep centre-out line expansion speed, delay dominant dot reveal until line completes, and slow dot fade. No gating, layout, insight logic, or other cards changed.
// SEARCH-TOKEN: 20260428_092600_practice_window_delayed_dot_fade
// CHANGE-ID: 20260428_091500_practice_window_center_expand_dot_fade
// SCOPE: MeView-only PracticeWindowGlyph animation refinement: line expands from centre while optional dot fades in; preserves existing gating, delays, layout, insight logic, and other cards.
// SEARCH-TOKEN: 20260428_091500_practice_window_center_expand_dot_fade
// CHANGE-ID: 20260427_214700_practice_window_dot_line_optical_parity
// SCOPE: MeView-only PracticeWindowGlyph visual polish: optically extend line, retune dot positions, slow dot fade to Focus circle pace. No gating, layout, insight logic, or other cards changed.
// SEARCH-TOKEN: 20260427_214700_practice_window_dot_line_optical_parity
// CHANGE-ID: 20260427_213900_practice_window_dot_line_visual_parity
// SCOPE: MeView-only PracticeWindowGlyph visual polish: SessionShape width model, single line plus optional dot, spread line-only, no gating/layout/insight/other-card changes.
// SEARCH-TOKEN: 20260427_213900_practice_window_dot_line_visual_parity
// CHANGE-ID: 20260427_212900_practice_window_dot_line_glyph
// SCOPE: MeView-only Practice Window glyph replacement: remove haze/band drawing and render a fixed dot-on-line glyph with existing visibility-gated dual-delay fade. No insight logic, copy, card layout, Theme, backend, Core Data, or other cards changed.
// SEARCH-TOKEN: 20260427_212900_practice_window_dot_line_glyph
// CHANGE-ID: 20260427_214500_practice_window_gradient_peak_polish
// SCOPE: MeView-only PracticeWindowGlyphCanvas polish: align width model, increase band height, tighten/read peak, remove spread peak. No animation, gating, enum, layout, insight logic, Theme, backend, Core Data, or other cards changed.
// SEARCH-TOKEN: 20260427_214500_practice_window_gradient_peak_polish
// CHANGE-ID: 20260427_131430_pr_ss_visibility_delay_fix
// SCOPE: MeView-only refinement for PracticeRhythmGlyph and SessionShapeGlyph visibility gating: require meaningful viewport visibility before triggering/coordinating animation delay so scrolled-into-view glyphs use the local delay. No insight logic, layout, Theme, Focus cards, or other MeView cards changed.
// SEARCH-TOKEN: 20260427_131430_pr_ss_visibility_delay_fix
// CHANGE-ID: 20260427_125650_session_shape_glyph_polish
// SCOPE: MeView-only Session Shape glyph polish: adjust vertical optical centering, compress stroke-height contrast, and soften opacity. No insight logic, animation behaviour, card layout, Theme, PracticeRhythm, backend, Core Data, or unrelated UI changed.
// SEARCH-TOKEN: 20260427_125650_session_shape_glyph_polish

// CHANGE-ID: 20260427_121800_session_shape_stroke_glyph
// SCOPE: MeView-only Session Shape glyph: add a restrained 4-stroke variability glyph with PracticeRhythm-style visibility gating and settle animation. No insight logic, Theme, PracticeRhythm, backend, Core Data, or unrelated cards changed.
// SEARCH-TOKEN: 20260427_121800_session_shape_stroke_glyph

// CHANGE-ID: 20260427_113000_practice_rhythm_dual_delay_visibility_gate
// SCOPE: MeView-only PracticeRhythmGlyph polish: visibility-gate the settle animation and use coordinated delay only when the glyph was visible on the initial frame; use short local delay when reached by scroll. No insight logic, card layout, copy, Theme, backend, Core Data, or unrelated cards changed.
// SEARCH-TOKEN: 20260427_111500_practice_rhythm_visibility_gated_settle

// CHANGE-ID: 20260427_102600_practice_rhythm_glyph_settle_animation_fix
// SCOPE: MeView-only fix for PracticeRhythmGlyph settle animation: drive Canvas through an Animatable wrapper and defer insight-change settle until after the reset frame. No insight logic, card layout, copy, Theme, backend, Core Data, or unrelated cards changed.
// SEARCH-TOKEN: 20260427_102600_practice_rhythm_glyph_settle_animation_fix

// CHANGE-ID: 20260427_201500_meview_interpretive_insights_nonlazy
// SCOPE: MeView-only stability fix: render interpretive insight cards in a non-lazy local stack so visible cards remain stable while scrolling. No insight logic, card copy, existing analytics, backend, Theme, Core Data, or unrelated UI changes.
// SEARCH-TOKEN: 20260427_201500_meview_interpretive_insights_nonlazy

// CHANGE-ID: 20260426_211300_meview_practice_window
// SCOPE: MeView-only polish for interpretive insight cards: copy updates and neutral Practice window card. No existing analytics, layout patterns, Theme, Core Data, backend, tint, or unrelated card behaviour changes.
// SEARCH-TOKEN: 20260426_211300_meview_practice_window

// CHANGE-ID: 20260426_204000_meview_interpretive_insights
// SCOPE: MeView-only integration of local insight cards from InsightEngine: Emerging thread, Return pattern, and Session shape after the quality cluster. No Theme, tint, Core Data, backend, or existing analytics/card behaviour changes.
// SEARCH-TOKEN: 20260426_204000_meview_interpretive_insights

// CHANGE-ID: 20260426_111900_meview_focus_initial_zero_reveal
// SCOPE: MeView-only Focus card initial reveal polish: start the main Focus circle hidden/from zero on first page appearance, then preserve existing range-to-range value animation. No analytics, layout hierarchy, FocusCircleView, Theme, Core Data, backend, or navigation changes.
// SEARCH-TOKEN: 20260426_111900_meview_focus_initial_zero_reveal

// CHANGE-ID: 20260425_181500_meview_session_moment_tint_cards
// SCOPE: MeView-only visual polish: apply the active tint source to Longest session and First logged session cards using each card's concrete session. No analytics, layout, navigation, Theme, Core Data, backend, or other card changes.
// SEARCH-TOKEN: 20260425_181500_meview_session_moment_tint_cards

// CHANGE-ID: 20260425_173420_meview_highest_focus_delayed_reveal
// CHANGE-ID: 20260425_174850_highest_focus_reveal_timing
// SCOPE: MeView-only presentation polish: match Highest focus mini FocusCircle reveal pace to the main Focus animation and reset/replay that secondary reveal after range changes. No analytics, layout hierarchy, FocusCircleView, Theme, Core Data, backend, or navigation changes.
// SEARCH-TOKEN: 20260425_173420_meview_highest_focus_delayed_reveal

// CHANGE-ID: 20260425_171120_meview_quality_insight_label_tint_polish
// SCOPE: MeView-only polish for quality insight cards: clearer focus-specific titles, remove secondary avg-focus/time metadata, and tint only the card matching the active tint source. No analytics, layout hierarchy, navigation, Theme, SDV/BSDV, backend, or existing non-target card changes.
// SEARCH-TOKEN: 20260425_171120_meview_quality_insight_label_tint_polish

// CHANGE-ID: 20260425_170300_meview_quality_insights
// SCOPE: MeView-only quality insights layer below Focus card: highest focus session plus duration-weighted best thread/instrument/activity focus cards. No Theme, SDV/BSDV, backend schema, PublishService, or existing card changes.
// SEARCH-TOKEN: 20260425_170300_meview_quality_insights

// CHANGE-ID: 20260425_164850_meview_top_winner_tint_source_fix
// SCOPE: MeView-only tint-source correction: Top activity / Top instrument cards use the active semantic tint source without requiring range-local variation. No layout, analytics, Theme, SDV, Core Data, or backend changes.
// SEARCH-TOKEN: 20260425_164850_meview_top_winner_tint_source_fix

// CHANGE-ID: 20260425_163420_meview_top_winner_tint_cards_build_fix
// SCOPE: MeView-only build fix: keep Top activity / Top instrument tinting, restore StreaksCard neutral card surface. No UI, analytics, Theme, SDV, Core Data, or backend changes.
// SEARCH-TOKEN: 20260425_163420_meview_top_winner_tint_cards_build_fix

// CHANGE-ID: 20260425_161500_meview_top_winner_tint_cards
// SCOPE: MeView-only: tint Top activity / Top instrument winner card backgrounds according to active Theme tint source. No analytics, layout, SDV, Theme, Core Data, or backend changes.
// SEARCH-TOKEN: 20260425_161500_meview_top_winner_tint_cards

// CHANGE-ID: 20260425_112000_meview_focus_card_subtitle_removal
// SCOPE: MeView Focus card polish only: remove subtitle copy and rebalance internal Focus card spacing. No analytics, animation, rendering, Core Data, backend, or other card changes.
// SEARCH-TOKEN: 20260425_112000_meview_focus_card_subtitle_removal

// CHANGE-ID: 20260425_113000_meview_focus_circle_first_appearance_polish
// SCOPE: MeView-only Focus Circle first-appearance animation plus layout reposition/tightening. FocusCircleView, analytics, Core Data, and backend unchanged.
// SEARCH-TOKEN: 20260425_113000_meview_focus_circle_first_appearance_polish

// CHANGE-ID: 20260425_110500_meview_focus_circle_data_repair
// SCOPE: Restore MeView FocusCircle summary and repair local/backend focus aggregation using duration-weighted stored focus values. MeView only.
// SEARCH-TOKEN: 20260425_110500_meview_focus_circle_data_repair

// CHANGE-ID: 20260421_181500_meview_chart_palette_ranked
// SCOPE: Replace MeView time-distribution chart segment and legend colors with a MeView-local analytical rank-based palette. No layout, logic, Theme, ContentView, or Journal tint changes.
// SEARCH-TOKEN: 20260421_181500_meview_chart_palette_ranked

// CHANGE-ID: 20260318_193200_meview_owner_scoped_local_analytics
// SCOPE: Owner-scope MeView local analytics to the current local user ID while preserving backend fallback when no owner-local sessions exist. No UI/layout changes.

// CHANGE-ID: 20260309_170500_meview_backend_owner_fallback_narrow
// SCOPE: Add local-first connected-owner backend analytics fallback only when no local sessions exist on this device. Preserve local MeView behavior, SessionDetailView navigation, and thread analytics; backend mode leaves threads empty and longest/first informational only.
// SEARCH-TOKEN: 20260309_170500_meview_backend_owner_fallback_narrow
// CHANGE-ID: 20260305_103500_timecard_sessioncount_secondary
// SCOPE: MeView TimeCard typography: render session count as secondary text; no layout/logic changes.
// CHANGE-ID: 20260305_094600_meview_thread_analytics_v3
// CHANGE-ID: 20260305_100200_meview_avg_first_session
// SCOPE: MeView analytics: add Average session length + First session in range cards. MeView-only; no other logic/UI changes.
// SCOPE: MeView analytics: add time-by-thread distribution + top thread; rename activity distribution title. No changes outside MeView.
// CHANGE-ID: 20260106_221700-meview-calmtext-scrollindicators
// SCOPE: Visual-only: soften key highlight text + hide scroll indicators in MeView. No logic/state changes.
// CHANGE-ID: 20251015_150332-me-focus-from-notes
// SCOPE: Me dashboard — Focus average parsed from Session.notes token "FocusDotIndex: n" (fallback: legacy StateIndex→center dots).
// NOTES: Timestamp-only predicates; no schema changes.

import SwiftUI
import CoreData
import UIKit

private let qualityInsightMinimumDurationSeconds: Double = 300

private struct FocusInsightSession {
    let session: Session
    let title: String
    let date: Date?
    let seconds: Int
    let normalizedFocus: Double
}

private struct FocusCategoryInsight {
    let name: String
    let averageFocus: Double
    let seconds: Int
    let sessionCount: Int
}

private func timeDistribution(from sessions: [Session]) -> [InsightTimeSlice] {
    var totals: [String: Int] = [:]
    for s in sessions {
        let label = SessionActivity.name(for: s as NSManagedObject).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !label.isEmpty else { continue }
        let secs = (s.value(forKey: "durationSeconds") as? Int) ?? 0
        guard secs > 0 else { continue }
        totals[label, default: 0] += secs
    }
    guard !totals.isEmpty else { return [] }
    let sorted = totals.sorted { $0.value > $1.value }
    let head = Array(sorted.prefix(10))
    let tail = sorted.dropFirst(10)
    let headSlices = head.map { InsightTimeSlice(name: $0.key, seconds: $0.value) }
    let otherTotal = tail.reduce(0) { $0 + $1.value }
    return otherTotal > 0 ? headSlices + [InsightTimeSlice(name: "Other", seconds: otherTotal, isRemainder: true)] : headSlices
}


private struct ThreadAnalyticsResult {
    let title: String
    let slices: [InsightTimeSlice]
    let uniqueCount: Int
    let top: (name: String, seconds: Int)?
}

private func threadAnalytics(from sessions: [Session]) -> ThreadAnalyticsResult {
    var totals: [String: Int] = [:]
    for s in sessions {
        let raw = s.value(forKey: "threadLabel") as? String
        let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !trimmed.isEmpty else { continue }
        let secs = (s.value(forKey: "durationSeconds") as? Int) ?? 0
        guard secs > 0 else { continue }
        totals[trimmed, default: 0] += secs
    }

    guard !totals.isEmpty else { return .init(title: "Time by thread", slices: [], uniqueCount: 0, top: nil) }

    let sorted = totals.sorted { $0.value > $1.value }
    let uniqueCount = totals.count

    let head = Array(sorted.prefix(10))
    let tail = sorted.dropFirst(10)
    let headSlices = head.map { InsightTimeSlice(name: $0.key, seconds: $0.value) }
    let otherTotal = tail.reduce(0) { $0 + $1.value }
    let slices = otherTotal > 0 ? headSlices + [InsightTimeSlice(name: "Other", seconds: otherTotal, isRemainder: true)] : headSlices

    let top: (name: String, seconds: Int)? = sorted.first.map { ($0.key, $0.value) }

    return .init(title: "Time by thread", slices: slices, uniqueCount: uniqueCount, top: top)
}

struct MeView: View {
    @Environment(\.managedObjectContext) private var ctx
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var auth: AuthManager
    @AppStorage("appSettings_tintMode") private var tintModeRaw: String = Theme.TintMode.auto.rawValue
    @AppStorage("meViewSelectedRange_v1")
    private var persistedRangeRaw: String = StatsRange.total.rawValue

    @State private var range: StatsRange
    @State private var sessionStats: SessionStats = .init(count: 0, seconds: 0)
    @State private var avgSessionSeconds: Int64? = nil
    @State private var firstSessionDate: Date? = nil
    @State private var longestSessionSeconds: Int64? = nil
    @State private var longestSessionDate: Date? = nil
    @State private var longestSession: Session? = nil
    @State private var firstSession: Session? = nil
    @State private var selectedInsightSession: Session? = nil
    @State private var bestStreakRangeText: String? = nil
    @State private var currentStreakValue: Int = 0
    @State private var bestStreakValue: Int = 0
    @State private var isBackendAnalyticsMode = false
    @State private var backendAnalyticsLoadKey: String? = nil
    @State private var backendAnalyticsLoading = false

    @State private var allSessions: [Session] = []
    @State private var avgFocus: Double? = nil
    @State private var topInstrumentByTime: (name: String, seconds: Int)? = nil
    @State private var topActivityByTime: (name: String, seconds: Int)? = nil
    @State private var instrumentTintCounts: [String: Int] = [:]
    @State private var activityTintCounts: [String: Int] = [:]
    @State private var threadTintCounts: [String: Int] = [:]
    @State private var timeDistributionSlices: [InsightTimeSlice] = []
    @State private var threadDistributionSlices: [InsightTimeSlice] = []
    @State private var instrumentDistributionSlices: [InsightTimeSlice] = []
    @State private var threadUniqueCountInRange: Int = 0
    @State private var instrumentUniqueCountInRange: Int = 0
    @State private var topThread: (name: String, seconds: Int)? = nil
    @State private var uniqueActivityCount: Int = 0
    @State private var highestFocusSession: FocusInsightSession? = nil
    @State private var bestThreadFocus: FocusCategoryInsight? = nil
    @State private var bestInstrumentFocus: FocusCategoryInsight? = nil
    @State private var bestActivityFocus: FocusCategoryInsight? = nil
    @State private var insights: MeViewInsights? = nil
    @State private var practiceTimeline: InsightTimeline?
    @State private var showsPracticeHistory = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var focusPatterns: InsightFocusPatterns?
    @State private var recordingPairs: [InsightRecordingPair] = []
    @State private var recordingOwner: String?

    init() {
        let persisted =
            UserDefaults.standard.string(forKey: "meViewSelectedRange_v1")

        _range = State(
            initialValue:
                StatsRange(rawValue: persisted ?? "")
                ?? .total
        )
    }

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        GeometryReader { area in
            let layout = InsightLayout(
                width: area.size.width, regular: horizontalSizeClass == .regular, type: type,
                canSplit: sessionStats.count > 1 && (hasQualityInsights || hasVisibleInterpretiveInsights)
            )
            ScrollViewReader { reader in
                ScrollView {
                    VStack(spacing: layout.spacing) {
                        Picker("Range", selection: $range) {
                            ForEach(StatsRange.allCases) { Text($0.label).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 475)

                        overview(layout)
                        breakdowns(layout, reader: reader)
                            .id(range)
                    }
                    .frame(width: layout.contentWidth)
                    .padding(.top, Theme.Spacing.m)
                    .padding(.bottom, Theme.Spacing.xl)
                    .frame(maxWidth: .infinity)
                }
                .scrollIndicators(.hidden)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) {
                    Text("Insights").font(.headline)
                    if let subtitle = periodSubtitle {
                        Text(subtitle).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .accessibilityElement(children: .combine)
            }
        }
        .onAppear { Task { await reload() } }
        .task(id: canonicalLocalOwnerUserID) {
            recordingPairs = []
            guard let owner = canonicalLocalOwnerUserID else { return }
            let candidates = InsightRecordingPair.candidates(in: ctx, owner: owner, instrument: instrumentLabel(for:))
            let pairs = await InsightRecordingPair.available(from: candidates)
            guard !Task.isCancelled, owner == canonicalLocalOwnerUserID else { return }
            recordingOwner = owner
            recordingPairs = pairs
        }
        .onChange(of: range) { _, _ in
            Task { await reload() }
        }
        .onChange(of: auth.backendUserID) { _, _ in Task { await reload() } }
        .onChange(of: range) { _, newValue in
            persistedRangeRaw = newValue.rawValue
        }
        .appBackground()
        .navigationDestination(isPresented: Binding(
            get: { selectedInsightSession != nil },
            set: { isPresented in
                if !isPresented { selectedInsightSession = nil }
            }
        )) {
            if let session = selectedInsightSession {
                SessionDetailView(session: session)
            } else {
                EmptyView()
            }
        }
    }

    private func normalizedFocusValue(for average: Double) -> Double {
        let clampedVisualValue = max(1.0, min(10.0, average))
        return (clampedVisualValue - 1.0) / 9.0
    }

    // MARK: - Insights

    private var periodSubtitle: String? {
        if range == .total {
            guard let firstSessionDate else { return nil }
            return firstSessionDate.formatted(.dateTime.day().month(.abbreviated).year()) + " – Today"
        }
        let bounds = StatsHelper.dateBounds(for: range)
        guard let start = bounds.start, let end = bounds.end else { return nil }
        if range == .year { return start.formatted(.dateTime.year()) }
        if range == .month { return start.formatted(.dateTime.month(.wide).year()) }
        let formatter = DateIntervalFormatter()
        formatter.dateTemplate = "dMMMyyyy"
        return formatter.string(from: start, to: end.addingTimeInterval(-1))
    }

    @ViewBuilder
    private func overview(_ layout: InsightLayout) -> some View {
        if layout.twoColumns {
            HStack(alignment: .top, spacing: layout.spacing) {
                VStack(spacing: layout.spacing) {
                    summary(roomy: true)
                    patterns
                    thenAndNow
                    if !hasVisibleInterpretiveInsights { sessionHistory }
                }
                .frame(maxWidth: .infinity)
                VStack(spacing: layout.spacing) {
                    focus
                    focusComparison
                    if hasVisibleInterpretiveInsights { sessionHistory }
                    streaks
                }
                .frame(maxWidth: .infinity)
            }
        } else {
            VStack(spacing: layout.spacing) {
                summary(roomy: layout.roomy)
                patterns
                focus
                focusComparison
                thenAndNow
                sessionHistory
                streaks
            }
        }
    }

    private func summary(roomy: Bool) -> some View {
        InsightGroup {
            HStack(spacing: 10) {
                let duration = InsightDuration(stats: sessionStats, days: practiceTimeline?.days, average: avgSessionSeconds,
                                               instrument: topInstrumentByTime?.name, roomy: roomy, expanded: showsPracticeHistory)
                if practiceTimeline != nil {
                    Button {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
                            showsPracticeHistory.toggle()
                        }
                    } label: {
                        duration
                            .multilineTextAlignment(.leading)
                            .frame(minHeight: 72)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("insights.totalTime")
                    .accessibilityHint(showsPracticeHistory ? "Hide practice over time" : "Show practice over time")
                } else {
                    duration
                }
                if let avgFocus {
                    VStack(spacing: 5) {
                        InsightOrb(focus: CGFloat(normalizedFocusValue(for: avgFocus)), size: roomy ? 76 : 62)
                        Text("Focus").font(.footnote).foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 6)
                }
            }
            .frame(minHeight: avgFocus == nil ? 72 : (roomy ? 111 : 90))
            .padding(.vertical, 17)

            if showsPracticeHistory, let practiceTimeline {
                InsightHistoryChart(timeline: practiceTimeline)
                    .id(practiceTimeline.range)
                    .padding(.top, 11)
                    .padding(.bottom, 14)
            }

            if sessionStats.count == 1, let firstSessionDate {
                firstRow(firstSessionDate)
            }
        }
    }

    @ViewBuilder
    private var thenAndNow: some View {
        if recordingOwner == canonicalLocalOwnerUserID, !recordingPairs.isEmpty, !isBackendAnalyticsMode {
            let pairs = InsightRecordingPair.visible(recordingPairs, in: range)
            if !pairs.isEmpty {
                InsightRecordingCard(pairs: pairs, range: range)
            }
        }
    }

    @ViewBuilder
    private var focusComparison: some View {
        if let focusPatterns { InsightFocusCard(patterns: focusPatterns) }
    }

    @ViewBuilder
    private var patterns: some View {
        if let insights, hasVisibleInterpretiveInsights {
            InsightGroup {
                if insights.returnPattern != .insufficientData {
                    let rhythm = insights.returnPattern
                    InsightPattern(title: "Practice rhythm", value: rhythm.valueText,
                                   detail: rhythm == .varies ? "Uneven gaps between sessions" : "Similar gaps between sessions",
                                   graphic: .rhythm(rhythm))
                }
                if insights.practiceWindow != .insufficientData {
                    let window = insights.practiceWindow
                    InsightPattern(title: "Practice window", value: window.valueText,
                                   detail: window == .spreadThroughDay ? "No time of day stands out" : "Your usual time of day",
                                   graphic: .window(window))
                }
                if insights.sessionShape != .insufficientData {
                    let shape = insights.sessionShape
                    InsightPattern(title: "Session shape", value: shape.valueText,
                                   detail: shape == .wideRanging ? "A mix of short and long sessions" : shape.subtitleText,
                                   graphic: .shape(shape))
                }
                if let thread = insights.emergingThread {
                    let flow = type.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                        : AnyLayout(HStackLayout(spacing: 12))
                    flow {
                        VStack(alignment: .leading, spacing: 5) {
                            InsightLabel("Emerging thread")
                            threadBadge(thread.name)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Text("More regular in your practice")
                            .font(.footnote).foregroundStyle(.secondary)
                            .multilineTextAlignment(type.isAccessibilitySize ? .leading : .trailing)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 15)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    @ViewBuilder
    private var focus: some View {
        if hasQualityInsights {
            InsightGroup {
                if let best = highestFocusSession {
                    sessionLink(best.session) {
                        let duration = StatsHelper.formatDuration(best.seconds)
                        InsightReadout(title: "Highest focus", value: best.title,
                                       detail: best.date.map { sessionDate($0, year: false) + " · " + duration } ?? duration)
                        InsightOrb(focus: CGFloat(best.normalizedFocus), size: 42)
                    }
                }
                if bestThreadFocus != nil || bestInstrumentFocus != nil || bestActivityFocus != nil {
                    VStack(alignment: .leading, spacing: 4) {
                        InsightLabel("Most focused")
                        if let thread = bestThreadFocus {
                            focusCategory("Thread") { threadBadge(thread.name) }
                        }
                        if let instrument = bestInstrumentFocus {
                            focusCategory("Instrument") { categoryValue(instrument.name, source: .instrument) }
                        }
                        if let activity = bestActivityFocus {
                            focusCategory("Activity") { categoryValue(activity.name, source: .activity) }
                        }
                    }
                    .padding(.vertical, 14)
                }
            }
        }
    }

    private func focusCategory(_ label: String, @ViewBuilder value: () -> some View) -> some View {
        let flow = type.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 12))
        return flow {
            Text(label).font(.subheadline)
            value()
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: type.isAccessibilitySize ? .leading : .trailing)
        }
        .frame(minHeight: 28)
        .accessibilityElement(children: .combine)
    }

    private func categoryValue(_ label: String, source: Theme.ResolvedTintSource) -> some View {
        let tint = categoryTint(source, name: label)
        return Text(label)
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(type.isAccessibilitySize ? .leading : .trailing)
            .padding(.horizontal, tint == nil ? 0 : 9)
            .padding(.vertical, 3)
            .background(tint?.fill(ownerID: topWinnerTintOwnerID, scheme: colorScheme, strength: .pickerStrong) ?? .clear, in: Capsule())
    }

    private func threadBadge(_ name: String) -> some View {
        let tint = categoryTint(.thread, name: name)
        let accent = tint?.accent(ownerID: topWinnerTintOwnerID, scheme: colorScheme)
        return HStack(spacing: 6) {
            Image(systemName: "point.3.connected.trianglepath.dotted").accessibilityHidden(true)
            Text(name).fontWeight(.bold).fixedSize(horizontal: false, vertical: true)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(DetailWriting.threadForeground(for: accent))
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(tint?.fill(ownerID: topWinnerTintOwnerID, scheme: colorScheme, strength: .pickerStrong)
                    ?? EntryStyle.link.opacity(0.10), in: Capsule())
    }

    private func sessionDate(_ date: Date, year: Bool) -> String {
        var style = Date.FormatStyle.dateTime.weekday(.abbreviated).day().month(.abbreviated)
        if year { style = style.year() }
        return date.formatted(style) + " · " + date.formatted(.dateTime.hour(.twoDigits(amPM: .abbreviated)).minute(.twoDigits))
    }

    private func sessionLink(_ session: Session?, @ViewBuilder content: () -> some View) -> some View {
        let line = HStack(spacing: 12) {
            content()
            if session != nil {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 15)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        return Group {
            if let session {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    selectedInsightSession = session
                } label: {
                    line
                }
                .buttonStyle(InsightCardButtonStyle())
                .background {
                    if let tint = sessionMomentCardTint(for: session) {
                        tint.fill(ownerID: topWinnerTintOwnerID, scheme: colorScheme, strength: .cardMediumLight)
                            .padding(.horizontal, -22)
                    }
                }
            } else {
                line
            }
        }
    }

    private func firstRow(_ date: Date) -> some View {
        let title = range == .total ? "First logged session" : "First session this \(range.label.lowercased())"
        return sessionLink(firstSession) {
            InsightReadout(title: title, value: sessionDate(date, year: range == .total))
        }
    }

    @ViewBuilder
    private var sessionHistory: some View {
        if sessionStats.count != 1, firstSessionDate != nil || longestSessionDate != nil {
            InsightGroup {
                if let seconds = longestSessionSeconds, let date = longestSessionDate {
                    sessionLink(longestSession) {
                        InsightReadout(title: "Longest session", value: sessionDate(date, year: range == .total))
                        Text(StatsHelper.formatDuration(Int(seconds))).font(.headline).fixedSize()
                    }
                }
                if let firstSessionDate { firstRow(firstSessionDate) }
            }
        }
    }

    private var streaks: some View {
        InsightStreaks(current: currentStreakValue, best: bestStreakValue, dates: bestStreakRangeText,
                       allTime: !isBackendAnalyticsMode || range == .total)
    }

    private func breakdowns(_ layout: InsightLayout, reader: ScrollViewProxy) -> some View {
        let count = (uniqueActivityCount > 1 ? 1 : 0) + (topThread != nil ? 1 : 0)
            + (topInstrumentByTime != nil && (sessionStats.count != 1 || instrumentUniqueCountInRange > 1) ? 1 : 0)
        let columns = layout.columns(forChartCount: count)
        let width = (layout.contentWidth - CGFloat(columns - 1) * layout.spacing) / CGFloat(columns)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: layout.spacing, alignment: .top), count: columns),
                         spacing: layout.spacing) {
            if uniqueActivityCount > 1 {
                InsightTimeCard(title: "Time by activity", slices: timeDistributionSlices,
                                leader: topActivityByTime?.name, width: width, reader: reader)
            }
            if threadUniqueCountInRange > 1 {
                InsightTimeCard(title: "Time by thread", slices: threadDistributionSlices,
                                leader: topThread?.name, width: width, reader: reader)
            } else if let thread = topThread {
                singleCategory("Top thread", winner: thread, source: .thread)
            }
            if instrumentUniqueCountInRange > 1 {
                InsightTimeCard(title: "Time by instrument", slices: instrumentDistributionSlices,
                                leader: topInstrumentByTime?.name, width: width, reader: reader)
            } else if sessionStats.count != 1, let instrument = topInstrumentByTime {
                singleCategory("Top instrument", winner: instrument, source: .instrument)
            }
        }
    }

    private func singleCategory(_ title: String, winner: (name: String, seconds: Int), source: Theme.ResolvedTintSource) -> some View {
        let tint = categoryTint(source, name: winner.name)
        return HStack(spacing: 10) {
            InsightReadout(title: title, value: winner.name)
            Text(StatsHelper.formatDuration(winner.seconds)).font(.subheadline).foregroundStyle(.secondary)
        }
        .cardSurface(padding: 17, fillColor: tint?.fill(ownerID: topWinnerTintOwnerID, scheme: colorScheme,
                                                       strength: .cardMediumLight) ?? Theme.Colors.surface(colorScheme))
    }

    @MainActor
    private func reload() async {
        let localOwnerUserID = canonicalLocalOwnerUserID
        let localStats = (try? StatsHelper.fetchStats(in: ctx, range: range, ownerUserID: localOwnerUserID)) ?? .init(count: 0, seconds: 0)
        let localAllSessions = fetchSessions(limit: nil, start: nil, end: nil, ownerUserID: localOwnerUserID)

        guard localAllSessions.isEmpty,
              BackendEnvironment.shared.isConnected,
              let backendOwnerUserID = canonicalBackendOwnerUserID,
              backendOwnerUserID.isEmpty == false else {
            applyLocalAnalytics(localStats: localStats, allSessions: localAllSessions, ownerUserID: localOwnerUserID)
            return
        }

        let loadKey = backendOwnerUserID.lowercased() + "|" + range.rawValue
        if backendAnalyticsLoading, backendAnalyticsLoadKey == loadKey { return }
        if isBackendAnalyticsMode, backendAnalyticsLoadKey == loadKey { return }

        backendAnalyticsLoading = true
        defer { backendAnalyticsLoading = false }

        let result = await BackendEnvironment.shared.publish.fetchAllOwnerPostsForAnalytics(ownerUserID: backendOwnerUserID, pageSize: 500)
        switch result {
        case .success(let posts):
            applyBackendAnalytics(posts: posts, ownerUserID: backendOwnerUserID)
            backendAnalyticsLoadKey = loadKey
        case .failure:
            applyLocalAnalytics(localStats: localStats, allSessions: localAllSessions, ownerUserID: localOwnerUserID)
        }
    }

    @MainActor
    private func applyLocalAnalytics(localStats: SessionStats, allSessions: [Session], ownerUserID: String?) {
        isBackendAnalyticsMode = false
        backendAnalyticsLoadKey = nil
        sessionStats = localStats
        self.allSessions = allSessions
        currentStreakValue = Stats.currentStreakDays(sessions: allSessions)
        bestStreakValue = Stats.bestStreakDays(sessions: allSessions)
        if let best = Stats.bestStreakRange(sessions: allSessions) {
            bestStreakRangeText = formatStreakRange(start: best.start, end: best.end)
        } else {
            bestStreakRangeText = nil
        }
        let (start, end) = StatsHelper.dateBounds(for: range)
        let sessionsInRange = fetchSessions(limit: nil, start: start, end: end, ownerUserID: ownerUserID)
        insights = InsightEngine.insights(from: sessionsInRange)
        avgFocus = averageFocus(from: sessionsInRange)
        var longestSecs: Int64 = 0
        var longestDate: Date? = nil
        var longestFound: Session? = nil
        for s in sessionsInRange {
            let secs64 = (s.value(forKey: "durationSeconds") as? Int64)
            let secs = secs64 ?? Int64((s.value(forKey: "durationSeconds") as? Int) ?? 0)
            guard secs > 0 else { continue }
            if secs > longestSecs {
                longestSecs = secs
                longestDate = (s.value(forKey: "timestamp") as? Date)
                longestFound = s
            }
        }
        if longestSecs > 0, let ld = longestDate, let ls = longestFound {
            longestSessionSeconds = longestSecs
            longestSessionDate = ld
            longestSession = ls
        } else {
            longestSessionSeconds = nil
            longestSessionDate = nil
            longestSession = nil
        }
        timeDistributionSlices = timeDistribution(from: sessionsInRange)
        let activityTotals = categoryTotals(from: sessionsInRange) { s in
            let raw = SessionActivity.name(for: s as NSManagedObject)
            let label = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            return label.isEmpty ? nil : label
        }
        activityTintCounts = categoryCounts(from: sessionsInRange) { s in
            let raw = SessionActivity.name(for: s as NSManagedObject)
            let label = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            return label.isEmpty ? nil : label
        }
        uniqueActivityCount = activityTotals.count
        topActivityByTime = topDurationWinner(from: activityTotals)
        avgSessionSeconds = sessionStats.count > 0 ? Int64(sessionStats.seconds) / Int64(sessionStats.count) : nil
        let firstPair = sessionsInRange.compactMap { session -> (Session, Date)? in
            guard let date = session.value(forKey: "timestamp") as? Date else { return nil }
            return (session, date)
        }.min { lhs, rhs in
            lhs.1 < rhs.1
        }
        firstSessionDate = firstPair?.1
        firstSession = firstPair?.0
        let threadStats = threadAnalytics(from: sessionsInRange)
        threadDistributionSlices = threadStats.slices
        threadUniqueCountInRange = threadStats.uniqueCount
        topThread = threadStats.top
        threadTintCounts = categoryCounts(from: sessionsInRange) { s in
            threadLabel(for: s)
        }
        let instrumentTotals = categoryTotals(from: sessionsInRange) { s in
            instrumentLabel(for: s)
        }
        instrumentTintCounts = categoryCounts(from: sessionsInRange) { s in
            instrumentLabel(for: s)
        }
        instrumentUniqueCountInRange = instrumentTotals.count
        instrumentDistributionSlices = distributionSlices(from: instrumentTotals)
        topInstrumentByTime = topDurationWinner(from: instrumentTotals)

        let samples = sessionsInRange.compactMap { session -> InsightSample? in
            guard let date = session.timestamp else { return nil }
            let activity = SessionActivity.name(for: session).trimmingCharacters(in: .whitespacesAndNewlines)
            return InsightSample(date: date, seconds: Int(session.durationSeconds),
                                 activity: activity, thread: threadLabel(for: session), instrument: instrumentLabel(for: session),
                                 visualFocus: FocusCircleView.visualFocusValue(forStoredFocusValue: storedFocusValue(for: session)))
        }
        applyHistories(samples)
        focusPatterns = InsightFocusPatterns(samples: samples)

        highestFocusSession = highestFocusInsight(from: sessionsInRange)
        bestThreadFocus = bestFocusCategoryInsight(from: sessionsInRange, requiresMultipleEligibleGroups: true) { session in
            threadLabel(for: session)
        }

        if hasMeaningfulInstrumentVariation(in: allSessions, fallbackSessions: sessionsInRange) {
            bestInstrumentFocus = bestFocusCategoryInsight(from: sessionsInRange, requiresMultipleEligibleGroups: false) { session in
                instrumentLabel(for: session)
            }
        } else {
            bestInstrumentFocus = nil
        }

        if hasMeaningfulActivityVariation(in: allSessions, fallbackSessions: sessionsInRange) {
            bestActivityFocus = bestFocusCategoryInsight(from: sessionsInRange, requiresMultipleEligibleGroups: false) { session in
                let raw = SessionActivity.name(for: session as NSManagedObject)
                let label = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                return label.isEmpty ? nil : label
            }
        } else {
            bestActivityFocus = nil
        }
    }

    private func applyHistories(_ samples: [InsightSample]) {
        let history = InsightHistory(samples: samples, range: range)
        practiceTimeline = history?.summary
        history?.addHistories(to: &timeDistributionSlices, by: \.activity)
        history?.addHistories(to: &threadDistributionSlices, by: \.thread)
        history?.addHistories(to: &instrumentDistributionSlices, by: \.instrument)
    }

    @MainActor
    private func applyBackendAnalytics(posts: [BackendPost], ownerUserID: String) {
        let localOwnerUserID = canonicalLocalOwnerUserID
        let localAllSessions = fetchSessions(limit: nil, start: nil, end: nil, ownerUserID: localOwnerUserID)
        if localAllSessions.isEmpty == false {
            let localStats = (try? StatsHelper.fetchStats(in: ctx, range: range, ownerUserID: localOwnerUserID)) ?? .init(count: 0, seconds: 0)
            applyLocalAnalytics(localStats: localStats, allSessions: localAllSessions, ownerUserID: localOwnerUserID)
            return
        }

        isBackendAnalyticsMode = true
        allSessions = []

        let canonicalOwnerUserID = ownerUserID.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let allOwnerPosts = posts.filter {
            ($0.ownerUserID ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == canonicalOwnerUserID
        }

        let snapshot = StatsHelper.buildBackendStatsSnapshot(posts: allOwnerPosts, range: range, ownerUserID: canonicalOwnerUserID)
        sessionStats = snapshot.stats
        avgSessionSeconds = snapshot.stats.count > 0 ? Int64(snapshot.stats.seconds) / Int64(snapshot.stats.count) : nil
        avgFocus = backendAverageFocus(from: snapshot.filteredPosts)

        if let longest = snapshot.longestPost,
           let date = StatsHelper.analyticsDate(for: longest) {
            longestSessionSeconds = Int64(max(0, longest.durationSeconds ?? 0))
            longestSessionDate = date
            longestSession = nil
        } else {
            longestSessionSeconds = nil
            longestSessionDate = nil
            longestSession = nil
        }

        if let first = snapshot.firstPost,
           let date = StatsHelper.analyticsDate(for: first) {
            firstSessionDate = date
            firstSession = nil
        } else {
            firstSessionDate = nil
            firstSession = nil
        }

        uniqueActivityCount = snapshot.activityDistribution.count
        timeDistributionSlices = snapshot.activityDistribution.map { InsightTimeSlice(name: $0.label, seconds: $0.seconds) }
        topActivityByTime = snapshot.activityDistribution.first.map { (name: $0.label, seconds: $0.seconds) }
        activityTintCounts = Dictionary(uniqueKeysWithValues: snapshot.activityDistribution.map { ($0.label, max(0, $0.seconds)) })

        instrumentUniqueCountInRange = snapshot.instrumentDistribution.count
        instrumentDistributionSlices = snapshot.instrumentDistribution.map { InsightTimeSlice(name: $0.label, seconds: $0.seconds) }
        topInstrumentByTime = snapshot.instrumentDistribution.first.map { (name: $0.label, seconds: $0.seconds) }
        instrumentTintCounts = Dictionary(uniqueKeysWithValues: snapshot.instrumentDistribution.map { ($0.label, max(0, $0.seconds)) })

        threadDistributionSlices = []
        threadUniqueCountInRange = 0
        threadTintCounts = [:]
        topThread = nil
        highestFocusSession = nil
        bestThreadFocus = nil
        bestInstrumentFocus = nil
        bestActivityFocus = nil
        insights = nil // InsightEngine remains local-only; backend-only fallback keeps interpretive cards silent.
        focusPatterns = nil
        applyHistories(snapshot.filteredPosts.compactMap { post in
            guard let date = StatsHelper.analyticsDate(for: post) else { return nil }
            return InsightSample(date: date, seconds: max(0, post.durationSeconds ?? 0),
                                 activity: StatsHelper.backendActivityLabel(post), instrument: StatsHelper.backendInstrumentLabel(post))
        })

        currentStreakValue = StatsHelper.backendCurrentStreakDays(from: snapshot.filteredPosts)
        bestStreakValue = StatsHelper.backendBestStreakDays(from: snapshot.filteredPosts)
        if let bestRange = backendBestStreakRange(from: snapshot.filteredPosts.compactMap({ StatsHelper.analyticsDate(for: $0) })) {
            bestStreakRangeText = formatStreakRange(start: bestRange.start, end: bestRange.end)
        } else {
            bestStreakRangeText = nil
        }
    }

    private var canonicalBackendOwnerUserID: String? {
        let raw = (auth.backendUserID ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return raw.isEmpty ? nil : raw
    }

    private var canonicalLocalOwnerUserID: String? {
        #if DEBUG
        if BackendEnvironment.shared.isConnected == false,
           let override = UserDefaults.standard.string(forKey: "Debug.currentUserIDOverride")?.trimmingCharacters(in: .whitespacesAndNewlines),
           !override.isEmpty {
            return override
        }
        #endif

        if let authID = auth.currentUserID?.trimmingCharacters(in: .whitespacesAndNewlines),
           !authID.isEmpty {
            return authID
        }

        let persisted = (PersistenceController.shared.currentUserID ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return persisted.isEmpty ? nil : persisted
    }

    private var tintMode: Theme.TintMode {
        Theme.TintMode(rawValue: tintModeRaw) ?? .auto
    }

    private var topWinnerTintOwnerID: String? {
        canonicalLocalOwnerUserID ?? canonicalBackendOwnerUserID
    }

    private var topWinnerActiveTintSource: Theme.ResolvedTintSource {
        switch tintMode {
        case .off:
            return .off
        case .instrument:
            return .instrument
        case .activity:
            return .activity
        case .thread:
            return .thread
        case .auto:
            if let storedSource = Theme.storedAutoTintSource(), storedSource != .off {
                return storedSource
            }

            let globalInstrumentCounts = categoryCounts(from: allSessions) { s in
                instrumentLabel(for: s)
            }
            let globalActivityCounts = categoryCounts(from: allSessions) { s in
                let raw = SessionActivity.name(for: s as NSManagedObject)
                let label = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                return label.isEmpty ? nil : label
            }
            let globalThreadCounts = categoryCounts(from: allSessions) { s in
                threadLabel(for: s)
            }

            if globalInstrumentCounts.isEmpty == false || globalActivityCounts.isEmpty == false || globalThreadCounts.isEmpty == false {
                return Theme.resolvedTintSource(
                    tintMode: .auto,
                    instrumentCounts: globalInstrumentCounts,
                    activityCounts: globalActivityCounts,
                    threadCounts: globalThreadCounts,
                    persistedAutoSource: nil,
                    persistAutoSource: false
                )
            }

            return Theme.resolvedTintSource(
                tintMode: .auto,
                instrumentCounts: instrumentTintCounts,
                activityCounts: activityTintCounts,
                threadCounts: threadTintCounts,
                persistedAutoSource: nil,
                persistAutoSource: false
            )
        }
    }

    private var hasQualityInsights: Bool {
        highestFocusSession != nil || bestThreadFocus != nil || bestInstrumentFocus != nil || bestActivityFocus != nil
    }

    private var hasVisibleInterpretiveInsights: Bool {
        guard let insights else { return false }
        return insights.emergingThread != nil ||
            insights.returnPattern != .insufficientData ||
            insights.practiceWindow != .insufficientData ||
            insights.sessionShape != .insufficientData
    }

    private func categoryTint(_ source: Theme.ResolvedTintSource, name: String) -> Theme.ResolvedTint? {
        guard topWinnerActiveTintSource == source else { return nil }
        return Theme.ResolvedTint(source: source,
                                  instrumentLabel: source == .instrument ? name : nil,
                                  activityLabel: source == .activity ? name : nil,
                                  threadLabel: source == .thread ? name : nil)
    }

    private func sessionMomentCardTint(for session: Session?) -> Theme.ResolvedTint? {
        guard let session else { return nil }

        switch topWinnerActiveTintSource {
        case .instrument:
            guard let label = instrumentLabel(for: session) else { return nil }
            return Theme.ResolvedTint(
                source: .instrument,
                instrumentLabel: label,
                activityLabel: nil
            )
        case .activity:
            let label = SessionActivity.name(for: session as NSManagedObject)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard label.isEmpty == false else { return nil }
            return Theme.ResolvedTint(
                source: .activity,
                instrumentLabel: nil,
                activityLabel: label
            )
        case .thread:
            guard let label = threadLabel(for: session) else { return nil }
            return Theme.ResolvedTint(
                source: .thread,
                instrumentLabel: nil,
                activityLabel: nil,
                threadLabel: label
            )
        case .off:
            return nil
        }
    }

    private func backendBestStreakRange(from dates: [Date]) -> (start: Date, end: Date)? {
        Stats.bestStreakRange(dates: dates).map { ($0.start, $0.end) }
    }

    private func fetchSessions(limit: Int?, start: Date?, end: Date?, ownerUserID: String?) -> [Session] {
        let req = NSFetchRequest<Session>(entityName: "Session")
        var preds: [NSPredicate] = []
        if let ownerUserID, ownerUserID.isEmpty == false {
            preds.append(NSPredicate(format: "ownerUserID == %@", ownerUserID))
        }
        if let start, let end { preds.append(NSPredicate(format: "timestamp >= %@ AND timestamp < %@", start as NSDate, end as NSDate)) }
        else if let start { preds.append(NSPredicate(format: "timestamp >= %@", start as NSDate)) }
        else if let end { preds.append(NSPredicate(format: "timestamp < %@", end as NSDate)) }
        if !preds.isEmpty { req.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: preds) }
        req.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        if let limit { req.fetchLimit = limit }
        do { return try ctx.fetch(req).filter { !$0.isThought } } catch { return [] }
    }

    // MARK: - Focus (duration-weighted visual average)
    private func averageFocus(from sessions: [Session]) -> Double? {
        guard sessions.isEmpty == false else { return nil }

        var weightedTotal = 0.0
        var durationTotal = 0.0

        for session in sessions {
            guard let storedValue = storedFocusValue(for: session),
                  let visualValue = FocusCircleView.visualFocusValue(forStoredFocusValue: storedValue) else { continue }

            let duration = sessionDurationSeconds(for: session)
            guard duration > 0 else { continue }

            weightedTotal += Double(visualValue) * duration
            durationTotal += duration
        }

        guard durationTotal > 0 else { return nil }
        return weightedTotal / durationTotal
    }

    private func highestFocusInsight(from sessions: [Session]) -> FocusInsightSession? {
        var best: (session: Session, visualFocus: Double, duration: Double, date: Date?)?

        for session in sessions {
            let duration = sessionDurationSeconds(for: session)
            guard duration >= qualityInsightMinimumDurationSeconds,
                  let storedValue = storedFocusValue(for: session),
                  let visualValue = FocusCircleView.visualFocusValue(forStoredFocusValue: storedValue) else { continue }

            let candidate = (session: session, visualFocus: Double(visualValue), duration: duration, date: session.value(forKey: "timestamp") as? Date)
            if let current = best {
                if candidate.visualFocus > current.visualFocus {
                    best = candidate
                } else if candidate.visualFocus == current.visualFocus {
                    if candidate.duration > current.duration {
                        best = candidate
                    } else if candidate.duration == current.duration,
                              (candidate.date ?? .distantPast) > (current.date ?? .distantPast) {
                        best = candidate
                    }
                }
            } else {
                best = candidate
            }
        }

        guard let best else { return nil }
        let title = (best.session.value(forKey: "title") as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return FocusInsightSession(
            session: best.session,
            title: (title?.isEmpty == false ? title : nil) ?? "Session",
            date: best.date,
            seconds: Int(best.duration),
            normalizedFocus: max(0.0, min(1.0, best.visualFocus / 11.0))
        )
    }

    private func bestFocusCategoryInsight(
        from sessions: [Session],
        requiresMultipleEligibleGroups: Bool,
        label: (Session) -> String?
    ) -> FocusCategoryInsight? {
        struct Bucket {
            var weightedTotal: Double = 0
            var durationTotal: Double = 0
            var sessionCount: Int = 0
        }

        var buckets: [String: Bucket] = [:]

        for session in sessions {
            guard let raw = label(session) else { continue }
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmed.isEmpty == false,
                  let storedValue = storedFocusValue(for: session),
                  let visualValue = FocusCircleView.visualFocusValue(forStoredFocusValue: storedValue) else { continue }

            let duration = sessionDurationSeconds(for: session)
            guard duration >= qualityInsightMinimumDurationSeconds else { continue }

            var bucket = buckets[trimmed, default: Bucket()]
            bucket.weightedTotal += Double(visualValue) * duration
            bucket.durationTotal += duration
            bucket.sessionCount += 1
            buckets[trimmed] = bucket
        }

        let eligible = buckets.compactMap { entry -> FocusCategoryInsight? in
            let bucket = entry.value
            guard bucket.durationTotal > 0 else { return nil }
            guard bucket.sessionCount >= 2 else { return nil }

            return FocusCategoryInsight(
                name: entry.key,
                averageFocus: bucket.weightedTotal / bucket.durationTotal,
                seconds: Int(bucket.durationTotal),
                sessionCount: bucket.sessionCount
            )
        }
        guard eligible.count >= (requiresMultipleEligibleGroups ? 2 : 1) else { return nil }
        return eligible.sorted { lhs, rhs in
            if lhs.averageFocus != rhs.averageFocus { return lhs.averageFocus > rhs.averageFocus }
            if lhs.seconds != rhs.seconds { return lhs.seconds > rhs.seconds }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }.first
    }

    private func hasMeaningfulInstrumentVariation(in sessions: [Session], fallbackSessions: [Session]) -> Bool {
        let counts = meaningfulCounts(primary: sessions, fallback: fallbackSessions) { session in
            instrumentLabel(for: session)
        }
        let sortedCounts = counts.values.sorted(by: >)
        guard sortedCounts.count >= 2 else { return false }
        return sortedCounts.dropFirst().first ?? 0 >= 2
    }

    private func hasMeaningfulActivityVariation(in sessions: [Session], fallbackSessions: [Session]) -> Bool {
        let counts = meaningfulCounts(primary: sessions, fallback: fallbackSessions) { session in
            let raw = SessionActivity.name(for: session as NSManagedObject)
            let label = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            return label.isEmpty ? nil : label
        }
        let sortedCounts = counts.values.sorted(by: >)
        guard sortedCounts.count >= 2 else { return false }
        return (sortedCounts.dropFirst().first ?? 0) >= 2 || sortedCounts.count >= 3
    }

    private func meaningfulCounts(primary: [Session], fallback: [Session], label: (Session) -> String?) -> [String: Int] {
        let primaryCounts = categoryCounts(from: primary, label: label)
        if primaryCounts.isEmpty == false { return primaryCounts }
        return categoryCounts(from: fallback, label: label)
    }

    private func backendAverageFocus(from posts: [BackendPost]) -> Double? {
        guard posts.isEmpty == false else { return nil }

        var weightedTotal = 0.0
        var durationTotal = 0.0

        for post in posts {
            guard let storedValue = post.effort,
                  storedValue != 5,
                  let visualValue = FocusCircleView.visualFocusValue(forStoredFocusValue: storedValue),
                  let durationSeconds = post.durationSeconds,
                  durationSeconds > 0 else { continue }

            weightedTotal += Double(visualValue) * Double(durationSeconds)
            durationTotal += Double(durationSeconds)
        }

        guard durationTotal > 0 else { return nil }
        return weightedTotal / durationTotal
    }

    /// Parse legacy focus tokens from Session.notes. Current saved values should come from attributes first.
    private func focusFromNotes(for s: Session) -> Int? {
        let attrs = s.entity.attributesByName
        guard attrs["notes"] != nil else { return nil }
        guard let notes = s.value(forKey: "notes") as? String, !notes.isEmpty else { return nil }

        if let n = extractInt(after: "FocusDotIndex:", in: notes), (0...11).contains(n) {
            return n == 5 ? nil : n
        }

        if let n = extractInt(after: "StateIndex:", in: notes), (0...3).contains(n) {
            let visualCenters = [1, 4, 7, 10]
            return FocusCircleView.storedFocusValue(forVisualFocusValue: visualCenters[n])
        }

        return nil
    }

    /// Current focus source: stored mood first, effort fallback. Legacy focus attributes remain as final fallback.
    private func focusFromAttributes(for s: Session) -> Int? {
        let attrs = s.entity.attributesByName
        let preferred = ["mood", "effort", "focusDotIndex", "focusIndex", "focus", "stateIndex"]

        for key in preferred where attrs[key] != nil {
            if let value = numericValue(for: key, in: s),
               let storedValue = clampedStoredFocusValue(value) {
                return storedValue
            }
        }

        if let key = attrs.keys.first(where: { $0.lowercased().contains("focus") }),
           let value = numericValue(for: key, in: s),
           let storedValue = clampedStoredFocusValue(value) {
            return storedValue
        }

        return nil
    }

    private func storedFocusValue(for session: Session) -> Int? {
        focusFromAttributes(for: session) ?? focusFromNotes(for: session)
    }

    private func sessionDurationSeconds(for session: Session) -> Double {
        if let n = session.value(forKey: "durationSeconds") as? NSNumber { return max(0.0, n.doubleValue) }
        if let i = session.value(forKey: "durationSeconds") as? Int { return max(0.0, Double(i)) }
        if let d = session.value(forKey: "durationSeconds") as? Double { return max(0.0, d) }
        if let i16 = session.value(forKey: "durationSeconds") as? Int16 { return max(0.0, Double(i16)) }
        if let i32 = session.value(forKey: "durationSeconds") as? Int32 { return max(0.0, Double(i32)) }
        if let i64 = session.value(forKey: "durationSeconds") as? Int64 { return max(0.0, Double(i64)) }
        return 0.0
    }

    private func extractInt(after token: String, in text: String) -> Int? {
        guard let range = text.range(of: token) else { return nil }
        let tail = text[range.upperBound...]
        let line = tail.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false).first ?? ""
        return Int(line.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private func numericValue(for key: String, in s: Session) -> Double? {
        if let n = s.value(forKey: key) as? NSNumber { return n.doubleValue }
        if let i = s.value(forKey: key) as? Int { return Double(i) }
        if let d = s.value(forKey: key) as? Double { return d }
        if let i16 = s.value(forKey: key) as? Int16 { return Double(i16) }
        if let i32 = s.value(forKey: key) as? Int32 { return Double(i32) }
        if let i64 = s.value(forKey: key) as? Int64 { return Double(i64) }
        return nil
    }

    private func clampedStoredFocusValue(_ value: Double) -> Int? {
        guard value.isFinite else { return nil }
        let rounded = Int(round(value))
        guard (0...11).contains(rounded), rounded != 5 else { return nil }
        return rounded
    }

    // MARK: - Time-based category helpers
    private func threadLabel(for session: Session) -> String? {
        let raw = session.value(forKey: "threadLabel") as? String
        let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    private func categoryTotals(from sessions: [Session], label: (Session) -> String?) -> [String: Int] {
        var totals: [String: Int] = [:]
        for s in sessions {
            guard let raw = label(s) else { continue }
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let secs = (s.value(forKey: "durationSeconds") as? Int) ?? Int((s.value(forKey: "durationSeconds") as? Int64) ?? 0)
            guard secs > 0 else { continue }
            totals[trimmed, default: 0] += secs
        }
        return totals
    }

    private func categoryCounts(from sessions: [Session], label: (Session) -> String?) -> [String: Int] {
        var counts: [String: Int] = [:]
        for s in sessions {
            guard let raw = label(s) else { continue }
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            counts[trimmed, default: 0] += 1
        }
        return counts
    }

    private func distributionSlices(from totals: [String: Int]) -> [InsightTimeSlice] {
        guard !totals.isEmpty else { return [] }
        let sorted = totals.sorted { $0.value > $1.value }
        let head = Array(sorted.prefix(10))
        let tail = sorted.dropFirst(10)
        let headSlices = head.map { InsightTimeSlice(name: $0.key, seconds: $0.value) }
        let otherTotal = tail.reduce(0) { $0 + $1.value }
        return otherTotal > 0 ? headSlices + [InsightTimeSlice(name: "Other", seconds: otherTotal, isRemainder: true)] : headSlices
    }

    private func topDurationWinner(from totals: [String: Int]) -> (name: String, seconds: Int)? {
        guard !totals.isEmpty else { return nil }
        let sorted = totals.sorted { lhs, rhs in
            if lhs.value != rhs.value { return lhs.value > rhs.value }
            return lhs.key.localizedCaseInsensitiveCompare(rhs.key) == .orderedAscending
        }
        guard let top = sorted.first else { return nil }
        return (name: top.key, seconds: top.value)
    }

    // MARK: Instrument label (safe)
    private func instrumentLabel(for s: Session) -> String? {
        let rels = s.entity.relationshipsByName
        if rels["instrument"] != nil, let obj = s.value(forKey: "instrument") as? NSManagedObject {
            if let name = stringAttribute(from: obj, keys: ["name","title","label"]) { return name }
        }
        if let name = stringAttribute(from: s, keys: ["instrumentName","instrument","instrument_title","instrumentLabel"]) { return name }
        return stringAttribute(containing: "instrument", from: s)
    }

    private func stringAttribute(from obj: AnyObject, keys: [String]) -> String? {
        guard let mo = obj as? NSManagedObject else { return nil }
        let attrs = mo.entity.attributesByName
        for k in keys {
            if attrs[k] != nil, let s = mo.value(forKey: k) as? String {
                let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { return trimmed }
            }
        }
        return nil
    }

    private func stringAttribute(containing needle: String, from obj: AnyObject) -> String? {
        guard let mo = obj as? NSManagedObject else { return nil }
        let attrs = mo.entity.attributesByName
        if let k = attrs.keys.first(where: { $0.lowercased().contains(needle.lowercased()) }),
           let s = mo.value(forKey: k) as? String {
            let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
        return nil
    }

    private func formatStreakRange(start: Date, end: Date) -> String {
        Stats.streakRangeText(start: start, end: end)
    }
}

// MARK: - Insights layout

struct InsightLayout {
    let contentWidth: CGFloat
    let roomy: Bool
    let twoColumns: Bool
    let chartColumns: Int
    let spacing: CGFloat

    init(width: CGFloat, regular: Bool, type: DynamicTypeSize, canSplit: Bool = true) {
        roomy = regular && width >= 720 && !type.isAccessibilitySize
        twoColumns = roomy && canSplit
        // The overview and every optional card below it share the same outer edges.
        let maximum: CGFloat = roomy ? (twoColumns ? 1086 : 616) : WideWindow.columnWidth
        contentWidth = max(0, min(width - (roomy ? 44 : 32), maximum))
        chartColumns = twoColumns ? (contentWidth >= 990 && type < .xxLarge ? 3 : 2) : 1
        spacing = roomy ? 18 : 13
    }

    func columns(forChartCount count: Int) -> Int {
        // A single card under a split overview still occupies one overview column.
        min(chartColumns, max(2, count))
    }
}

/// Only the rows that have data contribute a divider.
private struct InsightGroup<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var horizontal
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Group(subviews: content) { rows in
                ForEach(rows) { row in
                    if row.id != rows.first?.id { Divider() }
                    row
                }
            }
        }
        .padding(.horizontal, horizontal == .regular ? 22 : 17)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface(padding: 0)
    }
}

private struct InsightDuration: View {
    let stats: SessionStats
    let days: Int?
    let average: Int64?
    let instrument: String?
    let roomy: Bool
    let expanded: Bool
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 37
    @ScaledMetric(relativeTo: .title2) private var unitSize: CGFloat = 23

    private var caption: String {
        let count = StatsHelper.sessionCountText(stats.count) + (days.map { " · " + StatsHelper.dayCountText($0) } ?? "")
        if stats.count == 1, let instrument { return count + " · " + instrument }
        guard stats.count > 1, let average else { return count }
        let duration = (60..<3600).contains(average) ? "\(average / 60) min" : StatsHelper.formatDuration(Int(average))
        return count + " · " + duration + " avg"
    }

    var body: some View {
        let hours = stats.seconds / 3600
        let minutes = stats.seconds % 3600 / 60
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                if hours > 0 {
                    Text("\(hours)")
                    unit("h")
                }
                if hours == 0 || minutes > 0 {
                    Text(StatsHelper.underOneMinute(stats.seconds) == nil ? "\(minutes)" : "<1")
                    unit("min")
                }
                if days != nil {
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                        .rotationEffect(.degrees(expanded ? 180 : 0))
                        .padding(.leading, 4)
                        .accessibilityHidden(true)
                }
            }
            .font(.system(size: numberSize * (roomy ? 1.13 : 1), weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.55)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(StatsHelper.formatDuration(stats.seconds))
            ViewThatFits(in: .horizontal) {
                Text(caption).font(.subheadline).fixedSize()
                Text(caption).font(.footnote).fixedSize()
                Text(caption).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func unit(_ text: String) -> some View {
        Text(text).font(.system(size: unitSize, weight: .medium)).foregroundStyle(.secondary)
    }
}

private struct InsightLabel: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text).font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
    }
}

private struct InsightReadout: View {
    let title: String
    let value: String
    var detail: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            InsightLabel(title)
            Text(value).font(.headline)
            if let detail {
                Text(detail).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct InsightPattern: View {
    let title: String
    let value: String
    let detail: String?
    let graphic: PracticeGraphic
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.horizontalSizeClass) private var horizontal

    var body: some View {
        let flow = type.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 10))
        flow {
            InsightReadout(title: title, value: value, detail: detail)
            InsightReveal(duration: 2.6) { progress in
                PracticeGraphicCanvas(graphic: graphic, progress: progress)
                    .frame(width: 108, height: 56)
                    .frame(height: graphic.rowHeight)
            }
            .id(graphic)
            .scaleEffect(horizontal == .regular ? 1 : 0.9)
            .frame(width: horizontal == .regular ? 108 : 98)
        }
        .padding(.vertical, horizontal == .regular ? 20 : 15)
        .accessibilityElement(children: .combine)
    }
}

private struct InsightStreaks: View {
    let current: Int
    let best: Int
    let dates: String?
    let allTime: Bool
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let flow = type.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 18))
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Streaks").font(.headline).accessibilityAddTraits(.isHeader)
                Spacer()
                if allTime { Text("All time").font(.subheadline).foregroundStyle(.secondary) }
            }
            flow {
                metric("Current", current)
                Divider()
                metric("Best", best, dates: dates)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .cardSurface(padding: 17)
    }

    private func metric(_ label: String, _ days: Int, dates: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            InsightLabel(label)
            Text(StatsHelper.dayCountText(days)).font(.title3.weight(.semibold))
            if let dates { Text(dates).font(.footnote).foregroundStyle(.secondary) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

fileprivate struct InsightCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// The visible orbs and pattern drawings start together. A drawing below
/// the fold gets the same reveal when it first scrolls into view.
private struct InsightReveal<Content: View>: View {
    var duration: TimeInterval = 5
    @ViewBuilder var content: (CGFloat) -> Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false

    var body: some View {
        content(reduceMotion || revealed ? 1 : 0)
            .accessibilityHidden(true)
            .onScrollVisibilityChange(threshold: 0.72) { visible in
                guard visible, !revealed else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: duration)) {
                    revealed = true
                }
            }
            .onDisappear { revealed = false }
    }
}

struct InsightOrb: View {
    let focus: CGFloat
    let size: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        InsightReveal { progress in
            FocusCircleView(normalizedFocus: focus * progress, size: size)
                .opacity(Double(progress))
                .scaleEffect(0.95 + 0.05 * progress)
                .animation(reduceMotion ? nil : .easeOut(duration: 5), value: focus)
        }
    }
}

private enum PracticeGraphic: Hashable {
    case rhythm(ReturnPatternInsight)
    case window(PracticeWindowInsight)
    case shape(SessionShapeInsight)

    // Keep the existing layout footprint around the common 108 × 56 drawing.
    var rowHeight: CGFloat {
        switch self {
        case .rhythm: 26
        case .window: 34
        case .shape: 56
        }
    }
}

/// Each frame illustrates the same category, including at the start of the reveal.
struct PracticeGraphicGeometry {
    let progress: CGFloat

    func ringCentres(_ rhythm: ReturnPatternInsight) -> [CGFloat] {
        let positions: [CGFloat] = switch rhythm {
        case .everyDay: [30, 46, 62, 78]
        case .every1to2Days: [21, 41, 67, 87]
        case .every2to3Days: [15, 39, 69, 93]
        case .everyFewDays: [8, 38.67, 69.33, 100]
        case .varies: [8, 25, 72, 100]
        case .insufficientData: []
        }
        let spread = 0.82 + 0.18 * progress
        return positions.map { 54 + ($0 - 54) * spread }
    }

    var rise: CGFloat { 16 + 8 * progress }

    func marker(_ window: PracticeWindowInsight) -> CGPoint? {
        let t: CGFloat
        switch window {
        case .mornings: t = 0.165
        case .afternoons: t = 0.5
        case .evenings: t = 0.835
        case .spreadThroughDay, .insufficientData: return nil
        }
        // Evaluate the same quadratic as the daylight arc while it rises.
        return CGPoint(x: 8 + 92 * t, y: 40 - 4 * rise * t * (1 - t))
    }

    func barHalfHeights(_ shape: SessionShapeInsight) -> [CGFloat] {
        let heights: [CGFloat] = switch shape {
        case .consistent: [0.66, 0.66, 0.66, 0.66]
        case .mostlyConsistent: [0.74, 0.69, 0.63, 0.56]
        case .mixed: [0.62, 0.88, 0.54, 0.74]
        case .wideRanging: [0.36, 0.84, 0.52, 0.95]
        case .insufficientData: []
        }
        let scale = 24 * (0.6 + 0.4 * progress)
        return heights.map { $0 * scale }
    }
}

private struct PracticeGraphicCanvas: View, Animatable {
    let graphic: PracticeGraphic
    var progress: CGFloat
    @Environment(\.colorScheme) private var scheme

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    private var ink: Color {
        scheme == .dark
            ? Color(red: 131 / 255, green: 207 / 255, blue: 202 / 255)
            : Color(red: 64 / 255, green: 136 / 255, blue: 134 / 255)
    }

    var body: some View {
        let geometry = PracticeGraphicGeometry(progress: progress)
        Canvas { context, _ in
            switch graphic {
            case .rhythm(let rhythm):
                drawRhythm(geometry.ringCentres(rhythm), in: &context)
            case .window(let window):
                drawWindow(geometry, marker: geometry.marker(window), in: &context)
            case .shape(let shape):
                drawShape(geometry.barHalfHeights(shape), in: &context)
            }
        }
    }

    private func drawRhythm(_ centres: [CGFloat], in context: inout GraphicsContext) {
        var links = Path()
        for (left, right) in zip(centres, centres.dropFirst()) {
            let start = left + 6.8
            let end = right - 6.8
            guard end - start > 4 else { continue }
            links.move(to: CGPoint(x: start, y: 28))
            links.addLine(to: CGPoint(x: end, y: 28))
        }
        context.stroke(links, with: .color(ink.opacity(0.34)),
                       style: StrokeStyle(lineWidth: 1.15, lineCap: .round, dash: [1, 3]))

        context.opacity = 0.63 + 0.37 * progress
        context.drawLayer { layer in
            for x in centres {
                let ring = Path(ellipseIn: CGRect(x: x - 5.3, y: 28 - 5.3, width: 10.6, height: 10.6))
                layer.fill(ring, with: .color(ink.opacity(0.14)))
                layer.stroke(ring, with: .color(ink.opacity(0.90)), lineWidth: 1.9)
            }
        }
    }

    private func drawWindow(_ geometry: PracticeGraphicGeometry, marker: CGPoint?, in context: inout GraphicsContext) {
        var horizon = Path()
        horizon.move(to: CGPoint(x: 3, y: 40))
        horizon.addLine(to: CGPoint(x: 105, y: 40))
        context.stroke(horizon, with: .color(ink.opacity(0.37)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))

        var arc = Path()
        arc.move(to: CGPoint(x: 8, y: 40))
        arc.addQuadCurve(to: CGPoint(x: 100, y: 40), control: CGPoint(x: 54, y: 40 - 2 * geometry.rise))
        let wash = 0.45 + 0.55 * progress
        let gradient = Gradient(colors: [ink.opacity(0.23 * wash), ink.opacity(0.035 * wash)])
        context.fill(arc, with: .linearGradient(gradient, startPoint: CGPoint(x: 54, y: 40 - geometry.rise),
                                               endPoint: CGPoint(x: 54, y: 40)))
        let opacity = 0.6 + 0.4 * progress
        context.stroke(arc, with: .color(ink.opacity(opacity * (marker == nil ? 0.86 : 0.63))),
                       style: StrokeStyle(lineWidth: 1.95, lineCap: .round))

        guard let marker else { return }
        context.opacity = opacity
        context.drawLayer { layer in
            func disc(_ radius: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: marker.x - radius, y: marker.y - radius, width: 2 * radius, height: 2 * radius))
            }
            layer.fill(disc(10.8), with: .color(ink.opacity(0.13)))
            layer.fill(disc(6.3), with: .color(Theme.Colors.surface(scheme)))
            layer.fill(disc(5.1), with: .color(ink))
        }
    }

    private func drawShape(_ halfHeights: [CGFloat], in context: inout GraphicsContext) {
        var bars = Path()
        for (x, half) in zip([CGFloat(10), 39.33, 68.67, 98], halfHeights) {
            bars.move(to: CGPoint(x: x, y: 28 - half))
            bars.addLine(to: CGPoint(x: x, y: 28 + half))
        }
        context.stroke(bars, with: .color(ink.opacity(0.55 + 0.31 * progress)),
                       style: StrokeStyle(lineWidth: 5.5, lineCap: .round))
    }
}
