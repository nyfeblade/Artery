"""Test a site's persistent session across three detached WebKit processes.

Only fixed dummy fields make a round trip to our own loopback server. The
extension server and its strict prohibition on submissions stay separate.
"""
import os
import subprocess
import threading
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


class AccountSite(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def reply(self, stage, *, location=None, cookie=None, script=""):
        self.send_response(303 if location else 200)
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Security-Policy", "default-src 'none'; form-action 'self'; script-src 'unsafe-inline'")
        self.send_header("Content-Type", "text/html; charset=utf-8")
        if location:
            self.send_header("Location", location)
        if cookie:
            self.send_header("Set-Cookie", cookie + "; Path=/; HttpOnly; SameSite=Lax")
        self.end_headers()
        self.wfile.write(f'<!doctype html><title>loading</title><script>{script}</script>'.encode())
        if stage:
            self.wfile.write(f'<script>if(!document.cookie) document.title="ready-{stage}"</script>'.encode())

    def record(self, expected):
        if self.headers.get("Host") != f"127.0.0.1:{self.server.server_port}" or self.headers.get("Cookie") != expected:
            self.send_error(403)
            return False
        self.server.events.append((self.command, self.path))
        return True

    def form(self, path, name, value):
        # Exercise ordinary navigation, not a fetch with manually injected cookies.
        self.reply(None, script=f"""
            document.addEventListener('DOMContentLoaded', () => {{
                const form = document.createElement('form')
                form.action = '/{path}'; form.method = 'post'
                const input = document.createElement('input')
                input.name = '{name}'; input.value = '{value}'; input.type = 'password'
                form.append(input); document.body.append(form); form.requestSubmit()
            }})
        """)

    def do_POST(self):
        flows = {
            "/start": (None, b"password=sample", "/second", "step=sample"),
            "/approve": ("step=sample", b"approval=sample", "/account", "step=active; Max-Age=600"),
            "/end": ("step=active", b"logout=yes", "/signed-out", "step=gone; Max-Age=0"),
        }
        if self.path not in flows:
            return self.send_error(404)
        expected, body, target, cookie = flows[self.path]
        if (self.headers.get("Origin") != f"http://127.0.0.1:{self.server.server_port}" or
                self.headers.get("Content-Length") != str(len(body)) or self.rfile.read(len(body)) != body):
            return self.send_error(400)
        if self.record(expected):
            self.reply(None, location=target, cookie=cookie)

    def do_GET(self):
        routes = {
            "/login": (None, ("start", "password", "sample")),
            "/second": ("step=sample", ("approve", "approval", "sample")),
            "/account": ("step=active", "login"),
            "/warm": ("step=active", "warm"),
            "/private": (None, "private"),
            "/resume": ("step=active", "resume"),
            "/logout": ("step=active", ("end", "logout", "yes")),
            "/signed-out": (None, "logout"),
            "/cold": (None, "cold"),
        }
        if self.path not in routes:
            return self.send_error(404)
        expected, result = routes[self.path]
        if self.record(expected):
            if isinstance(result, tuple):
                self.form(*result)
            else:
                self.reply(result)


def check_daily_login(binary, home):
    key = str(uuid.uuid4()).upper()
    env = {**os.environ, "CFFIXED_USER_HOME": str(home), "HOME": str(home)}
    with ThreadingHTTPServer(("127.0.0.1", 0), AccountSite) as site:
        site.events = []
        threading.Thread(target=site.serve_forever, daemon=True).start()
        try:
            for phase in ("login", "resume", "cold"):
                subprocess.run([binary, "--daily-login", str(site.server_port), key, phase],
                               timeout=40, env=env, check=True)
        finally:
            site.shutdown()
    expected = [(("POST" if p in ("start", "approve", "end") else "GET"), "/" + p)
                for p in "login start second approve account private warm resume logout end signed-out cold".split()]
    if site.events != expected:
        raise AssertionError("Unexpected account navigation or repeated submission")
    print("PASS two-step loopback login survived cache clear and relaunch, private isolated, logout survived another relaunch")


def check_daily_recovery(binary, home):
    """Kill only our detached fixture, after both files and the marker exist."""
    import json
    import time

    path = home / "recovery-test"
    path.mkdir(mode=0o700)
    env = {**os.environ, "CFFIXED_USER_HOME": str(home), "HOME": str(home)}
    cmd = [binary, "--daily-recovery"]
    with subprocess.Popen([*cmd, "save"], cwd=home, env=env) as child:
        try:
            deadline = time.monotonic() + 15
            while not (path / "saved").exists():
                if child.poll() is not None or time.monotonic() > deadline:
                    raise AssertionError("No completed autosave")
                time.sleep(0.03)
            if child.poll() is not None:
                raise AssertionError("Expected a live autosave writer")
        finally:
            if child.poll() is None:
                child.kill()
            child.wait(timeout=5)
    primary = path / "window-v1.json"
    mirror = path / "window-v1.json.recovery"
    data = primary.read_bytes()
    if not data or data != mirror.read_bytes() or b"temporary-sample" in data:
        raise AssertionError("Incomplete autosave or a persisted temporary sign-in")
    if (path / "window.open").read_bytes() != b"\x01":
        raise AssertionError("Missing abnormal-exit marker")
    subprocess.run([*cmd, "resume"], cwd=home, env=env, timeout=15, check=True)
    primary.write_bytes(data[:17])
    subprocess.run([*cmd, "backup"], cwd=home, env=env, timeout=15, check=True)
    # Simulate a profile written before the broader one-time URL policy.
    old = json.loads(data)
    link = "https://mail.test/reset?token=temporary-sample"
    tab = {"id": 4, "url": link, "title": "temporary-sample"}
    old["peers"][0]["snoozed"] = [{"tab": tab, "space": 1, "due": 100}]
    old["peers"][0]["archived"] = [{"tab": dict(tab, id=5), "space": 1, "batch": 1, "saved": 100}]
    old["peers"][0]["session"]["next"] = 6
    old["quick"] = {"items": [{"url": link, "title": "Reset"},
                              {"url": "https://docs.test/start", "title": "Start"}]}
    primary.write_bytes(json.dumps(old).encode())
    subprocess.run([*cmd, "older"], cwd=home, env=env, timeout=15, check=True)
    print("PASS abrupt exit after autosave restored 101 tabs in two windows, pin home and bookmark, recovered from a truncated primary and retired legacy login shortcuts")
