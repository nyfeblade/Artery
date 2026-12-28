"""Read the signed app's browser configuration without opening it or a vault."""
import argparse
from pathlib import Path
import plistlib
import subprocess
import sys


CAPABILITY = "com.apple.developer.web-browser.public-key-credential"


def inspect(app):
    bundle = app.resolve()
    subprocess.run(["/usr/bin/codesign", "--verify", "--strict", "--deep", bundle], check=True)
    info = plistlib.loads((bundle / "Contents/Info.plist").read_bytes())
    schemes = {name.lower() for entry in info.get("CFBundleURLTypes", [])
               for name in entry.get("CFBundleURLSchemes", [])}
    display = subprocess.run(
        ["/usr/bin/codesign", "-d", "--entitlements", "-", "--xml", "--verbose=2", bundle],
        capture_output=True, check=True)
    grants = plistlib.loads(display.stdout) if display.stdout else {}
    ad_hoc = b"Signature=adhoc" in display.stderr.splitlines()
    managed = grants.get(CAPABILITY) is True
    web = {"http", "https"} <= schemes
    profile = (bundle / "Contents/embedded.provisionprofile").is_file()
    print("Bundle", info["CFBundleIdentifier"], info["CFBundleShortVersionString"])
    print("HTTP and HTTPS schemes", "present" if web else "missing")
    print("Signature", "ad hoc" if ad_hoc else "certificate")
    print("Embedded provisioning profile", "present" if profile else "absent")
    print("Browser public-key credential entitlement", "present" if managed else "absent")
    # The OS decides whether a profile authorizes the entitlement. This
    # command makes no live WebAuthn request and cannot establish access.
    return web and managed and not ad_hoc and profile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("app", type=Path, nargs="?", default=Path(".build/Artery Blood.app"))
    parser.add_argument("--require-managed", action="store_true",
                        help="Fail on missing configuration for a provisioned development build")
    args = parser.parse_args()
    configured = inspect(args.app)
    if not configured:
        print("Browser access needs a provisioned build. WebAuthn was not exercised.")
    else:
        print("Configuration present. Check OS authorization and test registration and sign-in separately.")
    return int(args.require_managed and not configured)


if __name__ == "__main__":
    sys.exit(main())
