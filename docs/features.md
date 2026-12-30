# Artery Blood · Feature guide

**0.171.0 · Build 156 · Apple Silicon · macOS 15+**

Artery is a Mac browser written in Blood. Blood UI draws the window and system WebKit runs websites. The app is sandboxed, ad hoc signed and unnotarized. Use test accounts only.

**Try this first** — Open your favorite site, press ⌘K and choose Add to New Tab. Press ⌘T to see your shortcut. Press ⌃⌘K to find a place you visited or saved, even if you forgot where you filed it.

## Everyday browsing

- Hover over a web link or focus it with the keyboard. The address bar keeps the current site visible and shows the destination after an arrow. It omits the query and fragment. Links with embedded credentials get no preview.
- If you edit a form, Artery can warn before leaving, closing the tab or window, or quitting. **Cancel** keeps the page open. Submitting a form and jumping within a page can proceed. Artery sees a changed flag from the top document. It cannot tell whether an app has saved your work. Keep a separate copy of important drafts.
- Open **Site Controls → Privacy and site data**. Choose **Strip third-party cookies** or **Strip all request cookies** for the current host. Reload to apply the change. Choose **WebKit defaults** to reset it. Rules last for the current WebKit storage session. They affect outgoing requests. A site can still keep cookies and use storage. **Site data and visits** lets you review and remove stored data separately.
- On macOS 27 or later, a supported HTTPS page can request location through Artery. Choose whether to share or block future requests for that exact origin. In **Privacy and site data**, **Ask again for location** resets a block. Revoking a live grant replaces the current page or offers to close the tab if reloading could lose edits or replay a submission. Other tabs may have their own grants. macOS permissions still apply.
- Press **⌘O** to preview a local PDF, PNG, JPEG, GIF, WebP, UTF-8 text or HTML document. Text and HTML are limited to 4 MB, images and PDFs to 32 MB. The preview uses an isolated copy. Local HTML runs with page scripts off and external resources restricted. Links to nearby files and interactive web apps are unsupported. File tabs do not reopen from disk after a restart.
- Open **Downloads** with **⌥⌘L**. Use the eye button or **⌥↵** for a supported file saved in this window. Artery checks the file identity again. Changed files and old history entries need **⌘O**. Return still shows the file in Finder.
- **Clear Browser Cache** offers the last hour, last 24 hours, last seven days and all time. Artery asks WebKit to remove disk and memory cache entries modified in that range. Cookies, browsing history and offline site storage are outside this operation.

## Artery Intelligence

Turn on **Settings → Experimental → Artery Intelligence** in a regular window. The switch starts off and applies across windows immediately. Open the sparkle for a suggestion that fits what you’re doing. Try selecting text and right-clicking, opening a tab’s menu, searching ⌘K or typing `>ai fix grammar` with text selected. The prefix only applies while enabled.

- A recognized article offers **Summarize this article**. It tries Reader. A source file can offer **Explain this code**. Product pages can offer **Compare prices**.
- Selecting prose or editing text unlocks writing tools. **Rewrite** and **Draft a reply** can give the cursor back to the editor. **Ask Artery** opens Find on the page. **Deep research** and **Smart Shopping Agent** open blank tabs. **Catch me up** scrolls to the beginning.
- In a regular window an occasional suggestion appears near the sparkle. Try a new tab, a source file on GitHub, a product page, a Google search, selecting prose or clicking in a mail editor. Click the suggestion to use it. Ignore it and it will disappear on its own. Try the × and give it a little time.
- Expand **Thought for 0.1s** for the reasoning. **Regenerate** changes the answer. Escape and both feedback buttons dismiss it. Use the sparkle or enter `>ai pro` for the entirely fictional upgrade. It has no checkout. Revisit **Settings → Experimental** for help finding the off switch.

The **Annoyance** slider appears when you turn Intelligence on. Click or drag it, or press Tab to focus it and use the left and right arrow keys. The setting applies to all windows and survives turning Intelligence off and back on.

| Annoyance | What to expect |
| --- | --- |
| Only when asked | Use the sparkle, menus or commands. No automatic suggestions, achievements or offers to help you turn it off. |
| Polite | Wait at least five minutes between suggestions. |
| Helpful | Wait 75 seconds. This is the default. |
| Overeager | Wait 20 seconds. Just circling back. |
| Insufferable | Wait six seconds. Even the same suggestion can return. |

The wait applies to ordinary suggestions in each window. A new page, tab or click still has to give Artery something relevant to say. Suggestions leave the page in focus. Private windows, narrow toolbars, split panes and active login controls suppress them. A dismissal or using a command several times can prompt a separate joke. Changing the level, closing the window or turning the feature off clears the pending jokes.

The feature uses local shortcuts and fixed text. Suggestions use the address and title, native selection and editing availability and browser state. It never reads selected words or field values. The four seconds saved, thinking and productivity statistics are jokes. Detection can miss code inside an article, misclassify a familiar URL or miss an editor. There’s no model, upload or download.

## Windows, tabs, pins and folders

- **New window** — Press ⌘N. Regular windows in a profile share site data, bookmarks and history. Each has its own tabs and workspaces.
- **Move a tab** — Drag an ordinary tab between windows in the same profile or onto the desktop. You can also right-click the tab and choose Move Tab to New Window.
- **Tab Overview** — Press ⇧⌘\ for a searchable grid across workspaces. Filter by state, then use Tab and Return to switch. ⌥Return selects unpinned tabs here. ⌘Return groups them and ⇧⌘Return reviews a session.
- **Sidebar selection** — ⌘-click tabs or ⇧-click a range. Drag to a folder or click the count to review, save or close background tabs. Esc clears the selection. ⌥⌘Z undoes a move or close.
- **Tab basics** — ⌘T creates a tab, ⌘W closes it and ⇧⌘T reopens the last closed tab. Duplicate tabs and move them up or down.
- **Tab menu** — Right-click a sidebar tab, pin or top tab for actions on that tab. Copy its URL, duplicate it, pair it, file it, pin it or close it where available. Right-click a folder for its options.
- **Custom names** — Choose Rename Tab from the tab menu, Browse or ⌘K. The label stays with the tab through page changes. Search open tabs by your name or the website title. Clear the field and press Return to follow the website title again.
- **Drag to reorder** — Move a tab before or after another, arrange pins, or drag onto a folder member to insert at that spot. A red arrow shows the insertion edge. ⌥⌘Z reverses the move.
- **Fast switching** — Control-Tab switches to the last used tab. ⇧⌘[ and ⇧⌘] move in order. ⌘1 through ⌘8 count from the first pin. ⌘9 jumps to the last tab. ⇧⌘A searches open tabs.
- **Snooze Tab** — Right-click a tab and pick a time or type 30m, 2h or 17:30. It returns quietly to its workspace. Use ⌘K → Snoozed Tabs to open it early or change the time.
- **Background links** — ⌘-click queues a regular link. The clock marks a page waiting for its first load.
- **Recent bookmarks** — When the Bookmarks shortcut is enabled, up to four recent entries appear below the pins if space permits. Collapse the list with its heading. A dot indicates an open tab. Choose the entry to switch to it or open a new tab. The full library stays in the Bookmarks button.
- **Sidebar pins** — Drag a tab to the pin area or right-click it and choose Pin Tab. Six tiles fit at the top and more pins stay above regular tabs. Artery looks for favicons and Apple touch icons and remembers pin artwork.
- **Pin homes** — A pin remembers its starting address. Typing another destination opens a regular tab. A dot marks a pin that followed a link away from home. Return home or set a new home.
- **Tab folders** — Create, collapse, expand, rename, search and ungroup single-level folders. Drag a tab to a folder heading, move it out, or start a new tab inside. A collapsed folder indicates when it contains the active tab.
- **Group Tabs** — Filter by title, site or folder, select individual tabs or all matches, then move the selection to a new or existing folder. A single Rewind undoes the batch.
- **Bulk cleanup** — Sort by domain. Close duplicates, other tabs or tabs below. Group closing protects pins, pairs, shelves, unfinished New Tab searches and tabs kept live. Artery checks live pages for edits and media, but custom editors can hide unsaved work.
- **Recently Closed** — Find up to 25 closed web tabs per workspace in memory. Search closed plus a workspace or title in ⌘K. Reopen in the original workspace or restore in the background with ⇧⌘Return.
- **Rewind Window** — ⌥⌘Z reverses layout changes, including pinning, filing, sorting, group closing and split changes. Up to 24 steps stay in memory. Tab names and drag moves are reversible too. A reopened page can lose unsaved edits.

## Profiles, workspaces and other apps

- **Saved Sessions** — ⌘K → Save Tabs as Session captures a named set of pages. Review the list and toggle individual tabs before saving. The full addresses, names, pins, folders and splits stay in this profile. Form contents and live page state aren’t saved.
- **Save selected tabs** — Use Group Tabs or Tab Overview to mark pages across multiple searches. Press ⇧⌘Return to review and save just those tabs without moving them.
- **Reopen a project** — ⇧⌘U finds sessions by name, page title, tab label, folder or site. Open one in a fresh workspace. Only the selected page and its split partner load immediately. Open a single result in a new tab or queue it with ⇧⌘Return.
- **Manage a session** — Rename, replace or delete a saved copy while leaving the live workspace alone. Copy Links as Markdown puts a source list on the clipboard. URLs can include queries and fragments.

- **Shared tab sets** — Select tabs, click the count and choose Share. Review the HTTPS links before saving a text file. Queries and fragments are stripped. Use ⌘K → Open Tab Set to review a file and open checked links in a new workspace.
- **Profiles** — Create, rename and switch among up to eight local profiles. Each has separate WebKit site data, bookmarks, visits, tabs, workspaces and settings. Anyone who can use the app can switch profiles.
- **Workspaces** — Keep up to eight named workspaces per regular window. Each has its own tabs and pins. Workspaces in a profile share logins and site storage. Close a workspace from ⌘K.
- **Workspace chooser** — Click Main above your pins or press ⌃⌘\ to search by name and see tab counts. Press Return to switch or ⌘Return to edit. Type a new name and choose Create.
- **Workspace appearance** — Choose a symbol, accent and New Tab background for each workspace. Pick Profile to follow the default background. Tab moves between rows and ← or → changes the selection.
- **Sidebar swipes** — Swipe with two fingers over the sidebar. Turn off swipes in Settings → Tabs or add workspace icons in Settings → Sidebar.
- **Move to workspace** — Drag a tab or pin onto the workspace name or right-click it and choose Move Tab to Workspace. Choose an existing workspace or create one. Stay where you are. Press ⌥⌘Z here to undo.
- **Link Rules** — Use ⌘K to send links from other Mac apps to a profile by exact HTTPS site. Assign a domain to a workspace inside that profile. The last link takes focus.
- **Open Site in Profile** — Send the current HTTPS origin to another profile and leave the original page open. Paths, queries and fragments stay behind.
- **Use Another Account** — Open an eligible site in a fresh private window for a separate session.
- **Pinned Windows** — Right-click a pin and choose Open Pin in Window. ⌘K finds pins across workspaces. Click Return to Tab or press ⇧⌘Return to bring the same page back. ⌘W closes just the small window.
- **Little Artery** — Preview a single link from another app in a small window. ⌘Return keeps the live page in Artery. Escape or ⌘W dismisses it. This optional preview uses the original profile’s regular cookies and history settings.
- **Home page** — Choose Use as home page in Page Tools or Settings. A house appears beside Reload. ⇧⌘H opens that profile’s home page and preserves a pin.

## Appearance and settings

- **Site Styles** — Press ⌘K to adjust text, reduce motion, hide sidebars or request a light or dark theme on this site. Reset it in one click.
- **Resize the sidebar** — Drag the right edge for longer titles or pull left for icons only. Hover for names. Click the bottom sidebar icon to expand. Double-click the edge for the default width.
- **Customize Sidebar** — Right-click New tab or go to Settings → Sidebar. Adjust row spacing and choose up to three shortcuts. Hover over a pin to see its title and site.
- **Pin previews** — Right-click a pin and choose Turn On Pin Preview. Hover to see its open page without switching. A preview can show personal information. Use ⌘K to turn off all pin previews.
- **Layouts** — Switch between the vertical sidebar, horizontal top tabs and Compact Mode. The page runs edge to edge with a borderless address area and adaptive toolbar color where supported.
- **Themes** — Follow macOS or select Light or Dark. Increased Contrast keeps the toolbar solid.
- **Quick Links** — Choose Add to New Tab in ⌘K to save up to eight shortcuts per profile. Rename, reorder, hide or remove them in Settings → General → Quick Links. Tiles use saved icons or initials and never preload the sites.
- **New Tab** — Choose Ribbon, Bloom or Axis with light and dark artwork, the Title or Split film stills, or Horizon. Wallpaper continues behind the toolbar and the center search field keeps its draft through appearance changes.
- **Settings** — ⌘, opens General, Privacy, Tabs, Sidebar, Library, Shortcuts and Experimental. Run common actions from the shortcut list. Reset preferences to defaults.
- **Personal keyboard shortcuts** — Customize 65 commands per regular profile in Settings → Shortcuts. Pick Pin or Unpin Tab, type D and choose ⇧⌘D. Shortcut hints throughout this guide show the defaults.
- **Shortcut conflicts and reset** — Look up a combination or filter by custom and unassigned. See who uses a key, remove a binding, restore one command or reset all shortcuts. Private windows keep the defaults.
- **Portable preferences** — Export and import settings, keyboard shortcuts, search engines and per-site zoom. Bookmarks have their own transfer flow. The Home URL, tabs, history and website data stay out of settings backups.

## Command palette and web search

- **Paste and Go or Search** — Choose this from Browse to submit a single copied address or search using your current settings. Text that looks like a query goes to your search provider immediately. Check what you copied first.
- **Search the Web for Selection** — Select a short passage outside a form and right-click. Review the terms and provider, then press Return to search in a new tab or Escape to dismiss. Artery treats the initial selection as literal search terms.

- **Address suggestions** — Type in ⌘L or New Tab to find open tabs across workspaces, bookmarks and history. Matching stays on this Mac. Click a result or use ↑ and ↓, then Return. The first row always uses what you typed.
- **Complete and edit** — Tab fills the selected URL, or the first local match if you haven’t moved. ⌘Z undoes completion. Escape closes the list and keeps your draft.
- **Choose where to open** — ⌘Return opens a new tab and ⇧⌘Return queues one in the background. From a page, ⌥Return opens beside it and ⇧⌥Return starts a Side Trip when there’s no split.

- **Go anywhere** — ⌘K accepts URLs, commands and searches. Search open tabs across workspaces, folders, bookmarks, history and recent closures. Type queued to find pages waiting to load.
- **Actions on a result** — Press ⌘K again to filter the actions for the selected result. Pin, file, split, copy, duplicate or keep a tab live where available. Escape returns to the previous results and selection.
- **Reuse a page** — Switch to Open Tab finds an exact address match for a bookmark or history result. When several tabs match, Artery prefers a live page.
- **Local matching** — Multilingual search supports Unicode composition, case folding and partial matches. Filtering runs locally without waking sleeping tabs or sending suggestion requests.
- **Search engines** — DuckDuckGo is the initial default. Choose Google or Startpage instead, or type ? followed by a search and press Tab to choose once.
- **Search shortcuts** — Use ?ddg, ?g or ?sp in ⌘K, ⌘L or New Tab. Add GitHub, MDN, Wikipedia and YouTube shortcuts. Portable settings support up to 16 custom HTTPS engines.
- **Picture in Picture** — In ⌘K, float a playing video or enable Float When Switching Tabs for one HTTPS site. Return to Video brings back its tab and workspace. Private windows support manual use only.
- **Open in the background** — ⇧⌘Return queues an address, search, bookmark or history result while you keep reading.
- **Resume unfinished input** — ⌘L selects the address. Switch tabs mid-edit and return via the pencil or Resume Address Draft. New Tab has its own draft. Escape from ⌘K can restore the previous edit and selection.

## Bookmarks and history

- **Search Library** — Press ⌃⌘K to search bookmarks, history and Reading List together. Preview saved text, filter with ⌥← or ⌥→ and press Return to open a page. ⇧⌥Return opens a Side Trip when available.
- **Select sources** — Mark up to 32 results across searches with ⌥Return. ⇧⌘Return queues links and ⌘Return copies Markdown.
- **Bookmarks** — ⌘D saves or removes the current page. ⌥⌘B opens the searchable library. Store up to 10,000 bookmarks, rename entries and move them between nested folders.
- **Queue Folder** — ⇧⌘Return on a bookmark folder queues up to 100 pages including subfolders. Pages load on selection.
- **Undo removals** — Restore up to 25 consecutive bookmark removals while the window stays open. Additional library edits can reset this sequence.
- **Import and export** — Review an HTML bookmark file before importing. Check folders, duplicates and unsupported links. Export to HTML. Undo the last import even after restarting.
- **Page Watches** — Select a value or label and choose Watch Selection in ⌘K. Set a trigger and interval. Reloading, leaving or closing the page ends the watch.
- **History** — ⌘Y opens up to 512 recent addresses. Search, pause recording, remove visits for a site or clear history. Visits omit queries and fragments. Saved tabs and bookmarks can contain full URLs.

## Performance and recovery

- **Memory Saver** — Limit how many recent pages stay ready to display. This setting is separate from explicitly sleeping inactive tabs.
- **Sleep Inactive Tabs** — Release eligible background web views while protecting pins, active splits, detected edits, playing media and tabs suspended by Artery. On return, Artery tries to restore scroll position and Back/Forward history within the same window.
- **Tab Archive** — Use ⌘K → Archive Idle Tabs to review and save background links. Find them by title, site, workspace or folder. Restore a group without loading it. Save edits first.
- **Keep Tab Live** — Protect an individual live tab from sleep and bulk cleanup. The bolt marks protected tabs. Allow Tab Cleanup releases one. Still save important work before closing or quitting.
- **Load on demand** — A normal restart loads the selected page or active pair first. Other tabs wait. Rapid sequences of navigation shortcuts can skip loading intermediate tabs.
- **Session restore** — Background saves preserve regular tabs, pins, folder state, workspaces, pair layouts, divider positions, appearance and preferences. This restores locations and layout. Unsaved page edits can be lost.
- **Crash recovery** — Separate recovery copies protect the window, library, Saved Sessions and Reading List. After an interrupted session, Artery pauses before reopening a page. Open the recovered page, choose another one or start fresh. Show Session Folder in Finder locates the files.

## Research and writing

- **Side Trips** — Shift-click a link to explore it alongside the current page. Press Escape to return to the original and keep the source as a tab, or keep both in Split View.
- **Start from search** — In ⌘K, press ⇧⌥Return on an address, web search, bookmark or visit to open a Side Trip.
- **Read in Place** — Shift-click more links on the original page to queue up to 32 sources on a reading shelf. Unread pages wait to load. Step through with ⌥⌘[ and ⌥⌘], or discard a source without visiting it.
- **Bring Back** — ⇧⌘B returns with a short selection and the final source link stripped of its query and fragment. Preview, copy, save or discard the quote. Main-page text only, up to 4,096 UTF-8 bytes.
- **Reading List** — Use Read Later from ⌘K, the Library menu, Page Tools or a tab’s context menu. Add its sidebar shortcut and hover to see the unread count. Keep up to 500 pages in each regular profile.
- **Reading notes** — Add a note or save a returned quote with its source. Search titles, sites, notes and quotes inside Reading List. Read Saved Text works offline for your notes and excerpts. Full pages still need to load.
- **Reading progress** — Tab cycles through All, Unread, Finished and Notes. Mark a page finished or unread, remove it or restore the last removal in this window.
- **Reading shortcuts** — Press Return on a saved page for actions. Use ⌘Return for a new tab, ⇧⌘Return for a background tab or ⇧⌥Return for a Side Trip. Copy a Markdown link or the notes, quotes and source together.
- **Auto Side Trips** — Enable this for an individual pin. Links to another host open beside the pin, so a pinned inbox or reading list stays in place.
- **Split View** — ⌘\ pairs two live pages. Choose an open tab, address, bookmark or history result. Switch away and return to either member to reopen the pair.
- **Pane controls** — Focus the other pane with ⌥⌘\. Swap, replace, widen, narrow or equalize panes. Drag the divider or double-click to reset it. The focused pane gets navigation, Find, zoom and close.
- **Reader View** — ⌥⌘R opens an article. Jump to a section or use Aa for type, spacing, width, paper and paragraph focus. Press ⌥⌘R again to return to your place.

## Everyday browsing and page tools

- **Page loading** — The loading symbol replaces the tab icon while a page loads. A small progress bar appears beside the address when there is room.
- **Connection errors** — A failed request can now identify a bad certificate, a secure connection problem, offline status, a timeout or an unreachable server. Artery offers no trust override.
- **Website messages** — Eligible foreground HTTPS pages can show an alert, confirmation or text prompt. Check the site in the heading. Never enter a password into a website prompt. Background requests, embedded frames and repeated prompts beyond three in ten seconds are refused.
- **Email and phone links** — A click on a simple email address or number on an eligible HTTPS page asks before opening another app. Check both the requesting site and destination. Addresses with extra recipients, a message body or other parameters stay blocked.

- **Navigation** — ⌘[ goes back, ⌘] forward, ⌘R reloads or stops and ⇧⌘R skips cache. Search ⌘K for visited pages. Retry failed loads. Popups you open get tabs and can return to the opener. Automatic popups stay off.
- **Find Across Tabs** — Press ⇧⌘F, type a phrase and press Return. Choose a live tab to continue in Find on Page. ⇧Return toggles Match case. Search covers workspaces in this window and skips sleeping tabs.
- **Find on Page** — ⌘F searches the focused page. Match case, wrap, go forward with ⌘G or backward with ⇧⌘G. Escape closes Find.
- **Zoom** — Use ⌘+, ⌘− or ⌘0 to zoom or reset. Exported settings include per-site zoom.
- **Share and copy** — Open the macOS share sheet, copy a full URL, copy a cleaned link with ⇧⌘C or copy a Markdown link with ⌥⌘C.
- **Open on Phone** — Type QR in ⌘K or right-click a tab. Check the link for private details. Choose Show QR code and scan it with your phone. Copy QR puts the image on the clipboard.
- **Screenshots** — Copy the visible web pane or save it as a PNG with ⇧⌘S.
- **Full-page capture** — In ⌘K choose Capture Full Page. Drag to crop, cover or frame details. Zoom to inspect. Fit shows what Copy and Save include in the flattened PNG.
- **Print and save** — ⌘P prints, ⇧⌘P exports PDF and ⌘S saves a WebKit archive. Interactive content in an archive can still require a network connection.
- **File Shelf** — In ⌘K choose Show File Shelf for up to 12 files per regular window. It floats on New Tab and collects downloads and saves. Clearing it keeps files on disk.
- **Downloads** — ⌥⌘L shows progress, cancellation and Show in Finder. Save As resolves collisions without downloading again. Each window tracks eight active and 32 finished transfers.
- **Download Folders** — Press ⇧Return on a recent HTTPS download to reuse its folder. Review, change or forget suggestions in ⌘K. You approve each save.
- **Search Downloads** — Use ⌘K → Search Downloads or press Space in Downloads. Filter by file or site. Switch among All, Active, Saved and Needs attention with ⌥← and ⌥→.
- **Download history** — Turn on Remember downloads to keep 200 file paths per regular profile. Private windows and paused history skip recording. Removing entries keeps the files.
- **Retry downloads** — Retry an eligible interrupted or cancelled HTTPS download from the original page. Choose a destination again. This starts over. Incomplete transfers do not survive a restart.
- **Uploads** — Check the requesting site in the Mac file picker before choosing files or folders.
- **Media Center** — Open from Browse, Settings → Tabs or ⌘K to see players across this window’s workspaces. Click a title to visit the tab. Muted videos can count as playing.
- **Volume Mixer** — In ⌘K, adjust a tab’s audio and video with ← or →. Space toggles mute. Click the percentage to reset. Supports standard players on the main page.
- **Solo** — Suspend other playing tabs. Resume group restores just those tabs, even after reopening Media Center if the pages stay open.
- **Media** — Suspend or resume media in a tab with ⇧⌘M. Pause media in background tabs. Inside Media Center, Space toggles suspension on the selected player and Return goes to its tab.
- **Web Inspector** — Enable inspection for an individual tab from Browse or ⌘K.

## Privacy and site controls

- **Site Controls** — Click the sliders beside the address or search ⌘K for Site Controls. Adjust zoom, manage ad blocking or suspend media without leaving the page. In Split View the controls follow the focused pane.
- **Page capture controls** — Block camera and microphone on the current page or stop an active capture. Ask again lets the page request permission again. It grants no access.
- **Site data and visits** — See what this site has stored and review options for clearing cache, website data or visits. Check the domain and subdomains in the confirmation before removing anything.
- **Suggestion privacy** — In Settings → Privacy → Address suggestions, choose Tabs & library, Tabs only or Off for this profile. Private windows can suggest only their own tabs. You can disable those too.

- **Private windows** — ⇧⌘N opens a window with disposable website data and a separate in-memory reopen stack. Regular bookmarks and history stay out of it. Files you save still remain on disk.
- **Ad Blocker Everywhere** — Turn on blocking across all profiles and private windows from Settings → Privacy. Turn it off to restore individual preferences. Reload open pages to apply changes.
- **Ad Blocker** — Type `adblock` in ⌘K to block selected third-party ads across the current profile. A private window has its own switch. Allow ads on a site for the window and reload. Blocking starts off and can miss first-party ads, embedded video ads and empty ad slots.
- **Additional blocking** — Opt into analytics tracker protection and add or remove third-party request domains on the custom blocklist.
- **Clean Links** — Remove known tracking parameters on supported links. Copy Clean URL is available separately. Check the remaining address before sharing.
- **Manage Site Data** — Find a site and clear only its cache, remove its visits, clear its WebKit data or forget both. A separate window-wide cache clear preserves cookies and offline storage.
- **Site storage** — Regular profiles use persistent WebKit storage for cookies, caches, local storage and web databases such as IndexedDB. Compatibility varies by site.
- **Camera and microphone** — Review the requesting site, allow or block capture, inspect active devices and stop capture for a page or the whole window. Real calls still need broader testing.
- **Sign-in links** — Recognized temporary sign-in URLs stay out of saved sessions, history, Recently Closed and Rewind. A late popup can wait in the background while you edit.

## Sign-in and extensions · limited preview

- **Apple Passwords** — ⌥⌘P opens the separate Mac Passwords app. This shortcut does not fill the page.
- **[Strong Password](sign-in.md#strong-passwords)** — Focus an empty password field on a supported HTTPS sign-up page and choose **Use Strong Password**. Confirm the site and username to save a generated 24-character password in Keychain and fill both fields. Review the form before you submit it.
- **[Saved test logins](sign-in.md#saved-test-logins)** — Choose Save Login in ⌘K and enter a disposable account in the Mac sheet. Click the username or empty password field on a supported form. A remembered username narrows the list to that exact account. Choose a match to sign in, [including after relaunch](sign-in.md#sign-in-after-relaunch). The toolbar also offers Saved login or a key icon. Manage Logins lets you change a saved password or remove an entry.
- **One-click demo login** — Use ⌘K and `test login` for the simplest example, or `login demos` for both. Demo Login fills and submits the two supported public practice forms, The Internet and Expand Testing. The button is restricted to those test pages.
- **Artery Logins** — Try Artery Logins presents fictional accounts on a reserved test origin. Try sign-in, approval, save, update, removal and restore using a temporary macOS Keychain. Personal credentials are outside this preview.
- **Site extensions** — On macOS 15.4 or later, review a trusted WebExtension ZIP, Firefox XPI or Mac app containing one Safari web extension. Grant temporary access to a test site in a new tab. Show the extension with ⇧⌘E, inspect permissions and close the extension tab to end access.
- **Extension autofill** — On an approved test site, use the key icon or ⇧⌘L. Search logins in ⌘K to find approved tabs. Support depends on the package. Compatibility with everyday password managers remains unverified.
- **Mac app sign-in** — A separate sign-in window handles a limited browser authentication flow. Actual delivery from third-party apps still needs confirmation.
- **Passkeys** — Browser Passkey Access reports the missing Apple approval in this build. Creating and using browser passkeys is unavailable here.

## Outside this build

- **Unavailable** — No general-purpose personal vault, direct Aside Vault import, full Chrome extension compatibility, profile deletion, cross-device sync or notarized public installer.
- **Engine and scope** — The standard app uses system WebKit. Crimson is a separate experiment. The app has no built-in AI.

[Browser guide](blood-host.md) · [Build evidence](results/blood-host/0.158/detached.log) · [MIT source](https://github.com/nyfeblade/Artery)
