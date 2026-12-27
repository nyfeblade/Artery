"""Optional display timings for an isolated window with 100 loopback pages."""
from pathlib import Path
import math
import shutil
import sys


# Eight bits encode 1-100 and a focus flag. The other eight check the read.
# Change the flag only when the page responds after leaving the screen.
MARKER = """<script>
(() => {
    const stripe = document.createElement("div")
    stripe.style.cssText = "position:fixed;top:25%;left:48%;width:48%;height:50%;pointer-events:none"
    document.body.appendChild(stripe)
    function paint(code) {
        const bits = code | ((code ^ 255) << 8)
        const colors = ["#f0f", "#f0f"]
        for (let j = 0; j < 16; j++) colors.push((bits >> j) & 1 ? "#00f" : "#ff0")
        colors.push("#0ff", "#0ff")
        stripe.style.background = "linear-gradient(" +
            colors.map((c,j) => c + " " + j*5 + "% " + (j*5+5) + "%").join(",") + ")"
    }
    const page = Number(location.pathname.split("/").pop())
    paint(page)
    let leftPage = false
    document.addEventListener("visibilitychange", () => { if (document.hidden) leftPage = true })
    window.addEventListener("focus", () => { if (leftPage && !document.hidden) paint(page | 128) })
})()
</script>"""


# The optional reference stripe is drawn in the same Blood scene as the
# address label. It encodes the /live/ page number from the browser URL,
# independently of the page marker. Bit 7 means a panel still covers it.
TOOLBAR = """
        let parts = s.url.split("/live/")
        let number = if parts.len() == 2 { std.num.parse_u64(parts[1]) ?? 0 } else { 0u64 }
        let code = number | (if s.palette.panel is .Closed { 0u64 } else { 128u64 })
        v.row("testAddressStripe",ui.Box { w:.Fixed(200.0),h:.Fixed(20.0) }) { mut v =>
            for bit in 0..20 {
                let ink = if bit < 2 { ui.Color.srgb(255,0,255,1.0) }
                    else if bit >= 18 { ui.Color.srgb(0,255,255,1.0) }
                    else if (((code >> ((bit-2)%8)) & 1) != 0) == (bit < 10) { ui.Color.srgb(0,0,255,1.0) }
                    else { ui.Color.srgb(255,255,0,1.0) }
                let cell = v.style(ui.Style { bg:.Some(ink) })
                v.row_ix(bit+1,ui.Box { w:.Fixed(10.0),h:.Fill,style:cell }) { mut v =>
                    v.spacer("dot",.Fixed(1.0),.Fixed(1.0))
                }
            }
        }"""


def validate(args):
    if (not __debug__ or len(args) < 2 or args[0] not in ("keys:100", "palette-icons:100")
            or args[1].startswith("-") or not args[1].endswith(".json")
            or {"--detach", "--saver"}.issubset(args[2:])
            or set(args[2:]) - {"--detach", "--burst", "--settle", "--saver", "--toolbar"}):
        raise SystemExit("Use scripts/blood-host.sh --test-frames keys:100 output.json [--toolbar] [--detach | --saver] [--burst] [--settle]")


def stage(root, options):
    # Instrument only the transient build. The app being distributed contains
    # neither the observer nor the ScreenCaptureKit link.
    root = root.resolve()
    assert root.parents[2] == Path(".build").resolve() and root.parent.name == "src"
    assert root.parents[1].name.startswith("blood-host.") and root.name == "app"

    def patch(name, unique, replacement):
        file = root / (name + ".blood")
        source = file.read_text()
        if source.count(unique) != 1:
            raise RuntimeError(f"Missing unique fixture hook in {name}")
        file.write_text(source.replace(unique, replacement))

    shutil.copyfile(Path(__file__).with_name("window_marker.m"), root / "window_marker.m")
    patch("package", "symbols: [", 'symbols: [\n            "artery_watch_marker"')
    patch("package", "macos: Link { libs:", 'macos: Link { c_sources: ["window_marker.m"], c_flags: ["-fobjc-arc"], libs:')
    patch("package", 'frameworks: ["AppKit"', 'frameworks: ["ScreenCaptureKit","CoreVideo","CoreMedia","AppKit"')
    if "--toolbar" in options:
        hook = "        location_strip(mut v,s)\n        device_indicator(mut v,s)\n    }\n}"
        patch("core/top_bar", hook, hook.replace("\n        device_indicator", TOOLBAR + "\n        device_indicator"))
        patch("package", 'c_flags: ["-fobjc-arc"]', 'c_flags: ["-fobjc-arc","-DARTERY_TOOLBAR"]')
    patch("cocoa", "extern service Apple {", 'extern service Apple {\n    fn watch_marker(number:u64) = "artery_watch_marker"')
    patch("shortcut_checks", "        t.loaded += 1", """        t.loaded += 1
        if t.loaded == 1 { Apple.watch_marker(Apple.window_number(b.window)) }
        if t.loaded == t.live {
            let kept = b.warm.rows.len()
            std.sys.Stdio.eprintln("KEPT $kept")
        }""")
    patch("shortcut_checks", "        let begin = t.start_wall", """        let begin = t.start_wall
        let stamp = t.began
        std.sys.Stdio.eprintln("JUMP $id $stamp")""")
    if "--detach" in options:
        patch("panes", "warm_limit(Apple.memory_bytes(info),pixels,Apple.low_power(info))",
              "warm_limit(Apple.memory_bytes(info),pixels,Apple.low_power(info)) * 0")
    # Wait only after the normal measurement ends. Otherwise the next palette
    # can cover the marker before the first frame reaches the window server.
    delay = 0 if "--burst" in options else 50000000
    patch("main", "                    if !exiting && Apple.count(sys.links) != 0 {",
          """                    if trial.live != 0 && trial.stage == 7 { wait = wait_until(wait,now,trial.began) }
                    if !exiting && Apple.count(sys.links) != 0 {""")
    patch("shortcut_checks", "    if t.stage == 5 {", """    if t.stage == 7 {
        if Apple.clock(8) < t.began { return false }
        if t.passed { return true }
        t.stage = 2
    }
    if t.stage == 5 {""")
    patch("shortcut_checks", "            return true\n        }\n        t.stage = 2\n    }\n    t.ticks = 0",
          """        }
        t.stage = 7
        t.began = Apple.clock(8) + (if t.passed { 100000000u64 } else { DELAYu64 })
    }
    t.ticks = 0""".replace("DELAY", str(delay)))


def analyze(lines, order, options):
    def rows(tag):
        return [tuple(map(int, row.split()[1:])) for row in lines if row.startswith(tag + " ")]

    assert rows("MONITOR") == [(0,)] and not rows("STOPPED")
    jumps, pixels = rows("JUMP"), rows("PIXEL")
    samples = [p[:3] for p in pixels]
    assert len(order) == len(set(order)) == 100 and [i for i, _ in jumps] == order
    assert all(a[1] < b[1] for a, b in zip(jumps, jumps[1:]))
    assert samples and all(0 < at <= received for at, received, _ in samples)
    assert all(a[0] <= b[0] for a, b in zip(samples, samples[1:]))
    kept, = rows("KEPT")
    assert len(kept) == 1 and 0 <= kept[0] < 100
    if "--detach" in options or "--saver" in options:
        assert not kept[0]
    result = dict(kept=kept[0], burst="--burst" in options, detached="--detach" in options,
                  sampleCount=len(samples), firstMs=[], updatedMs=[], darkBefore=[], lightBefore=[],
                  unknownBefore=[], previousBefore=[], afterNextShortcut=[])
    # Each tab appears only once in the measured sequence. A frame may arrive
    # after the next command starts. Record that overlap instead of dropping it.
    for n, (tab, begin) in enumerate(jumps):
        end = jumps[n+1][1] if n+1 < len(jumps) else samples[-1][0]+1
        prior = order[n-1] if n else 100
        first = updated = None
        before = []
        for at, _, word in samples:
            if at < begin:
                continue
            if at >= end+50_000_000:
                break
            if word in (tab, tab+128):
                if first is None:
                    first = at
                if word == tab+128:
                    updated = at
                    break
            elif word > 0 and word & 127 != prior:
                break
            elif first is None and at < end:
                before.append(word)
        result["firstMs"].append(None if first is None else (first-begin)/1e6)
        result["updatedMs"].append(None if updated is None else (updated-begin)/1e6)
        result["afterNextShortcut"].append(None if first is None else first >= end)
        result["darkBefore"].append(before.count(-2))
        result["lightBefore"].append(before.count(-1))
        result["unknownBefore"].append(before.count(0))
        result["previousBefore"].append(sum(w > 0 for w in before))
    for key in ("firstMs", "updatedMs"):
        durations = sorted(t for t in result[key] if t is not None)
        assert durations, "No valid marker observations"
        print(key, "observed", len(durations), "of", len(order), "p95 among observations",
              round(durations[math.ceil(.95*len(durations))-1], 2),
              "over 50 ms", sum(t > 50 for t in durations))
    if "--toolbar" in options:
        result["toolbar"] = compare_frames(jumps, pixels)
    return result


def compare_frames(jumps, pixels):
    paired, toolbar, mismatch, covered, unreadable = [], [], [], [], []
    timeline = []
    for n, (tab, begin) in enumerate(jumps):
        end = jumps[n+1][1] if n+1 < len(jumps) else pixels[-1][0] + 1
        both = bar = None
        errors = panels = unknown = 0
        frames = []
        for at, _, word, address in pixels:
            if not begin <= at < end:
                continue
            frames.append([(at-begin)/1e6, word, address])
            if address > 127:
                panels += 1
                continue
            if address == tab and bar is None:
                bar = (at-begin)/1e6
            if word <= 0 or address == 0:
                unknown += 1
            elif word & 127 != address:
                errors += 1
            elif address == tab and both is None:
                both = (at-begin)/1e6
        toolbar.append(bar)
        paired.append(both)
        mismatch.append(errors)
        covered.append(panels)
        unreadable.append(unknown)
        timeline.append(frames)
    print("Matched toolbar and page", len(paired)-paired.count(None), "of", len(jumps),
          "before next switch, mismatched frames", sum(mismatch), "covered", sum(covered),
          "unreadable", sum(unreadable))
    assert any(t is not None for t in paired), "No paired markers observed"
    return dict(addressMs=toolbar, pairedMs=paired, mismatch=mismatch, covered=covered,
                unreadable=unreadable, frames=timeline)


if __name__ == "__main__":
    if sys.argv[1:2] != ["--stage"] or len(sys.argv) < 3:
        raise SystemExit("Run scripts/blood-host.sh --test-frames instead")
    validate(sys.argv[3:])
    stage(Path(sys.argv[2]), sys.argv[5:])
