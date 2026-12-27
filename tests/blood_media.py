"""Exercise the installed media delegate in a copy without device entitlements."""
import http.server
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys
import tempfile
import threading


PAGES = ["/room", "/meeting", "/studio", "/other", "/group", "/second", "/timeout", "/call", "/after", "/private"]


class Pages(http.server.BaseHTTPRequestHandler):
    routes = []

    def do_GET(self):
        self.routes.append(self.path)
        if self.path not in PAGES:
            self.send_error(404)
            return
        body = f"<!doctype html><title>{self.path[1:]}</title><p>Test meeting</p>".encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


def signed_permissions(app):
    data = subprocess.check_output(["codesign", "-d", "--entitlements", "-", "--xml", app],
                                   stderr=subprocess.DEVNULL)
    return plistlib.loads(data)


def check(source, port, temp):
    ident = f"dev.artery.bloodhosttests.p{port}"
    container = Path.home() / "Library/Containers" / ident
    if container.exists() or container.is_symlink():
        raise RuntimeError("A container already exists for this port")
    app = temp / "Media Test.app"
    subprocess.run(["ditto", source, app], check=True)
    info = app / "Contents/Info.plist"
    metadata = plistlib.loads(info.read_bytes())
    assert metadata["NSMicrophoneUsageDescription"] and metadata["NSCameraUsageDescription"]
    subprocess.run(["plutil", "-replace", "CFBundleIdentifier", "-string", ident, info], check=True)
    entitlements = signed_permissions(source)
    for key in ["com.apple.security.device.camera", "com.apple.security.device.microphone"]:
        assert entitlements.pop(key) is True
    assert entitlements == {"com.apple.security.app-sandbox": True, "com.apple.security.network.client": True,
                            "com.apple.security.files.user-selected.read-write": True}
    restricted = temp / "NoCapture.entitlements"
    restricted.write_bytes(plistlib.dumps(entitlements))
    subprocess.run(["codesign", "--force", "--sign", "-", "--entitlements", restricted, app], check=True)
    assert signed_permissions(app) == entitlements
    result = subprocess.run([app / "Contents/MacOS/ArteryBlood", "--verify-store", "media"],
                            timeout=45, stderr=subprocess.PIPE, text=True)
    if result.returncode:
        print(result.stderr[-3200:], file=sys.stderr)
        result.check_returncode()
    for line in result.stderr.splitlines():
        if line.startswith("PASS "):
            print(line, flush=True)
    root = container / "Data/Library/Application Support/Artery"
    assert f"PROFILE {root}\n" in result.stderr and root.resolve() == root and root.is_dir()
    assert "PASS private cancellation" in result.stderr
    assert sum(line.startswith("PASS ") for line in result.stderr.splitlines()) == 13
    assert Pages.routes == PAGES, Pages.routes
    for file in root.glob("*.json*"):
        text = file.read_text()
        assert "/private" not in text
        assert not any(key in text for key in ('"capture"', '"devices"', '"granted"', '"blocked"', '"ticket"'))
    print("PASS isolated test copy had no device entitlements and saved no camera or microphone grants")
    shutil.rmtree(root)


with http.server.ThreadingHTTPServer(("127.0.0.1", 0), Pages) as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    with tempfile.TemporaryDirectory(dir=".build") as temp:
        check(Path(sys.argv[1]).resolve(), server.server_port, Path(temp).resolve())
    server.shutdown()
