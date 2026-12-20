// CHANGE-ID: 20260328_023900_stage5_recorder_live_trigger_alignment_fix
// SCOPE: Visual-state support only — publish audio recorder active-recording state so the external trigger can map warm-open vs green-live without changing recorder logic or UI.
// SEARCH-TOKEN: 20260328_023900_stage5_recorder_live_trigger_alignment_fix

// CHANGE-ID: 20260313_202600_RecorderHygiene_Audio_4e2af1bd
// SCOPE: Recorder hygiene hardening — clear ephemeral recorder cleanup flag on delete, terminal error, and clean dismissal with no remaining audio artifact.
// SEARCH-TOKEN: 20260313_202600_RecorderHygiene_Audio_4e2af1bd

// AudioRecorderView.swift
// CHANGE-ID: 20260202_000000_ARV_WaveformFirstPlay
// SCOPE: Fix waveform playback animation starting on first play tap; keep existing UI/logic.
// CHANGE-ID: 20260201_162855_AudioRoute_PreferBuiltInMic
// SCOPE: Prefer built-in mic on route change (AirPods monitoring) — no session lifecycle changes
// SEARCH-TOKEN: 20260201_162855_AudioRoute_PreferBuiltInMic

import SwiftUI
import AVFoundation
import AVKit

private func postAudioRecorderRecordingState(_ isRecording: Bool) {
    NotificationCenter.default.post(
        name: Notification.Name("etudesAudioRecorderRecordingStateDidChange"),
        object: isRecording
    )
}

/// True while a recorder holds a take: being recorded, paused, or recorded
/// and not yet kept or deleted. The take lives in the recorder's own view,
/// so a page that shows the recorder must not rebuild it somewhere else
/// while this is true. The Timer page reads it for exactly that.
struct AudioRecorderHoldsTakeKey: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

/// A lightweight, self-contained audio recorder view using AVAudioRecorder.
enum AudioRecorderTeardown {
    /// The take to keep when the recorder goes away: one that was recorded
    /// and neither kept nor deleted, and whose file is still there.
    static func unkeptTake(
        recordingURL: URL?,
        fileExists: (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }
    ) -> URL? {
        guard let recordingURL, fileExists(recordingURL.path) else { return nil }
        return recordingURL
    }
}

/// Stores audio files in the app's temporary directory and returns the saved URL via `onSave`.
struct AudioRecorderView: View {
    // MARK: - Public API
    var onOpenAudio: (() -> Void)? = nil
    var onSave: (URL) -> Void
    @EnvironmentObject private var stagingStore: StagingStoreObject
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase   // track foreground/background

    // MARK: - State
    @State private var recorder: AVAudioRecorder?
    @State private var recorderEvents: AudioRecorderEvents?
    @State private var recordingRequestID: UUID?
    @State private var microphoneDenied = false
    @State private var player: AVAudioPlayer?
    @State private var recordingURL: URL?
    @State private var playbackPosition: TimeInterval = 0
    @State private var displayTime: TimeInterval = 0

    @State private var state: RecordingState = .idle
    @State private var errorMessage: String?
    @State private var recordingMode: RecordingMode = .inApp   // default: in-app only

    @State private var stagedID: UUID? = nil

    private let ephemeralMediaFlagKey = "ephemeralSessionHasMedia_v1"

    // Timer for elapsed recording time
    @State private var accumulatedRecordedTime: TimeInterval = 0
    @State private var finalRecordedTime: TimeInterval = 0
    @State private var timer: Timer?
    @State private var playbackTimer: Timer?

    // MARK: - Waveform state
    @State private var previewWaveform: RecordingWaveform?
    @State private var renderBars: [CGFloat] = []
    @State private var waveformSamples: [Float] = []
    @State private var waveformWriteIndex: Int = 0
    @State private var waveformHasWrapped: Bool = false
    private let waveformSampleRate: TimeInterval = 1.0 / 30.0 // ~30 Hz
    private let waveformDuration: TimeInterval = 8.0 // seconds of history
    
    @State private var wasRecordingBeforeInterruption: Bool = false
    @State private var wasPlayingBeforeInterruption: Bool = false
    @StateObject private var audioObservers = AudioNotificationObservers()
    @State private var meteringTimer: Timer?
    @State private var postStopLock: Bool = false // When true: only delete, play, save are enabled until delete

    // MARK: - Body
    var body: some View {
        VStack(spacing: 16) {
            // Status
            VStack(spacing: 8) {
                Text(timeString)
                    .monospacedDigit()
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .foregroundStyle(state == .recording ? .red : .secondary)
                    .accessibilityLabel("Elapsed time \(timeString)")
            }
            .frame(maxWidth: .infinity)

            // Recording mode selector
            HStack(spacing: 12) {
                Text("Mode")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Picker("Recording mode", selection: $recordingMode) {
                    Text("In app").tag(RecordingMode.inApp)
                    Text("Background").tag(RecordingMode.background)
                }
                .pickerStyle(.segmented)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Recording mode")
            .accessibilityValue(recordingMode == .inApp ? "In app only" : "Background")

            // Controls
            let tintRecord = Color(red: 0.92, green: 0.30, blue: 0.28)       // soft coral/red
            let tintStopDelete = Color(red: 0.72, green: 0.42, blue: 0.40)   // muted clay / gray-red
            let tintPlay = Color(red: 0.36, green: 0.60, blue: 0.52)         // desaturated mint / slate green
            let tintConfirm = Color(red: 0.38, green: 0.48, blue: 0.62)      // slate blue-gray

            HStack(spacing: 16) {
                // Delete
                ControlButton(systemName: "trash", tint: tintStopDelete, role: .destructive, isEnabled: recordingURL != nil && state.isIdleLike) {
                    deleteRecording()
                }
                .accessibilityLabel("Delete recording")

                // Record / Pause (recording)
                ControlButton(
                    systemName: (state == .recording) ? "pause.circle.fill" : "record.circle.fill",
                    tint: tintRecord,
                    isEnabled: (state == .recording) || (!postStopLock && state.canRecord)
                ) {
                    Task {
                        if state == .recording {
                            pauseRecording()
                        } else if state == .pausedRecording {
                            resumeRecording()
                        } else {
                            await startRecording()
                        }
                    }
                }
                .accessibilityLabel(state == .recording ? "Pause recording" :
                                    (state == .pausedRecording ? "Resume recording" : "Start recording"))

                // Stop
                ControlButton(systemName: "stop.circle.fill", tint: tintStopDelete, isEnabled: state.canStop) {
                    stopAll()
                }
                .accessibilityLabel("Stop")

                // Play / Pause
                ControlButton(systemName: (state == .playing || state == .paused) ? "pause.circle.fill" : "play.circle.fill",
                              tint: tintPlay,
                              isEnabled: recordingURL != nil && state.canPlayToggle) {
                    togglePlayback()
                }
                .accessibilityLabel(state == .playing ? "Pause" : "Play")

                // Save
                ControlButton(systemName: "checkmark.circle.fill", tint: tintConfirm, isEnabled: recordingURL != nil && state.isIdleLike) {
                    saveRecording()
                }
                .accessibilityLabel("Save recording")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)

            Group {
                if postStopLock, let url = recordingURL {
                    ListeningTimeline(
                        waveform: previewWaveform, duration: finalRecordedTime, position: playbackPosition,
                        zoomEnabled: false, wide: false, waveHeight: 44,
                        passage: .constant(AudioPassage()), window: .constant(AudioWindow()),
                        pinch: .constant(nil), scrub: seekPreview, compact: true
                    )
                    .task(id: url) { await loadPreview(for: url) }
                } else if state == .idle, recordingURL == nil, recordingRequestID == nil, let onOpenAudio {
                    Button(action: onOpenAudio) {
                        Label("Open audio…", systemImage: "folder")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(ListeningStyle.slate(colorScheme))
                            .padding(.horizontal, 20)
                            .frame(minHeight: 44)
                            .background(ListeningStyle.mist(colorScheme), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("button.openAudio")
                } else {
                    WaveformView(samples: renderBars, isRecording: state == .recording)
                        .accessibilityHidden(true)
                }
            }
            .frame(height: 56)
            .padding(.top, 8)

            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .transition(.opacity)
            }

            Spacer(minLength: 0)
        }
        .preference(key: AudioRecorderHoldsTakeKey.self, value: recordingURL != nil)
        .alert("Microphone access denied", isPresented: $microphoneDenied) {
            Button("OK", role: .cancel) {}
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
        } message: {
            Text("Enable microphone access in Settings to record audio.")
        }
        .onAppear {
            setupWaveformBuffer()
            installObserversIfNeeded()
        }
        .onDisappear {
            recordingRequestID = nil
            stopAll()
            // C-216. The panel can go away with a take nobody kept or
            // deleted: the mic button again, the tuner opening, leaving the
            // page. The take was then unreachable and the next launch swept
            // its file. It is kept instead; it can be deleted from the
            // session's attachments like any other.
            if let url = AudioRecorderTeardown.unkeptTake(recordingURL: recordingURL) {
                recordingURL = nil
                UserDefaults.standard.set(false, forKey: ephemeralMediaFlagKey)
                onSave(url)
            }
            stopElapsedTimer()
            clearEphemeralFlagIfNoRecorderArtifactRemains()
            cleanupWaveform()
            removeObservers()
            postAudioRecorderRecordingState(false)
            // C-50. Teardown while recording must not strand the flag.
            RecordingIdleTimerGuard.release("audio-recorder")
        }
        .onChange(of: scenePhase) { _, newPhase in
            handleScenePhaseChange(newPhase)
        }
        .onChange(of: state) { _, newState in
            postAudioRecorderRecordingState(newState == .recording)
            // C-50. Alongside the hook that already exists rather than a second
            // mechanism: this fires on EVERY transition, so success, cancel and
            // failure all restore the idle timer without needing their own call.
            RecordingIdleTimerGuard.setHolding(newState == .recording, owner: "audio-recorder")
        }
    }

    // MARK: - Public Helpers

    func documentsDirectory() -> URL {
        // Using temporaryDirectory per existing implementation
        FileManager.default.temporaryDirectory
    }

    func newRecordingURL() -> URL {
        let filename = "motivo_rec_\(UUID().uuidString).m4a"
        return documentsDirectory().appendingPathComponent(filename)
    }

    // MARK: - Recording State / Title

    enum RecordingState: Equatable {
        case idle
        case recording
        case pausedRecording
        case playing
        case paused

        var isIdleLike: Bool { self == .idle || self == .paused || self == .pausedRecording }
        var canRecord: Bool { self != .recording }
        var canStop: Bool { self == .recording || self == .playing || self == .paused || self == .pausedRecording }
        var canPlayToggle: Bool { self != .recording && self != .pausedRecording }
    }

    /// Controls whether recording is foreground-only or allowed to run in background.
    enum RecordingMode: String, CaseIterable {
        case inApp
        case background
    }

    var titleForState: String {
        switch state {
        case .idle: return "Ready"
        case .recording: return "Recording…"
        case .pausedRecording: return "Paused"
        case .playing: return "Playing…"
        case .paused: return "Paused"
        }
    }

    var timeString: String {
        let clamped = max(0, displayTime)
        let minutes = Int(clamped) / 60
        let seconds = Int(clamped) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    // MARK: - Recording Logic

    func ensureRecordPermission() async -> Bool {
        switch AVAudioApplication.shared.recordPermission {
        case .granted:
            return true
        case .denied:
            return false
        case .undetermined:
            do {
                return try await withCheckedThrowingContinuation { continuation in
                    AVAudioApplication.requestRecordPermission { granted in
                        continuation.resume(returning: granted)
                    }
                }
            } catch {
                return false
            }
        @unknown default:
            return false
        }
    }

    func startRecording() async {
        // Start a new recording (fresh). Only allowed when not currently recording or pausedRecording.
        guard state != .recording && state != .pausedRecording,
              !postStopLock, recordingRequestID == nil else { return }
        let requestID = UUID()
        recordingRequestID = requestID
        defer { if recordingRequestID == requestID { recordingRequestID = nil } }
        let hasPermission = await ensureRecordPermission()
        guard recordingRequestID == requestID else { return }
        guard hasPermission else {
            microphoneDenied = true
            return
        }
        let fileURL = newRecordingURL() // ensure .m4a extension

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: 192_000,
            AVEncoderBitRateStrategyKey: AVAudioBitRateStrategy_Constant
        ]

        stopAll()
        do {
            let capture = try AVAudioRecorder(url: fileURL, settings: settings)
            recorder = capture
            capture.isMeteringEnabled = true
            let events = AudioRecorderEvents()
            events.onEnd = { endedRecorder, message in
                handleUnexpectedRecordingEnd(endedRecorder, message: message)
            }
            recorderEvents = events
            capture.delegate = events
            try AudioRecordingAttempt.begin(session: SystemRecordingInputSession(), record: {
                capture.prepareToRecord() && capture.record()
            }, isRecording: { capture.isRecording }, pause: { capture.pause() })
            recordingURL = fileURL
            // Reset accumulated time because this is a new file
            accumulatedRecordedTime = 0
            finalRecordedTime = 0
            displayTime = 0
            startElapsedTimer()
            startMeteringTimer()
            state = .recording
            errorMessage = nil
            UserDefaults.standard.set(true, forKey: ephemeralMediaFlagKey)
            #if DEBUG
            print("[AudioRecorder] Ephemeral flag set true (recording started, mode=\(recordingMode.rawValue))")
            #endif
        } catch {
            recorderEvents?.onEnd = nil
            recorder?.delegate = nil
            recorder?.stop()
            recorder = nil
            recorderEvents = nil
            try? FileManager.default.removeItem(at: fileURL)
            setError("Recorder error: \(error.localizedDescription)")
        }
    }

    func pauseRecording() {
        guard state == .recording else { return }
        stopElapsedTimer()
        recorder?.pause()
        state = .pausedRecording
    }

    func resumeRecording() {
        guard state == .pausedRecording, let capture = recorder else { return }
        do {
            try AudioRecordingAttempt.begin(session: SystemRecordingInputSession(),
                                            record: { capture.record() },
                                            isRecording: { capture.isRecording }, pause: { capture.pause() })
            startElapsedTimer()
            state = .recording
            errorMessage = nil
        } catch {
            setError(error.localizedDescription)
        }
    }

    func stopRecording() {
        guard state == .recording || state == .pausedRecording else { return }
        stopElapsedTimer()
        recorderEvents?.onEnd = nil
        recorder?.delegate = nil
        recorder?.stop()
        recorder = nil
        recorderEvents = nil
        stopMeteringTimer()
        playbackPosition = 0
        finalRecordedTime = accumulatedRecordedTime
        displayTime = finalRecordedTime
        state = .idle
        postStopLock = true
    }

    func handleUnexpectedRecordingEnd(_ capture: AVAudioRecorder, message: String?) {
        guard recorder === capture, state == .recording || state == .pausedRecording else { return }
        stopRecording()
        // Keep the existing URL for review/save; never start a replacement take automatically.
        setError(message ?? "Recording ended. Review the existing take before keeping it.")
    }

    func stopPlayback() {
        player?.stop()
        player = nil
        stopPlaybackTimer()
        playbackPosition = 0
        displayTime = finalRecordedTime
        state = .idle
    }

    func stopAll() {
        if state == .recording || state == .pausedRecording {
            stopRecording()
        }
        if state == .playing || state == .paused {
            stopPlayback()
        }
        state = .idle
    }

    func saveRecording() {
        guard let url = recordingURL else {
            setError("No recording to save.")
            return
        }

        stopAll()

        // Reset ephemeral flag once we hand the file off to the caller / staging
        UserDefaults.standard.set(false, forKey: ephemeralMediaFlagKey)
        #if DEBUG
        print("[AudioRecorder] Ephemeral flag reset false (saveRecording)")
        #endif

        // Handed off: the teardown that follows must not keep it a second time.
        recordingURL = nil
        onSave(url)
    }

    func deleteRecording() {
        stopAll()
        if let url = recordingURL {
            try? FileManager.default.removeItem(at: url)
        }
        recordingURL = nil
        playbackPosition = 0
        previewWaveform = nil
        displayTime = 0
        accumulatedRecordedTime = 0
        finalRecordedTime = 0
        state = .idle
        errorMessage = nil
        postStopLock = false
        setupWaveformBuffer()
        clearEphemeralFlagIfNoRecorderArtifactRemains()
    }

    // The clock shows the length after Stop. The playhead starts at the
    // beginning and can be moved even before there is a player.
    private func loadPreview(for url: URL) async {
        let waveform = try? await RecordingWaveform.local(url: url, duration: finalRecordedTime)
        guard !Task.isCancelled, recordingURL == url, postStopLock else { return }
        previewWaveform = waveform
        if finalRecordedTime == 0, let waveform {
            finalRecordedTime = waveform.duration
            if state == .idle { displayTime = waveform.duration }
        }
    }

    private func seekPreview(to seconds: TimeInterval, finished: Bool) {
        guard postStopLock, recordingURL != nil else { return }
        playbackPosition = min(finalRecordedTime, max(0, seconds))
        displayTime = playbackPosition
        player?.currentTime = playbackPosition
    }

    func togglePlayback() {
        guard let url = recordingURL else { return }

        switch state {
        case .playing:
            player?.pause()
            stopPlaybackTimer()
            playbackPosition = player?.currentTime ?? playbackPosition
            displayTime = playbackPosition
            state = .paused
        case .paused:
            if playbackPosition >= finalRecordedTime { player?.currentTime = 0 }
            player?.play()
            state = .playing
            startPlaybackTimer()
        case .idle, .pausedRecording, .recording:
            AudioServices.shared.droneEngine.stop()
            AudioServices.shared.metronomeEngine.stop()
            stopAll()
            do {
                let preview = try AVAudioPlayer(contentsOf: url)
                player = preview
                preview.prepareToPlay()
                if preview.duration > 0 { finalRecordedTime = preview.duration }
                preview.currentTime = playbackPosition < finalRecordedTime ? playbackPosition : 0
                preview.play()
                state = .playing
                startPlaybackTimer()
            } catch {
                setError("Playback error: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Elapsed Time Timer

    func startElapsedTimer() {
        stopElapsedTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            guard state == .recording, let recorder else { return }
            // Captured time does not advance if AVAudioRecorder unexpectedly stops.
            accumulatedRecordedTime = max(accumulatedRecordedTime, recorder.currentTime)
            displayTime = accumulatedRecordedTime
        }
        RunLoop.main.add(timer!, forMode: .common)
    }

    func stopElapsedTimer() {
        if let recorder, state == .recording || state == .pausedRecording {
            accumulatedRecordedTime = max(accumulatedRecordedTime, recorder.currentTime)
        }
        timer?.invalidate()
        timer = nil
        displayTime = accumulatedRecordedTime
    }

    // MARK: - Playback Timer

    func startPlaybackTimer() {
        stopPlaybackTimer()
        playbackPosition = player?.currentTime ?? 0
        displayTime = playbackPosition
        playbackTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            guard let player else { return }
            self.playbackPosition = player.currentTime
            self.displayTime = player.currentTime
            if !player.isPlaying {
                self.stopPlayback()
            }
        }
        if let playbackTimer {
            RunLoop.main.add(playbackTimer, forMode: .common)
        }
    }

    func stopPlaybackTimer() {
        playbackTimer?.invalidate()
        playbackTimer = nil
    }

    // MARK: - Error Handling

    func setError(_ message: String) {
        withAnimation {
            errorMessage = message
        }
        clearEphemeralFlagIfNoRecorderArtifactRemains()
    }

    private func clearEphemeralFlagIfNoRecorderArtifactRemains() {
        let fm = FileManager.default

        if let url = recordingURL, fm.fileExists(atPath: url.path) {
            return
        }

        recordingURL = nil
        // A terminal failure without an artifact must leave Record available for a fresh retry.
        postStopLock = false
        UserDefaults.standard.set(false, forKey: ephemeralMediaFlagKey)
        #if DEBUG
        print("[AudioRecorder] Ephemeral flag reset false (no recorder artifact remains)")
        #endif
    }

    // MARK: - Live recording meter

    func setupWaveformBuffer() {
        let sampleCount = Int(waveformDuration / waveformSampleRate)
        waveformSamples = Array(repeating: 0, count: sampleCount)
        waveformWriteIndex = 0
        waveformHasWrapped = false
        updateRenderBarsFromSamples()
    }

    func cleanupWaveform() {
        waveformSamples.removeAll()
        renderBars.removeAll()
        previewWaveform = nil
    }

    func startMeteringTimer() {
        stopMeteringTimer()
        meteringTimer = Timer.scheduledTimer(withTimeInterval: waveformSampleRate, repeats: true) { _ in
            sampleWaveform()
        }
        if let meteringTimer {
            RunLoop.main.add(meteringTimer, forMode: .common)
        }
    }

    func stopMeteringTimer() {
        meteringTimer?.invalidate()
        meteringTimer = nil
    }

    func sampleWaveform() {
        guard let recorder, state == .recording else { return }
        recorder.updateMeters()
        writeWaveformSample(normalizedPower(recorder.averagePower(forChannel: 0)))
    }

    func normalizedPower(_ decibels: Float) -> Float {
        guard decibels.isFinite else { return 0 }
        let minDb: Float = -60
        if decibels <= minDb {
            return 0
        }
        let normalized = (decibels - minDb) / -minDb
        return max(0, min(1, normalized))
    }

    func writeWaveformSample(_ sample: Float) {
        guard !waveformSamples.isEmpty else { return }
        waveformSamples[waveformWriteIndex] = sample
        waveformWriteIndex += 1
        if waveformWriteIndex >= waveformSamples.count {
            waveformWriteIndex = 0
            waveformHasWrapped = true
        }
        updateRenderBarsFromSamples()
    }

    func updateRenderBarsFromSamples() {
        guard !waveformSamples.isEmpty else { return }
        let orderedSamples: [Float]
        if waveformHasWrapped {
            let head = waveformSamples[waveformWriteIndex..<waveformSamples.count]
            let tail = waveformSamples[0..<waveformWriteIndex]
            orderedSamples = Array(head + tail)
        } else {
            orderedSamples = waveformSamples
        }

        // Map floats [0,1] to CGFloat heights with a mild easing curve
        let bars = orderedSamples.map { sample -> CGFloat in
            let clamped = max(0, min(1, CGFloat(sample)))
            let eased = pow(clamped, 1.3)          // gentle contrast boost
            let minHeight: CGFloat = 0.05          // slightly slimmer baseline than before
            return max(minHeight, eased)
        }
        renderBars = bars
    }


    // MARK: - Interruption & ScenePhase Handling

    /// Respond to app moving between active/inactive/background.
    /// In "In app" mode, we stop any active recording as soon as the app leaves the foreground.
    func handleScenePhaseChange(_ phase: ScenePhase) {
        guard recordingMode == .inApp else { return }

        switch phase {
        case .inactive, .background:
            if state == .recording {
                #if DEBUG
                print("[AudioRecorder] ScenePhase=\(phase) in In-app mode; pausing recording")
                #endif
                pauseRecording()
            }
        case .active:
            break
        @unknown default:
            break
        }
    }

    func installObserversIfNeeded() {
        audioObservers.observe(AVAudioSession.interruptionNotification, object: AVAudioSession.sharedInstance()) { notification in
            handleInterruption(notification: notification)
        }
        audioObservers.observe(AVAudioSession.routeChangeNotification, object: AVAudioSession.sharedInstance()) { notification in
            handleRouteChange(notification: notification)
        }
        audioObservers.observe(AVAudioSession.mediaServicesWereResetNotification) { _ in
            if let recorder {
                handleUnexpectedRecordingEnd(recorder, message: "Audio was reset. Review the existing take before recording again.")
            }
            if player != nil { stopPlayback() }
        }
    }

    func removeObservers() {
        audioObservers.removeAll()
    }

    func handleInterruption(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else {
            return
        }

        switch type {
        case .began:
            wasRecordingBeforeInterruption = (state == .recording)
            wasPlayingBeforeInterruption = (state == .playing)
            if wasRecordingBeforeInterruption {
                pauseRecording()
            }
            if wasPlayingBeforeInterruption {
                togglePlayback()
            }
        case .ended:
            if let optionsValue = userInfo[AVAudioSessionInterruptionOptionKey] as? UInt {
                let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
                if options.contains(.shouldResume) {
                    // We don't auto-resume; user must explicitly resume
                }
            }
        @unknown default:
            break
        }
    }

    func handleRouteChange(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let reasonValue = userInfo[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue: reasonValue) else {
            return
        }

        switch reason {
        case .oldDeviceUnavailable, .categoryChange, .override, .wakeFromSleep, .noSuitableRouteForCategory, .routeConfigurationChange, .newDeviceAvailable:
            if state == .recording || state == .pausedRecording {
                do {
                    // Do not reconfigure/activate during a route notification or while interrupted.
                    try RecordingInputPolicy.applyAndVerify(SystemRecordingInputSession())
                } catch {
                    if state == .recording { pauseRecording() }
                    setError(error.localizedDescription)
                }
            }
            if state == .playing {
                togglePlayback()
            }
        default:
            break
        }
    }
}

// MARK: - ControlButton

private struct ControlButton: View {
    let systemName: String
    let tint: Color
    var role: ButtonRole? = nil
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(role: role == .destructive ? .destructive : nil) {
            if isEnabled {
                action()
            }
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 30, weight: .regular))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(isEnabled ? tint : tint.opacity(0.3))
                .frame(width: 48, height: 48)
                .background(
                    Circle()
                        .fill(.ultraThinMaterial)
                        .shadow(radius: 3, y: 1)
                )
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

// MARK: - WaveformView

private struct WaveformView: View {
    let samples: [CGFloat]
    let isRecording: Bool

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let count = max(samples.count, 1)
            let barWidth = max(width / CGFloat(count), 1)

            HStack(alignment: .center, spacing: 0) {
                ForEach(samples.indices, id: \.self) { index in
                    let sample = samples[index]
                    Capsule()
                        .frame(width: barWidth, height: max(height * sample, 2))
                        .foregroundStyle(color(for: index))
                }
            }
        }
    }

    func color(for index: Int) -> Color {
        if isRecording {
            // Strong red for capture
            return Color.red.opacity(0.8)
        } else {
            // Idle / no live signal
            return Theme.Colors.secondaryText.opacity(0.35)
        }
    }
}

// MARK: - Preview

struct AudioRecorderView_Previews: PreviewProvider {
    static var previews: some View {
        AudioRecorderView(onOpenAudio: {}) { url in
            print("Saved: \(url)")
        }
        .environmentObject(StagingStoreObject())
        .padding()
        .background(Color.black.opacity(0.1))
        .previewLayout(.sizeThatFits)
    }
}
