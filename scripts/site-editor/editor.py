"""Loopback-only plain-text draft editor. Only the CLI can render public files."""
import argparse
import hashlib
import html
import json
import os
from pathlib import Path
import re
import secrets
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from threading import Lock

TOOLS = Path(__file__).resolve().parent
SITE = TOOLS.parents[1] / 'site'
INDEX = SITE / 'index.html'
ASSETS = {'artery.css', 'mark.png', 'artery-browser.png', 'command.png', 'actions.png'}
KEYS = """brand guide repository headline second accent intro build _ platform
newtab command actions caption feature1 detail1 feature2 detail2 feature3 detail3
about description stage guideLink guideEnd context contextLink contextEnd footer license""".split()
META = {
    'title': r'(<title>)(.*?)(</title>)',
    'summary': r'(<meta name="description" content=")(.*?)(">)',
    'socialTitle': r'(<meta property="og:title" content=")(.*?)(">)',
    'socialSummary': r'(<meta property="og:description" content=")(.*?)(">)',
}
SCHEMA = (set(KEYS) - {'_'}) | set(META)


def encode(value):
    return (json.dumps(value, ensure_ascii=False, indent=2) + '\n').encode()


def digest(value):
    return hashlib.sha256(encode(value)).hexdigest()


def check(values):
    if not isinstance(values, dict) or set(values) != SCHEMA:
        raise ValueError('Draft fields differ from this version of the site.')
    for value in values.values():
        if not isinstance(value, str) or len(value) > 4000 or any(ord(c) < 32 for c in value):
            raise ValueError('Use plain text with up to 4,000 characters per field.')
        value.encode('utf-8')
    if len(encode(values)) > 124000:
        raise ValueError('Draft is too large.')
    return values


def page(source, values=None, editing=False):
    # Preserve the HTML, attributes, links and script exactly. Match text only
    # between body tags. Fail closed if the number of editable fields changes.
    head, body = source.split('<body>')
    body, tail = body.split('<script>')
    chunks = re.split(r'(<[^>]+>)', body)
    indexes = [i for i in range(0, len(chunks), 2) if chunks[i].strip()]
    if len(indexes) != len(KEYS):
        raise ValueError('Page structure changed. Review the field mapping before editing.')
    current = {}
    for key, index in zip(KEYS, indexes):
        if key == '_':
            continue
        part = chunks[index]
        content = part.strip()
        current[key] = html.unescape(content).replace('\u200b', '')
        if values is None:
            continue
        text = html.escape(values[key], quote=False)
        if editing:
            text = '<copy-field data-key="' + key + '" contenteditable="plaintext-only">' + text + '</copy-field>'
        chunks[index] = part.replace(content, text or '&#8203;', 1)
    for key, pattern in META.items():
        current[key] = html.unescape(re.search(pattern, head)[2])
        if values is not None:
            head = re.sub(pattern, lambda m: m[1] + html.escape(values[key]) + m[3], head, count=1)
    if values is None:
        return check(current)
    return head + '<body>' + ''.join(chunks) + '<script>' + tail


class Draft:
    def __init__(self, folder):
        self.folder = folder.resolve()
        if self.folder.is_relative_to(SITE.parent):
            raise ValueError('Keep the private draft outside the public checkout.')
        self.folder.mkdir(mode=0o700, parents=True, exist_ok=True)
        self.file = self.folder / 'Draft.json'
        if not self.file.exists():
            self.write(page(INDEX.read_text()), None)

    def read(self):
        return check(json.loads(self.file.read_text()))

    def write(self, values, previous):
        data = encode(check(values))
        if previous is not None:
            old = digest(previous)
            history = self.folder / 'History'
            history.mkdir(mode=0o700, exist_ok=True)
            prior = history / (old + '.json')
            if not prior.exists():
                prior.write_bytes(encode(previous))
            for item in sorted(history.glob('*.json'), key=lambda f: f.stat().st_mtime, reverse=True)[60:]:
                item.unlink()
        temp = self.folder / (secrets.token_hex(10) + '.tmp')
        temp.write_bytes(data)
        os.replace(temp, self.file)

    def render(self, values, token):
        source = page(INDEX.read_text(), values, True)
        settings = {k: values[k] for k in META}
        config = {'revision': digest(values), 'settings': settings, 'token': token}
        payload = json.dumps(config).replace('<', '\\u003c')
        tools = (TOOLS / 'bar.html').read_text()
        css = (TOOLS / 'editor.css').read_text()
        js = (TOOLS / 'editor.js').read_text()
        return (source.replace('</head>', '<style>' + css + '</style></head>', 1)
                .replace('<body>', '<body class="writing">' + tools, 1)
                .replace('</body>', '<script>const config=' + payload + '\n' + js + '</script></body>', 1))


class Local(BaseHTTPRequestHandler):
    timeout = 6

    def log_message(self, *args):
        pass

    def send(self, code, data=b'', mime='text/plain; charset=utf-8'):
        self.send_response(code)
        self.send_header('Content-Type', mime)
        self.send_header('Content-Length', str(len(data)))
        self.send_header('Cache-Control', 'no-store')
        self.send_header('X-Frame-Options', 'DENY')
        self.send_header('X-Content-Type-Options', 'nosniff')
        self.send_header('Referrer-Policy', 'no-referrer')
        self.send_header('Content-Security-Policy', "default-src 'none'; script-src 'unsafe-inline'; style-src 'self' 'unsafe-inline'; img-src 'self'; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'")
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.headers.get('Host') != self.server.authority:
            return self.send(403)
        if self.path == '/':
            draft = self.server.draft
            return self.send(200, draft.render(draft.read(), self.server.key).encode(), 'text/html; charset=utf-8')
        if self.path[1:] in ASSETS:
            data = (SITE / self.path[1:]).read_bytes()
            return self.send(200, data, 'image/png' if self.path.endswith('.png') else 'text/css')
        return self.send(404)

    def do_POST(self):
        if (self.path != '/draft' or self.headers.get('Host') != self.server.authority
            or self.headers.get('Origin') != 'http://' + self.server.authority
            or self.headers.get('Content-Type') != 'application/json'
            or not secrets.compare_digest(self.headers.get('X-Draft-Key', '').encode(), self.server.key.encode())):
            return self.send(403)
        try:
            n = int(self.headers.get('Content-Length', '0'))
            if not 0 < n <= 131072:
                return self.send(413)
            payload = json.loads(self.rfile.read(n))
            with self.server.writing:
                return self.save_draft(payload)
        except (ValueError, KeyError, TypeError, RecursionError):
            return self.send(400)

    def save_draft(self, payload):
        draft = self.server.draft
        previous = draft.read()
        if payload['revision'] != digest(previous):
            return self.send(409)
        values = check(payload['values'])
        if previous != values:
            draft.write(values, previous)
        return self.send(200, digest(values).encode())


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('action', choices=('serve', 'show', 'render'))
    parser.add_argument('--folder', required=True, type=Path)
    parser.add_argument('--port', type=int, default=43187)
    parser.add_argument('--revision')
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    os.umask(0o077)
    draft = Draft(args.folder)
    current = draft.read()
    if args.action == 'show':
        published = page(INDEX.read_text())
        print('Revision', digest(current))
        print(json.dumps({k: v for k, v in current.items() if v != published[k]}, indent=2, ensure_ascii=False))
        return
    if args.action == 'render':
        if not args.revision or digest(current) != args.revision or args.output is None:
            raise SystemExit('Specify the reviewed revision and output file.')
        result = page(INDEX.read_text(), current)
        if page(result) != current:
            raise ValueError('Rendered page did not preserve the reviewed text. Check whitespace.')
        args.output.write_text(result)
        return
    with ThreadingHTTPServer(('127.0.0.1', args.port), Local) as server:
        server.authority = '127.0.0.1:' + str(server.server_port)
        server.key = secrets.token_urlsafe(32)
        server.draft = draft
        server.writing = Lock()
        print('Edit locally at http://' + server.authority + '/', flush=True)
        server.serve_forever()


if __name__ == '__main__':
    main()
