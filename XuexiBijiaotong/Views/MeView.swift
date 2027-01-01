import SwiftUI

/* 我的：网页 me.html 那套（账号、同步状态、服务器地址、退出）。
   结构对得上，控件是系统玻璃。 */
struct MeView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var net: NetworkMonitor

    @State private var server = ""
    @State private var saved = false
    @State private var confirmLogout = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    accountCard
                    syncCard
                    serverCard
                    logoutCard
                    aboutCard
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .pageBackground()
            .navigationTitle("我的")
            .navigationBarTitleDisplayMode(.inline)
            .refreshable { await app.sync(force: true) }
            .onAppear { server = app.serverAddress }
            .confirmationDialog("确定退出登录？", isPresented: $confirmLogout, titleVisibility: .visible) {
                Button("退出登录", role: .destructive) { Task { await app.logout() } }
                Button("取消", role: .cancel) {}
            } message: {
                Text("退出会清掉本机缓存的题库，重新登录后再同步回来。")
            }
        }
    }

    private var accountCard: some View {
        GlassCard {
            HStack(spacing: 14) {
                Text(String((app.session?.username ?? "?").prefix(1)).uppercased())
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(Theme.grad, in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(app.session?.username ?? "未登录")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Theme.text)
                    Text("@" + (app.session?.username ?? "-"))
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                    HStack(spacing: 6) {
                        Circle()
                            .fill(net.online ? Theme.accent : Color(hex: 0xF59E0B))
                            .frame(width: 7, height: 7)
                        Text(net.online ? "已联网" : "离线（用本地缓存）")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Theme.muted)
                    }
                }
                Spacer()
            }
        }
    }

    private var syncCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SyncStatusRow()
                Divider().background(Theme.line)
                HStack(spacing: 0) {
                    miniStat("科目", "\(app.subjects.count)")
                    miniStat("卡组", "\(app.decks.count)")
                    miniStat("云盘", "\(app.driveFiles.count)")
                    miniStat("小工具", "\(app.tools.count)")
                }
                if let error = app.errorText {
                    Text("同步失败：\(error)")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.danger)
                }
            }
        }
    }

    private func miniStat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 3) {
            Text(value).font(.system(size: 17, weight: .bold, design: .rounded)).foregroundStyle(Theme.text)
            Text(label).font(.system(size: 11)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
    }

    private var serverCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("服务器")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.muted)
                TextField("地址", text: $server)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .padding(12)
                    .background(Theme.surface2, in: RoundedRectangle(cornerRadius: Theme.radiusMD, style: .continuous))
                HStack(spacing: 8) {
                    Button {
                        app.serverAddress = server
                        saved = true
                        Task { await app.sync(force: true) }
                    } label: {
                        PillLabel(title: saved ? "已保存并同步" : "保存地址", prominent: true, small: true)
                    }
                    .buttonStyle(.plain)
                    .disabled(server.trimmingCharacters(in: .whitespaces).isEmpty)
                    Spacer()
                }
            }
        }
    }

    private var logoutCard: some View {
        Button { confirmLogout = true } label: {
            GlassCard(padding: 14) {
                HStack {
                    Text("退出登录")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.danger)
                    Spacer()
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                        .foregroundStyle(Theme.danger)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var aboutCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("版本")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                    Spacer()
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.1.0")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.text)
                }
                Text("用 SwiftUI、URLSession、Keychain、BackgroundTasks 写的原生客户端，数据与网页版、Windows 版是同一套。免费 Apple ID 签名 7 天到期，重新签一次就行，数据不会丢。")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
