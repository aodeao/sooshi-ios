import Foundation

/* 服务器返回的 JSON 字段名是后端那套（snake_case 与驼峰混用），
   这里逐字段容错解码：缺字段、类型不对都退化成默认值，别让一条脏数据把整次同步搞崩。 */

struct SessionUser: Codable, Equatable, Identifiable {
    let id: Int
    let username: String
    var nickname: String = ""
    var avatar: String = ""
    var email: String = ""
    var emailVerified: Int = 0
    var createdAt: Int = 0

    enum CodingKeys: String, CodingKey {
        case id, username, nickname, avatar, email
        case createdAt = "created_at"
        case emailVerified = "email_verified"
    }

    init(id: Int, username: String, nickname: String = "", avatar: String = "",
         email: String = "", emailVerified: Int = 0, createdAt: Int = 0) {
        self.id = id
        self.username = username
        self.nickname = nickname
        self.avatar = avatar
        self.email = email
        self.emailVerified = emailVerified
        self.createdAt = createdAt
    }

    /* 网页那边昵称为空就显示用户名 */
    var displayName: String { nickname.isEmpty ? username : nickname }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(Int.self, forKey: .id)) ?? 0
        username = (try? c.decode(String.self, forKey: .username)) ?? ""
        nickname = (try? c.decode(String.self, forKey: .nickname)) ?? ""
        avatar = (try? c.decode(String.self, forKey: .avatar)) ?? ""
        createdAt = (try? c.decode(Int.self, forKey: .createdAt)) ?? 0
        email = (try? c.decode(String.self, forKey: .email)) ?? ""
        if let v = try? c.decode(Int.self, forKey: .emailVerified) {
            emailVerified = v
        } else if let b = try? c.decode(Bool.self, forKey: .emailVerified) {
            emailVerified = b ? 1 : 0
        } else {
            emailVerified = 0
        }
    }
}

struct Subject: Codable, Identifiable, Equatable {
    let id: Int
    var name: String
    var isLang: Bool
    var deckCount: Int
    var questionCount: Int
    var wrongCount: Int

    enum CodingKeys: String, CodingKey {
        case id, name, deckCount, questionCount, wrongCount
        case isLang = "is_lang"
    }

    init(id: Int, name: String, isLang: Bool = false, deckCount: Int = 0, questionCount: Int = 0, wrongCount: Int = 0) {
        self.id = id
        self.name = name
        self.isLang = isLang
        self.deckCount = deckCount
        self.questionCount = questionCount
        self.wrongCount = wrongCount
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(Int.self, forKey: .id)) ?? 0
        name = (try? c.decode(String.self, forKey: .name)) ?? ""
        let lang = try? c.decode(Int.self, forKey: .isLang)
        isLang = (lang ?? 0) == 1
        deckCount = (try? c.decode(Int.self, forKey: .deckCount)) ?? 0
        questionCount = (try? c.decode(Int.self, forKey: .questionCount)) ?? 0
        wrongCount = (try? c.decode(Int.self, forKey: .wrongCount)) ?? 0
    }
}

struct Deck: Codable, Identifiable, Equatable {
    let id: Int
    var name: String
    var note: String
    var subjectId: Int?
    var subjectName: String
    var count: Int

    enum CodingKeys: String, CodingKey {
        case id, name, note, count
        case subjectId = "subject_id"
        case subjectName = "subject_name"
    }

    init(id: Int, name: String, note: String = "", subjectId: Int? = nil, subjectName: String = "", count: Int = 0) {
        self.id = id
        self.name = name
        self.note = note
        self.subjectId = subjectId
        self.subjectName = subjectName
        self.count = count
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(Int.self, forKey: .id)) ?? 0
        name = (try? c.decode(String.self, forKey: .name)) ?? ""
        note = (try? c.decode(String.self, forKey: .note)) ?? ""
        subjectId = try? c.decode(Int.self, forKey: .subjectId)
        subjectName = (try? c.decode(String.self, forKey: .subjectName)) ?? ""
        count = (try? c.decode(Int.self, forKey: .count)) ?? 0
    }
}

struct Choice: Codable, Equatable, Identifiable {
    var key: String
    var text: String
    var id: String { key.isEmpty ? "t:" + text : "k:" + key + "|" + text }

    enum CodingKeys: String, CodingKey { case key, text }

    init(key: String, text: String) {
        self.key = key
        self.text = text
    }

    init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(), let raw = try? single.decode(String.self) {
            /* 后端偶尔把选项直接给成 "A. 内容" 这种字符串 */
            let trimmed = raw.trimmingCharacters(in: .whitespaces)
            let parts = trimmed.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
            if parts.count == 2, parts[0].count <= 2 {
                key = String(parts[0]).trimmingCharacters(in: .whitespaces)
                text = String(parts[1]).trimmingCharacters(in: .whitespaces)
            } else {
                key = ""
                text = trimmed
            }
            return
        }
        let c = try decoder.container(keyedBy: CodingKeys.self)
        key = (try? c.decode(String.self, forKey: .key)) ?? ""
        text = (try? c.decode(String.self, forKey: .text)) ?? ""
    }
}

struct Question: Codable, Identifiable, Equatable {
    let id: Int
    var deckId: Int
    var type: String
    var stem: String
    var options: [Choice]
    var answer: String
    var explanation: String
    var aiExplain: String
    var translation: String
    var passage: String
    var passageTranslation: String
    var section: String
    var numLabel: String
    var blankMeta: String

    enum CodingKeys: String, CodingKey {
        case id, type, stem, options, answer, explanation, translation, passage, section
        case deckId = "deck_id"
        case aiExplain = "ai_explain"
        case passageTranslation = "passage_translation"
        case numLabel = "num_label"
        case blankMeta = "blank_meta"
    }

    var typeLabel: String {
        switch type {
        case "single": return "单选"
        case "multi": return "多选"
        case "judge": return "判断"
        case "fill": return "填空"
        default: return type
        }
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(Int.self, forKey: .id)) ?? 0
        deckId = (try? c.decode(Int.self, forKey: .deckId)) ?? 0
        type = (try? c.decode(String.self, forKey: .type)) ?? "fill"
        stem = (try? c.decode(String.self, forKey: .stem)) ?? ""
        options = (try? c.decode([Choice].self, forKey: .options)) ?? []
        answer = (try? c.decode(String.self, forKey: .answer)) ?? ""
        explanation = (try? c.decode(String.self, forKey: .explanation)) ?? ""
        aiExplain = (try? c.decode(String.self, forKey: .aiExplain)) ?? ""
        translation = (try? c.decode(String.self, forKey: .translation)) ?? ""
        passage = (try? c.decode(String.self, forKey: .passage)) ?? ""
        passageTranslation = (try? c.decode(String.self, forKey: .passageTranslation)) ?? ""
        section = (try? c.decode(String.self, forKey: .section)) ?? ""
        numLabel = (try? c.decode(String.self, forKey: .numLabel)) ?? ""
        blankMeta = (try? c.decode(String.self, forKey: .blankMeta)) ?? ""
    }
}

struct DriveFile: Codable, Identifiable, Equatable {
    let id: Int
    var name: String
    var ext: String
    var size: Int
    var owner: String
    var shared: Bool
    var mine: Bool
    var code: String
    var from: String
    var createdAt: Int

    enum CodingKeys: String, CodingKey {
        case id, name, ext, size, owner, shared, mine, code, from
        case createdAt = "created_at"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(Int.self, forKey: .id)) ?? 0
        name = (try? c.decode(String.self, forKey: .name)) ?? ""
        ext = (try? c.decode(String.self, forKey: .ext)) ?? ""
        size = (try? c.decode(Int.self, forKey: .size)) ?? 0
        owner = (try? c.decode(String.self, forKey: .owner)) ?? ""
        shared = (try? c.decode(Bool.self, forKey: .shared)) ?? false
        mine = (try? c.decode(Bool.self, forKey: .mine)) ?? false
        code = (try? c.decode(String.self, forKey: .code)) ?? ""
        from = (try? c.decode(String.self, forKey: .from)) ?? ""
        createdAt = (try? c.decode(Int.self, forKey: .createdAt)) ?? 0
    }

    var sizeText: String {
        ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)
    }
}

struct StudyTool: Codable, Identifiable, Equatable {
    let id: Int
    var title: String
    var desc: String
    var file: String
    var owner: String
    var url: String
    var shared: Bool
    var mine: Bool
    var code: String
    var from: String

    enum CodingKeys: String, CodingKey { case id, title, desc, file, owner, url, shared, mine, code, from }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(Int.self, forKey: .id)) ?? 0
        title = (try? c.decode(String.self, forKey: .title)) ?? ""
        desc = (try? c.decode(String.self, forKey: .desc)) ?? ""
        file = (try? c.decode(String.self, forKey: .file)) ?? ""
        owner = (try? c.decode(String.self, forKey: .owner)) ?? ""
        url = (try? c.decode(String.self, forKey: .url)) ?? ""
        shared = (try? c.decode(Bool.self, forKey: .shared)) ?? false
        mine = (try? c.decode(Bool.self, forKey: .mine)) ?? false
        code = (try? c.decode(String.self, forKey: .code)) ?? ""
        from = (try? c.decode(String.self, forKey: .from)) ?? ""
    }
}

/* 本地背题记录：会了 / 模糊 / 不会，与 Windows 版的口径一致（2 / 1 / 0） */
struct LocalMark: Codable, Equatable {
    var grade: Int
    var at: Date
}
