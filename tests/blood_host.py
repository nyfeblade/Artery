"""Local HTTP fixtures for the Blood host. Bind only to loopback."""
import http.server
import json
import math
import os
import random
import re
import statistics
import tempfile
import time
import subprocess
import sys
import threading
from pathlib import Path


class Pages(http.server.BaseHTTPRequestHandler):
    detached = threading.Event()
    routes = []
    requested = {}

    def do_POST(self):
        self.routes.append("POST " + self.path)
        self.rfile.read(int(self.headers.get("Content-Length", 0)))
        self.close_connection = True

    def do_GET(self):
        if self.path.startswith("/live/"):
            self.requested[int(self.path.split("/")[-1])] = time.time_ns()
        self.routes.append(self.path)
        if with_icons and re.fullmatch(r"/icons/[1-9]\d{0,2}\.png", self.path):
            self.send_response(200)
            self.send_header("Content-Type", "image/png")
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", str(len(art)))
            self.end_headers()
            self.wfile.write(art)
            return
        # Exhaust WebKit’s redirect limit on the first visit. The next
        # explicit request succeeds. A dropped GET can be retried silently.
        if self.path in ("/unstable?attempt=one", "/fresh") and self.routes.count(self.path) <= 21:
            self.send_response(302)
            self.send_header("Location", self.path)
            self.end_headers()
            return
        if self.path == "/redirect":
            self.send_response(302)
            self.send_header("Location", "/after")
            self.end_headers()
            return
        # The keyboard trial navigates to /three only after detaching /two.
        # A window can already be covered when a tab is removed, in which
        # case WebKit sends no new document visibility change.
        if self.path == "/draft":
            if not self.detached.wait(12):
                self.send_error(408)
                return
            self.send_response(204)
            self.end_headers()
            return
        if self.path == "/three":
            self.detached.set()
        snippets = {
            "/wake": """<title>Quiet</title><script>
                setTimeout(() => { document.title = 'Awake ' + Date.now() }, 1300)
                </script>""",
            "/trip": """<title>Start</title>
                <style>body{margin:0;height:3000px}section{position:fixed;top:0;left:0}
                a,button,textarea{display:block;box-sizing:border-box;width:240px;height:56px}</style>
                <section><a href="/trip-away">Explore</a>
                <button id="check">Check draft and position</button><textarea></textarea></section>
                <script>
                  const editor = document.querySelector('textarea')
                  const report = prefix => {document.title = prefix + ' ' + editor.value + ' ' + scrollY}
                  document.querySelector('#check').onclick = () => report('Verified')
                  addEventListener('load', () => {
                    editor.value = 'unsent'
                    scrollTo(0, 400)
                    requestAnimationFrame(() => report('Trip'))
                  })
                </script>""",
            "/trip-away": """<title>Trip away</title><style>body{margin:0}</style>
                <a style="display:block;width:240px;height:56px" href="/trip-deeper">Continue</a>""",
            "/trip-deeper": "<title>Trip deeper</title>",
            "/nav": """<title>Starting</title>
                <style>body{margin:0}button,a{display:block;box-sizing:border-box;width:240px;height:56px}</style>
                <button onclick="window.open('/child','login')">Sign in</button>
                <a href="/blank" target="_blank" rel="noopener">Documentation</a>
                <a href="artery-fixture:blocked">External link</a>
                <a href="/unstable?attempt=one">Retry test</a>
                <a href="/attachment" target="embedded">Attachment</a><iframe name="embedded" hidden></iframe>
                <textarea id="draft"></textarea>
                <script>
                  const draft = document.querySelector('#draft')
                  draft.value = 'Not submitted'
                  localStorage.setItem('test', 'same-window')
                  const automatic = window.open('/unsolicited', '_blank')
                  addEventListener('message', e => {
                    if (e.data === 'embedded' && !automatic) document.title = 'Form ready'
                    if (e.origin === location.origin && e.data === 'accepted')
                      document.title = draft.value === 'Not submitted' ? 'Signed in' : 'Lost draft'
                  })
                </script>
                <iframe src="data:text/html,%3Cscript%3Eparent.postMessage('embedded','*')%3C/script%3E"></iframe>""",
            "/child": """<style>body{margin:0}button{width:240px;height:56px}</style>
                <button onclick="opener.postMessage('accepted',location.origin);window.close()">Approve</button>
                <script>
                  document.title = opener && localStorage.getItem('test') === 'same-window'
                    ? 'Connected' : 'No parent'
                </script>""",
            "/blank": """<script>document.title = opener ? 'Unexpected parent' : 'Independent'</script>""",
            "/unstable?attempt=one": "<title>Recovered</title><p>Find this</p>",
            "/fresh": "<title>First load recovered</title>",
            "/after": "<title>Redirected</title>",
            "/attachment": "<title>Should not render</title>",
            "/send": """<title>Form</title><style>body{margin:0}button{width:240px;height:56px}</style>
                <form method="POST" action="/submit"><button name="code" value="test">Submit</button></form>""",
            "/typing": """<title>Waiting</title><textarea></textarea><script>
                const field = document.querySelector('textarea')
                field.addEventListener('focus', () => { document.title = 'Ready' }, {once: true})
                requestAnimationFrame(() => field.focus())
                field.addEventListener('input', () => {
                  document.title = field.value === 'z' ? 'Typed' : 'Stray input'
                })
                document.addEventListener('keydown', event => {
                  if (event.metaKey && event.key.toLowerCase() === 'k') {
                    event.preventDefault()
                    document.title = 'Page claimed shortcut'
                  }
                  if (!event.metaKey && event.key !== 'z') document.title = 'Stray input'
                })
                </script>""",
            "/one": "<script>document.title='Field Notes '+(6*7)</script>",
            "/two": """<title>Café — 東京</title><script>
                fetch('/draft').then(response => {
                  if (response.status !== 204) return
                  history.replaceState(null, '', '#saved')
                  document.title = 'Draft saved'
                })
                </script>""",
            "/three": "<title>Paper</title>",
            "/find": """<title>Upper</title>
                <style>body{margin:0} p{margin:0;height:2200px;padding:65px}</style>
                <p>Pearlite · Café 東京</p>
                <p>Pearlite</p>
                <script>
                  document.addEventListener('scroll', () => {
                    document.title = scrollY > 1000 ? 'Lower' : 'Upper'
                  })
                </script>""",
        }
        color = "#13141b"
        if self.path in ("/west", "/east"):
            if self.path == "/east":
                color = "#f5f5f5"
            snippets[self.path] = """
                <style>body{background:var(--bg)!important}</style>
                <textarea id="note"></textarea>
                <script>
                const name = location.pathname === '/west' ? 'West' : 'East'
                document.documentElement.style.setProperty('--bg',document.querySelector('meta[name=theme-color]').content)
                const note = document.getElementById('note')
                note.value = 'Unsubmitted '+name
                let clicks = 0
                function update() {
                  document.title = note.value === 'Unsubmitted '+name ? name+' '+clicks : 'Draft lost'
                }
                document.addEventListener('click', () => {
                  clicks++
                  if (name === 'West') document.querySelector('meta[name=theme-color]').content = '#dc1f3a'
                  update()
                })
                document.addEventListener('visibilitychange', update)
                update()
                </script>"""
        if re.fullmatch(r"/live/[1-9]\d{0,2}", self.path):
            snippets[self.path] = """
                <textarea></textarea><script>
                const id = location.pathname.split('/').pop()
                const input = document.querySelector('textarea')
                input.value = 'Draft ' + id
                input.dataset.marker = 'Page ' + id
                let generation = 0, focusedAt = 0
                window.addEventListener("focus", () => {
                  if (!document.hidden) focusedAt = Date.now()
                })
                function showed() {
                  const frame = ++generation
                  if (document.hidden) { focusedAt = 0; return }
                  const shownAt = Date.now()
                  const shown = performance.now()
                  requestAnimationFrame(() => {
                    const first = performance.now()
                    const firstAt = Date.now()
                    requestAnimationFrame(() => {
                      const second = performance.now()
                      const secondAt = Date.now()
                      if (frame !== generation || document.hidden) return
                      if (input.isConnected && input.value === 'Draft ' + id &&
                          input.dataset.marker === 'Page ' + id) {
                        document.title = ['Draft', id, 'frame', frame,
                          Math.round((first - shown) * 1000),
                          Math.round((second - first) * 1000), shownAt, firstAt, secondAt, focusedAt].join(' ')
                      }
                    })
                  })
                }
                document.addEventListener('visibilitychange', showed)
                showed()
                </script>"""
        if marker and re.fullmatch(r"/live/[1-9]\d{0,2}", self.path):
            snippets[self.path] += marker
        if typing and re.fullmatch(r"/live/[1-9]\d{0,2}", self.path):
            snippets[self.path] = """
                <textarea autocorrect="off" autocapitalize="off" spellcheck="false"></textarea><script>
                const id = location.pathname.split('/').pop()
                const field = document.querySelector("textarea")
                field.dataset.marker = "Page " + id
                field.value = "Draft " + id
                const repeat = REPEATED_EDITS
                const edit = "x" + id + "z"
                let expected = field.value + edit, edits = 0
                if (repeat) {
                  let left = false
                  document.addEventListener("visibilitychange", () => {
                    if (document.hidden) left = true
                    else if (left && !edits) document.title = "Return " + id + " ready"
                  })
                }
                let first = 0, valid = true
                field.addEventListener("focus", () => {
                  document.title = "Draft " + id + " ready"
                }, { once: true })
                field.addEventListener("input", event => {
                  if (!first) first = Date.now()
                  if (!valid || !event.isTrusted || !document.hasFocus() || !field.isConnected ||
                      field.dataset.marker !== "Page " + id || !expected.startsWith(field.value)) {
                    if (valid) document.title = ["Unexpected edit", id, field.value, event.isTrusted,
                                                 document.hasFocus(), event.inputType].join(" ")
                    valid = false
                  } else if (field.value === expected) {
                    const result = ["Edited", id, first, Date.now()]
                    if (repeat) {
                      result.push(++edits)
                      expected += edit
                      first = 0
                    }
                    document.title = result.join(" ")
                  }
                })
                requestAnimationFrame(() => field.focus())
                </script>""".replace("REPEATED_EDITS", "true" if alternating or numbered else "false")
        if self.path == "/deferred":
            time.sleep(0.65)
            snippets[self.path] = "<title>Deferred</title>"
        if self.path in ("/amber", "/basil"):
            snippets[self.path] = """
                <textarea autocorrect="off" autocapitalize="off" spellcheck="false"></textarea><script>
                const quick = QUICK_CHECK
                const name = location.pathname.slice(1)
                const field = document.querySelector("textarea")
                let returns = 0
                let valid = true, reason = ''
                function report(event) {
                  if (quick && event && event.type === "input" &&
                      (!event.isTrusted || !document.hasFocus() || document.activeElement !== field)) {
                    valid = false
                    reason = [event.isTrusted,document.hasFocus(),document.activeElement === field].join(' ')
                  }
                  if (!valid) { document.title = 'Unexpected input ' + name + ' ' + reason; return }
                  document.title = name + " " + (field.value ? field.value + " " + returns : "ready")
                }
                window.addEventListener("focus", () => {
                  if (field.value) returns++
                  if (document.activeElement === field) report()
                })
                field.addEventListener("focus", report)
                field.addEventListener("input", report)
                requestAnimationFrame(() => field.focus())
                </script>""".replace("QUICK_CHECK", "true" if workload in ("quick", "memory", "sweep") else "false")
        if self.path not in snippets:
            self.send_error(404)
            return
        if with_icons and self.path.startswith("/live/"):
            tab = self.path.split("/")[-1]
            snippets[self.path] = f'<link rel="icon" href="/icons/{tab}.png">' + snippets[self.path]
        body = (f"<!doctype html><meta charset=utf-8><meta name=theme-color content={color}>"
                + snippets[self.path] + "<body style='background:#13141b;color:white'>"
                + "<h1>Test page</h1><input name=note>").encode()
        self.send_response(200)
        if self.path == "/attachment":
            self.send_header("Content-Disposition", 'attachment; filename="fixture.txt"')
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


with http.server.ThreadingHTTPServer(("127.0.0.1", 0), Pages) as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    args = [Path(sys.argv[1]).resolve(), "--verify", str(server.server_port)]
    workload = sys.argv[2] if len(sys.argv) > 2 else ""
    marker = None
    if "--frames" in sys.argv[3:]:
        import window_frames
        window_frames.validate(sys.argv[2:-1])
        marker = window_frames.MARKER
    scripted = workload in ("wake", "split", "find", "trip", "navigation", "search", "art", "rapid", "handoff", "quick", "memory", "sweep")
    if scripted:
        args.append(workload)
    via, _, size = workload.partition(":")
    alternating = via in ("last", "last-typing")
    numbered = via == "number-typing"
    settled = "--settle" in sys.argv[3:]
    with_icons = alternating or numbered or via in ("palette-icons", "palette-typing")
    typing = numbered or via in ("typing", "palette-typing", "last-typing")
    if with_icons:
        art = Path("native/Art/Small/Bloom Light.png").read_bytes()
        if via == "palette-icons":
            via = "palette"
    if typing or via in ("palette", "keys", "last"):
        count = int(size)
    else:
        via = ""
        count = int(workload) if workload and not scripted else 0
    if not count:
        subprocess.run(args, timeout=40, check=True)
        if workload == "wake":
            assert Pages.routes == ["/wake"], Pages.routes
        if workload == "sweep":
            # Both editors are pinned in turn. Each can request one icon.
            assert Pages.routes.count("/favicon.ico") == 2, Pages.routes
            assert [p for p in Pages.routes if p != "/favicon.ico"] == ["/amber", "/basil", "/deferred"], Pages.routes
            print("PASS 100 restored tabs, three page requests, two pin icon requests and none for skipped pages")
        if workload in ("quick", "memory"):
            assert [route for route in Pages.routes if route in ("/amber", "/basil")] == ["/amber", "/basil"]
        if workload == "handoff":
            assert [route for route in Pages.routes if route in ("/amber", "/basil")] == ["/amber", "/basil", "/amber"]
        if workload == "rapid":
            assert [route for route in Pages.routes if route in ("/typing", "/one")] == ["/typing", "/one"] * 2
        if workload == "search":
            assert Pages.routes == ["/one"], Pages.routes
            print("PASS search checks sent exactly one direct page request to the loopback server")
        if workload == "trip":
            assert [p for p in Pages.routes if p != "/favicon.ico"] == ["/trip", "/trip-away", "/trip-deeper", "/trip-away"], Pages.routes
            print("PASS Side Trip without requesting the original page twice")
        if workload == "navigation":
            expected = {"/nav": 1, "/unsolicited": 0, "/child": 1, "/blank": 1,
                        "/unstable?attempt=one": 23, "/fresh": 22, "/attachment": 1,
                        "/send": 1, "POST /submit": 1, "/submit": 0, "/redirect": 1, "/after": 1}
            counts = {path: Pages.routes.count(path) for path in expected}
            if counts != expected:
                raise AssertionError((counts, Pages.routes))
            print("PASS server counted each request, no unsolicited popup or replayed submission", file=sys.stderr)
    else:
        assert count in (2, 10, 100)
        if numbered and count < 10:
            raise ValueError("Use number-typing:10 or number-typing:100 to exercise all nine keys")
        deadline = time.monotonic() + 150
        with tempfile.TemporaryFile(mode="w+t") as log:
            flags = [str(count), via, "icons" if with_icons else "", "settle" if settled else ""]
            order = None
            if "--shuffle" in sys.argv[3:]:
                if via not in ("", "palette", "palette-typing"):
                    raise ValueError("Tab order can vary only for direct selection and ⌘K")
                position = sys.argv.index("--shuffle", 3)
                if position + 1 == len(sys.argv):
                    raise ValueError("Supply an integer after --shuffle")
                seed = int(sys.argv[position + 1])
                order = list(range(1, count + 1))
                rng = random.Random(seed)
                # The final tab is already on screen. Require a real first switch.
                while True:
                    rng.shuffle(order)
                    if order[0] != count:
                        break
                flags.append(",".join(map(str, order)))
            saver = "--saver" in sys.argv[3:]
            if saver:
                if order is None:
                    flags.append("")
                flags.append("saver")
            measure = "--family" in sys.argv[3:]
            if measure:
                import family
                if not settled or via != "keys" or count < 10 or len(sys.argv) < 5 or sys.argv[3].startswith("--"):
                    raise ValueError("Use keys:N output.json --settle --family")
                existing = set(family.snapshot())
                samples = {}
                loaded = None
            process = subprocess.Popen(args + flags, stderr=log)
            try:
                while process.poll() is None:
                    level = subprocess.check_output(
                        ["sysctl", "-n", "kern.memorystatus_vm_pressure_level"], text=True
                    )
                    if level.strip() != "1":
                        raise RuntimeError("Live test stopped for memory pressure")
                    if time.monotonic() > deadline:
                        raise RuntimeError("Live test timed out after 150 seconds")
                    if measure and len(samples) < 4:
                        # pread leaves the child's stderr offset untouched. Observe
                        # the existing settling period without polling the pages.
                        now = time.monotonic()
                        if loaded is None:
                            loaded_label = f"Loaded {count} temporary pages".encode()
                            if loaded_label in os.pread(log.fileno(), 65536, 0):
                                loaded = now
                        if loaded is not None:
                            # Include the transient footprint while the last
                            # views are attached, then sample after expiry.
                            name, delay = (("loaded", 0), ("paused", 3),
                                           ("settled", 10), ("idle", 16))[len(samples)]
                            if now - loaded >= delay:
                                samples[name] = (now, family.snapshot(process.pid, existing))
                    time.sleep(0.25)
            finally:
                if process.poll() is None:
                    process.kill()
                    process.wait()
                log.seek(0)
                lines = log.readlines()
                if process.returncode:
                    print("Confirmed switches before exit", sum(row.startswith("TIMING ") for row in lines))
                for line in lines:
                    if not line.startswith(("TIMING ", "OPEN ", "KEY ", "EDIT ", "FRAME ", "PIXEL ", "JUMP ")):
                        print(line.rstrip())
            assert process.returncode == 0
        records = [list(map(int, row.split()[1:])) for row in lines if row.startswith("TIMING ")]
        idle = [int(row.split()[1]) for row in lines if row.startswith("SETTLED ")]
        if settled:
            assert len(idle) == 1 and idle[0] >= 20_000_000_000
        else:
            assert not idle
        if measure:
            assert len(samples) == 4 and loaded is not None
            assert samples["idle"][0] - loaded < 19
            time.sleep(2)
            counters = family.summarize(samples, set(family.snapshot()))
            counters["secondsAfterLoad"] = {name: round(t - loaded, 3) for name, (t, _) in samples.items()}
            print("Footprints at load", counters["measurements"]["loaded"])
            print("Footprints after pause", counters["measurements"]["paused"])
            print("Footprints at rest", counters["measurements"]["idle"])
            print("Idle counters", counters["interval"])
        result = {"order": [r[0] for r in records]}
        if saver:
            maxima = [int(line.split()[1]) for line in lines if line.startswith("SAVER ")]
            assert len(maxima) == 1 and maxima[0] in (0, 1)
        if order is not None:
            assert result["order"] == order
        elif alternating:
            assert result["order"] == [count, count // 2] * (count // 2)
        elif numbered:
            assert result["order"] == [count if i % 9 == 8 else i % 9 + 1 for i in range(count)]
        elif via in ("keys", "typing"):
            assert result["order"] == list(range(1, count + 1))
        else:
            assert result["order"] == [1 + i * 37 % count for i in range(count)]
        assert sorted(p for p in Pages.routes if p.startswith("/live/")) == sorted(
            f"/live/{i}" for i in range(1, count + 1)
        )
        if with_icons:
            assert sorted(p for p in Pages.routes if p.startswith("/icons/")) == sorted(
                f"/icons/{i}.png" for i in range(1, count + 1)
            )
            print(f"PASS each of {count} icon URLs loaded once, including after scrolling away and back")
        if alternating:
            print(f"PASS {count} Control-Tab switches between tabs {count} and {count // 2}, one GET per page")
        elif numbered:
            print(f"PASS {count} numbered switches among tabs 1–8 and {count}, one GET per page")
        elif via:
            print(f"PASS {via} selected each of {count} live tabs with exactly one GET per page")
        if marker and window_frames.interval(sys.argv[4:]):
            # Timed repeats advance after the browser submits a frame. Only
            # the display observer can tell which destinations were shown.
            assert all(len(row) == 3 and 0 < row[1] <= row[2] for row in records)
            result["selectionMs"] = [row[1] / 1e6 for row in records]
            result["chromeMs"] = [row[2] / 1e6 for row in records]
            result["windowFrames"] = window_frames.analyze(lines, result["order"], sys.argv[4:])
            Path(sys.argv[3]).write_text(json.dumps(result, indent=2) + "\n")
            server.shutdown()
            sys.exit(0)
        measures = ["selectionMs", "throughPageTitleMs", "visibleToFrameMs", "betweenFramesMs", "chromeMs"]
        if typing:
            measures = ["selectionMs", "throughEditTitleMs", "chromeMs"]
        assert all(len(record) == 1 + len(measures) for record in records)
        for index, name in enumerate(measures, 1):
            result[name] = [row[index] / 1e6 for row in records]
        assert all(0 < r[1] <= r[-1] <= r[2] for r in records)
        # The page and host share wall time at millisecond precision.
        # Check each observation against the host's monotonic interval.
        prefix = "EDIT " if typing else "FRAME "
        points = (["firstInputEstimateMs", "lastInputEstimateMs"] if typing else
                  ["visibilityEstimateMs", "firstFrameEstimateMs", "secondFrameEstimateMs"])
        stamps = [list(map(int, line.split()[1:])) for line in lines if line.startswith(prefix)]
        assert [row[0] for row in stamps] == result["order"]
        if not typing:
            # Focus can precede visibilitychange. Keep it separate from
            # the ordered callbacks and require a fresh event on each tab.
            focus = [row.pop() for row in stamps]
            for at, row in zip(focus, stamps):
                assert row[1] // 1_000_000 <= at <= row[-1] // 1_000_000, (row[0], at)
            result["focusEstimateMs"] = [at - row[1] // 1_000_000 for at, row in zip(focus, stamps)]
        for (_, begin, *events, end), row in zip(stamps, records):
            assert len(events) == len(points)
            assert abs(end - begin - row[2]) < 1_000_000
            assert begin // 1_000_000 <= events[0] <= events[-1] <= end // 1_000_000
            assert events == sorted(events)
        # Page request age is measured at the switch, not at completion.
        # The loopback server and the app use the same wall clock.
        assert sorted(Pages.requested) == list(range(1, count + 1))
        result["requestAgeMs"] = [(row[1] - Pages.requested[row[0]]) / 1e6 for row in stamps]
        result["sinceLastRequestMs"] = [(row[1] - Pages.requested[count]) / 1e6 for row in stamps]
        assert min(result["requestAgeMs"]) > 0
        for index, name in enumerate(points, 2):
            result[name] = [row[index] - row[1] // 1_000_000 for row in stamps]
        result["titleDelayEstimateMs"] = [row[-1] // 1_000_000 - row[-2] for row in stamps]
        if via in ("palette", "palette-typing"):
            for event, name in [("OPEN", "openMs"), ("KEY", "keyMs")]:
                samples = [list(map(int, row.split()[1:])) for row in lines if row.startswith(event + " ")]
                expected = result["order"]
                if event == "KEY":
                    suffix = "r" if typing else "f"
                    expected = [i for i in expected for _ in f"draft {i} {suffix}"]
                assert [i for i, _ in samples] == expected
                result[name] = [ns / 1e6 for _, ns in samples]
        for name, values in result.items():
            if name == "order":
                continue
            pct = sorted(values)[math.ceil(len(values) * 0.95) - 1]
            print(name, "median/p95/max", *(round(v, 2) for v in (statistics.median(values), pct, max(values))))
        if len(sys.argv) > 3 and not sys.argv[3].startswith("--"):
            if saver:
                result["memorySaver"] = {"maxKept": maxima[0]}
            if marker:
                result["windowFrames"] = window_frames.analyze(lines, result["order"], sys.argv[4:])
            if measure:
                result["familyEstimate"] = counters
            Path(sys.argv[3]).write_text(json.dumps(result, indent=2) + "\n")
    server.shutdown()
