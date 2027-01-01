import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var net: NetworkMonitor

    @State private var server = ""
    @State private var saved = false
    @State private var confirmLogout = false

    var body: some View {
        NavigationStack {
            Form {
                Section("账号") {
                    LabeledContent("用户名", value: app.session?.username ?? "—")
                    LabeledContent("连接", value: net.online ? "已联网" : "离线（用本地缓存）")
                }

                Section("服务器") {
                    TextField("地址", text: $server)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                    Button(saved ? "已保存" : "保存地址") {
                        app.serverAddress = server
                        saved = true
                    }
                    .disabled(server.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                Section("同步") {
                    LabeledContent("上次同步", value: app.lastSyncText.replacingOccurrences(of: "上次同步 ", with: ""))
                    LabeledContent("科目", value: "\(app.subjects.count)")
                    LabeledContent("卡组", value: "\(app.decks.count)")
                    LabeledContent("云盘文件", value: "\(app.driveFiles.count)")
                    LabeledContent("小工具", value: "\(app.tools.count)")
                    if app.syncing {
                        HStack {
                            ProgressView()
                            Text(app.syncText.isEmpty ? "同步中…" : app.syncText)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    if let error = app.errorText {
                        Text("同步失败：\(error)")
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                    Text("登录时、每次启动、回到前台都会自动同步；题库变动在电脑端或网页端改完，下次打开手机就更新。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button(role: .destructive) {
                        confirmLogout = true
                    } label: {
                        Text("退出登录")
                    }
                } footer: {
                    Text("退出会清掉本机缓存的题库，重新登录后再同步回来。")
                }

                Section("关于") {
                    LabeledContent("版本", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                    Text("用 SwiftUI、URLSession、Keychain、BackgroundTasks 等系统组件写的原生客户端，数据与 Windows 版、网页版是同一套。免费 Apple ID 签名 7 天到期后，用 Xcode 重新 Build 一次即可，数据不会丢。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("设置")
            .onAppear { server = app.serverAddress }
            .confirmationDialog("确定退出登录？", isPresented: $confirmLogout, titleVisibility: .visible) {
                Button("退出登录", role: .destructive) {
                    Task { await app.logout() }
                }
                Button("取消", role: .cancel) {}
            }
        }
    }
}
