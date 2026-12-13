//
//  VideoRecordingLimit.swift
//  MOTIVO
//
//  The longest a video take can be, and what the recorder says when a take
//  reaches it (C-231). The limit itself is unchanged: the recorder stops by
//  its ordinary Stop path and the take is offered for review as usual.
//

import Foundation

enum VideoRecordingLimit {

    static let seconds: TimeInterval = 15 * 60

    static let message = "Recording reached the 15-minute limit. You can review and save it."

    static func reached(_ elapsed: TimeInterval) -> Bool {
        elapsed >= seconds
    }

    /// The notice after a stop, or nil. Said only when the take is really
    /// there to review, and never over a message about a fault.
    static func notice(stoppedAtLimit: Bool, takeReadyToSave: Bool, faultMessage: String?) -> String? {
        guard stoppedAtLimit, takeReadyToSave else { return nil }
        guard (faultMessage ?? "").isEmpty else { return nil }
        return message
    }
}
