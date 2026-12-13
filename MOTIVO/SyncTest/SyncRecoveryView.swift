//
//  SyncRecoveryView.swift
//  MOTIVO — private iCloud sync. Compiled in every configuration; nothing
//  here runs until the person turns sync on (see JournalSyncCoordinator).
//
//  The person's view of the copies sync kept (stage J): one card per conflict
//  with the value that lost, Copy, and Restore where the app can apply it as
//  a new edit. Not a version history. The words are in SyncRecoveryCopy.
//

import SwiftUI

struct SyncRecoveryView: View {
    @State private var entries: [JournalSyncConflict] = []
    @State private var notice: String?
    /// The card whose Restore is waiting for an answer (C-237).
    @State private var confirming: JournalSyncConflict?

    /// Only the simulator's demo passes one (SyncRecoveryDemo). Everywhere
    /// else the page reads the sync state, as before.
    var injectedStore: JournalSyncStateStore? = nil

    private var store: JournalSyncStateStore? { injectedStore ?? JournalSyncCoordinator.shared.store }

    var body: some View {
        List {
            Section {
                Text(SyncRecoveryCopy.intro)
                    .font(.footnote).foregroundStyle(.secondary)
            }
            ForEach(entries) { entry in
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(entry.subject.isEmpty ? entry.recordType : entry.subject).font(.headline)
                        Text(describeWhen(entry)).font(.caption).foregroundStyle(.secondary)
                        if let restore = entry.restore, restore.hasPrefix("avatar:"),
                           let image = UIImage(contentsOfFile: String(restore.dropFirst("avatar:".count))) {
                            Image(uiImage: image).resizable().scaledToFit().frame(width: 96, height: 96).clipShape(Circle())
                        }
                        ForEach(entry.displaced.keys.sorted(), id: \.self) { key in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(SyncRecoveryCopy.caption(for: key, among: Array(entry.displaced.keys))).font(.caption).foregroundStyle(.secondary)
                                // An empty value is a cleared one: the losing edit removed the text.
                                if (entry.displaced[key] ?? "").isEmpty { Text("Cleared").font(.body).italic().foregroundStyle(.secondary) }
                                else { Text(entry.displaced[key] ?? "").font(.body).textSelection(.enabled) }
                            }
                        }
                        HStack {
                            if entry.hasRecoverableText {
                                Button("Copy") {
                                    UIPasteboard.general.string = JournalRecovery.copyText(of: entry)
                                    notice = "Copied"
                                }
                            }
                            if entry.restore != nil {
                                Button("Restore") {
                                    // Asked first only when it replaces something.
                                    if SyncRecoveryCopy.restoreQuestion(restore: entry.restore, hasWholeVersion: entry.losingRecord != nil) != nil {
                                        confirming = entry
                                    } else {
                                        restore(entry)
                                    }
                                }
                            }
                            Spacer()
                            Button("Dismiss", role: .destructive) {
                                guard let store else { return }
                                JournalRecovery.dismiss(entry, store: store)
                                reload()
                            }
                        }
                        .buttonStyle(.borderless)
                        .font(.footnote.weight(.semibold))
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle(SyncRecoveryCopy.title)
        .onAppear(perform: reload)
        .alert(question?.title ?? "", isPresented: Binding(get: { confirming != nil }, set: { if !$0 { confirming = nil } }),
               presenting: confirming) { entry in
            Button("Restore") { restore(entry) }
            Button("Cancel", role: .cancel) { }
        } message: { entry in
            Text(SyncRecoveryCopy.restoreQuestion(restore: entry.restore, hasWholeVersion: entry.losingRecord != nil)?.message ?? "")
        }
        .alert(notice ?? "", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("OK") { notice = nil }
        }
    }

    private var question: SyncRecoveryCopy.Question? {
        guard let confirming else { return nil }
        return SyncRecoveryCopy.restoreQuestion(restore: confirming.restore, hasWholeVersion: confirming.losingRecord != nil)
    }

    /// Unchanged: the same call as before. Success now reads "Restored".
    private func restore(_ entry: JournalSyncConflict) {
        guard let store else { return }
        switch JournalRecovery.restore(entry, store: store) {
        case .restored: notice = SyncRecoveryCopy.restored
        case .failed(let text): notice = text
        }
        reload()
    }

    private func reload() {
        guard let store else { entries = []; return }
        entries = JournalRecovery.entries(store: store)
    }

    private func describeWhen(_ entry: JournalSyncConflict) -> String {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short
        return "\(SyncRecoveryCopy.label(restore: entry.restore, winner: entry.winner)) · \(f.string(from: entry.at))"
    }
}
