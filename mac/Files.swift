import AppKit
import WebKit

@MainActor
final class Transfers: NSObject, WKDownloadDelegate {
  private var active: [ObjectIdentifier: WKDownload] = [:]
  private var files: [ObjectIdentifier: URL] = [:]
  weak var window: NSWindow?
  #if TESTING
    var fixtureDirectory: URL?
  #endif
  var notice: ((String) -> Void)?

  func begin(_ download: WKDownload) {
    active[ObjectIdentifier(download)] = download
    download.delegate = self
  }

  func download(
    _ download: WKDownload, decideDestinationUsing response: URLResponse,
    suggestedFilename: String, completionHandler: @escaping (URL?) -> Void
  ) {
    guard let window, window.attachedSheet == nil else {
      completionHandler(nil)
      finish(download)
      return
    }
    #if TESTING
      if let directory = fixtureDirectory, response.url?.host() == "127.0.0.1" {
        let url = directory.appending(path: "download.txt")
        files[ObjectIdentifier(download)] = url
        completionHandler(url)
        return
      }
    #endif
    let panel = NSSavePanel()
    panel.canCreateDirectories = true
    panel.nameFieldStringValue = (suggestedFilename as NSString).lastPathComponent
    panel.message = "Save a download from \(response.url?.host() ?? "this page")"
    panel.beginSheetModal(for: window) { [weak self] result in
      guard result == .OK, let path = panel.url, let self else {
        completionHandler(nil)
        self?.finish(download)
        return
      }
      self.files[ObjectIdentifier(download)] = path
      completionHandler(path)
      self.notice?("Downloading \(path.lastPathComponent)…")
    }
  }
  private func finish(_ download: WKDownload) {
    let key = ObjectIdentifier(download)
    files.removeValue(forKey: key)
    active.removeValue(forKey: key)
  }
  func downloadDidFinish(_ download: WKDownload) {
    if let path = files[ObjectIdentifier(download)] { notice?("Saved \(path.lastPathComponent)") }
    finish(download)
  }
  func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
    if active[ObjectIdentifier(download)] != nil {
      notice?("Download failed. \(error.localizedDescription)")
    }
    finish(download)
  }
}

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
    guard let window = webView.window, window.attachedSheet == nil else {
      completionHandler(nil)
      return
    }
    let panel = NSOpenPanel()
    panel.message = "Choose files to share with \(frame.securityOrigin.host)"
    panel.allowsMultipleSelection = parameters.allowsMultipleSelection
    panel.canChooseDirectories = parameters.allowsDirectories
    panel.canChooseFiles = !parameters.allowsDirectories
    panel.beginSheetModal(for: window) { response in
      completionHandler(response == .OK ? panel.urls : nil)
    }
  }
}
