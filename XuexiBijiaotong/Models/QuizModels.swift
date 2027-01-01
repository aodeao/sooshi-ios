import Foundation

/* 做题 / 背题的数据模型，字段与 server.js 的 /api/attempt、/api/attempt/:id/check、
   /api/attempt/:id/finish、/api/review/queue 一一对应。全部容错解析。 */

/* ---------------- 一次练习 ---------------- */

struct AttemptItem: Decodable, Identifiable, Equatable {
    var n = 0
    var id = 0
    var type = "fill"
    var stem = ""
    var options: [Choice] = []
    var aiExplain = ""
    var translation = ""
    var passage = ""
    var passageTranslation = ""
    var lang = false
    var section = ""
    var numLabel = ""

    /// 判断题后端只给标准答案 T/F，这里补成两个选项，做题/背题都能点
    var displayOptions: [Choice] {
        if type == "judge" && options.isEmpty {
            return [Choice(key: "T", text: "正确"), Choice(key: "F", text: "错误")]
        }
        return options
    }

    enum CodingKeys: String, CodingKey {
        case n, id, type, stem, options, aiExplain, translation
        case passage, passageTranslation, lang, section, numLabel
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        n = (try? c.decode(Int.self, forKey: .n)) ?? 0
        id = (try? c.decode(Int.self, forKey: .id)) ?? 0
        type = (try? c.decode(String.self, forKey: .type)) ?? "fill"
        stem = (try? c.decode(String.self, forKey: .stem)) ?? ""
        options = (try? c.decode([Choice].self, forKey: .options)) ?? []
        aiExplain = (try? c.decode(String.self, forKey: .aiExplain)) ?? ""
        translation = (try? c.decode(String.self, forKey: .translation)) ?? ""
        passage = (try? c.decode(String.self, forKey: .passage)) ?? ""
        passageTranslation = (try? c.decode(String.self, forKey: .passageTranslation)) ?? ""
        section = (try? c.decode(String.self, forKey: .section)) ?? ""
        numLabel = (try? c.decode(String.self, forKey: .numLabel)) ?? ""
        if let b = try? c.decode(Bool.self, forKey: .lang) {
            lang = b
        } else if let i = try? c.decode(Int.self, forKey: .lang) {
            lang = i != 0
        } else {
            lang = false
        }
    }
}

/// 因为题量装不下而被整组舍弃的大题 / 材料
struct DroppedUnit: Decodable, Equatable {
    var title = ""
    var count = 0
}

struct AttemptBundle: Decodable, Equatable {
    var attemptId = 0
    var mode = "practice"
    var items: [AttemptItem] = []
    var dropped: [DroppedUnit] = []

    enum CodingKeys: String, CodingKey { case attemptId, mode, items, dropped }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        attemptId = (try? c.decode(Int.self, forKey: .attemptId)) ?? 0
        mode = (try? c.decode(String.self, forKey: .mode)) ?? "practice"
        items = (try? c.decode([AttemptItem].self, forKey: .items)) ?? []
        dropped = (try? c.decode([DroppedUnit].self, forKey: .dropped)) ?? []
    }
}

/* ---------------- 判分结果 ---------------- */

struct BlankResult: Decodable, Equatable {
    var correct = false
    var answer = ""
    var user = ""

    enum CodingKeys: String, CodingKey { case correct, answer, user }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        correct = (try? c.decode(Bool.self, forKey: .correct)) ?? false
        answer = (try? c.decode(String.self, forKey: .answer)) ?? ""
        user = (try? c.decode(String.self, forKey: .user)) ?? ""
    }
}

struct CheckResult: Decodable, Equatable {
    var correct = false
    var partial = false
    var kind = ""
    var answer = ""
    var explanation = ""
    var blanks: [BlankResult] = []
    var aiComment = ""
    var fallbackMsg = ""
    var ai = false
    var fallback = false

    enum CodingKeys: String, CodingKey {
        case correct, partial, kind, answer, explanation, blanks, comment, ai, fallback
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        correct = (try? c.decode(Bool.self, forKey: .correct)) ?? false
        partial = (try? c.decode(Bool.self, forKey: .partial)) ?? false
        kind = (try? c.decode(String.self, forKey: .kind)) ?? ""
        answer = (try? c.decode(String.self, forKey: .answer)) ?? ""
        explanation = (try? c.decode(String.self, forKey: .explanation)) ?? ""
        blanks = (try? c.decode([BlankResult].self, forKey: .blanks)) ?? []
        aiComment = (try? c.decode(String.self, forKey: .comment)) ?? ""
        ai = (try? c.decode(Bool.self, forKey: .ai)) ?? false
        fallback = (try? c.decode(Bool.self, forKey: .fallback)) ?? false
    }
}

/* ---------------- 交卷结果 ---------------- */

struct ResultDetail: Decodable, Identifiable, Equatable {
    var questionId = 0
    var type = "fill"
    var stem = ""
    var options: [Choice] = []
    var answer = ""
    var explanation = ""
    var userAnswer = ""
    var correct = false
    var partial = false
    var blanks: [BlankResult] = []
    var kind = ""
    var passage = ""
    var passageTranslation = ""
    var translation = ""
    var aiExplain = ""
    var section = ""
    var numLabel = ""
    var lang = false

    var id: Int { questionId }

    enum CodingKeys: String, CodingKey {
        case questionId, type, stem, options, answer, explanation, userAnswer
        case correct, partial, blanks, kind, passage, passageTranslation
        case translation, aiExplain, section, numLabel, lang
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        questionId = (try? c.decode(Int.self, forKey: .questionId)) ?? 0
        type = (try? c.decode(String.self, forKey: .type)) ?? "fill"
        stem = (try? c.decode(String.self, forKey: .stem)) ?? ""
        options = (try? c.decode([Choice].self, forKey: .options)) ?? []
        answer = (try? c.decode(String.self, forKey: .answer)) ?? ""
        explanation = (try? c.decode(String.self, forKey: .explanation)) ?? ""
        userAnswer = (try? c.decode(String.self, forKey: .userAnswer)) ?? ""
        correct = (try? c.decode(Bool.self, forKey: .correct)) ?? false
        partial = (try? c.decode(Bool.self, forKey: .partial)) ?? false
        blanks = (try? c.decode([BlankResult].self, forKey: .blanks)) ?? []
        kind = (try? c.decode(String.self, forKey: .kind)) ?? ""
        passage = (try? c.decode(String.self, forKey: .passage)) ?? ""
        passageTranslation = (try? c.decode(String.self, forKey: .passageTranslation)) ?? ""
        translation = (try? c.decode(String.self, forKey: .translation)) ?? ""
        aiExplain = (try? c.decode(String.self, forKey: .aiExplain)) ?? ""
        section = (try? c.decode(String.self, forKey: .section)) ?? ""
        numLabel = (try? c.decode(String.self, forKey: .numLabel)) ?? ""
        if let b = try? c.decode(Bool.self, forKey: .lang) {
            lang = b
        } else if let i = try? c.decode(Int.self, forKey: .lang) {
            lang = i != 0
        }
    }
}

struct AttemptReport: Decodable, Equatable {
    var total = 0
    var correct = 0
    var detail: [ResultDetail] = []

    enum CodingKeys: String, CodingKey { case total, correct, detail }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        total = (try? c.decode(Int.self, forKey: .total)) ?? 0
        correct = (try? c.decode(Int.self, forKey: .correct)) ?? 0
        detail = (try? c.decode([ResultDetail].self, forKey: .detail)) ?? []
    }
}

/* ---------------- 背题队列 ---------------- */

struct ReviewItem: Decodable, Identifiable, Equatable {
    var id = 0
    var deckId = 0
    var type = "fill"
    var stem = ""
    var options: [Choice] = []
    var answer = ""
    var explanation = ""
    var box = 0
    var aiExplain = ""
    var translation = ""
    var passage = ""
    var passageTranslation = ""
    var section = ""
    var numLabel = ""
    var lang = false

    var displayOptions: [Choice] {
        if type == "judge" && options.isEmpty {
            return [Choice(key: "T", text: "正确"), Choice(key: "F", text: "错误")]
        }
        return options
    }

    enum CodingKeys: String, CodingKey {
        case id, type, stem, options, answer, explanation, box, aiExplain
        case translation, passage, passageTranslation, section, numLabel, lang
        case deckId = "deck_id"
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(Int.self, forKey: .id)) ?? 0
        deckId = (try? c.decode(Int.self, forKey: .deckId)) ?? 0
        type = (try? c.decode(String.self, forKey: .type)) ?? "fill"
        stem = (try? c.decode(String.self, forKey: .stem)) ?? ""
        options = (try? c.decode([Choice].self, forKey: .options)) ?? []
        answer = (try? c.decode(String.self, forKey: .answer)) ?? ""
        explanation = (try? c.decode(String.self, forKey: .explanation)) ?? ""
        box = (try? c.decode(Int.self, forKey: .box)) ?? 0
        aiExplain = (try? c.decode(String.self, forKey: .aiExplain)) ?? ""
        translation = (try? c.decode(String.self, forKey: .translation)) ?? ""
        passage = (try? c.decode(String.self, forKey: .passage)) ?? ""
        passageTranslation = (try? c.decode(String.self, forKey: .passageTranslation)) ?? ""
        section = (try? c.decode(String.self, forKey: .section)) ?? ""
        numLabel = (try? c.decode(String.self, forKey: .numLabel)) ?? ""
        if let b = try? c.decode(Bool.self, forKey: .lang) {
            lang = b
        } else if let i = try? c.decode(Int.self, forKey: .lang) {
            lang = i != 0
        }
    }
}

struct ReviewQueue: Decodable, Equatable {
    var items: [ReviewItem] = []

    enum CodingKeys: String, CodingKey { case items }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        items = (try? c.decode([ReviewItem].self, forKey: .items)) ?? []
    }
}

/* ---------------- 题型与判分规则（与网页同一套口径） ---------------- */

enum QuizRule {

    static func typeName(_ type: String) -> String {
        switch type {
        case "single": return "单选题"
        case "multi": return "多选题"
        case "judge": return "判断题"
        case "fill": return "填空题"
        default: return "题目"
        }
    }

    static func typeShort(_ type: String) -> String {
        switch type {
        case "single": return "选"
        case "multi": return "多"
        case "judge": return "判"
        case "fill": return "填"
        default: return ""
        }
    }

    static func isMulti(_ type: String) -> Bool { type == "multi" }

    /* 题干里带空位（连续下划线 / 全角下划线 / 空括号）才算「句中挖空」 */
    static func clozeSegments(_ stem: String) -> [String] {
        var out: [String] = []
        var cur = ""
        let chars = Array(stem)
        var i = 0
        while i < chars.count {
            let ch = chars[i]

            if ch == "_" {
                var j = i
                while j < chars.count && chars[j] == "_" { j += 1 }
                if j - i >= 3 {
                    out.append(cur); cur = ""; i = j; continue
                }
                cur += String(chars[i..<j]); i = j; continue
            }

            if ch == "＿" {
                var j = i
                while j < chars.count && chars[j] == "＿" { j += 1 }
                if j - i >= 2 {
                    out.append(cur); cur = ""; i = j; continue
                }
                cur += String(chars[i..<j]); i = j; continue
            }

            if ch == "（" || ch == "(" {
                var j = i + 1
                var blank = true
                while j < chars.count && chars[j] != "）" && chars[j] != ")" {
                    if chars[j] != " " && chars[j] != "\u{3000}" { blank = false; break }
                    j += 1
                }
                if blank, j < chars.count, chars[j] == "）" || chars[j] == ")" {
                    out.append(cur); cur = ""; i = j + 1; continue
                }
            }

            cur.append(ch)
            i += 1
        }
        out.append(cur)
        return out
    }

    static func isClozeStem(_ stem: String) -> Bool { clozeSegments(stem).count > 1 }

    /* 简答 / 论述 / 翻译等需要整段书写的主观题：题干没有空位，且带主观题特征词 */
    private static let longSectionWords = ["简答", "论述", "问答", "分析", "翻译", "作文", "写作", "名词解释", "案例", "材料", "综合", "阐述"]
    private static let longStemWords = ["简述", "论述", "试述", "阐述", "列举", "概括", "分析", "解释", "说明", "什么是", "是什么", "哪些", "如何理解", "为什么", "谈谈", "谈一谈", "评价", "论证", "描述"]

    static func isLongFill(_ type: String, stem: String, section: String) -> Bool {
        guard type == "fill" else { return false }
        if isClozeStem(stem) { return false }
        if longSectionWords.contains(where: { section.contains($0) }) { return true }
        return longStemWords.contains(where: { stem.contains($0) })
    }

    /* 答案按 | ｜ ; ； 拆开，多空填空与逐空结果对齐 */
    static func splitAnswers(_ raw: String) -> [String] {
        var out: [String] = []
        var cur = ""
        for ch in raw {
            if ch == "|" || ch == "｜" || ch == ";" || ch == "；" {
                out.append(cur); cur = ""
            } else {
                cur.append(ch)
            }
        }
        out.append(cur)
        return out.map { $0.trimmingCharacters(in: .whitespaces) }
    }

    static let cnNumbers = ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]

    static func cnNumber(_ index: Int) -> String {
        if index >= 0 && index < cnNumbers.count { return cnNumbers[index] }
        return "\(index + 1)"
    }

    /* 主观题按得分点着色：全对绿、写一部分黄、一个没写到红 */
    static func pointHitCount(_ result: CheckResult) -> Int {
        result.blanks.filter { $0.correct }.count
    }
}
