import SwiftUI
import SafariServices
import WebKit

/// Left+ 内置的微博入口。
/// 默认走 SFSafariViewController：用的是系统 Safari 内核和 cookie 库，
/// 微博的访客校验（Sina Visitor System）和登录都能正常过，登录态也会保留。
/// 如果系统 Safari 模式不可用，退回 WKWebView 内置模式。
struct WeiboSheetView: View {

    @Environment(\.dismiss) private var dismiss
    @State private var useBuiltin = false

    private let home = URL(string: "https://m.weibo.cn/")!

    var body: some View {
        NavigationStack {
            Group {
                if useBuiltin {
                    WebView(url: home, browser: BrowserState())
                } else {
                    SafariView(url: home)
                        .ignoresSafeArea(edges: .bottom)
                }
            }
            .navigationTitle("微博")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(useBuiltin ? "用 Safari 内核" : "内置模式") {
                        useBuiltin.toggle()
                    }
                    .font(.footnote)
                }
            }
        }
    }
}

struct SafariView: UIViewControllerRepresentable {

    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let config = SFSafariViewController.Configuration()
        config.entersReaderIfAvailable = false
        config.barCollapsingEnabled = true
        let controller = SFSafariViewController(url: url, configuration: config)
        controller.dismissButtonStyle = .close
        controller.preferredControlTintColor = .systemBlue
        return controller
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}

final class BrowserState: ObservableObject {
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var isLoading = false
    @Published var lastError: String?
    weak var web: WKWebView?

    func goBack() { web?.goBack() }
    func goForward() { web?.goForward() }
    func reload() { web?.reload() }
    func loadHome() { web?.load(URLRequest(url: URL(string: "https://m.weibo.cn/")!)) }
}

struct WebView: UIViewRepresentable {

    let url: URL
    @ObservedObject var browser: BrowserState

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.defaultWebpagePreferences.allowsContentJavaScript = true

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        browser.web = webView
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(browser: browser) }

    final class Coordinator: NSObject, WKNavigationDelegate {
        private let browser: BrowserState

        init(browser: BrowserState) { self.browser = browser }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            browser.isLoading = true
            browser.lastError = nil
            sync(webView)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            browser.isLoading = false
            sync(webView)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            browser.isLoading = false
            browser.lastError = error.localizedDescription
            sync(webView)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            browser.isLoading = false
            browser.lastError = error.localizedDescription
            sync(webView)
        }

        private func sync(_ webView: WKWebView) {
            browser.canGoBack = webView.canGoBack
            browser.canGoForward = webView.canGoForward
        }
    }
}
