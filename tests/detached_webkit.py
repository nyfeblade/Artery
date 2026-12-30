"""Exercise detached WebKit views and count strictly loopback requests."""
import base64
import json
import os
import platform
import plistlib
import shutil
from collections import Counter
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import struct
import subprocess
import sys
import threading

from fixture_provider import package
from daily_login import check_daily_login, check_daily_recovery

PIXEL = base64.b64decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIHWP4////fwAJ+wP9KobjigAAAABJRU5ErkJggg==")
ICON_PNG = Path("native/Art/Icon/Split 32.png").read_bytes()
ICON_ICO = struct.pack("<HHHBBBBHHII", 0, 1, 1, 32, 32, 0, 0, 1, 32, len(ICON_PNG), 22) + ICON_PNG
FILTERED = ("blocked", "inherited", "site-other", "site-resumed", "restored", "private", "parked", "companion", "incoming", "revisit", "custom-ads")
PAGES = FILTERED + ("before", "separate", "direct", "site-allowed", "after", "optout")
STORAGE = ("storage-profile", "storage-profile-read", "storage-write", "storage-private", "storage-second", "storage-first", "storage-read",
           "storage-cleared", "storage-private-warm", "storage-private-cleared", "storage-warm")
WEBAUTHN_HTML = b"""<!doctype html><meta charset=utf-8><title>testing-webauthn</title>
<script>
(async () => {
    if (!isSecureContext || !window.PublicKeyCredential || !navigator.credentials) throw Error("unavailable");
    const challenge = crypto.getRandomValues(new Uint8Array(32));
    // Cancel before either call. Never show a system picker, create a key
    // or ask an authenticator to look up even a synthetic account.
    const controller = new AbortController();
    controller.abort();
    const signal = controller.signal;
    const register = {
        challenge,
        rp: {name: "Artery fixture", id: "localhost"},
        user: {id: new Uint8Array([1]), name: "test@example.invalid", displayName: "Test account"},
        pubKeyCredParams: [{type: "public-key", alg: -7}]
    };
    for (const action of ["create", "get"]) {
        const publicKey = action === "create" ? register : {challenge, rpId: "localhost"};
        try {
            await navigator.credentials[action]({publicKey, signal});
            throw Error("unexpected success");
        } catch (e) {
            if (e.name !== "AbortError") throw e;
        }
    }
    document.title = "ready-webauthn";
})().catch(e => document.title = "webauthn-failed-" + e.name);
</script>"""
STORAGE_HTML = b"""<!doctype html><meta charset=utf-8><title>testing-storage</title>
<script>
(async () => {
    const stage = location.pathname.slice(1);
    if (!navigator.userAgent.includes("AppleWebKit/") || !navigator.userAgent.endsWith(" Artery/0.93 Safari/605.1.15"))
        throw Error("browser identity");
    const writing = stage === "storage-write";
    const fresh = stage === "storage-profile" || stage === "storage-private" || stage === "storage-second";
    const db = await new Promise((resolve,reject) => {
        const open = indexedDB.open("ArterySynthetic",1);
        open.onupgradeneeded = () => open.result.createObjectStore("records");
        open.onsuccess = () => resolve(open.result);
        open.onerror = () => reject(open.error);
    });
    const value = await new Promise((resolve,reject) => {
        const tx = db.transaction("records", writing || fresh ? "readwrite" : "readonly");
        const store = tx.objectStore("records");
        if (writing) store.put("indexed","key");
        const request = store.get("key");
        if (fresh) store.put(stage, "key");
        tx.oncomplete = () => resolve(request.result);
        tx.onabort = () => reject(tx.error);
    });
    db.close();
    const cache = await caches.open("ArterySyntheticCache");
    if (writing) {
        await cache.put("/offline",new Response("cached"));
        localStorage.setItem("stored","local");
        sessionStorage.setItem("temporary","tab");
        document.cookie = "synthetic=cookie; path=/; SameSite=Strict";
    }
    // Same URL and origin. The server increments only on a real cache miss.
    const expected = {
        "storage-write": 1, "storage-private": 2, "storage-cleared": 3,
        "storage-private-warm": 2, "storage-private-cleared": 4, "storage-warm": 3,
    }[stage];
    if (expected) {
        for (let i=0; i<2; i++) {
            window.assetGeneration = 0;
            await new Promise((resolve, reject) => {
                const script = document.createElement("script");
                script.onload = resolve;
                script.onerror = () => reject(Error("script"));
                script.src = "/storage-asset";
                document.head.append(script);
            });
            if (window.assetGeneration !== expected) throw Error("resource-" + i + "-" + window.assetGeneration);
        }
    }
    // WebKit can skip the HTTP cache for fetch() in private mode. Keep
    // coverage of explicit fetches in the persistent store as well as scripts.
    if (writing || stage === "storage-cleared" || stage === "storage-warm") {
        for (let i=0; i<2; i++) {
            const response = await fetch("/storage-asset/data");
            const text = await response.text();
            if (text !== (writing ? "data-1" : "data-2")) throw Error("fetch-" + text);
        }
    }
    const hit = await cache.match("/offline");
    const offline = hit && await hit.text();
    const local = localStorage.getItem("stored");
    const cookie = document.cookie.split("; ").find(item => item.startsWith("synthetic="));
    if (fresh) {
        if (value !== undefined || hit || local !== null || cookie) throw Error("private");
        await cache.put("/offline",new Response(stage));
        localStorage.setItem("stored",stage);
        document.cookie = "synthetic=" + stage + "; path=/; SameSite=Strict";
        if (!document.cookie.includes("synthetic=" + stage)) throw Error("private cookie");
        if (stage === "storage-private") sessionStorage.setItem("temporary","tab");
    } else if (stage === "storage-profile-read") {
        if (value !== "storage-profile" || offline !== value || local !== value ||
            cookie !== "synthetic=storage-profile") throw Error("profile mix");
    } else if (stage === "storage-first" || stage.startsWith("storage-private-")) {
        if (value !== "storage-private" || offline !== value || local !== value ||
            cookie !== "synthetic=storage-private") throw Error("private mix");
    } else if (value !== "indexed" || offline !== "cached" || local !== "local" || cookie !== "synthetic=cookie") {
        throw Error("persistent");
    }
    if (sessionStorage.getItem("temporary") !== (expected ? "tab" : null)) throw Error("session");
    document.title = "ready-" + stage;
})().catch(e => document.title = "storage-failed-" + e.name + "-" + e.message);
</script>"""
UNSENT = ("cancelled", "replaced", "rewind-idle", "shelf-4", "shelf-5")
REDIRECTS = ("redir.js", "redir-frame", "redir.png")
ITEMS = ("script.js", "frame", "pixel.png", "sheet.css", "fetch", "xhr") + REDIRECTS


SHADOW = ("shadow-clean", "shadow-dirty", "shadow-closed")
PLAYERS = ("media-one", "media-two", "media-three")
ACROSS = {
    "phrase-story": b"""<title>ready-phrase-story</title><p>Paper <b>moon</b> is a paper moon</p>
        <p>Look for the caf&#233;.</p><script>window.phrase = 'No'; window.sensitive = true</script>""",
    "phrase-other": b"""<title>ready-phrase-other</title><article>paper moon over the river</article>""",
    "phrase-form": b"""<title>ready-phrase-form</title><input value="paper moon"><textarea>paper moon</textarea>
        <div contenteditable>paper moon</div><span role=textbox>paper moon</span><p hidden>paper moon</p>
        <div style="display:none">paper moon</div><div style="opacity:0">paper moon</div>
        <p>paper<input>moon</p><script>window.value = 'paper moon'</script>""",
    "phrase-account": b"""<title>ready-phrase-account</title><p>paper moon</p><input type=password>""",
}
LISTINGS = ("listing-one", "listing-two", "listing-many", "listing-form")
TRIP = LISTINGS + SHADOW + tuple(ACROSS) + PLAYERS + ("watch-public", "watch-private", "watch-close", "present-1", "present-2", "present-3", "present-away", "canvas-notes", "draft", "detour", "deeper", "pin-draft", "pin-home", "pin-next", "rewind-draft", "rewind-two", "sleep-active", "sleep-clean", "sleep-dirty", "sleep-media", "media-ctrl", "media-bg", "shelf-home", "shelf-1", "shelf-2", "shelf-3", "space-home", "space-work", "route-main", "org-main",
        "org-clean", "org-edit", "org-media", "org-rich", "org-frame", "org-password")
ZOOMS = ("pin-glance", "pin-password", "pin-edit", "controls", "reading-draft", "reading-idle", "session-left", "session-right", "session-idle", "session-editor", "account-history", "redirect-auth", "flow-finish", "editor", "login-callback", "popup-start", "popup-approve", "sleep-first", "sleep-article", "sleep-last", "zoom-a", "zoom-b", "zoom-c", "settings-zoom", "history-1", "history-2", "export-page", "route-work", "nav-1", "nav-2", "nav-3", "reader-article", "reader-short")
# 0.5-second 8 kHz 8-bit silent PCM WAV so detached WebKit plays muted audio cleanly.
SILENT_WAV = base64.b64encode(
    b"RIFF" + (36 + 4000).to_bytes(4, "little") + b"WAVEfmt " +
    (16).to_bytes(4, "little") + (1).to_bytes(2, "little") + (1).to_bytes(2, "little") +
    (8000).to_bytes(4, "little") + (8000).to_bytes(4, "little") +
    (1).to_bytes(2, "little") + (8).to_bytes(2, "little") +
    b"data" + (4000).to_bytes(4, "little") + (b"\x80" * 4000)
).decode()
SLEEP_CLEAN = b"<!doctype html><meta charset=utf-8><textarea>initial</textarea><title>ready-sleep-clean</title>"
SLEEP_DIRTY = (b"<!doctype html><meta charset=utf-8><textarea>initial</textarea><script>"
               b"document.querySelector('textarea').value='unsent draft';"
               b"document.title='ready-sleep-dirty';</script>")
def media_fixture(stage):
    return (
        f"<!doctype html><meta charset=utf-8><audio id=a muted loop src=\"data:audio/wav;base64,{SILENT_WAV}\"></audio>"
        f"<script>const a=document.getElementById('a');a.play().catch(()=>{{}});"
        f"setTimeout(()=>{{document.title=(!a.paused&&!a.ended)?'ready-{stage}':'paused-'+a.paused+'-'+a.readyState}},50)</script>"
    ).encode()
QUOTES = ("draft", "empty", "form", "editable", "crossing", "long", "article?token=fixture")
KEY_PAGES = {"key-source?token=fixture": b"""<!doctype html><article>Reference.</article>
             <script>getSelection().selectAllChildren(document.querySelector('article'))
             document.title = 'ready-key-source'</script>"""}
CITATIONS = {
    "entry": b'<!doctype html><title>ready-entry</title><a href="guide">Guide</a>',
    "guide": b'<!doctype html><title>ready-guide</title><a href="source-2?token=fixture#chapter">Chapter</a>',
    **{f"source-{i}?token=fixture": f"""<!doctype html><article>Passage <em>{i}.</em></article>
        <script>getSelection().selectAllChildren(document.querySelector('article'))
        document.title = 'ready-source-{i}'</script>""".encode() for i in range(1, 4)},
}
ARTICLE = """<!doctype html><meta charset=utf-8>
<article id=story>The <em>café</em> is open.   第二章</article>
<div contenteditable id=edit>unsent notes</div>
<div id=cross>First <input type=password value="fixture"> second</div>
<textarea>private form text</textarea>
<script>
const mode = location.pathname.split('/').pop()
const story = document.querySelector('#story')
if (mode === 'long') story.textContent = 'a'.repeat(5000)
if (mode !== 'empty') {
    getSelection().selectAllChildren(mode === 'editable' ? document.querySelector('#edit') :
        mode === 'crossing' ? document.querySelector('#cross') : story)
}
if (mode === 'form') {
    document.querySelector('textarea').focus()
    document.querySelector('textarea').select()
}
// The browser should read the real selection even if the page changes this API.
window.getSelection = () => ({ toString: () => 'page override' })
document.title = 'ready-' + mode
</script>""".encode()
EDITOR = """<!doctype html><meta charset=utf-8>
<style>body {margin: 0; height: 2800px} textarea {margin-top: 520px}</style>
<textarea></textarea>
<script>
const field = document.querySelector('textarea')
let narrow = false
function report() {
    const intact = field.value === 'café 的 notes' && field.selectionStart === 2 &&
        field.selectionEnd === 6 && scrollY === 400
    const step = innerWidth < 600 ? 'narrow' : narrow ? 'back' : 'draft'
    if (step === 'narrow') narrow = true
    document.title = intact ? 'ready-' + step : 'changed-' + innerWidth + '-' + scrollY
}
addEventListener('load', () => {
    field.value = 'café 的 notes'
    field.setSelectionRange(2, 6)
    scrollTo(0,400)
    addEventListener('resize', report)
    addEventListener('scroll', report)
    report()
})
</script>""".encode()


# Only these synthetic outcomes cross the page boundary. No field values
# or account identifiers are sent to the browser or loopback server.
SIGNIN = b"""<!doctype html><meta charset=utf-8>
<meta http-equiv=Content-Security-Policy content="form-action 'none';connect-src 'none';img-src 'none'">
<form autocomplete=off id=fixture-signin data-artery-test method=post>
<input name=username autocomplete=off><input type=password name=password autocomplete=off></form>
<script>
const form = document.forms[0], fields = form.elements
let fills = 0, submitted = false
const empty = () => !fields.username.value && !fields.password.value
form.onsubmit = event => {
    event.preventDefault()
    submitted = true
    document.title = 'unexpected-submit'
}
form.addEventListener('fixture-fill', () => {
    const name = ['art', 'studio'][fills++]
    const ok = !submitted && !location.search && fields.username.value === name + '@example.invalid' &&
        fields.password.value === 'demo-' + name
    document.title = ok ? 'ready-choice' + fills : 'wrong-account'
})
form.addEventListener('fixture-locked', () => {
    document.title = !submitted && empty() && !fills ? 'ready-locked' : 'unexpected-fill'
})
// Change steps inside one document. Only the test driver can start the flow.
const steps = document.createElement('button')
steps.id = 'change-step'
steps.type = 'button'
document.body.append(steps)
steps.onclick = () => {
    if (submitted || location.search) return
    if (!location.hash) {
        history.pushState(null, '', '#email')
        form.innerHTML = '<input name=username autocomplete=off>'
        document.title = 'ready-email'
    } else if (location.hash === '#email' && fields.username.value === 'art@example.invalid') {
        form.innerHTML = '<input type=password name=password autocomplete=off>'
        history.replaceState(null, '', '#password')
        document.title = 'ready-password'
    } else if (location.hash === '#password' && fields.password.value === 'demo-art') {
        form.innerHTML = '<input type=password name=password autocomplete=off>'
        history.replaceState(null, '', '#retry')
        history.replaceState(null, '', '#password')
        document.title = 'ready-retry'
    }
}
form.addEventListener('fixture-route', () => {
    const step = document.title
    if (location.search === '?locked' && !submitted && empty() && !fills)
        form.dataset.lockedRoute = 'seen'
    if (!submitted && fields.length === 1 && !fields[0].value &&
        ['ready-email', 'ready-password', 'ready-retry'].includes(step))
        document.title = step + '-seen'
})
form.addEventListener('fixture-step', () => {
    if (submitted || fields.length !== 1) return
    if (location.hash === '#email' && fields.username.value === 'art@example.invalid')
        document.title = 'ready-identified'
    if (location.hash === '#password' && fields.password.value === 'demo-art')
        document.title = 'ready-confirmed'
})
document.title = 'waiting-for-provider'
if (['?private', '?departed'].includes(location.search)) {
    setTimeout(() => {
        const clean = !document.documentElement.dataset.arteryExtension && empty() && !submitted
        document.title = clean ? 'ready-signin' + location.search : 'unexpected-provider'
    }, 400)
}
const poll = setInterval(() => {
    const state = document.documentElement.dataset.fixtureStorage
    if (!state) return
    clearInterval(poll)
    document.title = empty() && !submitted ? 'ready-' + state : 'unexpected-input'
}, 10)
</script>"""


def helper(source, root, port):
    # Use the existing test-only loopback identity. Start only the detached
    # command via subprocess, with no activation or Launch Services request.
    contents = root / "Detached.app/Contents"
    binary = contents / "MacOS/check"
    binary.parent.mkdir(parents=True)
    shutil.copy2(source, binary)
    (contents / "Info.plist").write_bytes(plistlib.dumps({
        "CFBundleExecutable": "check",
        "CFBundleIdentifier": f"dev.artery.bloodhosttests.p{port}",
        "CFBundlePackageType": "APPL",
        "LSBackgroundOnly": True,
    }))
    package(root / "Provider.zip", False)
    return binary


class Fixture(BaseHTTPRequestHandler):
    def handle_one_request(self):
        # WebKit can drop a speculative socket before sending a request.
        # Treat only that reset as EOF. Failures during a request still surface.
        self.raw_requestline = None
        try:
            super().handle_one_request()
        except ConnectionResetError:
            if self.raw_requestline is not None:
                raise
            self.close_connection = True

    def do_POST(self):
        with self.server.lock:
            self.server.hits[("unexpected", "submit", "")] += 1
        self.send_error(405)

    def do_GET(self):
        port = self.server.server_port
        host = self.headers["Host"]
        origin = f"localhost:{port}"
        ads = f"127.0.0.1:{port}"
        if host not in (origin, ads):
            return self.send_error(403)
        if self.path.startswith("/cookie-"):
            stage = self.path[1:]
            sent = "artery-check=1" in self.headers.get("Cookie", "")
            with self.server.lock:
                self.server.hits[stage, "cookie", "sent" if sent else "absent"] += 1
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Cache-Control", "no-store")
            if stage == "cookie-first":
                self.send_header("Set-Cookie", "artery-check=1; Path=/")
            self.end_headers()
            if not stage.startswith("cookie-asset-"):
                self.wfile.write(('<!doctype html><a id=jump href="/target?q=abc#x">link</a>'
                                  '<textarea id=draft></textarea>'
                                  f'<script>fetch("/cookie-asset-{stage}").then(()=>document.title="ready-{stage}")</script>').encode())
            return
        if self.path.startswith("/icon-") or self.path == "/favicon.ico":
            path = self.path[1:]
            bad = host != origin or self.headers.get("Referer") or (path.partition("?")[0].endswith((".png", ".svg", ".ico")) and self.headers.get("Cookie"))
            with self.server.lock:
                self.server.hits["icons", "unexpected" if bad else "site", path] += 1
            mime = "text/html"
            if path == "icon-lines.svg?v=2":
                mime = "image/svg+xml"
                lines = "".join(f'<rect x="{i}" width="1" height="32" fill="black"/>' for i in range(0, 32, 2))
                data = ('<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 32 32">'
                        f'<rect width="32" height="32" fill="white"/>{lines}</svg>').encode()
            elif path == "icon-16.png":
                mime, data = "image/png", Path("native/Art/Icon/Split 16.png").read_bytes()
            elif path == "icon-32.png":
                mime, data = "image/png", ICON_PNG
            elif path == "icon-bad.png":
                mime, data = "image/png", b"corrupt"
            elif path == "favicon.ico":
                mime, data = "image/x-icon", ICON_ICO
            elif path == "icon-mark.svg":
                mime = "image/svg+xml"
                data = b'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><rect fill="#dc1f3a" width="32" height="32"/></svg>'
            elif path in ("icon-ranked", "icon-root", "icon-inline", "icon-retina", "icon-raster", "icon-small"):
                links = {
                    "icon-retina": '<link rel="icon" sizes="any" href="/icon-unused.ico">'
                                   '<link rel="icon" href="/icon-lines.svg?v=2" type="image/svg+xml">'
                                   '<link rel="apple-touch-icon" sizes="180x180" href="/icon-unused.png">',
                    "icon-raster": '<link rel="icon" sizes="16x16" href="/icon-unused.png">'
                                   '<link rel="icon" sizes="64x64" href="/icon-unused-large.png">'
                                   '<link rel="icon" sizes="32x32" href="/icon-32.png">',
                    "icon-small": '<link rel="icon" sizes="32x32" href="/icon-16.png">'
                                  '<link rel="apple-touch-icon" href="/icon-32.png">',
                    "icon-ranked": '<link rel="icon" sizes="32x32" href="/icon-bad.png">'
                                   '<link rel="icon" href="/icon-bad.png">'
                                   '<link rel="apple-touch-icon" href="/icon-mark.svg">',
                    "icon-root": f'<link rel="icon" href="http://{ads}/icon-foreign.png">'
                                 '<link rel="icon" href="/icon-bad.png">',
                    "icon-inline": '<link rel="icon" href="data:image/png;base64,' + base64.b64encode(ICON_PNG).decode() + '">',
                }[path]
                data = (f"<title>ready-{path}</title>{links}<script>window.fetch = () => {{throw Error()}}</script>").encode()
            else:
                return self.send_error(404)
            self.send_response(200)
            if mime == "text/html":
                self.send_header("Set-Cookie", "icon=on; Path=/")
            self.send_header("Content-Type", mime)
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
            return
        if self.path == "/interrupted" and host == origin:
            with self.server.lock:
                self.server.hits["interrupted", "site", ""] += 1
            self.send_response(200)
            self.send_header("Content-Disposition", 'attachment; filename="partial.txt"')
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("Content-Length", "1000000")
            self.send_header("Connection", "close")
            self.end_headers()
            self.wfile.write(b"partial")
            self.close_connection = True
            return
        if self.path == "/receipt?discard=transient" and host == origin:
            with self.server.lock:
                self.server.hits["receipt", "site", ""] += 1
            payload = b"Selected report"
            self.send_response(200)
            self.send_header("Content-Disposition", 'attachment; filename="summary.txt"')
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)
            return
        stage, _, name = self.path.lstrip("/").partition("/")
        if stage == "revisit?from=app" and not name:
            stage = "revisit"
        elif stage == "revisit" and not name:
            return self.send_error(400)
        elif stage == "flow-finish?code=sample-flow&state=sample-session" and not name:
            stage = "flow-finish"
        elif stage == "editor?file=2" and not name:
            stage = "editor"
        elif stage in ("flow-finish", "editor") and not name:
            return self.send_error(400)
        elif stage == "login-callback?code=sample-return&state=sample-context" and not name:
            stage = "login-callback"
        elif stage == "route-work?id=7" and not name:
            stage = "route-work"
        elif stage.startswith("route-work") and not name:
            return self.send_error(400)
        if stage not in PAGES + TRIP + ZOOMS + UNSENT + STORAGE + ("storage-asset", "webauthn", "passage", "queued", "signin", "signin?locked", "signin?private", "signin?departed"):
            return self.send_error(404)
        with self.server.lock:
            self.server.hits[(stage, "target" if host == ads else "site", name)] += 1
        if stage == "redirect-auth" and host == origin and not name:
            self.send_response(302)
            self.send_header("Location", f"http://{ads}/flow-finish?code=sample-flow&state=sample-session")
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        if name.startswith("go-") and name[3:] in REDIRECTS:
            self.send_response(302)
            self.send_header("Location", f"http://{ads}/{stage}/{name[3:]}")
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        mime = "text/html"
        if stage == "webauthn" and host == origin and not name:
            data = WEBAUTHN_HTML
        elif stage in STORAGE and host == origin and not name:
            agent = self.headers.get("User-Agent", "")
            if "AppleWebKit/" not in agent or not agent.endswith(" Artery/0.93 Safari/605.1.15"):
                return self.send_error(400)
            data = STORAGE_HTML
        elif stage == "storage-asset" and host == origin and name in ("", "data"):
            with self.server.lock:
                generation = self.server.hits[stage, "site", name]
            if name == "data":
                data = f"data-{generation}".encode()
                mime = "text/plain"
            else:
                data = f"window.assetGeneration={generation};".encode()
                mime = "application/javascript"
        elif stage.startswith("signin") and not name and (host == origin) == (stage == "signin?departed"):
            data = SIGNIN
        elif stage == "passage" and host == origin and name in KEY_PAGES:
            data = KEY_PAGES[name]
        elif stage == "passage" and host == origin and name in ("key-editor", "popup-editor"):
            data = EDITOR
        elif stage == "passage" and host == origin and name in CITATIONS:
            data = CITATIONS[name]
        elif stage == "passage" and host == origin and name in (*QUOTES, "editor"):
            data = EDITOR if name in ("draft", "editor") else ARTICLE
        elif stage == "queued" and host == ads and name == "pin-external":
            data = b"<!doctype html><title>ready-pin-external</title>"
        elif stage == "queued" and host == origin:
            data = EDITOR if name in ("source", "pin-editor", "folder-editor", "library-editor", "overview-editor", "space-editor", "lookup-editor", "little") else f"<!doctype html><title>ready-queued-{name}</title>".encode()
        elif stage in ZOOMS and not name:
            if stage == "controls" and host == origin:
                data = b"""<!doctype html><title>ready-controls</title><script>
                    document.cookie = 'sample=1; path=/';
                    localStorage.setItem('panel','one');
                </script>"""
            elif stage == "popup-start" and host == origin:
                data = b"""<!doctype html><title>ready-popup-start</title>
                    <button id="connect">Connect</button><article>One source.</article>
                    <script>
                    const other = 'http://127.0.0.1:' + location.port;
                    let child, received = 0;
                    document.getElementById('connect').onclick = () => {
                        child = window.open(other + '/popup-approve');
                    };
                    addEventListener('message', e => {
                        if (e.origin === other && e.source === child && e.data === 'done') {
                            received++;
                            document.title = 'ready-popup-complete';
                            document.body.dataset.results = String(received);
                        }
                    });
                    </script>"""
            elif stage == "popup-approve" and host == ads:
                data = b"""<!doctype html><title>ready-popup-approve</title>
                    <button id="finish">Approve sample</button>
                    <script>
                    document.getElementById('finish').onclick = () => {
                        opener.postMessage('done', 'http://localhost:' + location.port);
                        window.close();
                    };
                    </script>"""
            elif stage == "flow-finish" and host == ads:
                data = b"""<!doctype html><title>ready-sample-flow</title>
                    <button id="finish">Continue</button>
                    <script>document.getElementById('finish').onclick = () => {
                      if (location.search === '?code=sample-flow&state=sample-session')
                        history.replaceState(null, '', '/editor?file=2#page-4');
                    };</script>"""
            elif stage == "pin-glance":
                data = b"""<!doctype html><meta charset=utf-8><title>ready-pin-glance</title>
                    <style>body{margin:0;padding:40px 44px;background:#162c3a;color:#fff;font:600 19px -apple-system}
                    b{font-size:55px;letter-spacing:-2px}small{display:block;font-size:18px;color:#a7c0d9;margin:12px 0 24px}
                    header{display:flex;justify-content:space-between;margin-bottom:56px}
                    span{color:#6fe5b9}footer{padding-top:20px;border-top:2px solid #395260;display:flex;justify-content:space-between}</style>
                    <header>Rail&nbsp; / &nbsp;IC 520<span>On time</span></header>
                    <b>Lisbon &rarr; Porto</b><small>Santa Apol&oacute;nia &nbsp; &bull; &nbsp; Campanh&atilde;</small>
                    <footer>08:30 &ndash; 11:22<span>Platform 4</span></footer>"""
            elif stage == "pin-password":
                data = b"<title>ready-pin-password</title><input type=password>"
            elif stage == "pin-edit":
                data = b"<title>ready-pin-edit</title><textarea></textarea><script>document.querySelector('textarea').value='draft'</script>"
            elif stage == "export-page":
                data = b"""<!doctype html><meta charset=utf-8><title>ready-export-page</title>
<style>body{margin:0;font:24px system-ui}header,footer{height:180px}
header{background:#d20b35}footer{background:#137635}main{height:2040px}</style>
<header>Artery Export</header><main>Offline snapshot content.</main><footer>End of document</footer>"""
            elif stage == "nav-1":
                data = b"""<!doctype html><title>ready-nav-1</title>
                    <body style="height:3000px"><form><textarea name="draft"></textarea></form>
                    <script>
                      alert("Sample alert");
                      const declined = !confirm("Sample question");
                      const empty = prompt("Sample prompt", "sample") === null;
                      document.body.dataset.closed = String(declined && empty);
                    </script></body>"""
            elif stage == "nav-3":
                with self.server.lock:
                    count = self.server.hits[(stage, "site", "")]
                label = "ready-nav-3" if count == 1 else f"ready-nav-3-v{count}"
                data = f"<!doctype html><title>{label}</title>".encode()
            elif stage == "reader-article":
                data = (
                    b"<!doctype html><meta charset=utf-8><title>ready-reader-article</title>"
                    b"<nav><a href='/'>Nav Clutter</a></nav><aside>Sidebar ad</aside>"
                    b"<textarea id=note>keep-me</textarea>"
                    b"<article><h1>Artery Design Notes</h1>"
                    b"<p>Artery keeps browsing calm, fast and intentional on macOS without clutter or background bloat. "
                    b"Every interaction stays responsive even when dozens of tabs remain open across workspaces.</p>"
                    b"<blockquote>Focused typography turns crowded pages into calm reading spaces.</blockquote>"
                    b"<p>Reader View extracts clean headings, paragraphs, code and links into an isolated closed Shadow DOM "
                    b"overlay while keeping the original document untouched beneath it.</p>"
                    b"<pre><code>let calm = true;</code></pre>"
                    b"<h2>Getting started</h2><p hidden>Hidden detail</p><p style='display:none'>Unpublished</p>"
                    b"<aside>Not the article</aside><ul><li>First<ul><li>Nested</li></ul></li></ul>"
                    b"<table><tr><th>Test</th><td>Value</td></tr></table>"
                    b"<a href='javascript:void(0)'>Ignored</a><a href='/safe'>Safe</a>"
                    b"<p>Repeated line</p><p>Repeated line</p>"
                    b"<h2>Design and rhythm</h2>"
                    + b"<p>The simplest interface leaves space for the article. Keep the original document intact.</p>" * 22
                    + b"<h2>Returning to the page</h2><p>Keep your place when you return.</p></article>"
                )
            elif stage == "sleep-article":
                data = b"<!doctype html><title>ready-sleep-article</title><body style='height:6000px'>Read</body>"
            elif stage == "reader-short":
                data = b"<!doctype html><meta charset=utf-8><title>ready-reader-short</title><p>Short notice.</p>"
            else:
                data = f"<!doctype html><title>ready-{stage}</title>".encode()
        elif stage in TRIP and host == origin and not name:
            if stage in LISTINGS:
                product = {"@type": "Product", "name": "Studio One", "color": "Red", "size": "M",
                           "aggregateRating": {"ratingValue": 4.5, "ratingCount": 15},
                           "offers": {"@type": "Offer", "price": "71.25", "priceCurrency": "usd",
                                      "availability": "https://schema.org/InStock",
                                      "shippingDetails": {"shippingRate": {"value": 0, "currency": "USD"},
                                                          "shippingDestination": {"addressCountry": "US"}},
                                      "hasMerchantReturnPolicy": {"merchantReturnDays": 30, "returnPolicyCategory":
                                                                  "https://schema.org/MerchantReturnFiniteReturnWindow"}}}
                graph = [product, product] if stage == "listing-many" else [product]
                markup = '<script type="application/ld+json">' + json.dumps({"@graph": graph}) + '</script>'
                if stage == "listing-two":
                    markup = ('<meta property="og:type" content="product"><meta property="og:title" content="Studio Two">'
                              '<meta property="product:price:amount" content="70"><meta property="product:price:currency" content="USD">'
                              '<meta property="product:availability" content="in stock">')
                if stage == "listing-form":
                    markup += '<input type=password>'
                data = (f"<!doctype html><meta charset=utf-8><title>ready-{stage}</title>{markup}<p>Listing</p>").encode()
            elif stage in ("watch-public", "watch-private", "watch-close"):
                with self.server.lock:
                    request = self.server.hits[stage, "site", ""]
                if request > 1 and (self.headers.get("Cookie") or self.headers.get("Referer")):
                    return self.send_error(403)
                price = "100.00" if request < 3 else "64.50"
                extra = ('<script>document.cookie="test_watch=1; path=/watch-public"</script>' if request == 1 else
                         '<img src="/watch-public/unexpected"><script>fetch("/watch-public/script")</script>')
                data = (f"<!doctype html><meta charset=utf-8><title>ready-{stage}</title>"
                        f'<span id="fare">USD {price}</span><form><span id="form">Input</span></form>{extra}').encode()
            elif stage in ACROSS:
                data = ACROSS[stage]
            elif stage in ("draft", "pin-draft", "rewind-draft", "shelf-home", "space-home", "route-main", "org-main"):
                data = EDITOR
            elif stage == "canvas-notes":
                # No field value, editable element, storage or unload handler.
                data = b"""<!doctype html><canvas></canvas><script>
                (() => {
                    let strokes = [];
                    document.addEventListener('draw-line', () => strokes.push([81, 56]));
                    document.addEventListener('check-lines', () => {
                        document.body.dataset.kept = strokes.length === 1 && strokes[0][1] === 56 ? 'yes' : 'no';
                    });
                })();
                document.title = 'ready-canvas-notes';
                </script>"""
            elif stage in SHADOW:
                data = b"""<!doctype html><meta charset=utf-8><draft-box></draft-box><script>
                customElements.define('draft-box', class extends HTMLElement {
                    constructor() {
                        super();
                        const outer = this.attachShadow({mode: 'STAGE' === 'shadow-closed' ? 'closed' : 'open'});
                        const inner = outer.appendChild(document.createElement('div')).attachShadow({mode: 'open'});
                        const input = inner.appendChild(document.createElement('textarea'));
                        input.defaultValue = 'original';
                        if ('STAGE' !== 'shadow-clean') input.value = 'unsaved';
                        input.setSelectionRange(1, 4);
                    }
                });
                document.title = 'ready-STAGE';
                </script>""".replace(b"STAGE", stage.encode())
            elif stage == "org-clean":
                data = SLEEP_CLEAN.replace(b"sleep-clean", b"org-clean")
            elif stage == "org-edit":
                data = SLEEP_DIRTY.replace(b"sleep-dirty", b"org-edit")
            elif stage == "org-rich":
                data = b"<title>ready-org-rich</title><section contenteditable>draft</section>"
            elif stage == "org-frame":
                data = b"<title>ready-org-frame</title><iframe srcdoc='<textarea>draft</textarea>'></iframe>"
            elif stage == "org-password":
                data = b"<title>ready-org-password</title><input type=password>"
            elif stage == "sleep-clean":
                data = SLEEP_CLEAN
            elif stage == "sleep-dirty":
                data = SLEEP_DIRTY
            elif stage in PLAYERS + ("sleep-media", "media-ctrl", "media-bg", "org-media", "shelf-3"):
                data = media_fixture(stage)
            else:
                data = f"<!doctype html><title>ready-{stage}</title>".encode()
        elif not name:
            html = f"""<!doctype html><meta charset=utf-8>
                <script>window.controlOK=false</script>
                <script src="/{stage}/control.js"></script>
                <link rel=stylesheet href="http://{ads}/{stage}/sheet.css">
                <script src="http://{ads}/{stage}/script.js"></script>
                <img src="http://{ads}/{stage}/pixel.png">
                <iframe src="http://{ads}/{stage}/frame"></iframe>
                <script src="/{stage}/go-redir.js"></script>
                <img src="/{stage}/go-redir.png">
                <iframe src="/{stage}/go-redir-frame"></iframe>
                <script>
                const ready = new Promise(resolve => addEventListener('load', resolve))
                const xhr = new Promise(resolve => {{
                    const request = new XMLHttpRequest()
                    request.onloadend = resolve
                    request.open("GET", "http://{ads}/{stage}/xhr")
                    request.send()
                }})
                const fromScript = fetch('http://{ads}/{stage}/fetch').catch(() => undefined)
                Promise.all([ready, xhr, fromScript]).then(() => {{
                    if (window.controlOK) document.title="ready-{stage}"
                }})
                </script>"""
            data = html.encode()
        elif name in ("xhr", "fetch"):
            mime = "text/plain"
            data = b"fixture"
        elif name in ("control.js", "script.js", "redir.js"):
            mime = "application/javascript"
            data = b"window.controlOK=true" if name == "control.js" else b"window.adLoaded=true"
        elif name in ("pixel.png", "redir.png"):
            mime = "image/png"
            data = PIXEL
        elif name in ("frame", "redir-frame"):
            data = b"<!doctype html><p>Frame</p>"
        elif name == "sheet.css":
            mime = "text/css"
            data = b"body { margin: 0 }"
        else:
            return self.send_error(404)
        self.send_response(200)
        if stage == "queued" and name == "little-attachment":
            self.send_header("Content-Disposition", 'attachment; filename="sample.txt"')
        self.send_header("Content-Type", mime)
        self.send_header("Access-Control-Allow-Origin", f"http://{origin}")
        self.send_header("Cache-Control", "max-age=3600" if stage in ("nav-1", "nav-2", "nav-3", "storage-asset") else "no-store")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, *args):
        pass


def profiles(root, port):
    root.mkdir(mode=0o700)
    (root / "login_completion").mkdir(mode=0o700)
    (root / "login_recovery").mkdir(mode=0o700)
    (root / "login_legacy").mkdir(mode=0o700)
    (root / "spaces").mkdir(mode=0o700)
    (root / "zoom").mkdir(mode=0o700)
    (root / "controls").mkdir(mode=0o700)
    (root / "other-controls").mkdir(mode=0o700)
    (root / "settings").mkdir(mode=0o700)
    (root / "settings_profile").mkdir(mode=0o700)
    (root / "history").mkdir(mode=0o700)
    (root / "reading").mkdir(mode=0o700)
    (root / "reading-quotes").mkdir(mode=0o700)
    (root / "exports").mkdir(mode=0o700)
    (root / "routing").mkdir(mode=0o700)
    (root / "custom_ads").mkdir(mode=0o700)
    base = f"http://localhost:{port}/"
    legacy = {"version": 1, "mode": 0, "layout": 0,
              "session": {"version": 1, "active": 1, "next": 3, "tabs": [
                  {"id": 1, "url": base + "docs#id_token=sample-legacy",
                   "title": "sample-title", "pinned": True, "home_url": base + "home"},
                  {"id": 2, "url": base + "docs?code=US", "title": "Docs", "pinned": False}]}}
    (root / "login_legacy/window-v1.json.recovery").write_bytes(json.dumps(legacy).encode())
    for name in ("old", "off", "on", "recover", "bad", "external"):
        folder = root / name
        folder.mkdir(mode=0o700)
        tabs = [{"id": i, "url": base + stage, "title": stage, "pinned": False}
                for i, stage in enumerate(("restored", "parked", "companion"), 1)]
        saved = {"version": 1, "mode": 0, "layout": 0,
                 "session": {"version": 1, "active": 1, "next": 4, "tabs": tabs}}
        if name == "external":
            for i, tab in enumerate(tabs):
                tab["url"] = base + f"queued/old-{i}"
            tabs[0]["pinned"] = True
        if name != "old":
            saved["ad_block"] = name != "off"
        data = json.dumps(saved).encode()
        primary = folder / "window-v1.json"
        primary.write_bytes(b"{" if name in ("recover", "bad") else data)
        if name == "recover":
            (folder / "window-v1.json.recovery").write_bytes(data)


def check_profile(root):
    for folder, text in (("reading", "Section four"), ("reading-quotes", "The café is open. 第二章")):
        directory = root / folder
        primary = directory / "reading-v1.json"
        data = primary.read_bytes()
        assert data == primary.with_suffix(".json.recovery").read_bytes()
        assert text in json.dumps(json.loads(data)["items"], ensure_ascii=False)
        for name in ("window-v1.json", "library-v1.json", "sessions-v1.json"):
            for path in directory.glob(name + "*"):
                assert text not in json.dumps(json.loads(path.read_bytes()), ensure_ascii=False)
    assert len(list((root / "reading").glob("reading-v1.json.unreadable.*"))) == 1
    print("PASS notes and selected passages survived reopen in matching profile copies outside session, history and bookmarks")
    pressure = root / "pressure/window-v1.json"
    assert pressure.read_bytes() == pressure.with_suffix(".json.recovery").read_bytes()
    tabs = json.loads(pressure.read_bytes())["session"]["tabs"]
    assert len(tabs) == 100 and tabs[1]["url"] == "https://next.test/" and tabs[1]["title"] == "Next (1)"
    repaired = root / "interrupted"
    damaged = list(repaired.glob("library-v1.json.unreadable.*"))
    assert len(damaged) == 1 and damaged[0].read_bytes() == b"{"
    assert (repaired / "library-v1.json").read_bytes() == (repaired / "library-v1.json.recovery").read_bytes()
    assert json.loads((repaired / "window-v1.json").read_bytes())["pairs"] == [
        {"left": 1, "right": 2, "share": 500}]
    print("PASS damaged library preserved byte for byte before recovery and split left intact")
    primary = root / "login_completion/window-v1.json"
    data = primary.read_bytes()
    assert data == primary.with_suffix(".json.recovery").read_bytes()
    assert b"sample-" not in data and b"flow-finish" not in data
    tab = json.loads(data)["session"]["tabs"][0]
    assert tab["url"].endswith("/editor?file=2#page-4") and tab["title"] == "Editor 20"
    print("PASS completed sign-in kept its final page and latest title in both session copies")
    for folder in ("login_recovery", "login_legacy"):
        primary = root / folder / "window-v1.json"
        data = primary.read_bytes()
        assert data == primary.with_suffix(".json.recovery").read_bytes()
        assert b"sample-" not in data and b"login-callback" not in data
        assert b"docs?code=US" in data
    print("PASS login recovery kept both copies free of sample callbacks and preserved ordinary queries")
    primary = root / "on/window-v1.json"
    mirror = primary.with_suffix(".json.recovery")
    assert primary.read_bytes() == mirror.read_bytes()
    data = json.loads(primary.read_bytes())
    assert data["ad_block"] is True and data["memory_saver"] is True
    assert (root / "on/window.open").read_bytes() == b""
    assert b"cancelled" not in primary.read_bytes() and b"replaced" not in primary.read_bytes()
    print("PASS clean checkpoint kept the preference through rule failure in both copies")
    external = root / "external/window-v1.json"
    assert external.read_bytes() == external.with_suffix(".json.recovery").read_bytes()
    state = json.loads(external.read_bytes())
    session = state["session"]
    assert state["ad_block"] and session["active"] == 6 and session["next"] == 7
    assert session["tabs"][0]["pinned"] and len(session["tabs"]) == 6
    assert [tab["url"].split("/", 3)[3] for tab in session["tabs"]] == [
        "queued/old-0", "queued/old-1", "queued/old-2", "revisit?from=app#first",
        "queued/unopened", "incoming#last"]
    assert all("from=app" not in tab["title"] for tab in session["tabs"])
    print("PASS saved all incoming links during rule failure in both session copies")


def main():
    expected = Counter((stage, "site", "") for stage in TRIP)
    for stage in ("cookie-first", "cookie-third", "cookie-all", "cookie-default"):
        expected[stage, "cookie", "absent" if stage in ("cookie-first", "cookie-all") else "sent"] = 1
        expected["cookie-asset-" + stage, "cookie", "absent" if stage == "cookie-all" else "sent"] = 1
    expected.update((stage, "site", "") for stage in ACROSS)
    expected["phrase-form", "site", ""] += 10
    expected.update((stage, "site", "") for stage in PLAYERS)
    for listing in LISTINGS:
        expected[listing, "site", ""] += 1
    expected["watch-public", "site", ""] += 2
    expected.update((stage, "site", "") for stage in STORAGE + ("storage-asset", "webauthn"))
    expected[("storage-asset", "site", "")] = 4
    expected[("storage-asset", "site", "data")] = 2
    # Two background flows, seven trips per mode, one regular workspace move.
    expected[("passage", "site", "popup-editor")] = 15
    expected[("popup-start", "site", "")] = 17
    expected[("popup-approve", "target", "")] = 17
    expected[("sleep-first", "site", "")] = 2
    expected[("sleep-article", "site", "")] = 2
    expected[("sleep-last", "site", "")] = 2
    # The independent snooze test checks all three documents. None should reload.
    expected[("sleep-clean", "site", "")] = 3
    for page in ("sleep-dirty", "sleep-media"):
        expected[(page, "site", "")] = 2
    expected[("canvas-notes", "site", "")] = 2
    for stage in ("shelf-home", "shelf-2", "shelf-3"):
        expected[stage, "site", ""] = 2
    expected["shelf-1", "site", ""] = 4  # One visit and one Rewind per window mode.
    for path in ("icon-ranked", "icon-root", "icon-inline", "icon-mark.svg", "favicon.ico"):
        expected["icons", "site", path] = 1
    for path in ("icon-retina", "icon-raster", "icon-small", "icon-lines.svg?v=2", "icon-16.png"):
        expected["icons", "site", path] = 1
    expected["icons", "site", "icon-32.png"] = 2
    expected["icons", "site", "icon-bad.png"] = 3
    for stage in SHADOW:
        expected[(stage, "site", "")] = 3
    expected[("redirect-auth", "site", "")] = 1
    expected[("flow-finish", "target", "")] = 1
    expected[("editor", "target", "")] = 1
    expected[("login-callback", "site", "")] = 1
    expected[("controls", "site", "")] = 3
    expected[("zoom-a", "site", "")] = 1
    expected[("zoom-b", "target", "")] = 1
    for stage in ("pin-glance", "pin-password", "pin-edit"):
        expected[stage, "target", ""] = 1
    expected[("zoom-c", "site", "")] = 1
    expected[("settings-zoom", "site", "")] = 1
    expected[("receipt", "site", "")] = 1
    expected[("interrupted", "site", "")] = 1
    for stage in ("reading-draft", "session-editor", "session-left", "session-right"):
        expected[(stage, "site", "")] = 1
    expected[("history-1", "site", "")] = 1
    expected[("history-2", "site", "")] = 1
    expected[("export-page", "site", "")] = 1
    expected[("route-work", "target", "")] = 1
    expected[("nav-1", "site", "")] = 1
    expected[("nav-2", "site", "")] = 1
    expected[("nav-3", "site", "")] = 2
    expected[("reader-article", "site", "")] = 1
    expected[("account-history", "site", "")] = 1
    expected[("reader-short", "site", "")] = 1
    expected.update(("passage", "site", name) for name in QUOTES for _ in range(6))
    expected.update(("passage", "site", name) for name in ("editor", *CITATIONS) for _ in range(3))
    expected.update(("passage", "site", name) for name in ("key-editor", *KEY_PAGES) for _ in range(4))
    expected[("queued", "site", "little")] = 1
    expected[("queued", "site", "little-discard")] = 1
    expected[("queued", "site", "little-attachment")] = 1
    expected[("queued", "site", "pin-editor")] = 1
    expected[("queued", "site", "pin-window")] = 1
    expected[("queued", "site", "folder-editor")] = 1
    expected[("queued", "site", "overview-editor")] = 1
    expected[("queued", "site", "space-editor")] = 1
    expected[("queued", "site", "lookup-editor")] = 1
    expected[("queued", "site", "overview-one")] = 1
    expected[("queued", "site", "library-editor")] = 1
    expected[("queued", "site", "library-cold")] = 1
    expected[("queued", "target", "pin-external")] = 1
    expected[("queued", "site", "selected")] = 1
    expected[("queued", "site", "restore")] = 1
    expected.update(("queued", "site", name) for name in ("source", "73", "36"))
    for stage in PAGES:
        top = "target" if stage == "direct" else "site"
        for name in ("", "control.js"):
            expected[stage, top, name] += 1
        for item in REDIRECTS:
            expected[stage, top, "go-" + item] += 1
        if stage not in FILTERED:
            for item in ITEMS:
                expected[stage, "target", item] += 1
    with ThreadingHTTPServer(("127.0.0.1", 0), Fixture) as server:
        rules = Path(sys.argv[2]).resolve()
        root = rules.parent / "profiles"
        profiles(root, server.server_port)
        (root / "preview.png").write_bytes(ICON_PNG)
        binary = helper(Path(sys.argv[1]).resolve(), root, server.server_port)
        if tuple(map(int, platform.mac_ver()[0].split(".")[:2])) >= (15, 4):
            expected["signin", "target", ""] = 7  # Includes the second regular profile.
            expected["signin?departed", "site", ""] = 1
            expected["signin?locked", "target", ""] = 1
            expected["signin?private", "target", ""] = 1
        server.lock = threading.Lock()
        server.hits = Counter()
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            home = root / "home"
            home.mkdir(mode=0o700)
            proc = subprocess.run([binary, rules, str(server.server_port), root], timeout=90,
                                  env={**os.environ, "CFFIXED_USER_HOME": str(home), "HOME": str(home)})
        finally:
            server.shutdown()
        with server.lock:
            hits = server.hits.copy()
    for stage in PAGES:
        received = sorted(name for s, kind, name in hits if stage == s and kind == "target" and name in ITEMS)
        print(f"{stage}: {len(received)} / {len(ITEMS)} resources from the listed host", *received)
    proc.check_returncode()
    check_profile(root)
    check_daily_login(binary, home)
    check_daily_recovery(binary, home)
    if hits != expected:
        raise AssertionError(f"Missing {expected - hits}, unexpected {hits - expected}")
    print("PASS blocking, direct visit, first-party controls and removal on the same detached WebKit view")
    print("PASS 12 script reads made four requests across two stores and two clears, six regular fetches made two requests")
    print("PASS sleeping article fetched twice total across both history traversals and wake, two visits to each neighbor")
    print("PASS one account-history request across the in-page visit and return")
    print("PASS each popup and opener loaded once per flow without retries or form submissions")
    print("PASS 15 Side Trips with cross-origin popups loaded 15 editors and left all queued shelf links asleep")
    print("PASS original requested once across the Side Trip and two resizes")
    print("PASS one editor load and one request per visited source across three Side Trips in each window mode")
    print("PASS regular and private shelf Rewind fetched only the discarded page again, two queued links stayed unloaded")
    print("PASS saved session fetched both panes and the original editor once each, leaving 98 other pages unloaded")
    print("PASS external launch fetched only the selected links once, with no listed resources")
    print("PASS bookmark and history switches reused one editor request and only selected the cold tab once")
    print("PASS Recently Closed fetched only the requested page once, leaving its workspace neighbor and background restore unloaded")
    print("PASS Little Artery fetched each preview once, with no reload on adoption or extra requests on dismissal")
    print("PASS auto Side Trip fetched the pin and external page once each, no stale or duplicate requests")
    print("PASS folder queue fetched the selected page once, with no requests for the pin or the cold bookmark")
    print("PASS 99 queued destinations, 2 selected and fetched once each, 97 never requested")
    if ("signin", "target", "") in expected:
        assert not (root / "Provider.zip").exists()
        print("PASS synthetic provider made no form submissions and retired its archive")


def daily_use():
    from tempfile import TemporaryDirectory

    base = Path(sys.argv[2]).resolve().parent
    for index in range(10):
        with TemporaryDirectory(dir=base) as folder:
            root = Path(folder)
            home = root / "home"
            home.mkdir(mode=0o700)
            binary = helper(Path(sys.argv[1]).resolve(), root, 49271)
            check_daily_recovery(binary, home)
            check_daily_login(binary, home)
            print(f"Round {index+1} complete", flush=True)


if __name__ == "__main__":
    if sys.argv[3:] == ["--daily-use"]:
        daily_use()
    else:
        main()
