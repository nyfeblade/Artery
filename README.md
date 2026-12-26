# Artery

**Local alpha 0.1.0**

A native WebKit browser for Apple Silicon Macs with a Blood core and an AppKit host. This is a local development build. It is ad-hoc signed, sandboxed and intended for testing. Keep your daily browser and password manager for sensitive sessions.

Open **Artery.app** beside this folder. Start typing in the new-tab field. Plain domains use HTTPS and ordinary queries go to DuckDuckGo on Return. Choose Google or Startpage in **Go → Search Engine**. The browser does not call an AI service.

| Task | Shortcut |
| --- | --- |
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
| Pin, duplicate or close a tab | Secondary-click its row |

The normal window saves URLs, titles, order, pins and selection in a local JSON file in the app's Application Support container. URLs may include sensitive query strings. WebKit maintains site data separately. Reopening loads the active page first. Other tabs load when selected. Unsaved edits, back lists, login state and live media are not guaranteed to survive quitting. A private window has its own nonpersistent WebKit store and no session file. This does not make network traffic anonymous.

## Build and verify

Use Blood 0.0.24, an Apple Silicon Mac, Xcode with Swift and the macOS SDK, and Python 3 for the local test server. No third-party runtime package is required.

```sh
scripts/alpha.sh
```

The alpha command checks the compiler version, runs both Blood test engines, checks the generated interface, exercises a native test window, packages a local app, verifies an isolated sandboxed copy and creates the ZIP. Run `scripts/test.sh --bench` to measure session restore separately.

The test app has a distinct bundle ID, ephemeral store and loopback fixtures. The packaged app excludes the test harness. Run `scripts/live.sh` separately to exercise up to 100 loaded pages. It consumes significant resources and stops on memory pressure. Results go to `.build`. Do not interpret host memory as total browser memory.

## Development limits

The Mac app has a single regular window plus private windows. There is no password vault, verified third-party sign-in integration, extensions, cloud sync or second rendering engine. Authentication and protected content are unverified. The test server verifies attachment bytes in a temporary folder. The interactive file panel still needs manual validation. The build uses a local ad-hoc signature and has not been notarized or distributed.

## Read the project

- [Product requirements](docs/product.md) and [delivery order](docs/plan.md)
- [How Blood and WebKit work together](docs/blood.md)
- [Compiler pin and migration checks](docs/toolchain.md)
- [Competitive tests and a possible independent engine](docs/competition.md)
- [Architecture and platform constraints](docs/architecture.md)
- [Performance measurements and limitations](docs/performance.md)
