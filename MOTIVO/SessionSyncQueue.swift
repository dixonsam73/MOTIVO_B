//
//  SessionSyncQueue.swift
//  MOTIVO
//
//  CHANGE-ID: 20251112-SessionSyncQueue-a9e1-fix2
//  SCOPE: v7.12D — Deferred local publish queue (no networking)
//  CHANGE-ID: 20251230-SessionSyncQueue-6A-wire-preview-upload
//  SCOPE: v7.12D — Step 6A minimal real-call wiring (preview only)
//  CHANGE-ID: 20251230_210900-SessionSyncQueue-NSLogFlush
//  SCOPE: Step 7 — Ensure flush path is visible in Xcode console and always attempts upload in Backend Preview
//
//  CHANGE-ID: 20260119_132532_Step12_NotesPublishParity
//  SCOPE: Include Session.notes in backend publish queue payload (no UI changes)
//  SEARCH-TOKEN: NOTES-PUBLISH-PARITY-20260119
//

// SEARCH-TOKEN: 20260122_113000_Phase142_QueueFlushConnected

// CHANGE-ID: 20260303_092100_DeleteAccountV2_Stage2_BackendConfig_QueueStop
// SCOPE: Delete Account v2 Stage 2 — add stop/wipe hooks and reset gate for flushNow (inactive unless invoked)
// SEARCH-TOKEN: 20260303_092100-DELETE-ACCOUNT-V2-STAGE2

// CHANGE-ID: 20260130_143500_PubPrivacyFinal
// SCOPE: Decouple publish vs share: always publish session-backed post; is_public reflects Share toggle; eliminate stub posts from Share OFF.
import Foundation

/// P6-I-02 Unit 2d-1 — what happened to ONE sharing choice when it was queued.
public enum SharingChoiceSaveResult: Equatable {
    /// Written to the queue file, owned, and in the flush's hands.
    case saved
    /// No Connected identity to act as: written to the queue's QUARANTINE —
    /// held, never sent and never adopted by whoever signs in. Saved, not shared.
    case heldUnowned
    /// NOT written. Kept in memory for this session and not sent until it is
    /// saved. May be lost if Études closes first.
    case notSaved
}

@MainActor
public final class SessionSyncQueue: ObservableObject {
    public static let shared = SessionSyncQueue()

    private var isFactoryResetting: Bool = false

    /// C-87 / C-91. ACKNOWLEDGEMENT IS OWNED BY THE INTENT THAT WAS SENT.
    ///
    /// `flushNow()` snapshots `items`, awaits the network, and used to dequeue
    /// BY POST ID on success -- so an older publish's acknowledgement removed
    /// the newer unshare that C-61's last-intent replacement had put in its
    /// place, and two overlapping flushes sent the same item twice and could
    /// complete out of the member's order.
    ///
    /// Three pieces, all in-memory and main-actor, none persisted:
    ///   - `revisions` -- every enqueue gives its post a new revision; a
    ///     success dequeues only if the item is STILL the revision it sent.
    ///   - single flight -- one flush runs at a time; a caller that arrives
    ///     mid-flush waits for it and asks for another pass (`flushAgain`), so
    ///     a newer intent is sent after the older one has finished.
    ///   - `generation` -- a factory reset starts a new generation, so a flush
    ///     from before the reset can neither acknowledge nor continue.
    ///
    /// P6-I-02. The key is (OWNER, POST), not the post alone. Two identities
    /// could otherwise merge into, supersede or acknowledge one another's intent
    /// for the same post id.
    struct QueueKey: Hashable {
        let owner: String?
        let postID: UUID
    }

    private var revisions: [QueueKey: Int] = [:]
    private var nextRevision = 0
    private var generation = 0
    private var activeFlush: Task<Void, Never>?
    private var activeFlushID: UUID?
    /// The generation the running flush belongs to, so a joining caller can tell
    /// whether that flush is still able to serve its request.
    private var activeFlushGeneration = 0
    private var flushAgain = false

    /// C-61 / P4-U2a-2. WHAT THIS QUEUE ITEM ASKS FOR.
    ///
    /// The queue used to mean exactly one thing -- "publish this" -- so an
    /// UNSHARE could only ever be an immediate, fire-and-forget network call
    /// with no durable intent behind it. Measured: an offline unshare left
    /// nothing on disk and nothing retried it, so the post stayed PUBLIC.
    ///
    /// `.unshare` gives the withdrawal the same durability the publish already
    /// had: persisted to the same file, drained by the same `flushNow`, retried
    /// by the same launch/foreground trigger. No parallel subsystem.
    public enum PostOp: String, Codable {
        case publish
        case unshare
    }

    public struct PostPublishPayload: Codable, Identifiable, Equatable {
      public let id: UUID            // == postID
      public let sessionID: UUID?
      public let sessionTimestamp: Date?
      public let title: String?
      public let durationSeconds: Int?
      public let activityType: String?
      public let activityDetail: String?
      public let instrumentLabel: String?
      public let mood: Int?
      public let effort: Int?

      // Visibility: true = share with approved followers; false = owner-only
      public let isPublic: Bool

      // Step 12 (beta parity): notes
      public let notes: String?
      public let areNotesPrivate: Bool

      /// UNIT 1 — DURABLE CONSENT. Attachment ids the member explicitly
      /// authorised omitting from THIS share, after being told before it was
      /// queued that they could not be included.
      ///
      /// **Optional with a `nil` default**, the `op` precedent (P4-U2a-2), so a
      /// legacy queue file decodes unchanged and an older build ignores the key
      /// — both directions measured in `QueuePayloadCompatibilityProbe`.
      ///
      /// **The attachment's persistent private-eye state is NEVER mutated to
      /// achieve an exclusion.** That would rewrite the member's stated intent
      /// and silently un-share it for good. The consent belongs to one publish,
      /// so it travels with the publish: a retry omits exactly what was
      /// authorised, and nothing else.
      public var authorisedOmissions: [UUID]? = nil

      /// C-61 / P4-U2c. DERIVED FROM `isPublic`, NEVER SUPPLIED BY A CALLER.
      ///
      /// `op` and `isPublic` are the SAME BIT and always were: `.publish` means
      /// the post must exist AND be visible -- a private post must not exist at
      /// all (invariant 2) -- and `.unshare` means it must not exist, so its
      /// visibility is meaningless. The forbidden state `.publish` +
      /// `isPublic == false` is exactly the case where two redundant fields
      /// disagree, and it would have reached `uploadPost`, writing a private row
      /// AND uploading its attachments.
      ///
      /// There is therefore no `op:` initialiser parameter. The contradiction is
      /// not merely unlikely, it does not compile. `init(from:)` below closes
      /// the same hole for a file on disk.
      public let op: PostOp

      /// P6-I-02 — WHOSE INTENT THIS IS.
      ///
      /// Captured SYNCHRONOUSLY at the member's action, before any deferred
      /// `Task`, and never re-derived at flush time. The defect this closes is
      /// that the owner used to be read when the flush ran
      /// (`BackendShim.uploadPost`), so a queue written by A and flushed while B
      /// was signed in uploaded A's work as B.
      ///
      /// **Optional with a `nil` default**, the `op` / `authorisedOmissions`
      /// precedent, so a legacy item decodes. `nil` means UNKNOWN PROVENANCE and
      /// is quarantined — never adopted by whoever happens to be signed in.
      public var ownerUserID: String? = nil

      /// P6-I-03 / C1 — THE DURABLE IDENTITY OF ONE SAVED CHOICE. Minted when an
      /// editor prepares the choice, written into the session's handoff marker in
      /// the same Core Data save, and recorded in the queue's ledger once the
      /// queue has durably taken it. Never sent. `nil` for work created before C1
      /// or by paths that do not save a choice. Optional, the `op` precedent.
      public var choiceToken: UUID? = nil

      public init(
          id: UUID,
          sessionID: UUID?,
          sessionTimestamp: Date?,
          title: String?,
          durationSeconds: Int?,
          activityType: String?,
          activityDetail: String?,
          instrumentLabel: String?,
          mood: Int?,
          effort: Int?,
          isPublic: Bool = true,
          notes: String? = nil,
          areNotesPrivate: Bool = false,
          authorisedOmissions: [UUID]? = nil,
          ownerUserID: String? = nil
      ) {
          self.id = id
          self.sessionID = sessionID
          self.sessionTimestamp = sessionTimestamp
          self.title = title
          self.durationSeconds = durationSeconds
          self.activityType = activityType
          self.activityDetail = activityDetail
          self.instrumentLabel = instrumentLabel
          self.mood = mood
          self.effort = effort
          self.isPublic = isPublic
          self.notes = notes
          self.areNotesPrivate = areNotesPrivate
          self.authorisedOmissions = authorisedOmissions
          self.ownerUserID = ownerUserID?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
          // DERIVED. See the `op` declaration above.
          self.op = isPublic ? .publish : .unshare
      }

      /// P6-I-02. A copy bound to `owner`, for the capture site.
      public func withOwner(_ owner: String?) -> PostPublishPayload {
          var copy = self
          copy.ownerUserID = owner?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
          return copy
      }

      /// BACKWARD COMPATIBILITY IS THE WHOLE REASON THIS EXISTS. A synthesised
      /// `Codable` conformance treats `op` as required and would throw
      /// `keyNotFound` on every item written before P4-U2a-2 -- which
      /// `load(from:)` would then hand to its legacy `[UUID]` fallback, and
      /// failing that would propagate, silently discarding a queue of real
      /// pending publishes. Decoding it as optional-with-default is what keeps
      /// an existing file meaning exactly what it meant before.
      public init(from decoder: Decoder) throws {
          let c = try decoder.container(keyedBy: CodingKeys.self)
          id = try c.decode(UUID.self, forKey: .id)
          sessionID = try c.decodeIfPresent(UUID.self, forKey: .sessionID)
          sessionTimestamp = try c.decodeIfPresent(Date.self, forKey: .sessionTimestamp)
          title = try c.decodeIfPresent(String.self, forKey: .title)
          durationSeconds = try c.decodeIfPresent(Int.self, forKey: .durationSeconds)
          activityType = try c.decodeIfPresent(String.self, forKey: .activityType)
          activityDetail = try c.decodeIfPresent(String.self, forKey: .activityDetail)
          instrumentLabel = try c.decodeIfPresent(String.self, forKey: .instrumentLabel)
          mood = try c.decodeIfPresent(Int.self, forKey: .mood)
          effort = try c.decodeIfPresent(Int.self, forKey: .effort)
          isPublic = try c.decodeIfPresent(Bool.self, forKey: .isPublic) ?? true
          notes = try c.decodeIfPresent(String.self, forKey: .notes)
          areNotesPrivate = try c.decodeIfPresent(Bool.self, forKey: .areNotesPrivate) ?? false
          // P4-U2c. NORMALISE, because removing the initialiser parameter
          // cannot police a file on disk -- a legacy queue file, or a
          // hand-edited one, can still assert the contradiction.
          //
          // A CONTRADICTION RESOLVES TO THE SAFE READING, NEVER TO "UPLOAD IT".
          //
          //   no op, isPublic true/absent -> .publish   (unchanged)
          //   no op, isPublic FALSE       -> .unshare   (migration, below)
          //   op present and agreeing      -> as written
          //   op publish + isPublic false  -> .unshare   (the contradiction)
          //
          // THE MIGRATION IS A DELIBERATE BEHAVIOUR CHANGE. A legacy item with
          // isPublic:false meant "publish this and demote it to private" -- the
          // pre-U2b Share-OFF behaviour. It now converges to DELETION instead,
          // which is the member's original Share-OFF intent under Phase 4's rule
          // that private content does not belong on Supabase, and is strictly
          // safer than leaving a private row. Decoding it as `.publish` would
          // either upload a private row or stick in the queue for ever.
          // UNIT 1b. This MUST be decoded explicitly: `authorisedOmissions`
          // carries a default, so a custom initialiser compiles happily without
          // touching it — and the member's consent would then be silently lost
          // on relaunch, re-prompting them or, worse, omitting nothing.
          authorisedOmissions = try c.decodeIfPresent([UUID].self, forKey: .authorisedOmissions)
          // P6-I-02. Absent means UNKNOWN, not "mine".
          ownerUserID = try c.decodeIfPresent(String.self, forKey: .ownerUserID)?
              .trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
          // C1. Explicit for the same reason as `authorisedOmissions`: a default
          // compiles without it and the token would silently vanish on relaunch.
          choiceToken = try c.decodeIfPresent(UUID.self, forKey: .choiceToken)

          let declared = try c.decodeIfPresent(PostOp.self, forKey: .op)
          op = (isPublic == false) ? .unshare : (declared ?? .publish)
      }
    }

    /// Attributable work, for EVERY owner. The dispatch boundary in `flushOnce`
    /// decides which of it may be sent now; an item belonging to an identity that
    /// is not current is HELD here, not discarded.
    @Published public private(set) var items: [PostPublishPayload] = []

    /// P6-I-02. Work whose owner cannot be established — a queue file written
    /// before this unit, or by an older build after a downgrade. **Never
    /// dispatched, never adopted, never deleted on a timer.** It leaves
    /// quarantine only through explicit owner reauthorisation, which is not built
    /// in this unit.
    @Published public private(set) var quarantined: [PostPublishPayload] = []

    /// C-242. Entries held back by a recording whose converted copy is over
    /// the limit, waiting to be shown. In memory only.
    @Published public private(set) var stuckRecordingNotices: [StuckRecordingNotice] = []
    /// Shown once per entry per launch.
    private var stuckRecordingNoticed: Set<QueueKey> = []

    /// The store's last whole-store result. **Dispatch depends on this being
    /// `.ok`**, not merely on a file decoding: after any halt the queue holds no
    /// dispatchable work and writes nothing, so a valid older file is neither
    /// dispatched nor overwritten.
    public private(set) var reconcileState: SessionSyncQueueReconcile = .ok

    private let store: SessionSyncQueueStore
    private var envelope: SessionSyncQueueEnvelope = .empty()

    /// True when a write failed and memory holds intent the disk does not. The
    /// member's newer action is NOT discarded; it simply cannot be dispatched or
    /// written until `attemptStoreRecovery()` succeeds.
    public private(set) var memoryDivergesFromDisk = false

    /// Whether memory has ever held a COMPLETE, successfully reconciled view of
    /// the store.
    ///
    /// This is what makes recovery decidable. When it is true, memory is
    /// everything disk had PLUS everything that happened since — including
    /// REMOVALS — so memory is authoritative and an older on-disk item must not
    /// come back. When it is false, the store was already halted when this
    /// process started, memory never saw what disk held, and recovery must take
    /// the union or work queued before this launch would be discarded.
    private var memoryIsAuthoritative = false

    // MARK: P6-I-03 / C1 — handoff ledger, install stream, recovery barrier

    /// The ledger as memory holds it: for each (owner, post), the token of the
    /// latest SAVED choice this queue has taken. Written into the envelope by
    /// `persist()`.
    private var handoffLedger: [String: UUID] = [:]

    /// The ledger AS LAST VERIFIED ON DISK. Only a persist that wrote and read
    /// back successfully advances it, so a failed write, a latched store or a
    /// recovery that did not persist can never make a choice look handed off —
    /// which would skip the replay that is its only way back.
    private var verifiedHandoffLedger: [String: UUID] = [:]

    /// This install's stream. Lives only in this store, which is excluded from
    /// backup, so a restored or copied phone never shares it. `verified` is the
    /// value as last read back from disk; `nil` until then.
    private var installStream: UUID?
    public private(set) var verifiedInstallStream: UUID?

    /// C1. Whether the saved-choice recovery has completed in this process.
    /// **Dispatch requires `.complete`.** It starts `.notRun` in every process.
    public enum HandoffRecoveryState: Equatable {
        case notRun
        case complete
        case blocked(String)
    }
    public private(set) var handoffRecovery: HandoffRecoveryState = .notRun

    /// Posts whose saved choice could not be replayed — undecodable, or written by
    /// another install. Their queued items are withheld from dispatch; other
    /// posts proceed.
    public private(set) var handoffBlockedPosts: Set<UUID> = []

    #if DEBUG
    /// Hosted unit tests start a process with no recovery run, and the existing
    /// suites flush directly. The barrier is therefore enforced in hosted tests
    /// ONLY when a test opts in — the C1 tests do, and exercise the real
    /// recovery. Outside hosted tests it is always enforced.
    nonisolated(unsafe) static var unitTestEnforceHandoffBarrier = false
    #endif

    private var handoffBarrierEnforced: Bool {
        #if DEBUG
        if UnitTestHost.isActive { return Self.unitTestEnforceHandoffBarrier }
        #endif
        return true
    }

    static func handoffLedgerKey(owner: String?, postID: UUID) -> String {
        "\(normalisedOwner(owner) ?? "~")|\(postID.uuidString.lowercased())"
    }

    private func noteHandoff(_ payload: PostPublishPayload) {
        guard let token = payload.choiceToken else { return }
        handoffLedger[Self.handoffLedgerKey(owner: payload.ownerUserID, postID: payload.id)] = token
    }

    /// The token durably recorded for (owner, post), or nil.
    func verifiedHandoffToken(owner: String?, postID: UUID) -> UUID? {
        verifiedHandoffLedger[Self.handoffLedgerKey(owner: owner, postID: postID)]
    }

    /// The stream a NEW saved choice is marked with — **only ever one verified on
    /// disk**. If there is none yet and the store is readable, one is created and
    /// persisted now; if that write does not verify, or the store is halted,
    /// this returns nil and the caller must NOT save the choice. A marker
    /// carrying a stream the store never kept would read as another install's
    /// after a restart, and the same-install choice would be held, not replayed.
    /// A halted store never gets a substitute: its real stream is on disk and
    /// comes back with recovery.
    func streamForNewChoice() -> UUID? {
        if let verified = verifiedInstallStream { return verified }
        guard reconcileState.isOK else { return nil }
        if installStream == nil { installStream = UUID() }
        persist()
        return verifiedInstallStream
    }

    /// Set by `SharingHandoffRecovery`. Never by anything else.
    func setHandoffRecovery(_ state: HandoffRecoveryState, blockedPosts: Set<UUID>) {
        handoffRecovery = state
        handoffBlockedPosts = blockedPosts
        BackendLogger.notice("Handoff recovery • \(state) • blocked posts=\(blockedPosts.count)")
    }

    /// A fresh saved choice for `postID` has just replaced its marker with one
    /// from this install, so whatever blocked it no longer applies.
    func unblockHandoffPost(_ postID: UUID) {
        if handoffBlockedPosts.remove(postID) != nil {
            BackendLogger.notice("Handoff block lifted by a fresh choice • postID=\(postID.uuidString)")
        }
    }

    private init() {
        self.store = SessionSyncQueueStore(root: SessionSyncQueue.storeRoot())
        reload()
    }

    /// Runs the store's whole-store reconciliation and adopts the result.
    ///
    /// There is deliberately NO `(try? load()) ?? []` here. A damaged store used
    /// to read as "no pending work", which silently discarded a member's queued
    /// publishes and owed withdrawals.
    private func reload() {
        let (state, envelope) = store.reconcile()
        reconcileState = state
        guard state.isOK, let envelope else {
            self.items = []
            self.quarantined = []
            memoryIsAuthoritative = false
            NSLog("[SessionSyncQueue] store halted • %@", state.diagnostic)
            BackendLogger.notice("Queue store halted • \(state.diagnostic)")
            return
        }
        // The same invariant on the way in: an item whose owner is absent or
        // empty is quarantined rather than admitted to the dispatchable set.
        // Nothing is discarded — it moves, it does not vanish.
        let (dispatchable, unowned) = partitionByProvenance(envelope.items)
        let held = envelope.quarantined + unowned
        var normalised = envelope
        normalised.items = dispatchable
        normalised.quarantined = held
        self.envelope = normalised
        self.items = dispatchable
        self.quarantined = held
        // C1. What disk holds IS verified: `reconcile()` wrote and read it back.
        handoffLedger = envelope.handedOff ?? [:]
        verifiedHandoffLedger = handoffLedger
        installStream = envelope.installStream
        verifiedInstallStream = envelope.installStream
        memoryIsAuthoritative = true
        for item in items { noteNewIntent(item) }
        if dispatchable.count != envelope.items.count {
            BackendLogger.notice("Queue load • \(envelope.items.count - dispatchable.count) item(s) moved to quarantine for unknown provenance")
        }
        if !quarantined.isEmpty {
            NSLog("[SessionSyncQueue] quarantined items held • count=%d", quarantined.count)
            BackendLogger.notice("Queue quarantine • held=\(quarantined.count) • not dispatchable")
        }
        // C1. A store with no stream (first run, or written before C1) gets one
        // now, so it is durable before any choice needs it.
        if installStream == nil {
            installStream = UUID()
            persist()
        }
    }

    // MARK: - Public API

    /// Returns a copy bound to `owner`. Used at the capture site, so the rest of
    /// the publish path cannot forget to supply it.
    /// Empty and whitespace-only are the SAME as absent: unknown provenance.
    /// Normalising in one place stops `""` slipping into `items` and behaving
    /// like an owner that merges, clears and compares.
    static func normalisedOwner(_ raw: String?) -> String? {
        guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              !trimmed.isEmpty else { return nil }
        return trimmed
    }

    /// THE DISPATCHABILITY INVARIANT, IN ONE PLACE. An item whose owner is
    /// absent or empty is held, never dispatchable. Load and recovery both go
    /// through this, so the two cannot drift: an earlier revision normalised on
    /// load only, and recovery could therefore adopt an unowned item straight
    /// into the dispatchable set.
    private func partitionByProvenance(_ raw: [PostPublishPayload]) -> (dispatchable: [PostPublishPayload], held: [PostPublishPayload]) {
        var dispatchable: [PostPublishPayload] = []
        var held: [PostPublishPayload] = []
        for item in raw {
            if let owner = Self.normalisedOwner(item.ownerUserID) {
                dispatchable.append(item.withOwner(owner))
            } else {
                held.append(item.withOwner(nil))
            }
        }
        return (dispatchable, held)
    }

    private func key(_ payload: PostPublishPayload) -> QueueKey {
        QueueKey(owner: payload.ownerUserID, postID: payload.id)
    }

    /// The identity the app is currently acting as, lowercased, or nil.
    static func currentOwner() -> String? { AuthManager.canonicalBackendUserID() }

    @discardableResult
    public func enqueue(_ payload: PostPublishPayload) -> Bool {
        // A halted store cannot make anything durable, but the member's newer
        // intent must not be thrown away either. It is retained in memory,
        // reported as NOT durable, and cannot be dispatched (the flush guard) or
        // written (the persist guard) until recovery succeeds.
        if !reconcileState.isOK {
            memoryDivergesFromDisk = true
            BackendLogger.notice("Enqueue not durable • store halted • \(reconcileState.diagnostic) • intent retained in memory only")
        }
        // P6-I-02. UNKNOWN PROVENANCE IS QUARANTINED, NEVER DISPATCHABLE.
        //
        // An earlier revision let a nil or empty owner into `items` and relied on
        // the flush filter to skip it. That is the wrong place: such an item
        // could still merge with, or be cleared alongside, real work. The
        // invariant is enforced HERE and at load, and nothing is lost.
        guard let normalisedOwner = Self.normalisedOwner(payload.ownerUserID) else {
            let held = payload.withOwner(nil)
            if let index = quarantined.firstIndex(where: { $0.id == held.id }) {
                // C1. A newer SAVED choice (it carries a token) replaces the older
                // held item for the same post, exactly as a newer intent replaces an
                // older one in `items`. Tokenless work keeps the 2a behaviour.
                if held.choiceToken != nil { quarantined[index] = held }
            } else {
                quarantined.append(held)
            }
            noteHandoff(held)
            let durable = persist()
            BackendLogger.notice("Queue quarantined • unknown provenance • postID=\(payload.id.uuidString)")
            return durable
        }
        let payload = payload.withOwner(normalisedOwner)

        // Match within the SAME OWNER only.
        if let index = items.firstIndex(where: { $0.id == payload.id && $0.ownerUserID == payload.ownerUserID }) {
            // Merge with existing item: prefer new non-nil values, otherwise keep old
            let existing = items[index]

            // isPublic is non-optional, so stub payloads (created via enqueue(postID:)) default to true.
            // We must not let a stub overwrite an explicit saved false.
            let payloadHasMetadata =
                payload.sessionID != nil ||
                payload.sessionTimestamp != nil ||
                payload.title != nil ||
                payload.durationSeconds != nil ||
                payload.activityType != nil ||
                payload.activityDetail != nil ||
                payload.instrumentLabel != nil ||
                payload.mood != nil ||
                payload.effort != nil ||
                payload.notes != nil ||
                payload.areNotesPrivate != false

            // C-61 / P4-U2a-2. LAST INTENT WINS ACROSS OPERATIONS.
            //
            // The merge below was written when every item meant "publish", so
            // its only question was which VISIBILITY to keep. It cannot answer
            // "publish or unshare?", and letting it try would resolve a
            // re-share after a withdrawal -- or a withdrawal after a re-share --
            // by a rule written for a different question entirely.
            //
            // When the operation changes, the NEWER item replaces the older one
            // outright. Only when both items agree on the operation does the
            // original visibility merge still apply.
            if payload.op != existing.op {
                items[index] = payload
                noteNewIntent(payload)
                noteHandoff(payload)
                let durable = persist()
                BackendLogger.notice("Queue intent replaced • postID=\(payload.id.uuidString) • \(existing.op.rawValue)→\(payload.op.rawValue)")
                return durable
            }

            let mergedIsPublic: Bool = {
                if payload.isPublic == false { return false }          // explicit private always wins
                if payloadHasMetadata { return true }                 // explicit metadata payload can set public
                return existing.isPublic                              // stub should not change visibility
            }()

            var merged = PostPublishPayload(
                id: existing.id,
                sessionID: payload.sessionID ?? existing.sessionID,
                sessionTimestamp: payload.sessionTimestamp ?? existing.sessionTimestamp,
                title: payload.title ?? existing.title,
                durationSeconds: payload.durationSeconds ?? existing.durationSeconds,
                activityType: payload.activityType ?? existing.activityType,
                activityDetail: payload.activityDetail ?? existing.activityDetail,
                instrumentLabel: payload.instrumentLabel ?? existing.instrumentLabel,
                mood: payload.mood ?? existing.mood,
                effort: payload.effort ?? existing.effort,
                // `op` is derived from this, so the two can no longer be
                // recombined into a contradiction here either.
                isPublic: mergedIsPublic,
                notes: payload.notes ?? existing.notes,
                areNotesPrivate: (payload.notes != nil ? payload.areNotesPrivate : existing.areNotesPrivate),
                // C-82 — the member's "Share Without It" must survive the merge.
                // A newer consent replaces the older one; an update that says
                // nothing about consent keeps it.
                authorisedOmissions: payload.authorisedOmissions ?? existing.authorisedOmissions,
                ownerUserID: existing.ownerUserID
            )
            // C1. The newer choice's identity, or the older one's if this update
            // carries none.
            merged.choiceToken = payload.choiceToken ?? existing.choiceToken
            items[index] = merged
            noteNewIntent(merged)
            noteHandoff(merged)
            let durable = persist()
            BackendLogger.notice("Queue update • postID=\(payload.id.uuidString) • total=\(items.count)")
            return durable
        } else {
            items.append(payload)
            noteNewIntent(payload)
            noteHandoff(payload)
            let durable = persist()
            BackendLogger.notice("Queue enqueue • postID=\(payload.id.uuidString) • total=\(items.count)")
            return durable
        }
    }

    /// P6-I-02. PRESERVED SIGNATURE, but it can no longer create EXECUTABLE
    /// unowned work: with no owner supplied it captures the current one, and if
    /// there is none it refuses rather than queueing something unattributable.
    /// P6-I-02 Unit 2d-1. `enqueue`, reporting what happened to THIS choice.
    ///
    /// Derived from the path the choice actually takes — the same owner test
    /// `enqueue` uses to quarantine, and `enqueue`'s own result, which is the
    /// `persist()` result for this write on every return path — never from
    /// global state. An ownerless choice is still quarantined and persisted
    /// exactly as before; it is reported as held, not as saved or as absent.
    @discardableResult
    func enqueueReportingSave(_ payload: PostPublishPayload) -> SharingChoiceSaveResult {
        let unowned = Self.normalisedOwner(payload.ownerUserID) == nil
        let durable = enqueue(payload)
        if unowned { return durable ? .heldUnowned : .notSaved }
        return durable ? .saved : .notSaved
    }

    /// P6-I-02 Unit 2d-1. Everything held in memory is also on disk. Re-read by
    /// Try Again, in case a foreground recovery has already saved the choice.
    var isFullySaved: Bool { reconcileState.isOK && !memoryDivergesFromDisk }

    /// P6-I-02 Unit 2d-1. At most ONE recovery attempt, and only when something
    /// is unsaved. It re-saves the queue and nothing else. Returns whether
    /// everything is saved afterwards.
    @discardableResult
    func recoverIfNeeded(reason: String) -> Bool {
        if isFullySaved { return true }
        let state = attemptStoreRecovery()
        let saved = state.isOK && !memoryDivergesFromDisk
        BackendLogger.notice("Queue recovery attempt • \(reason) • \(saved ? "saved" : state.diagnostic)")
        return saved
    }

    /// Why a journal delete's queue step refused.
    enum JournalDeleteSupersession: Equatable {
        case proceed
        case identityChanged
        case notSaved
    }

    /// JOURNAL DELETE. Called before local deletion: in Connected only AFTER the
    /// backend delete succeeded, in Solo with no backend call. `.proceed` means
    /// local deletion may go ahead.
    ///
    /// Every queued `.publish` for this post, OF ANY OWNER, is replaced by an
    /// `.unshare` owned by that SAME owner, so a later flush cannot re-create the
    /// deleted entry's post. The withdrawal is sent only by the existing dispatch
    /// boundary, as that owner, when that owner is current. A quarantined
    /// `.publish` becomes an `.unshare` that stays unowned and quarantined. All of
    /// it is ONE write.
    ///
    /// - The owner captured at the member's action must still be current (it may
    ///   be nil, signed out); otherwise nothing is written.
    /// - Memory answers "is a publish queued?" only once it is known to be saved:
    ///   a halted store, or an earlier write that did not take, is recovered first
    ///   and refuses if it cannot be.
    /// - C1: the replacement is in place, carries no `choiceToken`, and never
    ///   touches the handoff ledger or any marker. Removing a ledger entry would
    ///   let a surviving marker replay the publish over the withdrawal.
    /// - No owner is ever assigned: not to other owners' work, not to quarantine.
    ///
    /// U3. Posts already ACKNOWLEDGED leave no queue item, so candidate owners are
    /// also given a withdrawal ATTEMPT, appended in the same write:
    /// - every owner the durable C1 handoff ledger names for this post (evidence
    ///   that this install queued a saved choice as that owner; NOT proof that the
    ///   post was published). Malformed, unowned (`~`) and non-UUID keys are skipped;
    /// - the captured identity, only when the entry was shared (`sessionWasShared`):
    ///   a self-scoped attempt, not an inference of ownership.
    /// Every request of a withdrawal is sent as its owner and filtered on
    /// `owner_user_id`, so a candidate that does not own the post matches nothing.
    /// No owner is added that the ledger or the member's own identity does not name.
    ///
    /// Not covered: a publish already in flight. A delayed `.unshare` later
    /// deletes whatever row of that id its owner then holds.
    func supersedeQueuedPublishForJournalDelete(postID: UUID, capturedOwner: String?,
                                                sessionWasShared: Bool = false) -> JournalDeleteSupersession {
        guard Self.normalisedOwner(Self.currentOwner()) == Self.normalisedOwner(capturedOwner) else {
            BackendLogger.notice("Journal delete refused • identity changed • postID=\(postID.uuidString)")
            return .identityChanged
        }
        guard recoverIfNeeded(reason: "journal-delete") else {
            BackendLogger.notice("Journal delete refused • queue not saved • postID=\(postID.uuidString)")
            return .notSaved
        }
        func withdrawal(owner: String?) -> PostPublishPayload {
            PostPublishPayload(
                id: postID, sessionID: postID, sessionTimestamp: nil, title: nil, durationSeconds: nil,
                activityType: nil, activityDetail: nil, instrumentLabel: nil, mood: nil, effort: nil,
                isPublic: false, ownerUserID: owner
            )
        }
        var converted = 0
        for index in items.indices where items[index].id == postID && items[index].op == .publish {
            let replacement = withdrawal(owner: items[index].ownerUserID)
            items[index] = replacement
            noteNewIntent(replacement)
            converted += 1
        }
        for index in quarantined.indices where quarantined[index].id == postID && quarantined[index].op == .publish {
            quarantined[index] = withdrawal(owner: nil)
            converted += 1
        }
        // U3. Candidate owners with no item for this post get a withdrawal attempt.
        // The ledger is read only after the recovery guard above, from its
        // durable (verified) state, and is never modified.
        var candidates = Self.ledgerOwners(for: postID, in: verifiedHandoffLedger)
        if sessionWasShared, let owner = Self.normalisedOwner(capturedOwner) {
            candidates.insert(owner)
        }
        for owner in candidates.sorted() where !items.contains(where: { $0.id == postID && $0.ownerUserID == owner }) {
            let attempt = withdrawal(owner: owner)
            items.append(attempt)
            noteNewIntent(attempt)
            converted += 1
        }
        guard converted > 0 else { return .proceed }   // nothing queued or owed: no write
        guard persist() else {
            BackendLogger.notice("Journal delete refused • withdrawals not saved • postID=\(postID.uuidString)")
            return .notSaved
        }
        BackendLogger.notice("Journal delete • \(converted) queued publish(es) replaced by withdrawals • postID=\(postID.uuidString)")
        return .proceed
    }

    /// S1. The binding for the journal delete's DIRECT backend call.
    ///
    /// The same IDENTITY checks the flush's binding makes, for the same reason:
    /// every request, refresh and retry is sent as this owner or not at all. It is
    /// **not** the flush's whole gate — store health is deliberately omitted (see
    /// below). **It captures the identity
    /// GENERATION**, so an A→B→A switch or a factory reset invalidates it — owner
    /// equality alone would not, because A is A again.
    ///
    /// Returns nil when the captured owner is not a backend identity, and the caller
    /// must then send nothing.
    func journalDeleteBinding(capturedOwner: String?) -> OperationBinding? {
        let expected = Self.normalisedOwner(capturedOwner)
        let capturedGeneration = generation
        // STORE HEALTH IS DELIBERATELY NOT PART OF THIS GATE. It is the queue
        // step's business: `supersedeQueuedPublishForJournalDelete` recovers a
        // latched store or refuses with `queueNotSaved`. Gating the transport on it
        // would refuse the backend call first and make that recovery unreachable.
        return OperationBinding(expectedOwner: expected, isStillCurrent: { [weak self] in
            guard let self else { return false }
            return capturedGeneration == self.generation
                && !self.isFactoryResetting
                && Self.currentOwner() == expected
        })
    }

    /// U3. Owners the handoff ledger names for `postID`. A key is "owner|post";
    /// only a well-formed key whose post suffix matches exactly and whose owner is
    /// a normalised UUID counts. `~` (unowned) and anything malformed are skipped.
    static func ledgerOwners(for postID: UUID, in ledger: [String: UUID]) -> Set<String> {
        let suffix = postID.uuidString.lowercased()
        var owners: Set<String> = []
        for key in ledger.keys {
            let parts = key.split(separator: "|", omittingEmptySubsequences: false)
            guard parts.count == 2, parts[1] == suffix else { continue }
            let owner = String(parts[0])
            guard owner != "~", UUID(uuidString: owner) != nil, normalisedOwner(owner) == owner else { continue }
            owners.insert(owner)
        }
        return owners
    }

    /// CONVENIENCE: captures the owner AT THIS CALL. Only safe where the call is
    /// already synchronous with the member's action.
    @discardableResult
    public func enqueue(postID: UUID) -> Bool {
        enqueue(postID: postID, capturedOwner: Self.currentOwner())
    }

    /// EXPLICIT: the owner was captured earlier, by the caller.
    ///
    /// A `nil` here means "captured, and it was unknown" — it must NEVER fall
    /// back to the current identity. An earlier revision wrote
    /// `ownerUserID ?? currentOwner()`, so an explicit nil captured before a
    /// deferred `Task` silently became whoever was signed in when it ran, which
    /// is precisely the defect.
    @discardableResult
    public func enqueue(postID: UUID, capturedOwner: String?) -> Bool {
        guard let owner = Self.normalisedOwner(capturedOwner) else {
            BackendLogger.notice("Enqueue refused • unknown provenance • postID=\(postID.uuidString)")
            return false
        }
        guard items.contains(where: { $0.id == postID && $0.ownerUserID == owner }) == false else { return true }
        let payload = PostPublishPayload(id: postID, sessionID: nil, sessionTimestamp: nil, title: nil,
                                         durationSeconds: nil, activityType: nil, activityDetail: nil,
                                         instrumentLabel: nil, mood: nil, effort: nil,
                                         ownerUserID: owner)
        return enqueue(payload)
    }

    /// P6-I-02. SCOPED TO THE CURRENT OWNER. The signature is unchanged, but an
    /// ownerless request can only safely mean "mine": removing every owner's
    /// item for a post id is exactly the cross-account interference this unit
    /// exists to stop.
    public func dequeue(postID: UUID) {
        let owner = Self.currentOwner()
        items.removeAll { $0.id == postID && $0.ownerUserID == owner }
        revisions.removeValue(forKey: QueueKey(owner: owner, postID: postID))
        persist()
        BackendLogger.notice("Queue dequeue • postID=\(postID.uuidString) • total=\(items.count)")
    }

    /// Clears DISPATCHABLE work only. Quarantined items are a member's
    /// unattributable work and are never removed by a routine clear.
    public func clear() {
        items.removeAll()
        revisions.removeAll()
        stuckRecordingNotices.removeAll()
        stuckRecordingNoticed.removeAll()
        persist()
        BackendLogger.notice("Queue cleared")
    }

    /// P6-I-02. An identity change starts a new generation, so a flush already
    /// running can acknowledge nothing once the identity beneath it has changed.
    /// The queue itself is retained: a withdrawal is owed to the member and must
    /// survive signing out and back in.
    func noteIdentityChanged(reason: String) {
        generation += 1
        pruneStuckRecordingNotices()
        // THE IN-FLIGHT HANDLE IS DELIBERATELY RETAINED.
        //
        // An earlier revision set `activeFlush = nil` here. That does not stop
        // the request — it only loses the handle, so the next `flushNow()` saw
        // no active flush and started a SECOND one while A's was still
        // suspended. The generation check withholds the acknowledgement; it does
        // nothing about the concurrent request, so C-87's single flight was
        // regressed by the very call meant to protect it.
        //
        // `flushNow()` now drains whatever is running before starting anything,
        // and starts a fresh-generation pass afterwards so the wakeup a joining
        // caller asked for is not lost when the old flush stops early.
        NSLog("[SessionSyncQueue] identity changed • %@ • generation=%d", reason, generation)
        BackendLogger.notice("Queue identity changed • \(reason) • acknowledgements from the previous identity are void; any in-flight request is drained before the next flush")
    }

    /// Flush now. In Backend Preview: prints simulated upload logs and drains on success.
    /// In Local Simulation: logs and keeps items to reflect "waiting to publish".
    ///
    /// C-87. SINGLE FLIGHT. A call that arrives while a flush is running does
    /// not start a second one: it asks the running flush for another pass and
    /// waits for it, so an operation already in flight is never sent twice and
    /// a newer intent is sent only after the older operation has finished.
    public func flushNow() async {
        if isFactoryResetting {
            NSLog("[SessionSyncQueue] flushNow ignored (factory reset in progress)")
            BackendLogger.notice("Flush ignored (factory reset in progress)")
            return
        }
        // Drain whatever is running before starting anything. A flush from a
        // superseded generation stops at its next check WITHOUT honouring
        // `flushAgain`, so the joining caller's wakeup would be lost — hence the
        // loop and the generation comparison rather than a bare `return`.
        while let running = activeFlush {
            let runningGeneration = activeFlushGeneration
            flushAgain = true
            BackendLogger.notice("Flush joined the flush in progress")
            await running.value
            if runningGeneration == generation {
                // Same generation: it honoured the extra pass on our behalf.
                return
            }
            // Superseded: it drained without serving us. Loop, in case another
            // caller started one meanwhile, then start a fresh-generation flush.
        }
        let flushGeneration = generation
        activeFlushGeneration = flushGeneration
        let flushID = UUID()
        // The handle is released INSIDE the task, synchronously after its last
        // pass, so a caller arriving after that point starts a new flush rather
        // than waiting on one that has already decided to stop.
        activeFlush = Task { @MainActor in
            repeat {
                self.flushAgain = false
                await self.flushOnce(generation: flushGeneration)
            } while self.flushAgain && flushGeneration == self.generation && !self.isFactoryResetting
            if self.activeFlushID == flushID {
                self.activeFlush = nil
                self.activeFlushID = nil
            }
        }
        activeFlushID = flushID
        await activeFlush?.value
    }

    private func flushOnce(generation flushGeneration: Int) async {
        let mode = BackendEnvironment.shared.mode
        NSLog("[SessionSyncQueue] flushNow requested • mode=%@ • queued=%d", String(describing: mode), items.count)
        BackendLogger.notice("Flush requested • mode=\(String(describing: mode)) • queued=\(items.count)")

        // P6-I-02. DISPATCH DEPENDS ON A SUCCESSFUL WHOLE-STORE RECONCILIATION.
        guard reconcileState.isOK else {
            NSLog("[SessionSyncQueue] flush refused • store halted • %@", reconcileState.diagnostic)
            BackendLogger.notice("Flush refused • store halted • \(reconcileState.diagnostic)")
            return
        }

        // P6-I-03 / C1. THE RECOVERY BARRIER. Every dispatch passes through here,
        // so no caller has to remember it: until this process has replayed any
        // saved choice the queue never took, nothing is sent — otherwise an OLDER
        // queued intent for the same post could go first.
        if handoffBarrierEnforced && handoffRecovery != .complete {
            BackendLogger.notice("Flush refused • saved-choice recovery \(handoffRecovery)")
            return
        }

        if mode == .backendPreview || mode == .backendConnected {
            // THE DISPATCH BOUNDARY.
            //
            //   owner == current   -> dispatch
            //   owner != current   -> HELD. Retained, retried when its owner returns
            //   owner == nil       -> cannot occur here; unattributable work is
            //                         quarantined by the store and never reaches `items`
            //   no current owner   -> nothing dispatches
            //
            // Held is not an error: it is A's work waiting for A.
            let owner = Self.currentOwner()
            // C1. A post whose saved choice could not be replayed is withheld.
            let blocked = handoffBarrierEnforced ? handoffBlockedPosts : []
            let dispatchable = items.filter {
                $0.ownerUserID != nil && $0.ownerUserID == owner && !blocked.contains($0.id)
            }
            let held = items.count - dispatchable.count
            if held > 0 {
                BackendLogger.notice("Flush holding \(held) item(s) belonging to another identity")
            }
            let snapshot = dispatchable.map { (payload: $0, revision: revisions[key($0)] ?? 0) }
            for (payload, revision) in snapshot {
                // C-91. A reset since this flush began ends it here: nothing from
                // before the reset is sent, and nothing is acknowledged.
                guard flushGeneration == generation, !isFactoryResetting else {
                    NSLog("[SessionSyncQueue] flush stopped (superseded by factory reset)")
                    BackendLogger.notice("Flush stopped (superseded by factory reset)")
                    return
                }
                // THE HALT IS RE-CHECKED PER ITEM, NOT ONLY AT ENTRY. A write can
                // fail WHILE this flush is awaiting a request — an acknowledgement's
                // own persist is the likeliest one — and the entry guard has long
                // since passed. The remaining items of the snapshot would then be
                // dispatched from a store that is no longer a safe basis for
                // dispatch.
                guard reconcileState.isOK else {
                    NSLog("[SessionSyncQueue] flush stopped • store halted mid-flush • %@", reconcileState.diagnostic)
                    BackendLogger.notice("Flush stopped • store halted mid-flush • \(reconcileState.diagnostic) • \(items.count) item(s) retained")
                    return
                }
                // C-87. Superseded before it was sent: the next pass sends the newer intent.
                guard revisions[key(payload)] == revision else { continue }

                // P6-I-02 Unit 2b. BIND THE OPERATION TO THE OWNER OF THE WORK.
                //
                // Every request this item makes — each phase, and any retry — is
                // sent AS this owner or not at all. The gate is re-evaluated by the
                // transport before every send, refresh and retry, so an identity
                // change, a reset or a latched store stops the operation at its next
                // request rather than letting later phases go out as someone else.
                let expectedOwner = Self.normalisedOwner(payload.ownerUserID)
                guard let binding = OperationBinding(expectedOwner: expectedOwner, isStillCurrent: { [weak self] in
                    guard let self else { return false }
                    return flushGeneration == self.generation
                        && !self.isFactoryResetting
                        && self.reconcileState.isOK
                        && Self.currentOwner() == expectedOwner
                }) else {
                    // Not a backend identity. Held, never sent, never acknowledged.
                    BackendLogger.notice("Flush holding • owner is not a backend identity • postID=\(payload.id.uuidString)")
                    continue
                }

                // C-61 / P4-U2a-2. An .unshare converges to REMOVAL and is
                // dequeued only once the row is confirmed absent; anything else
                // stays queued for the next launch/foreground flush. The
                // .publish path below is untouched.
                if payload.op == .unshare {
                    let unshare = await BackendEnvironment.shared.publish.unsharePost(payload.id, binding: binding)
                    switch unshare {
                    case .success(let outcome):
                        // P6-I-02 Unit 2c. ACKNOWLEDGED FOR WHAT IT IS, AND NO MORE.
                        //
                        // None of these means "withdrawn". A publish whose outcome
                        // this client never learned can still commit after this
                        // DELETE — whether it removed a row or matched nothing —
                        // and after this acknowledgement. That is the OPEN
                        // stable-withdrawal blocker; it is not closed here.
                        //
                        // `noRowMatched` is acknowledged because refusing it would
                        // retry for ever on every never-published post, which every
                        // Share-OFF save produces. That is today's behaviour, now
                        // stated truthfully rather than logged as "converged".
                        switch outcome {
                        case .rowDeleted:
                            BackendLogger.notice("Withdrawal • owner-scoped DELETE removed the row at completion (not proof of stable absence) • postID=\(payload.id.uuidString)")
                        case .noRowMatched:
                            BackendLogger.notice("Withdrawal • owner-scoped DELETE matched no row: absent, not owned, or not yet committed — indistinguishable • postID=\(payload.id.uuidString)")
                        case .simulatedUnverified:
                            // R1-a. HELD, never acknowledged. This path sends
                            // NOTHING and is reachable in Connected mode when HTTP
                            // config is absent, so acknowledging it would drop an
                            // owed withdrawal that was never made.
                            BackendLogger.notice("Withdrawal held • SIMULATED service — nothing sent • postID=\(payload.id.uuidString)")
                            continue
                        }
                        self.acknowledge(payload, revision: revision, generation: flushGeneration)
                    case .failure(let error) where (error as? WithdrawalResultError) == .undetermined:
                        // A 2xx that is not `[]` and not exactly the requested row.
                        // Today this would have been acknowledged; it is HELD.
                        BackendLogger.notice("Withdrawal held • DELETE result undetermined • postID=\(payload.id.uuidString)")
                    case .failure(let error) where error is TransportIdentityError || error is CancellationError:
                        // P6-I-02 Unit 2b. Not sent as its owner, or cancelled: HELD.
                        // The item stays and nothing is acknowledged. Cancellation
                        // stops waiting; it does not undo what the server did.
                        BackendLogger.notice("Unshare held • postID=\(payload.id.uuidString) • \(String(describing: error))")
                    case .failure(let error):
                        // DELIBERATELY NO RETRY CAP AND NO BACKOFF. Abandoning
                        // an owed privacy withdrawal after N attempts is the
                        // wrong failure; the item stays until it converges.
                        NSLog("[SessionSyncQueue] unshare pending • postID=%@ • error=%@", payload.id.uuidString, String(describing: error))
                        BackendLogger.notice("Unshare pending • postID=\(payload.id.uuidString) • \(error.localizedDescription)")
                    }
                    continue
                }

                // S2b. The admission question, asked once by the publish SERVICE
                // just before its first transport call: is this still the current
                // intent?
                // Preparation (an audio derivative) awaits before that first call,
                // and a newer choice can land in that window.
                let intentKey = key(payload)
                let result = await BackendEnvironment.shared.publish.uploadPost(
                    payload, binding: binding,
                    admission: { [weak self] in self?.revisions[intentKey] == revision })
                switch result {
                case .success:
                    NSLog("[SessionSyncQueue] upload success • postID=%@", payload.id.uuidString)
                    BackendLogger.notice("Preview upload success • postID=\(payload.id.uuidString)")
                    self.acknowledge(payload, revision: revision, generation: flushGeneration)
                case .failure(let error) where error is PublishAdmissionError:
                    // S2b. Superseded during preparation: NOTHING was sent, so there
                    // is nothing to acknowledge and nothing to clean up. The newer
                    // intent is already in the queue and goes on the next pass.
                    // Checked before the 409 heuristic for the same reason as below.
                    BackendLogger.notice("Publish not admitted • postID=\(payload.id.uuidString) • \(String(describing: error))")
                case .failure(let error) where error is TransportIdentityError || error is CancellationError:
                    // P6-I-02 Unit 2b. CHECKED BEFORE THE DUPLICATE-409 HEURISTIC
                    // BELOW, which string-matches the error's description and treats
                    // a match as SUCCESS. An operation that was not sent as its owner
                    // is held; it can never be acknowledged as a duplicate.
                    BackendLogger.notice("Publish held • postID=\(payload.id.uuidString) • \(String(describing: error))")
                case .failure(let error) where VideoShareCopy.isTemporary(error):
                    // C-75. The video's copy was interrupted (the app left the
                    // foreground). Nothing was sent and nothing is wrong with
                    // the video: the item stays, and the next pass makes the
                    // copy again if this is still what is queued.
                    BackendLogger.notice("Publish held • video copy interrupted • postID=\(payload.id.uuidString)")
                case .failure(let error as PublishStuckRecordingError):
                    // C-242. Nothing was sent. ALSO BEFORE THE 409 HEURISTIC: the
                    // error carries the recording's name, and a name such as
                    // "Take 409 final" must never read as a duplicate and be
                    // acknowledged. The item stays queued, unchanged.
                    BackendLogger.notice("Publish stopped • \(error.isPhoto ? "photo" : error.isVideo ? "video" : "recording") \(error.reason.rawValue) • postID=\(payload.id.uuidString) • attachment=\(error.attachmentID.uuidString) • \(error.bytes)B")
                    noteStuckRecording(error, payload: payload, revision: revision)
                case .failure(let error):
                    NSLog("[SessionSyncQueue] upload failed • postID=%@ • error=%@", payload.id.uuidString, error.localizedDescription)
                    BackendLogger.notice("Preview upload failed • postID=\(payload.id.uuidString) • error=\(error.localizedDescription)")

                    // Treat HTTP 409 (duplicate primary key) as success so the queue doesn't get stuck.
                    let isHTTP409Duplicate: Bool = {
                        // Check common error representations without importing or changing other modules.
                        // 1) URLError/URLResponse wrapped types that expose a code or statusCode in the description.
                        let desc = String(describing: error)
                        if desc.contains(" 409 ") || desc.contains("status code: 409") || desc.contains("HTTP 409") || desc.contains("Code=409") {
                            return true
                        }
                        // 2) Some backends include database constraint names in the message; match common Supabase duplicate key text.
                        if desc.localizedCaseInsensitiveContains("duplicate key") || desc.localizedCaseInsensitiveContains("posts_pkey") {
                            return true
                        }
                        // 3) Also check localizedDescription as a fallback.
                        let localized = error.localizedDescription
                        if localized.contains(" 409 ") || localized.localizedCaseInsensitiveContains("duplicate key") || localized.localizedCaseInsensitiveContains("posts_pkey") || localized.contains("HTTP 409") || localized.contains("status code: 409") || localized.contains("Code=409") {
                            return true
                        }
                        return false
                    }()

                    if isHTTP409Duplicate {
                        NSLog("[SessionSyncQueue] duplicate postID %@ — treating as success", payload.id.uuidString)
                        BackendLogger.notice("Duplicate post • treating as success • postID=\(payload.id.uuidString)")
                        self.acknowledge(payload, revision: revision, generation: flushGeneration)
                    } else {
                        // Preserve semantics: failures remain queued; no retries/timers added here.
                    }
                }
            }
            NSLog("[SessionSyncQueue] flushNow completed • remaining=%d", items.count)
            BackendLogger.notice("Flush completed • remaining=\(items.count)")
        } else {
            NSLog("[SessionSyncQueue] flushNow skipped (local-simulation) • remaining=%d", items.count)
            BackendLogger.notice("Flush skipped (local-simulation) • remaining=\(items.count)")
        }
    }


    // MARK: - C-242: a recording whose converted copy is over the limit

    /// What the person is told, and exactly which queued intent it is about.
    public struct StuckRecordingNotice: Identifiable, Equatable {
        /// The post.
        public let id: UUID
        public let sessionID: UUID?
        public let attachmentID: UUID
        public let name: String
        /// What stopped it, for the wording (C-75).
        var reason: PublishStuckRecordingError.Reason = .tooLarge
        var isVideo = false
        var isPhoto = false
        let owner: String?
        /// The queued intent that failed. Any later change to the entry's
        /// queued intent has a different revision.
        let revision: Int
    }

    private func noteStuckRecording(_ error: PublishStuckRecordingError, payload: PostPublishPayload, revision: Int) {
        let k = key(payload)
        // Only for the intent that is still current, and once per entry per
        // launch: a retry of the same failure says nothing more.
        guard revisions[k] == revision, !stuckRecordingNoticed.contains(k) else { return }
        stuckRecordingNoticed.insert(k)
        stuckRecordingNotices.append(StuckRecordingNotice(
            id: payload.id, sessionID: payload.sessionID, attachmentID: error.attachmentID,
            name: error.name, reason: error.reason, isVideo: error.isVideo, isPhoto: error.isPhoto,
            owner: payload.ownerUserID, revision: revision))
    }

    /// True while the notice still describes what is queued: the same
    /// account is signed in, and the entry's queued intent is the publish
    /// that failed, not edited, withdrawn or gone since.
    func stuckRecordingIsCurrent(_ notice: StuckRecordingNotice) -> Bool {
        guard notice.owner != nil, Self.currentOwner() == notice.owner,
              let item = items.first(where: { $0.id == notice.id && $0.ownerUserID == notice.owner }),
              item.op == .publish, item.isPublic,
              revisions[key(item)] == notice.revision else { return false }
        return true
    }

    /// Drops every notice that no longer describes what is queued, so one
    /// is never shown for an entry edited, withdrawn or sent since, or for
    /// another account's entry. Run wherever a queued intent or the account
    /// changes; the views ask `currentStuckRecordingNotice` as well.
    private func pruneStuckRecordingNotices() {
        guard !stuckRecordingNotices.isEmpty else { return }
        let kept = stuckRecordingNotices.filter(stuckRecordingIsCurrent)
        if kept != stuckRecordingNotices { stuckRecordingNotices = kept }
    }

    /// The notice to show now: the first that still describes what is
    /// queued for the account signed in, or nil.
    public var currentStuckRecordingNotice: StuckRecordingNotice? {
        stuckRecordingNotices.first(where: stuckRecordingIsCurrent)
    }

    /// "Not Now": the notice goes and the queue is not touched.
    public func dismissStuckRecording(_ notice: StuckRecordingNotice) {
        stuckRecordingNotices.removeAll { $0 == notice }
    }

    /// "Open Entry": the notice goes, the queue is not touched, and the
    /// entry to open is returned only if the notice still describes what is
    /// queued. A stale notice opens nothing.
    public func entryToOpenForStuckRecording(_ notice: StuckRecordingNotice) -> UUID? {
        let current = stuckRecordingIsCurrent(notice)
        stuckRecordingNotices.removeAll { $0 == notice }
        return current ? notice.sessionID : nil
    }

    #if DEBUG && targetEnvironment(simulator)
    /// Simulator and Debug only: queues a shared entry for each of the given
    /// saved entries and raises the notice for it, as if its recording had
    /// converted over the limit, so the notice can be seen and its buttons
    /// tried. `xcrun simctl spawn <sim> defaults write
    /// com.samueldixon.motivo.dev Debug.stuckRecordingDemo_v1 -bool YES`,
    /// with `Debug.backendUserIDOverride` set to any UUID, then open the
    /// journal. Nothing is sent: the simulator has no account.
    nonisolated static let stuckRecordingDemoKey = "Debug.stuckRecordingDemo_v1"

    func raiseStuckRecordingDemo(for entries: [(sessionID: UUID, name: String)]) {
        guard let owner = Self.currentOwner() else { return }
        for entry in entries {
            // `sessionID: nil`: the demo item can carry no attachments. The
            // notice is given the entry to open directly.
            let payload = PostPublishPayload(
                id: entry.sessionID, sessionID: nil, sessionTimestamp: nil, title: "Demo",
                durationSeconds: nil, activityType: nil, activityDetail: nil,
                instrumentLabel: nil, mood: nil, effort: nil, isPublic: true
            ).withOwner(owner)
            enqueue(payload)
            guard let queued = items.first(where: { $0.id == payload.id && $0.ownerUserID == owner }),
                  let revision = revisions[key(queued)] else { continue }
            guard !stuckRecordingNoticed.contains(key(queued)) else { continue }
            stuckRecordingNoticed.insert(key(queued))
            stuckRecordingNotices.append(StuckRecordingNotice(
                id: queued.id, sessionID: entry.sessionID, attachmentID: UUID(),
                name: entry.name, owner: owner, revision: revision))
        }
    }
    #endif

    /// "Share Without It": adds this one recording to the queued entry's
    /// agreed omissions, keeping any agreed before, so the next attempt
    /// publishes the entry without it. The recording itself and its sharing
    /// choice are not touched. A notice that no longer describes what is
    /// queued changes nothing and returns false.
    @discardableResult
    public func shareWithoutStuckRecording(_ notice: StuckRecordingNotice) -> Bool {
        let current = stuckRecordingIsCurrent(notice)
        stuckRecordingNotices.removeAll { $0 == notice }
        guard current, reconcileState.isOK,
              let index = items.firstIndex(where: { $0.id == notice.id && $0.ownerUserID == notice.owner }) else {
            BackendLogger.notice("Share Without It ignored • the queued entry has changed • postID=\(notice.id.uuidString)")
            return false
        }
        var item = items[index]
        var omissions = item.authorisedOmissions ?? []
        if !omissions.contains(notice.attachmentID) { omissions.append(notice.attachmentID) }
        item.authorisedOmissions = omissions
        items[index] = item
        noteNewIntent(item)
        // A second recording in the same entry may then be named.
        stuckRecordingNoticed.remove(key(item))
        let durable = persist()
        BackendLogger.notice("Share Without It • postID=\(notice.id.uuidString) • attachment=\(notice.attachmentID.uuidString)")
        return durable
    }

    /// C-87. Every change to a post's queued intent gets a new revision, and a
    /// flush in progress is asked for another pass so that intent is sent.
    private func noteNewIntent(_ payload: PostPublishPayload) {
        nextRevision += 1
        revisions[key(payload)] = nextRevision
        pruneStuckRecordingNotices()
        if activeFlush != nil { flushAgain = true }
    }

    /// C-87 / C-91. Dequeue ONLY the intent that was actually sent, and only
    /// within the generation that sent it. A newer intent, or a reset, withholds
    /// the acknowledgement and the item stays queued.
    private func acknowledge(_ item: PostPublishPayload, revision: Int, generation flushGeneration: Int) {
        let k = key(item)
        // A latched store cannot record the removal, and dispatch should already
        // have stopped. Withholding keeps memory and disk agreeing about what is
        // still owed rather than dropping the item on a promise it cannot keep.
        guard reconcileState.isOK else {
            BackendLogger.notice("Acknowledgement withheld • postID=\(item.id.uuidString) • store halted")
            return
        }
        guard flushGeneration == generation, revisions[k] == revision else {
            BackendLogger.notice("Acknowledgement withheld • postID=\(item.id.uuidString) • superseded by a newer intent or a reset")
            return
        }
        items.removeAll { $0.id == k.postID && $0.ownerUserID == k.owner }
        revisions.removeValue(forKey: k)
        pruneStuckRecordingNotices()
        persist()
        BackendLogger.notice("Queue dequeue • postID=\(k.postID.uuidString) • total=\(items.count)")
    }

    // MARK: - Persistence

    
// MARK: - Delete Account v2 (Local Factory Reset)

/// Prevents any further flush attempts and clears queued items in-memory (best-effort).
func stopForFactoryReset() {
    isFactoryResetting = true
    // C-91. A new generation: a flush already running stops at its next check
    // and can acknowledge nothing. It is detached so a flush after re-arming
    // never waits on it.
    generation += 1
    activeFlush = nil
    activeFlushID = nil
    flushAgain = false
    items.removeAll()
    quarantined.removeAll()
    revisions.removeAll()
    // C1. The markers go with the sessions, so their ledger goes too.
    handoffLedger.removeAll()
    persist()
    NSLog("[SessionSyncQueue] stopForFactoryReset applied (items cleared)")
    BackendLogger.notice("stopForFactoryReset applied (items cleared)")
}

/// C-91. RE-ARMS the queue once the reset has finished. It used to stay disabled
/// for the rest of the process, so a member who reset and set Études up again
/// without relaunching could queue publishes that never flushed.
func resumeAfterFactoryReset() {
    isFactoryResetting = false
    NSLog("[SessionSyncQueue] resumeAfterFactoryReset applied (queue re-armed)")
    BackendLogger.notice("resumeAfterFactoryReset applied (queue re-armed)")
}

/// Deletes the on-disk queue file (best-effort). Safe to call multiple times.
func wipeOnDiskForFactoryReset() {
    // P6-I-02. The store owns every file now — current, legacy and the preserved
    // copies — and a factory reset removes all of them. Quarantined work is the
    // member's own and a reset is their explicit instruction to erase it.
    store.wipe()
    NSLog("[SessionSyncQueue] wipeOnDiskForFactoryReset ok")
    BackendLogger.notice("wipeOnDiskForFactoryReset ok")
}

/// P6-I-03 groundwork. **Reports whether the write is durable.** The previous
    /// implementation returned `Void` and swallowed its error, so a withdrawal
    /// the member had made could fail to reach disk while everything above it
    /// carried on as though it had.
    ///
    /// This unit only propagates the result to `enqueue`'s caller; acting on it
    /// in the publish flow is 2c.
    @discardableResult
    private func persist() -> Bool {
        // Once the store has halted, NOTHING writes through the normal path. An
        // earlier revision only logged a failed persist and left `reconcileState`
        // `.ok`, so a later flush still dispatched from memory and a later
        // enqueue overwrote the file the failed write had already damaged.
        guard reconcileState.isOK else { return false }
        envelope.items = items
        envelope.quarantined = quarantined
        envelope.handedOff = handoffLedger.isEmpty ? nil : handoffLedger
        envelope.installStream = installStream
        guard store.persist(envelope) else {
            // LATCH. The queue on disk is not what is in memory, so the store is
            // no longer a safe basis for dispatch.
            reconcileState = .haltReadbackMismatch
            memoryDivergesFromDisk = true
            NSLog("[SessionSyncQueue] persist FAILED • store latched • dispatch refused")
            BackendLogger.notice("Queue persist FAILED • store latched • dispatch and further writes refused until recovery")
            return false
        }
        memoryDivergesFromDisk = false
        // C1. Only now — written AND read back — do the ledger and stream count.
        verifiedHandoffLedger = handoffLedger
        verifiedInstallStream = installStream
        return true
    }

    /// EXPLICIT RECOVERY from a latched write failure.
    ///
    /// Re-runs the whole-store reconciliation and, if it succeeds, re-applies the
    /// intent held in memory — which is NEWER than anything on disk — before
    /// persisting. Nothing calls this automatically: retrying on every enqueue
    /// would hammer a broken store, and the surface that offers it to the member
    /// is out of this unit's scope.
    @discardableResult
    func attemptStoreRecovery() -> SessionSyncQueueReconcile {
        let retainedItems = items
        let retainedQuarantine = quarantined

        let (state, recovered) = store.reconcile()
        reconcileState = state
        guard state.isOK, var recovered else {
            BackendLogger.notice("Queue recovery failed • \(state.diagnostic) • in-memory intent retained")
            return state
        }

        // THE NEWER IN-MEMORY INTENT WINS — AND AN APPEND-WHAT-IS-MISSING UNION
        // DOES NOT ACHIEVE THAT.
        //
        // The earlier revision appended only retained items whose (owner, post)
        // key the file did not already carry, so for the SAME key the file won:
        // a publish persisted before the halt beat the withdrawal the member
        // made after it, which is the exact inversion this unit exists to
        // prevent. It also resurrected work memory had already acknowledged,
        // because an absent key read as "nothing to merge".
        //
        // When memory is authoritative it REPLACES the dispatchable set
        // outright: presence and ABSENCE are both intent. Only when memory never
        // saw the file — halted before this process could load it — is a union
        // correct, and then there are no in-memory removals to honour.
        if memoryIsAuthoritative {
            recovered.items = retainedItems
        } else {
            // MEMORY NEVER SAW THIS FILE, so unrelated work on it is real and is
            // kept — but where both hold the SAME (owner, post) key, memory is
            // still the newer of the two and must OVERRIDE. Appending only what
            // was missing left the older on-disk publish beating the withdrawal
            // the member made after the halt.
            var merged = recovered.items
            for item in retainedItems {
                if let index = merged.firstIndex(where: { $0.id == item.id && $0.ownerUserID == item.ownerUserID }) {
                    merged[index] = item
                } else {
                    merged.append(item)
                }
            }
            recovered.items = merged
        }
        for held in retainedQuarantine where !recovered.quarantined.contains(where: { $0.id == held.id }) {
            recovered.quarantined.append(held)
        }

        // The same invariant load applies: anything adopted from the file whose
        // owner cannot be established is quarantined, not dispatched.
        let (dispatchable, unowned) = partitionByProvenance(recovered.items)
        recovered.items = dispatchable
        for item in unowned where !recovered.quarantined.contains(where: { $0.id == item.id }) {
            recovered.quarantined.append(item)
        }

        // C1. The ledger follows the items: disk's entries, overlaid by memory's,
        // because memory's are the newer choices it is carrying. A stream already
        // durable on disk wins over one memory made up while halted; markers with
        // the made-up one are then foreign and held (fail closed).
        var ledger = recovered.handedOff ?? [:]
        for (k, v) in handoffLedger { ledger[k] = v }
        recovered.handedOff = ledger.isEmpty ? nil : ledger
        recovered.installStream = recovered.installStream ?? installStream
        handoffLedger = ledger
        installStream = recovered.installStream

        envelope = recovered
        items = recovered.items
        quarantined = recovered.quarantined

        // WORK ADOPTED FROM THE FILE HAS NO REVISION, AND WITHOUT ONE IT NEVER
        // SENDS. The flush snapshot defaults a missing revision to 0 while the
        // per-item guard compares `revisions[key] == revision` — nil against 0 —
        // so such an item is skipped on every pass, for ever. Only keys that
        // have no revision get one, so an intent already registered, and any
        // in-flight comparison depending on it, is untouched.
        for item in items where revisions[key(item)] == nil {
            noteNewIntent(item)
        }
        guard store.persist(recovered) else {
            reconcileState = .haltReadbackMismatch
            memoryDivergesFromDisk = true
            return reconcileState
        }
        memoryDivergesFromDisk = false
        memoryIsAuthoritative = true
        verifiedHandoffLedger = handoffLedger
        verifiedInstallStream = installStream
        BackendLogger.notice("Queue recovered • dispatchable=\(items.count) • quarantined=\(quarantined.count)")
        return .ok
    }

    #if DEBUG
    /// P6-I-01 precedent. TEST-ONLY, hosted test runs only.
    ///
    /// Reproduces the state a process starts in when the store was ALREADY
    /// halted at launch: nothing loaded, and memory therefore NOT a complete
    /// view of the store. It is established in `init` and there is no other
    /// route to it from a test, yet it is the branch where recovery has to merge
    /// rather than replace — so it is the branch most worth executing.
    /// C1. TEST-ONLY. What a new process sees: memory dropped, the store reloaded
    /// from disk, and the saved-choice recovery not yet run.
    func unitTestSimulateRelaunch() {
        guard UnitTestHost.isActive else { return }
        generation += 1
        activeFlush = nil
        activeFlushID = nil
        flushAgain = false
        items = []
        quarantined = []
        revisions.removeAll()
        handoffLedger = [:]
        verifiedHandoffLedger = [:]
        installStream = nil
        verifiedInstallStream = nil
        memoryDivergesFromDisk = false
        memoryIsAuthoritative = false
        handoffRecovery = .notRun
        handoffBlockedPosts = []
        reload()
    }

    func unitTestSimulateStartupHalt() {
        guard UnitTestHost.isActive else { return }
        reconcileState = .haltCorruptV2
        items = []
        quarantined = []
        revisions.removeAll()
        memoryIsAuthoritative = false
        memoryDivergesFromDisk = false
    }
    #endif

    /// P6-I-02. DECODING MOVED TO `SessionSyncQueueStore`, which validates the
    /// whole store before anything is dispatchable. The old two-shape decode is
    /// preserved there, for the preserved copies of legacy files.

    /// C-16 — the non-throwing `URL.applicationSupportDirectory` names the same
    /// directory the old `try! url(for:…, create: true)` did, so queued
    /// publishes are found where they were written. A directory that cannot be
    /// created now surfaces as `persist()`'s logged write error instead of a
    /// crash at launch. Internal only so its path can be tested.
    /// The directory both the legacy and the current queue file live in.
    static func storeRoot() -> URL {
        let fm = FileManager.default
        let dir = URL.applicationSupportDirectory.appendingPathComponent("MOTIVO", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// The CURRENT queue file. `makeFileURL()` below still names the LEGACY file
    /// and keeps its exact meaning, because existing assertions pin that path.
    static func currentFileURL() -> URL {
        storeRoot().appendingPathComponent("SessionSyncQueue_v2.json")
    }

    static func makeFileURL() -> URL {
        let fm = FileManager.default
        let dir = URL.applicationSupportDirectory
            .appendingPathComponent("MOTIVO", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("SessionSyncQueue_v1.json")
    }
}
