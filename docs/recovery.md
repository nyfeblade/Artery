# Recovering a window

After a normal quit, Artery opens the selected page. The other tabs stay unloaded until you choose one. After an interruption, Artery pauses the selected page as well. This prevents a page that just brought down the browser from immediately reloading.

**Return** or **Open Tab** loads the selected page. You can choose another tab in the sidebar, in the top strip or with ⌘K. **⌘T** starts a fresh tab and keeps the recovered ones. If you close the window while it is still asking, the next launch asks again. A selected blank tab already has no page to load and opens directly. A link sent from another app opens separately when recovery is waiting.

## Where to look

Choose **File → Show Session Folder in Finder** or type “recovery files” in ⌘K in a regular window. Artery stores the following in its Application Support container.

| File | Purpose |
| --- | --- |
| `window-v1.json` | Latest committed tab order, active tab, titles, addresses, pin flags and next identifier |
| `window-v1.json.recovery` | Second copy of the same snapshot after a successful save |
| `window-v1.json.pending` | Temporary file used to replace each copy |
| `window-v1.json.open` | Empty after clean shutdown, one byte while open or after an interruption |
| `*.unreadable-<unique ID>` | Preserved bytes from a file that failed validation and needed replacement |
| `library-v1.json` | Separate bookmarks and history archive |

Session files can include full URLs with sensitive queries. The JSON and preserved files are local, readable text. Keep them private. Closing a tab removes it from both ordinary copies on the next successful save. A copy preserved after damage can still contain older entries. These preserved files stay until you delete them. Clear History leaves tab files alone. Quit Artery before moving any files and keep a copy if you may need them for recovery. Deleting just the main file can make Artery offer the recovery copy.

A private window creates none of these files and cannot open the regular session folder through Artery. Website data has its own WebKit lifecycle. Tabs here do not include typed drafts, document state, back lists, zoom, live media, closed-tab undo, passwords or extension permissions.

## What happens on failure

1. A regular window takes an exclusive advisory lock and checks the previous open marker. A second writer gets an unsaved window with a warning. Opening a file that is unreadable, oversized, a symlink or an unexpected file type leaves the session read-only. Artery can still present a valid alternative copy.
2. The Mac host checks the complete JSON shape and URLs. Blood checks the version, IDs, selection, pin order, address scheme and limits. Both models must agree. A valid primary wins even if a more recent write was being prepared. Next comes the mirror. A complete staged file is a last resort when neither committed copy is usable.
3. If both ordinary files are damaged, Artery opens a blank window. Quitting without edits leaves the originals in place. Before saving new work over malformed data, Artery keeps a separate copy of those bytes. It stops the save if that copy fails or the files have changed unexpectedly.
4. Changes wait 400 ms after the latest edit before autosave. Blood serializes on the main thread. One serial background queue handles ordinary file comparisons, staging and renames. Quit waits for that queue and flushes the latest state. Only successful shutdown after a recovery decision clears the marker.

The session limit is 20,000 tabs and 16 MiB of serialized data. The live tab list can keep working if it outgrows the save limit. A warning persists until the next successful save. Close some tabs to reduce the size. If storage is unavailable, keep the window open while resolving the issue. Recent unsaved changes can be lost on a crash. A second copy on the same disk cannot protect against loss of that disk.

## Evidence

[Recovery tests](../tests/Recovery.swift) run in a separate test app against disposable files and loopback pages. Four child processes terminate by signal at controlled write boundaries. Tests also cover concurrent writers, bad copies, large sessions, a blocked background write during quit, recovery with keyboard and pointer, and private-window isolation. The directory command is checked with an injected handler to avoid opening Finder. [Release checks](results/alpha-070/checks.txt) record the results.

The test cuts simulate a browser process dying. They do not simulate loss of power, filesystem failure, a real out-of-space device, repeated hardware faults or a multi-week browsing workload. The two file replacements happen separately. Before the second completes, the mirror can still be one save behind.
