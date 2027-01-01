import Foundation

/* AI 判题配置与账户安全：都在 App 里原生改，不再跳网页。 */

struct AIConfig: Decodable, Equatable {
    var baseUrl = "https://api.openai.com/v1"
    var model = "gpt-4o-mini"
    var hasKey = false
    var keyMask = ""
    var canUseShared = false
    var preferShared = false
    var sharedFrom = ""
    var sharedModel = ""
    var ownBaseUrl = "https://api.openai.com/v1"
    var ownModel = "gpt-4o-mini"
    var ownHasKey = false
    var ownKeyMask = ""

    enum CodingKeys: String, CodingKey {
        case baseUrl, model, hasKey, keyMask, canUseShared, preferShared
        case ownBaseUrl, ownModel, ownHasKey, ownKeyMask, shared
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        baseUrl = (try? c.decode(String.self, forKey: .baseUrl)) ?? baseUrl
        model = (try? c.decode(String.self, forKey: .model)) ?? model
        hasKey = (try? c.decode(Bool.self, forKey: .hasKey)) ?? false
        keyMask = (try? c.decode(String.self, forKey: .keyMask)) ?? ""
        canUseShared = (try? c.decode(Bool.self, forKey: .canUseShared)) ?? false
        preferShared = (try? c.decode(Bool.self, forKey: .preferShared)) ?? false
        ownBaseUrl = (try? c.decode(String.self, forKey: .ownBaseUrl)) ?? ownBaseUrl
        ownModel = (try? c.decode(String.self, forKey: .ownModel)) ?? ownModel
        ownHasKey = (try? c.decode(Bool.self, forKey: .ownHasKey)) ?? false
        ownKeyMask = (try? c.decode(String.self, forKey: .ownKeyMask)) ?? ""

        if let shared = try? c.decode([String: AnyDecodable].self, forKey: .shared) {
            sharedFrom = shared["from"]?.string ?? ""
            sharedModel = shared["model"]?.string ?? ""
        }
    }
}

/// 只为解一个不确定类型的字段
struct AnyDecodable: Decodable {
    var string = ""
    init(from decoder: Decoder) throws {
        let single = try decoder.singleValueContainer()
        if let s = try? single.decode(String.self) { string = s }
        else if let i = try? single.decode(Int.self) { string = "\(i)" }
        else if let b = try? single.decode(Bool.self) { string = b ? "1" : "0" }
    }
}

extension APIClient {

    func aiConfig() async throws -> AIConfig {
        let (data, _) = try await perform("/api/ai/config")
        return (try? JSONDecoder().decode(AIConfig.self, from: data)) ?? AIConfig()
    }

    /// 自己填 Key = 用自己的；留空就沿用原来的选择
    func saveAIConfig(baseUrl: String, model: String, apiKey: String) async throws -> AIConfig {
        var body: [String: Any] = ["baseUrl": baseUrl, "model": model]
        if !apiKey.isEmpty { body["apiKey"] = apiKey }
        let (data, _) = try await perform("/api/ai/config", method: "POST", body: body)
        return (try? JSONDecoder().decode(AIConfig.self, from: data)) ?? AIConfig()
    }

    func useSharedAI(_ on: Bool) async throws -> AIConfig {
        let (data, _) = try await perform("/api/ai/config", method: "POST", body: ["useShared": on])
        return (try? JSONDecoder().decode(AIConfig.self, from: data)) ?? AIConfig()
    }

    func changePassword(current: String, next: String) async throws {
        _ = try await perform("/api/me/password", method: "POST",
                              body: ["current": current, "next": next])
    }

    // MARK: - 资料 / 头像 / 邮箱

    @discardableResult
    func updateProfile(nickname: String, username: String) async throws -> SessionUser? {
        let (data, _) = try await perform("/api/me/profile", method: "POST",
                                          body: ["nickname": nickname, "username": username])
        let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        guard let raw = obj?["user"] else { return nil }
        let json = try JSONSerialization.data(withJSONObject: raw)
        return try? JSONDecoder().decode(SessionUser.self, from: json)
    }

    func uploadAvatar(dataUrl: String) async throws {
        _ = try await perform("/api/me/avatar", method: "POST", body: ["dataUrl": dataUrl])
    }

    func removeAvatar() async throws {
        _ = try await perform("/api/me/avatar", method: "DELETE")
    }

    func sendEmailCode(email: String) async throws -> String {
        let (data, _) = try await perform("/api/me/email/code", method: "POST", body: ["email": email])
        let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        return (obj?["devCode"] as? String) ?? (obj?["code"] as? String) ?? ""
    }

    func bindEmail(code: String) async throws {
        _ = try await perform("/api/me/email", method: "POST", body: ["code": code])
    }

    // MARK: - 登录设备

    func loginSessions() async throws -> ([LoginSession], [LoginSession]) {
        let (data, _) = try await perform("/api/sessions")
        let obj = try object(data)

        func decode(_ key: String) -> [LoginSession] {
            guard let raw = obj[key] else { return [] }
            guard let json = try? JSONSerialization.data(withJSONObject: raw) else { return [] }
            return (try? JSONDecoder().decode([LoginSession].self, from: json)) ?? []
        }

        let all = decode("sessions")
        return (decode("auto"), all.isEmpty ? [] : decode("history"))
    }

    func revokeSession(id: String) async throws {
        _ = try await perform("/api/sessions/revoke", method: "POST", body: ["id": id])
    }

    /// 勾/取消「保留登录状态」：各端同步，服务端会同时改这条会话的有效期
    func setSessionKeep(id: String, keep: Bool) async throws {
        _ = try await perform("/api/sessions/keep", method: "POST", body: ["id": id, "keep": keep])
    }
}

/// 登录设备列表里的一行
struct LoginSession: Decodable, Identifiable, Equatable {
    var id = ""
    var name = ""
    var device = "desktop"
    var keep = 0
    var createdAt = 0
    var lastSeen = 0
    var current = false

    enum CodingKeys: String, CodingKey { case id, name, device, keep, createdAt, lastSeen, current }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? ""
        name = (try? c.decode(String.self, forKey: .name)) ?? ""
        device = (try? c.decode(String.self, forKey: .device)) ?? "desktop"
        keep = (try? c.decode(Int.self, forKey: .keep)) ?? 0
        createdAt = (try? c.decode(Int.self, forKey: .createdAt)) ?? 0
        lastSeen = (try? c.decode(Int.self, forKey: .lastSeen)) ?? 0
        current = (try? c.decode(Bool.self, forKey: .current)) ?? false
    }
}
