//
//  CursorFollower.swift
//  MOTIVO
//
//  Keeps the cursor of a growing text editor in view while it is typed in
//  (C-251, C-253). A `TextEditor` inside a `ScrollView` grows with its text,
//  and nothing scrolls the page as the cursor moves down behind the keyboard.
//
//  The probe covers the Notes card. Centre it on focus if it fits. Once the
//  person starts writing, follow the cursor without recentring on each edit.
//

import SwiftUI
import UIKit

struct CursorFollower: UIViewRepresentable {
    /// Space kept between the cursor and the edge it was hidden behind.
    static let margin: CGFloat = 12

    static func centringChange(card: CGRect, visibleTop: CGFloat, visibleBottom: CGFloat) -> CGFloat? {
        guard card.height > 0, card.height <= visibleBottom - visibleTop else { return nil }
        return card.midY - (visibleTop + visibleBottom) / 2
    }

    /// How far to scroll (positive is down the page) so that a cursor between
    /// `cursorTop` and `cursorBottom` sits inside `visibleTop...visibleBottom`.
    /// Zero when it is already there.
    static func scrollChange(cursorTop: CGFloat, cursorBottom: CGFloat,
                             visibleTop: CGFloat, visibleBottom: CGFloat,
                             margin: CGFloat = CursorFollower.margin) -> CGFloat {
        if cursorBottom + margin > visibleBottom { return cursorBottom + margin - visibleBottom }
        if cursorTop - margin < visibleTop { return cursorTop - margin - visibleTop }
        return 0
    }

    func makeUIView(context: Context) -> Probe { Probe() }
    func updateUIView(_ view: Probe, context: Context) {}

    final class Probe: UIView {
        private weak var editedNotes: UITextView?

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            NotificationCenter.default.addObserver(
                self, selector: #selector(textChanged(_:)),
                name: UITextView.textDidBeginEditingNotification, object: nil)
            NotificationCenter.default.addObserver(
                self, selector: #selector(textChanged(_:)),
                name: UITextView.textDidChangeNotification, object: nil)
            NotificationCenter.default.addObserver(
                self, selector: #selector(keyboardShown(_:)),
                name: UIResponder.keyboardDidShowNotification, object: nil)
        }

        required init?(coder: NSCoder) { fatalError("not used") }

        @objc private func textChanged(_ note: Notification) {
            // Only the editor this sits behind.
            guard let textView = note.object as? UITextView, let window,
                  textView.window === window, textView.isFirstResponder,
                  convert(bounds, to: window).intersects(textView.convert(textView.bounds, to: window))
            else { return }
            editedNotes = textView
            let began = note.name == UITextView.textDidBeginEditingNotification
            DispatchQueue.main.async { [weak self, weak textView] in
                if let textView, textView.isFirstResponder {
                    self?.reveal(cursorOf: textView, centreIfPossible: began)
                }
            }
        }

        // The keyboard can arrive after the last edit. Use the final page
        // inset then, without waiting for another character (C-259).
        @objc private func keyboardShown(_ notification: Notification) {
            guard let textView = editedNotes, let window,
                  textView.window === window, textView.isFirstResponder else { return }
            reveal(cursorOf: textView, centreIfPossible: true)
        }

        private func reveal(cursorOf textView: UITextView, centreIfPossible: Bool) {
            guard let window = textView.window, let range = textView.selectedTextRange else { return }
            var ancestor = textView.superview
            while let view = ancestor, !(view is UIScrollView) { ancestor = view.superview }
            guard let page = ancestor as? UIScrollView else { return }

            let cursor = textView.convert(textView.caretRect(for: range.end), to: window)
            guard !cursor.isNull, !cursor.isInfinite else { return }
            let frame = page.convert(page.bounds, to: window)
            // The page's inset already allows for the bars and the keyboard.
            let inset = page.adjustedContentInset
            let visibleTop = frame.minY + inset.top
            let visibleBottom = frame.maxY - inset.bottom

            let centre = centreIfPossible ? CursorFollower.centringChange(
                card: convert(bounds, to: window), visibleTop: visibleTop, visibleBottom: visibleBottom) : nil
            let change = centre ?? CursorFollower.scrollChange(
                cursorTop: cursor.minY, cursorBottom: cursor.maxY,
                visibleTop: visibleTop, visibleBottom: visibleBottom)
            guard change != 0 else { return }

            let top = -inset.top
            let bottom = max(top, page.contentSize.height - page.bounds.height + inset.bottom)
            let y = min(max(page.contentOffset.y + change, top), bottom)
            page.setContentOffset(CGPoint(x: page.contentOffset.x, y: y), animated: false)
        }
    }
}
