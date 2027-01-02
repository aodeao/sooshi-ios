import SwiftUI

/* AI 判题配置（原生，不跳网页）：接口地址 / 模型 / Key / 是否用站长共享的 Key。
   简答和论述默认就交给 AI 按得分点判，没绑 Key 或接口挂了服务端自动回退系统判。 */

struct AiSettingsView: View {
    @EnvironmentObject private var app: AppState

    @State private var config = AIConfig()
    @State private var baseUrl = ""
    @State private var model = ""
    @State private var apiKey = ""
    @State private var loading = true
    @State private var saving = false
    @State private var toast = ""
    @State private var toastBad = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                statusCard
                if loading {
                    ProgressView().padding(.vertical, 20)
                } else {
                    formCard
                    if config.canUseShared { sharedCard }
                    tipCard
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 26)
        }
        .pageBackground()
        .navigationTitle("AI 判题与解析")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .overlay(alignment: .bottom) {
            if !toast.isEmpty {
                Text(toast)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(toastBad ? Theme.danger : Theme.accent, in: Capsule())
                    .padding(.bottom, 22)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { toast = "" }
                    }
            }
        }
    }

    private var statusCard: some View {
        GlassCard {
            HStack(spacing: 10) {
                Circle()
                    .fill(config.hasKey ? Theme.accent : Color(hex: 0xD97706))
                    .frame(width: 8, height: 8)
                VStack(alignment: .leading, spacing: 2) {
                    Text(config.hasKey ? "AI 已可用" : "还没配 Key，简答/论述现在走系统判")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    Text(config.hasKey
                         ? "当前：\(config.model)  ·  \(config.keyMask)"
                         : "填一个 Key 之后，主观题就交给 AI 按得分点判")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(2)
                }
                Spacer()
            }
        }
    }

    private var formCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                field("接口地址", placeholder: "https://api.openai.com/v1", text: $baseUrl, secure: false)
                field("模型", placeholder: "gpt-4o-mini", text: $model, secure: false)
                field("API Key", placeholder: config.ownHasKey ? "留空＝不改（现在 \(config.ownKeyMask)）" : "sk-…", text: $apiKey, secure: true)

                Button { Task { await save() } } label: {
                    Group {
                        if saving {
                            ProgressView().tint(.white)
                        } else {
                            Text("保存").font(.system(size: 15, weight: .bold))
                        }
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Theme.primary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(saving)
            }
        }
    }

    private var sharedCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("用站长共享的 Key")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Text(config.sharedFrom.isEmpty
                     ? "站长把 AI 共享给了你，可以直接用，不用自己填 Key。"
                     : "来自 @\(config.sharedFrom) · \(config.sharedModel)")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)

                Toggle(isOn: Binding(
                    get: { config.preferShared },
                    set: { value in Task { await toggleShared(value) } }
                )) {
                    Text(config.preferShared ? "正在用共享 Key" : "用我自己的 Key")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.text)
                }
                .tint(Theme.primary)
            }
        }
    }

    private var tipCard: some View {
        GlassCard {
            Text("这几项各端一起用：网页版、Windows 版、iOS 都读同一份配置。判分口径也一样 —— 简答/论述按得分点给绿/黄/红，写成「得分点一/二/三」。")
                .font(.system(size: 11))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func field(_ label: String, placeholder: String, text: Binding<String>, secure: Bool) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.muted)
            Group {
                if secure {
                    SecureField(placeholder, text: text)
                } else {
                    TextField(placeholder, text: text)
                }
            }
            .font(.system(size: 14))
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .keyboardType(secure ? .asciiCapable : .URL)
            .padding(.horizontal, 11).padding(.vertical, 9)
            .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Theme.line, lineWidth: 1))
        }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        if let cfg = try? await app.api.aiConfig() {
            config = cfg
            baseUrl = cfg.ownBaseUrl.isEmpty ? cfg.baseUrl : cfg.ownBaseUrl
            model = cfg.ownModel.isEmpty ? cfg.model : cfg.ownModel
        }
    }

    private func save() async {
        saving = true
        defer { saving = false }
        do {
            config = try await app.api.saveAIConfig(baseUrl: baseUrl.trimmingCharacters(in: .whitespaces),
                                                    model: model.trimmingCharacters(in: .whitespaces),
                                                    apiKey: apiKey.trimmingCharacters(in: .whitespaces))
            apiKey = ""
            toastBad = false
            toast = config.hasKey ? "已保存，AI 判题可用" : "已保存，但还没生效（Key 没填上）"
        } catch {
            toastBad = true
            toast = error.localizedDescription
        }
    }

    private func toggleShared(_ on: Bool) async {
        do {
            config = try await app.api.useSharedAI(on)
            toastBad = false
            toast = on ? "已切到共享 Key" : "已切回自己的 Key"
        } catch {
            toastBad = true
            toast = error.localizedDescription
        }
    }
}

/* 账户设置（原生）：改密码。邮箱绑定仍在网页走验证码，这里给个入口提示。 */
struct SecurityView: View {
    @EnvironmentObject private var app: AppState

    @State private var current = ""
    @State private var next = ""
    @State private var confirm = ""
    @State private var saving = false
    @State private var toast = ""
    @State private var toastBad = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                GlassCard {
                    HStack(spacing: 10) {
                        LineIcon(glyph: .lock, size: 18, tint: Theme.muted, lineWidth: 1.6)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(app.session?.username ?? "")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.text)
                            Text("密码至少 6 位")
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.muted)
                        }
                        Spacer()
                    }
                }

                GlassCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("修改密码")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.text)

                        SecureField("当前密码", text: $current)
                            .textContentType(.password)
                            .modifier(FieldBox())
                        SecureField("新密码", text: $next)
                            .textContentType(.newPassword)
                            .modifier(FieldBox())
                        SecureField("再输一次新密码", text: $confirm)
                            .textContentType(.newPassword)
                            .modifier(FieldBox())

                        Button { Task { await submit() } } label: {
                            Group {
                                if saving {
                                    ProgressView().tint(.white)
                                } else {
                                    Text("保存").font(.system(size: 15, weight: .bold))
                                }
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Theme.primary, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(saving)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 26)
        }
        .pageBackground()
        .navigationTitle("账户设置")
        .navigationBarTitleDisplayMode(.inline)
        .overlay(alignment: .bottom) {
            if !toast.isEmpty {
                Text(toast)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(toastBad ? Theme.danger : Theme.accent, in: Capsule())
                    .padding(.bottom, 22)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { toast = "" }
                    }
            }
        }
    }

    private func submit() async {
        guard next.count >= 6 else {
            toastBad = true; toast = "新密码至少 6 位"; return
        }
        guard next == confirm else {
            toastBad = true; toast = "两次输入的新密码不一样"; return
        }
        saving = true
        defer { saving = false }
        do {
            try await app.api.changePassword(current: current, next: next)
            current = ""; next = ""; confirm = ""
            toastBad = false
            toast = "密码已改好"
        } catch {
            toastBad = true
            toast = error.localizedDescription
        }
    }
}

private struct FieldBox: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.system(size: 14))
            .padding(.horizontal, 11).padding(.vertical, 9)
            .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Theme.line, lineWidth: 1))
    }
}
