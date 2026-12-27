"""Run the same local, loopback-only ⌘K workload in two optimized test apps."""
from math import ceil, isfinite
from pathlib import Path
from statistics import median
from tempfile import mkdtemp
import argparse
import json
import os
import plistlib
import shutil
import subprocess
import sys


def prepare(bundle, directory):
    with (bundle / "Contents/Info.plist").open("rb") as info:
        app = plistlib.load(info)
    if app["CFBundleIdentifier"] != "dev.artery.browser.tests":
        raise ValueError("Expected an Artery test bundle")
    (directory / ".build").mkdir(parents=True)
    subprocess.run(["ditto", bundle, directory / ".build/ArteryTests.app"], check=True)
    return app["CFBundleShortVersionString"]


def sample(root, name, index):
    directory = root / name
    output = directory / ".build/commands.json"
    output.unlink(missing_ok=True)
    environment = {k: v for k, v in os.environ.items() if not k.startswith("ARTERY_")}
    environment.pop("BLOOD_UI_METAL_TRACE", None)
    environment["ARTERY_COMMANDS"] = "1"
    label = f"{name}{index}"
    log = root / f"{label}.log"
    with log.open("w") as stream:
        run = subprocess.run([sys.executable, Path(__file__).resolve().with_name("web.py")],
                             cwd=directory, env=environment, stdout=stream,
                             stderr=subprocess.STDOUT)
    if run.returncode:
        raise SystemExit(f"{label} failed. See {log}")
    row = json.loads(output.read_text())
    if row["tabs"] != 101 or len(row["openMs"]) != 25 or len(row["keyMs"]) != 175:
        raise ValueError(f"Unexpected workload in {label}")
    values = [row["firstOpenMs"], *row["openMs"], *row["keyMs"]]
    if not all(isfinite(value) and value > 0 for value in values):
        raise ValueError(f"Invalid sample in {label}")
    shutil.copyfile(output, root / f"{label}.json")
    print(label, next(line for line in log.read_text().splitlines() if line.startswith("100+")),
          flush=True)
    return row


def report(name, rows):
    print(name, "median / p95 / worst in ms")
    for key in ("firstOpenMs", "openMs", "keyMs"):
        values = sorted(v for row in rows for v in
                        ([row[key]] if key == "firstOpenMs" else row[key]))
        high = values[ceil(0.95 * len(values)) - 1]
        print(f"  {key} ({len(values)}) {median(values):.2f} / {high:.2f} / {values[-1]:.2f}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("previous", type=Path)
    parser.add_argument("current", type=Path)
    args = parser.parse_args()
    build = Path(__file__).resolve().parents[1] / ".build"
    build.mkdir(exist_ok=True)
    root = Path(mkdtemp(prefix="compare-commands-", dir=build))
    print("Working directory", root, flush=True)
    samples = {"previous": [], "current": []}
    for name, bundle in vars(args).items():
        print(name, prepare(bundle, root / name), flush=True)
    for name in ("previous", "current", "current", "previous", "previous", "current"):
        samples[name].append(sample(root, name, 1 + len(samples[name])))
    for name, runs in samples.items():
        report(name, runs)
