"""Drive bookmark transfers only in a fresh, separately signed container."""
import http.server
import math
import statistics
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import threading


class Site(http.server.BaseHTTPRequestHandler):
    routes = []

    def do_GET(self):
        self.routes.append(self.path)
        title = {"/seed": "Original", "/visit": "Visit", "/one?a=1&b=2": "Replaced"}.get(self.path)
        if not title:
            self.send_error(404)
            return
        self.send_response(200)
        self.send_header("Content-Type", "text/html")
        self.end_headers()
        self.wfile.write(f"<title>{title}</title>".encode())

    def log_message(self, *args):
        pass


def check(app, port):
    ident = f"dev.artery.bloodhosttests.p{port}"
    container = Path.home() / "Library/Containers" / ident
    if container.exists() or container.is_symlink():
        raise RuntimeError("Test container exists")
    root = container / "Data/Library/Application Support/Artery"
    origin = f"http://127.0.0.1:{port}"
    fixtures = app / "Contents/Resources/Fixtures"
    fixtures.mkdir()
    source = fixtures / "Family.html"
    sample = f"""<!DOCTYPE NETSCAPE-Bookmark-file-1>
    <TITLE>Example</TITLE>
    <!-- <DT><A HREF="{origin}/comment">Hidden</A> -->
    <script>fetch('{origin}/unexpected'); const text = '<dt>'</script>
    <img src="{origin}/image">
    <DL><p>
    <DT><H3>Studio &amp; Work</H3>
    <DL><p>
        <DT><H3>Café</H3>
        <DL><p>
            <DT><A HREF="{origin}/one?a=1&amp;b=2#test" ICON_URI="{origin}/icon">Design &amp; &#x202e; type &lt;today&gt;</A>
            <DT><A HREF="{origin}/one?a=1&amp;b=2#test">Repeated</A>
            <DT><A HREF="https://example.test/two">Example "two"</A>
        </DL><p>
        <DT><A DATA-TEST="<dt>" HREF="https://example.test/three">Three</A>
        <DD>Details for three
        <DT><A HREF="https://example.test/four">Four</A>
        <DT><A HREF="https://example.test/five">Five</A>
    </DL><p>
    <DT><A HREF="{origin}/seed">Duplicate of Original</A>
    <DT><A HREF="https://example.test/six">Six</A>
    <DT><A HREF="file:///tmp/fixture">Unsupported</A>
    <DT><A HREF="https://name:example@example.test/">Userinfo</A>
    <DT><A HREF="javascript:void(0)">Script</A>
    <DT><A HREF="https://example.test:70000/">Invalid port</A>
    <DT><A HREF="about:blank">Blank</A>
    <DT><A HREF="/relative">Relative</A>
    <DT><A>Missing href</A>
    </DL><p>"""
    source.write_bytes(sample.encode())
    (fixtures / "Broken.html").write_bytes(b"<dl><dt><a href='https://test.invalid'>\x00</a>")
    (fixtures / "Over.html").write_text("<dl>" + "<dt><a>Skip</a>" * 20001 + "</dl>")
    (fixtures / "Deep.html").write_text("<dl>" + "<dt><h3>folder</h3><dl>" * 33 +
                                        "<dt><a href='https://deep.test'>deep</a>" + "</dl>" * 34)
    # A repeated long path is cheap in HTML but exceeds the on-disk saved-page budget.
    (fixtures / "Bulky.html").write_text("<dl><dt><h3>" + "f" * 1000 + "</h3><dl>" +
        "".join(f'<dt><a href="https://large.test/{i}">Bulky bookmark number {i}</a>' for i in range(10000)) +
        "</dl></dl>")
    (fixtures / "Large.html").write_text("<dl>" +
        "".join(f'<dt><a href="https://large.test/{i}">Site {i}</a>' for i in range(9997)) +
        "<dt><h3>Orchard</h3><dl>" +
        "".join(f'<dt><a href="https://large.test/{i}">Site {i}</a>' for i in range(9997, 10000)) +
        "</dl></dl>")
    subprocess.run(["plutil", "-replace", "CFBundleIdentifier", "-string", ident,
                    app / "Contents/Info.plist"], check=True)
    subprocess.run(["codesign", "--force", "--sign", "-", "--entitlements",
                    "native/Artery.entitlements", app], check=True)

    def run(scenario):
        result = subprocess.run([app / "Contents/MacOS/ArteryBlood", "--verify-store", scenario],
                                timeout=45, stderr=subprocess.PIPE, text=True)
        if result.returncode:
            print(result.stderr[-3800:], file=sys.stderr)
            print(Site.routes, file=sys.stderr)
            result.check_returncode()
        if scenario == "books-scale":
            rows = [list(map(int, line.split()[1:])) for line in result.stderr.splitlines()
                    if line.startswith("LibraryKey ")]
            assert [(i, n) for i, n, _ in rows] == [(i, n) for i in range(42) for n in range(8)]
            assert all(ns > 0 for _, _, ns in rows)
            if len(sys.argv) > 2:
                Path(sys.argv[2]).write_text(json.dumps(rows, indent=2) + "\n")
            print("Library first open ms", round(rows[0][2] / 1e6, 2))
            for label, values in [
                ("reopen from page", [ns for i, n, ns in rows if n == 0 and 0 < i < 21]),
                ("open from New Tab", [ns for i, n, ns in rows if n == 0 and i >= 21]),
                ("first character", [ns for _, n, ns in rows if n == 1]),
                ("query character", [ns for _, n, ns in rows if n]),
            ]:
                p95 = sorted(values)[math.ceil(len(values) * .95) - 1]
                print("Library", label, "ms median/p95/max",
                      *(round(v / 1e6, 2) for v in (statistics.median(values), p95, max(values))))
        for line in result.stderr.splitlines():
            if line.startswith(("PASS ", "Review ", "Scale ", "Waiting on ")):
                print(line, flush=True)
        assert f"PROFILE {root}\n" in result.stderr and root.resolve() == root and root.is_dir()
        main = root / "library-v1.json"
        assert main.read_bytes() == (root / "library-v1.json.recovery").read_bytes()
        return json.loads(main.read_bytes())

    saved = run("books")
    assert Site.routes == ["/seed", "/visit"], Site.routes
    assert source.read_bytes() == sample.encode()
    assert [r["url"] for r in saved["history"]] == [origin + "/seed", origin + "/visit"]
    assert len(saved["saved"]) == 7 and sum(r["imported"] for r in saved["saved"]) == 6
    print("PASS review made no requests for links, script, icon or image and left the original file intact")
    export = root / "Export.html"
    assert export.stat().st_mode & 0o777 == 0o600
    html = export.read_text()
    assert html.count("<DT><A HREF=") == 7 and "/visit" not in html and "<script" not in html
    assert "Studio &amp; Work" in html and "Café" in html and "Design &amp; type &lt;today&gt;" in html
    assert "a=1&amp;b=2#test" in html and "Example &quot;two&quot;" in html
    print("PASS private file mode, full escaped links and Unicode folder names without history")
    after = run("books-undo")
    assert Site.routes == ["/seed", "/visit", "/one?a=1&b=2"]
    assert [r["url"] for r in after["saved"]] == [origin + "/seed", origin + "/one?a=1&b=2#test"]
    assert not any(r["imported"] for r in after["saved"])
    assert export.read_text() == html
    print("PASS both disk copies agree after selective undo and the prior export stays intact")
    large = run("books-scale")
    assert len(large["saved"]) == 10000 and large["saved"][-1]["folder"] == "Orchard"
    assert (root / "Large.html").read_text().count("<DT><A HREF=") == 10000
    print("PASS 10,000 saved records in both profile files and the exported HTML")
    shutil.rmtree(root)


def new_server():
    for _ in range(32):
        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Site)
        path = Path.home() / "Library/Containers" / f"dev.artery.bloodhosttests.p{server.server_port}"
        if not path.exists() and not path.is_symlink():
            return server
        server.server_close()
    raise RuntimeError("Could not reserve a new fixture identifier")


with new_server() as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    with tempfile.TemporaryDirectory(dir=".build") as temp:
        app = Path(temp).resolve() / "Bookmark Test.app"
        subprocess.run(["ditto", Path(sys.argv[1]).resolve(), app], check=True)
        check(app, server.server_port)
    server.shutdown()
