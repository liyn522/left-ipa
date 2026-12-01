import SwiftUI
import WebKit

/// Left+ 内置的微博入口：用 WKWebView 直接加载微博网页版（m.weibo.cn）。
/// 登录态通过默认 WKWebsiteDataStore 持久化，和隐私空间互不干扰。
struct WeiboSheetView: View {

    @Environment(\.dismiss) private var dismiss
    @StateObject private var browser = BrowserState()

    private let home = URL(string: "https://m.weibo.cn")!

    var body: some View {
        NavigationStack {
            WebView(url: home, browser: browser)
                .navigationTitle("微博")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("关闭") { dismiss() }
                    }
                    ToolbarItemGroup(placement: .bottomBar) {
                        Button { browser.goBack() } label: { Image(systemName: "chevron.left") }
                            .disabled(!browser.canGoBack)
                        Spacer()
                        Button { browser.goForward() } label: { Image(systemName: "chevron.right") }
                            .disabled(!browser.canGoForward)
                        Spacer()
                        Button { browser.reload() } label: { Image(systemName: "arrow.clockwise") }
                        Spacer()
                        Button { browser.loadHome() } label: { Image(systemName: "house") }
                    }
                }
                .overlay(alignment: .top) {
                    if browser.isLoading {
                        ProgressView()
                            .padding(8)
                            .background(.ultraThinMaterial, in: Capsule())
                            .padding(.top, 8)
                    }
                }
        }
    }
}

final class BrowserState: ObservableObject {
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var isLoading = false
    weak var web: WKWebView?

    func goBack() { web?.goBack() }
    func goForward() { web?.goForward() }
    func reload() { web?.reload() }
    func loadHome() { web?.load(URLRequest(url: URL(string: "https://m.weibo.cn")!)) }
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
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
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
            sync(webView)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            browser.isLoading = false
            sync(webView)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            browser.isLoading = false
            sync(webView)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            browser.isLoading = false
            sync(webView)
        }

        private func sync(_ webView: WKWebView) {
            browser.canGoBack = webView.canGoBack
            browser.canGoForward = webView.canGoForward
        }
    }
}
