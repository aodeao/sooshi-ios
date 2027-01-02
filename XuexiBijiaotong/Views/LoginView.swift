import SwiftUI
import UIKit

struct LoginView: View {
    @EnvironmentObject private var app: AppState
    @State private var username = ""
    @State private var password = ""
    @State private var server = ""
    @State private var showServer = false
    @State private var busy = false
    @State private var errorText = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(spacing: 8) {
                        Image(systemName: "book.closed.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(.tint)
                        Text("学习比较通")
                            .font(.title2.bold())
                        Text("和电脑版同一个账号，登录后自动同步题库")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 28)

                    VStack(spacing: 12) {
                        TextField("用户名或邮箱", text: $username)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .textContentType(.username)
                            .padding(12)
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        SecureField("密码", text: $password)
                            .textContentType(.password)
                            .padding(12)
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    if !errorText.isEmpty {
                        Text(errorText)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button {
                        Task { await submit() }
                    } label: {
                        HStack {
                            if busy { ProgressView().tint(.white) }
                            Text(busy ? "登录中…" : "登录")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(busy || username.isEmpty || password.isEmpty)

                    DisclosureGroup(isExpanded: $showServer) {
                        TextField("服务器地址", text: $server)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                            .padding(12)
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .onSubmit { app.serverAddress = server }
                        Button("保存地址") { app.serverAddress = server }
                            .font(.footnote)
                    } label: {
                        Text("服务器地址")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(20)
            }
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                server = app.serverAddress
                if username.isEmpty, let saved = UserDefaults.standard.string(forKey: "session.username") {
                    username = saved
                }
            }
        }
    }

    @MainActor
    private func submit() async {
        busy = true
        errorText = ""
        defer { busy = false }
        if !server.isEmpty, server != app.serverAddress { app.serverAddress = server }
        if let message = await app.login(username: username, password: password) {
            errorText = message
        }
    }
}
