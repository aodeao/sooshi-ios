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
    @State private var progress: Double = 0
    @State private var loading = true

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

            ServiceWebView(url: page.url, progress: $progress, loading: $loading)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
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
    @Binding var progress: Double
    @Binding var loading: Bool

    func makeCoordinator() -> Coordinator { Coordinator(progress: $progress, loading: $loading) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.navigationDelegate = context.coordinator
        wv.allowsBackForwardNavigationGestures = true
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

        init(progress: Binding<Double>, loading: Binding<Bool>) {
            self.progress = progress
            self.loading = loading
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
            DispatchQueue.main.async { self.loading.wrappedValue = false }
        }
    }
}
