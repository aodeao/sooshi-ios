import Foundation

enum APIError: LocalizedError {
    case notLoggedIn
    case badURL
    case http(Int, String)
    case decoding(String)

    var errorDescription: String? {
        switch self {
        case .notLoggedIn: return "还没登录"
        case .badURL: return "服务器地址不对"
        case let .http(code, message):
            return message.isEmpty ? "服务器返回 \(code)" : message
        case let .decoding(message): return "数据解析失败：\(message)"
        }
    }
}

/* 与 Windows 版同一个后端：登录拿 Cookie sid，其余接口都用它 */
final class APIClient {
    static let shared = APIClient()

    let session: URLSession
    private(set) var sid: String?
    private(set) var username: String?

    private enum Keys {
        static let base = "server.base"
        static let sid = "session.sid"
        static let user = "session.username"
    }

    static let defaultBase = "https://sooshi.fun"

    var baseURLString: String {
        get { UserDefaults.standard.string(forKey: Keys.base) ?? Self.defaultBase }
        set {
            var v = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            while v.hasSuffix("/") { v.removeLast() }
            UserDefaults.standard.set(v, forKey: Keys.base)
        }
    }

    var isLoggedIn: Bool { sid != nil }

    private init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 25
        cfg.timeoutIntervalForResource = 60
        cfg.httpCookieStorage = nil
        cfg.httpShouldSetCookies = false
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: cfg)

        sid = Keychain.get(Keys.sid)
        username = UserDefaults.standard.string(forKey: Keys.user)
    }

    // MARK: - 核心请求

    func perform(_ path: String,
                         method: String = "GET",
                         body: [String: Any]? = nil,
                         query: [URLQueryItem] = []) async throws -> (Data, HTTPURLResponse) {
        guard var comps = URLComponents(string: baseURLString + path) else { throw APIError.badURL }
        if !query.isEmpty { comps.queryItems = query }
        guard let url = comps.url else { throw APIError.badURL }

        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let sid { req.setValue("sid=\(sid)", forHTTPHeaderField: "Cookie") }
        if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw APIError.http(0, "") }
        if http.statusCode >= 400 {
            var message = ""
            if let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
               let err = obj["error"] as? String {
                message = err
            }
            throw APIError.http(http.statusCode, message)
        }
        return (data, http)
    }

    func object(_ data: Data) throws -> [String: Any] {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw APIError.decoding("不是 JSON 对象")
        }
        return obj
    }

    func array<T: Decodable>(_ data: Data, key: String, as type: T.Type) throws -> [T] {
        let obj = try object(data)
        guard let raw = obj[key] else { return [] }
        let encoded = try JSONSerialization.data(withJSONObject: raw)
        return (try? JSONDecoder().decode([T].self, from: encoded)) ?? []
    }

    // MARK: - 账号

    @discardableResult
    func login(username: String, password: String) async throws -> SessionUser {
        let (data, http) = try await perform("/api/login", method: "POST",
                                             body: ["username": username, "password": password, "remember": true])
        let token = Self.sidFrom(response: http)
        guard !token.isEmpty else { throw APIError.http(0, "登录成功但没拿到会话，检查服务器地址") }
        sid = token
        Keychain.set(token, for: Keys.sid)

        let obj = try object(data)
        let userObj = (obj["user"] as? [String: Any]) ?? [:]
        let user = SessionUser(id: userObj["id"] as? Int ?? 0,
                               username: userObj["username"] as? String ?? username)
        self.username = user.username
        UserDefaults.standard.set(user.username, forKey: Keys.user)
        return user
    }

    func me() async throws -> SessionUser {
        let (data, _) = try await perform("/api/me")
        let obj = try object(data)
        let userObj = (obj["user"] as? [String: Any]) ?? [:]
        guard let id = userObj["id"] as? Int else { throw APIError.notLoggedIn }
        return SessionUser(id: id, username: userObj["username"] as? String ?? (username ?? ""))
    }

    func logout() async {
        _ = try? await perform("/api/logout", method: "POST")
        clearSession()
    }

    /* 会话失效（被顶号、过期）时只清凭据，不发请求 */
    func clearSession() {
        sid = nil
        username = nil
        Keychain.delete(Keys.sid)
        UserDefaults.standard.removeObject(forKey: Keys.user)
    }

    private static func sidFrom(response: HTTPURLResponse) -> String {
        let raw: String
        if let cookie = response.value(forHTTPHeaderField: "Set-Cookie") {
            raw = cookie
        } else {
            raw = response.allHeaderFields
                .filter { ($0.key as? String)?.lowercased() == "set-cookie" }
                .map { String(describing: $0.value) }
                .joined(separator: "\n")
        }
        guard let range = raw.range(of: "sid=") else { return "" }
        let tail = raw[range.upperBound...]
        let stop = tail.firstIndex { $0 == ";" || $0 == "," || $0 == "\n" || $0 == " " }
        return String(tail[..<(stop ?? tail.endIndex)]).trimmingCharacters(in: .whitespaces)
    }

    // MARK: - 题库

    func subjects() async throws -> [Subject] {
        let (data, _) = try await perform("/api/subjects")
        return try array(data, key: "subjects", as: Subject.self)
    }

    func decks(subjectId: Int? = nil) async throws -> [Deck] {
        let query = subjectId.map { [URLQueryItem(name: "subject", value: String($0))] } ?? []
        let (data, _) = try await perform("/api/decks", query: query)
        return try array(data, key: "decks", as: Deck.self)
    }

    /// 全站共享里的卷（服务端只回 shared=1 的）
    func sharedDecks() async throws -> [Deck] {
        let (data, _) = try await perform("/api/shared/decks")
        return try array(data, key: "decks", as: Deck.self)
    }

    func questions(deckId: Int) async throws -> [Question] {
        let (data, _) = try await perform("/api/decks/\(deckId)/questions")
        return try array(data, key: "questions", as: Question.self)
    }

    // MARK: - 云盘 / 小工具（只拉清单，与 Windows 版一致）

    func drive() async throws -> [DriveFile] {
        let (data, _) = try await perform("/api/drive")
        return try array(data, key: "files", as: DriveFile.self)
    }

    func tools() async throws -> [StudyTool] {
        let (data, _) = try await perform("/api/tools")
        return try array(data, key: "tools", as: StudyTool.self)
    }
}
