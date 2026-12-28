"""Rebuild Artery's read-only NFC tables from a local Unicode 18 UCD directory.

See https://www.unicode.org/Public/18.0.0/ucd/ and licenses/Unicode.txt.
The compiler and the shipped app need neither Python nor network access
for normalization. Pass --verify to check the table and run NormalizationTest.txt with Blood.
"""
import argparse
import hashlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TABLE = ROOT / "core/unicode_data.blood"
HASHES = {
    "UnicodeData.txt": "0736451de439ae7baf1425136617da495e09ee5afbe6e394374db7009ea08950",
    "DerivedNormalizationProps.txt": "98ac7f67d985fe781e317f6182e885e94cabb0c314769e6dd73e48b226931ccd",
    "NormalizationTest.txt": "25a50d816764b04abfb4a646d3eb2b2a803284c3873d9a06757b94fe4513dde3",
}


def lines(directory, filename):
    data = (directory / filename).read_bytes()
    if hashlib.sha256(data).hexdigest() != HASHES[filename]:
        raise ValueError(f"Unexpected Unicode 18.0.0 input: {filename}")
    for line in data.decode("utf-8").splitlines():
        row = line.partition("#")[0].strip()
        if row:
            yield [field.strip() for field in row.split(";")]


def array(name, values, kind="u64", width=6):
    literals = [hex(n) if kind == "u64" else str(n) for n in values]
    text = ",\n".join("    " + ",".join(literals[i:i + width]) for i in range(0, len(values), width))
    return f"const {name}: [{kind}; {len(values)}] = [\n{text}\n]\n"


def generate(directory):
    canonical = {}
    classes = {}
    for row in lines(directory, "UnicodeData.txt"):
        cp = int(row[0], 16)
        if int(row[3]):
            classes[cp] = int(row[3])
        # Hangul syllables are handled arithmetically. Ignore compatibility mappings.
        if row[5] and not row[5].startswith("<"):
            canonical[cp] = [int(v, 16) for v in row[5].split()]

    excluded = set()
    slow = set(classes)
    for row in lines(directory, "DerivedNormalizationProps.txt"):
        bounds = row[0].split("..")
        if row[1] == "Full_Composition_Exclusion":
            excluded.update(range(int(bounds[0], 16), int(bounds[-1], 16) + 1))
        if row[1] == "NFC_QC" and row[2] in ("M", "N"):
            slow.update(range(int(bounds[0], 16), int(bounds[-1], 16) + 1))

    # Pack each record as a key followed by its payload. A scalar takes 21 bits.
    expand = []
    combine = []
    for cp, parts in sorted(canonical.items()):
        assert len(parts) in (1, 2)
        pair = (parts[0] << 21) | (parts[1] if len(parts) == 2 else 0)
        expand.append((cp << 42) | pair)
        if cp not in excluded:
            assert len(parts) == 2
            combine.append((pair << 21) | cp)
    ranks = [(cp << 8) | rank for cp, rank in sorted(classes.items())]
    assert min(slow) == 0x300
    pages = [0] * (max(slow) // 256 + 1)
    masks = [0] * 4
    for cp in sorted(slow):
        page = cp >> 8
        if not pages[page]:
            pages[page] = len(masks) // 4
            masks.extend([0] * 4)
        masks[pages[page] * 4 + (cp >> 6 & 3)] |= 1 << (cp & 63)
    assert max(pages) < 256
    return "\n".join([
        "namespace artery\n",
        "// Unicode 18.0.0, © 2026 Unicode, Inc. See licenses/Unicode.txt.\n"
        "// Generated with scripts/unicode_tables.py. Do not edit by hand.",
        array("NFC_PAGES", pages, "u8", 32),
        array("NFC_BITS", masks),
        array("NFC_RANK", ranks),
        array("NFC_EXPAND", expand),
        array("NFC_COMBINE", sorted(combine)),
    ])


def conformance(directory):
    import shutil
    import subprocess
    import tempfile

    part = None
    vectors = []
    listed = set()
    for fields in lines(directory, "NormalizationTest.txt"):
        if fields[0].startswith("@"):
            part = fields[0]
            continue
        values = ["".join(chr(int(cp, 16)) for cp in field.split()) for field in fields[:5]]
        if part == "@Part1":
            listed.add(ord(values[0]))
        vectors.append("\t".join(values))
    source = "\n".join(["".join(map(chr, sorted(listed))), *vectors])
    (ROOT / ".build").mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=ROOT / ".build", prefix="nfc.") as name:
        root = Path(name)
        for module in ("unicode_data", "unicode_nfc", "search_text"):
            shutil.copyfile(ROOT / "core" / (module + ".blood"), root / (module + ".blood"))
        shutil.copyfile(ROOT / "tests/normalization.blood.in", root / "main.blood")
        (root / "package.blood").write_text('Package { name:"artery", version:"0.1.0" }\n')
        subprocess.run(["blood", "build", "artery.main", "--release", "-o", "check"], cwd=root, check=True)
        subprocess.run([root / "check"], cwd=root, input=source.encode("utf-8"), check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ucd", type=Path)
    parser.add_argument("--verify", action="store_true")
    args = parser.parse_args()
    content = generate(args.ucd)
    if args.verify:
        if TABLE.read_bytes() != content.encode("utf-8"):
            raise SystemExit("NFC table does not match Unicode 18.0.0 inputs")
        print("PASS generated NFC data matches Unicode 18.0.0", flush=True)
        conformance(args.ucd)
    else:
        TABLE.write_bytes(content.encode("utf-8"))
