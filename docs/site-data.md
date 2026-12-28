# Manage Site Data

Press **⌘K**, type **site data**, then press Return. In the standalone Blood build, the same picker opens from **Browse → Manage Site Data…**. The desktop alpha uses **Library → Manage Site Data…**. Both support the **•••** menu. It works on a blank tab, inside a private window and on a loaded page.

The current site appears first when it has a matching entry. Filter by domain or category, then select a site with a click or Return. Use the arrow keys or Tab to select an action. Escape steps back. Artery presents a Mac confirmation sheet with Cancel as the default.

| Action | Removed | Kept |
| --- | --- | --- |
| Clear Cache Only | WebKit’s memory and disk caches for this group | Login cookies, local storage, offline caches and visits |
| Clear Website Data | Listed website storage, cookies and caches | Artery history and recently closed tabs |
| Remove Visits | Matching history entries and closed tabs available for reopening | Website data |
| Forget Site | Both website data and matching visits | Bookmarks, pins, open tabs and files |

Only actions that apply to the chosen group appear. If a site is misbehaving, clearing just the cache first can preserve your login. Removing website data may sign you out and discard unsynced offline work.

In [Artery Blood 0.84](blood-host.md#find-a-closed-tab), removing visits applies to closed tabs in every workspace in this window. It also drops any Rewind layout containing a matching URL or pin home, so undo cannot bring the page back. A closed pin on a different site loses only its matching home address.

## Scope and limits

- Artery uses [WebKit’s website records](https://developer.apple.com/documentation/webkit/wkwebsitedatarecord) as the groups for stored website data. A group can include multiple hosts, schemes and ports. The per-site picker uses [record-specific removal](https://developer.apple.com/documentation/webkit/wkwebsitedatastore/removedata%28oftypes%3Afor%3Acompletionhandler%3A%29?language=swift) on the window’s own store. It makes no global, date-based deletion request.
- Website data includes cookies, session and local storage, IndexedDB, WebSQL, fetch caches, service workers, file system data, media keys, device ID hash salts, and the disk and memory caches exposed by the adapter. Artery omits unrecognized or ambiguous record names. A record name uses the ASCII form of its host. The picker receives categories and counts without fetching cookie values or reading page storage.
- For visits, the picker uses the longest matching WebKit group on a complete domain label. It handles numeric addresses exactly. When WebKit has no corresponding record, the history row is for that host only. Artery removes only the exact hosts represented in the confirmed group. Private windows have their own site data and in-memory closed tabs. They do not read the regular library.
- Open pages can write new data immediately. The picker checks WebKit again after removal and reports remaining data. Close the relevant tabs first if they keep recreating it. Clearing a site keeps open tabs, their back lists, bookmarks, downloads and separate extension storage. It cannot remove server-side information or records in other applications.
- Before applying an action, Artery checks the window, selection, page revision, group, operation, affected host list and relevant counts or types again. It asks for another review if those checks change. A failed history file write stops the combined action before the request to WebKit. The library and WebKit are independent stores. A crash between writes or incomplete WebKit removal can leave one step committed.

## Clearing the browser cache across sites

In the standalone Blood app, **Browse → Clear Browser Cache…** is a separate command. The [WebKit adapter](../native/site_records.blood) requests all dates for exactly two cache types, disk and memory. It uses only the store bound to the reviewed window. Regular workspaces share a store. Each private window has its own. The command never requests offline Cache Storage or cookie removal.

The confirmation has Cancel as the default. A changed store invalidates the review. After clearing, Artery checks whether WebKit still reports cache records. Sites can repopulate the cache immediately. The command neither estimates disk space nor scans profile files.

One loopback test still received a cached response after removal of the only record WebKit reported. The per-site command stays limited to the chosen group. If one page still looks stale, use **⇧⌘R** to bypass its cache. The [store-wide checks](blood-host.md#086-verification) verify the versions actually served after clearing.

## Standalone Blood build

The [Blood host guide](blood-host.md#manage-site-data) shows the live picker at the minimum window size. Run `scripts/blood-host.sh --test` for the full suite, or use the isolated site check with an existing build.

```sh
python3 tests/blood_sites.py ".build/Artery Blood.app"
```

The [loopback driver](../tests/blood_sites.py) and [app checks](../native/site_checks.blood) exercise regular and private windows with two hosts. The test selects buttons on real confirmation sheets in a disposable sandbox. [Results](results/blood-host/0.24/sites.log) include a failed history write, reloading the same address while the dialog is open, replacement of a visit without changing its host or count, and a late reply after reopening the picker.

## Desktop alpha verification

Build with `scripts/build.sh --release --test` and run `ARTERY_SITES=1 python3 tests/web.py` on an Apple Silicon Mac. [SiteTests.swift](../tests/SiteTests.swift) runs in its own sandbox using a fresh named WebKit store, a temporary library and an independent private store. The local page sets synthetic cookies and storage markers and loads a cacheable resource. The test supplies responses to the actual alert model programmatically. It never opens the everyday profile.

[Release checks](results/alpha-0110/checks.txt) include cancellation, a stale choice, changed history, cache-only removal, an unwritable history destination, preservation of another site, closed-tab behavior, saved bookmarks, the private store and shutdown. [Blood tests](../core/site_data_tests.blood) cover host extraction, lookalike boundaries, retention of open work and bookmarks, and action eligibility.

The fixture uses two loopback hosts. Real-world federated sign-ins, large and partitioned stores, offline apps, persistent writes by active sites, VoiceOver and live keyboard behavior in the confirmation sheet still need separate testing.
