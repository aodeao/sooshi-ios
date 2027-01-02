import Foundation

/* 离线作答与补交：
   断网时交卷/判题/背题评价先落在本机，联网后按顺序补发。
   题目本身在做题时会一直留在内存里，断网也能继续做题、翻页。 */

/// 网络不通（而不是服务端业务报错）
enum NetErr {
    static func isOffline(_ error: Error) -> Bool {
        let ns = error as NSError
        if ns.domain == NSURLErrorDomain {
            /* 断网 / 超时 / 连不上 / 丢连接 */
            return [-1009, -1001, -1005, -1003, -1004, -1200].contains(ns.code)
        }
        let t = ns.localizedDescription
        return t.contains("offline") || t.contains("断") || t.contains("超时")
            || t.contains("未能连接") || t.contains("不能连接") || t.contains("timed out")
    }
}

struct OfflineJob: Codable, Identifiable {
    var id = UUID()
    var kind: String            // finish / submit / check / aiGrade / reviewGrade
    var attemptId: Int?
    var questionId: Int?
    var answers: [String: String]?
    var answer: String?
    var grade: Int?
    var mode: String?
    var at = Date()

    var label: String {
        switch kind {
        case "finish", "submit": return "交卷"
        case "check", "aiGrade": return "判题"
        case "reviewGrade": return "背题评价"
        default: return "记录"
        }
    }
}

final class OfflineStore {
    static let shared = OfflineStore()
    private let key = "offline.jobs.v1"
    private(set) var jobs: [OfflineJob] = []

    private init() { load() }

    private func load() {
        guard let d = UserDefaults.standard.data(forKey: key),
              let arr = try? JSONDecoder().decode([OfflineJob].self, from: d) else { return }
        jobs = arr
    }

    private func persist() {
        if let d = try? JSONEncoder().encode(jobs) { UserDefaults.standard.set(d, forKey: key) }
    }

    var count: Int { jobs.count }

    /// 同一题/同一卷只留最新一条：反复点提交不会攒成一堆
    func enqueue(_ job: OfflineJob) {
        jobs.removeAll { $0.kind == job.kind && $0.attemptId == job.attemptId && $0.questionId == job.questionId }
        jobs.append(job)
        persist()
    }

    func remove(_ id: UUID) {
        jobs.removeAll { $0.id == id }
        persist()
    }

    func clear() {
        jobs = []
        persist()
    }
}

enum OfflineRunner {
    private static var running = false

    /// 补偿提交：按顺序补发。业务错误（4xx）直接丢掉，别卡住整个队列
    @discardableResult
    static func flush(_ api: APIClient) async -> Int {
        guard !running, !OfflineStore.shared.jobs.isEmpty else { return 0 }
        running = true
        defer { running = false }
        var done = 0
        for job in OfflineStore.shared.jobs {
            var businessError = false
            do {
                switch job.kind {
                case "finish":
                    if let id = job.attemptId { _ = try await api.finishAttempt(attemptId: id) }
                case "submit":
                    if let id = job.attemptId {
                        var a: [Int: String] = [:]
                        for (k, v) in job.answers ?? [:] { if let n = Int(k) { a[n] = v } }
                        _ = try await api.submitAttempt(attemptId: id, answers: a)
                    }
                case "check":
                    if let id = job.attemptId, let q = job.questionId {
                        _ = try await api.checkAttempt(attemptId: id, questionId: q, answer: job.answer ?? "")
                    }
                case "aiGrade":
                    if let id = job.attemptId, let q = job.questionId {
                        _ = try await api.aiGrade(attemptId: id, questionId: q, answer: job.answer ?? "")
                    }
                case "reviewGrade":
                    if let q = job.questionId, let g = job.grade {
                        try await api.reviewGrade(questionId: q, grade: g, mode: job.mode ?? "plain")
                    }
                default:
                    businessError = true
                }
                OfflineStore.shared.remove(job.id)
                done += 1
            } catch {
                if NetErr.isOffline(error) {
                    /* 还没网，留着下次；后面的也别硬试了 */
                    break
                } else {
                    businessError = true
                }
            }
            if businessError { OfflineStore.shared.remove(job.id) }
        }
        return done
    }
}
