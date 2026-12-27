# Artery Blood 0.17.0 for macOS

This is a working development build of Artery with a Blood entry point and a Blood implementation of the Mac host. It runs on Apple Silicon Macs with macOS 15 or later. Open **Artery Blood.app** alongside the desktop alpha. The app is sandboxed, signed locally and unnotarized. Use test pages and synthetic data only.

## Try it

Press **⌘K**, enter a URL and press Return. Press **⌘T** to open another tab, then **⌘L** to enter its address. Type part of the first page’s title in ⌘K to switch back. **⌘W** closes a tab. **⇧⌘T** reopens the address. The Browse menu also offers pinning, zoom, back and forward. Choose **Appearance** or search for **Use Top Tabs** to change the layout.

The first window is now **regular**. ⌘D adds or removes a bookmark. Use ⌥⌘B for saved pages and ⌘Y for history. Search either in ⌘K. Use ⌘K again with a result selected for actions on that item. ⇧⌘N opens a private window. Each private window starts with its own temporary WebKit data store, one blank tab and no access to the regular library. Launch with `--private` to start directly in a temporary window. Websites can still see requests. A search submitted from the location field goes to DuckDuckGo. Filtering in ⌘K runs locally.

## What survives a restart

The regular window has its own sandbox, `dev.artery.bloodhost`. It does not read the desktop alpha’s profile. WebKit manages regular site data separately. Artery saves local, readable JSON in the container’s `Library/Application Support/Artery` folder.

- `window-v1.json` records tabs, their order, pins, current selection, theme and layout. A normal restart loads just the selected page. Tabs retain their last committed address. Form drafts, back lists, page zoom and closed-tab undo are in memory only.
- `library-v1.json` records up to 10,000 bookmarks and 512 recent addresses. History excludes query strings and fragments. Bookmarks and tabs can include full URLs with sensitive parameters. There is no password vault.
- Both archives have a `.recovery` copy and a 16 MiB limit each. A valid primary takes precedence. Artery preserves damaged bytes in `.unreadable.*` files before replacing them. Copies, including temporary files left by interrupted writes, may retain older data. Quit before moving files.
- A one-byte `window.open` file signals an interrupted session. The next launch pauses a selected page until Return, **Open Tab** or a tab choice. ⌘T starts a new tab. Quitting while still paused keeps the prompt for the next launch.
- The regular window holds an exclusive lock. A second regular instance cannot overwrite the session. The app refuses symlinks, extra hard links, oversized files and special files. Unexpected changes during a session can stop saves. An inaccessible profile can leave changes unsaved.

[Profile handling](../native/profile.blood) checks for changes and coalesces edits for 400 ms. A single Blood worker on multicore systems validates and encodes a snapshot, compares previous contents, and [stages each replacement](../native/files.blood) with owner-only permissions. Quit waits for an outstanding write before saving newer edits. The primary and its mirror are replaced separately. A crash can lose the latest edits or leave an older mirror. The tests simulate process death. Power loss and disk failure remain untested.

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

The script stages a fresh copy of the shared core and the Blood host with the pinned dependency lock, checks and builds it, inspects linked libraries, signs the app and runs the keyboard and profile tests when requested. Test input is posted to this application’s own event queue. The [keyboard fixtures](../tests/blood_host.py) use temporary web data. The [profile fixtures](../tests/blood_profile.py) run a separate signed copy with a unique test identifier. They use a local HTTP server and [in-app checks](../native/smoke.blood) to exercise clean and interrupted restarts, private browsing, local storage, file damage and concurrent launches. The profile tests delete the synthetic Artery folder on success. macOS can retain test containers and WebKit caches.

Use a test Mac with sufficient memory for the loaded-page workload. It stops when macOS signals memory pressure. Run counts separately.

```sh
exe=".build/Artery Blood.app/Contents/MacOS/ArteryBlood"
python3 tests/blood_host.py "$exe" 2
python3 tests/blood_host.py "$exe" 10
python3 tests/blood_host.py "$exe" 100
```

## Results on one M1 Pro

The signed app passed three consecutive keyboard runs with synthetic AppKit events for ⌘K, URL typing, Return, ⌘T, ⌘L, ⌘W, ⇧⌘T and Escape. The fixture also checks menu actions, Unicode titles, selection without reload, zoom and layout changes. [Executable inspection](results/blood-host/0.17/linkage.txt) shows an arm64 Mach-O with a macOS 15 minimum and direct AppKit and WebKit linkage.

The [packaged profile test](results/blood-host/0.17/profile.log) restored a 100-tab session with six pins and tab 42 selected. WebKit created one live view. The server received only the selected page request. A separate interrupted two-tab session made no page request until Return. When a private window opened with ⇧⌘N, it could not read the regular page’s local storage. Its test navigation and tab changes left the regular archive unchanged.

The live workload uses a temporary window and loads a different local URL in each tab. A textarea value and DOM marker live only in the page. After detachment and reattachment, two animation callbacks run before the page checks both values and changes its title. The timer stops when Blood observes that title. Selection time measures just the native tab action. The test uses a 6 ms input wait and selects tabs by ID. It does not time physical keyboard input or actual display presentation.

| 100 loaded pages, ms | Selection p95 | Through page confirmation, median | p95 | Worst |
| --- | ---: | ---: | ---: | ---: |
| [Packaged app](results/blood-host/0.17/blood-final-100.json) | 0.70 | 22.59 | 42.00 | 108.98 |
| [Extracted ZIP, run 2](results/blood-host/0.17/blood-repeat-2.json) | 0.76 | 22.70 | 58.14 | 115.98 |
| [Extracted ZIP, run 3](results/blood-host/0.17/blood-repeat-3.json) | 0.71 | 22.91 | 42.09 | 75.56 |

All 300 switches preserved the drafts and markers with a single navigation commit and finish for each tab. One of the three runs missed the 50 ms p95 goal. The slower tail still needs investigation. The [previous release](results/blood-host/blood-repeat-2.json) also had a run over the goal. The [two-page](results/blood-host/0.17/blood-final-2.json) and [ten-page](results/blood-host/0.17/blood-final-10.json) runs are small functional checks. These same-origin fixtures do not establish a performance advantage over Swift or other browsers.

## Before replacing the desktop alpha

Keep the desktop alpha available while bringing over find on page, split panes, site icons, data clearing, bookmark transfers, file dialogs, downloads, media permissions, extension access and system sign-in. Test native navigation policy, popup and error handling, accessibility, input methods, keyboard layouts and actual websites. Verify real password-manager and passkey flows separately. The development build makes no claim of safe everyday use or speed superiority.
