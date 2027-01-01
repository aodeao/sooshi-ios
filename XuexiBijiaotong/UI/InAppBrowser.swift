import SwiftUI
import SafariServices

/* 所有指向服务器网页的入口（编辑资料、AI 设置、账户安全、小工具 html…）
   都在 App 内用 SFSafariViewController 打开，不跳到外面的浏览器。 */

struct WebLink: Identifiable {
    let id = UUID()
    let url: URL
    var title: String = ""
}

struct SafariSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let config = SFSafariViewController.Configuration()
        config.entersReaderIfAvailable = false
        config.barCollapsingEnabled = true
        let vc = SFSafariViewController(url: url, configuration: config)
        vc.dismissButtonStyle = .close
        vc.preferredControlTintColor = UIColor(Theme.primary)
        return vc
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}

extension View {
    /// 挂在任意页面上：把 webLink 设上值就会在 App 内弹出网页
    func inAppBrowser(_ link: Binding<WebLink?>) -> some View {
        sheet(item: link) { item in
            SafariSheet(url: item.url)
                .ignoresSafeArea()
        }
    }
}
