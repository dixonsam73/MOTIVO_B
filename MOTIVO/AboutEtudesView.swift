import SwiftUI

struct AboutEtudesView<ConnectedDestination: View>: View {
    @ViewBuilder let connectedDestination: () -> ConnectedDestination

    var body: some View {
        GuidePage(title: "About Études") { wide in
            VStack(spacing: 14) {
                Text("A journal for musicians.")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                guideText("Catch ideas as they arrive and keep a record of your practice, rehearsals and performances, building an archive of your musical life.")
                    .frame(maxWidth: 460)
                GuidePicture(figure: .journal).padding(.top, 8)
            }
            .multilineTextAlignment(.center)
            .padding(.top, 6)

            capture(wide: wide)
            manuscript(wide: wide)
            listening
            lists
            scores
            journal
            insights(wide: wide)
            privateJournal
            connected
            NavigationLink {
                GuidePage(title: "Audio software licences") { _ in
                    ForEach(AudioSoftwareLicence.allCases, id: \.self) { licence in
                        GuideSection(title: licence.title) {
                            Text(verbatim: licence.notice)
                                .font(.footnote)
                                .textSelection(.enabled)
                        }
                    }
                }
            } label: {
                HStack {
                    Text("Audio software licences")
                    Image(systemName: "chevron.right").accessibilityHidden(true)
                }
                .font(.callout.weight(.medium))
                .foregroundStyle(EntryStyle.link)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
    }

    // Use the same clock and pencil as Home, scaled to sit on the text baseline.
    private static var pastSession: Text {
        let renderer = ImageRenderer(content: PastSessionIcon().scaleEffect(0.67).frame(width: 18, height: 18))
        renderer.scale = 3
        guard let image = renderer.uiImage else { return guideIcon("clock") }
        return Text(Image(uiImage: image.withRenderingMode(.alwaysTemplate)))
            .foregroundColor(EntryStyle.link).baselineOffset(-3)
    }

    private func capture(wide: Bool) -> some View {
        GuideSection(title: "Capture sessions and ideas") {
            GuidePair(figure: .capture) {
                guideText("When an idea comes, record audio or video, take a photo or sketch a few bars. Tap **Save** to keep it in your journal as a Thought, or as a Session with the time you spent.")
                if wide { captureDetails }
            }
            if !wide { captureDetails }
            guideText("To time a session, tap **Timer** when you begin and **Finish** when you’re done. Anything you record while the timer runs goes with that session.")
            guideText("If you’ve already finished playing, tap \(Self.pastSession) **Log a past session** to enter the date and duration yourself.")
            guideText("In **Profile**, choose your instruments, activities and the tools you’d like to see alongside the timer.")
        }
    }

    @ViewBuilder private var captureDetails: some View {
        guideText("The built-in tuner, metronome and drone are there when you need them. Touch and hold the metronome or drone to open its controls.")
        guideText("A Thought can be as simple as a few words, a video or a sketch on manuscript paper. Tap \(guideIcon("lightbulb.max")) **Add a thought** to start typing.")
    }

    private func manuscript(wide: Bool) -> some View {
        GuideSection(title: "Sketch a few bars") {
            guideText("Tap **Manuscript** to jot down a melody, a chord sequence or a rhythmic idea with your finger or Apple Pencil.")
            GuidePicture(figure: .sketch)
            let layout = wide ? AnyLayout(HStackLayout(alignment: .top, spacing: 32))
                              : AnyLayout(VStackLayout(alignment: .leading, spacing: 15))
            layout {
                guideText("Choose treble, bass or alto clef, a stave without a clef, piano paper or a blank page. Add bar lines if you like, with two or four bars to a line.")
                guideText("Save your sketch with a Session or Thought. To carry on where you left off, edit the entry and tap the sketch.")
            }
        }
    }

    private var listening: some View {
        GuideSection(title: "Listen back and loop a passage") {
            guideText("Open an audio or video recording from the timer screen or your Journal. Pinch to zoom in on the waveform.")
            guideText("Tap **1×** to change the speed without changing the pitch. Drag the wheel and lift your finger to set the speed, or tap **−** or **+** to adjust it by 0.05×.")
            GuidePair(figure: .loop) {
                guideText("Tap **Loop** and mark the beginning and end of a passage with **A** and **B**. Drag either marker to adjust the loop.")
            }
            guideText("When editing an entry, you can trim a recording and choose **Save as new** to keep the original.")
        }
    }

    private var lists: some View {
        GuideSection(title: "Shape your practice with Lists") {
            guideText("Create reusable Lists for practice, lesson assignments or setlists. Organise them with headings and notes, and tick off items as you go.")
            GuidePair(figure: .list, pictureFirst: true) {
                guideText("Tap **Import list** to load a saved List, paste text or scan a handwritten or printed list.")
                guideText("In **Profile**, you can choose a default List for each instrument and activity.")
            }
            guideText("When you finish a session, you can include the items you’ve ticked off in your session notes.")
        }
    }

    private var scores: some View {
        GuideSection(title: "Keep scores close") {
            guideText("Import a PDF or scan printed music to build your personal score library.")
            GuidePair(figure: .score) {
                guideText("Open a score while practising. The screen stays on while you play. Tap **Resume** in **Scores** to pick up where you left off.")
            }
            guideText("When you finish a session, Études can suggest the pages you’ve been working on. Attach a whole score or selected pages to a Session or Thought.")
        }
    }

    private var journal: some View {
        GuideSection(title: "Return to what matters") {
            guideText("Your Journal brings Sessions and Thoughts together over time. Browse your entries by week or month, or look back over a year of playing.")
            GuidePair(figure: .month, pictureFirst: true) {
                guideText("Use **Threads** to connect work on a piece, project or longer-term goal.")
                guideText("Tap an instrument, activity or Thread on an entry to see related work. Combine filters and search your entries, including the titles of recordings, scores and sketches.")
            }
            guideText("Tap the star \(guideIcon("star")) beside an attachment to use it as the preview for that entry in your Journal.")
            guideText("Tap the heart \(guideIcon("heart")) to add an entry to **Favourites**. Threads and Favourites are personal.")
        }
    }

    private func insights(wide: Bool) -> some View {
        GuideSection(title: "Notice your patterns") {
            GuidePair(figure: .patterns) {
                guideText("Insights help you notice patterns in your time, activities and focus, without rankings or performance pressure.")
            }
            if wide { Divider().padding(.vertical, 8) }
            GuidePair(figure: .history) {
                guideText("Open **Insights** from your Journal to look back over the week, month or year. Choose **Total** to go right back to your first session.")
                guideText("Tap the time at the top to see how your practice has varied.")
            }
            if wide { Divider().padding(.vertical, 8) }
            GuidePair(figure: .focus) {
                guideText("See how you divide your time between activities, instruments and Threads. Tap one to follow it over time.")
                guideText("If you record how focused you felt, you can compare your **Focus** ratings by time of day or session length.")
            }
            if wide { Divider().padding(.vertical, 8) }
            GuidePair(figure: .comparison) {
                guideText("With **Then and now**, listen back to your earliest and most recent audio recordings in a Thread.")
                guideText("Études pairs recordings made on the same instrument in sessions at least a month apart.")
            }
        }
    }

    private var privateJournal: some View {
        GuideSection(title: "Your private journal") {
            guideText("Your Journal, Lists and score library are stored on your device and work offline, without an Études account.")
            if JournalSyncCapability.buildSupportsSync {
                guideText("With iCloud sync, you can sketch a few bars on your iPhone and carry on writing on your iPad.")
                guideText("To keep your journal in step across your own devices, turn on **Sync with iCloud** in **Profile** on each one.")
                guideText("iCloud sync is off by default, uses your own iCloud storage and is separate from Études Connected.")
            }
        }
    }

    private var connected: some View {
        GuideSection(title: "Études Connected") {
            guideText("Études Connected lets you share your musical work, ideas and progress with fellow musicians, teachers and students.")
            guideText("Send a recording to your teacher, share a practice routine or exercise with a student, or ask a friend how they played a passage you’ve been stuck on.")
            guideText("You choose who follows you. When you time a Session or log a past one, **Share with followers** is on by default. You can change this in **Profile** or choose what to share for each Session. Thoughts and attachments are private unless you choose to share them.")
            GuideMembershipNote()
            NavigationLink(destination: connectedDestination) {
                HStack {
                    Text("Explore Connected")
                    Image(systemName: "arrow.right").accessibilityHidden(true)
                }
                .font(.callout.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 52)
                .softAction(cornerRadius: 16)
            }
            .buttonStyle(.plain)
            .frame(maxWidth: 410)
            .frame(maxWidth: .infinity)
        }
    }
}

/// "Version 1.0 (1750 · 8cbcd8e)". The build number and commit are stamped
/// into Info.plist at build time by the "Stamp Build Number" script phase.
enum AppBuildInfo {
    static func label(info: [String: Any]? = Bundle.main.infoDictionary) -> String {
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        if let commit = info?["EtudesGitCommit"] as? String, !commit.isEmpty {
            return "Version \(version) (\(build) · \(commit))"
        }
        return "Version \(version) (\(build))"
    }
}

enum AudioSoftwareLicence: String, CaseIterable {
    case stretch = "Stretch"
    case linear = "Linear"

    var title: String { "Signalsmith \(rawValue)" }
    var notice: String {
        guard let file = Bundle.main.url(forResource: "Signalsmith-\(rawValue)-LICENSE", withExtension: "txt"),
              let text = try? String(contentsOf: file, encoding: .utf8) else {
            return "The licence text couldn’t be loaded."
        }
        return text
    }
}
