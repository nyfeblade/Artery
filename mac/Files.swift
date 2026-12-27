import AppKit
import WebKit

extension WebPage {
  func webView(
    _ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload
  ) {
    transfers?.begin(download)
  }
  func webView(
    _ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload
  ) {
    transfers?.begin(download)
  }
  func webView(
    _ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
    decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
  ) {
    if response.isForMainFrame { checkExtensionScope(response.response.url) }
    let disposition = (response.response as? HTTPURLResponse)?.value(
      forHTTPHeaderField: "Content-Disposition")
    let attached =
      disposition?.trimmingCharacters(in: .whitespaces).lowercased().hasPrefix("attachment") == true
    if attached || !response.canShowMIMEType {
      decisionHandler(response.isForMainFrame && webView.window != nil ? .download : .cancel)
    } else {
      decisionHandler(.allow)
    }
  }
  func webView(
    _ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
    initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void
  ) {
    guard let browser = transfers?.browser, browser.page === self,
      let window = browser.window, webView === web, webView.window === window,
      window.attachedSheet == nil, !browser.paletteVisible, failure == nil,
      let url = Bridge.safe(webView.url)
    else {
      completionHandler(nil)
      return
    }
    let source = frame.securityOrigin
    guard ["https", "http"].contains(source.protocol), !source.host.isEmpty else {
      completionHandler(nil)
      return
    }
    let origin = "\(source.protocol)://\(source.host)" + (source.port > 0 ? ":\(source.port)" : "")
    let selection = browser.selectionRevision
    let document = revision
    let many = parameters.allowsMultipleSelection
    let folders = parameters.allowsDirectories
    let deliver: ([URL]?) -> Void = { [weak self, weak browser, weak window] files in
      guard let self, let browser, let window, browser.window === window,
        browser.page === self, browser.selectionRevision == selection,
        self.revision == document, self.url == url, self.web.window === window,
        self.failure == nil, let files, !files.isEmpty, many || files.count == 1,
        files.allSatisfy({ $0.isFileURL })
      else {
        completionHandler(nil)
        return
      }
      completionHandler(files)
    }
    #if TESTING
      if let choose = fixturePicker, url.host() == "127.0.0.1", source.host == "127.0.0.1" {
        choose(origin, many, folders, deliver)
        return
      }
    #endif
    let panel = NSOpenPanel()
    panel.message =
      folders
      ? "Share a folder and its contents with \(origin)"
      : "Choose files to share with \(origin)"
    panel.allowsMultipleSelection = many
    panel.canChooseDirectories = folders
    panel.canChooseFiles = !folders
    panel.beginSheetModal(for: window) { response in
      deliver(response == .OK ? panel.urls : nil)
    }
  }
}
