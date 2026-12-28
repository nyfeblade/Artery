"""Synthetic passkey profile comparisons. No keychain or real signing identity."""
from contextlib import redirect_stdout
from copy import deepcopy
from datetime import datetime, timedelta
import importlib.util
import io
from pathlib import Path
import plistlib
from subprocess import CompletedProcess
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "passkeys", Path(__file__).resolve().parents[1] / "scripts/check-passkeys.py")
check = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check)


class PasskeyProfileTests(unittest.TestCase):
    def setUp(self):
        self.now = datetime(2026, 1, 15)
        self.team = "TESTTEAM12"
        self.leaf = b"fixture certificate"
        self.grants = {
            check.APP_ID: "PREFIX1234." + check.BUNDLE,
            check.TEAM_ID: self.team, check.CAPABILITY: True,
        }
        self.profile = {
            "Entitlements": dict(self.grants), "ApplicationIdentifierPrefix": ["PREFIX1234"],
            "TeamIdentifier": [self.team], "Platform": ["OSX"], "DeveloperCertificates": [self.leaf],
            "CreationDate": self.now - timedelta(days=1), "ExpirationDate": self.now + timedelta(days=1),
        }

    def issues(self, profile):
        return check.profile_issues(profile, check.BUNDLE, self.grants, self.team, self.leaf, self.now)

    def test_matching_profile_with_distinct_app_prefix(self):
        self.assertEqual(self.issues(self.profile), [])

    def test_rejects_missing_or_mismatched_claims(self):
        for field, value in [
            ("Entitlements", None), ("ApplicationIdentifierPrefix", ["OTHER"]),
            ("ApplicationIdentifierPrefix", "PREFIX1234"), ("TeamIdentifier", ["OTHER"]),
            ("Platform", ["iOS"]), ("DeveloperCertificates", [b"other"]),
            ("DeveloperCertificates", []), ("CreationDate", self.now + timedelta(hours=1)),
            ("ExpirationDate", self.now), ("CreationDate", ""), ("ExpirationDate", None),
        ]:
            with self.subTest(field=field, value=value):
                profile = deepcopy(self.profile)
                profile[field] = value
                self.assertTrue(self.issues(profile))
                del profile[field]
                self.assertTrue(self.issues(profile))

    def test_no_wildcards_or_entitlement_coercion(self):
        for key, value in [(check.APP_ID, "PREFIX1234.*"), (check.APP_ID, "PREFIX1234.other.app"),
                           (check.TEAM_ID, "OTHER"), (check.CAPABILITY, 1), (check.CAPABILITY, False)]:
            with self.subTest(key=key, value=value):
                profile = deepcopy(self.profile)
                profile["Entitlements"][key] = value
                self.assertTrue(self.issues(profile))
                del profile["Entitlements"][key]
                self.assertTrue(self.issues(profile))

    def test_profile_cannot_authorize_mismatched_signed_identifiers(self):
        for key in (check.APP_ID, check.TEAM_ID):
            with self.subTest(key=key), patch.dict(self.grants, {key: "other"}):
                self.assertTrue(self.issues(self.profile))

    def test_rejects_unreadable_profile_and_symbolic_link(self):
        with tempfile.TemporaryDirectory() as folder, patch.object(check.subprocess, "run") as run:
            source = Path(folder) / "fixture"
            source.write_bytes(b"test")
            link = source.with_suffix(".link")
            link.symlink_to(source)
            with self.assertRaises(ValueError):
                check.read_profile(link)
            run.assert_not_called()
            run.return_value = CompletedProcess([], 0, stdout=b"invalid")
            with self.assertRaises(plistlib.InvalidFileException):
                check.read_profile(source)

    def test_app_and_profile_are_checked_independently(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            contents = root / "Contents"
            contents.mkdir()
            (contents / "embedded.provisionprofile").touch()
            info = {"CFBundleIdentifier": check.BUNDLE, "CFBundleShortVersionString": "fixture",
                    "CFBundleURLTypes": [{"CFBundleURLSchemes": ["http", "https"]}]}
            (contents / "Info.plist").write_bytes(plistlib.dumps(info))
            stderr = f"Identifier={check.BUNDLE}\nTeamIdentifier={self.team}\n".encode()
            self.profile.update(CreationDate=datetime(2000, 1, 1), ExpirationDate=datetime(2099, 1, 1))
            grants = {**self.grants, check.SANDBOX: True, check.CLIENT: True}
            with (patch.object(check, "signing_certificate", return_value=self.leaf),
                  patch.object(check, "read_profile", return_value=self.profile),
                  patch.object(check.subprocess, "run") as run, redirect_stdout(io.StringIO())):
                for missing in (None, check.SANDBOX, check.CLIENT, check.CAPABILITY, check.APP_ID, check.TEAM_ID):
                    with self.subTest(missing=missing):
                        claims = {k: v for k, v in grants.items() if k != missing}
                        run.return_value = CompletedProcess([], 0, stdout=plistlib.dumps(claims), stderr=stderr)
                        self.assertEqual(check.inspect(root), missing is None)
                run.return_value = CompletedProcess([], 0, stdout=plistlib.dumps(grants),
                                                    stderr=stderr + b"Signature=adhoc\n")
                self.assertFalse(check.inspect(root))


if __name__ == "__main__":
    unittest.main()
