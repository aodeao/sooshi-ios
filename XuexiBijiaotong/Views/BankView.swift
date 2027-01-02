import SwiftUI

/* 题库页：照网页 bank.html 的骨架 —— 四个按钮（分享码 / 下载模板 / 新建科目 / 选择）、
   选择模式下的批量删除、"全站共享" 固定卡、自己的科目卡。 */
struct BankView: View {
    @EnvironmentObject private var app: AppState

    @State private var picking = false
    @State private var selected = Set<Int>()
    @State private var showRedeem = false
    @State private var showNew = false
    @State private var showTpl = false
    @State private var confirmDelete = false
    @State private var toast = ""
    @State private var toastBad = false
    @State private var deleting = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    header
                    if picking { pickBar }
                    subjectList
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .pageBackground()
            .navigationBarTitleDisplayMode(.inline)
            .refreshable { await app.sync(force: true) }
            .sheet(isPresented: $showRedeem) {
                RedeemSheet(mode: "SJ") { ok, message in say(message, bad: !ok) }
            }
            .sheet(isPresented: $showNew) {
                NewSubjectSheet { say($0, bad: $1) }
            }
            .sheet(isPresented: $showTpl) {
                TemplateSheet { say($0, bad: $1) }
            }
            .confirmationDialog("删掉选中的科目？", isPresented: $confirmDelete, titleVisibility: Visibility.visible) {
                Button("删掉 \(selected.count) 个科目", role: .destructive) { Task { await doDelete() } }
                Button("取消", role: .cancel) {}
            } message: {
                Text("里面的习题集和题目会一起删掉，找不回来。")
            }
            .overlay(alignment: .bottom) {
                if !toast.isEmpty {
                    Text(toast)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(toastBad ? Theme.danger : Theme.primary, in: Capsule())
                        .padding(.bottom, 24)
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { toast = "" }
                        }
                }
            }
        }
    }

    // MARK: - 头

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text("题库").font(.system(size: 22, weight: .bold)).foregroundStyle(Theme.text)
                Text("共有 \(app.subjects.count) 个科目").font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if !picking {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Button { picking = true; selected.removeAll() } label: {
                            PillLabel(title: "选择", icon: "checklist", small: true)
                        }
                        .buttonStyle(.plain)

                        Button { showRedeem = true } label: {
                            PillLabel(title: "使用分享码", icon: "gift", small: true)
                        }
                        .buttonStyle(.plain)

                        Button { showTpl = true } label: {
                            PillLabel(title: "下载模板", icon: "arrow.down.doc", small: true)
                        }
                        .buttonStyle(.plain)

                        Button { showNew = true } label: {
                            PillLabel(title: "新建科目", icon: "plus", prominent: true, small: true)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .padding(.top, 6)
    }

    private var pickBar: some View {
        HStack(spacing: 10) {
            Text("已选 \(selected.count) 个")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.muted)
            Spacer()
            Button { selectAll() } label: { PillLabel(title: "全选", small: true) }
                .buttonStyle(.plain)
            Button { confirmDelete = true } label: {
                PillLabel(title: "删除选中", small: true, danger: true)
            }
            .buttonStyle(.plain)
            .disabled(selected.isEmpty || deleting)
            Button { picking = false; selected.removeAll() } label: {
                PillLabel(title: "取消", small: true)
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .modifier(GlassBar())
    }

    // MARK: - 科目

    private var subjectList: some View {
        VStack(spacing: 10) {
            NavigationLink { DeckPickerView(title: "全站共享", sharedOnly: true) } label: {
                GlassCard(padding: 14) {
                    HStack(spacing: 12) {
                        LineIcon(glyph: .books, size: 20, tint: Color(hex: 0x4338CA), lineWidth: 1.7)
                            .frame(width: 38, height: 38)
                            .background(Color(hex: 0xEEF0FF), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text("全站共享").font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.text)
                                TagChip(text: "不可删除", tint: Theme.primaryDark, bg: Theme.primarySoft)
                            }
                            Text("\(app.sharedBucket.deckCount) 个习题集 · \(app.sharedBucket.questionCount) 道题")
                                .font(.system(size: 12)).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.muted)
                    }
                }
            }
            .buttonStyle(.plain)

            ForEach(app.subjects) { subject in
                subjectCard(subject)
            }

            if app.subjects.isEmpty {
                GlassCard {
                    VStack(spacing: 8) {
                        LineIcon(glyph: .subject, size: 30, tint: Theme.muted, lineWidth: 1.6)
                        Text("还没有自己的科目")
                            .font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.muted)
                        Text("先建一门，比如「管理学」「英语」「高等数学」")
                            .font(.system(size: 12)).foregroundStyle(Theme.muted)
                        Button { showNew = true } label: {
                            PillLabel(title: "新建科目", prominent: true, small: true)
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                }
            }
        }
    }

    @ViewBuilder
    private func subjectCard(_ subject: Subject) -> some View {
        let on = selected.contains(subject.id)
        let card = GlassCard(padding: 14) {
            HStack(spacing: 12) {
                LineIcon(glyph: .subject, size: 20, tint: Theme.primaryDark, lineWidth: 1.7)
                    .frame(width: 38, height: 38)
                    .background(Theme.primarySoft, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(subject.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    Text("\(subject.deckCount) 个习题集 · \(subject.questionCount) 道题" + (subject.wrongCount > 0 ? " · 错 \(subject.wrongCount)" : ""))
                        .font(.system(size: 12)).foregroundStyle(Theme.muted)
                }
                Spacer()
                if picking {
                    Image(systemName: on ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20))
                        .foregroundStyle(on ? Theme.primary : Theme.muted)
                } else {
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.muted)
                }
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                .strokeBorder(on ? Theme.primary : Color.clear, lineWidth: 1.5)
        )

        if picking {
            Button {
                if on { selected.remove(subject.id) } else { selected.insert(subject.id) }
            } label: { card }
            .buttonStyle(.plain)
        } else {
            NavigationLink { SubjectDecksView(subject: subject) } label: { card }
                .buttonStyle(.plain)
        }
    }

    // MARK: - 动作

    private func selectAll() {
        let all = Set(app.subjects.map(\.id))
        if selected.count == all.count { selected.removeAll() } else { selected = all }
    }

    private func doDelete() async {
        let ids = Array(selected)
        guard !ids.isEmpty else { say("先勾选要删的科目", bad: true); return }
        deleting = true
        defer { deleting = false }
        do {
            let (s, d, q) = try await app.api.bulkDeleteSubjects(ids: ids)
            say("删掉 \(s) 个科目、\(d) 个习题集、\(q) 道题", bad: false)
            picking = false
            selected.removeAll()
            await app.sync(force: true)
        } catch {
            say(error.localizedDescription, bad: true)
        }
    }

    private func say(_ text: String, bad: Bool) {
        toastBad = bad
        toast = text
    }
}

struct GlassBar: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.radiusLG, style: .continuous)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(Theme.surface, in: shape)
                .overlay(shape.strokeBorder(Theme.line, lineWidth: 1))
        }
    }
}

/* ---------------- 新建科目 ---------------- */

struct NewSubjectSheet: View {
    var onDone: (String, Bool) -> Void
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var isLang = false
    @State private var busy = false
    @State private var errorText = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("科目名")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.muted)
                            TextField("比如 管理学 / 英语 / 高等数学", text: $name)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .padding(12)
                                .background(Theme.surface2, in: RoundedRectangle(cornerRadius: Theme.radiusMD, style: .continuous))
                        }
                    }

                    GlassCard {
                        Toggle(isOn: $isLang) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("语言类科目")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Theme.text)
                                Text("英语 / 日语 / 俄语…勾上才出翻译按钮，导入时也认阅读文章和自带译文")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Theme.muted)
                            }
                        }
                        .tint(Theme.primary)
                    }

                    if !errorText.isEmpty {
                        Text(errorText)
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.danger)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(16)
            }
            .pageBackground()
            .navigationTitle("新建科目")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(busy ? "创建中…" : "创建") { Task { await create() } }
                        .disabled(busy || name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func create() async {
        let text = name.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { errorText = "先填科目名"; return }
        busy = true
        defer { busy = false }
        do {
            _ = try await app.api.createSubject(name: text, isLang: isLang)
            await app.sync(force: true)
            onDone(isLang ? "科目已创建（语言类）" : "科目已创建", false)
            dismiss()
        } catch {
            errorText = error.localizedDescription
        }
    }
}

/* ---------------- 模板下载 ---------------- */

struct TemplateSheet: View {
    var onDone: (String, Bool) -> Void
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var saved: URL?
    @State private var working = ""
    @State private var errorText = ""

    private struct Tpl: Identifiable {
        let id = UUID()
        let title: String
        let detail: String
        let glyph: Glyph
        let path: String
        let filename: String
    }

    private let items: [Tpl] = [
        Tpl(title: "非语言类科目模板", detail: "单选 / 多选 / 判断 / 填空 / 简答", glyph: .doc,
            path: "/assets/templates/import-template-general.docx", filename: "非语言类科目导入模板.docx"),
        Tpl(title: "语言类科目模板", detail: "阅读理解 / 翻译 / 单选，带文章与译文", glyph: .paperDoc,
            path: "/assets/templates/import-template-lang.docx", filename: "语言类科目导入模板.docx"),
        Tpl(title: "JSON 结构化模板", detail: "AI 生成 / 批量导入最快，含顺序无关分组示例", glyph: .code,
            path: "/assets/templates/import-template.json", filename: "题库JSON模板.json"),
        Tpl(title: "格式规范说明", detail: "丢给 AI，它就懂该怎么出题", glyph: .text,
            path: "/assets/templates/import-format-spec.md", filename: "题库导入格式规范.md"),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    Text("模板里是排好格式的样例，照着改内容就行，导入时网站按这套格式自动认题。")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    ForEach(items) { item in
                        Button { Task { await download(item) } } label: {
                            GlassCard(padding: 14) {
                                HStack(spacing: 12) {
                                    LineIcon(glyph: item.glyph, size: 18, tint: Theme.primaryDark, lineWidth: 1.7)
                                        .frame(width: 36, height: 36)
                                        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.title).font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.text)
                                        Text(item.detail).font(.system(size: 12)).foregroundStyle(Theme.muted)
                                    }
                                    Spacer()
                                    if working == item.title {
                                        ProgressView()
                                    } else {
                                        Image(systemName: "arrow.down.circle")
                                            .font(.system(size: 18))
                                            .foregroundStyle(Theme.primary)
                                    }
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }

                    if let saved {
                        ShareLink(item: saved) {
                            HStack(spacing: 6) {
                                Image(systemName: "square.and.arrow.up")
                                Text("保存 / 分享已下载的模板")
                            }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16).padding(.vertical, 11)
                            .background(Theme.primary, in: Capsule())
                        }
                        .padding(.top, 4)
                    }

                    if !errorText.isEmpty {
                        Text(errorText).font(.system(size: 12)).foregroundStyle(Theme.danger)
                    }
                }
                .padding(16)
            }
            .pageBackground()
            .navigationTitle("导入模板")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("关闭") { dismiss() } }
            }
        }
    }

    private func download(_ item: Tpl) async {
        working = item.title
        errorText = ""
        defer { working = "" }
        do {
            let url = try await app.api.downloadAsset(path: item.path, filename: item.filename, to: StudyFiles.downloads)
            saved = url
            onDone("已下载：\(item.filename)", false)
        } catch {
            errorText = error.localizedDescription
        }
    }
}
