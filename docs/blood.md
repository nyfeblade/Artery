# Where Blood runs

The app is a single arm64 executable. The Blood compiler emits a static library and generates a C header for Swift. The linker includes the Blood code in the executable. Calls stay inside the browser process. There is no local server, interpreter or JavaScript bridge to the core.

```sh
blood build artery --release --emit staticlib \
    --emit-header .build/ArteryCore.h -o .build/libartery.a
```

## Follow a URL through the code

1. Press Return in the address field. AppKit calls `Browser.submit` in [Window.swift](../mac/Window.swift).
2. [Bridge.swift](../mac/Bridge.swift) borrows UTF-8 bytes for one call to `artery_destination`. Blood receives a read-only byte slice and a separate writable output buffer. It reports the size needed if the buffer is too small.
3. [navigation.blood](../core/navigation.blood) trims input, recognizes local sites and explicit schemes, picks HTTPS for ordinary hosts, rejects unsafe pastes and encodes a search when appropriate.
4. Foundation validates the URL. [Page.swift](../mac/Page.swift) passes the request to a WKWebView. WebKit owns HTML, CSS, JavaScript, TLS, network and its content processes.
5. The view reports changes. [Session.swift](../mac/Session.swift) projects those changes onto native controls and calls `artery_update` with the current tab ID. [bridge.blood](../core/bridge.blood) looks up the owning window. [session.blood](../core/session.blood) accepts the change only for an existing ID.
6. For an ordinary window, Swift coalesces writes. Blood serializes the session. Foundation atomically replaces the file in the app container. Private windows have no session file.

## Follow a tab

Closing calls `artery_close`. Blood removes the tab, chooses its neighbor and retains a bounded undo list in memory. Reopening issues a fresh ID so late events from the old page cannot overwrite the new one. When restoring a window, Blood checks the schema, unique IDs, selection, sizes, pin order and schemes. The Mac host creates the active view first. Selecting another tab creates its view on demand.

## Limits of this split

This build has a substantial Swift layer. It handles the application entry point, views, menu wiring, event forwarding, Apple framework calls, file I/O and a cached projection of Blood state. The core is real compiled Blood. The renderer is Apple's. This design makes it possible to test browser behavior without a desktop and to investigate a second rendering adapter later. It gives no inherent win on JavaScript performance. Measure whole interactions before drawing performance conclusions.
