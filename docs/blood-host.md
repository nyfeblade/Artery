# Artery Blood for macOS

This is a working development build of Artery with a Blood entry point and a Blood implementation of the Mac host. It runs on Apple Silicon Macs with macOS 15 or later. Open **Artery Blood.app** alongside the desktop alpha. The app is sandboxed, signed locally and unnotarized. Use test pages and synthetic data only.

## Try it

Press **⌘K**, enter a URL and press Return. Press **⌘T** to open another tab, then **⌘L** to enter its address. Type part of the first page’s title in ⌘K to switch back. **⌘W** closes a tab. **⇧⌘T** reopens the address. The Browse menu also offers pinning, zoom, back and forward. Choose **Appearance** or search for **Use Top Tabs** to change the layout.

This build has one temporary window with a separate app identifier, `dev.artery.bloodhost`. It creates a nonpersistent WebKit data store. It does not load the alpha’s session or save tabs, preferences, bookmarks or history across launches. Websites can still see network requests. A search submitted from the location field goes to DuckDuckGo. Ordinary filtering in ⌘K runs locally.

## How it works

- [main.blood](../native/main.blood) starts a Blood UI window, controls the app event loop and releases each frame’s temporary native objects. [window.blood](../native/window.blood) attaches the selected WebKit view alongside the Metal surface. Switching tabs detaches the old view while keeping the live document. The command palette temporarily hides the page.
- [cocoa.blood](../native/cocoa.blood) declares the Objective-C classes, messages and native functions. [events.blood](../native/events.blood) registers the menu target and navigation delegate. Their callbacks queue events until the current AppKit poll returns. [pages.blood](../native/pages.blood) handles URLs, titles, view lifetimes and page colors.
- [commands.blood](../native/commands.blood) consumes typed requests from the existing [Blood UI](../core/chrome.blood). The tab model, navigation parser, appearance, zoom rules and command search share code with the desktop alpha. The native target omits commands whose platform behavior still lives in Swift.
- The compiler builds a single executable. Artery’s host and interface code in this target are Blood. The official Blood UI package has Objective-C platform sources. Apple provides AppKit, WebKit, Metal and other system frameworks. Artery does not implement its own web engine here.

Blood 0.0.24 rejected the fetched `objc` package’s class-builder functions because they require `std.Unsafe`. The host uses the compiler’s Objective-C bindings and a local list of permitted symbols. Native message signatures, ownership and callback lifetimes require review. The desktop alpha still uses its separate Swift host.

## Build and verify

Use the official Blood 0.0.24 compiler, the macOS SDK and command line tools. Python 3 is needed for the test server. The build uses the existing app icon. No Swift compilation or Rust toolchain is required.

```sh
blood pkg fetch
scripts/blood-host.sh --test
open ".build/Artery Blood.app"
```

The script stages a fresh copy of the shared core and the Blood host with the pinned dependency lock, checks and builds it, inspects linked libraries, signs the app and runs the keyboard tests when requested. Test input is posted to this application’s own event queue. See [the loopback fixtures](../tests/blood_host.py) and [the checks](../native/smoke.blood).

Use a test Mac with sufficient memory for the loaded-page workload. It stops when macOS signals memory pressure. Run counts separately.

```sh
exe=".build/Artery Blood.app/Contents/MacOS/ArteryBlood"
python3 tests/blood_host.py "$exe" 2
python3 tests/blood_host.py "$exe" 10
python3 tests/blood_host.py "$exe" 100
```

## Results on one M1 Pro

The signed app passed three consecutive keyboard runs with synthetic AppKit events for ⌘K, URL typing, Return, ⌘T, ⌘L, ⌘W, ⇧⌘T and Escape. The fixture also checks menu actions, Unicode titles, selection without reload, zoom and layout changes. [Executable inspection](results/blood-host/linkage.txt) shows an arm64 Mach-O with a macOS 15 minimum and direct AppKit and WebKit linkage.

The live workload loads a different local URL in each tab. A textarea value and DOM marker live only in the page. After detachment and reattachment, two animation callbacks run before the page checks both values and changes its title. The timer stops when Blood observes that title. Selection time measures just the native tab action. The test uses a 6 ms input wait and selects tabs by ID. It does not time physical keyboard input or actual display presentation.

| 100 loaded pages, ms | Selection p95 | Through page confirmation, median | p95 | Worst |
| --- | ---: | ---: | ---: | ---: |
| [Packaged app](results/blood-host/blood-final-100.json) | 0.68 | 22.99 | 29.81 | 95.41 |
| [Extracted ZIP, run 2](results/blood-host/blood-repeat-2.json) | 0.71 | 23.25 | 70.04 | 115.64 |
| [Extracted ZIP, run 3](results/blood-host/blood-repeat-3.json) | 0.67 | 22.72 | 36.07 | 89.44 |

All 300 switches preserved the drafts and markers with a single navigation commit and finish for each tab. One final run missed the 50 ms p95 goal. An [earlier development build](results/blood-host/early-100.json) also missed it at 56.36 ms. The [two-page](results/blood-host/blood-final-2.json) and [ten-page](results/blood-host/blood-final-10.json) runs are small functional checks. These same-origin fixtures do not establish a performance advantage over Swift or other browsers.

## Before replacing the desktop alpha

Keep the current default target until the new host has equivalent recovery and profile handling, persistent library, private-window isolation, split panes, file dialogs, downloads, media permissions, extensions and system sign-in. Test native navigation policy, popup and error handling, accessibility, input methods, keyboard layouts and actual websites. Verify real password-manager and passkey flows separately. The development build makes no claim of safe everyday use or speed superiority.
