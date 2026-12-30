# Artery — an open-source Blood browser for macOS

Artery is a web browser for Apple Silicon Macs written in [Blood](https://github.com/anomalyco/blood). Blood UI draws the interface. WebKit renders websites.

**[Website](https://nyfeblade.github.io/Artery/) · [Build Artery](#build-and-run) · [Feature list](docs/features.md) · [Browser guide](docs/blood-host.md) · [Development handoff](AGENTS.md) · [MIT license](LICENSE)**

![Artery with the Lisbon folder open and a single close button on hover](docs/results/blood-host/0.145/sidebar-over.png)

Explore a link beside your work with **Side Trips**, keep favorite sites in the sidebar and open a URL, switch tabs or run a command with **⌘K**. The preview runs on macOS 15 or later. The screenshot shows a Blood UI test scene with sample tabs.

## What runs in Blood?

The **Artery Blood 0.171.0** preview uses Blood 0.0.27 for the app, window management, tabs, commands and WebKit integration. The standalone executable builds without Swift. The older desktop alpha 0.16.0 uses a separate Swift host. Both are sandboxed and locally signed. Keep sensitive sessions in your daily browser and use test data here.

The optional [Artery Crimson Preview](experiments/crimson) pairs the Blood interface with Crimson for live web pages. It runs separately and is for public test pages only.

Looking for a headless automation tool? [Context.dev’s Blood Browser](https://github.com/context-dot-dev/blood-browser) is a separate project with its own engine.

## Using the Blood browser

[Version 0.166](docs/blood-host.md#0166-verification) brings saved test accounts to the login field. [Try it with a disposable account](docs/sign-in.md#sign-in-after-relaunch). Type a dummy username on a supported registration page and choose **Use Strong Password**. Confirm the site and username, choose **Save & Fill**, then submit registration yourself. Reopen the same profile and click an empty username or password field. Choose an account to fill and submit once.

Find recent bookmarks under the pins in the sidebar. The Bookmarks button opens the rest.

[Version 0.171](docs/blood-host.md#0171-verification) adds warnings for edited forms, link destination previews, per-site request cookie rules and location controls on macOS 27+. Press **⌘O** to preview a local file or **⌥↵** on a supported recent download. Clear Browser Cache now offers a time range. See the [updated browser checklist](docs/browser-audit.md) for limits and outstanding checks.

[Version 0.170](docs/blood-host.md#0170-verification) adds page loading progress, specific connection errors, Paste and Go or Search, selection search and native website dialogs. The saved test login picker can match a remembered username. [See the 100-item browser check](docs/browser-audit.md) for the evidence and remaining gaps.

[Version 0.169](docs/blood-host.md#0169-verification) lets you decide how annoying [Artery Intelligence](docs/features.md#artery-intelligence) should be. Turn it on in **Settings → Experimental**, then drag **Annoyance** from **Only when asked** to **Insufferable**. This local joke ships off. It uses no model or network service.

For [saved test logins](docs/sign-in.md#saved-test-logins), use a regular window. On an HTTPS test site choose **⌘K → Save Login**, then choose **Saved login** on a supported empty sign-in form. Use **Manage Logins** to update or remove an entry. Use disposable accounts only. For a demo without saving anything, use the separate shortcut. Press **⌘K**, type `test login` and press Return. On the empty form, click **Demo login** next to the address. This uses a public practice account. [See sign-in limits](docs/sign-in.md#testing-one-click-login) before trying Artery with accounts.

Watch a tutorial while you follow along in another tab. Choose **⌘K → [Picture in Picture](docs/blood-host.md#picture-in-picture) → Float Playing Video**. You can also turn on **Float When Switching Tabs** for just that site.

Keep a chat beside your work. Right-click its pin and choose **[Open Pin in Window](docs/blood-host.md#pinned-windows)**. Click **Return to Tab** when you’re done. **⌘K → Pinned Windows** finds pins across workspaces in the same profile.

Press **⌘N** to open a [second window](docs/blood-host.md#regular-windows). Drag a tab into it or drag the tab onto the desktop to give it a window of its own. In **⌘K**, choose **Move Tab to New Window** to do it from the keyboard.

On a long article, press **⌥⌘R**. Jump between sections and adjust type, width or paragraph focus with **Aa**. Press the shortcut again to return to the source. For everyday pages, **⌘K → [Site Styles](docs/blood-host.md#site-styles)** remembers your choices for that site.

Open a favorite website, then choose **⌘K → Add to New Tab…**. Give it a short name. Your [Quick Links](docs/blood-host.md#quick-links) appear below the search box across workspaces in this profile. Leave the list empty for a clean start page.

Need to share a receipt? Choose [Capture Full Page…](docs/blood-host.md#capture-full-page) in **⌘K**. Crop it, cover private details and copy the finished PNG.

Taking directions or a recipe with you? Type **QR** in ⌘K, choose [Open on Phone](docs/blood-host.md#open-on-phone) and check the link before showing the code. You can also right-click a background tab or pin.

Forgot where you saw a concert, recipe or hotel? Press **⌃⌘K** to [search your Library](docs/blood-host.md#search-library) across bookmarks, history and Reading List. Preview results without loading websites. Press **Return** to open one or mark a few with **⌥Return** and queue them with **⇧⌘Return**.

Drag the sidebar’s right edge to fit longer titles. Pull farther left for [icons only](docs/results/blood-host/0.140/sidebar-hover.png). Click the sidebar icon at the bottom to restore your width. Double-click the edge to reset it.

Want to check a train time while you plan a trip? Right-click an open pin and choose **Turn On Pin Preview**. Switch to another tab and pause over that pin to see a [snapshot](docs/blood-host.md#pin-previews). Choose sites carefully. A preview can show personal information.

Sharing a trip plan? **⌘-click** your tabs, click the count and choose [Share…](docs/blood-host.md#shared-tab-sets). Review the links and save a text file. Someone else can use **⌘K → Open Tab Set** to open their choices in a new workspace.

Sorting out a busy sidebar? **⌘-click** a few tabs or **⇧-click** a range. Drag the selection to a folder or click the count to [review the tabs](docs/blood-host.md#select-tabs-in-the-sidebar), save them together or close background tabs. **⌥⌘Z** undoes the whole move or close.

Too many tabs after planning a trip? Choose **⌘K → [Archive Idle Tabs](docs/blood-host.md#tab-archive)**. Review the list, uncheck what you still need, then archive the rest. Search **Tab Archive** to reopen one link or return the whole group to its workspace without loading every page.

Want a tab back after lunch? Right-click it and choose [Snooze Tab](docs/blood-host.md#snooze-tabs). Type **2h** and press Return. It comes back to its workspace without interrupting you. Use **⌘K → Snoozed Tabs** to change the time or open it early.

Right-click **New tab** or open **Settings → Sidebar** to [choose shortcuts and tab spacing](docs/blood-host.md#sidebar). Hover over a pin to see its name and site. Use **⌘K → Show File Shelf** for a temporary [place for files](docs/blood-host.md#file-shelf) below the page.

Click **Main** above your pins or press **Control–Command–Backslash** to [create or switch workspaces](docs/blood-host.md#workspace-chooser). Click the pencil to give each one its own icon, accent and New Tab background. Then [swipe across the sidebar](docs/blood-host.md#workspace-styles-and-swipes) to switch. Turn on a second switcher with **Settings → Sidebar → Workspace icons above profile**.

Press **Shift–Command–Backslash** for [Tab Overview](docs/blood-host.md#tab-overview). Find a tab across workspaces, filter for sleeping pages or collect unpinned tabs in the current workspace. **⌘Return** groups the selection in a folder. **⇧⌘Return** reviews it as a saved session.

Save a project for later with **⌘K → Save Tabs as Session**. Name it, exclude any pages you don’t want and press Return on **Save Session**. Press **⇧⌘U** to [search saved sessions](docs/blood-host.md#saved-sessions) and reopen a project in its own workspace. Your original tabs stay open.

Type a few letters in **⌘L** or **New Tab** to [find a page](docs/blood-host.md#address-suggestions). Press **↓** and **Return** to switch to a matching tab or open a bookmark or recent page. **Tab** puts the address in the field for editing. Plain **Return** uses what you typed.

Right-click a tab or pin for [tab actions](docs/blood-host.md#organize-tabs). Give a tab a name like **Invoices** and find it in **⌘K** by that name or the site’s title. Drag to rearrange tabs and pins. A red arrow marks where the tab will land. Press **⌥⌘Z** to undo a move or rename.

**⌘,** opens [Settings](docs/blood-host.md#settings-and-home). Pick a search engine, choose tab layouts and backgrounds, control trackers, manage site data or move bookmarks. The Shortcuts section lets you run common actions directly.

Open the **share icon** beside the address to find [Page Tools](docs/blood-host.md#page-tools). Share a link, copy it as Markdown, copy or save a screenshot of the current pane, print, or keep an offline copy. Choose **Use as home page** to add a Home button for this profile. Press **⇧⌘H** to go there.

For all profiles and private windows choose **Browse → Ad Blocker Everywhere**. Turn it off to restore your individual settings. For one profile choose **Browse → Ad Blocker** or search for `block ads` with **⌘K**. The [optional ad blocker](docs/blood-host.md#ad-blocker) uses an original Blood matcher for embedded frames and generates WebKit rules for third-party resources. It starts off. When enabled, fresh tabs wait for the rules before loading. If setup fails, choose **Retry** or **Turn off**. Need ads on one site? Use **Browse → Allow Ads on This Site** or search `allow ads` in **⌘K** for a [per-window site exception](docs/blood-host.md#057-verification), then reload the page.

The [standalone Blood build](docs/blood-host.md) runs the Mac app, windows and WebKit integration in Blood. Regular windows retain tabs, pins, split pairs, [named workspaces](docs/blood-host.md#workspace-chooser), appearance, saved pages, recent visits and WebKit data. Use [Link Rules](docs/blood-host.md#link-rules) to send links from other apps to the right profile and workspace. Use ⇧⌘N for a private window.

To use a site with a different saved session, press **⌘K**, type **Open Site in Profile**, and choose another profile. The [picker](docs/blood-host.md#open-site-in-profile) shows the HTTPS address that will open in a new tab. The original page stays in place.

Click **Personal** in the sidebar to [create a profile](docs/blood-host.md#browser-profiles) for a separate set of signed-in sites, bookmarks, workspaces and tabs. **⌘D** toggles the bookmark on the current page. Click **Undo** after removing a bookmark, or [restore it from the Library menu](docs/blood-host.md#restore-a-removed-bookmark). Click **Bookmarks** or press **⌥⌘B** to [organize folders](docs/blood-host.md#bookmark-folders). Select a folder and press **⇧⌘Return** to queue its pages. Artery loads a queued page when you select its tab. Entering a different address from a pin opens a regular tab.

Want a link to open beside your pinned inbox or reading list? On that pin, press **⌘K**, type **peek** and choose **Turn On Auto Side Trips**. Click a link to another site, then press **Escape** to return. [How Auto Side Trips work](docs/blood-host.md#auto-side-trips-for-pins)

Press **⌘K** to enter a URL, [find a tab across workspaces](docs/blood-host.md#find-a-tab-across-workspaces) or run a command. **⌘L** selects the current address. Press it again while typing to select your draft. If you switch tabs before submitting an address in Artery Blood, return to the tab and click the pencil or use **⌘K → [Resume Address Draft](docs/blood-host.md#resume-an-address-draft)**. If you open ⌘K mid-edit, Escape [restores your selection](docs/blood-host.md#055-verification). Use **Control–Tab** in the Blood app to switch back and forth between your two most recent tabs. **⇧⌘]** and **⇧⌘[** still step through tabs in order. Choose an open tab in ⌘K, press Return and [keep typing in its editor](docs/blood-host.md#switch-and-type). On New Tab, open ⌘K while entering an address and press Escape to return to the draft. See the [100-tab and 10,000-bookmark results](docs/blood-host.md#031-verification).

Press **⌘K** and type `closed` to [find a recently closed tab](docs/blood-host.md#find-a-closed-tab) across workspaces. Try `closed work invoice`. Press **Return** to reopen it in its original workspace or **⇧⌘Return** to bring it back without leaving this page. **⇧⌘T** still reopens the last tab closed in the current workspace.

**⌘-click** a regular link to [open it in the background](docs/blood-host.md#background-tabs) and keep reading. In ⌘K, press **⇧⌘Return** on an address, bookmark, history result or web search. The tab waits to load until you select it. Find waiting tabs with `queued` in ⌘K.

When [links arrive from another Mac app](docs/blood-host.md#web-links-and-app-sign-in) together, Artery selects the last one and queues the others. The regular session keeps their addresses even if ad-blocker setup fails. Look for them with **⌘K** and `queued`.

Research while you write. In **⌘K**, enter a URL or `? search terms`, or select a bookmark or history result. Press **⇧⌥Return** to open a [Side Trip](docs/blood-host.md#side-trips) beside your draft. Select a passage and press **⇧⌘B** to [bring it back](docs/blood-host.md#bring-back). Choose **Copy** for the quote and final link without the query or fragment. You decide where to paste.

Choose **Save** on the returned quote to keep it in your [Reading List](docs/blood-host.md#reading-list). To save a link by itself, use **Read Later** in **⌘K**. Add the Reading List shortcut to your sidebar, save a note and come back to your excerpts offline. Press **⇧⌥Return** on a saved page to reopen it beside your draft.

Try [Side Trips](docs/blood-host.md#side-trips) and [Read in Place](docs/blood-host.md#061-verification) in the Blood preview. **Shift-click** a link to open it beside the page, then **Shift-click** more links from the original page to queue them lazily on the attached reading shelf without opening background clutter. Step through them with **⌥⌘]** and **⌥⌘[** (or the right-pane chevrons), discard finished items without waking unvisited links, or press **Escape** to return to the original and keep the other pages as tabs, [holding immediate typing](docs/blood-host.md#056-verification) for your home draft or a following **⌘K**. New Tab drafts now follow their tabs when you switch. Accidentally exit a split, unpin a tab, move tabs or close a group? Press **⌥⌘Z** or search `rewind` in **⌘K** to [Rewind the Window](docs/blood-host.md#rewind-window) in one step. Open documents stay live. The notice shows how many tabs need to load now and how many will wait until you select them.

For a drawing, live dashboard or unfinished edit, choose [**Keep Tab Live**](docs/blood-host.md#keep-tab-live) in **⌘K** or **Browse**. The bolt marks a tab that skips sleep and group closing. To protect a background tab without switching, find it in **⌘K**, press **⌘K** again and choose **Keep Tab Live**. Use **Allow Tab Cleanup** to release it. Keep saving your work. This setting lasts only for the live tab.

Open **⌘K** to sort tabs by domain or [close a group of tabs](docs/blood-host.md#077-verification). **Close Duplicate Tabs**, **Close Other Tabs** and **Close Tabs Below** leave pins, split panes, Side Trip reading lists and unfinished New Tab searches in place. Artery checks live pages for edits and playing media before closing them. **⌥⌘Z** restores the layout. Save important work first. Custom editors can hide drafts from these checks, and reopening a page can lose unsaved text.

Hold **⌘K** to open the palette once. Release and press it again to see actions for the selected result. Choose **Switch to Tab** or type `focus tab` to [return to an editor](docs/blood-host.md#switch-and-type) in another workspace. If a tab switch leaves an editor waiting for focus, a [fresh browser shortcut](docs/blood-host.md#053-verification) can still start a query when that editor cannot accept input.

To pin a tab while staying on the page you’re reading, press **⌘K**, find the tab, press **⌘K** again and type `pin`. Press Return. The [action filter](docs/blood-host.md#searchable-actions) also understands `split`, `copy link` and `clone`. Escape returns to your original search and selection.

For [web search in the Blood app](docs/blood-host.md#web-search), try **⌘K** and type `? blue sky`. Press Return to use the default or Tab to choose a different engine once. Jump directly to an engine from **⌘K**, **⌘L** or New Tab with built-in quick keywords (`?ddg`, `?g`, `?sp`) or add custom search shortcuts such as `?gh` (GitHub), `?mdn` (MDN Web Docs), `?w` (Wikipedia) and `?yt` (YouTube) from **⌘K**. Pick your default under **Browse → Search Engine…**, or export/import preferences, custom engines and per-site zoom with **Export Settings…** / **Import Settings…** (excluding tabs, history, bookmarks and site data).

Artery asks Blood UI to [synchronize the address bar with tab changes](docs/blood-host.md#043-verification). During very fast repeats, it [combines title updates with the next switch](docs/blood-host.md#044-verification). In two local runs with a 16 ms timer, the number of intervals with a mismatched frame fell from 77 to 21 out of 200. Most switches at that pace reached the screen after the next shortcut.

Use **⌘1–⌘8** for the first eight tabs in order, starting with your pins. **⌘9** always goes to the last tab. Look for [shortcut hints in ⌘K](docs/blood-host.md#038-verification) or choose **Browse → Go to Tab**.

Artery Blood briefly keeps recent pages ready for fast switching. To use less memory, choose **Browse → Memory Saver** or type **memory saver** in ⌘K. It keeps your live tabs and drafts and limits how many views stay ready to display. Want to explicitly free background WebKit processes on demand? Choose **Browse → Sleep Inactive Tabs** or type **sleep** in ⌘K to [put clean background tabs to sleep](docs/blood-host.md#wake-a-sleeping-tab) while automatically keeping pinned tabs, active splits, unsaved form edits and playing media live. When you return, Artery restores Back and Forward and tries to return you to the same spot on the page. See the [100-tab comparison](docs/blood-host.md#041-verification).

If several numbered jumps or **⇧⌘]** and **⇧⌘[** presses arrive together, Artery opens just the destination. Skipped tabs stay asleep. Press **⌘K**, **⌘L** or **⌘T** and start typing while the page loads.

[Idle tests with 100 live tabs](docs/blood-host.md#034-verification) cover the browser process, WebKit helpers and switching back to each draft. Quiet windows can now wait up to one second for events. New input and page changes can wake the browser earlier.

In Artery Blood, open **⌘, → General → Appearance & backgrounds**. The [New Tab background picker](docs/blood-host.md#new-tab-and-appearance) includes Horizon, Ribbon, Bloom, Axis and two launch film stills. The Blood build uses the Split wordmark. Both Mac targets use its red initial in the Dock.

Press ⌘F in the Blood build to [find text on the focused page](docs/blood-host.md#find-on-page). The search strip stays with that page in Split View. Return and Shift-Return move between matches.

To try a second test account without signing out, press **⌘K** and choose [Use Another Account](docs/blood-host.md#use-another-account). Artery opens the HTTPS site’s home page in a fresh private window. You choose how to sign in there.

You can switch workspaces while a [sign-in popup](docs/blood-host.md#sign-in-popups) is open. Sleep Inactive Tabs and group cleanup keep the original page and the popup live. When the popup finishes and closes itself, you stay in your current workspace.

Try [one-click demo login](docs/blood-host.md#one-click-demo-login) in a regular window. Use **⌘K** and `login demos` to choose between both supported sites. You can also visit [The Internet](https://the-internet.herokuapp.com/login) or [Expand Testing](https://practice.expandtesting.com/login), leave the form empty and click **Demo login** beside the address. This signs in with that site's public practice account. In ⌘K, an expired result can offer [Refresh Demo Login](docs/blood-host.md#0113-verification) on the same site. Refresh keeps your search open. Choose **Demo Login** separately to sign in. Use disposable data only.

Waiting for a [sign-in popup](docs/blood-host.md#sign-in-popups) from a source? Switch back to your draft or start editing the address and the popup opens in a background tab. Select it when you’re ready.

If you open or leave a [Side Trip during sign-in](docs/blood-host.md#0122-verification), check the original page before trying again. Artery cancels a pending demo lookup. A request already sent to a site can still finish.

For the [offline demo](docs/blood-host.md#artery-logins-preview), choose **⌘K → Try Artery Logins**. Click **Personal** for a one-click sign-in or **Studio** to try a separate password step and simulated approval. Both accounts are fictional. [Switching windows](docs/blood-host.md#0111-verification) cancels a pending demo choice, even if you return immediately. Choose **Manage logins → Personal → Try a new password** to [update a sample](docs/blood-host.md#0112-verification) after a successful sign-in. Choose **Not now** to keep the previous one. You can also remove a sample and try saving it again. Each window starts with both samples.

**⌘K → [Browser Passkey Access](docs/blood-host.md#browser-passkey-access)** shows whether this build can ask macOS for permission. The local preview lacks the [Apple approval and signing](docs/sign-in.md#passkeys-on-macos) needed for that request. Personal logins, imports and actual passkey authentication remain unverified.

Press **⌥⌘P** or type **passwords** in ⌘K to [open Apple Passwords](docs/blood-host.md#open-passwords). Artery sends no page address or search term to the app. Unlocking and browsing saved accounts happen in Passwords.

On macOS 15.4 or later, try [Open Site With Extension](docs/blood-host.md#extensions-for-one-site) in ⌘K on a regular HTTPS test page. Choose a trusted ZIP, Firefox XPI or Mac app with one Safari web extension. Review the site and permissions before allowing access in a new tab. **⇧⌘E** opens the extension in that tab.

Type **logins** in ⌘K for [approved sites in this window](docs/blood-host.md#find-an-approved-site). Type `logins example.org` to narrow by site. Press Tab to cycle and Return to open the selected extension. This list searches site names only. **⌥⌘P** opens Apple Passwords.

When the approved extension provides a login command, click the **key** beside the address or press **⇧⌘L** to [request autofill](docs/blood-host.md#autofill-with-a-site-extension). The [local tests](docs/blood-host.md#042-verification) filled two synthetic accounts. Dashlane reached an email field and the Bitwarden packages exposed their login command. WebKit also reported errors. Real vault sign-in, filling, saving and passkeys remain unverified.

Press **⌥⌘L** to [review transfers in the Blood build](docs/blood-host.md#downloads-and-uploads). Use **Space** to search by file or site. **Remember downloads** optionally keeps the latest 200 saved file locations in a regular profile across restarts. Turn it off to clear saved history. Files on disk stay in place.

To reuse the folder from a recent download, choose **⌘K → [Download Folders](docs/blood-host.md#download-folders)**. Choose a site and confirm. Artery suggests that location the next time the same HTTPS site sends a file. You still choose where to save each download.

If a file takes the name you chose while the download is running, press **Return** on that row to save the completed file under another name on the same disk. Artery won’t fetch it again.

To [clear the browser cache](docs/blood-host.md#clear-browser-cache) across regular workspaces, press **⌘K** and type `clear cache`. In a private window the command applies only to that window. It keeps cookies, offline site data and history.

Press **⌘K**, type **site data**, and press Return to [review an individual site](docs/blood-host.md#manage-site-data). You can clear just its cache, remove visits, clear its WebKit storage, or do both. Review the affected domain and window before confirming.

Choose **Library → Import Bookmarks…** or search **Import Bookmarks** in ⌘K to [review an HTML file](docs/blood-host.md#move-bookmarks). Find imported pages by folder, export the library or undo the last import after relaunch. Try a copy with test data.

Group open tabs in [sidebar folders](docs/blood-host.md#tab-folders). To move several at once, choose **Group Tabs…** in **⌘K**. Filter by site, press **⇧↵** to select every match and **⌘↵** to choose a folder. Press **⌘K**, choose **Move Tab to Folder…** and type a name. Drag other tabs onto the heading. Search the folder name in **⌘K** to jump to a page even while the folder is collapsed.

The Blood build can [open web links from Mac apps](docs/blood-host.md#web-links-and-app-sign-in). In the original profile, press **⌘K**, search for **Little Artery** and turn it on to [preview a link in a compact window](docs/blood-host.md#little-artery). **⌘Return** keeps the live page in a tab. **Escape** closes the preview. It also has a separate sign-in window for requests from macOS. Tests used simulated calling apps with local accounts. Real system sign-in delivery still needs verification.

Drag a sidebar tab up to **Pin here** or right-click and choose **Pin Tab**. Hover over a tile to unpin it. When a pinned tab navigates away from its saved home URL, clicking the tile always returns to your live page, while hovering reveals a [Home button](docs/blood-host.md#058-verification) (also **Return Pin to Home** in **⌘K** and **Browse**) that loads the home URL and keeps the drifted document live in a regular tab without reloading it. The first six [pinned sites](docs/blood-host.md#site-icons) appear above New Tab. On New Tab, the wallpaper extends behind the toolbar and the center field keeps your draft through background changes.

Use **⌘K** → **Camera and Microphone** to [review active and muted devices](docs/blood-host.md#camera-and-microphone) in each Blood window. Stop one tab or all tabs in that window. Only simulated requests have been tested.

The desktop alpha uses a Swift host in a separate sandbox. The feature guide below describes that alpha.

## Build and run

Use macOS 15 or later with Xcode, the macOS SDK and [Blood 0.0.27](https://github.com/anomalyco/blood/releases/tag/v0.0.27). Pre-1.0 Blood releases can break compatibility. Run the following commands with 0.0.27 on your path.

```sh
git clone https://github.com/nyfeblade/Artery.git
cd Artery
blood pkg fetch
blood pkg fetch --frozen
```

The first fetch downloads the pinned packages. On later builds, use only `blood pkg fetch --frozen` to check the cached copies offline.

Build the Blood host and run core checks without opening windows from a checkout containing `native/`.

```sh
scripts/blood-host.sh --no-windows
```

Run `scripts/blood-alpha.sh --no-windows` to package a local preview from the Git index. The script extracts the source ZIP, builds offline and verifies the signed app inside the binary ZIP. The last line gives the output folder under `.build/`. Unstaged edits and untracked files stay out of the package.

We keep the [Apple Silicon download](docs/blood-host.md#download-size) small while preserving full browser functionality. Crossing 5 MB prompts a size review and packaging continues. It includes all eight full-resolution backgrounds for offline use. The developer archive contains the original PNGs and has a separate size.

The full app tests open windows and can take keyboard focus. On a test Mac, use `scripts/blood-host.sh --test` to run them or `scripts/blood-alpha.sh` to include them in packaging.

To build the desktop alpha, run

```sh
scripts/build.sh --release
open .build/Artery.app
```

## Browse

Start typing in the new-tab field. Plain domains use HTTPS and ordinary queries go to DuckDuckGo by default on Return. Choose Google or Startpage in **Browse → Search Engine…** in Artery Blood or **Go → Search Engine** in the desktop alpha. The browser does not call an AI service.

| Task | Shortcut |
| --- | --- |
| Open a URL or run a command | ⌘K, type, then Return |
| Open Settings in Blood or Appearance in the desktop alpha | ⌘, |
| Go to your home page in Blood | ⇧⌘H |
| Enter or leave Compact mode | ⌃⌘S |
| Tab Overview | Shift–Command–Backslash |
| Search open tabs | ⇧⌘A |
| Start or exit Split View | `⌘\` |
| Focus the other pane | `⌥⌘\` |
| Save or remove the current bookmark | ⌘D |
| Saved pages or recent history | ⌥⌘B or ⌘Y |
| Queue a bookmark folder in Artery Blood | Select a folder in ⌥⌘B, then ⇧⌘Return |
| Downloads | ⌥⌘L |
| Clear the browser cache | ⌘K, type clear cache, then review the window scope |
| Review one site’s data | ⌘K, type site data, then Return |
| Select the full URL | ⌘L |
| New or close tab | ⌘T or ⌘W |
| Reopen a closed page | ⇧⌘T |
| Rewind window layout and tabs | ⌥⌘Z |
| Next or previous reading shelf item | ⌥⌘] or ⌥⌘[ |
| Search Library | ⌃⌘K |
| Workspaces | Control–Command–Backslash |
| Next or previous workspace | ⌃⌘] or ⌃⌘[ |
| Back or forward | ⌘[ or ⌘] |
| Reload or stop | ⌘R |
| Reload without cache | ⇧⌘R |
| Toggle Reader View | ⌥⌘R |
| Cycle through tabs | ⌃Tab or ⇧⌃Tab |
| First eight tabs, last tab | ⌘1–8, ⌘9 |
| Find, next, previous | ⌘F, ⌘G, ⇧⌘G |
| Zoom in, zoom out, reset (saved per site) | ⌘=, ⌘−, ⌘0 |
| Copy clean URL (strip tracking parameters) | ⇧⌘C |
| Copy Markdown link (`[Title](clean URL)`) | ⌥⌘C |
| Suspend or resume media in tab | ⇧⌘M |
| Print in Blood | ⌘P |
| Save a Web Archive in Blood | ⌘S |
| Save the visible part of the page as a PNG in Blood | ⇧⌘S |
| Save page as PDF | ⇧⌘P |
| New window | ⌘N |
| New private window | ⇧⌘N |
| Show the extension in its authorized tab | ⇧⌘E |
| Pin or duplicate the current tab | Tabs menu or the sidebar’s ••• button |

## Make the window yours

Click the sliders beside a loaded HTTPS address or choose **Browse → [Site Controls](docs/blood-host.md#site-controls)**. Adjust zoom, allow ads on a host, stop camera and microphone capture, suspend media or inspect the current site’s data. In Split View, focus the pane you want to change.

Working on a draft? Shift-click a link, select a passage and press **⇧⌘B**. Copy the selection and source from the returning Side Trip.

Remember a phrase but forgot which tab you read it in? Press **⇧⌘F** for [Find Across Tabs](docs/blood-host.md#find-across-tabs). Search the live pages in this window and jump straight into Find on Page.

Following a live score? Select the score and choose **⌘K → Watch Selection**. [Page Watches](docs/blood-host.md#page-watches) shows changes while the page stays open.

Listening to music while you watch a tutorial? Open [Volume Mixer](docs/blood-host.md#volume-mixer) in **⌘K** and turn down the music tab. Click its percentage to restore the player’s own level.

Find a playing tab across workspaces with **⌘K → [Media Center](docs/blood-host.md#media-center)**. Choose **Solo** to keep one tab playing. Choose **Resume group** to bring the others back. A tab you suspended by itself stays suspended.

[Customize 63 keyboard shortcuts](docs/blood-host.md#personal-keyboard-shortcuts) in **Settings → Shortcuts**. Try **Pin or Unpin Tab**, type **D** and choose **⇧⌘D**. The editor shows which combinations are free. Each regular profile remembers its own choices.

In Artery Blood, open **⌘, → General → Appearance & backgrounds**. Choose **System**, **Light** or **Dark**. Switch between a **Sidebar**, **Top tabs** and **Compact**. Changes apply immediately across windows, including private ones. Website colors follow the Mac’s appearance independently. **Reset to Defaults** restores System and Sidebar and leaves your other preferences alone.

In **Sidebar**, the borderless address and navigation controls sit above the page. The bar uses the site’s theme color or its page background. Sites with a separate header or a gradient can still show a color change at the edge. Increase Contrast keeps the bar neutral. Click the address or press **⌘L** for the full URL.

The first six pinned tabs stay above **New tab**. Additional pins appear first in the scrolling list. Choose **Pin Tab** or **Unpin Tab** from **•••**. Artery remembers [the pinned site’s icon](docs/blood-host.md#site-icons) across restarts and keeps it when you follow links. It prefers scalable favicons and renders them at 32 pixels for a 16-point Retina tile icon. Open an older pin at its home page once to collect the icon. A small pin appears when the site has no usable icon. Sleeping tabs stay asleep.

Pages reach the window edges beside or below the controls. Open **•••** for the Blood UI menu. Use ↑ and ↓ to move, Return to choose and Escape or an outside click to close. The system menu bar remains native.

**⌘D** toggles the bookmark next to the address. A checkmark briefly confirms copying a URL. Other notices appear near the bottom of the page without moving your tabs or resizing the site. Warnings have a close button. Only private windows show a label in the lower-left corner.

In Compact mode, click the tab count to find any tab. Press **⌃⌘S** to return to the previous layout. You can also search for layouts and colors in ⌘K. The View menu lists the same choices.

## Work side by side

1. Start on a webpage. Press `⌘\` or search for **Split View** with ⌘K.
2. Choose another open tab or type a URL. Saved pages and history are also available in regular windows. Return opens the other page beside yours. Escape backs out.
3. Click a page or press `⌥⌘\` to focus it. Its address is in heavier type. Click either address to edit it across the full toolbar. Back, Find, zoom and ⌘W apply to the focused tab.
4. Drag the divider to resize. Double-click it for equal widths. The **Tabs** menu and ⌘K also offer **Swap Panes**, **Widen Current Pane** and **Narrow Current Pane**.
5. Press `⌘\` again to leave both tabs open separately. Closing one side keeps the other in front.

Switch to another tab and the pair waits for you. Select either member to bring them back together. A window can hold several pairs. Each tab can belong to one pair at a time. **Change Split View** replaces the other side and leaves the previous partner open. You can also select a result in ⌘K, press ⌘K again and choose **Open Beside Current Tab**.

The desktop alpha restores the individual tabs after relaunch. The standalone Blood build also restores the pairs and divider positions after a clean quit. Each private window has its own temporary pairs.

## Sign in from a Mac app

A Mac app can ask the default browser to sign you in. Artery handles this in a separate window. Check the site address at the top before continuing. Use Back to return to an earlier step or Cancel to stop. Closing the window with ⌘W also cancels.

A regular request can reuse your existing site session. A private request starts with an empty, temporary website store. The sign-in window stays out of Artery’s tabs, history, restore files and ⌘K. The [local test](docs/sign-in.md#mac-app-sign-in) uses sample accounts. System delivery from another app, production providers and passkeys still need verification.

## Camera and microphone

When a focused page asks, check the site and devices. Return defaults to **Block**. **Allow** becomes available after a short delay. A grant lasts for the document. Changing tabs dismisses a pending request. An approved call can continue in the background. Use the toolbar indicator or **⌘K** → **Camera and Microphone** to review or stop capture in the current window. Reload to try again after blocking.

This alpha limits requests to the main frame of a foreground HTTPS or local development page without an active extension. It declines requests whose site address would be too long to show in full. Simulated requests exercise these controls. Real hardware, macOS permission prompts and calling services still need testing.

## Find your work

Press **⌘K**, type `example.com/docs` and press **Return** to open it in the current tab. The first result shows the destination with HTTPS added. Artery also accepts explicit HTTP and HTTPS links and local addresses such as `localhost:8080`. To keep the current page, press **⌘Return** on the URL. **⌥Return** opens an eligible result beside the page you’re reading.

In **All**, typed URLs appear above matching tabs, bookmarks and visits. Use ↑ and ↓ to choose another result. Tab and Shift-Tab cycle categories. Press **⌘K** on a result for actions such as Pin Tab, Copy URL and Remove from History. Escape backs out one level. Clicking outside dismisses the palette.

Already have a saved page or history result open? In Artery Blood, press **⌘K** on that result and choose [Switch to Open Tab](docs/blood-host.md#switch-to-an-open-page). Artery checks for an exact address match in this workspace and prefers a live tab.

In Artery Blood, select a saved page in **⌥⌘B** or **⌘K**, press **⌘K** and choose [Rename Bookmark…](docs/blood-host.md#rename-a-bookmark). Type a name and press Return. Your search stays open.

[Multilingual search](docs/blood-host.md#search-in-different-languages) finds **École** whether you type `é` as one letter or add the accent separately. You can also type `東駅` to find **東京駅**. Results keep their original spelling and address.

Typing in the palette stays local. Ordinary text searches your tabs, library and commands. Use **⌘L** for web searches in either app. In Artery Blood you can also start a query with `?` in **All** and select an engine.

## Move bookmarks between browsers

1. Export bookmarks as UTF-8 HTML in your other browser. In a regular Artery window, press **⌘K**, choose **Import Bookmarks…** and select the file.
2. Review the sites and folders. Use **←** and **→** to page through them. **Return** defaults to Cancel. Click **Import** or press **Tab** then **Return** to add the new links. Existing bookmarks win when addresses match.
3. Search by title, folder or address with **⌘K**. Press **⌥⌘B** to narrow the results to saved pages.

**Library → Undo Last Bookmark Import…** lets you review and remove the remaining pages from the most recent import, even after restarting. **Export Bookmarks…** writes a new HTML file. Keep it private. Full URLs, folder names and titles can reveal personal details.

Artery reads only the file you choose. It skips unsupported addresses and has no password or cookie importer. See [file limits and test coverage](docs/bookmarks.md).

## Downloads and file sharing

For the standalone Blood app, see [Search Downloads and download history](docs/blood-host.md#downloads-and-uploads). The following steps describe the earlier Swift adapter.

Press **⌥⌘L**, type **Downloads** in ⌘K, or click the download arrow while a file is transferring. Choose a new filename in the Mac save dialog. You can close the tab while the file finishes. Closing its window or quitting asks before interrupting an active download.

Use ↑ and ↓ to select a file and ← and → to move between groups. Return reveals a saved file in Finder. Delete cancels a transfer or removes a finished entry. **Clear finished** removes completed, failed and cancelled entries from the list. Files on disk stay where you saved them, including files saved from a private window. Escape returns to the page.

Each window keeps its own list in memory with up to eight active downloads and 32 recent results. Interrupted transfers need a fresh request from the site. The [file tests](docs/files.md) cover known and unknown sizes, failure, cancellation and delivering selected test files to a page.

## Manage a site’s data

Open **Library → Manage Site Data…** or use ⌘K. Type a domain, press Return to see its actions, then choose what to clear. **Clear Cache Only** keeps cookies and offline storage. **Remove Visits** clears matching history and recently closed tabs. **Forget Site** combines visit removal with clearing website data.

The confirmation shows which group and window are affected. This can include subdomains. Removing website data can sign you out and erase offline work. Bookmarks and open tabs stay, and open pages can immediately save new data. See [what gets removed](docs/site-data.md).

## Large sessions

Artery keeps all your tabs searchable and draws the visible part of the sidebar plus a few nearby rows. On relaunch only the selected page loads immediately. Switching between loaded tabs leaves their WebKit views intact. The browser does not discard background tabs to meet a memory target. An engine crash or system memory pressure can still cost unsaved work.

The window now waits for events when idle. The [performance report](docs/performance.md) separates main-thread CPU cost, page responsiveness and estimates for the WebKit helper processes.

## After an interruption

Artery restores your tab list and waits before loading a page. Press **Return** to open the selected site, pick another tab, or use **⌘T** to keep the recovered tabs and start fresh. A clean quit still reopens the active page automatically.

A second local snapshot covers damage to the main file. Artery keeps unreadable originals before replacing them. Find them with **File → Show Session Folder in Finder**. Session files can contain sensitive URLs, including in preserved copies. The [recovery guide](docs/recovery.md) covers file retention, read-only warnings and the limits of crash protection.

## Test a site extension

On macOS 15.4 or later, open an HTTPS test page in a regular window. Choose **Extensions → Open Site With Extension…** or search for it in ⌘K. Pick a trusted WebExtension ZIP, review the site, then choose **Allow in New Tab**. Click the puzzle piece or press ⇧⌘E for its toolbar action. **Close Extension Tab** ends the session.

On a two-step sign-in page, use **⇧⌘L** or the key beside the address for each step if the extension offers autofill. If the site reloads or changes steps while **⌘K** is open, your search stays in place. Once the same approved site is ready, choose **Refresh Autofill** or **Refresh Extension**. Check the page and press Return again to run the command. When two approved tabs use the same site, check the tab number. Refreshing a result keeps you in your current tab until you choose **Switch and Show Extension**. Leaving the site ends the grant. [How Artery handles sign-in steps](docs/blood-host.md#autofill-with-a-site-extension).

Choose **Extensions → Extension Access…** or type **extension access** in ⌘K to inspect the current tab’s grant. A warning icon replaces the puzzle piece if WebKit reports errors or the popup misses its deadline. Click it to review the issue, retry or close the extension tab.

**Use synthetic accounts on test sites only.** A local package can read and change matching pages in the new tab and transmit data. It uses the regular website session. The alpha makes no guarantee of compatibility with a real password manager. See [sign-in tests and limits](docs/sign-in.md).

## What stays on this Mac

The regular window keeps the last 512 unique visited addresses and up to 10,000 saved pages in `library-v1.json`. Automatic history drops the query and fragment. Bookmarks keep the exact link you save. Site titles and paths can still contain sensitive information. A history result may therefore reopen a more general page. **Library → Pause History** stops recording new visits. **Clear History** removes recorded visits and the closed-tab list, leaving open tabs, bookmarks, per-page back lists and site data intact. Private windows have no access to the regular library.

The normal window saves URLs, titles, order, pins and selection in two local JSON files in the app's Application Support container. URLs may include sensitive query strings. WebKit maintains site data separately. A normal restart loads the active page first. Other tabs load when selected. Unsaved edits, back lists, login state and live media are not guaranteed to survive quitting. A private window has its own nonpersistent WebKit store and no session file. This does not make network traffic anonymous.

## Tests and packaging

Use Blood 0.0.27, an Apple Silicon Mac, Xcode with Swift and the macOS SDK, and Python 3 for the local test server. The build uses the pinned Blood UI dependencies in `package.lock`. Fetch them once with `blood pkg fetch` using the pinned compiler. The packaged app includes the compiled library.

```sh
scripts/alpha.sh
```

Run this in a dedicated checkout. The script writes `Artery.app` and `Artery-mac-arm64.zip` in the parent directory and may replace an earlier build of Artery there. Set `ARTERY_OUTPUT_DIR` to an absolute path to package into a separate folder while an earlier app is open. The alpha command checks the compiler version, runs both Blood test engines, checks the generated interface, exercises a native test window, packages a local app, verifies an isolated sandboxed copy and creates the ZIP. Run `scripts/test.sh --bench` to measure session restore separately. Run `scripts/compare-search.sh` to compare the actual Blood scorer with three Swift variants. See [the measurements](docs/performance.md) for scope and raw results.

The test app uses a distinct bundle ID, an ephemeral store and loopback fixtures. A separate sandboxed extension test uses its own regular WebKit store. The packaged app excludes the test harness. Run `scripts/live.sh` separately to exercise up to 100 loaded pages, or `scripts/live.sh --commands` to switch between them using ⌘K. It consumes significant resources and stops on memory pressure. Results go to `.build`. Run `scripts/scale.sh` for 100 and 1,000 restored records with 1,000 saved pages. The alpha suite also exercises a 10,001-link import and folder search with 1,000 restored tabs. Do not interpret host memory as total browser memory.

## Development limits

The standalone Blood app supports multiple regular windows and private windows. The Swift comparison app still has one regular window. There is no password vault, verified third-party sign-in integration, permanent extension installation, cloud sync or second rendering engine. Authentication and protected content are unverified. The file tests use synthetic choices. Native file panels and real downloads outside the sandbox still need hands-on validation. The local ad-hoc build uses App Sandbox. Hardened runtime, Developer ID signing, notarization and public distribution remain release work.

## Read the project

- [Product requirements](docs/product.md) and [delivery order](docs/plan.md)
- [How Blood and WebKit work together](docs/blood.md)
- [Compiler pin and migration checks](docs/toolchain.md)
- [Competitive tests and a possible independent engine](docs/competition.md)
- [Architecture and platform constraints](docs/architecture.md)
- [Performance measurements and limitations](docs/performance.md)

## License

Artery uses the [MIT License](LICENSE). The pinned [Blood and Blood UI sources](https://github.com/anomalyco/blood/tree/41b020de0f8213cccfbd1d538d937ca0eb4b9c1a) carry [Anomaly’s MIT notice](licenses/Blood.txt). The [Unicode data](core/unicode_data.blood) carries the [Unicode License v3](licenses/Unicode.txt). All three notices are included in the app bundle under `Contents/Resources/Licenses`.
