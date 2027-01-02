import SwiftUI

/* 练习：和网页 quiz.html 同一套流程 ——
   先按科目挑（含「全部题库混合练」）→ 出题设置 → 做题（顶部返回+题数+进度条，
   中间题目，下面问问 AI，最下面答题卡）→ 结果页。 */

/* 问问 AI 对话区的高度：内容小就跟内容一样高，超过上限就滚动 */
private struct AskLogHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

// MARK: - 选科目

struct PracticePickView: View {
    @EnvironmentObject private var app: AppState

    @State private var loading = true
    @State private var subjects: [Subject] = []
    @State private var shared = SharedBucket()

    private var totalQuestions: Int { subjects.reduce(0) { $0 + $1.questionCount } }

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                if loading {
                    ProgressView().padding(.top, 50)
                } else if subjects.isEmpty && shared.deckCount == 0 {
                    GlassCard {
                        VStack(spacing: 8) {
                            LineIcon(glyph: .subject, size: 32, tint: Theme.muted, lineWidth: 1.6)
                            Text("还没有科目和题目")
                                .font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.muted)
                            Text("先去题库里建一个科目和习题集")
                                .font(.system(size: 12)).foregroundStyle(Theme.muted)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 26)
                    }
                } else {
                    if totalQuestions > 0 {
                        NavigationLink { PracticeSetupView(deck: nil, title: "全部题库") } label: {
                            SubjectPickRow(glyph: .books, name: "全部题库混合练",
                                           meta: "所有科目混在一起随机出题",
                                           num: "\(totalQuestions)")
                        }
                        .buttonStyle(.plain)
                    }

                    ForEach(subjects) { subject in
                        NavigationLink { PracticeDeckListView(subject: subject) } label: {
                            SubjectPickRow(glyph: .subject, name: subject.name,
                                           meta: "\(subject.deckCount) 个习题集 · \(subject.questionCount) 道题",
                                           num: nil)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .pageBackground()
        .navigationTitle("练习")
        .navigationBarTitleDisplayMode(.large)
        .toolbar(.hidden, for: .tabBar)
        .task { await load() }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        if let page = try? await app.api.subjectsPage() {
            subjects = page.0
            shared = page.1
        }
    }
}

/// 一个科目 / 全部题库的行
struct SubjectPickRow: View {
    var glyph: Glyph
    var name: String
    var meta: String
    var num: String?

    var body: some View {
        GlassCard(padding: 14) {
            HStack(spacing: 12) {
                LineIcon(glyph: glyph, size: 18, tint: Theme.primaryDark, lineWidth: 1.7)
                    .frame(width: 38, height: 38)
                    .background(Theme.primarySoft, in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.text)
                        .lineLimit(1)
                    Text(meta)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                }

                Spacer()

                if let num {
                    Text(num)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.primary)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.muted)
            }
        }
    }
}

// MARK: - 某科目下的习题集

struct PracticeDeckListView: View {
    @EnvironmentObject private var app: AppState
    let subject: Subject

    private var decks: [Deck] {
        app.decks.filter { deck in
            if let sid = deck.subjectId { return sid == subject.id }
            return deck.subjectName == subject.name
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                if decks.isEmpty {
                    GlassCard {
                        Text("这个科目下还没有习题集")
                            .font(.system(size: 13)).foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity).padding(.vertical, 22)
                    }
                } else {
                    ForEach(decks) { deck in
                        NavigationLink { PracticeSetupView(deck: deck, title: deck.name) } label: {
                            SubjectPickRow(glyph: .paperDoc, name: deck.name,
                                           meta: "\(deck.count) 道题" + (deck.note.isEmpty ? "" : " · " + deck.note),
                                           num: nil)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .pageBackground()
        .navigationTitle(subject.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
    }
}

// MARK: - 出题设置

struct PracticeConfig: Hashable {
    var deckId: Int?
    var title: String
    var count: Int
    var mode: String
    var type: String?
    var groupByType: Bool
    var order: String
    var shuffleOptions: Bool
    var onlyWrong: Bool
}

struct PracticeSetupView: View {
    @EnvironmentObject private var app: AppState

    let deck: Deck?
    let title: String

    @State private var count = "all"
    @State private var mode = "practice"
    @State private var type = ""
    @State private var order = "random"
    @State private var optOrder = "shuffle"
    @State private var onlyWrong = false
    @State private var started = false

    private let countOptions: [(String, String)] = [
        ("all", "所有题（不限题量）"), ("10", "10 题（快速练手）"),
        ("20", "20 题（一轮标准）"), ("30", "30 题"), ("50", "50 题"), ("100", "100 题")
    ]
    private let modeOptions: [(String, String)] = [
        ("practice", "练习模式（做完一题立刻看对错）"), ("exam", "考试模式（全部做完统一交卷）")
    ]
    private let typeOptions: [(String, String)] = [
        ("", "不区分（混合）"), ("all", "所有题目（区分题型）"),
        ("single", "只做单选"), ("multi", "只做多选"), ("judge", "只做判断"), ("fill", "只做填空/简答")
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                GlassCard {
                    VStack(spacing: 12) {
                        Text("出题设置（仅对本次出题生效）")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        settingRow("题量", selection: $count, options: countOptions)
                        settingRow("模式", selection: $mode, options: modeOptions)
                        settingRow("题型", selection: $type, options: typeOptions)
                        settingRow("题目顺序", selection: $order, options: [("random", "乱序"), ("seq", "顺序")])
                        settingRow("选项顺序", selection: $optOrder, options: [("shuffle", "乱序"), ("keep", "顺序")])

                        Toggle(isOn: $onlyWrong) {
                            Text("只做以前做错过的题")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.text)
                        }
                        .tint(Theme.primary)
                    }
                }

                Button {
                    started = true
                } label: {
                    Text("开始")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Theme.primary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 26)
        }
        .pageBackground()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .navigationDestination(isPresented: $started) {
            PracticeRunView(config: makeConfig())
        }
    }

    private func makeConfig() -> PracticeConfig {
        let typed = ["single", "multi", "judge", "fill"].contains(type)
        let isSeq = order == "seq"
        return PracticeConfig(
            deckId: deck?.id,
            title: title,
            count: count == "all" ? 500 : Int(count) ?? 500,
            mode: mode,
            type: typed ? type : nil,
            groupByType: type == "all" || !isSeq,
            order: order,
            shuffleOptions: optOrder == "shuffle",
            onlyWrong: onlyWrong
        )
    }

    private func settingRow(_ label: String, selection: Binding<String>, options: [(String, String)]) -> some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.text)
            Spacer()
            Menu {
                ForEach(options, id: \.0) { value, text in
                    Button { selection.wrappedValue = value } label: {
                        if selection.wrappedValue == value {
                            Label(text, systemImage: "checkmark")
                        } else {
                            Text(text)
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(options.first { $0.0 == selection.wrappedValue }?.1 ?? "—")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.primary)
                        .lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Theme.primary.opacity(0.7))
                }
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Theme.primarySoft, in: Capsule())
            }
        }
    }
}

// MARK: - 做题

struct PracticeRunView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    let config: PracticeConfig

    @State private var bundle = AttemptBundle()
    @State private var loading = true
    @State private var errorText: String?

    @State private var idx = 0
    @State private var answers: [Int: String] = [:]
    @State private var pickedSets: [Int: Set<String>] = [:]
    @State private var clozeInputs: [Int: [String]] = [:]
    @State private var checked: [Int: CheckResult] = [:]
    @State private var marked: Set<Int> = []
    @State private var barIn = false
    @State private var busy = false
    @State private var showCard = false
    @State private var showResult = false
    @State private var report = AttemptReport()

    @State private var translationOpen: Set<Int> = []
    @State private var aiOpen = false
    @State private var aiQuestion = ""
    @State private var aiLogs: [Int: [(String, String)]] = [:]
    @State private var aiBusy = false
    @State private var aiLogHeight: CGFloat = 0
    @State private var offlineNote: String?

    private var items: [AttemptItem] { bundle.items }
    private var current: AttemptItem? { idx < items.count ? items[idx] : nil }
    private var isExam: Bool { config.mode == "exam" }

    var body: some View {
        VStack(spacing: 0) {
            if loading {
                ProgressView("正在出题…").frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let errorText {
                VStack(spacing: 10) {
                    Text("出题失败").font(.system(size: 15, weight: .semibold))
                    Text(errorText).font(.system(size: 12)).foregroundStyle(Theme.muted)
                    Button("重试") { Task { await load() } }.buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let item = current {
                topBar(item)
                if let offlineNote { offlineBar(offlineNote) }
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        questionCard(item)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 20)
                }
                .scrollDismissesKeyboard(.interactively)
                bottomBar(item)
                    .opacity(barIn ? 1 : 0)
                    .offset(y: barIn ? 0 : 16)
                    .animation(.easeOut(duration: 0.28), value: barIn)
            }
        }
        .onAppear {
            barIn = true
            Task { await flushLoop() }
        }
        .pageBackground()
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .task { await load() }
        .onChange(of: items.count) { count in
            guard count > 0 else { return }
            if #available(iOS 16.2, *) {
                StudyLive.start(kind: "practice", title: "做题中", icon: "practice", total: count, deck: config.title)
            }
        }
        .onChange(of: idx) { value in
            if #available(iOS 16.2, *) {
                StudyLive.update(done: value, total: items.count)
            }
        }
        .onDisappear {
            if #available(iOS 16.2, *) { StudyLive.end(kind: "practice") }
        }
        .backBubble($quitAsk, text: "这套还没有做完，已经答了 \(answeredCount) 题还没收卷，现在走会丢掉作答。") {
            dismiss()
        }
        .alert("有些大题这次没排进去", isPresented: $showDropped) {
            Button("知道了", role: .cancel) { }
        } message: {
            Text(droppedNote)
        }
        .sheet(isPresented: $showCard) {
            AnswerCardSheet(items: items, marked: marked, checked: checked,
                            currentIndex: idx, isExam: isExam,
                            onPick: { target in
                                showCard = false
                                idx = target
                            },
                            onSubmit: {
                                showCard = false
                                Task { await submitAll() }
                            })
            .presentationDetents([.medium, .large])
        }
        .navigationDestination(isPresented: $showResult) {
            PracticeResultView(report: report, onDone: { dismiss() })
        }
    }

    // MARK: 顶部：返回 + 题数 + 进度条

    private func topBar(_ item: AttemptItem) -> some View {
        QuizTopBar(title: "\(idx + 1) / \(items.count)",
                   progress: Double(checked.count),
                   total: Double(items.count),
                   langTag: items.contains(where: { $0.lang }) ? "🌐 语言题" : nil) {
            if answeredCount > 0 && report.detail.isEmpty {
                quitAsk = true
            } else {
                dismiss()
            }
        }
    }

    // MARK: 题目卡

    @ViewBuilder
    private func questionCard(_ item: AttemptItem) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    TagChip(text: QuizRule.typeName(item.type), tint: Theme.primaryDark, bg: Theme.primarySoft)
                    if !item.section.isEmpty && !item.numLabel.isEmpty {
                        Text("\(item.section) · \(item.numLabel)")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Button {
                        if marked.contains(item.id) { marked.remove(item.id) } else { marked.insert(item.id) }
                    } label: {
                        Text(marked.contains(item.id) ? "🚩 已标记" : "🚩 标记")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(marked.contains(item.id) ? Color(hex: 0xD97706) : Theme.muted)
                            .padding(.horizontal, 9).padding(.vertical, 4)
                            .background(marked.contains(item.id) ? Color(hex: 0xFEF3C7) : Theme.surface2, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                if !item.passage.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("阅读文章").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                        Text(item.passage)
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.text)
                            .lineSpacing(5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    if !item.passageTranslation.isEmpty && checked[item.id] != nil {
                        VStack(alignment: .leading, spacing: 6) {
                            Button {
                                if passageTransOpen.contains(item.id) { passageTransOpen.remove(item.id) }
                                else { passageTransOpen.insert(item.id) }
                            } label: {
                                HStack(spacing: 5) {
                                    Text("🌐 文章译文").font(.system(size: 12, weight: .semibold))
                                    Spacer()
                                    Image(systemName: passageTransOpen.contains(item.id) ? "chevron.up" : "chevron.down")
                                        .font(.system(size: 10, weight: .bold))
                                }
                                .foregroundStyle(Theme.primary)
                            }
                            .buttonStyle(.plain)

                            if passageTransOpen.contains(item.id) {
                                Text(item.passageTranslation)
                                    .font(.system(size: 13))
                                    .foregroundStyle(Theme.text)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(.top, 4)
                    }
                }

                stemBlock(item)

                if item.type == "fill" {
                    fillBlock(item)
                } else {
                    OptionsBlock(item: item,
                                 picked: pickedSets[item.id] ?? [],
                                 locked: checked[item.id] != nil,
                                 onTap: { key in toggle(key, for: item) },
                                 onResubmit: { _ in Task { await autoNext(item) } })
                }

                if !item.translation.isEmpty && checked[item.id] != nil {
                    VStack(alignment: .leading, spacing: 6) {
                        Button {
                            if translationOpen.contains(item.id) {
                                translationOpen.remove(item.id)
                            } else {
                                translationOpen.insert(item.id)
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Text("🌐 译文").font(.system(size: 12, weight: .semibold))
                                Spacer()
                                Image(systemName: translationOpen.contains(item.id) ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundStyle(Theme.primary)
                        }
                        .buttonStyle(.plain)

                        if translationOpen.contains(item.id) {
                            Text(item.translation)
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.text)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.primarySoft.opacity(0.55), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                if let result = checked[item.id] {
                    FeedbackBlock(result: result, aiExplain: explainText[item.id] ?? item.aiExplain)
                    /* 解析和复判并排，两个胶囊同一尺寸 */
                    HStack(spacing: 8) {
                        aiExplainButton(item)
                        if item.type == "fill" {
                            /* AI 判过的给「得分点」按字面重判；系统判的给「AI 复判」 */
                            if result.ai {
                                pointRegradeButton(item)
                            } else {
                                aiRegradeButton(item)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                }

                if checked[item.id] != nil && !isExam {
                    askAISection(item)
                }
            }
        }
    }

    /// 题干：带空位的填空把输入框嵌进句子里
    private func stemBlock(_ item: AttemptItem) -> some View {
        let isCloze = item.type == "fill" && QuizRule.isClozeStem(item.stem)
        return Group {
            if isCloze {
                let segs = QuizRule.clozeSegments(item.stem)
                ClozeInlineStem(segments: segs,
                                values: clozeInputs[item.id] ?? [],
                                locked: checked[item.id] != nil) { index, text in
                    setCloze(item.id, index, text)
                }
            } else {
                Text(item.stem)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private func fillBlock(_ item: AttemptItem) -> some View {
        let isCloze = QuizRule.isClozeStem(item.stem)
        if !isCloze {
            let long = QuizRule.isLongFill(item.type, stem: item.stem, section: item.section)
            VStack(alignment: .leading, spacing: 6) {
                Text(long ? "作答（主观题，按得分点给分）" : "答案")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.muted)
                TextField(long ? "写下你的答案…" : "输入答案",
                          text: Binding(
                            get: { answers[item.id] ?? "" },
                            set: { answers[item.id] = $0 }
                          ),
                          axis: .vertical)
                    .font(.system(size: 15))
                    .lineLimit(long ? 4...10 : 1...3)
                    .padding(10)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Theme.line, lineWidth: 1))
                    .disabled(checked[item.id] != nil)
            }
        }
    }

    /// 题库里没写解析、或想听 AI 讲一遍：点它就生成本题解析
    private func aiExplainButton(_ item: AttemptItem) -> some View {
        Button {
            Task { await loadExplain(item) }
        } label: {
            HStack(spacing: 6) {
                if explainBusy {
                    ProgressView().scaleEffect(0.7)
                } else {
                    Image(systemName: "sparkles").font(.system(size: 12, weight: .semibold))
                }
                Text(explainText[item.id] == nil ? "AI 解析" : "重新生成解析")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(Theme.primaryDark)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(Theme.primarySoft, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(explainBusy)
    }

    /// 这一题如果是系统按字面核对判的，给一个 AI 按得分点复判的入口；
    /// 本来就是 AI 判的就不显示，省得重复
    private func aiRegradeButton(_ item: AttemptItem) -> some View {
        Button {
            Task { await regrade(item) }
        } label: {
            HStack(spacing: 6) {
                if busy {
                    ProgressView().scaleEffect(0.7)
                } else {
                    Image(systemName: "wand.and.stars").font(.system(size: 12, weight: .semibold))
                }
                Text("AI 复判")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(Theme.primaryDark)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(Theme.primarySoft, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(busy)
    }

    /// 这一题是 AI 判的：给一个按得分点（直接核对字面、不走 AI）再判一次的入口
    private func pointRegradeButton(_ item: AttemptItem) -> some View {
        Button {
            Task { await regradeByPoints(item) }
        } label: {
            HStack(spacing: 6) {
                if busy {
                    ProgressView().scaleEffect(0.7)
                } else {
                    Image(systemName: "checklist").font(.system(size: 12, weight: .semibold))
                }
                Text("得分点")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(Theme.primaryDark)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(Theme.primarySoft, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(busy)
    }

    private func loadExplain(_ item: AttemptItem) async {
        guard !explainBusy else { return }
        explainBusy = true
        defer { explainBusy = false }
        do {
            let text = try await app.api.aiAsk(
                questionId: item.id,
                question: "这题的正确答案是「\(checked[item.id]?.answer ?? "" )」。请按得分点讲这道题的解析：为什么这个答案是对的，易错点在哪，用三到五句话说清楚。",
                userAnswer: answerFor(item))
            explainText[item.id] = text.isEmpty ? "AI 这次没写出来，再点一次试试" : text
        } catch {
            explainText[item.id] = "AI 解析失败：\(error.localizedDescription)"
        }
    }

    private func askAISection(_ item: AttemptItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                aiOpen.toggle()
            } label: {
                HStack(spacing: 6) {
                    Text("💬 问问 AI")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Image(systemName: aiOpen ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                }
                .foregroundStyle(Theme.primary)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(Theme.primarySoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .buttonStyle(.plain)

            if aiOpen {
                let log = aiLogs[item.id] ?? []
                if !log.isEmpty {
                    /* 回答可能很长：对话区限高、可上下滑动，别把输入框顶到键盘底下 */
                    ScrollView(.vertical, showsIndicators: true) {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(Array(log.enumerated()), id: \.offset) { _, pair in
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(pair.0).font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.muted)
                                    Text(pair.1).font(.system(size: 13)).foregroundStyle(Theme.text)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                        }
                        .background(GeometryReader { g in
                            Color.clear.preference(key: AskLogHeightKey.self, value: g.size.height)
                        })
                    }
                    .frame(height: min(max(aiLogHeight, 40), 260))
                    .onPreferenceChange(AskLogHeightKey.self) { aiLogHeight = $0 }
                }

                HStack(spacing: 8) {
                    TextField("这题为什么这么选？", text: $aiQuestion)
                        .font(.system(size: 14))
                        .padding(.horizontal, 10).padding(.vertical, 8)
                        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    Button {
                        Task { await askAI(item) }
                    } label: {
                        if aiBusy {
                            ProgressView().frame(width: 42)
                        } else {
                            Text("发送")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12).padding(.vertical, 8)
                                .background(Theme.primary, in: Capsule())
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(aiBusy || aiQuestion.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    // MARK: 底部：答题卡 + 主按钮

    private func bottomBar(_ item: AttemptItem) -> some View {
        HStack(spacing: 10) {
            /* 三个按钮同一个样子，不分主次 */
            Button { showCard = true } label: {
                barLabel("答题卡", icon: "square.grid.3x3.fill")
            }
            .buttonStyle(.plain)

            if !isExam {
                Button { Task { await submitOne(item) } } label: {
                    barLabel(checked[item.id] == nil ? "完成" : "已交", icon: "checkmark")
                }
                .buttonStyle(.plain)
                .disabled(busy || checked[item.id] != nil)
            }

            Button { Task { await primaryAction(item) } } label: {
                Group {
                    if busy {
                        ProgressView()
                    } else {
                        Text(mainTitle(item))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.primary)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Theme.primary.opacity(0.28), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .disabled(busy)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial)
    }

    /// 没网时不阻塞做题：交卷/判题先存本机，联网后自动补
    private func flushLoop() async {
        while !Task.isCancelled {
            let n = await OfflineRunner.flush(app.api)
            if n > 0 {
                await MainActor.run { offlineNote = "已补交 \(n) 件离线记录" }
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                if OfflineStore.shared.count == 0 {
                    await MainActor.run { offlineNote = nil }
                }
                continue
            }
            try? await Task.sleep(nanoseconds: 20_000_000_000)
        }
    }

    private func offlineBar(_ text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "wifi.slash").font(.system(size: 11, weight: .semibold))
            Text(text)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .foregroundStyle(Color(hex: 0xB45309))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(hex: 0xFEF3C7), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.top, 6)
    }

    private func barLabel(_ title: String, icon: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 12, weight: .semibold))
            Text(title).font(.system(size: 14, weight: .semibold))
        }
        .foregroundStyle(Theme.primary)
        .frame(width: 104, height: 48)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(Theme.primary.opacity(0.28), lineWidth: 1))
    }

    private func mainTitle(_ item: AttemptItem) -> String {
        if isExam {
            return idx + 1 < items.count ? "下一题" : "交卷"
        }
        return idx + 1 < items.count ? "下一题" : "提交"
    }

    private var answeredCount: Int {
        items.reduce(0) { partial, item in
            partial + (answerFor(item).trimmingCharacters(in: .whitespaces).isEmpty ? 0 : 1)
        }
    }

    @State private var quitAsk = false
    @State private var passageTransOpen: Set<Int> = []
    @State private var explainText: [Int: String] = [:]
    @State private var explainBusy = false
    @State private var droppedNote = ""
    @State private var showDropped = false

    // MARK: 动作

    private func primaryAction(_ item: AttemptItem) async {
        if isExam {
            if idx + 1 < items.count {
                idx += 1
                resetAI()
            } else {
                await submitAll()
            }
            return
        }
        if idx + 1 < items.count {
            idx += 1
            resetAI()
        } else {
            await submitAll()
        }
    }

    /// 完成：把这一题交掉（判分停在这儿看解析、译文），就是双击选项那一下
    private func submitOne(_ item: AttemptItem) async {
        guard checked[item.id] == nil else { return }
        guard !answerFor(item).trimmingCharacters(in: .whitespaces).isEmpty else { return }
        await check(item)
    }

    /// 选项再点一下（第二次）＝ 交这题
    private func autoNext(_ item: AttemptItem) async {
        guard item.type != "multi" else { return }
        await submitOne(item)
    }

    private func check(_ item: AttemptItem) async {
        let answer = answerFor(item)
        guard !answer.isEmpty else { return }
        busy = true
        defer { busy = false }
        do {
            /* 填空/简答默认交给 AI 按得分点判；没绑 Key 或接口挂了，服务端自己回退成系统判 */
            let result: CheckResult
            if item.type == "fill" {
                result = try await app.api.aiGrade(attemptId: bundle.attemptId, questionId: item.id, answer: answer)
            } else {
                result = try await app.api.checkAttempt(attemptId: bundle.attemptId, questionId: item.id, answer: answer)
            }
            checked[item.id] = result
        } catch {
            if NetErr.isOffline(error) {
                OfflineStore.shared.enqueue(OfflineJob(
                    kind: item.type == "fill" ? "aiGrade" : "check",
                    attemptId: bundle.attemptId, questionId: item.id, answer: answer))
                offlineNote = "现在没网 · 这题先记着，联网后自动补判（共 \(OfflineStore.shared.count) 件待补）"
            } else {
                errorText = error.localizedDescription
            }
        }
    }

    /// 判完还能让 AI 按得分点再判一次（覆盖这次的对错）
    private func regrade(_ item: AttemptItem) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            checked[item.id] = try await app.api.aiGrade(attemptId: bundle.attemptId,
                                                         questionId: item.id,
                                                         answer: answerFor(item))
        } catch {
            errorText = error.localizedDescription
        }
    }

    /// 按得分点重判：走系统字面对比，不调 AI
    private func regradeByPoints(_ item: AttemptItem) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            checked[item.id] = try await app.api.checkAttempt(attemptId: bundle.attemptId,
                                                             questionId: item.id,
                                                             answer: answerFor(item))
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func submitAll() async {
        busy = true
        defer { busy = false }
        var payload: [Int: String] = [:]
        for item in items { payload[item.id] = answerFor(item) }
        do {
            report = try await app.api.submitAttempt(attemptId: bundle.attemptId, answers: payload)
            aiLogs.removeAll()
            showResult = true
        } catch {
            if NetErr.isOffline(error) {
                var map: [String: String] = [:]
                for (k, v) in payload { map[String(k)] = v }
                OfflineStore.shared.enqueue(OfflineJob(kind: "submit", attemptId: bundle.attemptId, answers: map))
                offlineNote = "现在没网 · 这套卷和作答已存在本机，联网后自动交"
            } else {
                errorText = error.localizedDescription
            }
        }
    }

    private func finish() async {
        busy = true
        defer { busy = false }
        do {
            report = try await app.api.finishAttempt(attemptId: bundle.attemptId)
            showResult = true
        } catch {
            if NetErr.isOffline(error) {
                OfflineStore.shared.enqueue(OfflineJob(kind: "finish", attemptId: bundle.attemptId))
                offlineNote = "现在没网 · 这套卷已存在本机，联网后自动交"
            } else {
                errorText = error.localizedDescription
            }
        }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        do {
            bundle = try await app.api.createAttempt(deckId: config.deckId,
                                                     count: config.count,
                                                     mode: config.mode,
                                                     onlyWrong: config.onlyWrong,
                                                     type: config.type,
                                                     groupByType: config.groupByType,
                                                     order: config.order,
                                                     shuffleOptions: config.shuffleOptions)
            idx = 0
            checked = [:]
            answers = [:]
            pickedSets = [:]
            clozeInputs = [:]
            marked = []
            errorText = bundle.items.isEmpty ? "这套题里没有题目，换个科目或调一下出题设置" : nil
            if !bundle.dropped.isEmpty {
                droppedNote = "这题量装不下 \(bundle.dropped.map { $0.title }.joined(separator: "、"))：整道大题会被拆成半截，所以这次先不出。\n\n少掉的小题：\(bundle.dropped.map { "\($0.title) \($0.count) 个小题" }.joined(separator: "、"))。想全做就调大题量或选顺序。"
                showDropped = true
            }
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func askAI(_ item: AttemptItem) async {
        let q = aiQuestion.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty, !aiBusy else { return }
        let qid = item.id
        /* 这道题之前的问答当作上下文发给服务端 */
        var history: [[String: String]] = []
        for (prevQ, prevA) in (aiLogs[qid] ?? []) {
            history.append(["role": "user", "content": prevQ])
            history.append(["role": "assistant", "content": prevA])
        }
        let mine = answerFor(item)
        aiBusy = true
        aiQuestion = ""
        defer { aiBusy = false }
        do {
            let text = try await app.api.aiAsk(questionId: qid, question: q,
                                               history: history, userAnswer: mine)
            var arr = aiLogs[qid] ?? []
            arr.append((q, text.isEmpty ? "AI 这次没回话，再问一次试试" : text))
            aiLogs[qid] = arr
        } catch {
            var arr = aiLogs[qid] ?? []
            arr.append((q, error.localizedDescription))
            aiLogs[qid] = arr
        }
    }

    /// 切题只收面板，这道题的对话先留着；本轮练习结束才清
    private func resetAI() {
        aiOpen = false
        aiQuestion = ""
    }

    private func toggle(_ key: String, for item: AttemptItem) {
        guard checked[item.id] == nil else { return }
        var set = pickedSets[item.id] ?? []
        if item.type == "multi" {
            if set.contains(key) { set.remove(key) } else { set.insert(key) }
        } else {
            set = [key]
        }
        pickedSets[item.id] = set
    }

    private func setCloze(_ qid: Int, _ index: Int, _ text: String) {
        var arr = clozeInputs[qid] ?? []
        while arr.count <= index { arr.append("") }
        arr[index] = text
        clozeInputs[qid] = arr
    }

    private func answerFor(_ item: AttemptItem) -> String {
        if item.type == "fill" {
            if QuizRule.isClozeStem(item.stem) {
                return (clozeInputs[item.id] ?? []).joined(separator: "|")
            }
            return answers[item.id] ?? ""
        }
        let set = pickedSets[item.id] ?? []
        return item.options.map { $0.key }.filter { set.contains($0) }.joined(separator: ",")
    }
}

// MARK: - 选项

struct OptionsBlock: View {
    let item: AttemptItem
    let picked: Set<String>
    let locked: Bool
    var onTap: (String) -> Void
    var onResubmit: (String) -> Void = { _ in }

    var body: some View {
        VStack(spacing: 8) {
            ForEach(item.displayOptions) { option in
                let selected = picked.contains(option.key)
                Button {
                    /* 已经选中了还点这一项 ＝ 交这题走人 */
                    if selected && !locked {
                        onResubmit(option.key)
                    } else {
                        onTap(option.key)
                    }
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Text(option.key.isEmpty ? "·" : option.key)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(selected ? .white : Theme.primary)
                            .frame(width: 24, height: 24)
                            .background(selected ? Theme.primary : Theme.primarySoft, in: Circle())

                        Text(option.text)
                            .font(.system(size: 15))
                            .foregroundStyle(Theme.text)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                    }
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(selected ? Theme.primarySoft : Theme.surface2,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(selected ? Theme.primary.opacity(0.5) : Theme.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(locked)
            }
        }
    }
}

// MARK: - 句中挖空

// MARK: - 判分反馈

struct FeedbackBlock: View {
    let result: CheckResult
    var aiExplain: String = ""

    private var tint: Color {
        if result.correct { return Theme.accent }
        if result.partial { return Color(hex: 0xD97706) }
        return Theme.danger
    }

    private var title: String {
        if result.correct { return "全对" }
        if result.partial { return "部分答对" }
        return "答错"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(tint)
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(tint.opacity(0.12), in: Capsule())
                if result.ai {
                    TagChip(text: "AI 判", tint: Theme.primaryDark, bg: Theme.primarySoft)
                } else if result.fallback {
                    TagChip(text: "系统判", tint: Theme.muted, bg: Theme.surface2)
                }
                Spacer()
            }

            if !result.blanks.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(Array(result.blanks.enumerated()), id: \.offset) { index, blank in
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: blank.correct ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(blank.correct ? Theme.accent : Theme.danger)
                            Text("得分点\(QuizRule.cnNumber(index))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.text)
                            Text(blank.correct ? "写得对" : "没写全")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.muted)
                            Spacer()
                        }
                    }
                }
            }

            if !result.answer.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text("参考答案").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                    Text(result.answer).font(.system(size: 13)).foregroundStyle(Theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !result.explanation.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text("解析").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                    Text(result.explanation).font(.system(size: 13)).foregroundStyle(Theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !result.aiComment.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text("AI 点评").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                    Text(result.aiComment).font(.system(size: 13)).foregroundStyle(Theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !aiExplain.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text("AI 解析").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                    Text(aiExplain).font(.system(size: 13)).foregroundStyle(Theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(tint.opacity(0.3), lineWidth: 1))
    }
}

// MARK: - 答题卡

struct AnswerCardSheet: View {
    let items: [AttemptItem]
    let marked: Set<Int>
    let checked: [Int: CheckResult]
    let currentIndex: Int
    let isExam: Bool
    var onPick: (Int) -> Void
    var onSubmit: () -> Void = {}

    @Environment(\.dismiss) private var dismiss

    private var groups: [QuizGroup] {
        QuizGrouping.groups(items: items.map {
            (numLabel: $0.numLabel, section: $0.section, passage: $0.passage, type: $0.type)
        })
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(groups) { group in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                Text(group.title)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Theme.muted)
                                Text("\(group.indexes.count) 题")
                                    .font(.system(size: 10))
                                    .foregroundStyle(Theme.muted.opacity(0.75))
                            }
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                                ForEach(group.indexes, id: \.self) { index in
                                    cell(index)
                                }
                            }
                        }
                    }

                    HStack(spacing: 12) {
                        legend("已答", Theme.accent)
                        legend("错", Theme.danger)
                        legend("标记", Color(hex: 0xD97706))
                        legend("未答", Theme.muted)
                    }
                    .padding(.top, 4)
                }
                .padding(16)
            }
            .pageBackground()
            .navigationTitle("答题卡")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button { onSubmit() } label: {
                    Text(isExam ? "交卷" : "提交本套")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(Theme.primary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 8)
                .background(.ultraThinMaterial)
            }
        }
    }

    private func cell(_ index: Int) -> some View {
        let item = items[index]
        return Button { onPick(index) } label: {
            Text(item.numLabel.isEmpty ? "\(index + 1)" : item.numLabel)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(color(for: item))
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                .background(bg(for: item), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(border(for: item), lineWidth: index == currentIndex ? 2 : 1.5))
        }
        .buttonStyle(.plain)
    }

    private func legend(_ text: String, _ tint: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(tint.opacity(0.5)).frame(width: 8, height: 8)
            Text(text).font(.system(size: 11)).foregroundStyle(Theme.muted)
        }
    }

    private func color(for item: AttemptItem) -> Color {
        if let result = checked[item.id] {
            return result.correct ? Theme.accent : (result.partial ? Color(hex: 0xD97706) : Theme.danger)
        }
        return marked.contains(item.id) ? Color(hex: 0xD97706) : Theme.muted
    }

    private func bg(for item: AttemptItem) -> Color {
        if let result = checked[item.id] {
            return result.correct ? Theme.accent.opacity(0.14) : Theme.danger.opacity(0.12)
        }
        return marked.contains(item.id) ? Color(hex: 0xFEF3C7) : Theme.surface2
    }

    private func border(for item: AttemptItem) -> Color {
        if let result = checked[item.id] {
            return result.correct ? Theme.accent : Theme.danger
        }
        return marked.contains(item.id) ? Color(hex: 0xD97706) : Theme.line
    }
}

// MARK: - 结果

struct PracticeResultView: View {
    let report: AttemptReport
    var onDone: () -> Void

    private var accuracy: Int {
        report.total > 0 ? Int((Double(report.correct) / Double(report.total)) * 100) : 0
    }

    private var subline: String {
        if accuracy >= 90 { return "这轮很稳，继续保持" }
        if accuracy >= 60 { return "及格线上，错的几题再过一遍" }
        return "错得有点多，建议加入错题本再练"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                GlassCard {
                    VStack(spacing: 6) {
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text("\(accuracy)")
                                .font(.system(size: 46, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.text)
                            Text("%")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Theme.muted)
                        }
                        Text("正确率 · \(report.correct)/\(report.total)")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.muted)
                        Text(subline)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.primary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }

                ForEach(report.detail) { detail in
                    detailCard(detail)
                }

                Button(action: onDone) {
                    Text("完成")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Theme.primary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 26)
        }
        .pageBackground()
        .navigationTitle("本次结果")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func detailCard(_ detail: ResultDetail) -> some View {
        let tint: Color = detail.correct ? Theme.accent : (detail.partial ? Color(hex: 0xD97706) : Theme.danger)
        return GlassCard(padding: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: detail.correct ? "checkmark.circle.fill" : (detail.partial ? "circle.lefthalf.filled" : "xmark.circle.fill"))
                        .font(.system(size: 12))
                        .foregroundStyle(tint)
                    Text(QuizRule.typeName(detail.type))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                    Spacer()
                }
                Text(detail.stem)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)

                if !detail.userAnswer.isEmpty {
                    Text("你的作答：\(detail.userAnswer)")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(3)
                }
                if !detail.answer.isEmpty {
                    Text("答案：\(detail.answer)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.text)
                        .lineLimit(3)
                }
            }
        }
    }
}
