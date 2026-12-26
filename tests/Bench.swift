import AppKit

@MainActor
enum Bench {
    static func now() -> Double { ProcessInfo.processInfo.systemUptime * 1000 }
    static func run(base: String, count: Int) async {
        let original = Session(file:nil)
        for i in 1...count {
            let id = i == 1 ? original.active : original.open()
            original.update(id,url:URL(string:base+"page/\(i)")!,title:"Fixture \(i)")
        }
        original.select(1)
        let data = original.archive()
        let start = now()
        let browser = Browser(ephemeral:true, initial:data)
        let created = now()-start
        precondition(browser.session.tabs.count == count && browser.pages.count == 1)
        func waitForTitle(_ title:String) async {
            let deadline = now()+12000
            while browser.page?.title != title || browser.page?.busy == true {
                if now() > deadline {
                    print("Timed out loading",title)
                    exit(1)
                }
                try? await Task.sleep(nanoseconds:2_000_000)
            }
        }
        await waitForTitle("Fixture 1")
        let ready = now()-start
        let warm = Array(Set([1, min(2,count), count])).sorted()
        for id in warm.dropFirst() {
            browser.switchTo(UInt64(id))
            await waitForTitle("Fixture \(id)")
        }
        precondition(browser.pages.count == warm.count)
        var samples = [Double]()
        for i in 0..<105 {
            let id = warm[i % warm.count]
            let before = now()
            browser.switchTo(UInt64(id))
            browser.root.layoutSubtreeIfNeeded()
            browser.root.displayIfNeeded()
            let elapsed = now()-before
            precondition(browser.page?.title == "Fixture \(id)")
            precondition(browser.session.current.title == "Fixture \(id)")
            precondition(browser.page?.view.superview === browser.surface)
            if i >= 5 { samples.append(elapsed) }
            try? await Task.sleep(nanoseconds:18_000_000)
        }
        let sorted = samples.sorted()
        print(String(format:"%d tabs, %d web views, creation %.2f ms, title %.2f ms, selection + host display (ms) p50 %.2f, p95 %.2f, max %.2f",
                     count,warm.count,created,ready,sorted[49],sorted[94],sorted[99]))
        let result: [String:Any] = ["tabs":count,"loaded":warm.count,"creationMs":created,
                                    "firstTitleMs":ready,"selectionAndHostDisplayMs":samples]
        let path = URL(fileURLWithPath:".build/tabs-\(count).json")
        try! JSONSerialization.data(withJSONObject:result,options:[.prettyPrinted,.sortedKeys]).write(to:path)
        exit(0)
    }
}
