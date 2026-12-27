# Where Blood runs

Artery uses Blood 0.0.24 for its main window, input, tab strip, navigation rules and session model. WebKit renders sites. Swift starts the macOS process and connects those two parts to the operating system.

[The build](../scripts/build.sh) compiles the Blood package into a native arm64 library inside the app at `Contents/Frameworks/libArtery.dylib`. A generated C header describes the calls from Swift. The local build signs the library and the bundle separately. There is no interpreter or server to start.

The [separate Blood executable](blood-host.md) takes over from the Swift layer for a temporary browsing session. It links the core into the executable and registers its own menu and navigation callbacks. The descriptions below refer to the desktop alpha unless otherwise specified.

## Follow a keystroke

1. [desktop.blood](../core/desktop.blood) opens a standard macOS window with Blood’s `ui.Window`. It polls input, updates a typed scene and presents the Metal drawing. [home.blood](../core/home.blood) draws the new-tab artwork and search field. [chrome.blood](../core/chrome.blood) lays out the sidebar, tabs, toolbar buttons and location editor.
2. Typing changes a Blood `ui.TextField`. Return queues a navigation request. [Window.swift](../mac/Window.swift) drains requests once Blood has finished handling the input. The location field sends no network traffic as you type.
3. [Bridge.swift](../mac/Bridge.swift) passes the submitted text to `artery_destination` as UTF-8. [navigation.blood](../core/navigation.blood) recognizes local sites and schemes, supplies HTTPS for ordinary hosts, rejects unsafe pastes and encodes searches. Foundation checks the final URL.
4. [Page.swift](../mac/Page.swift) loads the site in a WKWebView next to the Metal view. WebKit handles HTML, CSS, JavaScript and network requests. [page.blood](../core/page.blood) decides which navigation actions the host may allow. AppKit handles the system menu bar, the find bar and native file dialogs. Blood draws the [three-dot menu](../core/options.blood) and [notifications](../core/notice.blood).
5. [Session.swift](../mac/Session.swift) relays page changes by tab ID through [bridge.blood](../core/bridge.blood). [session.blood](../core/session.blood) ignores updates to retired tabs. When the projection changes, the next UI pass updates the Blood widgets.
6. Blood serializes the session. [SessionFiles.swift](../mac/SessionFiles.swift) commits the primary file and a recovery copy. [recovery.blood](../core/recovery.blood) waits for a deliberate choice before loading a site after a crash. Private windows have no session file.

## Change the layout

[customize.blood](../core/customize.blood) draws the Appearance panel. [top_bar.blood](../core/top_bar.blood) draws the 44-point adaptive bar and the alternative horizontal layouts. [appearance.blood](../core/appearance.blood) defines colors and page dimensions for all three layouts. The host calls those same functions to place WebKit and Find. [Appearance.swift](../mac/Appearance.swift) reads macOS display preferences and stores three numbers for the chosen mode, layout and last expanded layout. It applies settings across windows without transferring a page or tab between them.

[pins.blood](../core/pins.blood) lays out up to six pinned tabs by stable ID. [PinIcons.swift](../mac/PinIcons.swift) reads icons from live pinned pages in an isolated WebKit world. It limits responses to 128 KiB, omits credentials and referrers, rejects cross-origin URLs and redirects, and returns 40 × 40 RGBA pixels. The window releases old textures after navigation, unpin or close. Missing icons keep their local fallback. The list and keyboard reveal calculation both skip the visible tiles.

[AdaptiveTests.swift](../tests/AdaptiveTests.swift) checks the WebKit theme and CSS fallback, switching, focus, resizing, navigation, overflow and the rendered seam. Its two previews use the actual offscreen Metal frame and a WebKit snapshot of [a local fixture](../tests/toolbar.html) placed at the page bounds. Native window buttons are outside those two layers.

## Follow two pages

[Split View](../core/split.blood) links stable tab IDs inside the Blood window. The selected tab still owns commands and keyboard focus. The second tab keeps its own live WebKit view. The [paired toolbar](../core/split_view.blood) uses the same width calculation as the [Mac surface](../mac/SplitView.swift) to keep each host aligned with its page. The split picker reuses the command index and excludes the current tab, empty tabs and browser commands.

The [model and layout tests](../core/split_tests.blood) cover pairing, reassignment, closing, pinning, search and the minimum window size. The [native tests](../tests/SplitTests.swift) drive both pages, inspect their drafts, drag the divider, exercise the address field and find the last tab among 1,000 restored records. Run `ARTERY_SPLIT=1 python3 tests/web.py` after building the test app.

## Follow a sign-in

[Sign-in policy and layout](../core/sign_in.blood) share a small set of inputs. The Mac host asks the system matcher about a destination, then passes flags to Blood for the frame, action, destination and current request. Blood chooses whether to block the navigation, load it or return a callback to the app. Only the displayed site origin and window state reach the toolbar. [Policy tests](../core/sign_in_tests.blood) cover the decisions and minimum window layout. The [WebKit checks](sign-in.md#mac-app-sign-in) exercise redirects and cancellation.

## Review device access

[MediaAccess.swift](../mac/MediaAccess.swift) owns the pending reply. [PageCapture.swift](../mac/PageCapture.swift) observes the two capture states. Blood receives a ticket, display origin and device masks in [media.blood](../core/media.blood). [media_view.blood](../core/media_view.blood) draws the prompt, toolbar indicator and review list. A user action returns the ticket to the host, which checks the requesting page again. [MediaTests.swift](../tests/MediaTests.swift) injects decisions and state changes without asking for real devices.

## Follow a site choice

[site_data.blood](../core/site_data.blood) extracts visit hosts, builds the local site list and decides which actions apply. [SiteData.swift](../mac/SiteData.swift) maps those hosts to WebKit records, assigns temporary IDs and handles the native confirmation. The desktop receives the list only at a synchronization boundary. Blood prepares a candidate library before the host commits changes to disk. The app removes the matching visits and undo entries in memory after that write succeeds. See [site controls](site-data.md).

## Follow a bookmark

The [Mac host](../mac/Bookmarks.swift) asks for a file and passes [parsed values](../mac/BookmarkHTML.swift) to Blood. [The import plan](../core/bookmark_import.blood) owns duplicate checks, limits and undo. [Blood UI](../core/bookmark_review.blood) shows the affected rows. Only confirmation requests a candidate archive. [BrowserLibrary](../mac/Library.swift) saves it before installing the result.

[Search](../core/search.blood) keeps prepared rows for collections of at least 256 saved pages. Approval of a large import or removal prepares the rows immediately. Other saved-page changes discard the index. Ordinary startup leaves indexing to the first search. Tab titles, recency, commands and history refresh whenever the palette opens.

## Follow a file

[downloads.blood](../core/downloads.blood) draws up to four rows at a time, tracks the selected download by ID across updates, and maps keys and clicks to explicit actions. [Transfers.swift](../mac/Transfers.swift) retains the WebKit objects in the originating window and validates each operation against its current status. Local paths stay in the Mac adapter. A timer samples progress four times a second only while a saving transfer and its panel are both present. [Files.swift](../mac/Files.swift) owns the WebKit navigation and file input callbacks. See [file tests](files.md).

## Follow a tab

Blood selects a neighbor on close and keeps a bounded undo list in memory. Reopening assigns a fresh ID so late page events cannot overwrite the new tab. Restoration checks schema, unique IDs, selection, sizes, pin order and schemes. The Mac adapter creates the selected view first. Other restored views load on demand.

## Follow a command

1. macOS routes ⌘K to [Commands.swift](../mac/Commands.swift). [Main.swift](../mac/Main.swift) ends the current input batch while leaving subsequent keys in the AppKit queue. The window saves the responder and opens the palette between `artery_poll` and `artery_render`. That keeps the focus change in the first frame without reentering a borrowed Blood desktop. The pinned UI host queues 16 text commits per window. While a Blood field has focus, Artery drains at most eight key downs per batch, with up to eight batches per frame.
2. [search.blood](../core/search.blood) builds a local list of tabs, actions and entries from [library.blood](../core/library.blood). It computes searchable labels once at opening. Query strings and fragments are absent from address matching. A private window includes only its own tabs and available commands.
3. [palette.blood](../core/palette.blood) maintains the query, selection, scope and nested actions. [palette_view.blood](../core/palette_view.blood) draws the overlay and its visible rows. Input never needs to enter the underlying page.
4. In All, [navigation.blood](../core/navigation.blood) recognizes an address using the same rules as the location field. A temporary first result carries the complete URL, while its label omits the query and fragment. Each change removes the prior temporary result before ranking. Ordinary text stays in local search.
5. Return emits an action. Tab actions carry a stable ID that the host checks again before dispatch. Escape restores the previous focus. The scene reuses unchanged sidebar rows across query edits.

[CommandTests.swift](../tests/CommandTests.swift) posts events into a test window with synthetic addresses and an isolated WebKit store. It exercises menus, keyboard, pointer, disk and page behavior. [PaletteURLTests.swift](../tests/PaletteURLTests.swift) queues a shortcut, the entire address and Return before drawing. It also checks that a focused WebKit text area receives no text from the shortcut burst. Run `ARTERY_URLS=1 python3 tests/web.py` after building the test app.

## What the boundary buys us

The session model has its own handle, separate from the live desktop. AppKit can deliver a WebKit callback during a Blood input poll without borrowing the same desktop twice. The desktop holds the window services. The navigation and session rules can run in both test engines without opening a window.

This is a browser built with Blood and Blood UI, with a Swift platform layer and Apple’s WebKit engine. JavaScript performance depends on WebKit. Only [browser measurements](performance.md) can tell us how quickly a user can resume work.
