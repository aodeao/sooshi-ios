import SwiftUI

@main
struct XuexiApp: App {
    @StateObject private var app: AppState

    init() {
        let state = AppState()
        _app = StateObject(wrappedValue: state)
        /* 后台刷新必须在启动阶段注册，这里一次注册，之后每次同步完再排下一次 */
        BackgroundRefresh.register(app: state)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(app)
                .environmentObject(NetworkMonitor.shared)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Group {
            if app.session == nil {
                if app.booting {
                    SplashView()
                } else {
                    LoginView()
                }
            } else {
                HomeView()
            }
        }
        .preferredColorScheme(app.themeMode.colorScheme)
        .task {
            await app.restoreSession()
            await app.sync(force: false)
            BackgroundRefresh.schedule()
        }
        .onChange(of: phase) { newPhase in
            guard newPhase == .active, app.session != nil else { return }
            Task { await app.sync(force: false) }
        }
    }
}

struct SplashView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "book.closed.fill")
                .font(.system(size: 46))
                .foregroundStyle(.tint)
            Text("学习比较通")
                .font(.title3.weight(.semibold))
            ProgressView()
        }
    }
}
