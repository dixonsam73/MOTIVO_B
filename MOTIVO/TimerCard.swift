// CHANGE-ID: 20260516_104500_timer_phase3_persistent_outgoing_controls
// SCOPE: Preserve outgoing timer controls during transitions so they fade away before the next control layout fades in, without changing timer behaviour or container architecture.

import SwiftUI

/// The colours of the running and paused timer (Samuel, 2026-12-13): one
/// quiet panel holding the time and its three controls. Fixed values, as
/// the app is light only, kept as numbers so `TimerPanelStyleTests` can
/// work out each text's contrast against what it sits on.
enum TimerPanelStyle {
    struct RGB: Equatable {
        let red: Double, green: Double, blue: Double
        var color: Color { Color(red: red, green: green, blue: blue) }
    }
    struct Pair: Equatable {
        let fill: RGB
        let text: RGB
    }

    /// Almost cream, with a faint sage tint. No border, no shadow.
    static let panel = RGB(red: 0.925, green: 0.937, blue: 0.898)
    static let numerals = RGB(red: 0.11, green: 0.33, blue: 0.24)
    /// Pause and Resume: pale blue-grey, dark slate.
    static let pause = Pair(fill: RGB(red: 0.855, green: 0.886, blue: 0.918),
                            text: RGB(red: 0.17, green: 0.23, blue: 0.31))
    /// Finish: pale sage, dark green.
    static let finish = Pair(fill: RGB(red: 0.827, green: 0.894, blue: 0.843),
                             text: RGB(red: 0.11, green: 0.33, blue: 0.24))
    /// Reset: pale rose, a restrained dark red.
    static let reset = Pair(fill: RGB(red: 0.953, green: 0.855, blue: 0.851),
                            text: RGB(red: 0.52, green: 0.16, blue: 0.17))

    static let panelCornerRadius: CGFloat = 20
}

struct TimerCard: View {
    let elapsedLabel: String
    let elapsedSeconds: Int
    let isRunning: Bool
    /// The one shared "started since reset" check, owned by the timer. It is
    /// NOT derived from the label: a Start → Pause inside one second shows
    /// `00:00` and is still a practice attempt, so it must show paused controls.
    let hasStarted: Bool
    /// Resume. Starting from nothing is the page's Timer tool.
    let onStart: () -> Void
    let onPause: () -> Void
    /// Reset — the timer asks what to do (time only, or time and draft) in its
    /// own card, so this only requests. There is never a second control for it.
    let onResetTimer: () -> Void
    let onFinish: () -> Void
    /// True when attachments are staged: Reset opens the card, so it runs
    /// without the control transition and the controls follow the timer's
    /// state once something actually happens. Otherwise Reset is immediate and
    /// fades the controls back to idle.
    let resetRequiresConfirmation: Bool

    private enum ControlMode: Equatable {
        case idle
        case running
        case paused
    }

    @State private var displayedControlMode: ControlMode = .idle
    @State private var outgoingControlMode: ControlMode?
    @State private var outgoingOpacity: Double = 0.0
    @State private var incomingOpacity: Double = 1.0
    @State private var isControlTransitionActive: Bool = false

    private var isPaused: Bool {
        !isRunning && hasStarted
    }

    /// The elapsed label's own visibility: it fades in with the first digit
    /// change, exactly as before, and is hidden at `00:00`. Decoupled from
    /// `hasStarted` so a fade begun at Start does not swallow the first digit.
    private var showsElapsed: Bool {
        elapsedLabel != "00:00"
    }

    private var currentControlMode: ControlMode {
        if isRunning {
            return .running
        } else if isPaused {
            return .paused
        } else {
            return .idle
        }
    }

    private var fadeOutAnimation: Animation {
        .easeInOut(duration: 0.78)
    }

    private var fadeInAnimation: Animation {
        .easeInOut(duration: 0.52)
    }

    /// The numerals are one dark green, fully opaque once shown. (They used
    /// to start as a pale slate that deepened over half an hour, which was
    /// hard to read for most of a session.)
    private var timerFocusOpacity: Double {
        showsElapsed ? 1.0 : 0.0
    }

    private func performControlTransition(
        to targetMode: ControlMode,
        action: @escaping () -> Void
    ) {
        guard !isControlTransitionActive else { return }

        isControlTransitionActive = true
        outgoingControlMode = displayedControlMode
        outgoingOpacity = 1.0
        incomingOpacity = 0.0

        action()

        withAnimation(fadeOutAnimation) {
            outgoingOpacity = 0.0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.78) {
            displayedControlMode = targetMode
            outgoingControlMode = nil

            withAnimation(fadeInAnimation) {
                incomingOpacity = 1.0
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.52) {
                isControlTransitionActive = false
            }
        }
    }

    var body: some View {
        VStack(alignment: .center, spacing: Theme.Spacing.s) {
            Text(elapsedLabel)
                .font(.system(size: 44, weight: .medium, design: .rounded))
                .foregroundStyle(
                    TimerPanelStyle.numerals.color
                        .opacity(timerFocusOpacity)
                )
                .monospacedDigit()
                .animation(
                    showsElapsed
                        ? .easeOut(duration: 3.0)
                        : .easeOut(duration: 0.45),
                    value: showsElapsed
                )
                .accessibilityHidden(!showsElapsed)
                .frame(maxWidth: .infinity, alignment: .center)

            transportControls
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 12)
        .frame(maxWidth: 400)
        .background(
            RoundedRectangle(cornerRadius: TimerPanelStyle.panelCornerRadius, style: .continuous)
                .fill(TimerPanelStyle.panel.color)
        )
        .frame(maxWidth: .infinity, alignment: .center)
        .onAppear {
            displayedControlMode = currentControlMode
        }
        .onChange(of: currentControlMode) { _, newValue in
            guard !isControlTransitionActive else { return }
            displayedControlMode = newValue
            incomingOpacity = 1.0
            outgoingControlMode = nil
            outgoingOpacity = 0.0
        }
    }

    private var transportControls: some View {
        ZStack {
            if let outgoingControlMode {
                controlLayout(for: outgoingControlMode, isInteractive: false)
                    .opacity(outgoingOpacity)
            }

            controlLayout(for: displayedControlMode, isInteractive: !isControlTransitionActive)
                .opacity(incomingOpacity)
        }
    }

    @ViewBuilder
    private func controlLayout(
        for mode: ControlMode,
        isInteractive: Bool
    ) -> some View {
        switch mode {
        case .idle:
            // Nothing to press before the timer has started: the Timer tool
            // on the page starts it, and this card is shown from then on.
            // The row keeps its height so Reset can fade out in place.
            Color.clear
                .frame(height: 44)
                .accessibilityHidden(true)

        case .running:
            HStack(spacing: Theme.Spacing.m) {
                controlSlot(
                    title: "Pause",
                    colours: TimerPanelStyle.pause,
                    isInteractive: isInteractive,
                    action: {
                        performControlTransition(to: .paused, action: onPause)
                    }
                )

                controlSlot(
                    title: "Finish",
                    colours: TimerPanelStyle.finish,
                    isInteractive: isInteractive,
                    action: {
                        performControlTransition(to: .paused, action: onFinish)
                    }
                )

                controlSlot(
                    title: "Reset",
                    colours: TimerPanelStyle.reset,
                    isInteractive: isInteractive,
                    action: { requestReset() }
                )
            }
            .frame(maxWidth: 360)

        case .paused:
            HStack(spacing: Theme.Spacing.m) {
                controlSlot(
                    title: "Resume",
                    colours: TimerPanelStyle.pause,
                    isInteractive: isInteractive,
                    action: {
                        performControlTransition(to: .running, action: onStart)
                    }
                )

                controlSlot(
                    title: "Finish",
                    colours: TimerPanelStyle.finish,
                    isInteractive: isInteractive,
                    action: {
                        performControlTransition(to: .paused, action: onFinish)
                    }
                )

                controlSlot(
                    title: "Reset",
                    colours: TimerPanelStyle.reset,
                    isInteractive: isInteractive,
                    action: { requestReset() }
                )
            }
            .frame(maxWidth: 360)
        }
    }

    /// A Reset that opens the card runs without the control transition: the
    /// controls follow the timer's state once the member chooses, and a Cancel
    /// leaves them as they were. An immediate Reset fades back to idle.
    private func requestReset() {
        if resetRequiresConfirmation {
            onResetTimer()
        } else {
            performControlTransition(to: .idle, action: onResetTimer)
        }
    }

    private func controlSlot(
        title: String,
        colours: TimerPanelStyle.Pair,
        isInteractive: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            action()
        } label: {
            // Three titles share one row. Past this size "Resume" and
            // "Reset" were both cut to "R…" (seen in the simulator).
            Text(title)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .toolTypeCap()
        }
        .buttonStyle(.bordered)
        .tint(.clear)
        .frame(maxWidth: .infinity, minHeight: 44)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(colours.fill.color)
        )
        .foregroundStyle(colours.text.color)
        .allowsHitTesting(isInteractive)
    }
}

/// The Reset card, as a modifier: `PracticeTimerView`'s body is at the
/// type-checker's limit, and another inline `.alert` does not compile.
///
/// Shown only when attachments are staged. It offers the two outcomes in one
/// place — reset the time and keep the draft, or reset and discard the draft
/// (named truthfully, C-84) — so there is never a second control on the timer
/// row. With no attachments, Reset simply resets; the time alone never asks.
struct TimerResetAlert: ViewModifier {
    @Binding var isPresented: Bool
    let summary: SessionDiscardSummary
    let onResetKeepingDraft: () -> Void
    let onResetDiscardingDraft: () -> Void

    static let title = "Reset the timer?"

    func body(content: Content) -> some View {
        content.alert(Self.title, isPresented: $isPresented) {
            Button(SessionDiscardSummary.keepTitle) { onResetKeepingDraft() }
            Button(SessionDiscardSummary.confirmTitle, role: .destructive) { onResetDiscardingDraft() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(summary.message ?? "")
        }
    }
}
