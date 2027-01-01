import Foundation
import SwiftUI

/* 全局状态 + 同步引擎。
   同步口径与网页版一致：登录后、启动时、回到前台各拉一次，5 分钟内不重复拉；
   拉的是统计、科目（含全站共享）、卡组、每卷题目、云盘清单与总占用、小工具，全部落本地缓存，
   界面上没有手动同步按钮。
   标注 ObservableObject 即可，所有触发点都在主线程（视图 task / 后台任务回调）。 */
final class AppState: ObservableObject {
    @Published var session: SessionUser?
    @Published var subjects: [Subject] = []
    @Published var decks: [Deck] = []
    @Published var driveFiles: [DriveFile] = []
    @Published var driveTotal = 0
    @Published var sharedBucket = SharedBucket()
    @Published var stats = Stats()
    @Published var tools: [StudyTool] = []
    @Published var marks: [String: LocalMark] = [:]

    @Published var syncing = false
    @Published var syncText = ""
    @Published var lastSyncAt: Date?
    @Published var errorText: String?
    @Published var booting = true
    @Published var themeMode: ThemeMode
    @Published var serverAddress: String {
        didSet { api.baseURLString = serverAddress }
    }

    let api = APIClient.shared
    private let store = LocalStore.shared
    private var questionsCache: [Int: [Question]] = [:]

    private enum Keys {
        static let syncAt = "sync.at"
        static let syncInterval: TimeInterval = 300
    }

    init() {
        themeMode = ThemeMode.stored
        serverAddress = APIClient.shared.baseURLString
        lastSyncAt = UserDefaults.standard.object(forKey: Keys.syncAt) as? Date
        subjects = store.load("subjects", as: [Subject].self) ?? []
        decks = store.load("decks", as: [Deck].self) ?? []
        driveFiles = store.load("drive", as: [DriveFile].self) ?? []
        tools = store.load("tools", as: [StudyTool].self) ?? []
        marks = store.load("marks", as: [String: LocalMark].self) ?? [:]
        if api.isLoggedIn {
            session = SessionUser(id: 0, username: api.username ?? "我")
        }
    }

    var serverAddressText: String { serverAddress }

    /* 启动时验一下会话还有效：被别的设备顶掉、或者 sid 过期，就退回登录页 */
    @MainActor
    func restoreSession() async {
        defer { booting = false }
        guard api.isLoggedIn else { return }
        do {
            session = try await api.me()
            await sync(force: false)
        } catch {
            session = nil
            api.clearSession()
        }
    }

    @MainActor
    func login(username: String, password: String) async -> String? {
        do {
            let user = try await api.login(username: username, password: password)
            session = user
            await sync(force: true)
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    @MainActor
    func logout() async {
        await api.logout()
        session = nil
        subjects = []
        decks = []
        driveFiles = []
        driveTotal = 0
        sharedBucket = SharedBucket()
        stats = Stats()
        tools = []
        questionsCache = [:]
        marks = [:]
        store.purge()
        lastSyncAt = nil
        UserDefaults.standard.removeObject(forKey: Keys.syncAt)
    }

    // MARK: - 同步

    @MainActor
    func sync(force: Bool = false) async {
        guard session != nil else { return }
        if syncing { return }
        if !force, let last = lastSyncAt, Date().timeIntervalSince(last) < Keys.syncInterval { return }

        syncing = true
        errorText = nil
        defer {
            syncing = false
            syncText = ""
        }

        do {
            syncText = "同步统计…"
            let newStats = (try? await api.stats()) ?? stats

            syncText = "同步科目…"
            let (newSubjects, sharedNow) = try await api.subjectsPage()

            syncText = "同步卡组…"
            let newDecks = try await api.decks()

            var fresh: [Int: [Question]] = [:]
            for (index, deck) in newDecks.enumerated() {
                syncText = "同步题目 \(index + 1)/\(newDecks.count)…"
                do {
                    let list = try await api.questions(deckId: deck.id)
                    fresh[deck.id] = list
                    store.saveQuestions(list, deckId: deck.id)
                } catch {
                    /* 某一卷失败就沿用本地旧缓存，不整体失败 */
                    fresh[deck.id] = questionsCache[deck.id] ?? store.questions(deckId: deck.id) ?? []
                }
            }

            syncText = "同步云盘…"
            let (files, total) = (try? await api.drivePage()) ?? (driveFiles, driveTotal)

            syncText = "同步小工具…"
            let toolList = (try? await api.tools()) ?? tools

            subjects = newSubjects
            decks = newDecks
            driveFiles = files
            driveTotal = total
            sharedBucket = sharedNow
            stats = newStats
            tools = toolList
            questionsCache = fresh

            store.save(newSubjects, name: "subjects")
            store.save(newDecks, name: "decks")
            store.save(files, name: "drive")
            store.save(toolList, name: "tools")

            lastSyncAt = Date()
            UserDefaults.standard.set(lastSyncAt, forKey: Keys.syncAt)
        } catch {
            errorText = error.localizedDescription
        }
    }

    /* 后台刷新里跑：不节流，失败只记日志 */
    @MainActor
    func backgroundSync() async {
        await sync(force: true)
    }

    // MARK: - 分享码

    @MainActor
    func redeem(code: String) async -> (Bool, String) {
        do {
            let r = try await api.redeem(code: code)
            await sync(force: true)
            let name = (r["name"] as? String) ?? ""
            return (true, name.isEmpty ? "领取成功" : "领到了：\(name)")
        } catch {
            return (false, error.localizedDescription)
        }
    }

    // MARK: - 题目

    func questions(for deckId: Int) -> [Question] {
        if let cached = questionsCache[deckId] { return cached }
        if let disk = store.questions(deckId: deckId) {
            questionsCache[deckId] = disk
            return disk
        }
        return []
    }

    @MainActor
    func loadQuestions(deckId: Int) async -> [Question] {
        if let cached = questionsCache[deckId], !cached.isEmpty { return cached }
        if let list = try? await api.questions(deckId: deckId) {
            questionsCache[deckId] = list
            store.saveQuestions(list, deckId: deckId)
            return list
        }
        return store.questions(deckId: deckId) ?? []
    }

    func decksFor(_ subject: Subject) -> [Deck] {
        decks.filter { $0.subjectId == subject.id }
    }

    func search(_ keyword: String) -> [Question] {
        let text = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return [] }
        var hits: [Question] = []
        for deck in decks {
            for q in questions(for: deck.id) where q.stem.contains(text) || q.answer.contains(text) {
                hits.append(q)
                if hits.count >= 200 { return hits }
            }
        }
        return hits
    }

    // MARK: - 背题记录

    func mark(for questionId: Int) -> LocalMark? {
        marks[String(questionId)]
    }

    func setMark(_ grade: Int, for questionId: Int) {
        marks[String(questionId)] = LocalMark(grade: grade, at: Date())
        store.save(marks, name: "marks")
    }

    func clearMark(for questionId: Int) {
        marks.removeValue(forKey: String(questionId))
        store.save(marks, name: "marks")
    }

    var lastSyncText: String {
        guard let last = lastSyncAt else { return "还没同步过" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "MM-dd HH:mm"
        return "上次同步 " + f.string(from: last)
    }
}
