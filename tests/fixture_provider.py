"""Build the same synthetic extension for detached and interactive tests."""
import json
from pathlib import Path
import zipfile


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
