# Moving saved pages

In a regular window, choose **Library → Import Bookmarks…** or type **Import Bookmarks** in ⌘K. Choose an HTML bookmark export from your other browser. Artery shows the number of new pages, skipped links, duplicates and any overflow. Each row shows the title, host and folder path. Left and right arrows or Page Up and Page Down move four entries at a time. Escape cancels. To confirm with the keyboard, press Tab and Return. No sites open during review.

Find a page by typing a folder name, title, host or path into ⌘K. Use **⌥⌘B** to search saved pages alone. Artery uses the complete saved URL when you open the result. Its address label drops queries and fragments. Titles and folder names may still contain personal information.

In the standalone Blood app you can [rename a bookmark](blood-host.md#rename-a-bookmark) after import. The next export includes your name for the page. Renaming a page keeps it in its original batch for **Undo Last Bookmark Import…**.

**Library → Export Bookmarks…** saves a new HTML file. Choose an unused name. Anyone with access to that file may see full links with sensitive query strings or fragments. The export includes saved URLs, titles and folders. It excludes history, passwords, cookies, open tabs, site icons and private-window data.

## What changes on approval

- Artery keeps existing saved pages and their titles. For duplicate addresses in the file, the first supported occurrence wins. Comparison uses URL strings after Foundation parses the addresses. Two queries, fragments or trailing slash variants can identify distinct addresses.
- A change to saved pages during review invalidates the preview. Visits can continue. The new archive includes current history. The host writes the candidate before changing the live library. A failed write leaves the existing library in use.
- **Undo Last Bookmark Import…** opens a second review. Confirmation removes only the pages still marked as part of that batch. If you remove and save one yourself, it stays. The marks survive a restart. A later nonempty import replaces the previous undo opportunity. Cancellation or a file of duplicates leaves it intact.
- Private windows have no import, export or undo access. Older library records open as ungrouped, manually saved pages.

## Standalone Blood app

Artery Blood 0.25.0 has its own [Library menu and review](blood-host.md#move-bookmarks) and stores its library separately. Its [Blood host](../native/bookmarks.blood) uses a [Blood parser adapter](../native/bookmark_html.blood), the Mac system libxml2 and the shared review model. It checks both disk snapshots before changing the profile. The selected input must be a singly linked regular file. Long runs of DT entries without closing tags are supported. The [standalone tests](results/blood-host/0.25/bookmarks.log) include canceling the native panels, editing during review, duplicate-only reimport and the 10,000-page limit. The Swift implementation and its encoded batch limit below apply to the earlier desktop alpha.

## Supported input

Artery accepts UTF-8 Netscape-style HTML with `DL` lists, `DT` entries, `A HREF` links and `H3` folder headings. The implementation follows the shape illustrated by [Chromium’s bookmark fixtures](https://chromium.googlesource.com/chromium/src/%2B/main/chrome/utility/importer/bookmarks_file_importer_unittest.cc). Empty folders, separators, timestamps, toolbar placement and icon metadata do not round-trip. Adjacent identical folder paths share a heading on export.

[BookmarkHTML.swift](../mac/BookmarkHTML.swift) reads a regular file from the picker on a background task. It rejects a symlink at the selected path. It parses bytes with the [libxml2 HTML parser](https://gnome.pages.gitlab.gnome.org/libxml2/html/HTMLparser_8h.html) with network access disabled and no base URL. It never opens the document in WebKit. Labels have normalized whitespace and omit directional controls. Only absolute HTTP and HTTPS links without embedded user information are eligible.

| Limit | Behavior |
| --- | --- |
| 16 MiB input or encoded batch, 20,000 candidate links, 160,000 opening angle brackets | Larger inputs fail before review |
| 32 named folders, fewer than 128 levels of parser traversal | Excess nesting fails the import |
| 512 UTF-8 bytes per title, 4,096 per URL, 1,024 per folder path | Overlong entries are skipped. A single folder label over 1,024 bytes fails the import |
| 10,000 total saved pages | Preview counts the excess and keeps the first entries that fit |
| 10 MiB of serialized saved pages after import | Larger batches fail at confirmation to keep room for history in the 16 MiB library |
| 16 MiB of exported HTML | Larger files fail before publishing a destination |

## Evidence and open checks

[Blood tests](../core/bookmark_import_tests.blood) cover validation, deduplication, undo, private search, layout and result ordering across query changes. [Mac tests](../tests/BookmarkTests.swift) use generated documents and substitute the file choice inside a separate sandbox. They exercise pointer and keyboard confirmation, a failed write, source integrity, export permissions, Unicode, escaping, a restart and selective undo. The [large-library test](../tests/Scale.swift) searches the last admitted bookmark by folder. See the [measurements](performance.md#alpha-0160).

Hands-on checks still needed include using the real save and open panels outside the container, importing files from specific browser versions, reopening Artery exports in those browsers and using the review with VoiceOver. The fixtures provide no evidence of password manager or passkey compatibility.
