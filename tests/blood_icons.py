"""Use local pages and two loopback origins to exercise tab icons in WebKit."""
from collections import Counter
import http.server
from pathlib import Path
import subprocess
import sys
import threading
import time

PNG = Path("native/Art/Small/Bloom Light.png").read_bytes()
MERIDIAN = Path("tests/toolbar.html").read_bytes()
requests = []


class Icons(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        path = self.path
        requests.append((self.server.server_port, path, self.headers.get("Cookie"), self.headers.get("Referer")))
        body, mime, cookie = PNG, "image/png", False
        if path.startswith("/tile/"):
            body, mime = MERIDIAN, "text/html"
        elif path in ("/default", "/plain", "/blank", "/external", "/credentials", "/declared",
                      "/wrong-type", "/oversize", "/stream", "/redirect", "/broken", "/slow", "/close"):
            origin = f"127.0.0.1:{self.server.server_port}"
            href = {
                "/external": f"http://127.0.0.1:{foreign.server_port}/foreign.png",
                "/credentials": f"http://example@{origin}/credentials.png",
                "/default": "", "/plain": "", "/blank": "",
            }.get(path, path + ".png")
            link = f'<link rel="shortcut ICON" href="{href}">' if href else ""
            if path == "/blank":
                link = """<script>
                    const tag = document.createElement('link')
                    tag.rel='icon'
                    tag.href=document.createElement('canvas').toDataURL()
                    document.head.append(tag)
                    </script>"""
            if path == "/declared":
                link += """<script>
                    window.fetch = () => { document.title='Wrong world'; throw Error() }
                    </script>"""
            title = "Bloom" if path == "/declared" else path[1:]
            body = f'<!doctype html><title>{title}</title>{link}'.encode()
            mime, cookie = "text/html", True
        elif path == "/redirect.png":
            self.send_response(302)
            self.send_header("Location", "/forbidden.png")
            self.end_headers()
            return
        elif path == "/wrong-type.png":
            mime = "text/html"
        elif path in ("/oversize.png", "/stream.png"):
            body = PNG + bytes(131073)
        elif path == "/broken.png":
            body = b"not an image"
        elif path in ("/slow.png", "/close.png"):
            time.sleep(0.32)
        elif path not in ("/favicon.ico", "/declared.png"):
            self.send_error(404)
            return
        try:
            self.send_response(200)
            self.send_header("Content-Type", mime)
            self.send_header("Cache-Control", "no-store")
            if cookie:
                self.send_header("Set-Cookie", "fixture=present; Path=/; SameSite=Lax")
            if path != "/stream.png":
                self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        except (BrokenPipeError, ConnectionResetError):
            pass

    def log_message(self, *args):
        pass


with http.server.ThreadingHTTPServer(("127.0.0.1", 0), Icons) as server, \
        http.server.ThreadingHTTPServer(("127.0.0.1", 0), Icons) as foreign:
    for site in (server, foreign):
        threading.Thread(target=site.serve_forever, daemon=True).start()
    try:
        subprocess.run([Path(sys.argv[1]).resolve(), "--verify", str(server.server_port), "icons"],
                       timeout=45, check=True)
        expected = [f"/tile/{n}" for n in range(1, 7)] + ["/declared", "/default", "/external",
                    "/credentials", "/redirect", "/wrong-type", "/oversize", "/stream", "/broken",
                    "/blank", "/slow", "/plain", "/close"]
        icons = ["/favicon.ico"] * 9 + [f"/{name}.png" for name in
                 ("declared", "redirect", "wrong-type", "oversize", "stream", "broken", "slow", "close")]
        assert Counter(row[1] for row in requests) == Counter(expected + icons)
        assert all(port == server.server_port for port, *_ in requests)
        assert any(cookie == "fixture=present" for _, path, cookie, _ in requests if path in expected)
        assert all(not cookie and not referrer for _, path, cookie, referrer in requests if path in icons)
        print("PASS the local server saw each page and declared icon once and nine home icon fallbacks, no foreign or redirect targets")
        print("PASS page cookies worked while icon requests carried neither cookies nor referrers")
    except Exception:
        print(requests, file=sys.stderr)
        raise
    finally:
        for site in (server, foreign):
            site.shutdown()
