// CHANGE-ID: 20260522_150900_MRRC_PermissionRecovery
// SCOPE: MediaRecorderRowCard — replace silent video camera/microphone permission failures with local recovery alerts + Settings route. No UI/logic changes outside permission recovery.
// SEARCH-TOKEN: 20260522_150900_MRRC_PermissionRecovery

import SwiftUI
import AVFoundation
import AVKit

struct MediaRecorderRowCard: View {
    @Binding var showAudioRecorder: Bool
    @Binding var showCamera: Bool
    @Binding var showVideoRecorder: Bool
    @Binding var droneIsOn: Bool

    @State private var isAudioRecorderRecording = false

    /// Profile → Settings → Show Tool Labels: one word under each recorder,
    /// kept until the person hides them. VoiceOver already reads the full
    /// button labels, so the captions are hidden from it.
    @AppStorage("appSettings_showToolLabels") private var showToolLabels: Bool = true
    @State private var showCameraDeniedAlert = false
    @State private var showMicrophoneDeniedAlert = false

    let recorderIcon: Color
    let droneEngine: DroneEngine
    let stopAttachmentPlayback: () -> Void
    let ensureCameraAuthorized: (@escaping () -> Void) -> Void
    var isTunerOpen: Bool = false
    /// The Timer tool, first on the row (2026-12-13): timing is one of the
    /// things the page offers, the same size as the others. Not timing, a
    /// tap starts the timer; timing or paused, it only brings the timer's
    /// own controls into view, so Pause and Finish stay in one place.
    var timerIsActive: Bool = false
    var timerIsRunning: Bool = false
    var timerElapsed: String = ""
    var onTimer: (() -> Void)? = nil

    private let tasksAccent = Color(red: 0.66, green: 0.58, blue: 0.46)
    private let tasksAccentIcon = Color(red: 0.44, green: 0.37, blue: 0.29)

    private var audioTriggerIconColor: Color {
        if showAudioRecorder && isAudioRecorderRecording {
            return Theme.Colors.primaryAction
        }
        if showAudioRecorder {
            return tasksAccentIcon
        }
        return Color(red: 0x71 / 255, green: 0x82 / 255, blue: 0x95 / 255)
    }

    // Both marks belong to one Audio button. The dot stays red while the
    // triangle follows the panel's existing open and recording colours.
    private var audioToolIcon: some View {
        ZStack {
            Circle()
                .fill(Color(red: 0xE3 / 255, green: 0x45 / 255, blue: 0x3D / 255))
                .frame(width: 13.5, height: 13.5)
                .position(x: 9.6, y: 15)

            Path { path in
                path.move(to: CGPoint(x: 0, y: -6.68))
                path.addCurve(to: CGPoint(x: 2.42, y: -8.03),
                              control1: CGPoint(x: 0, y: -8.09), control2: CGPoint(x: 1.18, y: -8.76))
                path.addLine(to: CGPoint(x: 13.52, y: -1.38))
                path.addCurve(to: CGPoint(x: 13.52, y: 1.38),
                              control1: CGPoint(x: 14.64, y: -0.73), control2: CGPoint(x: 14.64, y: 0.73))
                path.addLine(to: CGPoint(x: 2.42, y: 8.03))
                path.addCurve(to: CGPoint(x: 0, y: 6.68),
                              control1: CGPoint(x: 1.18, y: 8.76), control2: CGPoint(x: 0, y: 8.09))
                path.closeSubpath()
            }
            .applying(CGAffineTransform(translationX: 19.85, y: 15).scaledBy(x: 1.01, y: 1.01))
            .fill(audioTriggerIconColor)
        }
        .frame(width: 36, height: 30)
        .accessibilityHidden(true)
    }

    private var audioTriggerFillColor: Color {
        if showAudioRecorder && isAudioRecorderRecording {
            return Theme.Colors.primaryAction.opacity(0.18)
        }
        if showAudioRecorder {
            return tasksAccent.opacity(0.26)
        }
        return .clear
    }

    private var audioTriggerOpacity: Double {
        isTunerOpen ? 0.45 : 1.0
    }

    /// The quiet caption, in the "+" hints' style. Hidden by the setting it
    /// keeps its space, so the row does not move.
    private func captureCaption(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(Theme.Colors.secondaryText)
            .lineLimit(1)
            .toolCaptionPlace()
            .opacity(showToolLabels ? 1 : 0)
            .accessibilityHidden(true)
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.s) {
            HStack(alignment: .top, spacing: Theme.Spacing.m) {
                if let onTimer {
                    VStack(spacing: 4) {
                    Button {
                        onTimer()
                    } label: {
                        Image(systemName: "stopwatch")
                            .symbolRenderingMode(.monochrome)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(timerIsActive ? Theme.Colors.primaryAction : recorderIcon)
                            .frame(width: 48, height: 48)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.bordered)
                    .background(
                        Capsule(style: .continuous)
                            .fill(timerIsActive ? Theme.Colors.primaryAction.opacity(0.14) : Color.clear)
                    )
                    .clipShape(Capsule(style: .continuous))
                    // Three states (Samuel, 2026-12-13): grey like the
                    // other tools until the timer is started, solid green
                    // while it runs, pale green while paused.
                    .overlay {
                        if timerIsActive && timerIsRunning {
                            Capsule(style: .continuous)
                                .fill(Theme.Colors.primaryAction)
                                .overlay {
                                    Image(systemName: "stopwatch")
                                        .symbolRenderingMode(.monochrome)
                                        .font(.system(size: 22, weight: .semibold))
                                        .foregroundStyle(.white)
                                }
                                .allowsHitTesting(false)
                                .transition(.opacity)
                        }
                    }
                    .animation(.easeInOut(duration: 0.52), value: timerIsRunning)
                    .accessibilityLabel("Timer")
                    .accessibilityValue(timerIsActive ? "\(timerIsRunning ? "Running" : "Paused"), \(timerElapsed)" : "")
                    .accessibilityHint(timerIsActive ? "Shows the timer’s controls." : "Starts timing a session.")
                    .accessibilityIdentifier("button.timer")
                    captureCaption("Timer")
                    }
                }

                VStack(spacing: 4) {
                Button {
                    if showAudioRecorder {
                        // Close the recorder panel when already visible
                        showAudioRecorder = false
                    } else {
                        guard !isTunerOpen else { return }
                        stopAttachmentPlayback()

                        showAudioRecorder = true
                    }
                } label: {
                    audioToolIcon
                        .frame(width: 48, height: 48)
                        .contentShape(Circle())
                }
                .buttonStyle(.bordered)
                .background(
                    Capsule(style: .continuous)
                        .fill(audioTriggerFillColor)
                )
                .clipShape(Capsule(style: .continuous))
                .opacity(audioTriggerOpacity)
                .animation(.none, value: showAudioRecorder)
                .transaction { txn in
                    txn.disablesAnimations = true
                }
                .accessibilityLabel("Audio")
                .accessibilityHint(
                    isTunerOpen
                    ? "Unavailable while tuner is open."
                    : "Record or open an audio file."
                )
                captureCaption("Audio")
                }

                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    VStack(spacing: 4) {
                    Button {
                        droneEngine.stop()
                        droneIsOn = false

                        ensureCameraAuthorized { showCamera = true }
                    } label: {
                        Image(systemName: "camera.fill")
                            .symbolRenderingMode(.monochrome)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(recorderIcon)
                            .frame(width: 48, height: 48)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Take photo")
                    .accessibilityHint("Opens the camera to capture a still photo for this session.")
                    captureCaption("Photo")
                    }
                }

                VStack(spacing: 4) {
                Button {
                    stopAttachmentPlayback()

                    func presentVideoRecorder() {
                        droneEngine.stop()
                        droneIsOn = false
                        showVideoRecorder = true
                    }

                    func checkMicrophoneThenPresent() {
                        let micPerm = AVAudioApplication.shared.recordPermission
                        switch micPerm {
                        case .granted:
                            presentVideoRecorder()
                        case .undetermined:
                            AVAudioApplication.requestRecordPermission { granted in
                                DispatchQueue.main.async {
                                    if granted {
                                        presentVideoRecorder()
                                    } else {
                                        showMicrophoneDeniedAlert = true
                                    }
                                }
                            }
                        case .denied:
                            showMicrophoneDeniedAlert = true
                        @unknown default:
                            showMicrophoneDeniedAlert = true
                        }
                    }

                    let camStatus = AVCaptureDevice.authorizationStatus(for: .video)
                    switch camStatus {
                    case .authorized:
                        checkMicrophoneThenPresent()
                    case .notDetermined:
                        AVCaptureDevice.requestAccess(for: .video) { granted in
                            DispatchQueue.main.async {
                                if granted {
                                    checkMicrophoneThenPresent()
                                } else {
                                    showCameraDeniedAlert = true
                                }
                            }
                        }
                    case .denied, .restricted:
                        showCameraDeniedAlert = true
                    @unknown default:
                        showCameraDeniedAlert = true
                    }
                } label: {
                    Image(systemName: "video.fill")
                        .symbolRenderingMode(.monochrome)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(recorderIcon)
                        .frame(width: 48, height: 48)
                        .contentShape(Circle())
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Record video")
                .accessibilityHint("Opens the video recorder for this session.")
                captureCaption("Video")
                }
            }
            .toolTypeCap()
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("etudesAudioRecorderRecordingStateDidChange"))) { notification in
            guard let isRecording = notification.object as? Bool else { return }
            isAudioRecorderRecording = isRecording
        }
        .onChange(of: showAudioRecorder) { _, isShown in
            if !isShown {
                isAudioRecorderRecording = false
            }
        }
        .alert(
            "Camera access denied",
            isPresented: $showCameraDeniedAlert
        ) {
            Button("OK", role: .cancel) {}

            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
        } message: {
            Text("Enable camera access in Settings to capture media.")
        }
        .alert(
            "Microphone access denied",
            isPresented: $showMicrophoneDeniedAlert
        ) {
            Button("OK", role: .cancel) {}

            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
        } message: {
            Text("Enable microphone access in Settings to record audio or video.")
        }
    }
}
