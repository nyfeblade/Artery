# Browser verification · Artery 0.171

These are the 100 items marked Verify on the 224-item checklist for 0.169. The other 124 retain their previous assessment. IDs and priorities carry over.

Tested means a controlled test exercised the stated behavior within the limits in the row. Partial means only part of the workflow is implemented or tested. Missing means source review found no complete Artery feature. Open means the available evidence does not settle the question.

## 0.171 follow-up

Seven essential rows changed in build 156. Four moved from missing to partial. The other three gained coverage and remain partial. The updated tally is **5 tested, 49 partial, 21 missing and 25 open**. Among the 48 essentials, 2 are tested, 31 are partial and 15 remain open. All seven still need some user-facing verification.

See the [offscreen evidence](blood-host.md#0171-verification) for scope and [feature guide](features.md#everyday-browsing) for use. The table below preserves the 0.170 totals. The detailed findings include the 0.171 updates.

## 0.170 baseline

The run used synthetic data and a single isolated native window. No personal credentials, provider accounts, hardware approvals, external mail or calls were used. AppKit and WebKit capabilities can depend on the Mac and site.

| Priority | Tested | Partial | Missing | Open | Total |
| --- | ---: | ---: | ---: | ---: | ---: |
| Essential | 2 | 27 | 4 | 15 | 48 |
| Common | 3 | 17 | 19 | 9 | 48 |
| Specialized | 0 | 1 | 2 | 1 | 4 |
| All | 5 | 45 | 25 | 25 | 100 |

## Evidence and next work

[Core and helpers](results/blood-host/0.170/core.log) · [Windowless WebKit](results/blood-host/0.170/detached.log) · [One private diagnostic window](results/blood-host/0.170/navigation.log)

The private run covered navigation, a sign-in popup, keyboard commands and resizing. It preceded the new website dialog and contact handoff code. Those changes were tested offscreen. No physical drag, VoiceOver, external app launch or signed account test was performed. The Python fixtures use loopback. Historical checks for retired tools do not count as available features.

See [verification notes](blood-host.md#0170-verification) for reproduction. Each finding links to relevant code or a test. A missing Artery control can coexist with WebKit implementations of part of the same workflow.

1. Exercise leave-page and close prompts, focus, hover, tab transfer and file selection together in a disposable session.
2. Check cookie rules on controlled cross-site traffic. Verify live location revocation on a test device with permission.
3. Exercise multi-step logins on disposable accounts. Track passkeys and real-account readiness separately.
4. Revisit open items with controlled devices, a test merchant, synthetic media and power traces.

## First run, switching and updates

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 006 | Import history, open tabs and settings from another browser | Common | [Partial](../core/bookmark_import.blood) | HTML bookmarks, Artery settings and Artery tab sets have separate importers. No other-browser history or live session migration. |
| 009 | Choose whether startup opens a blank page, specific pages or the previous session | Common | [Partial](../core/preferences.blood) | Session restore and a manual Home command exist. No startup choice for blank, specified URLs or restore. |
| 010 | Upgrade without losing tabs, settings, sessions or access to saved credentials | Essential | [Partial](../native/profile.blood) | Legacy mirror migration and interrupted autosave recovery passed with synthetic data. Still need a signed upgrade retaining Keychain access. |
| 011 | Get clear help, version information and a way to report a problem | Common | [Partial](../native/Info.plist) | Bundle version and external guides exist. No integrated help and issue-reporting flow found. |

## Address bar and search

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 019 | Opt into live search-engine suggestions | Common | [Missing](../core/search.blood) | Suggestions come from local records. No provider suggestion request or opt-in setting. |
| 022 | Paste and go, or paste and search, in one action | Common | [Tested](../native/commands.blood) | Private pasteboard tests produced a direct URL, a provider query and an international address. Rejected multiline, file, credential and script input. No request sent. |
| 023 | Search selected text from the page’s context menu | Common | [Tested](../native/search_selection.blood) | A real selection, reusable native menu, literal provider preview and cancellation on focus loss exercised separately. No external submission or physical right-click. |
| 024 | Handle addresses with non-English names, explicit ports and local hosts | Common | [Tested](../core/navigation_tests.blood) | Both core runners handled Unicode, ports and loopback. The WebKit request builder converted an international hostname to ASCII and retained port 8443. |

## Navigation and links

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 030 | Return to the previous scroll position and form state with Back | Essential | [Tested](../tests/detached_webkit.blood.in) | Back over two navigations restored the exact draft and a scroll offset of 420 pixels on a cacheable page. Uncacheable pages may differ. |
| 031 | See loading progress and tell which tab is loading | Essential | [Tested](../core/loading.blood) | A scene test measured the half-width fill and its removal after changing tabs. WebKit supplies progress. Narrow bars retain the tab indicator. |
| 033 | See a link’s destination before clicking it | Essential | [Partial](../native/page_activity.blood) | Keyboard focus on a web link produced a destination without query or fragment and blur cleared it. Verify pointer hover and clipping in real windows. |
| 036 | Use a middle click to open links or close tabs | Common | [Open](../native/input.blood) | Command-click exists. Try an actual middle button on a link and tab row separately. |
| 038 | Copy a link, image or image address from the page context menu | Essential | [Open](../native/intelligence.blood) | Artery forwards the native WebKit menu. Check both image and link choices and their pasteboard types. |
| 039 | Save a linked file or image directly | Essential | [Open](../native/file_delegates.blood) | A loopback download reached disk. Check the specific image and linked-file context menu paths and chosen filenames. |
| 041 | See and allow a specific blocked pop-up when a legitimate site needs it | Essential | [Partial](../native/children.blood) | A user-initiated sign-in popup worked and unsolicited opening was refused. No per-block retry control. |
| 042 | Confirm links that hand off to external apps, including email and calls | Essential | [Partial](../native/site_dialog.blood) | A fresh click can request confirmation for one plain mailto or tel destination. Tested URL validation and one-use clicks. No app was launched. Other schemes remain blocked. |

## Tabs and windows

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 056 | Reopen an entire accidentally closed window with its tabs | Common | [Missing](../native/regular_windows.blood) | Open sibling windows restore at relaunch. Closing a window does not create a Recently Closed window entry. |
| 057 | Receive a warning before losing a form, upload or unsaved edit | Essential | [Partial](../native/page_activity.blood) | A changed textarea queued close review and clearing it removed the warning. Direct close, window close, quit and page navigation are guarded for detected edits. Check native decisions, uploads, frames and custom editors. |
| 058 | Use macOS window resizing, full screen, multiple displays and Spaces reliably | Essential | [Partial](../native/live_resize.blood) | The private test window shrank and grew with the WebKit frame attached. Full screen, Spaces and a second display need a device run. |
| 059 | Drag a tab between windows without losing page state or a draft | Essential | [Partial](../native/window_transfer.blood) | Headless transfer preserved a live editor, observer, draft and scroll. Physical drag between two real windows still needs a run. |

## Bookmarks, history and reading later

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 067 | Edit a bookmark’s destination without deleting it | Common | [Missing](../core/bookmark_rename.blood) | The editor changes the name or folder. It holds the destination fixed. |
| 070 | Show or hide a dedicated horizontal bookmarks bar | Common | [Missing](../core/chrome.blood) | Bookmarks have sidebar and picker surfaces only. No separate horizontal bookmarks bar. |
| 072 | Bookmark every open tab into a folder | Common | [Missing](../core/bookmark_folders.blood) | Folder browsing, queueing and saved tab sessions exist. No command files every tab into a new bookmark folder. |
| 075 | Filter history by date and remove just one visit | Common | [Missing](../core/library.blood) | Repeat visits coalesce by address. No date-indexed visit list with deletion of one occurrence. |

## Accounts, passwords and autofill

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 088 | Offer to update a saved password after I change it on the website | Common | [Partial](../native/vault_form.blood) | Manual update exists and simulated updates passed. No automatic change detection or post-change update offer. |
| 089 | Choose Never save for a particular site and manage those exceptions | Common | [Missing](../native/vault.blood) | Saving is deliberate. No persistent site exclusion list or exception editor. |
| 093 | Complete email-first and multi-step sign-in without losing progress | Essential | [Partial](../native/vault_form.blood) | An email survived a synthetic in-page step. The picker still requires one supported form. Cross-document email-first sign-in is unverified. |
| 094 | Complete single sign-on using identity providers, redirects and pop-ups | Essential | [Partial](../tests/detached_popup.blood.in) | Loopback redirects, popup approval, opener communication and draft return exercised. Real provider policies and consent remain untested. |
| 096 | Finish two-factor sign-in with a code, security key or authenticator | Essential | [Partial](../tests/detached_webkit.blood.in) | A dummy code retained leading zeroes. No end-to-end second factor, hardware key or authenticator trial. |
| 097 | Fill one-time codes offered by the operating system | Common | [Open](../native/vault_offer.blood) | No Artery code supplier found. Verify whether macOS offers a test code in this WebKit host. |
| 098 | Fill names, addresses, phone numbers and email addresses | Common | [Missing](../native/vault_picker.blood) | Matching is for saved test logins. There is no general contact or address autofill UI. |
| 099 | Use saved payment methods or a wallet at checkout | Common | [Open](../native/Artery.entitlements) | No Artery payment store. Wallet availability and checkout require a supported sandbox merchant and payment device. |
| 100 | Manage autofill data and request authentication before revealing secrets | Common | [Partial](../native/vault_store.blood) | Manage Logins can update and remove dummy accounts. No general autofill manager or authenticated reveal workflow. |

## Privacy, safety and site permissions

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 104 | Clear selected data types for a time range, including the last hour | Essential | [Partial](../native/browser_cache.blood) | Time choices cover memory and disk cache. Last-hour clearing was exercised against fresh records. Older entries and other data categories need coverage. |
| 105 | Clear selected site data automatically on exit | Common | [Missing](../native/sites.blood) | Private storage expires separately. No regular-profile exit cleanup schedule. |
| 106 | Control cookies, third-party cookies and exceptions for individual sites | Essential | [Partial](../native/site_privacy.blood) | Session rules strip outgoing request cookies by exact top host. A test server checked first-party traffic and reset. Cross-site behavior, cookie acceptance and persistence across restarts are separate gaps. |
| 110 | See a clear warning for insecure connections or invalid certificates | Essential | [Partial](../native/events.blood) | HTTP warning and typed certificate, TLS and connection errors exist. Domain/code mappings passed. Still need an end-to-end expired certificate display check. |
| 111 | Inspect certificate details and set HTTPS-only preferences | Common | [Missing](../native/cocoa.blood) | No certificate chain viewer or HTTPS-only preference found. |
| 112 | Receive warnings about deceptive sites and malicious downloads | Essential | [Open](../native/policy.blood) | URL filtering and ad rules do not establish reputation protection. Verify WebKit warnings and download handling with harmless vendor fixtures. |
| 113 | Identify the requesting site before granting a sensitive permission | Essential | [Partial](../native/capture_prompt.blood) | Camera and microphone check the requesting origin, current document and foreground. Other permission types and real device prompts remain open. |
| 115 | Allow, deny or revoke location access | Essential | [Partial](../native/site_privacy.blood) | macOS 27+ has per-page permission, exact-origin blocking and revoke by replacing or closing a view. Synthetic decisions and isolation passed. Test real prompts, system permission and active watches. |
| 116 | Manage website notifications and stop unwanted prompts | Common | [Missing](../native/events.blood) | No push subscription or per-site notification permission controls. |
| 117 | Choose a screen, app or window to share and clearly stop sharing | Essential | [Open](../native/capture_delegate.blood) | Current controls cover camera and microphone. Check screen picker and stop behavior with an isolated meeting and dummy display. |
| 118 | Control autoplay, clipboard access and intrusive site behavior | Common | [Partial](../native/site_controls.blood) | Tab suspension and unsolicited popup filtering exist. Per-site autoplay and clipboard policies are missing. |
| 119 | Review all remembered permissions for a site and reset them | Common | [Partial](../native/capture_state.blood) | Capture blocks can be reset for a page. No unified list of remembered permissions and global site reset. |
| 120 | Keep profiles, private browsing and page permissions isolated under redirects and crashes | Essential | [Partial](../tests/detached_webkit.blood.in) | Private stores, profile separation, stale form replies and recovery were exercised separately. Test a real content-process crash during an unresolved permission request. |
| 121 | Understand and control diagnostics, crash reports and usage data | Common | [Partial](../native/main.blood) | No Artery analytics controls found. Inspect release traffic and document what macOS collects separately. |
| 122 | Keep page content from impersonating browser controls and permission prompts | Essential | [Partial](../core/chrome.blood) | Chrome separates the site host from the title and capture prompts bind to a page. Full-screen and accessibility behavior require separate review. |
| 123 | Isolate unrelated sites, web content and local files from one another | Essential | [Partial](../native/policy.blood) | Top-level file URLs are denied and WebKit stores were isolated in tests. This does not certify renderer sandboxing or process separation. |
| 124 | Choose per-site rules for JavaScript, images, downloads and redirects | Common | [Partial](../core/site_controls.blood) | Per-site zoom and filtering exist. No per-origin policy editor for scripts, images, downloads and redirects. |

## Everyday sites and web apps

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 127 | Work in email, chat, calendars and shared documents throughout the day | Essential | [Open](../tests/detached_quotes.blood.in) | Form editing, selection and navigation fixtures are short. Exercise a full day of mail, calendars, chat and collaborative editing on test tenants. |
| 128 | Use shopping carts, address selection, checkout and payment redirects | Essential | [Open](../tests/detached_popup.blood.in) | Redirect and popup fixtures do not cover an actual cart, shipping flow or merchant payment sandbox. |
| 129 | Complete ordinary site verification and anti-bot challenges | Essential | [Open](../native/window.blood) | WebKit loads JavaScript and presents an app-specific identity. Test ordinary challenges on consenting test sites without bypassing them. |
| 130 | Show alert, confirmation and text-entry dialogs requested by websites | Essential | [Partial](../native/site_dialog.blood) | Native site-labelled alerts, confirmations and prompts added. Windowless refusal and copied reply tests passed. The foreground sheets still need interactive testing. |
| 131 | Support embedded players, maps, third-party widgets and sign-in frames | Essential | [Partial](../tests/detached_webkit.blood.in) | Embedded documents, a data frame and cross-origin popup messaging worked. Maps, third-party widget storage and embedded sign-in need provider tests. |
| 133 | Run service workers and supported web apps while offline | Essential | [Partial](../native/browser_cache.blood) | Cache Storage survived an HTTP cache clear. Verify service-worker registration, interception and offline relaunch independently. |
| 134 | Keep live updates, messaging and WebSocket connections working after sleep | Essential | [Open](../native/wake_checks.blood) | A title wake-up is not a network reconnect. Test a WebSocket echo connection through real Mac sleep and wake. |
| 135 | Run WebAssembly, hardware-accelerated graphics and WebGL applications | Common | [Partial](../tests/detached_webkit.blood.in) | WebAssembly instantiated. WebGL2 cleared a canvas and read the expected pixel. GPU hardware path and sustained application use remain unmeasured. |
| 136 | Install a site as a standalone web app with its own window and icon | Common | [Missing](../native/Info.plist) | The app handles web links. No per-site installation flow with its own bundle and Dock icon. |
| 137 | Allow web apps to handle eligible links and file types | Common | [Missing](../native/link_rules.blood) | Link rules route within Artery. No registered per-web-app protocol or file handlers. |

## Files, downloads and PDFs

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 142 | Pause and resume an active transfer when the server supports it | Common | [Missing](../native/file_delegates.blood) | The failed download callback ignores resume data. Retry starts a fresh transfer. |
| 145 | Open a downloaded file safely from the downloads list | Essential | [Partial](../native/local_preview.blood) | Eligible current-window downloads support an in-tab preview after a file identity check. A stale stamp is rejected. History-only entries retain Finder. Verify end-to-end sandbox access in the app. |
| 149 | Drag files onto a page and paste screenshots into web apps | Essential | [Partial](../tests/detached_webkit.blood.in) | Synthetic DataTransfer retained file bytes and the shelf handled a private drop. Verify an OS drop and a pasted screenshot into a web editor. |
| 150 | Open local images, text, HTML and PDFs in a tab | Essential | [Partial](../native/local_preview.blood) | ⌘O previews selected files in a temporary view. Detached WebKit opened synthetic text, HTML, PNG and an exported PDF. Verify the native picker and visual output. |
| 151 | Read, search, zoom, print and download a PDF in the browser | Essential | [Partial](../native/export.blood) | WebKit created a PDF and a print operation. A received PDF still needs find, zoom, print and save testing. |
| 152 | Fill PDF forms, annotate or sign and save the result | Common | [Open](../native/export.blood) | Screenshot markup exists. Check filling, signing, saving and reopening a sample PDF in WebKit. |

## Video, music and calls

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 156 | Play common audio and video formats with seeking, speed and captions | Essential | [Partial](../tests/detached_webkit.blood.in) | Three playing tabs were detected. MP4 capability, a caption cue and playback rate passed. Test real streams, seeking and caption display. |
| 158 | Play protected subscription video and music | Essential | [Open](../native/playback.blood) | No protected service was used. Verify license acquisition and playback with an authorized subscription test account. |
| 160 | Mute an entire site and remember that choice | Common | [Missing](../native/playback.blood) | Volume and suspension apply to live players or tabs. No remembered site mute preference. |
| 161 | Use system media keys and keep background audio playing | Common | [Open](../native/playback.blood) | Hidden players were detected. Check system play and pause keys, focus handoff and sustained background playback. |
| 163 | Join a video meeting, use a headset and recover after device changes | Essential | [Open](../native/capture_state.blood) | Page capture controls exist. A real call, headset switching and reconnect require devices and a test room. |
| 164 | Share a screen, tab or application with working audio where supported | Essential | [Open](../native/capture_delegate.blood) | No screen or system audio test performed. Use a disposable display in a meeting fixture and verify stop. |
| 165 | Cast or send playback to a TV or speaker | Common | [Open](../native/playback.blood) | Verify output routing and disconnect with an available external receiver. |

## Page tools and reading

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 168 | Select, cut, copy, paste, undo and redo with standard system shortcuts | Essential | [Partial](../tests/detached_keys.blood.in) | Isolated clipboard and synthesized keyboard handling passed. Check system cut, paste, undo and redo in both web and browser text fields. |
| 169 | Look up selected words and use dictation or text-to-speech | Common | [Open](../native/input.blood) | Check macOS Look Up, dictation and speech on selected text in a web page and the address field. |
| 170 | Check spelling, choose dictionaries and use text replacements | Common | [Open](../native/input.blood) | Test misspelling correction, custom dictionaries and replacements in both native and web editors. |
| 171 | Translate a page or selection and return to the original | Common | [Missing](../core/intelligence.blood) | The optional joke has a Translate entry. There is no functional translation workflow. |

## Profiles, sync and continuity

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 180 | Open a clean guest session without access to personal browser data | Common | [Partial](../native/regular_windows.blood) | The private window used a separate store and retained a synthetic draft. There is no dedicated guest profile with an independent settings lifecycle. |
| 183 | Send a tab to another device and open recent tabs from a phone | Common | [Partial](../native/phone.blood) | QR handoff is available for one link. No synced device tab list or remote send queue. |
| 184 | Choose which data syncs, resolve conflicts and disconnect a lost device | Common | [Missing](../core/browser_profiles.blood) | Profiles are local. No device enrollment, conflict resolution or remote revocation. |

## Performance and recovery

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 188 | Start quickly and accept keyboard input as soon as the window appears | Essential | [Open](../native/main.blood) | Scoped shortcut trials cover early input. Measure repeated cold launches to first accepted keystroke on this build. |
| 189 | Scroll, type, resize and switch tabs smoothly under load | Essential | [Partial](../native/live_resize.blood) | Shrink and expand passed in the test window. Synthetic state checks cover 100 tabs. Frame pacing under mixed load remains unmeasured. |
| 190 | Keep 30 to 100 mixed tabs usable with reasonable memory and CPU use | Essential | [Partial](../tests/detached_webkit.blood.in) | The 99-link test loaded only two selected destinations. This cannot establish the memory or CPU cost of 30 to 100 live mixed pages. |
| 191 | Keep idle battery drain low and avoid unnecessary background traffic | Essential | [Open](../native/window.blood) | The event loop has idle waits. Run a controlled power and traffic trace with idle and busy pages on this version. |
| 199 | Reconnect after network loss, changing Wi-Fi or waking the Mac | Essential | [Open](../native/events.blood) | Network errors have distinct messages and a simulated failed GET retried. Verify a real connection change and wake with live requests. |
| 200 | Identify a tab or extension using too much memory, CPU or energy | Common | [Missing](../native/window.blood) | No per-tab or per-extension resource monitor. |

## Accessibility, preferences and input

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 204 | Rearrange toolbar buttons and hide unwanted controls | Common | [Partial](../core/preferences.blood) | Layout and sidebar shortcuts are customizable. No general toolbar drag editor. |
| 207 | Reach every browser control by keyboard with a visible focus indicator | Essential | [Partial](../tests/detached_keys.blood.in) | Focus routing and shortcut checks passed, including a real Find and Reload in the isolated window. Full keyboard traversal still needs review. |
| 208 | Use VoiceOver to identify tabs, page origin, forms, dialogs and status changes | Essential | [Open](../core/chrome.blood) | Individual controls have accessibility labels. Listen for tabs, origin, dialog focus and announcements in a complete VoiceOver session. |
| 210 | Set default font sizes, minimum text size and preferred page languages | Common | [Partial](../core/preferences.blood) | Zoom and reading controls exist. No browser-wide minimum font or preferred page language controls. |
| 211 | Enter accented, composed and right-to-left text reliably | Essential | [Partial](../tests/detached_ime.blood.in) | A marked-text commit, accented text and mixed RTL content were exercised. Check live keyboard layouts and bidirectional caret movement. |
| 212 | Use the browser interface in a preferred language | Common | [Missing](../core/preferences.blood) | Labels are embedded English strings. No interface language selector or localized resources found. |
| 213 | Reset a broken profile or disable all add-ons for troubleshooting | Common | [Partial](../native/extensions.blood) | Per-extension access and profile recovery exist. No dedicated all-add-ons-off startup or whole-profile reset. |
| 214 | Search settings, undo a change and restore default preferences | Common | [Partial](../core/preferences.blood) | Commands include settings import and Reset Preferences to Defaults. No unified settings search with general undo. |

## Extensions, development and managed devices

| ID | User task | Priority | Artery 0.170.0 | Evidence and limits |
| --- | --- | --- | --- | --- |
| 219 | Investigate the DOM, styles, console, requests and site storage in developer tools | Common | [Partial](../native/commands.blood) | Per-view Web Inspector access toggled in WebKit. Verify the actual DOM, styles, console, network and storage panels via Safari Develop. |
| 220 | View page source, simulate devices and disable cache while debugging | Common | [Open](../native/commands.blood) | Inspector enablement alone does not demonstrate source viewing, device emulation or disabling cache. Test all three in the connected inspector. |
| 221 | Use localhost, development certificates, proxy settings and enterprise authentication | Specialized | [Partial](../core/navigation_tests.blood) | Loopback HTTP requests and explicit ports passed. Test trusted local TLS, managed proxies and enterprise sign-in separately. |
| 222 | Manage browser policies, extension rules and updates across an organization | Specialized | [Missing](../native/Info.plist) | No managed policy schema, fleet update facility or centrally enforced add-on allowlist. |
| 223 | Use specialized device APIs for connected hardware when needed | Specialized | [Open](../native/cocoa.blood) | Camera and microphone have native bridges. Specialized web device APIs need separate hardware and permission tests. |
| 224 | Choose a secure DNS provider or inspect network diagnostics | Specialized | [Missing](../native/window.blood) | No in-app secure DNS chooser or network diagnostics console found. |
