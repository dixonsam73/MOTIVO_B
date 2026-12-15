// CHANGE-ID: 20260709_170000_M7_PTV_StandaloneLaunch
// SCOPE: Milestone 7 Pass 1 — remove the legacy signed-out SIWA launch gate and make App Setup depend on local profile completeness rather than authentication; preserve production activation, AppMode, BackendEnvironment, AuthManager ownership, and all UI.
// SEARCH-TOKEN: 20260709_170000_M7_PTV_StandaloneLaunch

// CHANGE-ID: 20260625_174900_PTV_AdaptiveUtilityAddLayout
// SCOPE: PracticeTimerView layout only — adapt the idle + button placement when Tasks or Scores is hidden so utility controls compose as 3-2 rather than 3-1-1; preserve existing actions, sheets, styling, opacity fade, pyramid layout when all utilities are visible, and running-state behaviour. No recorder, score, task, persistence, or backend changes.
// SEARCH-TOKEN: 20260625_174900_PTV_AdaptiveUtilityAddLayout

// CHANGE-ID: 20260625_171900_PTV_AddButtonPyramidLayout
// SCOPE: PracticeTimerView layout only — move idle + button onto its own centered row beneath Tasks/Scores for a 3-2-1 timer control pyramid; preserve existing button actions, sheets, styling, opacity fade, and task/score behaviours. No recorder, score, task, persistence, or backend changes.
// SEARCH-TOKEN: 20260625_171900_PTV_AddButtonPyramidLayout

// CHANGE-ID: 20260622_205500_SCORES_PHASE8_MEANINGFUL_PAGES
// SCOPE: Scores V1 Phase 8 — track session-scoped meaningful score pages from existing PDF page-change callbacks and pass suggestions into PRDV. No persistence, schema, backend, score storage, or attachment pipeline changes.
// SEARCH-TOKEN: 20260622_205500_SCORES_PHASE8

// CHANGE-ID: 20260614_174200_ScoresPhase4_UsageTracking
// SCOPE: Scores Phase 4 — silently track score IDs used during a live timer session and pass them to PRDV. No UI, attachment, score-store, PDF viewer, or persistence changes.
// SEARCH-TOKEN: 20260614_174200_SCORES_PHASE4_USAGE_TRACKING

// CHANGE-ID: 20260614_171200_ScoresPhase3A_PageMemory_Timer
// SCOPE: Scores V1 Phase 3A — pass stored active-score page into PDFScoreView and persist page changes from the Timer-owned score viewer. No zoom, viewport, attachment workflow, PRDV/AESV/SDV, or AppRoute changes.
// SEARCH-TOKEN: 20260614_171200_SCORES_PHASE3A_PAGE_MEMORY

// CHANGE-ID: 20260614_163800_ScoresPhase2B_UnifiedActiveViewer
// SCOPE: Scores V1 Phase 2B — route score selection from Scores Library into the Timer-owned active-score viewer so first-open and resume use the same Timer + Library controls. No attachment viewer, store, AppRoute, page restoration, PRDV/AESV/SDV changes.
// SEARCH-TOKEN: 20260614_163800_SCORES_PHASE2B_UNIFIED_ACTIVE_VIEWER

// CHANGE-ID: 20260614_161500_ScoresPhase2A_ViewerLibraryExit
// SCOPE: Scores V1 Phase 2A — add Library escape route from Timer-launched active score viewer so active score can be resumed or closed from Scores Library. No attachment viewer, AppRoute, store, page restoration, PRDV/AESV/SDV changes.
// SEARCH-TOKEN: 20260614_161500_SCORES_PHASE2A_VIEWER_LIBRARY_EXIT

// CHANGE-ID: 20260614_154500_ScoresPhase2_ActiveViewer
// SCOPE: Scores V1 Phase 2 — wire active score viewer launch from Timer, green Scores button state, and direct active-score resume. No AppRoute, PRDV/AESV/SDV, PDF page restoration, or session attachment changes.
// SEARCH-TOKEN: 20260614_154500_SCORES_PHASE2_ACTIVE_VIEWER

// CHANGE-ID: 20260614_145200_ScoresPhase1_TimerEntry
// SCOPE: Scores V1 Phase 1 — add Timer-owned Scores Library presentation and temporary book.closed utility button. No AppRoute, PDF viewer, PRDV/AESV/SDV, recorder, task, or attachment persistence changes.
// SEARCH-TOKEN: 20260614_145200_SCORES_PHASE1_TIMER_ENTRY

// CHANGE-ID: 20260601_191400_PTV_AmbientThreadSelectedTint
// SCOPE: PracticeTimerView ambient thread chips only — selected non-thread-tint chips use blue-grey acknowledgement tint; no suggestion, selection, PRDV handoff, layout, or sheet logic changes.
// SEARCH-TOKEN: 20260601_191400_PTV_AmbientThreadSelectedTint

// CHANGE-ID: 20260518_223800_RelationalUnseenCountCentralization
// SCOPE: Centralize relational unseen count derivation via RelationalUnseenCountStore; preserve existing timer, routing, and chip behaviour; no recorder, task, or layout behaviour changes.
// SEARCH-TOKEN: 20260518_223800_RelationalUnseenCountCentralization

// CHANGE-ID: 20260515_073800_PTV_ControlRevealOpacity
// SCOPE: Align PTV bottom control reveal animations with Session Meta opacity-only behaviour; no UI or logic changes outside Tasks Pad/+ actions reveal paths.
// SEARCH-TOKEN: 20260515_073800_PTV_ControlRevealOpacity

// CHANGE-ID: 20260515_122500_ThreadSuggestionsToggle
// SCOPE: PracticeTimerView presentation only — respect Show thread suggestions setting by hiding ambient thread chips; no thread logic or animation changes.
// SEARCH-TOKEN: 20260515_122500_ThreadSuggestionsToggle

// CHANGE-ID: 20260515_111500_PTV_PickerInlineCreate
// SCOPE: Add lightweight inline New Instrument/New Activity creation from PTV picker sheets; persist to canonical saved lists and immediately select. No unrelated UI/logic changes.
// SEARCH-TOKEN: 20260515_111500_PTV_PickerInlineCreate

// CHANGE-ID: 20260515_115900_PTV_SessionMetaLabelRestore
// SCOPE: Restore lightweight quaver-revealed instrument/activity labels after picker inline-create merge regression; preserve picker additions and all other PTV behaviour.

// CHANGE-ID: 20260513_164950_PTV_AmbientOverlayVerticalParity
// SCOPE: PracticeTimerView — preserve overlay chip vertical parity during ambient thread deselect handoff.
// SEARCH-TOKEN: 20260513_164950_PTV_AmbientOverlayVerticalParity

// CHANGE-ID: 20260513_091500_PTV_ThoughtThreadHandoff
// SCOPE: PracticeTimerView — extract Thought editor sheet content and pass provisional thread prefill into Thought creation only.
// SEARCH-TOKEN: 20260513_091500_PTV_ThoughtThreadHandoff

// CHANGE-ID: 20260513_075400_PTV_AmbientThreadContinuity
// SCOPE: PracticeTimerView — add ambient provisional thread continuity chips derived from local session history; no persistence, project UI, or canonical metadata changes.
// SEARCH-TOKEN: 20260513_075400_PTV_AmbientThreadContinuity

// CHANGE-ID: 20260501_215900_ptv_inline_add_actions_compiler_guard
// SCOPE: Replace + menu with idle-only inline action row; preserve existing manual log/thought sheet flows and Tasks Pad behaviour.

// CHANGE-ID: 20260428_191500_ptv_setup_pending_branch
// SCOPE: PracticeTimerView onboarding routing only — render AppSetUpView as the home-root branch for signed-in users with incomplete setup until backend proves an existing account; preserve completion handoff to normal timer.

// CHANGE-ID: 20260428_171900_ptv_onboarding_routing_coordination
// SCOPE: PracticeTimerView onboarding routing only — make setup gate win over ProfileView after sign-in and keep completion on timer home. No UI/layout, auth, backend, persistence, or ProfileView changes.

// CHANGE-ID: 20260421_190800_ptv_session_meta_resolved_tint_handoff
// SCOPE: Move SessionMetaCard tint meaning ownership into PracticeTimerView using bounded local-session recompute; SessionMetaCard becomes presentational only. No UI/layout/preload flow changes.

// CHANGE-ID: 20260402_183500_tuner_visual_soften
// SCOPE: Tuner visual-only refinement — soften tuner readout hierarchy and replace loud listening header with quiet placeholder. No audio, state, or behavioural changes.

// CHANGE-ID: 20260402_112600_signed_out_launch_gate
// SCOPE: Connected beta launch gating only — auto-present existing ProfileView signed-out gate from PracticeTimerView home mode when backend is configured and user is signed out. No layout/UI changes.
// SEARCH-TOKEN: 20260318_201500_SessionHeaderExternalize

// CHANGE-ID: 20260329_093900_stage5_composition_rebalance_only
// SCOPE: Stage 5 composition rebalance only — preserve established timer screen order, lower the overall composition via viewport spacing, and make SessionMetaCard reveal upward above its trigger. No logic or behavioral changes.

// CHANGE-ID: 20260329_093900_stage5_composition_rebalance_only
// SCOPE: Naming-only — PTV audio trim Save-as-New retains source title and appends _N suffix (no UI/layout changes).

// CHANGE-ID: 20260105_231900_ptv_thumbnail_invariants
// CHANGE-ID: 20260105_235950_ptv_remove_last_auto_thumbnail
// SCOPE: Remove remaining auto-thumbnail assignment when first image is added (PTV).
// SCOPE: Remove auto-thumbnail default; keep selection only if non-private; add toggleThumbnailForImage enforcing ⭐⇒👁 (no UI/layout changes).
// CHANGE-ID: 20260104_103632-ptv-visualTierAlign
// SCOPE: Visual-only — align PracticeTimerView padding and demote tool strips (drone/metronome) to match ContentView hierarchy

// CHANGE-ID: 20251124_213000-ptv-viewerRoutingAndHitTests
// SCOPE: Ensure audio rows win hit-testing over video tiles in attachments card
// CHANGE-ID: 20260329_141500_stage5b_final_composition_balance
// SCOPE: Stage 5B final composition balance and vertical breathing

// CHANGE-ID: 20251227_150000-ptv-videoTitles
// SCOPE: Add staged videoTitles map persistence + hydration (metadata only) for AttachmentViewer rename

// CHANGE-ID: 20260324_162700_ptv_home_root_shell
// SCOPE: Add root/home-capable presentation path for PracticeTimerView with Journal-parity top controls; preserve timer/session logic and keep existing sheet path intact until app root is switched.
// SEARCH-TOKEN: 20260324_162700_ptv_home_root_shell

// CHANGE-ID: 20260326_145800_stage3b_longpress_reveal
// SCOPE: Visual-only — align compact instrument/drone/metronome controls to the canonical MediaRecorderRowCard circular button system. Preserve compact tool active-state feedback and metronome pulse animation.
// SEARCH-TOKEN: 20260326_145800_stage3b_longpress_reveal

// CHANGE-ID: 20260328_021100_stage5_warm_open_fill_refine
// SCOPE: Visual-only — refine warm open-state so the button fill carries state more clearly and icon contrast is slightly stronger; no logic/layout changes.
// SEARCH-TOKEN: 20260328_021100_stage5_warm_open_fill_refine

// CHANGE-ID: 20260403_202500_ptv_attachments_toggle
// SCOPE: Visual-only/local-state only — add paperclip toggle for staged attachments visibility on timer surface and remove attachments header. No attachment data, playback, or backend changes.

//////
// CHANGE-ID: 20260430_135800_PTV_ThoughtEntry
// SCOPE: PracticeTimerView — add Add Thought entry from existing + action via AESV thought mode; no other UI/logic changes.
// SEARCH-TOKEN: 20260430_135800_PTV_ThoughtEntry

//  PracticeTimerView.swift
//  MOTIVO
//
//  Created by Samuel Dixon on 09/09/2025.
//  P0: Background-safe timer implementation (compute-on-resume; persisted state)
//  [ROLLBACK ANCHOR] v7.8 pre-hotfix — PracticeTimer first-use lag
//  [ROLLBACK ANCHOR] v7.8 Scope1 — primary-activity preselect applied (no migration)
//  [ROLLBACK ANCHOR] v7.8 Scope2 — pre-wheel-pickers (used .menu pickers)
//  [ROLLBACK ANCHOR] v7.8 Stage2 — pre (before Primary pinned-first)
//  [ROLLBACK ANCHOR] v7.8 DesignLite — pre (before visual polish)
//
//  Scope 2 + Stage 2: Wheel pickers + Primary pinned-first in Activity sheet.
//  v7.8 DesignLite: visual polish only (cards/background/spacing).
//
// CHANGE-ID: 20260326_132900_stage2b
// SCOPE: Keep weekly pulse persistent across idle/running/paused to remove start-time layout shift

// CHANGE-ID: 20260505_174500_LongPressControlsHint
// SCOPE: Add one-time Drone/Metronome compact-control long-press hint; no audio, expanded-control, tuner, media, task, navigation, or persistence changes outside hint state.
// SEARCH-TOKEN: 20260505_174500_LongPressControlsHint

import SwiftUI
import Combine
import CoreData
import AVFoundation
import AVKit
import Darwin

private let recorderIcon = Color(red: 0.44, green: 0.50, blue: 0.57) // slate blue-grey ~ #6F7F91
private let tasksAccent  = Color(red: 0.66, green: 0.58, blue: 0.46) // warm neutral  ~ #A88B73
private let tasksAccentIcon = Color(red: 0.44, green: 0.37, blue: 0.29) // darker warm neutral for icon contrast in open state\n
// SessionActivityType moved to SessionActivityType.swift

private enum PracticeTimerTopButtonsUI {
    static let size: CGFloat = 40
    static let iconPrimary: CGFloat = 19
    static let spacing: CGFloat = Theme.Spacing.l
    static let fillOpacityLight: CGFloat = 0.96
    static let fillOpacityDark: CGFloat = 0.88
}


private enum PracticeTimerCompositionUI {
    static let minimumViewportTopInset: CGFloat = 6
    static let viewportTopInsetRatio: CGFloat = 0.024
    static let viewportBottomBreathingRoom: CGFloat = Theme.Spacing.l
    static let homeTopBarAllowance: CGFloat = 64
    static let sessionMetaOpenTopBuffer: CGFloat = Theme.Spacing.s + 2
}


/// The list's card. One view either way (no `if`), so the list is not
/// rebuilt, and keeps its typing focus, if the window stops being roomy.
/// Not clipped: the list's menus and its drag preview reach outside it.
private struct TimerListCardSurface: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let inCard: Bool

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, inCard ? Theme.Spacing.m : 0)
            // The list brings 2 pt above and 12 pt below of its own.
            .padding(.top, inCard ? Theme.Spacing.m - 2 : 0)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .fill(Theme.Colors.surface(scheme))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                            .stroke(Theme.Colors.cardStroke(scheme), lineWidth: 1)
                    )
                    .opacity(inCard ? 1 : 0)
            )
    }
}

private struct AmbientThreadChipFramePreferenceKey: PreferenceKey {
    static var defaultValue: [String: CGRect] = [:]

    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

private enum PracticeTimerAmbientThreadUI {
    static let maxVisibleChips: Int = 3
    static let recentWindowDays: Int = 90
    static let strongDominanceShare: Double = 0.55
    static let calmSettleDuration: Double = 0.95
    static let deselectReturnDuration: Double = 1.65
    static let fadeDuration: Double = 0.68
    static let reservedChipRegionHeight: CGFloat = 38
}


struct TaskLine: Identifiable, Codable {
    var id: UUID = UUID()
    var text: String
    var isDone: Bool = false
    var type: TaskLineType = .task
}

private struct TimerScoreViewerRequest: Identifiable {
    let id: UUID
    let title: String
    let url: URL
    let initialPage: Int?
}

private enum ScoreMeaningfulPageTracking {
    static let meaningfulThreshold: TimeInterval = 30
}

struct PracticeTimerView: View {
    enum PresentationMode {
        case sheet
        case home
    }

    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.scenePhase) private var scenePhase

    // C-56 — THE APP-SET-UP GATE IS DERIVED, NOT FETCHED AT BODY TIME.
    //
    // These two results are maintained by SwiftUI and refreshed by Core Data
    // change notifications, so reading them costs no I/O. Three declarations
    // evaluated during `body` used to issue a fetch each time it ran —
    // `requiresAppSetUpNow()`, `appSetUpCompletenessKey` (via the
    // `.task(id:)` key expression, which has no presentation guard) and
    // `homeTopBar`'s initials fallback: three `Profile` fetches and two
    // unbounded `Instrument` fetches per evaluation.
    //
    // **The gate stays DERIVED.** It is deliberately not mirrored into
    // `@State`, because state that something has to remember to invalidate is
    // the class of defect C-55 turned out to be.
    //
    // `sortDescriptors: []` on `profiles` preserves the previous unsorted
    // `fetchLimit 1` semantics rather than silently imposing an order.
    @FetchRequest(sortDescriptors: [])
    private var profiles: FetchedResults<Profile>

    @FetchRequest(sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)])
    private var allInstruments: FetchedResults<Instrument>
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    /// The arrangement the page was in when the audio recorder's take began;
    /// nil while the recorder holds no take. See
    /// `TimerPageArrangement.sideBySide`.
    @State private var arrangementHeldByRecorder: Bool? = nil
    /// The height of the column of buttons as laid out, measured so that
    /// the list can start straight beneath it when it has its own area
    /// under both columns (a roomy window in portrait).
    @State private var columnContentHeight: CGFloat = 0
    /// A window with room to spare (an iPad's), as opposed to a phone-sized space.
    private var isRoomyWindow: Bool {
        horizontalSizeClass == .regular && verticalSizeClass == .regular
    }
    @EnvironmentObject private var auth: AuthManager
    @EnvironmentObject var appRoute: AppRouteStore
    @EnvironmentObject private var appModeManager: AppModeManager

    @ObservedObject private var followStore = FollowStore.shared
    @ObservedObject private var unreadCommentsStore = UnreadCommentsStore.shared
    @ObservedObject private var relationalUnseenCountStore = RelationalUnseenCountStore.shared
    @StateObject private var sharedWithYouStore = SharedWithYouStore.shared
    @StateObject private var scoreLibraryStore = ScoreLibraryStore.shared

    // Presented as a sheet from ContentView, or as the app's home/root screen.
    @Binding var isPresented: Bool
    let presentationMode: PresentationMode

  

    // Instruments (profile)
    @State var instruments: [Instrument] = []
    @State var instrument: Instrument?
    @State private var userActivities: [UserActivity] = []

    // Instrument wheel state (index into instruments array)
    @State var instrumentIndex: Int = 0

    // Activity state
    @State var activity: SessionActivityType = .practice
    @State var activityDetail: String = ""
    @State var activityChoice: String = "core:0" // "core:<raw>" or "custom:<name>"

    // Primary Activity (Stage 1 persisted)
    @AppStorage("primaryActivityRef") private var primaryActivityRef: String = "core:0"
    @AppStorage("appSettings_showMetronomeStrip") private var showMetronomeStrip: Bool = true
    @AppStorage("appSettings_showDroneStrip") private var showDroneStrip: Bool = true
    @AppStorage("appSettings_showTasksPad") private var showTasksButton: Bool = true
    @AppStorage("appSettings_showScores") private var showScoresButton: Bool = true
    /// Profile → Settings → Show Manuscript. Off hides only the button
    /// that starts a NEW sketch here; staged sketches stay on the page and
    /// open in the pad, and the editors keep their own manuscript button.
    @AppStorage("appSettings_showManuscript") private var showManuscriptButton: Bool = true
    @AppStorage("appSettings_showThreadSuggestions") private var showThreadSuggestions: Bool = true
    @AppStorage("appSettings_showTuner") private var showTuner: Bool = true
    @AppStorage("appSettings_tintMode") private var tintModeRawValue: String = Theme.TintMode.auto.rawValue
    @AppStorage("meViewSelectedRange_v1") private var persistedMeViewRangeRaw: String = StatsRange.total.rawValue

    // Wheel picker sheet toggles
    @State var showInstrumentSheet: Bool = false
    @State var showActivitySheet: Bool = false
    @State var isAddingNewInstrumentInPicker: Bool = false
    @State var newInstrumentNameInPicker: String = ""
    @State private var showSessionMetaSetup: Bool = false
    @AppStorage("ptv_hasShownFirstUseGuidance_v1") private var hasShownFirstUseGuidance: Bool = false
    @AppStorage("ptv_hasOpenedManualSessionEditor_v1") private var hasOpenedManualSessionEditor: Bool = false
    @AppStorage("ptv_hasOpenedThoughtEditor_v1") private var hasOpenedThoughtEditor: Bool = false
    @State private var hasPendingFirstUseGuidance: Bool = false
    @State private var showDroneControlsExpanded: Bool = false
    @State private var showMetronomeControlsExpanded: Bool = false
    /// The long-press hints shown during this visit (`LongPressHint`).
    @State private var longPressHintVisit = LongPressHintVisit()
    // First-use names under the icon buttons (Samuel, 2026-11-21): each shows
    // until its button has been used once, as Audio, Photo, Video and
    // Manuscript do (`MediaRecorderRowCard`). The plus has none: a tap shows
    // "+ Add session" and "+ Add thought", which name themselves.
    /// Profile → Settings → Show Tool Labels (2026-12-13). The name under
    /// each tool stays until the person hides it; it used to go for good
    /// once the tool had been used. Off keeps each name's space, so no
    /// button moves and no touch area changes.
    @AppStorage("appSettings_showToolLabels") private var showToolLabels: Bool = true
    @AppStorage(StatsVisibility.key) private var showStreaksAndTotals: Bool = StatsVisibility.defaultValue
    private enum LongPressControlsHintTarget {
        case drone, metronome
    }

    @State private var showLongPressControlsHint: Bool = false
    @State private var longPressControlsHintTarget: LongPressControlsHintTarget = .drone
    @State private var longPressControlsHintToken = UUID()
    @State private var longPressControlsHintHeight: CGFloat = 32
    @ScaledMetric(relativeTo: .caption) private var longPressControlsHintWidth: CGFloat = 96
    @State private var isTunerOpen: Bool = false
    @State var isAttachmentsVisible: Bool = false
    @StateObject private var tunerService = TunerService()
    @State private var cachedSessionMetaTint = Theme.ResolvedTint(source: .off, instrumentLabel: nil, activityLabel: nil)
    @State private var provisionalThreadLabel: String? = nil
    @State private var ambientThreadCollapseTarget: String? = nil
    @State private var ambientThreadMovementDuration: Double =
       PracticeTimerAmbientThreadUI.calmSettleDuration
    @State private var displayedAmbientThreadChips: [String] = []
    @State private var ambientThreadChipFrames: [String: CGRect] = [:]
    @State private var ambientThreadFloatingThread: String? = nil
    @State private var ambientThreadFloatingX: CGFloat? = nil
    @State private var ambientThreadFloatingY: CGFloat? = nil
    @State private var ambientThreadHideRowSelectedChip: Bool = false
    @State private var showOutgoingIdleAddEntry = false
    @Namespace private var ambientThreadChipNamespace
    // CHANGE-ID: 20260513_162410_PTV_OverlayHandoffNoFade
    // SCOPE: Ambient thread chip deselect overlay handoff visibility only

    // Prefetch guard to avoid duplicate first-paint work
    @State private var didPrefetch: Bool = false

    // MARK: - Background-safe timer state (persisted)
    @State private var isRunning: Bool = false              // mirrored from persisted
    @State var startDate: Date? = nil               // start timestamp (persisted)
    @State private var accumulatedSeconds: Int = 0          // persisted running total (excludes current run segment)
    @State private var elapsedSeconds: Int = 0              // UI-only, recomputed each tick from persisted state
    @State private var ticker: AnyCancellable?

    // Used when presenting the review sheet so we pass a stable, final duration
    @State var finalizedDuration: Int = 0
    @State var finalizedStartDate: Date? = nil
    
    // Review sheet
    @State var showReviewSheet = false
    // C-84 — the review's attachments, materialised ONCE at Finish. Staged
    // video bytes are read here, at the hand-off, and nowhere on restore.
    @State var reviewPrefill: [StagedAttachment] = []
    @State private var showResetTimerConfirmation = false
    @State private var pendingDiscardSummary = SessionDiscardSummary()
    /// The persisted half of the "started since reset" check: true once a Start
    /// has succeeded, until Reset timer, Discard draft or the end of the draft.
    /// Hydrated from the per-session start timestamp, so it survives a pause
    /// under one second (which leaves no elapsed time) and a relaunch.
    @State private var practiceStartedSinceReset = false
    // Save thought (see PracticeTimerView+SaveThought.swift). One payload per
    // presentation; released when the sheet closes.
    @State var thoughtHandoff: TimerThoughtHandoff? = nil
    @State var saveThoughtErrorMessage: String? = nil
    /// Staged ids whose `StagingStore` write has not landed yet (audio, video,
    /// photo, trim). The hand-off is disabled while any are pending.
    @State var pendingStagingOps: Set<UUID> = []
    @State var isAudioRecorderRecording = false
    @State var showSaveThoughtRow = false
    /// Bumped by the Timer tool while timing, to bring the controls into view.
    @State private var timerControlsScrollRequest: Int = 0
    /// A thought just saved from this timer (Save… or Add thought): the
    /// editor has closed back here, and the notice offers View.
    @State var savedThoughtNotice: SavedThoughtNotice? = nil
    @State var viewingSavedThought: SavedThoughtNotice? = nil
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @State private var showManualAddSheet: Bool = false
    @State private var showThoughtEditorSheet: Bool = false
    @State private var showScoresLibrary: Bool = false
    @State private var scoreViewerRequest: TimerScoreViewerRequest? = nil
    /// The score chosen in the library, opened when the library sheet has gone.
    @State private var scoreToOpenAfterLibrary: ScoreLibraryItem? = nil
    @State private var connectedScoreShareRequest: ConnectedScoreShareRequest? = nil
    @State private var pendingNativeScoreShareURL: URL? = nil
    @State private var nativeScoreShareURL: URL? = nil
    @State private var showNativeScoreShare = false
    @State var usedScoreIDsThisSession: [UUID] = []
    @State var meaningfulScorePagesThisSession: [UUID: [Int]] = [:]
    @State var lastMeaningfulScorePageThisSession: [UUID: Int] = [:]
    @State private var currentScorePageByID: [UUID: Int] = [:]
    @State private var currentScorePageEnteredAtByID: [UUID: Date] = [:]
    @State private var accumulatedScorePageDwellByID: [UUID: [Int: TimeInterval]] = [:]
    @State var didSaveFromReview: Bool = false
    @State var didCancelFromReview: Bool = false
    // === DRONE STATE (insert below existing @State vars) ===
    @State var droneIsOn: Bool = false
    @State var droneVolume: Double = 0.5
    @State var droneNoteIndex: Int = 24
    @State var droneFreq: Int = 440
    @State var showDroneVolumePopover: Bool = false

    // The chromatic list for the note wheel (A2 → A6 keeps wheels compact)
    private let droneNotes: [String] = [
        "A2","A#2","B2","C3","C#3","D3","D#3","E3","F3","F#3","G3","G#3",
        "A3","A#3","B3","C4","C#4","D4","D#4","E4","F4","F#4","G4","G#4",
        "A4","A#4","B4","C5","C#5","D5","D#5","E5","F5","F#5","G5","G#5",
        "A5","A#5","B5","C6","C#6","D6","D#6","E6","F6","F#6","G6","G#6",
        "A6"
    ]

    // Clean, minimal engine for soft sine-ish drone
    let audioServices = AudioServices.shared
    // MARK: - Metronome State

    @State var metronomeIsOn: Bool = false
    @State private var metronomeSettings = MetronomeSettings()



    // Engine instance (local to PTV)
   
    // New audio recording and attachments state
    @State var showAudioRecorder: Bool = false
    @State var stagedAudio: [StagedAttachment] = []
    @State var audioPlayer: AVAudioPlayer? = nil
    @State var currentlyPlayingID: UUID? = nil
    @State var audioPlayerDelegate: AudioPlayerDelegateBridge? = nil
    @State var isAudioPlaying: Bool = false

    @State var audioTitles: [UUID: String] = [:]
    @State var audioAutoTitles: [UUID: String] = [:]
    @State var audioDurations: [UUID: Int] = [:]
    @FocusState private var focusedAudioTitleID: UUID?
    @State var audioTitleEditingBuffer: [UUID: String] = [:]
    @State var audioTitleDebounceWork: [UUID: DispatchWorkItem] = [:]
    @State var audioTitleDidImmediatePersist: Set<UUID> = []

    @StateObject var audioObservers = AudioNotificationObservers()
    @State var wasPlayingBeforeInterruption_timer: Bool = false

    // Image capture state (mirrors AddEdit/PostRecord behavior)
    @State var stagedImages: [StagedAttachment] = []
    /// Manuscript sketches drawn on this page: the fourth staged kind. Each
    /// is the PDF that carries its drawing. See `PracticeTimerView+Sketch.swift`.
    @State var stagedSketches: [StagedAttachment] = []
    @State var sketchTitles: [UUID: String] = [:]
    @State var showTimerSketchPad = false
    @State var timerSketchEdit: TimerSketchEditRequest? = nil
    @State var selectedThumbnailID: UUID? = nil
    @State private var showCamera: Bool = false
    @State private var showCameraDeniedAlert: Bool = false

    // --- Inserted video recording and attachments state ---
    @State var showVideoRecorder: Bool = false
    @State var stagedVideos: [TimerStagedVideo] = []
    @State var videoThumbnails: [UUID: UIImage] = [:]
    @State var videoTitles: [UUID: String] = [:]
    // Remove old video player state:
    // @State private var showVideoPlayer: Bool = false
    // @State private var videoPlayerItem: AVPlayer? = nil

    // Attachment viewer routing state
    struct PTVViewerURL: Identifiable, Equatable {
        enum MediaKind {
            case video
            case audio
            case image
        }
        let id = UUID()
        let url: URL
        let kind: MediaKind
    }
    @State private var attachmentViewer: PTVViewerURL? = nil

    // Add trimming state for audio/video clips
    @State var trimItem: StagedAttachment? = nil
    
    // Convenience flags
    private var hasNoInstruments: Bool { instruments.isEmpty }
    private var hasOneInstrument: Bool { instruments.count == 1 }
    private var hasMultipleInstruments: Bool { instruments.count > 1 }

    // Ephemeral media flag key added as per instructions
    let ephemeralMediaFlagKey = "ephemeralSessionHasMedia_v1"
    let currentSessionIDKey = "PracticeTimer.currentSessionID"

    @State private var showProfile: Bool = false
    @State private var showAppSetUp: Bool = false
    @State var showContentView: Bool = false
    @State private var showMeView: Bool = false
    #if canImport(UIKit)
    @State private var toolbarRemoteAvatar: UIImage? = nil
    #endif

    init(isPresented: Binding<Bool>, presentationMode: PresentationMode = .sheet) {
        self._isPresented = isPresented
        self.presentationMode = presentationMode
    }


    // --- Tasks/Notes Pad State (v7.9A) ---
    @State private var showTasksPad: Bool = false
    @State var showAddEntryActions: Bool = false
    @State var showTaskImportSourceDialog: Bool = false
    @State var showTaskImportReplaceAppendDialog: Bool = false
    @State var showTaskImportPasteSheet: Bool = false
    @State var showTaskImportScanSheet: Bool = false
    @State var pendingImportedTaskLines: [TaskLine] = []
    @State var stagedImportedTaskLinesAfterPasteDismiss: [TaskLine] = []
    @State var taskLines: [TaskLine] = []
    @State var autoTaskTexts: [UUID: String] = [:]
    @State private var linkedSavedTaskSetID: UUID? = nil
    @State private var linkedSavedTaskSetIsDirty: Bool = false
    @State private var showSaveTaskSetPrompt: Bool = false
    // P6-I-04: the saved-list library could not be read; saving a new List is blocked.
    @State private var padSavedListsUnreadable = false
    @State private var showUnreadableListsAlert = false
    @State private var draftSavedTaskSetName: String = ""

    // NEW: track explicit clears so we don't auto-refill
    @State var userClearedTasksForCurrentContext: Bool = false
    // NEW: remember which activity's defaults we last loaded (for activity-change behaviour)
    @State private var lastDefaultsActivityRef: String? = nil

    @FocusState private var focusedTaskID: UUID?
    private let tasksDefaultsKey: String = "practiceTasks_v1"
    private let sessionDiscardedKey = "PracticeTimer.sessionDiscarded"
    // sessionActiveKey: true while a timer session is in-progress (even if paused). Used to distinguish fresh launch vs resume. We clear staging only when false.
    let sessionActiveKey = "PracticeTimer.sessionActive"

    // Unique per-process boot identifier to detect cold launches (force quit / crash relaunch)
    let sessionBootIDKey = "PracticeTimer.bootID"
    private var currentBootID: String { String(getpid()) }

    // BEGIN TASKS DEFAULTS PATCH

    /// Legacy v7.9-style global defaults loader (Practice only).
    /// Kept as a fallback for very old keys.
    private func loadDefaultTasksIfNeeded() {
        // Only ever applies to Practice
        guard activity == .practice else { return }

        // Only load when empty AND user hasn't explicitly cleared this context
        guard taskLines.isEmpty, !userClearedTasksForCurrentContext else { return }

        let defaults = UserDefaults.standard
        guard let data = defaults.data(forKey: tasksDefaultsKey) else { return }

        if let decoded = try? JSONDecoder().decode([String].self, from: data) {
            print("[PracticeTimer] Loaded default tasks from legacy defaults key")
            let mapped = decoded.map { TaskLine(text: $0, isDone: false, type: .task) }
            self.taskLines = mapped
            autoTaskTexts.removeAll()
            for line in mapped {
                autoTaskTexts[line.id] = line.text
            }

            // Treat this as the Practice template context
            lastDefaultsActivityRef = "core:0"
            userClearedTasksForCurrentContext = false
            unlinkTaskSetForLoadedOrImportedList()
        }
    }

    /// Derive an activity reference string matching the Profile/TasksManager scheme.
    /// Prefers the explicit activityChoice (e.g. "core:0", "custom:Rehearsal"), falls back to primaryActivityRef,
    /// and finally to "core:0" (Practice) if malformed.
    private func currentActivityRefForTasks() -> String {
        let trimmedChoice = activityChoice.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedChoice.hasPrefix("core:") || trimmedChoice.hasPrefix("custom:") {
            return trimmedChoice
        }

        let trimmedPrimary = primaryActivityRef.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedPrimary.hasPrefix("core:") || trimmedPrimary.hasPrefix("custom:") {
            return trimmedPrimary
        }

        return "core:0"
    }


    /// Per-activity default tasks loader (core + custom), with optional Instrument×Activity overrides.
/// Uses keys:
///   activity tasks:  "practiceTasks_v1::<ownerScope>::<activityRef>"
///   activity toggle: "practiceTasks_autofill_enabled::<ownerScope>::<activityRef>"
///   inst+activity tasks:  "practiceTasks_v1::<ownerScope>::<activityRef>::inst:<instrumentUUID>"
///   inst+activity toggle: "practiceTasks_autofill_enabled::<ownerScope>::<activityRef>::inst:<instrumentUUID>"
///
/// Also migrates old practice-only lists from "practiceTasks_v1::<ownerScope>" on first use.
private struct SerializedTaskTemplateLine: Codable {
    let text: String
    let type: TaskLineType

    init(text: String, type: TaskLineType = .task) {
        self.text = text
        self.type = type
    }

    private enum CodingKeys: String, CodingKey {
        case text
        case type
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        text = try container.decode(String.self, forKey: .text)
        type = try container.decodeIfPresent(TaskLineType.self, forKey: .type) ?? .task
    }
}


private typealias SavedTaskSetPadLine = SavedListLine
private typealias SavedTaskSetPadRecord = SavedList
private typealias LegacySavedTaskSetPadRecord = LegacySavedList

private func loadPracticeDefaultsIfNeeded() {
    let ownerScope: String = PersistenceController.shared.currentUserID ?? "device"
    let activityRef = currentActivityRefForTasks()
    let defaults = UserDefaults.standard

    // Instrument identity (stable when signed in). If absent, we stay on activity-only presets.
    let instrumentUUID: String? = instrument?.id?.uuidString
    let contextKey: String = {
        if let u = instrumentUUID {
            return "\(activityRef)::inst:\(u)"
        } else {
            return activityRef
        }
    }()

    // Decide whether we should block due to an explicit clear.
    // If the user cleared for this same context, don't auto-refill.
    let clearedForSameContext: Bool
    if let lastRef = lastDefaultsActivityRef {
        clearedForSameContext = userClearedTasksForCurrentContext && (lastRef == contextKey)
    } else {
        clearedForSameContext = userClearedTasksForCurrentContext
    }

    // Only proceed if we currently have no lines AND we're not blocked by a clear
    guard taskLines.isEmpty, !clearedForSameContext else { return }

    // Helper to apply a loaded template and update tracking flags
    func applyTemplateLines(_ lines: [TaskLine]) {
        let mapped = lines
            .map {
                TaskLine(
                    text: $0.text.trimmingCharacters(in: .whitespacesAndNewlines),
                    isDone: false,
                    type: $0.type
                )
            }
            .filter { !$0.text.isEmpty }

        guard !mapped.isEmpty else { return }

        self.taskLines = mapped
        autoTaskTexts.removeAll()
        for line in mapped {
            autoTaskTexts[line.id] = line.text
        }
        lastDefaultsActivityRef = contextKey
        userClearedTasksForCurrentContext = false
        unlinkTaskSetForLoadedOrImportedList()
    }

    func applyTemplate(_ strings: [String]) {
        applyTemplateLines(strings.map { TaskLine(text: $0, isDone: false, type: .task) })
    }

    func savedTaskSets(for baseTasksKey: String) -> [SavedTaskSetPadRecord] {
        var merged: [SavedTaskSetPadRecord] = []
        var seenIDs = Set<UUID>()

        func merge(_ sets: [SavedTaskSetPadRecord]) {
            for set in sets {
                guard !seenIDs.contains(set.id) else { continue }
                let normalizedItems = set.items
                    .map {
                        SavedTaskSetPadLine(
                            id: $0.id,
                            text: $0.text.trimmingCharacters(in: .whitespacesAndNewlines),
                            type: $0.type
                        )
                    }
                    .filter { !$0.text.isEmpty }

                guard !normalizedItems.isEmpty else { continue }

                seenIDs.insert(set.id)
                merged.append(
                    SavedTaskSetPadRecord(
                        id: set.id,
                        name: set.name,
                        items: normalizedItems
                    )
                )
            }
        }

        func decodeSets(from key: String) {
            guard let data = defaults.data(forKey: key) else { return }

            if let decoded = try? JSONDecoder().decode([SavedTaskSetPadRecord].self, from: data) {
                merge(decoded)
            } else if let legacyDecoded = try? JSONDecoder().decode([LegacySavedTaskSetPadRecord].self, from: data) {
                merge(
                    legacyDecoded.map {
                        SavedTaskSetPadRecord(
                            id: $0.id,
                            name: $0.name,
                            items: $0.items.map { SavedTaskSetPadLine(text: $0, type: .task) }
                        )
                    }
                )
            }
        }

        // P6-I-04 / F-1: the shared reader only. Legacy per-context keys are migrated
        // once, owner-wide, by SavedListLibrary and never read here again, so a List
        // deleted elsewhere cannot reappear; an unreadable library offers nothing.
        if case .lists(let lists) = SavedListLibrary.load(ownerScope: ownerScope) { merge(lists) }
        return merged
    }

    // Explicit per (instrument, activity), whatever the number of instruments: resolve
    // the session's OWN context only, with the same keys and order as the Lists manager.
    // An instrument session never falls back to the activity-only context — that
    // fallback was inheritance of a default nobody assigned to this instrument.
    let context = ListsDefaultContext(ownerScope: ownerScope, activityRef: activityRef,
                                      instrumentID: instrument?.id)
    switch context.resolve(defaults: defaults, lists: savedTaskSets(for: context.tasksKey)) {
    case .off:
        return
    case .list(let list):
        applyTemplateLines(list.items.map { TaskLine(text: $0.text, isDone: false, type: $0.type) })
        return
    case .typed(let lines):
        applyTemplateLines(lines.map { TaskLine(text: $0.text, isDone: false, type: $0.type) })
        return
    case .legacyArray(let strings):
        applyTemplate(strings)
        return
    case .none:
        guard context.instrumentID == nil else { return }
    }
    let tasksKey = context.tasksKey

    // 2) Backwards-compat: if we're on Practice, migrate from legacy practice-only key.
    if activity == .practice {
        let legacyKey = "practiceTasks_v1::\(ownerScope)"
        if let legacyArr = defaults.array(forKey: legacyKey) as? [String] {
            applyTemplate(legacyArr)
            // Persist into the per-activity slot for next time.
            if let data = try? JSONEncoder().encode(legacyArr.map { SerializedTaskTemplateLine(text: $0, type: .task) }) {
                defaults.set(data, forKey: tasksKey)
            }
        } else {
            // Very old global data path (no ownerScope).
            if let arr = defaults.array(forKey: "practiceTasks_v1") as? [String] {
                applyTemplate(arr)
                if let data = try? JSONEncoder().encode(arr.map { SerializedTaskTemplateLine(text: $0, type: .task) }) {
                    defaults.set(data, forKey: tasksKey)
                }
            }
        }
    }
}


// END TASKS DEFAULTS PATCH

    private var taskSetOwnerScope: String {
        if let id = PersistenceController.shared.currentUserID,
           !id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return id
        }
        return "device"
    }

    private func normalizedSavedTaskSetLines(from lines: [TaskLine]) -> [SavedTaskSetPadLine] {
        lines
            .map {
                SavedTaskSetPadLine(
                    id: $0.id,
                    text: $0.text.trimmingCharacters(in: .whitespacesAndNewlines),
                    type: $0.type
                )
            }
            .filter { !$0.text.isEmpty }
    }

    private var hasSavableTaskSetLines: Bool {
        !normalizedSavedTaskSetLines(from: taskLines).isEmpty
    }

    private var isTaskSetCurrentlySaved: Bool {
        linkedSavedTaskSetID != nil && !linkedSavedTaskSetIsDirty && hasSavableTaskSetLines
    }

    private var taskSetSaveButtonTitle: String {
        isTaskSetCurrentlySaved ? "Saved" : "Save list"
    }

    private var isTaskSetSaveButtonDisabled: Bool {
        hasSavableTaskSetLines == false || isTaskSetCurrentlySaved
    }

    private func markLinkedTaskSetDirty(resetLink: Bool = false) {
        if resetLink {
            linkedSavedTaskSetID = nil
        }
        if linkedSavedTaskSetID != nil || hasSavableTaskSetLines {
            linkedSavedTaskSetIsDirty = true
        }
    }

    private func clearLinkedTaskSetState() {
        linkedSavedTaskSetID = nil
        linkedSavedTaskSetIsDirty = false
        draftSavedTaskSetName = ""
    }

    /// P6-I-04 / F-1: the shared reader. It never writes over an unreadable library,
    /// and no longer merges this context's legacy key back in.
    private func loadPadSavedTaskSets() -> [SavedTaskSetPadRecord] {
        switch SavedListLibrary.load(ownerScope: taskSetOwnerScope) {
        case .lists(let lists):
            padSavedListsUnreadable = false
            return lists
        case .damaged:
            padSavedListsUnreadable = true
            return []
        }
    }

    /// Applies this edit to a FRESH load. The legacy per-context mirror is no longer
    /// written — it was what brought deleted Lists back (F-1).
    private func savePadSavedTaskSets(snapshot: [SavedTaskSetPadRecord], _ sets: [SavedTaskSetPadRecord]) -> Bool {
        do {
            try SavedListLibrary.commit(snapshot: snapshot, updated: sets, ownerScope: taskSetOwnerScope)
            return true
        } catch {
            padSavedListsUnreadable = true
            return false
        }
    }

    private func uniqueSavedTaskSetName(from baseName: String, existingSets: [SavedTaskSetPadRecord]) -> String {
        let trimmed = baseName.trimmingCharacters(in: .whitespacesAndNewlines)
        let seed = trimmed.isEmpty ? defaultSavedTaskSetName(from: normalizedSavedTaskSetLines(from: taskLines).map(\.text)) : trimmed
        let existingNames = Set(existingSets.map { $0.name.lowercased() })

        if !existingNames.contains(seed.lowercased()) {
            return seed
        }

        var counter = 2
        while true {
            let candidate = "\(seed) (\(counter))"
            if !existingNames.contains(candidate.lowercased()) {
                return candidate
            }
            counter += 1
        }
    }

    private func defaultSavedTaskSetName(from lines: [String]) -> String {
        if let first = lines.first?.trimmingCharacters(in: .whitespacesAndNewlines), !first.isEmpty {
            return first
        }

        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: Date())
    }

    private func beginTaskSetSaveFlow() {
        guard hasSavableTaskSetLines else { return }

        if linkedSavedTaskSetID == nil {
            draftSavedTaskSetName = defaultSavedTaskSetName(from: normalizedSavedTaskSetLines(from: taskLines).map(\.text))
            showSaveTaskSetPrompt = true
        } else {
            saveCurrentPadIntoLinkedTaskSet()
        }
    }

    private func commitNewTaskSetFromPrompt() {
        let normalizedItems = normalizedSavedTaskSetLines(from: taskLines)
        guard !normalizedItems.isEmpty else { return }

        var sets = loadPadSavedTaskSets()
        // P6-I-04: an unreadable library is never replaced; the task pad keeps working.
        guard !padSavedListsUnreadable else { showUnreadableListsAlert = true; return }
        let snapshot = sets
        let trimmedName = draftSavedTaskSetName.trimmingCharacters(in: .whitespacesAndNewlines)
        let baseName = trimmedName.isEmpty ? defaultSavedTaskSetName(from: normalizedItems.map(\.text)) : trimmedName
        let finalName = uniqueSavedTaskSetName(from: baseName, existingSets: sets)
        let newSet = SavedTaskSetPadRecord(id: UUID(), name: finalName, items: normalizedItems)

        sets.append(newSet)
        guard savePadSavedTaskSets(snapshot: snapshot, sets) else { showUnreadableListsAlert = true; return }

        linkedSavedTaskSetID = newSet.id
        linkedSavedTaskSetIsDirty = false
        draftSavedTaskSetName = newSet.name
        showSaveTaskSetPrompt = false
    }

    private func saveCurrentPadIntoLinkedTaskSet() {
        let normalizedItems = normalizedSavedTaskSetLines(from: taskLines)
        guard !normalizedItems.isEmpty else { return }

        if linkedSavedTaskSetID == nil {
            beginTaskSetSaveFlow()
            return
        }

        var sets = loadPadSavedTaskSets()
        // P6-I-04: an unreadable library is never replaced; the task pad keeps working.
        guard !padSavedListsUnreadable else { showUnreadableListsAlert = true; return }
        let snapshot = sets
        if let linkedID = linkedSavedTaskSetID,
           let index = sets.firstIndex(where: { $0.id == linkedID }) {
            sets[index].items = normalizedItems
            guard savePadSavedTaskSets(snapshot: snapshot, sets) else { showUnreadableListsAlert = true; return }
            linkedSavedTaskSetIsDirty = false
        } else {
            linkedSavedTaskSetID = nil
            beginTaskSetSaveFlow()
        }
    }

    func unlinkTaskSetForLoadedOrImportedList() {
        linkedSavedTaskSetID = nil
        linkedSavedTaskSetIsDirty = false
        draftSavedTaskSetName = ""
    }

    private func composeNotesString() -> String? {
        // Keep only non-empty lines (trimmed)
        let nonEmpty = taskLines
            .filter { $0.type == .task }
            .map { (done: $0.isDone, text: $0.text.trimmingCharacters(in: .whitespacesAndNewlines)) }
            .filter { !$0.text.isEmpty }

        guard !nonEmpty.isEmpty else { return nil }

        return nonEmpty
            .map { ($0.done ? "✓" : "•") + " " + $0.text }
            .joined(separator: "\n")
    }
    // Returns a bulleted string of ONLY completed task lines, or nil if none.
    // Uses the same boolean flag that drives the checkbox in the task pad.
    func composeCompletedTasksNotesString() -> String? {
        let trimmedCompleted = taskLines
            .filter { $0.type == .task && $0.isDone }
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard !trimmedCompleted.isEmpty else { return nil }
        return trimmedCompleted.map { "• \($0)" }.joined(separator: "\n")
    }
    func resetTasksForNewSessionContext() {
        // Fresh context: allow presets to load again when pad opens
        taskLines.removeAll()
        autoTaskTexts.removeAll()
        userClearedTasksForCurrentContext = false
        lastDefaultsActivityRef = nil
        showTasksPad = false
        clearLinkedTaskSetState()
        persistTasksSnapshot()
    }

    private func handleTaskReturn(for id: UUID) {
        guard let idx = taskLines.firstIndex(where: { $0.id == id }) else { return }

        let trimmed = taskLines[idx].text.trimmingCharacters(in: .whitespacesAndNewlines)
        if taskLines[idx].text != trimmed {
            taskLines[idx].text = trimmed
            markLinkedTaskSetDirty()
        }
        persistTasksSnapshot()
        focusedTaskID = nil
    }

    private func addEmptyTaskLine(type: TaskLineType) {
        let line = TaskLine(text: "", isDone: false, type: type)
        taskLines.append(line)
        markLinkedTaskSetDirty()
        persistTasksSnapshot()
        DispatchQueue.main.async {
            focusedTaskID = line.id
        }
    }

    func applyTaskLinesSafely(_ newTaskLines: [TaskLine], appending: Bool, completion: (() -> Void)? = nil) {
        let performMutation = {
            if appending {
                taskLines.append(contentsOf: newTaskLines)
            } else {
                taskLines = newTaskLines
            }
            completion?()
        }

        let hadActiveTaskFocus = focusedTaskID != nil
        if hadActiveTaskFocus {
            focusedTaskID = nil
            DispatchQueue.main.async {
                performMutation()
            }
        } else {
            performMutation()
        }
    }
    private func toggleDone(_ id: UUID) {
        if let idx = taskLines.firstIndex(where: { $0.id == id }),
           taskLines[idx].type == .task {
            taskLines[idx].isDone.toggle()
            markLinkedTaskSetDirty()
            persistTasksSnapshot()
        }
    }

    private func toggleTaskLineType(_ id: UUID) {
        guard let idx = taskLines.firstIndex(where: { $0.id == id }) else { return }

        switch taskLines[idx].type {
        case .task:
            taskLines[idx].type = .context
            taskLines[idx].isDone = false
        case .context:
            taskLines[idx].type = .task
        }

        markLinkedTaskSetDirty()
        persistTasksSnapshot()
    }

    private func deleteLine(_ id: UUID) {
        taskLines.removeAll { $0.id == id }
        autoTaskTexts.removeValue(forKey: id)

        if taskLines.isEmpty {
            // User has effectively cleared the pad for this activity/context
            userClearedTasksForCurrentContext = true
            showTasksPad = false
        }

        markLinkedTaskSetDirty(resetLink: true)
        persistTasksSnapshot()
    }

    private func clearAllTasks() {
        // Explicit "wipe this pad for now" – do not auto-refill until context changes
        userClearedTasksForCurrentContext = true
        taskLines.removeAll()
        autoTaskTexts.removeAll()
        markLinkedTaskSetDirty(resetLink: true)
        persistTasksSnapshot()
    }
    
    var isHomePresentation: Bool {
        presentationMode == .home
    }

    private var toolbarAvatarKeyNormalized: String {
        auth.backendAvatarKey?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private var toolbarAvatarCacheKey: String {
        "avatars|\(toolbarAvatarKeyNormalized)"
    }

    private var appSetUpBootstrapStateKey: String {
        switch auth.backendBootstrapState {
        case .unknown: return "unknown"
        case .checking: return "checking"
        case .existingAccount: return "existingAccount"
        case .newAccount: return "newAccount"
        }
    }

    private var appSetUpCompletenessKey: String {
        if auth.isSignedIn,
           BackendConfig.isConfigured,
           auth.backendBootstrapState == .existingAccount {
            return "existingConnectedAccount"
        }

        guard let profile = profiles.first else {
            return "missingProfile"
        }

        let hasName = !(profile.name?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty ?? true)
        let hasInstrument = allInstruments.contains(where: { $0.profile == profile })

        if !hasName { return "missingName" }
        if !hasInstrument { return "missingInstrument" }
        return "complete"
    }

    private func requiresAppSetUpNow() -> Bool {
        if auth.isSignedIn,
           BackendConfig.isConfigured,
           auth.backendBootstrapState == .existingAccount {
            return false
        }

        guard let profile = profiles.first else {
            return true
        }

        let hasName = !(profile.name?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty ?? true)
        if !hasName { return true }

        let hasInstrument = allInstruments.contains(where: { $0.profile == profile })
        return !hasInstrument
    }

    private var shouldRenderAppSetUpRoot: Bool {
        isHomePresentation && requiresAppSetUpNow()
    }

    private func completeAppSetUpAndRevealTimer() {
        refreshInstrumentSelectionFromStore()
        showAppSetUp = false
        if appRoute.isProfilePresented { appRoute.isProfilePresented = false }
        hasPendingFirstUseGuidance = true
        revealFirstUseGuidanceIfReady()
    }

    private func revealFirstUseGuidanceIfReady() {
        // Initial timer setup can reset the + panel; reveal only after that work.
        guard didPrefetch, hasPendingFirstUseGuidance else { return }
        hasPendingFirstUseGuidance = false
        guard !hasShownFirstUseGuidance else { return }
        hasShownFirstUseGuidance = true
        showSessionMetaSetup = true
        // The "+" panel is not opened on first launch (2026-10-11): capture
        // leads, through the recorder captions. Its own hints still show the
        // first time it is opened.
    }

    private func evaluateAppSetUpGate() {
        guard isHomePresentation else { return }

        if requiresAppSetUpNow() {
            if appRoute.isProfilePresented { appRoute.isProfilePresented = false }
            if showAppSetUp { showAppSetUp = false }
        } else if showAppSetUp {
            showAppSetUp = false
        }
    }

    private var launchGateEvaluationKey: String {
        [
            isHomePresentation ? "home" : "flow",
            BackendConfig.isConfigured ? "configured" : "notConfigured",
            auth.isSignedIn ? "signedIn" : "signedOut",
            appRoute.isProfilePresented ? "profileOpen" : "profileClosed",
            String(appSetUpBootstrapStateKey),
            String(appSetUpCompletenessKey)
        ].joined(separator: "|")
    }

    private func handleProfileTap() {
        if requiresAppSetUpNow() {
            if appRoute.isProfilePresented { appRoute.isProfilePresented = false }
            if showAppSetUp { showAppSetUp = false }
            return
        }

        appRoute.isProfilePresented = true
        showAppSetUp = false
    }



    private func applySessionMetaDefaultsIfNoPersistedTimerSnapshot() {
        let d = UserDefaults.standard

        let hasPersistedTimerSnapshot =
            d.object(forKey: TimerDefaultsKey.startedAtEpoch.rawValue) != nil ||
            d.object(forKey: TimerDefaultsKey.accumulated.rawValue) != nil ||
            d.object(forKey: TimerDefaultsKey.isRunning.rawValue) != nil ||
            d.object(forKey: TimerDefaultsKey.activityRaw.rawValue) != nil ||
            d.object(forKey: TimerDefaultsKey.activityDetail.rawValue) != nil

        refreshInstrumentSelectionFromStore()
        loadUserActivities()

        guard !hasPersistedTimerSnapshot else {
            syncActivityChoiceFromState()
            recomputeSessionMetaTint()
            return
        }

        applyPrimaryActivityRef()
        syncActivityChoiceFromState()
        recomputeSessionMetaTint()
    }

    /// `windowControls`: the width the system's window controls take at the
    /// top leading corner (zero in a full-screen window and on an iPhone).
    @ViewBuilder
    private func homeTopBar(windowControls: CGFloat) -> some View {
        if isHomePresentation {
            HStack(alignment: .center, spacing: Theme.Spacing.m) {
                Button {
                    handleProfileTap()
                } label: {
                    #if canImport(UIKit)
                    if let uiImage = ProfileStore.avatarImage(for: auth.currentUserID) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: PracticeTimerTopButtonsUI.size, height: PracticeTimerTopButtonsUI.size)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.secondary.opacity(0.18), lineWidth: 0.5))
                            .padding(8)
                    } else if !toolbarAvatarKeyNormalized.isEmpty, let cached = RemoteAvatarImageCache.get(toolbarAvatarCacheKey) {
                        Image(uiImage: cached)
                            .resizable()
                            .scaledToFill()
                            .frame(width: PracticeTimerTopButtonsUI.size, height: PracticeTimerTopButtonsUI.size)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.secondary.opacity(0.18), lineWidth: 0.5))
                            .padding(8)
                    } else if !toolbarAvatarKeyNormalized.isEmpty, let toolbarRemoteAvatar {
                        Image(uiImage: toolbarRemoteAvatar)
                            .resizable()
                            .scaledToFill()
                            .frame(width: PracticeTimerTopButtonsUI.size, height: PracticeTimerTopButtonsUI.size)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.secondary.opacity(0.18), lineWidth: 0.5))
                            .padding(8)
                    } else {
                        let initials: String = {
                            if let profile = profiles.first,
                               let name = profile.name?.trimmingCharacters(in: .whitespacesAndNewlines),
                               !name.isEmpty {
                                let words = name
                                    .components(separatedBy: .whitespacesAndNewlines)
                                    .filter { !$0.isEmpty }
                                if words.count == 1 { return String(words[0].prefix(1)).uppercased() }
                                let first = words.first?.first.map { String($0).uppercased() } ?? ""
                                let last = words.last?.first.map { String($0).uppercased() } ?? ""
                                let combo = first + last
                                return combo.isEmpty ? "" : combo
                            }
                            return ""
                        }()

                        if initials.isEmpty {
                            Image(systemName: "person.fill")
                                .font(.system(size: 18, weight: .medium))
                                .foregroundStyle(Theme.Colors.secondaryText)
                                .frame(width: PracticeTimerTopButtonsUI.size, height: PracticeTimerTopButtonsUI.size)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.secondary.opacity(0.18), lineWidth: 0.5))
                                .padding(8)
                        } else {
                            ZStack {
                                Circle().fill(.thinMaterial)
                                Text(initials)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(Theme.Colors.secondaryText)
                            }
                            .frame(width: PracticeTimerTopButtonsUI.size, height: PracticeTimerTopButtonsUI.size)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.secondary.opacity(0.18), lineWidth: 0.5))
                            .padding(8)
                        }
                        }
                    #else
                    ZStack {
                        Circle()
                            .fill(.thinMaterial)
                            .opacity(colorScheme == .dark ? PracticeTimerTopButtonsUI.fillOpacityDark : PracticeTimerTopButtonsUI.fillOpacityLight)
                            .shadow(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.15), radius: 2, y: 1)
                        Image(systemName: "person.fill")
                            .font(.system(size: 22, weight: .regular))
                            .foregroundStyle(colorScheme == .dark ? .white : .primary)
                    }
                    .frame(width: PracticeTimerTopButtonsUI.size, height: PracticeTimerTopButtonsUI.size)
                    #endif
                }
                .accessibilityLabel("Open profile")

                Button {
                    showMeView = true
                } label: {
                    // C-234: with totals hidden the line is still the way into Insights.
                    Text(StatsVisibility.homeLine(showing: showStreaksAndTotals, summary: temporalSummaryLine))
                        .font(Theme.Text.meta)
                        .foregroundStyle(Theme.Colors.secondaryText)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.leading, Theme.Spacing.xs)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Insights")
                .accessibilityValue(showStreaksAndTotals ? temporalSummaryLine : "")

                Button {
                    if relationalUnseenCountStore.relationalUnseenCount > 0 {
                        appRoute.pendingContentLaunchScopeOverride = "feed"
                    }
                    appRoute.route = .content
                } label: {
                    ZStack {
                        Circle()
                            .fill(.thinMaterial)
                            .opacity(colorScheme == .dark ? PracticeTimerTopButtonsUI.fillOpacityDark : PracticeTimerTopButtonsUI.fillOpacityLight)
                            .shadow(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.15), radius: 2, y: 1)

                        Image(systemName: "list.bullet.rectangle")
                            .font(.system(size: PracticeTimerTopButtonsUI.iconPrimary, weight: .regular))
                            .foregroundStyle(Theme.Colors.secondaryText)

                        if relationalUnseenCountStore.relationalUnseenCount > 0 {
                            relationalUnseenCountChip(count: relationalUnseenCountStore.relationalUnseenCount)
                                .offset(x: 13, y: -17)
                                .allowsHitTesting(false)
                        }
                    }
                    .frame(width: PracticeTimerTopButtonsUI.size, height: PracticeTimerTopButtonsUI.size)
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open Journal and Feed")
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.top, 0)
            .padding(.leading, WindowControls.extraLeading(controls: windowControls, existing: Theme.Spacing.l))
        }
    }

    @ViewBuilder
    private func relationalUnseenCountChip(count: Int) -> some View {
        let displayCount = count > 99 ? "99+" : "\(count)"

        Text(displayCount)
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(Theme.Colors.accent)
            .padding(.horizontal, count > 9 ? 6 : 5)
            .frame(minWidth: 20, minHeight: 18)
            .background(
                Capsule(style: .continuous)
                    .fill(Theme.Colors.accent.opacity(colorScheme == .dark ? 0.20 : 0.13))
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(Theme.Colors.accent.opacity(colorScheme == .dark ? 0.34 : 0.24), lineWidth: 0.8)
            )
    }

    private func refreshRelationalUnseenCountSources() async {
        guard appModeManager.canViewFeed else { return }
        await followStore.refreshFromBackendIfPossible()
        await sharedWithYouStore.refreshUnreadShares()
        await unreadCommentsStore.refresh(force: true)
        await ReceivedConnectedAttachmentStore.shared.refresh()
    }

    private var thoughtEditorSheet: some View {
        AddEditSessionView(
            isThoughtMode: true,
            threadLabelPrefill: selectedProvisionalThreadLabelForReview,
            onSavedEntry: { objectID in savedThoughtNotice = SavedThoughtNotice(objectID: objectID) },
            // A thought made from the timer returns to the timer; the notice
            // offers View. The timer's draft is untouched.
            onSuccessfulSave: { showThoughtEditorSheet = false }
        )
    }

    @ViewBuilder
    private func scoreViewerDestinationOverlay(request: TimerScoreViewerRequest) -> some View {
        HStack {
            Button {
                flushMeaningfulScorePageTracking(for: request.id)
                scoreViewerRequest = nil
            } label: {
                scoreViewerDestinationControl(
                    systemName: "record.circle.fill",
                    tint: .red.opacity(0.75)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Return to session timer")

            Spacer()

            Button {
                connectedScoreShareRequest = ConnectedScoreShareRequest(
                    scoreID: request.id,
                    title: request.title,
                    url: request.url,
                    currentPage: currentScorePageByID[request.id] ?? request.initialPage ?? 1
                )
            } label: {
                scoreViewerDestinationControl(
                    systemName: "square.and.arrow.up",
                    tint: Theme.Colors.secondaryText
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Share score")

            Spacer()

            Button {
                flushMeaningfulScorePageTracking(for: request.id)
                scoreViewerRequest = nil
                showScoresLibrary = true
            } label: {
                scoreViewerDestinationControl(
                    systemName: "book.closed",
                    tint: Theme.Colors.secondaryText
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open scores library")
        }
        .padding(.horizontal, Theme.Spacing.l)
        .padding(.top, Theme.Spacing.m)
        // The score viewer's own top row: its first button keeps clear of
        // the window controls in a window that is not full screen.
        .clearOfWindowControls()
        .allowsHitTesting(true)
    }

    private func scoreViewerDestinationControl(systemName: String, tint: Color) -> some View {
        ZStack {
            Circle()
                .fill(.thinMaterial)
                .opacity(colorScheme == .dark ? PracticeTimerTopButtonsUI.fillOpacityDark : PracticeTimerTopButtonsUI.fillOpacityLight)
                .shadow(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.15), radius: 2, y: 1)

            Image(systemName: systemName)
                .symbolRenderingMode(.monochrome)
                .font(.system(size: PracticeTimerTopButtonsUI.iconPrimary, weight: .regular))
                .foregroundStyle(tint)
        }
        .frame(width: PracticeTimerTopButtonsUI.size, height: PracticeTimerTopButtonsUI.size)
        .contentShape(Circle())
    }

    var body: some View {
        if shouldRenderAppSetUpRoot {
            AppSetUpView(onComplete: {
                completeAppSetUpAndRevealTimer()
            })
            .interactiveDismissDisabled(true)
            .onAppear {
                if appRoute.isProfilePresented { appRoute.isProfilePresented = false }
                if showAppSetUp { showAppSetUp = false }
            }
        } else {
            NavigationStack {
                mainScrollView
                    .modifier(ThoughtSavedNoticeOverlay(notice: $savedThoughtNotice,
                                                        onView: { viewingSavedThought = $0 }))
                    .onChange(of: metronomeSettings) { _, value in
                        audioServices.metronomeEngine.update(settings: value)
                    }
                    .onReceive(audioServices.metronomeEngine.$availability) { value in
                        metronomeIsOn = value == .running
                        if case .unavailable = value, showMetronomeStrip, !isTunerOpen {
                            withAnimation(.easeInOut(duration: 0.18)) { showMetronomeControlsExpanded = true }
                        }
                    }
                    .onReceive(audioServices.droneEngine.$isRunning) { running in
                        droneIsOn = running
                    }
                    .navigationDestination(isPresented: $showMeView) {
                        MeView()
                    }
            }
        }
    }



    // MARK: - Cards (split to help the type-checker)

    /// ONE view tree for every window, so the buttons and the clock are never
    /// rebuilt when the window changes shape. Only widths, and where an
    /// opened section sits, change.
    ///
    /// - A phone-sized space: exactly the single scrolling column.
    /// - A roomy window (iPad), portrait or landscape: the same column, held
    ///   to a comfortable width and centred, until a section is opened. Then
    ///   the column of buttons keeps to the left and stays put, and the
    ///   opened sections stack on the right and scroll by themselves.
    /// - The list is the session's own page, not a tool. In landscape it
    ///   goes beside the buttons with the tools. In portrait it has its own
    ///   area beneath BOTH columns, centred on the page, so it neither
    ///   moves nor narrows when a tool opens beside the buttons, and it
    ///   scrolls there by itself while the buttons stay in view.
    /// - A roomy window too narrow for two parts: the single column.
    ///
    /// The audio recorder holds the take in its own view, and moving it
    /// between the column and the panel would end the take. So from the
    /// moment a take begins until it is kept or deleted, the page keeps the
    /// arrangement it was in, even if the window changes shape. A recorder
    /// that is open with no take is simply rebuilt in its new place.
    @ViewBuilder
    private var mainScrollView: some View {
        GeometryReader { proxy in
            let roomy = isRoomyWindow
            let fitsSideBySide = TimerPageArrangement.isSideBySide(proxy.size, roomy: roomy)
            let sideBySide = TimerPageArrangement.sideBySide(fits: fitsSideBySide, heldByRecorder: arrangementHeldByRecorder)
            let windowHeight = proxy.size.height + proxy.safeAreaInsets.bottom
            let landscape = TimerPageArrangement.isLandscape(width: proxy.size.width, windowHeight: windowHeight)
            let listPlace = TimerPageArrangement.listPlace(sideBySide: sideBySide, landscape: landscape)
            let panelOpen = sideBySide && hasOpenPanelSection(listInPanel: listPlace == .panel)
            let listBeneath = listPlace == .beneath && isTasksPadShowing
            let pageHeight = max(proxy.size.height - (isHomePresentation ? PracticeTimerCompositionUI.homeTopBarAllowance : 0), 0)
            // The system's window controls, in a window that is not full screen.
            let windowControls = proxy.containerCornerInsets.topLeading.width
            // Too short for the resting page (both iPhone Duo screens): the
            // empty rows above the first button close up.
            let short = TimerPageArrangement.isShort(windowHeight: windowHeight)

            VStack(spacing: 0) {
                if isHomePresentation && sideBySide {
                    homeTopBar(windowControls: windowControls)
                }

                HStack(alignment: .top, spacing: 0) {
                    ScrollViewReader { scroller in
                    ScrollView {
                        VStack(spacing: 0) {
                            if isHomePresentation && !sideBySide {
                                homeTopBar(windowControls: windowControls)
                            }

                            VStack(spacing: 0) {
                                VStack(spacing: 0) {
                                    Color.clear
                                        .frame(
                                            height: max(
                                                PracticeTimerCompositionUI.minimumViewportTopInset,
                                                proxy.size.height * PracticeTimerCompositionUI.viewportTopInsetRatio
                                            ) + (roomy ? TimerPageArrangement.centringInset(windowHeight: windowHeight) : 0)
                                        )

                                    BuiltInItsOwnBody {
                                        mainContent(sideBySide: sideBySide, listInColumn: listPlace == .column, short: short)
                                    }
                                }
                                .onGeometryChange(for: CGFloat.self) { geometry in
                                    geometry.size.height
                                } action: { height in
                                    columnContentHeight = height
                                }

                                Spacer(minLength: PracticeTimerCompositionUI.viewportBottomBreathingRoom)
                            }
                            .frame(minHeight: listBeneath ? 0 : pageHeight, alignment: .top)
                            .frame(maxWidth: roomy ? TimerPageArrangement.columnWidth : .infinity)
                        }
                        .frame(maxWidth: .infinity)
                        .background {
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    if showTasksPad { focusedTaskID = nil }
                                }
                        }
                    }
                    .onChange(of: timerControlsScrollRequest) { _, _ in
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                            // No anchor: the page moves only as far as it
                            // must, and not at all when they are in view.
                            scroller.scrollTo(TimerPageArrangement.timerControlsID)
                        }
                    }
                    }
                    .frame(maxWidth: panelOpen ? TimerPageArrangement.columnRegionWidth(window: proxy.size.width) : .infinity)

                    if panelOpen {
                        ScrollView {
                            BuiltInItsOwnBody {
                                openSectionsPanel(
                                    topInset: TimerPageArrangement.panelTopInset(
                                        pageHeight: proxy.size.height,
                                        windowHeight: windowHeight,
                                        firstButtonOffset: TimerPageArrangement.firstButtonOffset(
                                            short: short,
                                            chipsShowing: areThreadChipsShowing,
                                            namesShowing: showSessionMetaSetup
                                        )
                                    ),
                                    withList: listPlace == .panel
                                )
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .transition(.opacity)
                    }
                }
                // With the list beneath, the two columns are only as tall as
                // the buttons need, and the list has the rest of the page.
                .frame(height: listBeneath
                       ? TimerPageArrangement.columnsHeight(columnContent: columnContentHeight, pageHeight: pageHeight)
                       : nil)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: panelOpen)

                if listBeneath {
                    ScrollView {
                        BuiltInItsOwnBody { listBeneathColumns }
                    }
                    .transition(.opacity)
                }
            }
            .onPreferenceChange(AudioRecorderHoldsTakeKey.self) { holdsTake in
                arrangementHeldByRecorder = holdsTake ? sideBySide : nil
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline) // like Profile (centered, less shouty)
        .appBackground()
        .confirmationDialog("Imported list", isPresented: $showTaskImportReplaceAppendDialog, titleVisibility: .visible) {
            Button("Replace current list") {
                applyPendingImportedTasks(appending: false)
            }
            Button("Append to current list") {
                applyPendingImportedTasks(appending: true)
            }
            Button("Cancel", role: .cancel) {
                pendingImportedTaskLines.removeAll()
            }
        } message: {
            Text("Choose how to apply the imported list to this session.")
        }
        .sheet(isPresented: $showTaskImportPasteSheet, onDismiss: {
            guard !stagedImportedTaskLinesAfterPasteDismiss.isEmpty else { return }
            let imported = stagedImportedTaskLinesAfterPasteDismiss
            stagedImportedTaskLinesAfterPasteDismiss.removeAll()
            beginImportedTaskFlow(with: imported)
        }) {
            taskImportPasteSheet
        }
        .sheet(isPresented: $showTaskImportScanSheet) {
            taskImportScanSheet
        }
        .alert("Saved lists unavailable", isPresented: $showUnreadableListsAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(ConnectedListError.damagedLibrary.errorDescription ?? "Your saved lists could not be read. Nothing has been replaced.")
        }
        .alert("Save list", isPresented: $showSaveTaskSetPrompt) {
            TextField("List name", text: $draftSavedTaskSetName)
            Button("Save") {
                commitNewTaskSetFromPrompt()
            }
            Button("Cancel", role: .cancel) {
                draftSavedTaskSetName = ""
            }
        } message: {
            Text("Save the current list as a reusable list.")
        }
        // Single, unified prefetch path to avoid duplicate first-paint work
        .task {
            guard !didPrefetch else { return }
            didPrefetch = true

            // Detect cold launch by boot ID
            let lastBootID = UserDefaults.standard.string(forKey: sessionBootIDKey)
            if lastBootID != currentBootID {
                // C-84 — A NEW PROCESS IS NOT A DISCARD. iOS reclaims suspended apps,
                // and a pid cannot tell that from a force-quit, so the unsaved
                // session — timer and staged media — is kept; the hydration that
                // already ran in `onAppear` restored it. Only a successful Save or a
                // confirmed Reset ends a session.
                UserDefaults.standard.set(currentBootID, forKey: sessionBootIDKey)
            }

            // C-84 / P4 — clean only what is genuinely abandoned: empty folders and
            // refs whose file is gone. Unreferenced media is KEPT.
            StagingStore.cleanupAbandoned()

            // New sessionActiveKey logic: clear staging etc if no active session, to ensure clean state on fresh launch.
            let isActive = UserDefaults.standard.bool(forKey: sessionActiveKey)
            if !isActive {
                stopAttachmentPlayback()
                clearPersistedStagedAttachments()
                clearAllStagingStoreRefs()
                clearPersistedTasks()
                purgeStagedTempFiles()
                stagedAudio.removeAll()
                audioTitles.removeAll()
                audioAutoTitles.removeAll()
                audioDurations.removeAll()
                stagedImages.removeAll()
                clearStagedSketches()
                stagedVideos.removeAll()
                videoThumbnails.removeAll()
                videoTitles.removeAll()
                selectedThumbnailID = nil
                clearPersistedTimer()
                resetUIOnly()
                UserDefaults.standard.removeObject(forKey: currentSessionIDKey)
                UserDefaults.standard.set(true, forKey: sessionActiveKey)
                // NEW: reset Notes / Tasks pad for this fresh session
                resetTasksForNewSessionContext()
            }

            refreshInstrumentSelectionFromStore()

            loadUserActivities()
            applyPrimaryActivityRef()
            syncActivityChoiceFromState()
            recomputeSessionMetaTint()
            do { try StagingStore.bootstrap() } catch { /* ignore */ }
            revealFirstUseGuidanceIfReady()
            await refreshRelationalUnseenCountSources()
        }
        .onAppear {
            // Always bootstrap the staging store before any hydration that depends on it
            do { try StagingStore.bootstrap() } catch { /* ignore */ }

            // Install willResignActive observer to commit title buffers immediately on app transition
            NotificationCenter.default.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { _ in
                commitAllAudioTitleBuffersAndPersist()
            }
            NotificationCenter.default.addObserver(forName: UIApplication.willTerminateNotification, object: nil, queue: .main) { _ in
                handleAppTerminationCleanup()
            }

            // C-84 — a discard is completed where it is confirmed, so this flag no
            // longer deletes anything. A stale one (left by the old swipe-down
            // path) must not clear a LATER session's staging: it is only consumed.
            if UserDefaults.standard.bool(forKey: sessionDiscardedKey) {
                UserDefaults.standard.set(false, forKey: sessionDiscardedKey)
            }

            // Safety net: if an editing buffer leaked from a previous instance, commit it now before hydrating
            if let fid = focusedAudioTitleID, let buffer = audioTitleEditingBuffer[fid] {
                persistAudioTitleImmediately(for: fid, bufferValue: buffer)
                audioTitleEditingBuffer.removeValue(forKey: fid)
            }

            // Ensure any pending title edits are committed before hydration
            commitAudioTitleEditingBuffers()
            // Hydrate timer and staged attachments from storage (UserDefaults + StagingStore)
            hydrateTimerFromStorage()
                applySessionMetaDefaultsIfNoPersistedTimerSnapshot()

            // Determine persisted state after hydration
            let d = UserDefaults.standard
           
            
        // Restore staged video titles (metadata only; user-provided; no defaults)
        if let data = d.data(forKey: TimerDefaultsKey.videoTitles.rawValue),
           let decoded = try? JSONDecoder().decode([String: String].self, from: data) {
            let mapped: [UUID: String] = decoded.reduce(into: [:]) { acc, pair in
                if let id = UUID(uuidString: pair.key) {
                    let trimmed = pair.value.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
                    if !trimmed.isEmpty { acc[id] = pair.value }
                }
            }
            self.videoTitles = mapped
        } else {
            self.videoTitles = [:]
        }
            

            // Also check the staging store to avoid clearing attachments that exist on disk

            startTicker()

            // Deterministic reconciliation with StagingStore to avoid visual disappearance
            reconcileWithStagingStore()
            isAttachmentsVisible = false
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .active:
                // Ensure any leaked/debounced title edits are committed before hydration
                commitAllAudioTitleBuffersAndPersist()

                evaluateAppSetUpGate()
                hydrateTimerFromStorage()
                applySessionMetaDefaultsIfNoPersistedTimerSnapshot()
                startTicker()
                // Reconcile with StagingStore on resume to repopulate UI if needed
                reconcileWithStagingStore()
                recomputeSessionMetaTint()
                Task { await refreshRelationalUnseenCountSources() }
            case .inactive, .background:
                // Commit all buffered title edits before persisting snapshot
                commitAllAudioTitleBuffersAndPersist()
                closeTuner()
                // Coming back to the app is a new visit for the long-press hints.
                if newPhase == .background { longPressHintVisit.begin() }

                do { try StagingStore.bootstrap() } catch { /* ignore */ }
                stopTicker()
                persistTimerSnapshotSafely(context: "scenePhase.background")
                UserDefaults.standard.synchronize()
                removeAudioObserversIfNeeded()
                purgeStagedTempFiles()
            @unknown default:
                break
            }
        }
        
        .onDisappear {
            closeTuner()
            removeAudioObserversIfNeeded()
            longPressHintVisit.begin()

            // Remove willResignActive observer to avoid leaks
            NotificationCenter.default.removeObserver(self, name: UIApplication.willResignActiveNotification, object: nil)
            NotificationCenter.default.removeObserver(self, name: UIApplication.willTerminateNotification, object: nil)

            // Commit any in-progress audio title edit when leaving the view (covers in-app navigation without backgrounding)
            if let fid = focusedAudioTitleID, let buffer = audioTitleEditingBuffer[fid] {
                // Cancel pending debounce and persist immediately
                if let w = audioTitleDebounceWork[fid] { w.cancel() }
                audioTitleDebounceWork[fid] = nil
                persistAudioTitleImmediately(for: fid, bufferValue: buffer)
                audioTitleEditingBuffer.removeValue(forKey: fid)
            }
        }
       
        #if canImport(UIKit)
        .task(id: toolbarAvatarKeyNormalized) {
            guard isHomePresentation else { return }
            guard !toolbarAvatarKeyNormalized.isEmpty else {
                toolbarRemoteAvatar = nil
                return
            }
            if RemoteAvatarImageCache.get(toolbarAvatarCacheKey) != nil { return }
            if let ui = await RemoteAvatarPipeline.fetchAvatarImageIfNeeded(avatarKey: toolbarAvatarKeyNormalized) {
                toolbarRemoteAvatar = ui
            }
        }
        #endif
        .sheet(isPresented: $showProfile) {
            // C-49: dismissing this sheet already reveals PracticeTimerView, which
            // is where the onboarding gate lives, so this presentation was never
            // the broken one. Set explicitly anyway — symmetry with the app-root
            // overlay, and it stops the correct behaviour here resting on an
            // implicit fact about which view happens to be underneath.
            ProfileView(onClose: { showProfile = false }, onEraseComplete: { appRoute.route = .timer })
        }
        .onChange(of: showContentView) { _, newValue in
            guard isHomePresentation, newValue else { return }
            showContentView = false
            if relationalUnseenCountStore.relationalUnseenCount > 0 {
                appRoute.pendingContentLaunchScopeOverride = "feed"
            }
            appRoute.route = .content
        }
        .task(id: launchGateEvaluationKey) {
            evaluateAppSetUpGate()

            if isHomePresentation && !appRoute.isProfilePresented && !shouldRenderAppSetUpRoot {
                applySessionMetaDefaultsIfNoPersistedTimerSnapshot()
            }
        }
        .toolbar {
            if !isHomePresentation {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Quit") {
                    #if DEBUG
                    StorageInspector.logSandboxUsage(tag: "Before Quit")
                    #endif
                    
                    // Stop all practice audio engines (drone + metronome)
                       audioServices.droneEngine.stop()
                       audioServices.metronomeEngine.stop()
                       droneIsOn = false
                       metronomeIsOn = false

                    // Intentional discard: purge staged items associated with this live session
                    let __discardIDs: [UUID] = stagedAudio.map { $0.id } + stagedImages.map { $0.id } + stagedVideos.map { $0.id } + stagedSketches.map { $0.id }
                    if !__discardIDs.isEmpty {
                        StagingStore.removeMany(ids: __discardIDs)
                        // Delete underlying files for these refs now
                        let refsToDelete = StagingStore.list()
                        StagingStore.deleteFiles(for: refsToDelete)
                        #if DEBUG
                        print("[PracticeTimer] quit — removed \(__discardIDs.count) staged items")
                        #endif
                    }
                    
                    // Purge temp surrogates while staged arrays still have IDs
                    purgeStagedTempFiles()
                    removeAllSessionTempSurrogates()

                    // Clear persisted and in-memory staged attachments and reset timer
                    stopAttachmentPlayback()
                    clearPersistedStagedAttachments()
                    clearAllStagingStoreRefs()
                    UserDefaults.standard.set(true, forKey: sessionDiscardedKey)
                    UserDefaults.standard.set(false, forKey: sessionActiveKey)
                    UserDefaults.standard.removeObject(forKey: currentSessionIDKey)
                    clearPersistedTasks()
                    clearPersistedTimer()
                    resetUIOnly()
                    stagedAudio.removeAll()
                    audioTitles.removeAll()
                    audioAutoTitles.removeAll()
                    audioDurations.removeAll()
                    stagedImages.removeAll()
                    clearStagedSketches()
                    stagedVideos.removeAll()
                    videoThumbnails.removeAll()
                    selectedThumbnailID = nil
                    UserDefaults.standard.set(false, forKey: ephemeralMediaFlagKey)
                    #if DEBUG
                    StorageInspector.logSandboxUsage(tag: "After Quit")
                    #endif

                    // Additional full cleanup of staged and temporary media (post-UI state updates)
                    #if DEBUG
                    print("[EphemeralCleanup] Quit cleanup triggered")
                    #endif
                    // 1) Remove any remaining staging refs and files (best-effort, non-destructive to saved sessions)
                    do { try StagingStore.bootstrap() } catch { /* ignore */ }
                    let allRefs = StagingStore.list()
                    var removedRefCount = 0
                    if !allRefs.isEmpty {
                        // Remove refs from store metadata
                        for ref in allRefs {
                            StagingStore.remove(ref)
                            removedRefCount += 1
                        }
                        // Delete any associated files on disk
                        StagingStore.deleteFiles(for: allRefs)
                    }
                    #if DEBUG
                    print("[EphemeralCleanup] StagingStore refs removed: \(removedRefCount)")
                    #endif
                    // 2) Remove any temporary surrogate recorder files (audio/video/image) and posters
                    let fm = FileManager.default
                    var removedAudioTemps = 0
                    var removedImageTemps = 0
                    var removedVideoTemps = 0
                    var removedPosterTemps = 0
                    // Remove any temp audio surrogates
                    for att in stagedAudio {
                        let url = FileManager.default.temporaryDirectory
                            .appendingPathComponent(att.id.uuidString)
                            .appendingPathExtension("m4a")
                        if (try? fm.removeItem(at: url)) != nil {
                            removedAudioTemps += 1
                        }
                    }
                    // Remove any temp image surrogates
                    for att in stagedImages {
                        let url = FileManager.default.temporaryDirectory
                            .appendingPathComponent(att.id.uuidString)
                            .appendingPathExtension("jpg")
                        if (try? fm.removeItem(at: url)) != nil {
                            removedImageTemps += 1
                        }
                    }
                    // Remove any temp video surrogates
                    for att in stagedVideos {
                        let url = FileManager.default.temporaryDirectory
                            .appendingPathComponent(att.id.uuidString)
                            .appendingPathExtension("mov")
                        if (try? fm.removeItem(at: url)) != nil {
                            removedVideoTemps += 1
                        }
                        // Also remove any poster files generated alongside
                        let poster = FileManager.default.temporaryDirectory
                            .appendingPathComponent("\(att.id.uuidString)_poster")
                            .appendingPathExtension("jpg")
                        if (try? fm.removeItem(at: poster)) != nil {
                            removedPosterTemps += 1
                        }
                    }
                    #if DEBUG
                    print("[EphemeralCleanup] Temp audio: \(removedAudioTemps) image: \(removedImageTemps) video: \(removedVideoTemps) posters: \(removedPosterTemps)")
                    #endif
                    // 3) Reset ephemeral media flag
                    UserDefaults.standard.set(false, forKey: ephemeralMediaFlagKey)
                    #if DEBUG
                    print("[EphemeralCleanup] Quit cleanup flag reset to false")
                    #endif
                    isPresented = false
                    }
                }
            }
        }
        .sheet(isPresented: $showInstrumentSheet) {
            instrumentPickerSheet
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $showActivitySheet) {
            activityPickerSheet
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $showReviewSheet) {
            reviewSheet
        }
        .sheet(isPresented: $showManualAddSheet) {
            AddEditSessionView(onSuccessfulSave: {
                if isHomePresentation {
                    showManualAddSheet = false
                    DispatchQueue.main.async {
                        appRoute.route = .content
                    }
                } else {
                    isPresented = false
                }
            })
            .onAppear {
                if hasShownFirstUseGuidance { hasOpenedManualSessionEditor = true }
            }
        }
        .sheet(isPresented: $showThoughtEditorSheet) {
            thoughtEditorSheet
                .onAppear {
                    if hasShownFirstUseGuidance { hasOpenedThoughtEditor = true }
                }
        }
        // The score opens once the library sheet has GONE, not a fixed
        // moment after it was told to go. On an iPad the sheet takes longer
        // to leave than the old 0.15 s, and a full-screen cover presented
        // while it was still leaving came up the size of the sheet.
        .sheet(isPresented: $showScoresLibrary, onDismiss: {
            guard let item = scoreToOpenAfterLibrary else { return }
            scoreToOpenAfterLibrary = nil
            openScoreFromTimer(item)
        }) {
            ScoresLibraryView(
                onOpenActiveScore: { item in
                    scoreToOpenAfterLibrary = item
                    showScoresLibrary = false
                }
            )
        }
        .sheet(item: $connectedScoreShareRequest, onDismiss: {
            guard let pendingURL = pendingNativeScoreShareURL else { return }
            pendingNativeScoreShareURL = nil

            DispatchQueue.main.async {
                nativeScoreShareURL = pendingURL
                showNativeScoreShare = true
            }
        }) { request in
            ScoreAttachmentShareFlow(
                request: request,
                connectedEnabled: appModeManager.canShareAttachmentsWithConnected,
                onIOSShare: { url in
                    pendingNativeScoreShareURL = url
                    connectedScoreShareRequest = nil
                }
            )
        }
        .sheet(
            isPresented: $showNativeScoreShare,
            onDismiss: {
                nativeScoreShareURL = nil
            }
        ) {
            if let nativeScoreShareURL {
                NativeActivityView(activityItems: [nativeScoreShareURL])
            }
        }
        .fullScreenCover(item: $scoreViewerRequest) { request in
            NavigationStack {
                PDFScoreView(
                    url: request.url,
                    initialPage: request.initialPage,
                    background: Theme.Colors.background(colorScheme),
                    onPageChange: { page in
                        scoreLibraryStore.updateLastViewedPage(for: request.id, page: page)
                        recordMeaningfulScorePageChange(scoreID: request.id, page: page)
                    },
                    // Runs after the viewer has withdrawn its pending reports, so no
                    // late page report can reopen tracking after this flush.
                    onClose: {
                        flushMeaningfulScorePageTracking(for: request.id)
                        scoreLibraryStore.viewerDidClose(request.id)
                    }
                )
                    .toolbar(.hidden, for: .navigationBar)
                    .overlay(alignment: .top) {
                        scoreViewerDestinationOverlay(request: request)
                    }
            }
            .keepsScreenOnForScore(owner: ScoreReaderScreenHold.homeOwner)
        }
        // The Reset card: time only, or time and draft (C-84, confirmed). Cancel
        // leaves a running timer running and a paused one paused; nothing in
        // the draft changes either way.
        .modifier(TimerResetAlert(isPresented: $showResetTimerConfirmation,
                                  summary: pendingDiscardSummary,
                                  onResetKeepingDraft: { resetTimerOnly() },
                                  onResetDiscardingDraft: { discardSessionCompletely() }))
        .modifier(TimerThoughtHandoffPresentation(handoff: $thoughtHandoff,
                                                  errorMessage: $saveThoughtErrorMessage,
                                                  isRecording: $isAudioRecorderRecording,
                                                  savedNotice: $savedThoughtNotice,
                                                  viewingSaved: $viewingSavedThought,
                                                  editor: { payload in thoughtHandoffEditor(for: payload) }))
        .modifier(TimerSketchPresentation(showNew: $showTimerSketchPad,
                                          edit: $timerSketchEdit,
                                          onNew: { stageNewSketch($0) },
                                          onEdited: { result, id in applyEditedStagedSketch(result, id: id) },
                                          onRename: { id, title in renameStagedSketch(id, to: title) }))
        .onChange(of: showReviewSheet) { oldValue, newValue in
            // C-84 — DISMISSAL WITHOUT EXPLICIT DESTRUCTIVE CONFIRMATION PRESERVES
            // THE SESSION. A swipe-down, "Back to Timer" and a failed Save all come
            // back here with the timer and staged media intact; a successful Save
            // clears the session through `onSaved`.
            if oldValue == true && newValue == false {
                didCancelFromReview = false
                reviewPrefill = []
                recomputeSessionMetaTint()
            }
        }
        .onChange(of: showManualAddSheet) { oldValue, newValue in
            if oldValue == true && newValue == false {
                recomputeSessionMetaTint()
            }
        }
        .onChange(of: tintModeRawValue) { _, _ in
            recomputeSessionMetaTint()
        }
        .onChange(of: activityChoice) { _, _ in
            // Choosing an activity clears the pad where it is chosen
            // (`resetTasksForNewSessionContext`). This also fires when a
            // relaunch restores the session's activity, and the restored
            // list must survive that (C-210): only an empty pad is filled.
            loadPracticeDefaultsIfNeeded()
            persistTasksSnapshot()
            recomputeSessionMetaTint()
        }
        .onChange(of: instrumentIndex) { _, _ in
            // The list is swapped where the instrument is chosen
            // (`userPickedInstrument`), not here: this also fires when the
            // selection is merely restored, and the list in hand must
            // survive that (C-210). An empty pad still gets its template.
            applyInstrumentIndex()
            loadPracticeDefaultsIfNeeded()
            recomputeSessionMetaTint()
        }
        .onChange(of: activity) { _, newValue in
            // Keep the tasks template in sync when the core activity changes from the Session sheet.
            let desired = "core:\(newValue.rawValue)"
            let trimmed = activityChoice.trimmingCharacters(in: .whitespacesAndNewlines)
            if (trimmed.isEmpty || trimmed.hasPrefix("core:")) && trimmed != desired {
                // Let the activityChoice onChange handler perform the refresh to avoid double-work.
                activityChoice = desired
                return
            }

            loadPracticeDefaultsIfNeeded()
            persistTasksSnapshot()
        }

        // Audio recorder sheet
        
        // Video recorder fullScreenCover replacement
        .fullScreenCover(isPresented: $showVideoRecorder) {
            videoRecorderFullScreen
        }
        .onChange(of: showVideoRecorder) { _, newValue in
            if newValue {
                closeTuner()
                killDroneAndMetronome()
            }
        }
        .onChange(of: showTuner) { _, newValue in
            if !newValue, isTunerOpen {
                closeTuner()
            }
        }
        .sheet(isPresented: $showCamera) {
            cameraSheet
        }
        .onChange(of: showCamera) { oldValue, newValue in
            if newValue == true {
                closeTuner()
                audioServices.droneEngine.stop()
                droneIsOn = false
            }
        }
        .fullScreenCover(item: $attachmentViewer) { payload in
            attachmentViewerView(for: payload)
        }
        .alert("Camera access denied",
               isPresented: $showCameraDeniedAlert,
               actions: {
                   Button("OK", role: .cancel) {}
                   Button("Open Settings") {
                       if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                   }
               },
               message: { Text("Enable camera access in Settings → Privacy → Camera to take photos.") })
        // QA:
        // - Long-press context menu "Trim" and inline trim buttons with scissors icon present on audio rows and video tiles
        // - Trim buttons have ultraThinMaterial background and padding for visibility
        // - Trim sheet opens with correct media type and URL
        // - Trim save actions correctly add or replace staged attachments with updated metadata
        // - No regressions in other UI or logic due to trim additions
        .sheet(item: $trimItem, onDismiss: { trimItem = nil }) { item in
            trimSheet(for: item)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            // Reconcile metronome running state with UI flag to avoid ghost instances
            if metronomeIsOn && (metronomeEngineIsActuallyRunning() == false) {
                metronomeIsOn = false
            }
            if !metronomeIsOn && (metronomeEngineIsActuallyRunning() == true) {
                audioServices.metronomeEngine.stop()
            }
        }
    }

    @ViewBuilder
    /// `sideBySide`: the opened sections are shown in the panel beside the
    /// column, not here.
    /// `short`: the window is too short for the resting page, so the two
    /// rows above the first button take space only while they show something.
    private func mainContent(sideBySide: Bool, listInColumn: Bool, short: Bool) -> some View {
        VStack(alignment: .leading, spacing: TimerPageArrangement.sectionSpacing(short: short)) {
            ambientThreadContinuitySection(closedUpWhenEmpty: short)
            sessionMetaSection(closedUpWhenEmpty: short)
            compactToolsSection(stripsBelow: !sideBySide)
            if isTunerOpen && !sideBySide {
                tunerPanel
            }
            // Timer, Audio, Photo, Video. The timer's time and controls open
            // beneath this row once it has been started, and close again
            // through Finish or Reset; nothing above the row moves.
            mediaRecorderSection
                // A little apart from the practice aids above.
                .padding(.top, short ? 0 : Theme.Spacing.m)
            if hasStartedSinceReset {
                timerSection
                    .id(TimerPageArrangement.timerControlsID)
                    .transition(.opacity)
            }
            if showAudioRecorder && !sideBySide {
                // In a roomy window the page has height to spare, and the
                // recorder's card would stretch to fill it.
                audioRecorderPanel
                    .fixedSize(horizontal: false, vertical: isRoomyWindow)
            }
            bottomActionSection(withTasksPad: listInColumn)
            if !sideBySide {
                attachmentsSection
            }
            // Save thought: the last thing on the page, beneath the attachments
            // card. It stays when that card is collapsed and moves no timer or
            // recorder control.
            if showSaveThoughtRow {
                saveThoughtRow
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, Theme.Spacing.l)
        .padding(.top, 0)
        .padding(.bottom, Theme.Spacing.xl)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.52), value: hasStartedSinceReset)
    }

    // MARK: - Opened sections beside the column (roomy window, landscape)

    /// The list is showing (the "+" actions take its place while they are open).
    private var isTasksPadShowing: Bool {
        showTasksButton && showTasksPad && !(showAddEntryActions && isIdleAddEntryAvailable)
    }

    /// Whether anything is open that the side panel would hold.
    private func hasOpenPanelSection(listInPanel: Bool) -> Bool {
        (showDroneStrip && showDroneControlsExpanded)
            || (showMetronomeStrip && showMetronomeControlsExpanded)
            || isTunerOpen
            || showAudioRecorder
            || (listInPanel && isTasksPadShowing)
            || (hasAttachments && isAttachmentsVisible)
    }

    /// The list in its own area beneath both columns: the width it has in
    /// the single column, centred on the page.
    private var listBeneathColumns: some View {
        tasksPadCard
            .padding(.horizontal, Theme.Spacing.l)
            .frame(maxWidth: TimerPageArrangement.columnWidth)
            .frame(maxWidth: .infinity)
            .padding(.bottom, Theme.Spacing.xl)
            .background {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if showTasksPad { focusedTaskID = nil }
                    }
            }
    }

    /// The opened sections, in the order they appear down the single column.
    private func openSectionsPanel(topInset: CGFloat, withList: Bool) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            droneControlStrip
            metronomeControlStrip
            if isTunerOpen {
                tunerPanel
            }
            if showAudioRecorder {
                // In a roomy window the page has height to spare, and the
                // recorder's card would stretch to fill it.
                audioRecorderPanel
                    .fixedSize(horizontal: false, vertical: isRoomyWindow)
            }
            if withList && isTasksPadShowing {
                tasksPadCard
                    .transition(.opacity)
            }
            attachmentsSection
        }
        .frame(maxWidth: TimerPageArrangement.panelWidth, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.trailing, Theme.Spacing.l)
        .padding(.top, topInset)
        .padding(.bottom, Theme.Spacing.xl)
        .background {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    if showTasksPad { focusedTaskID = nil }
                }
        }
    }

    /// The thread suggestions are showing (not merely holding their row).
    private var areThreadChipsShowing: Bool {
        let chips = displayedAmbientThreadChips.isEmpty ? visibleAmbientThreadChips : displayedAmbientThreadChips
        return showThreadSuggestions && !chips.isEmpty && !showSessionMetaSetup
    }

    @ViewBuilder
    private func ambientThreadContinuitySection(closedUpWhenEmpty: Bool) -> some View {
        let chips = displayedAmbientThreadChips.isEmpty ? visibleAmbientThreadChips : displayedAmbientThreadChips
        let shouldShowChips = areThreadChipsShowing
        // In a short window the row holds no space while it is empty.
        let closedUp = closedUpWhenEmpty && !shouldShowChips

        GeometryReader { proxy in
            ZStack(alignment: .bottom) {
                HStack(spacing: Theme.Spacing.s) {
                    ForEach(chips, id: \.self) { thread in
                        ambientThreadChip(thread)
                            .matchedGeometryEffect(id: thread, in: ambientThreadChipNamespace)
                            .opacity(ambientThreadRowChipOpacity(for: thread))
                            .background(
                                GeometryReader { chipProxy in
                                    Color.clear.preference(
                                        key: AmbientThreadChipFramePreferenceKey.self,
                                        value: [thread: chipProxy.frame(in: .named("ambientThreadChipRow"))]
                                    )
                                }
                            )
                            .animation(
                                .easeInOut(duration: PracticeTimerAmbientThreadUI.fadeDuration),
                                value: ambientThreadCollapseTarget
                            )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .center)

                if let floatingThread = ambientThreadFloatingThread {
                    ambientThreadChip(floatingThread)
                        .allowsHitTesting(false)
                        .position(
                            x: ambientThreadFloatingX ?? (proxy.size.width / 2),
                            y: ambientThreadFloatingY ?? (PracticeTimerAmbientThreadUI.reservedChipRegionHeight / 2)
                        )
                        .transition(.identity)
                }
            }
            .coordinateSpace(name: "ambientThreadChipRow")
            .onPreferenceChange(AmbientThreadChipFramePreferenceKey.self) { frames in
                ambientThreadChipFrames = frames
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .frame(height: closedUp ? 0 : PracticeTimerAmbientThreadUI.reservedChipRegionHeight, alignment: .bottom)
        .opacity(shouldShowChips ? 1 : 0)
        .allowsHitTesting(shouldShowChips && ambientThreadFloatingThread == nil)
        .accessibilityHidden(!shouldShowChips)
        .padding(.top, closedUp ? 0 : Theme.Spacing.s)
        .padding(.bottom, closedUp ? 0 : -2)
        .animation(ambientThreadFloatingThread == nil ? .easeInOut(duration: ambientThreadMovementDuration) : nil, value: displayedAmbientThreadChips)
        .animation(.easeInOut(duration: PracticeTimerAmbientThreadUI.fadeDuration), value: isTimerSessionInProgress)
        .animation(.easeInOut(duration: PracticeTimerAmbientThreadUI.fadeDuration), value: showSessionMetaSetup)
    }


    private func ambientThreadRowChipOpacity(for thread: String) -> Double {
        if ambientThreadHideRowSelectedChip && ambientThreadFloatingThread == thread {
            return 0
        }

        if let collapseTarget = ambientThreadCollapseTarget, collapseTarget != thread {
            return 0
        }

        return 1
    }

    private func ambientThreadChip(_ thread: String) -> some View {
        let threadTintActive = (Theme.TintMode(rawValue: tintModeRawValue) ?? .auto) == .thread

        let baseSurface = Theme.Colors.surface(colorScheme)
        let baseStroke = Theme.Colors.cardStroke(colorScheme)

        let tintSurface = Theme.ThreadTint.surfaceFill(
            for: thread,
            ownerID: auth.currentUserID,
            scheme: colorScheme,
            strength: .cardMedium
        )

        let tintStroke = Theme.ThreadTint.cardStroke(
            for: thread,
            ownerID: auth.currentUserID,
            scheme: colorScheme,
            strength: .cardMedium
        )

      

        let isFloatingSelected =
            ambientThreadFloatingThread == thread ||
            (
                ambientThreadFloatingThread == nil &&
                provisionalThreadLabel == thread
            )
        let isVisuallyAcknowledged =
            isFloatingSelected ||
            ambientThreadCollapseTarget == thread

        let acknowledgementTint = recorderIcon

        // Chosen for this session. With several chips the others fade and
        // this one settles in the middle; a single chip has nowhere to
        // go, and its colour barely changed, so a tap showed nothing
        // (Samuel, 2026-12-13). The tick and outline say it without
        // movement. True from the tap; false as soon as it is untapped.
        let isChosen =
            provisionalThreadLabel == thread ||
            (ambientThreadCollapseTarget == thread && ambientThreadFloatingThread == nil)

        let fillColor: Color = {
            guard threadTintActive else {
                if isVisuallyAcknowledged {
                    return acknowledgementTint.opacity(colorScheme == .dark ? 0.34 : 0.20)
                } else {
                    return baseSurface.opacity(colorScheme == .dark ? 0.30 : 0.42)
                }
            }

            if isFloatingSelected {
                return tintSurface.opacity(colorScheme == .dark ? 0.82 : 0.90)
            } else {
                return tintSurface.opacity(colorScheme == .dark ? 0.92 : 1.0)
            }
        }()

        let strokeColor: Color = {
            guard threadTintActive else {
                if isVisuallyAcknowledged {
                    return acknowledgementTint.opacity(colorScheme == .dark ? 0.58 : 0.42)
                } else {
                    return baseStroke.opacity(0.72)
                }
            }

            if isFloatingSelected {
                return tintStroke.opacity(0.58)
            } else {
                return tintStroke.opacity(0.82)
            }
        }()

        let textColor: Color = {
            guard threadTintActive else {
                if isVisuallyAcknowledged {
                    return Color.primary.opacity(colorScheme == .dark ? 0.94 : 0.86)
                } else {
                    return Theme.Colors.secondaryText
                }
            }

            if ambientThreadFloatingThread == nil {
                return Color.primary.opacity(colorScheme == .dark ? 0.98 : 0.92)
            } else {
                return Color.primary.opacity(colorScheme == .dark ? 0.92 : 0.82)
            }
        }()

        return Button {
            toggleProvisionalThread(thread)
        } label: {
            HStack(spacing: 4) {
                if isChosen {
                    Image(systemName: "checkmark")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color.primary.opacity(0.8))
                        .transition(.opacity.combined(with: .scale(scale: 0.6)))
                        .accessibilityHidden(true)
                }
                Text(thread)
                    .font(Theme.Text.meta)
                    .foregroundStyle(isChosen ? Color.primary.opacity(0.92) : textColor)
                    .lineLimit(1)
            }
                .padding(.horizontal, Theme.Spacing.s + 2)
                .padding(.vertical, 6)
                .background(
                    Capsule(style: .continuous)
                        .fill(fillColor)
                )
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(isChosen ? Color.primary.opacity(0.5) : strokeColor,
                                lineWidth: isChosen ? 1.25 : 0.75)
                )
                .contentShape(Capsule(style: .continuous))
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: isChosen)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Thread \(thread)")
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityHint(isChosen ? "Removes this thread from the session." : "Sets this thread for the session.")
    }

    /// A tool's name: the capture row's caption style exactly. VoiceOver
    /// already reads each button's own label, so these are hidden from it,
    /// whatever the setting.
    /// `hint`: the long-press hint that shows in this name's place. The name
    /// gives way while it is up, so the two are never drawn over each other.
    private func timerButtonCaption(_ text: String, hint: LongPressControlsHintTarget? = nil) -> some View {
        let hintIsUp = hint != nil && showLongPressControlsHint && longPressControlsHintTarget == hint
        return Text(text)
            .font(.caption)
            .foregroundStyle(Theme.Colors.secondaryText)
            .lineLimit(1)
            .toolCaptionPlace()
            .opacity(showToolLabels ? 1 : 0)
            .opacity(hintIsUp ? 0 : 1)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func sessionMetaSection(closedUpWhenEmpty: Bool) -> some View {
        VStack(alignment: .center, spacing: Theme.Spacing.xs) {
            sessionMetaContextLabels
                // In a short window the names hold no space while hidden.
                .frame(height: (closedUpWhenEmpty && !showSessionMetaSetup) ? 0 : nil)
                .opacity(showSessionMetaSetup ? 1 : 0)
                .allowsHitTesting(showSessionMetaSetup)
                .accessibilityHidden(!showSessionMetaSetup)
                .animation(.easeInOut(duration: 0.18), value: showSessionMetaSetup)

            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    showSessionMetaSetup.toggle()
                }
            } label: {
                Image(systemName: "music.note")
                    .symbolRenderingMode(.monochrome)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(showSessionMetaSetup ? tasksAccentIcon : recorderIcon)
                    .frame(width: 48, height: 48)
                    .contentShape(Circle())
            }
            .buttonStyle(.bordered)
            .background(
                Capsule(style: .continuous)
                    .fill(showSessionMetaSetup ? tasksAccent.opacity(0.26) : Color.clear)
            )
            .clipShape(Capsule(style: .continuous))
            .toolTypeCap()
            .frame(maxWidth: .infinity, alignment: .center)
            .accessibilityLabel(showSessionMetaSetup ? "Hide session details" : "Show session details")
            .padding(.bottom, 2)

            // "Details": it shows the instrument and activity. ("Session"
            // read as the way to start one.)
            timerButtonCaption("Details")
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, Theme.Spacing.xs)
    }

    @ViewBuilder
    private var sessionMetaContextLabels: some View {
        HStack(alignment: .center, spacing: 12) {
            if hasMultipleInstruments {
                Button {
                    showInstrumentSheet = true
                } label: {
                    Text(currentInstrumentName())
                        .lineLimit(1)
                        .foregroundStyle(tasksAccent.opacity(0.95))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Change instrument")
            } else if let only = instruments.first {
                Text(only.name ?? "Instrument")
                    .lineLimit(1)
                    .foregroundStyle(tasksAccent.opacity(0.95))
                    .onAppear {
                        DispatchQueue.main.async {
                            if instrument == nil {
                                instrument = only
                            }
                        }
                    }
            } else {
                Text("Instrument")
                    .lineLimit(1)
                    .foregroundStyle(Theme.Colors.secondaryText.opacity(0.72))
            }

            Spacer(minLength: 8)

            Button {
                showActivitySheet = true
            } label: {
                Text(activityDisplayName(for: activityChoice))
                    .lineLimit(1)
                    .foregroundStyle(tasksAccent.opacity(0.95))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Change activity")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 2)
        .padding(.bottom, 10)
    }

    @ViewBuilder
    private func compactToolsSection(stripsBelow: Bool) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            HStack(alignment: .top, spacing: Theme.Spacing.m) {
                if showDroneStrip {
                    VStack(spacing: 4) {
                    DroneCompactTrigger(
                        droneIsOn: $droneIsOn,
                        droneVolume: $droneVolume,
                        droneNoteIndex: $droneNoteIndex,
                        droneFreq: $droneFreq,
                        droneNotes: droneNotes,
                        droneEngine: audioServices.droneEngine,
                        recorderIcon: recorderIcon,
                        onTapHintRequest: {
                            requestDroneLongPressHint()
                        },
                        onLongPressDiscovered: {
                            markDroneLongPressHintDiscovered()
                        },
                        onRevealControls: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                showDroneControlsExpanded.toggle()
                            }
                        }
                    )
                    .opacity(isTunerOpen ? 0.45 : 1.0)
                    .allowsHitTesting(!isTunerOpen)
                    .overlay(alignment: .bottom) {
                        longPressControlsHint(for: .drone)
                    }
                    timerButtonCaption("Drone", hint: .drone)
                    }
                }

                if showMetronomeStrip {
                    VStack(spacing: 4) {
                    MetronomeCompactTrigger(
                        metronomeIsOn: $metronomeIsOn,
                        settings: $metronomeSettings,
                        metronomeEngine: audioServices.metronomeEngine,
                        recorderIcon: recorderIcon,
                        shouldAnimateCompactIcon: !showMetronomeControlsExpanded,
                        onTapHintRequest: {
                            requestMetronomeLongPressHint()
                        },
                        onLongPressDiscovered: {
                            markMetronomeLongPressHintDiscovered()
                        },
                        onRevealControls: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                showMetronomeControlsExpanded.toggle()
                            }
                        }
                    )
                    .opacity(isTunerOpen ? 0.45 : 1.0)
                    .allowsHitTesting(!isTunerOpen)
                    .overlay(alignment: .bottom) {
                        longPressControlsHint(for: .metronome)
                    }
                    timerButtonCaption("Metronome", hint: .metronome)
                    }
                }

                if showTuner {
                    VStack(spacing: 4) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            toggleTuner()
                        }
                    } label: {
                        Image(systemName: "tuningfork")
                            .symbolRenderingMode(.monochrome)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(isTunerOpen ? tasksAccentIcon : recorderIcon)
                            .frame(width: 48, height: 48)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.bordered)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isTunerOpen ? tasksAccent.opacity(0.26) : Color.clear)
                    )
                    .clipShape(Capsule(style: .continuous))
                    .accessibilityLabel(isTunerOpen ? "Hide tuner" : "Show tuner")
                    timerButtonCaption("Tuner")
                    }
                }
            }
            .toolTypeCap()
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.bottom, longPressControlsHintBottomPadding(stripsBelow: stripsBelow))

            if stripsBelow {
                droneControlStrip
                metronomeControlStrip
            }
        }
    }

    @ViewBuilder
    private var droneControlStrip: some View {
        if showDroneStrip && showDroneControlsExpanded {
            DroneControlStripCard(
                droneIsOn: $droneIsOn,
                droneVolume: $droneVolume,
                droneNoteIndex: $droneNoteIndex,
                droneFreq: $droneFreq,
                showDroneVolumePopover: $showDroneVolumePopover,
                droneNotes: droneNotes,
                droneEngine: audioServices.droneEngine,
                recorderIcon: recorderIcon
            )
            .frame(maxWidth: .infinity, alignment: .center)
            .cardSurfaceNonClipping(padding: Theme.Spacing.m)
            .zIndex(5)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    @ViewBuilder
    private var metronomeControlStrip: some View {
        if showMetronomeStrip && showMetronomeControlsExpanded {
            MetronomeControlStripCard(
                metronomeIsOn: $metronomeIsOn,
                settings: $metronomeSettings,
                metronomeEngine: audioServices.metronomeEngine,
                recorderIcon: recorderIcon,
                hintVisit: $longPressHintVisit
            )
            .frame(maxWidth: .infinity, alignment: .center)
            .cardSurfaceNonClipping(padding: Theme.Spacing.m)
            .zIndex(5)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    private func longPressControlsHint(for target: LongPressControlsHintTarget) -> some View {
        Text("Touch and hold\nfor controls")
            .font(.caption)
            .foregroundStyle(Theme.Colors.secondaryText)
            .multilineTextAlignment(.center)
            .frame(width: min(longPressControlsHintWidth, 140))
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.height
            } action: { height in
                longPressControlsHintHeight = height
            }
            .opacity(showLongPressControlsHint && longPressControlsHintTarget == target ? 1 : 0)
            .transaction { transaction in
                // Switch anchors immediately; only the newly requested caption fades in.
                if longPressControlsHintTarget != target {
                    transaction.animation = nil
                }
            }
            .alignmentGuide(.bottom) { dimensions in
                // Where the tool's name sits, 4 points under its button.
                dimensions[.top] - 4
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// `stripsBelow`: an opened strip or the tuner sits directly under the
    /// buttons (the single column). Beside the column it does not.
    private func longPressControlsHintBottomPadding(stripsBelow: Bool) -> CGFloat {
        guard showDroneStrip || showMetronomeStrip else { return Theme.Spacing.xs }

        // Reserve space independently of hint visibility, so discovery/fading never
        // moves the controls. The idle TimerCard already leaves room above Start.
        let availableCaptionSpace: CGFloat
        if stripsBelow && ((showDroneStrip && showDroneControlsExpanded) ||
            (showMetronomeStrip && showMetronomeControlsExpanded)) {
            availableCaptionSpace = Theme.Spacing.xs
        } else if stripsBelow && isTunerOpen {
            availableCaptionSpace = Theme.Spacing.xs + Theme.Spacing.l - Theme.Spacing.s
        } else if !isRunning && elapsedSeconds == 0 {
            availableCaptionSpace = 44
        } else {
            // Section gap plus TimerCard's 10-point top inset, leaving an 8-point gap.
            availableCaptionSpace = Theme.Spacing.xs + Theme.Spacing.l + 10 - Theme.Spacing.s
        }

        return Theme.Spacing.xs + max(
            0, Theme.Spacing.s + longPressControlsHintHeight - availableCaptionSpace
        )
    }

    private func requestDroneLongPressHint() {
        guard longPressHintVisit.claim(.drone) else { return }
        presentLongPressControlsHint(for: .drone)
    }

    private func requestMetronomeLongPressHint() {
        guard longPressHintVisit.claim(.metronome) else { return }
        presentLongPressControlsHint(for: .metronome)
    }

    private func markDroneLongPressHintDiscovered() {
        LongPressHint.drone.markGestureUsed()
        hideLongPressControlsHint()
    }

    private func markMetronomeLongPressHintDiscovered() {
        LongPressHint.metronome.markGestureUsed()
        hideLongPressControlsHint()
    }

    private func presentLongPressControlsHint(for target: LongPressControlsHintTarget) {
        let token = UUID()
        longPressControlsHintToken = token

        withAnimation(.easeInOut(duration: 0.15)) {
            longPressControlsHintTarget = target
            showLongPressControlsHint = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + LongPressHint.visibleSeconds) {
            guard longPressControlsHintToken == token else { return }
            hideLongPressControlsHint()
        }
    }

    private func hideLongPressControlsHint() {
        withAnimation(.easeInOut(duration: 1.0)) {
            showLongPressControlsHint = false
        }
    }

    @ViewBuilder
    private var timerSection: some View {
        TimerCard(
            elapsedLabel: formattedElapsed(elapsedSeconds),
            elapsedSeconds: elapsedSeconds,
            isRunning: isRunning,
            hasStarted: hasStartedSinceReset,
            onStart: { start() },
            onPause: { pause() },
            onResetTimer: { requestResetTimer() },
            onFinish: { finish() },
            resetRequiresConfirmation: hasAttachments
        )
    }

    @ViewBuilder
    private var mediaRecorderSection: some View {
        MediaRecorderRowCard(
            showAudioRecorder: $showAudioRecorder,
            showCamera: $showCamera,
            showVideoRecorder: $showVideoRecorder,
            droneIsOn: $droneIsOn,
            recorderIcon: recorderIcon,
            droneEngine: audioServices.droneEngine,
            stopAttachmentPlayback: stopAttachmentPlayback,
            ensureCameraAuthorized: ensureCameraAuthorized,
            isTunerOpen: isTunerOpen,
            timerIsActive: hasStartedSinceReset,
            timerIsRunning: isRunning,
            timerElapsed: formattedElapsed(elapsedSeconds),
            onTimer: {
                if hasStartedSinceReset {
                    // Timing or paused: one Pause and one Finish, in the
                    // timer's own row. This only brings them into view.
                    timerControlsScrollRequest &+= 1
                } else {
                    start()
                }
            }
        )
    }


    @ViewBuilder
    private var tunerPanel: some View {
        TunerPanelView(
            state: tunerService.state,
            availability: tunerService.availability,
            referenceA4: $droneFreq,
            indicatorColor: recorderIcon,
            retry: { tunerService.start(referenceA4: droneFreq) }
        )
        .onChange(of: droneFreq) { _, newValue in
            tunerService.setReferenceA4(newValue)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .cardSurfaceNonClipping(padding: Theme.Spacing.m)
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    var hasAttachments: Bool {
        !stagedImages.isEmpty || !stagedAudio.isEmpty || !stagedVideos.isEmpty || !stagedSketches.isEmpty
    }

    /// THE ONE SHARED "STARTED SINCE RESET" CHECK. Used by the idle add-actions
    /// gate, Save thought, and the timer card's transport mode. Running or any
    /// time on the clock is evidence; so is the persisted start marker, which is
    /// what survives a pause under one second (elapsed rounds down to zero and
    /// `pause()` clears `startDate`) and a relaunch. It is separate from how the
    /// elapsed time is displayed.
    var hasStartedSinceReset: Bool {
        isRunning || startDate != nil || accumulatedSeconds > 0 || elapsedSeconds > 0 || practiceStartedSinceReset
    }

    private var isIdleAddEntryAvailable: Bool {
        !hasStartedSinceReset
    }

    private var isTrackingLiveScoreUsage: Bool {
        isRunning || startDate != nil || accumulatedSeconds > 0 || elapsedSeconds > 0
    }

    private func recordScoreUsedThisSessionIfNeeded(_ item: ScoreLibraryItem) {
        guard isTrackingLiveScoreUsage else { return }
        guard !usedScoreIDsThisSession.contains(item.id) else { return }
        usedScoreIDsThisSession.append(item.id)
    }

    private func recordMeaningfulScorePageChange(scoreID: UUID, page: Int) {
        flushMeaningfulScorePageTracking(for: scoreID, nextPage: page)
        currentScorePageByID[scoreID] = page
        currentScorePageEnteredAtByID[scoreID] = Date()
    }

    private func flushMeaningfulScorePageTracking(for scoreID: UUID, nextPage: Int? = nil) {
        guard let page = currentScorePageByID[scoreID],
              let enteredAt = currentScorePageEnteredAtByID[scoreID] else {
            if let nextPage {
                currentScorePageByID[scoreID] = nextPage
                currentScorePageEnteredAtByID[scoreID] = Date()
            }
            return
        }

        let dwell = max(0, Date().timeIntervalSince(enteredAt))
        var accumulated = accumulatedScorePageDwellByID[scoreID] ?? [:]
        accumulated[page, default: 0] += dwell
        accumulatedScorePageDwellByID[scoreID] = accumulated

        if (accumulated[page] ?? 0) >= ScoreMeaningfulPageTracking.meaningfulThreshold {
            var meaningful = Set(meaningfulScorePagesThisSession[scoreID] ?? [])
            meaningful.insert(page)
            meaningfulScorePagesThisSession[scoreID] = meaningful.sorted()
            lastMeaningfulScorePageThisSession[scoreID] = page
        }

        if let nextPage {
            currentScorePageByID[scoreID] = nextPage
            currentScorePageEnteredAtByID[scoreID] = Date()
        } else {
            currentScorePageByID.removeValue(forKey: scoreID)
            currentScorePageEnteredAtByID.removeValue(forKey: scoreID)
        }
    }

    private func clearMeaningfulScorePageTracking() {
        meaningfulScorePagesThisSession.removeAll()
        lastMeaningfulScorePageThisSession.removeAll()
        currentScorePageByID.removeAll()
        currentScorePageEnteredAtByID.removeAll()
        accumulatedScorePageDwellByID.removeAll()
    }

    private func openScoreFromTimer(_ item: ScoreLibraryItem) {
        scoreLibraryStore.markOpened(item)
        scoreLibraryStore.viewerDidOpen(item.id)
        recordScoreUsedThisSessionIfNeeded(item)

        scoreViewerRequest = TimerScoreViewerRequest(
            id: item.id,
            title: item.title,
            url: scoreLibraryStore.url(for: item),
            initialPage: item.lastViewedPage
        )
    }

    private var idleAddEntryOpacity: Double {
        showOutgoingIdleAddEntry ? 1 : 0
    }

    @ViewBuilder
    private var idleAddEntryButton: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                showTasksPad = false
                showAddEntryActions.toggle()
            }
        } label: {
            Image(systemName: "plus")
                .symbolRenderingMode(.monochrome)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(showAddEntryActions ? tasksAccentIcon : recorderIcon)
                .frame(width: 48, height: 48)
                .contentShape(Circle())
        }
        .buttonStyle(.bordered)
        .background(
            Capsule(style: .continuous)
                .fill(showAddEntryActions ? tasksAccent.opacity(0.26) : Color.clear)
        )
        .clipShape(Capsule(style: .continuous))
        .accessibilityLabel(showAddEntryActions ? "Hide add actions" : "Show add actions")
    }

    private var showManualSessionHint: Bool {
        hasShownFirstUseGuidance && !hasOpenedManualSessionEditor
    }

    private var showThoughtHint: Bool {
        hasShownFirstUseGuidance && !hasOpenedThoughtEditor
    }

    /// Show or hide the captured material. On its own row beneath the tools.
    @ViewBuilder
    /// Attachments, beside Add entry once something has been captured.
    private var attachmentsToolButton: some View {
        VStack(spacing: 4) {
            Button {
                isAttachmentsVisible.toggle()
            } label: {
                Image(systemName: "paperclip")
                    .symbolRenderingMode(.monochrome)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(isAttachmentsVisible ? tasksAccentIcon : recorderIcon)
                    .frame(width: 48, height: 48)
                    .contentShape(Circle())
            }
            .buttonStyle(.bordered)
            .background(
                Capsule(style: .continuous)
                    .fill(isAttachmentsVisible ? tasksAccent.opacity(0.26) : Color.clear)
            )
            .clipShape(Capsule(style: .continuous))
            .accessibilityLabel(isAttachmentsVisible ? "Hide attachments" : "Show attachments")
            timerButtonCaption("Attachments")
        }
        .transition(.opacity)
    }

    /// The bottom row, centred beneath the tools as Details is above them
    /// (Samuel, 2026-12-13): Add entry alone, or Add entry and Attachments
    /// once something has been captured. While the timer has been started
    /// Add entry is not offered: with nothing captured its place stays
    /// empty, and with something captured Attachments has the row alone.
    private var addEntryRow: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.m) {
            if isIdleAddEntryAvailable || !hasAttachments {
                VStack(spacing: 4) {
                    idleAddEntryButton
                    timerButtonCaption("Add entry")
                }
                .opacity(idleAddEntryOpacity)
                .allowsHitTesting(isIdleAddEntryAvailable)
                .accessibilityHidden(!isIdleAddEntryAvailable)
                .transition(.opacity)
            }
            if hasAttachments {
                attachmentsToolButton
            }
        }
        .toolTypeCap()
        .frame(maxWidth: .infinity, alignment: .center)
        // The same gap as between the rows above it.
        .padding(.top, 4)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: hasAttachments)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: isIdleAddEntryAvailable)
    }

    @ViewBuilder
    private func bottomActionSection(withTasksPad: Bool) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            HStack(alignment: .top, spacing: Theme.Spacing.m) {
                if showManuscriptButton {
                    VStack(spacing: 4) {
                    Button {
                        // Opens the manuscript pad. It starts nothing: not
                        // the timer, not audio.
                        stopAttachmentPlayback()
                        showTimerSketchPad = true
                    } label: {
                        // Drawn to sit beside the SF Symbols on this row:
                        // their size (22 pt), their colour, their weight.
                        ManuscriptIcon(pointSize: 22)
                            .foregroundStyle(recorderIcon)
                            .frame(width: 48, height: 48)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Manuscript")
                    .accessibilityHint("Opens manuscript paper to draw on for this session.")
                    timerButtonCaption("Manuscript")
                    }
                }

                if showTasksButton {
                    VStack(spacing: 4) {
                    Button {
                        if showTasksPad {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                showTasksPad = false
                            }
                            persistTasksSnapshot()
                        } else {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                showAddEntryActions = false
                                showTasksPad = true
                            }
                            loadPracticeDefaultsIfNeeded()
                            loadDefaultTasksIfNeeded()
                            persistTasksSnapshot()
                        }
                    } label: {
                        Image(systemName: "checklist")
                            .symbolRenderingMode(.monochrome)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(showTasksPad ? tasksAccentIcon : recorderIcon)
                            .frame(width: 48, height: 48)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.bordered)
                    .background(
                        Capsule(style: .continuous)
                            .fill(showTasksPad ? tasksAccent.opacity(0.26) : Color.clear)
                    )
                    .clipShape(Capsule(style: .continuous))
                    .accessibilityLabel(showTasksPad ? "Hide list" : "Show list")
                    timerButtonCaption("List")
                    }
                }

                if showScoresButton {
                    let hasActiveScore = scoreLibraryStore.activeItem != nil

                    VStack(spacing: 4) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            showTasksPad = false
                            showAddEntryActions = false
                        }

                        if let activeScore = scoreLibraryStore.activeItem {
                            openScoreFromTimer(activeScore)
                        } else {
                            showScoresLibrary = true
                        }
                    } label: {
                        Image(systemName: "book.closed")
                            .symbolRenderingMode(.monochrome)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(
                                hasActiveScore
                                    ? Theme.Colors.primaryAction
                                    : recorderIcon
                            )
                            .frame(width: 48, height: 48)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.bordered)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                hasActiveScore
                                    ? Theme.Colors.primaryAction.opacity(0.18)
                                    : Color.clear
                            )
                    )
                    .clipShape(Capsule(style: .continuous))
                    .accessibilityLabel(hasActiveScore ? "Resume active score" : "Open scores")
                    timerButtonCaption("Scores")
                    }
                }
            }
            .toolTypeCap()
            .frame(maxWidth: .infinity, alignment: .center)

            addEntryRow

            if showAddEntryActions && isIdleAddEntryAvailable {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 12) {
                        Button {
                            showAddEntryActions = false
                            // With captured material waiting, Add session
                            // opens that draft with Session chosen, so the
                            // material goes with it.
                            if hasAttachments {
                                beginSaveThought(asSession: true)
                            } else {
                                showManualAddSheet = true
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 4) {
                                    Text("+")
                                    Text("Add session")
                                }
                                .foregroundStyle(tasksAccent.opacity(0.95))

                                if showManualSessionHint {
                                    Text("Log a session manually")
                                        .font(.caption)
                                        .foregroundStyle(Theme.Colors.secondaryText)
                                        .fixedSize(horizontal: false, vertical: true)
                                        .accessibilityHidden(true)
                                }
                            }
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Add session")
                        .accessibilityHint(showManualSessionHint ? "Log a session manually" : "")

                        Spacer(minLength: 8)

                        // While Save thought is showing, the "+" menu drops its
                        // thought entry: there is one way to save these as a thought.
                        if !hasAttachments {
                        Button {
                            showAddEntryActions = false
                            showThoughtEditorSheet = true
                        } label: {
                            VStack(alignment: .trailing, spacing: 4) {
                                HStack(spacing: 4) {
                                    Text("+")
                                    Text("Add thought")
                                }
                                .foregroundStyle(tasksAccent.opacity(0.95))

                                if showThoughtHint {
                                    Text("An idea, note, or attachment")
                                        .font(.caption)
                                        .foregroundStyle(Theme.Colors.secondaryText)
                                        .fixedSize(horizontal: false, vertical: true)
                                        .accessibilityHidden(true)
                                }
                            }
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .topTrailing)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Add thought")
                        .accessibilityHint(showThoughtHint ? "An idea, note, or attachment" : "")
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 10)
                .padding(.bottom, 12)
                .transition(.opacity)
            } else if withTasksPad && showTasksButton && showTasksPad {
                tasksPadCard
                .transition(.opacity)
            }
        }
        .onAppear {
            showOutgoingIdleAddEntry = isIdleAddEntryAvailable
            // No entrance animation on restore.
            showSaveThoughtRow = isSaveThoughtAvailable
        }
        .onChange(of: isSaveThoughtAvailable) { _, available in
            // Fade in once when the first recording is ready; hide immediately
            // on Start. Reduce Motion: no animation either way.
            if available && !reduceMotion {
                withAnimation(.easeInOut(duration: 0.22)) { showSaveThoughtRow = true }
            } else {
                showSaveThoughtRow = available
            }
        }
        .onChange(of: isIdleAddEntryAvailable) { _, isAvailable in
            // Add entry keeps its place; it only fades.
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.48)) {
                showOutgoingIdleAddEntry = isAvailable
            }
        }
    }

    /// The list. In a roomy window (an iPad) it sits among the tools'
    /// cards, or in its own area beneath the columns, and flat text there
    /// read as belonging to nothing; it is a card like the others (Samuel,
    /// 2026-11-21). In a phone-sized space it is flat on the page, as it
    /// always was.
    private var tasksPadCard: some View {
        TasksPadCard(
            showTasksPad: $showTasksPad,
            taskLines: $taskLines,
            autoTaskTexts: $autoTaskTexts,
            focusedTaskID: $focusedTaskID,
            tasksAccent: tasksAccent,
            onToggleDone: { id in toggleDone(id) },
            onToggleLineType: { id in toggleTaskLineType(id) },
            onDeleteLine: { id in deleteLine(id) },
            onClearAll: { clearAllTasks() },
            onAddEmptyLine: { type in addEmptyTaskLine(type: type) },
            onHandleReturn: { id in handleTaskReturn(for: id) },
            onPersistSnapshot: { persistTasksSnapshot() },
            onMarkTaskSetDirty: { resetLink in
                markLinkedTaskSetDirty(resetLink: resetLink)
            },
            saveListButtonTitle: taskSetSaveButtonTitle,
            isSaveListDisabled: isTaskSetSaveButtonDisabled,
            onSaveList: {
                beginTaskSetSaveFlow()
            },
            onExpand: {
                loadPracticeDefaultsIfNeeded()
                loadDefaultTasksIfNeeded()
                persistTasksSnapshot()
            },
            onImportTasks: {
                unlinkTaskSetForLoadedOrImportedList()
                showTaskImportPasteSheet = true
            }
        )
        .modifier(TimerListCardSurface(inCard: isRoomyWindow))
    }

    @ViewBuilder
    private var attachmentsSection: some View {
        if hasAttachments && isAttachmentsVisible {
            AttachmentsCard(
                stagedImages: $stagedImages,
                stagedAudio: $stagedAudio,
                stagedVideos: $stagedVideos,
                stagedSketches: stagedSketches,
                selectedThumbnailID: $selectedThumbnailID,
                trimItem: $trimItem,
                audioTitleEditingBuffer: $audioTitleEditingBuffer,
                audioTitleDidImmediatePersist: $audioTitleDidImmediatePersist,
                audioTitles: $audioTitles,
                audioAutoTitles: audioAutoTitles,
                audioDurations: audioDurations,
                videoThumbnails: $videoThumbnails,
                stagedSizeWarning: stagedSizeWarning,
                currentlyPlayingID: currentlyPlayingID,
                isAudioPlaying: isAudioPlaying,
                recorderIcon: recorderIcon,
                focusedAudioTitleID: $focusedAudioTitleID,
                formattedClipDuration: formattedClipDuration,
                surrogateURL: surrogateURL(for:),
                onPersistStagedAttachments: { persistStagedAttachments() },
                onTogglePlay: { openAudioViewer($0) },
                onDeleteAudio: { deleteAudio($0) },
                onPersistAudioTitleImmediately: { id, buffer in
                    persistAudioTitleImmediately(for: id, bufferValue: buffer)
                },
                onScheduleDebouncedAudioTitlePersist: { id, buffer in
                    scheduleDebouncedAudioTitlePersist(for: id, bufferValue: buffer)
                },
                onPersistCommittedAudioTitle: { id in
                    persistCommittedAudioTitle(for: id)
                },
                onPlayVideo: { playVideo($0) },
                onViewImage: { openImageViewer($0) },
                onOpenSketch: { openStagedSketch($0) },
                onDeleteSketch: { deleteStagedSketch($0) }
            )
            .padding(.top, 4)
            .cardSurface()
        }
    }

    // MARK: - Sheet content helpers

    

    

    

    

    

    

    

    

    

    
// MARK: - Cards (split to help the type-checker)

   
   

    // MARK: - Helpers for wheel UI

    private var resolvedMeViewRange: StatsRange {
        StatsRange(rawValue: persistedMeViewRangeRaw) ?? .total
    }

    private var temporalSummaryLine: String {
        let seconds = secondsForResolvedRange()
        let formatted = StatsHelper.formatDuration(seconds)

        switch resolvedMeViewRange {

        case .week:
            return "This week • \(formatted)"

        case .month:
            return "This month • \(formatted)"

        case .year:
            return "This year • \(formatted)"

        case .total:
            return "Total • \(formatted)"
        }
    }

    private func currentInstrumentName() -> String {
        if let inst = instrument { return inst.name ?? "Instrument" }
        if instruments.indices.contains(instrumentIndex) { return instruments[instrumentIndex].name ?? "Instrument" }
        return "Instrument"
    }

    func applyInstrumentIndex() {
        guard instruments.indices.contains(instrumentIndex) else { return }
        instrument = instruments[instrumentIndex]
    }

    func activityDisplayName(for choice: String) -> String {
        if choice.hasPrefix("core:") {
            if let raw = Int(choice.split(separator: ":").last ?? "0"),
               let t = SessionActivityType(rawValue: Int16(raw)) {
                return t.label
            }
            return SessionActivityType.practice.label
        } else if choice.hasPrefix("custom:") {
            return String(choice.dropFirst("custom:".count))
        }
        return SessionActivityType.practice.label
    }

    private func normalizedCurrentSessionMetaInstrumentLabel() -> String? {
        Theme.InstrumentTint.normalizedLabel(currentInstrumentName())
    }

    private func normalizedCurrentSessionMetaActivityLabel() -> String? {
        Theme.ActivityTint.normalizedLabel(activityDisplayName(for: activityChoice))
    }

    private func normalizedSessionInstrumentLabel(from session: Session) -> String? {
        if let direct = session.value(forKey: "userInstrumentLabel") as? String,
           let normalized = Theme.InstrumentTint.normalizedLabel(direct) {
            return normalized
        }

        if let related = session.value(forKeyPath: "instrument.name") as? String,
           let normalized = Theme.InstrumentTint.normalizedLabel(related) {
            return normalized
        }

        return nil
    }

    private func normalizedSessionActivityLabel(from session: Session) -> String? {
        if let direct = session.value(forKey: "userActivityLabel") as? String,
           let normalized = Theme.ActivityTint.normalizedLabel(direct) {
            return normalized
        }

        if let detail = session.value(forKey: "activityDetail") as? String,
           let normalized = Theme.ActivityTint.normalizedLabel(detail) {
            return normalized
        }

        let rawValue: Int16?
        if let value = session.value(forKey: "activityType") as? Int16 {
            rawValue = value
        } else if let value = session.value(forKey: "activityType") as? NSNumber {
            rawValue = value.int16Value
        } else {
            rawValue = nil
        }

        if let rawValue,
           let activity = SessionActivityType(rawValue: rawValue),
           let normalized = Theme.ActivityTint.normalizedLabel(activity.label) {
            return normalized
        }

        return nil
    }

    private func recomputeSessionMetaTint() {
        let request: NSFetchRequest<Session> = Session.fetchRequest()
        let sessions = (try? viewContext.fetch(request)) ?? []

        let instrumentCounts = Theme.usageCounts(
            labels: sessions.compactMap { normalizedSessionInstrumentLabel(from: $0) }
        )
        let activityCounts = Theme.usageCounts(
            labels: sessions.compactMap { normalizedSessionActivityLabel(from: $0) }
        )
        let threadCounts = Theme.usageCounts(
            labels: sessions.compactMap {
                sanitizeAmbientThreadLabel($0.threadLabel ?? "")
            }
        )
        let tintMode = Theme.TintMode(rawValue: tintModeRawValue) ?? .auto

        cachedSessionMetaTint = Theme.resolvedTint(
            instrument: normalizedCurrentSessionMetaInstrumentLabel(),
            activity: normalizedCurrentSessionMetaActivityLabel(),
            thread: selectedProvisionalThreadLabelForReview,
            tintMode: tintMode,
            instrumentCounts: instrumentCounts,
            activityCounts: activityCounts,
            threadCounts: threadCounts
        )
    }

    private var isTimerSessionInProgress: Bool {
        isRunning || startDate != nil || accumulatedSeconds > 0 || elapsedSeconds > 0
    }

    var selectedProvisionalThreadLabelForReview: String? {
        sanitizeAmbientThreadLabel(provisionalThreadLabel ?? "")
    }

    private var visibleAmbientThreadChips: [String] {
        if isTimerSessionInProgress {
            if let selected = selectedProvisionalThreadLabelForReview {
                return [selected]
            }
            return []
        }

        if let selected = selectedProvisionalThreadLabelForReview {
            return [selected]
        }

        return eligibleAmbientThreadLabels()
    }

    private func toggleProvisionalThread(_ thread: String) {

        // DESELECT
        if provisionalThreadLabel == thread {

            ambientThreadCollapseTarget = thread
            ambientThreadMovementDuration =
                PracticeTimerAmbientThreadUI.deselectReturnDuration
            ambientThreadFloatingThread = thread
            ambientThreadFloatingX = nil
            ambientThreadFloatingY = ambientThreadChipFrames[thread]?.midY
            ambientThreadHideRowSelectedChip = true

            // Restore the full destination row immediately underneath the floating chip.
            // The selected chip is hidden in the row during travel, so there is still
            // only one visible selected chip while the overlay owns the return motion.
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                provisionalThreadLabel = nil
                displayedAmbientThreadChips = visibleAmbientThreadChips
            }

            DispatchQueue.main.async {
                DispatchQueue.main.async {
                    let destinationX = ambientThreadChipFrames[thread]?.midX

                    withAnimation(
                        .easeInOut(duration: PracticeTimerAmbientThreadUI.deselectReturnDuration)
                    ) {
                        ambientThreadFloatingX = destinationX
                    }
                }
            }

            DispatchQueue.main.asyncAfter(
                deadline: .now() + PracticeTimerAmbientThreadUI.deselectReturnDuration
            ) {
                var handoffTransaction = Transaction()
                handoffTransaction.disablesAnimations = true
                withTransaction(handoffTransaction) {
                    ambientThreadHideRowSelectedChip = false
                    ambientThreadFloatingThread = nil
                    ambientThreadFloatingX = nil
                    ambientThreadFloatingY = nil
                }

                // Fade only the sibling chips back in after the return movement settles.
                withAnimation(
                    .easeInOut(duration: PracticeTimerAmbientThreadUI.fadeDuration)
                ) {
                    ambientThreadCollapseTarget = nil
                }
            }

            return
        }

        // SELECT
        ambientThreadCollapseTarget = thread

        DispatchQueue.main.asyncAfter(
            deadline: .now() + PracticeTimerAmbientThreadUI.fadeDuration
        ) {
            ambientThreadMovementDuration =
                PracticeTimerAmbientThreadUI.calmSettleDuration
            provisionalThreadLabel = thread
            displayedAmbientThreadChips = visibleAmbientThreadChips
        }
    }

    private func sanitizeAmbientThreadLabel(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let collapsed = trimmed
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        guard !collapsed.isEmpty else { return nil }

        if collapsed.count <= 32 {
            return collapsed
        }

        let index = collapsed.index(collapsed.startIndex, offsetBy: 32)
        return String(collapsed[..<index])
    }

    private struct AmbientThreadCandidate {
        let label: String
        let totalCount: Int
        let recentCount: Int
        let latestDate: Date
        let score: Double
    }

    private func eligibleAmbientThreadLabels() -> [String] {
        let request: NSFetchRequest<Session> = Session.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        request.fetchLimit = 240
        request.returnsObjectsAsFaults = true

        let sessions = (try? viewContext.fetch(request)) ?? []
        guard !sessions.isEmpty else { return [] }

        let now = Date()
        let recentCutoff = Calendar.current.date(
            byAdding: .day,
            value: -PracticeTimerAmbientThreadUI.recentWindowDays,
            to: now
        ) ?? now.addingTimeInterval(-Double(PracticeTimerAmbientThreadUI.recentWindowDays) * 86_400)

        var displayLabelsByKey: [String: String] = [:]
        var totalCounts: [String: Int] = [:]
        var recentCounts: [String: Int] = [:]
        var latestDates: [String: Date] = [:]

        for session in sessions {
            guard let label = sanitizeAmbientThreadLabel((session.value(forKey: "threadLabel") as? String) ?? "") else { continue }
            let key = label.lowercased()
            displayLabelsByKey[key] = displayLabelsByKey[key] ?? label
            totalCounts[key, default: 0] += 1

            let timestamp = session.timestamp ?? .distantPast
            if timestamp >= recentCutoff {
                recentCounts[key, default: 0] += 1
            }
            if let existing = latestDates[key] {
                if timestamp > existing { latestDates[key] = timestamp }
            } else {
                latestDates[key] = timestamp
            }
        }

        guard !totalCounts.isEmpty else { return [] }
        let totalThreadedItems = totalCounts.values.reduce(0, +)

        let candidates: [AmbientThreadCandidate] = totalCounts.compactMap { key, totalCount in
            guard let label = displayLabelsByKey[key], let latest = latestDates[key] else { return nil }
            let recentCount = recentCounts[key] ?? 0
            let dominance = totalThreadedItems > 0 ? Double(totalCount) / Double(totalThreadedItems) : 0

            let isRepeatedRecentUse = recentCount >= 2
            let isStrongDominantThread = totalCount >= 3 && dominance >= PracticeTimerAmbientThreadUI.strongDominanceShare
            let isClearlyRecurringThread = totalCount >= 3 && recentCount >= 1

            guard isRepeatedRecentUse || isStrongDominantThread || isClearlyRecurringThread else { return nil }

            let recencyWeight: Double = latest >= recentCutoff ? 1.0 : 0.0
            let score = (Double(recentCount) * 3.0) + Double(totalCount) + (dominance * 2.0) + recencyWeight
            return AmbientThreadCandidate(
                label: label,
                totalCount: totalCount,
                recentCount: recentCount,
                latestDate: latest,
                score: score
            )
        }

        return candidates
            .sorted { lhs, rhs in
                if lhs.score != rhs.score { return lhs.score > rhs.score }
                if lhs.latestDate != rhs.latestDate { return lhs.latestDate > rhs.latestDate }
                return lhs.label.localizedCaseInsensitiveCompare(rhs.label) == .orderedAscending
            }
            .prefix(PracticeTimerAmbientThreadUI.maxVisibleChips)
            .map(\.label)
    }

    // MARK: - Apply choices / primary

    func applyChoice(_ choice: String) {
        if choice.hasPrefix("core:") {
            if let raw = Int(choice.split(separator: ":").last ?? "0") {
                activity = SessionActivityType(rawValue: Int16(raw)) ?? .practice
            } else {
                activity = .practice
            }
            activityDetail = ""
        } else if choice.hasPrefix("custom:") {
            let name = String(choice.dropFirst("custom:".count))
            activity = .practice
            activityDetail = name
        }
        persistTimerState()
    }

    private func applyPrimaryActivityRef() {
        let raw = primaryActivityRef.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.hasPrefix("core:") {
            if let v = Int(raw.split(separator: ":").last ?? "0"),
               let t = SessionActivityType(rawValue: Int16(v)) {
                activity = t
                activityDetail = ""
                activityChoice = "core:\(v)"
                return
            }
        } else if raw.hasPrefix("custom:") {
            let name = String(raw.dropFirst("custom:".count))
            if userActivities.contains(where: { ($0.displayName ?? "") == name }) {
                activity = .practice
                activityDetail = name
                activityChoice = "custom:\(name)"
                return
            }
        }
        activity = .practice
        activityDetail = ""
        activityChoice = "core:0"
    }

    func activityChoicesPinned() -> [String] {
        let core: [String] = SessionActivityType.allCases.map { "core:\($0.rawValue)" }
        let customs: [String] = userActivities.compactMap { ua in
            let n = (ua.displayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return n.isEmpty ? nil : "custom:\(n)"
        }

        let primary = normalizedPrimary()
        var result: [String] = []

        if let p = primary { result.append(p) }
        for c in core where !result.contains(c) { result.append(c) }
        for cu in customs where !result.contains(cu) { result.append(cu) }
        return result
    }

    private func normalizedPrimary() -> String? {
        let raw = primaryActivityRef.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.hasPrefix("core:") {
            if let v = Int(raw.split(separator: ":").last ?? "0"),
               SessionActivityType(rawValue: Int16(v)) != nil {
                return "core:\(v)"
            }
            return "core:0"
        } else if raw.hasPrefix("custom:") {
            let name = String(raw.dropFirst("custom:".count))
            if userActivities.contains(where: { ($0.displayName ?? "") == name }) {
                return "custom:\(name)"
            }
            return "core:0"
        } else {
            return "core:0"
        }
    }

    // MARK: - Data fetches

    private func loadUserActivities() {
        do {
            userActivities = try PersistenceController.shared.fetchUserActivities(in: viewContext)
        } catch {
            userActivities = []
        }
    }

    private func fetchInstruments() -> [Instrument] {
        let req: NSFetchRequest<Instrument> = Instrument.fetchRequest()
        req.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        return (try? viewContext.fetch(req)) ?? []
    }

    private func fetchPrimaryInstrumentName() -> String? {
        let req: NSFetchRequest<Profile> = Profile.fetchRequest()
        req.fetchLimit = 1
        if let profile = try? viewContext.fetch(req).first {
            let name = profile.primaryInstrument?.trimmingCharacters(in: .whitespacesAndNewlines)
            return (name?.isEmpty == false) ? name : nil
        }
        return nil
    }

    private func refreshInstrumentSelectionFromStore() {
        let previous = instrument
        instruments = fetchInstruments()

        let candidates = instruments.map {
            TimerInstrumentSelection.Candidate(id: $0.id, name: $0.name ?? "")
        }
        guard let idx = TimerInstrumentSelection.index(
            in: candidates,
            pickedID: TimerInstrumentSelection.pickedID(),
            primaryName: fetchPrimaryInstrumentName(),
            currentID: previous?.id
        ) else {
            instrument = nil
            instrumentIndex = 0
            return
        }

        let selected = instruments[idx]
        instrument = selected
        instrumentIndex = idx

        // The default instrument changed under a list nobody has touched
        // (a new default chosen in Profile, say): show the new instrument's
        // list. A restore after launch (no previous instrument) and a list
        // the person has edited are left alone.
        if let previous, previous.objectID != selected.objectID {
            swapTaskListForCurrentInstrument(onlyIfUntouched: true)
        }
    }

    /// The person chose an instrument for this session.
    func userPickedInstrument(_ picked: Instrument) {
        let changed = instrument?.objectID != picked.objectID
        instrument = picked
        if let idx = instruments.firstIndex(of: picked) { instrumentIndex = idx }
        TimerInstrumentSelection.rememberPick(picked.id)
        if changed { swapTaskListForCurrentInstrument(onlyIfUntouched: false) }
    }

    /// Replace the list with the template for the current instrument and
    /// activity.
    private func swapTaskListForCurrentInstrument(onlyIfUntouched: Bool) {
        if onlyIfUntouched {
            let untouched = TimerInstrumentSelection.listIsUntouchedTemplate(
                lines: taskLines.map { (id: $0.id, text: $0.text, isDone: $0.isDone) },
                autoTexts: autoTaskTexts
            )
            guard untouched else { return }
        }
        taskLines.removeAll()
        autoTaskTexts.removeAll()
        loadPracticeDefaultsIfNeeded()
        persistTasksSnapshot()
        recomputeSessionMetaTint()
    }

    func createAndSelectInstrumentFromPicker(named rawName: String) {
        guard PersistenceController.shared.currentUserID != nil else { return }

        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        guard let ownerProfile = fetchOrCreateProfileForSessionMetaPicker() else { return }

        let existingInstruments = fetchInstruments()
        if let existing = existingInstruments.first(where: {
            ($0.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(name) == .orderedSame
        }) {
            instruments = existingInstruments
            userPickedInstrument(existing)
            newInstrumentNameInPicker = ""
            isAddingNewInstrumentInPicker = false
            showInstrumentSheet = false
            return
        }

        let inst = Instrument(context: viewContext)
        inst.id = UUID()
        inst.name = name
        inst.profile = ownerProfile

        do {
            _ = try PersistenceController.shared.fetchOrCreateUserInstrument(
                named: name,
                mapTo: inst,
                visibleOnProfile: true,
                in: viewContext
            )
            try viewContext.save()
        } catch {
            viewContext.rollback()
            print("PTV instrument picker add failed: \(error)")
            return
        }

        instruments = fetchInstruments()
        if let match = instruments.first(where: {
            ($0.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(name) == .orderedSame
        }) {
            userPickedInstrument(match)
        }

        newInstrumentNameInPicker = ""
        isAddingNewInstrumentInPicker = false
        showInstrumentSheet = false
    }

    @discardableResult
    func createActivityChoiceFromPicker(named rawName: String) -> String? {
        guard PersistenceController.shared.currentUserID != nil else { return nil }

        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }

        do {
            let saved = try PersistenceController.shared.fetchOrCreateUserActivity(
                named: name,
                mapTo: 0,
                in: viewContext
            )
            try viewContext.save()
            loadUserActivities()

            let savedName = (saved.displayName ?? name).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !savedName.isEmpty else { return nil }
            return "custom:\(savedName)"
        } catch {
            viewContext.rollback()
            print("PTV activity picker add failed: \(error)")
            return nil
        }
    }

    private func fetchOrCreateProfileForSessionMetaPicker() -> Profile? {
        guard PersistenceController.shared.currentUserID != nil else { return nil }

        let req: NSFetchRequest<Profile> = Profile.fetchRequest()
        req.fetchLimit = 1

        do {
            if let existing = try viewContext.fetch(req).first {
                if existing.value(forKey: "id") == nil {
                    existing.setValue(UUID(), forKey: "id")
                    try? viewContext.save()
                }
                return existing
            }

            let profile = Profile(context: viewContext)
            profile.setValue(UUID(), forKey: "id")
            profile.name = ""
            profile.primaryInstrument = ""
            profile.defaultPrivacy = false
            try viewContext.save()
            return profile
        } catch {
            viewContext.rollback()
            print("PTV profile load for instrument picker failed: \(error)")
            return nil
        }
    }

    // MARK: - Background-safe timer controls
    func start() {
        UserDefaults.standard.set(true, forKey: sessionActiveKey)
        // Seed a new session ID when starting a fresh session so PostRecordDetailsView can clear its drafts
        let ud = UserDefaults.standard
        if ud.string(forKey: currentSessionIDKey) == nil {
            ud.set(UUID().uuidString, forKey: currentSessionIDKey)
        }
        guard instrument != nil else { return }
        showAddEntryActions = false
        if !isRunning {
            if startDate == nil { startDate = Date() }

            // Persist the actual session start time for PostRecordDetailsView consumers
            let ud = UserDefaults.standard
            let startEpoch = startDate?.timeIntervalSince1970 ?? Date().timeIntervalSince1970
            // Prefer a per-session key when we have a session ID
            if let sid = ud.string(forKey: currentSessionIDKey), !sid.isEmpty {
                let perSessionKey = "PracticeTimer.currentSessionStartTimestamp.\(sid)"
                if ud.object(forKey: perSessionKey) == nil {
                    ud.set(startEpoch, forKey: perSessionKey)
                }
            }
            // Also set a global fallback if not already present (back-compat)
            if ud.object(forKey: "PracticeTimer.currentSessionStartTimestamp") == nil {
                ud.set(startEpoch, forKey: "PracticeTimer.currentSessionStartTimestamp")
            }

            isRunning = true
            practiceStartedSinceReset = true
            persistTimerState()
        }
        startTicker()
        recomputeElapsedForUI()
    }

    private func pause() {
        killDroneAndMetronome()
        guard isRunning else { return }
        let now = Date()
        if let started = startDate {
            let delta = max(0, Int(now.timeIntervalSince(started)))
            accumulatedSeconds += delta
        }
        startDate = nil
        isRunning = false
        persistTimerState()
        stopTicker()
        recomputeElapsedForUI()
    }

    func reset() {
        pause()
        clearPersistedTimer()
        clearPersistedStagedAttachments()
        clearPersistedTasks()
        resetUIOnly()
        videoTitles.removeAll()
        clearTimingIdentity()
    }

    // MARK: - Reset timer: time only, the draft is kept

    /// The per-session start timestamp `finish()` and post-record details read,
    /// scoped to the current timing identity.
    private func perSessionStartTimestampKey(for sid: String) -> String {
        "PracticeTimer.currentSessionStartTimestamp.\(sid)"
    }

    /// Whether a Start has succeeded for the current timing identity: the
    /// persisted evidence behind `hasStartedSinceReset`.
    private func persistedPracticeStartMarkerExists() -> Bool {
        let ud = UserDefaults.standard
        guard let sid = ud.string(forKey: currentSessionIDKey), !sid.isEmpty else { return false }
        return ud.object(forKey: perSessionStartTimestampKey(for: sid)) != nil
    }

    /// Ends the current timing identity: its scoped start timestamp, the global
    /// fallback `finish()` uses, and the session id itself, so the next Start is
    /// a fresh attempt and time that was reset never comes back — in post-record
    /// details, a thought, statistics or a restored timer. Media is keyed by its
    /// own ids, so nothing is re-keyed or deleted here.
    private func clearTimingIdentity() {
        let ud = UserDefaults.standard
        if let sid = ud.string(forKey: currentSessionIDKey), !sid.isEmpty {
            ud.removeObject(forKey: perSessionStartTimestampKey(for: sid))
        }
        ud.removeObject(forKey: "PracticeTimer.currentSessionStartTimestamp")
        ud.removeObject(forKey: currentSessionIDKey)
    }

    /// Reset. With attachments staged the card offers keep or discard; with
    /// none the timer just resets — the time alone never asks. Opening the card
    /// does not stop the timer or change the draft, and Cancel leaves a running
    /// timer running.
    func requestResetTimer() {
        let summary: SessionDiscardSummary = currentDiscardSummary()
        pendingDiscardSummary = summary
        if summary.hasAttachments {
            showResetTimerConfirmation = true
        } else {
            resetTimerOnly()
        }
    }

    /// Stops the timer and clears the time — elapsed, accumulated, both start
    /// dates, any stale finalised duration or review payload — and persists
    /// that immediately. EVERYTHING ELSE IS KEPT: media with titles, durations,
    /// posters, privacy and thumbnail; list text and completion; activity;
    /// instrument; thread; score and viewer state. No journal entry is saved or
    /// deleted, and staging still in progress finishes into the kept draft.
    /// Never calls `reset()`, `resetUIOnly()` or `resetTasksForNewSessionContext()`.
    func resetTimerOnly() {
        pause()                       // stops the ticker and practice audio
        isRunning = false
        startDate = nil
        accumulatedSeconds = 0
        elapsedSeconds = 0
        finalizedDuration = 0
        finalizedStartDate = nil
        reviewPrefill = []
        practiceStartedSinceReset = false
        clearTimingIdentity()
        // The next Start is a fresh attempt, so its score bookkeeping starts over.
        usedScoreIDsThisSession.removeAll()
        clearMeaningfulScorePageTracking()
        persistTimerState()
    }

    // MARK: - C-84 Discard draft: the one explicit, confirmed whole-draft discard

    func currentDiscardSummary() -> SessionDiscardSummary {
        SessionDiscardSummary(
            recordings: stagedAudio.count,
            videos: stagedVideos.count,
            photos: stagedImages.count,
            sketches: stagedSketches.count,
            hasTasks: SessionDiscardSummary.memberTaskContent(taskLines, autoTexts: autoTaskTexts)
        )
    }

    var hasDiscardableSessionContent: Bool { currentDiscardSummary().needsConfirmation }

    /// C-84 — whole-session staged data is removed ONLY after a successful Save
    /// or HERE, after an explicit confirmed discard. It is complete, so the
    /// reconciliation cannot resurrect anything — refs no longer in memory
    /// (a stale id list) go too.
    func discardSessionCompletely() {
        stopAttachmentPlayback()
        let ids: [UUID] = stagedAudio.map { $0.id } + stagedImages.map { $0.id } + stagedVideos.map { $0.id } + stagedSketches.map { $0.id }
        StagingStore.removeMany(ids: ids)
        clearAllStagingStoreRefs()
        purgeStagedTempFiles()
        removeAllSessionTempSurrogates()
        reset()
        stagedAudio.removeAll()
        audioTitles.removeAll()
        audioAutoTitles.removeAll()
        audioDurations.removeAll()
        stagedImages.removeAll()
        clearStagedSketches()
        stagedVideos.removeAll()
        videoThumbnails.removeAll()
        videoTitles.removeAll()
        selectedThumbnailID = nil
        reviewPrefill = []
        resetTasksForNewSessionContext()
        let d = UserDefaults.standard
        d.set(false, forKey: ephemeralMediaFlagKey)
        d.set(false, forKey: sessionDiscardedKey)
        d.set(true, forKey: sessionActiveKey)
        persistStagedAttachments()
    }

    private func finish() {
        let finishTappedAt = Date()
        let total = trueElapsedSeconds()

        // Resolve true start time in order: in-memory startDate, per-session key, global fallback
        let ud = UserDefaults.standard
        var resolvedStart: Date? = startDate

        if resolvedStart == nil {
            if let sid = ud.string(forKey: currentSessionIDKey), !sid.isEmpty {
                let perSessionKey = "PracticeTimer.currentSessionStartTimestamp.\(sid)"
                if ud.object(forKey: perSessionKey) != nil {
                    let epoch = ud.double(forKey: perSessionKey)
                    if epoch > 0 { resolvedStart = Date(timeIntervalSince1970: epoch) }
                }
            }
        }

        if resolvedStart == nil {
            if ud.object(forKey: "PracticeTimer.currentSessionStartTimestamp") != nil {
                let epoch = ud.double(forKey: "PracticeTimer.currentSessionStartTimestamp")
                if epoch > 0 { resolvedStart = Date(timeIntervalSince1970: epoch) }
            }
        }

        // If the timer was never started, treat "Finish" time as the start time for PRDV display.
        if startDate == nil && total == 0 {
            resolvedStart = finishTappedAt
        }

        // Every review has a timing identity, Start tapped or not: the review's
        // draft (notes, sharing, Thread) is kept and dropped by it (C-246).
        if (ud.string(forKey: currentSessionIDKey) ?? "").isEmpty {
            ud.set(UUID().uuidString, forKey: currentSessionIDKey)
        }

        finalizedStartDate = resolvedStart
        finalizedDuration = total
        pause()
        persistTasksSnapshot()
        didSaveFromReview = false
        // C-84 — the hand-off: staged video bytes are read here, once.
        reviewPrefill = makeReviewPrefill()
        showReviewSheet = true
    }

    // MARK: - UI ticker
    private func startTicker() {
        stopTicker()
        ticker = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { _ in
                recomputeElapsedForUI()
            }
    }

    private func stopTicker() {
        ticker?.cancel()
        ticker = nil
    }

    private func recomputeElapsedForUI() {
        elapsedSeconds = trueElapsedSeconds()
    }

    // MARK: - Elapsed calculation (truth)
    private func trueElapsedSeconds() -> Int {
        let base = accumulatedSeconds
        if isRunning, let started = startDate {
            let now = Date()
            let delta = max(0, Int(now.timeIntervalSince(started)))
            return base + delta
        } else {
            return base
        }
    }

    private func secondsForResolvedRange() -> Int {
        let req: NSFetchRequest<Session> = Session.fetchRequest()
        let sessions = (try? viewContext.fetch(req)) ?? []

        switch resolvedMeViewRange {

        case .total:
            return sessions.reduce(0) { partial, session in
                partial + Int(session.durationSeconds)
            }

        case .week, .month, .year:
            let bounds = StatsHelper.dateBounds(
                for: resolvedMeViewRange,
                now: Date(),
                cal: Calendar.current
            )

            guard let start = bounds.start, let end = bounds.end else {
                return 0
            }

            return sessions
                .filter {
                    guard let timestamp = $0.timestamp else { return false }
                    return timestamp >= start && timestamp < end
                }
                .reduce(0) { partial, session in
                    partial + Int(session.durationSeconds)
                }
        }
    }
    private func formattedWeeklyDuration(_ seconds: Int) -> String {
        if let short = StatsHelper.underOneMinute(seconds) { return short }
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60

        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }

    private func formattedElapsed(_ secs: Int) -> String {
        let h = secs / 3600, m = (secs % 3600) / 60, s = secs % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s)
                      : String(format: "%02d:%02d", m, s)
    }

    private func formattedAutoTitle(from date: Date) -> String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = "yyyyLLLdd_HH:mm"
        let s = df.string(from: date)
        return s.lowercased()
    }

    private func formattedClipDuration(_ secs: Int) -> String {
        let m = secs / 60
        let s = secs % 60
        return String(format: "%d:%02d", m, s)
    }

    // MARK: - Persistence (UserDefaults)
    private enum TimerDefaultsKey: String {
        case startedAtEpoch = "PracticeTimer.startedAtEpoch"
        case accumulated = "PracticeTimer.accumulated"
        case isRunning = "PracticeTimer.isRunning"
        case activityRaw = "PracticeTimer.activityRaw"
        case activityDetail = "PracticeTimer.activityDetail"

        case stagedAudioIDs = "PracticeTimer.stagedAudioIDs"
        case stagedVideoIDs = "PracticeTimer.stagedVideoIDs"
        case stagedImageIDs = "PracticeTimer.stagedImageIDs"
        case stagedSketchIDs = "PracticeTimer.stagedSketchIDs"
        case sketchTitles = "PracticeTimer.sketchTitles"
        case videoTitles = "PracticeTimer.videoTitles"
        // Commented out to move audio metadata persistence to StagingStore
        // case audioTitles = "PracticeTimer.audioTitles"
        // case audioAutoTitles = "PracticeTimer.audioAutoTitles"
        // case audioDurations = "PracticeTimer.audioDurations"
        case selectedThumbnailID = "PracticeTimer.selectedThumbnailID"

        case taskLines = "PracticeTimer.taskLines"
        case autoTaskTexts = "PracticeTimer.autoTaskTexts"
        case showTasksPad = "PracticeTimer.showTasksPad"
    }

    private func hydrateTimerFromStorage() {
        let d = UserDefaults.standard
        let started = d.double(forKey: TimerDefaultsKey.startedAtEpoch.rawValue)
        startDate = started > 0 ? Date(timeIntervalSince1970: started) : nil
        accumulatedSeconds = d.integer(forKey: TimerDefaultsKey.accumulated.rawValue)
        isRunning = d.bool(forKey: TimerDefaultsKey.isRunning.rawValue)
        practiceStartedSinceReset = persistedPracticeStartMarkerExists()
        let raw = Int16(d.integer(forKey: TimerDefaultsKey.activityRaw.rawValue))
        activity = SessionActivityType(rawValue: raw) ?? .practice
        activityDetail = d.string(forKey: TimerDefaultsKey.activityDetail.rawValue) ?? ""
        syncActivityChoiceFromState()

        // Restore staged attachments by IDs via StagingStore (no raw bytes in defaults)
        let audioIDStrings = d.array(forKey: TimerDefaultsKey.stagedAudioIDs.rawValue) as? [String] ?? []
        let videoIDStrings = d.array(forKey: TimerDefaultsKey.stagedVideoIDs.rawValue) as? [String] ?? []
        let imageIDStrings = d.array(forKey: TimerDefaultsKey.stagedImageIDs.rawValue) as? [String] ?? []
        let audioIDs = audioIDStrings.compactMap(UUID.init)
        let videoIDs = videoIDStrings.compactMap(UUID.init)
        let imageIDs = imageIDStrings.compactMap(UUID.init)
        let restoreStarted = Date()
        let refs = StagingStore.list()
        var rebuiltAudio: [StagedAttachment] = []
        var rebuiltVideo: [TimerStagedVideo] = []
        var rebuiltImages: [StagedAttachment] = []
        var rebuiltThumbs: [UUID: UIImage] = [:]

        func loadData(for id: UUID) -> (Data, StagedAttachmentRef.Kind)? {
            guard let ref = refs.first(where: { $0.id == id }) else { return nil }
            let url = StagingStore.absoluteURL(for: ref)
            if let data = try? Data(contentsOf: url) { return (data, ref.kind) }
            return nil
        }

        for id in audioIDs {
            if let (data, kind) = loadData(for: id), kind == .audio {
                rebuiltAudio.append(StagedAttachment(id: id, data: data, kind: .audio))
            }
        }
        for id in videoIDs {
            // C-84 / P3 — a staged video is restored BY FILE: no bytes read, no
            // frame decoded. The thumbnail is the poster saved at staging.
            guard let ref = refs.first(where: { $0.id == id }), ref.kind == .video else { continue }
            let url = StagingStore.absoluteURL(for: ref)
            guard FileManager.default.fileExists(atPath: url.path) else { continue }
            rebuiltVideo.append(TimerStagedVideo(id: id, fileURL: url))
            if let poster = ref.posterPath,
               let thumb = UIImage(contentsOfFile: StagingStore.absoluteURL(forRelative: poster).path) {
                rebuiltThumbs[id] = thumb
            }
        }
        for id in imageIDs {
            if let (data, kind) = loadData(for: id), kind == .image {
                rebuiltImages.append(StagedAttachment(id: id, data: data, kind: .image))
            }
        }
        self.stagedAudio = rebuiltAudio
        self.stagedVideos = rebuiltVideo
        self.stagedImages = rebuiltImages
        let sketchIDs = (d.array(forKey: TimerDefaultsKey.stagedSketchIDs.rawValue) as? [String] ?? []).compactMap(UUID.init)
        var rebuiltSketches: [StagedAttachment] = []
        for id in sketchIDs {
            if let (data, kind) = loadData(for: id), kind == .sketch {
                rebuiltSketches.append(StagedAttachment(id: id, data: data, kind: .pdf))
            }
        }
        self.stagedSketches = rebuiltSketches
        self.sketchTitles = Self.persistedSketchTitles(d)
        self.videoThumbnails = rebuiltThumbs
        PracticeTimerDiagnostics.notice("Practice Timer restore • videos=\(rebuiltVideo.count) • audio=\(rebuiltAudio.count) • images=\(rebuiltImages.count) • ms=\(Int(Date().timeIntervalSince(restoreStarted) * 1000)) • headroomMB=\(PracticeTimerDiagnostics.headroomMB())")
        if rebuiltAudio.isEmpty && rebuiltVideo.isEmpty && rebuiltImages.isEmpty {
            self.selectedThumbnailID = nil
        }

        // Pull audio metadata from StagingStore (source of truth)
        do { try StagingStore.bootstrap() } catch { /* ignore */ }
        let refsList = StagingStore.list()
        for att in self.stagedAudio {
            if let ref = refsList.first(where: { $0.id == att.id }) {
                // Always keep auto title for fallback display
                if let auto = ref.audioAutoTitle, !auto.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty {
                    self.audioAutoTitles[att.id] = auto
                }
                // Prefer a non-empty user display title from store; otherwise keep existing in-memory title; finally fall back to auto
                let existingTitle = (self.audioTitles[att.id] ?? "").trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
                let storeTitle = (ref.audioDisplayTitle ?? "").trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
                if !storeTitle.isEmpty {
                    self.audioTitles[att.id] = storeTitle
                } else if existingTitle.isEmpty {
                    // Only if we truly have no user title, fall back to auto
                    if let auto = self.audioAutoTitles[att.id], !auto.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty {
                        self.audioTitles[att.id] = auto
                    }
                }
                if let d = ref.duration, d.isFinite { self.audioDurations[att.id] = max(0, Int(d.rounded())) }
            }
            // C-84 / P3 — no decode on restore: the duration comes from the stored
            // ref; if it is absent, none is shown.
            #if DEBUG
            let tDebug = self.audioTitles[att.id] ?? ""
            let aDebug = self.audioAutoTitles[att.id] ?? ""
            print("[PracticeTimer] hydrate audio id=\(att.id) title=\(tDebug) auto=\(aDebug) dur=\(self.audioDurations[att.id] ?? -1)")
            #endif
        }

        // Restore task pad contents
        if let taskData = d.data(forKey: TimerDefaultsKey.taskLines.rawValue),
           let decoded = try? JSONDecoder().decode([SerializedTaskLine].self, from: taskData) {
            self.taskLines = decoded.map { TaskLine(text: $0.text, isDone: ($0.type == .task ? $0.isDone : false), type: $0.type) }
            // Rebuild stable IDs by mapping original ids to new TaskLine ids in autoTaskTexts
            var remappedAuto: [UUID:String] = [:]
            if let autoData = d.data(forKey: TimerDefaultsKey.autoTaskTexts.rawValue),
               let decodedAuto = try? JSONDecoder().decode([UUID:String].self, from: autoData) {
                for (index, ser) in decoded.enumerated() where self.taskLines.indices.contains(index) {
                    let newID = self.taskLines[index].id
                    remappedAuto[newID] = decodedAuto[ser.id]
                }
            }
            self.autoTaskTexts = remappedAuto
        }
        self.showTasksPad = d.bool(forKey: TimerDefaultsKey.showTasksPad.rawValue)
    }

    private func persistTimerState() {
        let d = UserDefaults.standard
        d.set(startDate?.timeIntervalSince1970 ?? 0, forKey: TimerDefaultsKey.startedAtEpoch.rawValue)
        d.set(accumulatedSeconds, forKey: TimerDefaultsKey.accumulated.rawValue)
        d.set(isRunning, forKey: TimerDefaultsKey.isRunning.rawValue)
        d.set(Int(activity.rawValue), forKey: TimerDefaultsKey.activityRaw.rawValue)
        d.set(activityDetail, forKey: TimerDefaultsKey.activityDetail.rawValue)
    }

    private func persistTimerSnapshot() {
        persistTimerState()
        persistStagedAttachments()
        persistTasksSnapshot()
    }

    // Small safe persist wrapper for timer snapshot
    private func persistTimerSnapshotSafely(context: String) {
        persistTimerSnapshot()
        // Best-effort sync and log if it fails or if the system warns about large writes elsewhere
        let ok = UserDefaults.standard.synchronize()
        if !ok {
            print("[PracticeTimer] UserDefaults synchronize returned false during \(context)")
        }
    }

    func clearPersistedTimer() {
        let d = UserDefaults.standard
        d.removeObject(forKey: TimerDefaultsKey.startedAtEpoch.rawValue)
        d.removeObject(forKey: TimerDefaultsKey.accumulated.rawValue)
        d.removeObject(forKey: TimerDefaultsKey.isRunning.rawValue)
        d.removeObject(forKey: TimerDefaultsKey.activityRaw.rawValue)
        d.removeObject(forKey: TimerDefaultsKey.activityDetail.rawValue)
        // The session is over: the next one starts on the default instrument.
        TimerInstrumentSelection.forgetPick(in: d)
    }

    func resetUIOnly() {
        isRunning = false
        startDate = nil
        accumulatedSeconds = 0
        elapsedSeconds = 0
        practiceStartedSinceReset = false
        usedScoreIDsThisSession.removeAll()
        clearMeaningfulScorePageTracking()
        showAddEntryActions = false
        provisionalThreadLabel = nil
        activity = .practice
        activityDetail = ""
        activityChoice = "core:0"
        refreshInstrumentSelectionFromStore()
    }

    private func syncActivityChoiceFromState() {
        if activityDetail.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty {
            activityChoice = "core:\(activity.rawValue)"
        } else {
            activityChoice = "custom:\(activityDetail)"
        }
    }

    // MARK: - Persist task pad contents
    private struct SerializedTaskLine: Codable {
        let id: UUID
        let text: String
        let isDone: Bool
        let type: TaskLineType

        init(id: UUID, text: String, isDone: Bool, type: TaskLineType = .task) {
            self.id = id
            self.text = text
            self.isDone = isDone
            self.type = type
        }

        private enum CodingKeys: String, CodingKey {
            case id
            case text
            case isDone
            case type
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            id = try container.decode(UUID.self, forKey: .id)
            text = try container.decode(String.self, forKey: .text)
            isDone = try container.decode(Bool.self, forKey: .isDone)
            type = try container.decodeIfPresent(TaskLineType.self, forKey: .type) ?? .task
        }
    }

    func persistTasksSnapshot() {
        let d = UserDefaults.standard
        let encoder = JSONEncoder()
        let payload: [SerializedTaskLine] = taskLines.map { SerializedTaskLine(id: $0.id, text: $0.text, isDone: ($0.type == .task ? $0.isDone : false), type: $0.type) }
        if let data = try? encoder.encode(payload) {
            d.set(data, forKey: TimerDefaultsKey.taskLines.rawValue)
        }
        if let auto = try? encoder.encode(autoTaskTexts) {
            d.set(auto, forKey: TimerDefaultsKey.autoTaskTexts.rawValue)
        }
        d.set(showTasksPad, forKey: TimerDefaultsKey.showTasksPad.rawValue)
    }

    func clearPersistedTasks() {
        let d = UserDefaults.standard
        d.removeObject(forKey: TimerDefaultsKey.taskLines.rawValue)
        d.removeObject(forKey: TimerDefaultsKey.autoTaskTexts.rawValue)
        d.removeObject(forKey: TimerDefaultsKey.showTasksPad.rawValue)
    }

    // Best-effort purge for surrogate temp files created for staged items
    private func purgeStagedTempFiles() {
        let fm = FileManager.default
        // Purge audio surrogates
        for att in stagedAudio {
            let ext = "m4a"
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(att.id.uuidString)
                .appendingPathExtension(ext)
            try? fm.removeItem(at: url)
        }
        // Purge image surrogates
        for att in stagedImages {
            let ext = "jpg"
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(att.id.uuidString)
                .appendingPathExtension(ext)
            try? fm.removeItem(at: url)
        }
        // Purge video surrogates — C-85: under the truthful extension, and any
        // legacy `.mov` copy.
        for att in stagedVideos {
            try? fm.removeItem(at: videoSurrogateURL(for: att))
            try? fm.removeItem(at: FileManager.default.temporaryDirectory
                .appendingPathComponent(att.id.uuidString).appendingPathExtension("mov"))
        }
        // Clear cached video thumbnails when purging staged items
        videoThumbnails.removeAll()
    }

    // Broad cleanup for any UUID-named temp surrogates created during a live session
    private func removeAllSessionTempSurrogates() {
        let fm = FileManager.default
        let tmp = FileManager.default.temporaryDirectory
        guard let items = try? fm.contentsOfDirectory(at: tmp, includingPropertiesForKeys: nil) else { return }
        // Match files like <UUID>.mov, <UUID>.m4a, <UUID>.jpg, <UUID>_poster.jpg
        let pattern = "^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}(_poster)?\\.(mov|mp4|m4a|jpg)$"
        let uuidRegex = try? NSRegularExpression(pattern: pattern)
        var removed = 0
        for url in items {
            let name = url.lastPathComponent
            let range = NSRange(location: 0, length: name.utf16.count)
            if let re = uuidRegex, re.firstMatch(in: name, options: [], range: range) != nil {
                if (try? fm.removeItem(at: url)) != nil { removed += 1 }
            }
        }
        #if DEBUG
        if removed > 0 { print("[PracticeTimer] removeAllSessionTempSurrogates — removed temp files: \(removed)") }
        #endif
    }
    
    private var totalStagedBytesImagesAudio: Int {
        let imgs = stagedImages.reduce(0) { $0 + $1.data.count }
        let auds = stagedAudio.reduce(0) { $0 + $1.data.count }
        return imgs + auds
    }
    private var totalStagedBytesVideo: Int {
        // C-84 — a file-backed video is sized by its file, never loaded to count it.
        stagedVideos.reduce(0) { total, video in
            total + ((try? video.fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
    }
    private var stagedSizeWarning: String? {
        let nonVideoLimit = 100 * 1024 * 1024 // 100 MB (existing behavior)
        let videoLimit = 500 * 1024 * 1024     // 500 MB for videos
        var warnings: [String] = []
        if totalStagedBytesImagesAudio > nonVideoLimit {
            warnings.append("Large staging size for images/audio (~\(totalStagedBytesImagesAudio / (1024*1024)) MB). Consider saving or removing some items.")
        }
        if totalStagedBytesVideo > videoLimit {
            warnings.append("Large video staging size (~\(totalStagedBytesVideo / (1024*1024)) MB). Consider trimming or removing some items.")
        }
        return warnings.isEmpty ? nil : warnings.joined(separator: "\n")
    }

    // MARK: - Persist staged attachments (unsaved session resilience)
    /*
    private struct SerializedAttachment: Codable {
        let id: UUID
        let data: Data
    }
    */
    // Removed SerializedAttachment struct as it's no longer used

    // -- Added per instructions: prune audio metadata to staged IDs --
    private func pruneAudioMetadataToStaged() {
        let valid = Set(stagedAudio.map { $0.id })
        audioTitles = audioTitles.filter { valid.contains($0.key) }
        audioAutoTitles = audioAutoTitles.filter { valid.contains($0.key) }
        audioDurations = audioDurations.filter { valid.contains($0.key) }
    }

    func persistStagedAttachments() {
        pruneAudioMetadataToStaged()
        
        let validAudioIDs = Set(stagedAudio.map { $0.id })
        #if DEBUG
        print("[PracticeTimer] persistStagedAttachments ids=\(validAudioIDs.map{ $0.uuidString })")
        #endif
        
        // Coalesce empty titles to auto-titles to preserve intended fallback
        for id in validAudioIDs {
            #if DEBUG
            let dur = audioDurations[id].map { Double($0) }
            print("[PracticeTimer] persist id=\(id) focused=\(focusedAudioTitleID == id) buffer=\(audioTitleEditingBuffer[id] ?? "") title=\((audioTitles[id] ?? "").trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)) auto=\(audioAutoTitles[id] ?? "") dur=\(String(describing: dur))")
            #endif

            let current = (audioTitles[id] ?? "").trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            if current.isEmpty, let auto = audioAutoTitles[id] {
                audioTitles[id] = auto
            }
        }
        
        let d = UserDefaults.standard
        // Persist arrays of IDs instead of raw Data blobs
        let audioIDs = stagedAudio.map { $0.id.uuidString }
        let videoIDs = stagedVideos.map { $0.id.uuidString }
        let imageIDs = stagedImages.map { $0.id.uuidString }
        // Persist staged video titles (metadata only; no auto titles)
        let validVideoIDs = Set(stagedVideos.map { $0.id })
        videoTitles = videoTitles.filter { validVideoIDs.contains($0.key) }
        let videoTitlesStringKeyed: [String: String] = Dictionary(uniqueKeysWithValues: videoTitles.map { ($0.key.uuidString, $0.value) })
        if let encodedVideoTitles = try? JSONEncoder().encode(videoTitlesStringKeyed) {
            d.set(encodedVideoTitles, forKey: TimerDefaultsKey.videoTitles.rawValue)
        } else {
            d.removeObject(forKey: TimerDefaultsKey.videoTitles.rawValue)
        }
        d.set(audioIDs, forKey: TimerDefaultsKey.stagedAudioIDs.rawValue)
        d.set(videoIDs, forKey: TimerDefaultsKey.stagedVideoIDs.rawValue)
        d.set(imageIDs, forKey: TimerDefaultsKey.stagedImageIDs.rawValue)
        let validSketchIDs = Set(stagedSketches.map { $0.id })
        sketchTitles = sketchTitles.filter { validSketchIDs.contains($0.key) }
        d.set(stagedSketches.map { $0.id.uuidString }, forKey: TimerDefaultsKey.stagedSketchIDs.rawValue)
        d.set(Dictionary(uniqueKeysWithValues: sketchTitles.map { ($0.key.uuidString, $0.value) }),
              forKey: TimerDefaultsKey.sketchTitles.rawValue)
        // Persist audio metadata to StagingStore, not UserDefaults
        // Edited per instructions below:
        for id in validAudioIDs {
            let dur = audioDurations[id].map { Double($0) }
            let auto = audioAutoTitles[id]
            let inMemoryTitle = (audioTitles[id] ?? "").trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            // If this id is currently focused and has a buffer, prefer the buffered non-empty value; but never push an empty string
            if let fid = focusedAudioTitleID, fid == id, let buffer = audioTitleEditingBuffer[id] {
                let trimmed = buffer.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
                if trimmed.isEmpty {
                    // Do not clear a previously saved user title; only update auto/duration
                    StagingStore.updateAudioMetadata(id: id, title: nil, autoTitle: auto, duration: dur)
                } else {
                    StagingStore.updateAudioMetadata(id: id, title: trimmed, autoTitle: auto, duration: dur)
                }
            } else {
                // Outside of focus, only write a title if it is non-empty; otherwise pass nil so store keeps existing display title
                StagingStore.updateAudioMetadata(id: id, title: inMemoryTitle.isEmpty ? nil : inMemoryTitle, autoTitle: auto, duration: dur)
            }
        }
        // Commented out: removed writing large audio metadata dicts to UserDefaults
        /*
        if let titles = try? JSONEncoder().encode(audioTitles) {
            d.set(titles, forKey: TimerDefaultsKey.audioTitles.rawValue)
        }
        if let autos = try? JSONEncoder().encode(audioAutoTitles) {
            d.set(autos, forKey: TimerDefaultsKey.audioAutoTitles.rawValue)
        }
        if let durs = try? JSONEncoder().encode(audioDurations) {
            d.set(durs, forKey: TimerDefaultsKey.audioDurations.rawValue)
        }
        */
        d.set(selectedThumbnailID?.uuidString, forKey: TimerDefaultsKey.selectedThumbnailID.rawValue)
    }

    /// Brings the Timer's staged attachments back in line with the staging
    /// store when they differ: on appearing and on returning to the app.
    /// A method of its own, not written out in `body`'s closures, where it
    /// was twice: Xcode 27 could not type-check `body` with it there.
    private func reconcileWithStagingStore() {
        do { try StagingStore.bootstrap() } catch { /* ignore */ }
        let storeRefs: [StagedAttachmentRef] = StagingStore.list()
        func storeIDs(_ kind: StagedAttachmentRef.Kind) -> Set<UUID> {
            Set(storeRefs.filter { $0.kind == kind }.map { $0.id })
        }
        let storeHas = !storeRefs.isEmpty
        let localEmpty = stagedAudio.isEmpty && stagedImages.isEmpty && stagedVideos.isEmpty && stagedSketches.isEmpty
        let audioDiffer = Set(stagedAudio.map { $0.id }) != storeIDs(.audio)
        let videoDiffer = Set(stagedVideos.map { $0.id }) != storeIDs(.video)
        let imageDiffer = Set(stagedImages.map { $0.id }) != storeIDs(.image)
        let sketchDiffer = Set(stagedSketches.map { $0.id }) != storeIDs(.sketch)
        let idsDiffer = audioDiffer || videoDiffer || imageDiffer || sketchDiffer
        if (localEmpty && storeHas) || idsDiffer {
            mirrorFromStagingStore()
        }
    }

    private func mirrorFromStagingStore() {
        // Read lightweight refs from the staging store and populate local staged arrays (non-destructive to other state)
        let refs = StagingStore.list()
        var images: [StagedAttachment] = []
        var audios: [StagedAttachment] = []
        var videos: [TimerStagedVideo] = []
        var sketches: [StagedAttachment] = []
        var thumbs: [UUID: UIImage] = [:]

        for ref in refs {
            let abs = StagingStore.absoluteURL(for: ref)
            if ref.kind == .video {
                // C-84 / P3 — BY FILE: no bytes read, no frame decoded; the
                // thumbnail is the poster saved at staging.
                guard FileManager.default.fileExists(atPath: abs.path) else { continue }
                videos.append(TimerStagedVideo(id: ref.id, fileURL: abs))
                if let posterRel = ref.posterPath,
                   let ui = UIImage(contentsOfFile: StagingStore.absoluteURL(forRelative: posterRel).path) {
                    thumbs[ref.id] = ui
                }
                continue
            }
            if let data = try? Data(contentsOf: abs) {
                switch ref.kind {
                case .image:
                    images.append(StagedAttachment(id: ref.id, data: data, kind: .image))
                case .audio:
                    audios.append(StagedAttachment(id: ref.id, data: data, kind: .audio))
                case .sketch:
                    sketches.append(StagedAttachment(id: ref.id, data: data, kind: .pdf))
                case .video:
                    break
                }
            }
        }
        
        // Ensure a stable auto-title exists for each audio item using its createdAt if missing
        for ref in refs where ref.kind == .audio {
            let id = ref.id
            if self.audioAutoTitles[id] == nil {
                self.audioAutoTitles[id] = formattedAutoTitle(from: ref.createdAt)
            }
        }

        // Non-destructive merge of audio metadata from StagingStore
        let refsList = StagingStore.list()
        var newTitles: [UUID:String] = self.audioTitles
        var newAutos: [UUID:String] = self.audioAutoTitles
        var newDurs: [UUID:Int] = self.audioDurations
        for a in audios {
            if let ref = refsList.first(where: { $0.id == a.id }) {
                if let auto = ref.audioAutoTitle { newAutos[a.id] = auto }
                let currentTitle = (newTitles[a.id] ?? "").trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
                let storeTitle = (ref.audioDisplayTitle ?? "").trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
                // Prefer persisted user display title; if none, keep current in-memory; only then fall back to auto
                if !storeTitle.isEmpty {
                    newTitles[a.id] = storeTitle
                } else if currentTitle.isEmpty, let auto = newAutos[a.id], !auto.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty {
                    newTitles[a.id] = auto
                }
                if let d = ref.duration, d.isFinite { newDurs[a.id] = max(0, Int(d.rounded())) }
            }
            // C-84 / P3 — no decode on restore: the duration comes from the stored ref.
            // Non-destructive coalescing: only fall back to auto if title truly absent
            let currentTitle = (newTitles[a.id] ?? "").trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            if currentTitle.isEmpty, let auto = newAutos[a.id], !auto.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty {
                newTitles[a.id] = auto
            }
        }
        self.audioTitles = newTitles
        self.audioAutoTitles = newAutos
        self.audioDurations = newDurs

        #if DEBUG
        print("[PracticeTimer] mirrorFromStagingStore titles=\(self.audioTitles.map { $0.key.uuidString + ":" + $0.value })")
        #endif

        // Update local state
        self.stagedImages = images
        self.stagedAudio = audios
        self.stagedVideos = videos
        self.stagedSketches = sketches
        self.sketchTitles = Self.persistedSketchTitles(UserDefaults.standard)
        self.videoThumbnails = thumbs
        // Preserve existing selectedThumbnailID if still present; otherwise clear.
// NOTE: No auto-favourite. Thumbnail is only set via explicit user intent (⭐).
if let sel = self.selectedThumbnailID, images.contains(where: { $0.id == sel }) {
    // Keep selection only if it still points at a non-private attachment.
    if let img = images.first(where: { $0.id == sel }) {
        let u = surrogateURL(for: img)
        if AttachmentPrivacy.isPrivate(id: sel, url: u) {
            self.selectedThumbnailID = nil
        } else {
            self.selectedThumbnailID = sel
        }
    } else {
        self.selectedThumbnailID = nil
    }
} else {
    self.selectedThumbnailID = nil
}
        // Prune audio metadata to mirrored staged audio IDs to avoid losing titles on resume
        let validAudioIDs = Set(audios.map { $0.id })
        self.audioTitles = self.audioTitles.filter { validAudioIDs.contains($0.key) }
        self.audioAutoTitles = self.audioAutoTitles.filter { validAudioIDs.contains($0.key) }
        self.audioDurations = self.audioDurations.filter { validAudioIDs.contains($0.key) }
        // Removed the loop that forcibly coalesced empty titles to auto here, per instructions

        // Persist snapshot so timer resume remains consistent
        persistStagedAttachments()
    }

    func clearPersistedStagedAttachments() {
        let d = UserDefaults.standard
        d.removeObject(forKey: TimerDefaultsKey.stagedAudioIDs.rawValue)
        d.removeObject(forKey: TimerDefaultsKey.stagedVideoIDs.rawValue)
        d.removeObject(forKey: TimerDefaultsKey.stagedImageIDs.rawValue)
        d.removeObject(forKey: TimerDefaultsKey.stagedSketchIDs.rawValue)
        d.removeObject(forKey: TimerDefaultsKey.sketchTitles.rawValue)
        d.removeObject(forKey: TimerDefaultsKey.videoTitles.rawValue)
        // Commented out removing audio metadata from UserDefaults since persistence moved to StagingStore
        /*
        d.removeObject(forKey: TimerDefaultsKey.audioTitles.rawValue)
        d.removeObject(forKey: TimerDefaultsKey.audioAutoTitles.rawValue)
        d.removeObject(forKey: TimerDefaultsKey.audioDurations.rawValue)
        */
        d.removeObject(forKey: TimerDefaultsKey.selectedThumbnailID.rawValue)
    }

    // Remove ALL staged refs and files from the StagingStore (session discard)
    private func clearAllStagingStoreRefs() {
        let refs = StagingStore.list()
        for ref in refs { StagingStore.remove(ref) }
    }

    // MARK: - Audio attachment helpers

    func stageAudioURL(_ url: URL) async {
        do {
            let data = try Data(contentsOf: url)
            // Clean up original file to avoid duplicates taking space
            try? FileManager.default.removeItem(at: url)
            let id = UUID()

            // Auto-generate the title from the staging time.
            //
            // C-18: this previously preferred the file's creation date, but the read
            // happened *after* the file was deleted just above, so it always failed
            // and the fallback below is what has always run. Removing the dead branch
            // changes no behaviour.
            //
            // C-8: it was also the app's only use of a file-timestamp required-reason
            // API, so removing it keeps that category out of the privacy manifest
            // rather than obliging us to justify a read that never worked.
            let title = formattedAutoTitle(from: Date())
            audioAutoTitles[id] = title
            audioTitles[id] = title
            #if DEBUG
            print("[PracticeTimer] stageAudioURL: seeded titles id=\(id) auto=\(title)")
            #endif

            // Compute duration from audio data
            var durationSeconds: Int = 0
            if let player = try? AVAudioPlayer(data: data) {
                durationSeconds = max(0, Int(player.duration.rounded()))
            }
            audioDurations[id] = durationSeconds

            let shouldRevealAttachmentsAfterStaging = !hasAttachments
            stagedAudio.append(StagedAttachment(id: id, data: data, kind: .audio))
            pendingStagingOps.insert(id)
            defer { pendingStagingOps.remove(id) }
            if shouldRevealAttachmentsAfterStaging {
                isAttachmentsVisible = true
            }
            if UserDefaults.standard.bool(forKey: ephemeralMediaFlagKey) == false {
                UserDefaults.standard.set(true, forKey: ephemeralMediaFlagKey)
            }
            persistStagedAttachments()

            // Double-write to staging store
            let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(id.uuidString).appendingPathExtension("m4a")
            try? data.write(to: tmp, options: .atomic)
            do {
                let ref = try await StagingStore.saveNew(from: tmp, kind: .audio, suggestedName: title, duration: Double(durationSeconds), poster: nil)
                // Ensure store metadata has the user-visible title
                StagingStore.updateAudioMetadata(id: ref.id, title: title, autoTitle: title, duration: Double(durationSeconds))
                // If StagingStore generated a different UUID, remap our local staged item and metadata to that UUID
                if ref.id != id {
                    #if DEBUG
                    print("[PracticeTimer] Remapping audio ID local=\(id) -> store=\(ref.id)")
                    #endif
                    // Update stagedAudio array: replace the element with new id preserving data
                    if let idx = self.stagedAudio.firstIndex(where: { $0.id == id }) {
                        let data = self.stagedAudio[idx].data
                        self.stagedAudio[idx] = StagedAttachment(id: ref.id, data: data, kind: .audio)
                    }
                    // Remap metadata dictionaries
                    let titleVal = self.audioTitles.removeValue(forKey: id)
                    if let titleVal = titleVal { self.audioTitles[ref.id] = titleVal }
                    let autoVal = self.audioAutoTitles.removeValue(forKey: id)
                    if let autoVal = autoVal { self.audioAutoTitles[ref.id] = autoVal }
                    let durVal = self.audioDurations.removeValue(forKey: id)
                    if let durVal = durVal { self.audioDurations[ref.id] = durVal }
                    // Persist updated ID arrays immediately so hydration will see the store id
                    self.persistStagedAttachments()
                }
            } catch {
                print("StagingStore saveNew (audio) failed: \(error)")
            }
        } catch {
            print("Failed to stage audio: \(error)")
        }
    }

    func stageVideoURL(_ url: URL) {
        // C-84 — staged BY FILE: the recording is never read into memory. Its
        // thumbnail is decoded from the file once, here at staging (a member
        // action), and saved as the poster that restore shows.
        let id = UUID()
        if let thumb = generateVideoThumbnail(from: url) {
            videoThumbnails[id] = thumb
        }

        let shouldRevealAttachmentsAfterStaging = !hasAttachments
        stagedVideos.append(TimerStagedVideo(id: id, fileURL: url))
        if shouldRevealAttachmentsAfterStaging {
            isAttachmentsVisible = true
        }
        if UserDefaults.standard.bool(forKey: ephemeralMediaFlagKey) == false {
            UserDefaults.standard.set(true, forKey: ephemeralMediaFlagKey)
        }
        persistStagedAttachments()

        var posterURL: URL? = nil
        if let thumb = videoThumbnails[id], let jpg = thumb.jpegData(compressionQuality: 0.85) {
            let p = FileManager.default.temporaryDirectory.appendingPathComponent("\(id.uuidString)_poster").appendingPathExtension("jpg")
            try? jpg.write(to: p, options: .atomic)
            posterURL = p
        }
        let duration = AVURLAsset(url: url).duration.seconds
        pendingStagingOps.insert(id)
        Task {
            defer { pendingStagingOps.remove(id) }
            do {
                // The store is given THIS id, so the in-memory item never re-keys.
                let ref = try await StagingStore.saveNew(from: url, kind: .video, suggestedName: id.uuidString,
                                                         duration: duration.isFinite ? duration : nil, poster: posterURL, id: id)
                if let idx = self.stagedVideos.firstIndex(where: { $0.id == ref.id }) {
                    self.stagedVideos[idx].fileURL = StagingStore.absoluteURL(for: ref)
                }
            } catch {
                print("StagingStore saveNew (video) failed: \(error)")
            }
        }
    }

    // Prepare and present a video player for a given staged video ID
    private func playVideo(_ id: UUID) {
        guard let video = stagedVideos.first(where: { $0.id == id }) else { return }
        // C-84 — the viewer keeps its `tmp/<id>.mov` surrogate (URL → id is by
        // file stem), made by COPYING THE FILE, never by reading it into memory.
        // Its cost is logged, so it is measured rather than assumed.
        let url = videoSurrogateURL(for: video)
        let fm = FileManager.default
        let started = Date()
        do {
            if fm.fileExists(atPath: url.path) { try fm.removeItem(at: url) }
            try fm.copyItem(at: stagedVideoFileURL(video), to: url)
            let bytes = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            PracticeTimerDiagnostics.notice("Practice Timer video surrogate • ms=\(Int(Date().timeIntervalSince(started) * 1000)) • bytes=\(bytes) • ext=\(url.pathExtension)")
            attachmentViewer = PTVViewerURL(url: url, kind: .video)
        } catch {
            print("Failed to prepare video for viewer: \(error)")
        }
    }

    /// The staged video's file: the store's copy once `saveNew` has landed,
    /// otherwise the recorder's output it is being moved from.
    func stagedVideoFileURL(_ video: TimerStagedVideo) -> URL {
        if let ref = StagingStore.ref(withId: video.id) { return StagingStore.absoluteURL(for: ref) }
        return video.fileURL
    }

    /// C-85 — the viewer's `tmp/<id>.<ext>` surrogate, named for what the file
    /// really is. URL → id stays by stem.
    func videoSurrogateURL(for video: TimerStagedVideo) -> URL {
        let ext = TimerStagedVideo.format(forFile: stagedVideoFileURL(video)).fileExtension
        return FileManager.default.temporaryDirectory.appendingPathComponent(video.id.uuidString).appendingPathExtension(ext)
    }

    func stagedKind(for id: UUID) -> AttachmentKind? {
        if stagedVideos.contains(where: { $0.id == id }) { return .video }
        if stagedAudio.contains(where: { $0.id == id }) { return .audio }
        if stagedImages.contains(where: { $0.id == id }) { return .image }
        if stagedSketches.contains(where: { $0.id == id }) { return .pdf }
        return nil
    }

    /// C-84 — the hand-off to post-record details is the one place staged video
    /// bytes are read (existing behaviour, outside the relaunch loss): once.
    func makeReviewPrefill() -> [StagedAttachment] {
        let videos: [StagedAttachment] = stagedVideos.compactMap { video in
            let url = stagedVideoFileURL(video)
            guard let data = try? Data(contentsOf: url) else {
                PracticeTimerDiagnostics.notice("Practice Timer hand-off • a staged video file could not be read")
                return nil
            }
            // C-85 — the video's REAL format travels with it: a trim is MP4, a
            // recording QuickTime. Post-record details persists and uploads from it.
            return StagedAttachment(id: video.id, data: data, kind: .video,
                                    sourceFormat: TimerStagedVideo.format(forFile: url))
        }
        // A sketch goes as the PDF that carries its drawing; its name by the
        // staged display names the review page reads for a PDF.
        seedSketchDisplayNames()
        return stagedImages + stagedAudio + videos + stagedSketches
    }

    private static func persistedSketchTitles(_ d: UserDefaults) -> [UUID: String] {
        let raw = (d.dictionary(forKey: TimerDefaultsKey.sketchTitles.rawValue) as? [String: String]) ?? [:]
        var out: [UUID: String] = [:]
        for (key, value) in raw { if let id = UUID(uuidString: key) { out[id] = value } }
        return out
    }

    
    // MARK: - Thumbnail invariants (PTV)
    // ⭐ implies 👁 (included). Thumbnail is explicit user intent; no auto-default.
    func toggleThumbnailForImage(id: UUID) {
        guard let img = stagedImages.first(where: { $0.id == id }) else { return }
        let u = surrogateURL(for: img)

        if selectedThumbnailID == id {
            selectedThumbnailID = nil
            return
        }

        // Enforce ⭐ ⇒ 👁
        AttachmentPrivacy.setPrivate(id: id, url: u, false)
        selectedThumbnailID = id
    }
private func openAudioViewer(_ id: UUID) {
        guard let att = stagedAudio.first(where: { $0.id == id }) else { return }

        // Build a temp URL whose filename is strictly the UUID so the viewer can resolve URL->UUID reliably
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(att.id.uuidString)
            .appendingPathExtension("m4a")

        do {
            try att.data.write(to: url, options: .atomic)
            attachmentViewer = PTVViewerURL(url: url, kind: .audio)
        } catch {
            print("Failed to prepare audio for viewer: \(error)")
        }
    }


    // New helper function added per instructions
    private func openImageViewer(_ id: UUID) {
        guard let att = stagedImages.first(where: { $0.id == id }) else { return }
        // Ensure a temp surrogate exists for AttachmentViewerView
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(id.uuidString)
            .appendingPathExtension("jpg")
        do {
            try att.data.write(to: url, options: .atomic)
            attachmentViewer = PTVViewerURL(url: url, kind: .image)
        } catch {
            print("Failed to prepare image for viewer: \(error)")
        }
    }
    
    // Generate a thumbnail for a video FILE using AVAssetImageGenerator.
    // C-84 — from the file itself: no bytes read into memory, no temp copy.
    private func generateVideoThumbnail(from url: URL) -> UIImage? {
        let asset = AVURLAsset(url: url)
        let imgGen = AVAssetImageGenerator(asset: asset)
        imgGen.appliesPreferredTrackTransform = true
        imgGen.maximumSize = CGSize(width: 512, height: 512)
        // Choose a representative frame around 40% into the clip (fallback to 0.2s)
        let duration = asset.duration
        let durationSeconds = duration.isNumeric ? duration.seconds : 0
        let targetSeconds = durationSeconds > 0 ? min(max(durationSeconds * 0.4, 0.2), max(durationSeconds - 0.1, 0.2)) : 0.2
        let time = CMTime(seconds: targetSeconds, preferredTimescale: 600)
        do {
            let cg = try imgGen.copyCGImage(at: time, actualTime: nil)
            return UIImage(cgImage: cg)
        } catch {
            print("Thumbnail generation failed: \(error)")
            return nil
        }
    }

    

    // MARK: - Image attachment helpers (camera)
    func stageImage(_ image: UIImage) {
        if let data = image.jpegData(compressionQuality: 0.8) {
            let id = UUID()
            let shouldRevealAttachmentsAfterStaging = !hasAttachments
            stagedImages.append(StagedAttachment(id: id, data: data, kind: .image))
            if shouldRevealAttachmentsAfterStaging {
                isAttachmentsVisible = true
            }
            // Auto-select first image as thumbnail
            let imageCount = stagedImages.count
            if imageCount == 1 { /* no auto-thumbnail */ }
            persistStagedAttachments()

            // Double-write to staging store
            let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(id.uuidString).appendingPathExtension("jpg")
            try? data.write(to: tmp, options: .atomic)
            // C-89 — the store is given THIS id, so the visible photo, its staged
            // file and its ref agree, and a delete by the visible id finds the ref.
            pendingStagingOps.insert(id)
            Task {
                defer { pendingStagingOps.remove(id) }
                _ = try? await StagingStore.saveNew(from: tmp, kind: .image, suggestedName: id.uuidString, duration: nil, poster: nil, id: id)
            }
        }
    }

    private func ensureCameraAuthorized(onAuthorized: @escaping () -> Void) {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            onAuthorized()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async { granted ? onAuthorized() : { self.showCameraDeniedAlert = true }() }
            }
        default:
            self.showCameraDeniedAlert = true
        }
    }

    // Helper to get temporary surrogate URL for a staged attachment
    func surrogateURL(for att: StagedAttachment) -> URL? {
        let ext: String = AttachmentImportPolicy.fileExtension(for: att)
        return FileManager.default.temporaryDirectory.appendingPathComponent(att.id.uuidString).appendingPathExtension(ext)
    }
    
    func commitAudioTitleEditingBuffers() {
        // For all buffered audio titles, commit them to audioTitles dictionary
        for (id, buffer) in audioTitleEditingBuffer {
            let trimmed = buffer.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            if trimmed.isEmpty {
                audioTitles[id] = audioAutoTitles[id] ?? ""
            } else {
                audioTitles[id] = buffer
            }
        }
        audioTitleEditingBuffer.removeAll()
    }

    // New helper to persist a single committed audio title to StagingStore
    private func persistCommittedAudioTitle(for id: UUID) {
        let title = (audioTitles[id] ?? "").trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        let auto = audioAutoTitles[id]
        let dur = audioDurations[id].map { Double($0) }
        StagingStore.updateAudioMetadata(id: id, title: title.isEmpty ? nil : title, autoTitle: auto, duration: dur)
    }
    
    private func persistAudioTitleImmediately(for id: UUID, bufferValue: String) {
        #if DEBUG
        print("[PracticeTimer] persistAudioTitleImmediately id=\(id) buffer=\(bufferValue)")
        #endif
        let trimmed = bufferValue.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        // Update in-memory title immediately so it survives quick navigation before focus loss
        if trimmed.isEmpty {
            audioTitles[id] = audioAutoTitles[id] ?? ""
        } else {
            audioTitles[id] = bufferValue
        }
        // Cancel any pending debounce for this id to avoid out-of-order writes
        if let w = audioTitleDebounceWork[id] { w.cancel() }
        audioTitleDebounceWork[id] = nil
        // Persist to StagingStore synchronously
        let dur = audioDurations[id].map { Double($0) }
        StagingStore.updateAudioMetadata(id: id, title: trimmed.isEmpty ? nil : bufferValue, autoTitle: audioAutoTitles[id], duration: dur)
        // Snapshot IDs/metadata for resilience
        persistStagedAttachments()
    }

    private func scheduleDebouncedAudioTitlePersist(for id: UUID, bufferValue: String) {
        #if DEBUG
        print("[PracticeTimer] scheduleDebouncedAudioTitlePersist id=\(id) buffer=\(bufferValue)")
        #endif
        // Cancel any existing work for this id
        if let w = audioTitleDebounceWork[id] { w.cancel() }
        let work = DispatchWorkItem {
            let trimmed = bufferValue.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            // Update in-memory title immediately so it survives quick navigation before focus loss
            if trimmed.isEmpty {
                self.audioTitles[id] = self.audioAutoTitles[id] ?? ""
            } else {
                self.audioTitles[id] = bufferValue
            }
            // Persist to StagingStore (source of truth)
            let dur = self.audioDurations[id].map { Double($0) }
            StagingStore.updateAudioMetadata(id: id, title: trimmed.isEmpty ? nil : bufferValue, autoTitle: self.audioAutoTitles[id], duration: dur)
            // Also persist staged IDs snapshot for resilience
            self.persistStagedAttachments()
        }
        audioTitleDebounceWork[id] = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
    }

    // New helper method as per instructions
    private func commitAllAudioTitleBuffersAndPersist() {
        #if DEBUG
        print("[PracticeTimer] commitAllAudioTitleBuffersAndPersist start focused=\(String(describing: focusedAudioTitleID)) buffers=\(audioTitleEditingBuffer.keys.map{ $0.uuidString })")
        #endif
        // Cancel all pending debounced work
        for (_, work) in audioTitleDebounceWork { work.cancel() }
        audioTitleDebounceWork.removeAll()
        // If there is a focused field, ensure its buffer is committed first
        // Edited per instructions below:
        if let fid = focusedAudioTitleID, let buffer = audioTitleEditingBuffer[fid] {
            let trimmed = buffer.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            #if DEBUG
            print("[PracticeTimer] commit focused id=\(fid) trimmed=\(trimmed)")
            #endif
            if trimmed.isEmpty {
                // Keep UI fallback to auto, but do not clear persisted user title
                audioTitles[fid] = audioAutoTitles[fid] ?? ""
                // Persist only auto/duration without clearing user title
                let dur = audioDurations[fid].map { Double($0) }
                StagingStore.updateAudioMetadata(id: fid, title: nil, autoTitle: audioAutoTitles[fid], duration: dur)
            } else {
                audioTitles[fid] = buffer
                persistCommittedAudioTitle(for: fid)
            }
            audioTitleEditingBuffer.removeValue(forKey: fid)
        }
        // Commit all remaining buffered titles
        if !audioTitleEditingBuffer.isEmpty {
            let ids = Array(audioTitleEditingBuffer.keys)
            commitAudioTitleEditingBuffers()
            for id in ids { persistCommittedAudioTitle(for: id) }
        }
        // Persist after any change so state survives suspension
        persistStagedAttachments()
        #if DEBUG
        print("[PracticeTimer] commitAllAudioTitleBuffersAndPersist done")
        #endif
    }

    // MARK: - Trim helpers (extracted to reduce type-checking complexity)
    // C-84 — keyed by (id, kind): a staged video is no longer a `StagedAttachment`.

    func handleTrimSaveAsNew(from newURL: URL, sourceID: UUID, kind: AttachmentKind) {
        guard kind == .audio || kind == .video else {
            try? FileManager.default.removeItem(at: newURL)
            trimItem = nil
            return
        }
        let newID = UUID()

        if kind == .audio {
            guard let data = try? Data(contentsOf: newURL) else {
                trimItem = nil
                return
            }
            let newItem = StagedAttachment(id: newID, data: data, kind: .audio)
            // Ensure a real on-disk file exists at the surrogate URL for playback / viewer routing.
            if let surrogate = surrogateURL(for: newItem), surrogate != newURL {
                let fm = FileManager.default
                _ = try? fm.removeItem(at: surrogate)
                _ = try? fm.copyItem(at: newURL, to: surrogate)
            }
            stagedAudio.append(newItem)
            if let player = try? AVAudioPlayer(data: data) {
                audioDurations[newID] = max(0, Int(player.duration.rounded()))
            }
            // Save-as-new keeps the source clip's title (user or auto) with an edit suffix.
            let trimmedSourceTitle: String? = {
                if let t = audioTitles[sourceID]?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty { return t }
                if let t = audioAutoTitles[sourceID]?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty { return t }
                return nil
            }()
            let baseTitle = trimmedSourceTitle ?? formattedAutoTitle(from: Date())
            let existingTitles: Set<String> = {
                var s = Set<String>()
                for t in audioTitles.values {
                    let v = t.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !v.isEmpty { s.insert(v) }
                }
                for t in audioAutoTitles.values {
                    let v = t.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !v.isEmpty { s.insert(v) }
                }
                return s
            }()
            var suffix = 1
            var candidate = "\(baseTitle)_\(suffix)"
            while existingTitles.contains(candidate) {
                suffix += 1
                candidate = "\(baseTitle)_\(suffix)"
            }
            audioAutoTitles[newID] = candidate
            audioTitles[newID] = candidate
        } else {
            if let thumb = generateVideoThumbnail(from: newURL) {
                videoThumbnails[newID] = thumb
            }
            stagedVideos.append(TimerStagedVideo(id: newID, fileURL: newURL))
        }

        persistStagedAttachments()

        // C-84 — STAGE the new clip, under its own id. It used to exist only in
        // memory, so the next hydration or a relaunch dropped it.
        var posterURL: URL? = nil
        if kind == .video, let thumb = videoThumbnails[newID], let jpg = thumb.jpegData(compressionQuality: 0.85) {
            let p = FileManager.default.temporaryDirectory.appendingPathComponent("\(newID.uuidString)_poster").appendingPathExtension("jpg")
            try? jpg.write(to: p, options: .atomic)
            posterURL = p
        }
        let title = audioTitles[newID]
        let duration = audioDurations[newID].map(Double.init)
        let refKind: StagedAttachmentRef.Kind = (kind == .audio) ? .audio : .video
        pendingStagingOps.insert(newID)
        Task {
            defer { pendingStagingOps.remove(newID) }
            do {
                let ref = try await StagingStore.saveNew(from: newURL, kind: refKind, suggestedName: newID.uuidString,
                                                         duration: duration, poster: posterURL, id: newID)
                if kind == .audio {
                    StagingStore.updateAudioMetadata(id: newID, title: title, autoTitle: title, duration: duration)
                } else if let idx = self.stagedVideos.firstIndex(where: { $0.id == newID }) {
                    self.stagedVideos[idx].fileURL = StagingStore.absoluteURL(for: ref)
                }
            } catch {
                print("[Trim] saveAsNew staging failed: \(error)")
            }
        }
        trimItem = nil
    }

    func handleTrimReplaceOriginal(from newURL: URL, id: UUID, kind: AttachmentKind) {
        guard kind == .audio || kind == .video,
              let ref = StagingStore.list().first(where: { $0.id == id }) else {
            try? FileManager.default.removeItem(at: newURL)
            trimItem = nil
            return
        }
        pendingStagingOps.insert(id)
        Task {
            defer { pendingStagingOps.remove(id) }
            do {
                // C-84 — ATOMIC. The original is replaced only once the trim is in
                // place; a failure deletes nothing but the trimmed temp.
                let updated = try await StagingStore.replace(original: ref, with: newURL)
                let replacedURL = StagingStore.absoluteURL(for: updated)
                let fm = FileManager.default
                if kind == .audio {
                    if let newData = try? Data(contentsOf: replacedURL),
                       let idx = self.stagedAudio.firstIndex(where: { $0.id == id }) {
                        self.stagedAudio[idx] = StagedAttachment(id: id, data: newData, kind: .audio)
                        if let surrogate = self.surrogateURL(for: self.stagedAudio[idx]) {
                            _ = try? fm.removeItem(at: surrogate)
                            _ = try? fm.copyItem(at: replacedURL, to: surrogate)
                        }
                        if let player = try? AVAudioPlayer(data: newData) {
                            let secs = max(0, Int(player.duration.rounded()))
                            self.audioDurations[id] = secs
                            StagingStore.updateAudioMetadata(id: id, title: nil, autoTitle: nil, duration: Double(secs))
                        }
                    }
                } else {
                    if let idx = self.stagedVideos.firstIndex(where: { $0.id == id }) {
                        self.stagedVideos[idx].fileURL = replacedURL
                    }
                    // The viewer re-copies its surrogate on the next open.
                    // C-85 — drop the copies under BOTH names (a replace can change the container).
                    for ext in ["mov", "mp4"] {
                        _ = try? fm.removeItem(at: fm.temporaryDirectory.appendingPathComponent(id.uuidString).appendingPathExtension(ext))
                    }
                    if let thumb = self.generateVideoThumbnail(from: replacedURL) {
                        self.videoThumbnails[id] = thumb
                        if let jpg = thumb.jpegData(compressionQuality: 0.85) {
                            StagingStore.writePoster(for: id, jpeg: jpg)
                        }
                    }
                }
                self.persistStagedAttachments()
            } catch {
                try? FileManager.default.removeItem(at: newURL)
                print("[Trim] replaceOriginal failed; the original is intact: \(error)")
            }
        }
        trimItem = nil
    }

    // MARK: - App Termination
    // C-84 — A TERMINATION IS NOT A DISCARD. `willTerminate` reaches only a
    // running app, and a force-quit cannot be told from iOS reclaiming it, so
    // the unsaved session is preserved in both cases. This only persists.
    private func handleAppTerminationCleanup() {
        persistTimerSnapshotSafely(context: "willTerminate")
    }

    private func toggleTuner() {
        if isTunerOpen {
            closeTuner()
        } else {
            openTuner()
        }
    }

    private func openTuner() {
        killDroneAndMetronome()
        stopAttachmentPlayback()
        showDroneControlsExpanded = false
        showMetronomeControlsExpanded = false
        showAudioRecorder = false
        showVideoRecorder = false
        isTunerOpen = true
        tunerService.start(referenceA4: droneFreq)
    }

    private func closeTuner() {
        guard isTunerOpen else { return }
        isTunerOpen = false
        tunerService.stop()
    }

    // MARK: - New helper: killDroneAndMetronome
    func killDroneAndMetronome() {
        if droneIsOn {
            audioServices.droneEngine.stop()
            droneIsOn = false
        }
        if metronomeIsOn {
            audioServices.metronomeEngine.stop()
            metronomeIsOn = false
        }
    }

    // MARK: - New helper: metronomeEngineIsActuallyRunning
    private func metronomeEngineIsActuallyRunning() -> Bool {
        // MetronomeEngine exposes isRunning; prefer that when available
        return audioServices.metronomeEngine.isRunning
    }
}
 

//  [ROLLBACK ANCHOR] v7.8 DesignLite — post
