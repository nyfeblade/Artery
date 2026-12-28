# Artery
An everyday Mac browser written in Blood. Open it, get to your destination, and return a week later to find everything where you left it. The hundredth tab should feel as immediate as the first. The best reason to switch should be how it feels to work here every day.

This is the current product contract. Earlier window and command studies explore appearance only. WebKit ships first. There is no embedded AI, assistant, data feed or dependency on a cloud account.

## What must be true

| Goal | User test | Evidence required before claiming it |
| --- | --- | --- |
| Speed | Open, switch, search and type at 1, 10 and 100 tabs | Time input to visible response, end to end. Record p50, p95 and worst case for cold and warm runs. Report network, process startup and UI separately. |
| Beauty | Read a long page, go full screen and return. Resize continuously. | A quiet off-white window, crisp type, deliberate motion, no flash of a previous site, full keyboard focus and credible light, dark, increased contrast and reduced motion modes. |
| Simplicity | Start a search, edit the URL and get back to a closed tab without a tutorial | A visible origin and standard Mac shortcuts. Every common task discoverable through menus. No feed, signup gate or empty placeholders. |
| Power | Find one page among a hundred and act on it without a mouse | Local instant ⌘K with fuzzy matching, recency, aliases, secondary actions, reversible drill-down and predictable return focus. Tabs, history, saved pages, split view, media, downloads, developer tools and workflows share commands. |
| Personal fit | Tune the layout for reading or research and undo the changes | Vertical and horizontal layouts, compact mode, colors, gestures, shortcuts, search providers, workspaces, site settings, exportable preferences and a safe reset. |
| Compatibility | Use sites for work and leisure all day | Exercise sign-in, calls, uploads, downloads, clipboard, payments, protected video, editors, PDFs and accessibility. Test actual extensions and document engine gaps before choosing Chromium. |
| Efficiency | Leave 100 pages open over lunch | Count the entire process family, memory, idle CPU, wakeups and battery. Protect edits, meetings and playback. Report reactivation delays separately from warm switches. |
| Trust | Quit, crash, reopen and selectively forget a site | Restore safely, preserve profile boundaries, show precise permission prompts, isolate private browsing, block trackers, support deletion and reversible import, keep sensitive values out of logs. |
| Integration | Use an existing password manager and everyday Mac apps | Test with the actual providers. Share, drag, open links and files, support system defaults and optionally expose user-authorized local automation to external tools. |
| Engineering | Add a browser action or another engine without rewriting the window | Blood owns behavior. Public platform APIs, repeatable builds, clear interfaces, measured regressions, reproducible bug fixtures and tests for state transitions. |

## The switching test
The reference experience is Aside. From any page, find the right login quickly. Beside a relevant login form, offer the matching account and let one deliberate click fill and sign in where safe. Make multiple accounts, provider choice, declined access, MFA and passkeys first-class paths. Keep the account picker in trusted UI, show the real site, require verified origin and frame context and never submit an ambiguous form. A site change invalidates the choice. The palette must never index secrets.

Prove Apple Passwords, 1Password, Bitwarden and Proton Pass individually on signed builds. Score discovery, fill, save, update, unlock, account switching and passkey creation/use separately. An app launcher alone earns no integration credit. Develop a separate Keychain-backed Artery manager in parallel with provider support. Keep the [offline preview](sign-in.md#artery-logins-review) restricted to test accounts. Require a threat model, Keychain-backed protection, independent review, recovery and deletion tests before accepting credentials. Use synthetic accounts throughout development.

## Design
Use #F5F5F5 paper, #000000 type and icons, and Blood red #DC1F3A for the mark, focus and selected-tab symbol. Derive hairlines, shadows and background layers from neutral shades. Let the webpage reach the outer edges of the window. Keep the new tab quiet. Place the address and navigation above the page. Match the site’s color without a visible field boundary or divider. Keep the host readable, the page title secondary and the click target generous. Give pinned sites the first two rows in the sidebar, then keep the remaining pins in the tab list. Leave the regular sidebar footer free of branding. Keep the private indicator explicit. A saved page gets a bookmark beside its address. Use one small floating notice when words are useful. It must leave tabs and pages in place. The three-dot menu uses Blood UI, anchors to its button and leaves the rest of the window undimmed. Let real content supply most of the color. Pin only what the user chooses. Hide advanced controls until relevant. Preserve native editing, VoiceOver labels, familiar keyboard behavior and a visible focus indicator.

## How to earn a speed claim
Initial targets are hypotheses. Aim for visible interaction within one display frame, warm tab switches under 50 ms p95, local command results under 30 ms p95 and a usable warm window in 300 ms. Compare identical hardware, power, window geometry, network fixtures and clean profiles against Safari, Chrome and the daily driver. Randomize run order, report versions, cache state, sample counts, raw results, correctness, memory and energy. Publish misses. A microbenchmark cannot establish fastest browser. A comparison must include repeated realistic work, time to usable restored pages and time to finish tasks such as switching accounts.
