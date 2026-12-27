"""Local HTTP fixtures for the Blood host. Bind only to loopback."""
import http.server
import json
import math
import re
import statistics
import tempfile
import time
import subprocess
import sys
import threading
from pathlib import Path


class Pages(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        snippets = {
            "/one": "<script>document.title='Field Notes '+(6*7)</script>",
            "/two": "<title>Café — 東京</title>",
            "/three": "<title>Paper</title>",
        }
        if re.fullmatch(r"/live/[1-9]\d{0,2}", self.path):
            snippets[self.path] = """
                <textarea></textarea><script>
                const id = location.pathname.split('/').pop()
                const input = document.querySelector('textarea')
                input.value = 'Draft ' + id
                input.dataset.marker = 'Page ' + id
                let left = false
                function showed() {
                  if (document.hidden) { left = true; return }
                  requestAnimationFrame(() => requestAnimationFrame(() => {
                    if (input.isConnected && input.value === 'Draft ' + id &&
                        input.dataset.marker === 'Page ' + id) {
                      document.title = (left ? 'Restored ' : 'Draft ') + id
                    }
                  }))
                }
                document.addEventListener('visibilitychange', showed)
                showed()
                </script>"""
        if self.path not in snippets:
            self.send_error(404)
            return
        body = ("<!doctype html><meta charset=utf-8><meta name=theme-color content=#13141b>"
                + snippets[self.path] + "<body style='background:#13141b;color:white'>"
                + "<h1>Test page</h1><input name=note>").encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


with http.server.ThreadingHTTPServer(("127.0.0.1", 0), Pages) as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    args = [Path(sys.argv[1]).resolve(), "--verify", str(server.server_port)]
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 0
    if not count:
        subprocess.run(args, timeout=40, check=True)
    else:
        assert count in (2, 10, 100)
        deadline = time.monotonic() + 150
        with tempfile.TemporaryFile(mode="w+t") as log:
            process = subprocess.Popen(args + [str(count)], stderr=log)
            try:
                while process.poll() is None:
                    level = subprocess.check_output(
                        ["sysctl", "-n", "kern.memorystatus_vm_pressure_level"], text=True
                    )
                    if level.strip() != "1" or time.monotonic() > deadline:
                        raise RuntimeError("Live test stopped for memory pressure or timeout")
                    time.sleep(0.25)
            finally:
                if process.poll() is None:
                    process.kill()
                    process.wait()
                log.seek(0)
                lines = log.readlines()
                for line in lines:
                    if not line.startswith("TIMING "):
                        print(line.rstrip())
            assert process.returncode == 0
        records = [list(map(int, row.split()[1:])) for row in lines if row.startswith("TIMING ")]
        assert sorted(r[0] for r in records) == list(range(1, count + 1))
        result = {"order": [r[0] for r in records]}
        for index, name in enumerate(["selectionMs", "throughPageTitleMs"], 1):
            values = [row[index] / 1e6 for row in records]
            result[name] = values
            pct = sorted(values)[math.ceil(count * 0.95) - 1]
            print(name, "median/p95/max", *(round(v, 2) for v in (statistics.median(values), pct, max(values))))
        if len(sys.argv) > 3:
            Path(sys.argv[3]).write_text(json.dumps(result, indent=2) + "\n")
    server.shutdown()
