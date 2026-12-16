import Foundation

/// Only new direct uploads that were never submitted, or whose first batch
/// was explicitly rejected. No journal files, recipients or titles are stored.
@MainActor
final class UnusedDeliveryUploads {
    static let shared = UnusedDeliveryUploads()
    private let defaults: UserDefaults
    private var draining = Set<String>()

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    private func key(_ owner: String) -> String { "unusedDeliveryUploads_v1." + owner }

    /// A storage path is always rebuilt from a validated owner and asset.
    /// Never accept a bucket or arbitrary delete target from defaults.
    private static func valid(_ name: String) -> Bool {
        let parts = name.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 2, let id = UUID(uuidString: String(parts[0])),
              id.uuidString.lowercased() == parts[0], (1...16).contains(parts[1].count) else { return false }
        return parts[1].allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
    }

    func remember(_ file: ConnectedAttachmentUploadReference, owner: String) {
        guard UUID(uuidString: owner)?.uuidString.lowercased() == owner,
              file.storageBucket == "attachments" else { return }
        let name = String(file.storagePath.split(separator: "/").last ?? "")
        guard Self.valid(name), name.hasPrefix(file.assetID.uuidString.lowercased() + "."),
              file.storagePath == "users/\(owner)/connected/\(name)" else { return }
        var names = defaults.stringArray(forKey: key(owner)) ?? []
        guard !names.contains(name) else { return }
        names.append(name)
        defaults.set(names, forKey: key(owner))
    }

    func retry() {
        guard let owner = AuthManager.canonicalBackendUserID(),
              defaults.object(forKey: key(owner)) != nil,
              let binding = OperationBinding(expectedOwner: owner, isStillCurrent: {
                  BackendEnvironment.shared.isConnected && BackendConfig.isConfigured &&
                      AuthManager.canonicalBackendUserID() == owner
              }), binding.isStillCurrent() else { return }
        Task {
            await drain(owner: owner) { path in
                await NetworkManager.shared.boundRequest(
                    path: "storage/v1/object/attachments/" + path, method: "DELETE", binding: binding)
            }
        }
    }

    func drain(owner: String, remove: (String) async -> Result<Data, Error>) async {
        guard UUID(uuidString: owner)?.uuidString.lowercased() == owner,
              draining.insert(owner).inserted else { return }
        defer { draining.remove(owner) }
        let key = key(owner)
        var attempted = Set<String>()
        // A second abandoned upload can arrive while the first request is in flight.
        while let name = defaults.stringArray(forKey: key)?.first(where: { !attempted.contains($0) }) {
            attempted.insert(name)
            guard Self.valid(name) else { continue }
            if case .failure(let error) = await remove("users/\(owner)/connected/\(name)") {
                // Storage also returns HTTP 400 for an object already removed.
                struct Missing: Decodable { let code: String }
                guard case NetworkManager.NetworkError.httpError(let status, let body?) = error,
                      [400, 404].contains(status),
                      (try? JSONDecoder().decode(Missing.self, from: Data(body.utf8)))?.code == "NoSuchKey"
                else { continue }
            }
            let remaining = (defaults.stringArray(forKey: key) ?? []).filter { $0 != name }
            if remaining.isEmpty { defaults.removeObject(forKey: key) }
            else { defaults.set(remaining, forKey: key) }
        }
    }
}
