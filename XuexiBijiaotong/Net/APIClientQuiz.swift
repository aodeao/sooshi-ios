import Foundation

/* 做题 / 背题相关的接口，路径与 server.js 完全一致：
   POST /api/attempt               出一套卷（items 里不含答案）
   POST /api/attempt/:id/check     判单题
   POST /api/attempt/:id/finish    练习模式收尾，返回整卷明细
   POST /api/attempt/:id/submit    考试模式交卷
   POST /api/review/queue          背题队列
   POST /api/review/grade          背题自评 / 艾宾浩斯评级
   POST /api/ai/grade              单题 AI 判（服务端挂了会自己回退成系统判） */

extension APIClient {

    // MARK: - 出卷

    func createAttempt(deckId: Int?,
                       count: Int,
                       mode: String,
                       onlyWrong: Bool,
                       type: String?,
                       groupByType: Bool,
                       order: String,
                       shuffleOptions: Bool) async throws -> AttemptBundle {
        var body: [String: Any] = [
            "deckId": deckId.map { $0 as Any } ?? NSNull(),
            "count": count,
            "mode": mode,
            "onlyWrong": onlyWrong,
            "groupByType": groupByType,
            "order": order,
            "shuffleOptions": shuffleOptions
        ]
        if let type, !type.isEmpty { body["type"] = type }

        let (data, _) = try await perform("/api/attempt", method: "POST", body: body)
        return (try? JSONDecoder().decode(AttemptBundle.self, from: data)) ?? AttemptBundle()
    }

    // MARK: - 判分

    func checkAttempt(attemptId: Int, questionId: Int, answer: String) async throws -> CheckResult {
        let (data, _) = try await perform("/api/attempt/\(attemptId)/check", method: "POST",
                                          body: ["questionId": questionId, "answer": answer])
        return (try? JSONDecoder().decode(CheckResult.self, from: data)) ?? CheckResult()
    }

    /// AI 复核：覆盖本次这一题的对错（服务端把 AI 结果落库）
    func aiGrade(attemptId: Int, questionId: Int, answer: String) async throws -> CheckResult {
        let (data, _) = try await perform("/api/ai/grade", method: "POST",
                                          body: ["attemptId": attemptId,
                                                 "questionId": questionId,
                                                 "answer": answer])
        return (try? JSONDecoder().decode(CheckResult.self, from: data)) ?? CheckResult()
    }

    // MARK: - 收卷

    func finishAttempt(attemptId: Int) async throws -> AttemptReport {
        let (data, _) = try await perform("/api/attempt/\(attemptId)/finish", method: "POST")
        return (try? JSONDecoder().decode(AttemptReport.self, from: data)) ?? AttemptReport()
    }

    func submitAttempt(attemptId: Int, answers: [Int: String]) async throws -> AttemptReport {
        var dict: [String: String] = [:]
        for (key, value) in answers { dict[String(key)] = value }
        let (data, _) = try await perform("/api/attempt/\(attemptId)/submit", method: "POST",
                                          body: ["answers": dict])
        return (try? JSONDecoder().decode(AttemptReport.self, from: data)) ?? AttemptReport()
    }

    // MARK: - 背题

    func reviewQueue(deckId: Int?,
                     limit: Int,
                     when: String,
                     type: String?,
                     groupByType: Bool,
                     order: String,
                     mode: String,
                     shuffleOptions: Bool) async throws -> [ReviewItem] {
        var query: [URLQueryItem] = [
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "when", value: when),
            URLQueryItem(name: "mode", value: mode),
            URLQueryItem(name: "order", value: order)
        ]
        if let deckId { query.append(URLQueryItem(name: "deck", value: String(deckId))) }
        if let type, !type.isEmpty { query.append(URLQueryItem(name: "type", value: type)) }
        if groupByType { query.append(URLQueryItem(name: "groupByType", value: "1")) }
        if shuffleOptions { query.append(URLQueryItem(name: "shuffleOptions", value: "1")) }

        let (data, _) = try await perform("/api/review/queue", query: query)
        return (try? JSONDecoder().decode(ReviewQueue.self, from: data))?.items ?? []
    }

    func reviewGrade(questionId: Int, grade: Int, mode: String) async throws {
        _ = try await perform("/api/review/grade", method: "POST",
                              body: ["questionId": questionId, "grade": grade, "mode": mode])
    }

    /// 背题页的 AI 判（只对 fill 有效，服务端不给 key 时会回退）
    func aiJudge(questionId: Int, answer: String) async throws -> CheckResult {
        let (data, _) = try await perform("/api/ai/judge", method: "POST",
                                          body: ["questionId": questionId, "answer": answer])
        return (try? JSONDecoder().decode(CheckResult.self, from: data)) ?? CheckResult()
    }

    // MARK: - 问问 AI

    /// 问问 AI：服务端按多轮对话收 messages（最后一条必须是 user），
    /// history 是这道题之前的问答，userAnswer 是学生这次的作答，一起当上下文。
    /// 口语陪练：不绑题目，给一句要练的话；heard 传机器听写的结果就变成「挑我哪儿读错了」
    func aiCoach(text: String, heard: String = "") async throws -> String {
        let (data, _) = try await perform("/api/ai/coach", method: "POST",
                                         body: ["text": text, "heard": heard])
        let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        if let err = obj["error"] as? String, !err.isEmpty { throw APIError.http(400, err) }
        return (obj["text"] as? String) ?? ""
    }

    func aiAsk(questionId: Int,
               question: String,
               history: [[String: String]] = [],
               userAnswer: String = "") async throws -> String {
        var msgs = history
        msgs.append(["role": "user", "content": question])
        var body: [String: Any] = ["questionId": questionId, "messages": msgs, "question": question]
        if !userAnswer.isEmpty { body["userAnswer"] = userAnswer }
        let (data, _) = try await perform("/api/ai/ask", method: "POST", body: body)
        guard let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return "" }
        return (obj["answer"] as? String) ?? (obj["text"] as? String) ?? ""
    }
}
