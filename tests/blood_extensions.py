"""Run the standalone host with a fixture-only identity and synthetic form."""
from http.server import BaseHTTPRequestHandler
from hashlib import sha256
import json
import platform
import plistlib
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import threading
import zipfile

from fixture_server import fixture_server, unused_container
from provider_samples import BROWSERS, FIREFOX_SAMPLES, checked, sample_zip, safari_resources

FORM = b"""<!doctype html><meta charset=utf-8>
<meta http-equiv=Content-Security-Policy content="form-action 'none';connect-src 'none';img-src 'none'">
<title>Loading</title>
<style>body{margin:0}button{display:block;height:56px;width:240px}input{position:absolute;top:160px}input+input{top:200px}</style>
<form autocomplete="off" id="fixture-signin" data-artery-test>
<input name=username autocomplete=off><input type=password name=password autocomplete=off></form>
<script>
const form = document.querySelector('form')
const names = ['art', 'studio', 'studio', 'art', 'studio']
let submitted = 0
let fills = 0
form.addEventListener('fixture-fill', () => {
    const account = ['art', 'studio'][fills % 2]
    const ok = !submitted && form.elements.username.value === account + '@example.invalid' &&
        form.elements.password.value === 'demo-' + account
    document.title = ok ? 'Filled ' + (++fills) : 'Unexpected fill'
})
form.onsubmit = event => {
    event.preventDefault()
    const account = names[submitted++]
    const ok = account && form.elements.username.value === account + '@example.invalid' &&
        form.elements.password.value === 'demo-' + account
    document.title = ok ? ['Art submitted', 'Studio submitted', 'Studio popup', 'Art popup', 'Studio via command'][submitted - 1] : 'Wrong account'
    form.reset()
}
const root = document.documentElement
const report = () => {
    if (root.dataset.arteryExtension && !submitted && !fills)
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
    manifest["commands"] = {
        "autofill_login": {"description": "Provider fixture", "suggested_key": {"default": "Ctrl+Shift+L"}},
        "lock": {"description": "Autofill Login with Extension"}
    }
    manifest["background"] = {"scripts": ["background.js"], "persistent": False}
    if unrelated:
        manifest["content_scripts"][0]["matches"] = ["https://example.invalid/*"]
        manifest["host_permissions"] = ["https://example.invalid/*"]
    with zipfile.ZipFile(dest, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("manifest.json", json.dumps(manifest))
        z.write(template / "fixture.js", "fixture.js")
        z.write(template / "popup.html", "popup.html")
        z.write(template / "popup.js", "popup.js")
        z.write(template / "background.js", "background.js")


def app_samples(fixtures):
    app = fixtures / "Provider.app"
    plugins = app / "Contents/PlugIns"
    for name, point in [("Web", "com.apple.Safari.web-extension"),
                        ("Other", "com.apple.authentication-services-credential-provider-ui")]:
        contents = plugins / f"{name}.appex/Contents"
        (contents / "Resources").mkdir(parents=True)
        (contents / "Info.plist").write_bytes(plistlib.dumps({
            "NSExtension": {"NSExtensionPointIdentifier": point}
        }, fmt=plistlib.FMT_BINARY))
        (contents / "MacOS").mkdir()
        (contents / "MacOS/ignored").write_text("not an executable")
    (plugins / "Other.appex/Contents/Resources/manifest.json").write_text("{}")
    provider = fixtures / "Provider.zip"
    resources = Path("Contents/PlugIns/Web.appex/Contents/Resources")
    with zipfile.ZipFile(provider) as source:
        source.extractall(app / resources)
    provider.unlink()
    # Require the importer to preserve relative paths for nested scripts.
    web = app / resources
    (web / "js").mkdir()
    (web / "fixture.js").rename(web / "js/fixture.js")
    manifest = web / "manifest.json"
    manifest.write_text(manifest.read_text().replace('"fixture.js"', '"js/fixture.js"'))
    for name in ("Missing", "Ambiguous", "Linked", "BadInfo", "NoManifest", "TooDeep"):
        dest = fixtures / f"{name}.app"
        shutil.copytree(app, dest)
        ext = dest / "Contents/PlugIns/Web.appex"
        if name == "Missing":
            shutil.rmtree(ext)
        elif name == "Ambiguous":
            shutil.copytree(ext, ext.with_name("Second.appex"))
        elif name == "Linked":
            (dest / resources / "alias.js").symlink_to("js/fixture.js")
        elif name == "BadInfo":
            (ext / "Contents/Info.plist").write_bytes(plistlib.dumps({"NSExtension": []}))
        elif name == "NoManifest":
            (dest / resources / "manifest.json").unlink()
        else:
            folder = dest / resources / ("child/" * 17)
            folder.mkdir(parents=True)
            (folder / "file").touch()


def check(app, port):
    container = unused_container(port)
    ident = container.name
    fixtures = app / "Contents/Resources/Fixtures"
    fixtures.mkdir()
    inspect = len(sys.argv) > 2 and sys.argv[2] not in ("--app", "--xpi")
    if inspect:
        if not sys.argv[2].startswith("--"):
            for name in BROWSERS:
                (fixtures / (name.title() + ".zip")).write_bytes(sample_zip(sys.argv[2], name))
        for flag, (name, _, digest) in FIREFOX_SAMPLES.items():
            if flag in sys.argv:
                source = sys.argv[sys.argv.index(flag) + 1]
                (fixtures / (name + ".xpi")).write_bytes(checked(source, digest))
        if "--safari" in sys.argv:
            safari_resources(sys.argv[sys.argv.index("--safari") + 1], fixtures / "Safari.app")
    else:
        package(fixtures / "Provider.zip", False)
        package(fixtures / "Unrelated.zip", True)
        if "--app" in sys.argv:
            app_samples(fixtures)
        elif "--xpi" in sys.argv:
            for name in ("Provider", "Unrelated"):
                (fixtures / (name + ".zip")).rename(fixtures / (name + ".xpi"))
    subprocess.run(["plutil", "-replace", "CFBundleIdentifier", "-string", ident,
                    app / "Contents/Info.plist"], check=True)
    subprocess.run(["codesign", "--force", "--sign", "-", "--entitlements",
                    "native/Artery.entitlements", app], check=True)
    original = {p: sha256(p.read_bytes()).digest() for p in fixtures.rglob("*") if p.is_file()}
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
        if "--safari" in sys.argv:
            assert "PASS Bitwarden Safari MV2" in result.stderr
        for flag, (_, label, _) in FIREFOX_SAMPLES.items():
            if flag in sys.argv:
                assert "PASS " + label in result.stderr
        if inspect and not sys.argv[2].startswith("--"):
            assert all("PASS Bitwarden " + name.title() in result.stderr for name in BROWSERS)
        if "--xpi" in sys.argv:
            assert "PASS XPI reached consent" in result.stderr
        if not inspect:
            for entry in ("PASS ⌘K Passwords", "PASS Browse resolved", "PASS ⌥⌘P targeted",
                          "PASS ⇧⌘L sent", "PASS ⌘K requested", "PASS one click on the Blood key",
                          "PASS the stale autofill", "PASS Browse ignored a stale request"):
                assert entry in result.stderr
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
                              b'Artery Fixture Provider', b'Provider.zip', b'Provider.app', b'Provider.xpi', b'Proton.xpi',
                              b'OnePassword.xpi', b'Dashlane.xpi', b'.webextension', b'Fixtures/'):
                assert forbidden not in f.read_bytes()
        assert not list((container / "Data/tmp").glob("Artery-*"))
        assert original == {p: sha256(p.read_bytes()).digest() for p in fixtures.rglob("*") if p.is_file()}
        if "--app" in sys.argv:
            assert "PASS Mac app" in result.stderr and "PASS refused absent" in result.stderr
        print("PASS expected requests only, no submitted form, grant or package retained in Artery files")
    shutil.rmtree(root)


with fixture_server(Pages) as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    with tempfile.TemporaryDirectory(dir=".build") as temp:
        app = Path(temp).resolve() / "Extension Test.app"
        subprocess.run(["ditto", Path(sys.argv[1]).resolve(), app], check=True)
        check(app, server.server_port)
    server.shutdown()
