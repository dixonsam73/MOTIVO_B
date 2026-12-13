//
//  AccountBlocks.swift
//  MOTIVO
//
//  B-51. The server calls behind `BlockList`: one table the blocker can read,
//  and two functions that are the only way to write it.
//

import Foundation

enum AccountBlocksService {
    private static func storedAccountID() -> String? {
        for key in ["supabaseUserID_v1", "backendUserID_v1"] {
            let id = Moderation.normalizedID(UserDefaults.standard.string(forKey: key))
            if !id.isEmpty { return id }
        }
        return nil
    }

    @MainActor
    static func currentAccount() -> String? {
        guard BackendEnvironment.shared.isHTTPEnabled, BackendEnvironment.shared.isConnected else { return nil }
        return storedAccountID()
    }

    static func block(_ id: String, label: String?, legacy: Bool) async -> Result<Bool, Error> {
        var payload: [String: Any] = ["p_user_id": id, "p_legacy": legacy]
        if let label, !label.isEmpty { payload["p_label"] = label }
        switch await rpc("block_account", payload) {
        case .success(let data):
            guard let active = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) as? Bool else {
                return .failure(NSError(domain: "AccountBlocks", code: 2,
                                        userInfo: [NSLocalizedDescriptionKey: "Unexpected answer to block_account"]))
            }
            return .success(active)
        case .failure(let error):
            return .failure(isMissingFunction(error) ? ServerHasNoBlocks() : error)
        }
    }

    /// PostgREST's answer when the function does not exist: 404, PGRST202.
    static func isMissingFunction(_ error: Error) -> Bool {
        guard case NetworkManager.NetworkError.httpError(let status, let body) = error else { return false }
        return status == 404 && (body ?? "").contains("PGRST202")
    }

    static func unblock(_ id: String) async -> Result<Void, Error> {
        await rpc("unblock_account", ["p_user_id": id]).map { _ in () }
    }

    /// Active blocks only. The policy returns the caller's own rows.
    static func fetch() async -> Result<[String: String], Error> {
        guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
        }
        let result = await NetworkManager.shared.request(
            path: "rest/v1/account_blocks?select=blocked_user_id,label&removed_at=is.null",
            method: "GET",
            headers: ["apikey": apiKey]
        )
        switch result {
        case .success(let data):
            guard let rows = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
                return .failure(NSError(domain: "AccountBlocks", code: 3,
                                        userInfo: [NSLocalizedDescriptionKey: "Unexpected answer to account_blocks"]))
            }
            return .success(parse(rows))
        case .failure(let error):
            return .failure(error)
        }
    }

    static func parse(_ rows: [[String: Any]]) -> [String: String] {
        var blocks: [String: String] = [:]
        for row in rows {
            let id = Moderation.normalizedID(row["blocked_user_id"] as? String)
            guard !id.isEmpty else { continue }
            blocks[id] = (row["label"] as? String) ?? ""
        }
        return blocks
    }

    private static func rpc(_ name: String, _ payload: [String: Any]) async -> Result<Data, Error> {
        do {
            let json = try JSONSerialization.data(withJSONObject: payload, options: [])
            return await NetworkManager.shared.request(path: "/rest/v1/rpc/\(name)", method: "POST",
                                                       query: nil, jsonBody: json, headers: [:])
        } catch {
            return .failure(error)
        }
    }
}

extension BlockBackend {
    static let live = BlockBackend(
        account: { AccountBlocksService.currentAccount() },
        storedAccount: {
            for key in ["supabaseUserID_v1", "backendUserID_v1"] {
                let id = Moderation.normalizedID(UserDefaults.standard.string(forKey: key))
                if !id.isEmpty { return id }
            }
            return nil
        },
        block: { await AccountBlocksService.block($0, label: $1, legacy: $2) },
        unblock: { await AccountBlocksService.unblock($0) },
        fetch: { await AccountBlocksService.fetch() },
        sever: { await FollowStore.shared.severRelationships(with: $0) },
        didChange: { await FollowStore.shared.refreshFromBackendIfPossible() }
    )
}
