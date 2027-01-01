import SwiftUI

/* 设置：跟网页 settings.html 对齐 —— AI 判题与解析、账户设置、外观主题、退出登录。
   服务器地址不在这里（地址固定走主站，只在登录页可以改）。 */
struct SettingsView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.openURL) private var openURL

    @State private var confirmLogout = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                webCard
                themeCard
                logoutCard
                versionCard
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .pageBackground()
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("确定退出登录？", isPresented: $confirmLogout, titleVisibility: Visibility.visible) {
            Button("退出登录", role: .destructive) { Task { await app.logout() } }
            Button("取消", role: .cancel) {}
        } message: {
            Text("退出会清掉本机缓存的题库，重新登录后再同步回来。")
        }
    }

    // MARK: - 网页里的那两个设置页

    private var webCard: some View {
        GlassCard {
            VStack(spacing: 10) {
                NavigationLink { AiSettingsView() } label: {
                    row(icon: "🤖", title: "AI 判题与解析", trailing: "›")
                }
                .buttonStyle(.plain)

                Divider().background(Theme.line)

                NavigationLink { SecurityView() } label: {
                    row(icon: "🔒", title: "账户设置", trailing: "›")
                }
                .buttonStyle(.plain)

                Divider().background(Theme.line)

                NavigationLink { EditProfileView() } label: {
                    row(icon: "🙋", title: "编辑资料 · 头像 · 邮箱", trailing: "›")
                }
                .buttonStyle(.plain)

                Divider().background(Theme.line)

                NavigationLink { DevicesView() } label: {
                    row(icon: "📱", title: "账号登录设备", trailing: "›")
                }
                .buttonStyle(.plain)

                Text("接口地址、模型、Key 都在这儿改，各端共用同一份配置（简答/论述默认就交给 AI 按得分点判，AI 用不了才回退系统判）。")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func row(icon: String, title: String, trailing: String) -> some View {
        HStack(spacing: 10) {
            Text(icon).font(.system(size: 15))
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.text)
            Spacer()
            Text(trailing)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.muted)
        }
        .padding(.vertical, 4)
    }

    // MARK: - 外观主题

    private var themeCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("外观主题")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.muted)

                HStack(spacing: 8) {
                    ForEach(ThemeMode.allCases) { mode in
                        Button {
                            app.themeMode = mode
                            mode.save()
                        } label: {
                            Text(mode.label)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(app.themeMode == mode ? .white : Theme.text)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(
                                    Capsule().fill(app.themeMode == mode ? Theme.primary : Color.clear)
                                )
                                .overlay(
                                    Capsule().strokeBorder(app.themeMode == mode ? Color.clear : Theme.line, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - 退出 / 版本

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

    private var versionCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("版本")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                    Spacer()
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.text)
                }
                Text("SwiftUI 写的原生客户端，数据与网页版、Windows 版同一套；界面语言照网页，控件材质用 iOS 26 的原生玻璃。")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func open(_ path: String) {
        if let url = URL(string: app.serverAddress + path) { openURL(url) }
    }
}
