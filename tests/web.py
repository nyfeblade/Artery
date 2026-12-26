"""Launch the actual app against a disposable, loopback-only website."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import os
import subprocess
from threading import Thread


class Fixture(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/download':
            body = b'Artery test file'
            self.send_response(200)
            self.send_header('Content-Type', 'application/octet-stream')
            self.send_header('Content-Disposition', 'attachment; filename="artery-test.txt"')
            self.send_header('Content-Length', str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        title = 'Page Two' if self.path.startswith('/second') else 'Page One'
        if self.path.startswith('/page/'):
            title = "Fixture " + str(int(self.path.split('/')[-1]))
        body = f'''<!doctype html><meta charset="utf-8"><title>{title}</title>
        <style>body{{font:24px system-ui;padding:8%;color:#323940}}</style>
        <h1>{title}</h1><a href="/second">Next page</a>'''.encode()
        if self.path.startswith('/live/'):
            number = int(self.path.split('/')[-1])
            body = f"""<!doctype html><meta charset="utf-8"><title>Workspace {number}</title>
            <style>body{{font:16px system-ui;padding:5%;color:#323940}} textarea{{display:block;width:80%}}
            article{{display:grid;grid-template-columns:repeat(3,1fr);gap:1em}} section{{padding:1em;background:#edf2f6}}</style>
            <h1>Workspace {number}</h1><textarea></textarea><output></output><article></article>
            <script>
            const editor = document.querySelector('textarea');
            editor.oninput = () => document.querySelector('output').textContent = editor.value;
            const list = document.querySelector('article');
            for (let row = 0; row < 160; row++) {{
                const card = document.createElement('section');
                card.innerHTML = '<strong>Document ' + row + '</strong><p>Page {number} · revised today</p>';
                list.appendChild(card);
            }}
            </script>""".encode()
        self.send_response(200)
        self.send_header('Content-Type', 'text/html')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


with ThreadingHTTPServer(('127.0.0.1', 0), Fixture) as server:
    Thread(target=server.serve_forever, daemon=True).start()
    url = f'http://127.0.0.1:{server.server_port}/'
    subprocess.run(['.build/ArteryTests.app/Contents/MacOS/Artery'],
                   env=dict(os.environ, ARTERY_TEST=url), check=True, timeout=120)
    server.shutdown()
