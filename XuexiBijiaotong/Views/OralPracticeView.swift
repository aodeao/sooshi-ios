import SwiftUI
import AVFoundation
import Speech

/* 口语练习：听原音 → 跟读 → 机器把你读的转成文字 → 算和目标句子像不像 → 可选自我评价。
   和小工具里的东西无关，这是学习入口里的独立一页。 */

struct OralPracticeView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    private static let built: [(String, String)] = [
        ("Hi, I am Aoder. Nice to meet you.", "你好，我是傲哲，很高兴认识你。"),
        ("Could you say that again, please?", "你能再说一遍吗？"),
        ("How do I get to the library from here?", "从这儿怎么去图书馆？"),
        ("I am not sure I understand. Could you explain?", "我不太确定，你能解释一下吗？"),
        ("Sorry, I am running a bit late.", "抱歉，我有点迟到了。"),
        ("What do you usually do on weekends?", "你周末一般做什么？"),
        ("That sounds like a great idea.", "这主意听起来不错。"),
        ("I have a question about today's lecture.", "我对今天的课有个问题。"),
        ("Could I have the bill, please?", "可以结账吗？"),
        ("I really appreciate your help.", "非常感谢你的帮助。"),
        ("Let me think about it for a moment.", "让我想一下。"),
        ("I would like a large coffee, please.", "我要一杯大杯咖啡。"),
    ]

    @State private var items: [(String, String)] = OralPracticeView.built
    @State private var idx = 0
    @State private var heard = ""
    @State private var score: Int?
    @State private var badWords: [String] = []
    @State private var missWords: [String] = []
    @State private var recording = false
    @State private var coaching = false
    @State private var coachText = ""
    @State private var note = "点「开始读」读一遍，读完再点一次停。"
    @State private var ownText = ""
    @State private var audioURL: URL?
    @State private var todayCount = 0
    @State private var allCount = 0
    @State private var best = 0
    @State private var liveDone = 0

    @State private var sayer = AVSpeechSynthesizer()
    @State private var player: AVAudioPlayer?
    @State private var engine: AVAudioEngine?
    @State private var request: SFSpeechAudioBufferRecognitionRequest?
    @State private var task: SFSpeechRecognitionTask?
    @State private var file: AVAudioFile?

    private var cur: (String, String) { items.indices.contains(idx) ? items[idx] : ("", "") }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    statCard
                    sentenceCard
                    materialCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .pageBackground()
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            loadStats()
            SFSpeechRecognizer.requestAuthorization { _ in }
            liveDone = 0
            if #available(iOS 16.2, *) {
                StudyLive.start(kind: "oral", title: "口语练习", icon: "oral", total: items.count)
            }
        }
        .onDisappear {
            stopEverything()
            if #available(iOS 16.2, *) { StudyLive.end(kind: "oral") }
        }
    }

    // MARK: - 顶部

    private var topBar: some View {
        HStack(spacing: 10) {
            GlassBackButton { stopEverything(); dismiss() }
            Text("口语练习")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.text)
            Spacer()
            Text("今天 \(todayCount) 句")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.muted)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    private var statCard: some View {
        HStack(spacing: 22) {
            stat("今天已练", "\(todayCount)")
            stat("累计", "\(allCount)")
            stat("读得最像", best > 0 ? "\(best)%" : "–")
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(Theme.line, lineWidth: 1))
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.system(size: 18, weight: .heavy, design: .rounded)).foregroundStyle(Theme.text)
            Text(label).font(.system(size: 11.5)).foregroundStyle(Theme.muted)
        }
    }

    // MARK: - 句子与操作

    private var sentenceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(cur.0)
                .font(.system(size: 23, weight: .bold))
                .foregroundStyle(Theme.text)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
            if !cur.1.isEmpty {
                Text(cur.1).font(.system(size: 13)).foregroundStyle(Theme.muted)
            }

            HStack(spacing: 8) {
                smallButton("听原音", tint: Theme.primary) { speak(0.9) }
                smallButton("慢速听", tint: Theme.primary) { speak(0.62) }
            }

            HStack(spacing: 8) {
                Button { toggleRecord() } label: {
                    Text(recording ? "读完点这里停" : (score == nil ? "开始读" : "再读一遍"))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(recording ? Theme.danger : Theme.primary,
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)

                smallButton("听我读的", tint: Theme.text, disabled: audioURL == nil) { playMine() }
                smallButton("下一句", tint: Theme.text) { advance() }
            }

            Text(note)
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)

            if let score {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(score)")
                            .font(.system(size: 32, weight: .heavy, design: .rounded))
                            .foregroundStyle(score >= 85 ? Theme.accent : (score >= 60 ? Color(hex: 0xD97706) : Theme.danger))
                        Text("% 这句读得像").font(.system(size: 12)).foregroundStyle(Theme.muted)
                    }
                    if !badWords.isEmpty || !missWords.isEmpty {
                        VStack(alignment: .leading, spacing: 3) {
                            if !badWords.isEmpty {
                                Text("读成别的：" + badWords.joined(separator: " "))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Color(hex: 0xB91C1C))
                            }
                            if !missWords.isEmpty {
                                Text("漏了：" + missWords.joined(separator: " "))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Color(hex: 0x92400E))
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.top, 2)

                HStack(spacing: 8) {
                    gradeChip("再练", 0)
                    gradeChip("还行", 1)
                    gradeChip("很顺", 2)
                }
            }

            HStack(spacing: 8) {
                smallButton(coaching ? "问 AI 中…" : "这句怎么读", tint: Theme.accent, disabled: coaching) {
                    askCoach(withHeard: false)
                }
                smallButton("我哪儿读错了", tint: Theme.accent,
                            disabled: coaching || heard.isEmpty) { askCoach(withHeard: true) }
            }

            if !coachText.isEmpty {
                Text(coachText)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.text)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(Theme.line, lineWidth: 1))
    }

    private var materialCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("换素材").font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.text)
            HStack(spacing: 8) {
                smallButton("换一批日常句", tint: Theme.primary) { nextBatch() }
                smallButton("从题库取句子", tint: Theme.primary) { Task { await fromBank() } }
            }
            HStack(spacing: 8) {
                TextField("自己写一句要练的英文", text: $ownText)
                    .font(.system(size: 13))
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                smallButton("用这句", tint: Theme.text) { useOwn() }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(Theme.line, lineWidth: 1))
    }

    private func smallButton(_ title: String, tint: Color, disabled: Bool = false,
                             _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(disabled ? Theme.muted : tint)
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    private func gradeChip(_ title: String, _ value: Int) -> some View {
        Button { rate(value) } label: {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.primaryDark)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(Theme.primarySoft, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - 朗读与录音

    private func speak(_ rate: Float) {
        stopListening()
        let u = AVSpeechUtterance(string: cur.0)
        u.voice = AVSpeechSynthesisVoice(language: "en-US")
        u.rate = rate
        sayer.stopSpeaking(at: .immediate)
        sayer.speak(u)
    }

    private func toggleRecord() {
        if recording { stopRecord() } else { startRecord() }
    }

    private func startRecord() {
        sayer.stopSpeaking(at: .immediate)
        coachText = ""
        note = "正在录…读完点一下停"
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            guard granted else {
                DispatchQueue.main.async { note = "没有麦克风权限：去系统设置里给「学习比较通」打开麦克风。" }
                return
            }
            DispatchQueue.main.async { self.beginEngine() }
        }
    }

    private func beginEngine() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)

            let engine = AVAudioEngine()
            let input = engine.inputNode
            let fmt = input.outputFormat(forBus: 0)
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("oral-mine.caf")
            try? FileManager.default.removeItem(at: url)
            let file = try AVAudioFile(forWriting: url, settings: fmt.settings)

            let rec = SFSpeechAudioBufferRecognitionRequest()
            rec.shouldReportPartialResults = false
            let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
            var task: SFSpeechRecognitionTask?
            if let recognizer, recognizer.isAvailable {
                task = recognizer.recognitionTask(with: rec) { result, _ in
                    guard let result, result.isFinal else { return }
                    let text = result.bestTranscription.formattedString
                    DispatchQueue.main.async { self.applyScore(text) }
                }
            }

            input.installTap(onBus: 0, bufferSize: 1024, format: fmt) { buf, _ in
                try? file.write(from: buf)
                rec.append(buf)
            }
            engine.prepare()
            try engine.start()

            self.engine = engine
            self.file = file
            self.request = rec
            self.task = task
            self.audioURL = url
            self.recording = true
        } catch {
            note = "打不开麦克风：\(error.localizedDescription)"
        }
    }

    private func stopRecord() {
        recording = false
        stopListening()
        note = audioURL == nil ? "这次没录上，再试一次。" : "录好了：点「听我读的」自己对照，或者看上面的相似度。"
    }

    private func stopListening() {
        if let engine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
        }
        request?.endAudio()
        task?.cancel()
        engine = nil
        request = nil
        task = nil
        file = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func playMine() {
        guard let audioURL else { return }
        do {
            player = try AVAudioPlayer(contentsOf: audioURL)
            player?.play()
        } catch {
            note = "回放失败：\(error.localizedDescription)"
        }
    }

    private func stopEverything() {
        sayer.stopSpeaking(at: .immediate)
        player?.stop()
        if recording { recording = false }
        stopListening()
    }

    // MARK: - 相似度

    private func normalize(_ s: String) -> [String] {
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789' ")
        let cleaned = String(s.unicodeScalars.map { allowed.contains($0) ? Character($0) : " " })
        return cleaned.lowercased().split(separator: " ").map(String.init)
    }

    private func applyScore(_ text: String) {
        let a = normalize(cur.0)
        let b = normalize(text)
        guard !a.isEmpty else { return }
        heard = text
        let m = a.count, n = b.count
        var dp = Array(repeating: Array(repeating: 0, count: n + 1), count: m + 1)
        for i in 0...m { dp[i][0] = i }
        for j in 0...n { dp[0][j] = j }
        if m > 0 && n > 0 {
            for i in 1...m {
                for j in 1...n {
                    dp[i][j] = min(dp[i - 1][j] + 1, dp[i][j - 1] + 1,
                                   dp[i - 1][j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1))
                }
            }
        }
        let dist = dp[m][n]
        let pct = max(0, Int((1 - Double(dist) / Double(m)) * 100))

        var bad: [String] = []
        var miss: [String] = []
        var i = m, j = n
        while i > 0 && j > 0 {
            if a[i - 1] == b[j - 1] { i -= 1; j -= 1 }
            else if dp[i][j] == dp[i - 1][j - 1] + 1 { bad.append(a[i - 1]); i -= 1; j -= 1 }
            else if dp[i][j] == dp[i - 1][j] + 1 { miss.append(a[i - 1]); i -= 1 }
            else { j -= 1 }
        }
        while i > 0 { miss.append(a[i - 1]); i -= 1 }

        score = pct
        badWords = bad.reversed()
        missWords = miss.reversed()
        note = "机器听成：「\(text)」"
    }

    // MARK: - AI 陪练

    private func askCoach(withHeard: Bool) {
        guard !coaching else { return }
        coaching = true
        coachText = "正在问 AI…"
        Task {
            defer { coaching = false }
            do {
                let text = try await app.api.aiCoach(text: cur.0, heard: withHeard ? heard : "")
                await MainActor.run { coachText = text.isEmpty ? "（AI 没回话，再点一次试试）" : text }
            } catch {
                await MainActor.run { coachText = "AI 暂时用不了：\(error.localizedDescription)" }
            }
        }
    }

    // MARK: - 统计与素材

    private func todayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    private func loadStats() {
        let d = UserDefaults.standard
        let all = d.integer(forKey: "oral.all")
        best = d.integer(forKey: "oral.best")
        allCount = all
        if d.string(forKey: "oral.day") == todayKey() {
            todayCount = d.integer(forKey: "oral.today")
        } else {
            todayCount = 0
        }
    }

    private func rate(_ value: Int) {
        let d = UserDefaults.standard
        if d.string(forKey: "oral.day") != todayKey() {
            d.set(todayKey(), forKey: "oral.day")
            d.set(0, forKey: "oral.today")
        }
        let t = d.integer(forKey: "oral.today") + 1
        d.set(t, forKey: "oral.today")
        d.set(d.integer(forKey: "oral.all") + 1, forKey: "oral.all")
        if let score, score > d.integer(forKey: "oral.best") { d.set(score, forKey: "oral.best") }
        todayCount = t
        liveDone += 1
        if #available(iOS 16.2, *) { StudyLive.update(done: liveDone, total: items.count) }
        allCount = d.integer(forKey: "oral.all")
        best = d.integer(forKey: "oral.best")
        advance()
    }

    private func advance() {
        heard = ""
        score = nil
        badWords = []
        missWords = []
        coachText = ""
        note = "点「开始读」读一遍，读完再点一次停。"
        if items.count > 1 { idx = (idx + 1) % items.count }
    }

    private func nextBatch() {
        let step = 4
        let start = Int.random(in: 0..<Self.built.count)
        items = (0..<step).map { Self.built[(start + $0) % Self.built.count] }
        idx = 0
        advance()
    }

    private func useOwn() {
        let v = ownText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !v.isEmpty else {
            note = "先写一句要练的英文"
            return
        }
        items = [(v, "自己写的")]
        idx = 0
        ownText = ""
        advance()
    }

    private func fromBank() async {
        note = "正在取题库里的句子…"
        do {
            let decks = try await app.api.decks()
            var picked: [(String, String)] = []
            for dk in decks.prefix(12) {
                if picked.count >= 12 { break }
                do {
                    let qs = try await app.api.questions(deckId: dk.id)
                    for q in qs {
                        if picked.count >= 12 { break }
                        let first = q.passage.split(whereSeparator: { ".!?".contains($0) }).first.map(String.init) ?? ""
                        let s = first.trimmingCharacters(in: .whitespacesAndNewlines)
                        if s.count > 14, s.count < 160, s.range(of: "[A-Za-z]{3}", options: .regularExpression) != nil {
                            picked.append((s + ".", dk.name))
                        }
                    }
                } catch { /* 单个题库失败跳过 */ }
            }
            if picked.isEmpty {
                note = "题库里没找到带英文原文的题，先用日常句子练吧。"
                return
            }
            items = picked
            idx = 0
            advance()
            note = "取了 \(picked.count) 句，来自你的题库。"
        } catch {
            note = "取题库失败：\(error.localizedDescription)"
        }
    }
}
