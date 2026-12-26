import AppKit

final class TabCell: NSTableCellView {
    let badge = NSImageView()
    let label = NSTextField(labelWithString: "")
    let close = NSButton()
    let background = NSView()
    override init(frame: NSRect) {
        super.init(frame: frame)
        background.frame = bounds.insetBy(dx:0,dy:1)
        background.autoresizingMask = [.width,.height]
        addSubview(background)
        badge.frame = NSRect(x:10,y:9,width:17,height:17)
        badge.contentTintColor = NSColor(0x323940)
        label.lineBreakMode = .byTruncatingTail
        label.textColor = NSColor(0x323940)
        label.frame = NSRect(x:35,y:8,width:bounds.width-62,height:19)
        label.autoresizingMask = .width
        close.frame = NSRect(x:bounds.width-27,y:6,width:22,height:22)
        close.autoresizingMask = .minXMargin
        close.image = symbol("xmark")?.withSymbolConfiguration(.init(pointSize:9,weight:.medium))
        close.isBordered = false
        close.contentTintColor = NSColor(0x595959)
        close.toolTip = "Close tab"
        close.setAccessibilityLabel("Close tab")
        [badge,label,close].forEach(addSubview)
    }
    required init?(coder: NSCoder) { fatalError() }
    func apply(_ tab: Tab, selected: Bool, target: Browser) {
        let title = tab.caption
        if label.stringValue != title { label.stringValue = title }
        label.font = .systemFont(ofSize:13.5,weight:selected ? .semibold : .regular)
        let image = symbol(tab.pinned ? "pin.fill" : tab.url.isEmpty ? "square.dashed" : "globe")
        if badge.image !== image { badge.image = image }
        let color = tab.url.isEmpty ? NSColor(0xa7c0d9,0.55) : NSColor(0xf5f5f5,0.96)
        background.round(10,fill:selected ? color : .clear,
                         line:selected ? NSColor(0x323940,0.06) : .clear)
        close.isHidden = !selected
        close.tag = Int(tab.id)
        if close.target !== target {
            close.target = target
            close.action = #selector(Browser.closeRow)
        }
        toolTip = tab.url.nonempty ?? title
        setAccessibilityLabel(title)
    }
}

extension Browser: NSTableViewDataSource, NSTableViewDelegate, NSMenuDelegate {
    func setupTabs() {
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("Tab"))
        column.width = sidebar-24
        table.addTableColumn(column)
        table.headerView = nil
        table.style = .plain
        table.backgroundColor = .clear
        table.selectionHighlightStyle = .none
        table.intercellSpacing = .zero
        table.rowHeight = 36
        table.focusRingType = .none
        table.allowsEmptySelection = true
        table.delegate = self
        table.dataSource = self
        table.target = self
        table.action = #selector(clickTab)
        table.menu = NSMenu()
        table.menu?.delegate = self
        table.setAccessibilityLabel("Open tabs")
        scroller.drawsBackground = false
        scroller.hasVerticalScroller = true
        scroller.autohidesScrollers = true
        scroller.documentView = table
        root.addSubview(scroller)
    }
    func numberOfRows(in tableView: NSTableView) -> Int { session.tabs.count }
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let key = NSUserInterfaceItemIdentifier("TabRow")
        let cell = table.makeView(withIdentifier:key,owner:nil) as? TabCell ??
            TabCell(frame: NSRect(x:0,y:0,width:sidebar-24,height:36))
        cell.identifier = key
        let tab = session.tabs[row]
        cell.apply(tab,selected:tab.id == session.active,target:self)
        return cell
    }
    func selectRow() {
        guard let row = session.tabs.firstIndex(where: { $0.id == session.active }) else { return }
        table.selectRowIndexes(IndexSet(integer:row), byExtendingSelection:false)
        table.scrollRowToVisible(row)
    }
    func redraw(_ id: UInt64) {
        guard let i = session.tabs.firstIndex(where: { $0.id == id }),
              let cell = table.view(atColumn:0,row:i,makeIfNecessary:false) as? TabCell else { return }
        cell.apply(session.tabs[i],selected:id == session.active,target:self)
    }
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let i = table.clickedRow
        guard session.tabs.indices.contains(i) else { return }
        let tab = session.tabs[i]
        for (title, action) in [(tab.pinned ? "Unpin Tab" : "Pin Tab",#selector(pinRow)),
                                ("Duplicate Tab",#selector(duplicateRow)), ("Close Tab",#selector(closeRow))] {
            let item = menu.addItem(withTitle:title,action:action,keyEquivalent:"")
            item.target = self
            item.tag = Int(tab.id)
        }
    }
    @objc func clickTab() {
        guard session.tabs.indices.contains(table.clickedRow) else { return }
        switchTo(session.tabs[table.clickedRow].id)
    }
    @objc func pinRow(_ sender: NSMenuItem) {
        session.pin(UInt64(sender.tag))
        table.reloadData()
        selectRow()
    }
    @objc func duplicateRow(_ sender: NSMenuItem) {
        guard let tab = session.tabs.first(where: { $0.id == UInt64(sender.tag) }) else { return }
        newTab()
        if !tab.url.isEmpty { navigate(tab.url) }
    }
    @objc func closeRow(_ sender: AnyObject) {
        if let button = sender as? NSButton { close(UInt64(button.tag)) }
        if let item = sender as? NSMenuItem { close(UInt64(item.tag)) }
    }
    @objc func newTab() {
        session.open()
        showSelected()
    }
    @objc func closeTab() {
        if session.tabs.count == 1 && page == nil { window?.performClose(nil) }
        else { close(session.active) }
    }
    func close(_ id: UInt64) {
        let active = id == session.active
        if let old = pages.removeValue(forKey:id) {
            old.update = nil
            old.stop()
            old.view.removeFromSuperview()
        }
        session.close(id)
        if active { showSelected() } else { table.reloadData(); selectRow() }
    }
    @objc func reopenTab() {
        if session.reopen() { showSelected() } else { NSSound.beep() }
    }
    func switchTo(_ id: UInt64) {
        let old = session.active
        session.select(id)
        showSelected(from: old)
    }
    func cycle(_ forward: Bool) {
        let old = session.active
        session.step(forward:forward)
        showSelected(from:old)
    }
    @objc func previousTab() { cycle(false) }
    @objc func nextTab() { cycle(true) }
    @objc func selectNumber(_ sender: NSMenuItem) {
        let i = sender.tag == 9 ? session.tabs.count-1 : sender.tag-1
        if session.tabs.indices.contains(i) { switchTo(session.tabs[i].id) }
    }
}
