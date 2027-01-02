import SwiftUI

/* 背题：照网页 review.html —— 按科目挑（含全部题库混合背）→ 背题设置 →
   卡片（进度、题型、第几遍、标记、文章、题干、选项、译文、显示答案、问问 AI、
   不会/模糊/会了三档自评）→ 答题卡（已背/不会/标记/未背） */

// MARK: - 选科目

struct ReviewPickView: View {
    @EnvironmentObject private var app: AppState

    @State private var loading = true
    @State private var subjects: [Subject] = []

    private var totalQuestions: Int { subjects.reduce(0) { $0 + $1.questionCount } }

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                if loading {
                    ProgressView().padding(.top, 50)
                } else if subjects.isEmpty {
                    GlassCard {
                        VStack(spacing: 8) {
                            LineIcon(glyph: .subject, size: 32, tint: Theme.muted, lineWidth: 1.6)
                            Text("还没有科目和题目")
                                .font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.muted)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 26)
                    }
                } else {
                    if totalQuestions > 0 {
                        NavigationLink { ReviewSetupView(deck: nil, title: "全部题库") } label: {
                            SubjectPickRow(glyph: .books, name: "全部题库混合背",
                                           meta: "所有科目混在一起，按记忆曲线随机背",
                                           num: "\(totalQuestions)")
                        }
                        .buttonStyle(.plain)
                    }

                    ForEach(subjects) { subject in
                        NavigationLink { ReviewDeckListView(subject: subject) } label: {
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
        .navigationTitle("背题复习")
        .navigationBarTitleDisplayMode(.large)
        .toolbar(.hidden, for: .tabBar)
        .task { await load() }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        if let page = try? await app.api.subjectsPage() {
            subjects = page.0
        }
    }
}

// MARK: - 科目下的卷

struct ReviewDeckListView: View {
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
                        NavigationLink { ReviewSetupView(deck: deck, title: deck.name) } label: {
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

// MARK: - 背题设置

struct ReviewConfig: Hashable {
    var deckId: Int?
    var subjectId: Int?
    var title: String
    var limit: Int
    var when: String
    var mode: String
    var type: String?
    var groupByType: Bool
    var order: String
    var shuffleOptions: Bool
}

struct ReviewSetupView: View {
    let deck: Deck?
    var subject: Subject? = nil
    let title: String

    @State private var limit = "0"
    @State private var when = "all"
    @State private var mode = "plain"
    @State private var type = ""
    @State private var order = "seq"
    @State private var optOrder = "keep"
    @State private var started = false

    private let limitOptions: [(String, String)] = [
        ("0", "不限"), ("10", "10 题"), ("20", "20 题"), ("30", "30 题"), ("50", "50 题")
    ]
    private let whenOptions: [(String, String)] = [
        ("due", "到期的（按记忆曲线）"), ("all", "全部题目"), ("new", "没背过的")
    ]
    private let modeOptions: [(String, String)] = [
        ("plain", "普通背（只自评）"), ("ebb", "艾宾浩斯（按遗忘曲线排期）")
    ]
    private let typeOptions: [(String, String)] = [
        ("", "不区分（混合）"), ("all", "所有题目（区分题型）"),
        ("single", "只背单选"), ("multi", "只背多选"), ("judge", "只背判断"), ("fill", "只背填空/简答")
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                GlassCard {
                    VStack(spacing: 12) {
                        Text("背题设置（仅对本次生效）")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        row("这一轮背多少", selection: $limit, options: limitOptions)
                        row("范围", selection: $when, options: whenOptions)
                        row("复习方式", selection: $mode, options: modeOptions)
                        row("题型", selection: $type, options: typeOptions)
                        row("题目顺序", selection: $order, options: [("seq", "顺序"), ("random", "乱序")])
                        row("选项顺序", selection: $optOrder, options: [("keep", "顺序"), ("shuffle", "乱序")])
                    }
                }

                Button { started = true } label: {
                    Text("开始背")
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
            ReviewRunView(config: makeConfig())
        }
    }

    private func makeConfig() -> ReviewConfig {
        let typed = ["single", "multi", "judge", "fill"].contains(type)
        return ReviewConfig(
            deckId: deck?.id,
            subjectId: subject?.id,
            title: title,
            limit: limit == "0" ? 0 : Int(limit) ?? 20,
            when: when,
            mode: mode,
            type: typed ? type : nil,
            groupByType: type == "all" || order != "seq",
            order: order,
            shuffleOptions: optOrder == "shuffle"
        )
    }

    private func row(_ label: String, selection: Binding<String>, options: [(String, String)]) -> some View {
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

// MARK: - 背题本身

struct ReviewRunView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    let config: ReviewConfig

    @State private var items: [ReviewItem] = []
    @State private var loading = true
    @State private var errorText: String?
    @State private var idx = 0
    @State private var revealed: Set<Int> = []
    @State private var marked: Set<Int> = []
    @State private var grades: [Int: Int] = [:]
    @State private var showCard = false
    @State private var busy = false
    @State private var translationOpen: Set<Int> = []
    @State private var explainText: [Int: String] = [:]
    @State private var explainBusy = false
    @State private var barIn = false
    @State private var reviewPicks: [Int: Set<String>] = [:]
    @State private var reviewAnswers: [Int: String] = [:]
    @State private var reviewCloze: [Int: [String]] = [:]
    @State private var passageTransOpen: Set<Int> = []
    @State private var plainAnswer: [Int: String] = [:]
    @State private var judgeResult: [Int: CheckResult] = [:]
    @State private var judging = false

    private var current: ReviewItem? { idx < items.count ? items[idx] : nil }

    var body: some View {
        VStack(spacing: 0) {
            if loading {
                ProgressView("正在取题…").frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let errorText {
                VStack(spacing: 10) {
                    Text("没有取到题").font(.system(size: 15, weight: .semibold))
                    Text(errorText).font(.system(size: 12)).foregroundStyle(Theme.muted)
                    Button("重试") { Task { await load() } }.buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let item = current {
                topBar(item)
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        card(item)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 20)
                }
                bottomBar(item)
                    .opacity(barIn ? 1 : 0)
                    .offset(y: barIn ? 0 : 16)
                    .animation(.easeOut(duration: 0.28), value: barIn)
            } else {
                VStack(spacing: 10) {
                    Text("这一轮背完了 🎉").font(.system(size: 16, weight: .bold))
                    Button("返回") { dismiss() }.buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .pageBackground()
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .onAppear { barIn = true }
        .task { await load() }
        .onChange(of: items.count) { count in
            guard count > 0 else { return }
            if #available(iOS 16.2, *) {
                StudyLive.start(kind: "review", title: "背题中", icon: "review", total: count, deck: config.title)
            }
        }
        .onChange(of: idx) { value in
            if #available(iOS 16.2, *) {
                StudyLive.update(done: value, total: items.count)
            }
        }
        .onDisappear {
            if #available(iOS 16.2, *) { StudyLive.end(kind: "review") }
        }
        .sheet(isPresented: $showCard) {
            ReviewCardSheet(items: items, marked: marked, grades: grades,
                            revealed: revealed, currentIndex: idx,
                            onPick: { target in
                                showCard = false
                                idx = target
                            },
                            onSubmit: {
                                showCard = false
                                idx = items.count
                            })
            .presentationDetents([.medium, .large])
        }
    }

    private func topBar(_ item: ReviewItem) -> some View {
        QuizTopBar(title: "\(idx + 1) / \(items.count)",
                   progress: Double(idx),
                   total: Double(items.count),
                   langTag: item.lang ? "🌐 语言题" : nil) {
            dismiss()
        }
    }

    private func card(_ item: ReviewItem) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    TagChip(text: QuizRule.typeName(item.type), tint: Theme.primaryDark, bg: Theme.primarySoft)
                    if !item.section.isEmpty {
                        Text(item.section)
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
                            .font(.system(size: 14)).foregroundStyle(Theme.text)
                            .lineSpacing(5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    if !item.passageTranslation.isEmpty && revealed.contains(item.id) {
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

                /* 填空/简答在背题里也能动手写，跟做题页同一套：句中挖空 + 整行作答 */
                if item.type == "fill" && QuizRule.isClozeStem(item.stem) {
                    ClozeInlineStem(segments: QuizRule.clozeSegments(item.stem),
                                    values: reviewCloze[item.id] ?? [],
                                    locked: revealed.contains(item.id)) { index, text in
                        var arr = reviewCloze[item.id] ?? []
                        while arr.count <= index { arr.append("") }
                        arr[index] = text
                        reviewCloze[item.id] = arr
                    }
                } else {
                    Text(item.stem)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.text)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if item.type == "fill" && !QuizRule.isClozeStem(item.stem) {
                    let long = QuizRule.isLongFill(item.type, stem: item.stem, section: item.section)
                    TextField("在这里写答案", text: Binding(
                        get: { reviewAnswers[item.id] ?? "" },
                        set: { reviewAnswers[item.id] = $0 }
                    ), axis: .vertical)
                    .font(.system(size: 15))
                    .lineLimit(long ? 4...10 : 1...3)
                    .padding(10)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Theme.line, lineWidth: 1))
                    .disabled(revealed.contains(item.id))
                }

                if !item.displayOptions.isEmpty {
                    VStack(spacing: 8) {
                        ForEach(item.displayOptions) { option in
                            let shown = revealed.contains(item.id)
                            let isAnswer = shown && item.answer.contains(option.key)
                            let mine = reviewPicks[item.id]?.contains(option.key) ?? false
                            let wrongPick = shown && mine && !isAnswer
                            Button {
                                guard !shown else { return }
                                var set = reviewPicks[item.id] ?? []
                                if item.type == "multi" {
                                    if set.contains(option.key) { set.remove(option.key) } else { set.insert(option.key) }
                                } else {
                                    set = [option.key]
                                }
                                reviewPicks[item.id] = set
                            } label: {
                                HStack(alignment: .top, spacing: 10) {
                                    Text(option.key.isEmpty ? "·" : option.key)
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(isAnswer || wrongPick || mine ? .white : Theme.primary)
                                        .frame(width: 24, height: 24)
                                        .background(isAnswer ? Theme.accent
                                                    : (wrongPick ? Theme.danger
                                                       : (mine ? Theme.primary : Theme.primarySoft)),
                                                    in: Circle())
                                    Text(option.text)
                                        .font(.system(size: 15))
                                        .foregroundStyle(Theme.text)
                                        .multilineTextAlignment(.leading)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer()
                                    if wrongPick {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 12)).foregroundStyle(Theme.danger)
                                    } else if isAnswer {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 12)).foregroundStyle(Theme.accent)
                                    }
                                }
                                .padding(11)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(isAnswer ? Theme.accentSoft
                                            : (wrongPick ? Theme.dangerSoft
                                               : (mine ? Theme.primarySoft : Theme.surface2)),
                                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(isAnswer ? Theme.accent.opacity(0.45)
                                                  : (wrongPick ? Theme.danger.opacity(0.45)
                                                     : (mine ? Theme.primary.opacity(0.5) : Theme.line)),
                                                  lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .disabled(shown)
                        }
                    }
                }

                if !item.translation.isEmpty && revealed.contains(item.id) {
                    VStack(alignment: .leading, spacing: 6) {
                        Button {
                            if translationOpen.contains(item.id) { translationOpen.remove(item.id) }
                            else { translationOpen.insert(item.id) }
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

                if revealed.contains(item.id) {
                    VStack(alignment: .leading, spacing: 8) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("答案").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                            Text(item.answer).font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.accent)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if !item.explanation.isEmpty {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("解析").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                                Text(item.explanation).font(.system(size: 13)).foregroundStyle(Theme.text)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        if !(explainText[item.id] ?? "").isEmpty {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("AI 解析").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                                Text(explainText[item.id] ?? "").font(.system(size: 13)).foregroundStyle(Theme.text)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        if !item.aiExplain.isEmpty {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("AI 解析").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                                Text(item.aiExplain).font(.system(size: 13)).foregroundStyle(Theme.text)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.accentSoft.opacity(0.5), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                if revealed.contains(item.id) {
                    Button {
                        Task { await loadExplain(item) }
                    } label: {
                        HStack(spacing: 6) {
                            if explainBusy {
                                ProgressView().scaleEffect(0.7)
                            } else {
                                Image(systemName: "sparkles").font(.system(size: 12, weight: .semibold))
                            }
                            Text((explainText[item.id] ?? "").isEmpty ? "AI 解析" : "重新生成解析")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundStyle(Theme.primaryDark)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Theme.primarySoft, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(explainBusy)
                }

                if revealed.contains(item.id) && item.type == "fill" {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("AI 判错")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Theme.muted)
                        Text("写一下你当时怎么答的，让 AI 看算不算对")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.muted)
                        TextField("写下你的答案", text: Binding(
                            get: { plainAnswer[item.id] ?? "" },
                            set: { plainAnswer[item.id] = $0 }
                        ), axis: .vertical)
                        .font(.system(size: 14))
                        .lineLimit(1...5)
                        .padding(10)
                        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        Button { Task { await judge(item) } } label: {
                            if judging {
                                ProgressView().frame(width: 90)
                            } else {
                                Text("AI 判错")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 14).padding(.vertical, 8)
                                    .background(Theme.accent, in: Capsule())
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(judging)

                        if let r = judgeResult[item.id] {
                            FeedbackBlock(result: r)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.surface2.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }

    private func bottomBar(_ item: ReviewItem) -> some View {
        VStack(spacing: 8) {
            /* 普通背不给三档自评，只有艾宾浩斯要 */
            if revealed.contains(item.id) && config.mode == "ebb" {
                HStack(spacing: 8) {
                    gradeButton("不会", tint: Theme.danger, value: 0, item: item)
                    gradeButton("模糊", tint: Color(hex: 0xD97706), value: 1, item: item)
                    gradeButton("会了", tint: Theme.accent, value: 2, item: item)
                }
            }

            HStack(spacing: 10) {
                Button { showCard = true } label: {
                    barLabel("答题卡", icon: "square.grid.3x3.fill")
                }
                .buttonStyle(.plain)

                Button { reveal(item) } label: {
                    barLabel(revealed.contains(item.id) ? "已看答案" : "完成", icon: "checkmark")
                }
                .buttonStyle(.plain)
                .disabled(revealed.contains(item.id))

                Button {
                    if idx + 1 < items.count { next() } else { idx = items.count }
                } label: {
                    Text(idx + 1 < items.count ? "下一题" : "提交")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Theme.primary.opacity(0.28), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial)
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

    private func reveal(_ item: ReviewItem) {
        revealed.insert(item.id)
        if !item.translation.isEmpty { translationOpen.insert(item.id) }
    }

    private func loadExplain(_ item: ReviewItem) async {
        guard !explainBusy else { return }
        explainBusy = true
        defer { explainBusy = false }
        do {
            let text = try await app.api.aiAsk(
                questionId: item.id,
                question: "这题的正确答案是「\(item.answer)」。请按得分点讲这道题的解析：为什么这个答案是对的，易错点在哪，用三到五句话说清楚。")
            explainText[item.id] = text.isEmpty ? "AI 这次没写出来，再点一次试试" : text
        } catch {
            explainText[item.id] = "AI 解析失败：\(error.localizedDescription)"
        }
    }

    private func judge(_ item: ReviewItem) async {
        let typed = (reviewAnswers[item.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let manual = (plainAnswer[item.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let text = typed.isEmpty ? manual : typed
        guard !text.isEmpty, !judging else { return }
        judging = true
        defer { judging = false }
        do {
            let r = try await app.api.aiJudge(questionId: item.id, answer: text)
            judgeResult[item.id] = r
            if config.mode == "ebb" {
                let g = r.correct ? 2 : (r.partial ? 1 : 0)
                grades[item.id] = g
                try? await app.api.reviewGrade(questionId: item.id, grade: g, mode: config.mode)
            }
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func gradeButton(_ title: String, tint: Color, value: Int, item: ReviewItem) -> some View {
        Button {
            guard !busy else { return }
            busy = true
            Task {
                grades[item.id] = value
                try? await app.api.reviewGrade(questionId: item.id, grade: value, mode: config.mode)
                busy = false
                next()
            }
        } label: {
            Text(title)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(grades[item.id] == value ? .white : tint)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(grades[item.id] == value ? tint : tint.opacity(0.12),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func next() {
        if idx + 1 < items.count {
            idx += 1
        } else {
            idx = items.count
        }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        do {
            let list = try await app.api.reviewQueue(deckId: config.deckId,
                                                     limit: config.limit == 0 ? 500 : config.limit,
                                                     when: config.when,
                                                     type: config.type,
                                                     groupByType: config.groupByType,
                                                     order: config.order,
                                                     mode: config.mode,
                                                     shuffleOptions: config.shuffleOptions)
            items = list
            idx = 0
            revealed = []
            grades = [:]
            marked = []
            errorText = list.isEmpty ? "这个范围里现在没有要背的题，换个范围试试" : nil
        } catch {
            errorText = error.localizedDescription
        }
    }
}

// MARK: - 背题答题卡

struct ReviewCardSheet: View {
    let items: [ReviewItem]
    let marked: Set<Int>
    let grades: [Int: Int]
    let revealed: Set<Int>
    let currentIndex: Int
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
                        legend("已背", Theme.accent)
                        legend("不会", Theme.danger)
                        legend("标记", Color(hex: 0xD97706))
                        legend("未背", Theme.muted)
                    }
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
                    Text("提交本轮")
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
                .foregroundStyle(tint(item))
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                .background(bg(item), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(border(item), lineWidth: index == currentIndex ? 2 : 1.5))
        }
        .buttonStyle(.plain)
    }

    private func legend(_ text: String, _ tint: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(tint.opacity(0.5)).frame(width: 8, height: 8)
            Text(text).font(.system(size: 11)).foregroundStyle(Theme.muted)
        }
    }

    private func tint(_ item: ReviewItem) -> Color {
        if let grade = grades[item.id] {
            return grade == 0 ? Theme.danger : (grade == 1 ? Color(hex: 0xD97706) : Theme.accent)
        }
        if marked.contains(item.id) { return Color(hex: 0xD97706) }
        return Theme.muted
    }

    private func bg(_ item: ReviewItem) -> Color {
        if let grade = grades[item.id] {
            return grade == 0 ? Theme.danger.opacity(0.12) : Theme.accent.opacity(0.14)
        }
        return marked.contains(item.id) ? Color(hex: 0xFEF3C7) : Theme.surface2
    }

    private func border(_ item: ReviewItem) -> Color {
        if let grade = grades[item.id] {
            return grade == 0 ? Theme.danger : Theme.accent
        }
        return marked.contains(item.id) ? Color(hex: 0xD97706) : Theme.line
    }
}
