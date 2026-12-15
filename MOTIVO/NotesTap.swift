//
//  NotesTap.swift
//  MOTIVO
//
//  C-255 — the editor's page puts the keyboard away on any tap. A tap inside
//  Notes is the person placing the cursor, and must not.
//

import CoreGraphics

enum NotesTap {
    /// Where Notes is on screen. A class, so recording it as the page scrolls
    /// changes no view state.
    final class Frame {
        var rect: CGRect = .null
    }

    /// Whether a tap on the editor's page puts the Notes keyboard away.
    /// Unknown position: it does, as it always did.
    static func dismissesKeyboard(at point: CGPoint, notesFrame: CGRect) -> Bool {
        guard !notesFrame.isNull, !notesFrame.isEmpty else { return true }
        return !notesFrame.contains(point)
    }
}
