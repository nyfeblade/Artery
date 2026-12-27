"""Read only the pinned provider samples supplied locally for offline checks."""
from hashlib import sha256
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile


BROWSERS = {
    "chrome": "cc2b928a0eb132266b60f495a672e3f3e46b5900b0033ce13546beb49004c28d",
    "firefox": "fc4700f25796fbb08f93a64e2ed6a307453f60970e83d9de3d7a0f5242192d2b",
}
ONEPASSWORD_FIREFOX = "a080d672b921509edcfa99320dc7607125d73d2c03c8ed627295f29df28d498d"
DASHLANE_FIREFOX = "cbd352fa9b4cbac002ff13e35694f3c689e49d6f0f0c74b19f12c06d2daae857"
PROTON_FIREFOX = "7fa431629d8ca37227179f692ec9f9208943ae1eace29ca90f1075d8f0aeb409"
FIREFOX_SAMPLES = {
    "--proton": ("Proton", "Proton Pass Firefox MV3", PROTON_FIREFOX),
    "--dashlane": ("Dashlane", "Dashlane Firefox MV2", DASHLANE_FIREFOX),
    "--1password": ("OnePassword", "1Password Firefox MV2", ONEPASSWORD_FIREFOX),
}
DESKTOP = "0c0aa5435fdf15431bf1c9ec1b865b66592563ff6c9fb6ac72a5e7b63f9fe8d9"
PLUGINS = "Bitwarden.app/Contents/PlugIns/"
WEB = PLUGINS + "safari.appex/Contents/Resources/"


def checked(path, expected):
    data = Path(path).read_bytes()
    if sha256(data).hexdigest() != expected:
        raise RuntimeError(f"Unrecognized provider ZIP {Path(path).name}")
    return data


def sample_zip(folder, name):
    return checked(Path(folder) / f"oss-dist-{name}-2026.11.2.zip", BROWSERS[name])


def safari_resources(desktop, target):
    # Keep just the extension metadata and actual web assets. The startup
    # harness reads ZIPs. The Blood import test needs the original layout.
    metadata = {PLUGINS + name + ".appex/Contents/Info.plist"
                for name in ("autofill-extension", "safari")}
    with ZipFile(BytesIO(checked(desktop, DESKTOP))) as src:
        if target.suffix == ".zip":
            with ZipFile(target, "w") as archive:
                for item in src.infolist():
                    if item.filename.startswith(WEB) and not item.is_dir():
                        archive.writestr(item.filename[len(WEB):], src.read(item))
        else:
            for item in src.infolist():
                name = item.filename
                if not item.is_dir() and (name in metadata or name.startswith(WEB)):
                    path = target / name[len("Bitwarden.app/"):]
                    path.parent.mkdir(parents=True, exist_ok=True)
                    path.write_bytes(src.read(item))
