"""Exercise the local draft boundary without touching a real draft or browser."""
from http.client import HTTPConnection
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
EDITOR = ROOT / 'scripts/site-editor/editor.py'
PAGE = ROOT / 'site/index.html'


class SiteEditor(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = Path(folder.name)
        self.original = PAGE.read_bytes()
        self.proc = subprocess.Popen([sys.executable, '-B', str(EDITOR), 'serve', '--port', '0',
                                      '--folder', str(self.folder)], text=True, stdout=subprocess.PIPE)
        self.addCleanup(self.stop)
        self.origin = self.proc.stdout.readline().strip().split()[-1].rstrip('/')
        addr = self.origin.removeprefix('http://')
        self.client = HTTPConnection(addr, timeout=4)
        self.addCleanup(self.client.close)
        code, text = self.request('GET', '/')
        self.assertEqual(code, 200)
        self.assertEqual(text.count('<copy-field '), 29)
        self.config = json.loads(re.search(r'const config=(.*)', text)[1])
        self.headers = {'Origin': self.origin, 'X-Draft-Key': self.config['token'], 'Content-Type': 'application/json'}
        self.values = json.loads((self.folder / 'Draft.json').read_text())

    def request(self, method, path, data=None, headers=None):
        self.client.request(method, path, data, headers or {})
        result = self.client.getresponse()
        return result.status, result.read().decode()

    def stop(self):
        self.proc.terminate()
        self.proc.wait(timeout=5)
        self.proc.stdout.close()
        self.assertEqual(self.original, PAGE.read_bytes())

    def test_save_and_review(self):
        self.values['headline'] = 'An “A” & <script> in 日本語'
        self.values['title'] = 'New title </title>'
        self.values['accent'] = ''
        payload = json.dumps(dict(values=self.values, revision=self.config['revision']))
        code, revision = self.request('POST', '/draft', payload, self.headers)
        self.assertEqual(code, 200)
        self.assertEqual(self.request('POST', '/draft', payload, self.headers)[0], 409)
        self.assertEqual(self.values, json.loads((self.folder / 'Draft.json').read_text()))
        self.assertEqual(len(list((self.folder / 'History').glob('*.json'))), 1)
        rendered = self.folder / 'page.html'
        subprocess.run([sys.executable, '-B', str(EDITOR), 'render', '--folder', str(self.folder),
                        '--revision', revision, '--output', str(rendered)], check=True)
        text = rendered.read_text()
        self.assertIn('An “A” &amp; &lt;script&gt; in 日本語', text)
        self.assertNotIn('contenteditable', text)
        self.assertNotIn(self.config['token'], text)
        self.assertIn('New title &lt;/title&gt;', text)

    def test_origin_token_and_fields(self):
        data = json.dumps(dict(values=self.values, revision=self.config['revision']))
        for changed in [{'Origin': 'https://example.invalid'}, {'Host': 'example.invalid'}, {'X-Draft-Key': ''}]:
            self.assertEqual(self.request('POST', '/draft', data, {**self.headers, **changed})[0], 403)
        self.assertEqual(self.request('GET', '/../Draft.json')[0], 404)
        self.assertEqual(self.request('GET', '/', headers={'Host':'example.invalid'})[0], 403)
        bad = json.dumps(dict(values={**self.values, 'newTag': 'extra'}, revision=self.config['revision']))
        self.assertEqual(self.request('POST', '/draft', bad, self.headers)[0], 400)
        self.assertFalse((self.folder / 'History').exists())


if __name__ == '__main__':
    unittest.main()
