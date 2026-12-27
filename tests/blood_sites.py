"""Run real WebKit record removal only in a fresh, re-signed fixture container."""
import http.server
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import threading


class Pages(http.server.BaseHTTPRequestHandler):
    routes = []

    def do_GET(self):
        host = self.headers["Host"].split(":")[0]
        self.routes.append((host, self.path))
        if self.path == "/cached.js":
            body = b"window.cached = true"
            self.send_response(200)
            self.send_header("Cache-Control", "public, max-age=3600")
            self.send_header("Content-Type", "application/javascript")
        elif self.path in {"/seed", "/private", "/closed", "/cache-check", "/private-check",
                          "/regular-check", "/after-visits", "/forgotten", "/other-check"}:
            body = b"""<!DOCTYPE html><meta charset=utf-8><script>
            const here = location.pathname
            const empty = () => !document.cookie && !localStorage.getItem('note')
            const present = () => document.cookie === 'sample=fixture' && localStorage.getItem('note') === 'fixture'
            if (here === '/seed' || here === '/private') {
                const fresh = empty()
                document.cookie = 'sample=fixture; Path=/; Max-Age=300; SameSite=Lax'
                localStorage.setItem('note', 'fixture')
                document.title = fresh && present() ? (here === '/seed' ? 'Stored' : 'Private') : 'Unexpected data'
            } else {
                document.title = empty() ? 'Empty' : present() ? 'Present' : 'Partial'
            }
            </script>"""
            if self.path in {"/seed", "/cache-check"}:
                body += b'<script src="/cached.js"></script>'
            self.send_response(200)
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Type", "text/html; charset=utf-8")
        else:
            self.send_error(404)
            return
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


def check(app, port):
    ident = f"dev.artery.bloodhosttests.p{port}"
    container = Path.home() / "Library/Containers" / ident
    if container.exists() or container.is_symlink():
        raise RuntimeError("A container already exists for this port")
    subprocess.run(["plutil", "-replace", "CFBundleIdentifier", "-string", ident,
                    app / "Contents/Info.plist"], check=True)
    subprocess.run(["codesign", "--force", "--sign", "-", "--entitlements",
                    "native/Artery.entitlements", app], check=True)
    result = subprocess.run([app / "Contents/MacOS/ArteryBlood", "--verify-store", "sites"],
                            timeout=50, stderr=subprocess.PIPE, text=True)
    if result.returncode:
        print(result.stderr[-3800:], file=sys.stderr)
        print(Pages.routes, file=sys.stderr)
        result.check_returncode()
    for line in result.stderr.splitlines():
        if line.startswith(("PASS ", "Status ", "Site ")):
            print(line, flush=True)
    root = container / "Data/Library/Application Support/Artery"
    assert f"PROFILE {root}\n" in result.stderr and root.resolve() == root and root.is_dir()
    assert "PASS the other site" in result.stderr
    main = root / "library-v1.json"
    assert main.read_bytes() == (root / "library-v1.json.recovery").read_bytes()
    records = json.loads(main.read_bytes())
    origin = f"http://127.0.0.1:{port}"
    other = f"http://localhost:{port}"
    assert [r["url"] for r in records["saved"]] == [origin + "/seed"]
    assert sorted(r["url"] for r in records["history"]) == sorted([
        origin + "/forgotten", other + "/seed", other + "/other-check"]), records
    assert not any("private" in r["url"] for r in records["history"])
    assert Pages.routes.count(("127.0.0.1", "/cached.js")) == 2, Pages.routes
    assert Pages.routes.count(("localhost", "/cached.js")) == 1
    print("PASS cache requested again and both history copies preserved only expected visits and bookmark")
    shutil.rmtree(root)


with http.server.ThreadingHTTPServer(("127.0.0.1", 0), Pages) as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    with tempfile.TemporaryDirectory(dir=".build") as temp:
        app = Path(temp).resolve() / "Site Test.app"
        subprocess.run(["ditto", Path(sys.argv[1]).resolve(), app], check=True)
        check(app, server.server_port)
    server.shutdown()
