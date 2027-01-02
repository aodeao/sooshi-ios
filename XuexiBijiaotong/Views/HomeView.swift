import SwiftUI
import UIKit
import UniformTypeIdentifiers

/* 五个页签与网页侧栏一一对应：首页 / 题库 / 云盘 / 小工具 / 我的。
   iOS 26 的 TabView 自带玻璃底栏，不去手搓材质。 */
struct HomeView: View {
    var body: some View {
        TabView {
            HomeDashboardView()
                .tabItem { Label { Text("首页") } icon: { Image(uiImage: Glyph.home.uiImage(26)).renderingMode(.template) } }
            BankView()
                .tabItem { Label { Text("题库") } icon: { Image(uiImage: Glyph.books.uiImage(26)).renderingMode(.template) } }
            DriveView()
                .tabItem { Label { Text("云盘") } icon: { Image(uiImage: Glyph.cloud.uiImage(26)).renderingMode(.template) } }
            ToolsListView()
                .tabItem { Label { Text("小工具") } icon: { Image(uiImage: Glyph.tool.uiImage(26)).renderingMode(.template) } }
            MeView()
                .tabItem { Label { Text("我的") } icon: { Image(uiImage: Glyph.user.uiImage(26)).renderingMode(.template) } }
        }
        .tint(Theme.primary)
    }
}

/* ---------------- 小工具：照 tools.html，方块网格 + 上传 + 分享码 ---------------- */

struct ToolsListView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.openURL) private var openURL

    @State private var showRedeem = false
    @State private var showPicker = false
    @State private var webLink: WebLink?
    @State private var uploading = false
    @State private var toast = ""
    @State private var toastBad = false
    @State private var confirmDelete: StudyTool?

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    header
                    if uploading {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("正在上传工具…").font(.system(size: 12)).foregroundStyle(Theme.muted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    grid
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .pageBackground()
            .navigationTitle("小工具")
            .navigationBarTitleDisplayMode(.inline)
            .refreshable { await app.sync(force: true) }
            .inAppBrowser($webLink)
            .fileImporter(isPresented: $showPicker, allowedContentTypes: [.html], allowsMultipleSelection: false) { result in
                switch result {
                case .success(let urls):
                    if let url = urls.first { Task { await upload(url) } }
                case .failure(let error):
                    say(error.localizedDescription, bad: true)
                }
            }
            .sheet(isPresented: $showRedeem) {
                RedeemSheet(mode: "GJ") { ok, message in say(message, bad: !ok) }
            }
            .confirmationDialog("删掉这个工具？", isPresented: Binding(
                get: { confirmDelete != nil },
                set: { if !$0 { confirmDelete = nil } }
            ), titleVisibility: Visibility.visible) {
                Button("删除", role: .destructive) {
                    if let tool = confirmDelete { Task { await remove(tool) } }
                }
                Button("取消", role: .cancel) { confirmDelete = nil }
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

    private var header: some View {
        HStack(spacing: 8) {
            Button { showRedeem = true } label: {
                PillLabel(title: "使用分享码", icon: "gift", small: true)
            }
            .buttonStyle(.plain)

            Button { showPicker = true } label: {
                PillLabel(title: "上传文件", icon: "plus", prominent: true, small: true)
            }
            .buttonStyle(.plain)
            .disabled(uploading)

            Spacer()
        }
        .padding(.top, 6)
    }

    @ViewBuilder
    private var grid: some View {
        if app.tools.isEmpty {
            GlassCard {
                VStack(spacing: 8) {
                    LineIcon(glyph: .tool, size: 32, tint: Theme.muted, lineWidth: 1.6)
                    Text(app.syncing ? "正在同步…" : "还没有小工具")
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.muted)
                    Text("网页端上传的 .html 会同步到这里")
                        .font(.system(size: 12)).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
            }
        } else {
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(app.tools) { tool in
                    ToolTile(
                        tool: tool,
                        onOpen: { open(tool) },
                        onCopy: {
                            UIPasteboard.general.string = tool.code
                            say("分享码 \(tool.code) 已复制", bad: false)
                        },
                        onDelete: tool.mine ? { confirmDelete = tool } : nil
                    )
                }
            }
        }
    }

    private func open(_ tool: StudyTool) {
        let path = tool.url.isEmpty ? "/tools/" + tool.file : tool.url
        guard let url = URL(string: app.serverAddress + path) else {
            say("这个工具没有可打开的地址", bad: true)
            return
        }
        webLink = WebLink(url: url)
    }

    private func upload(_ url: URL) async {
        uploading = true
        defer { uploading = false }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let text = try String(contentsOf: url, encoding: .utf8)
            try await app.api.uploadTool(filename: url.lastPathComponent, content: text)
            await app.sync(force: true)
            say("已上传 \(url.lastPathComponent)", bad: false)
        } catch {
            say(error.localizedDescription, bad: true)
        }
    }

    private func remove(_ tool: StudyTool) async {
        confirmDelete = nil
        do {
            try await app.api.deleteTool(id: tool.id)
            await app.sync(force: true)
            say("已删除", bad: false)
        } catch {
            say(error.localizedDescription, bad: true)
        }
    }

    private func say(_ text: String, bad: Bool) {
        toastBad = bad
        toast = text
    }
}

/// 小工具方块：图标、标题、描述、分享码、打开按钮，统一高度排成网格
private struct ToolTile: View {
    let tool: StudyTool
    var onOpen: () -> Void
    var onCopy: () -> Void
    var onDelete: (() -> Void)?

    var body: some View {
        GlassCard(padding: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    LineIcon(glyph: .tool, size: 20, tint: Theme.primaryDark, lineWidth: 1.7)
                        .frame(width: 34, height: 34)
                        .background(Theme.primarySoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    if tool.shared {
                        TagChip(text: "公共", tint: Theme.accent, bg: Theme.accentSoft)
                    }
                    Spacer()
                    if let onDelete {
                        Button(action: onDelete) {
                            Image(systemName: "xmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Theme.muted)
                                .frame(width: 22, height: 22)
                                .background(Theme.surface2, in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text(tool.title.isEmpty ? tool.file : tool.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)

                Text(tool.desc.isEmpty ? "没有描述" : tool.desc)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if tool.mine && !tool.code.isEmpty {
                    Button(action: onCopy) {
                        TagChip(text: tool.code, tint: Theme.primaryDark, bg: Theme.primarySoft)
                    }
                    .buttonStyle(.plain)
                } else if !tool.from.isEmpty {
                    Text("@" + tool.from + " 分享")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.muted)
                }

                Spacer(minLength: 2)

                Button(action: onOpen) {
                    Text("打开")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Theme.primary, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity, minHeight: 158, alignment: .topLeading)
        }
    }
}

/* ---------------- 同步状态行（我的页里用） ---------------- */

struct SyncStatusRow: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        HStack(spacing: 10) {
            if app.syncing {
                ProgressView()
                Text(app.syncText.isEmpty ? "同步中…" : app.syncText)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
            } else {
                Image(systemName: app.errorText == nil ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(app.errorText == nil ? Theme.accent : Color(hex: 0xF59E0B))
                VStack(alignment: .leading, spacing: 2) {
                    Text(app.errorText == nil ? app.lastSyncText : "同步失败：\(app.errorText ?? "")")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    Text("登录、启动、回到前台都会自动同步")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                }
            }
            Spacer()
        }
    }
}
