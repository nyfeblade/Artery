"""Instrument a throwaway Blood build for offline, signed-out provider checks."""
import argparse
import json
import platform
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import zipfile
from http.server import BaseHTTPRequestHandler
from pathlib import Path

from fixture_server import fixture_server, unused_container
from provider_samples import BROWSERS, DASHLANE_FIREFOX, checked, sample_zip, safari_resources


def stage(root):
    # Only the test app gets the proxy APIs and the signed-out popup observer.
    # Refuse to instrument any path other than the build script's staging tree.
    root = root.resolve()
    assert root.parents[2] == Path(".build").resolve() and root.parent.name == "src"
    assert root.parents[1].name.startswith("blood-host.") and root.name == "app"

    def patch(name, old, new):
        path = root / name
        src = path.read_bytes()
        if src.count(old.encode()) != 1:
            raise RuntimeError(f"Missing unique fixture hook in {name}")
        path.write_bytes(src.replace(old.encode(), new.encode()))

    probe = Path("tests/extensions/offline.blood.in").read_text()
    ffi = Path("tests/extensions/offline.ffi").read_text()
    patch("cocoa.blood", "extern service Apple {\n", "extern service Apple {\n" + ffi)
    symbols = re.findall(r'@objc\("([^"]+)"\)|= "(nw_[a-z_]+)"', ffi)
    fields = "".join(f'            "{a or b}"\n' for a, b in symbols)
    patch("package.blood", "symbols: [\n", "symbols: [\n" + fields)
    patch("package.blood", 'frameworks: ["AppKit"', 'frameworks: ["Network", "AppKit"')
    with (root / "extension_checks.blood").open("a") as handle:
        handle.write("\n" + probe)
    patch("smoke.blood", "return t.exercise_extensions(mut b)", "return t.exercise_offline(mut b)")
    patch("autofill.blood", "    Apple.run_extension_command(addon.context,command)",
          """    Apple.run_extension_command(addon.context,command)
    let owner = offline_owner()
    let key = Apple.selector(c"offlineSent")
    set_associated_number(owner,key,associated_number(owner,key)+1)""")
    patch("extensions.blood", "    let controller = Apple.init_controller(",
          "    offline_controller(settings)\n    let controller = Apple.init_controller(")
    patch("extensions.blood", "    Apple.enable_extension(config,controller)",
          "    offline_rules(config)\n    Apple.enable_extension(config,controller)")


class Offline(BaseHTTPRequestHandler):
    # Only two blank, CSP-restricted top-level documents may load. The proxy
    # closes every tunnel and never forwards, logs or parses any body.
    def log_message(self, *_):
        pass

    def do_CONNECT(self):
        self.server.rejected += 1
        self.close_connection = True

    def do_GET(self):
        if (self.path != "/signin" or self.headers.get("Host") != f"127.0.0.1:{self.server.server_port}"
                or self.server.pages >= 2):
            self.send_error(403)
            return
        self.server.pages += 1
        body = b"<!doctype html><title>Offline</title>"
        self.send_response(200)
        self.send_header("Content-Type", "text/html")
        self.send_header("Content-Security-Policy", "default-src 'none';form-action 'none'")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


def control(filename, negative):
    with zipfile.ZipFile(filename, "w") as z:
        z.writestr("manifest.json", json.dumps({
            "manifest_version": 3, "name": "Artery Control", "version": "1.0",
            "description": "Offline popup readiness test",
            "permissions": ["storage"], "host_permissions": ["http://127.0.0.1/*"],
            "action": {"default_popup": "control.html"}
        }))
        z.writestr("control.html", '<!doctype html><body><script src="control.js"></script>')
        disabled = "b.disabled = true;" if negative else ""
        z.writestr("control.js", """
            fetch("https://example.invalid/check").catch(() => {
              const b = document.createElement("button");
              b.textContent = "Sign in";
              DISABLE
              document.body.append(b);
              const h = document.createElement("input");
              h.type = "email";
              h.hidden = true;
              document.body.append(h);
              b.onclick = event => {
                if (!event.isTrusted) return;
                b.hidden = true;
                h.hidden = false;
              };
            })
        """.replace("DISABLE", disabled))


def run(original, xpi=None, negative=False, provider=None, source=None):
    with tempfile.TemporaryDirectory(dir=".build") as temp, fixture_server(Offline) as server:
        server.rejected = server.pages = 0
        folder = Path(temp).resolve()
        app = folder / "Signed Out.app"
        subprocess.run(["ditto", original, app], check=True)
        info = app / "Contents/Info.plist"
        props = plistlib.loads(info.read_bytes())
        home = unused_container(server.server_port)
        ident = home.name
        props["CFBundleIdentifier"] = ident
        props.pop("CFBundleURLTypes", None)
        props.pop("ASWebAuthenticationSessionWebBrowserSupportCapabilities", None)
        info.write_bytes(plistlib.dumps(props))
        fixtures = app / "Contents/Resources/Fixtures"
        fixtures.mkdir()
        sample = fixtures / "Offline.xpi"
        if provider == "safari":
            safari_resources(source, fixtures / "Manager.app")
        elif provider:
            (fixtures / "Manager.zip").write_bytes(sample_zip(source, provider))
        elif xpi is None:
            control(sample, negative)
        else:
            sample.write_bytes(checked(xpi, DASHLANE_FIREFOX))
        entitlements = folder / "permissions.plist"
        allowed = {"com.apple.security.app-sandbox": True, "com.apple.security.network.client": True}
        entitlements.write_bytes(plistlib.dumps(allowed))
        subprocess.run(["codesign", "--force", "--sign", "-", "--entitlements", entitlements, app], check=True)
        subprocess.run(["codesign", "--verify", "--strict", "--deep", app], check=True)
        signed = subprocess.check_output(["codesign", "-d", "--entitlements", "-", "--xml", app])
        assert plistlib.loads(signed) == allowed
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            result = subprocess.run([app / "Contents/MacOS/ArteryBlood", "--verify-store", "extensions"],
                                    text=True, capture_output=True, timeout=42)
        finally:
            server.shutdown()
        observations = [line for line in result.stderr.splitlines() if line.startswith(("CHECK ", "PASS "))]
        print(f"Bitwarden {provider}" if provider else ("Disabled control" if negative else "Control")
              if xpi is None else "Dashlane Firefox 6.2651.2", flush=True)
        for line in result.stderr.splitlines():
            if line.startswith("CATEGORY "):
                print(line)
        print(*observations, sep="\n", flush=True)
        print(f"Documents {server.pages}, refused tunnels {server.rejected}", flush=True)
        if result.returncode:
            print([line for line in result.stderr.splitlines() if line.startswith("Testing ")][-2:])
            result.check_returncode()
        profile = home / "Data/Library/Application Support/Artery"
        assert profile.resolve() == profile and f"PROFILE {profile}\n" in result.stderr
        assert not list((home / "Data/tmp").glob("Artery-*"))
        assert server.pages == 2
        assert observations[-1].startswith("PASS dismissed")
        if provider:
            assert len(observations) == 3 and "autofill commands sent 1 " in observations[1]
        else:
            assert len(observations) == 5
            if xpi is None:
                expected = "false" if negative else "true"
                assert server.rejected >= 2 and all(
                    f"login {expected} email false errors 0 status clear" in s for s in observations[1:3])
            else:
                assert all("login true email false" in s for s in observations[1:3])
            assert observations[3] == ("CHECK disabled control skipped" if negative
                                       else "CHECK native click reached an email field")
        shutil.rmtree(profile)


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) < 2:
        raise SystemExit("Use scripts/blood-host.sh --test-provider with assertions enabled")
    if sys.argv[1] == "--stage":
        stage(Path(sys.argv[2]))
    elif tuple(map(int, platform.mac_ver()[0].split(".")[:2])) >= (15, 4):
        parser = argparse.ArgumentParser()
        parser.add_argument("app", type=Path)
        parser.add_argument("dashlane", type=Path, nargs="?")
        parser.add_argument("--bitwarden", type=Path)
        parser.add_argument("--safari", type=Path)
        args = parser.parse_args()
        run(args.app, negative=True)
        run(args.app)
        if args.dashlane:
            run(args.app, args.dashlane)
        if args.bitwarden:
            for name in BROWSERS:
                run(args.app, provider=name, source=args.bitwarden)
        if args.safari:
            run(args.app, provider="safari", source=args.safari)
    else:
        print("SKIP offline WebExtension checks require macOS 15.4 or later")
