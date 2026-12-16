//
//  WheelSettling.swift
//  MOTIVO
//
//  C-271 — a wheel picker reports its value only once it stops turning. Save,
//  or folding Details, while a wheel was still turning kept the old value and
//  dropped the one the person had spun to. Those actions now wait for the
//  wheel to land.
//

import UIKit

@MainActor
enum WheelSettling {
    private static var waiting = false

    /// Still, and where it was at the last look: the wheel has landed and has
    /// reported its value.
    nonisolated static func hasLanded(moving: Bool, previous: [CGFloat]?, current: [CGFloat]) -> Bool {
        !moving && previous == current
    }

    /// Runs `action` now, or once every wheel on screen has stopped. A second
    /// request made while one is waiting is dropped, so Save cannot run twice.
    static func whenSettled(_ action: @escaping () -> Void) {
        guard !waiting else { return }
        guard look().moving else { action(); return }
        waiting = true
        var previous: [CGFloat]?
        var looks = 0
        // Common modes: the default mode does not run while a wheel turns.
        let timer = Timer(timeInterval: 0.05, repeats: true) { timer in
            MainActor.assumeIsolated {
                let now = look()
                looks += 1
                // Five seconds at most, then go ahead with what there is.
                if hasLanded(moving: now.moving, previous: previous, current: now.positions) || looks >= 100 {
                    timer.invalidate()
                    waiting = false
                    action()
                }
                previous = now.positions
            }
        }
        RunLoop.main.add(timer, forMode: .common)
    }

    private static func look() -> (moving: Bool, positions: [CGFloat]) {
        var columns: [UIScrollView] = []
        func collect(_ view: UIView, inWheel: Bool) {
            let inWheel = inWheel || view is UIPickerView
            if inWheel, let scroll = view as? UIScrollView { columns.append(scroll) }
            for child in view.subviews { collect(child, inWheel: inWheel) }
        }
        for scene in UIApplication.shared.connectedScenes {
            guard let scene = scene as? UIWindowScene else { continue }
            for window in scene.windows { collect(window, inWheel: false) }
        }
        return (columns.contains { $0.isTracking || $0.isDragging || $0.isDecelerating },
                columns.map(\.contentOffset.y))
    }
}
