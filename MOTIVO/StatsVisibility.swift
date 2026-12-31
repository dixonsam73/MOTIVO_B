//
//  StatsVisibility.swift
//  MOTIVO
//
//  "Show Streaks and Totals" (Profile → Settings, off on new installs).
//  Off hides totals on Home, in Journal Week and Month, and in the Feed.
//  It also hides the Feed streak and the Practice Insight card.
//  Journal Year, Insights and individual entry times stay visible.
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
}
