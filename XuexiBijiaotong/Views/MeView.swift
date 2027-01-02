import SwiftUI
import UIKit

/* 我的：跟网页 me.html 一模一样的内容 ——
   头像（玻璃圆框）+ 名字 + 编辑 + 加入时间 + 四格统计、连续学习四行、
   导出题库 / 设置两个入口。服务器地址不再出现在这里。 */
struct MeView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var net: NetworkMonitor
    @Environment(\.openURL) private var openURL
    @State private var webLink: WebLink?

    @State private var confirmLogout = false
    @State private var exporting = false
    @State private var exportURL: URL?
    @State private var toast = ""
    @State private var toastBad = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    profileCard
                    studyCard
                    actionsCard
                    aboutCard
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .pageBackground()
            .navigationTitle("我的")
            .navigationBarTitleDisplayMode(.inline)
            .refreshable { await app.sync(force: true) }
            .confirmationDialog("确定退出登录？", isPresented: $confirmLogout, titleVisibility: Visibility.visible) {
                Button("退出登录", role: .destructive) { Task { await app.logout() } }
                Button("取消", role: .cancel) {}
            } message: {
                Text("退出会清掉本机缓存的题库，重新登录后再同步回来。")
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
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { toast = "" }
                        }
                }
            }
            .inAppBrowser($webLink)
        }
    }

    // MARK: - 账号卡

    private var profileCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    AvatarGlass()

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text(app.session?.displayName ?? "…")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(Theme.text)
                                .lineLimit(1)

                            NavigationLink { EditProfileView() } label: {
                                Text("编辑")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(Theme.primary)
                                    .padding(.horizontal, 9).padding(.vertical, 2)
                                    .background(Theme.primarySoft, in: Capsule())
                                    .overlay(Capsule().strokeBorder(Theme.primary.opacity(0.18), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }

                        Text(subline)
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.muted)
                            .lineLimit(2)

                        HStack(spacing: 6) {
                            Circle()
                                .fill(net.online ? Theme.accent : Color(hex: 0xF59E0B))
                                .frame(width: 6, height: 6)
                            Text(net.online ? "已联网" : "离线（用本地缓存）")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Theme.muted)
                        }
                    }
                    Spacer()
                }

                Divider().background(Theme.line)

                HStack(spacing: 0) {
                    statCell("题库", "\(app.stats.decks)")
                    statCell("题目", "\(app.stats.questions)")
                    statCell("练习次数", "\(app.stats.attempts)")
                    statCell("正确率", "\(app.stats.accuracy)", suffix: "%")
                }
            }
        }
    }

    private func statCell(_ label: String, _ value: String, suffix: String? = nil) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(Theme.muted)
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(value)
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.text)
                if let suffix {
                    Text(suffix)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var subline: String {
        guard let user = app.session else { return "" }
        var text = ""
        if !user.nickname.isEmpty { text += "@" + user.username + " · " }
        if user.createdAt > 0 {
            let date = Date(timeIntervalSince1970: TimeInterval(user.createdAt) / 1000)
            let f = DateFormatter()
            f.locale = Locale(identifier: "zh_CN")
            f.dateFormat = "yyyy 年 M 月 d 日"
            text += "加入于 " + f.string(from: date)
        }
        return text
    }

    // MARK: - 学习数据

    private var studyCard: some View {
        GlassCard {
            VStack(spacing: 0) {
                dataRow(glyph: .streak, title: "连续学习", value: "\(app.stats.streak) 天", tint: Theme.primary)
                Divider().background(Theme.line).padding(.vertical, 2)
                dataRow(glyph: .days, title: "累计学习天数", value: "\(app.stats.activeDays) 天", tint: Theme.primary)
                Divider().background(Theme.line).padding(.vertical, 2)
                dataRow(glyph: .wrongCount, title: "错题总数", value: "\(app.stats.wrong) 题", tint: Theme.danger)
                Divider().background(Theme.line).padding(.vertical, 2)
                dataRow(glyph: .dueReview, title: "今日待复习", value: "\(app.stats.due) 题", tint: Color(hex: 0xD97706))
            }
        }
    }

    private func dataRow(glyph: Glyph, title: String, value: String, tint: Color) -> some View {
        HStack(spacing: 10) {
            LineIcon(glyph: glyph, size: 18, tint: tint, lineWidth: 1.7)
                .frame(width: 22, height: 18, alignment: .leading)
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.text)
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
        }
        .padding(.vertical, 8)
    }

    // MARK: - 动作

    private var actionsCard: some View {
        VStack(spacing: 10) {
            Button { Task { await doExport() } } label: {
                actionRow(glyph: .download, title: exporting ? "正在导出…" : "导出题库", trailing: "›")
            }
            .buttonStyle(.plain)
            .disabled(exporting)

            if let exportURL {
                ShareLink(item: exportURL) {
                    HStack(spacing: 6) {
                        Image(systemName: "square.and.arrow.up")
                        Text("保存 / 分享导出的 JSON")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Theme.primary, in: Capsule())
                }
            }

            NavigationLink { SettingsView() } label: {
                actionRow(glyph: .tool, title: "设置", trailing: "›")
            }
            .buttonStyle(.plain)
        }
    }

    private func actionRow(glyph: Glyph, title: String, trailing: String) -> some View {
        GlassCard(padding: 14) {
            HStack(spacing: 10) {
                LineIcon(glyph: glyph, size: 18, tint: Theme.primaryDark, lineWidth: 1.7)
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Spacer()
                Text(trailing)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    private var aboutCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 8) {
                SyncStatusRow()
                HStack {
                    Text("版本")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                    Spacer()
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.text)
                }
            }
        }
    }

    private func doExport() async {
        exporting = true
        defer { exporting = false }
        do {
            let url = try await app.api.exportDecks(to: StudyFiles.downloads)
            exportURL = url
            toastBad = false
            toast = "已导出，点下面的按钮保存"
        } catch {
            toastBad = true
            toast = error.localizedDescription
        }
    }
}

/* 头像：渐变首字母（或服务器头像）+ 一圈 iOS 26 原生玻璃框 */
struct AvatarGlass: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        /* 头像：不套玻璃环。玻璃感只在边缘内侧——顶部强受光、两侧衰减、底部一点反光，
           外缘压一条 0.8pt 暗键线收边（对齐 iOS 26 Liquid Glass 的受光方向） */
        avatarContent
            .frame(width: 72, height: 72)
            .clipShape(Circle())
            .glassAvatarRim(lineWidth: 1.6)
            .shadow(color: .black.opacity(0.10), radius: 10, x: 0, y: 4)
    }


    @ViewBuilder
    private var avatarContent: some View {
        if let user = app.session, !user.avatar.isEmpty,
           let url = URL(string: app.serverAddress + user.avatar) {
            AsyncImage(url: url) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                letterAvatar
            }
        } else {
            letterAvatar
        }
    }

    private var letterAvatar: some View {
        Text(String((app.session?.displayName ?? "?").prefix(1)).uppercased())
            .font(.system(size: 27, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 64, height: 64)
            .background(Theme.grad, in: Circle())
    }
}

/* 头像玻璃受光：光全在边缘内侧，不在外面套一圈（否则就是甜甜圈） */
extension View {
    func glassAvatarRim(lineWidth: CGFloat = 1.5) -> some View {
        self
            .overlay {
                Circle().strokeBorder(
                    LinearGradient(
                        gradient: Gradient(stops: [
                            .init(color: .white.opacity(0.62), location: 0.00),
                            .init(color: .white.opacity(0.12), location: 0.40),
                            .init(color: .white.opacity(0.05), location: 0.62),
                            .init(color: .white.opacity(0.22), location: 1.00),
                        ]),
                        startPoint: .top, endPoint: .bottom
                    ),
                    lineWidth: lineWidth
                )
                .allowsHitTesting(false)
            }
            .overlay {
                Circle()
                    .strokeBorder(Color.black.opacity(0.15), lineWidth: 0.8)
                    .allowsHitTesting(false)
            }
    }
}
