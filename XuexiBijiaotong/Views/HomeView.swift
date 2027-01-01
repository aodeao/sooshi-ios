import SwiftUI

/* 五个页签与网页侧栏一一对应：首页 / 题库 / 云盘 / 小工具 / 我的。
   iOS 26 的 TabView 自带玻璃底栏，不去手搓材质。 */
struct HomeView: View {
    var body: some View {
        TabView {
            HomeDashboardView()
                .tabItem { Label("首页", systemImage: "house.fill") }
            BankView()
                .tabItem { Label("题库", systemImage: "books.vertical.fill") }
            DriveView()
                .tabItem { Label("云盘", systemImage: "cloud.fill") }
            ToolsListView()
                .tabItem { Label("小工具", systemImage: "wrench.and.screwdriver.fill") }
            MeView()
                .tabItem { Label("我的", systemImage: "person.crop.circle.fill") }
        }
        .tint(Theme.primary)
    }
}

/* ---------------- 小工具 ---------------- */

struct ToolsListView: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if app.tools.isEmpty {
                        GlassCard {
                            VStack(spacing: 8) {
                                Text("🧰").font(.system(size: 34))
                                Text(app.syncing ? "正在同步…" : "还没有小工具")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Theme.muted)
                                Text("网页端上传的 html 小工具会同步到这里")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Theme.muted)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                        }
                    }
                    ForEach(app.tools) { tool in
                        GlassCard(padding: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(tool.title.isEmpty ? tool.file : tool.title)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Theme.text)
                                if !tool.desc.isEmpty {
                                    Text(tool.desc)
                                        .font(.system(size: 12))
                                        .foregroundStyle(Theme.muted)
                                        .lineLimit(3)
                                }
                                if !tool.owner.isEmpty {
                                    TagChip(text: "@" + tool.owner)
                                        .padding(.top, 4)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .pageBackground()
            .navigationTitle("小工具")
            .refreshable { await app.sync(force: true) }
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
