"""End-to-end file transfers in an isolated app, container and loopback origin."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import unicodedata

PAGE = b"""<!doctype html><meta charset=utf-8><title>Files</title>
<style>body{margin:0}button,a{display:block;width:240px;height:56px;box-sizing:border-box}</style>
<button onclick="one.click()">Single</button>
<button onclick="many.click()">Multiple</button>
<button onclick="folder.click()">Folder</button>
<a href="/save">Save</a>
<a download="report.txt" href="/marked">Download attribute</a>
<a href="/interrupted">Interrupted</a>
<a href="/slow">Slow</a>
<a href="/unknown">Unknown</a>
<a href="/race">Race</a>
<button id="blob">Blob</button>
<input type=file id=one hidden><input type=file id=many multiple hidden>
<input type=file id=folder webkitdirectory hidden>
<script>
one.onchange = async () => {document.title = 'One ' + await one.files[0].text()}
many.onchange = async () => {
  if (many.files.length !== 2) return
  const response = await fetch('/posted', {method:'POST', body:many.files[1]})
  document.title = response.ok ? 'Many' : 'Failed'
}
folder.onchange = () => document.title = 'Shared folder'
blob.onclick = () => {
  const a = document.createElement('a')
  a.href = URL.createObjectURL(new Blob(['Local blob'], {type:'text/plain'}))
  a.download = 'local.txt'
  a.click()
}
</script>"""
payload = b"Saved by Artery\n" * 4096
requests, uploaded = [], []
sheets = sys.argv[2:] == ["--sheets"]


class Pages(BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass

    def do_POST(self):
        requests.append("POST " + self.path)
        length = int(self.headers.get("Content-Length", 0))
        if self.path != "/posted" or length != 6:
            self.send_error(400)
            return
        uploaded.append(self.rfile.read(length))
        self.send_response(204)
        self.end_headers()

    def do_GET(self):
        requests.append(self.path)
        if self.path == "/filetest":
            if not files.exists():
                files.mkdir()
                (files / "a.txt").write_bytes(b"First")
                (files / "b.txt").write_bytes(b"Second")
                (files / "taken.txt").write_bytes(b"Existing")
            self.send_response(200)
            self.send_header("Content-Type", "text/html")
            self.send_header("Content-Length", str(len(PAGE)))
            self.end_headers()
            self.wfile.write(PAGE)
            return
        if self.path not in {"/save", "/marked", "/interrupted", "/slow", "/unknown", "/race"}:
            self.send_error(404)
            return
        slow = self.path in ("/slow", "/unknown")
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        if self.path != "/marked":
            self.send_header("Content-Disposition", 'attachment; filename="notes.txt"')
        if self.path != "/unknown":
            self.send_header("Content-Length", str(len(payload) * (256 if slow else 1)))
        self.end_headers()
        try:
            if slow:
                for _ in range(256):
                    self.wfile.write(payload)
                    self.wfile.flush()
                    time.sleep(0.09)
            else:
                self.wfile.write(payload[:4096])
                self.wfile.flush()
                if self.path == "/interrupted":
                    time.sleep(0.5)
                    return
                if self.path == "/race":
                    time.sleep(0.5)
                self.wfile.write(payload[4096:])
        except (ConnectionError, BrokenPipeError):
            pass


with ThreadingHTTPServer(("127.0.0.1", 0), Pages) as server:
    ident = f"dev.artery.bloodhosttests.p{server.server_port}"
    container = Path.home() / "Library/Containers" / ident
    if container.exists():
        raise RuntimeError("Test container already exists")
    root = container / "Data/Library/Application Support/Artery"
    files = root / "TransferTests"
    threading.Thread(target=server.serve_forever, daemon=True).start()
    with tempfile.TemporaryDirectory(dir=".build") as tmp:
        app = Path(tmp).resolve() / "File Test.app"
        subprocess.run(["ditto", Path(sys.argv[1]).resolve(), app], check=True)
        subprocess.run(["plutil", "-replace", "CFBundleIdentifier", "-string", ident,
                        app / "Contents/Info.plist"], check=True)
        subprocess.run(["codesign", "--force", "--sign", "-", "--entitlements",
                        "native/Artery.entitlements", app], check=True)
        result = subprocess.run([app / "Contents/MacOS/ArteryBlood", "--verify-store", "file-sheets" if sheets else "files"],
                                text=True, stderr=subprocess.PIPE, timeout=55)
        if result.returncode:
            print(result.stderr[-3600:], file=sys.stderr)
            print("Requests", requests, file=sys.stderr)
            result.check_returncode()
    server.shutdown()

assert f"PROFILE {root}\n" in result.stderr and root.resolve() == root and root.is_dir()
for row in result.stderr.splitlines():
    if row.startswith(("PASS ", "Inactive window")):
        print(row, flush=True)
    if row.startswith("STAGED "):
        assert not Path(row[7:]).exists(), row
assert "PASS confirming Stop and Quit" in result.stderr
assert "PASS private window" in result.stderr and "PASS declining app quit" in result.stderr
if sheets:
    assert result.stderr.count("PASS native ") == 2
assert uploaded == [b"Second"], uploaded
assert requests == ["/filetest", "/filetest", "POST /posted", "/save", "/marked", "/save", "/save",
                    "/race", "/interrupted", "/slow", "/unknown", "/slow"], requests
expected = {"a.txt": b"First", "b.txt": b"Second", "taken.txt": b"Existing", "race.txt": b"Competing",
            "résumé.txt": payload, "report.txt": payload, "local.txt": b"Local blob"}
assert {unicodedata.normalize("NFC",p.name): p.read_bytes() for p in files.iterdir()} == expected, list(files.iterdir())
for name in ("résumé.txt", "report.txt", "local.txt"):
    assert subprocess.check_output(["xattr", "-p", "com.apple.quarantine", files / name]).strip(), name
warnings = result.stderr.count("sandbox_extension_issue_file failed for :")
if warnings:
    print(f"WebKit emitted {warnings} empty-path sandbox diagnostics during the download checks")
assert result.stderr.count("STAGED ") == 8
for file in root.iterdir():
    if file.is_file():
        for secret in (b"TransferTests", b"report.txt", b"race.txt", b"local.txt", b"First", b"Second"):
            assert secret not in file.read_bytes()
print("PASS exact bytes, quarantine, request counts, no file paths in profile and no staging directories left")
shutil.rmtree(root)
