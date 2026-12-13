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

    static func block(as account: String, _ id: String, label: String?, earlier: EarlierBlock?) async -> Result<Bool, Error> {
        var payload: [String: Any] = ["p_user_id": id, "p_as": account, "p_legacy": earlier != nil]
        if let label, !label.isEmpty { payload["p_label"] = label }
        if let decidedAt = earlier?.decidedAt { payload["p_decided_at"] = ISO8601DateFormatter().string(from: decidedAt) }
        switch await rpc("block_account", payload, as: account) {
        case .success(let data):
            guard let active = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) as? Bool else {
                return .failure(NSError(domain: "AccountBlocks", code: 2,
                                        userInfo: [NSLocalizedDescriptionKey: "Unexpected answer to block_account"]))
            }
            return .success(active)
        case .failure(let error):
            return .failure(error)
        }
    }

    static func unblock(as account: String, _ id: String) async -> Result<Void, Error> {
        await rpc("unblock_account", ["p_user_id": id, "p_as": account], as: account).map { _ in () }
    }

    /// PostgREST's answer when the function does not exist: 404, PGRST202.
    static func isMissingFunction(_ error: Error) -> Bool {
        guard case NetworkManager.NetworkError.httpError(let status, let body) = error else { return false }
        return status == 404 && (body ?? "").contains("PGRST202")
    }

    /// The functions' own refusal of an instruction sent as someone else.
    static func isAccountChanged(_ error: Error) -> Bool {
        guard case NetworkManager.NetworkError.httpError(let status, let body) = error else { return false }
        return status == 400 && (body ?? "").contains("account changed")
    }

    /// Active blocks only, and only this account's: the policy returns the
    /// caller's own rows, and the filter makes another account's answer empty
    /// instead of someone else's list.
    static func fetch(as account: String) async -> Result<[String: String], Error> {
        guard let apiKey = BackendConfig.apiToken, !apiKey.isEmpty else {
            return .failure(NSError(domain: "Backend", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing API key"]))
        }
        guard await currentAccount() == account else { return .failure(BlockAccountChanged()) }
        let result = await NetworkManager.shared.request(
            path: "rest/v1/account_blocks?select=blocked_user_id,label&removed_at=is.null&blocker_user_id=eq.\(account)",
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

    /// Refused here if the device is no longer signed in as `account`, and
    /// refused by the function itself (`p_as`) if that changes before the
    /// request is carried out.
    private static func rpc(_ name: String, _ payload: [String: Any], as account: String) async -> Result<Data, Error> {
        guard await currentAccount() == account else { return .failure(BlockAccountChanged()) }
        do {
            let json = try JSONSerialization.data(withJSONObject: payload, options: [])
            let result = await NetworkManager.shared.request(path: "/rest/v1/rpc/\(name)", method: "POST",
                                                             query: nil, jsonBody: json, headers: [:])
            guard case .failure(let error) = result else { return result }
            if isMissingFunction(error) { return .failure(ServerHasNoBlocks()) }
            if isAccountChanged(error) { return .failure(BlockAccountChanged()) }
            return .failure(error)
        } catch {
            return .failure(error)
        }
    }
}

extension BlockBackend {
    static let live = BlockBackend(
        account: { AccountBlocksService.currentAccount() },
        block: { await AccountBlocksService.block(as: $0, $1, label: $2, earlier: $3) },
        unblock: { await AccountBlocksService.unblock(as: $0, $1) },
        fetch: { await AccountBlocksService.fetch(as: $0) },
        sever: { await FollowStore.shared.severRelationships(with: $0) },
        didChange: { await FollowStore.shared.refreshFromBackendIfPossible() }
    )
}
