# Delivery sequence
[Product tests](product.md) define success. [Engineering decisions](architecture.md) describe the dependencies. Each stage requires evidence before making claims about it.

1. **Set the product bar.** Capture daily workflows, visual direction and pass criteria. Name open decisions. Check Blood linkage, WebKit availability and credential constraints.
2. **Browse.** Deliver a launchable macOS app. Submit an address or search from native chrome. Render a real site, follow links, go back, reload and recover from failure. Prove this with WebKit before adding command UI.
3. **Keep work.** Add stable tab identity, keyboard switching, undo close, pinned pages, session recovery, private windows, history, downloads, find and zoom. Verify recovery, origin changes, shortcuts and process failures on fixtures. Begin 1/10/100-tab measurement here.
4. **Make switching worthwhile.** Test passwords, passkeys and extensions with signed test profiles early. Build the best verified provider path and measure sign-in steps versus Aside. Treat entitlement and provider failures as compatibility findings. Require a separate credential design review before accepting real secrets.
5. **Make power discoverable.** Route ⌘K to actual tabs and commands. Add ranking, aliases, keyboard actions, previews and context-aware choices. Expand customization, layouts, shortcuts, workspaces, splits, media, site controls and integrations. Audit VoiceOver, focus and contrast at each change.
6. **Reduce cost without losing work.** Measure the app and descendants. Restore on demand, protect live work, throttle background activity and verify under memory pressure. Keep cold starts, first use, hot switches and reactivation separate. Publish reproducible comparison data.
7. **Close compatibility gaps.** Run the product matrix on real sites. Decide on a second engine and extension strategy using concrete evidence. Test optional local automation separately, with explicit consent and no built-in AI. Decide sync only after local data and recovery are trustworthy.
8. **Earn daily use.** Import on copies with undo, run multi-week reliability and energy trials, test crash recovery and clearing data, review security and accessibility, verify signed updates and rollback. Gate broader release on independent checks and user approval.

## Blood host migration

The [standalone Blood app](blood-host.md) is the target for replacing the Swift host. Version 0.17.0 added background saves, lazy session restore, crash recovery, private windows and a searchable library. Version 0.18.0 added live Split View, persistent pairs and an input layer that keeps the sites visible under ⌘K. Version 0.19.0 adds Find on Page with pane-specific focus, case matching, keyboard shortcuts and late callback handling. Version 0.20.0 brings Split branding, per-window backgrounds, link policy, popup tabs, explicit GET retry and a WebKit termination handler. Version 0.21.0 adds single-tab WebExtension access, a permission review and a two-account sign-in fixture in Blood. Both Bitwarden sample packages reached review. Their login and passkey flows remain unverified. Version 0.22.0 adds downloads, upload dialogs, per-window transfer history and close confirmation. Interactive saves outside the container and external file providers still need verification.

Version 0.23.0 routes five navigation shortcuts directly from WebKit windows. Its [100-tab checks](results/blood-host/0.23/timings.md) measure ⌘K opening, filtering, tab selection and page response separately. Keep page reactivation, real input methods and non-US keyboard layouts on the test list.

Version 0.24.0 adds [site data controls](blood-host.md#manage-site-data) to regular and private Blood windows. Cache, cookies, local storage, history and closed tabs have loopback coverage. Keep partitioned and offline stores, large profiles and assistive technology in the compatibility matrix.

Version 0.25.0 adds [bookmark transfers](blood-host.md#move-bookmarks) to the Blood host. A synthetic 10,000-entry library covers review, capacity, folder search and a round trip. Verify real exports from individual browsers, external file locations and VoiceOver next.

Version 0.26.0 adds [external web links and Mac app sign-in](blood-host.md#web-links-and-app-sign-in) in Blood. macOS opened ordinary links in a test copy across launch, an existing session and a private-only window. The sign-in tests simulate the caller. Verify actual system delivery on a separate test account as well as real provider behavior and passkeys.

Version 0.27.0 adds [site icons](blood-host.md#site-icons) to Blood. Pinned tiles, regular rows and top tabs share the live document’s image. The 100-tab test tracks individual icon requests, drafts and the number of textures in use. Test sites that replace their icon after loading, other displays, accessibility and long sessions next.

Version 0.28.0 fixes [typing immediately after a tab switch](blood-host.md#switch-and-type). Two web editors, a new tab, invalidated input and 100 distinct drafts have local coverage. Check rapid typing on other keyboard layouts, composition, split panes, accessibility and real editors. Keep measuring page reactivation separately from input delivery.

Version 0.29.0 adds [camera and microphone controls](blood-host.md#camera-and-microphone) in Blood. Simulated requests cover document changes, separate windows, background use, timeouts and stopping multiple calls. Test macOS consent, real calls, cached WebKit decisions and assistive technology before relying on these controls.

Version 0.30.0 preserves [typing immediately after Return in ⌘K](blood-host.md#switch-and-type). The [100-tab tests](blood-host.md#030-verification) separate focus, page events, text entry and confirmation. Keep testing real editors, composition and different keyboard layouts. Measure paint on hardware and investigate delayed background page callbacks without sacrificing power or draft retention.

Version 0.31.0 improves [⌘K from New Tab and large libraries](blood-host.md#031-verification). It groups the initial overlay frame with pending window changes and routes New Tab navigation shortcuts through the same menu items as web pages. Repeat under display changes, real keyboard layouts and sustained browsing. Keep tracking slow page confirmations and the longest individual keystrokes.

The 0.16 desktop alpha is the feature reference. Before changing the default build, test the same workloads in each host. Port remaining navigation, website permissions and provider integration. Keep the two profiles separate during development.

Version 0.32.0 adds [Control–Tab](blood-host.md#switch-and-type) and a focus check for typing on a return visit. The [switching tests](blood-host.md#032-verification) distinguish repeated work on two tabs, a complete sweep of 100 tabs and returning after idle time. A fast pair does not establish that every switch meets the 50 ms goal.

Version 0.33.0 lets you select a [Mac app with a Safari web extension](blood-host.md#extensions-for-one-site). The sandboxed Blood app passed the synthetic two-account workflow from both package types. The three Bitwarden packages reached review. Its [Safari startup test](sign-in.md#isolated-startup-results) still showed no sign-in controls. Check the system file picker with a separately signed test app and test provider recognition on controlled sites before any daily-use recommendation.

Version 0.34.0 changes how quiet windows wait for work and checks WebKit document focus before sending text queued with a tab switch. The [idle comparison](blood-host.md#034-verification) includes the WebKit helpers and every draft after reactivation. Repeat on sites with timers, video and collaborative editors, with battery power and with multiple displays. Fast switches after a pause leave the separate delay immediately after loading 100 tabs unresolved.

Version 0.35.0 adds Firefox XPI import and a [⌘K shortcut to an approved extension tab](blood-host.md#035-verification). The local form verifies the chosen test account after switching. The [Proton Pass startup check](sign-in.md#isolated-startup-results) showed a popup with no detected sign-in option. Check a signed, supported provider on a controlled HTTPS domain before recommending a switch. Keep passkey registration and authentication as separate milestones.

Version 0.36.0 [preserves rapid tab shortcuts](blood-host.md#036-verification) when a restored page has yet to load. The test checks the actual server requests, pinned order, both editors and the last displayed tab. Shuffling the order of 100 live tabs reproduced long page delays without ⌘K. Investigate WebKit scheduling with real documents and randomized intervals, measure first visible pixels, and keep physical key repeat and composition in the input matrix.

Version 0.37.0 adds [direct access to Apple Passwords](blood-host.md#open-passwords). The [isolated Dashlane popup](blood-host.md#037-verification) reached a visible sign-in control after both ⌘K and ⇧⌘E. Verify the next step on a controlled test site, identify the WebKit errors and test real provider authentication before evaluating one-click login. Verify passkeys separately.

Version 0.38.0 adds [numbered tab shortcuts](blood-host.md#038-verification) to the Blood host. The local keyboard tests cover the first eight positions, the final tab, reordered pins, jumps mixed with next and previous steps, and typing into the destination. Test physical keys, non-US layouts, menu remapping and accessibility. Measure first visible response on real pages separately from the delayed timer and visibility callbacks.

Version 0.39.0 adds [download name recovery](blood-host.md#039-verification). The local tests cover conflicts before and during a download, cancellation and saving the original bytes under a new name. Verify successful native saves outside the sandbox container, external disks, file providers and recovery after a restart. Investigate the remaining WebKit diagnostics when a destination is declined.

Version 0.40.0 measures [what appears when changing tabs](blood-host.md#040-verification) and briefly keeps recently used WebKit views attached. Verify the cost on smaller Macs and larger displays. Investigate delayed page updates during rapid switching, WebKit wakeups after release and behavior under memory pressure.

Version 0.41.0 adds [Memory Saver and a system pressure response](blood-host.md#041-verification). Compare both modes on smaller Macs with live calls, active media and large editors. Repeat under sustained real pressure and on battery before making energy or reliability claims.

Version 0.42.0 adds [login autofill commands](blood-host.md#042-verification) scoped to the active extension tab. Dashlane reached an email field offline. WebKit reported errors for all three Bitwarden packages. Check provider readiness, two-account selection, locked vaults, MFA, save and update on signed builds with synthetic accounts. Test passkeys separately.

Version 0.43.0 gives the displayed pages a [distinct surface in Blood UI](blood-host.md#043-verification) when switching tabs. Keep measuring address and page alignment, including during back-to-back shortcuts, split changes and delayed page updates. Exercise cross-site navigation and real monitors at different refresh rates before treating alignment as verified across sites.

Version 0.44.0 [combines title repaints during rapid tab changes](blood-host.md#044-verification). The new tests separate conflicts, late matches and missing observations. Repeat with changing origins, pages that update their title continuously, other refresh rates and real key repeat. Reduce the remaining mismatch and page reactivation delays without dropping frames or delaying input.

Version 0.45.0 adds [sidebar pinning, a continuous New Tab background and web search](blood-host.md#045-verification) to the Blood host. Validate the sidebar drag on a physical trackpad and test the updated fields with an input method. Test provider result pages, redirects and real keyboard and VoiceOver use. Keep ordinary ⌘K text local. Verify existing login providers and passkeys with synthetic accounts before recommending a switch from Aside.

Version 0.46.0 adds [searchable actions and reversible palette navigation](blood-host.md#046-verification). Confirm the new Return shortcuts, repeated opening and immediate typing with physical keyboards, VoiceOver, WebKit and input methods. Compare the 100-tab timing with earlier builds separately from the windowless regression checks.

Version 0.47.0 adds [Side Trips and per-tab drafts](blood-host.md#047-verification). Verify Shift-click, nested navigation, focus and Escape with the foreground fixture. Check responsive sites for scroll changes when the split resizes, and exercise both editors with real input methods.

Version 0.48.0 adds an [optional ad blocker](blood-host.md#048-verification) on Blood 0.0.25. The portable host matcher remains independent of WebKit.

Version 0.49.0 [holds first loads during rule preparation](blood-host.md#049-verification), preserves the preference after failure and reuses compiled rules across windows. Detached WebKit checks cover synthetic requests, private model isolation and session recovery. Verify live menu state, real focus, keyboard cancellation and cold links sent by another app before expanding the list.

Version 0.50.0 adds [local login search](blood-host.md#find-an-approved-site). In the [detached provider test](blood-host.md#050-verification), a locked sample provider left both fields empty and an old result expired on reload. Verify the foreground handoff and a real provider with disposable accounts before recommending a switch.

Version 0.51.0 adds [on-demand background tabs](blood-host.md#background-tabs) and immediate removal of hidden warm views at the next refresh under memory pressure. The [detached test](blood-host.md#051-verification) checks requests and document preservation. Verify physical ⌘-click, tab selection and actual process-family memory with the foreground suite before making performance claims.

Version 0.52.0 [handles links from other apps in batches](blood-host.md#052-verification). The detached test exercises the Mac event callback and a session restart with the blocker enabled. Verify cold and warm delivery from Launch Services on a test account, including focus when a sheet closes and when a queued keyboard command finishes.

Version 0.53.0 [keeps a later field shortcut after an unsuccessful editor handoff](blood-host.md#053-verification). Detached keyboard tests exercise pending focus, the original two-tab query, held keys, intentional second presses and changed documents. The historical extra byte remains unexplained. The 0.55 tests below cover composed text offscreen.

Version 0.54.0 adds [Bring Back](blood-host.md#bring-back) to Side Trips. The detached checks cover live selections, draft preservation, stale commands and copying to a test pasteboard. Test the physical shortcut, titlebar button, VoiceOver and long excerpts on a separate test desktop when approved.

Version 0.55.0 [keeps address drafts and selections](blood-host.md#055-verification) across repeated ⌘L and palette dismissal. The offscreen Mac text client accepted repeated accents and Japanese composition after an emoji. Trace the older typing discrepancy using synthetic event counts and field revisions. A real input source and foreground focus still need an approved interactive test.

Version 0.56.0 [holds trailing input across Side Trip Escape](blood-host.md#056-verification), clears all window associated objects on close and replays the two-tab `draft 1 f` query through Blood UI’s `interpretKeyEvents:` offscreen. Every synthetic key produced one byte and one field revision for both `keyCode = 0` and physical key codes. The historical 0.45 extra-byte failure did not recur offscreen and still awaits an approved foreground run.

Version 0.57.0 adds [per-site Ad Blocker exceptions](blood-host.md#057-verification) (`Allow Ads on This Site` / `Resume Blocking Ads on This Site`) in ⌘K and the Browse menu. Blood generates exact-host `if-top-url` `ignore-previous-rules` entries for WebKit subresources and checks the same host set for embedded frames, keeping exceptions temporary and isolated per window. Detached WebKit checks verified 9/9 allowed resources on an excepted host, 0/9 for non-matching hosts including subdomains and 0/9 after resuming blocking.

Version 0.58.0 adds [Pinned Home URLs](blood-host.md#058-verification) (`Return Pin to Home` and `Set Pin Home Here`). Ordinary clicks on a pinned tile always return to the live tab; Return Pin to Home transfers the live drifted WebKit view to a regular tab without reloading it and opens the saved home URL in the pin. Detached WebKit checks verified one request for the home URL and zero reloads on the transferred editor, preserving draft text, selection and 400-pixel scroll.

Version 0.59.0 adds [Rewind Window (`⌥⌘Z`)](blood-host.md#059-verification) alongside Close Other Tabs, Close Tabs Below and Move Tab Up/Down. Structural tab and split layout changes push bounded in-memory per-window snapshots; rewinding restores tab order, pins, home URLs, split pairs, divider shares and active focus together while keeping live pages untouched and leaving restored background tabs dormant until selected. Detached WebKit checks verified zero reloads on the live editor, one load for the restored split partner and zero requests for a background rewound tab.

Version 0.60.0 adds [Explicit Tab Sleep](blood-host.md#060-verification) (`Sleep Inactive Tabs` in ⌘K and Browse). Artery never silently discards background work; when requested explicitly, an isolated WebKit probe returns only a numeric edit/media bitmask (failing closed on timeout or error) so clean background tabs sleep and wake on demand while pinned, split, extension, capturing, edited and playing media tabs stay live. Detached WebKit checks verified sleeping a clean tab, waking it once on demand and protecting live edited and playing-media tabs.

Version 0.61.0 adds [Read in Place](blood-host.md#061-verification) (Side Trip reading shelf). Shift-clicking additional links from the home pane of an active Side Trip queues up to 32 links lazily without loading them until stepped to via `⌥⌘]` / `⌥⌘[`, right-pane chevrons, Browse or ⌘K. Detached WebKit checks verified 5-link lazy queuing, single-GET on-demand loads, zero-reload reuse of visited shelf views, clean discarding, zero requests for unvisited shelf links and full home-editor preservation on return.

Version 0.62.0 adds [Named Workspaces](blood-host.md#062-verification) (up to 8 per regular window, persisted backward-compatibly in `window-v1.json`, strictly isolated from private windows). Each workspace keeps its own tabs, pins, split pairs, Side Trips, reading shelves and Rewind history while sharing a monotonic tab ID space so live WebKit views survive workspace switches and tab moves with zero reloads. Detached WebKit checks verified live editor survival across workspace switches and `window-v1.json` round-trip persistence.

Version 0.63.0 adds [Per-Site Zoom Memory and Clean URL Copy (`⇧⌘C`)](blood-host.md#063-verification). Zoom adjustments save per exact host across navigations and restarts, stay isolated in private windows and clear on Forget Site; Clean URL Copy strips common tracking query parameters locally in pure Blood while keeping real parameters and fragments intact. Detached WebKit checks verified 125% → 100% → 125% cross-host zoom transitions and `window-v1.json` round-trip persistence.

Version 0.64.0 adds [Native Media Suspension (`⇧⌘M`), Background Media Pause and Per-Tab Web Inspector](blood-host.md#064-verification). Per-tab media suspension uses paired WebKit `setAllMediaPlaybackSuspended:completionHandler:` calls with a clickable location-strip resume button, background pause uses one-shot `pauseAllMediaPlaybackWithCompletionHandler:` across committed background tabs, and per-tab Web Inspector toggles `WKWebView.isInspectable` while excluding extension tabs and clearing on tab close. Detached WebKit checks verified real `WKMediaPlaybackStateSuspended` transitions, background audio pause and `isInspectable` toggling.

Version 0.65.0 adds [Custom Search Engines, Quick Keywords (`?ddg`, `?g`, `?sp`, `?kw`) and Portable Settings Export/Import](blood-host.md#065-verification). Quick keywords work across ⌘K, ⌘L and New Tab with HTTPS-only validated `%s` templates persisted in `window-v1.json`; portable settings snapshots export/import preferences, custom engines and per-site zoom (applying live zoom immediately and refusing overwrites or symlinks) while strictly excluding tabs, history, bookmarks and site data. Detached WebKit checks verified export/import, live zoom application, invalid file rejection, profile round-trip and Reset Preferences to Defaults.

Version 0.66.0 completes [0.16 Library and Navigation Parity](blood-host.md#066-verification) in the standalone Blood host, adding Pause History (persisted in `window-v1.json` and portable settings), Clear History… (destructive native confirmation sheet and atomic dual-copy disk commit preserving bookmarks), Show Session Folder in Finder, Search Open Tabs (`⇧⌘A`) and trackpad pinch magnification (`setAllowsMagnification:`). Detached WebKit checks verified Pause History suppression and persistence plus atomic Clear History with bookmark preservation.

Version 0.67.0 adds [Native PDF (`⇧⌘P`) and Web Archive Export](blood-host.md#067-verification) using WebKit’s `createPDFWithConfiguration:completionHandler:` and `createWebArchiveDataWithCompletionHandler:` APIs, bound to tab and document revision with filename sanitization, header/size validation and exclusive `RENAME_EXCL` atomic saving. Detached WebKit checks captured real rendered PDF and `.webarchive` files and verified overwrite refusal.

Version 0.68.0 adds [Workspace Domain Link Routing and Automatic Clean Links](blood-host.md#068-verification). External links from Mac apps route by most-specific exact or subdomain rule to the matching regular workspace with an explicit notice and zero reloads on the previous workspace’s live editors, strictly respecting private boundaries; opt-in Clean Links strips common tracking query parameters on explicit, background and external links before requests leave the Mac. Detached WebKit checks verified wire-level tracker stripping, zero-reload workspace routing and `window-v1.json` round-trip persistence.

Version 0.69.0 adds [Hard Reload (`⇧⌘R`), HTML5 Element Fullscreen and Tab Back/Forward History Jump in ⌘K](blood-host.md#069-verification). Browser WebKit configurations now enable `elementFullscreenEnabled`, `Browse → Reload Without Cache` (`⇧⌘R`) calls `reloadFromOrigin` to bypass stale HTTP caches, and **⌘K** lists up to 8 back and 4 forward entries from the active tab’s `WKBackForwardList` bound to the current document revision for multi-step navigation. Detached WebKit checks verified `isElementFullscreenEnabled`, multi-step back/forward jumps, stale-revision rejection and cache-bypassing hard reloads.

Version 0.70.0 adds [Built-in Distraction-Free Reader View (`⌥⌘R`)](blood-host.md#070-verification). On explicit request, an isolated `WKContentWorld` (`dev.artery.reader`) extracts article headings, paragraphs, code blocks, lists, blockquotes and safe links into a closed Shadow DOM overlay styled in Artery’s light and dark themes without mutating host DOM or reloading. Detached WebKit checks verified mounting, live light-to-dark re-theming, zero-reload exit with host form inputs intact and clean refusal on short non-article pages.

Version 0.71.0 adds [Custom Blocklist and Expanded Analytics Tracker Protection](blood-host.md#071-verification). Users can toggle a curated 14-domain cross-site analytics/telemetry preset or block/unblock up to 128 custom third-party domains via **⌘K**, persisted backward-compatibly in `window-v1.json` and portable settings and inherited by private windows. Both WebKit content rules and Blood’s embedded-frame matcher enforce the combined list without polluting the shared default rule cache. Detached WebKit checks verified real WebKit compilation of the expanded list, 0/9 third-party resource delivery on `custom-ads`, settings export/import and profile round-trip persistence.

Version 0.72.0 adds [Tab Organization (`Close Duplicate Tabs`, `Sort Tabs by Domain`) and `Copy Markdown Link` (`⌥⌘C`)](blood-host.md#072-verification). Both organization actions protect pinned tabs and live documents (zero reloads) and record Rewind Window snapshots so `⌥⌘Z` restores the exact prior tab set or order in one step; `Copy Markdown Link` strips tracking parameters, sanitizes brackets and encodes URL parentheses. Detached WebKit checks verified deduplication, domain sorting with an intact live editor, two-step Rewind and isolated pasteboard Markdown copy.

Version 0.73.0 [protects live copies during duplicate cleanup and speeds up domain sorting](blood-host.md#073-verification). Test detached WebKit against same-URL pages with different state. Keep the tab and its document alive whenever a check is inconclusive. Further work includes checking custom editors and applying similar safeguards to other bulk actions.

Version 0.74.0 adds a [Keychain-backed offline login preview](blood-host.md#074-verification). The next milestone is independent [credential storage and sign-in review](sign-in.md#artery-logins-review), then two synthetic accounts on a controlled HTTPS site. Test passkey registration and authentication separately on an appropriately signed build. Keep personal accounts and imports disabled.

Version 0.75.0 adds [one-click sign-in on two HTTPS practice sites](blood-host.md#075-verification) using only public test accounts. Keep the allowlist closed. Next, verify macOS browser passkey provisioning and complete a controlled registration and authentication round trip. Review the production store and form policy independently before requesting personal credentials.

Version 0.76.0 moves the demo Keychain work to a background queue and adds [practice site shortcuts](blood-host.md#076-verification) in ⌘K. The [passkey check](sign-in.md#passkeys-on-macos) compares the signed app and embedded profile. The next step needs an approved development profile, a test signing identity and a controlled relying party.

Version 0.77.0 extends [draft protection](blood-host.md#077-verification) to all three group close commands, checks nested open shadow roots and reduces the cost of closing many duplicates. Editors that hold edits only in JavaScript still need a way for users to keep a tab open during cleanup.

Version 0.78.0 adds [Keep Tab Live](blood-host.md#keep-tab-live) for pages with in-memory work, preserves draft fields across workspace switches and [fixes Rewind after moving a tab](blood-host.md#078-verification). Check third-party editors, tab visibility and accessibility on a separate test account before claiming daily-use reliability.

Version 0.79.0 adds a [Blood UI account picker and simulated second factor](blood-host.md#079-verification). Keep testing account selection and changed forms with disposable records. The [review requirements](sign-in.md#artery-logins-review) still apply to storage, real site support and passkeys.

Version 0.80.0 adds [retry after an offline sign-in failure](blood-host.md#080-verification). Both public practice sites passed a separate HTTPS test after binding each click to the original form and controls. Continue to test real foreground interaction and assistive technology with synthetic data before relying on those paths.

Versions 0.81.0 and 0.82.0 added [workspace tab search](blood-host.md#081-verification) and [keyboard handoff](blood-host.md#082-verification) when switching destinations. Verify the first typed characters in a foreground editor with permission.

Version 0.83.0 adds [removal and restoration of offline sample logins](blood-host.md#083-verification). Keep these disposable stores separate from any future app-scoped production Keychain. The [review requirements](sign-in.md#artery-logins-review) remain in force.

Version 0.84.0 adds [Recently Closed](blood-host.md#find-a-closed-tab) across workspaces. The [offscreen checks](blood-host.md#084-verification) cover foreground and background restore, request counts and clearing history. Verify physical shortcuts and VoiceOver in a foreground build with permission.

Version 0.85.0 adds [Use Another Account](blood-host.md#use-another-account). The [offscreen checks](blood-host.md#085-verification) cover site selection and storage isolation. Verify foreground focus, VoiceOver and two simultaneous synthetic sign-ins on a controlled HTTPS site before a real-account trial.

Version 0.86.0 adds [Clear Browser Cache](blood-host.md#clear-browser-cache) to the Blood host. The [offscreen checks](blood-host.md#086-verification) track which cached resources were fetched again across regular and private tabs. Keep large profiles, real sheet focus, partitioned caches and service workers on the test list.

Version 0.87.0 adds [local profiles](blood-host.md#browser-profiles), a sidebar bookmark entry and typed navigation that preserves pins. The [offscreen checks](blood-host.md#087-verification) cover separate stores, bookmark controls, profile saves and the offline login trial. Verify simultaneous profile windows, foreground switching and restart with disposable sites. Keep real accounts out of the [Keychain trial](sign-in.md#data-protection-keychain-trial).

Version 0.88.0 adds [bookmark folders](blood-host.md#bookmark-folders) and queues up to 100 bookmarks without switching away. The [windowless checks](blood-host.md#088-verification) cover navigation, profile persistence, HTML exchange and lazy requests. Verify focus, VoiceOver and the full native menu flow with disposable bookmarks during an approved foreground pass.

Version 0.89.0 adds [Auto Side Trips](blood-host.md#auto-side-trips-for-pins) as a per-pin choice. The [windowless checks](blood-host.md#089-verification) cover profile persistence, stale clicks, link cleaning and preserving the original document. Native mouse delivery still needs a foreground check.

Version 0.90.0 adds [Little Artery](blood-host.md#little-artery) for external web links. The [windowless checks](blood-host.md#090-verification) cover profile ownership, toolbar actions, live page adoption and dismissal. Verify Launch Services, keyboard focus and window behavior separately with approval.

Version 0.91.0 adds [tab folders](blood-host.md#tab-folders) to the Blood sidebar. The [checks](blood-host.md#091-verification) cover grouped tab order, private actions, workspace transfer, rewind, profile persistence and an editor that stays live through collapse. Test trackpad drags on a scrolled sidebar, keyboard focus and spoken labels on the next approved foreground run.

Version 0.92.0 adds [persistent home icons](blood-host.md#site-icons) and live resize for the Blood browser. The [checks](blood-host.md#092-verification) use local sites, headless events and detached WebKit views. Confirm frame pacing and page alignment during physical drags on the next approved foreground run.

Version 0.93.0 matches site icons to 16-point tab and pin slots. The [Retina checks](blood-host.md#093-verification) exercise SVG priority, real bitmap dimensions, legacy thumbnails and the rendered sidebar. Verify multiple display scales in an approved foreground run.

Version 0.94.0 adds [Group Tabs](blood-host.md#group-several-tabs), reversible folder actions and an [8 MB app ZIP budget](blood-host.md#download-size). Keep the full feature set and all backgrounds offline. Compare [Search](competition.md#search) on the same Mac before drawing performance conclusions. Validate the picker with keyboard, pointer and VoiceOver on the next approved foreground run.

Version 0.95.0 adds [same-window wake](blood-host.md#wake-a-sleeping-tab) to explicit sleep. Test changing article heights, pages with their own scroll containers and 100 tabs under memory pressure before expanding this behavior. Keep sleep a deliberate choice.

Version 0.96.0 keeps [sign-in popups](blood-host.md#sign-in-popups) with their opener through cleanup and workspace changes. Verify trusted clicks, redirects, user cancellation and focus return against a controlled identity provider on the next approved foreground run. Keep real accounts out of testing.

Version 0.97.0 protects [session recovery](blood-host.md#sign-in-and-restart) during sign-in across workspaces, pins and popups. Follow up with a controlled sign-in that returns to an ordinary page after a redirect. Verify that the final page survives restart and that stale callbacks cannot overwrite it.

Version 0.98.0 makes [8 MB a review threshold](blood-host.md#download-size). Keep every feature and offline asset. Review the size breakdown after each signed build and prefer lossless packaging savings. [Autosave checks](blood-host.md#098-verification) cover a completed sign-in during an older save, sustained title changes and waiting profiles. Measure disk activity and responsiveness under sustained load with 100 tabs before claiming a speed improvement.

Version 0.99.0 [measures session writes](blood-host.md#099-verification) with 100 tabs, coalesces background title changes and repairs interrupted profile saves. Next, measure input latency with a busy writer and realistic bookmark and pin collections. Keep synthetic timing results separate from visible response measurements.

Version 0.100.0 [measures a warm command and tab switch during autosave](blood-host.md#0100-verification) with real file writes. The writer reuses unchanged bookmark data under a revision check. Next, measure cold ⌘K opening, the first character after a bookmark edit and task completion in large libraries. Visible frame timing requires an approved foreground run.

Version 0.101.0 [measures the first ⌘K query after import, restore and filing](blood-host.md#0101-verification). A folder move refreshes one matching bookmark row and retires older commands. The windowless comparison covers 100 tabs, 512 visits and 10,000 bookmarks through dispatch.

Version 0.102.0 [restores removed bookmarks](blood-host.md#restore-a-removed-bookmark) from a notice, the picker, ⌘K or the Library menu. [Windowless checks](blood-host.md#0102-verification) cover 10,000 folders, an overlapping autosave, stale commands, private windows and keyboard focus. Physical pointer and VoiceOver checks remain open.

Version 0.103.0 [tracks in-page sign-in steps](blood-host.md#0103-verification) for approved site extensions. The isolated test covers two-step forms, a same-address retry, queued actions, callback privacy and returning to the tab. Verify real foreground account selection separately.

Version 0.104.0 [expires stale login choices at a fixed address](blood-host.md#0104-verification). Detached checks cover replacement, edits reversed before a reply, canceled and superseded choices, and fresh retries. Verify focus, dismissal and keyboard selection in a foreground build when approved. Keep real credentials out of the preview.

Version 0.105.0 [refreshes expired login choices in place](blood-host.md#0105-verification). The keyboard and click checks cover the separate refresh and activation steps. Verify the interaction in a foreground build when approved, including VoiceOver announcements, a held Return key and a site replacing the form twice.

Version 0.106.0 [preserves login search during navigation](blood-host.md#0106-verification). Same-address reloads, a sign-in callback and leaving the approved origin have windowless coverage. Check the foreground flow with a trusted test extension when approved. Keep account data synthetic.

Version 0.107.0 moves both builds to [Blood 0.0.26](toolchain.md) and [refreshes background login results](blood-host.md#0107-verification) without losing a draft. Check switching and focus in a visible window when approved.

Version 0.108.0 adds [Open Site in Profile](blood-host.md#0108-verification). The detached checks exercise the destination store and preserve drafts. With permission, verify window activation, a cold profile launch, returning to Personal and sign-in using synthetic accounts.

Version 0.109.0 adds [Resume Address Draft](blood-host.md#resume-an-address-draft). [Offscreen checks](blood-host.md#0109-verification) cover an interrupted split, a restored profile and a same-address reload. With permission, check native focus and input methods while switching between windows.

Version 0.110.0 [keeps the first keystrokes after resuming a draft](blood-host.md#0110-verification). The new input benchmark covers 1, 10 and 100 tab records. Visible latency and live input methods still require a foreground test with permission.

Version 0.111.0 [expires pending login choices on window changes](blood-host.md#0111-verification). Two disposable WebKit stores exercise the same site under matching tab numbers. Still verify actual window activation, provider popovers and system authorization on a provisioned Mac with synthetic accounts.

Version 0.112.0 adds [save and update choices for fictional logins](blood-host.md#0112-verification) after a successful local sign-in. The test accounts remain disposable and scoped to a window. Keep personal credentials out until the storage, recovery and form handling review is complete.

Version 0.113.0 [expires sign-in actions across in-page navigation](blood-host.md#0113-verification) and offers a separate refresh in ⌘K for the two practice sites. Loopback history, in-memory forms and the synthetic extension exercise the new checks. Real provider compatibility and provisioned storage still need verification.

Version 0.114.0 improves [multilingual command search](blood-host.md#search-in-different-languages) and reuses the existing bookmark order on the initial screen. [Offscreen measurements](blood-host.md#0114-verification) include 100 tab records and 10,000 bookmarks. Visible response, composition with a physical input method and equivalent accent encodings still need work.

Version 0.115.0 adds [Rename Bookmark](blood-host.md#rename-a-bookmark) to the actions for a saved page. [Windowless checks](blood-host.md#0115-verification) cover canceling, stale edits, a restart and HTML exchange with 10,000 bookmarks. Verify native focus, text composition and VoiceOver with permission.

Version 0.116.0 adds [Switch to Open Tab](blood-host.md#switch-to-an-open-page) for bookmarks and history. [Windowless checks](blood-host.md#0116-verification) cover live and waiting tabs, exact URL matching, stale requests, duplicate addresses and profile isolation. Verify physical key timing and VoiceOver with permission.

Version 0.117.0 adds [passkey build status](blood-host.md#browser-passkey-access) to ⌘K and rechecks authorization before showing approval. [Simulated replies](blood-host.md#0117-verification) cover revocation, cancellation and delayed callbacks. Apple provisioning and a controlled website test remain open.

Version 0.118.0 matches [equivalent spellings](blood-host.md#search-in-different-languages) in local searches while preserving stored text and exact destinations. The [verification](blood-host.md#0118-verification) covers Unicode 18, a separate accent from the Mac text client and 100-tab search timings.

Version 0.119.0 cancels [Bring Back](blood-host.md#bring-back) if either page changes its URL during the read, even briefly. [Three trips from one editor](blood-host.md#0119-verification) preserved the draft, selection and scroll position in both window modes offscreen. Discard Shelf Item now checks for unsaved edits and playing media before closing a page.

Version 0.120.0 fixes [Rewind Window](blood-host.md#rewind-window) counting untouched background tabs as reloads. [Offscreen checks](blood-host.md#0120-verification) restored a discarded shelf item after several layout changes and kept later edits and navigation intact.

Version 0.121.0 adds [Side Trips from ⌘K](blood-host.md#side-trips) and guards typing during [Bring Back](blood-host.md#bring-back). [Offscreen checks](blood-host.md#0121-verification) use two live WebKit documents and a stand-in responder. Confirm physical keyboard delivery and draft focus in a foreground trial.

Version 0.122.0 [checks sign-in during Side Trips](blood-host.md#0122-verification). A pending demo lookup ends when you leave, and a fresh choice on return can start the offline demo again. Command search hides recognized callback addresses and titles on live tabs. Verify signed providers and real foreground switching separately.

Version 0.124.0 brings [Settings and Home](blood-host.md#settings-and-home) together with [Page Tools](blood-host.md#page-tools). [Windowless checks](blood-host.md#0124-verification) cover navigation, keyboard and pointer input, retained preferences and PNG capture. The macOS print, sharing and save dialogs still need interactive testing.

Version 0.125.0 adds [tab menus, custom names and drag reordering](blood-host.md#organize-tabs) to the sidebar, pins and top tabs. The [feature list](features.md) covers the standalone preview. Follow up on scrolling long lists during drags, physical trackpad interactions and assistive technology.

Version 0.126.0 adds [local address suggestions](blood-host.md#address-suggestions) to ⌘L and New Tab. The two fields can switch workspaces, complete URLs, queue pages, open a split or start a Side Trip. Each profile controls which sources appear. Private windows exclude the regular library and workspaces.

Version 0.127.0 adds [Saved Sessions](blood-host.md#saved-sessions) for local project layouts. Capture all eligible tabs or a selection, review the pages and restore a copy into a fresh workspace. Each regular profile has its own recoverable archive. Opening a session leaves other workspaces and drafts in place.

Version 0.128.0 adds [personal keyboard shortcuts](blood-host.md#personal-keyboard-shortcuts) for 52 commands. Blood validates key assignments, updates menu and palette hints, and keeps each profile’s choices in its session and portable settings.

Version 0.129.0 adds a [Reading List](blood-host.md#reading-list) to each regular profile. Save pages, notes and returned quotes, search and read saved text offline, or reopen a source in a Side Trip. Links wait to load until requested.

Version 0.130.0 adds [Site Controls](blood-host.md#site-controls) beside the address in all three layouts. Change zoom, manage ad exceptions, block capture, suspend tab media or review the site’s stored data and visits. In Split View the controls target the focused document. Data removal still requires confirmation.

Version 0.131.0 adds [Media Center](blood-host.md#media-center) with live status, jumping across workspaces, per-tab suspension, Solo and group resume. The browser checks existing WebKit views on demand while the panel is open. Sleeping tabs stay asleep and the panel keeps private windows separate.

Version 0.132.0 adds [Find Across Tabs](blood-host.md#find-across-tabs). Search the text of live pages across this window’s workspaces and continue with Find on Page. [Offscreen checks](blood-host.md#0132-verification) cover the shortcut, a 100-result list, private models, stale results and a WebKit Find match.

Version 0.133.0 adds [Research Notebooks](blood-host.md#0133-verification). Collect passages across Side Trips, add notes, reorder sources and copy a Markdown outline. Check the [offscreen evidence](blood-host.md#0133-verification) separately from foreground use in real writing apps.

Version 0.134.0 adds a [searchable Downloads library](blood-host.md#downloads-and-uploads). Filter current transfers, remember up to 200 completed locations by choice and retry eligible interruptions. [Offscreen coverage](blood-host.md#0134-verification) includes a real local WebKit transfer, an interrupted response and profile recovery.

## Local alpha checkpoint

The first two stages have working evidence. The local alpha uses WebKit and ad-hoc signing. Run `scripts/alpha.sh` to check, build and package it.

| Version | What works | What still needs proof |
| --- | --- | --- |
| 0.1 | Tabs, pins, close recovery, session restore, private windows, find, zoom and local file tests | Memory pressure, failed navigation and interactive downloads |
| 0.2 | Window, address editor, sidebar and new-tab page in Blood UI | Complete accessibility audit |
| 0.3 | Local history, bookmarks and ⌘K with tab switching, search and actions | Large collections, discovery and end-to-end response time |
| 0.4 | [Per-tab extension host](sign-in.md) and synthetic two-account form | Trusted account selection, real providers and passkeys |
| 0.5 | Bounded sidebar rendering and idle waits | [Page response times](performance.md) still exceed the target on some switches |
| 0.6 | Three layouts and live appearance choices with keyboard, pointer, draft and page color tests | VoiceOver, increased contrast on hardware, reduced motion and sustained use |
| 0.7 | [Session recovery](recovery.md), interrupted-write tests, a second snapshot, and paused startup after a crash | Physical power loss, actual disk exhaustion and long-running reliability trials |
| 0.8 | [Direct URL navigation](../README.md#find-your-work) from ⌘K, bounded keyboard batches and a compact result list | Complex input methods, accessibility and [first-open latency](performance.md) |
| 0.9 | Borderless sidebar address, [extension access review](sign-in.md), grant revocation and an isolated Bitwarden startup test | Neither Bitwarden package rendered a sign-in control. Signed provider testing and passkeys remain open. |
| 0.10 | [Downloads](files.md), per-window progress, cancellation, file selection checks, sandboxed loopback upload and interruption tests | Native dialogs, real-world file providers, external destinations and restartable downloads |
| 0.11 | [Per-site data controls](site-data.md), cached resources, visits, closed tabs, private-window isolation and shutdown release checks | Real multi-domain providers, large and partitioned stores, offline apps and accessibility of confirmation sheets |
| 0.12 | Edge-to-edge pages, Blood UI options and notices, in-place bookmark feedback and [⌘K routing and loaded-page tests](performance.md) | Hardware key-to-display timing, real macOS shortcut overrides, VoiceOver and varied sites |
| 0.13 | Adaptive top address bar, sidebar pin grid, site icons and per-document camera and microphone controls | Complex site headers, third-party icons, real device permissions, calling apps and VoiceOver |
| 0.14 | [Mac app sign-in](sign-in.md#mac-app-sign-in) in a separate Blood window, temporary sessions, callback routing and cancellation with synthetic requests | Real system dispatch to a signed default browser, provider compatibility and interactive testing |
| 0.15 | [Split View](../README.md#work-side-by-side), multiple tab pairs, independent site colors, keyboard controls, pointer resizing and private 1,000-tab selection | Live accessibility and input methods, demanding real sites and persistence of pairs across restarts |
| 0.16 | [Bookmark import and export](bookmarks.md), review in Blood UI, selective undo across restarts and folder search with 10,000 saved pages | Files exported by real browser versions, native dialogs outside the container, other encodings and screen reader navigation |

Keep credential integration and first-use latency high priority. [Competitive tests](competition.md) include Hemoglobin. A standalone Blood engine remains an optional research project after the alpha.

Start measurement and regression tests with the first window. Continue them throughout. Stages overlap when platform approvals or third-party tests are pending. A fast demo alone cannot clear the product bar.

Version 0.123.0 [keeps delayed sign-in popups from interrupting a draft](blood-host.md#0123-verification). A closed or moved source can return the user to the original split partner. Check physical input, focus after a real provider returns and VoiceOver announcements on an approved foreground run.

Version 0.135.0 adds [Tab Overview](blood-host.md#tab-overview). Find tabs across workspaces, mark matches, group them or review a saved session. [Windowless evidence](blood-host.md#0135-verification) covers a 1,000-tab grid and a 100-tab editor workflow. Check trackpad scrolling, resizing, focus and VoiceOver in a permitted foreground run.

Version 0.136.0 adds the [workspace chooser](blood-host.md#workspace-chooser). Create and rename workspaces or move a background tab without leaving the current page. [Windowless checks](blood-host.md#0136-verification) cover a live editor and 99 parked pages. Check dragging onto the sidebar, keyboard focus and VoiceOver in an approved foreground run.

Version 0.137.0 adds optional [Quick Links](blood-host.md#quick-links) on New Tab and [Search Library](blood-host.md#search-library) across bookmarks, history, Reading List and notebooks. [Windowless evidence](blood-host.md#0137-verification) covers profile isolation, local icons, keyboard commands and preserving a live editor.

Version 0.138.0 adds [workspace styles and swipes](blood-host.md#workspace-styles-and-swipes) with a compact switcher, individual New Tab backgrounds and an option to disable gestures. [Windowless checks](blood-host.md#0138-verification) cover the editor, workspace changes with live pages and profile persistence. Confirm physical gestures, focus and VoiceOver in an approved foreground run.

Version 0.139.0 adds [sidebar customization](blood-host.md#sidebar) with ordered shortcuts, compact rows and delayed hover details. The [File Shelf](blood-host.md#file-shelf) opens below the page. Verify pointer feel, physical drag and drop and assistive technology in a separately approved foreground session.

Version 0.140.0 adds a [resizable sidebar and icons-only layout](blood-host.md#sidebar). [Offscreen checks](blood-host.md#0140-verification) cover split geometry, drag cancellation and saved profile preferences. Verify the cursor, drag thresholds, shortcut dispatch and VoiceOver on an approved foreground run.

Version 0.141.0 adds [Snooze Tab](blood-host.md#snooze-tabs) to the tab menu and command palette. [Windowless checks](blood-host.md#0141-verification) cover quiet returns, restart, interrupted checks and edited or playing pages. Confirm real system sleep, keyboard focus and VoiceOver during an approved foreground run.

Version 0.142.0 adds [opt-in pin previews](blood-host.md#pin-previews) to both sidebar sizes. [Windowless tests](blood-host.md#0142-verification) check actual WebKit pixels and cancellation. Confirm pointer timing, the overlay over a live page, keyboard navigation and VoiceOver in an approved foreground run.

Version 0.143.0 adds [direct sidebar selection](blood-host.md#select-tabs-in-the-sidebar). Users can file multiple tabs, review a saved session or close selected background tabs with one Rewind step. [Offscreen checks](blood-host.md#0143-verification) cover modifier clicks, folder drops and protected editors. Verify real mouse and trackpad timing, keyboard focus and VoiceOver before release.

Version 0.144.0 adds [shared tab sets](blood-host.md#shared-tab-sets) to selection review and ⌘K. The File Shelf floats on New Tab. [Windowless checks](blood-host.md#0144-verification) cover file exchange, workspace separation and file drag targets during sidebar resizing. Native file dialogs and cross-app dragging still need a foreground trial.

Version 0.145.0 gives ordinary sidebar tabs one close target at the default width and adds [Presentation Mode](blood-host.md#0145-verification) for a page or selected tabs. [Offscreen checks](blood-host.md#0145-verification) cover both layouts and detached WebKit views. A real screen share remains unverified.

Version 0.146.0 adds [Open on Phone](blood-host.md#open-on-phone) through existing menus and ⌘K. [Offscreen checks](blood-host.md#0146-verification) cover decoded links and stale documents. Check a real camera on screens with different scale factors, particularly for long URLs.

Version 0.147.0 adds [Capture Full Page](blood-host.md#capture-full-page) with a local crop, cover, frame and zoom editor. [Offscreen checks](blood-host.md#0147-verification) exercise WebKit capture, clipboard transfer, saved image pixels and stale-page rejection. Verify the native Save panel with permission.

Version 0.148.0 adds [Volume Mixer](blood-host.md#volume-mixer) for tab-level control of standard HTML audio and video. [Windowless checks](blood-host.md#0148-verification) cover hidden players, mute, reset and isolation. Check audible output on real sites before making broader compatibility claims.

Version 0.149.0 adds [Page Watches](blood-host.md#page-watches) for prices and status labels. The [5 MB app ZIP review threshold](blood-host.md#download-size) retains offline artwork. [Windowless checks](blood-host.md#0149-verification) cover private isolation and callbacks after closure. Check longer intervals and changing site layouts before extending the feature beyond open documents.

Version 0.150.0 adds [Reader settings and Site Styles](blood-host.md#reading-an-article), with per-profile preferences and private-window isolation. The production app excludes the foreground test harness. The [verification record](blood-host.md#0150-verification) identifies the remaining interaction checks.

Version 0.151.0 adds [Product Reviews](blood-host.md#0151-verification) as a source search beside a listing and [Compare Products](blood-host.md#0151-verification) for up to six loaded pages. [Windowless checks](blood-host.md#0151-verification) use local storefronts.

Version 0.152.0 adds [Link Rules](blood-host.md#link-rules) for links from Mac apps. [Windowless checks](blood-host.md#0152-verification) cover profile routing followed by per-link workspace selection. Check cold launch, foreground window order and return to the sending app with permission.

Version 0.153.0 adds [Download Folders](blood-host.md#download-folders). Each profile can suggest a save location per HTTPS site. [Offscreen checks](blood-host.md#0153-verification) cover site and directory matching and profile persistence. Check the system Save dialog on a moved or disconnected volume with permission.

Version 0.154.0 adds [Tab Archive](blood-host.md#tab-archive). Review idle tabs in one workspace and restore a group from any workspace in the same regular profile. [Windowless checks](blood-host.md#0154-verification) cover 100 links across restart, private isolation and live editing and media protection.

Version 0.155.0 adds [Pinned Windows](blood-host.md#pinned-windows). Move a live pin into a compact window, search across workspaces in the current profile and return the same document. Check multi-window focus, closing, shortcuts and resizing on an approved desktop run.

Version 0.156.0 adds [Picture in Picture](blood-host.md#picture-in-picture) with manual use, per-site automatic requests and a way back to the original tab. [Windowless checks](blood-host.md#0156-verification) cover cancellation, site rules and simulated player behavior. Verify the real system player separately.

Version 0.157.0 adds [Price Tracker](blood-host.md#0157-verification) to the command palette, comparison and review tools. Keep chosen price histories in the current profile. [Offscreen checks](blood-host.md#0157-verification) cover metadata changes, alerts, confirmation, restart and deletion. Test real store coverage separately.

Version 0.158.0 prioritizes [regular windows](blood-host.md#regular-windows), moving tabs and saving windows together. Shopping tools, Research Notebooks and Presentation Mode have left the active interface. Keep existing records intact. Verify native dragging, focus and relaunch by hand with a disposable profile after permission for a foreground run.

Version 0.159.0 moves both Mac targets to [Blood 0.0.27](toolchain.md). The next desktop check should cover long lists and cross-window tab moves in a disposable profile.

Version 0.160.0 adds [multi-process session tests](sign-in.md#daily-use-testing), HTTP warnings and one-time link filtering. Next, reproduce the unresolved offline form assertion, check provider redirects and WebKit connection information interactively with disposable accounts, and test upgrades and recovery over sustained daily use. Keep personal data out of test runs.

Version 0.161.0 adds [one-click testing](sign-in.md#testing-one-click-login) with two live practice sites and one successful foreground trial. Keep real credentials out of the app. Review storage and origin matching independently, then validate a named service using an authorized disposable account, including sign-out, failed login, recovery and MFA. Continue monitoring the intermittent field report.

Version 0.162.0 adds [saved test logins](sign-in.md#saved-test-logins). Independently review storage and form detection. Test the actual sheet, multiple accounts, denial, relaunch, recovery and app updates in an isolated Mac account. Keep real accounts in the existing manager. For sign-up, offer an optional strong password only when the user can reliably recover it. Never auto-submit registration.

Version 0.163.0 adds [browser-wide ad blocking](blood-host.md#ad-blocker) and [strong passwords for test sign-ups](sign-in.md#strong-passwords). Next verify macOS preference persistence after relaunch, registration rejection and recovery, new account sheets and saved sign-in after an app update in an isolated Mac account. Keep personal logins in the existing manager.

Version 0.164.0 verifies [registration through one-click login in a new process](sign-in.md#sign-in-after-relaunch) with a temporary Keychain and a public test site. Next verify the foreground sheet, access after relaunch and upgrades, permission denial and multiple-account selection on a disposable Mac user. Keep existing personal logins in their current manager.

Version 0.165.0 puts [Use Strong Password at the focused registration field](sign-in.md#strong-passwords). The isolated live test covered a typed username, confirmation, registration and saved sign-in after relaunch. Check placement, click focus, zoom and keyboard navigation in the installed Mac window with permission.

Version 0.166.0 adds [field-level saved test logins](sign-in.md#saved-test-logins), recent sidebar bookmarks and the optional [Artery Intelligence](features.md#artery-intelligence) joke. Verify installed field placement, menu tracking and accessibility with approval before claiming foreground coverage. Keep real credentials in their existing manager.

Version 0.167.0 filters [Artery Intelligence](features.md#artery-intelligence) across menus, commands and the address bar. The optional nine-scene preview keeps every simulated interruption in one dismissible Blood popover. The feature stays off by default.

Version 0.168.0 removes the nine-scene preview. [Artery Intelligence](features.md#artery-intelligence) now offers occasional contextual suggestions, expandable reasoning, a fictional Pro plan and help disabling itself. It remains off by default. Verify prompt timing with keyboard and pointer input in a foreground window when authorized.

Version 0.169.0 adds the opt-in [Annoyance slider](features.md#artery-intelligence) in Experimental settings. Only when asked keeps the manual commands available while silencing automatic hints. Keep the switch off by default and preserve the chosen level across windows and launches.

Version 0.170.0 starts the [100-item browser verification](browser-audit.md) with loading feedback, connection errors, selection search, paste navigation, remembered usernames, website dialogs and contact links. The next priorities are unsaved edits, link previews, site controls and multi-step sign-in. Keep dummy credentials until review and distinguish component tests from real interactions.

Version 0.171.0 adds the [first seven essentials](browser-audit.md#0171-follow-up) from the checklist. Next, test the Mac prompts and selection paths in isolation. Continue with context-menu copy and save, multi-step sign-in and reconnect after network loss. Keep real accounts out of the test plan.
