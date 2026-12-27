"""Exercise a re-signed test copy and its disposable macOS container."""
import http.server
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import threading

from fixture_server import fixture_server, unused_container

visits = []
isolated = threading.Event()


class Pages(http.server.BaseHTTPRequestHandler):
    def handle(self):
        # SIGKILL deliberately tears down open WebKit sockets in this test.
        try:
            super().handle()
        except ConnectionResetError:
            pass

    def do_GET(self):
        titles = {
            "/first?token=test": "First",
            "/second": "Second",
            "/private": "Isolated",
            "/isolated": "Done",
        }
        if self.path.startswith("/inactive/"):
            visits.append(self.path)
        if self.path not in titles:
            self.send_error(404)
            return
        visits.append(self.path)
        script = ""
        if self.path == "/first?token=test":
            script = "localStorage.setItem('regular','true')"
        elif self.path == "/second":
            # Delay title delivery until after didFinishNavigation. The late
            # value must be persisted by this run, even before the next visit.
            titles[self.path] = ""
            script = """window.addEventListener('load', () => setTimeout(() => {
                document.title = localStorage.getItem('regular') === 'true' ? 'Second' : 'Missing'
            }, 120))"""
        elif self.path == "/private":
            script = "if(localStorage.getItem('regular')!==null)document.title='Leak'"
        body = f"<title>{titles[self.path]}</title><script>{script}</script>".encode()
        self.send_response(200)
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
        if self.path == "/isolated":
            isolated.set()

    def log_message(self, *args):
        pass


def check(app, port):
    container = unused_container(port)
    ident = container.name
    subprocess.run(["plutil", "-replace", "CFBundleIdentifier", "-string", ident,
                    app / "Contents/Info.plist"], check=True)
    subprocess.run(["codesign", "--force", "--sign", "-", "--entitlements",
                    "native/Artery.entitlements", app], check=True)
    exe = app / "Contents/MacOS/ArteryBlood"
    args = [exe, "--verify-store"]

    def run(name):
        result = subprocess.run(args + [name], timeout=23, text=True, stderr=subprocess.PIPE)
        if result.returncode:
            print(result.stderr[-1800:], file=sys.stderr)
            result.check_returncode()
        return result.stderr

    seed = run("seed")
    root = container / "Data/Library/Application Support/Artery"
    assert f"PROFILE {root}\n" in seed, seed
    assert root.resolve() == root and root.is_dir()
    path = root / "window-v1.json"
    alt = root / "window-v1.json.recovery"
    marker = root / "window.open"
    library = root / "library-v1.json"
    saved = json.loads(path.read_bytes())
    assert marker.read_bytes() == b"" and path.read_bytes() == alt.read_bytes()
    assert saved["session"]["active"] == 2 and saved["session"]["tabs"][0]["pinned"]
    assert saved["mode"] == 2 and saved["layout"] == 1 and saved["backdrop"] == 3
    assert saved["memory_saver"] is True
    assert saved["ad_block"] is True
    assert saved["search_engine"] == 2
    assert all((f.stat().st_mode & 0o777) == 0o600 for f in root.iterdir())
    links = json.loads(library.read_bytes())
    assert links["history"][0]["url"].endswith("/first")
    assert links["history"][0]["title"] == "127.0.0.1"
    assert links["history"][1]["title"] == "Second"
    assert library.read_bytes() == (root / "library-v1.json.recovery").read_bytes()
    print("PASS delayed page title in both history files and query-bearing title redaction", flush=True)
    assert links["saved"][0]["url"].endswith("/first?token=test#part")
    print("PASS autosave, clean ⌘Q, pins, selection, background, preferences, ⌘D and history redaction", flush=True)
    assert "FIND OPEN" in seed
    assert all(b"silentneedle" not in f.read_bytes() for f in root.iterdir() if f.is_file())
    assert all("silentneedle" not in url for url in visits)
    print("PASS quit with Find open keeps the query out of Artery archives and fixture URLs", flush=True)

    visits.clear()
    with tempfile.TemporaryFile(mode="w+t") as log:
        proc = subprocess.Popen(args + ["hold"], stderr=log)
        try:
            if not isolated.wait(14):
                log.seek(0)
                raise AssertionError(f"Private child failed, visits {visits}, log {log.read()[-1000:]}")
            assert visits == ["/second", "/private", "/isolated"], visits
            assert json.loads(path.read_bytes())["memory_saver"] is True
            assert json.loads(path.read_bytes())["ad_block"] is True
            assert json.loads(path.read_bytes())["search_engine"] == 2
            print("PASS separate engine change persisted, inherited privately and changed only in the child", flush=True)
            print("PASS Memory Saver restored, inherited privately and changed without touching the regular profile", flush=True)
            assert proc.poll() is None and marker.read_bytes() == b"\1"
            before = {f.name: f.read_bytes() for f in root.iterdir()}
            run("locked")
            after = {f.name: f.read_bytes() for f in root.iterdir()}
            assert before == after, [
                name for name in before.keys() | after.keys() if before.get(name) != after.get(name)
            ]
            print("PASS lazy relaunch, WebKit storage across launches, ⇧⌘N isolation and writer exclusion", flush=True)
        finally:
            if proc.poll() is None:
                proc.kill()
            proc.wait(timeout=10)
    visits.clear()
    run("pause")
    assert not visits and marker.read_bytes() == b"\1"
    run("resume")
    assert visits == ["/second", "/first?token=test"] and not marker.read_bytes()
    assert json.loads(path.read_bytes())["session"]["active"] == 1
    print("PASS process kill, paused relaunch, no network before Return, ⌘Y and lazy selection", flush=True)

    saved["session"]["active"] = 2
    active = json.dumps(saved).encode()
    first_library = json.dumps(links).encode()
    library.write_bytes(first_library)
    alt.write_bytes(active)
    path.write_bytes(b"bad primary")
    visits.clear()
    run("backup")
    assert path.read_bytes() == alt.read_bytes()
    assert [f.read_bytes() for f in root.glob("window-v1.json.unreadable.*")] == [b"bad primary"]
    assert visits == ["/second", "/first?token=test"]
    print("PASS recovery copy and preservation of malformed primary", flush=True)

    alt.write_bytes(active)
    library.write_bytes(first_library)
    path.unlink()
    path.symlink_to(alt.name)
    visits.clear()
    run("blocked")
    assert path.is_symlink() and alt.read_bytes() == active and not visits
    path.unlink()
    os.mkfifo(path)
    run("blocked")
    assert path.is_fifo() and not visits
    path.unlink()
    with path.open("wb") as out:
        out.truncate(16777217)
    run("blocked")
    assert path.stat().st_size == 16777217 and not visits
    print("PASS symlink, FIFO and oversized-file refusal without page requests", flush=True)
    saved["session"]["tabs"][1]["url"] = "https://user:password@example.invalid"
    path.write_bytes(json.dumps(saved).encode())
    alt.write_bytes(b"\xff")
    original = (path.read_bytes(), alt.read_bytes())
    run("damaged")
    assert original == (path.read_bytes(), alt.read_bytes()) and not visits
    run("startFresh")
    preserved = [f.read_bytes() for f in root.glob("*.unreadable.*")]
    assert all(v in preserved for v in original) and not visits
    assert path.read_bytes() == alt.read_bytes() and not marker.read_bytes()
    print("PASS credential URL and invalid UTF-8 rejection, preservation on blank quit and new work", flush=True)
    run("inflight")
    latest = json.loads(path.read_bytes())["session"]
    assert latest["active"] == 4 and len(latest["tabs"]) == 4 and latest["tabs"][0]["pinned"]
    assert path.read_bytes() == alt.read_bytes() and not marker.read_bytes()
    print("PASS quit drains a pending background write and saves later tab changes", flush=True)
    saved["session"] = dict(version=1, next=101, active=42, tabs=[
        dict(id=i, pinned=i <= 6, title=f"Tab {i}",
             url=f"http://127.0.0.1:{port}/" + ("second" if i == 42 else f"inactive/{i}"))
        for i in range(1, 101)
    ])
    # Version 0.17 had no pairs field. Preserve the entire 100-tab window.
    saved.pop("pairs", None)
    saved.pop("backdrop", None)
    saved.pop("memory_saver")
    saved.pop("ad_block")
    saved.pop("search_engine")
    saved["session"]["tabs"][84]["url"] = f"http://127.0.0.1:{port}/first?token=test#part"
    path.write_bytes(json.dumps(saved).encode())
    alt.write_bytes(path.read_bytes())
    visits.clear()
    run("hundred")
    assert visits == ["/second"], visits
    assert len(json.loads(path.read_bytes())["session"]["tabs"]) == 100
    print("PASS 100 restored tabs, six pins, one live web view and one page request", flush=True)
    saved["search_engine"] = 99
    path.write_bytes(json.dumps(saved).encode())
    alt.write_bytes(path.read_bytes())
    visits.clear()
    run("hundred")
    assert visits == ["/second"], visits
    print("PASS missing and unknown engine IDs use DuckDuckGo without dropping tabs", flush=True)
    for phase, fraction in (("makePair", 620), ("restorePair", 575)):
        visits.clear()
        run(phase)
        assert sorted(visits) == ["/first?token=test", "/second"], visits
        current = json.loads(path.read_bytes())
        assert current["pairs"] == [dict(left=85, right=42, share=fraction)]
        assert current["session"]["active"] == 85 and not marker.read_bytes()
        assert path.read_bytes() == alt.read_bytes()
    visits.clear()
    marker.write_bytes(b"\1")
    run("pausedPair")
    assert visits == ["/first?token=test"] and not marker.read_bytes()
    print("PASS 0.17 profile, restored pair and proportions, 98 dormant pages, single-page crash recovery", flush=True)
    shutil.rmtree(root)


with fixture_server(Pages) as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    with tempfile.TemporaryDirectory(dir=".build") as temp:
        app = Path(temp).resolve() / "Profile Test.app"
        subprocess.run(["ditto", Path(sys.argv[1]).resolve(), app], check=True)
        check(app, server.server_port)
    server.shutdown()
