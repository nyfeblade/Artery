import AppKit
import WebKit

@MainActor
protocol Page: AnyObject {
    var view: NSView { get }
    var url: URL? { get }
    var title: String { get }
    var canGoBack: Bool { get }
    var canGoForward: Bool { get }
    var busy: Bool { get }
    var progress: Double { get }
    var failure: String? { get }
    var update: (() -> Void)? { get set }
    func load(_ url: URL)
    func back()
    func forward()
    func reload()
    func stop()
}

@MainActor
final class WebPage: NSObject, Page, WKNavigationDelegate, WKUIDelegate {
    let web: WKWebView
    var view: NSView { web }
    var url: URL? { web.url }
    var title: String { web.title ?? "" }
    var canGoBack: Bool { web.canGoBack }
    var canGoForward: Bool { web.canGoForward }
    var busy: Bool { web.isLoading }
    var progress: Double { web.estimatedProgress }
    var failure: String?
    var update: (() -> Void)?
    var newWindow: ((WKWebViewConfiguration) -> WKWebView?)?
    var closeWindow: (() -> Void)?
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard action.targetFrame == nil else { return nil }
        return newWindow?(configuration)
    }
    func webViewDidClose(_ webView: WKWebView) { closeWindow?() }
    private var observed: [NSKeyValueObservation] = []
    private var requested: URL?
    private var queued = false

    init(store: WKWebsiteDataStore, config supplied: WKWebViewConfiguration? = nil) {
        let config = supplied ?? WKWebViewConfiguration()
        config.websiteDataStore = store
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        web = WKWebView(frame: .zero, configuration: config)
        super.init()
        web.allowsBackForwardNavigationGestures = true
        web.navigationDelegate = self
        web.uiDelegate = self
        watch(\.url)
        watch(\.title)
        watch(\.estimatedProgress)
        watch(\.canGoBack)
        watch(\.canGoForward)
        watch(\.isLoading)
    }
    private func watch<T>(_ key: KeyPath<WKWebView, T>) {
        observed.append(web.observe(key, options: [.new]) { [weak self] _,_ in
            MainActor.assumeIsolated { self?.changed() }
        })
    }
    private func changed() {
        guard !queued else { return }
        queued = true
        DispatchQueue.main.async { [weak self] in
            self?.queued = false
            self?.update?()
        }
    }

    func load(_ url: URL) {
        guard let url = Bridge.safe(url) else { return }
        requested = url
        failure = nil
        web.load(URLRequest(url: url))
    }
    func back() { web.goBack() }
    func forward() { web.goForward() }
    func reload() {
        if failure != nil, let requested { load(requested) }
        else { web.reload() }
    }
    func stop() { web.stopLoading() }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        let url = action.request.url
        let safe = Bridge.safe(url) != nil || url?.absoluteString == "about:blank"
        let embedded = action.targetFrame?.isMainFrame == false && ["data", "blob", "about"].contains(url?.scheme ?? "")
        decisionHandler(safe || embedded ? .allow : .cancel)
    }
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        failure = nil
        changed()
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        requested = web.url
        changed()
    }
    private func failed(_ error: Error) {
        let info = error as NSError
        guard !(info.domain == NSURLErrorDomain && info.code == NSURLErrorCancelled),
              !(info.domain == WKError.errorDomain && info.code == 102) else { return }
        requested = (info.userInfo[NSURLErrorFailingURLErrorKey] as? URL) ?? requested
        failure = info.localizedDescription
        changed()
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        failed(error)
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        failed(error)
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        failure = "The page stopped responding. Reload to try again."
        changed()
    }
}
