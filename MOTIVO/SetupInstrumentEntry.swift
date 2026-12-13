//
//  SetupInstrumentEntry.swift
//  MOTIVO
//
//  What the first-run setup page does with the text in the instrument field.
//  One rule for Add and for Continue (C-229): trimmed, not empty, and not a
//  name already listed, compared without regard to case.
//

import Foundation

enum SetupInstrumentEntry {

    enum Typed: Equatable {
        /// The field is empty or only spaces.
        case nothing
        /// The name is already on the list; nothing is added.
        case alreadyListed
        /// A new instrument, by its trimmed name.
        case new(String)
    }

    static func typed(_ text: String, existing: [String]) -> Typed {
        let candidate = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !candidate.isEmpty else { return .nothing }
        let listed = existing.contains {
            $0.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare(candidate) == .orderedSame
        }
        return listed ? .alreadyListed : .new(candidate)
    }

    /// Continue needs a name and an instrument, and the instrument may still
    /// be in the field: Continue adds it on the way through.
    static func canContinue(name: String, typed text: String, existing: [String]) -> Bool {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        if !existing.isEmpty { return true }
        return typed(text, existing: existing) != .nothing
    }
}
