# Artery Blood 0.171.0 for macOS

This is a working development build of Artery with a Blood entry point and a Blood implementation of the Mac host. It runs on Apple Silicon Macs with macOS 15 or later. Open **Artery Blood.app** alongside the desktop alpha. The app is sandboxed, signed locally and unnotarized. Use test pages and synthetic data only.

## 0.171 verification

Build 156 uses Blood 0.0.27. Each core runner passed 534 tests, the helpers passed 17 and the detached log lists 803 checks and page loads. Four lint advisories remain. Run `scripts/blood-host.sh --no-windows` and then package the reviewed index with `scripts/blood-alpha.sh --no-windows`. See the [core results](results/blood-host/0.171/core.log), [detached WebKit results](results/blood-host/0.171/detached.log) and [updated checklist](browser-audit.md).

- A loopback page receives a link focus, edit and deletion. The checks examine the sanitized destination, the pending close decision, refusal to navigate without confirmation, the clean state after restoring the field and a stale message after navigation. The isolated activity bridge carries a document ticket and a flag or sanitized destination. It does not transmit the content of edits. A submitted form, an editor in a frame, an upload or a custom editor may need different handling.
- The server counts first-party document and resource requests with and without a test cookie before changes, under both rule modes and after reset. The third-party filter is checked in rule generation. No authenticated cross-site flow was exercised. A separate test covers exact-origin location blocks, storage isolation, reset, delegate availability and one-shot allow and deny replies. No device location was requested.
- File tests read disposable files, reject stale identity stamps and check separate temporary views. The HTML fixture must show its text without executing its script or fetching its image. A generated PDF must finish loading. These checks do not inspect PDF pixels.
- The cache fixture uses a last-hour cutoff in one store and an all-time clear in another. Artery passes a modification date to WebKit and limits the operation to disk and memory cache. The test has no aged entries to prove retention outside the cutoff.

This pass ran offscreen. The native sheets, actual mouse hover, location delivery and file picker still need an isolated foreground run. Use dummy accounts only.

## 0.170 verification

Run `scripts/blood-host.sh --no-windows` with Blood 0.0.27 on macOS. The [two core runs](results/blood-host/0.170/core.log) each passed 531 tests. The helper suites passed 17 tests. The [windowless WebKit log](results/blood-host/0.170/detached.log) records 789 checks and fixture loads. Two intermittent failures remain under investigation. One run stopped on a repeated sign-in popup click in `trip_popup`. A separate packaging run missed the synthetic locked provider’s route acknowledgement in `check_provider`, before issuing its fill command. Both checks have passed on other runs. No assertion was removed and no fill command was replayed.

The [single isolated window](results/blood-host/0.170/navigation.log) exercised the navigation diagnostic against local fixtures, including a sign-in popup, keyboard commands and a live resize. This run preceded the new site dialogs and email and phone confirmation code. Tests for those changes exercised policy and reply handling offscreen. They did not press the sheet buttons or launch external apps.

See the [100-item audit](browser-audit.md) for scope and remaining gaps. Use dummy accounts only.

## Try it

Press **⌘K**, enter a URL and press Return. Press **⌘T** to open another tab, then **⌘L** to enter its address. Type part of the first page’s title in ⌘K to switch back. Use **⇧⌘]** for the next tab and **⇧⌘[** for the previous one. **⌘W** closes a tab. **⇧⌘T** reopens the address. The Browse menu also offers pinning, zoom, back and forward. Choose **Appearance** or search for **Use Top Tabs** to change the layout.

Click the bookmark icon beside the address or press **⌘D** to save or remove the current page. Click the **Bookmarks** shortcut beside **New tab** or press **⌥⌘B** to search bookmarks. Use **⌘Y** for history. Search either in ⌘K. Use ⌘K again with a result selected for actions on that item. ⇧⌘N opens a private window. Each private window starts with its own temporary WebKit data store, one blank tab and no access to the regular library. Launch with `--private` to start directly in a temporary window. Websites can still see requests. A search submitted from the location field goes to DuckDuckGo. Filtering in ⌘K runs locally.

## Regular windows

Press **⌘N** or choose **New Window** in ⌘K. Each window has its own tabs, pins and workspaces. Windows in a regular profile use the same WebKit website data, library and settings. Use a separate profile to keep accounts apart.

- Drag a tab from the sidebar or top strip onto another regular window in the same profile. Drop it next to a tab to set its position, or onto the page to append it.
- Drag it clear of the window onto the desktop, or choose **Move Tab to New Window** from the tab menu or ⌘K. Moving the last tab leaves a blank tab behind.
- Use the red window control to close one window. Quit the app to save the remaining regular windows together. Artery restores their tabs, without promising to preserve unsaved page content across a restart.

This preview supports up to 16 regular windows per profile. Move individual unpinned tabs. Finish a Side Trip, download, login flow or capture before moving a tab involved in it. Private windows stay separate. Close sibling windows before importing bookmarks. Moving a tab clears Rewind Window history on both sides so a rewind cannot duplicate the live page.

## Find Across Tabs

Press **⇧⌘F** or choose **Find Across Tabs** in Browse or ⌘K. Type a phrase and press **Return**. The results show titles, sites and match counts. When multiple workspaces are open, each row also names its workspace. Use the arrows and **Return** to switch to a result. Artery checks that the same document still contains the phrase before opening [Find on Page](#find-on-page). Continue with **⌘G** and **⇧⌘G**.

- **⇧Return** toggles Match case. Press Return to apply it. Choose **Search again** to refresh a list. If the page changed or there were no hits, press Return to retry.
- Already using ⌘F? Press ⇧⌘F or click the stack icon on a wide Find bar to carry over the phrase and case setting. A previously assigned ⇧⌘F keeps its meaning. You can choose another key in Settings → Shortcuts.
- **Escape** dismisses the picker and forgets its search. The phrase stays in this window, including in private browsing. Artery keeps no page-text index and sends no query to a search engine. Choosing a match transfers the phrase to that tab’s Find field.

Search covers loaded HTTP and HTTPS pages in this window. It leaves sleeping tabs alone and skips extension tabs, detected sign-in flows, pages with password or account fields and documents that are loading. It looks at ordinary text in the main HTML document. Form values, editable areas, frames, shadow trees and some hidden elements are excluded. A skipped count refers to live views. Browser Find can differ on whitespace, language, hidden elements and text that changed after the check.

The [Blood host](../native/across.blood) checks eight pages at a time. An [isolated script](../native/across_probe.blood) returns a number for each page. Scans have an eight-second deadline, a 1.5-second batch timeout and size and time limits inside each document. A slow or very large page can be skipped. Counts stop at 999. Use one line up to 512 UTF-8 bytes.

## Media Center

Open **Browse → Media Center…**, **Settings → Tabs → Media Center** or type **now playing** in ⌘K. To assign a shortcut, open Settings → Shortcuts. The panel lists playing tabs first, then suspended and paused tabs. The list includes live players in other workspaces in this window. It checks WebKit while open, skips sleeping tabs and shows the workspace name for a player elsewhere. A muted video can count as playing.

- Click a title or press Return to switch to the playing tab. To stay on your current page, click **Suspend** or **Resume**. A player paused by the site has a **Go to tab** button so you can use its own play controls.
- When several tabs are playing, **Solo** suspends the others. **Suspend all** targets every playing tab in the list, including the current tab. **Resume group** releases the suspensions from those actions. Tabs previously paused by a site or suspended individually stay that way.
- Close and reopen the panel to restore a group later. The group lives in memory. A different document or a changed page address loses group membership. You can still resume a suspended tab individually. Sleep Inactive Tabs leaves suspended players alone.

| Inside Media Center | Keys |
| --- | --- |
| Select a tab | ↑ or ↓, Tab or ⇧Tab |
| Move by four tabs | ← or → |
| Visit the selected tab | Return |
| Suspend or resume the selected player | Space |
| Solo the selected player | ⇧Return |
| Suspend all playing tabs | ⇧Space |
| Resume the group | ⌥Space |
| Close the panel | Escape |

The list refreshes about every two seconds. Click the refresh arrow to check sooner. A slow tab can be unavailable for one check. Each private window has its own list. Resuming lets the page play again. Some sites may require a click in the player.

## Reading an article

Press **⌥⌘R** on a [loaded article](results/blood-host/0.150/article.png). **Contents** jumps to headings when available. The bar shows progress and estimated minutes remaining. **Aa** or **⌘K → [Reader Settings](results/blood-host/0.150/reader.png)** changes the paper, font, size, width and line spacing for articles in this profile. Turn on **Focus paragraph** to dim surrounding text. With focus in the article, use **J** and **K** to move by paragraph. Press **⌥⌘R** again to return to the original page near your paragraph. If you never moved, Artery leaves the original position alone.

Reader runs on request in an isolated WebKit content world. It scores visible prose and builds a temporary article in a closed shadow tree. It retains headings, safe HTTP(S) links, nested lists, quotations, code and tables. It draws eligible loaded images to a bounded canvas, with alt text where possible. It makes no new image requests. Interactive widgets, unloaded images, iframe contents and some custom layouts may be missing. Short or very large pages can decline Reader. A page can still change or remove its own DOM while you read.

## Site Styles

Use **⌘K → Site Styles** or the [site menu](results/blood-host/0.150/menu.png). [Choose a font](results/blood-host/0.150/styles.png), give text more room, reduce CSS motion or hide standard sidebars. **Theme** asks WebKit for the site's own light or dark appearance. Sites with a fixed palette may look unchanged. Sidebar hiding targets complementary content and preserves common navigation, forms and dialogs. It cannot identify every custom sidebar. **Reset this site** removes Artery’s style rules and restores automatic appearance.

Changes follow the exact hostname in this profile, including other open tabs. Up to 256 hosts are remembered. Private windows keep their own temporary styles and Reader choices. Portable settings include saved hostnames and Reader preferences. Forget Site clears matching styles. Pages with no custom style get no injected style script.

## Page Watches

Select a short value or label on a loaded page. Open **⌘K → Watch Selection** and check the [value Artery found](results/blood-host/0.149/setup.png). Artery reads the whole element containing your selection. Use a visible label in the main page, outside forms and editors.

- Choose **Changes** for any text change, **Matches text** for an exact match such as “In stock” or **At or below** for a price. Text matching ignores ASCII letter case. Prices use a decimal point and optional comma groups. Artery compares amounts in the same currency. An alert fires when a value first crosses into the condition.
- Pick 1, 5, 15 or 60 minutes. **Live tab** reads updates already on the page. It leaves the page in place and makes no extra requests. [Private windows](results/blood-host/0.149/private.png) only offer this option.
- On eligible public pages, **Website** requests fresh HTML at the same address without cookies or a referrer. The site can see these requests. Use this only for public URLs. Artery requires an element ID on the label or an ancestor, HTTPS outside local testing, and a URL without a query or fragment. It rejects redirects and responses over 2 MiB. The first reading must match the live page. Personalized content or prices rendered by scripts may be unavailable.
- Choose **Start watch**. An in-app notice points to **⌘K → Page Watches** without showing the watched text. [Review changes](results/blood-host/0.149/alerts.png), check now, clear an alert or stop a watch. Use ↑ and ↓ to choose a row, Space to pause or resume and Return to visit its tab.

Each window can hold eight watches in memory. Running watches keep their tabs awake. Three missed checks pause a watch. Reloading, leaving or closing the page ends it. A watch cannot follow a tab into a new document, even at the same address.

## Picture in Picture

Play a video, then open **⌘K → [Picture in Picture](results/blood-host/0.156/manual.png)** or use the Browse menu. Choose **Float Playing Video** to request the system player. The page keeps control of playback. Artery never starts a video or changes its volume for you.

- **Float When Switching Tabs** enables automatic requests for the current HTTPS site in this profile. Switch away from the playing tab to float the video. Reselect that tab to put it back. Split pane changes and background windows skip automatic requests.
- **[Return to Video](results/blood-host/0.156/return.png)** takes you back to the source tab, even in another workspace. **Close Picture in Picture** leaves you where you are. A manually opened player stays up when switching tabs.
- **[Turn Off Automatic Video](results/blood-host/0.156/automatic.png)** disables it for the current site. You can also select any saved site in the panel to turn it off. There are up to 64 entries per profile. Each applies only to the saved HTTPS origin. Forgetting the site clears its entry. Private windows offer manual controls only.

Use one visible video in the main page. Artery skips media streams, protected video and players that disable Picture in Picture. Automatic requests also skip muted, looping and small videos. A site or WebKit may decline a request. The [offscreen checks](#0156-verification) simulate the system player.

## Volume Mixer

Open **⌘K → Volume Mixer** or click the sliders in Media Center. Turn down a music tab while you watch a tutorial in another workspace. [The mixer](results/blood-host/0.148/mixer.png) shows one row per live media tab. Click the waveform to return to playback controls.

- Click a track or drag its handle. The number previews your choice as you drag. Release to apply it. The percentage scales each player’s own level. If a podcast is set to 80%, choosing 50% gives it 40% volume.
- Click the speaker to silence that tab and click again to bring the previous level back. Click the percentage to restore site volume. A player muted by the site stays muted.
- Use ↑ and ↓ to choose a tab, ← and → to change the level by ten points, Space to toggle mute, Return to visit the tab and Escape to dismiss the mixer. The [compact view](results/blood-host/0.148/compact.png) pages through four tabs at a time.
- Changes last for the current document. The panel can close and reopen. Reloading starts a fresh mix. Each private window has its own players.

Artery changes standard HTML audio and video elements in the main page on request. Players can override these changes. A site might remember a volume change. Calls using MediaStream, encrypted players, embedded frames and Web Audio do not have general volume controls here. Use the player itself or [Media Center](#media-center) to suspend a whole tab. Artery leaves the Mac’s output volume alone.

## Site Controls

On HTTP pages, the toolbar shows a warning triangle. A wide address bar also shows **Not secure** if there is room beside the host. Site Controls distinguishes plain HTTP, HTTPS with insecure content, HTTPS with a WebKit trust object and unavailable connection details. A missing trust object is inconclusive. Check the actual domain before signing in.

On a loaded web page, click the sliders next to the address. On plain HTTP the button is a warning triangle. You can also choose **Browse → Site Controls…**, type **Site Controls** in ⌘K or assign a shortcut in Settings. The panel names the host, connection scheme and profile or private window. In Split View, click the pane you want first. The panel stays out of new tabs, sign-in handoffs and Little Artery.

- **Zoom** changes the page size for this host. Click the percentage to reset to 100%. Regular profiles remember supported hosts. Private changes last for the window.
- **Ad Blocker** starts off. Use **Ad Blocker Everywhere** in a regular window to cover all profiles. The individual switch applies to the profile or private window. When enabled, **Allow ads here** makes an exception for this host in this window. **Block ads here** removes the exception. Once rules are ready, use **Reload to apply changes** when you are ready to leave the current document.
- **Block camera and mic** applies to this page. During capture, **Stop capture and block** stops the devices. **Ask again** clears Artery’s page block. The site still needs permission. **Suspend media** and **Resume media** affect this tab.
- **Site data and visits** looks up records on demand. Choose a matching action to review it. WebKit can group subdomains under a parent domain. Read the scope and confirm before clearing anything. Clearing website data can sign you out or erase offline work. **Remove visits** also removes matching Recently Closed entries and affected Rewind snapshots across workspaces. Bookmarks, Reading List items and open tabs stay. **Manage all sites** opens the full searchable list.

Use Tab or ↑ and ↓ to move, Return or Space to choose, → to inspect records and ← to go back. Escape, the close button or a click outside dismisses the panel. If you change pages, reopen the controls for the new page.

## Reading List

1. On a page, open **⌘K** and choose **Read Later**. It’s also in Library, Page Tools and the tab menu. In ⌘K, select a tab in this workspace, a bookmark or a history result and press **⌘K** again for **Read Later**. Saving a waiting tab leaves it asleep.
2. Open **Reading List** in Library, in ⌘K or with its optional sidebar shortcut. Search by title, site, note or passage. Click a filter or press **Tab** to cycle between All, Unread, Finished and Notes. The Notes filter includes pages with a saved quote.
3. Press **Return** on a result to add or edit a one-line note, mark the page finished, move it back to unread or remove it. Clear a note and confirm to delete it. **Restore Last Removed Page** brings back one removed entry during this window’s lifetime. If you remove the last item, reopen the list from Library to undo.
4. Use **⌘Return** to open a page in a new tab or **⇧⌘Return** to queue it. On an eligible page with no split, **⇧⌥Return** opens a [Side Trip](#side-trips). Opening a page leaves its reading status alone.
5. To keep a selection, use [Bring Back](#bring-back) and choose **Save** on the returned card. **Read Saved Text** shows notes and excerpts offline. Search within them or choose **Copy Notes, Quotes and Source**. **Copy Markdown Link** copies just the title and link.

The [list](../core/reading.blood) holds 500 distinct full addresses per regular profile. Saving a finished page again makes it unread. Each entry fits a 512-byte note and up to eight quotes, with a combined quote limit of 8,192 UTF-8 bytes. A saved link keeps its full URL, including query and fragment. Bring Back removes both, so a saved quote can have a different entry. Check the address before sharing.

Artery stores this data as local text in `reading-v1.json` and a recovery copy. Only **Save** commits a returned quote. Notes and passages are searchable inside [Reading List](../core/reading_picker.blood) and stay out of general ⌘K results. Private windows have no Reading List. Clearing history or site data leaves your saved reading intact. To keep a whole page, use **⌘S** for a WebKit archive or **⇧⌘P** for PDF.

## Personal keyboard shortcuts

The shortcuts shown throughout this guide are the defaults. Open **Settings → Shortcuts → Customize shortcuts…** or search for **Customize Shortcuts** in ⌘K. The editor lists 65 commands, including ones that start without a key.

1. Search for **Pin or Unpin Tab** and press Return.
2. Type the letter **D** to compare six combinations, or type the text `cmd shift d` to see just **⇧⌘D**. Press Return on **Assign**. The editor returns to your filtered list. Press Escape to leave.
3. On a page, press **⇧⌘D** to pin it. Press the same shortcut again to unpin it. A command is available only where its usual menu item is available.

Type **custom** to find your changes, **unassigned** to find commands without a default key, or a shortcut such as **⌥⌘B** to look up its current command. The editor accepts A–Z with Command and optional Shift, Option or Control. Options include adding Shift to Option or Control. It leaves key presses with the active editor, so type the names of modifiers or paste the symbols. Conflicts show the existing command. To reuse a combination, open that command and choose **Remove Shortcut** first. Some system and text editing shortcuts are reserved. macOS and other apps can also intercept global shortcuts.

Choose **Restore Default** on a changed command to undo an assignment. If another command took its default, remove that assignment first. To start fresh, search **Reset All Shortcuts** in the editor and choose **Restore All Defaults**. This leaves other preferences alone.

The current regular profile owns these settings. Export Settings includes your overrides. Import Settings replaces them, and importing an older file with no overrides restores the defaults. Private windows keep the standard keys. Focus handoffs, numbered tab jumps and sign-in shortcuts stay fixed.

## Saved Sessions

Finish a morning of research, then come back to the same layout later. A saved session is a named copy of the tabs in one workspace. You can close or rearrange the original tabs after saving and reopen the copy as often as you like.

1. Choose **Browse → Save Tabs as Session…** or search for it with **⌘K**. Name the session. The list shows which pages will be saved. Click a row or press Return on it to include or exclude that page. Press Return on **Save Session** to finish.
2. For a smaller set, open **Group Tabs**. Filter and mark individual tabs with Return or all matching tabs with **⇧Return**. Press **⇧⌘Return** to save the marked tabs without filing or moving them.
3. Press **⇧⌘U** or choose **Saved Sessions…**. Search by session, site, page title, custom tab name or folder. Choose a session and **Open in New Workspace**. Your original workspace stays open. Artery restores the selected tab, pin homes, labels, folders, layout order and split widths. A split needs both members. Other pages wait to load until selected.
4. To open a single page, choose the session and search inside it. Return opens the page in a new tab. **⇧⌘Return** queues it in the background. When all eight workspace slots are in use these individual actions still work.
5. Choose **Manage Session…** to rename a set, replace it with a reviewed copy of the current tabs or delete the saved copy. Replacement and deletion start with Cancel selected. Both leave existing tabs open. **Copy Links as Markdown** copies the session’s page links in order.

### What stays on this Mac

Regular profiles store sessions separately in `sessions-v1.json` and its recovery copy. An edit uses the profile writer. Check for a save warning before relying on it. Saved sessions remain when you clear history. Anyone with access to the profile can open them. Review the full URLs before sharing links. A saved address can contain a private query or fragment even when the preview shortens it. Markdown export uses the browser’s tracking-link cleanup and can retain other URL parameters.

Private windows, Little Artery and special sign-in windows have no session picker. Blank tabs, live popup children, uncommitted views and recognized sign-in handoffs are skipped. Detection cannot identify every sensitive address. Sessions save links and layout only. They omit form data, scroll positions, browsing history, live media, Side Trip queues and unsent text. Save drafts in the original site first.

Allow up to 64 sessions, 500 eligible pages per session and 3,000 pages across the profile, subject to an 8 MiB encoded payload limit. Names allow 48 UTF-8 bytes. For a larger workspace use Group Tabs to choose a subset.

## Address suggestions

Press **⌘L** or use the center field on New Tab. Type part of a title or site. Artery looks for up to five matching tabs, bookmarks or history entries on this Mac. A tab in another workspace shows the workspace name. Even a bookmark with a different name can take you to its open tab. No suggestion request leaves the Mac.

| Action | Keys |
| --- | --- |
| Use your own address, keyword or search | Return on the first row |
| Choose a local match | ↑ or ↓ then Return, or click the row |
| Edit a match before opening | Tab completes the URL. ⌘Z undoes the completion |
| Keep typing with the list out of the way | Escape |
| Open in a new tab | ⌘Return |
| Queue a background tab | ⇧⌘Return |
| Open beside the page | ⌥Return from the toolbar |
| Start a Side Trip | ⇧⌥Return from the toolbar outside a split |

Open **Settings → Privacy → Address suggestions** or search for **Address Suggestions** in ⌘K. Regular profiles start with **Tabs & library**. Choose **Tabs only** to hide bookmarks and visits, or **Off** to hide the list entirely. Private windows use only their own tabs and honor Off. The destination shortcuts keep working with suggestions off. Changing this setting leaves your saved history intact.

## Tab Overview

Press **Shift–Command–Backslash**, choose **Browse → Tab Overview** or type **Tab Overview** in ⌘K. You can also open it from **Settings → Tabs**. The grid shows the tabs in this window, including folded folders and other workspaces. Private windows show only their own tabs.

- Type words from a title, custom name, site, folder or workspace in any order. Try `design sleeping`. Use the filters or **⌥←** and **⌥→** to narrow the results. **Here** limits the grid to the current workspace. **Sleeping** includes pages waiting for their first load.
- **Tab** and **Shift–Tab** move one card. **↑** and **↓** move a row. **Page Up** and **Page Down** move a screen. Click the card or press **Return** to go there. A sleeping page loads on selection, along with its partner if paired. **Escape** goes back to your draft.
- Click a circle or press **⌥Return** to select an unpinned tab in the current workspace. **⇧Return** toggles every eligible match. Change your search and keep selecting. The footer counts hidden selections. Use **Selected** with an empty search to review the whole set.
- **⌘Return** moves selected tabs to a new or existing [folder](#tab-folders). Escape from the folder picker restores the grid and marks. **⌥⌘Z** rewinds a completed move. **⇧⌘Return** opens [Saved Sessions](#saved-sessions) to review a copy in a regular profile. Neither action closes pages.

The grid uses a snapshot of tab names, host names, state and workspace labels from the time you open it. It uses cached icons where available. It does not capture page images, search page contents or load sleeping pages to fill in cards. Reopen the grid after tabs change. To search words inside live pages, use [Find Across Tabs](#find-across-tabs).

## Organize tabs

- Right-click a sidebar tab, top tab or pin. The menu targets the item you clicked. You can copy the address of a background tab without switching pages. Use the arrow keys and Return to choose, or Escape to cancel. Right-click a folder heading for its options.
- Pick **Rename Tab** here, in Browse or in **⌘K**. Type a label and press Return. To go back to the live website title, clear the label and press Return. A name can use up to 192 UTF-8 bytes. It belongs to the tab, so it follows navigation, reopening and regular session restore. The address bar and history keep the page’s own identity.
- Drag a tab over the upper or lower half of a row. The red arrow points to the insertion edge. In top tabs and the pin grid, use the left or right half. Use a folder heading to append, or a folder member to choose the position. Drop on an ordinary row to move a member out. Move regular tabs to the pin area to pin them. Use Unpin Tab to take a pin out.
- **⌥⌘Z** rewinds a move or rename. A drag works within the visible rows. There is no automatic scrolling at the edges.

See the [feature list](features.md) for the rest of the browser and current limitations.

## Settings and Home

Press **⌘,** or choose **••• → Settings**. Click a section or use Left and Right to change sections, Up and Down to move between actions, and Return or Space to activate one. Escape closes the panel. Switches take effect immediately.

| Section | What you can do |
| --- | --- |
| General | Change appearance and search, switch profiles, set Home, and open Apple Passwords when available. |
| Privacy | Control address suggestions, ad blocking, analytics blocking, link cleaning and history. Review camera and microphone access, manage site data and clear the cache. |
| Tabs | Pick a layout, manage Memory Saver, sleep inactive tabs or pause background media when available. |
| Library | Open history, move bookmarks or back up and restore portable settings. Private windows only show downloads here. |
| Shortcuts | Run common actions and learn their keys. Page actions appear when a page is open. |

To set Home, open a website and choose **Use as home page** in General, Page Tools or ⌘K. Click the house next to Reload or press **⇧⌘H** to visit that address. If it would replace a pin, Artery opens a separate tab. Remove it in General or through ⌘K. Each regular profile remembers its own URL. Private windows and portable settings files omit it. New Tab and launch behavior stay the same.

## Page Tools

Click the share icon beside the address, choose **••• → Page Tools**, or search for an action in **⌘K**. The tools act on the current pane in Split View.

| Action | Shortcut | Result |
| --- | --- | --- |
| Share link | | Open the macOS picker with the page URL. Clean Links applies when enabled. |
| Copy clean URL | ⇧⌘C | Remove known tracking parameters from the copied link. |
| Copy Markdown link | ⌥⌘C | Copy the title and a clean link. |
| Capture screenshot | ⇧⌘S | Save the visible portion of the active web view as a PNG. |
| [Capture Full Page](#capture-full-page) | | Review a long page and mark up a PNG before copying or saving it. |
| Copy screenshot | | Copy the same view to the clipboard. Copying cancels if the window loses focus before completion or a newer copy reaches the clipboard. |
| Save page as PDF | ⇧⌘P | Export the rendered page. |
| Save web archive | ⌘S | Save a WebKit archive for offline use. Interactive content can still require a connection. |
| Print | ⌘P | Open the system print dialog for the active page. |

Choose an unused filename for exports. Artery cancels a pending save if the active tab or document no longer matches. Share and Home exclude recognized sign-in callbacks and non-web addresses. Check the destination before sharing a link or saving a private page. Tracking cleanup can leave sensitive information in a path or query.

## Resume an address draft

On a loaded webpage, press **⌘L**, type part of a search or address and switch tabs before pressing Return. When you come back, the bar shows the site you’re actually on. Click the pencil or press **⌘K** and choose **Resume Address Draft**. The selection and Undo history come back with the text. You can start typing immediately after Return. Holding Return won’t submit the draft. Press Escape to discard a resumed edit. **⌘L** still selects the actual URL when the field is closed.

Each live page holds one interrupted edit in memory. Switching to a different split pane, workspace or a tab opened by another profile works the same way. If a pane is too narrow for the pencil, use ⌘K. Sleeping and bulk tab cleanup skip pages holding a draft. Reloading, navigating to a different address, explicitly closing the page or quitting clears it. Reopening a closed tab only restores the site.

Artery skips empty or unchanged text, recognized sign-in callbacks and edits made on loading or failed pages. The draft stays out of session files and command search. New Tab keeps its existing behavior and shows your text directly when you return.

[Command preview](results/blood-host/0.109/draft.png) · [Draft checks](#0109-verification) · [Typing checks](#0110-verification)

## Wake a sleeping tab

Use **Browse → Sleep Inactive Tabs** or type **sleep** in ⌘K. Select a sleeping tab to reopen the page with Back and Forward available. Artery tries to return to the same vertical position on the first load. It leaves the page alone if the address changes, the page has already scrolled or the site manages its own position. Pages that change height as they load may land at a different point.

This command releases eligible WebKit views. It skips pinned or visible tabs, pages with detected edits, playing media or ongoing capture, and tabs you mark **Keep Tab Live**. Use **Keep Tab Live** for work such as a drawing in a canvas that the browser cannot detect.

The [sleep check](../native/sleep.blood) runs in an isolated world. Clean pages can return a vertical offset. The [sleeping tab store](../native/sleep_state.blood) keeps WebKit’s opaque navigation state in the same window’s memory. This state may include previous page data. Artery never writes it to the session file. Saved state is limited to 1 MiB per tab, 16 MiB and 256 tabs per window, including pending restores. Tabs that exceed those limits or have a recorded non-GET navigation stay live.

Closing the window discards these states. Removing visits or clearing site data also discards the window’s saved stacks because Artery cannot edit individual entries inside them. Sleeping tabs can still reopen their saved URLs. Clearing only the cache keeps the stacks.

## Tab folders

### Group several tabs

Open **Browse → Group Tabs…** or type **Group Tabs** in **⌘K**. The command appears with at least two unpinned tabs in this workspace. Search by title, site or folder. This picker matches the displayed text literally so selecting all matches is predictable.

- **Return** or a click toggles the highlighted tab. **⇧Return** selects all matches, or deselects them if all are already selected. Change the search to add more tabs without losing your choices.
- **⌘Return** opens the destination list. Choose a folder or type a new name and press Return. Escape takes you back with your selections intact. Leaving the picker discards them.
- Existing folder members stay first. New members follow in sidebar order. The active page and sleeping tabs stay where you left them. One **Rewind Window** undoes the whole move.

### Organize one tab

1. Right-click an unpinned tab and choose **Move Tab to Folder…**, or choose **Move Tab to Folder…** from **Browse** or **⌘K**. Type a name and select **Create**. Pick an existing folder to move the tab there instead.
2. Drag another tab onto the heading. The folder opens to show the new member. The active tab stays selected. Click a heading to collapse or expand it. The number shows how many tabs it contains. A red folder marks a collapsed group containing the active tab.
3. Hover over the heading and click **…** to start a new tab inside it, rename the folder or ungroup its tabs. To take one tab out, right-click it and choose **Move Tab to Folder… → Remove Tab from Folder**. **Rewind Window** can undo a move, rename or ungroup.
4. Search for the folder name in **⌘K** to find its tabs. To file a background tab without switching to it, select the tab result and press **⌘K** again for actions. Press Escape to go back.

[Sidebar preview](results/blood-host/0.91/sidebar.png) · [Folder picker](results/blood-host/0.91/actions.png)

Tab folders organize the open tabs in one workspace. They have one level and disappear when empty. A tab leaves its folder when you pin it or send it to another workspace. Reopening a closed page uses the folder name at the time it closed. **Sort Tabs by Domain** sorts each folder and each stretch of ungrouped tabs separately. Keyboard tab switching and the top tab strip keep the full tab order.

Collapsing only changes the sidebar. Queued pages still wait for selection and Memory Saver still applies. Regular sessions save the folder names and collapse state. Private windows keep these changes in memory. To keep a link after closing the tab, save a bookmark.

## Bookmark folders

Click **Bookmarks** or press **⌥⌘B**. Open a folder with Return. Escape returns to the previous list and selection. Typing finds folders at this level and pages anywhere underneath it. At the top level, search covers the whole profile. [See the folder list](results/blood-host/0.88/folders.png).

- **File a page.** Select a bookmark and click **Move…**. You can also find a bookmark in **⌘K**, press **⌘K** again and choose **Move to Folder…**.
- **Choose a destination.** Enter an existing folder and select **Move here**. Choose **Move here** at the top level to take a page out of its folder. To create a path, type `Studio / Research` and select **Create and move**. [See the move picker](results/blood-host/0.88/move.png).
- **Queue a project.** Select a folder and press **⇧⌘Return** or choose **Queue Folder**. Artery adds background tabs for its pages and subfolders, skipping matching addresses already open in the current workspace. Your current tab stays active. Select a queued tab to load it. Type `queued` in **⌘K** to see waiting tabs.

Queue Folder is available for folders of up to 100 saved pages including subfolders. For larger collections, open a smaller subfolder or queue individual pages. Folders belong to bookmarks and disappear when the last page leaves. The existing library supports up to 32 levels and 1,024 UTF-8 bytes per folder path. A slash in an imported name remains part of that name. Select that folder directly to file a page there. Moving an imported bookmark keeps it in its [import batch](#move-bookmarks) for undo.

## Rename a bookmark

[Edit in dark mode](results/blood-host/0.115/rename.png) · [Save in light mode](results/blood-host/0.115/save.png)

Find a saved page in **Bookmarks** (⌥⌘B) or **⌘K**. With the bookmark selected, click **Actions** or press **⌘K**. Choose **Rename Bookmark…**. Type over the selected title, or move the caret to edit part of it. Press Return or click **Save name**. Escape cancels the edit and returns to Actions.

Artery keeps your query and folder. If the new title still matches, the selection follows it. If it drops out of the results, search for the new title or the site. Artery changes the title without loading the page. It keeps the exact address, folder, position and import membership. The new title appears in [HTML exports](#move-bookmarks).

Use a single line of up to 512 UTF-8 bytes. Spaces at the ends are trimmed. If the library changed while you were editing, reopen Bookmarks before trying again.

## Restore a removed bookmark

In **Bookmarks** (⌥⌘B), select a page, press **⌘K** and choose **Remove Bookmark**. Artery keeps the current query and folder open. If a neighboring bookmark matches, it becomes the selection. Click **Undo removal** to bring the page back and select it. You can undo even after removing the last page in a folder. **⌘Z** still edits the search text.

On a page, remove the bookmark with **⌘D** or the bookmark button. Click **Undo** in the five-second notice. After the notice fades, choose **Library → Restore Removed Bookmark** or search for **Restore Removed Bookmark** in **⌘K**. Restoring puts the title, exact address, folder, original position and import membership back without loading the page. Repeat to recover earlier removals, newest first.

Up to 25 consecutive removals stay in memory in that regular window. Saving another bookmark, moving or renaming one, applying an import or undoing an import starts a new sequence. Closing the window, clearing history or clearing visits for a site in the sequence discards it. The existing [Undo Last Bookmark Import](#move-bookmarks) command is separate and survives restart.

## Browser profiles

Click **Personal** at the foot of the sidebar or choose **Library → Profiles…**. Select **New Profile…**, enter a unique name and press Return. Choosing a profile opens its window or brings the existing one forward. You can also search **Switch Profile**, **New Profile** or **Rename Profile** in **⌘K**. Escape backs out of a name change. [Profile picker](results/blood-host/0.87/profiles.png) · [Bookmark search](results/blood-host/0.87/bookmarks.png)

- Artery keeps your existing setup in Personal. The first profile stays the default even after renaming. Launching the app without a link starts there. Reopen other profiles from the picker.
- A profile has its own tabs, pins, history, bookmarks, preferences and persistent WebKit site data. Use a workspace inside a profile to group tabs while staying signed in to the same sites. Private windows still have disposable stores and hide the profile picker and library.
- The preview supports eight local profiles, including the original. Names have a 48-byte UTF-8 limit. You can rename a profile. Deletion and sync are unavailable. All profiles share one macOS account and sandbox. Anyone with access to the app can switch profiles.
- Nonprivate system sign-in requests always use the default profile. You can choose where regular links from other Mac apps go. The profile picker does not change the system password provider or transfer credentials. Use test accounts only.

## Link Rules

To open GitHub links in Work, first create a [Work profile](#browser-profiles). In any regular window, press **⌘K → [Link Rules](results/blood-host/0.152/rules.png)**. Select the current site or type `github.com`. Choose **Work** and [Save rule](results/blood-host/0.152/save.png). The next time a Mac app sends Artery a link to `https://github.com`, Artery opens it in Work, even if Work was closed.

- Each rule matches one HTTPS host and port. Port 443 is the default. The rule skips `docs.github.com`, HTTP links and other ports. Unmatched links open in your original profile. Clicking a link inside a webpage, typing in the address bar and signing in through a Mac app keep their usual behavior.
- To change a rule, find its site or profile name in Link Rules, choose another profile, and save. Choosing the original profile reveals [Remove rule](results/blood-host/0.152/remove.png). You can use the arrow keys and Return, or Escape to go back. Up to 64 rules fit. Renaming a profile keeps its rules.
- To send those links to a specific workspace, visit the site in that workspace and search **Route** in **⌘K**. A workspace rule includes subdomains and uses the most specific match within the destination profile. Otherwise the link goes to the active workspace in that profile.
- Artery stores the site and destination in the shared local profile list. The full link, including any invitation or search parameters, goes to the destination profile and can be saved in its session. Check the destination before opening sensitive links. Private windows never receive these links. If Artery cannot verify the selected profile’s storage, it declines the link.

## Open Site in Profile

With at least two profiles, open an HTTPS page and choose **Browse → Open Site in Profile…** or type **Open Site in Profile** in **⌘K**. Filter by profile name, check the address below the list and press Return. Artery opens a fresh tab in the other profile’s current workspace. That profile uses its own cookies and may ask you to sign in.

To start from a different tab, find it in **⌘K**, press **⌘K** again and choose **Open Site in Profile…**. A parked pin can stay asleep. Escape returns to the previous search with its filter and selection intact.

For example, `https://mail.example.com:8443/inbox?view=unread#today` opens `https://mail.example.com:8443/`. The path, search, fragment and opener stay behind. A busy profile or a changed site can prevent the action. Finish any pending prompt and choose again. For a temporary session, use [Use Another Account](#use-another-account).

[Light picker](results/blood-host/0.108/profile-light.png) · [Dark picker](results/blood-host/0.108/profile-dark.png) · [Test results](#0108-verification)

## Use Another Account

To try a second test account on the same site, press **⌘K**, type `another account` and press Return. You can also choose **Browse → Use Another Account in Private Window**. Sign in separately in the new window. The first window stays open.

For a different tab, find it with **⌘K** and press **⌘K** again. Choose **Use Another Account**. A pinned or sleeping tab can stay where it is, even in another workspace. Check the site shown under the command before continuing.

[Tab actions](results/blood-host/0.85/account.png) · [Filtered action](results/blood-host/0.85/filtered.png)

- Artery opens the HTTPS site root. For example, `https://mail.example.com:8443/inbox?view=unread#today` opens `https://mail.example.com:8443/`. The hostname, including any subdomain, stays intact. The site may redirect you.
- Each new window gets its own temporary WebKit store. Tabs inside it share that store. **⇧⌘N** still creates a blank private window.
- Use synthetic accounts only. This opens a separate session and leaves sign-in to you. The command requires an eligible HTTPS site. If the tab closes, moves to another workspace or changes sites while you choose, select it again.

## Ad Blocker

For every profile, open **Settings → Privacy → Ad blocker everywhere** or **Browse → Ad Blocker Everywhere**. You can also type `adblock everywhere` in **⌘K**. This applies to current and future regular and private windows. Reload open pages to refetch their resources. Turn it off to restore each profile’s own preference. The app-wide setting lives in Mac preferences, outside profile files and portable settings exports.

Private windows can still change blocking for that window. They cannot change the global setting. Site exceptions and custom rules keep their existing scope. A rule failure can still be retried or bypassed for that window.

For a single profile with the global switch off, choose **Browse → Ad Blocker** or press **⌘K**, type `adblock` and press Return. Use the same control to turn it off. A checkmark means the rules are active. A dash means you’ve requested blocking and the rules are still loading or unavailable. Artery never reloads an open page automatically. Reload manually to refetch content after changing the setting.

By default both switches are off. The individual switch applies to all sites in the current profile. Its regular windows share the setting and remember it after restart. Other profiles have their own switch. A new private window inherits the setting from its opener and can change it independently. Launching directly into a private window follows the global setting. The separate system sign-in window does not use this setting. Artery reuses the compiled rules while the app stays open. Each window has its own content controller and temporary site exceptions.

When blocking is requested, a fresh web view can show the destination while it waits to send its first request. You can switch tabs, edit the address, stop the request or replace it. If WebKit rejects the rules or takes longer than eight seconds, choose **Retry** or **Turn off**. The first request stays paused until the rules are installed or you choose to continue without them. The preference survives errors and quitting. A tab left in the background waits for selection. Existing websites can still generate network requests while the blocker is starting or unavailable.

The [Blood policy](../core/adblock.blood) covers 24 ad-serving domains and their subdomains. It checks embedded frames with a different hostname from the top page. For images, scripts, stylesheets, fonts, media, raw requests and SVG documents, Blood generates [content rules](../native/ad_rules.blood) that WebKit evaluates for third-party requests. The list lives in the source tree. There are no list subscriptions, page scripts, remote classification calls or ad logs.

Expect gaps in coverage. The blocker leaves top-level visits alone, skips first-party resources and does no cosmetic filtering. Empty slots can remain. Ads served from a video stream or an unlisted host can still appear. If one site breaks, choose **Browse → Allow Ads on This Site** or search `allow ads` in **⌘K** to add a temporary exact-host exception for this window, then reload. Choose **Resume Blocking Ads on This Site** to re-enable blocking. Turning Ad Blocker off clears temporary site exceptions. Private windows keep independent exception lists and never inherit exceptions from regular windows.

## Background tabs

**⌘-click** a regular web link to keep reading the current page. The link appears in the tab list with a clock. Artery waits until the tab is selected or displayed in a split before creating its WebKit view and requesting the page. No extension permission or opener goes with it. The same behavior applies in private windows. A regular session saves the URL, including its query and fragment, even if the page has never loaded.

In **⌘K**, select an address, saved page, history entry or explicit `?` search and press **⇧⌘Return**. You can also click **Background** or press ⌘K again and choose **Open in Background Tab**. Use **⌘Return** for an immediate visit in a new tab.

Type `queued` in ⌘K to see waiting pages, including unvisited tabs restored from a previous regular session. Add a term such as `queued journal` to narrow the list. Press Return to load one, or use ⌘K again for actions such as pin, split or close. In the sidebar, hover over a queued row and click its close button to remove it without loading it.

The [link gesture](../native/trips.blood) requires a recent Command-click on the same visible document and a main-frame HTTP or HTTPS link. Forms, downloads, subframes and extension pages do not enter this path. A site can handle clicks itself. **Shift-click** still opens a Side Trip. Already open pages stay live when new links are queued.

## Side Trips

While writing on a loaded page, open **⌘K**. Enter an address or a search starting with `?`, or highlight a bookmark or history result. Press **⇧⌥Return** to open it beside your draft. You can also press **⌘K** again and choose **Open in Side Trip**. Press **Escape** to return, or [bring back a passage](#bring-back) with **⇧⌘B**. **⌥Return** still opens an ordinary split.

Artery leaves recognized [sign-in redirects](#0122-verification) with WebKit. Shift-click and Auto Side Trips let these links follow the site's normal navigation. If either pane is completing sign-in, wait for the destination page before bringing back a passage. In ⌘K, use the site name to switch back to a sign-in tab.

You can also **Shift-click** a web link on the page. The original stays on the left and the link opens on the right. Follow more links in the right pane, or **Shift-click** additional links from the original home pane to queue up to 32 links lazily on an attached **Read in Place** shelf without loading unvisited links. Step through shelf items with **⌥⌘]** / **⌥⌘[**, the right-pane chevrons, **Browse** or **⌘K**, or choose **Discard Shelf Item** to close the current shelf page and advance without waking unvisited links. To return, click the bent arrow on the left or press **Escape** with a page focused. Artery keeps the other pages as tabs (dormant if never viewed) so any edits stay open, and holds trailing keystrokes from the same event batch for your home page or a following **⌘K**, **⌘L** or **⌘T**. Click the checkmark on the right to keep both pages in Split View instead. All Side Trip choices are in the Browse menu during a trip.

**Discard Shelf Item** checks the selected shelf page before closing it. Artery keeps it open if it detects unsaved form edits or playing media, if you type or click during the check, or if it can’t confirm that the page is safe to close. Save your work or pause playback before trying again. Press **Escape** to return to the original and keep the other pages open. For work held only in a site’s own memory, use **Keep Tab Live**. The check can miss changes in a custom editor.

This preview looks for a recent Shift-click on a main-frame HTTP or HTTPS link in the active window. Artery leaves forms, explicit downloads, embedded frames, tabs with an active site extension and existing splits on their usual paths. A site can handle a click itself. The trip uses a new GET request for the destination. The original stays live and can reflow as its width changes. The return action belongs to the current pair and expires when you separate or close it. Regular windows can restore the pair as an ordinary split.

### Rewind Window

Press **⌥⌘Z** or type `rewind` in **⌘K** to undo the last change to your tab layout. The command shows what will be undone. You can rewind several changes in sequence. A series of divider adjustments takes one step.

If you discard a shelf item and then rearrange the tabs, the first Rewind restores the order. The next one reopens the discarded page in its original pane. Artery keeps the other live pages in place, including their newer addresses and drafts. Closing a page can still lose unsaved work on that page.

The notice counts only pages affected by this step. **Loading** means a visible page needs to load. **Queued** means a restored background page will load when selected. Pages already waiting in the background stay out of both counts.

### Auto Side Trips for pins

Open a pinned site in a regular window. Press **⌘K**, type **peek**, then choose **Turn On Auto Side Trips**. The same switch lives in **Browse → Auto Side Trips for This Pin**. To change another pin without switching pages, highlight it in command search and press **⌘K** again.

Click a link to a different host. The pin stays live on the left while the destination opens on the right. With a page focused, press **Escape** to return and keep the destination as a tab, or use the checkmark to keep the split. **Shift-click** and **⌘-click** retain their usual behavior. If Clean Links is on, Artery removes known tracking parameters from the new trip.

Each pin starts with this off. The choice follows the pin through restart, workspace moves and reopening a closed pin. Unpinning or changing its home to a different host clears the choice. It only applies to a single pane showing the pin’s home host. Artery treats a leading **www.** on a domain as an alias and ignores port changes. Other subdomains count as external. Leave the setting off for sites where you prefer cross-site sign-in links to open in place.

The same link restrictions as manual Side Trips apply. Private windows, forms, redirects and script-driven navigation do not trigger automatic trips.

### Bring Back

Start a [Side Trip](#side-trips) with **Shift-click** or from **⌘K**. Select a short passage in the source pane, then press **⇧⌘B**. You can also click the quote bubble when there’s room, choose **Browse → Bring Back Selection**, or search for `bring back` in **⌘K**.

You return to your original tab. A small card previews the passage and source. Choose **Copy** for the full passage in quotation marks and a plain link on the next line. In a regular window choose **Save** to keep the quote in [Reading List](#reading-list). Click **×** to discard it. You can also find these commands in ⌘K. The browser never pastes into your draft. The source stays open as a normal tab.

Artery briefly holds any typing that follows **⇧⌘B** until the original page regains focus. If the selection fails, focus moves elsewhere or the draft page changes, those keystrokes are discarded. Wait for the card before typing anything important. A new tab or address shortcut during the read cancels it.

The [selection reader](../native/bring_back.blood) runs only on request in an isolated WebKit world. Select ordinary text in the main document, outside editable fields. Empty or unsupported selections leave the split open. This preview accepts up to 4,096 UTF-8 bytes of text and collapses whitespace. The source comes from WebKit. Artery omits the query and fragment to limit sharing of incidental data, so the link can lose a search, section or app route. Paths can still include sensitive data. Check what you paste before sharing.

You can follow several links in the new pane before selecting text. The link on the card comes from the page you selected it on. If either page changes its URL or the window loses focus while Artery reads the selection, the split stays open. Select the passage again and press **⇧⌘B** to retry.

The [card](../core/bring_back.blood) belongs to the original document in this window. Leaving that tab, navigating, saving, copying or dismissing clears it. Only **Save** keeps the passage in the separate reading archive. As usual, a regular window can save the visited page’s title and address. Copying in a private window still puts the text on your Mac clipboard.

### New Tab drafts

Start entering an address in a blank tab, switch to another tab, then come back. Each New Tab keeps its unfinished search and location text, selection and undo history in the current window. Navigating or closing that tab clears its draft. Drafts stay out of the saved session, closed-tab list and tab search. They do not survive a restart. Uncommitted input method composition is discarded on a switch.

## Search in different languages

Press **⌘K** and enter a title, or part of one. Try `école` for **École**, `жур` for **Журнал**, or `東駅` for **東京駅**. Search counts skipped characters the same way across scripts. An emoji can only match a symbol with the same code point. Artery keeps the original destination, title and folder name when you select a result.

Accents still matter. Typing `cafe` and then adding an acute accent to the last letter finds **Café** just like typing the single letter `é`. The same applies to Japanese voiced kana and Korean syllables entered in parts. If the last character changes as you type, Artery checks previously missed results again.

Only local matching uses [canonical Unicode composition and simple case folding](#0118-verification). Artery keeps the text in the field, the saved names and the exact destination. Two links with equivalent-looking addresses still open their own URLs. Exact login actions still require their original commands.

## Quick Links

Open a favorite page and choose **Add to New Tab…** from ⌘K. Type a name and press Return. Click its tile below the search field in a fresh tab to open it there. Choosing a shortcut leaves your pins and bookmarks alone.

- **Add a site directly** in **Settings → General → Quick Links** or **⌘K → Quick Links**. Paste its full HTTPS address, choose **Add website…**, then confirm the name.
- **Choose a shortcut** to open it in a new tab, rename it, move it earlier or later, or remove it. With two or more sites, **Queue All Quick Links** adds missing pages as background tabs. Each loads when you select it.
- **Hide from New Tab** keeps the list in this profile. Choose **Show on New Tab** to bring it back. Adding a shortcut also shows the list again.

The list starts empty. Up to eight sites follow you across workspaces in the same regular profile. Tiles disappear as you type. A site’s initial stands in when an icon is unavailable. Artery reuses local icons without fetching pages just to populate the grid. Quick Links stay out of private windows.

## Search Library

Press **⌃⌘K**, choose **Library → Search Library…** or find **Search Library** in ⌘K or Settings → Library. Search a regular profile’s bookmarks, history and Reading List in one place. For example, type *Lisbon* to bring a transit page, a hotel bookmark and a restaurant note back together. Matching runs locally. The preview shows stored information without visiting sites.

| Action | Default |
| --- | --- |
| Preview a result | Click the row or press ↑ or ↓ |
| Change the filter | ⌥← or ⌥→ |
| Open the highlighted page in a new tab | Return |
| Open beside the current page when available | ⇧⌥Return |
| Select or deselect a result | Click its circle or press ⌥Return |
| Queue links for later | ⇧⌘Return |
| Copy Markdown | ⌘Return |

Select up to 32 results across searches. Choose **Selected** to review them in selection order. Queue and copy actions use the selected items, or the highlighted item when nothing is marked. Queuing skips duplicate addresses in the current workspace. Copied source addresses omit query strings and fragments.

The search stays out of private windows. A saved custom shortcut takes priority if it already uses ⌃⌘K. You can assign Search Library a different key in **Settings → Shortcuts**.

## Workspace chooser

Click **Main** above the pins, choose **Browse → Workspaces…** or press **Control–Command–Backslash** in a regular window. Top tabs and Compact Mode show a stack icon once you have more than one workspace. You can also open the chooser from **Settings → Tabs** or **⌘K**. The profile control at the foot of the sidebar still switches accounts.

- **Switch** — Type part of a name. Use the arrows or Tab and Shift–Tab to highlight a row, then Return. The current workspace is marked and each row includes a tab count.
- **Create** — Type an unused name and choose Create, or choose New Workspace and enter a name. Each regular window holds up to eight workspaces. They share the profile’s website data.
- **Edit** — Click the pencil or press ⌘Return on a row. Edit the name or [change the appearance](#workspace-styles-and-swipes), then press Return. You can edit another workspace without switching to it. Escape goes back.
- **Move** — Drag a tab or pin onto the workspace name or right-click the tab and choose **Move Tab to Workspace…**. Choose a destination or create one with just this tab. With the chooser open, ⇧Return on another workspace sends your active tab there. You stay in the source workspace. The moved tab is selected when you visit its destination.
- **Undo** — Use **⌥⌘Z** in the original workspace to rewind the move. A workspace created for the move stays available. A moved pin keeps its home address. Moving a single tab takes it out of its folder, split or Side Trip.

To close a workspace, use **⌘K → Close Workspace**. Private windows have no chooser. A sign-in callback cannot be moved with it.

## Tab Archive

Clear out a workspace and keep the links you want to revisit. Archiving is manual. It never runs on a timer.

1. Choose **Library → Archive Idle Tabs…** or type **Archive Idle Tabs** in **⌘K**. Choose an hour, a day or a week. Only groups with matches appear. The clock starts when you switch away. **All background tabs** also includes links with no recorded idle time.
2. [Review the selection](results/blood-host/0.154/review.png). Select a tab to change its checkmark. Typing narrows the group. The first row gives the number of checked matches. Choose it to run the safety checks. A smaller number may actually move.
3. Open [Tab Archive](results/blood-host/0.154/archive.png) from **Library** or **⌘K**. Type words from the displayed title, hostname, folder or workspace. Choose **Open Now** to visit the link. Press **⇧⌘Return** on a result to return it to its workspace in the background.
4. [Restore the group](results/blood-host/0.154/restore.png) to return all remaining tabs from the same archive action, including any hidden by the search. They load on selection. To discard a saved link, choose **Remove from Archive…** and confirm. Closing the original workspace redirects its archived tabs to the next workspace and drops the old folder names.

Each regular profile stores up to 512 entries in its window file and recovery copy. New entries never displace old ones. Private windows have no archive. Like snoozed tabs, archived links are saved separately from history. A saved address can contain a query or fragment. Keep sensitive URLs out of the archive.

**Save your work first.** Restoring a tab opens its URL again. The archive preserves names and folder membership, without form data, Back history or offline page content. Artery skips pins, visible tabs, splits, Side Trips, Keep Tab Live pages and recognized sign-in handoffs. Live pages must pass WebKit checks for edits, media, camera or microphone use, loading and other protected activity. Uncertain replies stay open. Web apps can keep unsaved work in JavaScript alone. Use **Keep Tab Live** for these.

## Snooze tabs

Keep a tab out of the way until you need it. Right-click a regular tab and choose **Snooze Tab…**. For the current tab, use **Browse** or **⌘K**. Pick a time, enter a duration such as **30m**, **2h** or **3d**, or type a local time such as **17:30**. Press Return. A clock time means the next occurrence. Durations count elapsed time, up to 90 days.

- **Find a tab** in **Library → Snoozed Tabs** or ⌘K. Search by title, site or workspace. Select a result to **Open Now**, **Return in Background** or **Change Time**. You can assign keys to both commands in Settings → Shortcuts.
- **Keep working** when a tab comes back. Artery puts it in its workspace without switching pages or loading the site. Select it to load it. If you quit, overdue tabs return when you next open that profile. There is no background helper or system alert. If you close its workspace, the tab moves to the successor workspace.
- **Save edits first.** Artery checks active pages and leaves them open when it detects edits, playing media, a call or an unfinished load. An interrupted or inconclusive check also leaves the page open. Pinned tabs, split pairs, protected sign-ins, tabs marked Keep Tab Live and private windows are excluded.

Each regular profile holds up to 64 snoozed tabs. Like an open tab, a snoozed tab saves its address, including the query, in the session. Clearing browsing history leaves it there. The profile also keeps the tab name, folder, workspace and return time. Back and forward state and scroll position can survive in the in-memory cache. They do not survive quitting. Reopening an address may show different content. Save any work on the site before leaving it.

[Choose a time](results/blood-host/0.141/snooze-times.png) · [Type a duration](results/blood-host/0.141/snooze-short.png) · [Find a tab](results/blood-host/0.141/snooze-list.png) · [Open or reschedule](results/blood-host/0.141/snooze-actions.png)

## Pinned Windows

To keep a chat, playlist or calendar beside another app, [right-click a pin](results/blood-host/0.155/menu.png) and choose **Open Pin in Window**. The tab stays in its workspace. The small window uses the same live WebKit page, profile and history settings. Opening a sleeping pin loads it on demand.

- **Find a pin** with **⌘K → [Pinned Windows](results/blood-host/0.155/windows.png)** or the Browse menu. Filter by title, hostname or workspace. Return opens the pin or brings its existing window forward. The workspace you’re using stays selected.
- **Return to Tab** moves the page back and selects its workspace. Use the button, press ⇧⌘Return in the small window, click the sidebar pin, or press ⇧⌘Return on a [result marked In window](results/blood-host/0.155/return.png). The website keeps Escape and ⌘Return for its own shortcuts.
- **Close** with ⌘W in the small window to leave the pin in the background. If you move the active page out, Artery prefers your previous live tab or a blank tab. The pin’s saved home stays intact.

These windows belong to the current regular profile. A private window, a sign-in handoff, a Split View pair or a Side Trip cannot become a pinned window. Wait for a page to finish loading and exit Reader, full screen, inspection or device capture before moving it. Return to the browser for pop-ups, file transfers or device access. Close or return pinned windows before closing the main window or their workspace. Quitting ends the live session. Unsaved page contents and separate window positions do not persist across launches.

## Pin previews

To check a timetable while you plan a trip, right-click the pinned timetable and choose **Turn On Pin Preview**. Or select the pin and search for **Pin Preview** in ⌘K. Switch to another tab and pause over the pin for about half a second. Artery shows a small snapshot of the current viewport. Move away to dismiss it. Hover again for a fresh look.

- **Choose each pin.** Previews start off, even for two pins on the same site. The picture can include personal information visible on a page. Use this only on sites you’re comfortable showing to someone nearby. Right-click the pin to turn it off. **⌘K → Turn Off All Pin Previews** clears the choices across all workspaces in this profile.
- **Stay on the page.** The picture appears below the pin grid and New Tab controls, temporarily covering some tab rows. In the icons-only sidebar it floats beside the icons. A hover never opens a new page, wakes a sleeping tab or plays a video. A page already running can still make its own requests. Click the pin to use the actual page.
- **Expect a label when a picture is unavailable.** The tab must already be loaded in the background at the same origin as its pinned home. The feature works on HTTPS pages and local test pages. It skips private windows, visible panes, detected sign-in flows, camera or microphone capture, loading pages, frames and some forms. It cannot identify all sensitive content.
- **Keep the choice local.** The profile stores up to 48 pin IDs with their origins. The preview itself stays in memory and is discarded when dismissed. Closing or unpinning a tab, changing its home, forgetting its site or resetting preferences clears its choice. Reopening, duplicating and saving a session do not grant access.

[Enable on a pin](results/blood-host/0.142/pin-menu.png) · [Standard sidebar](results/blood-host/0.142/pin-wide.png) · [Six pins](results/blood-host/0.142/pin-small.png) · [Icons only](results/blood-host/0.142/pin-rail.png)

## Sidebar

The start page keeps one search field in view. Press **⌘L** to edit the address in the toolbar. **Esc** brings you back to the start page field.

Right-click **New tab** or a shortcut beside it, press **⌘K** and search for **Customize Sidebar**, or open **Settings → Sidebar**. The starting pair is Bookmarks and Tab Overview. You can also choose History, Downloads, Reading List and Media Center. Turn them on in the order you want. To replace one of three shortcuts, turn one off first. Switch them all off to leave New tab and its keyboard hint. The profile keeps the choices across workspaces. Private windows hide the shortcut strip and this settings section.

At the default width, [hovering an ordinary tab](results/blood-host/0.145/sidebar-over.png) reveals only the close button. Its title stays in place. Right-click to pin or file it, or drag directly onto the pins or a folder. Widen the sidebar to 292 points or more to see the extra buttons on hover.

Standard rows are spaced 43 points apart. **Compact tab rows** reduces that to 30 points. The scroll area stays the same size with or without shortcuts. A small accent marks the active tab, using your workspace color when you choose one. A pause over a pin or tab shows its name and site. Hover over a Reading List shortcut for the unread count. The hover card never loads a page.

Drag the sidebar’s right edge to make room for long titles. Each regular profile remembers its expanded width from 220 to 380 points. Shrinking a window temporarily limits that width to keep at least 482 points for the page. Double-click the edge to return to the original 238 points.

Pull left until the titles disappear or choose **Browse → Icons Only in Sidebar**. This leaves 88 points for the sidebar and puts up to six pins in two columns. Existing site icons stay visible. Tabs without an icon can show an initial. Pause over a tab to see the title and site. Click a folder to expand or collapse it. Right-click a tab or pin for its actions. Use the workspace icon beside **+** to choose a workspace or drag a tab to it to move the tab.

Click the sidebar icon at the lower left to restore your preferred width, shortcuts, profile button and optional workspace strip. **⌘K** offers **Collapse Sidebar**, **Expand Sidebar**, **Widen Sidebar**, **Narrow Sidebar** and **Reset Sidebar Width** as applicable. Assign your own key to **Icons Only in Sidebar** in Settings → Shortcuts. Private windows retain the standard width. Top tabs and Compact Mode leave the preference intact.

[Default width](results/blood-host/0.139/sidebar-start.png) · [Wider titles](results/blood-host/0.140/sidebar-start.png) · [Icons only](results/blood-host/0.140/sidebar-light.png) · [Dark compact rows](results/blood-host/0.140/sidebar-dark.png) · [Hover](results/blood-host/0.140/sidebar-hover.png) · [Settings](results/blood-host/0.140/sidebar-settings.png)

## Select tabs in the sidebar

**⌘-click** each tab you want. **⇧-click** selects a range from the last anchor or, if you start with Shift, from the active tab. **⇧⌘-click** adds a range to your selection. Pins and rows inside collapsed folders stay out of the range. A checkmark means selected for an action. The slim accent still marks the page you’re on.

The count and actions temporarily replace **New tab**. Your tabs stay in place. Press **Escape** or click **×** to clear the selection. A plain click opens one tab as usual.

- **File together.** Drag a marked row onto a folder heading. Or click the folder button to choose an existing folder or name a new one. Tabs keep their relative order.
- **Save for later.** The tray button opens a Saved Session review. Check the pages before saving. Full URLs can contain personal information. Private windows support grouping without saving sessions.
- **Review the selection.** Click the count or right-click a marked tab. In icons-only mode, use the count for all actions. In Tab Overview, the **Selected** filter opens with your choices. Use **⌘Return** to group or **⇧⌘Return** to review a session.
- **Close background tabs.** With all selections visible under **Selected**, choose **Close…** and confirm the count. Escape cancels confirmation. Your current tab, pinned tabs, split pairs, reading shelves, unfinished New Tab searches and tabs kept live are protected. Artery checks live pages for edits and media, but custom editors can hide unsaved work. Save important work first.
- **Undo.** Press **⌥⌘Z** once to reverse the entire move or close. A reopened page may need to load again. Rewind does not restore unsaved site data.

[Selection](results/blood-host/0.143/sidebar-selected.png) · [Narrow window](results/blood-host/0.143/sidebar-narrow.png) · [Icons only](results/blood-host/0.143/sidebar-rail.png) · [Review](results/blood-host/0.143/sidebar-review.png) · [Confirmation](results/blood-host/0.143/sidebar-confirm.png)

## Capture Full Page

1. Open a page and choose **Capture Full Page…** in Browse, Page Tools or **⌘K**. Searching for **redact** works too. The [editor](results/blood-host/0.147/order.png) shows the captured document and output dimensions.
2. Select **Crop** and drag over what to keep. Use **Zoom** to magnify a small area and the arrow keys to pan. **Fit** or Home shows the whole output again.
3. Drag with **Cover** to hide private details in black. **Frame** draws a red outline around a detail. Use **Undo** or Delete to undo one change.
4. Check the [covered areas](results/blood-host/0.147/review.png) and the rest of the crop before sharing. **Copy** or ⌘Return copies a flattened PNG. **Save…** or Return writes it under a new filename. Both include the whole crop, even when zoomed. Esc discards the editor. Clipboard history and saved files can outlive the window.

WebKit supplies a PDF of the loaded document. Artery turns that into pixels locally and keeps the source in memory during review. Crop and Cover affect the PNG. They leave the original webpage alone. The PNG contains no editable layers or PDF text. Long pages can be scaled down. Output is limited to 16,777,216 pixels, 16,384 pixels per edge and 64 MiB. The editor accepts 128 edits.

Check the preview on pages with embedded scrollers, lazy loading, video or interactive controls. Some content may be missing or look different. Changing the page, tab or workspace can cancel the capture. To save only the visible pane, use **⇧⌘S**.

## Open on Phone

1. Type **QR** in **⌘K** or choose **Open on Phone…** in Browse or Page Tools. You can also right-click a tab or pin, or press **⌘K** again on a tab, bookmark or history result to search its actions. A background tab stays in place.
2. [Review the exact address](results/blood-host/0.146/phone-review.png). Use Tab or the arrow keys to choose a version. **Original** keeps the whole address. **Clean** removes recognized tracking fields. **Path only** removes everything from the first question mark or hash onward. Artery shows only distinct choices. Removing parts can change where the link opens.
3. Check for private details, including in the path. Anyone who sees the code can use the link. Artery favors Path only for some account or token fields. It cannot identify every sensitive link. Return advances through long links and then shows the [QR code](results/blood-host/0.146/phone-code.png).
4. Scan with your phone’s camera. Use **Back** to review, **Copy QR** or **⌘Return** to copy the image, and **Esc** to close. Clipboard history and other devices may keep copies.

Blood builds the review and uses the Mac’s Core Image QR generator locally. No account, remote QR service or link shortener is involved. The code contains only the selected address. Scanning opens it with the phone’s own browser session. The original page remains unchanged.

Artery accepts serialized HTTP and HTTPS addresses up to 2,048 ASCII bytes. It excludes embedded credentials, known sign-in callbacks and addresses macOS would rewrite. Private windows can use their own tabs. Very dense codes may be harder to scan. Shorten the link if needed.

## Shared tab sets

1. **Choose tabs.** In a regular window, ⌘-click tabs in the sidebar, click the selection count and choose **Share…**. When a filter hides a selection, clear the filter first. To start with the whole workspace, use **⌘K → Share Tabs**.
2. **Review the file.** Click a row to include or exclude its link. Artery strips queries and fragments, so a search or video link may lead to a different page. Check the remaining paths for personal details and private access links. Use **Next** to review every page, then **Save file…**. Choose a new filename and send the file yourself.
3. **Open a set.** Use **⌘K → Open Tab Set** and choose the text file. Previewing the links loads no websites. Review the domains and full addresses, then choose **Open in new workspace**. The first checked link loads with your current profile. Other links wait for you to visit them. The original workspace stays open.

Use the up and down arrows to move, Space to toggle, left and right to change pages and ⌘Return to confirm after review. Escape cancels.

The file begins with `Artery Tabs 1` followed by one HTTPS URL per line. There are no titles, cookies, page contents, folder names or login records in the file. Export skips duplicates, temporary popups, recognized sign-in handoffs and unsupported addresses. Each set holds up to 100 distinct links. To keep the entire address visible, Artery accepts up to 144 ASCII bytes per link, with a lowercase DNS hostname, an alphabetic suffix and no explicit port. Invalid files are rejected as a whole. Private windows and Little Artery cannot send or open sets.

[Selection](results/blood-host/0.144/sidebar-review.png) · [Review outgoing links](results/blood-host/0.144/sidebar-share.png) · [Open a set](results/blood-host/0.144/sidebar-open.png)

## File Shelf

In a regular window, press **⌘K** and choose **Show File Shelf** or **Add Files to Shelf**. Use **+** to pick files or as a drop target. The [shelf floats over the wallpaper](results/blood-host/0.144/sidebar-shelf.png) on New Tab and sits below websites. It stays with this window across workspaces. In [narrow windows](results/blood-host/0.144/sidebar-small.png), use the arrows to reach more files. It holds up to twelve files. When visible it also collects completed downloads, screenshots saved to disk, PDFs and web archives. To add a completed download from this window later, use its tray button in Downloads or press **⌘Return** on the selected row.

Drag from a tile, click its copy button or search for the filename in ⌘K to copy it. Remove one file with its × button. Hiding the shelf retains its list. Clearing it or closing the window releases the file references and leaves the originals alone. If a file changes or moves, add it again. This feature is unavailable in private and Little Artery windows. Finder drag and drop still needs a real desktop test.

## Workspace styles and swipes

Give Work a blue briefcase and Travel a teal airplane. Click **Main** or your current workspace name, then the pencil beside any workspace. **⌘K → Edit Workspace** opens the current one. Choose from ten symbols, eight accent colors and six New Tab backgrounds. **Profile** follows the default in Appearance. A workspace with its own background keeps that choice when you change the default.

Click a choice, or press Tab and Shift–Tab to move between the name, icon, accent and background. Use ← and → within a row. Press Return to save or Escape to discard the draft. The color appears on workspace controls. Website colors and your profile stay the same.

Turn on **Workspace icons above profile** in Settings → Sidebar. With two or more workspaces, click an icon above the profile to switch, or click the active icon to open the chooser. Swipe sideways with two fingers over the sidebar and lift to move one workspace. The first and last wrap around. Swipes need 52 points of horizontal travel and a clear sideways direction. Vertical scrolling and gestures over the page stay with their original views.

**Settings → Tabs → Swipe between workspaces** controls the gesture for this profile. It starts on. **⌃⌘]** and **⌃⌘[** also work with the gesture disabled or the sidebar hidden.

[Edit a workspace](results/blood-host/0.138/workspace-light.png) · [Choose a workspace](results/blood-host/0.138/workspace-dark.png) · [See the sidebar](results/blood-host/0.138/workspace-sidebar.png)

## Find a tab across workspaces

Press **⌘K** and type part of a tab title or site. If two tabs have the same name, you can include the workspace. Try `work invoice` for an invoice in Work. Check the workspace and site under the title, then press **Return** to go straight to that tab. A live editor keeps its draft. If the tab belongs to a split, its partner appears alongside it.

[See the palette in Blood UI](results/blood-host/0.81/workspace.png)

With the field empty, press **Tab** to browse tabs in every workspace in this window. The initial **All** list keeps its usual local shortcuts. For a tab in another workspace, press **⌘K** again to switch or copy its full URL. The address used for matching omits the query and fragment. Copy URL includes both. Switch first to change, close or pair the tab.

Filtering runs locally and leaves sleeping pages alone. Artery checks both the workspace and tab before switching. If the tab moved or closed, you stay where you are. Private and sign-in windows cannot search regular workspaces.

## Switch to an open page

Select a bookmark or history result in **⌘K**, **Bookmarks** or **History**. Press **⌘K** again or click **Actions**. If another tab has the exact address in this workspace, **Switch to Open Tab** appears first. Press Return to go there. Pressing Return on the original result still opens it as usual.

- Artery compares the full address, including the query and fragment. A pin matches the page it shows today. The address label omits query and fragment as usual.
- With duplicates, Artery prefers a live page and uses recent tab order to break ties. **Loads on selection** means that choosing the tab will wake it or start its first load.
- If the destination closes, changes address or loses its live view, the action expires. Open Actions again to see current options.

[Live pin](results/blood-host/0.116/live.png) · [Waiting tab](results/blood-host/0.116/waiting.png)

## Find a closed tab

In a regular window press **⌘K** and type `closed`, or choose **Library → Recently Closed Tabs**. The newest closure appears first. Type a title, site or workspace name to narrow the list. For example, `closed work invoice` finds an invoice you closed in Work. Tab and the arrow keys move through the results.

| Shortcut | Result |
| --- | --- |
| Return | Reopens the selected page in its original workspace and switches there. |
| ⇧⌘Return | Restores the tab to that workspace in the background. It loads when selected. |
| ⌘K again | Shows both actions. Escape returns to the same selection. |
| ⇧⌘T | Reopens the most recent closure in your current workspace. |

[Closed tabs](results/blood-host/0.84/closed.png) · [Reopen actions](results/blood-host/0.84/actions.png)

Artery keeps up to 25 closed web tabs per workspace in memory. Each result shows the workspace and site. The search uses the display title and host. Ordinary pages keep the original address, including the query and fragment. [Temporary sign-in links](#sign-in-and-restart) are excluded. The page loads in a new tab with its pin and saved home, if any. Form contents, page state, navigation lists and extension grants do not come back.

Rewind removes restored tabs from the list. Closing a workspace drops its entries. The list ends with the window and stays out of private windows and system sign-in. Private windows keep their own in-memory **⇧⌘T** stack.

**Clear History** removes visits, all recently closed tabs and Rewind history across the window’s workspaces. **Remove Visits** and **Forget Site** also clear matching closed tabs and discard Rewind layouts containing that site. If a closed pin was away from a forgotten home site, reopening it makes its remaining page the new home. Open tabs and bookmarks stay in place.

## Searchable actions

Find a tab with **⌘K** and press **⌘K** again. Type `pin`, `duplicate`, `split` or `copy link` and press Return. The footer shows which tab will receive the action. Pinning a background tab leaves the current page active.

[Tab actions](results/blood-host/0.46/actions.png) · [Pin a tab](results/blood-host/0.46/pin.png) · [Open a URL](results/blood-host/0.46/url.png)

| Key | In the palette |
| --- | --- |
| ⌘Return | Open a URL, web search, saved page or history result in a new tab |
| ⌥Return | Show another tab or destination beside the current page |
| Tab or Shift-Tab | Cycle categories in the main search, engines in web search or matching actions in the action list |
| Escape | Step back one level, including the previous query, category, row and text selection |
| ⌘Z | Undo an edit in the current field |

Typing in Actions filters just that list. An empty list accepts no selection. Shortcuts in this list apply only to actions still shown. **Search Open Tabs**, **Show Bookmarks**, **Show History**, **Recently Closed Tabs**, **Search the Web**, **Split View** and **Search Engine** also support going back. Artery remembers up to eight levels while the palette is open. Clicking outside dismisses the whole palette.

## Web search

Choose **Browse → Search Engine…** or type **search engine** in ⌘K. Choose DuckDuckGo, Google or Startpage. The checkmark shows your default for the address bar, New Tab and the first web result in ⌘K. New profiles start with DuckDuckGo.

- **Search once.** In ⌘K under **All**, type `? blue sky` or run **Search the Web** and type your terms. Return uses the first engine. Tab, Shift-Tab and the arrow keys move between engines for this search. Your default stays the same.
- **Keep this tab.** Press ⌘K again on a web result for **Open in New Tab** or **Open Beside Current Tab** when viewing a page. Escape returns to the selected engine.
- **Stay local.** Ordinary typing filters local results. Artery builds search URLs locally without asking for suggestions. A recognized address goes in ⌘K without the `?`. The web picker declines recognized addresses and invalid input.

The regular window remembers your engine. A new private window copies the current choice. Changes there end when the window closes. Launching the app directly with `--private` starts with DuckDuckGo. Opening a search sends the terms to that provider. The resulting URL can include your query in [saved tabs and bookmarks](#what-survives-a-restart).

## Keep Tab Live

For a canvas, code editor or long-running task, press **⌘K**, type **Keep Tab Live** and press Return. You can also check **Browse → Keep Tab Live**. To protect another loaded tab without switching, find the tab in **⌘K**, press **⌘K** again and choose the same action. A small bolt appears on its tab, pin or search result. Search for `kept live` to find protected tabs in the current workspace.

**Sleep Inactive Tabs**, **Close Other Tabs**, **Close Tabs Below**, **Close Duplicate Tabs** and **Discard Shelf Item** skip the protected page. **Close Workspace** asks you to move or release protected tabs first. Use **Allow Tab Cleanup** in ⌘K or uncheck the Browse item to remove protection. Both actions leave the page open. Queued pages must load before you can protect them.

The setting belongs to a live view in one window. It follows a tab between workspaces. A separate tab on the same site stays independent. A direct close, navigation, refresh, WebKit process failure or quit can still lose your work. Keep saving important edits. The setting and New Tab drafts stay in memory and never enter the session archive.

## Memory Saver

Open **Browse → Memory Saver** or press **⌘K**, type **memory saver** and press Return. A checkmark in Browse shows when it’s on. Choose it again to turn it off. The regular window remembers your choice. A private window copies it when it opens. Changes there last until you close that window.

By default Artery keeps several recent tabs ready to display while you switch quickly. With Memory Saver on, it keeps up to one extra view when you alternate between two live pages. Opening a blank tab or moving on to a third tab releases the extra view. Returning to another tab may take longer. This setting leaves the documents open. It never reloads a page to save memory. An unsaved draft can still be lost if WebKit stops or the browser quits.

Either way, Low Power Mode disables retention. When macOS reports elevated memory pressure, Artery detaches hidden views at the next refresh and stops keeping additional views attached until the system reports normal. The checkmark reflects your own preference.

## Camera and microphone

A page can ask to use the camera, microphone or both. Check the full site address before deciding. **Return** defaults to **Block**. **Allow** becomes available 450 ms after the prompt first renders. Click it or press Tab and Return. Escape blocks the request. Reload to ask again after blocking.

Artery accepts requests from a focused, top-level HTTPS page in the foreground window. It declines requests from frames inside a page, tabs running an extension, app sign-in windows and sites whose address cannot be shown in full. Switching away, changing documents, closing the tab or waiting 30 seconds dismisses an unanswered request. A decision belongs to that document. Artery saves no camera or microphone approvals to the profile.

An approved page can keep using a device in the background. Select the toolbar indicator or open **Camera and Microphone** in **⌘K** or **Browse**. The list includes muted devices. If several tabs share an address, the list marks the current tab and numbers the others in tab order. Use the arrow keys and Return to stop the selected tab. With multiple calls, **Stop All in Window** stops them together. You can also search for **Stop All Capture in Window** in ⌘K while a device is in use. The indicator stays until WebKit reports that capture has ended.

[Light prompt](results/blood-host/0.29/permission-light.png) · [Dark prompt](results/blood-host/0.29/permission-dark.png) · [One call](results/blood-host/0.29/one-call.png) · [Two calls](results/blood-host/0.29/two-calls.png)

These previews show the Blood UI layer in a test window. WebKit content and macOS window controls render separately. The [test copy](../tests/blood_media.py) has no camera or microphone entitlements. It supplies simulated frame and site information to the installed delegate and simulates device state changes. Real hardware, macOS permission prompts, WebKit reuse of earlier decisions and calling sites still need testing.

## Switch and type

Use **⌘1** through **⌘8** to jump to a tab by position. Count pins first, then the remaining tabs in order. **⌘9** goes to the last tab even when you have a hundred open. **Browse → Go to Tab** lists the available shortcuts. You can keep typing in an editor after a jump.

Tab results in **⌘K** show the position shortcut when available. The current tab keeps its label and the most recent one shows **⌃⇥** instead. The hints follow tab order as you filter results. Pressing a number shortcut from the palette goes to that tab and closes the palette.

Press **Control–Tab** to return to the last tab you used in this window. Press it again to switch back. For example, leave a document to check another page, then press Control–Tab and continue writing. The shortcut also works from New Tab and the command palette.

When macOS delivers several **⇧⌘]** or **⇧⌘[** presses together, Artery goes directly to the final tab. Moving in the opposite direction cancels steps. A pinned tab keeps its place at the front of the list. Skipped pages stay unloaded after a restart. Control–Tab returns to the last tab you saw. Steps that arrive separately still take effect individually.

If the destination is still loading, **⌘K**, **⌘L** and **⌘T** can take your next keystrokes. For example, after a tab switch, type `x`, press **⌘K**, then type `d`. If the page cannot receive the first character, the palette can still open with just `d`. Artery drops the earlier text when it cannot verify the page editor. Holding **⌘K** opens the palette once. Press it again to open Actions.

Look for **⌃⇥** beside the tab in ⌘K, type **last used tab**, or choose **Browse → Switch to Last Used Tab**. Pinning or moving the tab keeps it available. Closing it makes the next most recent open tab eligible. This list holds the last 32 distinct selections in this window. It starts fresh after a relaunch. The shortcut disappears from Browse when there is no recent destination.

Put the cursor in a text box and switch to another tab or workspace. Open **⌘K**, find the original tab, press **Return** and keep typing. You can also press **⌘K** again and choose **Switch to Tab** or type `focus tab`. Escape from the palette returns to the current page.

For a live page, Artery keeps focus in the palette until it has attached the selected page. It briefly holds keystrokes that arrive with Return or immediately afterward while WebKit regains focus. If you switch away and back during that check, Artery discards those keys. It also checks that the original web view still owns the document, even if a replacement has the same address.

You can also type straight after **⇧⌘]** or **⇧⌘[** to continue in the next or previous tab’s editor. **⌘T** followed by text starts a query on a new tab. If you open **⌘K** partway through an address and change your mind, press Escape to return to the unfinished address.

Wait for a loading page to finish. If the destination is loading, changes document, closes or loses focus, Artery can discard the characters that arrived with the shortcut. The same applies if the focus check fails or takes 150 ms, or if more than 128 events arrive in that batch. A live page can also handle typing itself. The tests cover synthetic Mac keystrokes and plain text areas. Other keyboard layouts, input methods, accessibility tools and complex editors need testing.

## Site icons

Right-click a tab and choose **Pin Tab**, or drag it up to **Pin here**. Submitting a different URL or a search from a pin opens a regular tab. This includes a new path on the same site. Resubmitting the current address stays on the pin. A blank pin accepts its first address. Clicking links inside the page, navigating back and following redirects still use the original tab. Hover over a tile and click the crossed-out pin to put it back in the list. You can also use **Browse → Pin or Unpin Tab** or search for **Pin Tab** in ⌘K. Each pin remembers the address it was pinned at as its home URL (and existing pins from older sessions adopt their restored URL on first load). Ordinary clicks always return to the live tab without resetting your work. When a pin navigates elsewhere, a subtle dot marks the tile; hover to click the Home icon or run **Return Pin to Home** in **⌘K**, **⌘K Tab Actions** or **Browse** to open the saved home URL while keeping your live drifted page and unsaved edits in a regular tab without reloading. Choose **Set Pin Home Here** to update a pin’s saved home URL. The first six pins sit in two rows above **New tab**. More pins stay at the start of the scrolling list. Click a tile to return to the same live page. The address field stays borderless in Sidebar, Top Tabs and Compact.

![Six pinned test sites in the light sidebar](results/blood-host/0.27/sidebar-light.png)
![Dark sidebar and the seventh pin in the scrolling list](results/blood-host/0.27/sidebar-dark.png)
![The same icons in Top Tabs](results/blood-host/0.27/top-tabs.png)

Artery keeps the home page’s icon on a pin when you follow links. Choose **Set Pin Home Here** to change both the home and its artwork. For a pin from an older version, open its home page once. If the site has no usable icon, the tile shows a small pin. Ordinary tabs can show a globe. Always check the address because websites supply the artwork.

Regular profiles save up to 48 [pin images](../core/pin_art.blood) per window across workspaces. The session stores 32 × 32 pixels with the pin ID and origin. Older 40 × 40 images still display. Opening the pin’s home page refreshes the image when Artery finds a usable source. Loading a saved image never wakes the tab. Private windows keep their icons in memory. Unpinning drops the saved image at the next checkpoint. Bookmarks do not include image data.

Pins and tab rows use 16-point icons. On a 2× display, each pixel of a saved 32 × 32 image maps to one screen pixel. Artery tries a declared SVG favicon first, then looks for the closest adequate bitmap size. It checks the decoded dimensions and keeps looking when a site supplies a smaller image. A small bitmap can still look soft if the site offers nothing larger.

The [icon reader](../native/site_icons.blood) runs in an isolated WebKit world. It ranks up to 32 declarations, tries up to four distinct favicons or Apple touch icons, and skips broken or transparent images. Pins can also try `/favicon.ico` and `/apple-touch-icon.png` on the home site. It accepts embedded and same-origin images, omits credentials and referrers, and blocks redirects. A site with only third-party icons or icons requiring a login may show the fallback. The site can observe icon requests and WebKit can cache responses.

Each image has a 128 KiB response limit and a 1.4 second time budget. The reader stops trying after 4.2 seconds and the host discards late jobs after five seconds. These limits do not bound WebKit’s internal decoding cost. At most four jobs run at a time per window.

## Web links and app sign-in

By default, an HTTP or HTTPS link opened with **Artery Blood** from another Mac app goes to the original profile. [Link Rules](#link-rules) can send an HTTPS site to a different profile. An empty tab can take the link. If a page is open, the link gets a new tab. If you only have a private window, Artery opens the link in a regular window. External links can appear in the regular session and history. The session can store the full address. Artery removes the query and fragment from history. Opening Artery leaves your default browser unchanged.

When several links arrive together, each follows its own profile and workspace rules. Artery selects the last accepted link in each profile and brings the final destination forward. Earlier links in a profile wait in arrival order. Type `queued` in **⌘K** to find them. An incoming link can use an empty tab once. Pinned tabs, split pairs and New Tab drafts keep their places. A pending permission question or open palette can delay delivery until you finish.

For regular tabs with the ad blocker on, each accepted destination enters the session before the first request. If rules fail to compile, the pages stay on hold. A clean quit and restart retains their full URLs, including queries and fragments, except for [temporary sign-in links](#sign-in-and-restart). A newer arrival can return a page that is still waiting for its first load to the queue. A page that has already loaded keeps its document.

### Little Artery

In your original regular profile, press **⌘K**, type **Little Artery**, then choose **Turn On Little Artery**. You can also use **Browse → Preview External Links in Little Artery**. The setting starts off. You can try a public link from another Mac app using **Open With** where available. There is no need to change the default browser.

- **Open in Artery** or **⌘Return** moves the live page into a new tab in the current workspace. You can continue editing or reading from the same spot.
- **Escape** or **⌘W** dismisses the preview. Artery tries to give focus back to the app that was in front when the link arrived. Keep the page before closing if you have unsaved work.
- Links routed to another profile, links with workspace rules, batches of links and additional links while a preview is open use normal tab routing. This keeps the first preview intact. If the main window has a prompt or the palette open, finish there before keeping the page.

Little Artery uses the original profile’s regular cookies, site storage, history preference, ad blocker and Clean Links setting. Closing the preview can leave a history entry and site data. An unkept preview stays out of session restore. File selection, downloads, pop-ups and media capture require the full browser. If the whole origin cannot fit above the page, widen the window or open the page in Artery.

### Sign in from another app

[Apple’s browser sign-in guide](https://developer.apple.com/documentation/authenticationservices/supporting-single-sign-on-in-a-web-browser-app) describes a separate path for an app to request web sign-in through the default browser. Artery registers a [handler](../native/system_sessions.blood) for one request at a time. A sign-in launch can wait up to 15 seconds for a request without opening the regular browser profile. The [sign-in window](../native/login_window.blood) shows the full committed origin above the page. Use Back or ⌘[ for an earlier step. Click **Cancel** or press ⌘W to stop.

![Regular sign-in with local fixture address](results/blood-host/0.26/regular.png)
![Private sign-in with local fixture address](results/blood-host/0.26/private.png)

A regular system sign-in can use and change the default profile’s WebKit cookies. A private request uses its own temporary store. The window stays out of tabs, saved pages, history and ⌘K. During navigation the page stays hidden until the new origin is ready. The [delegate](../native/login_delegate.blood) uses Apple’s matcher and the [shared Blood policy](../core/sign_in.blood) to return a matching main-frame callback once, with its query and fragment. The caller must validate the reply.

Use synthetic accounts only. The normal build requires HTTPS sign-in pages with a complete origin that fits the toolbar. Requests with extra headers are rejected. Popups, downloads, file selection, media capture and extensions are unavailable in this window. Actual system dispatch from a calling app, identity providers, autofill, password saving, MFA and passkeys still need testing.

## Move bookmarks

In a regular window, use the **Library** menu or search for these commands in **⌘K**. Try a copy of a test export. Private windows have no access to this library.

- **Import Bookmarks…** opens an HTML file for review. Check the count, website and folder for each page. Use ← and → to page through the list. Return initially cancels. Press Tab then Return, or click **Import**, to accept. A saved-page edit invalidates the review. No webpage opens during import.
- **Show Bookmarks** (⌥⌘B) searches imported folders as well as titles and addresses.
- **Undo Last Bookmark Import…** reviews only entries still marked as part of that batch. Removing and saving a page yourself keeps it through undo. Undo survives restarts. A later nonempty import replaces the last undo opportunity.
- **Export Bookmarks…** requires a new filename. The HTML includes titles, folders and full addresses, which can contain private query strings or fragments. History, cookies, icons and credentials from password managers are excluded.

![Review six new pages with duplicates and unsupported links counted separately](results/blood-host/0.25/import.png)
![Undo the five entries still marked as imported](results/blood-host/0.25/undo.png)

The [file worker](../native/bookmarks.blood) and [HTML reader](../native/bookmark_html.blood) accept UTF-8 Netscape-style lists and HTTP or HTTPS links without user information. The first occurrence of an address wins. Existing titles stay. Artery normalizes whitespace and removes directional controls from labels. Empty folders, toolbar placement, icon metadata and descriptions do not round-trip.

The selected file must be a regular file with one link. Symlinks are rejected at the selected path. Limits include 16 MiB per input or output, 160,000 opening angle brackets, 20,000 candidate links, 32 folder levels and 16 MiB of combined accepted link text. Titles can use 512 UTF-8 bytes, addresses 4,096 and folder paths 1,024. Review counts pages beyond the 10,000-page library limit. A confirmation that would exceed 10 MiB of serialized saved pages fails to leave space for visits.

## Saved test logins

For a new dummy account, type a username, focus the empty password field and click **Use Strong Password**. Check the site and prefilled name. The toolbar still offers **Strong Password**. **Save & Fill** saves before filling. The site still needs you to submit the form. See [supported sign-up forms and cleanup](sign-in.md#strong-passwords).

In a regular window, choose **⌘K → Save Login** on an HTTPS site. Enter a disposable account in the masked Mac sheet. Choose **Saved login** or the key icon to submit a compatible empty sign-in form. To [test a new account across launches](sign-in.md#sign-in-after-relaunch), reopen the same profile. If the form appeared late, use **Check Login Form**. Choose **Manage Logins** to update or delete a test entry. See [recognition, Keychain storage and limitations](sign-in.md#saved-test-logins).

## One-click demo login

1. In a regular window press **⌘K**, type `test login` and press Return to open The Internet. For both options, type `login demos` and choose a site. This opens a new tab and leaves the form untouched. You can also open [The Internet](https://the-internet.herokuapp.com/login) or [Expand Testing](https://practice.expandtesting.com/login) in a regular tab. Each site supplies a public account for practicing sign-in.
2. Let the page finish loading. Keep the username and password empty. Scroll the whole form into view if necessary.
3. Click **Demo login** beside the address. The keyboard equivalent is **⌘K**, type exactly `demo login`, then choose **Demo Login**. The normal extension key and **⇧⌘L** still use your approved extension.
4. Check the site's `/secure` page for its logout control. Log out when done. A regular tab uses normal website storage, so the test site can keep a session cookie.

If the result expires while ⌘K is open, check the site shown on the row. **Refresh Demo Login** updates the choice for the original tab and site. It keeps your search, selection and keyboard focus. You must choose **Demo Login** again to start sign-in. A different site, different tab or unavailable form page leaves the old result disabled.

Only the two exact HTTPS login URLs qualify. The button is unavailable in private windows, recovery, system sign-in windows, Reader, inspected pages and tabs with an extension. The form must have the expected visible controls and same-origin POST destination. The action refuses prefilled fields, an obscured control or an unexpected form. A refusal never triggers an automatic submission.

The [Blood implementation](../native/practice.blood) checks the form without passing credentials. Only after that check succeeds does it read the [disposable Keychain](../native/test_vault.blood) in the background. Artery rechecks the window, tab selection, document, exact site and the original form controls before filling. Replacing a control, temporarily removing it or changing the form’s destination and then putting it back invalidates the click. Switching windows or changing the page address cancels a pending check or lookup. Resetting the form also cancels an active reservation, even when the site reuses the same fields. An interrupted lookup or a refusal before filling allows another click on the same eligible page. If submission may already have started, check the site before continuing. Artery cannot recall a request already sent.

Opening a Side Trip or starting Bring Back cancels an unfinished check or lookup. Returning can cancel it even when the original pane already has focus. An unfinished address stays with its tab. Check the site's current state and use a fresh click if the button reappears. Artery never retries a submission for you.

Artery uses the site's published test pair. A click sends that public pair to the real site. Scripts on that page may see it. The demo button works only on those two sites and always uses the public sample.

## Artery Logins preview

Moving to a different window or changing the active page’s URL cancels a pending account choice, lookup, Studio approval, save or update. This includes changing steps and returning to the original address before Artery processes the click. Open **Try Artery Logins** again to start a fresh sign-in.

Press **⌘K** in a regular window and choose **Try Artery Logins**. The Blood UI card shows the reserved address `login.artery.invalid` and two fictional accounts.

- **Personal** signs in with one click. The local form checks the username and password together.
- **Studio** enters the username first. Once the page accepts it, Artery retrieves the matching test password and submits it on the next form. Choose **Approve Studio sign-in** to complete the simulated second factor. No code, device or authenticator is involved.

Choose **Manage logins** and pick [an account](results/blood-host/0.112/details.png) to try changes in this window.

- **Try a new password** signs in with a different fixed sample. After a successful sign-in, choose [Update password](results/blood-host/0.112/update.png) to replace the saved sample. **Not now** keeps the previous password. Reopen the picker and choose the account to use the saved version.
- **Remove login…** asks for confirmation. After removal, the account stays off the picker. **Manage logins** remains available even if you remove both accounts.
- For a removed account, choose **Try an unsaved login**. After the sign-in, choose [Save login](results/blood-host/0.112/save.png) to put the account back on the picker. **Not now** leaves it unsaved. Alternatively, **Restore login** brings back the original sample without signing in.

Studio requires simulated approval before either offer. The demo accepts no typed passwords. The screenshots are offscreen renders of the Blood UI.

Use Tab or the arrow keys to move and Return or Space to choose. Return defaults to **Not now** for saving and updating, **Cancel** for sign-in and removal, **Back** on account details and **Done** on the list. Escape or a click outside closes the card. Closing it after confirming a change lets that change finish. Each choice expires after a minute. A background window, a changed tab or document, or a competing permission request cancels the attempt. The preview is unavailable in private, recovery and system sign-in windows.

If the demo Keychain is unavailable, the password is rejected, the form changes or the attempt times out, the picker explains what happened. Choose an account again to start from scratch. No retry runs automatically. Studio still requires a separate approval.

The card accepts no destination. Each regular window starts with both samples. The management card identifies the storage used after the first action. This local preview uses a temporary macOS Keychain. A separately provisioned test build can try the [Data Protection adapter](https://github.com/nyfeblade/Artery/blob/main/docs/sign-in.md#data-protection-keychain-trial). Closing the window drains pending work and attempts to delete the samples. A crash or a cleanup failure can leave synthetic files behind. The demo runs in a separate, nonpersistent WebKit view. The local forms prevent network submission and clear the fields. The active website receives no demo data. See [the account review](https://github.com/nyfeblade/Artery/blob/main/docs/sign-in.md#artery-logins-review) before working on persistent storage.

## Browser Passkey Access

In a regular window, press **⌘K** and type **Browser Passkey Access**. The local preview shows **Requires an Apple-approved build** before you select the command. It never opens the system permission prompt.

In a provisioned build, choose the command to check the current decision. Artery asks macOS for permission only if you have yet to decide. A denial or an unknown response never triggers another prompt. After a reply, Artery checks the current permission again before reporting approval.

If you switch tabs or close the window, Artery discards the pending result. After two minutes it stops waiting. You can check again from ⌘K. Discarding the result in Artery leaves the system decision alone.

The command never lists credentials. Website authentication stays with WebKit. Permission alone cannot confirm a successful sign-in.

## Find an approved site

In ⌘K, type `logins` to see approved site extensions in this window. The current document comes first, then tabs matching its scheme, host and port, then other sites. Within each group, recently visited tabs come first. The Mac Passwords app, extension setup, offline Artery Logins preview and links to the two public practice sites appear below the sites when available. The practice links only open pages.

Type `logins example.org` to filter by host, or include a port as in `logins example.org:8443`. Exact matches take priority over partial matches. Check the full site and tab number before pressing Return. **Tab** and **Shift-Tab** cycle through results. **Return** opens the selected extension action. Use [autofill](#autofill-with-a-site-extension) separately. A reload, in-page URL change, closed tab or changed selection can invalidate the choice.

The [local filter](../core/extension_access.blood) reads a small list of approved origins. It does not search page titles, paths, forms, passwords or usernames. It omits abbreviated origins, entries still loading and private extension results. Use **⌥⌘P** to open Apple Passwords directly. Artery receives no account or passkey data from that command.

## Autofill with a site extension

In a regular window, [approve a trusted test extension](#extensions-for-one-site) on an HTTPS test page. In the newly opened tab, use any of these controls.

- Click the **key** beside the address. The puzzle piece still opens the extension.
- Press **⇧⌘L**, or choose **Browse → Autofill Login with Extension**.
- Open **⌘K**, type **autofill**, check the site and press Return. **Password manager** still opens the provider picker or popup.

When a site asks for your email first, advance to the next step and use the key again for the password. If the URL changes, Artery closes an outdated provider popup and retires previous ⌘K login choices. Switching away from the tab cancels a queued fill even if you switch straight back. A new address never triggers the autofill command by itself.

Keep ⌘K open if a site reloads or advances to the password step. While the page is loading or handling a sign-in callback, the old result stays in place and Return does nothing. Once the same approved site is ready, **Page changed** or **Choice expired** appears beside **Refresh Autofill** or **Refresh Extension**. Choose Refresh to review the updated result. Check the site and sign-in step before pressing Return again to ask the extension to act.

Switching windows expires pending sign-in choices even if you return to the same tab. In ⌘K, use **Refresh Autofill** or **Refresh Extension** when offered. Refreshing a choice leaves your query in place. Check the site before choosing the action again. Artery cannot retract a command already handed to an extension.

Switching tabs requires a new search. Leaving the approved origin ends access, even if the new site uses the same tab. If the provider popup closes, open it again on an approved page.

Artery checks existing sign-in controls in the selected tab while command search or a provider popup is open. This check requires an approved extension with an autofill action. It expires after one minute and never reads what you type.

Artery withholds the key, site-specific login choices and the tab URL it supplies to the extension on [recognized sign-in callbacks](#sign-in-and-restart). They can return when the site moves to a clean address. An extension with permission to run its own scripts can still see that page. Only grant access to providers you trust.

The key appears when the active extension advertises the `autofill_login` command. This is the identifier we found in the Bitwarden packages. It is not proof of the extension’s identity or ability to fill. Any extension can declare it. The shortcut follows [Bitwarden’s keyboard convention](https://bitwarden.com/help/keyboard-shortcuts/). On a site with multiple accounts, the extension decides whether to pick one, show a choice or cycle through matches. To choose an account yourself, try its popup with **⇧⌘E** first.

Artery asks the extension to fill via [WebKit’s command API](https://developer.apple.com/documentation/webkit/wkwebextensioncontext/performcommand%28_%3A%29). It does not receive the credentials or a result confirming that a fill occurred. Artery never submits a form for this command. An extension with page access can submit forms on its own. The warning icon opens **Extension Access** when WebKit reports trouble.

**Use synthetic accounts only.** No production vault, passkey or MFA workflow has been verified. The [0.42 tests](#042-verification) distinguish a working test extension from a command reaching WebKit.

## Open Passwords

Press **⌥⌘P** or choose **Browse → Open Passwords**. You can also type **passwords** in ⌘K and choose **Open Passwords**. Use the Mac app to unlock and search your saved accounts. The browser keeps the current tab in place. The same command works in a private window. Opening an external app takes you outside the private window.

The [command](../native/passwords.blood) accepts no site or search text. It checks the bundle identifier at the fixed system path, then passes that app’s file URL to NSWorkspace. It never asks for a list of accounts, reads a vault or copies a password. Artery cannot fill a form or request a passkey with this shortcut.

Type **password manager** in ⌘K to see the current tab’s approved extension first, followed by approved tabs in this window and the Mac app. Exact requests take precedence over conflicting page titles. Type a full URL to navigate as usual.

## Extensions for one site

Use a trusted test package and synthetic accounts only. On macOS 15.4 or later, load an HTTPS test page in a regular tab. Press ⌘K and type **extension**. Choose **Open Site With Extension**. The same command is in Browse. Select a WebExtension ZIP, Firefox XPI or Mac app containing one Safari web extension. Selecting an app reads its web resources without launching the app. A native AutoFill plug-in alone cannot supply a web extension.

1. Review the site and unverified package name. Cancel is the default. The sheet reports withheld permissions and the subset WebKit did not recognize.
2. **Allow in New Tab** requests the address again. Your original document stays open. Artery discards the approval if the source tab or document changed.
3. Press **⇧⌘E** or use the puzzle piece to show the extension’s toolbar action. Search for **Extension Access** to check the site, temporary storage and WebKit status. After three seconds without a popup, Artery cancels the action and shows a warning. Open **Extension Access** to retry.
4. From another tab or New Tab in that window, type **password manager** in ⌘K. Select **Switch and Show Extension** using the site and tab number. If that tab reloads, the result stays in place and becomes unavailable. When **Page changed** appears, choose **Refresh Extension** to review the updated result. Your draft stays in the current tab. Check the tab number, then choose **Switch and Show Extension** again to switch. A reload also dismisses the old popup.
5. Close the extension tab to end the grant. Duplicating, reopening or restoring the tab carries over only the page. A GET to a different host, port or scheme leaves the extension behind. Cross-origin form submissions and popup windows from the extension tab are blocked. Private windows have no extension controls.

An approved extension can read and change the site and matching frames on any port, including sign-in forms. It can send data over the network. The tab shares ordinary site cookies. Closing it cannot undo account or website changes. Buttons inside the webpage may come from the site itself. Artery grants only the host pattern and temporary extension storage if requested. It does not verify publishers, unlock vaults, index accounts or install packages persistently.

The [importer](../native/extension_import.blood) copies the selection into private temporary storage and releases access to the source before WebKit parses the copy. Closing the extension tab or canceling review removes the copy. A crash may leave temporary files.

- For a Mac app, the [reader](../native/extension_resources.blood) checks plug-in metadata and copies only the selected web extension’s Resources directory. The limits are 128 entries in PlugIns, 1 MiB per metadata file, 100 MB of web resources, 4,096 resource entries and 16 subfolder levels. Linked resources and multiple matching plug-ins are refused. Native executables and native messaging handlers elsewhere in the bundle stay outside the copy.
- For a ZIP or XPI, the 100 MB limit covers compressed bytes. Artery does not bound the expanded size or verify package signatures. It gives WebKit a private ZIP copy of the original bytes. A package that passes review may still rely on APIs or permissions unavailable here.

[WebKit can read a directory or ZIP](https://developer.apple.com/documentation/webkit/wkwebextension/init%28resourcebaseurl%3A%29). [WebKit](https://developer.apple.com/documentation/webkit/wkwebextensioncontroller) manages each [single-tab context](../native/extensions.blood) and [toolbar action](https://developer.apple.com/documentation/webkit/wkwebextensioncontext/performaction%28for%3A%29). The [delegate](../native/extension_target.blood) presents the popup for a recent action on the selected tab.

## Downloads and uploads

Follow a download link in an ordinary tab. Check the source on the Mac save sheet and choose a filename. If that name is taken, Artery suggests a numbered copy and waits for your approval. You can close the source tab once the transfer starts. Files you save from a private window remain on disk.

Open **Downloads** with **⌥⌘L**, Browse, Settings → Library, ⌘K or the arrow that appears during a transfer. Tab and the up and down arrows select a file. The left and right arrows move between groups of four. Press Return to show a saved item in Finder. Delete cancels a transfer or forgets a finished item.

If another file takes your chosen name during a download, select the **Name in use** row and press **Return** or click **Save As…**. Choose a new name on the same disk. The completed file is ready to save without another request. Cancelling this sheet or using **Clear finished** keeps the copy available. **Delete** discards the unsaved copy and leaves the existing file untouched.

Each window keeps eight active transfers and the most recent 32 finished downloads in memory. Files waiting for a name count toward the active limit. Closing a window or quitting asks before stopping transfers or discarding unsaved files. Incomplete transfers do not survive a restart.

### Download Folders

If you save train tickets in a Travel folder, choose that folder when saving the first ticket. After the download finishes, open **⌥⌘L**, select the file and press **⇧Return**. Check the HTTPS site, folder and example filename. Choose **Use folder**. The next download from that site starts with your preferred folder in the Mac Save dialog. Check the location and filename each time. A moved or unavailable directory may cause macOS to offer another location.

- Choose **⌘K → [Download Folders](results/blood-host/0.153/folders.png)** or click **Folders** in Downloads. The list pairs remembered sites with folders and offers recent choices from this window’s successful HTTPS transfers. The site is the server that delivered the file, which can differ from the page you visited. The host and port must match exactly.
- To [change a suggestion](results/blood-host/0.153/change.png), save another file from the site to a different folder. Review that entry and choose **Change**. To [forget it](results/blood-host/0.153/forget.png), select the remembered entry and confirm **Forget**. Files stay in place. A recent folder can still appear as a choice until you clear the row or close the window.
- Use ↑ and ↓ to select, ← and → to page and Return to review. Confirmation starts on Cancel. Press Tab and Return to accept or Escape to go back.
- Each regular profile can remember 32 sites. The local download settings and recovery copy store the site and directory path in plain text. This is a separate choice from remembering or clearing download history. Older history entries alone cannot create a suggestion. The folder list stays out of general search and exported preferences.
- Private windows, uploads, HTTP and blob URLs skip these suggestions. A collision keeps the folder you chose for the current file while Artery suggests a numbered name. The preference gives Artery no standing permission to write to the folder.

### Find a download

Press **Space** in Downloads, click the magnifying glass or choose **Search Downloads** in ⌘K. Search by filename, site or the details on the row. **⌥←** and **⌥→** change groups. Active includes transfers waiting for a filename. Needs attention includes those files, interruptions and cancellations. Press **Escape** to clear a search. Use the × on a saved item to remove it from the list.

### Remember downloads

Choose **Remember downloads…** and confirm. **⌥Return** opens this choice from the list. History starts off. Each regular profile can keep the latest 200 distinct completed file locations across restarts. New transfers must start and finish with recording enabled. Private windows never record them. Pausing browsing history also pauses download recording.

The local profile and its recovery copy store file paths, originating hosts when available, dates and reported sizes in plain text. Artery leaves out full request URLs, request bodies and cookies. These details stay out of general ⌘K results and preference exports. **Show in Finder** looks for the saved location on demand. Moving a file can break that link. Another file at the same location can take its place.

**Clear finished** on the unfiltered list clears completed, cancelled and failed entries. Active transfers and files awaiting Save As remain. Choose **History on** and confirm **Turn off** to erase persistent history and stop recording. Recent window entries remain until cleared or closed. Neither action deletes files. Clearing browsing history is a separate operation.

### Retry an interrupted download

**Retry** starts a fresh download and asks for a destination. It is available for eligible HTTPS GETs while the same page and tab are still active. The request and the page must have the same origin. Redirects, query strings, fragments and form submissions are excluded. For other transfers, visit the source again. A file already waiting for **Save As** needs no new request.

### File handling

[WebKit](https://developer.apple.com/documentation/webkit/wkdownloaddelegate) writes into a fresh [temporary directory](https://developer.apple.com/documentation/foundation/filemanager/searchpathdirectory/itemreplacementdirectory) on the selected volume. After completion, [Artery](../native/transfers.blood) uses an exclusive rename. A file created at the chosen location during transfer wins the name. Artery never opens a download automatically.

For uploads, check the requesting frame’s origin on the Open sheet. A website can read and send the files you choose. A folder can include nested files. [Artery’s picker](../native/file_picker.blood) uses [WebKit’s selection parameters](https://developer.apple.com/documentation/webkit/wkopenpanelparameters) and checks the selected tab, document and page URL again on return. Switch away or reload to invalidate a pending upload. WebKit manages subframe lifetime.

The sandbox allows [read and write access to user-selected files](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.files.user-selected.read-write). The browser has no blanket Downloads folder entitlement.

## Clear Browser Cache

Choose **Browse → Clear Browser Cache…** or type **clear cache** in **⌘K**. Review the scope and click **Clear Cache**. Return defaults to Cancel.

- In a regular window the command covers all sites across regular workspaces. In a private window it applies only to that window.
- Artery asks WebKit to remove cached files from memory and disk. Cookies, offline Cache Storage, IndexedDB, local and session storage, history, recently closed tabs, bookmarks and open tabs stay. Pages may load more slowly on the next visit.
- The [Blood host](../native/browser_cache.blood) checks that the same window still has the reviewed store. It checks WebKit's cache records after removal. Open tabs can cache files again immediately.

For one broken page, try **⇧⌘R** to reload from the origin. For one site's cache, use [Manage Site Data](#manage-site-data).

## Manage Site Data

Press **⌘K**, type **site data**, and press Return. You can also choose **Manage Site Data…** in Browse or the ••• menu. The current site appears first if it has an entry. Type to filter the list, then press Return on a site. Pick an action with the arrows or Tab and press Return to review. Cancel is the default on the Mac sheet. Escape in the picker returns to the previous list and restores your filter.

![Site Data in a 720 × 440 Blood window](results/blood-host/0.24/sites.png)
![Reviewing the selected site](results/blood-host/0.24/actions.png)

| Action | What changes |
| --- | --- |
| Clear Cache Only | Clears disk and memory caches. Keeps cookies, offline storage and visits. |
| Clear Website Data | Clears the listed WebKit storage, cookies and caches. This can sign you out and erase offline work. |
| Remove Visits | Removes matching history entries and recently closed tabs. Keeps WebKit storage. |
| Forget Site | Clears website data, visits and matching legacy price records. |

Only applicable actions appear. Review the domain and window in the sheet. A WebKit group can include several subdomains, schemes and ports. A host listed only in history is an exact match. Open tabs, their back lists, pins, bookmarks, saved files and separate extension storage stay. A private window has its own WebKit store and its own recently closed tabs. An open page can recreate data immediately.

The [WebKit adapter](../native/site_records.blood) requests record names and categories when you open the picker. It never requests cookie contents. It uses [record-specific removal](https://developer.apple.com/documentation/webkit/wkwebsitedatastore/removedata%28oftypes%3Afor%3Acompletionhandler%3A%29?language=swift). Unknown storage types and ambiguous record names are omitted. [The picker](../native/sites.blood) checks the selection, page, group and relevant history and types again after approval. If the scope changed, review it again. A history write failure stops Forget Site before it can clear WebKit storage. The independent stores can still diverge if the app quits between steps. Artery checks the website records again after removal.

## New Tab and Appearance

Open **⌘, → General → Appearance & backgrounds** or choose **Appearance** in **⌘K**. Select a background to see it behind the panel on a blank tab. Use Tab or the arrow keys to move and Space or Return to choose. Done and Escape keep the selection. **Reset to Defaults** restores System, Sidebar and Ribbon together.

- **Ribbon**, **Bloom** and **Axis** switch artwork with the window’s light or dark appearance. Ribbon uses the folded red artwork from the Split browser study.
- **Title** and **Split** are two dark stills from the launch film. They keep light lettering and a dark search field in either window theme.
- **Horizon** keeps the original quiet curves. Profiles saved before the background picker open with Horizon. Fresh profiles start with Ribbon.

The regular window remembers your choice. A private window opened with ⇧⌘N starts with the same appearance. Changes there last until the window closes. Type in New Tab to open a location, or click **⌘K** inside the field to search commands and tabs.

On New Tab the wallpaper continues behind the address bar. Increased Contrast keeps a solid toolbar. The center search field keeps its own draft, including through changes to Appearance. Press ⌘L to edit a separate address, then Escape to return to the center field. Websites retain their own toolbar and page boundaries.

![New Tab with the Ribbon wallpaper and a transparent toolbar](results/blood-host/0.45/new-tab.png)

[Light Ribbon](results/blood-host/0.20/new-tab-light.png) · [Appearance panel](results/blood-host/0.20/appearance.png) · [Axis at 720 × 440](results/blood-host/0.20/axis-small.png)

These Blood UI renders show example windows. The smaller linked views come from 0.20. They omit native macOS window buttons. The [art loader](../native/art.blood) reads PNGs from the app bundle. One full background, the selected Split wordmark and small tile previews can stay in a window’s texture cache. Websites never provide the filenames. The [layout](../core/art.blood) uses proportional cropping and leaves room for the sun or sphere.

## Links and recovery

A user-opened popup becomes a separate tab. WebKit handles the relationship between the two pages, including links that request `noopener`. Closing the new tab returns to its opener when available. Automatic popups are disabled. The [navigation policy](../native/policy.blood) checks page actions and responses. Unsupported app links leave the page in place. Top-level attachments go to the download delegate. Embedded attachments and downloads from extension tabs are blocked.

### Sign-in popups

If a page opens a sign-in tab while you’re still on that page, Artery switches to it. If you’ve returned to your draft, started editing the address or opened ⌘K, the popup waits in a background tab in the source page’s workspace. Select the new tab to continue. If it finishes before Artery can display it, the page can still receive its result.

When the popup closes, your current selection stays put if you’ve moved on. If you’re still in the popup, Artery returns first to its own split partner, then to the page that opened it. If that page closed or moved to another workspace during a Side Trip, Artery looks for the other pane of the original split in the same workspace. This keeps an unread link from opening in place of a draft.

**Sleep Inactive Tabs** and group cleanup keep both tabs live until the popup closes. The protection also covers links that open an independent tab. Choosing **Return Pin to Home** moves the original page and its popup relationship to the regular tab. Closing a tab or workspace yourself can interrupt the sign-in.

When a popup closes itself, Artery keeps it out of Recently Closed and removes it from Rewind layouts. **⌘W** still lets you reopen ordinary pages. [Temporary sign-in links](#sign-in-and-restart) have separate recovery rules. See the [test scope](https://github.com/nyfeblade/Artery/blob/main/docs/sign-in.md#popup-compatibility).

### Retry a page

After a failed GET, choose **Retry** or press **⌘R** to request the failed address. When the previous page is still visible, the toolbar keeps that page’s address. A failed form POST does not get a Retry button. Return to the form to try again. If WebKit reports a process exit, Artery clears Find and offers recovery for eligible pages. There is no guarantee that a draft inside a terminated process can be recovered.

## Find on Page

Press **⌘F** or choose **Find on Page** in ⌘K. Type a phrase. The page scrolls to the match. In Split View, Find opens under the address of the focused pane and leaves the other page in place.

- Press **Return** or **⌘G** to move forward. **Shift-Return** or **⇧⌘G** goes back. The arrows wrap at either end of the page.
- Click **Aa** to match capitalization. A miss shows **No matches**, or **0** in narrow panes. WebKit reports whether it found a match, so the strip does not display a running count.
- Press **⌘F** again to select the query. Press **Escape** in the field or click **×** to close Find. Switching panes or tabs, opening another browser tool, or loading a new document clears the query. Artery does not add it to its library or saved session.

[Blood UI](../core/find.blood) draws the strip. The [host](../native/find.blood) sends the query to WebKit’s find operation. Each asynchronous reply must still match the active request on the original window. Artery does not inject a search script into websites.

![Find strip beneath a dark page address during the local WebKit test](results/blood-host/0.19/find-1.png)

The preview shows Blood UI’s offscreen toolbar during a local page test. The loopback address belongs to the fixture. The [case-sensitive state](results/blood-host/0.19/find-2.png) shows the same query with no match.

## Work in two pages

Press `⌘\` on a webpage. Type a URL or choose an open tab, saved page or recent visit. You can also search **Split View** in ⌘K. Press Escape to go back one level. For a selected search result, press ⌘K again and choose **Open Beside Current Tab**.

- Click either page or press `⌥⌘\` to focus it. Its address appears in heavier type. Click either address to edit it in the full toolbar. Zoom, Back, Reload and ⌘W act on the focused page.
- Drag the divider and double-click to reset it. Search ⌘K for **Swap Panes**, **Widen Current Pane**, **Narrow Current Pane** or **Equalize Panes**. These actions are also in Browse.
- Open another tab to put the pair aside. Select either member to return. A tab can be in one pair at a time. **Change Split View** keeps the focused tab and replaces its partner. The previous partner stays open.
- Press `⌘\` to separate the pages. Closing one side keeps the other in front. Private windows keep their pairs only until they close.

## Sign-in and restart

Artery also recognizes common email verification, magic link and password reset parameters. It treats ambiguous fields such as `token` as temporary only on account routes. A link can still open normally. It stays out of Rewind, Recently Closed and both automatic recovery files. When reopening a previously saved session, Artery skips recognized one-time links while leaving the original collection intact. Existing bookmarks and Reading List notes remain on disk.

If you quit during a sign-in, start it again from the site. Artery keeps the live request intact and excludes recognized sign-in links from both session copies, visit history, Recently Closed and Rewind. Memory Saver leaves these pages awake. The rule covers all workspaces.

An ordinary sign-in popup with its opener in the same workspace drops out of the saved session. If you were viewing that popup, Artery selects the opener on restart. A pin returns to its saved home when available. Other affected tabs keep their place as empty tabs. When reading an older session, Artery applies the same URL checks before loading a page and schedules a rewrite of both writable copies.

The [Blood checks](../core/signin_recovery.blood) recognize common sign-in parameters, including paired code and state fields and tokens in fragments. A filter like `?code=US` on a catalog page survives. Sites can use other formats, and some ordinary links can resemble callbacks. Keep sensitive accounts in your daily browser. [Scope and limits](https://github.com/nyfeblade/Artery/blob/main/docs/sign-in.md#session-recovery)

## What survives a restart

The Blood host has its own sandbox, `dev.artery.bloodhost`. It does not read the desktop alpha’s profile. WebKit manages regular site data separately. Artery saves local, readable JSON in the container’s `Library/Application Support/Artery` folder.

- `window-v1.json` records tabs, their order, pins, current selection, theme, background, layout, Memory Saver, default search engine, paired tab IDs and divider positions. A normal restart loads just the selected page or both pages of the active pair. The other pages wait until selected. Older windows without a Memory Saver setting use the fast default. Tabs retain their last committed address subject to the [sign-in checks](#sign-in-and-restart). Form drafts, back lists, page zoom and closed-tab undo are in memory only.
- `library-v1.json` records up to 10,000 bookmarks and 512 recent addresses. History excludes query strings and fragments. Bookmarks and tabs can include full URLs with sensitive parameters. There is no password vault.
- Both archives have a `.recovery` copy and a 16 MiB limit each. A valid primary takes precedence. When the files match, Artery validates the contents once. If the copies differ and at least one is valid, the next save repairs the missing, damaged or stale copy. Artery preserves damaged bytes in `.unreadable.*` files before replacing them. Copies, including temporary files left by interrupted writes, may retain older data. Quit before moving files.
- A one-byte `window.open` file signals an interrupted session. Interrupted, read-only and recovered windows discard pairings in memory so a companion cannot load unexpectedly. The next launch pauses a selected page until Return, **Open Tab** or a tab choice. ⌘T starts a new tab. Quitting while still paused keeps the prompt for the next launch.
- The original profile retains its existing files. The [profile directory](../native/browser_profiles.blood) keeps a mirrored `Profiles/index-v1.json` with display names and stable UUIDs. Other profiles use `Profiles/<uuid>` and a [persistent WebKit store for that identifier](https://developer.apple.com/documentation/webkit/wkwebsitedatastore/init%28foridentifier%3A%29). Renaming keeps the same files and store.
- Each regular window holds an exclusive lock on its own folder. A second regular instance cannot overwrite the session. The app refuses symlinks, extra hard links, oversized files and special files. Unexpected changes during a session can stop saves. An inaccessible profile can leave changes unsaved.

[Profile handling](../native/profile.blood) batches ordinary edits until 400 ms of quiet or two seconds after the first change. This includes address changes in any tab and title changes in either visible pane. When only hidden tabs change their titles, Artery shows the new titles immediately and saves them with the next ordinary edit, on quit or after 30 seconds, whichever comes first. After a crash, a background title can be out of date until its page reloads.

These deadlines set when a save becomes due. A busy event loop, another profile or a slow disk can delay completion. [Waiting profiles](../core/autosave.blood) take turns in arrival order and capture their latest edits when they get a turn. A single Blood worker on multicore systems validates and encodes a snapshot, compares previous contents, and [stages each replacement](../native/files.blood) with owner-only permissions. Quit waits for an outstanding write before saving newer edits. Artery checks both files for outside changes and skips identical replacements. The primary and its mirror are replaced separately. A crash can lose the latest edits or leave an older mirror. Repair alone copies validated bytes, so temporarily hiding a split after a crash leaves the saved layout intact. The tests simulate process death. Power loss and disk failure remain untested.

## How it works

- [main.blood](../native/main.blood) starts a Blood UI window, controls the app event loop and releases each frame’s temporary native objects. [window.blood](../native/window.blood) attaches the selected WebKit view alongside the Metal surface. The command palette intercepts input above the live pages. [panes.blood](../native/panes.blood) and [divider.blood](../native/divider.blood) mount a pair and keep it aligned with the Blood toolbar.
- [Recent views](../core/warm_views.blood) stay hidden in the foreground window during quick switches. Artery detaches them after 1.5 seconds without another eligible switch. Each hidden view expires after 15 seconds even if switching continues. The live document stays in memory after detachment. Artery takes no screenshots of pages.
- A [Blood callback](../native/pressure.blood) on the main queue listens for [macOS memory pressure](https://developer.apple.com/documentation/dispatch/dispatchsource/makememorypressuresource%28eventmask%3Aqueue%3A%29). It changes which views Artery can retain on the next switch. Existing views expire on schedule, in line with [Apple’s guidance](https://github.com/swiftlang/swift-corelibs-libdispatch/blob/main/dispatch/source.h). If the listener cannot start, Artery leaves retention off.
- [cocoa.blood](../native/cocoa.blood) declares the Objective-C classes, messages and native functions. [events.blood](../native/events.blood) registers the menu target, navigation delegate and WebKit observers. Changes to the title, address, theme color or background wake the app, even when a page is detached. The callbacks queue one refresh per batch and preserve the order of navigation events. [pages.blood](../native/pages.blood) handles URLs, titles, view lifetimes and page colors.
- [input.blood](../native/input.blood) routes ⌘K, ⌘L, ⌘T and the three tab-switching shortcuts from the focused web window to the installed Browse commands. Artery holds any following key events from the same batch until it can [check the destination](../native/handoff_checks.blood). The [typing check](../native/shortcut_checks.blood) includes a page with its own ⌘K handler and a focused text area.
- [palette_input.blood](../native/palette_input.blood) routes navigation shortcuts from the Blood editor using the active window’s installed menu items. It also holds key events that follow Return on a highlighted live tab. It checks the selected tab against the visible result, lets WebKit process focus and repeats the document and responder checks before sending the events. A different selection cancels the handoff.
- [commands.blood](../native/commands.blood) consumes typed requests from the existing [Blood UI](../core/chrome.blood). The tab model, navigation parser, appearance, zoom rules and command search share code with the desktop alpha. The host declares which commands it supports before ranking the results. [Search](../core/search.blood) reuses the saved-page index between openings until the bookmarks change.
- The compiler builds a single executable. Artery’s host and interface code in this target are Blood. The official Blood UI package has Objective-C platform sources. Apple provides AppKit, WebKit, Metal and other system frameworks. Artery does not implement its own web engine here.

Blood 0.0.24 rejected the fetched `objc` package’s class-builder functions because they require `std.Unsafe`. The host uses the compiler’s Objective-C bindings, a local list of permitted symbols and two [unmodified files from Blood](../native/objc/README.md) to handle a local mouse monitor and WebKit’s asynchronous Find results. [input.blood](../native/input.blood) routes toolbar presses through the editor while leaving sites and native window controls alone. Native message signatures, ownership and callback lifetimes require review. The desktop alpha still uses its separate Swift host.

### Late WebKit replies

Closing a tab runs [Surface.retire](../native/pages.blood). It unregisters property observers, clears the navigation and UI delegates, stops loading, removes the view and releases the tab’s references. A completion can still run afterward.

- [Find Across Tabs](../native/across_probe.blood) checks the window, batch ticket and unfilled result slot. Before using a match, [the host](../native/across.blood) looks up the tab ID again and compares its workspace and [live document](../native/live_document.blood). The document includes the WebKit view identity and separate document and route counters. A same-URL reload or an observed route change away and back invalidates the old match.
- [Page Watches](../native/watches.blood) gives each [callback](../native/watch_probe.blood) a retained result box. Canceling the request drops the host’s reference. A late completion can finish writing to its own box and release it. The callback never has to dereference a tab. The host only consumes a pending result for a current watch and checks the original page before applying a reading.

The [windowless fixture](../tests/detached_webkit.blood.in) starts a check, closes its background tab, waits for the reply and verifies that the watch stays gone and the other tab stays active.

## Build and verify

Use the official Blood 0.0.27 compiler, the macOS SDK and command line tools. Python 3 is needed for the test server. The build uses the included Split app icon. Run `scripts/blood-icon.sh` to rebuild the icon from the supplied artwork. No Swift compilation or Rust toolchain is required.

```sh
blood pkg fetch
scripts/blood-host.sh --no-windows
```

Regular app builds exclude the foreground test driver and synthetic permission callbacks. Use `scripts/blood-host.sh --driver` to compile the diagnostic app without launching it. For the individual foreground commands below, use `.build/Artery Diagnostics.app`. Running those commands may take keyboard focus. Packaging always builds a clean release app.

This path runs both core test runners, the fixture and frame-analysis unit tests, a rule check, a detached WebKit request test and a signed build. It never starts the browser. In a full checkout, use `scripts/blood-alpha.sh --no-windows` to package a preview with the same checks. The separate `scripts/blood-host.sh --test` suite opens browser windows and can take keyboard focus.

The script stages a fresh copy of the shared core and the Blood host with the pinned dependency lock, checks and builds it, inspects linked libraries, signs the app and runs the keyboard, split, find, navigation, appearance, icon, extension, file, camera and microphone, site data, bookmark, app sign-in, external link and profile tests when requested. The tests post input to this application’s own event queue. When a test window is inactive, Blood UI suppresses ⌘W to protect other windows. In that case the test sends the key equivalent directly to the Browse menu. If AppKit has yet to activate key equivalents, the fixture selects Browse → Close Tab and logs that path. Inactive windows can also consume presses for activation. The test dispatches those mouse events to the native WebKit or divider view returned by hit testing and sets the page as first responder for a direct WebKit press. It logs direct delivery. Active windows use the normal input path. The [keyboard fixtures](../tests/blood_host.py) use temporary web data. The [profile fixtures](../tests/blood_profile.py) run a separate signed copy with a unique test identifier. They start hidden so repeated launches can test saving and restoring without taking the foreground. They use a local HTTP server and [in-app checks](../native/smoke.blood) to exercise clean and interrupted restarts, private browsing, local storage, file damage and concurrent launches. The profile tests delete the synthetic Artery folder on success. macOS can retain test containers and WebKit caches.

Use a test Mac with sufficient memory for the loaded-page workload. It stops when macOS signals memory pressure. Keep the test window visible so WebKit can deliver animation callbacks. Run counts separately.

```sh
exe=".build/Artery Diagnostics.app/Contents/MacOS/ArteryBlood"
python3 tests/blood_host.py "$exe" art
python3 tests/blood_icons.py "$exe"
python3 tests/blood_host.py "$exe" palette-icons:100 icons.json
python3 tests/blood_host.py "$exe" palette-typing:100 palette-edits.json
python3 tests/blood_host.py "$exe" navigation
python3 tests/blood_host.py "$exe" search
python3 tests/blood_host.py "$exe" find
python3 tests/blood_host.py "$exe" 2
python3 tests/blood_host.py "$exe" 10
python3 tests/blood_host.py "$exe" 100
python3 tests/blood_host.py "$exe" rapid
python3 tests/blood_host.py "$exe" handoff
python3 tests/blood_host.py "$exe" quick
python3 tests/blood_host.py "$exe" sweep
python3 tests/blood_host.py "$exe" 100 direct.json --shuffle 36
python3 tests/blood_host.py "$exe" palette-icons:100 command.json --shuffle 36
python3 tests/blood_host.py "$exe" last:100 last.json
python3 tests/blood_host.py "$exe" last-typing:100 last-edits.json
python3 tests/blood_host.py "$exe" number-typing:100 numbered-edits.json
python3 tests/blood_host.py "$exe" wake
python3 tests/blood_host.py "$exe" keys:100 next-after-idle.json --settle --family
python3 tests/blood_host.py "$exe" palette-icons:100 palette-after-idle.json --settle
python3 tests/blood_host.py "$exe" typing:100 edits.json
python3 tests/blood_media.py ".build/Artery Diagnostics.app"
python3 tests/blood_sites.py ".build/Artery Diagnostics.app"
python3 tests/blood_bookmarks.py ".build/Artery Diagnostics.app" library-keys.json
python3 tests/blood_login.py ".build/Artery Diagnostics.app"
python3 tests/blood_host.py "$exe" keys:100 next-tab.json
python3 tests/blood_host.py "$exe" palette:100 commands.json
```

## Download size

Release builds use `--release --opt z --lto full`. The foreground diagnostic target uses thin LTO for faster rebuilds. For a controlled comparison on 0.149 with the same resources, the signed executable fell from 5,452,512 bytes to 3,506,512 bytes with size optimization and full LTO. Moving the foreground fixtures out of the release left 3,225,920 bytes. Its ZIP with all assets was 4,079,689 bytes. With the new controls the 0.150 executable is 3,275,360 bytes, including 2,342,320 bytes of machine code in `__text`. These measurements do not establish browsing speed.

The [packager](https://github.com/nyfeblade/Artery/blob/main/scripts/blood-alpha.sh) reports the signed app ZIP size, expanded file bytes and compressed contributions from the executable, resources and everything else. Above 5,000,000 bytes it prints a review reminder and finishes packaging. Keep the download as small as practical while retaining full browser functionality, image quality and offline availability. Measure the shipped file with `stat -f %z Artery-Blood-mac-arm64.zip` on macOS. The installed app expands on disk. The separate source archive includes the PNG originals and verification material.

The [artwork step](../scripts/pack-art.sh) uses macOS `sips` to encode all eight opaque wallpapers as high-quality HEIC. This is lossy compression at the original dimensions, including both 3840 × 2160 film images. Flight uses a quality setting of 90 for the red folds. The other six images use 80. Both transparent wordmarks ship at the 780 × 130 pixel size used by the browser’s image loader. The [resource packer](../scripts/pack-resources.py) recompresses the existing DEFLATE streams in the wordmarks, small previews and Dock icon. It keeps the smaller representation and checks that all decompressed bytes and surrounding PNG metadata match. The original assets stay in the source tree. The browser loads local files through ImageIO. Choosing a background requires no download.

## 0.108 verification

Artery Blood 0.108.0 (build 93) opens a site in a different existing profile. The [picker](../core/profile_site.blood) shows the site once in the footer and includes it in each accessibility label. The [host](../native/profile_site.blood) rechecks the source tab, workspace, origin, destination slot and displayed profile name. It compares the destination window’s WebKit store with the selected profile before staging a fresh tab. The [window dispatcher](../native/main.blood) mounts a new profile window if needed.

Both Blood 0.0.26 runners passed 283 tests each. The [core checks](results/blood-host/0.108/core.log) include keyboard input, Unicode filtering, click dispatch and returning through a parked pin’s actions with the saved-page index intact. Two size advisories remain in the demo login worker. The [executable](results/blood-host/0.108/linkage.txt) links to system WebKit.

The [detached tests](results/blood-host/0.108/detached.log) used a synthetic HTTPS document and disposable named store. Both the Browse command and command search staged only the origin, including a nondefault port, with no opener. The first load stayed behind the ad rule gate. The source address draft and destination New Tab draft survived. The test also checked busy windows, renamed profiles, a provisional page, an incorrect store and private windows. The [fixture](../tests/detached_keys.blood.in) rendered both picker images offscreen. Actual window activation, returning to the default store, assistive technology, and live account selection still need foreground testing with permission. No account was used for this check.

Run `scripts/bench-checkpoint.sh --profiles` with the pinned compiler. The [raw timings](results/blood-host/0.108/profile-picker.csv) use eight profiles, 100 tabs with 24 pins, five warmups and 31 measured iterations per condition. The timer starts with Return on the highlighted command. It counts a Blood UI layout step when opening and when filtering by `off`. Confirmation ends at the UI request. The timings exclude the initial command lookup, drawing to the display, changing windows and loading a page.

| Bookmarks | Operation | Median | 95th percentile | Maximum |
| ---: | --- | ---: | ---: | ---: |
| 0 | Show profiles | 0.083 ms | 0.135 ms | 0.138 ms |
| 0 | Filter to Office | 0.070 ms | 0.089 ms | 0.099 ms |
| 0 | Confirm | 0.017 ms | 0.022 ms | 0.023 ms |
| 10,000 | Show profiles | 0.096 ms | 0.162 ms | 0.472 ms |
| 10,000 | Filter to Office | 0.079 ms | 0.139 ms | 0.938 ms |
| 10,000 | Confirm | 0.022 ms | 0.057 ms | 0.065 ms |

## 0.107 verification

Artery Blood 0.107.0 (build 92) keeps an approved background tab’s login result in place through a reload. [Search](../core/extension_access.blood) tracks the document against its tab ID. [The host](../native/extensions.blood) checks the current approval and document again on Refresh. Only a separate switch command can select the other tab and request its extension.

[The Blood UI test](../core/palette_levels_tests.blood) changes the second of two results on the same site. [The WebKit fixture](../tests/detached_provider.blood.in) changes the first, with a partially typed address in a third tab. Eight isolated runs rejected a queued refresh after another page change. The other result, address draft, selection and keyboard focus survived. The fixture stops before dispatching the final foreground command.

An initial packaging run timed out waiting for the locked provider. A subsequent run showed the email step had already advanced to its acknowledged state before the test observed the intermediate title. The [fixture](../tests/detached_webkit.py) now records the locked route acknowledgement independently of storage readiness. The test checks the page transition in the same task as the click and waits for the provider separately. Further runs missed a password-step acknowledgement, a locked response and a retry-step acknowledgement, including one failure in isolation. A route notification alone did not establish that the previous message had finished. The synthetic page now reports completion only after the background script receives its reply and returns the matching opaque receipt. The exact cause of the earlier timeouts is unconfirmed. Eight sequential runs with receipts passed without resending a command.

Both Blood 0.0.26 runners passed 280 tests each. See the [build checks](results/blood-host/0.107/core.log), [windowless WebKit results](results/blood-host/0.107/detached.log) and [linkage](results/blood-host/0.107/linkage.txt). The compiler reports two size advisories for the copied handles used by the synthetic login worker. No additional Keychain permissions were granted. Real accounts, provider popups in a visible window, system passkey approval and signed distribution remain unverified.

### Warm selection on 0.0.26

[Six paired runs](results/blood-host/0.107/selection.csv) compared the 0.106 and 0.107 release builds of the same [windowless benchmark](../tests/checkpoint_input.blood.in) on an Apple M1 Pro running macOS 27.2.1. The builds alternated first position. Each process used 100 synthetic tabs with 24 pins and 512 history entries. Each row combines 31 measured samples per process after five warmups, giving 186 samples. The 95th percentile uses nearest rank.

| Bookmarks | Build | Median | 95th percentile |
| ---: | --- | ---: | ---: |
| 0 | 0.106 | 0.231 ms | 0.291 ms |
| 0 | 0.107 | 0.250 ms | 0.306 ms |
| 10,000 | 0.106 | 0.311 ms | 0.413 ms |
| 10,000 | 0.107 | 0.330 ms | 0.434 ms |

The median increased by about 0.019 ms in each condition. Timing starts at background save dispatch and includes entering the final search digit, pressing Return, selecting a tab and updating the Blood UI model. It excludes opening search, earlier input, WebKit rendering and display latency. Both the compiler and app changed, so these measurements cannot isolate a cause.

## 0.106 verification

Artery Blood 0.106.0 (build 91) keeps the [selected login result](../core/palette.blood) in its original position while a site changes steps. The [host](../native/autofill.blood) tracks the choice separately from the current page. A revision can offer refresh only in the same tab, selection and grant. Opening Actions with ⌘K preserves the original choice. A pending cross-site departure immediately withholds the old tab URL from the provider’s URL delegate.

In the [windowless WebKit check](../tests/detached_provider.blood.in), a real reload at the same address interrupted a queued refresh. The old request was rejected both before and after the host updated its state. The new command required an explicit refresh and another Return. A separate case kept the extension action inactive through a sign-in callback. The last case navigated between two local origins. The server saw one destination request and the destination saw no provider.

The [Blood UI test](../core/palette_levels_tests.blood) checked keyboard and click handling with a second approved tab on the same site. [Core results](results/blood-host/0.106/core.log), [detached results](results/blood-host/0.106/detached.log) and [linked frameworks](results/blood-host/0.106/linkage.txt) cover this local preview. The provider used dummy accounts. Foreground focus, VoiceOver, production providers and passkeys remain unverified.

## 0.105 verification

Artery Blood 0.105.0 (build 90) lets you [refresh expired sign-in choices](../core/extension_access.blood) in ⌘K. The [Blood host](../native/autofill.blood) checks the selected tab, grant, address and document again. The refresh requires a new choice before the provider can act. Other approved tabs keep their existing actions, even on the same site.

The [Blood UI test](../core/palette_levels_tests.blood) covers **logins studio** and **fill login**, keyboard selection, clicking an expired result, and the separate command that follows refresh. In the [WebKit test](../tests/detached_provider.blood.in), a local site replaced the password field three times at the same address. Two refreshes kept the query and focus and started a fresh check. Switching away and back invalidated the third request. Synthetic [key events](../tests/detached_keys.blood.in) checked Return, keypad Enter, letter and arrow repeats.

[Windowless checks](results/blood-host/0.105/detached.log) used dummy accounts. They do not establish foreground focus, real provider behavior or passkey support. The limits of the main-frame check described below still apply. See [core results](results/blood-host/0.105/core.log) and [linked frameworks](results/blood-host/0.105/linkage.txt).

## 0.104 verification

Artery Blood 0.104.0 (build 89) retires stale sign-in choices when the page replaces an existing login field without changing the URL. The [Blood host](../native/login_choice.blood) starts a temporary check in an isolated WebKit world on the main frame. It watches the recognized controls, their form and the paths connecting them to the document. Removing a tracked node or changing a watched attribute like type or action cancels the choice. A new choice supersedes the previous one. No field value, selector or form detail comes back to Artery.

The [extension check](../tests/detached_provider.blood.in) ran on an approved synthetic provider in an isolated store. It covered an identical copy of the password field, removal and reinsertion of that field, a temporary form swap, a reverted field type and a reverted form destination. All five expired the previous login action. The test also checks pending popup state, late replies, a canceled picker, edits to a text field and an unrelated page hint. The provider still completed the next synthetic steps after a fresh command.

The [one-click demo](../native/practice.blood) separately binds a click to the precise form, username, password and button during its ten-second lookup. [Local fixtures](../tests/detached_practice.blood.in) for each practice site restored all original controls and attributes before rechecking. Before this change, all seven reverted edits per fixture passed the final structural check. The new check refused all seven, including a temporarily disabled submit button. It also refused an edit reversed before WebKit could deliver the change notification. Canceling a stale attempt left the new one available. These checks ran offline without sending a login request.

The extension check is advisory. The provider controls its own popup, scripts and filling. A change can race a dispatch, and a command already sent cannot be recalled. Forms introduced later, controls in frames or shadow trees and unrecognized fields still depend on the provider. [Windowless results](results/blood-host/0.104/detached.log) cover synthetic sites and pending popup state. Visible popup behavior, real vaults and production passkeys remain unverified. [Core checks](results/blood-host/0.104/core.log) and [linked frameworks](results/blood-host/0.104/linkage.txt) record the rest of this build.

## 0.103 verification

Artery Blood 0.103.0 (build 88) tracks changes of address inside [approved extension tabs](#extensions-for-one-site). A site can replace a form and change the URL without loading another document. The [event handler](../native/events.blood) counts each URL change before merging refreshes. The [extension](../native/extensions.blood) reports the final eligible address through WebKit’s [tab properties API](https://developer.apple.com/documentation/webkit/wkwebextensioncontroller/didchangetabproperties%28_%3Afor%3A%29). The [autofill command](../native/autofill.blood) also checks the current tab selection before dispatch.

The [detached test](../tests/detached_provider.blood.in) uses a [loopback page](../tests/detached_webkit.py) and a [synthetic provider](../tests/extensions/fixture/background.js) in an isolated store. It checks each step before the next host refresh.

| Sequence | Expected result |
| --- | --- |
| Email, then password in the same document | The provider acknowledges each URL change. The form remains empty until a separate test command. Old login choices, fill requests and pending popup state expire. |
| Leave the password URL and return before refresh | The old fill request expires even though the final address is identical. A title change leaves the fresh action valid. |
| Switch tabs and return | A queued fill expires. The approved extension stays available. |
| Enter a recognized callback and return to a clean address | The host’s tab URL delegate returns no URL during the callback. The site choice and key disappear and return with new actions. |

[Windowless results](results/blood-host/0.103/detached.log) include the locked provider, private isolation and request counts. The host refuses a real fill on a detached view, so the test invokes the synthetic provider separately. No form was submitted. URL tracking cannot detect a form replacement that leaves the address unchanged. The provider owns field checks, account selection and filling. Real vaults, passkeys and foreground interaction remain unverified. See [core results](results/blood-host/0.103/core.log) and [linked frameworks](results/blood-host/0.103/linkage.txt).

## 0.102 verification

Artery Blood 0.102.0 (build 87) adds [bookmark undo](#restore-a-removed-bookmark). Every removal checks its library revision, and every restore requires the current window’s single-use ticket. A matching large index loses or gains just the affected row. When a folder moves in the list after a deletion, Escape returns to that folder by path. If it disappears, the selection stays within the remaining results.

The [fixture](../tests/checkpoint_input.blood.in) uses 100 tabs and 10,000 imported bookmarks. It opens Bookmarks, steps down one row, presses Return to enter that folder, opens Actions, filters to Remove Bookmark, presses Return, clicks Undo removal and presses Escape. It checks the selected URL, folder, keyboard focus and parent position, then compares the library with the original JSON. With 10,000 distinct paths, the selected folder becomes empty on every removal.

Run `scripts/bench-checkpoint.sh --folders`. Each cell is **median / p95 / maximum in ms** using nearest ranks. Every interval includes a Blood UI layout pass. Removal begins at Return in the filtered action list. Undo begins at pointer down. Both include native command handling and updating the UI model. Opening Actions and typing its filter are outside those intervals.

| Folders | Open list | Enter folder | Remove | Undo | Back |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 40 | 0.403 / 0.677 / 1.556 | 0.170 / 0.310 / 1.399 | 0.471 / 0.689 / 2.830 | 0.465 / 0.725 / 1.014 | 0.334 / 0.494 / 1.270 |
| 10,000 | 0.913 / 1.169 / 1.916 | 0.318 / 0.473 / 1.863 | 0.449 / 0.668 / 1.899 | 0.425 / 0.621 / 1.044 | 0.810 / 1.019 / 1.381 |

[Raw timings](results/blood-host/0.102/folders.csv) cover five release processes on an Apple M1 Pro, macOS 27.2.1 and Blood 0.0.25. Each process tested 40 folders followed by 10,000, with five warmups and 31 recorded cycles per condition. These 155 samples per condition measure a warm picker. They exclude window presentation, physical events, file writes, VoiceOver and website loading.

[Core tests](results/blood-host/0.102/core.log) cover focus after clicking Undo, search text undo, cache thresholds, repeated deletion, private and foreign requests, clearing data and folder reordering. [Detached checks](results/blood-host/0.102/detached.log) exercise the toolbar command on a local WebKit page. They restore a bookmark while the writer owns the previous deletion, compare both copies, delete another bookmark and reopen the profile with an empty undo history. The test also checks the command order used for the Library menu. Physical menu interaction remains unverified. [Host linkage](results/blood-host/0.102/linkage.txt) records the build.

## 0.101 verification

Artery Blood 0.101.0 (build 86) speeds up the first ⌘K search in a large library. Artery allocates the bookmark rows together and reads each URL only up to its first query or fragment delimiter for display. A second `https://` inside the path now stays visible. Return uses the original saved address. When a title starts with the query, Artery checks for an exact alias and skips lower-scoring partial matches.

After you [move a bookmark](#move-bookmarks), the palette can update one row if the library revision, count and URL at that position all match. It issues a new revision so earlier folder commands expire. A mismatch discards the cache. Imports and folder moves still enforce the 10 MiB bookmark budget. If an upper bound including JSON escaping cannot establish that the entries fit, Artery measures the encoded array.

Run `scripts/bench-checkpoint.sh --search` with the pinned dependencies available. The [windowless harness](../tests/checkpoint_input.blood.in) opens ⌘K, types `p`, commits `roject reference 7531` in one event and presses Return. It checks the winning URL, folder and outgoing action in a Blood UI scene with 100 tabs, 512 visits and 10,000 bookmarks across 40 folders. The first key matches every bookmark title.

Each cell gives **median / p95 / maximum in ms** over 198 trials. The phases are separate. Total measures each complete operation through command dispatch, so adding the phase medians can give a different value.

| Operation | Build | Setup | Open ⌘K | First key | Finish query and Return | Total |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Import | 0.100.0 | 5.777 / 9.460 / 30.087 | 8.049 / 10.309 / 23.526 | 0.770 / 1.160 / 10.919 | 0.881 / 1.426 / 9.890 | 15.487 / 23.321 / 42.322 |
| Import | 0.101.0 | 5.028 / 13.378 / 28.683 | 2.312 / 2.936 / 15.029 | 0.376 / 0.467 / 1.177 | 0.932 / 1.185 / 2.641 | 8.746 / 17.020 / 32.462 |
| Restore | 0.100.0 | 4.365 / 6.034 / 13.900 | 8.041 / 9.160 / 14.191 | 0.635 / 0.748 / 15.439 | 0.879 / 1.029 / 16.800 | 13.952 / 18.395 / 42.698 |
| Restore | 0.101.0 | 4.342 / 7.958 / 16.530 | 2.294 / 2.623 / 13.582 | 0.372 / 0.428 / 1.119 | 0.879 / 0.983 / 2.498 | 7.920 / 11.498 / 30.416 |
| Move | 0.100.0 | 1.602 / 2.325 / 11.347 | 8.029 / 15.127 / 60.483 | 0.642 / 0.754 / 1.458 | 0.883 / 1.017 / 9.583 | 11.207 / 20.047 / 65.177 |
| Move | 0.101.0 | 0.074 / 0.090 / 0.171 | 0.432 / 0.604 / 5.455 | 0.348 / 0.423 / 2.094 | 0.859 / 0.977 / 1.242 | 1.723 / 2.082 / 7.238 |
| Reuse | 0.100.0 | 0.031 / 0.043 / 0.120 | 0.677 / 0.853 / 4.812 | 0.610 / 0.770 / 4.834 | 0.868 / 1.443 / 5.826 | 2.212 / 3.314 / 9.092 |
| Reuse | 0.101.0 | 0.026 / 0.040 / 1.226 | 0.409 / 0.584 / 5.532 | 0.342 / 0.387 / 1.001 | 0.859 / 1.016 / 9.512 | 1.661 / 2.634 / 10.329 |

Setup includes the initial UI state update. Import starts at approval of a prepared batch and waits for the profile writer. Restore starts with a fresh window model reading that saved profile. Move starts with a folder change on an indexed library, before the next autosave. Reuse repeats the search without changing any bookmark. Open and key times include scene layout. These trials exclude file selection, parsing the import file, physical input, display presentation, WebKit and network activity. A fresh index here does not imply a cold disk or process.

The biggest change was filing and finding a bookmark. Its median through dispatch fell from 11.207 ms to 1.723 ms. All four totals improved at the median and p95. Outliers remain. The slowest repeat took 10.329 ms, up from 9.092 ms, and import and restore setup had higher p95 times. The fixture does not isolate the reason for those stalls.

[Raw samples](results/blood-host/0.101/search.csv) came from an Apple M1 Pro with macOS 27.2.1 and Blood 0.0.25 in release mode. The same fixture ran against [0.100.0](https://github.com/nyfeblade/Artery/commit/8c7830014bf249c1ccb538b606701e89f403a53c) and this build in six groups of six processes. The order alternated between A, B, B, A, A, B and B, A, A, B, B, A. Each process used a new directory per trial, discarded two warmups and recorded eleven trials. Percentiles use nearest ranks.

[Core tests](results/blood-host/0.101/core.log) cover title and alias ranking, Unicode, escaped size limits, stale commands, private isolation and mismatched caches. [Detached checks](results/blood-host/0.101/detached.log) move a bookmark while the writer still has an older revision, then verify the updated row and both saved generations. [Host linkage](results/blood-host/0.101/linkage.txt) records the executable.

## 0.100 verification

Artery Blood 0.100.0 (build 85) reduces the time a visit takes away from ⌘K during [autosave](#what-survives-a-restart). With at least 256 bookmarks, the first successful ordinary save records the position of the bookmark array in the validated bytes already held in memory. A later history update can reuse that array when the revision and count still match. The UI copies the current history and the writer joins it with the existing bookmarks. The on-disk format and number of files are unchanged. A history update still writes both full files.

The [windowless measurement](../tests/checkpoint_input.blood.in) uses a release build with 100 tabs, 24 pinned icons, 512 history entries and either zero or 10,000 bookmarks. It gives the actual profile worker a due tab and history save. A warm ⌘K search then receives its last character and Return in a headless Blood UI scene. The test verifies the query, top result, selected tab and restored data, including the full bookmark order. Run `scripts/bench-checkpoint.sh` from a checkout with the pinned dependencies available.

Times below are cumulative milliseconds from just before the save handoff. Each cell gives median / p95 / maximum using nearest ranks over 93 samples. The last column includes waiting for the worker after selection and receiving its reply in the harness.

| Bookmarks | Build | Save handed off | Search result ready | Tab selected in UI model | Save acknowledged |
| ---: | --- | ---: | ---: | ---: | ---: |
| 0 | 0.99 | 0.024 / 0.036 / 0.047 | 0.113 / 0.168 / 0.223 | 0.222 / 0.303 / 0.379 | 1.292 / 1.848 / 2.454 |
| 0 | 0.100 | 0.026 / 0.040 / 0.058 | 0.115 / 0.151 / 0.259 | 0.226 / 0.285 / 0.389 | 1.295 / 1.778 / 2.081 |
| 10,000 | 0.99 | 0.198 / 0.228 / 0.277 | 0.326 / 0.410 / 0.556 | 0.459 / 0.560 / 0.746 | 4.854 / 5.399 / 5.646 |
| 10,000 | 0.100 | 0.033 / 0.049 / 0.079 | 0.149 / 0.193 / 0.264 | 0.279 / 0.377 / 0.426 | 2.640 / 3.369 / 3.788 |

[Raw timings in nanoseconds](results/blood-host/0.100/input.csv) come from an Apple M1 Pro running macOS 27.2.1 with Blood 0.0.25. The same harness ran against [0.99.0](https://github.com/nyfeblade/Artery/commit/d1bbfa684a7d3f7b251de53b7997838d3086c267) and this build, in order A, B, B, A, A, B. Each process used fresh synthetic directories and discarded five warmups per library before recording 31 trials. The empty-library control saw small changes in both directions. These timings exclude cold palette opening, physical keys, frame presentation, WebKit and network activity.

[Core tests](results/blood-host/0.100/core.log) check revision isolation without building search rows. [Detached tests](results/blood-host/0.100/detached.log) compare both generations against the full JSON encoder during a folder move, then verify deletion, history clearing, reviewed import, undo, a conflicting external edit, retry and restart. [Host linkage](results/blood-host/0.100/linkage.txt) records the local executable.

## 0.99 verification

Artery Blood 0.99.0 (build 84) reduces [autosave work](#what-survives-a-restart) for pages that change their titles in the background.

The [windowless test](../tests/detached_startup.blood.in) opens a synthetic 100-tab session, then rotates 600 title updates across the 99 hidden tabs at 100 ms intervals on a simulated clock. The initial save is excluded. Quit is included. The test counts replacements by file identity and sums the encoded lengths of both files on each change.

| Build | Paired saves | JSON bytes written |
| --- | ---: | ---: |
| [0.98.0](https://github.com/nyfeblade/Artery/commit/e4d08c1486c81de995d61452466487c8502a0f52) | 29 | 940,924 |
| [0.99.0](results/blood-host/0.99/detached.log) | 2 | 64,936 |

The comparison uses the synchronous writer to make the schedule repeatable. On 0.98 the fixture also increments the tab revision after each accepted edit, as that build’s page handler does. On 0.99 the model handles that increment. Both runs restored the latest titles. The counts measure JSON payloads for this workload. They exclude filesystem overhead and say nothing about interactive latency or memory with 100 running websites.

- [Core checks](results/blood-host/0.99/core.log) cover the two deadlines, visible splits, hidden workspaces and the first address of a pin.
- [Detached checks](results/blood-host/0.99/detached.log) exercise the queued writer with a navigation and a title change in a single turn. A separate profile starts with an interrupted session, a stale mirror and a damaged bookmark file. The writer restores both pairs while preserving the damaged bytes, paused session and saved split. An outside edit stops the next save.
- [Host linkage](results/blood-host/0.99/linkage.txt) records the local executable. The tests simulate an interruption between file replacements. They leave power loss, hardware failure and foreground interaction untested.

## 0.98 verification

Artery Blood 0.98.0 (build 83) updates [session saving](#what-survives-a-restart) and [download packaging](#download-size).

- [Core checks](results/blood-host/0.98/core.log) exercise the ordinary quiet period, continuous updates, expired timers and profiles waiting for a shared writer.
- [Windowless WebKit checks](results/blood-host/0.98/detached.log) follow a loopback redirect through a same-document URL replacement. The old title stays out of the new tab. A previous checkpoint finishes late, then 20 title changes arrive at simulated 100 ms intervals. The new page reaches disk before quit and loads once on restart with its exact query and fragment. Two busy profiles save the right preferences and a closing profile leaves the other window’s pending reply alone.
- [Resource checks](results/blood-host/0.98/resources.log) compare the compact icon, wordmarks, previews and wallpapers with the prior app and exercise the advisory size threshold. [Host linkage](results/blood-host/0.98/linkage.txt) records the local binary.

These checks use synthetic data and a controlled clock. They establish scheduling behavior, without measuring real disk latency, power loss recovery or external account sign-in.

## 0.97 verification

Artery Blood 0.97.0 (build 82) adds [restart protection for sign-in links](#sign-in-and-restart).

- The [core checks](results/blood-host/0.97/core.log) cover encoded field names, query strings, fragment routes, ordinary filters, pins, Recently Closed and Rewind. A finished sign-in keeps its ordinary destination. An unrelated split keeps its divider after a temporary tab disappears.
- The [windowless checks](results/blood-host/0.97/detached.log) load a synthetic callback once in WebKit. The page sees its original query and fragment. An interrupted session returns to the opener, keeps an ordinary filtered page and clears the callback in a parked workspace. Both saved copies are checked for sample markers. A legacy mirror restores a pin to its home.
- [Host linkage](results/blood-host/0.97/linkage.txt) records the local binary. The test uses a simulated interruption and a local server. It does not establish recovery from power loss, real provider acceptance or passkey support.

## 0.96 verification

Artery Blood 0.96.0 (build 81) keeps [sign-in popups](#sign-in-popups) with the page that opened them.

- The [core checks](results/blood-host/0.96/core.log) cover tab ownership, selection, splits, Rewind, a reading shelf, workspace moves, the last tab in a parked workspace and simultaneous manual undo history.
- The [windowless checks](results/blood-host/0.96/detached.log) exercise a popup in two local WebKit sessions. One switches workspaces before adoption and the other switches afterward. Each opener receives one result, keeps the same live document and becomes eligible for sleep again. A pending popup prevents a clean reply from retiring its opener. The pin test moves an opener and checks the child follows the live view.
- [Host linkage](results/blood-host/0.96/linkage.txt) records the local binary. The [test-only delegate](../tests/detached_popup.blood.in) lets the fixture create a child without a visible parent. The production delegate still checks window attachment. Foreground focus, user gestures and external identity providers need separate verification.

## 0.95 verification

Artery Blood 0.95.0 (build 80) restores [sleeping tabs](#wake-a-sleeping-tab) in the same window.

- The [windowless WebKit test](results/blood-host/0.95/detached.log) visits three local pages and goes back to the article in the middle. It verifies a vertical offset of 1,370 CSS pixels immediately before sleep and again after wake. It then navigates back once and forward twice. The server sees two requests for each page across the whole sequence.
- The test holds the restore while content rules are pending and releases it twice to check for duplicate loads. It covers the window limits, the non-GET flag, different addresses, history clearing, prior scroll and site-managed positioning. It uses isolated test pages. Scroll inside nested containers, changing layouts and time to first interaction on a visible page remain unverified.
- [Core and helper checks](results/blood-host/0.95/core.log) include both runners, helper tests, lint and the public C interface. [Host linkage](results/blood-host/0.95/linkage.txt) records the local executable.

## 0.94 verification

Artery Blood 0.94.0 (build 79) adds [Group Tabs](#group-several-tabs) and checks the [download budget](#download-size).

- [Core checks](results/blood-host/0.94/core.log) cover selection across filters with 100 tabs, folded groups, private windows, workspace boundaries, stale destinations, duplicate IDs and one-step rewind. Escape from a folder picker opened through Actions returns to the filtered actions, then to the original search.
- [Windowless checks](results/blood-host/0.94/detached.log) load every wallpaper, wordmark and thumbnail from a signed test bundle. Keyboard filing checks that the next character replaces the selected part of an unfinished address. A headless window does not exercise the physical screen, GPU texture upload or real menu input.
- [Host linkage](results/blood-host/0.94/linkage.txt) records the local executable. The [search benchmark](results/blood-host/0.94/search.txt) includes choosing Group Tabs, selecting half of the open tabs, filing them in a new folder and recording undo. Run `scripts/bench-workspace-search.sh` for 101 samples after five warmups. These times measure the local model only. They exclude UI drawing, keyboard event delivery, WebKit and page loads.

## 0.93 verification

Artery Blood 0.93.0 (build 78) improves [favicon selection and rendering](#site-icons).

- [Core and helper checks](results/blood-host/0.93/core.log) cover 248 tests per runner, 17 Python checks, lint and the public C interface. The six tile positions align to whole pixels in light and dark modes. The old cache size remains readable.
- [Windowless checks](results/blood-host/0.93/detached.log) rendered a 16-unit SVG with 32 alternating black and white columns. All 1,024 pixels matched after decoding, restoring the cached icon and drawing the 2× sidebar. The local server checked which files WebKit requested when an ICO preceded an SVG, when multiple PNG sizes were available and when a 32-pixel declaration supplied only 16 pixels.
- [Host linkage](results/blood-host/0.93/linkage.txt) records the local build. A physical display change and the native window at 1× remain unverified.

## 0.92 verification

Artery Blood 0.92.0 (build 77) remembers [site icons](#site-icons) and updates the [webpage and controls together during resize](../native/live_resize.blood).

The [light](results/blood-host/0.92/light.png) and [dark](results/blood-host/0.92/dark.png) sidebar previews use six sample site icons read through WebKit and drawn from the pin cache in a headless Blood window.

- [Core and helper checks](results/blood-host/0.92/core.log) cover 246 tests on each runner, 17 Python helper tests, lint and the public C interface.
- [Windowless WebKit checks](results/blood-host/0.92/detached.log) exercised broken and duplicate declarations, SVG, embedded PNG, a site-root ICO and a restored pin in a separate profile. Synthetic resize events and detached views covered three layouts, split panes, Find and hidden tabs.
- [Host linkage](results/blood-host/0.92/linkage.txt) records the local build. A visible window-edge drag, focus in multiple windows and live website coverage remain unverified.

## 0.91 verification

Artery Blood 0.91.0 (build 76) adds [tab folders](#tab-folders). The sidebar and picker previews are headless Blood UI renders with sample tabs. The site area is empty.

- [Core and helper checks](results/blood-host/0.91/core.log) cover 244 tests on each runner, 17 Python helper tests, lint and the public C interface. Simulated input covers filing, cancelling a drag, clicking a heading, searching and renaming. A synthetic 20,000-tab session verifies row mapping and the viewport bound. This measures neither loaded pages nor frame rate.
- [Windowless WebKit checks](results/blood-host/0.91/detached.log) kept the original editor view, draft, selection and scroll through grouping, collapse, rename and expansion. The local server received one editor request and zero requests for the queued neighbor. Two synthetic profiles reopened with separate state.
- [Host linkage](results/blood-host/0.91/linkage.txt) records the local build. Physical drags, menu focus and VoiceOver in a visible window still need a separate approved run.

## 0.90 verification

Artery Blood 0.90.0 (build 75) adds [Little Artery](#little-artery). The [light](results/blood-host/0.90/light.png) and [dark](results/blood-host/0.90/dark.png) toolbar samples are headless Blood UI renders with a sample origin. They omit macOS window controls and website content.

- [Core and helper checks](results/blood-host/0.90/core.log) cover 238 tests per runner, 17 Python helper tests, lint and the public C interface. Blood UI checks cover three sizes, a simulated button press, shortcut matching and profile restrictions. [Host linkage](results/blood-host/0.90/linkage.txt) records the arm64 executable.
- [Windowless WebKit tests](results/blood-host/0.90/detached.log) passed synthetic Get URL events to the app’s link handler. A local editor retained its WebKit view, delegate, draft, selection and scroll position when adopted. The server saw a single editor request. A second preview refused an attachment and left no tab or history entry when dismissed with history paused. Reopening the profile preserved the preference.
- The test uses detached views and calls the adoption code directly. Actual window presentation, physical shortcuts, inter-app link delivery and focus return still need an approved foreground test.

## 0.89 verification

Artery Blood 0.89.0 (build 74) adds [Auto Side Trips for pins](#auto-side-trips-for-pins). The [command](results/blood-host/0.89/auto.png) and [pin actions](results/blood-host/0.89/actions.png) are headless Blood UI renders with sample data.

- [Core and helper checks](results/blood-host/0.89/core.log) passed all 232 tests in each runner and 17 helper tests. The public C interface matched its baseline. [Host linkage](results/blood-host/0.89/linkage.txt) records the local arm64 executable.
- [Detached WebKit checks](results/blood-host/0.89/detached.log) exercised two loopback hosts. The pinned page kept its draft, selection and scroll position. The server received one request per page. Clean Links removed the tracking parameter and preserved the fragment. Reopening the profile restored only the original pin’s choice.
- The test supplied synthetic mouse and navigation metadata to the link handlers. Physical clicks, WebKit’s event delivery and native menu presentation still need a foreground check.

## 0.88 verification

Artery Blood 0.88.0 (build 73) adds [bookmark folders](#bookmark-folders) and Queue Folder. The [folder list](results/blood-host/0.88/folders.png) and [move picker](results/blood-host/0.88/move.png) are headless Blood UI renders with synthetic bookmarks. Foreground window focus and VoiceOver still need a separate check.

- [Core checks](results/blood-host/0.88/core.log) cover nested folders, cancellation, moves, stale requests, private windows, imported names, cached results and batch limits. [Host linkage](results/blood-host/0.88/linkage.txt) records the local ad hoc build.
- [Detached checks](results/blood-host/0.88/detached.log) moved a bookmark, reopened two profiles and round-tripped a folder through HTML. The queue test skipped a pin and staged two tabs. The loopback server recorded one request for the selected page and none for the other page or pin.
- [Search timings](results/blood-host/0.88/search.txt) measure only the in-memory search model in a release build on an Apple M1 Pro with macOS 27.2.1 and Blood 0.0.25. With 100 synthetic tabs and 10,000 bookmarks under 40 top-level folders, the median warm open took 0.27 ms and a title search took 0.63 ms. With 10,000 top-level folders those medians were 0.70 ms and 1.00 ms. Each case uses five warmups and 101 measurements. Run `scripts/bench-workspace-search.sh --folders` to repeat. These numbers exclude initial indexing, rendering, input dispatch, disk access and WebKit.

## 0.87 verification

Artery Blood 0.87.0 (build 72) adds [browser profiles](#browser-profiles), bookmark controls and a quieter sidebar. [Blood UI previews](results/blood-host/0.87/profiles.png) use synthetic data and omit the native window controls and website surface.

- [Core checks](results/blood-host/0.87/core.log) cover profile creation, renaming and switching in the picker, bookmark controls in all layouts, private windows, pin routing and session restore. Both runners passed 220 tests each. The helper suites ran 17 tests.
- [Detached checks](results/blood-host/0.87/detached.log) used two persistent WebKit stores on one origin. Cookies, IndexedDB, localStorage and Cache Storage remained distinct across fresh views. A second profile closed while the first had a pending save. After renaming and reopening, the libraries and tabs remained separate. A pin and a new page each loaded once and the bookmark button rejected a stale tab ID.
- [Google layout check](results/blood-host/0.87/google.md) records a change in the desktop results served to a signed-out view. The local HTTP and script fixtures verify the browser identity.
- [Host linkage](results/blood-host/0.87/linkage.txt) and [signing checks](results/blood-host/0.87/login-store.log) cover the local binary. The Data Protection trial substitutes simulated Keychain calls. Provisioned use, passkeys, foreground profile switching, VoiceOver and a real multiwindow restart remain unverified.

## 0.86 verification

Artery Blood 0.86.0 (build 71) adds [Clear Browser Cache](#clear-browser-cache). These [regular](results/blood-host/0.86/regular.png) and [private](results/blood-host/0.86/private.png) previews are headless Blood UI renders.

- Both [core runners](results/blood-host/0.86/core.log) passed 213 checks each. The [command tests](../core/site_data_tests.blood) distinguish cache removal from clearing history, managing one site and bypassing the cache for a single reload. All 15 helper checks passed.
- The [detached checks](results/blood-host/0.86/detached.log) used a local server with versioned responses. Two views loaded one script URL 12 times with four server hits, one per store before and after each store's own clear. The other view reused its previous version. Six regular fetches produced two server hits. Cookies, IndexedDB, offline Cache Storage, local storage and both tabs’ session storage survived. Fresh views had separate session storage.
- The [window stand-in](../tests/detached_keys.blood.in) checked command routing, preservation of an address draft, cancellation, a changed store, conflicting permission prompts, closing, timeouts and late replies. The [WebKit test](../tests/detached_webkit.blood.in) exercised actual cache removal on disposable stores. No personal store was opened.
- [Apple Silicon build](results/blood-host/0.86/linkage.txt). The native sheet, VoiceOver, large profiles, retention across restart and service worker behavior remain unverified.

## 0.85 verification

Artery Blood 0.85.0 (build 70) adds [Use Another Account](#use-another-account).

- Both [core runners](results/blood-host/0.85/core.log) passed 211 tests each. The [new tests](../core/another_account_tests.blood) cover URL handling, stale choices, private windows and the underlying Blood UI actions.
- One earlier offline login check failed while inspecting the dummy form fields. The rerun passed with the same assertion and added scenario diagnostics. The cause remains unconfirmed.
- The [detached WebKit checks](results/blood-host/0.85/detached.log) took the command through a stand-in window and inspected the private window’s first request while content rules held it. A separate loopback fixture wrote distinct cookies, IndexedDB records, local storage and Cache Storage entries for one site in a disposable regular store and two simultaneous private stores. It reopened the first private store and regular store in fresh views.
- [Apple Silicon executable](results/blood-host/0.85/linkage.txt). The checks leave foreground window activation, VoiceOver, live HTTPS redirects and simultaneous website sign-ins unverified.
- In the [release search benchmark](results/blood-host/0.85/search.txt), building and filtering the local model for `another account` took 0.083 ms at p95 with 100 open tabs and 200 closed tabs. Run `scripts/bench-workspace-search.sh` to reproduce the workload with 101 measured iterations after five warmups. This excludes drawing, opening a window, page loads and sign-in.

## 0.84 verification

Artery Blood 0.84.0 (build 69) adds [Recently Closed](#find-a-closed-tab) to the Library menu and ⌘K.

- Both [core runners](results/blood-host/0.84/core.log) passed 207 tests each. The [new checks](../core/recently_closed_tests.blood) cover eight workspaces, 200 closures, mixed search terms, keyboard and pointer selection, pin homes, fresh tab IDs, Rewind, stale results, bookmarks and history clearing.
- The [offscreen host tests](results/blood-host/0.84/detached.log) sent both shortcuts through Blood UI and the browser’s command queue with a stand-in for the window. A loopback server counted one request for the chosen page and zero for the old workspace selection and background restore. Clearing history in a test profile removed both workspaces’ closed entries and retained the bookmark.
- The [Apple Silicon preview](results/blood-host/0.84/linkage.txt) passed local signing checks. Physical shortcuts, focus in a foreground window and VoiceOver remain unverified.

### Recently Closed search timing

Run `scripts/bench-workspace-search.sh` for the [release-build benchmark](../tests/workspace_search.blood.in). The [recorded run](results/blood-host/0.84/search.txt) measures building the local search results and filtering once. It drops five warmups, checks every destination and takes 101 samples per case. One tab uses one workspace. The larger cases use eight, with 25 closed entries in each populated stack.

| Open tabs | Open-tab query, empty stacks, p95 | Open-tab query, full stacks, p95 | Closed-tab query, full stacks, p95 |
| ---: | ---: | ---: | ---: |
| 1 | 0.009 ms | 0.012 ms | 0.011 ms |
| 10 | 0.022 ms | 0.041 ms | 0.036 ms |
| 100 | 0.061 ms | 0.084 ms | 0.087 ms |

At 100 open tabs, full stacks added about 0.022 ms to the ordinary query’s p95 in this run. The worst sample in the table was 0.447 ms for an ordinary query with ten tabs and full stacks. These are local model timings with synthetic titles. They exclude keyboard delivery, drawing, display latency and page loads.

## 0.83 verification

Artery Blood 0.83.0 (build 68) adds [Manage logins](#artery-logins-preview) for the two fictional offline accounts in each regular window.

- Both [core runners](results/blood-host/0.83/core.log) passed 200 tests each. The [Blood UI tests](../core/login_card_tests.blood) checked every combination of saved accounts, keyboard navigation, pointer targets, stale selections and the default Cancel action.
- The [offscreen tests](results/blood-host/0.83/detached.log) used disposable Keychains and detached WebKit views. A competing prompt stopped removal. Confirmed changes survived reopening the card without affecting a second window. Restoring Personal left Studio unavailable and required a new click to sign in. Closing with an edit in progress drained the queue and removed the test store.
- The [Apple Silicon app](results/blood-host/0.83/linkage.txt) is signed locally. The [management list](results/blood-host/0.83/manage.png) and [confirmation](results/blood-host/0.83/remove.png) are offscreen Blood UI renders. These checks did not open a browser window, test a personal vault, contact a login site or authenticate a passkey.

## 0.82 verification

Artery Blood 0.82.0 (build 67) extends [switch and type](#switch-and-type) to live tabs in other workspaces and to the **Switch to Tab** action. The new [keyboard test](../tests/detached_keys.blood.in) first reproduced the missing workspace destination on 0.81.

- Both [core runners](results/blood-host/0.82/core.log) passed 198 tests each. Filtering actions by `focus tab` keeps the selected tab and workspace and leaves the address query out of the match.
- The [offscreen checks](results/blood-host/0.82/detached.log) ran the host command loop with detached WebKit views, synthetic key events and a stand-in for the window. Only the destination received a focus request. The first key-down and key-up stayed in order whether they arrived with Return or in the next poll.
- While a simulated focus check was pending, a replaced view with the same tab ID, address and document number caused the held events to be discarded. Tests also covered navigation, a tab round trip, a mismatched workspace, an interrupted Return and overflow.
- The [Apple Silicon build](results/blood-host/0.82/linkage.txt) passed local signature checks. No visible window was opened. Actual first responder timing and text insertion in a foreground web editor still need verification.

## 0.81 verification

Artery Blood 0.81.0 (build 66) adds [workspace tab search](#find-a-tab-across-workspaces) to ⌘K.

- Both [core runners](results/blood-host/0.81/core.log) passed 197 tests each. Checks cover duplicate titles, private windows, stale results, a restored split, and using the keyboard to select one of 100 tabs in another workspace. The public C interface stayed unchanged.
- [Detached WebKit](results/blood-host/0.81/detached.log) returned to a live editor with its draft, selection and scroll position. A different tab that had been selected in that workspace stayed dormant.
- The [standalone app](results/blood-host/0.81/linkage.txt) passed local signature verification. All tests ran offscreen with synthetic data. Foreground input and VoiceOver remain unverified.

### Workspace search timing

The [Blood benchmark](../tests/workspace_search.blood.in) builds the initial results and filters once for a complete query. Each iteration checks the destination workspace and tab. The five workspaces have equal numbers of synthetic tabs and no saved pages or history. These [measurements](results/blood-host/0.81/search.txt) cover 101 samples per size after five warmups on one Apple Silicon Mac. They exclude drawing, keyboard delivery, switching workspaces and loading pages.

| Total tabs | Median | 95th percentile |
| ---: | ---: | ---: |
| 10 | 0.016 ms | 0.016 ms |
| 100 | 0.072 ms | 0.073 ms |
| 1,000 | 0.641 ms | 0.850 ms |

Run `scripts/bench-workspace-search.sh` from the repository root with the pinned Blood toolchain. It uses a temporary release build and prints nanoseconds.

## 0.80 verification

Artery Blood 0.80.0 (build 65) adds [offline sign-in recovery](#artery-logins-preview) and binds each [practice login](#one-click-demo-login) to the original form and controls.

- Both [core runners](results/blood-host/0.80/core.log) passed 193 tests each. Light, dark and increased contrast checks covered retry messages, keyboard choices, cancellation and stale input.
- [Detached WebKit](results/blood-host/0.80/detached.log) exercised both accounts with an unavailable test store, a rejected synthetic password, an expired request and a changed form. The unavailable result was simulated at the test worker boundary. Neither site’s form accepted a reused ticket, a cloned form or a replaced field or button.
- A [separate live run](results/blood-host/0.80/practice.log) reached the protected page on both HTTPS practice sites and verified a logout control again after reload. The test drove one click through the Blood scene and used the resulting ticket with the WebKit form checks. It exercised the foreground guard separately by confirming the windowless request was refused. Physical clicks in an active window and VoiceOver remain unverified.
- The [Apple Silicon app](results/blood-host/0.80/linkage.txt) passed local signature checks. All checks ran offscreen. Only disposable fixtures and the two published practice accounts were used. The local build still lacks managed browser passkey access.

## 0.79 verification

Artery Blood 0.79.0 (build 64) moves the [offline account picker](#artery-logins-preview) into Blood UI. Personal and Studio now exercise different sign-in flows. The live practice sites still have a separate action.

- Both [core runners](results/blood-host/0.79/core.log) passed 192 tests each. Checks exercised the light and dark layouts, mouse targets, keyboard choices, cancellation and repeated input. The public C interface stayed the same.
- [Detached WebKit](results/blood-host/0.79/detached.log) completed both demos with disposable Keychain items. Studio refused 11 changes at the password step and three at approval. The window model checked stale choices, tab and document changes, timeout, cancellation and competing prompts.
- The [Apple Silicon app](results/blood-host/0.79/linkage.txt) passed local signature checks. This run used no browser windows or external login services. Foreground interaction, VoiceOver, persistent passwords, real second factors and passkeys still need independent checks.

## 0.78 verification

Artery Blood 0.78.0 (build 63) adds [Keep Tab Live](#keep-tab-live). **⌥⌘Z** now restores the layout while keeping newer live tabs, queued links, pins and unfinished New Tab searches. It preserves current addresses on surviving tabs. Switching workspaces retains both New Tab fields and their selections.

Rewind transfers a moved tab back from its destination exactly once. The destination drops snapshots that could recreate the same tab. Independent history remains available. If the tab moved on to a third workspace, return to the second workspace and undo the later move first.

- Both [core runners](results/blood-host/0.78/core.log) passed 188 tests each. Keyboard actions protected and released tab 97 without leaving tab 100. The UI checks located the bolt in both tab layouts and the pin grid. Workspace tests covered blank drafts, current URLs, restored splits and distinct IDs after undo.
- The [detached tests](results/blood-host/0.78/detached.log) used a local WebKit canvas whose model lived in a JavaScript closure. The automated form scan saw no edits. In regular and private window models the page verified the drawing after sleep and all three group commands. A request counter verified one load per model. The tests also rejected old actions following a close and Rewind, a late clean reply after changing the setting twice, and a workspace close targeting the previous workspace.
- The [Apple Silicon app](results/blood-host/0.78/linkage.txt) passed signature verification. The run used synthetic input without opening a browser window. Physical keyboard shortcuts, menu interaction, VoiceOver and third-party editors remain unverified.

## 0.77 verification

Artery Blood 0.77.0 (build 62) extends draft checks to **Close Other Tabs** and **Close Tabs Below**. All three group commands keep the active tab, pins, split pairs, Side Trip reading lists and parked New Tab drafts. A change of selection cancels the operation, even if you switch back. **⌥⌘Z** restores the previous layout in one step.

Live pages must pass the same checks used for tab sleep. The scan follows nested open shadow roots and returns only flags to the browser. It leaves pages open when a defined custom element could contain a closed editor, the scan exceeds 50,000 elements, or a valid reply fails to arrive within 500 ms. A draft held only in JavaScript, hidden in a closed tree on a regular element or changed after the scan may still be lost. Rewind may reload a closed page. Save important work first. Closing a single tab is unchanged.

Both [core runners](results/blood-host/0.77/core.log) passed 182 tests each. The [detached WebKit tests](results/blood-host/0.77/detached.log) checked all three commands in regular and private sessions. They kept the edited text, selection and New Tab draft, rejected stale replies and restored the layout without extra requests. The [local app](results/blood-host/0.77/linkage.txt) passed signature verification. No foreground or live-site checks ran for this build.

### Duplicate cleanup timing

The new code collects the surviving tabs in one pass instead of removing entries one at a time. These are median times for the Blood tab model on this Mac.

| Dormant tabs | 0.76 | 0.77 |
| ---: | ---: | ---: |
| 100 | 0.0237 ms | 0.0155 ms |
| 1,000 | 0.8151 ms | 0.1433 ms |
| 10,000 | 71.7779 ms | 1.4405 ms |

Run `scripts/bench-tab-close.sh` from a full Git checkout with the pinned toolchain. It builds the [0.76 implementation](https://github.com/nyfeblade/Artery/blob/24104e01d325b60cf0debfc3e178a90279e8e145/core/duplicate_tabs.blood) and the current one in a single release executable. The [eight samples per combination](results/blood-host/0.77/cleanup.csv) alternate execution order. Every URL occurs twice. Timing includes selecting candidates, validating the plan, saving one Rewind snapshot, closing half the tabs and updating recently closed history. It excludes setup, rendering, network activity and live WebKit checks.

## 0.76 verification

Artery Blood 0.76.0 (build 61) adds **⌘K → login demos** and moves the temporary Keychain work off the UI thread. Opening either site leaves the form untouched until you click **Demo login** or choose the exact keyboard command.

- The [live checks](results/blood-host/0.76/practice.log) used the sites’ own dummy accounts in separate, nonpersistent WebKit stores. A simulated Blood UI click selected the document ticket. The test drove the background read and submission separately because a detached window must refuse the foreground command. It also checked cancellation before submission, stale choices, wrong-site results and repeat use. On both sites a new main document committed at the expected HTTPS address and displayed a logout control, twice including a network reload.
- Expand Testing initially timed out while WebKit still reported loading after a commit. The [test](../tests/detached_practice.blood.in) now verifies each newly committed protected document directly. It checks the exact URL in WebKit and the DOM, TLS, an interactive or complete document, no password field and the logout control. The original login form must still finish loading before Artery offers a click.
- Both [core runners](results/blood-host/0.76/core.log) passed 179 tests each, including selecting either destination with the keyboard. The [offline tests](results/blood-host/0.76/detached.log) also exercised overlapping Keychain jobs, cancellation and one-time reads. The public C interface was unchanged.
- The [local build](results/blood-host/0.76/linkage.txt) passed signature verification. The [passkey preflight](results/blood-host/0.76/passkeys.log) correctly refused the ad-hoc build in strict mode. Six tests exercised profile comparisons with synthetic data. An Apple-provisioned signature, passkey registration, authentication, physical foreground clicks and accessibility remain unverified.

## 0.75 verification

Artery Blood 0.75.0 (build 60) adds [one-click demo login](#one-click-demo-login). All tests used synthetic accounts and ran without visible browser windows.

- The [opt-in HTTPS checks](results/blood-host/0.75/practice.log) drove a click on a headless Blood UI button for each site. The test consumed the resulting ticket and ran the same submission code on an isolated, nonpersistent WebKit view. Each site redirected to `/secure` and showed a logout control after a network reload. The detached host separately confirmed that the foreground-only command refused a background request. Physical clicks, foreground focus transitions, and VoiceOver remain unverified.
- The [offline checks](results/blood-host/0.75/detached.log) refused wrong origins, absent TLS trust, and fourteen form mutations per site. Both [core runners](results/blood-host/0.75/core.log) exercised toolbar placement, click dispatch in three layouts, exact palette matching and ineligible states.
- The [signature check](results/blood-host/0.75/passkeys.log) reports HTTP and HTTPS registration, ad-hoc signing, and a missing managed browser entitlement. No live passkey prompt, creation or assertion was tested. See [binary details](results/blood-host/0.75/linkage.txt).

Run `scripts/check-webkit.sh --practice-logins` only when you want a live sign-in on each public practice site. The default test suite and packaging checks never contact these sites. Their content and availability can change independently of Artery.

## 0.74 verification

Artery Blood 0.74.0 (build 59) adds [Try Artery Logins](#artery-logins-preview) and a passkey permission check. Tests ran without browser windows or personal accounts.

- The [sandboxed login check](results/blood-host/0.74/detached.log) used the release entitlements and a separate background-only bundle. It stored two dummy records in an isolated macOS Keychain, retrieved each, rejected unknown selections and deleted the store. In a detached WebKit form each choice submitted once. Six altered forms failed, including a hidden password field, an existing username and a different action origin. No HTTP login request was made.
- The [WebKit checks](results/blood-host/0.74/detached.log) read IndexedDB, Cache Storage, a cookie and localStorage from a second regular view. A private view had separate data. Session storage stayed with its tab. Two reads of a cacheable resource hit the loopback server once. These checks cover new views within one process. They do not measure retention after restart or service worker behavior.
- The local signature lacked browser passkey access. A localhost page canceled WebAuthn creation and assertion before dispatch. Both calls returned `AbortError`. No authenticator, provider account or permission prompt was used. Successful passkey creation and authentication remain untested.
- The [core checks](results/blood-host/0.74/core.log) cover palette dispatch on both Blood runners. [Binary inspection](results/blood-host/0.74/linkage.txt) records the linked frameworks and signing mode. Native sheet clicks, window focus and VoiceOver still need foreground testing.

## 0.73 verification

Artery Blood 0.73.0 (build 58) improves the two tab organization commands in **Browse** and **⌘K**.

**Close Duplicate Tabs** compares complete, nonempty URLs in the current workspace. Active and pinned tabs take priority. Otherwise the earliest copy stays. Split pairs and Side Trip reading shelves are protected, including parked pairs and queued links. Unloaded duplicates can close without a network request.

Before closing a live copy, Artery checks it in an isolated WebKit world. Only a numeric result leaves the document. The same check now keeps password fields, embedded frames and rich editors open during **Sleep Inactive Tabs**. Changed forms, playing media, capture, file pickers, popups, extensions and uncertain results prevent a live copy from closing. Artery checks the workspace, selection, URL, tab identity and document again before acting. A missing or late reply after 500 ms keeps the page open.

**⌥⌘Z** restores the layout in one step. Closed pages may reload when selected. Save work in custom editors before bulk actions. A website can keep state in JavaScript or a closed shadow tree that the check cannot see. The [0.77 checks](#077-verification) also cover Close Other Tabs and Close Tabs Below.

**Sort Tabs by Domain** builds each sort key once, groups by normalized host and full URL, then moves tabs by index. Pins keep their positions. Equal URLs and blank tabs keep their relative order. The active tab, split pairs and live views keep their identities.

### Domain sort timings

Both versions ran together in a release build with Blood 0.0.25 on an Apple M1 Pro with 32 GB of memory. Each column reports the median in milliseconds over six runs, alternating which implementation ran first. The synthetic inputs used distinct hosts in reverse order, a particularly costly case for the previous insertion sort. The timer includes the Blood sort and Rewind snapshot. It excludes tab creation, rendering, WebKit and page loading.

| Tabs | 0.72 A | 0.73 A | 0.72 B | 0.73 B |
| ---: | ---: | ---: | ---: | ---: |
| 10 | 0.051 | 0.008 | 0.054 | 0.008 |
| 100 | 5.892 | 0.095 | 5.776 | 0.091 |
| 1,000 | 593.426 | 0.883 | 578.107 | 0.847 |

See [round A](results/blood-host/0.73/sort-a.csv) and [round B](results/blood-host/0.73/sort-b.csv) for nanosecond samples. In a full Git checkout, run `scripts/bench-domain-sort.sh` to compare the current implementation against commit `6dced48` without opening a window. The fixture checks every resulting tab ID, the active selection and the Rewind entry. The previous implementation comes from Git history, so this comparison requires a clone with that commit.

### Test evidence

- [Core checks](results/blood-host/0.73/core.log) cover stale cleanup plans, workspace changes and stable sorting with 1,000 duplicate URLs in pairs, 500 blank tabs, one pin and a split. Both Blood runners passed 173 checks. The seven Python checks, ad-rule compiler, public C header comparison, host check and lint also passed.
- [Detached WebKit](results/blood-host/0.73/detached.log) kept an edited form, playing audio, a rich editor, a nested frame and a password page. It closed one clean copy, rejected late and stale callbacks and restored the layout without loading the dormant pages.
- [Binary inspection](results/blood-host/0.73/linkage.txt) covers arm64, minimum macOS version, ad-hoc signing and framework dependencies. This preview was tested offscreen. Physical shortcuts, menu interaction and third-party editor behavior remain unverified.

## 0.72 verification

Artery Blood 0.72.0 (build 57) adds **Tab Organization (`Close Duplicate Tabs`, `Sort Tabs by Domain`)** and **`Copy Markdown Link` (`⌥⌘C`)**:

- **Close Duplicate Tabs (Browse & ⌘K)**: detects and closes duplicate unpinned tabs sharing an exact non-empty URL while always protecting pinned tabs, the active tab, the earliest unpinned copy and blank New Tabs; pushes a Rewind Window snapshot (`"close duplicate tabs"`) so `⌥⌘Z` restores closed duplicates in one step.
- **Sort Tabs by Domain (Browse & ⌘K)**: stably sorts unpinned tabs by normalized domain (grouping `www.` with apex hosts and placing blank New Tabs last) while keeping pinned tabs fixed and every tab ID intact for zero reloads; pushes a Rewind Window snapshot (`"sort tabs by domain"`).
- **Copy Markdown Link (`⌥⌘C`, Browse & ⌘K)**: strips tracking parameters via `clean_tracking_url`, sanitizes title brackets and control characters, percent-encodes URL parentheses and copies `[Title](clean URL)` cleanly to the pasteboard.
- [Core checks](results/blood-host/0.72/core.log) passed 170/170 Blood tests on both runners (`BLOOD_NO_VERDICT_CACHE=1`), 7 Python unit tests, C ABI header comparison against `tests/api.txt` and WebKit ad-rule compilation; `blood check --frozen` and `blood lint --frozen` reported zero findings.
- [Detached WebKit checks](results/blood-host/0.72/detached.log) verified closing duplicate tabs, sorting unpinned tabs by domain with pinned tab locked and active live editor untouched (zero reloads, draft/selection/400px scroll preserved through two resizes), two-step Rewind restoring both operations cleanly, and Markdown link formatting copied onto an isolated pasteboard.
- [Linkage inspection](results/blood-host/0.72/linkage.txt) confirmed an arm64 macOS 15+ Mach-O binary signed ad-hoc with zero Swift runtime dependencies. Interactive `⌥⌘C` clipboard copy and Browse menu triggers remain pending desktop approval.

## 0.71 verification

Artery Blood 0.71.0 (build 56) adds **Custom Blocklist & Expanded Analytics Tracker Protection**:

- **Analytics Tracker Preset (`⌘K → Add/Remove Analytics Tracker Protection`)**: opt-in 14-domain cross-site analytics and telemetry preset (`google-analytics.com`, `googletagmanager.com`, `scorecardresearch.com`, `quantserve.com`, `hotjar.com`, `segment.io`, `mixpanel.com`, `amplitude.com`, `fullstory.com`, `clarity.ms`, `connect.facebook.net`, `ads-twitter.com`, `bat.bing.com`, `pixel.advertising.com`) layered onto Artery’s built-in 24-domain ad blocker without touching shared CDNs or auth hosts.
- **Per-Host Custom Third-Party Blocklist (`⌘K → Block/Unblock Third-Party Requests to <host>`)**: supports up to 128 normalized dotted domains persisted backward-compatibly in `window-v1.json` and portable settings JSON, inherited by private windows and applied to both WebKit subresource rules and Blood’s embedded-frame matcher (`ad_frame`) while keeping per-site exceptions temporary and never polluting the shared default compiled-rule cache.
- [Core checks](results/blood-host/0.71/core.log) passed 168/168 Blood tests on both runners (`BLOOD_NO_VERDICT_CACHE=1`), 7 Python unit tests and WebKit ad-rule compilation; `blood check --frozen` and `blood lint --frozen` reported zero findings.
- [Detached WebKit checks](results/blood-host/0.71/detached.log) compiled the expanded built-in + 14-tracker + custom-domain rule list directly in WebKit (`compile_ads_with`), verified `custom-ads` blocked 0/9 third-party resources while keeping first-party scripts working, verified `copy_ads` / `apply_ads(.None)` cleanup, and verified round-trip persistence across both portable settings export/import and `Profile.checkpoint` / `open_profile`.
- [Linkage inspection](results/blood-host/0.71/linkage.txt) confirmed an arm64 macOS 15+ Mach-O binary signed ad-hoc with zero Swift runtime dependencies. Interactive browsing with the tracker preset on third-party sites remains pending desktop approval.

## 0.70 verification

Artery Blood 0.70.0 (build 55) adds **Built-in Distraction-Free Reader View (`⌥⌘R`)**:

- **Reader View (`⌥⌘R`, Browse → Reader View & ⌘K → Reader View / Exit Reader View)**: opt-in per-tab reading mode that runs strictly on request in a dedicated isolated `WKContentWorld` (`dev.artery.reader`), extracts clean semantic blocks (`h1`–`h4`, paragraphs, safe `http`/`https` links, lists, blockquotes and code blocks without `innerHTML`), and mounts a closed Shadow DOM overlay styled in Artery’s light (`#F5F5F5`) and dark (`#050405`) palette with `#DC1F3A` accents.
- **Zero host mutation & zero reloads**: toggling Reader View off (via `⌥⌘R`, ⌘K or the subtle `book.fill` icon in the address strip) removes the Shadow DOM overlay without reloading the page or touching form state; appearance changes re-theme active Reader View live; navigating resets state; single-site extension tabs and short non-article pages (`< 200` chars) are cleanly refused.
- [Core checks](results/blood-host/0.70/core.log) passed 166/166 Blood tests on both runners (`BLOOD_NO_VERDICT_CACHE=1`), 7 Python unit tests and WebKit ad-rule compilation; `blood check --frozen` and `blood lint --frozen` reported zero findings.
- [Detached WebKit checks](results/blood-host/0.70/detached.log) verified mounting the closed Shadow DOM overlay on a live article fixture (`reader-article`, 1 GET total), live light → dark re-theming without reload, clean teardown with host `<textarea>` intact, and refusal without overlay on a short non-article page (`reader-short`).
- [Linkage inspection](results/blood-host/0.70/linkage.txt) confirmed an arm64 macOS 15+ Mach-O binary signed ad-hoc with zero Swift runtime dependencies. Interactive reading layout across diverse real-world sites and physical `⌥⌘R` shortcut remain pending desktop approval.

## 0.69 verification

Artery Blood 0.69.0 (build 54) adds **Hard Reload (`⇧⌘R`)**, **HTML5 Element Fullscreen**, and **Tab Back/Forward History Jump in ⌘K**:

- **Hard Reload (`⇧⌘R`, Browse → Reload Without Cache & ⌘K)**: calls WebKit’s `reloadFromOrigin` on the focused page so stale cached resources are re-fetched from origin when needed.
- **HTML5 Element Fullscreen**: enables `WKPreferences.elementFullscreenEnabled` on browser configurations (regular and private) so standard web `<video>` and element fullscreen requests work on modern media sites.
- **Tab Back/Forward History Jump in ⌘K**: snapshots the active tab’s `WKBackForwardList` (up to 8 recent back entries and 4 forward entries, bounded by the current document revision) when opening **⌘K**, letting users jump multiple steps back or forward (`Back · <title>` / `Forward · <title>`) via `goToBackForwardListItem:` while rejecting stale document revisions cleanly.
- [Core checks](results/blood-host/0.69/core.log) passed 165/165 Blood tests on both runners (`BLOOD_NO_VERDICT_CACHE=1`), 7 Python unit tests and WebKit ad-rule compilation; `blood check --frozen` and `blood lint --frozen` reported zero findings.
- [Detached WebKit checks](results/blood-host/0.69/detached.log) verified `isElementFullscreenEnabled == true`, 3-step history navigation (`nav-1` → `nav-2` → `nav-3` with `Cache-Control: max-age=3600`), stale document revision rejection, multi-step `-2` back and `+2` forward jumps via `goToBackForwardListItem:`, and `hard_reload()` bypassing the 1-hour HTTP cache to load fresh server content.
- [Linkage inspection](results/blood-host/0.69/linkage.txt) confirmed an arm64 macOS 15+ Mach-O binary signed ad-hoc with zero Swift runtime dependencies. Interactive fullscreen video playback on external media sites remains pending desktop approval.

## 0.68 verification

Artery Blood 0.68.0 (build 53) adds **Workspace Domain Link Routing** and **Automatic Clean Links**:

- **Workspace Domain Link Routing**: regular windows with two or more workspaces can bind up to 32 normalized domains per workspace (`Route <host> to <Workspace>` and `Stop Routing <host>` in **⌘K**, persisted backward-compatibly in `window-v1.json`). External links from other Mac apps match exact hosts or subdomains by most-specific (longest) rule, switch cleanly to the target workspace with zero reloads on the prior workspace’s live views, show an explicit regular-window destination notice (`Opened in <Workspace> · Regular window`), and never cross private boundaries.
- **Automatic Clean Links**: opt-in privacy toggle (`Turn On/Off Clean Links` in **⌘K** and **Browse → Clean Links** with checkmark; persisted in `window-v1.json` and portable settings; inherited by new private windows) that automatically strips common tracking query parameters (`utm_*`, `fbclid`, `gclid`, etc.) on explicit navigations, background-queued links and external Mac links before requests leave the browser, while leaving form POSTs and Mac app sign-in callbacks untouched.
- [Core checks](results/blood-host/0.68/core.log) passed 164/164 Blood tests on both runners (`BLOOD_NO_VERDICT_CACHE=1`), 7 Python unit tests and WebKit ad-rule compilation; `blood check --frozen` and `blood lint --frozen` reported zero findings.
- [Detached WebKit checks](results/blood-host/0.68/detached.log) verified external link delivery to a routed parked workspace (`Work`), HTTP-server wire proof that `utm_source` and `fbclid` were stripped leaving `?id=7`, explicit regular-window notice, zero reloads on the `Main` workspace’s live editor (draft, selection and 400px scroll intact) and `Profile.checkpoint` / `open_profile` round-trip persistence.
- [Linkage inspection](results/blood-host/0.68/linkage.txt) confirmed an arm64 macOS 15+ Mach-O binary signed ad-hoc with zero Swift runtime dependencies. Real Launch Services delivery from external Mac apps remains pending desktop approval.

## 0.67 verification

Artery Blood 0.67.0 (build 52) adds **Native Page Export (`Save Page as PDF…` `⇧⌘P` and `Save Web Archive…`)** directly from WebKit:

- **Save Page as PDF… (`⇧⌘P`)** and **Save Web Archive…** (in **Browse** and **⌘K** whenever a committed page is open, including private windows): call WebKit’s public `createPDFWithConfiguration:completionHandler:` and `createWebArchiveDataWithCompletionHandler:` APIs, bind the request to the active tab ID and document revision (canceling cleanly if the page navigates or closes), sanitize suggested filenames, validate `%PDF-` / `bplist00` / `<?xml` headers up to 64 MiB, and write atomically via `itemReplacementDirectory` + `RENAME_EXCL` without overwriting existing files.
- [Core checks](results/blood-host/0.67/core.log) passed 162/162 Blood tests on both runners (`BLOOD_NO_VERDICT_CACHE=1`), 7 Python unit tests and WebKit ad-rule compilation; `blood check --frozen` and `blood lint --frozen` reported zero findings.
- [Detached WebKit checks](results/blood-host/0.67/detached.log) captured real rendered PDF (`%PDF-`) and Web Archive (`bplist00`) bytes from a live detached `WKWebView`, verified atomic exclusive publish and confirmed overwrites are refused.
- [Linkage inspection](results/blood-host/0.67/linkage.txt) confirmed an arm64 macOS 15+ Mach-O binary signed ad-hoc with zero Swift runtime dependencies. Interactive macOS Save sheets outside the container remain pending desktop approval.

## 0.66 verification

Artery Blood 0.66.0 (build 51) completes **0.16 library and navigation parity** in the standalone Blood host:

- **Pause History (`Library → Pause History` and ⌘K)**: stops recording new visits in regular windows, persists in `window-v1.json` and portable settings snapshots (backward-compatibly defaulting to `false`), and shows its checkmark state in the Library menu.
- **Clear History… (`Library → Clear History…` and ⌘K)**: presents a native destructive confirmation sheet (Cancel default) and commits an empty history to both `library-v1.json` and `.recovery` atomically before clearing in-memory history and recently closed tabs, leaving open tabs, bookmarks, back lists and WebKit site data untouched.
- **Show Session Folder in Finder (`Library` & ⌘K)**: wired to `NSWorkspace.activateFileViewerSelectingURLs:` for the regular profile directory, refusing private windows.
- **Search Open Tabs (`⇧⌘A`)** in Browse and **Trackpad Pinch Magnification (`setAllowsMagnification:`)** on `WKWebView`.
- [Core checks](results/blood-host/0.66/core.log) passed 161/161 Blood tests on both runners (`BLOOD_NO_VERDICT_CACHE=1`), 7 Python unit tests and WebKit ad-rule compilation; `blood check --frozen` and `blood lint --frozen` reported zero findings.
- [Detached WebKit checks](results/blood-host/0.66/detached.log) verified normal visit recording, Pause History suppressing new visits and surviving `Profile.checkpoint` / `open_profile`, and `Profile.clear_all_history` persisting empty history on disk while preserving saved bookmarks and clearing closed tabs.
- [Linkage inspection](results/blood-host/0.66/linkage.txt) confirmed an arm64 macOS 15+ Mach-O binary signed ad-hoc with zero Swift runtime dependencies. Interactive Clear History sheets, Finder reveal and physical pinch gestures remain pending desktop approval.

## 0.65 verification

Artery Blood 0.65.0 (build 50) adds **Custom Search Engines & Quick Keywords** (`?ddg`, `?g`, `?sp`, plus up to 16 HTTPS-only custom engines) and **Portable Settings Export/Import & Reset Preferences**:

- **Quick Keywords everywhere**: type `?g <query>`, `?ddg <query>`, `?sp <query>` or any custom `?<keyword> <query>` in **⌘K**, **⌘L** or **New Tab** to search that provider directly without changing your default engine. Add or remove curated presets (`?gh` GitHub, `?mdn` MDN Web Docs, `?w` Wikipedia, `?yt` YouTube) directly from **⌘K**; custom HTTPS `%s` templates reject non-HTTPS schemes and host-position placeholders, persist backward-compatibly in `window-v1.json`, and are inherited read-only by private windows.
- **Portable Settings Export/Import & Reset Preferences**: **Export Settings…** and **Import Settings…** (in **⌘K** and **Browse**, regular windows only) read and write a validated ≤ 1 MiB JSON snapshot of appearance, Memory Saver, Ad Blocker, default search engine, custom search engines and per-site zoom using symlink-safe regular-file reads and exclusive atomic rename (`RENAME_EXCL`), deliberately excluding tabs, history, bookmarks, cookies, credentials and extensions. Importing applies per-site zoom immediately across live open tabs without reloading; **Reset Preferences to Defaults** resets preferences safely while preserving tabs and library data.
- [Core checks](results/blood-host/0.65/core.log) passed 160/160 Blood tests on both runners (`BLOOD_NO_VERDICT_CACHE=1`), 7 Python unit tests and WebKit ad-rule compilation; `blood check --frozen` and `blood lint --frozen` reported zero findings.
- [Detached WebKit checks](results/blood-host/0.65/detached.log) verified quick keyword expansion (`?g`, `?gh`, custom `?docs`), exclusive settings export (refusing overwrite), import onto a second window (live `WKWebView` zoom immediately updated 100% → 150% while keeping existing tabs untouched), malformed/HTTP-template rejection, `Profile.checkpoint` / `open_profile` round-trip persistence and `Reset Preferences to Defaults` (returning live zoom to 100%).
- [Linkage inspection](results/blood-host/0.65/linkage.txt) confirmed an arm64 macOS 15+ Mach-O binary signed ad-hoc with zero Swift runtime dependencies. Native Save/Open sheet interaction outside the sandbox remains pending interactive verification.

## 0.64 verification

Artery Blood 0.64.0 (build 49) adds **Native Media Suspension (`⇧⌘M`)**, **Pause Media in Background Tabs** and **Per-Tab Web Inspector** directly on `WKWebView`:

- **Suspend / Resume Media in Tab (`⇧⌘M`)**: calls WebKit’s `setAllMediaPlaybackSuspended:completionHandler:` in strict suspend/resume pairs tracked per `Surface`. When suspended, a subtle clickable muted-speaker button (`speaker.slash`) appears in the location strip to resume playback in one click.
- **Pause Media in Background Tabs**: calls WebKit’s one-shot `pauseAllMediaPlaybackWithCompletionHandler:` across all committed live background tabs (including parked workspaces) without disturbing visible split panes or blocking future playback.
- **Per-Tab Web Inspector**: opts a single non-extension tab in or out of Safari’s Develop menu via WebKit’s `isInspectable` property (`setInspectable:`), refuses single-site extension tabs (`addon_active`), and clears inspectability automatically on tab retirement.
- [Core checks](results/blood-host/0.64/core.log) passed 157/157 Blood tests on both runners (`BLOOD_NO_VERDICT_CACHE=1`), 7 Python unit tests and WebKit ad-rule compilation; `blood check --frozen` and `blood lint --frozen` reported zero findings.
- [Detached WebKit checks](results/blood-host/0.64/detached.log) verified real `WKMediaPlaybackStateSuspended` transitions (`3` on suspend, cleared on paired resume), background tab audio pause (`0` playing mask via `pauseAllMediaPlaybackWithCompletionHandler:`) and live `WKWebView.isInspectable` toggling (`false → true → false`).
- [Linkage inspection](results/blood-host/0.64/linkage.txt) confirmed an arm64 macOS 15+ Mach-O binary signed ad-hoc with zero Swift runtime dependencies. Foreground interactive audio playback, Safari Develop menu attachment and VoiceOver checks remain pending desktop approval.

## 0.63 verification

**Per-Site Zoom Memory** persists exact-host zoom levels (`50%–300%`, up to 512 hosts) in `window-v1.json` for regular windows (isolated and in-memory only for private windows). Zooming with **⌘=**, **⌘−** or **⌘0** updates all open tabs on the same host, reapplies automatically when revisiting that host, resets to 100% when navigating to another host, shows the active percentage on **Actual Size** in **⌘K**, and clears matching host and subdomain zoom entries when **Manage Site Data → Forget Site** runs. **Copy Clean URL** (**⇧⌘C**, **Browse → Copy Clean URL** or `clean url` in **⌘K**) strips common tracking query parameters (`utm_*`, `fbclid`, `gclid`, `gbraid`, `wbraid`, `msclkid`, `mc_eid`, `si`, etc.) in pure Blood while preserving functional parameters and fragments.

[Both Blood runners](results/blood-host/0.63/core.log) passed 155 checks each, covering exact-host zoom normalization, 100% pruning, Forget Site subdomain clearing, 512-host cap, archive validation, tracking-parameter stripping and ⌘K commands. In the [detached WebKit run](results/blood-host/0.63/detached.log), `check_site_zoom` applied 125% zoom on `localhost`, verified reset to 100% when navigating to `127.0.0.1`, confirmed automatic restoration to 125% on returning to `localhost`, and round-tripped the saved zoom table through `Profile.checkpoint` and `open_profile`. See the [arm64 build](results/blood-host/0.63/linkage.txt). Interactive `⇧⌘C` pasteboard verification and foreground zoom shortcuts remain pending an approved foreground run.

## 0.62 verification

**Named Workspaces** let regular windows organize tabs, pins (with `home_url`), split pairs, Side Trips, reading shelves and per-workspace Rewind stacks into up to 8 named groups (`Main`, `Work`, `Research`, `Personal`, etc.) without crossing private window boundaries. All workspaces in a window share one monotonic tab ID counter so live WebKit documents stay open across workspace switches and tab moves with zero reloads. Create, switch, move tabs between workspaces or close a workspace via **⌘K** (`New Workspace`, `Switch to …`, `Move Tab to …`, `Close Workspace`), **Browse** (`⌃⌘]` / `⌃⌘[`), or the quiet sidebar footer pill (shown only when two or more workspaces exist). Regular sessions persist inactive workspaces alongside the active workspace in `window-v1.json` while staying backward-compatible with older archives.

[Both Blood runners](results/blood-host/0.62/core.log) passed 152 checks each, covering disjoint tab IDs, zero-reload tab moves, cross-workspace pinned protection, 8-workspace cap, duplicate-ID archive rejection, private-window isolation, sidebar footer pill and ⌘K commands. In the [detached WebKit run](results/blood-host/0.62/detached.log), `check_workspaces` loaded a live editor in `Main`, created `Work` and loaded a second page, switched back to `Main` keeping the live editor’s view, draft, selection and 400-pixel scroll intact with zero reloads, and round-tripped both workspaces through `Profile.checkpoint` and `open_profile`. See the [arm64 build](results/blood-host/0.62/linkage.txt). Physical `⌃⌘]` / `⌃⌘[` shortcuts and foreground switcher clicks still require an approved foreground run.

## 0.61 verification

**Read in Place** extends Side Trips with an attached, bounded (up to 32 items) in-memory reading shelf. While a Side Trip is active, **Shift-clicking** additional links in the original home pane queues them onto the shelf as dormant tabs with zero network requests until stepped to. **Next Shelf Item** (**⌥⌘]**), **Previous Shelf Item** (**⌥⌘[**) and **Discard Shelf Item** appear in **Browse**, **⌘K** and (when pane width permits without clipping the origin below 74 points) as chevron controls with a `pos/total` counter in the right pane header. Stepping loads unvisited links lazily once on demand and reuses already-visited shelf views with zero reloads. Discarding records a Rewind Window snapshot (`⌥⌘Z`) and refuses active capture or extension tabs.

[Both Blood runners](results/blood-host/0.61/core.log) passed 149 checks each, covering lazy shelf queuing, 32-item cap, forward/backward wrapping, divider-share preservation, discarding with Rewind restoration, UI layout/hit targets and ⌘K commands. In the [detached WebKit run](results/blood-host/0.61/detached.log), `check_read_shelf` opened a Side Trip from a live editor (`shelf-home`), queued four additional links (`shelf-2`..`shelf-5`), verified only `shelf-home` and `shelf-1` held WebKit views, stepped through `shelf-2` and `shelf-3` (one GET each), stepped back to `shelf-1` reusing its live view with zero reloads, discarded `shelf-1`, verified `shelf-4` and `shelf-5` received zero server requests, and returned to `shelf-home` with its textarea draft, selection and 400-pixel scroll intact. See the [arm64 build](results/blood-host/0.61/linkage.txt). Interactive Shift-click queuing, physical `⌥⌘[`/`⌥⌘]` shortcuts and VoiceOver remain unverified pending an approved foreground run.

## 0.60 verification

**Sleep Inactive Tabs** (**Browse → Sleep Inactive Tabs** or `sleep` in **⌘K**) explicitly retires clean background WebKit views while leaving their tab records in the session so they wake cleanly on demand. [Core eligibility](../core/sleep.blood) automatically exempts the active tab, active Split View / Side Trip panes, pinned tabs, loading/provisional/failed/uncommitted pages, single-site extension tabs, active or muted camera/microphone capture tabs, popups with openers, non-restorable URLs and tabs with pending file pickers. Before retiring any candidate view, [the native probe](../native/sleep.blood) runs a fixed function in an isolated WebKit world (`dev.artery.sleep-check`) with a 500 ms deadline that returns only a numeric bitmask (never reading field text or credentials) indicating modified form inputs/textareas/selects/contenteditable editors or active `<audio>`/`<video>` playback. Errors, timeouts or document changes fail closed and keep the tab live.

[Both Blood runners](results/blood-host/0.60/core.log) passed 146 checks each, covering every eligibility exemption, fail-closed bitmask handling, notice wording and ⌘K visibility. In the [detached WebKit run](results/blood-host/0.60/detached.log), `check_sleep` loaded four live pages (active, clean background, dirty `<textarea>` background and playing `<audio>` background), ran `prepare_sleep`, `probe_sleep_view` and `poll_sleep`, retired only the clean background page (`out.slept == 1, out.edits == 1, out.media == 1`), verified the dirty and media tabs stayed live with one GET each, and woke the slept tab cleanly on demand. See the [arm64 build](results/blood-host/0.60/linkage.txt). Real memory reduction measurements with 100 live pages and foreground interaction remain separate work.

## 0.59 verification

**Rewind Window** (**⌥⌘Z**, **Browse → Rewind Window** or `rewind` in **⌘K**) now undoes structural window changes atomically — including closing tabs, **Close Other Tabs** (keeps current and pinned tabs), **Close Tabs Below**, **Move Tab Up/Down**, pinning/unpinning, **Return Pin to Home**, entering/exiting Split View, swapping panes, resizing the split divider (coalesced onto one step) and finishing a Side Trip. [The rewind stack](../core/rewind.blood) holds up to 24 in-memory snapshots per window, never serializes to `window-v1.json` and keeps private windows isolated. Rewinding keeps already-open pages live with zero reloads, wakes only visible panes, leaves closed-then-restored background tabs dormant until selected (never replaying forms or restoring revoked extension grants) and reports how many restored tabs will reload.

[Both Blood runners](results/blood-host/0.59/core.log) passed 143 checks each, covering multi-tab close, pin/split/divider-width restoration, resize coalescing, 100-tab Close Tabs Below + Rewind, pinned/unpinned reorder boundaries, 24-snapshot cap and ⌘K discovery. In the [detached WebKit run](results/blood-host/0.59/detached.log), `check_rewind` closed two tabs from a 660-share split and rewound the window: the live `rewind-draft` editor stayed live with zero reloads and intact draft, selection and 400-pixel scroll, the visible split partner `rewind-two` loaded once, and the background rewound tab `rewind-idle` made zero server requests. See the [arm64 build](results/blood-host/0.59/linkage.txt). Interactive shortcut routing (`⌥⌘Z`) and live menu state still require an approved foreground run.

## 0.58 verification

Pinned tabs now store a validated `home_url` alongside `url` in `window-v1.json` (defaulting to empty for older archives, which adopt their first loaded address as home). Clicking a drifted pin always returns to the live tab. Choosing **Return Pin to Home** — from the hover Home button on a drifted pin tile, overflow pin row, **Browse** menu, **⌘K** or **⌘K Tab Actions** — transfers the live drifted WebKit surface to a new regular tab without reloading it (preserving unsaved form text, selection and scroll) and loads the saved home URL in the pinned tab. **Set Pin Home Here** updates the pin’s home URL to its current page. Active extension tabs refuse home-transfer to preserve grant boundaries.

[Both Blood runners](results/blood-host/0.58/core.log) passed 140 checks each, covering legacy archive decoding, home-URL validation, drift detection, `return_pin_home`, `set_pin_home`, reopen/unpin behavior, tile hit targets and ⌘K actions. In the [detached WebKit test](results/blood-host/0.58/detached.log), `transfer_pin_home` loaded `pin-home` once while transferring the live drifted `pin-draft` editor to a regular tab with zero extra server requests and verified its textarea draft, selection and 400-pixel scroll offset across two resizes. See the [arm64 build](results/blood-host/0.58/linkage.txt). Interactive hover clicks and menu validation still require an approved foreground run.

## 0.57 verification

When Ad Blocker is active, **Browse → Allow Ads on This Site** and **⌘K** (`Allow Ads on This Site` / `Resume Blocking Ads on This Site`) toggle a temporary exact-host exception for the current window. [Blood policy](../core/adblock.blood) normalizes and validates exact hosts (capped at 256 per window) and emits a WebKit `ignore-previous-rules` rule scoped by `if-top-url`. [The WebKit rule bridge](../native/ad_rules.blood) stores matching exception metadata on the window’s content controllers so embedded frame checks (`ad_frame`), popups and single-site extension tabs follow the same exact-host exceptions without polluting the shared process-wide compiled list or other windows. Removing the last exception immediately reuses the cached default list. Exceptions stay in memory only and are never persisted or copied to private windows.

[Both Blood runners](results/blood-host/0.57/core.log) passed 138 checks each, including host normalization, exact-host boundary checks, 256-site cap, rule JSON generation and ⌘K command discovery. [The rule helper](../scripts/check-ad-rules.sh) compiled the combined `block` and `ignore-previous-rules` list with WebKit and independently checked `if-top-url` host boundaries. In the [detached WebKit run](results/blood-host/0.57/detached.log), an excepted host received all nine listed third-party resources (`site-allowed: 9 / 9`), non-matching hosts including subdomains stayed blocked (`site-other: 0 / 9`), removing the exception restored blocking (`site-resumed: 0 / 9`) and the startup fixture verified per-window isolation and cache reuse. See the [arm64 build](results/blood-host/0.57/linkage.txt). Interactive menu state and foreground reloads still require an approved foreground run.

## 0.56 verification

Pressing **Escape** to leave a Side Trip now holds trailing keystrokes in the same AppKit event batch rather than letting them reach the departing page. When the return lands on the original document, Artery delivers the held input to the home page after checking its document revision, skips the trailing Escape key-up event, or yields directly to a following **⌘K**, **⌘L** or **⌘T**. Stale documents and refused returns clear the held batch. Closing a window now also clears all window associated objects in [window.blood](../native/window.blood).

As part of tracing the [0.45 typing discrepancy](#045-verification), the [Mac text test](../tests/detached_ime.blood.in) now drives Blood UI’s `UiMetalView -interpretKeyEvents:` directly with the exact two-tab `draft 1 f` query using both `keyCode = 0` and physical key codes. Every step produced exactly one byte and incremented the field revision by one. [Trial.type_in](../native/smoke.blood) now records the tab ID and field revision on byte-count mismatches without logging typed text. The [keyboard handoff test](../tests/detached_keys.blood.in) exercises Side Trip Escape handoff, trailing typing, immediate **⌘K**, stale home documents and refused returns.

[Both Blood runners](results/blood-host/0.56/core.log) passed 137 checks each, and the seven Python helper unit tests, 24 ad-rule checks and all [detached WebKit and text checks](results/blood-host/0.56/detached.log) passed. See the [arm64 build](results/blood-host/0.56/linkage.txt). The historical 0.45 two-byte failure did not reproduce offscreen; physical keyboards, system input sources and foreground focus transitions still require an approved foreground run.

## 0.55 verification

Press **⌘L** again while editing an address to select the draft. Replacing it and pressing **⌘Z** restores the draft. Open **⌘K** while part of an address is selected, then dismiss the palette with Escape. Typing replaces just that selection. A delayed edit from an earlier New Tab search can no longer dismiss the address draft.

The two [draft tests](../core/tab_drafts_tests.blood) failed on the previous implementation. [Both Blood runners](results/blood-host/0.55/core.log) now pass 137 checks each. The [Mac text test](../tests/detached_ime.blood.in) calls Blood UI’s text input client directly. It checks UTF-16 ranges after an emoji, a Japanese candidate, accents across tab changes, repeated commits, palette dismissal, selection and Undo. See the [detached results](results/blood-host/0.55/detached.log) and [arm64 build](results/blood-host/0.55/linkage.txt).

The test uses a stand-in window to observe which view requests focus. It does not exercise a physical keyboard, the system input source or foreground WebKit focus. The extra byte observed in the [0.45 run](#045-verification) remains unexplained.

## 0.54 verification

The [Bring Back fixture](../tests/detached_quotes.blood.in) uses two detached WebKit views with a loopback article and an editor. Across four runs it exercised an explicit copy to a unique test pasteboard, a private dismissal, switching away and back, and a changed home document. The original text, selection and 400-pixel scroll offset survived the return. Both pages stayed live. The test also checked the real ⌘K field, command IDs and the serialized window. [Results](results/blood-host/0.54/detached.log) include empty selections, editable regions, a range crossing an input, a large selection, a page override of getSelection, stale replies, focus loss and timeout.

[Both Blood runners](results/blood-host/0.54/core.log) passed 135 checks each. [UI checks](../core/bring_back_tests.blood) exercise the controls at 720 points in all three layouts, priority for error notices and the source link format. See the [arm64 build](results/blood-host/0.54/linkage.txt). These checks simulate window focus and the callback handoff. Physical shortcuts, onscreen placement, selection retention during a real toolbar click and VoiceOver still need verification.

## 0.53 verification

The [keyboard test](../tests/detached_keys.blood.in) reproduced a lost ⌘K when a plain key preceded it during a tab switch to a loading page. [The handler](../native/input.blood) now preserves a fresh ⌘K, ⌘L or ⌘T and the following events when the page cannot receive its earlier text. A pending focus check retains the original batch until it resolves or times out. A changed tab, lost window focus, sheet, permission prompt, hidden command or oversized batch prevents recovery.

The [detached checks](results/blood-host/0.53/detached.log) use synthetic NSEvents, real menu items and the test process’s AppKit event queue. Stand-ins provide window identity and responder state. The test checks event order, key codes, modifiers and repeats, then feeds key-down text into the headless Blood UI field. It repeats the original `draft 1 f` query with 2, 10 and 100 modeled tabs, verifies Actions and Escape, and checks double letters and held keys. The [core checks](results/blood-host/0.53/core.log) and [arm64 build](results/blood-host/0.53/linkage.txt) use Blood 0.0.25.

The [0.45 extra-byte failure](#045-verification) did not recur here. Its cause is still unknown. This check skips the native input method, physical keyboard, real key window and foreground WebKit focus transitions.

## 0.52 verification

The [detached link test](../tests/detached_links.blood.in) creates Mac Get URL events in the test process and calls the registered Objective-C method. It checks invalid destinations, a private window, a pending prompt, a held keyboard batch and both New Tab fields. Three accepted links arrive in two batches while ad rules are pending. The first selected tab returns to the queue before sending its request. After a simulated failure, both session files retain every destination. Reopening the profile restores the last selection.

[Loopback request counts](results/blood-host/0.52/detached.log) show that the restored selection and a second link opened later each reached the server once. The third link and three older tabs stayed idle. Each visited page loaded its first-party controls. Neither loaded any of the nine resources from the listed host. The committed URL kept its query and fragment while history omitted both.

[Both Blood runners](results/blood-host/0.52/core.log) passed 132 checks each, including tab limits, repeated links and session round trips. See the [arm64 executable](results/blood-host/0.52/linkage.txt). The detached test uses a synthetic profile and a non-activating process. Actual Launch Services delivery, window focus and sheet behavior on this build still need a foreground test.

## 0.51 verification

The [100-tab fixture](../tests/detached_background.blood.in) loads one editor in a detached WebKit view and queues 99 addresses through the native handoff. It rejects a stale document and a covered page, closes an unvisited tab, opens one destination directly and shows a second in a split. The [server results](results/blood-host/0.51/detached.log) recorded exactly one request for each selected destination and none for the other 97. The original editor loaded once and kept its text, selection and 400-pixel scroll position across a simulated memory signal, detachment and two resizes.

The [core checks](results/blood-host/0.51/core.log) cover the keyboard and pointer controls, tab identity, restoring the queue, private search and Side Trip preservation. See also the [arm64 build](results/blood-host/0.51/linkage.txt).

This test measures requests for 100 tab records with up to three live pages. It does not measure memory savings, battery life or switching among 100 live documents. The detached test begins after gesture recognition. The [foreground fixture](../native/trip_checks.blood) for physical Command-click and Command-3 was prepared but not run. Native input, real memory pressure and foreground focus still need verification.

## 0.50 verification

[Both Blood test runners](results/blood-host/0.50/core.log) passed 119 checks. A headless Blood UI test exercised Tab, Shift-Tab, filtering and Return with 100 tabs. It checked the selected tab and document revision and rejected shortcuts that would open an address or split a tab. Other cases cover exact hosts, distinct ports, duplicate names, stale tabs, private mode and conflicting page titles.

On macOS 15.4 or later the [detached provider test](../tests/detached_provider.blood.in) loads a synthetic WebExtension on loopback. It uses a fresh, uniquely identified WebKit store for a regular page and removes the store on completion. A separate private model rejects the grant. The [recorded run](results/blood-host/0.50/detached.log) checked two sample accounts, empty fields when locked, no form submission and retirement of the extension archive. Reloading the same URL invalidated the previous command choice and fill ticket.

The browser declined the background fill. The test sent the synthetic command directly to WebKit to check the provider separately. No browser window opened. This run cannot establish foreground focus, popup behavior, real vault support or passkey compatibility. The [binary details](results/blood-host/0.50/linkage.txt) cover the local arm64 build.

## 0.49 verification

The [startup test](../tests/detached_startup.blood.in) feeds the real profile reader temporary sessions with the preference missing, off, on, recovered from a second copy and unreadable. WebKit rejected a deliberately invalid rule list. A subsequent save and reopen retained the enabled preference in both files. The test also sent cancelled, stale and duplicate results through the same ticket checks as the app. Neither the stopped address nor the superseded address reached the server.

The [request log](results/blood-host/0.49/detached.log) shows zero of nine listed resources on each of the restored page, its companion, a later selected tab and the separate private model. Choosing to turn blocking off allowed all nine. A second activation used the same compiled object and a separate content controller. The tests use detached web views, a headless Blood UI scene and a stand-in for the native window’s callback storage. The AppKit window lookup, menu routing and native focus still need interactive verification.

The [Blood tests](results/blood-host/0.49/core.log) exercise both error buttons across three layouts, rule timeout and a location edit during page restoration. The [binary details](results/blood-host/0.49/linkage.txt) reflect the local release build before the archive rebuild.

## 0.48 verification

The two Blood 0.0.25 runners each passed 113 checks with verdict caching disabled. The [ad blocker tests](../core/adblock_tests.blood) exercise matching, exceptions, cancelled replies, window isolation and the command palette. The [windowless helper](../scripts/check-ad-rules.sh) builds a [Blood executable](../tests/content_rules.blood.in) with a temporary rule store. WebKit compiled the generated source. The helper applied and removed the list on two distinct configurations and checked the installed references. An independent check parsed the rule JSON and tested URL boundaries against the patterns. See the [results](results/blood-host/0.48/core.log) and [Mac executable details](results/blood-host/0.48/linkage.txt).

### Detached WebKit checks

Run [scripts/check-webkit.sh](../scripts/check-webkit.sh) on its own or as part of the windowless checks. The [test entry point](../tests/detached_webkit.blood.in) replaces the app startup code and [ad domain list](../core/ad_domains.blood) in a temporary build. It uses the production rule generator, native navigation policy and Side Trip model. The renderer uses temporary storage, refuses to start unless app activation is prohibited and checks that its views stay outside any window.

The [loopback server](../tests/detached_webkit.py) serves the main page and the test ad host under two local hostnames. It counts every request for an image, script, stylesheet, frame, Fetch, XMLHttpRequest and three redirect destinations. Each page also loads a same-origin control script. Results from [the detached run](results/blood-host/0.48/detached.log) follow.

| Condition | Requests received by the listed host out of nine |
| --- | ---: |
| Before enabling | 9 |
| Blocking enabled on the original view | 0 |
| New view using the same configuration | 0 |
| Separate configuration with blocking off | 9 |
| Direct visit to the listed host | 9 |
| After removal on the original view | 9 |

A second fixture edited a real text area, selected a range and scrolled 400 pixels. The test started a Side Trip, resized the original view, loaded two documents in the second view, returned and restored the original width. The text, selection and scroll offset survived both resizes. The original URL was requested once. The second view still contained its last document.

The test makes no requests to ad networks. These counts cover synthetic resources only. The [profile checks](../tests/blood_profile.py) for private preference inheritance and the [foreground test](../native/trip_checks.blood) for Shift-click, keyboard focus and Escape still need a separate interactive run.

## 0.47 verification

All 109 tests passed with the verdict cache disabled on the default and native runners. See the [runner results](results/blood-host/0.47/core.log) and [binary details](results/blood-host/0.47/linkage.txt).

The [Side Trips tests](../core/side_trip_tests.blood) start from 100 tabs and exercise returning, keeping a split, replacing a pair, closing either tab and rejecting stale input. They send 36 clicks through Blood UI across three layouts, two window widths and three divider positions. The [draft tests](../core/tab_drafts_tests.blood) switch among 100 independent drafts and check private windows, selection, undo and disposal after navigation or close.

These checks were windowless. The [foreground test](../native/trip_checks.blood) is compiled but has not run. It uses [loopback pages](../tests/blood_host.py) to check a real WebKit Shift-click, a second navigation, Escape and a return to the original view with its form text and scroll position intact. WebKit gesture delivery, keyboard focus, scroll behavior and live performance remain unverified in this build.

## 0.46 verification

The [windowless tests](../core/palette_levels_tests.blood) opened the palette for each of 2, 10 and 100 synthetic tabs. Each search checked the field after every character and verified the selected ID on Return. Half of the 112 searches ran with a redraw between characters and half sent the full sequence before redrawing. A separate test sent text and key releases through the Blood UI event router and checked the requested split with tab 97.

The tests also cover action filtering, hidden actions, returning to a selected engine after a Japanese query, restoring text selection, separate undo histories, nested Escape, private search isolation and reusing the saved-page index. See the [runner results](results/blood-host/0.46/core.log) and [binary details](results/blood-host/0.46/linkage.txt).

The images above are offscreen renders with synthetic data. The full Mac event loop and WebKit were outside this run. The [0.45 typing failure](#045-verification) did not recur in the windowless tests and its cause remains unknown. A future foreground run can report the kind of mismatch without printing the field text. The [native search test](../native/search_checks.blood) now checks the action filter on a one-off search. It has not run in this build.

## 0.45 verification

[Pin a background tab](results/blood-host/0.45/pin-here.png) · [Six pins with the address editor open](results/blood-host/0.45/new-tab.png)

The windowless [sidebar tests](../core/pins_tests.blood) check clicks, hovering, drop bounds and cancellation. The [New Tab tests](../core/appearance_tests.blood) cover all six backgrounds in three layouts and the transition from Appearance to the address editor and back to the center draft. The renders use synthetic tabs without network requests. Their initials are the fallback when a site icon is unavailable.

[Default engine in light mode](results/blood-host/0.45/engine-light.png) · [One-off web search in dark mode](results/blood-host/0.45/search-dark.png)

These are Blood UI captures from a disposable renderer that checked that it had no Mac window. The dark view shows Startpage selected for a single search with Google as the default.

Both [Blood test runners](results/blood-host/0.45/core.log) passed 91 checks each. The tests cover UTF-8 escaping, rejected input, a 256-bookmark index and returning from a one-off search to local results. A query too long for any of the three engine URLs offers no choices, so Return can never skip the default because its URL was longer.

The [native test](../native/search_checks.blood) opens the Browse menu and ⌘K picker, checks Escape and changes the engine using keyboard events. It dispatches the acceptance action and inspects the resulting Apple requests for Google in the address bar and Startpage as a one-off search. It consumes these requests before loading. A real Return on a direct local URL then reaches WebKit once. These checks leave live provider results and redirects unverified.

The first full run closed during the synthetic autofill test. An isolated repeat reached the form with the test app inactive. Artery refused the request. The fixture now requests activation after the popup closes and waits for the real foreground checks before sending the shortcut. Production autofill checks are unchanged.

The isolated synthetic ZIP extension test then passed. A later suite stopped when the command field received two bytes where the synthetic input expected one. The cause is unconfirmed. We stopped foreground runs to leave the desktop free. The 0.45 preview has targeted app results and a background build. The full suite and the packaged 100-tab performance run remain outstanding.

The [profile tests](../tests/blood_profile.py) check a preference-only save, relaunch, a change in a private child, older profiles, and an unknown numeric ID with 100 restored tabs. The [host log](results/blood-host/0.45/host.log) and [linked libraries](results/blood-host/0.45/linkage.txt) cover the local development build. The app remains a locally signed alpha. See [autofill limits](#autofill-with-a-site-extension) before testing a sign-in.

## 0.44 verification

### Rapid tab changes

With a 16 ms minimum between shortcuts, the window showed conflicting page and address markers during **77 of 200 switches in 0.43 and 21 of 200 in 0.44**. The test saw 24 correct destinations before the next key in 0.43 and 26 in 0.44. Including late frames, that count rose from 197 to 200 out of 200. Six intervals in 0.44 had no captured frame. A timer can send the next key before the display shows the last selection.

With a 33 ms minimum, both builds showed conflicting markers in 9 of 200 intervals. All 200 destinations in each build matched before the next key. These tests cover one Mac and one local origin. A missing observation cannot establish whether the tab appeared.

When consecutive single-page selections are less than 22 ms apart, Artery can include a title repaint in the next switch. It updates the page, session and history immediately. If there is no more input, the window asks to redraw by 22 ms after the last switch. Title events cannot extend the deadline. The 22 ms window covers the typical fastest repeats on this test Mac and ends before the slower series. A busy event loop can still present a later frame.

[The callback queue](../native/events.blood) distinguishes titles from URL, color and capture changes. [Page updates](../native/pages.blood) check for an actual address change even when the notification only mentions the title. A mixed batch, another change that redraws the window, or the next tab selection includes any pending title. The [deadline](../core/event_wait.blood) only shortens the normal wait when there is a title to show. Artery does not wait for a page callback before accepting input.

### Measuring missed and late frames

The [frame tests](../tests/window_frames.py) used fresh copies of 0.43 (eccd8f1) and 0.44 with the same 0.44 test harness. Each row represents one launch with 100 loopback pages, 100 shortcuts, one GET per page and no reloads. Each linked file contains the measurements. The timed runs started with 0.43 at 16 ms and 0.44 at 33 ms. The repeats reversed the order. For the two runs without a timer, 0.44 ran first with no pause and 0.43 first with the pause.

**Gap** is the median interval between actual keypresses, in milliseconds. **Mismatch** counts intervals containing at least one disagreement. **Frames** counts the conflicting frames themselves. **Empty** counts intervals without a readable pair of markers. **Before next** counts destinations seen with both markers matching before the next shortcut. **Seen** includes matches recorded after subsequent shortcuts. **Match p95** is the 95th percentile in milliseconds from the requested shortcut to the first correct pair, among observed destinations. The final interval ends at the end of recording.

| Test | Build | Gap | Mismatch | Frames | Empty | Before next | Seen | Match p95 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 16 ms | [0.43](results/blood-host/0.44/rapid-old.json) | 17.72 | 34 | 37 | 0 | 13 | 98 | 27.50 |
| 16 ms | [0.44](results/blood-host/0.44/rapid-new.json) | 17.14 | 8 | 8 | 3 | 11 | 100 | 25.02 |
| 16 ms repeat | [0.43](results/blood-host/0.44/rapid2-old.json) | 17.73 | 43 | 46 | 0 | 11 | 99 | 26.78 |
| 16 ms repeat | [0.44](results/blood-host/0.44/rapid2-new.json) | 16.87 | 13 | 13 | 3 | 15 | 100 | 25.14 |
| 33 ms | [0.43](results/blood-host/0.44/regular-old.json) | 35.57 | 7 | 7 | 0 | 100 | 100 | 25.30 |
| 33 ms | [0.44](results/blood-host/0.44/regular-new.json) | 35.65 | 3 | 3 | 0 | 100 | 100 | 25.25 |
| 33 ms repeat | [0.43](results/blood-host/0.44/regular2-old.json) | 35.65 | 2 | 2 | 0 | 100 | 100 | 25.48 |
| 33 ms repeat | [0.44](results/blood-host/0.44/regular2-new.json) | 35.71 | 6 | 6 | 0 | 100 | 100 | 25.83 |
| No pause | [0.43](results/blood-host/0.44/burst-old.json) | 33.67 | 47 | 50 | 0 | 52 | 100 | 32.93 |
| No pause | [0.44](results/blood-host/0.44/burst-new.json) | 79.21 | 22 | 23 | 5 | 63 | 99 | 36.46 |
| 50 ms pause | [0.43](results/blood-host/0.44/pace-old.json) | 67.07 | 3 | 3 | 0 | 100 | 100 | 30.30 |
| 50 ms pause | [0.44](results/blood-host/0.44/pace-new.json) | 66.98 | 1 | 1 | 0 | 100 | 100 | 30.47 |

The no-pause test in 0.44 did not capture a matching frame for tab 4. It recorded page 4 with address 3, then page 5 with address 4. Both builds confirmed every draft in that test. Their median gaps differed by over 45 ms, so they do not constitute a fixed-rate comparison.

A conflicting frame belongs to the interval in which it appears. For example, if tab 2 appears with tab 1’s address just after the user requests tab 3, that conflict counts in the third interval. Eventual matches are assigned to the requested destination, once per tab. In total 0 frames were unreadable or covered. An interval with no captured frame is distinct from a captured frame in which the markers are unreadable.

The timed test posts the next key after both the timer and the preceding browser submission. It does not require a response from WebKit. The other two tests wait for two page animation callbacks, a draft and DOM check and a title update. One proceeds directly to the next key. The other adds 50 ms. As in [0.43](#043-verification), the markers measure the address model and page within one captured window. The test cannot verify cross-site address text, physical display latency, unrecorded frames or a speed ranking.

```sh
scripts/blood-host.sh --test-frames keys:100 .build/rapid.json --toolbar --interval-ms=16
scripts/blood-host.sh --test-frames keys:100 .build/regular.json --toolbar --interval-ms=33
scripts/blood-host.sh --test-frames keys:100 .build/burst.json --toolbar --burst
scripts/blood-host.sh --test-frames keys:100 .build/pace.json --toolbar
python3 tests/test_window_frames.py
```

Both [Blood runners](results/blood-host/0.44/core.log) passed 84 tests. The [host run](results/blood-host/0.44/host.log) passed 286 browser checks, including both orders for title and other metadata notifications and a real WebKit title update with the normal idle wait. WebKit logged two empty-path diagnostics on declined saves. Ten approved downloads passed without those warnings. Five [frame analysis tests](../tests/test_window_frames.py) cover mismatches, unreadable frames, interval selection and late observations. The [development binary](results/blood-host/0.44/linkage.txt) excludes the marker and observer.

## 0.43 verification

### Keeping the address and page together

In one paced run of 100 Next Tab shortcuts, **90 switches had a mismatched frame before the change and four had one afterward**. In the earlier build the address changed first 89 times. In this build the page came first on four switches. Both runs showed all 100 correct pairs within 50 ms. The 95th percentile for the first matching frame moved from 29.59 to 31.10 ms. The gain is in consistency.

Previously Artery marked every web view with the same Blood UI surface number. A change of tab often kept the same bounds, so the toolbar could present independently of the native page. [The projection](../core/desktop.blood) now picks the opposite surface number from the one in the last rendered scene when the displayed tab or split members change. This lets Blood UI synchronize the Metal and native views. Several selections can occur before a single render. The last committed scene remains the reference throughout. A title change or a focus change within the same split keeps the current surface. The app makes no extra requests to the page.

### Window measurements

The [frame test](../tests/window_frames.py) adds a numerical marker beside the address in a disposable build. It derives that marker from the URL in the browser state. A separate marker in the local document identifies the page and changes when the page receives focus again. The [observer](../tests/window_marker.m) reads both from one frame of the test app’s window. It saves numbers only. All 100 test URLs use one loopback origin with distinct paths. The toolbar marker identifies the address model drawn in the frame. The test cannot verify the actual text of an origin, cross-site transitions, unobserved frames or physical display latency.

Each row covers a new process and 100 destinations. **Paired** counts destinations seen with both markers matching before the next shortcut. **Mismatch** counts switches with at least one conflicting frame, including switches that later matched. **Address first**, **Page first** and **Other** count conflicting frames. **Covered** counts frames with the toolbar’s panel bit set. **Unknown** counts remaining frames with an unreadable marker, including when the overlay obscures it. Neither group contributes a match. **Pair** measures the 95th percentile among matching observations. **Confirm** measures all page confirmations after two animation callbacks, the draft check and the title update. Times are milliseconds.

| Run | Paired | Mismatch | Address first | Page first | Other | Covered | Unknown | Pair p95 | Confirm p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [Next Tab 0.42](results/blood-host/0.43/pace-old.json) | 100 | 90 | 89 | 1 | 0 | 0 | 0 | 29.59 | 29.34 |
| [Next Tab 0.43](results/blood-host/0.43/pace-new.json) | 100 | 4 | 0 | 4 | 0 | 0 | 0 | 31.10 | 26.01 |
| [Rapid Next Tab 0.42](results/blood-host/0.43/burst-old.json) | 52 | 53 | 22 | 15 | 18 | 0 | 0 | 30.11 | 85.60 |
| [Rapid Next Tab 0.43](results/blood-host/0.43/burst-new.json) | 54 | 45 | 0 | 33 | 14 | 0 | 0 | 37.15 | 84.60 |
| [⌘K 0.42](results/blood-host/0.43/command-old.json) | 100 | 0 | 0 | 0 | 0 | 140 | 950 | 35.80 | 110.58 |
| [⌘K 0.43](results/blood-host/0.43/command-new.json) | 100 | 0 | 0 | 0 | 0 | 124 | 971 | 61.40 | 79.67 |
| [⌘K repeat 0.42](results/blood-host/0.43/command-repeat-old.json) | 100 | 0 | 0 | 0 | 0 | 133 | 939 | 36.51 | 48.77 |
| [⌘K repeat 0.43](results/blood-host/0.43/command-repeat-new.json) | 100 | 0 | 0 | 0 | 0 | 77 | 990 | 33.89 | 140.20 |

The rapid run still showed a conflicting frame on 45 switches, down from 53. Only 54 switches showed a matched pair before the next shortcut, compared with 52 in the previous build. The rapid timing percentile covers that subset. Treat the remaining switches as unconfirmed.

The first ⌘K pair ran 0.42 first. The repeat ran 0.43 first. The first matching pair took 35.80 and 36.51 ms at p95 in 0.42, compared with 61.40 and 33.89 ms in 0.43. Two runs per build do not establish a speed improvement. Many intervening frames have unreadable markers, so matches at the destination cannot rule out a brief discrepancy while the palette is closing.

Paced switches waited 50 ms after each page confirmed. Rapid switching began the next action immediately after confirmation. The palette ran with site icons and visited the tabs in steps of 37. For raw samples, each row links to JSON. Under `windowFrames.toolbar.frames`, each triple records elapsed milliseconds, the page word and the toolbar word. The low seven bits identify a tab. Bit 7 marks a page repaint after focus or an open panel on the toolbar. Nonpositive values have no readable identity. The older first-frame metric allows up to 50 ms of overlap with the following shortcut. The paired metric never borrows that time.

One [initial control](results/blood-host/0.43/timeout.log) timed out on page 84 of the initial load. No switches were recorded. We repeated it from a new launch. The cause remains open. All completed runs kept 99 hidden views after loading, made one request per page and preserved each draft. Use these local results to compare timing and correctness. They cannot establish a ranking against other browsers.

### Reproduce

Build with Blood 0.0.24 on Apple Silicon. The control used the 0.42 source at `f608dab` with this version’s two window measurement files. Both builds used the same Mac, an M1 Pro with 32 GB of memory on macOS 27.2.1.

```sh
scripts/blood-host.sh --test-frames keys:100 .build/pace.json --toolbar
scripts/blood-host.sh --test-frames keys:100 .build/burst.json --toolbar --burst
scripts/blood-host.sh --test-frames palette-icons:100 .build/command.json --toolbar
```

The [scene tests](../core/appearance_tests.blood) check all three layouts, successive selections before rendering, title updates and split membership, order and focus. The [measurement tests](../tests/test_window_frames.py) cover both mismatch directions, unreadable samples, overlapping switches and late arrivals. The [core results](results/blood-host/0.43/core.log) show 82 tests in each runner. The [browser results](results/blood-host/0.43/host.log) cover 284 checks. WebKit logged two empty-path diagnostics when saves were declined. Ten approved downloads completed without them. [Development linkage and hash](results/blood-host/0.43/linkage.txt) apply to the normal build. The frame observer and toolbar marker stay out of that build.

## 0.42 verification

### One click on a local form

[⌘K with the site address](results/blood-host/0.42/autofill-palette.png) · [After clicking the key](results/blood-host/0.42/autofill-key.png)

These windows show Compact mode in a disposable build. We styled the local test form for these screenshots. All accounts are synthetic. The screenshot code stays out of the packaged app. The first capture exposed a stale warning after a successful retry. The fix clears that warning as soon as Artery dispatches a new request.

The [standalone Mac checks](results/blood-host/0.42/host.log) ran against a ZIP, a Mac app with a Safari web extension and an XPI. Each test used a separate sandbox, the [local form](../tests/blood_extensions.py) and an extension with two synthetic identities. After approval and a same-site reload, ⇧⌘L requested the first account, ⌘K requested the second, one click on the key button returned to the first and Browse picked the second again. The test verified the two fields after every switch. No form was submitted, no page was reloaded to fill, and the original and duplicate tabs remained untouched. [The test provider](../tests/extensions/fixture/background.js) used the active tab and sent its message only to the top frame. It had no named tabs permission.

[Blood](../native/autofill.blood) uses a ticket attached to the approved tab, document and address. It rechecks the current grant, loaded page, window focus and command owner at dispatch. The menu captures its ticket when activated. A changed document invalidated both a pending ⌘K result and a queued Browse command. These two tests advanced the same revision used for navigation. The suite also ran actual same-page reloads, a host change and a close and reopen. The browser can refuse a stale request before dispatch. It cannot withdraw an event once a provider has received it or verify how the provider handles frames or ambiguous forms.

One early test sent the shortcut while the browser was inactive and timed out with the form unchanged. The test now waits for the same foreground state required in the app and brings its own window forward after a popup. An extra repeated key-down preceded the intentional shortcut. The local form observed a single fill.

### Signed-out providers

A [separate test](../tests/blood_providers.py) used the previously pinned, unmodified packages and a blank loopback page with no sign-in fields. Only the disposable copy received the [network restrictions and popup observer](../tests/extensions/offline.blood.in). It used temporary stores, content rules and a local rejecting proxy with failover disabled. No account, unlock attempt, site credentials or form submission was involved. [Filtered results](results/blood-host/0.42/providers.log) include WebKit’s error counts and the number of requests dispatched.

| Package | Observation | Limit |
| --- | --- | --- |
| Dashlane Firefox 6.2651.2 | A native click on the sign-in button reached a visible email field in the popup. A generated control did the same. The disabled control received no click. | Ten WebKit errors. No text was entered. |
| Bitwarden Chrome 2026.11.2 | WebKit received one login command. | Background failed to load. Three errors. |
| Bitwarden Firefox 2026.11.2 | WebKit received one login command. | One error. |
| Bitwarden Safari 2026.11.1 from the Mac 2026.11.2 package | WebKit received one login command. | One error. |

Bitwarden’s command count is taken immediately after the WebKit call returns. It does not establish receipt in a running extension background script. The test did not grant additional permissions, and no vendor packages ship with Artery. The Dashlane observer only clicked a unique visible sign-in control in a signed-out popup without a visible email field or a password field. It did not activate any website controls. Use the exact package hashes in [provider_samples.py](../tests/provider_samples.py).

### Reproduce

With Blood 0.0.24, run the browser suite and then the offline checks. Omit the package arguments to run just the positive and negative controls. The Bitwarden folder must contain both original browser ZIPs.

```sh
scripts/blood-host.sh --test
scripts/blood-host.sh --test-provider /path/to/dashlane.xpi \
  --bitwarden /path/to/browser-zips \
  --safari /path/to/oss-Bitwarden-2026.11.2-universal-mac.zip
```

Both [Blood runners](results/blood-host/0.42/core.log) passed all 80 core tests without the verdict cache. The desktop interface was unchanged. All 284 browser checks passed. The [development binary](results/blood-host/0.42/linkage.txt) and the separately compiled package use the same Mac frameworks. The local WebAuthn check still reported no platform authenticator. WebKit emitted two warnings for declined downloads. All approved saves passed.

## 0.41 verification

The default still favors quick returns. Memory Saver is optional. Both modes keep documents live and respect Low Power Mode. Neither mode uses snapshots or automatically unloads tabs.

### What changed with 100 tabs

One additional [window test](results/blood-host/0.41/incomplete.log) timed out after 150 seconds on tab 41 with a visible window and an empty title. No switches had started. We preserved the failure, reran the same configuration and used only completed runs for timing. The cause remains unresolved.

These were separate launches of the [development executable](results/blood-host/0.41/linkage.txt) on an M1 Pro with 32 GB of memory, macOS 27.2.1, AC power and Low Power Mode off. The test opened the same 100 local pages in order. The first sample followed the last load. It can miss an earlier peak. The driver then waited 20 seconds before switching back to every tab and checking its draft.

| Measurement | [Default](results/blood-host/0.41/idle-faster.json) | [Memory Saver](results/blood-host/0.41/idle-saver.json) |
| --- | ---: | ---: |
| At last load | 2,390 MiB | 1,448 MiB |
| After about 3 seconds | 1,317 MiB | 1,304 MiB |
| After about 16 seconds | 1,266 MiB | 1,262 MiB |
| CPU time over about 6 seconds | 0.67 s | 0.19 s |
| Interrupt wakeups per second | 361 | 268 |
| Next Tab to page confirmation after the pause, p95 | 32.80 ms | 32.89 ms |

The estimated footprint was **942 MiB smaller** with Memory Saver at the last load. The gap was about 4 MiB after 16 seconds. Each tab loaded once and all drafts survived.

The measurements include Artery and estimated WebKit processes. Shared allocations can be counted twice. Each sample included all 100 WebContent processes. The short CPU interval starts about ten seconds after loading. It does not measure battery life. One pair of runs cannot establish a typical speed or memory cost.

### What appeared on screen

The [separate frame test](../tests/window_frames.py) used a temporary build with the same policy as the regular app. Each run visited every page once. It measured the first correct page marker and then the changed marker drawn on focus. Rapid tests issued the next shortcut after the previous document confirmed. Paced tests waited an additional 50 ms after confirmation. See the 0.40 method below for how the observer records overlapping and missing frames. Physical display latency remains unmeasured.

| Next Tab | First p95 | Updated p95 | Confirmation p95 | Updates over 50 ms |
| --- | ---: | ---: | ---: | ---: |
| [Paced, default](results/blood-host/0.41/faster-paced.json) | 29.26 ms | 29.26 ms | 29.09 ms | 0 |
| [Paced, saver](results/blood-host/0.41/saver-paced.json) | 36.86 ms | 36.86 ms | 33.62 ms | 0 |
| [Rapid, default](results/blood-host/0.41/faster-burst.json) | 31.10 ms | 78.91 ms | 84.83 ms | 53 |
| [Rapid, saver](results/blood-host/0.41/saver-burst.json) | 113.64 ms | 113.64 ms | 116.06 ms | 83 |

The observer saw an updated marker for 396 of 400 switches. During rapid switching, the first marker arrived after the next shortcut began 36 times by default and 56 times with Memory Saver. The observer missed three rapid updates in the default run and one with Memory Saver. With Memory Saver the marker column went dark before 85 rapid and 26 paced destinations. Neither default run showed that transition. The paced runs had no overlaps. Percentiles use observed markers only.

In a [separate typing test](results/blood-host/0.41/return-typing.json), Control–Tab alternated between two editors with 100 live tabs. All 100 edits arrived once in the intended drafts. Memory Saver kept at most one extra view and retained none while stepping in order through 100 different pages.

### Why there are two modes

We also [tried several policies](results/blood-host/0.41/experiments.json) on the same local workload before choosing the controls. The eight-view limit in `short` reached 153.07 ms for the first correct frame at p95 during rapid switching. Preparing the next three views in `neighbor` brought that number down to 32.10 ms among observations, but the observer missed seven pages and the updated marker took 171.24 ms at p95. A single-neighbor trial in `lean` lacked a fresh focus event on tab 2. Artery does no predictive attachment.

The `paired` and `reserve` runs skipped retention for new tabs, with respective limits of eight and the full budget on live switches. Both took about 90 ms to show the first correct frame at p95 during rapid switching. The `deferred` build kept the first eight views until a slot opened. The first version of Memory Saver used one slot on every switch, even when no tab was revisited. In the `initial-saver-burst` run the first correct frame took 130.87 ms at p95. The `return-burst` prototype kept a slot only on a return to the last live page. It measured 24.49 ms, but 68 frames overlapped the following shortcut. The variation makes one run a poor predictor of the next. We picked the return policy because it skips unnecessary view changes and still keeps one page ready when moving back and forth. The tests above use the final implementation.

### Verification and reproduction

The [core checks](results/blood-host/0.41/core.log) passed all 78 tests in both Blood runners with the verdict cache off. The desktop interface was unchanged. All 269 [browser checks](results/blood-host/0.41/host.log) passed. The [app test](../native/memory_checks.blood) used ⌘K and the Browse menu and delivered synthetic warning, normal and critical signals through the same dispatch callback as the system listener. The test touched no other app and created no real system pressure. Live behavior under pressure still needs observation. The [profile check](../tests/blood_profile.py) exercised an isolated setting change, private windows, restart and a 100-tab archive without the preference. WebKit logged two empty-path diagnostics for declined downloads. The approved saves passed.

Build with Blood 0.0.24. For each comparison run both commands with and without `--saver`, using distinct output paths. Add `--burst` for rapid switching in the frame test.

```sh
scripts/blood-host.sh --test
exe=".build/Artery Diagnostics.app/Contents/MacOS/ArteryBlood"
python3 tests/blood_host.py "$exe" keys:100 .build/idle-saver.json --settle --family --saver
scripts/blood-host.sh --test-frames keys:100 .build/frames-saver.json --saver
```

## 0.40 verification

On this Mac, Artery showed the correct page sooner when stepping through 100 local tabs. The 95th percentile for paced Next Tab dropped from **39.98 to 29.28 ms**. The corresponding time for a page update after ⌘K was **69.46 ms**. Rapid switches can still outrun page updates.

### What appeared in the window

The [optional test](../tests/window_frames.py) builds a disposable copy of the app. The [Objective-C observer](../tests/window_marker.m) selects only the test process’s [own window](https://developer.apple.com/documentation/screencapturekit/sccontentfilter/init%28desktopindependentwindow%3A%29), with child windows, audio and pointer disabled. The test decodes a colored stripe in one column of the local page. It records numbers only and saves no images. The release executable excludes the observer and ScreenCaptureKit.

Each row covers 100 different destinations in a fresh launch. **First** measures from the shortcut or Return in ⌘K to the first [window frame](https://developer.apple.com/documentation/screencapturekit/scstreamframeinfo/displaytime) with that page’s ID. **Updated** waits for the page to change its marker on focus after being hidden. **Confirmed** waits for the browser to receive a title update after checking the draft and document and waiting for two animation callbacks. These are separate milestones in the same interaction. The first frame can show older content. The test cannot establish hardware display latency, readiness of an arbitrary website or how Artery ranks against another browser.

| Action and policy | First p95 | Updated p95 | Confirmed p95 | Updates over 50 ms |
| --- | ---: | ---: | ---: | ---: |
| [Next Tab, detach](results/blood-host/0.40/pace-before.json) | 39.98 ms | 39.98 ms | 47.37 ms | 1 |
| [Next Tab, keep](results/blood-host/0.40/pace-after.json) | 29.28 ms | 29.28 ms | 30.21 ms | 0 |
| [⌘K with icons, detach](results/blood-host/0.40/cmd-before.json) | 102.05 ms | 102.05 ms | 97.20 ms | 6 |
| [⌘K with icons, keep](results/blood-host/0.40/cmd-after.json) | 38.02 ms | 69.46 ms | 79.76 ms | 6 |
| [Rapid Next Tab, detach](results/blood-host/0.40/burst-before.json) | 95.99 ms | 95.99 ms | 99.92 ms | 91 |
| [Rapid Next Tab, keep](results/blood-host/0.40/burst-after.json) | 28.12 ms | 78.66 ms | 85.04 ms | 52 |
| [Rapid Next Tab, keep again](results/blood-host/0.40/burst-repeat.json) | 29.30 ms | 80.47 ms | 85.26 ms | 52 |

The paced tests waited 50 ms **after** each confirmation to leave the page visible before the next action. ⌘K visited tabs in steps of 37. Next Tab went in order. The detached control used the same source with the recent view allowance set to zero. The other runs had 99 hidden views after loading. The paced Next Tab control saw a dark column before 23 destinations, compared with zero when retaining recent views. A column cannot tell us whether the entire window was blank. The command palette can obscure the stripe.

Rapid runs started the next switch as soon as the previous page confirmed. The first destination frame sometimes arrived after the following shortcut began, including 27 and 28 times in the two runs with retention. One intended control had actually kept all 99 views. It appears here as the repeat. We reran the control and checked the number of retained views. The observer accepts a matching ID up to 50 ms into the next action and records overlap. Every measured destination appears just once. We observed the correct and updated markers for all 700 destinations in this table. The rapid detached run had 42 overlaps and 92 destinations with a dark column first.

In an [earlier unpaced ⌘K trial](results/blood-host/0.40/exploration.json), the observer missed tabs 92 and 76 even though both pages confirmed. The file also includes initial Next Tab confirmation tests with WebKit’s [inactive scheduling policy](https://developer.apple.com/documentation/webkit/wkpreferences/inactiveschedulingpolicy-swift.property). The default took 117.74 ms at p95, throttling took 95.76 ms and disabling suspension took 100.08 ms. These separate trials varied considerably. We left WebKit’s default in place.

### Memory and idle activity

The foreground window can keep up to 128 views. It allows one twenty-fourth of physical memory up to 1,536 MiB, estimating the cost of each view at four bytes per physical pixel or 8 MiB, whichever is larger. This estimate limits the count of views. WebKit memory can exceed the allowance. Low Power Mode disables retention. Leaving the foreground, resizing or entering a split releases the extra views. Loading, failed, popup, extension and capturing pages are ineligible. Hidden pages cannot use their window attachment to request files or microphone access.

In a [separate pair of 100-tab runs](results/blood-host/0.40/footprint.json), the estimated footprint just after loading the last tab was **2,391 MiB** on 0.40 and **1,459 MiB** on 0.39. The difference fell to 11 MiB after about three seconds and 5 MiB after 16 seconds. These are samples, so the peak could be higher. After a 20-second pause the Next Tab confirmation p95 was slower on 0.40 in this pair, 33.99 ms versus 19.68 ms. The pauses give WebKit time to release surfaces. These trials had no window observer.

In [three earlier idle runs per version](results/blood-host/0.40/idle.json), median footprint at 16 seconds went from 1,261.12 MiB on 0.39 to 1,266.44 MiB on 0.40. Over roughly six seconds starting ten seconds after load, median group CPU time rose from **0.23 to 0.73 seconds** and interrupt wakeups rose from **271 to 348 per second**. WebContent accounted for most of the increase. The measurements estimate process membership, can count shared memory twice and cannot predict battery life. The earlier trial without expiration kept about 2,306 MiB at rest. The raw file labels the 0.39 runs norm-idle, idle-a1 and idle-a2, the 0.40 runs bound-idle, idle-b1 and idle-b2 and the unlimited trial hid-idle. We dropped that approach.

### Reproduce

Use Blood 0.0.24. These tests ran on AC power with Low Power Mode off on a 32 GB M1 Pro running macOS 27.2.1. Keep the test window in front. Each invocation below uses loopback pages with synthetic data. The observer runs only in the temporary frame test build.

```sh
scripts/blood-host.sh --test-frames keys:100 .build/keys.json
scripts/blood-host.sh --test-frames keys:100 .build/detached.json --detach
scripts/blood-host.sh --test-frames palette-icons:100 .build/command.json
scripts/blood-host.sh --test-frames palette-icons:100 .build/command-detached.json --detach
scripts/blood-host.sh --test-frames keys:100 .build/rapid.json --burst
scripts/blood-host.sh --test-frames keys:100 .build/rapid-detached.json --burst --detach
scripts/blood-host.sh
python3 tests/blood_host.py ".build/Artery Diagnostics.app/Contents/MacOS/ArteryBlood" keys:100 .build/rest.json --settle --family
```

The [core](results/blood-host/0.40/core.log) passed 75 tests in each runner with verdict caching disabled and the desktop interface stayed unchanged. The [browser suite](results/blood-host/0.40/host.log) passed 265 checks. The [development binary](results/blood-host/0.40/linkage.txt) links directly to WebKit. The packaged executable has a separate checksum. WebKit still logged two empty-path diagnostics on declined saves. The approved downloads passed.

## 0.39 verification

All 73 [core tests](results/blood-host/0.39/core.log) passed in each Blood runner with verdict caching disabled. The [Mac browser suite](results/blood-host/0.39/host.log) passed 263 checks. The exported desktop interface stayed unchanged. The [development executable](results/blood-host/0.39/linkage.txt) links directly to WebKit. The packaged executable has a separate checksum.

The [local file test](../tests/blood_files.py) first occupied two successive names. Saving the third used the original WebKit response. In a second test, another file took the chosen name while the server was sending bytes. Cancelling Save As kept the completed download available. Trying an occupied name and then saving under a free name preserved both existing files. The test checked request counts, exact bytes, quarantine metadata on all five saved files, cleanup of temporary directories and absence of test paths in the profile.

The [native dialog run](results/blood-host/0.39/sheets.log) opened and cancelled Open, Save and Save As on macOS. The test supplied successful selections inside an isolated app container. Successful interactive saves to other locations and external disks remain unverified.

The first archive run stopped before the media tests when macOS reused a port whose test container still existed. The [shared test server](../tests/fixture_server.py) now reserves a fresh port and checks the container again before use. Two [test runner checks](../tests/test_fixture_server.py) cover old profiles, dangling links and exhaustion of all 32 attempts. These run separately from the 263 browser checks.

### Download progress

With the 0.38 file test held constant, [supplying the private staging URL for progress](results/blood-host/0.39/progress.json) reduced empty-path sandbox diagnostics from ten to two. The remaining two followed declined destinations. The expanded 0.39 test saw no such diagnostics on ten approved transfers. Cancelling the first sheet and switching away from a pending replacement still each produced one diagnostic. The test rejects these warnings at other steps. The app’s entitlements are unchanged.

The [download delegate](../native/file_delegates.blood) uses the [placeholder policy callback](https://developer.apple.com/documentation/webkit/wkdownloaddelegate/download%28_%3Adecideplaceholderpolicy%3A%29) to disable placeholders and associate progress with the approved temporary file. A declined [destination](https://developer.apple.com/documentation/webkit/wkdownloaddelegate/download%28_%3Adecidedestinationusing%3Asuggestedfilename%3Acompletionhandler%3A%29) still returns `nil`. Upstream WebKit handles the progress URL separately in [WKDownload.mm](https://github.com/WebKit/WebKit/blob/main/Source/WebKit/UIProcess/API/Cocoa/WKDownload.mm) and [DownloadProxy.cpp](https://github.com/WebKit/WebKit/blob/main/Source/WebKit/UIProcess/Downloads/DownloadProxy.cpp). This is a possible explanation for the remaining diagnostics on the installed version.

## 0.38 verification

All 71 [core tests](results/blood-host/0.38/core.log) passed in both Blood runners with verdict caching disabled. The exported desktop interface stayed unchanged. The [Mac browser suite](results/blood-host/0.38/host.log) passed 257 checks. WebKit logged ten empty-path sandbox warnings during the download tests. File contents, quarantine and cleanup passed. The [development executable](results/blood-host/0.38/linkage.txt) links to WebKit directly. The packaged executable has a separate checksum.

### Go to Tab

The [keyboard test](../native/sweep_checks.blood) starts with two live editors and 98 parked addresses. After testing relative steps it opens one new tab. In a single batch it posts ⌘8, Next Tab, ⌘9, Next Tab and a letter. The second jump resets the destination, so the final step wraps from the last position to the first. The first editor receives the letter. The local server receives no requests for the skipped addresses. Two different editors are pinned during this test, so the server sees two icon requests.

The test also selects a tab through Browse, types in the last tab’s address field, changes the pin order and jumps from ⌘K straight into an editor. If the tab at a numbered destination changes before dispatch, the [input handler](../native/input.blood) rejects the jump and its accompanying text. The following keystroke still works.

The [100-tab editing test](results/blood-host/0.38/numbered.json) used a development build with 100 local pages, each loaded once with its own icon and draft. It cycled through ⌘1 to ⌘9 until it had posted 100 shortcuts. These keys reach nine distinct editors, positions 1 through 8 and 100. Each shortcut and its edit arrived together. The page checked focus, trusted input and the accumulated draft. The test also checked that the other 91 titles stayed unchanged. Times in milliseconds start just before the synthetic shortcut.

| Observation | Median | 95th percentile | Slowest |
| --- | ---: | ---: | ---: |
| Browser selection | 2.80 | 4.37 | 5.33 |
| First character | 10 | 14 | 19 |
| Last character | 12 | 17 | 22 |
| Page title confirming the edit | 14.94 | 21.95 | 173.54 |

Three title confirmations took over 50 ms. First and last character times use page timestamps with millisecond precision. Confirmation includes delivery of the title to Artery. These measurements come from one launch on an M1 Pro with macOS 27.2.1. They cannot establish physical key latency, visible paint time or speed on live sites.

### Delay after loading a large session

Two separate runs used the packaged 0.37.0 app to investigate the timing of Next Tab across 100 freshly loaded pages. Both kept the draft and two animation callback checks. Only the loopback pages were changed.

In the [first run](results/blood-host/0.38/tasks.json), the visible window’s focus handler scheduled a microtask and a zero-delay timer. Each recorded the elapsed milliseconds since focus using `Date.now()`. The microtask ran within 1 ms each time. The timer and visibility event arrived within 1 ms of one another on all 100 switches. Timer delay from focus reached 69 ms at p95. The title confirmation reached 85.32 ms at p95.

In the [second run](results/blood-host/0.38/interval.json), each document instead started an empty 100 ms interval at load. Title confirmation reached 166.81 ms at p95. Both runs still had a 3 ms p95 for focus. The results show a gap between focus and queued page work. They do not establish a specific cause. Artery leaves inactive scheduling unchanged and adds no timers to sites. The 50 ms page confirmation target remains open.

## 0.37 verification

### Getting to a saved login

The [core checks](results/blood-host/0.37/core.log) include a tab called “Passwords”, a second tab called “Open Passwords”, an approved extension, private mode, tab-only search and a typed address. All 69 tests ran with caching disabled on each Blood runner. The desktop interface stayed unchanged.

The [browser checks](results/blood-host/0.37/host.log) exercised ⌥⌘P on a web page, ⌘K and the Browse menu. All three paths resolved the installed system Passwords bundle. The test stopped before [NSWorkspace](https://developer.apple.com/documentation/appkit/nsworkspace/open%28_%3A%29) opened it. Passing in a URL or tab ID did nothing. The original page stayed selected. Test launch, unlock, focus on return, keyboard layouts and assistive technology separately on a test account.

A second, disposable build directed the same launch call to a sandboxed Blood test receiver. An early attempt using an external development folder did not resolve the test bundle. Embedding the receiver in the test copy let the call through. The receiver created its marker only when launched with no command-line arguments. The shipping path and bundle identifier stayed fixed. Neither test opened Apple Passwords or attempted a vault operation.

The suite passed 247 browser checks. WebKit emitted ten empty-path sandbox diagnostics during downloads. Contents, quarantine metadata and cleanup passed.

### Signed-out provider checks

The [permission check](results/blood-host/0.37/manifests.log) used a separately signed copy of the release app. It reached review with three Bitwarden packages and the Firefox packages for Proton Pass, [Dashlane](https://addons.mozilla.org/en-US/firefox/addon/dashlane/versions/) and [1Password](https://addons.mozilla.org/en-US/firefox/addon/1password-x-password-manager/versions/). It canceled before any of their scripts ran.

A [separate desktop comparison](results/blood-host/0.37/startup.json) detected sign-in controls in Dashlane. 1Password did not declare a popup and none appeared. Both produced WebKit errors. The following [Blood results](results/blood-host/0.37/controls.log) used a separate offline test build on this Mac.

| Popup | After ⌘K → password manager | After dismissal and ⇧⌘E | WebKit errors |
| --- | --- | --- | ---: |
| Disabled button and hidden email field | Neither counted | Neither counted | 0 |
| Enabled control and hidden email field | Button detected | Button detected | 0 |
| Dashlane Firefox 6.2651.2 | Button detected | Button detected | 10 |

In 0.37, the [observer](../tests/extensions/offline.blood.in) checked the extension’s own popup after 1.8 seconds. It looked for a visible, enabled control with a sign-in label and a hit target at its center. It never clicked the provider or read input values. The two openings shared the same document. Closing the extension tab removed its grant. Nine named permissions were withheld. The diagnostic categories report matching words, which may overlap. They do not establish the cause of the errors.

The [driver](../tests/blood_providers.py) instruments a temporary source tree, signs each test copy with a separate sandbox identifier and uses an empty loopback page. WebKit content rules restrict HTTP and WebSocket requests. Both stores have a loopback CONNECT proxy with [failover disabled](https://developer.apple.com/documentation/network/proxyconfiguration/allowfailover). The listener rejects connections without forwarding. Each test control triggered two refusals, one per opening. This checks a particular network path. Other transports remain unaudited.

The current probe described in the 0.42 verification section also clicks the sign-in control in the isolated test. To run it, provide the [exact local XPI files](../tests/provider_samples.py). Omit the Dashlane path on the last line to run just the controls. The script discards the instrumented app. It leaves the standard build unchanged.

```sh
scripts/blood-host.sh --test
python3 tests/blood_extensions.py ".build/Artery Diagnostics.app" --dashlane /path/to/dashlane.xpi --1password /path/to/1password.xpi
scripts/blood-host.sh --test-provider /path/to/dashlane.xpi
```

No account sign-in, password saving, autofill, MFA or passkey flow has been verified with a real provider. See [development binary details](results/blood-host/0.37/linkage.txt) and the separate packaged checksums.

## 0.36 verification

### Rapid navigation across parked tabs

The [keyboard test](../native/sweep_checks.blood) starts on tab 2 with two live editors, a pin and 98 tabs with saved addresses in the window model. It posts 43 Next Tab presses, ⌘K and the letters “am” in one batch. With the [previous keyboard path](results/blood-host/0.36/baseline.log), Artery stopped at tab 3 and the palette never opened. The [updated browser](results/blood-host/0.36/host.log) reached tab 45. It showed the query while the server was still delaying the page response. The timer starts before the first simulated key and stops when Blood sees the query in its search field. There is no intentional delay to collect shortcuts.

The test then moved 48 steps back and four forward, wrapped to the pinned editor and inserted a trusted keystroke. Control–Tab returned to tab 45. More checks separated two runs with typed letters, reversed direction, followed 99 steps with ⌘L and opened New Tab from the address editor. The [loopback server](../tests/blood_host.py) saw exactly three page requests and the pin’s icon request. No skipped page was requested. This exercises the same saved tab model used on relaunch in an isolated window. The profile suite separately verifies loading one page from a 100-tab archive. Physical key repeat, other keyboard layouts and input methods still need testing.

The [238 browser checks](results/blood-host/0.36/host.log) include cancellation after a page change or close. The [67 core tests](results/blood-host/0.36/core.log) passed with verdict caching disabled in both Blood runners. The desktop interface stayed unchanged. WebKit emitted ten empty-path sandbox diagnostics during download checks. Contents, quarantine and cleanup passed. See the [local development executable](results/blood-host/0.36/linkage.txt) and the packaged checksums for the two builds.

### Shuffling 100 live tabs

The [driver](../tests/blood_host.py) accepts a seed after `--shuffle` for direct selection, palette selection and palette typing. It sends the complete order to the [Blood test](../native/shortcut_checks.blood), which rejects missing IDs, duplicate IDs and a first choice that is already active. Python verifies the exact visit order. Each run records the time since the server received each page request and since it received the last one. These ages use the local wall clock. Total time uses a monotonic clock.

These four diagnostic runs used the 0.35 keyboard path with the new measurement code, before changing navigation. Every tab was already live. Each visit checked that the draft and document survived, waited for two animation callbacks and observed the page title. ⌘K runs include site icons and start the selection clock at Return. The numbers describe individual launches and do not measure display hardware.

| Path and seed | Focus p95 (ms) | Visibility event p95 (ms) | Page confirmation p95 (ms) | Over 50 ms |
| --- | ---: | ---: | ---: | ---: |
| [Direct 36](results/blood-host/0.36/order-a.json) | 2 | 141 | 166.29 | 14/100 |
| [⌘K 36](results/blood-host/0.36/cmd-a.json) | 3 | 137 | 151.55 | 12/100 |
| [Direct 98](results/blood-host/0.36/order-b.json) | 2 | 151 | 165.51 | 15/100 |
| [⌘K 98](results/blood-host/0.36/cmd-b.json) | 3 | 54 | 66.09 | 7/100 |

The previous measurements suggested checking requests aged 5 to 11 seconds. This time 38 of 193 switches in that interval exceeded 50 ms, compared with 10 of 207 outside it. Request age, time since launch and order can still vary together. These observations do not establish a cause.

A separate test page requested one more animation callback from its focus handler. It measured that callback and the last time the document became hidden in place of the two frame intervals. At p95 the callback arrived at [130 ms in direct selection](results/blood-host/0.36/frame1.json) and [74 ms with Next Tab](results/blood-host/0.36/frame3.json), close to the visibility event in each run. The additional callback had no recorded time for tab 100 in two ⌘K attempts, including a repeat with a different focus guard. Those attempts failed the measurement check. The standard measurements above use the original page. Upstream WebKit [queues the visibility event](https://github.com/WebKit/WebKit/blob/main/Source/WebCore/dom/Document.cpp) separately from [focus updates](https://github.com/WebKit/WebKit/blob/main/Source/WebCore/page/Page.cpp). The 50 ms goal across individual live tabs is still open.

## 0.35 verification

The [browser suite](results/blood-host/0.35/host.log) ran 231 checks. The [local extension](../tests/extensions/fixture/popup.js) ran from a ZIP, an XPI and a Mac app containing a Safari web extension. Each run checked both synthetic accounts on the page and in WebKit’s [action popup](https://developer.apple.com/documentation/webkit/wkwebextension/action/popupwebview). The popup sends the selected test account ID and fixture URL to the approved top frame. The [test script](../tests/extensions/fixture/fixture.js) fills the controlled form there. The form intercepts submission and resets between choices. The server received no form data.

The [Blood test](../native/extension_checks.blood) opens ⌘K in a clean duplicate, searches for **password manager**, and advances the original document’s revision before Return. The search result is rejected. A fresh search returns to the original tab, opens the extension and completes the chosen synthetic account with one click inside the popup. The original page has one committed load. The duplicate remains untouched.

The same test advances the document revision while a popup is visible and while its action is pending. Both are canceled. With the presentation delegate disconnected, Artery releases a stalled action after three seconds. Keyboard retry opens a working popup. The revision changes in these checks are simulated. The suite also exercises an actual same-site reload, navigation to a different host and closing the tab. It supplies the selected package directly. Interactive file selection, assistive technology, real sign-in and passkeys remain unverified.

The [permission checks](results/blood-host/0.35/manifests.log) canceled three Bitwarden packages and [Proton Pass for Firefox 1.46.0](https://addons.mozilla.org/en-US/firefox/addon/proton-pass/versions/) before any provider code ran in Blood. A [separate offline startup test](results/blood-host/0.35/proton-startup.json) in the full repository’s Swift test host found text and controls in the Proton Pass popup. It detected no sign-in option in any of four configurations. The generated control showed a sign-in button. Neither the packages nor additional test permissions ship with the app.

To repeat just the XPI permission check, supply the original local file. The [helper](../tests/provider_samples.py) checks the expected SHA-256 digest.

```sh
python3 tests/blood_extensions.py ".build/Artery Diagnostics.app" --proton "/path/to/proton_pass-1.46.0.xpi"
```

The [66 core tests](results/blood-host/0.35/core.log) passed separately with the default and native runners and verdict caching disabled. The desktop interface stayed unchanged. WebKit emitted ten empty-path sandbox diagnostics during the download tests. File contents, quarantine and cleanup checks passed. The [linkage record](results/blood-host/0.35/linkage.txt) describes the development build. The distribution includes its own SHA256SUMS.

## 0.34 verification

Quiet windows wait for an AppKit event for up to one second. The previous limit was 150 ms. Keyboard input, menu actions and WebKit changes can wake Artery earlier. Each window shortens the shared wait for pending work. The [deadline calculation](../core/event_wait.blood) accounts for notice expiry and the profile’s 400 ms save timer. A loading page, an animation or an active bookmark worker limits the wait to 16 ms. Transfers, permission prompts and several other tasks keep their shorter checks.

The [wake test](../native/wake_checks.blood) runs the ordinary event loop. A delayed change to the page title wakes the browser, a synthetic ⌘K arrives through an AppKit timer and a 275 ms notice expires without more input. The [201 browser checks](results/blood-host/0.34/host.log) also exercise regular-window autosave and a second, private window with production waits. Some other scripted fixtures advance every 6 ms. [64 core tests](results/blood-host/0.34/core.log) passed with verdict caching disabled on the default and native runners. The exported desktop interface stayed unchanged. WebKit emitted ten empty-path sandbox diagnostics during download tests. File contents, quarantine and cleanup checks passed. See [development build details](results/blood-host/0.34/linkage.txt).

### Typing during a switch

One of 15 repeated runs caught a character reaching the right editor while its document still reported that it lacked focus. The [input monitor](../native/input.blood) now asks WebKit for `document.hasFocus()` in an isolated world if a key-down is waiting when the tab changes. The script receives no typed characters. AppKit delivers the original keystrokes after confirmation. Switching without typing skips this query.

The [extended test](../native/quick_checks.blood) switches between two editors 40 times, with each shortcut and character posted together. It checks the exact draft, focus count, focused field and trusted input. The first build with the focus check completed all 15 runs, including 600 alternating edits. The [cancellation test](../native/handoff_checks.blood) in the final suite advances the document revision during a pending check. The held key is discarded and the next fresh key reaches the editor.

### Idle cost with 100 live pages

In two pairs of runs, Artery’s average interrupt wakeup rate fell from **69.61 to 10.72 per second**. Including WebKit, the estimated rate fell from **322.23 to 269.64 per second**. That is a reduction of about 85% for the host and 16% for the process group. The group’s estimated footprint stayed near 1.23 GiB. The tests ran on AC power and did not measure battery life.

| Build in run order | Sample (s) | Host wakeups/s | Web content wakeups/s | Group wakeups/s | Group MiB | Return p95 (ms) | Slowest (ms) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [0.33 A](results/blood-host/0.34/prior-a.json) | 6.01 | 70.39 | 250.60 | 322.99 | 1261.5 | 30.55 | 38.71 |
| [0.34 A](results/blood-host/0.34/current-a.json) | 5.76 | 11.29 | 257.18 | 269.69 | 1261.0 | 27.10 | 33.35 |
| [0.34 B](results/blood-host/0.34/current-b.json) | 6.01 | 10.16 | 257.27 | 269.60 | 1262.6 | 32.51 | 40.47 |
| [0.33 B](results/blood-host/0.34/prior-b.json) | 6.00 | 68.83 | 251.49 | 321.48 | 1262.6 | 30.29 | 32.36 |

Each launch loaded 100 separate loopback pages in a temporary window, paused for 20 seconds, then visited every page using Next Tab. All 400 visits preserved the draft and document marker with one request per page. Return time runs from a synthetic shortcut through two page animation callbacks and delivery of the updated title. Measuring the physical display requires separate instrumentation.

The [driver](../tests/blood_host.py) samples at roughly 10 and 16 seconds into the pause. The [process counter](../tests/family.py) measures the host directly and estimates WebKit membership by excluding helpers present before launch or still running two seconds after exit. Each interval included 100 web content processes, one GPU process and one networking process. An unrelated short-lived helper could affect the estimate. The sum of per-process memory footprints can count shared allocations more than once. Rates use the observed sample duration. Each launch has equal weight in the comparison.

The test Mac was an M1 Pro with 32 GB, macOS 27.2.1 and Low Power Mode off. The previous binary was the packaged 0.33.0 app at ba68c3d. The 0.34 measurements used a release-mode build with the new wait policy before the additional typing check. No text was queued during the switches in this comparison. Use the same 0.34 driver against both. Run `keys:100` with `--settle --family` as shown above. Omit both flags to measure immediate returns.

### Where the delay remains

Immediately after loading 100 pages, the [0.33 packaged run](results/blood-host/0.34/fresh-prior.json) reached focus within 3 ms at p95. The visibility callback took 102 ms at p95 and page confirmation took 116.17 ms. Upstream WebKit [updates focus as part of an activity change](https://github.com/WebKit/WebKit/blob/main/Source/WebCore/page/Page.cpp) and [queues the visibility event](https://github.com/WebKit/WebKit/blob/main/Source/WebCore/dom/Document.cpp). These are separate observations. The timings do not identify the cause of the delay on this Mac.

Three exploratory changes each left immediate page confirmation above 95 ms at p95. [Attaching the incoming page first](results/blood-host/0.34/attach-first.json), [forcing display](results/blood-host/0.34/redraw.json) and [polling every 8 ms](results/blood-host/0.34/short-wait.json) were each tried in a separate build. None shipped. Single runs cannot rank these approaches. The 50 ms target remains open for freshly loaded pages, and the idle comparison needs repetition with active sites, calls and media.

## 0.33 verification

The [browser suite](results/blood-host/0.33/host.log) includes 196 checks. It runs the same local sign-in form twice, once with a ZIP and once with a Mac app. Both synthetic accounts submitted with a single WebKit click each. The Mac app includes a second, native plug-in. Only the web extension’s Resources directory reached review. The [fixture driver](../tests/blood_extensions.py) supplies the selection in place of the system picker, checks the original files after the run and looks for leftover temporary packages. Interactive selection outside the sandbox still needs testing.

The [Blood checks](../native/extension_checks.blood) reject six invalid app layouts before review. They cover a missing web extension, two matches, a symbolic link, malformed plug-in metadata, a missing manifest and folders beyond the depth limit. Canceling the approval, switching away and reloading during review left the original form untouched. Duplicating the tab, changing hosts or reopening a closed tab left the destination without a grant.

[Bitwarden manifest review](results/blood-host/0.33/manifests.log) reached Cancel with the Chrome and Firefox ZIPs and the Safari resources in the Mac app layout. The [sample reader](../tests/provider_samples.py) checks the original SHA-256 digests. The Safari sample uses two plug-in metadata files and 203 web assets from [desktop-v2026.11.2](https://github.com/bitwarden/clients/releases/tag/desktop-v2026.11.2). The web assets total 89,251,344 bytes. Its extension version is 2026.11.1. No third-party extension ran in the Blood review test. No vendor software ships in these archives.

A [separate offline startup run](results/blood-host/0.33/safari-startup.json) used the Swift test target from the full repository and a ZIP of the same Safari web resources. The control rendered a button after a rejected network request. The Safari extension background loaded but its popup showed no sign-in controls. The fourth configuration, with navigation events enabled in the test target, timed out. No account, vault or passkey was used. The experiments did not change the Blood app’s permission grants.

To run the manifest review after building, supply the two original [browser ZIPs](https://github.com/bitwarden/clients/releases/tag/browser-v2026.11.2) in the first directory and the separate desktop ZIP as the last argument.

```sh
python3 tests/blood_extensions.py ".build/Artery Diagnostics.app" "/path/to/browser-zips" --safari "/path/to/oss-Bitwarden-2026.11.2-universal-mac.zip"
```

[Core tests](results/blood-host/0.33/core.log) cover the new ⌘K aliases and their availability by host. Both runners passed 63 checks with verdict caching off. The desktop interface stayed unchanged. WebKit again emitted ten empty-path sandbox diagnostics in the download tests. File, quarantine and cleanup checks passed. [Binary details](results/blood-host/0.33/linkage.txt) describe the development build. Use the bundled SHA256SUMS for the packaged executable and archives.

## 0.32 verification

The [183 browser checks](results/blood-host/0.32/host.log) cover Control–Tab from a web page, New Tab and ⌘K. The [shortcut test](../native/quick_checks.blood) pins a tab, closes the most recent destination and checks both the selected tab and the text in each editor. During development one key reached the right field before its document reported focus. The switch now gives WebKit one nonblocking turn to process focus while Artery holds the original events. It rechecks the window, responder and document before delivery. The test page checks focus at input time. A pointer press cancels the pending batch.

The [default and native Blood runs](results/blood-host/0.32/core.log) passed all 62 core tests with the verdict cache disabled. A separate VM-only attempt ran 43 and refused the 19 requiring native host effects. The exported desktop interface stayed unchanged. See the [Apple Silicon binary details](results/blood-host/0.32/linkage.txt). The download checks still reported ten empty-path WebKit sandbox diagnostics. File contents, quarantine and cleanup passed. Real provider sign-in, passkeys and device capture remain unverified.

### Returning to work with 100 tabs

The M1 Pro test Mac had 32 GB of memory and macOS 27.2.1. It ran on AC power with Low Power Mode off. Each row comes from a fresh launch with 100 live local pages. The test checks every requested page URL on the server and requires just one request per page. Control–Tab establishes a working pair by visiting tab 50 after loading tab 100. It then switches 100 times between 100 and 50. Next Tab visits every page in order. ⌘K visits every page in steps of 37, wrapping around the window. Only Next Tab omits site icons in these runs.

All times are milliseconds from the shortcut or from Return in ⌘K. Selection ends when the app chooses the tab. The event column measures the page’s focus event in frame tests and the first input in typing tests. Confirmation includes two animation callbacks and a draft check for frames, or a complete trusted edit at the intended cursor for typing. Both wait for the updated page title to reach Artery.

| Test | Selection p95 | Event p95 | Confirmation median | Confirmation p95 | Worst | Over 50 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Control–Tab, frames](results/blood-host/0.32/last.json) | 1.13 | 1 | 15.84 | 17.51 | 32.83 | 0 |
| [Control–Tab, typing](results/blood-host/0.32/last-typing.json) | 4.40 | 12 | 15.69 | 20.14 | 28.56 | 0 |
| [Next Tab, frames](results/blood-host/0.32/keys.json) | 1.14 | 3 | 82.28 | 115.37 | 151.79 | 86 |
| [Next Tab, typing](results/blood-host/0.32/typing.json) | 1.63 | 12 | 82.45 | 103.43 | 153.29 | 87 |
| [⌘K, frames](results/blood-host/0.32/palette-icons.json) | 1.42 | 3 | 15.59 | 175.72 | 216.59 | 13 |
| [⌘K, typing](results/blood-host/0.32/palette-typing.json) | 1.27 | 13 | 14.23 | 48.72 | 76.24 | 5 |

One [⌘K opening](results/blood-host/0.32/palette-typing.json) took 507.65 ms on switch 84 while leaving tab 35. It is included in the raw data. The confirmation column starts at Return and excludes opening and filtering. The rare pause seen before 0.31 can still happen. This run did not include a Metal trace, so it cannot identify the cause.

The first visit to every document and repeated visits to a working pair are separate workloads. The 50 ms goal applies to both. Add `--settle` after the output path to run the same route after at least 20 seconds of idle time. The optional wait uses the normal browser event loop and is excluded from the switch timing. Page event times use millisecond wall timestamps checked against the host’s monotonic intervals. The [driver](../tests/blood_host.py) posts synthetic AppKit keys. These measurements exclude physical keyboard latency, display scanout, long-running sites and public network requests.

## 0.31 verification

The [171 browser checks](results/blood-host/0.31/host.log) include typing immediately after ⌘K in New Tab, returning to the unfinished address with Escape, and finding an imported folder from both a web page and New Tab. Both Blood engines passed [61 core tests](results/blood-host/0.31/core.log). The tests compare ranked results with a fresh search before and after replacing saved pages, even when the number of bookmarks stays the same. The shared desktop interface is unchanged. See the [development build identifiers](results/blood-host/0.31/linkage.txt).

### Opening ⌘K with 10,000 bookmarks

Immediately after importing a full library, the test searched for the last admitted bookmark by typing its folder name, “orchard”. Each launch ran 21 searches from a restored web page, then 21 from New Tab. Escape dismissed each search. The window had to be key and its focus had to match the starting point. Each search checked the leading result’s type and full URL. All 252 searches across both builds returned the expected bookmark.

Times in milliseconds include processing the synthetic key and completing the browser render pass. For each build, the three launches used fresh, separately signed test containers. The baseline is the 0.30.0 source at 0a04f15 with the same focused keyboard test. The build order was 0.30, 0.31, 0.31, 0.30, 0.31, 0.30. The [samples](results/blood-host/0.31/library.json) are grouped by version and launch. Each triple gives the zero-based search number, character number (zero means opening) and nanoseconds.

| Action | Samples per build | 0.30 median | 0.30 p95 | 0.31 median | 0.31 p95 |
| --- | ---: | ---: | ---: | ---: | ---: |
| First opening after import | 3 | 18.17 | 18.90 | 17.01 | 17.02 |
| Reopen from web page | 60 | 8.41 | 9.00 | 8.43 | 8.72 |
| Open from New Tab | 63 | 29.87 | 33.94 | 8.50 | 10.05 |
| First query character | 126 | 6.16 | 8.85 | 8.25 | 13.76 |
| All query characters | 882 | 8.31 | 12.04 | 8.31 | 9.55 |
| Reopen through first key on page | 60 | 16.64 | 17.29 | 16.66 | 17.65 |
| Open through first key on New Tab | 63 | 30.64 | 35.47 | 16.72 | 23.99 |

The last two rows sum each opening with its own first query character. The first character measured alone got slower. From New Tab the median for both steps together fell from 30.64 to 16.72 ms. From a web page it stayed near 16.6 ms. Further work should track both the initial keystroke and the whole sequence.

The New Tab field now uses the same installed navigation shortcuts as a web page. Artery also moves prepared bookmark rows between searches and ranks once per opening. These measurements cover the combined changes. The first-open samples are too few for a general latency claim.

### Tracking long pauses

Two of 1,100 openings in an instrumented 0.30.0 build took about half a second. The [slow frame trace](results/blood-host/0.31/slow-open.log) places one pause in a synchronous Core Animation flush. The host timestamps are cumulative nanoseconds. The Metal trace reports microseconds for each phase in a 20-frame group. The longest flush took 501,179 microseconds.

Artery groups the first covered frame in a Core Animation transaction. This keeps the system from having to flush partway through that update. See [Apple’s transaction documentation](https://developer.apple.com/documentation/quartzcore/catransaction/flush%28%29). Across [14 completed diagnostic runs](results/blood-host/0.31/opening-traces.json) with this change, 1,400 openings had a 5.10 ms p95 and a 22.07 ms maximum. The before and after runs both had an 8.55 ms p95 for subsequent query keys. Four baseline runs and all grouped runs used the additional Metal trace. One further grouped run stalled at the 28th switch while a separate test app opened. That incomplete run is excluded. Three subsequent isolated runs passed. A rare pause can still recur. Hardware checks of the displayed transition and real input methods remain open.

### Switching among 100 live tabs

On a 32 GB M1 Pro with macOS 27.2.1 on AC power, the [palette frame test](results/blood-host/0.31/palette-icons-100.json) opened ⌘K in 9.86 ms at p95. Return through page confirmation took 82.74 ms at p95. This still misses the 50 ms goal. In the [palette typing test](results/blood-host/0.31/palette-typing-100.json) the first character reached the editor in an estimated 12.00 ms at p95. All drafts and icons survived. The same build passed the sequential [Next Tab frame](results/blood-host/0.31/keys-100.json) and [typing](results/blood-host/0.31/typing-100.json) tests. Page confirmation includes two animation callbacks, a draft check and an updated title. The tests use synthetic events and local pages. They exclude physical keyboard latency and display scanout.

The download checks passed with ten empty-path sandbox diagnostics. Real sign-in providers, passkeys and hardware calls still need verification.

## 0.30 verification

The [168 browser checks](results/blood-host/0.30/host.log) include the case where Return and the next letter arrive together. They cover a changed document, selection mismatch, dismissal and commands that must never receive those letters. Both Blood engines passed [59 core tests](results/blood-host/0.30/core.log). The shared desktop interface stayed unchanged. See the [development build identifiers](results/blood-host/0.30/linkage.txt).

### Typing in 100 live tabs

The two ⌘K runs each switched among 100 different pages in the same order, stepping by 37 and wrapping around. The Next Tab runs visited them in sequence. In the editor runs, the fixture posted a distinct three to five character marker with each switch. Every input event came from WebKit with the document focused and every field ended with the exact expected text. In the frame runs, each draft and its page marker survived. Each page loaded once. The [⌘K editor run](results/blood-host/0.30/palette-typing-100.log) and [⌘K frame run](results/blood-host/0.30/palette-icons-100.log) also checked all 100 site icons.

The table shows p95 in milliseconds on a 32 GB M1 Pro on AC power. Each column links to one run. All times after the first two rows start with Return or the Next Tab shortcut. Each ⌘K column includes 100 openings and 992 individual query keystrokes.

| Event | [⌘K frames](results/blood-host/0.30/palette-icons-100.json) | [⌘K typing](results/blood-host/0.30/palette-typing-100.json) | [Next frames](results/blood-host/0.30/keys-100.json) | [Next typing](results/blood-host/0.30/typing-100.json) |
| --- | ---: | ---: | ---: | ---: |
| Open ⌘K | 7.58 | 4.96 | — | — |
| Filter one character | 8.84 | 8.63 | — | — |
| Select tab | 1.52 | 1.21 | 1.17 | 2.41 |
| Complete browser render pass | 9.81 | 9.93 | 2.72 | 7.74 |
| Window focus event | 3.00 | — | 3.00 | — |
| First character | — | 12.00 | — | 8.00 |
| Last character | — | 15.00 | — | 14.00 |
| Visibility event | 74.00 | — | 72.00 | — |
| First animation callback | 74.00 | — | 73.00 | — |
| Second animation callback | 96.00 | — | 93.00 | — |
| Confirm draft and both callbacks | 100.23 | — | 96.49 | — |
| Confirm complete edit | — | 96.39 | — | 114.89 |

The 50 ms page confirmation target remains open. The ⌘K frame run reached the focus event in 3.00 ms at p95. The visibility event took 74.00 ms at p95. The full measurement includes two animation callbacks, a draft check and receipt of the updated title. The typing run also measures edits directly because title delivery can lag input.

One opening in the ⌘K typing run took 505.04 ms on switch 31. It is included in the data. No other opening in these two runs exceeded 40 ms. Its cause remains unknown.

Artery measures command, render and confirmation times with a monotonic clock. Page event estimates use millisecond wall timestamps checked against those intervals. The columns describe separate runs and their percentiles cannot be added. These are local pages with synthetic AppKit events. Physical input, display scanout, demanding sites, battery use and performance relative to other browsers remain unmeasured here.

The download checks still emitted ten empty-path sandbox diagnostics from WebKit. The byte, quarantine and cleanup checks passed. Real sign-in providers, passkeys and hardware calls remain unverified.

## 0.29 verification

The [161 browser checks](results/blood-host/0.29/host.log) include [14 simulated media checks](results/blood-host/0.29/capture.log). The [media tests](../native/capture_checks.blood) exercise stale approvals, tab and window isolation, Escape and Return, focus loss, timeouts and stopping background devices through ⌘K. We captured the Blood interface at 720 × 440 points in a separate test build. Both Blood engines passed the [59 core tests](results/blood-host/0.29/core.log), including the labels for calls to the same site. The desktop interface is unchanged. See the [development build identifiers](results/blood-host/0.29/linkage.txt).

WebKit emitted ten empty-path sandbox diagnostics during download testing. File contents and cleanup checks passed. The localhost sign-in probe still reported no platform authenticator and no conditional mediation. It made no credential request.

On a 32 GB M1 Pro on AC power, the [100-tab command run](results/blood-host/0.29/palette-icons-100.json) opened ⌘K in 9.32 ms at p95. Return to page confirmation reached 148.68 ms at p95, above the 50 ms target. The [command checks](results/blood-host/0.29/palette-icons-100.log) verified live drafts and icon requests. In a separate [typing run](results/blood-host/0.29/typing-100.json), every edit [reached its own draft](results/blood-host/0.29/typing-100.log). The first character arrived in an estimated 9.00 ms at p95. These measurements use local test pages and synthetic events. The page confirmation includes two animation callbacks and a title change. It does not measure display latency.

## 0.28 verification

The [147 browser checks](results/blood-host/0.28/host.log) include two editors, rapid ⌘T, Escape, a simulated change of document revision, a tab closed before keyboard delivery and a ten-tab editing run. WebKit emitted ten empty-path sandbox diagnostics during the download checks. Transfer checks passed. Both Blood engines passed the [58 core tests](results/blood-host/0.28/core.log). The desktop interface remains unchanged. See the [development build identifiers](results/blood-host/0.28/linkage.txt).

Two independent runs each loaded 100 local pages once on a 32 GB M1 Pro running macOS 27.2.1 on AC power with Low Power Mode off. Times below are milliseconds from posting events to this app. These checks exclude hardware and physical display latency.

| Workflow | Median | p95 | Worst |
| --- | ---: | ---: | ---: |
| Next Tab to first character in the new editor, estimated | 3 | 8 | 10 |
| Next Tab to final character, estimated | 8 | 12 | 16 |
| Next Tab through edit confirmation back in Artery | 82.37 | 120.06 | 162.03 |
| Open ⌘K through Blood render | 3.59 | 10.00 | 18.84 |
| Return to tab selection | 0.99 | 1.32 | 2.40 |
| Return through page confirmation | 22.91 | 115.53 | 214.96 |

The [editing run](results/blood-host/0.28/typing-100.json) sent a different marker of three to five characters with each Next Tab shortcut. Every page [confirmed the correct edit](results/blood-host/0.28/typing-100.log) in its existing text area. Estimates compare the host wall clock at the shortcut with the page’s first and last input events at millisecond resolution. The fixture checks timestamp order and compares elapsed wall time to a monotonic timer. The separate confirmation timer uses only the monotonic clock and includes waiting for the resulting title.

The [palette run](results/blood-host/0.28/palette-icons-100.json) used ⌘K to select every page with a unique icon URL. All drafts and DOM markers survived. The [checks](results/blood-host/0.28/palette-icons-100.log) counted one request per icon and 27 sidebar textures at 760 points tall. [Page confirmation](results/blood-host/0.23/timings.md) includes two animation callbacks after a visibility change and a title update. Its p95 still exceeds the 50 ms target.

## 0.27 verification

All [58 core tests](results/blood-host/0.27/core.log) passed under both Blood engines. The exported desktop interface remains unchanged. The [141 browser checks](results/blood-host/0.27/host.log) include a ten-tab icon run, a 100-tab restore that loaded one page and [11 specific icon checks](results/blood-host/0.27/icons.log). WebKit still logged ten empty-path sandbox diagnostics during download tests. Transfer checks passed. The [linkage report](results/blood-host/0.27/linkage.txt) identifies the development build.

The [two local servers](../tests/blood_icons.py) and [window checks](../native/icon_checks.blood) exercise image decoding, invalid data, credential and redirect restrictions, page replacement, closing and process loss. The [captures](results/blood-host/0.27/capture.log) show the Blood UI layer at 720 × 440 points on a 2× display, cropped to the controls. They omit the native Mac window buttons and web content.

Two sequential 100-tab runs on a 32 GB M1 Pro on AC power with Low Power Mode off measured the following times in milliseconds.

| Local pages | ⌘K median | ⌘K p95 | Return to page median | Return to page p95 |
| --- | ---: | ---: | ---: | ---: |
| [No declared icons](results/blood-host/0.27/palette-100.json) | 3.70 | 8.57 | 16.53 | 65.22 |
| [One URL per icon](results/blood-host/0.27/palette-icons-100.json) | 3.59 | 9.35 | 16.48 | 49.44 |

The [icon workload](results/blood-host/0.27/live-icons.log) used the same PNG under 100 addresses. Each page and icon loaded once. All drafts survived. A 760-point window height used 27 icon textures, including nearby rows. The runs are too few to attribute timing differences to the icons. Page confirmation still needs to reach the 50 ms p95 goal consistently. See the [timing definitions](results/blood-host/0.23/timings.md).

## 0.26 verification

All [57 core tests](results/blood-host/0.26/core.log) passed under both Blood engines. The shared desktop interface still matches the checked-in declarations. The [126 host checks](results/blood-host/0.26/host.log) include 18 checks for links and sign-in. WebKit still logged ten empty-path sandbox diagnostics during download tests. The transfer checks passed. The [development executable](results/blood-host/0.26/linkage.txt) links AuthenticationServices and WebKit directly. The packaged rebuild has separate hashes.

The [driver](../tests/blood_login.py) re-signs a sandboxed copy with its own container. It uses macOS Launch Services to send three ordinary web links to that exact copy. Each link reached the local server once. The third arrived with only a private window open and the two earlier pages stayed dormant. History contained just the three paths.

For sign-in, the [fixture](../native/login_fixture.blood) supplies a synthetic caller through the registered handler. The local page accepts two sample account choices. Only the test copy accepts its loopback HTTP origin. The [results](results/blood-host/0.26/login.log) cover Apple's real custom scheme and HTTPS matchers, redirects, blocked frame callbacks, cancellation by mouse or keyboard, withdrawal, failure and cookie isolation. The [Blood toolbar captures](results/blood-host/0.26/toolbar.log) above use the top 52 points of the 760 × 680 window. The Mac window buttons and WebKit surface are separate layers. System delivery of a real sign-in request still needs a separate test profile with Artery selected as the default browser.

In the [100-tab run](results/blood-host/0.26/palette-100.json) on a 32 GB M1 Pro on AC power with Low Power Mode off, each local document loaded once and retained its draft. ⌘K opened in 3.80 ms at the median and 7.36 ms at p95. Filtering one character took 8.86 ms at p95. Return to page confirmation took 16.18 ms at the median and 98.65 ms at p95, above the 50 ms goal. See the [timing definitions](results/blood-host/0.23/timings.md). This measures generated pages without hardware input or display latency.

## 0.25 verification

All [57 core tests](results/blood-host/0.25/core.log) passed in both Blood engines. The [108 in-app and fixture checks](results/blood-host/0.25/host.log) include 18 bookmark checks. WebKit still logged ten empty-path sandbox diagnostics during the download checks. The saved contents, quarantine and cleanup checks passed. The [linker report](results/blood-host/0.25/linkage.txt) identifies the local development build. The packaged rebuild has its own hashes.

The [loopback fixture](../tests/blood_bookmarks.py) and [Blood checks](../native/bookmark_checks.blood) use a fresh test container. They cancel native Open and Save sheets and substitute test URLs for file selection. The [bookmark run](results/blood-host/0.25/bookmarks.log) includes nested folders, malformed input, a stale review, file conflicts, selective undo across launches and 10,000 saved pages. That run took 42 ms from starting the large synthetic import to observing its review state and 24 ms from sending approval to observing completion. These figures exclude user interaction and display latency. The [minimum window run](results/blood-host/0.25/minimum.log) captured the 720 × 440 Blood UI above. The web content layer and macOS buttons are omitted.

In a [100-tab run](results/blood-host/0.25/palette-100.json) on a 32 GB M1 Pro on AC power with Low Power Mode off, all local drafts survived one switch to every tab. Each page loaded once. ⌘K opened in 3.65 ms at the median and 5.41 ms at p95. Filtering one character took 8.87 ms at p95. Return to page confirmation took 15.20 ms at the median and 65.23 ms at p95. That still misses the 50 ms goal. See the [timing definitions](results/blood-host/0.23/timings.md). These are local measurements on generated pages.

Before using real data, test specific browser exports, reopening the result in other browsers, file choices outside the container, accessibility and performance with mixed real websites. Real password managers and passkeys remain unverified.

## 0.24 verification

All [57 core tests](results/blood-host/0.24/core.log) passed in both Blood engines. The [90 app checks](results/blood-host/0.24/host.log) include the site picker. [Local executable linkage](results/blood-host/0.24/linkage.txt) lists the dependencies and the development binary hash. The release rebuild has its own SHA256SUMS.

The [test server](../tests/blood_sites.py) runs a re-signed copy in a new sandbox. [The in-app test](../native/site_checks.blood) drives the picker, opens actual confirmation sheets and selects buttons programmatically. [Site checks](results/blood-host/0.24/sites.log) cover the two local hosts, synthetic cookies and local storage, requesting a cached resource again, both history files, private isolation and stale approvals. [Minimum window checks](results/blood-host/0.24/minimum.log) captured the Blood UI layer shown above. The captures omit native macOS controls and the WebKit layer.

In the [100-tab keyboard run](results/blood-host/0.24/palette-100.json) on a 32 GB M1 Pro on AC power with Low Power Mode off, ⌘K opened in 3.79 ms at the median and 8.58 ms at p95. Filtering a character took 8.89 ms at p95. All 100 local pages retained their drafts and each loaded once. Return through page confirmation took 15.81 ms at the median and 117.39 ms at p95, still above the 50 ms goal. See the [timing definitions](results/blood-host/0.23/timings.md).

Real sign-ins, partitioned and offline stores, large profiles and VoiceOver still need verification.

## 0.23 verification

The [100-tab timings](results/blood-host/0.23/timings.md) compare the new shortcut path against 0.22 and show the remaining delay in web page responses. The [74 app checks](results/blood-host/0.23/host.log) include rapid typing into both fields and selecting live tabs with keyboard events. [Core tests](results/blood-host/0.23/core.log) passed in both Blood engines, 54 each. The [local executable](results/blood-host/0.23/linkage.txt) was built with Blood 0.0.24. The packaged rebuild has its own checksum in SHA256SUMS.

An earlier run of the extension fixture ended with SIGKILL while waiting for the approval sheet. A separate rerun and a full suite passed. The cause remains unknown. Test the shortcuts with additional keyboard layouts, screen readers and input methods before relying on them for daily use.

## 0.22 verification

[Core tests](results/blood-host/0.22/core.log) passed in both Blood engines, 54 in each. [App checks](results/blood-host/0.22/host.log) include 68 results for the browser, transfers, extensions and profile. [Local executable linkage](results/blood-host/0.22/linkage.txt) shows the direct framework dependencies. The separately rebuilt distribution has its own checksum in SHA256SUMS.

![Downloads at the minimum window size](results/blood-host/0.22/downloads.png)

The [720 × 440 run](results/blood-host/0.22/minimum.log) captured the Blood UI layer in an instrumented copy of the app with two active downloads and five prior results. It omits native window buttons and the WebKit layer. The failures shown here are deliberate test cases.

The [loopback driver](../tests/blood_files.py) signs a copy of the app with a test identity. It supplies test files, substitutes picker choices inside its own sandbox and records Finder requests without opening Finder. [Blood checks](../native/file_checks.blood) cover stale selections after switching tabs or reloading the same page, one and multiple uploads, cancellation, progress with and without a known size, keyboard controls, concurrent downloads and two-window quit behavior. WebKit posted the exact expected bytes. The driver compared three saved files, checked macOS quarantine metadata, verified existing and competing files remained intact, and checked that all eight staging directories were removed. It checked specific test filenames and content markers in the profile.

The optional [native dialog check](results/blood-host/0.22/sheets.log) also opened and cancelled the system Open and Save sheets. Its handler always refuses a selection from those sheets. Run it separately to avoid opening system dialogs during routine tests.

```sh
python3 tests/blood_files.py ".build/Artery Diagnostics.app" --sheets
```

Each run logged ten empty-path `sandbox_extension_issue_file` diagnostics during downloads. The cause is unresolved. Native acceptance outside the container, actual Finder reveal, nested folders, external and cloud volumes, disk exhaustion and recovery after force-quit still need testing. A crash can leave temporary data behind. The app discards download resume data.

## 0.21 verification

[Core results](results/blood-host/0.21/core.log) cover 52 tests in each Blood engine. [App results](results/blood-host/0.21/host.log) include 54 checks across the browser, extensions and profiles. The [local executable](results/blood-host/0.21/linkage.txt) has no direct Swift runtime or desktop bridge dependency. The sandbox adds read-only access to user-selected files.

![Extension Access on a local test page](results/blood-host/0.21/access.png)

The [minimum-window run](results/blood-host/0.21/minimum.log) captured the Blood UI layer at 720 × 440. The area behind the panel omits WebKit content and native window controls. The loopback origin belongs to the fixture. Earlier input checks read the Cancel shortcut while the sheet was inactive. The [current check](../native/extension_checks.blood) verifies the [default button cell](https://developer.apple.com/documentation/appkit/nswindow/defaultbuttoncell?language=objc) and sends Return to the sheet. If the inactive window declines the key equivalent, the test logs a direct click on Cancel instead. The minimum-window run canceled through Return.

The [fixture](../tests/blood_extensions.py) signs a separate copy under a test identifier. Only this copy admits the HTTP loopback origin at the matching test port. A bundled test ZIP stands in for the picker selection. AppKit presents a real approval sheet. The checks cover an unrelated package, cancellation, switching away and back, a same-address reload during consent, a real popup and new views with no authority after a duplicate, redirect or close and reopen. The [test content script](../tests/extensions/fixture/fixture.js) supplies two sample accounts. An intercepted form checks each synthetic click. The server sees no submitted credentials. Inactive test windows may deliver the click directly to the WebKit hit target.

On the clean localhost page, WebKit exposed the credentials API and PublicKeyCredential. The platform authenticator and conditional mediation availability checks both returned false. The test makes no credential request. This observation cannot establish the result on other origins or with different signing.

[Bitwarden review](results/blood-host/0.21/manifests.log) used the Chrome and Firefox OSS ZIPs from [browser-v2026.11.2](https://github.com/bitwarden/clients/releases/tag/browser-v2026.11.2). The driver checks the pinned SHA-256 values, parses each package through the importer and cancels before loading its scripts. Artery withheld 15 named permissions for Chrome and 11 for Firefox. WebKit did not recognize five and three, respectively. To repeat the manifest-only check with both original ZIPs in a local folder, run the following command from the source tree.

```sh
python3 tests/blood_extensions.py ".build/Artery Diagnostics.app" "/path/to/verified-packages"
```

The system file picker, a trusted account selector, real HTTPS sign-in, password saving and changes, MFA and passkey registration and use still need testing. Never use live vaults or real credentials in this development build.

## 0.20 verification

[Core checks](results/blood-host/0.20/core.log) cover the minimum-size Appearance panel, keyboard traversal and placement of the Retry and dismiss controls. [App checks](results/blood-host/0.20/host.log) cover the [artwork](../native/art_checks.blood), [navigation](../native/navigation_checks.blood) and the saved choice after relaunch. [Executable inspection](results/blood-host/0.20/linkage.txt) records the hash and dependencies of the local build used for the timing run. Rebuilding can change the Mach-O linker stubs, UUID and signature. The distribution’s `SHA256SUMS` records the actual packaged executable and both ZIPs. Verify it with `shasum -a 256 -c SHA256SUMS` from the folder containing the app and the archives.

The popup test uses a local page and synthetic form data. It exercises real WebKit child views, a message back to the original page, script-driven close and a separate link with no opener. The [fixture](../tests/blood_host.py) triggers a redirect loop to exercise a failed GET, then serves the requested page on retry. WebKit could recover automatically from a dropped connection in an earlier test. The test calls the process termination delegate directly. It does not kill a WebKit process. A live provider login and a genuine renderer crash still need separate verification.

The 50 core tests passed in each Blood engine. The app log includes 43 distinct checks, with the nine navigation checks repeated twice. Earlier attempts exposed two timing issues in the input driver. It now waits for the notice to appear before sending a single click, and it can select Close Tab when an inactive window lacks a working key equivalent. All three navigation runs completed. [Asset checksums](results/blood-host/0.20/art.sha256) cover the icon, the two wordmarks, eight full backgrounds and their previews.

### Switching between 100 loaded pages

In [one run of the signed 0.20 app](results/blood-host/0.20/100-tabs.json) on an M1 Pro on battery in Low Power Mode, every local page retained its draft and DOM marker without a reload. Selecting a live tab by ID took 0.58 ms at the median and 0.70 ms at p95. Including two page animation callbacks and confirmation by title change, the median was 32.35 ms, p95 was 65.47 ms and the slowest switch took 132.72 ms. Ten switches took more than 50 ms. This run missed the 50 ms p95 target. Repeat runs and hardware input measurements are still needed for a fair comparison.

## 0.19 verification

The [shared core](results/blood-host/0.19/core.log) passed 48 tests in each Blood engine. The [app tests](results/blood-host/0.19/host.log) cover WebKit, menus, split views, Find and session files. [Executable inspection](results/blood-host/0.19/linkage.txt) checks the linked frameworks and records the executable hash.

The packaged binary passed three [Find](results/blood-host/0.19/blood19-find-1.log) runs, the [keyboard suite](results/blood-host/0.19/blood19-package-keys.log) and the [split suite](results/blood-host/0.19/blood19-package-split.log). On a local page, two matches sit 2,330 points apart. Scrolling changes the page title independently of WebKit’s completion result. The [test](../native/find_checks.blood) uses that title to verify next, previous and wraparound. It also checks Japanese input, mixed case, a simulated stale reply, closing a tab with a request pending and the same query on two different pages. These tests use synthetic key events. Complex input methods, PDFs and live screen reader navigation still need testing.

A [profile test](results/blood-host/0.19/profile.log) quits with a search still open and checks for its absence from Artery’s files and fixture requests. An earlier test found that a regular history entry could remain untitled until the next visit. The fixture now deliberately sets a page title after load. Artery fills the existing blank visit, keeps it in order and writes the title to both history copies. Query and fragment URLs keep the host-only history title. The test waits for the regular writer to finish before checking that a second process cannot change the files.

The detached-tab keyboard fixture had previously stalled when its window was already covered. It used a visibility change to trigger an update. The test server now waits until the other tab requests a new page before releasing the background tab’s response. Artery must see both its updated title and URL while it is still detached.

### Switching between 100 loaded pages

In [one run of the extracted 0.19 ZIP](results/blood-host/0.19/100-tabs.json) on an M1 Pro on battery with Low Power Mode enabled, all 100 local pages retained their unsent drafts and DOM markers. Each committed once. Selecting a live tab by ID took 0.50 ms at the median and 0.64 ms at p95. Through two page animation callbacks and a confirmed title change, the median was 32.44 ms, p95 was 33.59 ms and the slowest switch took 130.65 ms. Four switches exceeded 50 ms. This run met the 50 ms p95 target for this fixture. It does not establish consistency across runs, hardware key-to-display time or performance relative to another browser.

## Earlier 0.18 results on one M1 Pro

[Core checks](results/blood-host/0.18/core.log) passed all 45 tests in both Blood engines. [Executable inspection](results/blood-host/0.18/linkage.txt) shows an arm64 Mach-O with a macOS 15 minimum and direct AppKit and WebKit linkage. The build script rejects direct dependencies on the Swift runtime or the old desktop bridge.

The [keyboard test](results/blood-host/0.18/blood-keys-1.log) passed three consecutive runs. It covers ⌘K, URL entry, ⌘T, ⌘L, ⌘W, ⇧⌘T, Escape, pinning and zoom. A detached tab changed its title and used the History API to update its URL. Blood picked up both changes before the tab was selected again.

The [split test from the ZIP](results/blood-host/0.18/zip-split.log) used two local origins with different colors. It checked a tab selection immediately followed by ⌘K, one click delivered to exactly one site, focus, divider adjustments, a draft on each side, and a switch back after leaving the pair. The private picker found tab 1,000 with only two WebKit views. The test calls accessibility actions directly. VoiceOver and physical pointer behavior still need human trials.

The [packaged profile test](results/blood-host/0.18/profile.log) opened a 0.17-style session with 100 tabs, six pins and tab 42 selected. It created one view and made one page request. On clean restart with a saved pair, the app loaded two pages and restored the divider position. The other 98 tabs stayed dormant. After interruption, paired tabs opened separately. Private browsing used separate WebKit storage and left the regular archive unchanged.

### Switching between 100 loaded pages

The M1 Pro was on battery with Low Power Mode enabled when this series began. Each tab in a temporary window loads a different local URL. A textarea and DOM marker hold data absent from the session archive. The test selects tabs by ID. Selection time measures the native tab action. After reattachment, the page runs two animation frame callbacks, verifies its data and changes its title. Total time ends when Blood observes the new page title. The test requires a different frame number from the one recorded before selection. The driver queues the next command without an artificial pause. Once selected, the page uses the regular app’s event loop. Input or WebKit events can interrupt the 150 ms idle wait, which drops to 16 ms while loading or animating. This test does not measure physical key presses or display presentation.

| Run, ms | Selection p95 | Total median | Total p95 | Worst total |
| --- | ---: | ---: | ---: | ---: |
| [Signed app](results/blood-host/0.18/blood-final-100.json) | 0.59 | 32.43 | 65.47 | 98.52 |
| [Extracted ZIP, run 2](results/blood-host/0.18/blood-repeat-2.json) | 0.56 | 32.51 | 66.04 | 99.09 |
| [Extracted ZIP, run 3](results/blood-host/0.18/blood-repeat-3.json) | 0.56 | 32.54 | 66.01 | 131.41 |

All 300 switches preserved the draft and marker, with one navigation commit and finish per page. None of the runs met the 50 ms p95 goal for this workload. The [two-page](results/blood-host/0.18/blood-final-2.json) and [ten-page](results/blood-host/0.18/blood-final-10.json) runs are functional checks. The [previous build](results/blood-host/0.17/blood-final-100.json) used a different polling interval. These results do not establish a speed advantage over another browser or language.

The page also measured two intervals with its own clock. The first starts when the document becomes visible and ends at its first animation callback. The second spans the two callbacks. The page clock had millisecond precision in these samples. Zero means the callback fell within the same recorded clock tick. The second interval had a 28 ms median in each run. These times do not directly measure screen refresh. Adding or subtracting the percentiles would give an unreliable estimate of browser overhead.

| Run, ms | First interval median | First p95 | Second interval median | Second p95 |
| --- | ---: | ---: | ---: | ---: |
| Signed app | 0.00 | 1.00 | 28.00 | 31.00 |
| Extracted ZIP, run 2 | 0.00 | 1.00 | 28.00 | 33.00 |
| Extracted ZIP, run 3 | 0.00 | 9.00 | 28.00 | 33.00 |

### Earlier attempts

One [initial attempt](results/blood-host/0.18/initial/incomplete.log) loaded all 100 tabs and stopped after 150 seconds without a complete set of confirmations. The old error combined timeout and memory pressure. It did not identify the affected tab or record window visibility, so the root cause is unresolved. The driver now reports those details on stalls and distinguishes the stop reasons. A page must now report a fresh frame number even if its visibility has changed more than once.

Three subsequent runs preserved all 300 drafts before the extra per-frame timing probes were added. Total p95 was [66.20 ms](results/blood-host/0.18/initial/blood-final-100.json), [66.21 ms](results/blood-host/0.18/initial/blood-repeat-2.json) and [96.53 ms](results/blood-host/0.18/initial/blood-repeat-3.json). The tables above report the final executable separately.

A later [instrumented attempt](results/blood-host/0.18/initial/occluded.log) stopped at tab 11 after 30 confirmed switches. macOS twice reported a fully occluded window with the same page title. The fixture requires a visible document and two callbacks. This attempt did not establish whether the draft was intact and has no percentile in the table. The same build was retried.

## Before replacing the desktop alpha

Keep the desktop alpha available while comparing the two builds on the same tasks. Verify camera and microphone behavior on hardware with test accounts. Exercise more navigation cases, third-party sign-in windows, accessibility, input methods, keyboard layouts and actual websites. Verify real password-manager and passkey flows separately. The development build makes no claim of safe everyday use or speed superiority.

## 0.109 verification

Artery Blood 0.109.0 (build 94) adds [Resume Address Draft](#resume-an-address-draft). The [Blood UI](../core/tab_drafts.blood) retains selection and Undo while the [live page](../native/address_draft.blood) holds the field. A one-use ticket connects the pencil and command to that page. The host checks the active tab, document revision and current WebKit address before resuming. A page with a draft is ineligible for [automatic sleep and bulk close](../native/sleep.blood).

Each Blood 0.0.26 runner passed [286 checks](results/blood-host/0.109/core.log). They include regular and private editing, Unicode, Undo, Escape and pencil clicks in all three layouts with either pane active. The 17 helper tests passed. The shared C interface matches its fixture. Two existing copy-size advisories remain in the demo login worker. The [executable](results/blood-host/0.109/linkage.txt) links to system WebKit.

The [windowless fixture](../tests/detached_keys.blood.in) used two loaded WebKit views in a disposable named store. Opening a site in that profile preserved the original 66/34 split, both views and a local edit. The typed text stayed out of the saved window. After decoding that window in a fresh model, the next delivery left both original panes unloaded. On the live pair, the fixture resumed the edit from ⌘K and refused a replay, a request on the wrong tab and a same-URL reload. The [results](results/blood-host/0.109/detached.log) and [offscreen command image](results/blood-host/0.109/draft.png) cover model and Blood UI behavior. Native focus between real windows, VoiceOver and live input methods still require a foreground check with permission.

### Switching tabs during a save

Run `scripts/bench-checkpoint.sh` with the pinned toolchain. The [raw data](results/blood-host/0.109/switch.csv) includes 31 samples after five warmups per condition. The model holds 100 tabs, 24 pins with artwork and 512 history records. Each time starts at a due save. Query ready includes typing the final character in ⌘K. Selection ready includes pressing Return, projecting the selected tab and laying out Blood UI. The final column of the CSV measures acknowledgement by the save worker. This benchmark excludes real web views, display latency, app launch and network time.

| Bookmarks | Cumulative time to | Median | p95 | Maximum |
| ---: | --- | ---: | ---: | ---: |
| 0 | Dispatch save | 0.027 ms | 0.056 ms | 0.146 ms |
| 0 | Query ready | 0.123 ms | 0.256 ms | 0.275 ms |
| 0 | Selection ready | 0.243 ms | 0.394 ms | 0.395 ms |
| 0 | Save acknowledged | 1.325 ms | 3.884 ms | 4.507 ms |
| 10,000 | Dispatch save | 0.034 ms | 0.049 ms | 0.051 ms |
| 10,000 | Query ready | 0.160 ms | 0.257 ms | 0.439 ms |
| 10,000 | Selection ready | 0.302 ms | 0.469 ms | 0.588 ms |
| 10,000 | Save acknowledged | 2.766 ms | 9.348 ms | 10.626 ms |

## 0.110 verification

Artery Blood 0.110.0 (build 95) fixes lost characters after **Resume Address Draft**. In 0.109, a single poll containing Return and the first characters could leave the original draft unchanged. The [event loop](../native/live_resize.blood) now pauses the batch at a standalone pencil action or completed palette choice. The [original page](../native/address_draft.blood) must still own that edit and the window must still have focus. The remaining events go through Blood UI in order. This keeps the platform’s text composition intact.

The [offscreen fixture](../tests/detached_keys.blood.in) exercised a split view backed by two WebKit pages, original Blood host events and the macOS text client. It tested letters arriving before Return was released, a held Return, Japanese preedit and an emoji commit. A pane switch, switching away and back, a queued command, a pending keyboard shortcut and a window losing key status each left the draft parked. The next successful edit received only its own text. The [detached log](results/blood-host/0.110/detached.log) includes the same-URL reload and replay checks. These focus tests use a window stand-in. Native window activation and a live input source still need foreground verification.

[Both Blood 0.0.26 test runners](results/blood-host/0.110/core.log) passed 287 tests each. The 17 helper tests passed, and the shared C interface matched its fixture. The two existing size advisories concern the test login worker. The [standalone binary](results/blood-host/0.110/linkage.txt) uses system WebKit.

### Typing immediately after Return

Run `scripts/bench-checkpoint.sh --typing` with the pinned compiler. The [release benchmark](../tests/checkpoint_input.blood.in) starts with opening ⌘K. It routes all 14 characters of `resume address` separately, then sends Return, its release and four more characters in a single batch. It checks the final field, tab, focus and absence of any submission. Each phase includes a Blood UI layout step. The [186 samples](results/blood-host/0.110/typing.csv) use five warmups followed by 31 trials per condition.

All times are in milliseconds. The three phase columns are medians. Total percentiles use the measured duration of each complete trial. The tab counts refer to synthetic session records. The timer excludes macOS event collection, validation against WebKit, network traffic, page rendering and screen presentation.

| Tabs | Bookmarks | Open | Query | Resume and type | Total median | Total p95 | Total maximum |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 0 | 0.085 | 0.337 | 0.069 | 0.492 | 0.574 | 0.669 |
| 1 | 10,000 | 0.274 | 0.830 | 0.075 | 1.184 | 1.347 | 1.539 |
| 10 | 0 | 0.104 | 0.397 | 0.095 | 0.597 | 0.720 | 0.849 |
| 10 | 10,000 | 0.271 | 0.845 | 0.094 | 1.215 | 1.478 | 1.521 |
| 100 | 0 | 0.128 | 0.456 | 0.125 | 0.709 | 0.713 | 0.713 |
| 100 | 10,000 | 0.286 | 0.909 | 0.125 | 1.320 | 1.335 | 1.340 |

## 0.111 verification

Artery Blood 0.111.0 (build 96) retires pending login choices when the window loses key status. Previously, the account card still accepted a queued choice after a focus change between two polls. A [window observer](../native/login_focus.blood) now records each loss of focus without touching any account, page or Blood UI state. The observer is shared only with that window’s extension grants. A presented popover can take focus itself, so its document and form checks remain separate from pending requests.

| Offscreen scenario | Observed result |
| --- | --- |
| Two [account cards](../tests/detached_logins.blood.in) on matching tab numbers | Moving away expired only the first choice. The test also canceled a pending lookup and a queued Studio approval. A new Personal sign-in succeeded. |
| A reply arrives before the switch or after it | Neither started another lookup. A stale ticket failed against the replacement attempt and the other window. Removing the observer stopped further updates. |
| Two [WebKit stores](../tests/detached_provider.blood.in) on one loopback site | A delayed form callback failed to change the original document counter. The fixture issued a fresh synthetic extension command in the second store. The first remained locked with both fields empty. The server recorded no form submissions. |
| A pending extension popup, a captured fill and two background choices | The pending popup state cleared without a timeout. Old commands expired. Refreshing a single choice preserved the query, tab, focus and unfinished address. |

The [detached checks](results/blood-host/0.111/detached.log) used a private notification center and stand-ins for the two windows. They verified the AppKit notification name against the SDK symbol. WebKit ran without a visible window. The fixture dispatched the test provider command separately after checking the new choice. Real focus transitions, popover presentation, third-party vaults and passkeys remain unverified. No personal credentials were used.

[Both Blood 0.0.26 runners](results/blood-host/0.111/core.log) passed 287 tests each. The 17 helper tests passed and the public C interface matched its fixture. Two existing copy-size advisories concern the test login worker. The [Apple Silicon host](results/blood-host/0.111/linkage.txt) uses system WebKit.

## 0.112 verification

Artery Blood 0.112.0 (build 97) adds [save and update choices](#artery-logins-preview) to the offline login demo. The two fictional accounts each have two fixed sample passwords. A separate local WebKit form accepts exactly one version at a time. After success Artery retires the form and asks whether to keep the change. The confirmation contains only the account choice, action and prior revision flags. A new sign-in reads the stored value again.

| Windowless check | Result |
| --- | --- |
| [Blood UI](../core/login_card_tests.blood) | Return chose **Not now**. Tab and Space confirmed. Escape dismissed the prompt. Pointer clicks matched the two separate controls in light and high-contrast dark mode. |
| [Offline sign-in](../tests/detached_logins.blood.in) | A rejected password, declined Studio approval or loss of focus before confirmation left the disposable Keychain unopened. An old confirmation could not approve a new request. |
| [Disposable Keychain](../native/test_vault.blood) | Each sample updated in place twice and signed in again using the stored version. The other profile kept its original samples. Canceling a save after removal left the account absent. Saving it restored sign-in. |
| Failed edit | Changing the selected account canceled the write. Simulating an outdated version in the window caused an error and left both stored values unchanged. |
| [Simulated Data Protection calls](../tests/detached_protected.blood.in) | The test layer checked the update query and separate value dictionary. It rejected removed, substituted and stale items and a simulated write failure. |

[Core results](results/blood-host/0.112/core.log) cover 290 tests per Blood 0.0.26 runner, 17 helper tests and the public C interface. Two copy-size advisories remain for the login worker and its keys. The [standalone host](results/blood-host/0.112/linkage.txt) uses system WebKit. The [detached checks](results/blood-host/0.112/detached.log) used synthetic data. They do not establish foreground interaction, provisioned Data Protection access, saving from live sites, persistent storage or passkey support.

## 0.113 verification

Artery Blood 0.113.0 (build 98) fixes two cases we reproduced before the change. An account choice could start an offline sign-in after a page changed its URL twice and came back. Resetting either practice form left a pending check valid. Artery now [counts URL changes](../native/events.blood) before combining page notifications. The counter starts on demand for an extension grant or login action. It stores no addresses. The [temporary form check](../native/login_choice.blood) also listens for reset, submit, page hide and history traversal until the choice expires or is consumed.

| Windowless check | Result |
| --- | --- |
| [Account choices](../tests/detached_logins.blood.in) | Returning to the same URL in the original document canceled queued approval, save, update and removal. Title and text edits left a fresh choice usable. |
| [WebKit history](../tests/detached_webkit.blood.in) | Following an in-page entry and going back expired the pending Studio choice. The loopback server received one page request for the entire trip. |
| [Practice forms](../tests/detached_practice.blood.in) and [test provider](../tests/detached_provider.blood.in) | Both offline practice forms accepted a fresh check after each cancellation. A reset also invalidated the pending provider action without navigating. |
| [Command menu](../core/palette_levels_tests.blood) | The [unavailable row](results/blood-host/0.113/unavailable.png) stayed in place. On the original eligible tab and site, [Refresh Demo Login](results/blood-host/0.113/refresh.png) preserved the query, selection and focus. Return on refresh requested no fill. A separate action still requires [site and form validation](../native/practice.blood). |

[Both Blood 0.0.26 runners](results/blood-host/0.113/core.log) passed 292 tests each. All 17 helper tests passed and the public C interface matched its fixture. Two existing copy-size advisories concern LoginKeys and DemoWorker. The [Apple Silicon host](results/blood-host/0.113/linkage.txt) uses system WebKit. The screenshots are offscreen Blood UI renders with synthetic state. The [detached checks](results/blood-host/0.113/detached.log) used local fixtures and sample accounts. Foreground interaction, successful refresh on a live HTTPS site, real vaults, provisioned storage and passkeys remain unverified.

## 0.114 verification

Artery Blood 0.114.0 (build 99) changes [local text matching](../core/search_text.blood). In 0.113, `é` matched `für ©`, and `😎` matched `😀🌎`. The old matcher could assemble one character from bytes belonging to different characters. It also charged a larger gap for Japanese text. Both false positives and both gap failures were reproduced on [0.113](https://github.com/nyfeblade/Artery/commit/55ca888ec71e9dd18280c2681df09a1e678b3b6e).

The [tests](../core/search_text_tests.blood) cover all four cases and compare 512 short queries across two alphabets. Subsequence scoring allows 36 skipped Unicode scalars. A query longer than 64 scalars must match literally after case folding. This counts code points, so a single visible symbol can still contain several units. Login commands and URLs are checked separately. When the search field is empty, [the palette](../core/search.blood) merges the cached bookmarks into the ranked live rows in their existing order. Tests compare the results and tie order against a full search across categories, folder changes, URLs and edits.

### Search with 100 tabs and 10,000 bookmarks

In repeat searches the median time from opening ⌘K through dispatch fell **30%**, from 1.673 to 1.165 ms. Combined p95 fell from 2.140 to 1.698 ms. Each of the 4,320 trials selected the expected bookmark in the expected folder. These are offscreen Blood UI times on one Apple M1 Pro running macOS 27.2.1. The timer excludes physical input, window presentation and loading websites.

Run `scripts/bench-checkpoint.sh --multilingual`. Both release binaries used Blood 0.0.26 and [this fixture](../tests/checkpoint_input.blood.in). Each process built two synthetic libraries with 100 tab records, 24 pins, 512 visits and 10,000 bookmarks in 40 folders. English used an English library. The other four searches shared a mixed library. Each search opens the palette, commits a first character, refines the query, then commits a numeric suffix and presses Return. A layout pass follows each edit. The last phase ends on command dispatch.

[Raw nanosecond samples](results/blood-host/0.114/multilingual.csv) cover 12 paired rounds with alternating order. `before` is 0.113 and `after` is 0.114. Samples 5 through 35 give 372 warm measurements per query per version. Phase cells show **median / p95** in milliseconds. Total adds the maximum. Percentiles use nearest ranks. The machine also ran other background work.

| Query | Version | Open | First input | Refine | Finish | Total |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| English | 0.113 | 0.460 / 0.647 | 0.357 / 0.425 | 0.243 / 0.290 | 0.803 / 0.959 | 1.884 / 2.204 / 4.907 |
| English | 0.114 | 0.295 / 0.401 | 0.361 / 0.479 | 0.226 / 0.281 | 0.581 / 0.713 | 1.476 / 1.767 / 4.413 |
| Japanese | 0.113 | 0.449 / 0.627 | 0.542 / 0.659 | 0.266 / 0.428 | 0.270 / 0.391 | 1.551 / 1.972 / 11.531 |
| Japanese | 0.114 | 0.286 / 0.431 | 0.326 / 0.426 | 0.271 / 0.392 | 0.253 / 0.364 | 1.144 / 1.532 / 6.626 |
| French | 0.113 | 0.450 / 0.649 | 0.706 / 0.833 | 0.332 / 0.541 | 0.288 / 0.379 | 1.804 / 2.288 / 6.361 |
| French | 0.114 | 0.285 / 0.386 | 0.426 / 0.514 | 0.198 / 0.317 | 0.272 / 0.490 | 1.190 / 1.545 / 8.234 |
| Emoji | 0.113 | 0.451 / 0.577 | 0.544 / 0.666 | 0.174 / 0.232 | 0.274 / 0.426 | 1.461 / 1.768 / 5.830 |
| Emoji | 0.114 | 0.286 / 0.438 | 0.343 / 0.500 | 0.157 / 0.270 | 0.243 / 0.425 | 1.037 / 1.761 / 4.987 |
| Russian | 0.113 | 0.452 / 0.690 | 0.565 / 0.669 | 0.175 / 0.247 | 0.277 / 0.454 | 1.487 / 1.908 / 8.506 |
| Russian | 0.114 | 0.286 / 0.427 | 0.328 / 0.451 | 0.159 / 0.293 | 0.275 / 0.428 | 1.057 / 1.672 / 4.714 |
| Combined | 0.113 | 0.452 / 0.638 | 0.552 / 0.748 | 0.245 / 0.396 | 0.287 / 0.842 | 1.673 / 2.140 / 11.531 |
| Combined | 0.114 | 0.288 / 0.410 | 0.355 / 0.483 | 0.207 / 0.324 | 0.271 / 0.635 | 1.165 / 1.698 / 8.234 |

First opens include building the index. Across 12 launches the median English open went from 2.984 to 2.850 ms. The mixed library took longer, rising from 2.501 to 2.875 ms. Its first query was Japanese. The slowest initial English open rose to 5.662 ms. Repeat searches improved overall, with individual outliers including an 8.234 ms French search.

[Both test runners](results/blood-host/0.114/core.log) passed 300 tests each. The 17 helpers, public C interface comparison and [detached WebKit checks](results/blood-host/0.114/detached.log) passed. Two existing copy-size advisories remain for the login worker and its keys. The [standalone host](results/blood-host/0.114/linkage.txt) uses system WebKit. No visible window, live input method or personal data was used.

## 0.115 verification

Artery Blood 0.115.0 (build 100) adds [Rename Bookmark](#rename-a-bookmark). The [editor](../core/bookmark_rename.blood) binds each save to the active draft and the current library revision. A successful edit refreshes one cached row and runs the previous search again. Moving or renaming a bookmark ends the current chain of removal undos. The separate import undo still recognizes the page.

- [Core and helper checks](results/blood-host/0.115/core.log) passed on Blood 0.0.26 with 303 tests per runner, 17 Python tests, the public C interface comparison and compiled WebKit blocking rules. Two existing lint advisories cover the size of the login worker and key structs.
- [Editor tests](../core/bookmark_rename_tests.blood) exercise selected text, keyboard input, canceling, a pointer save, filtered results, private and temporary contexts, delayed commands, hidden URL parameters and the 512-byte boundary.
- [371 detached checks](results/blood-host/0.115/detached.log) include a synthetic profile with 10,000 bookmarks. A title containing Japanese text, angle brackets, quotes and an ampersand survived reopening the profile and an HTML round trip. The original link retained both query parameters and its fragment. The profile retained the nested folder and membership in the last import.
- [Executable details](results/blood-host/0.115/linkage.txt) record the Apple Silicon binary and system frameworks. Both screenshots above use the headless Blood renderer. Physical keyboard, mouse, input method and VoiceOver checks still need an approved session.

## 0.116 verification

Artery Blood 0.116.0 (build 101) adds [Switch to Open Tab](#switch-to-an-open-page). [Blood](../core/library_tab.blood) checks only the local tab rows when opening Actions. The selected address stays with the window. The command carries a tab ID and a one-use ticket. The [native host](../native/library_tab.blood) checks the profile, workspace, source and target again and compares the current WebKit URL for a live page.

- [Core checks](results/blood-host/0.116/core.log) passed with Blood 0.0.26, 306 tests on each runner, 17 Python helpers, the public C interface comparison and compiled WebKit blocking rules. Two existing lint advisories concern login struct sizes.
- [Action tests](../core/library_tab_tests.blood) cover a cached library, duplicate targets, exact queries and fragments, active and parked tabs, redirected pins, deleted visits, stale requests, profile boundaries, private windows, Escape and the existing new tab, background and split shortcuts.
- [375 detached checks](results/blood-host/0.116/detached.log) include a [WebKit editor](../tests/detached_keys.blood.in) reached through a bookmark and then history. The [loopback server](../tests/detached_webkit.py) counted one request to the editor and one to the selected waiting page. The draft, text selection and scroll position survived. A changed fragment, replaced view ticket, temporary session or profile change prevented the switch and discarded buffered keys.
- [Executable details](results/blood-host/0.116/linkage.txt) list the Apple Silicon binary and system frameworks. The screenshots use the headless Blood renderer at 720 × 440 points. The detached responder verifies the requested focus and pending input. Physical keyboard timing, VoiceOver output and perceived latency need a separate approved session.

### Library action timing

Run `scripts/bench-checkpoint.sh --library-switch` to repeat this [offscreen benchmark](../tests/checkpoint_input.blood.in). It opens ⌘K with 100 tab records (24 pins), 10,000 bookmarks and 512 visits, inserts one complete query, opens Actions and presses Return. All [183 trials](results/blood-host/0.116/library-switch.csv) produced the expected request. The first trial took 2.617 ms including initial bookmark indexing.

| Destination | Actions median | Total median | Total p95 | Total worst |
| --- | ---: | ---: | ---: | ---: |
| Live tab | 0.106 ms | 0.804 ms | 0.934 ms | 1.114 ms |
| Waiting tab | 0.106 ms | 0.804 ms | 0.954 ms | 1.012 ms |
| No other tab | 0.103 ms | 0.804 ms | 0.875 ms | 0.941 ms |

The table uses trials 1–60 for each destination and nearest-rank p95. Actions includes building the menu and advancing the Blood scene. Total runs from opening ⌘K through creation of the outgoing request. These numbers exclude hardware input, WebKit, network and display time.

## 0.117 verification

Artery Blood 0.117.0 (build 102) adds [Browser Passkey Access](#browser-passkey-access) status to ⌘K. The [Blood host](../native/passkeys.blood) checks build eligibility once per regular window. It reads current permission when you choose the command and again after a reply. It does not query macOS on each keystroke or while waiting for a reply.

- [Core checks](results/blood-host/0.117/core.log) passed with Blood 0.0.26, 309 tests per runner, 17 Python helper tests and the public C interface check. Lint retained the two existing copy-size advisories.
- [379 detached checks](results/blood-host/0.117/detached.log) include a [test manager](../tests/detached_passkeys.blood.in) that invokes the production completion block on a worker queue. Of 16 combinations of simulated replies and current states, only the case where both were approved produced an allowed message. A denial took precedence over stale approval. A reply at the deadline timed out.
- Switching tabs, closing, entering recovery or private mode, and retrying discarded stale results. A late reply after window teardown had no window to update.
- [Executable details](results/blood-host/0.117/linkage.txt) cover the local Apple Silicon build. The ad hoc signature lacks the managed browser entitlement. No system permission was requested, no personal account was used and no registration or authentication was attempted with a passkey.

## 0.118 verification

Artery Blood 0.118.0 (build 103) adds [canonical matching](#search-in-different-languages) to ⌘K. [Search keys](../core/search_text.blood) use NFC, Unicode simple case folding and NFC again when needed. The [Blood implementation](../core/unicode_nfc.blood) handles Hangul arithmetically, orders combining marks within each run and respects blocked compositions. Plain ASCII bypasses normalization. The app includes the [tables](../core/unicode_data.blood) and [Unicode notice](../licenses/Unicode.txt).

- [Both core runners](results/blood-host/0.118/core.log) passed 315 tests each on Blood 0.0.26. The public C interface matched. All 17 Python helper tests passed. Lint retained two copy-size advisories for the login worker and its keys.
- [Search tests](../core/search_text_tests.blood) cover editing through a cached miss, separate folder anchors and URLs, combining marks of equal class, a long out-of-order sequence, hidden URL components and compatibility characters.
- [380 detached checks](results/blood-host/0.118/detached.log) include the [Mac text client](../tests/detached_ime.blood.in) committing `cafe`, then an acute accent, then more text. It found **Café Tokyo**, kept the original input and dispatched the right tab ID on Return. No visible window, physical input or personal profile was used.
- [Executable details](results/blood-host/0.118/linkage.txt) cover the locally signed Apple Silicon build.

### Recheck the Unicode data

The [standalone conformance test](../tests/normalization.blood.in) passed [20,171 five-column vectors and 1,094,910 additional scalar identity checks](results/blood-host/0.118/unicode.log). It verifies NFC and compares Artery keys within each canonical equivalence group. See [Unicode Standard Annex 15](https://www.unicode.org/reports/tr15/).

For an independent check, put `UnicodeData.txt`, `DerivedNormalizationProps.txt` and `NormalizationTest.txt` from the [Unicode 18.0.0 UCD](https://www.unicode.org/Public/18.0.0/ucd/) in one directory. From the project root run

```sh
source scripts/toolchain.sh
python3 scripts/unicode_tables.py /path/to/ucd --verify
```

The [generator](../scripts/unicode_tables.py) checks the pinned SHA-256 digests before using the files. Omit `--verify` only to regenerate the table. Normal builds use the checked-in data.

### Search timings with combining marks

The [release fixture](../tests/checkpoint_input.blood.in) uses a headless Blood scene with 100 tabs, 512 visits and 10,000 bookmarks. It opens ⌘K, commits text in three steps, checks the folder, presses Return and checks the exact URL in the outgoing request. Times exclude physical input, display, network and page rendering. These results measure local search only.

Run `scripts/bench-checkpoint.sh --multilingual` to repeat the [ordinary search comparison](results/blood-host/0.118/multilingual.csv). All 4,320 selections were correct across 12 paired rounds with alternating order. Each process used English and mixed-language libraries. Samples 5–35 give 1,860 warm searches per version. Median time rose 0.022 ms in this run.

| Version | Warm median | Warm p95 | Warm maximum | First English median | First mixed median |
| --- | ---: | ---: | ---: | ---: | ---: |
| 0.117 (before) | 1.194 ms | 1.623 ms | 30.132 ms | 4.237 ms | 3.927 ms |
| 0.118 (after) | 1.216 ms | 1.642 ms | 6.551 ms | 4.267 ms | 3.924 ms |

Run `scripts/bench-checkpoint.sh --canonical` for the [combining mark workload](results/blood-host/0.118/canonical.csv). Every title in this library uses separate marks or jamo. All 1,728 selections were correct in 12 runs. First searches include building the index. Their median was 7.335 ms and the slowest took 17.263 ms. The 1,488 warm searches had a median of 1.152 ms, nearest-rank p95 of 2.005 ms and maximum of 13.311 ms. This workload is specific to 0.118.

## 0.119 verification

Artery Blood 0.119.0 (build 104) fixes a stale selection in [Bring Back](#bring-back). A page could change its URL and return to the original address before Artery processed the selection. In the offscreen reproduction, the document and final URL both matched. The previous build accepted the quote. The new [reader](../native/bring_back.blood) checks the [URL change counter](../native/events.blood) on both pages and the [window focus counter](../native/login_focus.blood) during the read. After returning, a change to the draft’s URL also expires the card.

The [WebKit fixture](../tests/detached_quotes.blood.in) took three consecutive Side Trips from a single editor in each of the regular and private models. The second trip followed two links before selecting a passage. [Request counts](../tests/detached_webkit.py) showed one editor load per run and one load for each visited page. After each return the test checked the exact passage, final source path, original editor view and document, text, selection and scroll position. Only an explicit Copy wrote the quote to a test pasteboard.

The fixture also changed each page’s URL twice with `history.replaceState`, simulated a focus change and tested closing the window model. It rejected a canceled read’s late text during a retry and a previous card’s Copy action. These checks used synthetic content offscreen. They do not measure physical shortcut handling, native focus restoration or pasting into a live editor.

[Discard Shelf Item](../native/shelf.blood) uses the [existing WebKit check](../native/sleep.blood) on one page. Artery waits up to 500 ms for a clean reply. The [five-link test](../tests/detached_webkit.blood.in) kept a draft in a modified text area and an audio track playing. The clean item closed once and the two unvisited links stayed unloaded. Artery canceled the discard on a timeout, an error, a change of focus or URL, new input, a capture state change or a switch to another shelf item. The [keyboard test](../tests/detached_keys.blood.in) passed the letter through while canceling a pending discard.

- [Both core runners](results/blood-host/0.119/core.log) passed 316 tests each on Blood 0.0.26. All 17 helper tests passed and the public C interface matched.
- [420 detached checkpoints](results/blood-host/0.119/detached.log) passed, including repeated page loads and the login and extension cases that share these counters.
- [Executable details](results/blood-host/0.119/linkage.txt) cover the locally signed Apple Silicon build.

## 0.120 verification

Artery Blood 0.120.0 (build 105) fixes the [Rewind Window](#rewind-window) notice. The previous count included every saved address without a live view. For example, undoing a sort with three waiting tabs reported three reloads even though the browser requested none. The [layout restore](../core/rewind.blood) now distinguishes the two visible panes from tabs restored to the background and skips entries that were already queued.

The [WebKit test](../tests/detached_webkit.blood.in) used a five-link reading shelf in both regular and private window models. It discarded the first item, moved a tab, swapped panes and adjusted the divider twice. After a further address change and text edit, four Rewinds restored the original order, pane positions, split ratio and active tab. The newer title, address, draft and text selection survived. The first item reopened with its original tab ID and rejected the previous view’s discard reply.

The [loopback server](../tests/detached_webkit.py) counted one additional load of the discarded item per run. The original editor and the other two visited pages each loaded once per run. Neither unvisited item received a request. A separate close-group test reported one visible load and one background restore. The duplicate cleanup test reported one queued tab, and undoing a sort reported no loads.

- [Core checks](results/blood-host/0.120/core.log) passed 318 tests on each Blood 0.0.26 runner, all 17 helper tests and the public C interface comparison.
- [434 detached checkpoints](results/blood-host/0.120/detached.log) include repeated page loads and both shelf runs. They use synthetic content. Physical shortcut handling, visible notice layout and VoiceOver still need a foreground trial.
- [Executable details](results/blood-host/0.120/linkage.txt) record the local Apple Silicon build.

## 0.121 verification

Artery Blood 0.121.0 (build 106) adds **Open in Side Trip** and **⇧⌥Return** to [⌘K actions](../core/palette.blood). The [Blood UI tests](../core/side_trip_tests.blood) cover a typed address, a bookmark, a history entry and a search using the second engine in the results. Ordinary Split View keeps its shortcut. Temporary sign-in windows, existing pairs, local commands and filtered-out actions do not offer the new shortcut.

The [input handler](../native/quote_input.blood) intercepts **⇧⌘B** in the source pane. Previously, the shortcut and the next letter could both pass through before the selection came back. The handler now checks both documents at key-down and dispatch. It holds the following keys during the WebKit read, then waits for the original page to regain focus. A superseding browser shortcut takes only its own following keys. The selection still requires an explicit Copy.

The [offscreen fixture](../tests/detached_keys.blood.in) used the Blood palette, real menu items, synthetic Mac key events and two WebKit views. It opened the source, returned with a quote and checked the draft text, selection and scroll position. The [test server](../tests/detached_webkit.py) recorded one request per document per run. Both regular and private models passed. A changed route, focus loss, timeout, missing selection or full input queue prevented delivery. The test supplied the focus acknowledgement and collected the original events in a stand-in responder. Physical key delivery, VoiceOver and real editor behavior still need a foreground trial.

- [Core checks](results/blood-host/0.121/core.log) passed 320 tests per runner, 17 helper tests and the public C interface comparison on Blood 0.0.26.
- [454 offscreen checkpoints](results/blood-host/0.121/detached.log) include repeated page loads and the four shortcut runs.
- [Executable details](results/blood-host/0.121/linkage.txt) record the local Apple Silicon build.

## 0.122 verification

Artery Blood 0.122.0 (build 107) cancels pending demo sign-in work on a Side Trip. The [form check](../native/practice.blood) looks for a queued link before starting a lookup and checks again before submitting. [Bring Back](../native/bring_back.blood) retires the pending attempt before reading a selection. A returned page needs a fresh choice. This also applies when the original pane was already selected.

The [offline account test](../tests/detached_logins.blood.in) delivered a simulated form reply before and after queuing a Side Trip. Neither order started a lookup. A simulated sent attempt stayed spent. A switch to the original pane canceled a queued Studio approval. Returning with that pane still selected canceled a disposable lookup. One fresh Personal choice completed in the separate offline form. Both documents kept their contents and the unfinished address remained available.

The [keyboard test](../tests/detached_keys.blood.in) changed each live page to a synthetic callback URL and back. In regular and private window models, neither pane allowed a quote during that step. The [local server](../tests/detached_webkit.py) received one request per draft and source in each of four runs. The [search tests](../core/signin_recovery_tests.blood) cover active and parked tabs, closed tabs and layout snapshots. The [history check](../tests/detached_logins.blood.in) kept the original offset of a safe destination when it skipped a sign-in step.

The [URL filter](../core/signin_recovery.blood) recognizes common OAuth, OpenID Connect and SAML parameters. It can miss unfamiliar links, including secrets in paths. The live address remains available for inspection. These checks used synthetic input and a stand-in window. They did not exercise a public provider, personal vault, hardware input or a provisioned passkey.

- [Core checks](results/blood-host/0.122/core.log) passed 322 tests in each runner and 17 helpers. The public C interface matched on Blood 0.0.26.
- [All 464 offscreen checks](results/blood-host/0.122/detached.log) include repeated page loads and the interrupted sign-in cases.
- [Executable details](results/blood-host/0.122/linkage.txt) record the local Apple Silicon build.

## 0.123 verification

Artery Blood 0.123.0 (build 108) keeps a delayed [site popup](../native/children.blood) in the background when you’ve changed panes, started an address edit or have typing waiting for the original page. A WebKit child that already finished can return a result without briefly becoming the selected tab.

The [close rules](../core/popup.blood) apply to both a script closing its own tab and a manual close. If the source moved or closed, the original split partner takes priority over an adjacent unread tab in the same workspace. [Core tests](../core/popup_tests.blood) cover parked workspaces, a new split and Rewind.

The [WebKit fixture](../tests/detached_popup.blood.in) ran seven cases in both regular and private window models, plus a regular workspace move. It used two loopback origins and temporary stores. The [server](../tests/detached_webkit.py) counted 15 draft loads, 15 source loads and 15 popup loads for those trips. No queued shelf link loaded. The editor kept its text, selection and scroll position. After an uninterrupted sign-in, Bring Back returned the selected passage and a link to the source in both window modes.

The [practice form](../native/practice.blood) checks for a pending popup before starting a lookup and again before dispatch. The test delivered simulated form replies on both sides of the split. A [separate login fixture](../tests/detached_logins.blood.in) used a placeholder for a pending child and canceled a queued Studio approval. Tests used synthetic events and a stand-in window. Physical focus, assistive technology, public providers and provisioned passkeys remain unverified.

- Both [Blood 0.0.26 runners](results/blood-host/0.123/core.log) passed 325 tests each. The 17 helper tests passed and the C interface matched.
- [Offscreen results](results/blood-host/0.123/detached.log) include 542 checks, counting repeated document loads.
- [Executable details](results/blood-host/0.123/linkage.txt) record the local Apple Silicon build.

## 0.124 verification

Artery Blood 0.124.0 (build 109) adds [Settings and Home](#settings-and-home), [Page Tools](#page-tools) and the [macOS sandbox printing entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.print).

- Both [Blood 0.0.26 runners](results/blood-host/0.124/core.log) passed 330 tests each. All 17 helper tests passed and the public C interface matched. The two existing large-struct lint notices remain.
- The [Blood UI tests](../core/preferences_tests.blood) exercise pointer and keyboard input at 720 × 440, all three layouts, private-window choices and changes to the active controls.
- The [545 offscreen checks](results/blood-host/0.124/detached.log) include repeated page loads. The [WebKit fixture](../tests/detached_webkit.blood.in) set Home on a local page, reopened the saved profile and checked the portable settings file. It rejected stale tabs and addresses.
- WebKit rendered a screenshot from a synthetic page. The test decoded it, published it once, refused an overwrite and rejected a PDF as PNG. A separate pasteboard received the image and refused a delayed write after a newer copy.
- The fixture created a print operation and sharing picker without presenting them. It used no system clipboard and sent nothing to another app or printer. Live keyboard routing, save dialogs and the macOS print and sharing interactions still need a foreground trial with permission.
- [Executable details](results/blood-host/0.124/linkage.txt) record the local Apple Silicon build.

## 0.125 verification

Artery Blood 0.125.0 (build 110) adds [tab actions, custom tab names and drag reordering](#organize-tabs).

- The [Blood 0.0.26 runners](results/blood-host/0.125/core.log) each passed 336 tests. All 17 helper tests passed and the public C interface matched. The two existing large-struct lint notices remain.
- [Headless input tests](../core/tab_context_tests.blood) sent secondary clicks to a pin, sidebar row and horizontal tab. Each menu stayed inside a 720 × 440 window and operated on the intended tab. Tests also exercised drag targets, folder membership, Rewind, name editing and searching by site title.
- The [546 offscreen checks](results/blood-host/0.125/detached.log) include repeated page loads. A [WebKit fixture](../tests/detached_webkit.blood.in) renamed and reordered a queued tab beside a loaded page. The foreground page stayed selected, the queued tab acquired no web view and the saved session restored the label and order.
- The [executable details](results/blood-host/0.125/linkage.txt) cover the local Apple Silicon build. Physical secondary clicks, trackpad drags, accessibility and the live Mac menu remain unverified.

## 0.126 verification

Artery Blood 0.126.0 (build 111) adds [local address suggestions](#address-suggestions) to the toolbar and New Tab.

- Both [Blood 0.0.26 runners](results/blood-host/0.126/core.log) passed 344 tests each. The 17 helper tests passed. The public C interface matched. The two existing large-struct lint notices remain.
- [Headless input tests](../core/location_tests.blood) cover the two editors in all three layouts, pointer selection, keyboard completion and Undo, Escape, literal Return, destination shortcuts, alias matching, workspace switches, private isolation and a disappearing selection. A synthetic 1,000-bookmark library exercised index reuse with ⌘K.
- The [547 offscreen checks](results/blood-host/0.126/detached.log) include repeated page loads. A [WebKit fixture](../tests/detached_webkit.blood.in) delivered the letters of a tab title, Down and Return in a single input batch. Artery resolved the matching background tab once. The fixture stopped before switching, with only the original web view loaded. It also exercised suggestion settings through export, import, reset and profile reopen.
- The [local executable](results/blood-host/0.126/linkage.txt) uses system WebKit. No browser window was shown. Real keyboard and trackpad input, VoiceOver and placement over a live website still need a user-approved interaction pass.

## 0.127 verification

Artery Blood 0.127.0 (build 112) adds [Saved Sessions](#saved-sessions). Each named layout belongs to the regular profile that saved it.

- The two [Blood 0.0.26 runners](results/blood-host/0.127/core.log) each passed 352 tests. The 17 helpers passed, the public C interface matched and only the existing two large-struct notices remained.
- [Headless tests](../core/named_sessions_tests.blood) cover repeated restores with fresh IDs, selection across filters, partial pairs, session editing, name collisions, workspace limits, skipped handoffs, privacy and stale actions.
- The [554 offscreen checks](results/blood-host/0.127/detached.log) include repeated page loads. A [WebKit fixture](../tests/detached_webkit.blood.in) saved 100 tabs, checked profile isolation, damaged a disposable primary file and reopened its recovery copy. Opening the saved set created two live panes and kept the original editor. A separate queue action left the active page unchanged. The [local server](../tests/detached_webkit.py) counted one request each for the editor and the visible pair and none for the other 98 pages. Removing the session survived another restart with the open tabs retained.
- The [local executable](results/blood-host/0.127/linkage.txt) uses system WebKit. No visible browser windows opened. Live keyboard shortcuts, VoiceOver and actual menu interaction remain unverified.

## 0.128 verification

Artery Blood 0.128.0 (build 113) adds [personal keyboard shortcuts](#personal-keyboard-shortcuts). The editable commands use the same menu catalog as the Mac host.

- Both [Blood 0.0.26 runners](results/blood-host/0.128/core.log) passed 357 tests each, including the editor at 720 × 440, typed modifier names, conflict handling, reset and import validation. The 17 helper tests and public C interface check passed. Lint reported two existing large-struct notices.
- The [557 offscreen checks](results/blood-host/0.128/detached.log) include repeated page loads. A [detached AppKit menu](../tests/detached_keys.blood.in) received a synthetic ⇧⌘D after assignment in Blood UI. Its selected command pinned the intended tab. Changing menu owners restored the private defaults. A [separate profile fixture](../tests/detached_webkit.blood.in) saved and reopened the settings after reassigning a default shortcut.
- The [local executable](results/blood-host/0.128/linkage.txt) uses system WebKit. No foreground windows opened. Physical keyboards, alternate layouts, macOS global overrides and VoiceOver remain unverified.

## 0.129 verification

Artery Blood 0.129.0 (build 114) adds [Reading List](#reading-list) to regular profiles. It also adds two commands to the shortcut editor, bringing the editable total to 54.

- Each [Blood 0.0.26 runner](results/blood-host/0.129/core.log) passed 364 tests. The 17 helper tests and public C interface check passed. [Model tests](../core/reading_tests.blood) covered a full 500-entry list, note editing, offline text, small-window menus, removal and undo, and a Side Trip request tied to the original page.
- The [571 offscreen checks](results/blood-host/0.129/detached.log) include repeated loads. With a [local test server](../tests/detached_webkit.py), saving and queuing the sleeping page made zero requests for it. A stale address was rejected. After an interrupted write, [reopening the profile](../tests/detached_webkit.blood.in) recovered the note and completion state.
- [Bring Back](../tests/detached_quotes.blood.in) saved the selected passage and final source on explicit request, left the isolated clipboard unchanged and reloaded both from the same profile. A stale ticket and a private window saved nothing.
- The [executable](results/blood-host/0.129/linkage.txt) uses system WebKit. No foreground windows opened. Physical shortcuts, window focus, text clipping and VoiceOver still need a live check.

## 0.130 verification

Artery Blood 0.130.0 (build 115) adds [Site Controls](#site-controls) and makes it the 55th command available in the shortcut editor.

- Each [Blood 0.0.26 runner](results/blood-host/0.130/core.log) passed 368 tests. The 17 helper tests and public C interface check passed. [Blood UI tests](../core/site_controls_tests.blood) exercised all three layouts, both sides of a split, the close button, Escape and unchanged web content bounds at 720 × 440.
- The [577 offscreen checks](results/blood-host/0.130/detached.log) include repeated page loads. The [detached fixture](../tests/detached_webkit.blood.in) used two regular profile models and a private model. It changed and reset WebKit zoom, rejected a replay after a profile change, suspended and resumed media, changed a page block without granting access and read the matching site group on demand.
- The [host](../native/site_controls.blood) consumes each [panel action](../core/site_controls.blood) once. A route round trip, a document change or a tab round trip invalidated a pending removal review before confirmation. These checks exercised the review boundary. They did not present or accept a native sheet.
- [Linkage](results/blood-host/0.130/linkage.txt) confirms system WebKit. No foreground windows opened. Live focus, hardware capture, visual clipping, VoiceOver and confirmation sheet interaction remain unverified.

## 0.131 verification

Artery Blood 0.131.0 (build 116) adds [Media Center](#media-center) and the 56th command in the shortcut editor.

- Both [Blood 0.0.26 runners](results/blood-host/0.131/core.log) passed 372 tests each. The 17 helper tests and public C interface check passed. The [panel tests](../core/playback_tests.blood) used a simulated 720 × 440 window, clicked the controls and navigated a list of 100 synthetic rows with four visible at a time.
- The [587 offscreen checks](results/blood-host/0.131/detached.log) include repeated page loads. In regular and private test windows, the [WebKit fixture](../tests/detached_webkit.blood.in) played three silent looping tracks. Solo kept one playing and suspended a peer. Reopening the panel and resuming the group left the individually suspended player untouched. The [server](../tests/detached_webkit.py) recorded only one request per playing page in each window.
- The [host](../native/playback.blood) switched to the player in a parked workspace with no extra load. Tests exercised the playback query and reply collector using a stand-in for the window. They covered timeout, replay and stale document, route and profile changes. The tests did not exercise AppKit window lookup, physical shortcuts, audible output, hardware media keys or VoiceOver.
- [Linkage](results/blood-host/0.131/linkage.txt) confirms system WebKit. No foreground browser windows opened.

## 0.132 verification

Artery Blood 0.132.0 (build 117) adds [Find Across Tabs](#find-across-tabs).

- Both [Blood 0.0.26 runners](results/blood-host/0.132/core.log) passed 376 tests each, plus 17 Python helper tests and the public C interface check. [UI tests](../core/across_tests.blood) cover 100 results at 720 × 440, stale clicks, query dismissal and shortcut migration.
- [609 offscreen checks](results/blood-host/0.132/detached.log) include repeated loads. In regular and private models the [fixture](../tests/detached_webkit.blood.in) searched nine live pages in two batches, left 96 tabs cold and checked a real WebKit Find match. The regular model moved a result to a second workspace. Editing the phrase, changing the route, removing the text and timing out all prevented stale jumps.
- [Synthetic keyboard input](../tests/detached_keys.blood.in) exercised ⇧⌘F followed by two identical letters. [Linkage](results/blood-host/0.132/linkage.txt) confirms system WebKit. Foreground focus, visual placement over a live website and scrolling to a result still need a visible Mac test.

## 0.133 verification

Artery Blood 0.133.0 (build 118) adds [Research Notebooks](#0133-verification).

- Both [Blood 0.0.26 runners](results/blood-host/0.133/core.log) passed 382 tests each. All 17 helper tests and the public C interface check passed. [Notebook tests](../core/notebook_tests.blood) cover the 720 × 440 picker, reorder controls, limits, undo, Markdown output and stale clicks.
- The [625 offscreen checks](results/blood-host/0.133/detached.log) include repeated page loads. The [writing fixture](../tests/detached_quotes.blood.in) collected three passages without changing the draft, selection, scroll position or isolated clipboard. It checked annotations, source resolution, reordering, copying, recovery and profile isolation. The [Reading List fixture](../tests/detached_webkit.blood.in) combined a live source and a saved note without waking the second page.
- The [Blood host](../native/notebooks.blood) rechecks each source before adding it. [Linkage](results/blood-host/0.133/linkage.txt) shows system WebKit. Actual foreground focus, keyboard routing, VoiceOver and pasting into third-party editors still need a visible test.

## 0.134 verification

Artery Blood 0.134.0 (build 119) adds [search, opt-in history and retry to Downloads](#downloads-and-uploads).

- The [Blood 0.0.26 runners](results/blood-host/0.134/core.log) passed 387 tests each, with 17 helper tests and the public C interface check. The [new tests](../core/download_history_tests.blood) exercise keyboard filtering in a 720 × 440 window, stable selection, confirmations, history bounds, request eligibility and invalid records.
- The [628 offscreen checks](results/blood-host/0.134/detached.log) include repeated page loads. The [local WebKit fixture](../tests/detached_webkit.blood.in) requested a truncated response and a complete file. The former left neither a destination nor a history entry. The latter preserved the exact bytes through profile restart, recovery from a damaged primary, entry removal and disabling history. A private model refused to enable recording.
- The [host](../native/download_library.blood) requests a fresh transfer through system WebKit. See [linkage](results/blood-host/0.134/linkage.txt). These tests exercise GET and history handling offscreen. They substitute the destination choice and Finder. An actual HTTPS Retry click, the Mac save sheet and Finder selection after reopening a sandboxed app still need foreground verification.

## 0.135 verification

Artery Blood 0.135.0 (build 120) adds [Tab Overview](#tab-overview). [Light](results/blood-host/0.135/overview-light.png) and [dark](results/blood-host/0.135/overview-dark.png) show synthetic titles and fallback icons rendered by Blood UI in a headless surface.

- [Both Blood 0.0.26 runners](results/blood-host/0.135/core.log) passed 392 tests each. All 17 helper tests passed and the C interface matched. [Core tests](../core/overview_tests.blood) use 1,000 tabs at three sizes, including 720 × 440. They also check selected text after Escape, hidden marks, naming a folder and private session restrictions.
- [636 offscreen checks](results/blood-host/0.135/detached.log) include repeated page loads. With one WebKit editor and 99 dormant tabs, grouping 79 loaded no pages. Selecting a page in the other workspace loaded just that destination. Returning preserved the editor, text, selection and scroll. The private shortcut test retained both initial digits. Compact mode retrieved a parked pin from cache without opening a page.
- [Linkage](results/blood-host/0.135/linkage.txt) covers the local Apple Silicon build. Foreground shortcuts, VoiceOver, real trackpad motion and live resizing need verification.

### Tab Overview timing

The [measurement](results/blood-host/0.135/overview.blood.in) uses a release build, an 1180 × 760 headless Blood surface and synthetic metadata for six live tabs plus waiting pages. Opening includes building the index, focusing the field and preparing the frame. Filtering includes committing the single string “Design” and preparing the next frame. Each query selected the correct first match and returned half the tabs. The filtered scene had 476 nodes in both runs.

| Tabs | Open, median / p95 / max (ms) | Filter, median / p95 / max (ms) |
| --- | --- | --- |
| 100 | 0.418 / 0.558 / 0.643 | 0.300 / 0.388 / 0.412 |
| 1,000 | 0.869 / 0.992 / 1.053 | 0.328 / 0.400 / 0.432 |

[All samples](results/blood-host/0.135/overview.csv) include six warmups per size, followed by 50 recorded trials. The table excludes warmups and uses nearest-rank p95. This measures local frame preparation only. It excludes system key delivery, icon decoding, WebKit, presentation and display latency. Other builds ran concurrently. No comparison with other browsers is implied.

To repeat, use the temporary build in `scripts/check-webkit.sh`. Copy the measurement into its app directory as `bench.blood`. In the temporary main, replace the loopback work beginning at `let path = apple_string(root)` with calls to `native_class()`, `bench_overview(100)`, `bench_overview(1000)` and `check_background(app)` under the existing capabilities. Build with `--release` and invoke the detached test binary in the isolated harness, skipping its HTTP request expectations. Lines beginning with `OV` give the five CSV columns in order.

## 0.136 verification

Artery Blood 0.136.0 (build 121) adds the [workspace chooser](#workspace-chooser). See the [light chooser](results/blood-host/0.136/workspace-light.png) and [dark destination list](results/blood-host/0.136/workspace-dark.png) drawn by Blood UI with sample data.

Both [core runners](results/blood-host/0.136/core.log) passed 397 tests each. Coverage includes name collisions, moving a background pin, stale workspace and profile requests, address drafts and the eight-workspace limit. The active workspace ID is now saved with the archive. When loading an older archive, Artery picks an unused ID. The public C interface stayed the same. See [executable linkage](results/blood-host/0.136/linkage.txt).

The [windowless checks](results/blood-host/0.136/detached.log) include a loopback editor, 99 parked pages, a workspace move, a rename and Rewind. The editor kept its draft, selection and scroll position. The server received one request for the editor and none for the parked pages. A separate restart fixture checked workspace order with a gap in the IDs. Physical dragging, native keyboard delivery and VoiceOver still need a foreground run.

## 0.137 verification

Artery Blood 0.137.0 (build 122) adds [Quick Links](#quick-links) and [Search Library](#search-library). The [New Tab grid](results/blood-host/0.137/quick-links.png) and the [light](results/blood-host/0.137/library-light.png) and [dark](results/blood-host/0.137/library-dark.png) Library panels use synthetic data rendered by Blood UI offscreen.

Both [core runners](results/blood-host/0.137/core.log) passed 402 tests each, including a 10,000-bookmark search, selection limits, stale actions, shortcut migration and private isolation. The C interface check and 17 helper tests passed. [Linkage](results/blood-host/0.137/linkage.txt) shows system WebKit.

The [651 windowless checks](results/blood-host/0.137/detached.log) include repeated page loads. A live editor retained its draft, selection and scroll while a mixed selection was copied to a private test pasteboard, queued and added to a notebook. The fixture saw a single editor request and no request for the queued sites. A separate profile test reopened Quick Links and Retina icon data only in their original profile. These checks do not establish foreground focus, actual pointer behavior or VoiceOver output.

## 0.138 verification

Artery Blood 0.138.0 (build 123) adds [workspace styles and swipes](#workspace-styles-and-swipes). The [workspace editor](results/blood-host/0.138/workspace-light.png), [chooser](results/blood-host/0.138/workspace-dark.png) and [sidebar](results/blood-host/0.138/workspace-sidebar.png) are offscreen Blood UI renders using sample tabs and bundled artwork.

Both [core runners](results/blood-host/0.138/core.log) passed 407 tests each. The new tests cover pointer and keyboard input, simultaneous name and style changes, private windows, closed workspaces, invalid style values and cancelled or stale gestures. All 17 helper tests passed. The public C interface matched the fixture. Two existing lint advisories concern the size of copies in the login preview. [Linkage](results/blood-host/0.138/linkage.txt) records the local arm64 build.

The [654 windowless checks](results/blood-host/0.138/detached.log) include repeated page loads. A simulated round trip between two workspaces kept both WebKit views, a live editor’s draft, selection and scroll position. The queued page stayed unloaded. A profile restart restored workspace styles and the gesture preference. A separate event fixture checked the sidebar boundary, wheel input, momentum and window teardown. A physical trackpad, foreground keyboard focus and VoiceOver remain untested in this build.

## 0.139 verification

Artery Blood 0.139.0 (build 124) adds [sidebar controls](#sidebar) and an on-demand [File Shelf](#file-shelf). The screenshots above use Blood UI with synthetic tabs, icon samples and filenames. The host drew the views offscreen without macOS window controls. No foreground tests ran.

Both [core runners](results/blood-host/0.139/core.log) passed 415 tests each. They cover the collapsed and expanded folder geometry, drag targets with six pins, private windows, keyboard access, live capture controls on the simplified start page and the 720 × 440 minimum layout. The public C interface matched the fixture and all 17 helper tests passed.

The [659 windowless checks](results/blood-host/0.139/detached.log) include repeated page loads. A 100-tab session kept the active tab in view through a density change. A synthetic profile retained shortcut order after restart. A local WebKit download reached the shelf and survived a workspace switch. Clearing the shelf retained the original file. During the same-process private pasteboard test macOS logged sandbox extension consumption failures. The sample file was accessible to the test process and the checks passed. This does not establish that transfers between apps work. Finder, physical drags into a site, keyboard focus and VoiceOver need separate interactive verification.

## 0.140 verification

Artery Blood 0.140.0 (build 125) adds a [resizable sidebar and icons-only layout](#sidebar). These [expanded](results/blood-host/0.140/sidebar-start.png) and [collapsed](results/blood-host/0.140/sidebar-hover.png) examples use an 880 × 520 window with synthetic tabs and sample icons. Blood UI rendered them offscreen without macOS window controls.

Both [core runners](results/blood-host/0.140/core.log) passed 418 tests each, including six pins and 100 tabs at five widths, legacy preference loading and keyboard commands. All 17 helper tests passed. The public C interface matched the fixture. The compiler reported two existing large-copy advisories in login code. The [standalone executable](results/blood-host/0.140/linkage.txt) links to system WebKit.

The [662 offscreen checks](results/blood-host/0.140/detached.log) include repeated page loads. Simulated divider events resized both live WebKit panes in step with the Blood headers and saved one revision on release. The checks also covered canceling on focus loss, ignoring a reset behind an overlay, accessibility increments, resetting the width and restoring the profile. The same-process File Shelf test passed with sandbox extension warnings. Physical dragging, cross-app transfers, keyboard focus and VoiceOver remain unverified. No foreground window opened.

## 0.141 verification

Artery Blood 0.141.0 (build 126) adds [Snooze Tab](#snooze-tabs). The [start page](results/blood-host/0.141/sidebar-start.png) shows seven sample tabs after snoozing one of eight. Blood UI rendered these examples offscreen without macOS window controls.

Both [core runners](results/blood-host/0.141/core.log) passed 422 tests each. All 17 helper tests passed and the public C interface matched the fixture. The [executable](results/blood-host/0.141/linkage.txt) links to system WebKit. Two existing large-copy advisories remain in login code.

The [670 windowless checks](results/blood-host/0.141/detached.log) include repeated page loads. A synthetic profile kept a timer across restart. The picker accepted an early return and a changed time and rejected a stale request. Local WebKit pages with edits or playing media stayed open. The clean tab returned without another request or a focus change. These tests drove the picker and live page checks separately. Real menu clicks, system sleep, focus and VoiceOver remain unverified. The same-process File Shelf check passed with sandbox extension warnings. No foreground windows opened.

## 0.142 verification

Artery Blood 0.142.0 (build 127) adds [opt-in pin previews](#pin-previews). The examples use a local WebKit timetable, sample titles, a sample host and synthetic icons. Blood UI rendered these views offscreen without macOS window controls.

Both [core runners](results/blood-host/0.142/core.log) passed 425 tests each. All 17 helper tests passed and the C interface matched the fixture. The [executable](results/blood-host/0.142/linkage.txt) links to system WebKit. Two existing large-copy advisories remain in login code.

The [678 windowless checks](results/blood-host/0.142/detached.log) include repeated page loads. The pin fixture checked actual timetable pixels in both sidebar layouts, release on pointer exit, revocation, focus loss, timeout and document replacement. A cold tab, a password form and an edited text area produced no picture. An additional isolated run mounted the background WebKit view hidden in an unattached parent view. The timetable still reached both layouts. The server saw one request for each of the three test pages.

The File Shelf pasteboard checks passed with two sandbox extension warnings. The fixtures simulate focus and pointer events. Live window interaction and VoiceOver remain untested for this change.

## 0.143 verification

Artery Blood 0.143.0 (build 128) adds [direct sidebar selection](#select-tabs-in-the-sidebar). The five examples were rendered offscreen with Blood UI, sample sites and synthetic icons. They omit macOS window controls.

- Both [Blood runners](results/blood-host/0.143/core.log) passed 431 tests each, including selection ranges, private isolation, stale requests, confirmation and Rewind. All 17 helper tests passed. The public C interface matched its fixture. The [app](results/blood-host/0.143/linkage.txt) links to system WebKit.
- All [681 windowless checks](results/blood-host/0.143/detached.log) passed, including repeated page loads. Command and Shift clicks crossed separate input batches in both sidebar layouts. Four tabs reached the folder picker and Tab Overview while the live editor stayed in place and the other pages stayed dormant.
- In separate regular and private fixtures, the selected close removed two dormant tabs. Both live editors, the unfinished New Tab query and unselected pages stayed open. One Rewind brought the closed tabs back without a reload. The nested editor kept its text and selection.
- The two existing login code copy advisories and the isolated File Shelf pasteboard sandbox warnings remain. Physical pointer events, live window focus and VoiceOver still need a foreground check.

## 0.144 verification

Artery Blood 0.144.0 (build 129) adds [shared tab sets](#shared-tab-sets) and floats the [File Shelf](#file-shelf) on New Tab. The [start page](results/blood-host/0.144/sidebar-start.png) and other examples above use synthetic pages and icons in offscreen Blood UI. Native window controls do not appear in these renders.

- Each [Blood runner](results/blood-host/0.144/core.log) passed 438 tests. The 17 helpers passed and the public C interface matched its fixture. The [standalone executable](results/blood-host/0.144/linkage.txt) links to system WebKit.
- All [685 windowless checks](results/blood-host/0.144/detached.log) passed, including repeated page loads. The shared set fixture saved only checked links, refused to overwrite a file and opened the reviewed snapshot in a separate workspace model even when the file changed on disk. No external sites were loaded. Private windows, stale profiles and invalid files were rejected.
- In a detached native view the file drag target stayed aligned after widening the sidebar, switching to icons and docking the shelf below a website. Blood UI tests covered the smallest window, empty and full shelves and all three layouts.
- The two existing login copy advisories and private pasteboard sandbox warnings remain. Native Save and Open dialogs, cross-app dragging, live website navigation from a shared file and VoiceOver still need a foreground trial.

## 0.145 verification

Artery Blood 0.145.0 (build 130) simplifies [sidebar hover](#sidebar) and adds [Presentation Mode](#0145-verification). The [light](results/blood-host/0.145/sidebar-start.png), [dark](results/blood-host/0.145/sidebar-night.png) and [File Shelf](results/blood-host/0.145/sidebar-shelf.png) images are offscreen Blood UI renders with sample tabs.

- Both [Blood runners](results/blood-host/0.145/core.log) passed 446 tests each. All 17 helper tests passed. The C interface matched the fixture. The [arm64 executable](results/blood-host/0.145/linkage.txt) links system WebKit.
- [690 windowless checks](results/blood-host/0.145/detached.log) include repeated loads. Three isolated WebKit pages exercised presentation order, the hidden native view, delayed controls, a background navigation and original tab and shelf restoration.
- These checks use no visible browser windows. Foreground menu handling, accessibility, a real meeting share and its transition frames need hands-on testing. The build remains ad hoc signed and unnotarized. Use synthetic data.

## 0.146 verification

Artery Blood 0.146.0 (build 131) adds [Open on Phone](#open-on-phone). The [address review](results/blood-host/0.146/phone-review.png) and [scan view](results/blood-host/0.146/phone-code.png) use synthetic data and the existing sidebar.

- Both [Blood runners](results/blood-host/0.146/core.log) passed 450 tests each. The 17 helper tests passed. The C interface matched the fixture. Tests covered pin actions, command search, paging the entire address, changed bookmarks and private windows. The Page Tools panel fit at 720 × 440 points with the extra action.
- [692 offscreen checks](results/blood-host/0.146/detached.log) include repeated loads. A WebKit tab stayed in the background. The host rejected a changed URL, provisional navigation and a changed route. A private test pasteboard and a QR reader recovered all the bytes of a link containing an escaped space, encoded characters, query and fragment.
- A separate Vision check read the 40-byte cleaned link from rendered pixels. The first dense sample failed to scan. After increasing its size, Vision read all 2,032 bytes of the [long example](results/blood-host/0.146/phone-long.png) from the original 1,440 × 880 pixel frame. This does not establish physical camera reliability.
- [Linked frameworks](results/blood-host/0.146/linkage.txt) include system WebKit and Core Image. All checks ran without activating a browser window. Physical devices, VoiceOver and foreground menu interaction remain untested.

## 0.147 verification

Artery Blood 0.147.0 (build 132) adds [Capture Full Page](#capture-full-page). The samples show a fictional receipt rendered in a windowless view.

- Both [Blood runners](results/blood-host/0.147/core.log) passed 455 tests each. The 17 helper tests passed and the C interface matched the fixture. Tests cover reverse drags, cancellation, stale events, zoom, minimum window size, command search and sign-in callback filtering.
- [694 windowless checks](results/blood-host/0.147/detached.log) include repeated page loads. A 2,400-point WebKit document retained its header and footer. A cropped 600 × 4,500 PNG went through a private clipboard and the save path. Every pixel of a partially cropped cover stayed opaque black, including where a frame crossed it. Changing the route prevented a delayed save.
- [Linkage](results/blood-host/0.147/linkage.txt) uses system WebKit and Core Graphics. Physical pointer input, native Save panel interaction, VoiceOver and live sites remain unverified for this feature.

### Command speed with 100 tabs

On an M1 Pro with macOS 27.2.1, a release build of 0.147 searched a synthetic library of 10,000 bookmarks and 512 visits. These measurements include command processing and, where indicated, an offscreen Blood UI layout. They exclude WebKit navigation and drawing to the screen. A build was running in parallel, so use these as workload examples. A controlled regression test would need repeated runs with the same system load.

| Task | Samples | Median | 95th percentile |
| --- | ---: | ---: | ---: |
| [Search 100 tabs in five workspaces](results/blood-host/0.147/search147.txt), model only | 101 | 0.042 ms | 0.263 ms |
| Search 1,000 tabs, model only | 101 | 0.324 ms | 1.218 ms |
| [Final keystroke through tab selection during a profile save](results/blood-host/0.147/switch147.txt), with layout | 31 | 0.383 ms | 0.492 ms |

The [first bookmark search](results/blood-host/0.147/library147.txt) after restoring the library took a median 3.01 ms from opening ⌘K through dispatching the selected URL. A repeated search took 0.97 ms. Each condition included 11 trials after two warmups. The harness supplies two text events and Return. The timings exclude profile setup, human typing time and the website response.

Run `scripts/bench-workspace-search.sh` and `scripts/bench-checkpoint.sh`, then use `scripts/bench-checkpoint.sh --search` for the library trial. The tab selection column measures time from dispatching a due save through laying out the target tab. For bookmark lookup subtract `setup_ns` from `total_ns`. These checks use disposable profiles. Earlier [0.146 search](results/blood-host/0.147/search146.txt) and [tab selection](results/blood-host/0.147/switch146.txt) samples are included separately.

## 0.148 verification

Artery Blood 0.148.0 (build 133) adds [Volume Mixer](#volume-mixer) to ⌘K and [Media Center](results/blood-host/0.148/center.png). Screenshots use sample titles.

- Both [Blood runners](results/blood-host/0.148/core.log) passed 457 tests each. All 17 helper tests passed. The C interface matched the fixture. Pointer and keyboard tests exercised clicks, drag previews, both limits, mute, restore and a tab replacement mid-drag.
- [695 windowless checks](results/blood-host/0.148/detached.log) include repeated page loads. In regular and private windows, three silent players continued playing while the hidden tab changed level. A new video picked up the scale, reset respected a site edit, a MediaStream stayed unchanged and a route change canceled a stale request.
- [Linkage](results/blood-host/0.148/linkage.txt) uses system WebKit. We measured element levels and playback state. Audible output, physical input, VoiceOver and third-party players remain unverified.

## 0.149 verification

Artery Blood 0.149.0 (build 134) adds [Page Watches](#page-watches) and lowers the [download size review threshold](#download-size) to 5 MB. The screenshots above use sample prices and labels.

- Both [Blood runners](results/blood-host/0.149/core.log) passed 460 tests each. All 17 helper tests passed. The C interface matched the fixture. Tests cover price parsing, crossing a limit, text matches, failure handling, keyboard input and stale panel actions.
- [701 windowless checks](results/blood-host/0.149/detached.log) include repeated page loads. Local WebKit fixtures exercised a public price check, private live updates, form exclusion, route changes and delayed replies after watch removal and actual tab closure. No cookies or referrer reached the public checks. Private watches made no additional requests.
- [Linkage](results/blood-host/0.149/linkage.txt) uses system WebKit. ImageIO decoded all eight wallpapers at original dimensions, both wordmarks and the thumbnails. The fixtures used a controlled clock for intervals. Live shopping sites, physical input and VoiceOver remain unverified.

## 0.150 verification

Artery Blood 0.150.0 (build 135) adds [Reader Settings](#reading-an-article) and [Site Styles](#site-styles). The screenshots use a local article in detached WebKit and synthetic data in windowless Blood UI scenes.

- Both [core runners](results/blood-host/0.150/core.log) passed 462 tests each. All 17 helper tests passed and the public C interface matched the fixture.
- The [704 detached assertions and page loads](results/blood-host/0.150/detached.log) include preserving article structure, refusing short pages, navigating by section, adjusting type without losing position, returning to the original page and preserving an author stylesheet across reset. Two regular models and a private window model exercised site controls. A settings transfer and a profile restart preserved both kinds of preferences.
- The [signed app](results/blood-host/0.150/linkage.txt) links system WebKit. Foreground interaction, real-world article coverage, screen reader behavior and performance on this build remain unmeasured.

## 0.151 verification

Artery Blood 0.151.0 (build 136) adds [Product Reviews](#0151-verification) and [Compare Products](#0151-verification). [Light](results/blood-host/0.151/compare.png), [dark](results/blood-host/0.151/compare-dark.png) and [small-window](results/blood-host/0.151/reviews.png) examples use synthetic listings in offscreen Blood UI.

- Both [Blood runners](results/blood-host/0.151/core.log) passed 466 tests each. All 17 helper tests passed and the public C interface matched. Four existing lint advisories remain.
- The [714 detached checks and page loads](results/blood-host/0.151/detached.log) include two runs of four local listings, in regular and private windows. Artery read JSON-LD and Open Graph, declined ambiguous metadata and a password form, invalidated an edited route and ignored a late callback. The fixture checked the outgoing address without submitting it to a provider.
- [Core tests](../core/products_tests.blood) cover mixed currencies, ties, inactive offers, hidden selections, keyboard and pointer controls and all four destinations. The [signed host](results/blood-host/0.151/linkage.txt) uses system WebKit. Live provider pages, retailer coverage, accessibility on a physical Mac and end-to-end foreground interactions still need verification.

## 0.152 verification

Artery Blood 0.152.0 (build 137) adds [Link Rules](#link-rules). The screenshots show the offscreen Blood interface with sample profiles.

- Both [Blood runners](results/blood-host/0.152/core.log) passed 471 tests each. All 17 helper tests passed and the public C interface matched its baseline.
- The [717 detached checks and page loads](results/blood-host/0.152/detached.log) include synthetic Mac link events, a legacy profile index, a rename and reopen, blocked delivery, mixed origins, later arrivals and removal during a burst. No default browser settings changed.
- A separate [capacity check](results/blood-host/0.152/capacity.log) created rules through the command palette and native handler. It accepted 256 simulated app links, rejected the overflow event and kept 32 links in order for each of eight profiles. It made no page requests.
- [Core tests](../core/link_rules_tests.blood) cover the keyboard flow, the 64-rule limit, stale edits, private windows and batches across workspaces. Launch Services, live window focus and real inter-app handoff still need a separate visible test.

## 0.153 verification

Artery Blood 0.153.0 (build 138) adds [Download Folders](#download-folders). Screenshots use synthetic names in an offscreen Blood window.

- Both [Blood runners](results/blood-host/0.153/core.log) passed 477 tests each. All 17 helper tests passed. The public C interface matched its baseline.
- [720 offscreen checks and page loads](results/blood-host/0.153/detached.log) include [folder choices and restart](../tests/detached_webkit.blood.in) in a temporary profile. The folder tests supply synthetic response and file URLs, verify the directory selected for the Mac Save sheet and exercise stale decisions, changes, removal, filename conflicts and private isolation.
- [Core tests](../core/download_folders_tests.blood) cover keyboard selection, cancellation, profile storage, capacity and legacy history. The visible system Save panel, actual folder availability and cross-app focus still need a foreground check.

## 0.154 verification

Artery Blood 0.154.0 (build 139) adds [Tab Archive](#tab-archive). The examples above use synthetic tabs in offscreen Blood windows.

- Both [Blood runners](results/blood-host/0.154/core.log) passed 485 tests each. All 17 helper tests passed. The public C interface matched its baseline.
- [723 offscreen checks and page loads](results/blood-host/0.154/detached.log) include [archiving and restoring 100 links](../tests/detached_webkit.blood.in) across a restart without loading any pages. A separate WebKit test retained a form and playing media, ignored an interrupted check and released only a clean page.
- In the 100-tab checkpoint test, two paired saves wrote 78,160 JSON bytes with idle timestamps and archive metadata, up from 72,104 in 0.153. The save count stayed the same.
- [Core tests](../core/tab_archive_tests.blood) cover age boundaries, protected tabs, filtering, keyboard actions, stale selection, recovery, removal and capacity. Native menu focus and real conferencing apps still need a foreground check.

## 0.155 verification

Artery Blood 0.155.0 (build 140) adds [Pinned Windows](#pinned-windows). The examples use offscreen Blood UI and synthetic pins.

- Both [Blood runners](results/blood-host/0.155/core.log) passed 491 tests each. All 17 helper tests passed and the public C interface matched the baseline. The [pin tests](../core/pin_windows_tests.blood) cover workspace switching, selection, pin homes, stale clicks, private mode and keyboard handling.
- The [729 offscreen checks and page loads](results/blood-host/0.155/detached.log) include a [live WebKit editor](../tests/detached_links.blood.in). The same document and observer survived the move with one navigation commit, the original draft, both selection endpoints and the scroll position intact. The test rejected stale tickets, replacement views, other profiles and active capture.
- A cold pin loaded once in its own WebKit store after the blocking rules were ready. The original workspace stayed selected. Native window focus, shortcut delivery, resizing and VoiceOver still need a foreground check.

## 0.156 verification

Artery Blood 0.156.0 (build 141) adds [Picture in Picture](#picture-in-picture).

- Each [Blood runner](results/blood-host/0.156/core.log) passed 496 tests. All 17 helper tests passed and the public C interface matched the baseline. The [video tests](../core/picture_tests.blood) include site limits, stale clicks, profile separation and returning across workspaces.
- The [734 offscreen checks and page loads](results/blood-host/0.156/detached.log) include [a detached WebKit page](../tests/detached_webkit.blood.in) with simulated playback and player responses. They cover a delayed opening after cancellation, multiple videos, an existing player, site opt-out, a history change and forgetting a site across restarts.
- A separate [hidden test](results/blood-host/0.156/hidden-video.log) decoded a local H.264 video with silent audio. WebKit reported the standard Picture in Picture API enabled. Return to Video restored the original WebKit view from another workspace with one navigation commit. The system player was simulated in both tests. Opening and closing the real system window, focus, automatic transitions on live sites and VoiceOver still need foreground testing.

## 0.157 verification

Artery Blood 0.157.0 (build 142) adds [Price Tracker](#0157-verification).

- Both [Blood runners](results/blood-host/0.157/core.log) passed 501 tests each. The 17 helper tests and public C interface check passed. [Core tests](../core/price_tests.blood) cover amount parsing, product identity, retention limits, profile and site boundaries, keyboard actions and duplicate submissions.
- The [740 offscreen checks and page loads](results/blood-host/0.157/detached.log) include [synthetic WebKit listings](../tests/detached_webkit.blood.in). A price change during confirmation required a new review. SKU, seller and currency changes did not trigger a drop. A restock triggered a notice and a route change invalidated an outstanding reading.
- A second visit after restarting the profile reported a drop from USD 79.99 to USD 72.49. Removal survived another restart. Real store coverage, visible notification timing and VoiceOver need separate checks.
- A separate offscreen WebKit check used saved product metadata from [Keychron](https://www.keychron.com/products/keychron-q1-pro-qmk-via-wireless-custom-mechanical-keyboard) and [Apple](https://www.apple.com/shop/buy-mac/macbook-air). Artery matched the price, currency and SKU for all 17 distinct Keychron variant links. It declined to record a single price for the group URL and the MacBook Air price range. The test excluded store scripts, shopping sessions and checkout. It measures those two snapshots only.

## 0.158 verification

Artery Blood 0.158.0 (build 143) adds [regular windows](#regular-windows) and tab transfers. Shopping commands, Research Notebooks and Presentation Mode were removed from the browser interface. Existing notebook and price records stay on disk. Side Trips, File Shelf and Reader remain available.

- Both [Blood runners](results/blood-host/0.158/core.log) passed 505 tests each with Blood 0.0.26. The helper suites passed 17 tests and the public C declarations matched the baseline. Four existing lint advisories remain.
- The [743 windowless checks and page loads](results/blood-host/0.158/detached.log) include same-profile transfers, owner handoff and a saved-session round trip. The moved WebKit view and observer kept unsaved text with a single navigation. Private, store-mismatched and cross-profile transfers were refused. Legacy fixtures exercise old data and internal routines directly, independent of command availability.
- [Blood UI tests](../core/window_transfer_tests.blood) exercised pointer release outside both tab layouts. The [WebKit fixture](../tests/detached_keys.blood.in) ran detached. Verify real AppKit window targeting, focus, drag feel and relaunch with a disposable profile before making claims about desktop interaction. An offline demo-login probe failed once in scenario 1 and a synthetic extension route acknowledgement timed out during development. Both need further repeatability checks.
- The [Apple Silicon executable](results/blood-host/0.158/linkage.txt) links system WebKit. The preview remains locally signed and unnotarized.

## 0.159 verification

Artery Blood 0.159.0 (build 144) upgrades both Mac targets to [Blood 0.0.27](https://github.com/nyfeblade/Artery/blob/main/docs/toolchain.md#0026--0027). The migration kept the browser source and session format unchanged.

- Both [core runners](results/blood-host/0.159/core.log) passed 505 tests each. All 17 helper tests passed. The release build passed check and lint with four existing advisories.
- All [743 windowless checks and page loads](results/blood-host/0.159/detached.log) matched the previous build, including a live WebKit tab transfer and a session round trip. These checks used synthetic data. The [standalone app](results/blood-host/0.159/linkage.txt) links system WebKit and has no Swift runtime dependency.
- A separate packaging attempt stopped at the offline demo-login field assertion in scenario 0. This synthetic test also failed intermittently during 0.158 development. The cause remains open. Keep the original assertions and use test accounts only.
- The [search benchmark](../tests/workspace_search.blood.in) built the search index and filtered a query across five synthetic workspaces. We ran identical release workloads four times per compiler, alternating the order in pairs. The median of the four run medians, in microseconds, was as follows.

| Open tabs | Blood 0.0.26 | Blood 0.0.27 |
| ---: | ---: | ---: |
| 10 | 16.46 | 16.63 |
| 100 | 44.31 | 42.83 |
| 1,000 | 335.29 | 323.48 |

[Per-run timings](results/blood-host/0.159/search.csv) include 101 measured queries after five warmups per size. The Mac was busy and the small differences varied by workload. These timings exclude painting and page loads. No foreground tests were run. Check desktop focus, dragging, relaunch and scrolling in a disposable profile before relying on them.

## 0.160 verification

Artery Blood 0.160.0 (build 145) uses Blood 0.0.27 and system WebKit on Apple Silicon. Tests ran offscreen with disposable data.

- Both [core runners](results/blood-host/0.160/core.log) passed 508 cases each. All 17 helpers and [751 windowless checks and page loads](results/blood-host/0.160/detached.log) passed. Four existing lint advisories remain.
- The [daily-use run](results/blood-host/0.160/daily.log) repeated the local sign-in, logout and interrupted-save tests ten times. Killing the test process after a completed autosave exercised the next launch with a stale open marker. Another launch used the recovery copy after the test truncated the primary file. This checks saved navigation state. It cannot restore unsaved text on a site.
- The first multi-window experiment supplied an unfiltered sibling snapshot directly to the writer. The normal capture path already filters it. The final writer now rechecks each window independently, including parked workspaces, before encoding. The regression test checks both files for the synthetic marker.
- The [public-page observations](results/blood-host/0.160/public-pages.log) cover ten anonymous HTTPS entry pages. No account was entered. These observations cannot verify pixels, provider acceptance, MFA or passkey sign-in. See the [test method](sign-in.md#daily-use-testing).
- The earlier intermittent offline login field failure did not recur in these builds. A test reply now belongs to one request and reports missing results separately from wrong field values. The underlying cause remains unresolved. No tests resubmit credentials on timeout.

## 0.161 verification

Artery Blood 0.161.0 (build 146) uses Blood 0.0.27 on Apple Silicon. The [test login shortcut](#one-click-demo-login) opens the blank practice form. Submitting requires another deliberate action.

- [Both runners](results/blood-host/0.161/core.log) passed 509 cases each, plus 17 helper tests and [752 windowless checks and page loads](results/blood-host/0.161/detached.log). Four existing lint advisories remain.
- The offline samples now signal readiness at load. Each web view retains the isolated script context between steps. The field check uses one read-only expression and a dedicated reply object. It explicitly rejects a residual dummy password. [Ten cold runs](results/blood-host/0.161/fields.log) passed all 12 scenarios each. The earlier intermittent failure did not recur during 90 focused pre-change trials either. Its exact cause remains unknown.
- [Both HTTPS practice sites](results/blood-host/0.161/practice.log) reached a protected page through the toolbar command, held the session on reload and returned to an empty login form after sign-out. The old action could not sign in again. Only the detached test substitutes the Mac window lookup.
- [One native diagnostic run](results/blood-host/0.161/native-login.log) on The Internet passed the production foreground gate, reached the protected page and signed out after a local AppKit toolbar click. An earlier direct launch timed out before navigation. The successful retry used macOS Launch Services. Both ran under a separate test identity. Personal password storage, other providers, MFA and passkeys remain unverified.

## 0.162 verification

Artery Blood 0.162.0 (build 147) adds [saved test logins](sign-in.md#saved-test-logins). The ad blocker command describes its scope in regular and private windows. The default stays off.

- [Both core runners](results/blood-host/0.162/core.log) passed 511 tests each. The 17 helpers and [760 windowless checks and page loads](results/blood-host/0.162/detached.log) include disposable Keychain operations, masked fields, the picker and form rejection tests. Four existing lint advisories remain.
- On [The Internet](results/blood-host/0.162/practice.log), a published dummy account passed through the save controls and a disposable Keychain. After a stale click was rejected, a fresh click reached the protected page. Reload preserved the session and logout returned to the login page.
- Both fixed practice accounts also passed. An earlier Expand Testing check failed at the final empty form check. The rerun used the same bounded readiness wait on return as on first load. The test never retries a submission. Expand Testing marks its password field as a new password, so the general saved-login path intentionally declines that form.
- The [detached run](../tests/detached_practice.blood.in) uses the real Blood toolbar and WebKit with a test window owner and no visible sheet. The default Keychain, native interaction, multiple-account sign-in, app updates, recovery and passkeys remain unverified. Use dummy accounts only.

## 0.163 verification

Artery Blood 0.163.0 (build 148) adds [Ad Blocker Everywhere](#ad-blocker) and [Strong Password](sign-in.md#strong-passwords) for disposable accounts.

- [Both core runners](results/blood-host/0.163/core.log) passed 512 tests each. The 17 helpers and [763 windowless checks and page loads](results/blood-host/0.163/detached.log) include a global toggle with two profiles, an existing private window and a new window. An isolated preferences object stood in for Mac defaults. Four existing lint advisories remain.
- The synthetic registration page accepted the same generated password in both fields without a submission. The disposable Keychain returned that value after a duplicate attempt. The test also checked mismatched usernames, changed controls, replay and the toolbar command.
- [Both HTTPS practice sites](results/blood-host/0.163/practice.log) passed sign-in, authenticated reload and logout. The Internet also passed saved login with a disposable Keychain. No external account was created.
- A separate development run timed out during a simulated extension retry. That step passed in the full windowless run. No foreground test, default Keychain access or cross-launch check was performed.

## 0.164 verification

Artery Blood 0.164.0 (build 149) supports [registration and saved sign-in after relaunch](sign-in.md#sign-in-after-relaunch) on Expand Testing. The saved-login key gets a text label when space permits.

- The [live registration check](results/blood-host/0.164/relaunch.log) created a unique dummy account with a generated password and exited. A second process started signed out with fresh WebKit storage, reopened the disposable Keychain and reached the protected page after one Blood toolbar click. Reload, sign-out and local Keychain cleanup passed.
- An earlier registration succeeded but login recognition failed. The site loads an unrelated zero-size helper outside its form. The form check now distinguishes that exact frame on these practice pages. Tests still reject a frame in the form, challenge markers, different submit controls and changed actions. The second registration completed the full round trip.
- [Both core runners](results/blood-host/0.164/core.log) passed 513 tests each, including separate saved and demo actions at two widths in all three layouts. The 17 helpers and [763 detached checks and page loads](results/blood-host/0.164/detached.log) passed. Four existing lint advisories remain.
- [Both published demo logins](results/blood-host/0.164/practice.log) passed sign-in, authenticated reload and sign-out. The Internet also exercised the saved-login command. These checks used isolated stores. The signed desktop app, native sheet interaction and default Mac Keychain still need separate foreground verification with dummy accounts.

## 0.165 verification

Artery Blood 0.165.0 (build 150) adds a [native strong password suggestion](sign-in.md#strong-passwords) at the focused field. Click it to confirm the site and prefilled username. Saving and filling still require a separate confirmation. Artery leaves submission to the user.

- [Expand Testing](results/blood-host/0.165/relaunch.log) accepted a new dummy account through the inline flow. After process exit, a fresh signed-out process used one saved-login click, reached the protected page, reloaded and signed out. The disposable test Keychain was deleted.
- The initial registration succeeded but the first login check after relaunch missed the form. A later read found the same form. A page with password inputs now gets two bounded discovery retries if needed. Neither a Keychain operation nor a submission is retried. The full rerun passed.
- [Both core runners](results/blood-host/0.165/core.log) passed 513 tests each. The 17 helpers and [764 windowless checks and page loads](results/blood-host/0.165/detached.log) passed, including a late form, focused field geometry, Escape, blur, typing, stale clicks and the confirmation field. Four existing lint advisories remain.
- These checks used an unattached button and an unpresented confirmation sheet. The visible Mac window, system prompts and default Keychain still need verification with dummy accounts.

## 0.166 verification

Artery Blood 0.166.0 (build 151) adds an account menu at eligible sign-in fields, opaque password suggestions, collapsible recent bookmarks, and [Artery Intelligence](features.md#artery-intelligence). The optional joke uses Blood UI, AppKit menu actions and existing browser commands. It defaults to off. The toggle lives in regular-window Settings and applies across windows without a restart. It installs no observers, starts no service and makes no network requests.

- [Both core runners](results/blood-host/0.166/core.log) passed 518 tests apiece, plus 17 helper tests. The [769 detached checks and page loads](results/blood-host/0.166/detached.log) include two opt-in cycles with a real WebKit selection and three window models. Core tests cover all layouts, action routing, Escape, feedback, regeneration and stale bookmark clicks. Native menu tracking with a physical pointer remains unverified.
- [Expand Testing](results/blood-host/0.166/relaunch.log) accepted a generated dummy registration. A fresh signed-out process chose a saved account from the username field, reloaded the authenticated page and signed out. [The Internet](results/blood-host/0.166/practice.log) exercised both fields and a stale choice. These use simulated input, unattached AppKit controls and a disposable Keychain. Keep using test accounts only.
- On the same Apple Silicon machine, a paired release build without the Intelligence changes included the login and sidebar work. With Blood 0.0.27, size optimization, full LTO, the same art and ad hoc signing, the executable grew from 3,656,624 to 3,689,536 bytes (+32,912). The app ZIP grew from 4,350,624 to 4,365,852 bytes (+15,228). These are measured file sizes. Switching the setting off leaves the code in the app.

## 0.167 verification

Artery Blood 0.167.0 (build 152) gives [Artery Intelligence](features.md#artery-intelligence) a contextual first suggestion and an optional nine-scene **Full AI experience**. The preview uses fixed examples. Its searches, consent requests, toolbar changes and download are props inside a Blood UI popover. The last button in a regular window can actually turn Intelligence off. Private windows only end the preview.

- [Both core runners](results/blood-host/0.167/core.log) passed 523 tests each, plus 17 helper tests. The checks cover disabled surfaces, context filters, regeneration, keyboard navigation, pointer targets and the real switch. A separate headless Blood UI render used an 800 × 440 window in light and dark appearances.
- [774 detached checks and page loads](results/blood-host/0.167/detached.log) include four in-memory WebKit pages in the same view. The source actions disappeared on an article, a product page and a search for the source filename. A WebKit selection and two toggle cycles across three window models exercised native menu insertion and removal. Physical pointer and keyboard use in a foreground Mac window remain unverified.
- [Context rules](../core/intelligence_context.blood) check the address, title, AppKit text selection and editing eligibility, and browser state on demand. These are hints. They can miss embedded code or articles on unfamiliar routes and can misclassify a page at a familiar address. The feature adds no page scripts, observers, network requests, dependencies or model files.
- Compared with 0.166 on this Mac, a signed release build with the same resources and Blood 0.0.27 grew from 3,689,536 to 3,705,968 executable bytes (+16,432). Its level-nine app ZIP grew from 4,365,852 to 4,374,776 bytes (+8,924). The linked frameworks and undefined symbols matched. Four existing lint advisories remain.

## 0.168 verification

Artery Blood 0.168.0 (build 153) replaces the nine-scene tour with [occasional suggestions](features.md#artery-intelligence). The feature ships off. The [Blood scheduler](../core/intelligence_hints.blood) responds to navigation, a new tab or a page click. A normal opportunity waits 1.8 seconds on a page, 1.1 seconds on a blank tab or 670 milliseconds after a click. The suggestion leaves focus in place and disappears after 5.8 seconds. A 75-second cooldown never triggers a new suggestion on its own.

A dismissal can set up a later callback in the same window. Disabling the feature clears pending actions and timers. The [window bridge](../native/intelligence.blood) checks the active tab, address epoch, foreground window and current context again before acting on a toolbar suggestion. The popover uses a single 120-millisecond deadline for its fictional thinking. No additional page script, service, listener, persistent memory, purchase or model is involved.

- [Both core runners](results/blood-host/0.168/core.log) passed 526 tests each, plus 17 helper tests. The cases cover the cooldown, dismissal, stale events, private windows, login controls, reasoning disclosure, settings and the Pro button. Toolbar actions kept their positions in all three layouts. Light and dark offscreen Blood UI renders used sample data.
- [775 detached checks and page loads](results/blood-host/0.168/detached.log) include an expired reply, disabling during a pending reply, and menu removal across three window models. Physical input in a foreground browser remains unverified. A selection can span more than one word. An editor or source file on an unfamiliar route can go unrecognized.
- With the same art, signing mode and Blood 0.0.27, the executable changed from 3,705,968 to 3,722,480 bytes (+16,512). The local level-nine app ZIP changed from 4,374,776 to 4,385,718 bytes (+10,942). Four existing lint advisories remain.

## 0.169 verification

Artery Blood 0.169.0 (build 154) adds a five-stop [Annoyance slider](features.md#artery-intelligence) to Experimental settings in Blood UI. It appears only when Artery Intelligence is enabled. The app saves the level separately from the opt-in switch. Dragging previews a level and releasing commits it. Changes apply across open windows and new windows read the saved value. Missing or invalid settings fall back to Helpful.

The [scheduler](../core/intelligence_hints.blood) keeps a separate cooldown per window. Only when asked clears pending suggestions and suppresses automatic jokes while retaining manual replies. Polite, Helpful, Overeager and Insufferable have minimum waits of 300, 75, 20 and 6 seconds between ordinary suggestions. The last stop permits consecutive suggestions of the same kind. The cooldown never wakes the browser by itself. The change adds no network requests, page scripts, observers or dependencies.

- [Both core runners](results/blood-host/0.169/core.log) passed 528 tests each, plus 17 helper tests. Offscreen input covered clicking, dragging beyond an endpoint, keyboard stepping, focus, the hidden slider and minimum window size. The timing tests exercised all five stops. Dark and light renders used sample data.
- [776 detached checks and page loads](results/blood-host/0.169/detached.log) include isolated preference storage, two opt-in cycles across three window models, private and invalid requests, and manual replies on the quietest setting. Foreground interaction and a relaunch of the installed app were not tested.
- With the same art, signing mode and Blood 0.0.27, the executable changed from 3,722,480 to 3,722,544 bytes (+64). The local level-nine app ZIP changed from 4,385,718 to 4,392,737 bytes (+7,019). Four existing lint advisories remain.
