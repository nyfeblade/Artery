import WebKit

/// One small texture per visible pin. Never start a page for a favicon.
@MainActor
final class PinIcons {
  private final class Entry {
    weak var page: WebPage?
    let revision: UInt64
    var pending: Data?
    var uploaded = false
    @MainActor init(_ page: WebPage) {
      self.page = page
      revision = page.revision
    }
  }
  private var entries = [UInt64: Entry]()
  #if TESTING
    var visible: Set<UInt64> { Set(entries.compactMap { $1.uploaded ? $0 : nil }) }
  #endif

  /// Called only after sync has returned the Blood desktop handle.
  func project(_ browser: Browser) {
    let pins = browser.session.tabs.prefix(6).prefix(while: { $0.pinned })
    if pins.isEmpty && entries.isEmpty { return }
    for (id, entry) in entries {
      guard let page = entry.page, browser.pages[id] === page,
        page.revision == entry.revision, page.failure == nil,
        pins.contains(where: { $0.id == id })
      else {
        entries[id] = nil
        if entry.uploaded { _ = artery_pin_icon(browser.slot, id, nil, 0) }
        continue
      }
      if let pixels = entry.pending {
        entry.pending = nil
        entry.uploaded = pixels.withUnsafeBytes {
          artery_pin_icon(browser.slot, id, $0.bindMemory(to: UInt8.self).baseAddress, $0.count)
        }
      }
    }
    guard browser.renderedLayout == .sidebar else { return }
    for pin in pins where entries[pin.id] == nil {
      guard let page = browser.pages[pin.id] as? WebPage, !page.busy, page.failure == nil,
        page.committed, Bridge.safe(page.url) != nil
      else { continue }
      let entry = Entry(page)
      entries[pin.id] = entry
      page.web.callAsyncJavaScript(Self.icon, arguments: [:], in: nil, in: .defaultClient) {
        [weak entry, weak browser] result in
        guard let entry, let browser, entry.page?.revision == entry.revision,
          case .success(let value) = result, let text = value as? String, text.utf8.count == 8536,
          let data = Data(base64Encoded: text), data.count == 6400
        else { return }
        entry.pending = data
        browser.dirty = true
      }
    }
  }

  // Decode in WebKit's isolated world. Read only same-origin or embedded
  // icons, omit credentials and referrers, and never follow redirects.
  private static let icon = """
    const link = document.querySelector('link[rel~="icon" i][href]');
    const url = new URL(link ? link.href : '/favicon.ico', location.href);
    const embedded = url.protocol === 'data:' && /^data:image\\//i.test(url.href);
    if (url.href.length > 180000 || (!embedded &&
        (url.origin !== location.origin || url.protocol !== location.protocol ||
         url.username || url.password))) return null;
    const response = await fetch(url, {credentials:'omit', redirect:'error',
        mode:'same-origin', referrerPolicy:'no-referrer', signal:AbortSignal.timeout(2500)});
    if (!response.ok || !/^image\\//i.test(response.headers.get('Content-Type') || '')) return null;
    const reader = response.body.getReader();
    const chunks = [];
    let bytes = 0;
    for (;;) {
      const chunk = await reader.read();
      if (chunk.done) break;
      bytes += chunk.value.byteLength;
      if (bytes > 131072) { await reader.cancel(); return null; }
      chunks.push(chunk.value);
    }
    const blob = new Blob(chunks, {type:response.headers.get('Content-Type')});
    const bitmap = await createImageBitmap(blob, {resizeWidth:40,resizeHeight:40});
    const canvas = document.createElement('canvas');
    canvas.width = canvas.height = 40;
    const ctx = canvas.getContext('2d');
    ctx.drawImage(bitmap,0,0,40,40);
    bitmap.close();
    return btoa(String.fromCharCode(...ctx.getImageData(0,0,40,40).data));
    """
}
