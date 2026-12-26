import AppKit
import WebKit

@MainActor
final class Browser: NSWindowController, NSWindowDelegate, NSTextFieldDelegate {
    let root = NSView()
    let surface = NSView()
    let address = AddressBar(frame: .zero)
    let home = Home(frame: .zero)
    let status = NSTextField(wrappingLabelWithString: "")
    let meter = NSView()
    let line = NSBox()
    let table = NSTableView()
    let scroller = NSScrollView()
    let footer = NSTextField(labelWithString: "Artery")
    lazy var previous = icon("chevron.left","Back",self,#selector(back))
    lazy var next = icon("chevron.right","Forward",self,#selector(forward))
    lazy var refresh = icon("arrow.clockwise","Reload",self,#selector(reload))
    lazy var add = icon("plus","New tab",self,#selector(newTab))
    lazy var options = icon("ellipsis.circle","Browser menu",self,#selector(optionsMenu))
    let store: WKWebsiteDataStore
    let session: Session
    var pages: [UInt64:Page] = [:]
    var page: Page? { pages[session.active] }
    weak var displayed: NSView?
    let sidebar: CGFloat = 238
    var editingAddress = false
    var onClose: (() -> Void)?
    let isPrivate: Bool
    var searchProvider: UInt64 { UInt64(max(0,UserDefaults.standard.integer(forKey:"SearchProvider"))) }

    init(ephemeral: Bool, file: URL? = nil, initial: Data? = nil) {
        isPrivate = ephemeral
        store = ephemeral ? .nonPersistent() : .default()
        session = Session(file: ephemeral ? nil : file, initial:initial)
        let w = NSWindow(contentRect: NSRect(x: 0,y: 0,width: 1180,height: 760),
                         styleMask: [.titled,.fullSizeContentView,.closable,.miniaturizable,.resizable],
                         backing: .buffered, defer: false)
        super.init(window: w)
        w.title = "Artery"
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isMovableByWindowBackground = true
        w.minSize = NSSize(width: 720, height: 440)
        w.isReleasedWhenClosed = false
        w.backgroundColor = NSColor(ephemeral ? 0xd3dce6 : 0xdfe4e9)
        w.appearance = NSAppearance(named:.aqua)
        w.contentView = root
        root.wantsLayer = true
        root.layer?.backgroundColor = w.backgroundColor.cgColor
        w.delegate = self
        w.center()
        surface.round(15,fill:NSColor(0xf5f5f5),line:NSColor(0x323940,0.15))
        surface.layer?.masksToBounds = true
        root.addSubview(surface)
        surface.embed(home)
        setupTabs()
        for control in [previous, next, refresh, add, line, footer, options, status, address, meter] as [NSView] {
            root.addSubview(control)
        }
        add.title = "  New tab"
        add.imagePosition = .imageLeading
        add.alignment = .left
        add.font = .systemFont(ofSize:13.5,weight:.medium)
        add.toolTip = "New tab  ⌘T"
        line.boxType = .separator
        footer.stringValue = ephemeral ? "Private" : "Artery"
        footer.font = .systemFont(ofSize:13,weight:.semibold)
        footer.textColor = NSColor(0x323940)
        for field in [address.field,home.entry.field] {
            field.target = self
            field.action = #selector(submit)
            field.delegate = self
        }
        address.field.onFocus = { [weak self] in self?.beginAddress() }
        status.textColor = .secondaryLabelColor
        status.font = .systemFont(ofSize:12)
        session.onFailure = { [weak self] in self?.status.stringValue = $0 }
        meter.round(1,fill:NSColor(0x466b91))
        layoutWindow()
        showWindow(nil)
        showSelected()
    }
    required init?(coder: NSCoder) { fatalError() }
    func windowWillClose(_ notification: Notification) {
        session.flush()
        for p in pages.values { p.update = nil; p.stop() }
        pages.removeAll()
        onClose?()
    }
    func windowDidResize(_ notification: Notification) { layoutWindow() }
    func layoutWindow() {
        let h = root.bounds.height
        for (i,button) in [previous,next,refresh].enumerated() {
            button.frame = NSRect(x:sidebar-100+CGFloat(i*30),y:h-40,width:28,height:28)
        }
        for (i,kind) in [NSWindow.ButtonType.closeButton,.miniaturizeButton,.zoomButton].enumerated() {
            if let button = window?.standardWindowButton(kind), let holder = button.superview {
                button.setFrameOrigin(.init(x: 16+CGFloat(i*20),y:holder.bounds.height-26-button.frame.height/2))
            }
        }
        address.frame = NSRect(x:12,y:h-90,width:editingAddress ? min(680,root.bounds.width-32) : sidebar-24,height:36)
        add.frame = NSRect(x:21,y:h-140,width:sidebar-46,height:32)
        line.frame = NSRect(x:16,y:h-102,width:sidebar-32,height:1)
        scroller.frame = NSRect(x:12,y:54,width:sidebar-24,height:h-198)
        table.frame.size.width = sidebar-24
        footer.frame = NSRect(x:20,y:19,width:150,height:20)
        options.frame = NSRect(x:sidebar-44,y:13,width:32,height:32)
        status.frame = NSRect(x:20,y:52,width:sidebar-40,height:62)
        surface.frame = NSRect(x:sidebar,y:8,width:root.bounds.width-sidebar-8,height:h-16)
        meter.frame = NSRect(x:20,y:h-90,width:(sidebar-40)*(page?.progress ?? 0),height:2)
    }

    func showSelected(from old: UInt64? = nil) {
        window?.makeFirstResponder(nil)
        endAddress()
        let tab = session.current
        if page == nil, !tab.url.isEmpty, let url = Bridge.safe(URL(string:tab.url)) {
            let p = attach(tab.id)
            p.load(url)
        }
        home.entry.field.stringValue = ""
        showPage()
        if let old { redraw(old); redraw(tab.id) } else { table.reloadData() }
        selectRow()
        render()
    }
    private func showPage() {
        home.isHidden = page != nil
        if let page {
            if displayed !== page.view {
                displayed?.removeFromSuperview()
                surface.embed(page.view)
                displayed = page.view
            }
            window?.makeFirstResponder(page.view)
        } else {
            displayed?.removeFromSuperview()
            displayed = nil
            window?.makeFirstResponder(home.entry.field)
        }
    }
    @discardableResult
    func attach(_ id: UInt64, config: WKWebViewConfiguration? = nil) -> WebPage {
        let p = WebPage(store:store, config:config)
        pages[id] = p
        p.update = { [weak self, weak p] in
            guard let self, let p, self.pages[id] === p else { return }
            if let url = p.url, p.failure == nil, !p.busy, self.session.update(id,url:url,title:p.title) {
                self.redraw(id)
            }
            if self.session.active == id { self.render() }
        }
        p.newWindow = { [weak self] config in
            guard let self else { return nil }
            let id = self.session.open()
            let child = self.attach(id,config:config)
            self.showSelected()
            return child.web
        }
        p.closeWindow = { [weak self] in self?.close(id) }
        return p
    }
    @objc func focus() {
        beginAddress()
        window?.makeFirstResponder(address.field)
        if let editor = address.field.currentEditor() { editor.selectAll(nil) }
    }
    func beginAddress() {
        guard !editingAddress else { return }
        editingAddress = true
        address.field.stringValue = page?.url?.absoluteString ?? session.current.url
        address.round(11,fill:NSColor(0xf5f5f5),line:NSColor(0x739bc3))
        layoutWindow()
        address.layoutSubtreeIfNeeded()
    }
    func endAddress() {
        guard editingAddress else { return }
        editingAddress = false
        address.round(11,fill:NSColor(0xf5f5f5,0.82),line:NSColor(0x323940,0.10))
        layoutWindow()
        render()
    }
    @objc func submit(_ field: NSTextField) { navigate(field.stringValue) }
    func navigate(_ input: String) {
        guard let url = Bridge.destination(input,provider:searchProvider) else {
            status.stringValue = "Check the address. Use HTTP or HTTPS."
            status.isHidden = false
            return
        }
        let id = session.active
        if page == nil { attach(id) }
        showPage()
        endAddress()
        home.entry.field.stringValue = ""
        page?.load(url)
        render()
    }
    @objc func back() { page?.back() }
    @objc func forward() { page?.forward() }
    @objc func reload() {
        if page?.busy == true { page?.stop() } else { page?.reload() }
    }
    func render() {
        previous.isEnabled = page?.canGoBack == true
        next.isEnabled = page?.canGoForward == true
        refresh.isEnabled = page != nil
        let loading = page?.busy == true
        refresh.image = symbol(loading ? "xmark" : "arrow.clockwise")
        refresh.toolTip = loading ? "Stop" : "Reload"
        if !editingAddress {
            let url = page?.url
            address.field.stringValue = (url?.host() ?? "") + (url?.port.map { ":\($0)" } ?? "")
            address.field.toolTip = url?.absoluteString
        }
        address.glyph.image = symbol(page == nil ? "magnifyingglass" : page?.url?.scheme == "https" ? "globe" : "exclamationmark.triangle")
        window?.title = session.current.caption + (isPrivate ? " — Private" : "") + " — Artery"
        status.stringValue = page?.failure ?? ""
        status.isHidden = status.stringValue.isEmpty
        meter.isHidden = !loading
        meter.setFrameSize(.init(width:(sidebar-40)*(page?.progress ?? 0),height:2))
    }
    func controlTextDidEndEditing(_ obj: Notification) {
        guard obj.object as? NSTextField === address.field else { return }
        DispatchQueue.main.async { [weak self] in
            if self?.address.field.currentEditor() == nil { self?.endAddress() }
        }
    }
    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        if selector == #selector(NSResponder.cancelOperation(_:)) {
            control.stringValue = ""
            window?.makeFirstResponder(page?.view)
            endAddress()
            return true
        }
        return false
    }
}
extension String { var nonempty: String? { isEmpty ? nil : self } }
