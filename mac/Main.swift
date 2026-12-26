import AppKit

@main
@MainActor
final class Application: NSObject, NSApplicationDelegate {

    var browser: Browser?
    private var privateWindows: [Browser] = []
    private var links: [URL] = []
    private var launched = false
    static func main() {
        blood_thread_enter()
        let app = NSApplication.shared
        let delegate = Application()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        NSWindow.allowsAutomaticWindowTabbing = false
        withExtendedLifetime(delegate) { app.run() }
        blood_thread_leave()
    }
    func applicationDidFinishLaunching(_ notification: Notification) {

        menus()
        launched = true
        #if TESTING
        if let url = ProcessInfo.processInfo.environment["ARTERY_TEST"] {
            if let size = ProcessInfo.processInfo.environment["ARTERY_LIVE"], let count = Int(size) {
                NSApp.activate()
                Task {
                    do { try await Live.run(base:url,count:count) }
                    catch { print("Live workload failed",error); exit(1) }
                }
                return
            }
            if let size = ProcessInfo.processInfo.environment["ARTERY_BENCH"], let count = Int(size) {
                Task { await Bench.run(base:url,count:count) }
                return
            }
            NSApp.activate()
            let window = Browser(ephemeral:true)
            browser = window
            test(url, browser:window)
            return
        }
        #endif
        openBrowser()
        openLinks()
        NSApplication.shared.activate()
    }
    func openBrowser() {
        if browser == nil {
            let file = URL.applicationSupportDirectory.appending(path:"Artery/window-v1.json")
            browser = Browser(ephemeral:false,file:file)
            browser?.onClose = { [weak self] in self?.browser = nil }
        }
        browser?.window?.makeKeyAndOrderFront(nil)
    }
    @objc func newPrivate() {
        let window = Browser(ephemeral:true)
        privateWindows.append(window)
        window.onClose = { [weak self,weak window] in self?.privateWindows.removeAll { $0 === window } }
    }
    func application(_ application: NSApplication, open urls: [URL]) {
        links += urls.compactMap(Bridge.safe)
        if launched { openBrowser(); openLinks() }
    }
    func openLinks() {
        for link in links {
            if browser?.page != nil { browser?.newTab() }
            browser?.navigate(link.absoluteString)
        }
        links.removeAll()
    }
    func applicationWillTerminate(_ notification: Notification) { browser?.session.flush() }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
