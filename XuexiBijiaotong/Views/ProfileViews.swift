import SwiftUI
import PhotosUI
import UIKit

/* 编辑资料、账户与登录设备，全部原生页面，不跳浏览器。
   昵称/用户名、头像、邮箱绑定、改密码、登录设备（自动登录 / 历史登录）都在这儿。 */

// MARK: - 编辑资料

struct EditProfileView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var nickname = ""
    @State private var username = ""
    @State private var pickerItem: PhotosPickerItem?
    @State private var avatarPreview: UIImage?
    @State private var avatarDataUrl: String?
    @State private var saving = false
    @State private var busy = false
    @State private var toast = ""
    @State private var toastBad = false

    @State private var email = ""
    @State private var code = ""
    @State private var hintCode = ""
    @State private var sending = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                avatarCard
                profileCard
                emailCard
                Button { Task { await saveProfile() } } label: {
                    Group {
                        if saving {
                            ProgressView().tint(.white)
                        } else {
                            Text("保存").font(.system(size: 16, weight: .bold))
                        }
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(Theme.primary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(saving)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 26)
        }
        .pageBackground()
        .navigationTitle("编辑资料")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            nickname = app.session?.nickname ?? ""
            username = app.session?.username ?? ""
            email = app.session?.email ?? ""
        }
        .onChange(of: pickerItem) { newValue in
            guard let newValue else { return }
            Task { await loadPick(newValue) }
        }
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

    private var avatarCard: some View {
        GlassCard {
            HStack(spacing: 14) {
                ZStack {
                    if let avatarPreview {
                        Image(uiImage: avatarPreview)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 60, height: 60)
                            .clipShape(Circle())
                    } else if let session = app.session, !session.avatar.isEmpty,
                              let url = URL(string: app.serverAddress + session.avatar) {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            letterAvatar
                        }
                        .frame(width: 60, height: 60)
                        .clipShape(Circle())
                    } else {
                        letterAvatar
                    }
                }
                .frame(width: 60, height: 60)
                .glassAvatarRim(lineWidth: 1.3)
                .shadow(color: .black.opacity(0.10), radius: 9, x: 0, y: 3)

                VStack(alignment: .leading, spacing: 8) {
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Text("换头像")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.primary)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Theme.primarySoft, in: Capsule())
                    }
                    Button {
                        Task { await removeAvatar() }
                    } label: {
                        Text("恢复默认")
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.muted)
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
        }
    }

    private var letterAvatar: some View {
        Text(String((app.session?.displayName ?? "?").prefix(1)).uppercased())
            .font(.system(size: 22, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 60, height: 60)
            .background(Theme.grad, in: Circle())
    }

    private var profileCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                textField("昵称", text: $nickname, placeholder: "显示在「我的」里")
                textField("用户名", text: $username, placeholder: "登录用的账号名")
                Text("用户名改掉之后下次登录要用新的，其他端的登录不会掉。")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var emailCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Text("邮箱")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    if !(app.session?.email ?? "").isEmpty {
                        TagChip(text: "已绑定", tint: Theme.accent, bg: Theme.accentSoft)
                    }
                    Spacer()
                }

                HStack(spacing: 8) {
                    TextField("name@example.com", text: $email)
                        .font(.system(size: 14))
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(.horizontal, 11).padding(.vertical, 9)
                        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Theme.line, lineWidth: 1))

                    Button {
                        Task { await sendCode() }
                    } label: {
                        Group {
                            if sending {
                                ProgressView().frame(width: 52)
                            } else {
                                Text("发验证码")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.white)
                            }
                        }
                        .padding(.horizontal, 12).frame(height: 36)
                        .background(Theme.primary, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(sending || email.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                if !hintCode.isEmpty {
                    Text("服务器没配发信，这次的验证码：\(hintCode)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.primary)
                }

                HStack(spacing: 8) {
                    TextField("验证码", text: $code)
                        .font(.system(size: 14))
                        .keyboardType(.numberPad)
                        .padding(.horizontal, 11).padding(.vertical, 9)
                        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Theme.line, lineWidth: 1))

                    Button {
                        Task { await bindEmail() }
                    } label: {
                        Text("绑定")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.primary)
                            .padding(.horizontal, 14).frame(height: 36)
                            .background(Theme.primarySoft, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(code.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func textField(_ label: String, text: Binding<String>, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.muted)
            TextField(placeholder, text: text)
                .font(.system(size: 14))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.horizontal, 11).padding(.vertical, 9)
                .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Theme.line, lineWidth: 1))
        }
    }

    // MARK: 动作

    private func loadPick(_ item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else { return }
        let maxSide: CGFloat = 512
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        let resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        guard let jpeg = resized.jpegData(compressionQuality: 0.82) else { return }
        avatarPreview = resized
        avatarDataUrl = "data:image/jpeg;base64," + jpeg.base64EncodedString()
        do {
            try await app.api.uploadAvatar(dataUrl: avatarDataUrl ?? "")
            await app.sync(force: true)
            toastBad = false
            toast = "头像已更新"
        } catch {
            toastBad = true
            toast = error.localizedDescription
        }
    }

    private func removeAvatar() async {
        do {
            try await app.api.removeAvatar()
            avatarPreview = nil
            avatarDataUrl = nil
            await app.sync(force: true)
            toastBad = false
            toast = "已恢复默认头像"
        } catch {
            toastBad = true
            toast = error.localizedDescription
        }
    }

    private func saveProfile() async {
        saving = true
        defer { saving = false }
        do {
            _ = try await app.api.updateProfile(nickname: nickname, username: username)
            await app.sync(force: true)
            toastBad = false
            toast = "资料已保存"
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { dismiss() }
        } catch {
            toastBad = true
            toast = error.localizedDescription
        }
    }

    private func sendCode() async {
        sending = true
        defer { sending = false }
        do {
            hintCode = try await app.api.sendEmailCode(email: email.trimmingCharacters(in: .whitespaces))
            toastBad = false
            toast = hintCode.isEmpty ? "验证码已发出" : "验证码已生成"
        } catch {
            toastBad = true
            toast = error.localizedDescription
        }
    }

    private func bindEmail() async {
        do {
            try await app.api.bindEmail(code: code.trimmingCharacters(in: .whitespaces))
            await app.sync(force: true)
            code = ""
            hintCode = ""
            toastBad = false
            toast = "邮箱已绑定"
        } catch {
            toastBad = true
            toast = error.localizedDescription
        }
    }
}

// MARK: - 登录设备

struct DevicesView: View {
    @EnvironmentObject private var app: AppState

    @State private var auto: [LoginSession] = []
    @State private var history: [LoginSession] = []
    @State private var loading = true
    @State private var toast = ""
    @State private var toastBad = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if loading {
                    ProgressView().padding(.vertical, 40)
                } else if auto.isEmpty && history.isEmpty {
                    GlassCard {
                        Text("还没有别的登录记录")
                            .font(.system(size: 13)).foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity).padding(.vertical, 22)
                    }
                } else {
                    section("自动登录", subtitle: "勾了保留登录状态的设备，打开就是登录着的", list: auto, canRevoke: true)
                    section("历史登录", subtitle: "没勾保留登录的，关掉后需要重新登录", list: history, canRevoke: true)
                }

                Text("这里和网页版、桌面版是同一份记录：在任意一端撤销，其他端立刻同步，被撤销的那台会回到登录页。")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 26)
        }
        .pageBackground()
        .navigationTitle("账号登录设备")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .task { await load() }
        .refreshable { await load() }
        .overlay(alignment: .bottom) {
            if !toast.isEmpty {
                Text(toast)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(toastBad ? Theme.danger : Theme.accent, in: Capsule())
                    .padding(.bottom, 22)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { toast = "" }
                    }
            }
        }
    }

    private func section(_ title: String, subtitle: String, list: [LoginSession], canRevoke: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.muted)
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.muted.opacity(0.8))
            }
            .padding(.horizontal, 4)

            GlassCard {
                VStack(spacing: 0) {
                    ForEach(Array(list.enumerated()), id: \.offset) { index, item in
                        HStack(spacing: 10) {
                            Text(item.device == "mobile" ? "📱" : "💻")
                                .font(.system(size: 16))
                                .frame(width: 34, height: 34)
                                .background(Theme.primarySoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 5) {
                                    Text(item.name.isEmpty ? "未知设备" : item.name)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Theme.text)
                                    if item.current {
                                        TagChip(text: "当前", tint: Theme.accent, bg: Theme.accentSoft)
                                    }
                                }
                                Text(timeText(item.lastSeen))
                                    .font(.system(size: 11))
                                    .foregroundStyle(Theme.muted)
                            }

                            Spacer()

                            if item.keep == 0 && !item.current {
                                Button {
                                    Task { await keep(item) }
                                } label: {
                                    Text("保持登录")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(Theme.primary)
                                        .padding(.horizontal, 10).padding(.vertical, 5)
                                        .background(Theme.primarySoft, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }

                            if canRevoke && !item.current {
                                Button {
                                    Task { await revoke(item) }
                                } label: {
                                    Text("撤销")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(Theme.danger)
                                        .padding(.horizontal, 10).padding(.vertical, 5)
                                        .background(Theme.dangerSoft, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 9)

                        if index < list.count - 1 {
                            Divider().background(Theme.line)
                        }
                    }
                }
            }
        }
    }

    private func timeText(_ ms: Int) -> String {
        guard ms > 0 else { return "时间未知" }
        let date = Date(timeIntervalSince1970: TimeInterval(ms) / 1000)
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M 月 d 日 HH:mm"
        return "最近活跃 " + f.string(from: date)
    }

    private func load() async {
        loading = true
        defer { loading = false }
        if let pair = try? await app.api.loginSessions() {
            auto = pair.0
            history = pair.1
        }
    }

    private func keep(_ item: LoginSession) async {
        do {
            try await app.api.setSessionKeep(id: item.id, keep: true)
            await load()
            toastBad = false
            toast = "已保持这台设备的登录"
        } catch {
            toastBad = true
            toast = error.localizedDescription
        }
    }

    private func revoke(_ item: LoginSession) async {
        do {
            try await app.api.revokeSession(id: item.id)
            await load()
            toastBad = false
            toast = "已撤销那台设备"
        } catch {
            toastBad = true
            toast = error.localizedDescription
        }
    }
}
