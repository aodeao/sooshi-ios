import Foundation

/* 账户相关的原生接口：改昵称/用户名、头像、邮箱验证码、登录设备。
   路径照 server.js，一个都不能改。 */

struct LoginSession: Decodable, Identifiable, Equatable {
    var id = ""
    var name = ""
    var device = "desktop"
    var keep = 0
    var createdAt = 0
    var lastSeen = 0
    var expires = 0
    var current = false

    enum CodingKeys: String, CodingKey { case id, name, device, keep, createdAt, lastSeen, expires, current }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? ""
        name = (try? c.decode(String.self, forKey: .name)) ?? ""
        device = (try? c.decode(String.self, forKey: .device)) ?? "desktop"
        keep = (try? c.decode(Int.self, forKey: .keep)) ?? 0
        createdAt = (try? c.decode(Int.self, forKey: .createdAt)) ?? 0
        lastSeen = (try? c.decode(Int.self, forKey: .lastSeen)) ?? 0
        expires = (try? c.decode(Int.self, forKey: .expires)) ?? 0
        current = (try? c.decode(Bool.self, forKey: .current)) ?? false
    }
}

struct LoginSessionList: Decodable, Equatable {
    var sessions: [LoginSession] = []
    var auto: [LoginSession] = []
    var history: [LoginSession] = []

    enum CodingKeys: String, CodingKey { case sessions, auto, history }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sessions = (try? c.decode([LoginSession].self, forKey: .sessions)) ?? []
        auto = (try? c.decode([LoginSession].self, forKey: .auto)) ?? []
        history = (try? c.decode([LoginSession].self, forKey: .history)) ?? []
    }
}

extension APIClient {

    // MARK: - 登录设备

    func loginSessions() async throws -> LoginSessionList {
        let (data, _) = try await perform("/api/sessions")
        return (try? JSONDecoder().decode(LoginSessionList.self, from: data)) ?? LoginSessionList()
    }

    /// 勾/取消「保留登录状态」，改完各端一起变
    func setSessionKeep(id: String, keep: Bool) async throws {
        _ = try await perform("/api/sessions/keep", method: "POST", body: ["id": id, "keep": keep])
    }

    func revokeSession(id: String) async throws {
        _ = try await perform("/api/sessions/revoke", method: "POST", body: ["id": id])
    }

    // MARK: - 资料

    func saveProfile(nickname: String, username: String) async throws -> SessionUser? {
        let (data, _) = try await perform("/api/me/profile", method: "POST",
                                          body: ["nickname": nickname, "username": username])
        if let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
           let raw = obj["user"],
           let encoded = try? JSONSerialization.data(withJSONObject: raw) {
            return try? JSONDecoder().decode(SessionUser.self, from: encoded)
        }
        return nil
    }

    func uploadAvatar(dataURL: String) async throws {
        _ = try await perform("/api/me/avatar", method: "POST", body: ["dataUrl": dataURL])
    }

    func deleteAvatar() async throws {
        _ = try await perform("/api/me/avatar", method: "DELETE")
    }

    // MARK: - 邮箱

    func sendEmailCode(email: String) async throws -> String {
        let (data, _) = try await perform("/api/me/email/code", method: "POST", body: ["email": email])
        if let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
            return (obj["devCode"] as? String) ?? (obj["code"] as? String) ?? ""
        }
        return ""
    }

    func saveEmail(email: String, code: String) async throws {
        _ = try await perform("/api/me/email", method: "POST", body: ["email": email, "code": code])
    }
}
