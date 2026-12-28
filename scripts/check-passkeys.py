"""Inspect Artery's signed passkey or offline login configuration without launching the app."""
import argparse
from datetime import datetime, timezone
from pathlib import Path
import plistlib
import re
import subprocess
import sys
import tempfile

CAPABILITY = "com.apple.developer.web-browser.public-key-credential"
APP_ID = "com.apple.application-identifier"
TEAM_ID = "com.apple.developer.team-identifier"
SANDBOX = "com.apple.security.app-sandbox"
CLIENT = "com.apple.security.network.client"
BUNDLE = "dev.artery.bloodhost"


def profile_issues(profile, bundle, grants, team, leaf, now, *, login_store=False):
    """Diagnostic comparisons for explicit macOS profiles. The OS authorizes use."""
    if not isinstance(profile, dict) or not isinstance(profile.get("Entitlements"), dict):
        return ["unreadable profile entitlements"]
    issues = []
    allowed = profile["Entitlements"]
    platforms = profile.get("Platform")
    if not isinstance(platforms, list) or not any(p in platforms for p in ("OSX", "macOS")):
        issues.append("missing Mac platform")
    expiry = profile.get("ExpirationDate")
    start = profile.get("CreationDate")
    # plistlib decodes dates in UTC. Use naive UTC for older Python releases.
    if not isinstance(start, datetime) or not isinstance(expiry, datetime) or not start <= now < expiry:
        issues.append("profile outside its validity period")
    if not login_store and allowed.get(CAPABILITY) is not True:
        issues.append("profile lacks browser passkey permission")
    teams = profile.get("TeamIdentifier")
    if (not team or team == "not set" or not isinstance(teams, list) or team not in teams or
            allowed.get(TEAM_ID) != team or grants.get(TEAM_ID) != team):
        issues.append("team mismatch")
    # The App ID prefix can differ from the team identifier.
    prefixes = profile.get("ApplicationIdentifierPrefix")
    identifier = grants.get(APP_ID)
    if (not isinstance(prefixes, list) or not isinstance(identifier, str) or
            not any(identifier == f"{prefix}.{bundle}" for prefix in prefixes
                    if isinstance(prefix, str) and prefix and "*" not in prefix) or
            allowed.get(APP_ID) != identifier):
        issues.append("expected an explicit matching Mac App ID")
    if login_store:
        # Mirror the trial's exact app-specific access group. The App ID
        # prefix and team ID need not be the same.
        if (not isinstance(team, str) or not re.fullmatch(r"[A-Z0-9]{10}", team)
                or not isinstance(identifier, str)
                or not re.fullmatch(r"[A-Z0-9]{10}\." + re.escape(BUNDLE), identifier)):
            issues.append("invalid login store signing identity")
    certs = profile.get("DeveloperCertificates")
    if not isinstance(certs, list) or not leaf or leaf not in certs:
        issues.append("signing certificate absent from profile")
    return issues


def read_profile(path):
    # Consult only the embedded profile. Never enumerate developer accounts,
    # identities or the user's installed profiles. Keep CMS output private.
    if path.is_symlink() or not path.is_file() or path.stat().st_size > 8 * 1024 * 1024:
        raise ValueError("invalid profile")
    data = subprocess.run(["/usr/bin/security", "cms", "-D", "-i", path],
                          capture_output=True, check=True).stdout
    return plistlib.loads(data)


def signing_certificate(bundle):
    with tempfile.TemporaryDirectory() as folder:
        prefix = Path(folder) / "cert"
        subprocess.run(["/usr/bin/codesign", "-d", "--extract-certificates", prefix, bundle],
                       capture_output=True, check=True)
        return (Path(folder) / "cert0").read_bytes()


def inspect(app, *, login_store=False):
    bundle = app.resolve()
    subprocess.run(["/usr/bin/codesign", "--verify", "--strict", "--deep", bundle],
                   capture_output=True, check=True)
    info = plistlib.loads((bundle / "Contents/Info.plist").read_bytes())
    schemes = {name.lower() for entry in info.get("CFBundleURLTypes", [])
               for name in entry.get("CFBundleURLSchemes", [])}
    display = subprocess.run(
        ["/usr/bin/codesign", "-d", "--entitlements", "-", "--xml", "--verbose=2", bundle],
        capture_output=True, check=True)
    grants = plistlib.loads(display.stdout) if display.stdout else {}
    fields = dict(line.split("=", 1) for line in display.stderr.decode(errors="replace").splitlines()
                  if "=" in line)
    ad_hoc = fields.get("Signature") == "adhoc"
    managed = grants.get(CAPABILITY) is True
    web = {"http", "https"} <= schemes
    sandbox = grants.get(SANDBOX) is True and grants.get(CLIENT) is True
    identifier = info["CFBundleIdentifier"]
    same_app = fields.get("Identifier") == identifier == BUNDLE
    path = bundle / "Contents/embedded.provisionprofile"
    print("Bundle", identifier, info["CFBundleShortVersionString"])
    print("Artery bundle and signature identifiers", "match" if same_app else "mismatch")
    print("HTTP and HTTPS schemes", "present" if web else "missing")
    print("Sandbox and network client", "present" if sandbox else "missing")
    print("Signature", "ad hoc" if ad_hoc else "certificate expected")
    print("Embedded provisioning profile", "present" if path.is_file() else "absent")
    print("Browser public-key credential entitlement", "present" if managed else "absent")
    if ad_hoc or not path.is_file():
        return False
    issues = profile_issues(read_profile(path), identifier, grants, fields.get("TeamIdentifier"),
                            signing_certificate(bundle), datetime.now(timezone.utc).replace(tzinfo=None),
                            login_store=login_store)
    for issue in issues:
        print("Profile check failed –", issue)
    # Apple's system checks, including the DER profile, remain authoritative.
    return same_app and web and sandbox and (login_store or managed) and not issues


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("app", type=Path, nargs="?", default=Path(".build/Artery Blood.app"))
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--require-managed", action="store_true",
                      help="Require the managed browser passkey capability")
    mode.add_argument("--require-login-store", action="store_true",
                      help="Require the signed app identity for offline Data Protection samples")
    args = parser.parse_args()
    try:
        configured = inspect(args.app, login_store=args.require_login_store)
    except (OSError, ValueError, TypeError, AttributeError, KeyError, plistlib.InvalidFileException,
            subprocess.CalledProcessError):
        print("Cannot verify signature, app metadata or embedded profile.", file=sys.stderr)
        return 2
    if args.require_login_store:
        print("Login store identity", "configured" if configured else "unavailable")
        print("Signature check only. No Keychain items accessed.")
        return int(not configured)
    if not configured:
        print("Browser access needs a provisioned build. WebAuthn was not exercised.")
    else:
        print("Configuration present. Check OS authorization and test registration and sign-in separately.")
    return int(args.require_managed and not configured)


if __name__ == "__main__":
    sys.exit(main())
