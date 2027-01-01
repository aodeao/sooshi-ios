import SwiftUI
import WebKit

/* 海经服务这些校内站点：用 App 自己的页面壳装（原生标题栏 + 玻璃圆返回键 + 进度条），
   不是 Safari，也不是带地址栏的浏览器 —— 看起来就是 App 里的一个页面。 */

struct ServicePage: Hashable, Identifiable {
    var id: String { url }
    var title: String
    var url: String
}

struct ServiceView: View {
    let page: ServicePage

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var progress: Double = 0
    @State private var loading = true
    @State private var errorText: String?
    @State private var reloadKey = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                GlassBackButton { dismiss() }

                Text(page.title)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)

                Spacer()

                if loading {
                    ProgressView().scaleEffect(0.7)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            if progress > 0 && progress < 1 {
                ProgressView(value: progress)
                    .tint(Theme.primary)
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
            }

            ZStack {
                ServiceWebView(url: page.url, reloadKey: reloadKey,
                               progress: $progress, loading: $loading, errorText: $errorText)
                    .id(reloadKey)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                /* 打不开的时候不白屏：说清楚 + 给两条出路 */
                if let msg = errorText {
                    VStack(spacing: 12) {
                        LineIcon(glyph: .cloud, size: 40, tint: Theme.muted, lineWidth: 1.6)
                        Text("这个页面没打开")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.text)
                        Text(msg)
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.muted)
                            .multilineTextAlignment(.center)
                        Text("校内系统一般要连校园网；不在校内请先连学校 VPN 再试")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.muted)
                            .multilineTextAlignment(.center)
                        HStack(spacing: 10) {
                            Button {
                                errorText = nil
                                loading = true
                                reloadKey += 1
                            } label: {
                                Text("重试")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 18).padding(.vertical, 9)
                                    .background(Theme.primary, in: Capsule())
                            }
                            .buttonStyle(.plain)

                            Button {
                                if let u = URL(string: page.url) { openURL(u) }
                            } label: {
                                Text("用浏览器打开")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Theme.primary)
                                    .padding(.horizontal, 18).padding(.vertical, 9)
                                    .background(Theme.primarySoft, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.top, 2)
                    }
                    .padding(20)
                    .frame(maxWidth: 320)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Theme.line, lineWidth: 1))
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .padding(.bottom, 10)
        }
        .pageBackground()
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
    }
}

struct ServiceWebView: UIViewRepresentable {
    let url: String
    var reloadKey: Int = 0
    @Binding var progress: Double
    @Binding var loading: Bool
    @Binding var errorText: String?

    func makeCoordinator() -> Coordinator {
        Coordinator(progress: $progress, loading: $loading, errorText: $errorText)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        /* 校园站按浏览器识 UA，WebKit 默认 UA 有时被当成爬虫挡掉 */
        config.applicationNameForUserAgent = "Safari/604.1"
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.navigationDelegate = context.coordinator
        wv.allowsBackForwardNavigationGestures = true
        wv.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        context.coordinator.observe(wv)
        if let u = URL(string: url) {
            wv.load(URLRequest(url: u))
        }
        return wv
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        private var kvo: NSKeyValueObservation?
        private let progress: Binding<Double>
        private let loading: Binding<Bool>
        private let errorText: Binding<String?>

        init(progress: Binding<Double>, loading: Binding<Bool>, errorText: Binding<String?>) {
            self.progress = progress
            self.loading = loading
            self.errorText = errorText
        }

        func observe(_ wv: WKWebView) {
            kvo = wv.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
                let value = view.estimatedProgress
                DispatchQueue.main.async { self?.progress.wrappedValue = value }
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async { self.loading.wrappedValue = false }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.async {
                self.loading.wrappedValue = false
                self.errorText.wrappedValue = Self.friendly(error)
            }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.async {
                self.loading.wrappedValue = false
                self.errorText.wrappedValue = Self.friendly(error)
            }
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            DispatchQueue.main.async { self.errorText.wrappedValue = nil }
        }

        private static func friendly(_ error: Error) -> String {
            let ns = error as NSError
            switch ns.code {
            case -1022:
                return "被系统的安全策略拦住了（http 站点），已经在本版放开，若还这样请反馈"
            case NSURLErrorCannotFindHost, NSURLErrorDNSLookupFailed:
                return "域名解析不到。校内站点大多只在校园网 / 学校 VPN 内可达"
            case NSURLErrorNotConnectedToInternet:
                return "现在手机没网"
            case NSURLErrorTimedOut:
                return "连上了但一直没回应（超时）"
            case NSURLErrorCannotConnectToHost:
                return "服务器拒绝连接，可能只对校内网开放"
            default:
                return "\(ns.localizedDescription)（\(ns.code)）"
            }
        }
    }
}
