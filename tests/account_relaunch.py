"""Explicit live opt-in. Only the sandbox test app can run this check."""
from pathlib import Path
import secrets
import subprocess
import sys
import uuid


def main():
    app = Path(sys.argv[1]).resolve(strict=True)
    if app.parts[-4:] != ("ArteryLoginCheck.app", "Contents", "MacOS", "ArteryLoginCheck"):
        raise SystemExit("Expected the detached login test app")
    run = str(uuid.uuid4()).upper()
    # Only the temporary test Keychain unlock key travels over stdin.
    # The website credentials are never known to the launcher.
    unlock = secrets.token_hex(32).encode("ascii")

    def launch(phase):
        subprocess.run([app, "--account-relaunch", phase, run], input=unlock,
                       timeout=220, check=True)

    try:
        launch("register")
        print("PASS registration process exited before login", flush=True)
        launch("login")
    finally:
        launch("cleanup")


if __name__ == "__main__":
    main()
