import Foundation

/* 网页端用到的那些接口，补齐到原生端：统计、科目页（含全站共享）、新建/批量删除科目、
   云盘清单（含总占用）、上传/下载/删除文件、分享码兑换、模板下载。
   路径和参数与服务器上的 server.js 一一对应，别自己改名字。 */

extension APIClient {

    // MARK: - 首页统计

    func stats() async throws -> Stats {
        let (data, _) = try await perform("/api/stats")
        return (try? JSONDecoder().decode(Stats.self, from: data)) ?? Stats()
    }

    // MARK: - 题库

    /// 科目列表 + 全站共享那一份的统计
    func subjectsPage() async throws -> ([Subject], SharedBucket) {
        let (data, _) = try await perform("/api/subjects")
        let obj = try object(data)

        let subjectsRaw = obj["subjects"] ?? []
        let subjectsData = try JSONSerialization.data(withJSONObject: subjectsRaw)
        let list = (try? JSONDecoder().decode([Subject].self, from: subjectsData)) ?? []

        let sharedRaw = obj["shared"] ?? [:]
        let sharedData = try JSONSerialization.data(withJSONObject: sharedRaw)
        let shared = (try? JSONDecoder().decode(SharedBucket.self, from: sharedData)) ?? SharedBucket()

        return (list, shared)
    }

    @discardableResult
    func createSubject(name: String, isLang: Bool) async throws -> Int {
        let (data, _) = try await perform("/api/subjects", method: "POST",
                                          body: ["name": name, "isLang": isLang ? 1 : 0])
        let obj = try object(data)
        return obj["id"] as? Int ?? 0
    }

    /// 返回（科目数, 习题集数, 题目数）
    func bulkDeleteSubjects(ids: [Int]) async throws -> (Int, Int, Int) {
        let (data, _) = try await perform("/api/subjects/bulk-delete", method: "POST",
                                          body: ["ids": ids])
        let obj = try object(data)
        return (obj["subjects"] as? Int ?? 0, obj["decks"] as? Int ?? 0, obj["questions"] as? Int ?? 0)
    }

    // MARK: - 云盘

    func drivePage() async throws -> ([DriveFile], Int) {
        let (data, _) = try await perform("/api/drive")
        let obj = try object(data)
        let raw = obj["files"] ?? []
        let encoded = try JSONSerialization.data(withJSONObject: raw)
        let files = (try? JSONDecoder().decode([DriveFile].self, from: encoded)) ?? []
        let total = obj["total"] as? Int ?? files.reduce(0) { $0 + $1.size }
        return (files, total)
    }

    func uploadDrive(name: String, fileURL: URL) async throws {
        let scoped = fileURL.startAccessingSecurityScopedResource()
        defer { if scoped { fileURL.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: fileURL, options: .mappedIfSafe)
        try await uploadDrive(name: name, data: data)
    }

    func uploadDrive(name: String, data: Data) async throws {
        guard var comps = URLComponents(string: baseURLString + "/api/drive/upload") else { throw APIError.badURL }
        comps.queryItems = [URLQueryItem(name: "name", value: name)]
        guard let url = comps.url else { throw APIError.badURL }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        if let sid { req.setValue("sid=\(sid)", forHTTPHeaderField: "Cookie") }

        let (data_, resp) = try await session.upload(for: req, from: data)
        guard let http = resp as? HTTPURLResponse else { throw APIError.http(0, "") }
        if http.statusCode >= 400 {
            var message = ""
            if let obj = (try? JSONSerialization.jsonObject(with: data_)) as? [String: Any],
               let err = obj["error"] as? String { message = err }
            throw APIError.http(http.statusCode, message)
        }
    }

    func deleteDrive(id: Int) async throws {
        _ = try await perform("/api/drive/\(id)", method: "DELETE")
    }

    /// 下载到指定文件，返回本地路径
    func downloadDrive(id: Int, to directory: URL, filename: String) async throws -> URL {
        guard let url = URL(string: baseURLString + "/api/drive/\(id)/download") else { throw APIError.badURL }
        var req = URLRequest(url: url)
        if let sid { req.setValue("sid=\(sid)", forHTTPHeaderField: "Cookie") }

        let (tmp, resp) = try await session.download(for: req)
        guard let http = resp as? HTTPURLResponse, http.statusCode < 400 else {
            throw APIError.http((resp as? HTTPURLResponse)?.statusCode ?? 0, "下载失败")
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let dest = directory.appendingPathComponent(filename)
        if FileManager.default.fileExists(atPath: dest.path) {
            try? FileManager.default.removeItem(at: dest)
        }
        try FileManager.default.moveItem(at: tmp, to: dest)
        return dest
    }

    /// 模板 / 规范这类静态资源（不需要登录）
    func downloadAsset(path: String, filename: String, to directory: URL) async throws -> URL {
        guard let url = URL(string: baseURLString + path) else { throw APIError.badURL }
        let (tmp, resp) = try await session.download(from: url)
        guard let http = resp as? HTTPURLResponse, http.statusCode < 400 else {
            throw APIError.http((resp as? HTTPURLResponse)?.statusCode ?? 0, "下载失败")
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let dest = directory.appendingPathComponent(filename)
        if FileManager.default.fileExists(atPath: dest.path) {
            try? FileManager.default.removeItem(at: dest)
        }
        try FileManager.default.moveItem(at: tmp, to: dest)
        return dest
    }

    // MARK: - 分享码

    /// 分享码：SJ 试卷 / YP 云盘文件 / GJ 小工具，服务端自己认前缀
    func redeem(code: String) async throws -> [String: Any] {
        let (data, _) = try await perform("/api/redeem", method: "POST", body: ["code": code])
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
    }

    // MARK: - 小工具

    /// 网页 tools.html 那套：上传一个 .html 当工具，服务端存文件并登记
    func uploadTool(filename: String, content: String) async throws {
        _ = try await perform("/api/tools/upload", method: "POST",
                              body: ["filename": filename, "content": content])
    }

    func deleteTool(id: Int) async throws {
        _ = try await perform("/api/tools/\(id)", method: "DELETE")
    }

    // MARK: - 导出

    /// 整库导出（网页 me.html 那个「导出题库」），拿到本地 JSON 再走分享面板
    func exportDecks(to directory: URL) async throws -> URL {
        guard let url = URL(string: baseURLString + "/api/export") else { throw APIError.badURL }
        var req = URLRequest(url: url)
        if let sid { req.setValue("sid=\(sid)", forHTTPHeaderField: "Cookie") }

        let (tmp, resp) = try await session.download(for: req)
        guard let http = resp as? HTTPURLResponse, http.statusCode < 400 else {
            throw APIError.http((resp as? HTTPURLResponse)?.statusCode ?? 0, "导出失败")
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let dest = directory.appendingPathComponent("study-export.json")
        if FileManager.default.fileExists(atPath: dest.path) {
            try? FileManager.default.removeItem(at: dest)
        }
        try FileManager.default.moveItem(at: tmp, to: dest)
        return dest
    }

    // MARK: - AI 是否已绑 key（决定提示文案，不弹窗）

    func aiReady() async -> Bool {
        guard let (data, _) = try? await perform("/api/ai/config") else { return false }
        guard let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return false }
        let cfg = (obj["config"] as? [String: Any]) ?? obj
        let key = (cfg["api_key_masked"] as? String) ?? (cfg["apiKey"] as? String) ?? (cfg["api_key"] as? String) ?? ""
        return !key.isEmpty
    }
}

/* 下载目录：都丢到 App 的 Documents/downloads 下，方便用文件 App 或分享面板取走 */
enum StudyFiles {
    static var downloads: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("downloads", isDirectory: true)
    }
}
