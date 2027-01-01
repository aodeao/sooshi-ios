import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        TabView {
            SubjectHomeView()
                .tabItem { Label("题库", systemImage: "books.vertical") }
            CloudListView()
                .tabItem { Label("云盘", systemImage: "folder") }
            ToolsListView()
                .tabItem { Label("小工具", systemImage: "wrench.and.screwdriver") }
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape") }
        }
    }
}

/* ---------------- 题库 ---------------- */

struct SubjectHomeView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var net: NetworkMonitor
    @State private var keyword = ""

    private var hitQuestions: [Question] { app.search(keyword) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    SyncStatusRow()
                }

                if !net.online {
                    Section {
                        Label("现在没网，显示的是上次同步的本地题库", systemImage: "wifi.slash")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                if !keyword.isEmpty {
                    Section("搜到 \(hitQuestions.count) 道题") {
                        ForEach(hitQuestions) { q in
                            NavigationLink {
                                StudyView(questions: hitQuestions, startIndex: hitQuestions.firstIndex(of: q) ?? 0)
                            } label: {
                                QuestionRow(question: q)
                            }
                        }
                    }
                } else {
                    Section("科目") {
                        if app.subjects.isEmpty {
                            Text(app.syncing ? "正在同步…" : "还没有科目，下拉或回前台会自动同步")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        ForEach(app.subjects) { subject in
                            NavigationLink {
                                SubjectDecksView(subject: subject)
                            } label: {
                                SubjectRow(subject: subject)
                            }
                        }
                    }
                }
            }
            .navigationTitle("学习比较通")
            .searchable(text: $keyword, prompt: "搜题目或答案")
            .refreshable { await app.sync(force: true) }
        }
    }
}

struct SubjectRow: View {
    let subject: Subject

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.accentColor.opacity(0.14))
                Image(systemName: "book.fill")
                    .foregroundStyle(Color.accentColor)
            }
            .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 3) {
                Text(subject.name).font(.body.weight(.medium))
                Text("\(subject.deckCount) 卷 · \(subject.questionCount) 题" + (subject.wrongCount > 0 ? " · 错 \(subject.wrongCount)" : ""))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct SyncStatusRow: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        HStack(spacing: 10) {
            if app.syncing {
                ProgressView()
                Text(app.syncText.isEmpty ? "同步中…" : app.syncText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Image(systemName: app.errorText == nil ? "checkmark.circle" : "exclamationmark.triangle")
                    .foregroundStyle(app.errorText == nil ? Color.green : Color.orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text(app.errorText == nil ? app.lastSyncText : "同步失败：\(app.errorText ?? "")")
                        .font(.footnote)
                    Text("登录、启动、回到前台都会自动同步")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
    }
}

/* ---------------- 云盘 ---------------- */

struct CloudListView: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        NavigationStack {
            List {
                if app.driveFiles.isEmpty {
                    Text(app.syncing ? "正在同步…" : "云盘里还没有文件")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                ForEach(app.driveFiles) { file in
                    HStack {
                        Image(systemName: icon(for: file.ext))
                            .foregroundStyle(.secondary)
                            .frame(width: 26)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(file.name).lineLimit(1)
                            Text("\(file.sizeText) · \(file.mine ? "我的" : file.owner)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if file.shared {
                            Text("共享")
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.accentColor.opacity(0.12), in: Capsule())
                        }
                    }
                }
            }
            .navigationTitle("云盘")
            .refreshable { await app.sync(force: true) }
        }
    }

    private func icon(for ext: String) -> String {
        switch ext.lowercased() {
        case ".pdf": return "doc.richtext"
        case ".doc", ".docx": return "doc.text"
        case ".ppt", ".pptx": return "rectangle.on.rectangle"
        case ".xls", ".xlsx": return "tablecells"
        default: return "doc"
        }
    }
}

/* ---------------- 小工具 ---------------- */

struct ToolsListView: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        NavigationStack {
            List {
                if app.tools.isEmpty {
                    Text(app.syncing ? "正在同步…" : "还没有小工具")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                ForEach(app.tools) { tool in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(tool.title.isEmpty ? tool.file : tool.title)
                        if !tool.desc.isEmpty {
                            Text(tool.desc)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("小工具")
            .refreshable { await app.sync(force: true) }
        }
    }
}
