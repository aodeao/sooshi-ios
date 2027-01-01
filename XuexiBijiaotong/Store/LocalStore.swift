import Foundation

/* 本地缓存：题库按卡组一个 JSON，云盘/工具/背题记录各一份。
   断网时列表和背题照常能翻，登录后同步再覆盖。 */
final class LocalStore {
    static let shared = LocalStore()

    private let root: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        root = base.appendingPathComponent("StudyCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    private func fileURL(_ name: String) -> URL {
        root.appendingPathComponent(name).appendingPathExtension("json")
    }

    func load<T: Decodable>(_ name: String, as type: T.Type) -> T? {
        guard let data = try? Data(contentsOf: fileURL(name)) else { return nil }
        return try? decoder.decode(T.self, from: data)
    }

    func save<T: Encodable>(_ value: T, name: String) {
        guard let data = try? encoder.encode(value) else { return }
        try? data.write(to: fileURL(name), options: .atomic)
    }

    func questions(deckId: Int) -> [Question]? {
        load("questions-\(deckId)", as: [Question].self)
    }

    func saveQuestions(_ list: [Question], deckId: Int) {
        save(list, name: "questions-\(deckId)")
    }

    func cachedDeckIds() -> [Int] {
        (try? FileManager.default.contentsOfDirectory(atPath: root.path))?
            .compactMap { name -> Int? in
                guard name.hasPrefix("questions-"), name.hasSuffix(".json") else { return nil }
                return Int(name.dropFirst("questions-".count).dropLast(".json".count))
            } ?? []
    }

    /* 退出登录后清干净，别让下一个人看到上一个人的题库 */
    func purge() {
        for name in (try? FileManager.default.contentsOfDirectory(atPath: root.path)) ?? [] {
            try? FileManager.default.removeItem(at: root.appendingPathComponent(name))
        }
    }
}
