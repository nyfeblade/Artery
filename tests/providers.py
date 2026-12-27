"""Run a logged-out WebExtension startup check in a dedicated sandbox."""
import json
import os
from pathlib import Path
import plistlib
import platform
import subprocess
import sys
from socketserver import BaseRequestHandler, TCPServer
from threading import Thread
from tempfile import TemporaryDirectory
from zipfile import ZipFile

from provider_samples import BROWSERS, FIREFOX_SAMPLES, checked, sample_zip, safari_resources


def sample(path, name):
    if name == "control":
        with ZipFile(path, "w") as archive:
            archive.writestr("manifest.json", json.dumps({
                "manifest_version": 3, "name": "Artery offline control", "version": "1.0",
                "description": "Isolated local control for the Artery test bundle.",
                "permissions": ["storage"], "host_permissions": ["https://example.invalid/*"],
                "action": {"default_title": "Test", "default_popup": "check.html"},
                "background": {"service_worker": "check.js"}
            }))
            archive.writestr("check.js", "browser.runtime.onInstalled.addListener(() => {})")
            archive.writestr("check.html", '<!doctype html><body><script src="popup.js"></script>')
            archive.writestr("popup.js", """
                fetch("https://example.invalid/check").catch(() => {
                  const b = document.createElement("button")
                  b.textContent = "Sign in"
                  document.body.append(b)
                })
            """)
        return
    if "--" + name in FIREFOX_SAMPLES:
        flag = "--" + name
        path.write_bytes(checked(sys.argv[sys.argv.index(flag) + 1], FIREFOX_SAMPLES[flag][2]))
    elif name == "safari":
        safari_resources(sys.argv[sys.argv.index("--safari") + 1], path)
    else:
        path.write_bytes(sample_zip(sys.argv[1], name))


class Reject(BaseRequestHandler):
    def handle(self):
        # Do not read, log or forward bytes. Returning closes the connection.
        self.server.rejected += 1


PERMISSIONS = {"com.apple.security.app-sandbox": True, "com.apple.security.network.client": True}


def probe(name, mode="baseline"):
    with TemporaryDirectory(dir=".build") as tmp:
        root = Path(tmp)
        app = root / "ProviderCheck.app"
        subprocess.run(["ditto", ".build/ArteryTests.app", app], check=True)
        info = app / "Contents/Info.plist"
        properties = plistlib.loads(info.read_bytes())
        properties["CFBundleIdentifier"] = "dev.artery.browser.providercheck"
        info.write_bytes(plistlib.dumps(properties))
        sample(app / "Contents/Resources/sample.zip", name)
        entitlements = root / "entitlements.plist"
        entitlements.write_bytes(plistlib.dumps(PERMISSIONS))
        subprocess.run(["codesign", "--force", "--sign", "-", "--entitlements",
                        entitlements, app], check=True)
        subprocess.run(["codesign", "--verify", "--deep", "--strict", app], check=True)
        signed = subprocess.check_output(["codesign", "-d", "--entitlements", "-", "--xml", app])
        if plistlib.loads(signed) != PERMISSIONS:
            raise SystemExit("Unexpected permissions in the test app")
        env = {k: v for k, v in os.environ.items() if not k.startswith("ARTERY_")}
        env.update(ARTERY_TEST="https://example.invalid/", ARTERY_PROVIDER_TEST="1",
                   ARTERY_PROBE_MODE=mode)
        if name == "control":
            env["ARTERY_CONTROL"] = "1"
        with TCPServer(("127.0.0.1", 0), Reject) as listener:
            listener.rejected = 0
            env["ARTERY_REJECT_PORT"] = str(listener.server_address[1])
            Thread(target=listener.serve_forever, daemon=True).start()
            try:
                result = subprocess.run([app / "Contents/MacOS/Artery"], env=env,
                                        capture_output=True, timeout=40, text=True)
            except subprocess.TimeoutExpired as error:
                stages = [s for s in (error.stdout or b"").decode().splitlines()
                          if s.startswith("STAGE ")]
                if name == "control" or not stages:
                    raise
                print(name, "timeout", stages[-1], flush=True)
                return {"timeout": stages[-1], "proxyRejects": listener.rejected}
            finally:
                listener.shutdown()
        if result.returncode != 0:
            print(result.stdout[-300:])
            if name == "control":
                print(result.stderr[-1600:])
            raise SystemExit(f"Probe failed ({name}, {result.returncode})")
        lines = [line[6:] for line in result.stdout.splitlines() if line.startswith("PROBE ")]
        if len(lines) != 1:
            raise SystemExit("No startup report")
        row = json.loads(lines[0])
        row["proxyRejects"] = listener.rejected
        print(name, row, flush=True)
        return row


if __name__ == "__main__":
    if tuple(map(int, platform.mac_ver()[0].split(".")[:2])) < (15, 4):
        print("SKIP extension probe requires macOS 15.4 or later")
        sys.exit(0)
    report = {"control": probe("control")}
    check = report["control"]
    signals = ("loaded", "popupShown", "hasText", "hasControls", "loginAffordance")
    ready = all(check[key] for key in signals) and check["background"] == "loaded"
    if not ready or not check["proxyRejects"] or check["issues"]:
        raise SystemExit("Offline positive control failed")
    print("PASS isolated extension background, action popup and rendered control")
    if len(sys.argv) >= 2:
        modes = ["baseline", "timers", "identity", "navigation"] if "--matrix" in sys.argv else ["baseline"]
        samples = ["safari"] if "--safari" in sys.argv else BROWSERS
        selected = [flag[2:] for flag in FIREFOX_SAMPLES if flag in sys.argv]
        if selected:
            samples = selected
        for mode in modes:
            report[mode] = {key: probe(key, mode) for key in samples}
        Path(".build/providers.json").write_text(json.dumps(report, indent=2) + "\n")
