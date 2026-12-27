"""Run the standalone host with a fixture-only identity and synthetic form."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from hashlib import sha256
import json
import platform
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import threading
import zipfile

FORM = b"""<!doctype html><meta charset=utf-8>
<meta http-equiv=Content-Security-Policy content="form-action 'none';connect-src 'none';img-src 'none'">
<title>Loading</title>
<style>body{margin:0}button{display:block;height:56px;width:240px}input{display:none}</style>
<form autocomplete="off" id="fixture-signin" data-artery-test>
<input name=username autocomplete=off><input name=password autocomplete=off></form>
<script>
const form = document.querySelector('form')
const names = ['art', 'studio']
let submitted = 0
form.onsubmit = event => {
    event.preventDefault()
    const account = names[submitted++]
    const ok = account && form.elements.username.value === account + '@example.invalid' &&
        form.elements.password.value === 'demo-' + account
    document.title = ok ? (account === 'art' ? 'Art submitted' : 'Studio submitted') : 'Wrong account'
}
const root = document.documentElement
const report = () => {
    if (root.dataset.arteryExtension && !submitted)
        document.title = 'Provider ' + root.dataset.fixtureStorage
}
new MutationObserver(report).observe(root, {attributes:true})
setTimeout(() => {
    if (!root.dataset.arteryExtension) document.title = 'Clean'
    else report()
}, 300)
</script>"""
requests = []
capabilities = []


class Pages(BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass

    def do_POST(self):
        requests.append("unexpected submission")
        self.send_error(405)

    def do_GET(self):
        if self.path.startswith("/capabilities/"):
            report = self.path.split("/")[-1]
            if len(report) == 6 and set(report) <= set("01ne"):
                capabilities.append(report)
                self.send_response(204)
                self.end_headers()
                return
        requests.append(self.path)
        if self.path == "/redirect":
            self.send_response(302)
            self.send_header("Location", f"http://localhost:{self.server.server_port}/destination")
            self.end_headers()
            return
        if self.path not in ("/signin", "/destination"):
            self.send_error(404)
            return
        page = FORM if self.path == "/signin" else b"""<!doctype html><title>Loading</title>
            <script>setTimeout(async () => {
                // Only the clean destination checks feature availability. No
                // credential request, OS prompt, account name or autofill.
                const P = globalThis.PublicKeyCredential
                async function supported(method) {
                    if (typeof P?.[method] !== 'function') return 'n'
                    try { return +(await P[method]()) } catch { return 'e' }
                }
                const result = [+isSecureContext, +(typeof navigator.credentials?.create === 'function'),
                    +(typeof navigator.credentials?.get === 'function'), +(typeof P === 'function'),
                    await supported('isUserVerifyingPlatformAuthenticatorAvailable'),
                    await supported('isConditionalMediationAvailable')]
                await fetch('/capabilities/' + result.join(''))
                document.title = document.documentElement.dataset.arteryExtension ? 'Leaked' : 'Clean destination'
            }, 300)</script>"""
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(page)))
        self.end_headers()
        self.wfile.write(page)


def package(dest, unrelated):
    template = Path("tests/extensions/fixture")
    manifest = json.loads((template / "manifest.json").read_text())
    if unrelated:
        manifest["content_scripts"][0]["matches"] = ["https://example.invalid/*"]
        manifest["host_permissions"] = ["https://example.invalid/*"]
    with zipfile.ZipFile(dest, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("manifest.json", json.dumps(manifest))
        z.write(template / "fixture.js", "fixture.js")
        z.writestr("popup.html", (template / "popup.html").read_text().replace(
            "<style>", "<title>Fixture accounts</title><style>"))


def check(app, port):
    ident = f"dev.artery.bloodhosttests.p{port}"
    container = Path.home() / "Library/Containers" / ident
    if container.exists():
        raise RuntimeError("Test container already exists")
    fixtures = app / "Contents/Resources/Fixtures"
    fixtures.mkdir()
    inspect = len(sys.argv) == 3
    if inspect:
        digests = {
            "chrome": "cc2b928a0eb132266b60f495a672e3f3e46b5900b0033ce13546beb49004c28d",
            "firefox": "fc4700f25796fbb08f93a64e2ed6a307453f60970e83d9de3d7a0f5242192d2b",
        }
        for browser, expected in digests.items():
            path = Path(sys.argv[2]) / f"oss-dist-{browser}-2026.11.2.zip"
            data = path.read_bytes()
            if sha256(data).hexdigest() != expected:
                raise RuntimeError("Unrecognized provider ZIP")
            (fixtures / (browser.title() + ".zip")).write_bytes(data)
    else:
        package(fixtures / "Provider.zip", False)
        package(fixtures / "Unrelated.zip", True)
    subprocess.run(["plutil", "-replace", "CFBundleIdentifier", "-string", ident,
                    app / "Contents/Info.plist"], check=True)
    subprocess.run(["codesign", "--force", "--sign", "-", "--entitlements",
                    "native/Artery.entitlements", app], check=True)
    result = subprocess.run([app / "Contents/MacOS/ArteryBlood", "--verify-store", "manifests" if inspect else "extensions"],
                            text=True, stderr=subprocess.PIPE, timeout=50)
    if result.returncode:
        print(result.stderr[-3200:], file=sys.stderr)
        print("Fixture paths", requests, file=sys.stderr)
        result.check_returncode()
    root = container / "Data/Library/Application Support/Artery"
    assert f"PROFILE {root}\n" in result.stderr and root.resolve() == root and root.is_dir()
    for row in result.stderr.splitlines():
        if row.startswith(("PASS ", "Inactive window", "Approval canceled", "WebKit extensions unavailable")):
            print(row, flush=True)
    if "WebKit extensions unavailable" in result.stderr:
        assert tuple(map(int, platform.mac_ver()[0].split(".")[:2])) < (15, 4)
    else:
        expected = ["/signin"] if inspect else ["/signin"] * 5 + ["/redirect", "/destination"] + ["/signin"] * 2
        assert requests == expected, requests
        if not inspect:
            assert len(capabilities) == 1 and capabilities[0].startswith("1"), capabilities
            names = ("secure", "create", "get", "publicKey", "platform", "conditional")
            labels = {"1": "yes", "0": "no", "n": "missing", "e": "rejected"}
            flags = [k + "=" + labels[v] for k, v in zip(names, capabilities[0])]
            print("WebAuthn on localhost", *flags, flush=True)
        assert (root / "window-v1.json").is_file()
        for f in root.iterdir():
            if not f.is_file():
                continue
            for forbidden in (b'@example.invalid', b'demo-art', b'demo-studio',
                              b'Artery Fixture Provider', b'Provider.zip', b'Fixtures/'):
                assert forbidden not in f.read_bytes()
        assert not list((container / "Data/tmp").glob("Artery-*.zip"))
        print("PASS expected requests only, no submitted form, grant or package retained in Artery files")
    shutil.rmtree(root)


with ThreadingHTTPServer(("127.0.0.1", 0), Pages) as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    with tempfile.TemporaryDirectory(dir=".build") as temp:
        app = Path(temp).resolve() / "Extension Test.app"
        subprocess.run(["ditto", Path(sys.argv[1]).resolve(), app], check=True)
        check(app, server.server_port)
    server.shutdown()
