"""Run the packaged executable under its App Sandbox entitlements with a fresh test ID."""
import pathlib
import subprocess
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

app = pathlib.Path('.build/NetworkCheck.app').resolve()
exe = str(app / 'Contents/MacOS/Artery')
subprocess.run(['ditto', '.build/Artery.app', str(app)], check=True)
subprocess.run(['plutil', '-replace', 'CFBundleIdentifier', '-string',
                'dev.artery.browser.localcheck', str(app / 'Contents/Info.plist')], check=True)
subprocess.run(['codesign', '--force', '--sign', '-', '--options', 'runtime',
                '--entitlements', 'mac/Artery.entitlements', str(app)], check=True)
ready = threading.Event()


class Site(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/ready':
            ready.set()
        body = b'''<!doctype html><title>Isolated browser test</title>
        <h1>Artery</h1><script>
        if(document.querySelector('h1').offsetWidth>0)
          requestAnimationFrame(()=>requestAnimationFrame(()=>fetch('/ready')))
        </script>'''
        self.send_response(200)
        self.send_header('Content-Type', 'text/html')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


with ThreadingHTTPServer(('127.0.0.1', 0), Site) as server:
    threading.Thread(target=server.serve_forever,daemon=True).start()
    url = f'http://127.0.0.1:{server.server_port}/'
    launcher = subprocess.run(['open', '-n', '-a', str(app), url], check=True)
    try:
        if not ready.wait(15):
            raise RuntimeError('No window frame acknowledgement')
        print("PASS macOS Open URL, sandboxed network, layout, script and two frame callbacks")
    finally:
        # Only stop the unique QA copy started by this test.
        processes = subprocess.run(['pgrep', '-f', '^'+exe.replace('.',r'\.')+'$'],
                                   capture_output=True, text=True)
        for pid in processes.stdout.split():
            if subprocess.check_output(['ps','-p',pid,'-o','command='],text=True).strip() == exe:
                subprocess.run(['kill','-TERM',pid],check=False)
        server.shutdown()
