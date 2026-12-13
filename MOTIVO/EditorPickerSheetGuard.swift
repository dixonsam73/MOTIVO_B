//
//  EditorPickerSheetGuard.swift
//  MOTIVO
//
//  C-238. After Done or Cancel on one of the entry editor's picker sheets
//  (Duration, Start Time, Activity, Instrument, Thread), the sheet takes
//  about half a second to leave. A tap anywhere above it in that time is
//  delivered to the leaving sheet's dimmed backdrop, which asks UIKit to
//  dismiss; the picker is already being dismissed, so the request closes
//  the sheet beneath it instead: the editor, silently, with whatever was
//  in it (seen in a backtrace: UIDimmingView ->
//  -[UISheetPresentationController _dismissFromGrabberOrDimmingViewIfPossible]).
//  isModalInPresentation on the editor does not stop it.
//
//  So touches are ignored from the moment a picker sheet is told to close
//  until it has gone. Nothing else changes: a tap or swipe outside an open
//  picker still closes just the picker.
//

import SwiftUI
import UIKit

@MainActor
enum SheetLeaveTouchShield {
    /// Longest the shield may hold if the sheet never reports it has gone.
    static let capSeconds: Double = 1.2

    private static var generation = 0
    private static var shielded: [UIWindow] = []

    static var isHolding: Bool { !shielded.isEmpty }

    static func begin() {
        generation += 1
        let mine = generation
        if shielded.isEmpty {
            shielded = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap(\.windows)
                .filter(\.isUserInteractionEnabled)
            shielded.forEach { $0.isUserInteractionEnabled = false }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + capSeconds) {
            if generation == mine { end() }
        }
    }

    static func end() {
        generation += 1
        shielded.forEach { $0.isUserInteractionEnabled = true }
        shielded = []
    }
}

extension View {
    /// For the page that presents picker sheets: `pickerUp` is true while
    /// any of them is shown. Pair with `SheetLeaveTouchShield.end()` in each
    /// sheet's `onDismiss`.
    func shieldsTouchesWhilePickerSheetLeaves(pickerUp: Bool) -> some View {
        onChange(of: pickerUp) { _, up in
            if !up { SheetLeaveTouchShield.begin() }
        }
    }
}
