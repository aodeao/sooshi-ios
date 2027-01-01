import Foundation

/* 首页统计：/api/stats 的字段（decks/questions/attempts/answered/correct/accuracy/due/wrong/activeDays/streak）。
   全部按可缺省解析，服务器多给少给都不会崩。 */
struct Stats: Decodable {
    var decks = 0
    var questions = 0
    var attempts = 0
    var answered = 0
    var correct = 0
    var accuracy = 0
    var due = 0
    var wrong = 0
    var activeDays = 0
    var streak = 0

    enum CodingKeys: String, CodingKey {
        case decks, questions, attempts, answered, correct, accuracy, due, wrong, activeDays, streak
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        decks = (try? c.decode(Int.self, forKey: .decks)) ?? 0
        questions = (try? c.decode(Int.self, forKey: .questions)) ?? 0
        attempts = (try? c.decode(Int.self, forKey: .attempts)) ?? 0
        answered = (try? c.decode(Int.self, forKey: .answered)) ?? 0
        correct = (try? c.decode(Int.self, forKey: .correct)) ?? 0
        accuracy = (try? c.decode(Int.self, forKey: .accuracy)) ?? 0
        due = (try? c.decode(Int.self, forKey: .due)) ?? 0
        wrong = (try? c.decode(Int.self, forKey: .wrong)) ?? 0
        activeDays = (try? c.decode(Int.self, forKey: .activeDays)) ?? 0
        streak = (try? c.decode(Int.self, forKey: .streak)) ?? 0
    }
}

/// 「全站共享」虚拟科目（后台分发的卷，删不掉）
struct SharedBucket: Decodable {
    var deckCount = 0
    var questionCount = 0

    enum CodingKeys: String, CodingKey { case deckCount, questionCount }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        deckCount = (try? c.decode(Int.self, forKey: .deckCount)) ?? 0
        questionCount = (try? c.decode(Int.self, forKey: .questionCount)) ?? 0
    }
}
