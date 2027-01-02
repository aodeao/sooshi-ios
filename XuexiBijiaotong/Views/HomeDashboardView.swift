import SwiftUI

/* 首页：结构照网页 index.html —— 问候 + 今日概览四格 + 四个入口 + 海经服务 + 最近题库。
   材质交给系统玻璃，间距字号配色沿用网页那套 token。 */
struct HomeDashboardView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var net: NetworkMonitor
    @Environment(\.openURL) private var openURL

    @State private var showRedeem = false
    @State private var toast = ""
    @State private var toastBad = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    if !net.online {
                        offlineHint
                    }
                    statsGrid
                    entries
                    services
                    recentDecks
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .pageBackground()
            .navigationBarTitleDisplayMode(.inline)
            .refreshable { await app.sync(force: true) }
            .sheet(isPresented: $showRedeem) {
                RedeemSheet(mode: "any") { ok, message in
                    toastBad = !ok
                    toast = message
                }
            }
            .overlay(alignment: .bottom) {
                if !toast.isEmpty { toastBar }
            }
        }
    }

    // MARK: - 头

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(greeting)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Theme.text)
                Text(subline)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            Button {
                showRedeem = true
            } label: {
                PillLabel(title: "使用分享码", icon: "gift", small: true)
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 6)
    }

    private var offlineHint: some View {
        HStack(spacing: 8) {
            Image(systemName: "wifi.slash").font(.system(size: 13))
            Text("现在没网，显示的是上次同步的本地数据")
                .font(.system(size: 12))
        }
        .foregroundStyle(Theme.muted)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: Theme.radiusMD, style: .continuous))
    }

    // MARK: - 今日概览

    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            StatTile(label: "题库", value: "\(app.stats.decks)")
            StatTile(label: "题目", value: "\(app.stats.questions)")
            StatTile(label: "待复习", value: "\(app.stats.due)")
            StatTile(label: "正确率", value: "\(app.stats.accuracy)", suffix: "%")
        }
    }

    // MARK: - 四个入口

    private var entries: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
            NavigationLink { PracticePickView() } label: {
                EntryTile(glyph: .practice, text: "练习", color: Color(hex: 0xE0E7FF), tint: Color(hex: 0x4338CA))
            }
            .buttonStyle(.plain)

            NavigationLink { ReviewPickView() } label: {
                EntryTile(glyph: .review, text: "背题复习", color: Color(hex: 0xFCE7F3), tint: Color(hex: 0xBE185D))
            }
            .buttonStyle(.plain)

            Button {
                showToast("错题本下一版接上，先把题库和云盘补齐", bad: true)
            } label: {
                EntryTile(glyph: .wrongBook, text: "错题本", color: Color(hex: 0xFEE2E2), tint: Color(hex: 0xB91C1C))
            }
            .buttonStyle(.plain)

            NavigationLink { OralPracticeView() } label: {
                EntryTile(glyph: .oral, text: "口语练习", color: Color(hex: 0xFFE4E6), tint: Color(hex: 0xBE123C))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - 海经服务

    private var services: some View {
        VStack(spacing: 8) {
            SectionTitle(title: "海经服务")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ServiceTile(glyph: .classRoom, text: "e课堂", color: Color(hex: 0xE0E7FF), tint: Color(hex: 0x4338CA),
                            url: "https://jwgl.hkc.edu.cn/#/")
                ServiceTile(glyph: .books, text: "图书馆微服务", color: Color(hex: 0xDCFCE7), tint: Color(hex: 0x047857),
                            url: "https://mc.m.5read.com/weixin/customize_wxhall.jspx?wxProductId=28&hptype=1")
                ServiceTile(glyph: .service, text: "教务系统", color: Color(hex: 0xFEF3C7), tint: Color(hex: 0xB45309),
                            url: "http://jw.hkc.edu.cn/jwglxt/xtgl/index_initMenu.html?jsdm=xs")
                ServiceTile(glyph: .student, text: "学生服务", color: Color(hex: 0xFEE2E2), tint: Color(hex: 0xB91C1C),
                            url: "https://hkc.educationgroup.cn/wx/app/15?groupid=a2ab34c0f99a47f8801475ad1ae2f8f2")
            }
        }
    }

    // MARK: - 最近题库

    private var recentDecks: some View {
        VStack(spacing: 8) {
            SectionTitle(title: "我的题库", trailing: app.decks.count > 3 ? "共 \(app.decks.count) 卷" : nil)
            if app.decks.isEmpty {
                GlassCard {
                    VStack(spacing: 8) {
                        LineIcon(glyph: .books, size: 30, tint: Theme.muted, lineWidth: 1.6)
                        Text("还没有题库")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.muted)
                        Text("去「题库」新建科目，或回电脑端导入")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                }
            } else {
                ForEach(Array(app.decks.prefix(3))) { deck in
                    NavigationLink { QuestionListView(deck: deck) } label: { deckCard(deck) }
                        .buttonStyle(.plain)
                }
            }
        }
    }

    private func deckCard(_ deck: Deck) -> some View {
        GlassCard(padding: 14) {
            HStack(spacing: 12) {
                LineIcon(glyph: .paperDoc, size: 20, tint: Theme.primaryDark, lineWidth: 1.7)
                    .frame(width: 38, height: 38)
                    .background(Theme.primarySoft, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(deck.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.text)
                        .lineLimit(1)
                    Text("\(deck.count) 题" + (deck.subjectName.isEmpty ? "" : " · \(deck.subjectName)"))
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    // MARK: - 底部提示

    private var toastBar: some View {
        Text(toast)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(toastBad ? Theme.danger : Theme.primary, in: Capsule())
            .padding(.bottom, 24)
            .transition(.opacity)
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                    withAnimation { toast = "" }
                }
            }
    }

    private func showToast(_ text: String, bad: Bool) {
        toastBad = bad
        withAnimation { toast = text }
    }

    // MARK: - 文案

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        let g: String
        switch h {
        case 5..<9: g = "早上好"
        case 9..<11: g = "上午好"
        case 11..<13: g = "中午好"
        case 13..<18: g = "下午好"
        case 18..<23: g = "晚上好"
        default: g = "夜深了"
        }
        return "\(g)，\(app.session?.username ?? "同学")"
    }

    private var subline: String {
        if app.stats.questions == 0 { return "还没有题目，先导入一份题库" }
        return "已连续学习 \(app.stats.streak) 天 · 今天有 \(app.stats.due) 题待复习"
    }
}

/// 海经服务那种外链小方块
struct ServiceTile: View {
    let glyph: Glyph
    let text: String
    var color: Color
    var tint: Color = Theme.primaryDark
    let url: String
    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var scheme

    /* 跟首页入口方块同一套：暗色下压暗底色、字换成亮色 */
    private var bg: Color { scheme == .dark ? color.opacity(0.22) : color }
    private var ink: Color { scheme == .dark ? Theme.text : tint }

    var body: some View {
        NavigationLink {
            ServiceView(page: ServicePage(title: text, url: url))
        } label: {
            VStack(spacing: 9) {
                LineIcon(glyph: glyph, size: 26, tint: ink, lineWidth: 1.8)
                Text(text)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
            .padding(.top, 15)
            .padding(.bottom, 13)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .background(bg, in: RoundedRectangle(cornerRadius: Theme.radiusLG, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.radiusLG, style: .continuous)
                .strokeBorder(ink.opacity(0.16), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

private struct GlassTile: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.radiusLG, style: .continuous)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content
                .background(Theme.surface, in: shape)
                .overlay(shape.strokeBorder(Theme.line, lineWidth: 1))
        }
    }
}

/// 练习/背题入口先进卷列表
struct DeckPickerView: View {
    let title: String
    /// 只看这一个科目的卷
    var subjectId: Int? = nil
    /// 只看全站共享的卷（服务端 shared=1，不是自己的全部）
    var sharedOnly: Bool = false

    @EnvironmentObject private var app: AppState
    @State private var keyword = ""
    @State private var sharedDecks: [Deck] = []
    @State private var loading = false
    @State private var failed = false

    private var source: [Deck] {
        if sharedOnly { return sharedDecks }
        if let sid = subjectId { return app.decks.filter { $0.subjectId == sid } }
        return app.decks
    }

    private var list: [Deck] {
        let text = keyword.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return source }
        return source.filter { $0.name.contains(text) || $0.subjectName.contains(text) }
    }

    private var emptyText: String {
        if sharedOnly { return "全站共享区还是空的 —— 只有后台「分发给所有人」的卷才会出现在这里" }
        if loading { return "正在读取…" }
        if failed { return "没读到全站共享，下拉重试" }
        return "没有找到题库"
    }

    private func loadShared() async {
        guard sharedOnly, !loading else { return }
        loading = true
        failed = false
        defer { loading = false }
        do {
            sharedDecks = try await app.api.sharedDecks()
        } catch {
            failed = true
            sharedDecks = []
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                if list.isEmpty {
                    GlassCard {
                        Text(emptyText)
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                    }
                }
                ForEach(list) { deck in
                    NavigationLink { QuestionListView(deck: deck) } label: {
                        GlassCard(padding: 14) {
                            HStack(spacing: 12) {
                                LineIcon(glyph: .paperDoc, size: 20, tint: Theme.primaryDark, lineWidth: 1.7)
                                    .frame(width: 38, height: 38)
                                    .background(Theme.primarySoft, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(deck.name)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(Theme.text)
                                        .lineLimit(1)
                                    Text("\(deck.count) 题" + (deck.subjectName.isEmpty ? "" : " · \(deck.subjectName)"))
                                        .font(.system(size: 12))
                                        .foregroundStyle(Theme.muted)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Theme.muted)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .pageBackground()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $keyword, prompt: "搜卷名或科目")
        .task { await loadShared() }
        .refreshable { await loadShared() }
    }
}
