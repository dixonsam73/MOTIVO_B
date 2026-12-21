import SwiftUI
import PencilKit

enum DrawingTool: Equatable {
    case pen(width: CGFloat)
    case highlighter
    case eraser

    /// Fine, medium and broad: PencilKit width settings for `monoline`,
    /// chosen for the LINE they draw: about 1.3, 2 and 3 page points, on a
    /// page where a stave space is 7. That is under a fifth of a space for
    /// stems and accidentals, under a third for general writing, and under
    /// half, a printed beam's thickness, for beams and noteheads.
    ///
    /// `monoline` draws an even line, the same with a finger as with the
    /// Pencil, and a little over twice its setting. Measured on two saved
    /// sketches, with the same ruler as the figures below: settings of
    /// 0.65, 1, 1.3, 1.5, 2 and 3 drew 1.05, 1.75, 2.46, 2.63, 3.86 and
    /// 5.79 points (`lineThickness(forWidth:)` is the straight line through
    /// those).
    ///
    /// It replaced `pen` on 2026-11-22, after Samuel drew the same word six
    /// ways and the strokes were read back from the saved sketch: with
    /// `pen` the three buttons drew almost the same line (about 1.3, 1.5
    /// and 1.85 pt with the Pencil for settings of 1, 2 and 3.5), a
    /// finger's line was heavier than the Pencil's at every setting (2.1 to
    /// 2.4 pt), and no stroke varied along its length. `pen` starts from a
    /// fixed thickness and adds only a little for the width set, so in the
    /// range notation needs the setting hardly mattered.
    ///
    /// Confirmed on the iPad the same day (Études Dev 2014, the same six
    /// rows read back from the saved sketch): the Pencil and a finger store
    /// the same stroke and draw the same line, about 1.45, 2.25 and 3 pt.
    ///
    /// The fine line is close to the one the Pencil's fine pen drew before,
    /// which he was happy with. A stroke keeps the ink and width it was
    /// drawn with, so existing sketches are unchanged.
    static let penWidths: [CGFloat] = [0.8, 1.15, 1.6]
    static let fine = Self.pen(width: penWidths[0])
    static let medium = Self.pen(width: penWidths[1])
    static let inkType: PKInkingTool.InkType = .monoline
    /// The line `monoline` draws for a width setting, as measured.
    static func lineThickness(forWidth width: CGFloat) -> CGFloat { 2.11 * width - 0.36 }

    var pencilKitTool: PKTool {
        switch self {
        case .pen(let width): return PKInkingTool(Self.inkType, color: .black, width: width)
        case .highlighter:
            return PKInkingTool(.marker, color: UIColor.systemYellow.withAlphaComponent(0.55), width: 18)
        case .eraser: return PKEraserTool(.vector)
        }
    }
}

/// One set of controls for both drawing surfaces. The caller owns the canvas
/// and undo history. Switching tools never replaces a page or changes its zoom.
struct DrawingToolbar: View {
    @Binding var tool: DrawingTool
    @Binding var finger: Bool
    let canUndo: Bool
    let canRedo: Bool
    let undo: () -> Void
    let redo: () -> Void
    @Environment(\.colorScheme) private var scheme
    private var showsFinger: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) {
                history
                Spacer(minLength: 4)
                pens
                Spacer(minLength: 4)
                tools
                if showsFinger {
                    Spacer(minLength: 4)
                    input
                }
            }
            .padding(.horizontal, 6)
            // A very narrow iPad window can be smaller than eight hit targets.
            VStack(spacing: 4) {
                HStack(spacing: 8) { pens; tools }
                HStack(spacing: 8) { history; if showsFinger { input } }
            }
        }
        .frame(maxWidth: 452)
        .padding(.vertical, Theme.Spacing.s)
        .buttonStyle(.plain)
    }

    private var history: some View {
        HStack(spacing: 0) {
            button("arrow.uturn.backward", "Undo", action: undo).disabled(!canUndo)
            button("arrow.uturn.forward", "Redo", action: redo).disabled(!canRedo)
        }
        .background(DrawingToolbar.fill(scheme), in: Capsule())
    }

    private var pens: some View {
        HStack(spacing: 0) {
            ForEach(DrawingTool.penWidths, id: \.self) { width in
                let pen = DrawingTool.pen(width: width)
                let diameter = 4 + DrawingTool.lineThickness(forWidth: width) * 4
                Button { tool = pen } label: {
                    Circle().fill(Color.primary.opacity(0.8))
                        .frame(width: diameter, height: diameter)
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                        .background { selectionRing(tool == pen) }
                }
                .accessibilityLabel(penLabel(width))
                .accessibilityAddTraits(tool == pen ? .isSelected : [])
            }
        }
        .background(DrawingToolbar.fill(scheme), in: Capsule())
    }

    private func penLabel(_ width: CGFloat) -> String {
        switch DrawingTool.penWidths.firstIndex(of: width) {
        case 0: return "Fine pen"
        case 2: return "Broad pen"
        default: return "Medium pen"
        }
    }

    private var tools: some View {
        HStack(spacing: 0) {
            button("highlighter", "Highlighter", selected: tool == .highlighter) { tool = .highlighter }
            button("eraser", "Eraser", selected: tool == .eraser) { tool = .eraser }
        }
        .background(DrawingToolbar.fill(scheme), in: Capsule())
    }

    private var input: some View {
        button(finger ? "hand.draw.fill" : "hand.draw", "Draw with finger", selected: finger) {
            finger.toggle()
        }
        .accessibilityValue(finger ? "On" : "Off")
        .accessibilityHint("Turn off to draw with Apple Pencil only.")
        .background(DrawingToolbar.fill(scheme), in: Circle())
    }

    private func button(_ symbol: String, _ label: String, selected: Bool = false,
                        action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(ListeningStyle.slate(scheme))
                .frame(width: 44, height: 44)
                .background { selectionRing(selected) }
                .contentShape(Circle())
        }
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder
    private func selectionRing(_ selected: Bool) -> some View {
        if selected {
            Circle().fill(Self.selectedFill(scheme))
                .overlay(Circle().strokeBorder(ListeningStyle.slate(scheme), lineWidth: 2))
        }
    }

    static func fill(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.21, green: 0.22, blue: 0.23) : Color(red: 0.92, green: 0.91, blue: 0.89)
    }

    static func selectedFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.24, green: 0.31, blue: 0.38) : Color(red: 0.86, green: 0.90, blue: 0.93)
    }
}
