import SwiftUI

/* 分享码：跟网页一个口径 —— SJ 试卷 / YP 云盘文件 / GJ 小工具，
   首页那种 any 模式粘完整码自动认类型。这里只做输入与领取，认码的活交给服务端。 */
struct RedeemSheet: View {
    let mode: String
    var onDone: (Bool, String) -> Void

    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var code = ""
    @State private var message = ""
    @State private var bad = false
    @State private var busy = false

    private var fixed: Bool { mode != "any" }

    private var typeWord: String {
        switch mode {
        case "SJ": return "试卷"
        case "YP": return "云盘文件"
        case "GJ": return "小工具"
        default: return "任意类型"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Text(fixed
                         ? "这里只能领 \(mode) 开头的\(typeWord)。看到别的码会告诉你去哪儿领。"
                         : "首页能领所有类型：SJ 试卷 · YP 云盘文件 · GJ 小工具，粘完整码会自动认出是哪一类。")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    GlassCard {
                        HStack(spacing: 8) {
                            Text(fixed ? mode : "自动")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(fixed ? Theme.primaryDark : Theme.muted)
                                .padding(.horizontal, 9).padding(.vertical, 6)
                                .background(fixed ? Theme.primarySoft : Theme.surface2, in: Capsule())

                            TextField(fixed ? "输入后 5 位" : "粘贴完整码，如 SJ00012", text: $code)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                                .onChange(of: code) { newValue in
                                    let cleaned = newValue.uppercased().filter { $0.isLetter || $0.isNumber }
                                    if cleaned != newValue { code = String(cleaned.prefix(7)) }
                                    if cleaned.count > 7 { code = String(cleaned.prefix(7)) }
                                }
                        }
                    }

                    if !message.isEmpty {
                        Text(message)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(bad ? Theme.danger : Theme.accent)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button { Task { await submit() } } label: {
                        HStack(spacing: 6) {
                            if busy { ProgressView().tint(.white) }
                            Text(busy ? "领取中…" : "领取").font(.system(size: 15, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Theme.primary, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(busy || code.count < 5)
                    .opacity(code.count < 5 ? 0.55 : 1)
                }
                .padding(16)
            }
            .pageBackground()
            .navigationTitle("使用分享码")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("关闭") { dismiss() } }
            }
        }
    }

    /// fixed 模式补上前缀，any 模式按输入长度判断
    private func fullCode() -> String {
        let raw = code.uppercased()
        if fixed {
            return raw.hasPrefix(mode) ? raw : mode + raw
        }
        return raw
    }

    private func submit() async {
        busy = true
        bad = false
        defer { busy = false }
        let full = fullCode()
        guard full.count >= 7 else {
            message = "码还差几位，完整码是前缀 + 5 位数字"
            bad = true
            return
        }
        let (ok, text) = await app.redeem(code: full)
        message = text
        bad = !ok
        onDone(ok, text)
        if ok {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { dismiss() }
        }
    }
}
