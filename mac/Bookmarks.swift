import AppKit
import UniformTypeIdentifiers

extension Browser {
  // The picker is the only source of filenames. In particular, a page cannot
  // trigger a profile scan or provide the path of a file to open or replace.
  private func chooseBookmarkFile(export: Bool, _ selected: @escaping (URL) -> Void) {
    guard let window, window.attachedSheet == nil, library.available else { return }
    #if TESTING
      if let bookmarkChooser {
        if let file = bookmarkChooser(export) { selected(file) }
        return
      }
    #endif
    let panel: NSSavePanel
    if export {
      panel = NSSavePanel()
      panel.nameFieldStringValue = "Artery Bookmarks.html"
      panel.message = "Choose a new file. Saved URLs may include private information."
    } else {
      let open = NSOpenPanel()
      open.canChooseDirectories = false
      open.allowsMultipleSelection = false
      open.resolvesAliases = false
      open.message = "Choose an HTML bookmark export from your browser."
      panel = open
    }
    panel.allowedContentTypes = [.html]
    panel.prompt = export ? "Export" : "Review"
    panel.beginSheetModal(for: window) { result in
      guard result == .OK, let file = panel.url else { return }
      selected(file)
    }
  }

  @objc func importBookmarks() {
    guard !readingBookmarks, library.available else { return }
    let revision = selectionRevision
    chooseBookmarkFile(export: false) { [weak self] file in
      guard let self, !self.readingBookmarks else { return }
      self.readingBookmarks = true
      let task = Task.detached(priority: .userInitiated) { try BookmarkHTML.read(file) }
      Task { [weak self] in
        let result = await task.result
        guard let self else { return }
        self.readingBookmarks = false
        guard self.window?.windowController === self, self.selectionRevision == revision,
          self.window?.attachedSheet == nil, self.pendingPalette == nil, !self.paletteVisible,
          !self.focusPending, self.media.ticket == nil
        else { return }
        switch result {
        case .success(let batch):
          if self.library.review(batch, undo: false) {
            self.requestPalette(13)
          } else {
            self.notify("Couldn’t prepare those bookmarks.")
          }
        case .failure(BookmarkHTML.Issue.tooLarge):
          self.notify("Choose a smaller bookmark export.")
        case .failure:
          self.notify("Choose a UTF-8 bookmark HTML file.")
        }
      }
    }
  }

  @objc func undoBookmarkImport() {
    guard !readingBookmarks, library.canUndoImport, media.ticket == nil,
      window?.attachedSheet == nil, library.review(Data(), undo: true)
    else { return }
    requestPalette(13)
  }

  @objc func exportBookmarks() {
    guard let data = library.exportData() else { return }
    chooseBookmarkFile(export: true) { [weak self] file in
      guard let self, self.window?.windowController === self else { return }
      #if TESTING
        self.exportingBookmarks = true
      #endif
      let task = Task.detached(priority: .userInitiated) { try BookmarkHTML.write(data, to: file) }
      Task { [weak self] in
        let result = await task.result
        guard let self else { return }
        #if TESTING
          self.exportingBookmarks = false
        #endif
        switch result {
        case .success: self.notify("Bookmarks exported", .done)
        case .failure(BookmarkHTML.Issue.destination): self.notify("Choose a new filename.")
        case .failure: self.notify("Couldn’t export bookmarks.")
        }
      }
    }
  }
}
