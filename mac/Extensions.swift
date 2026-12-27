import AppKit
import UniformTypeIdentifiers
import WebKit

// Only bounded, displayable metadata crosses into the Blood access panel.
// Raw WebKit errors can contain URLs and script text and stay out of the UI.
struct ExtensionAccess: Encodable {
  let label: String
  let origin: String
  let storage: Bool
  let withheld: Int
  let unrecognized: Int
  let status: String
}

extension Browser: NSMenuItemValidation {
  func validateMenuItem(_ item: NSMenuItem) -> Bool {
    switch item.action {
    case #selector(chooseExtension): return canAddExtension
    case #selector(showExtension): return (page as? WebPage)?.addon != nil && page?.busy == false
    case #selector(reviewExtension), #selector(closeExtension):
      return (page as? WebPage)?.addon != nil
    default: return true
    }
  }

  var canAddExtension: Bool {
    guard #available(macOS 15.4, *), !isPrivate, let p = page as? WebPage,
      !p.busy, p.failure == nil, p.addon == nil
    else { return false }
    return SiteExtension.eligible(p.url)
  }

  @objc func chooseExtension() {
    guard #available(macOS 15.4, *) else {
      notify("Extensions require macOS 15.4 or later.")
      return
    }
    guard let window, window.attachedSheet == nil, canAddExtension, let p = page as? WebPage,
      let url = p.url
    else {
      notify("Open an HTTPS site in a regular tab first.")
      return
    }
    let revision = p.revision
    let selection = selectionRevision
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.zip]
    panel.canChooseDirectories = false
    panel.allowsMultipleSelection = false
    panel.prompt = "Review"
    panel.message = "Choose a WebExtension ZIP from a source you trust."
    panel.beginSheetModal(for: window) { [weak self, weak p] result in
      guard result == .OK, let file = panel.url, let self, let p else { return }
      Task { @MainActor in
        let access = file.startAccessingSecurityScopedResource()
        defer { if access { file.stopAccessingSecurityScopedResource() } }
        do {
          let addon = try await SiteExtension.prepare(archive: file, for: url, owner: self)
          try await self.review(addon, source: p, revision: revision, selection: selection)
        } catch let error as SiteExtension.Failure {
          self.notify(error.localizedDescription)
        } catch {
          self.notify("WebKit couldn’t load this extension.")
        }
      }
    }
  }

  @available(macOS 15.4, *)
  func review(_ addon: SiteExtension, source p: WebPage, revision: UInt64, selection: UInt64)
    async throws
  {
    let url = addon.original
    var started = false
    defer { if !started { addon.stop() } }
    guard self.currentApproval(p, url, revision, selection) else {
      throw SiteExtension.Failure.inactive
    }
    guard let window, window.attachedSheet == nil else { throw SiteExtension.Failure.inactive }
    let sheet = NSAlert()
    sheet.alertStyle = .warning
    sheet.messageText = "Allow access to \(addon.origin) in a new tab?"
    let restrictions =
      addon.omitted.isEmpty
      ? ""
      : "\n\nArtery will withhold additional permissions. Some features may be unavailable."
    let compatibility =
      addon.unrecognized.isEmpty ? "" : " WebKit did not recognize every request."
    sheet.informativeText = """
      “\(addon.name)” is an unverified local extension. It can read and change pages on this HTTPS host in the new tab, including sign-in fields and matching frames on any port. It can send information over the network. Only use extensions you trust.

      The new tab uses your regular site data and temporary extension storage. Close it to end access. Use test accounts only.\(restrictions)\(compatibility)
      """
    sheet.addButton(withTitle: "Cancel").keyEquivalent = "\r"
    sheet.addButton(withTitle: "Allow in New Tab")
    guard await sheet.beginSheetModal(for: window) == .alertSecondButtonReturn else { return }
    guard self.currentApproval(p, url, revision, selection) else {
      throw SiteExtension.Failure.inactive
    }
    try self.launch(addon)
    started = true
  }

  func currentApproval(_ source: WebPage, _ url: URL, _ revision: UInt64, _ selection: UInt64)
    -> Bool
  {
    !isPrivate && window?.isVisible == true && page === source && !source.busy
      && source.failure == nil && source.url == url && source.revision == revision
      && selectionRevision == selection
  }

  @available(macOS 15.4, *)
  private func launch(_ addon: SiteExtension) throws {
    guard !isPrivate, canAddExtension, page?.url == addon.original else {
      throw SiteExtension.Failure.inactive
    }
    try addon.start()
    let id = session.open()
    let child = attach(id, addon: addon)
    showSelected()
    child.load(addon.original)
  }

  @discardableResult
  func sendAccess() -> Bool {
    guard !isPrivate, let host = (page as? WebPage)?.addon,
      let data = try? JSONEncoder().encode(host.access)
    else { return false }
    return data.withUnsafeBytes { bytes in
      artery_access(slot, bytes.bindMemory(to: UInt8.self).baseAddress, bytes.count)
    }
  }

  @objc func reviewExtension() {
    guard !isPrivate, let host = (page as? WebPage)?.addon else {
      notify("No extension in this tab.")
      return
    }
    host.dismiss()
    requestPalette(6)
  }

  @objc func showExtension() {
    guard let host = (page as? WebPage)?.addon else {
      notify("No extension in this tab.")
      return
    }
    host.show()
  }
  @objc func closeExtension() {
    guard let p = page as? WebPage, p.addon != nil else {
      notify("No extension in this tab.")
      return
    }
    close(session.active)
    notify("Extension tab closed", .done)
  }
}
