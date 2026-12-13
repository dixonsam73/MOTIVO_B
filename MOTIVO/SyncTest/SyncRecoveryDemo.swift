//
//  SyncRecoveryDemo.swift
//  MOTIVO
//
//  Debug builds on the simulator only. Debug never syncs, so the "Other
//  versions" page (C-237) cannot fill by itself there. This makes four
//  throwaway copies in a temporary file, built from the newest entry in
//  the simulator's journal, so the page, its Restore questions, Restore
//  and Dismiss can be seen with the real JournalRecovery code.
//
//  It is not compiled for a device: Restore here really does change the
//  journal it runs on. The temporary file is nowhere near the sync state
//  file, whose existence is the sync switch.
//

#if DEBUG && targetEnvironment(simulator)
import SwiftUI
import CoreData
import CloudKit

@MainActor
enum SyncRecoveryDemo {
    /// `xcrun simctl spawn <sim> defaults write com.samueldixon.motivo.dev
    /// Debug.recoveryDemo_v1 -bool YES`, then open the journal.
    nonisolated static let defaultsKey = "Debug.recoveryDemo_v1"

    static func makeStore(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext) -> JournalSyncStateStore? {
        let request = NSFetchRequest<NSManagedObject>(entityName: JournalSyncRecordType.session)
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]
        request.fetchLimit = 1
        guard let session = (try? context.fetch(request))?.first,
              let id = session.value(forKey: "id") as? UUID,
              let current = JournalRecordMapping.record(for: session, base: nil) else { return nil }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("SyncRecoveryDemo", isDirectory: true)
            .appendingPathComponent("demo-\(UUID().uuidString).json")
        let store = JournalSyncStateStore(fileURL: url)
        let subject = JournalRecoverySubject.session(session)
        let now = Date()

        // The copies differ in their notes only. An entry is a Thought when
        // it has no title, so a demo title would turn a Thought into a session.

        // 1. Text only: Restore replaces the title and notes.
        var text = JournalSyncConflict(at: now, recordName: id.uuidString, recordType: JournalSyncRecordType.session, winner: "local",
                                       localUserModifiedAt: now, serverUserModifiedAt: now.addingTimeInterval(-60),
                                       losingTitle: nil, losingNotes: "Demo notes from the other device")
        text.subject = subject
        text.displaced = ["Notes (other device)": "Demo notes from the other device"]
        text.restore = "session:\(id.uuidString)"

        // 2. A whole kept version: Restore replaces the entry.
        var whole = JournalSyncConflict(at: now.addingTimeInterval(-120), recordName: id.uuidString, recordType: JournalSyncRecordType.session, winner: "server",
                                        localUserModifiedAt: now.addingTimeInterval(-180), serverUserModifiedAt: now,
                                        losingTitle: nil, losingNotes: "Demo whole version")
        if let copy = current.copy() as? CKRecord {
            copy["notes"] = "Demo whole version" as CKRecordValue
            whole.losingRecord = JournalSyncStateStore.encodeWholeRecord(copy)
        }
        whole.subject = subject
        whole.displaced = ["Notes (this device)": "Demo whole version"]
        whole.restore = "session:\(id.uuidString)"

        // 3. Deleted on another device: Restore adds it back as a new entry.
        let goneID = UUID()
        let gone = CKRecord(recordType: JournalSyncRecordType.session, recordID: JournalRecordMapping.recordID(for: goneID))
        for key in current.allKeys() { gone[key] = current[key] }
        gone["notes"] = "Demo deleted entry" as CKRecordValue
        var deleted = JournalSyncConflict(at: now.addingTimeInterval(-240), recordName: goneID.uuidString, recordType: JournalSyncRecordType.session, winner: "deleted",
                                          localUserModifiedAt: now.addingTimeInterval(-300), serverUserModifiedAt: nil,
                                          losingTitle: nil, losingNotes: "Demo deleted entry")
        deleted.losingRecord = JournalSyncStateStore.encodeWholeRecord(gone)
        deleted.subject = "Demo deleted entry"
        deleted.displaced = ["Notes (this device)": "Demo deleted entry"]
        deleted.restore = "deleted:\(goneID.uuidString)"

        // 4. Profile name.
        var profile = JournalSyncConflict(at: now.addingTimeInterval(-360), recordName: "profile", recordType: "Profile", winner: "server",
                                          localUserModifiedAt: nil, serverUserModifiedAt: now, losingTitle: nil, losingNotes: nil)
        profile.subject = "Profile"
        profile.displaced = ["Name (this device)": "Demo Name"]
        profile.restore = "profile"

        _ = store.update { $0.conflicts = [text, whole, deleted, profile] }
        return store
    }
}

struct SyncRecoveryDemoSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var store: JournalSyncStateStore?
    @State private var tried = false

    var body: some View {
        NavigationStack {
            Group {
                if let store {
                    SyncRecoveryView(injectedStore: store)
                } else {
                    Text(tried ? "Save one entry in the journal first." : "")
                        .foregroundStyle(.secondary)
                }
            }
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
        .onAppear {
            if store == nil { store = SyncRecoveryDemo.makeStore(); tried = true }
        }
    }
}
#endif
