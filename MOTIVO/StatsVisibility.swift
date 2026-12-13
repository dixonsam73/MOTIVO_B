//
//  StatsVisibility.swift
//  MOTIVO
//
//  "Show Streaks and Totals" (Profile → Settings, on by default; C-234).
//  Off hides the running figures outside Insights: the home page's total,
//  the journal summary's total and streak, the Year view's month times and
//  bars, and the Practice Insight card. Insights itself, the time on each
//  entry and the Week / Month / Year choice are never hidden.
//

import Foundation

enum StatsVisibility {
    /// Stored on the device, like Show Tool Labels.
    static let key = "appSettings_showStreaksAndTotals"
    static let defaultValue = true

    /// What the home page's top line reads when the figure is hidden. It
    /// stays, because it is the way into Insights from the home page.
    static let insightsLinkTitle = "Insights"

    static func homeLine(showing: Bool, summary: String) -> String {
        showing ? summary : insightsLinkTitle
    }
}
