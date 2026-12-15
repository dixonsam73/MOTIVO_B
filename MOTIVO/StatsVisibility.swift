//
//  StatsVisibility.swift
//  MOTIVO
//
//  "Show Streaks and Totals" (Profile → Settings, off on new installs).
//  Off hides the running figures outside Insights: the home page's total,
//  the journal summary's total and streak, the Year view's month times and
//  bars, and the Practice Insight card. Insights itself, the time on each
//  entry and the Week / Month / Year choice are never hidden.
//

import Foundation

enum StatsVisibility {
    /// Stored on the device, like Show Tool Labels.
    static let key = "appSettings_showStreaksAndTotals"
    static let defaultValue = false

    /// Earlier builds ran this one-time launch task even if the person never
    /// opened Settings. Read its marker before it runs on a fresh installation.
    /// Save both defaults once so a second launch cannot change either choice.
    static func prepareForLaunch(in defaults: UserDefaults = .standard) {
        guard defaults.object(forKey: key) == nil else { return }
        defaults.set(LegacyDefaultsPurge.hasRun(in: defaults) ? true : defaultValue, forKey: key)
    }

    /// What the home page's top line reads when the figure is hidden. It
    /// stays, because it is the way into Insights from the home page.
    static let insightsLinkTitle = "Insights"

    static func homeLine(showing: Bool, summary: String) -> String {
        showing ? summary : insightsLinkTitle
    }
}
