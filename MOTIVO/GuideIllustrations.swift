import SwiftUI

/// The catalogue contains only the illustrated details shown in the guides.
enum GuideFigure: String, CaseIterable {
    case journal = "AboutSession", capture = "AboutCapture", sketch = "AboutSketch"
    case loop = "AboutLoop", list = "AboutLists", score = "AboutScore", month = "AboutMonth"
    case patterns = "AboutInsights", history = "AboutPracticeHistory", focus = "AboutFocus"
    case comparison = "AboutThenAndNow"
    case hero = "ConnectedHero", feed = "ConnectedSharedPost", send = "ConnectedSend"
    case receive = "ConnectedReceived", sharing = "ConnectedAttachmentPrivacy", conversation = "ConnectedConversation"

    var description: String {
        switch self {
        case .journal: "Afternoon Practice. Bass Guitar, 2 hours 5 minutes. Bach. Revisiting Bach cello suites. A little rusty! Two attachments."
        case .capture: "Drone, Metronome and Tuner above Timer, Audio, Photo, Video, Manuscript, List and Scores. Save, 1 recording, beside Attachments."
        case .sketch: "Harmonic minor arpeggio exercise. Two handwritten bars in bass clef."
        case .loop: "A passage from 14 to 32 seconds is set to loop at three-quarter speed."
        case .list: "Hanon major scale patterns ticked off. Melodic minor arpeggios and the first sixteen bars of Bach’s Prélude still to play."
        case .score: "The Prélude from Bach’s second cello suite, with Home, Share and Scores above."
        case .month: "April 2026. Rehearsal, practice, a Thought about bass and brushes, a lesson and a writing session."
        case .patterns: "Practice varies week to week, spread throughout the day with a mix of short and long sessions."
        case .history: "82 hours and 31 minutes over 97 sessions, with a monthly chart."
        case .focus: "77 rated sessions. Highest average focus in the afternoon."
        case .comparison: "Two recordings in the Composition ideas Thread, made seven months apart on bass guitar."
        case .hero: "A bass headstock with pedals and cables in the background."
        case .feed: "Simon Hughes, Brisbane. Evening Rehearsal. Here’s the intro with just bass and brushes. Does the piano come in too soon? Intro, take 2."
        case .send: "Friday rehearsal. PDF, pages 3 and 4. Choose Person or Ensemble."
        case .receive: "Simon Hughes has sent Friday rehearsal, pages 3 and 4."
        case .sharing: "The notes and second take are shared. The first take is private. Try the stars and eyes in the example."
        case .conversation: "You: I love the bass and brushes in the intro by themselves. I think I should wait another four bars before coming in with the piano. Simon: Yes! Let’s try that Friday. Maybe I’ll just give you a nod? You: I’ll try and look this time!"
        }
    }
}

struct GuidePicture: View {
    let figure: GuideFigure
    @Environment(\.wideGuide) private var wide

    var body: some View {
        Group {
            if figure == .hero {
                // The headstock sits near the top of the original 4:3 photograph.
                Color.clear.aspectRatio(wide ? 2.13 : 1.88, contentMode: .fit)
                    .overlay {
                        GeometryReader { area in
                            Image(figure.rawValue).resizable().scaledToFill()
                                .frame(width: area.size.width)
                                .offset(y: (area.size.height - area.size.width * 0.75) * 0.19)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .accessibilityElement(children: .ignore)
                    .accessibilityAddTraits(.isImage)
            } else {
                let outline = RoundedRectangle(cornerRadius: 15, style: .continuous)
                Image(figure.rawValue)
                    .resizable().interpolation(.high).scaledToFit()
                    .clipShape(outline)
                    .overlay {
                        if figure == .score {
                            outline.strokeBorder(.black.opacity(0.16), lineWidth: 1)
                        }
                    }
                    .frame(maxWidth: figure == .journal ? 430 : 406)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityLabel(figure.description)
        .accessibilityIdentifier("guide." + figure.rawValue)
    }
}
