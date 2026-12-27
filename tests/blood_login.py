"""Test a re-signed Blood browser, Apple's matchers and a synthetic calling app."""
import http.server
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import threading
import time


class Site(http.server.BaseHTTPRequestHandler):
    routes = []

    def do_GET(self):
        cookie = self.headers.get("Cookie", "")
        self.routes.append((self.path, cookie))
        redirect = {
            "/auth/finish": "artery-fixture://done/return?choice=2&state=sample#result",
            "/auth/immediate": "artery-fixture://done/instant?state=sample",
            "/auth/https": "https://identity.invalid/return?state=sample#ok",
        }.get(self.path)
        if redirect:
            self.send_response(302)
            self.send_header("Location", redirect)
            self.end_headers()
            return
        marker = None
        if self.path == "/regular":
            body = b"<title>Browser</title><textarea>Local draft</textarea>"
            marker = "browser"
        elif self.path == "/auth/login?temporary=sample":
            body = Path("tests/app-login.html").read_bytes()
            marker = "account"
        elif self.path == "/auth/isolated":
            marker = "private"
            body = b"""<title>Secret title</title>
            <iframe src="artery-fixture://done/frame"></iframe>
            <a id=save download href="/unexpected">File</a>
            <script>window.open('/unexpected')
            document.querySelector('#save').click()</script>"""
        elif self.path == "/cold?from=other":
            body = b"<title>First link</title>"
        elif self.path == "/warm?mode=app":
            body = b"<title>Second link</title>"
        elif self.path == "/third":
            body = b"<title>Third link</title>"
        elif self.path == "/auth/attachment":
            body = b"Test only"
        else:
            self.send_error(404)
            return
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        if self.path == "/auth/attachment":
            self.send_header("Content-Disposition", "attachment")
        if marker:
            self.send_header("Set-Cookie", f"marker={marker}; Path=/; SameSite=Lax")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


def check(app, port):
    ident = f"dev.artery.bloodhosttests.p{port}"
    container = Path.home() / "Library/Containers" / ident
    if container.exists() or container.is_symlink():
        raise RuntimeError("Fixture identifier already used")
    root = container / "Data/Library/Application Support/Artery"
    subprocess.run(["plutil", "-replace", "CFBundleIdentifier", "-string", ident,
                    app / "Contents/Info.plist"], check=True)
    subprocess.run(["codesign", "--force", "--sign", "-", "--entitlements",
                    "native/Artery.entitlements", app], check=True)
    binary = app / "Contents/MacOS/ArteryBlood"

    def run(scenario):
        result = subprocess.run([binary, "--verify-store", scenario],
                                timeout=40, stderr=subprocess.PIPE, text=True)
        if result.returncode:
            print(result.stderr[-3800:], file=sys.stderr)
            print(Site.routes, file=sys.stderr)
            result.check_returncode()
        for line in result.stderr.splitlines():
            if line.startswith(("PASS ", "FRAME ")):
                print(line, flush=True)
        return result.stderr

    run("login-cold")
    assert not root.exists() and Site.routes == [("/auth/login?temporary=sample", "")], Site.routes
    print("PASS a simulated sign-in launch creates no browser profile or session files", flush=True)
    Site.routes.clear()
    log = run("login")
    assert f"PROFILE {root}\n" in log and root.resolve() == root and root.is_dir()
    assert Site.routes == [
        ("/regular", ""),
        ("/auth/login?temporary=sample", "marker=browser"),
        ("/auth/finish", "marker=account"),
        ("/auth/immediate", "marker=account"),
        ("/auth/https", "marker=account"),
        ("/auth/isolated", ""),
        ("/auth/isolated", ""),
        ("/auth/login?temporary=sample", "marker=account"),
        ("/auth/attachment", "marker=account"),
        ("/auth/login?temporary=sample", "marker=account"),
    ], Site.routes
    print("PASS regular cookies are reused while each private request starts empty and no forbidden target loads", flush=True)
    for file in root.iterdir():
        assert file.is_file() and not file.is_symlink()
        data = file.read_bytes()
        for word in (b"/auth/", b"temporary=sample", b"artery-fixture", b"state=sample", b"identity.invalid",
                     b"Secret title", b"Session fixture", b"marker="):
            assert word not in data, (file.name, word)
    library = json.loads((root / "library-v1.json").read_bytes())
    assert [r["url"] for r in library["history"]] == [f"http://127.0.0.1:{port}/regular"]
    print("PASS only the ordinary tab is in history and sign-in markers are absent from the Artery profile", flush=True)
    shutil.rmtree(root)
    Site.routes.clear()
    check_links(app, port, root)


def check_links(app, port, root):
    origin = f"http://127.0.0.1:{port}"
    log = root.parents[2] / "tmp/artery-links.log"
    log.touch()
    # Always target this temporary copy. Do not change the default browser.
    launch = ["/usr/bin/open", "-a", str(app)]
    process = subprocess.Popen(launch + ["-n", "-W", "--stderr", str(log), "-u",
                                         origin + "/cold?from=other#alpha", "--args", "--verify-store", "links"])
    try:
        for marker, path in (("SEND WARM", "/warm?mode=app#beta"), ("SEND PRIVATE", "/third")):
            deadline = time.monotonic() + 22
            while marker not in log.read_text():
                if process.poll() is not None or time.monotonic() > deadline:
                    raise RuntimeError(f"Did not receive {marker}")
                time.sleep(0.025)
            subprocess.run(launch + ["-u", origin + path], check=True, timeout=8)
        assert process.wait(timeout=25) == 0
        output = log.read_text()
        assert "PASS external link with only a private window" in output
        for line in output.splitlines():
            if line.startswith("PASS "):
                print(line, flush=True)
        assert Site.routes == [("/cold?from=other", ""), ("/warm?mode=app", ""), ("/third", "")]
        assert root.resolve() == root and root.is_dir()
        saved = json.loads((root / "window-v1.json").read_bytes())
        assert len(saved["session"]["tabs"]) == 3
        history = json.loads((root / "library-v1.json").read_bytes())["history"]
        assert sorted(r["url"] for r in history) == [origin + path for path in ("/cold", "/third", "/warm")]
        print("PASS all three links reach the regular session and history omits query and fragment", flush=True)
        shutil.rmtree(root)
        log.unlink()
    except Exception:
        print(log.read_text()[-3500:], Site.routes, file=sys.stderr)
        raise


def new_server():
    for _ in range(32):
        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Site)
        path = Path.home() / "Library/Containers" / f"dev.artery.bloodhosttests.p{server.server_port}"
        if not path.exists() and not path.is_symlink():
            return server
        server.server_close()
    raise RuntimeError("Could not reserve a new fixture identifier")


with new_server() as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    with tempfile.TemporaryDirectory(dir=".build") as temp:
        app = Path(temp).resolve() / "Login Test.app"
        subprocess.run(["ditto", Path(sys.argv[1]).resolve(), app], check=True)
        check(app, server.server_port)
    server.shutdown()
