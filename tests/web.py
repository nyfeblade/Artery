"""Launch the actual app against a disposable, loopback-only website."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import os
import time
import subprocess
from threading import Thread
from pathlib import Path
from zipfile import ZipFile
from shutil import copyfile


class Fixture(BaseHTTPRequestHandler):
    def handle_one_request(self):
        # Closing a private view can reset a speculative connection before
        # it sends a request. Keep failures on actual requests visible.
        self.raw_requestline = b''
        try:
            super().handle_one_request()
        except ConnectionResetError:
            if self.raw_requestline:
                raise
            self.close_connection = True

    def do_POST(self):
        if (self.path == '/upload' and self.headers.get('Content-Length') == '3'
                and self.rfile.read(3) == b'Two'):
            self.send_response(204)
        else:
            self.send_response(400)
        self.end_headers()

    def do_GET(self):
        if self.path in ('/auth/instant', '/auth/finish'):
            self.send_response(302)
            self.send_header('Location', 'artery-fixture://done/return?choice=2&state=sample#result')
            self.end_headers()
            return
        if self.path == '/away':
            self.send_response(302)
            self.send_header('Location', f'http://localhost:{self.server.server_port}/signin')
            self.end_headers()
            return
        if self.path in ('/slow', '/broken', '/unknown', '/late'):
            self.send_response(200)
            self.send_header('Content-Type', 'application/octet-stream')
            self.send_header('Content-Disposition', 'attachment; filename="fixture.bin"')
            chunks = 8 if self.path == '/late' else 128
            if self.path != '/unknown':
                self.send_header('Content-Length', str(chunks * 65536))
            self.end_headers()
            try:
                for i in range(chunks):
                    self.wfile.write(b'a' * 65536)
                    self.wfile.flush()
                    if self.path == '/broken':
                        break
                    time.sleep(0.08)
            except (BrokenPipeError, ConnectionResetError):
                pass
            return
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
            title = "Fixture " + str(int(self.path.partition('?')[0].split('/')[-1]))
        body = f'''<!doctype html><meta charset="utf-8"><title>{title}</title>
        <style>body{{font:24px system-ui;padding:8%;color:#323940}}</style>
        <h1>{title}</h1><a href="/second">Next page</a>'''.encode()
        if self.path.startswith('/toolbar/'):
            body = Path('tests/toolbar.html').read_bytes()
        if self.path.startswith('/auth/'):
            body = Path('tests/app-login.html').read_bytes()
        if self.path == '/storage':
            body = b'''<!doctype html><meta charset="utf-8"><title>Storage</title>
            <script>
            async function remember(label) {
                document.cookie='fixture='+label+'; Max-Age=3600; SameSite=Lax; Path=/';
                localStorage.setItem('mark',label);
                const res=await fetch('/cached');
                document.title=await res.text();
            }
            </script>'''
        if self.path == '/cached':
            body = b'Cached'
        if self.path == '/upload':
            body = b'''<!doctype html><meta charset="utf-8"><title>Upload</title>
            <style>body{margin:0}input{display:block;width:300px;height:60px}</style>
            <input type="file" id="one"><input type="file" id="many" multiple>
            <input type="file" id="folder" webkitdirectory>
            <script>
            window.got = '';
            document.addEventListener('change', async event => {
                const files = Array.from(event.target.files);
                const values = await Promise.all(files.map(f => f.text()));
                window.got = values.sort().join(',');
            });
            </script>'''
        if self.path == '/signin':
            body = Path('tests/extensions/signin.html').read_bytes()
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
            if os.environ.get('ARTERY_PULSE') == '1':
                body += b"""<script>
                window.backgroundPulses=0
                setInterval(()=>{ if(document.hidden) window.backgroundPulses++ },100)
                </script>"""
        self.send_response(200)
        if self.path == '/cached':
            self.send_header('Cache-Control', 'public, max-age=3600')
        self.send_header('Content-Type', 'text/html')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


with ThreadingHTTPServer(('127.0.0.1', 0), Fixture) as server:
    Thread(target=server.serve_forever, daemon=True).start()
    url = f'http://127.0.0.1:{server.server_port}/'
    app = Path('.build/ArteryTests.app')
    if os.environ.get('ARTERY_COMMANDS') and os.environ.get('ARTERY_PALETTE_REFERENCE') == '1':
        app = Path('.build/v070.app')
    if os.environ.get('ARTERY_SCALE') and os.environ.get('ARTERY_REFERENCE') == '1':
        app = Path('.build/ReferenceTests.app')
    sandbox_suites = {
        'ARTERY_SITES': 'SiteTests',
        'ARTERY_BOOKMARKS': 'BookmarkTests',
        'ARTERY_TRANSFERS': 'TransferTests',
        'ARTERY_SIGN_IN': 'SignInTests',
        'ARTERY_EXTENSIONS': 'ExtensionTests',
    }
    selected = [name for key, name in sandbox_suites.items() if os.environ.get(key) == '1']
    if len(selected) > 1:
        raise SystemExit('Run one sandboxed suite at a time')
    if selected:
        suite = selected[0]
        app = Path(f'.build/{suite}.app')
        subprocess.run(['ditto', '.build/ArteryTests.app', app], check=True)
        subprocess.run(['plutil', '-replace', 'CFBundleIdentifier', '-string',
                        f'dev.artery.browser.{suite.lower()}', app / 'Contents/Info.plist'], check=True)
        if suite == 'ExtensionTests':
            with ZipFile(app / 'Contents/Resources/fixture.zip', 'w') as archive:
                for p in Path('tests/extensions/fixture').iterdir():
                    if p.is_file() and not p.name.startswith('.'):
                        archive.write(p, p.name)
            inspect = app / 'Contents/Resources/inspect.zip'
            inspect.unlink(missing_ok=True)
            if os.environ.get('ARTERY_INSPECT_ZIP'):
                copyfile(os.environ['ARTERY_INSPECT_ZIP'], inspect)
        subprocess.run(['codesign', '--force', '--sign', '-', '--entitlements',
                        'mac/Artery.entitlements', app], check=True)
    exe = app / 'Contents/MacOS/Artery'
    env = dict(os.environ, ARTERY_TEST=url)
    if env.get('ARTERY_FAMILY') == '1':
        from family import measure
        measure(exe, env)
    else:
        subprocess.run([exe], env=env, check=True, timeout=120)
    server.shutdown()
