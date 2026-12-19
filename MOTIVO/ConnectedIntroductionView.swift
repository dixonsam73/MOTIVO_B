import SwiftUI

struct ConnectedIntroductionView: View {
    // Setup supplies neither account action. Profile retains the existing sign-in and age checks.
    var onSignIn: (() -> Void)? = nil
    var onContinue: (() -> Void)? = nil
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        GuidePage(title: "Études Connected") { wide in
            introduction(wide: wide)
            feed(wide: wide)
            direct
            sharing
            conversation(wide: wide)
            closing
        }
    }

    private func introduction(wide: Bool) -> some View {
        VStack(spacing: 23) {
            GuidePicture(figure: .hero)
            VStack(alignment: wide ? .center : .leading, spacing: 14) {
                Text("Start with the people you already make music with.")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: wide ? 400 : .infinity, alignment: wide ? .center : .leading)
                guideText("Exchange recordings, ideas and rehearsal material with teachers, students, bandmates and collaborators.")
                GuideMembershipNote()
                if let onSignIn {
                    let layout = type.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                        : AnyLayout(HStackLayout(spacing: 10))
                    layout {
                        Text("Already have a Connected account?")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        signIn(action: onSignIn).layoutPriority(1)
                    }
                    .multilineTextAlignment(.leading)
                    .cardSurface(padding: 14)
                    .padding(.top, 6)
                }
            }
            .multilineTextAlignment(wide ? .center : .leading)
            .frame(maxWidth: 470)
        }
    }

    private func signIn(action: @escaping () -> Void) -> some View {
        Button("Sign In", action: action)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(EntryStyle.link)
            .padding(.horizontal, 15)
            .frame(minHeight: 44)
            .background(EntryStyle.link.opacity(0.09), in: Capsule())
            .buttonStyle(.plain)
    }

    private var people: Text { guideIcon("person.2") }

    private func feed(wide: Bool) -> some View {
        GuideSection(title: "Share something useful") {
            guideText("Share a recording of something you’ve worked out, an idea you want to discuss, a few bars you’ve sketched, or charts for the next rehearsal.")
            guideText("Tap **Feed** beside **Journal** to see the Sessions and Thoughts shared by the musicians you follow, most recent first. You can listen to recordings and watch videos straight from the Feed.")
            GuidePicture(figure: .feed)
            guideText("Tap \(people) **People** at the top of the Feed to search for a friend by name or see who else plays your instrument. Open their profile and tap **Follow** to send a request.")
            let layout = wide ? AnyLayout(HStackLayout(alignment: .top, spacing: 32))
                              : AnyLayout(VStackLayout(alignment: .leading, spacing: 15))
            layout {
                guideText("If you’d prefer not to appear in search results, you can turn off **Let other members find you** in **Profile**.")
                guideText("Group the people you follow into **Ensembles** and filter the Feed to see just the posts from your quartet or your students.")
            }
        }
    }

    private var direct: some View {
        GuideSection(title: "Send something directly") {
            guideText("You can send new charts directly to your fellow band members ahead of your next rehearsal, without posting to the Feed.")
            guideText("Open a score and tap **Share** to send the whole score or just the pages you’ve changed. You can also share a recording, photo, video or sketch from your Journal. To share a saved List, open it and tap **Send**.")
            GuidePair(figure: .send) {
                guideText("Choose **Person** or **Ensemble**, then check the names before sending. You can send directly to anyone who follows you.")
            }
            GuidePair(figure: .receive) {
                guideText("Anything you receive appears in **People**, under **Shared with you**. You can add a score to your library or save a List to use in your own practice.")
            }
            .padding(.top, 6)
        }
    }

    private var sharing: some View {
        GuideSection(title: "Understand what’s shared") {
            guideText("Only people you’ve approved as followers can see your posts.")
            guideText("**Share with followers** is on by default when you time a Session or log a past one. You can turn it off for any Session, or choose **Default to Private Posts** in **Profile**.")
            guideText("Thoughts and attachments start private. So do entries you create by tapping **Save** on the timer screen.")
            GuidePair(figure: .sharing) {
                guideText("You might record several takes and share just one. The star \(guideIcon("star")) chooses the preview. The eye \(guideIcon("eye")) controls what you share.")
                guideText("Your notes go with a shared Session unless you mark them **Private**.")
                guideText("Before you save, the summary at the top of the screen shows what you’ve chosen to share.")
            }
            guideText("A shared sketch arrives as a finished page. Only you can edit it.")
        }
    }

    private func conversation(wide: Bool) -> some View {
        GuideSection(title: "Stay in conversation") {
            GuidePair(figure: .conversation) {
                guideText("Tap the speech bubble \(guideIcon("bubble.left")) to comment on a post. Only you and the person who shared it can read your conversation.")
                if wide { responses }
            }
            if !wide { responses }
        }
    }

    @ViewBuilder private var responses: some View {
        guideText("You’ll find unread comments and replies in \(people) **People**, under **Responses**.")
        guideText("Your **Favourites** are private too. Tap the heart \(guideIcon("heart")) on a post you’d like to come back to.")
    }

    private var closing: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("No likes.\nNo public follower counts.\nNo engagement algorithms.\nNo pressure to post.")
                .font(.body.weight(.medium))
                .lineSpacing(7)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            guideText("If someone you play with isn’t using Études yet, tap **Tell Someone About Études** in **Profile** to send them a link.")
            guideText("Connected doesn’t back up your journal. If you leave, your journal stays on your device.")
            if let onContinue {
                GuideSection(title: "Before you continue") {
                    guideText("To join Connected, first make sure Apple has confirmed that you’re 18 or over.")
                    guideText("You can check in **Settings**. Tap your name, then **Personal Information** and **Age Confirmation**.")
                    Button(action: onContinue) {
                        Text("Continue")
                            .font(.callout.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .softAction(cornerRadius: 16)
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: 410)
                    .frame(maxWidth: .infinity)
                }
                .padding(.top, 10)
            } else {
                Divider().padding(.vertical, 8)
                guideText("Once you’ve set up Études, you can come back here at any time. Open **Profile** and tap **Explore Connected**.")
            }
        }
        .frame(maxWidth: 490)
        .frame(maxWidth: .infinity)
    }
}
