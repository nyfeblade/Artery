# Artery

**Local alpha 0.3.0**

A browser for Apple Silicon Macs built with Blood 0.0.24 and Blood UI. WebKit renders sites. Swift connects the app to macOS. This is a local development build. It is ad-hoc signed, sandboxed and intended for testing. Keep your daily browser and password manager for sensitive sessions.

The window uses off-white, black and Blood red. Open **Artery.app** beside this folder. Start typing in the new-tab field. Plain domains use HTTPS and ordinary queries go to DuckDuckGo on Return. Choose Google or Startpage in **Go → Search Engine**. The browser does not call an AI service.

| Task | Shortcut |
| --- | --- |
| Open the command palette | ⌘K |
| Search open tabs | ⇧⌘A |
| Save or remove the current bookmark | ⌘D |
| Saved pages or recent history | ⌥⌘B or ⌘Y |
| Select the full URL | ⌘L |
| New or close tab | ⌘T or ⌘W |
| Reopen a closed page | ⇧⌘T |
| Back or forward | ⌘[ or ⌘] |
| Reload or stop | ⌘R |
| Cycle through tabs | ⌃Tab or ⇧⌃Tab |
| First eight tabs, last tab | ⌘1–8, ⌘9 |
| Find, next, previous | ⌘F, ⌘G, ⇧⌘G |
| Zoom in, zoom out, reset | ⌘=, ⌘−, ⌘0 |
| New private window | ⇧⌘N |
| Pin or duplicate the current tab | Tabs menu or the sidebar’s ••• button |

## Find your work

Press **⌘K** and type part of a page title, address or command. Move with ↑ and ↓, then press Return. Use Tab or Shift-Tab to cycle categories. On a tab, bookmark or visit, press ⌘K again for actions such as Pin Tab, Copy URL and Remove from History. Escape backs out one level. A click outside dismisses the palette. To search the web, use ⌘L. Palette input stays local.

## What stays on this Mac

The regular window keeps the last 512 unique visited addresses and up to 1,000 saved pages in `library-v1.json`. Automatic history drops the query and fragment. Bookmarks keep the exact link you save. Site titles and paths can still contain sensitive information. A history result may therefore reopen a more general page. **Library → Pause History** stops recording new visits. **Clear History** removes recorded visits and the closed-tab list, leaving open tabs, bookmarks, per-page back lists and site data intact. Private windows have no access to the regular library.

The normal window saves URLs, titles, order, pins and selection in a local JSON file in the app's Application Support container. URLs may include sensitive query strings. WebKit maintains site data separately. Reopening loads the active page first. Other tabs load when selected. Unsaved edits, back lists, login state and live media are not guaranteed to survive quitting. A private window has its own nonpersistent WebKit store and no session file. This does not make network traffic anonymous.

## Build and verify

Use Blood 0.0.24, an Apple Silicon Mac, Xcode with Swift and the macOS SDK, and Python 3 for the local test server. The build uses the pinned Blood UI dependencies in `package.lock`. Fetch them once with `blood pkg fetch` using the pinned compiler. The packaged app includes the compiled library.

```sh
scripts/alpha.sh
```

The alpha command checks the compiler version, runs both Blood test engines, checks the generated interface, exercises a native test window, packages a local app, verifies an isolated sandboxed copy and creates the ZIP. Run `scripts/test.sh --bench` to measure session restore separately. Run `scripts/compare-search.sh` to compare the actual Blood scorer with three Swift variants. See [the measurements](docs/performance.md) for scope and raw results.

The test app has a distinct bundle ID, ephemeral store and loopback fixtures. The packaged app excludes the test harness. Run `scripts/live.sh` separately to exercise up to 100 loaded pages. It consumes significant resources and stops on memory pressure. Results go to `.build`. Do not interpret host memory as total browser memory.

## Development limits

The Mac app has a single regular window plus private windows. There is no password vault, verified third-party sign-in integration, extensions, cloud sync or second rendering engine. Authentication and protected content are unverified. The test server verifies attachment bytes in a temporary folder. The interactive file panel still needs manual validation. The local ad-hoc build uses App Sandbox. Hardened runtime, Developer ID signing, notarization and public distribution remain release work.

## Read the project

- [Product requirements](docs/product.md) and [delivery order](docs/plan.md)
- [How Blood and WebKit work together](docs/blood.md)
- [Compiler pin and migration checks](docs/toolchain.md)
- [Competitive tests and a possible independent engine](docs/competition.md)
- [Architecture and platform constraints](docs/architecture.md)
- [Performance measurements and limitations](docs/performance.md)
