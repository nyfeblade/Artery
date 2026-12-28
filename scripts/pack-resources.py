"""Losslessly repack DEFLATE streams in staged app resources before signing.

The original artwork stays in the source distribution. Leave chunk metadata
and filtered scanline bytes alone. This runs only on trusted build inputs.
"""
from pathlib import Path
import struct
import sys
import zlib


PNG = b"\x89PNG\r\n\x1a\n"


def png_stream(blob):
    pos = 8
    start = end = None
    blocks = []
    while pos < len(blob):
        length, kind = struct.unpack_from(">I4s", blob, pos)
        stop = pos + 8 + length
        expected, = struct.unpack_from(">I", blob, stop)
        if zlib.crc32(blob[pos + 4:stop]) != expected:
            raise ValueError("invalid resource checksum")
        if kind == b"IDAT":
            if start is None:
                start = pos
            elif end != pos:
                raise ValueError("noncontiguous DEFLATE stream")
            blocks.append(blob[pos + 8:stop])
            end = stop + 4
        pos = stop + 4
    return blob[:start], zlib.decompress(b"".join(blocks)), blob[end:]


def repack_png(blob):
    if not blob.startswith(PNG):
        return blob
    prefix, raw, suffix = png_stream(blob)
    compressed = zlib.compress(raw, 9)
    payload = b"IDAT" + compressed
    candidate = (prefix + struct.pack(">I", len(compressed)) + payload
                 + struct.pack(">I", zlib.crc32(payload)) + suffix)
    if len(candidate) >= len(blob):
        return blob
    if png_stream(candidate) != (prefix, raw, suffix):
        raise ValueError("resource changed during compression")
    return candidate


def repack_icon(icon):
    if icon[:4] != b"icns" or int.from_bytes(icon[4:8], "big") != len(icon):
        raise ValueError("invalid icon container")
    pos = 8
    entries = []
    while pos < len(icon):
        kind, size = struct.unpack_from(">4sI", icon, pos)
        if size < 8 or pos + size > len(icon):
            raise ValueError("invalid icon entry")
        if kind == b"TOC ":
            return icon  # An indexed container would need updated offsets.
        body = repack_png(icon[pos + 8:pos + size])
        entries.append(struct.pack(">4sI", kind, len(body) + 8) + body)
        pos += size
    data = b"".join(entries)
    return struct.pack(">4sI", b"icns", len(data) + 8) + data


def pack(resources):
    if resources.name != "Resources" or resources.parent.name != "Contents":
        raise ValueError("expected a staged app bundle")
    saved = 0
    files = [resources / "Artery.icns", *sorted((resources / "Art").rglob("*.png"))]
    for path in files:
        before = path.read_bytes()
        after = repack_icon(before) if path.suffix == ".icns" else repack_png(before)
        if len(after) < len(before):
            path.write_bytes(after)
            saved += len(before) - len(after)
    print(f"PASS lossless resource packing checked {len(files)} files and saved {saved} expanded bytes")


if __name__ == "__main__":
    pack(Path(sys.argv[1]))
