import AppKit

extension Browser {
  @objc func newTab() {
    session.open()
    showSelected()
  }
  @objc func pinTab() {
    session.pin(session.active)
    dirty = true
  }
  @objc func duplicateTab() {
    let url = session.current.url
    newTab()
    if !url.isEmpty { navigate(url) }
  }
  @objc func closeTab() {
    if session.tabs.count == 1 && page == nil && session.resume == .none {
      window?.performClose(nil)
    } else {
      close(session.active)
    }
  }
  func close(_ id: UInt64) {
    let active = id == session.active
    let beside = surface.paired && companionID == id
    if let old = pages.removeValue(forKey: id) {
      old.update = nil
      (old as? WebPage)?.capture.detach()
      (old as? WebPage)?.stopExtension()
      old.stop()
      old.view.removeFromSuperview()
    }
    session.close(id)
    if active { showSelected() } else if beside { showPage() }
    dirty = true
  }
  @objc func reopenTab() {
    if session.reopen() { showSelected() } else { NSSound.beep() }
  }
  func switchTo(_ id: UInt64) {
    session.select(id)
    showSelected()
  }
  func cycle(_ forward: Bool) {
    session.step(forward: forward)
    showSelected()
  }
  @objc func previousTab() { cycle(false) }
  @objc func nextTab() { cycle(true) }
  @objc func selectNumber(_ sender: NSMenuItem) {
    let i = sender.tag == 9 ? session.tabs.count - 1 : sender.tag - 1
    if session.tabs.indices.contains(i) { switchTo(session.tabs[i].id) }
  }
}
