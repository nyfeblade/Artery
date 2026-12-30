# Signing in with Artery

**Use test sites and synthetic accounts only.** The [0.80 checks](blood-host.md#080-verification) covered two HTTPS practice sites and an offline retry after a failed lookup or rejected test password. The [offline demo](blood-host.md#artery-logins-preview) lets you save, update, remove and restore the two samples independently in each regular window. The Studio account uses a simulated second factor. Personal password storage, saving, recovery, real MFA and passkey sign-in are still unverified. Keep your existing manager for sensitive sign-ins.

## Sign in after relaunch

1. In a regular profile, open [Expand Testing registration](https://practice.expandtesting.com/register). Use only disposable data. This is a public test site and may keep the account.
2. Type a unique dummy username and focus the empty password field. Click **Use Strong Password** next to the field. Check the site and the prefilled username, then choose **Save & Fill**. Artery saves the password before filling. Review the form and choose **Register** yourself.
3. Wait for the site to confirm registration on its login page. Quit Artery with **⌘Q**. Reopen the same build and profile, then visit [Expand Testing login](https://practice.expandtesting.com/login). Leave the fields empty.
4. Click either empty field. Choose your account in Artery’s popup to sign in. You can also use **Saved login** or the key beside the address. That toolbar action signs in with a single match or opens a chooser for multiple matches. **Demo login** signs in with the public sample instead. If the form appeared late, bring all fields into view and use **⌘K → Check Login Form**.
5. Verify the protected page, reload it and sign out. Use **⌘K → Manage Logins** to remove the saved test entry. Removing a local entry leaves the website account alone. If registration failed, clear that unused entry before trying the same username again.

The [opt-in test](../tests/account_relaunch.py) runs a sandboxed, windowless Artery test executable twice, followed by cleanup. The registration process types a dummy username, focuses the password field, activates the native suggestion button in an unattached view, checks the prefilled name in an unpresented Mac sheet and submits the registration once. The second process starts with an empty, independent WebKit store and has to reach the sign-in form from the protected URL. It simulates a username-field click in the isolated test world, selects the saved account through its native button, verifies the protected page, reloads and signs out. The test reopens one temporary Keychain. Only its unlock key passes through standard input. The launcher never handles the website password. Cleanup deletes the local test Keychain. Run `scripts/check-webkit.sh --account-relaunch` only when creating a disposable account on this external site is intended.

[The live result](results/blood-host/0.166/relaunch.log) covers this registration and return path. The test replaces window ownership and sheet presentation, uses a test service name and leaves the default Keychain untouched. Native focus and prompts, access across app updates, personal credentials and passkeys remain unverified.

## Saved test logins

Use **only disposable test accounts**. The locally signed preview can write to your Mac’s Keychain. Do not import, copy or retire your existing password manager.

1. Open a test site in a regular window. On [The Internet](https://the-internet.herokuapp.com/login), the page shows its public test credentials. Leave its form empty.
2. Choose **⌘K → Save Login**. Verify the exact HTTPS site in the sheet, enter the test username and password, then choose **Save**. The password is masked. Artery saves exactly what you enter, even if it is incorrect. It never captures a password from a page you submit.
3. Click the username or empty password field, or tab into it. Choose the matching account to sign in. The popup uses a scrollable list when necessary. The toolbar still offers **Saved login** or the **key** beside the address. With one saved match this fills and submits the form. Multiple matches open a chooser. With no match you can add a test login. The separate **Demo login** button on practice sites uses the site’s fixed sample.
4. Check that the site signed you in, then sign out. **⌘K → Manage Logins** lists accounts saved in this profile. Select one to update its saved password or remove it with confirmation. Updating the saved entry does not change the password on the website.

**Recognition.** The [form check](../native/vault_form.blood) runs in a separate WebKit script world on a trusted top-level HTTPS document. It looks for visible user, password and submit controls and a same-origin POST. The automatic check reports only the form type and never opens Keychain. Expand Testing marks the password on its login page as new-password. An exception requires that exact HTTPS login page and its verified empty form, action, fields and submit control. Registration and password changes remain separate. **Check Login Form** in ⌘K repeats this check after a form appears late. A key indicates a compatible form. It does not promise a saved account. Before sign-in, the browser requires empty fields and checks that the window, tab, page, route and original controls are still current.

**Field chooser.** A trusted click or Tab into an eligible field can ask the [background worker](../native/vault_store.blood) for account names without requesting password data or displaying a Keychain prompt. The [native menu](../native/vault_picker.blood) filters by profile and exact HTTPS origin. On standard forms an existing username must exactly match a saved account, including case. Artery leaves that name in place. An existing password, a locked Keychain or a mismatch suppresses the menu. The special Expand Testing login check still requires empty fields. The toolbar flow starts from an empty form. Escape, typing and leaving the field dismiss the menu. A selection rechecks the original form, document and username before retrieving one password. Changing either field cancels the pending attempt. The [practice run](results/blood-host/0.166/practice.log) uses the real sites and an isolated test adapter for field gestures.

**Limits.** Private windows, split views, popups, extensions, inspector sessions and Reader are excluded. Forms in frames, custom JavaScript flows, multiple steps, challenges and cross-site posts may be unsupported. Stay on the exact login origin. A parent domain or another port gets no match. A site and its scripts can read a filled password even before submission. This manager does not complete MFA, sync entries or store passkeys.

**Storage.** The [Mac adapter](../native/vault_mac.blood) targets the default file-based Keychain on this locally signed build. The [worker](../native/vault_store.blood) uses a service per profile and the exact origin and username as account metadata. It requests password data for a single chosen account after the form check. Saving and updating use explicit sheet actions. No password is written to Artery’s JSON files. Clearing site data or rolling back the app does not remove Keychain items. Remove test entries in Manage Logins before rolling back. macOS may request access again after an ad hoc build changes. See [Apple’s guide to Mac keychains](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains).

**Test isolation.** `scripts/check-webkit.sh --vault` uses a [disposable Keychain](../tests/detached_vault_mac.blood.in) and hidden, unpresented controls. The opt-in live run uses that same substitution and a detached window adapter. Neither check accesses a user’s Keychain entries. Native presentation, the default Keychain and migration across signatures remain unverified.

## Strong passwords

1. Open a test registration page in a regular tab. Bring the whole form into view. If it appeared late, use **⌘K → Check Login Form**.
2. Type a dummy username or email. Focus the empty password field and choose **Use Strong Password**. An opaque suggestion sits beside the field when space permits, otherwise above or below it. Escape, typing a password or leaving the field dismisses it. You can also use **Strong Password** beside the address. Verify the site in the Mac sheet and confirm or enter the username. It must match any name already on the page.
3. Choose **Save & Fill**. The [worker](../native/vault_store.blood) uses [SecRandomCopyBytes](https://developer.apple.com/documentation/security/secrandomcopybytes(_:_:_:)) to make a 24-character password with uppercase and lowercase letters, numbers and symbols. It adds a Keychain entry for this profile, site and username. An existing entry blocks the fill and remains unchanged.
4. Review the filled form and submit it yourself. The entry is saved before filling, so it can remain even if the page changes, you abandon registration or the site rejects the password. Use **⌘K → Manage Logins** to remove an unused entry. After successful registration, try **Saved login** on a supported sign-in form at the same origin.

The [field suggestion](../native/vault_offer.blood) is a browser button. An isolated WebKit listener reports the position of the focused field. A click asks for the username after checking the same controls again. Focus alone does not read your username into the app, generate a password or start a Keychain request.

The offer requires a same-origin POST form with registration cues, one identifiable username or email field, one or two visible password fields marked with new-password autocomplete and one submit button. Unsupported length limits, other login flows and mixed sign-in and registration forms can prevent the offer. The site can read the value as soon as it is filled. Use dummy accounts only.

## Testing one-click login

In a regular window, use **⌘K → test login → Return**. Wait for the blank form, then click **Demo login** next to the address. Look for **Logout** on the protected page. Click it when you finish. You never need to type or import a password. The shortcut only opens [The Internet](https://the-internet.herokuapp.com/login). The separate `login demos` query also offers [Expand Testing](https://practice.expandtesting.com/login).

Both sites explicitly publish credentials for their practice forms. The [Demo login action](../native/practice.blood) supports just these exact HTTPS forms and fixed sample pairs. It is independent of saved test accounts. A cookie keeping you signed in is separate from a browser storing your password.

- `scripts/check-webkit.sh --login-fields` starts ten isolated processes for the offline form tests. The report distinguishes untouched, accepted and prefilled forms from a residual password. A missing result fails the check. No submission is retried.
- `scripts/check-webkit.sh --practice-logins` contacts both public sites and signs in and out. Run it only when a live demo test is intended. It replaces the [window adapter](../native/practice_window.blood) in the detached test build with a [temporary owner](../tests/detached_practice_window.blood.in). The Blood button issues the command. The host checks the controls, looks up the test item, submits, and waits for a protected page. The test checks reload, logout and a second visit to the protected URL.
- The [native run](results/blood-host/0.161/native-login.log) used a separate sandbox and one click on The Internet. It exercised real foreground checks. Always obtain permission before opening a test window. The separately compiled test driver is excluded from the distributed app.

## Daily use testing

Two different checks cover session persistence and browser-managed credentials. The first exercises a site that keeps you signed in. The daily-use fixtures use fixed samples. Saved test logins have a separate check. Keep existing vaults and recovery factors in their original managers.

Run `scripts/check-webkit.sh --daily-use` to repeat two local tests ten times in isolated directories. The first terminates a test process after the two autosave files are complete, then checks the 101 tabs across two windows, a pin, a bookmark, a damaged primary copy and a profile from the older format. The second submits fixed sample fields to a dedicated loopback server. The server confirms the exact request order, two redirects, a simulated approval, a persistent HttpOnly cookie, cache clearing, private browsing and logout across three WebKit processes. Each packaging run also executes both tests once. The extension fixture continues to reject every POST.

Run `scripts/check-webkit.sh --public-pages` only when you want to contact the ten named public sites. A separate temporary store loads each page. The check reads layout and API availability without entering any data or invoking an authenticator. Results are observations and never count toward the offline suite. In [this run](results/blood-host/0.160/public-pages.log), Microsoft, YouTube and Figma had short document bodies with controls in the viewport. Slack, Discord and iCloud did not expose a server trust object to the detached view. Recheck those results in an interactive test profile. Leave the login trust checks enabled.

Before moving accounts, independently review isolation, storage, recovery and updates. With authorization for visible tests, complete sign-in, lock, sign-out and recovery with disposable accounts on the intended services. Check multiple accounts, denied MFA, permission prompts, redirects, stale tabs, extensions, profile changes, a failed update and rollback. A public login page loading by itself proves none of these.

## Two sessions on one site

For an existing test session, choose **⌘K → [Open Site in Profile…](blood-host.md#open-site-in-profile)**. The other profile uses its own cookies and site storage. It may still need a sign-in. The picker shows only local profile names and the site root. It has no access to saved account details.

Use [Use Another Account](blood-host.md#use-another-account) for a second test session. The private window starts at the same HTTPS origin in a fresh WebKit data store. It gets no login from the first window. The site can redirect or ask you to sign in. This does not import a vault, select a saved account or grant passkey access.

## Popup compatibility

[Artery’s popup handling](blood-host.md#sign-in-popups) applies to site sign-in flows that use a second WebKit view. The [detached fixture](../tests/detached_popup.blood.in) uses two loopback origins and disposable stores. The sample opener checks the sender and origin of a fixed completion message. The child closes through WebKit. The server counts requests to detect reloads. There are no credentials, accounts or authorization codes in this test.

The [Side Trip cases](blood-host.md#0123-verification) run with a draft on the left and a source on the right. They exercise WebKit’s popup, reply and close callbacks, a browser close command, a workspace move and Rewind. An account check in either pane sees a pending child before starting a lookup. A separate sandboxed test uses a placeholder for a pending child and a queued approval for a dummy account.

Only the test target substitutes the visible-window check and allows a scripted popup. The test covers a regular window model and a private one. It does not establish that a real identity provider accepts the browser, receives its cookies, approves a passkey or returns focus to the right control on screen.

## Sign-in during a Side Trip

The [0.122 checks](blood-host.md#0122-verification) cover a pending link, a change of pane, an unfinished address and a return to an already selected page. Artery retires the old form check or pending lookup. A sent attempt stays spent. Check the page before choosing a demo again.

For URLs recognized by the [session filter](../core/signin_recovery.blood), ⌘K shows the site name in place of the live tab’s title and address, including tabs in another workspace. The same filter excludes these steps from the palette’s Back and Forward results. WebKit keeps its navigation list and normal page controls. This filter does not inspect arbitrary page text, manually entered searches or files you imported.

## Session recovery

The [restart fixture](../tests/detached_popup.blood.in) sends a synthetic code and state to a loopback page, checks its query and fragment inside WebKit, then writes a checkpoint and simulates an interrupted session. The [server](../tests/detached_webkit.py) checks the request count and compares both saved copies. A second profile tests migration from a legacy mirror.

The [completion test](blood-host.md#098-verification) follows a cross-origin redirect to a local page that replaces its URL before updating the title. Artery waits for a new title to avoid labeling the destination with the callback title. While a previous save is pending, the final page stays live. Restarting loads the editor directly.

The [filter](../core/signin_recovery.blood) checks parameter names in the query and fragment, including one layer of percent escapes. It handles common OAuth, OpenID Connect and SAML fields. It cannot identify every single-use link, bare code on an unfamiliar path, nested URL, custom field or secret embedded in a path. It does not change user-saved bookmarks, WebKit site data, live navigation lists, read-only archives, or preserved damaged files. See [sign-in and restart](blood-host.md#sign-in-and-restart).

## Passkeys on macOS

WebKit handles website WebAuthn requests inside `WKWebView`. Keep that implementation and let the operating system present the credential chooser. Direct browser requests for arbitrary relying parties require a separate managed entitlement. Approval for this capability does not grant access to another browser’s vault. [Apple’s browser guidance](https://developer.apple.com/documentation/authenticationservices/passkey-use-in-web-browsers) · [Managed entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.web-browser.public-key-credential)

1. **Account holder.** The Account Holder of an Apple Developer organization submits the [macOS Browsers Passkeys request](https://developer.apple.com/contact/request/macos-browsers-passkeys/). Confirm the shipping bundle ID first. Today it is `dev.artery.bloodhost`. Artery [registers HTTP and HTTPS](../native/Info.plist), accepts an address at launch and navigates to the requested site. Apple reviews the browser against its criteria.
2. **Signing.** After approval, enable the managed capability for that App ID. Generate the [appropriate profiles](https://developer.apple.com/help/account/reference/provisioning-with-managed-capabilities/) for development and intended distribution. Sign a separate provisioned build with the matching team identity, embedded profile, sandbox and authorized `com.apple.developer.web-browser.public-key-credential` entitlement. The ordinary local build script signs ad hoc. Adding a key to the local plist alone cannot provision the capability.
3. **Preflight.** From the repository root run `python3 scripts/check-passkeys.py --require-managed "/path/to/Artery Blood.app"`. It checks signature integrity, the Artery bundle ID, URL schemes, sandbox, network client and signed browser entitlement. For a certificate-signed copy, it compares the embedded profile’s Mac platform, validity dates, explicit App ID, team, leaf certificate and browser capability with the build. The [local build](results/blood-host/0.76/passkeys.log) is expected to fail this strict check. These are diagnostic comparisons against the readable profile fields. macOS makes the authorization decision using its own validation. [Apple TN3125](https://developer.apple.com/documentation/technotes/tn3125-inside-code-signing-provisioning-profiles)
4. **Permission.** In the provisioned app choose **⌘K → [Browser Passkey Access](blood-host.md#browser-passkey-access)**. [AuthenticationServices](https://developer.apple.com/documentation/authenticationservices/passkey-use-in-web-browsers) handles consent. Artery checks for a Boolean browser entitlement, sandbox, explicit Artery app identity and presence of an embedded profile when the regular window opens. The preflight above still needs to verify the profile contents. The command requests access only for an undecided user and rechecks permission after a response.
5. **Proof.** On a controlled HTTPS relying party use a disposable identity to create a passkey, sign out, authenticate again and confirm a new session on the server. Test cancel, denial, revocation, wrong origin, conditional UI and recovery separately. Remove the test passkey and account afterward. The current automated checks cancel before dispatch, so no authenticator is contacted.

[Windowless verification](blood-host.md#0117-verification) uses an isolated stand-in for the system manager. Approval, cancellation, denial and revoked access in those tests are simulated. A controlled registration and sign-in on the approved build are still required.

## Data Protection Keychain trial

This trial applies only to the two fixed offline samples. On the locally signed preview these samples use the disposable adapter. A provisioned test build must have the sandbox, explicit Mac application identifier, team and embedded profile. Run `python3 scripts/check-passkeys.py --require-login-store "/path/to/Artery Blood.app"` to check the signing metadata. This check does not read any Keychain items or authorize browser passkeys.

The [Blood adapter](../native/protected_logins.blood) binds a regular window’s serial worker once. It uses a random service per window, the signed app’s own [access group](https://developer.apple.com/documentation/security/ksecattraccessgroup), two reserved sample names and [local, unlocked-only accessibility](https://developer.apple.com/documentation/security/ksecattraccessiblewhenunlockedthisdeviceonly). Sync and interactive prompts are disabled. Reads, updates and deletes require a successful add in that window. Unexpected data fails the read. Keychain failures never trigger a search of another store. The management card displays only a storage label.

The [fixture](../tests/detached_protected.blood.in) tests the query dictionaries and state transitions against simulated add, read, [update](https://developer.apple.com/documentation/security/secitemupdate%28_%3A_%3A%29) and delete operations. The update checks the previous sample and submits only the replacement value in the attributes dictionary. It provides no evidence of access on provisioned hardware. Closing the window attempts cleanup. A crash or failed deletion can leave samples behind. See [Apple’s Mac Keychains guide](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains) for the differences between the stores.

## Artery Logins review

The [offline preview](blood-host.md#artery-logins-preview) and [two HTTPS practice sites](blood-host.md#one-click-demo-login) have separate actions. Neither accepts imports or opens a personal vault. The practice button sends a site's own public test pair. It never uses the offline accounts.

| Boundary | Current behavior | Required before personal use |
| --- | --- | --- |
| Account selection | The [Blood UI card](../core/login_card.blood) accepts no URL, username or tab ID. The [window](../native/logins.blood) gives each stage a fresh ticket and checks the active tab and document again. A [window observer](../native/login_focus.blood) records loss of key status between polls. The practice button receives only a one-use document ticket. A read-only check binds the form, fields and submit button to that attempt inside an isolated WebKit world. Its window ticket changes before the test store lookup. A late result cannot authorize another selection. | Test focus changes, cancellation, tab closure and accessibility in a signed foreground build. Prove that a page cannot imitate or initiate a trusted choice. |
| Saving | The [offline save and update checks](blood-host.md#0112-verification) use fixed samples. After successful submission and any simulated approval, the window retires the form. Only the sample number, requested action and previous revision flags survive in the offer. A fresh choice starts the change. The worker validates the saved sample before replacing it in place. | Review how to identify a successful sign-in on a real site and distinguish a new account from a password change. Test interruption, simultaneous edits and recovery without exposing secrets. |
| Storage | The [temporary adapter](../native/test_vault.blood) uses a separate disposable file-based Keychain for local fixtures. Provisioned offline trials select the [Data Protection adapter](../native/protected_logins.blood) under the conditions below. HTTPS practice uses its own temporary store per attempt. | Test a provisioned build. Review access control, user presence, locking, signed upgrades, recovery, interrupted updates, deletion and process termination during cleanup. |
| Form | The [Personal form](../native/login_preview.blood) checks the dummy pair in one step. [Studio](../native/studio_login.blood) binds each new form and its controls to the previous step in an isolated script world. Only the password step receives the test password. Approval requires a new choice. Both fixtures clear the fields. The separate [practice action](../native/practice.blood) checks the committed document, TLS, action, field types, viewport hit tests and user input again before submitting. Expand Testing uses `new-password` on its documented login. That exact site and submit button are the only exception. | Recheck the complete HTTPS origin, navigation revision, top frame, TLS, account match and explicit user intent immediately before filling. Test redirects, frames, overlays, edited fields, multiple forms, password changes, MFA, and extension access. Any script on a real site may read filled fields, even when the fill script runs in an isolated world. |
| Passkeys | The [permission command](../native/passkeys.blood) checks the signature before requesting access. WebKit handles site challenges. The ad-hoc build never asks the OS to unlock a provider. | Review signed provisioning, user denial and revocation. Verify actual registration, authentication and cancellation with a controlled relying party and test accounts. Never copy provider private keys. |

Independent security review and a tested recovery path are prerequisites for personal data. Keep account identifiers and secrets out of palette indexing, profile files, diagnostics, crash reports, clipboard and Rewind snapshots. Treat the [offscreen results](blood-host.md#0112-verification) as evidence for this fixture only.

## Standalone Blood host

Artery Blood 0.21.0 introduced a [site extension workflow](blood-host.md#extensions-for-one-site). It uses Browse and ⌘K. The sandboxed Blood fixture exercised both sample accounts, a real extension popup and revocation on a host change. [Two official Bitwarden packages](results/blood-host/0.21/manifests.log) reached the native permission sheet and were canceled there. The older startup experiments below used the Swift test host. Artery Blood 0.26.0 also implements [Mac app sign-in](blood-host.md#web-links-and-app-sign-in).

Artery Blood 0.33.0 adds a Mac app as a source for a single Safari web extension. On an HTTPS test page, type **Safari extension** in ⌘K and select the app. [Bitwarden distributes its Safari extension with its Mac app](https://bitwarden.com/help/install-safari-app-extension/). The importer reads the web extension’s resources and ignores the separate native AutoFill plug-in. It does not connect to the desktop vault. [The Blood tests](blood-host.md#033-verification) cover a test app with a nested script and a separate native plug-in, plus permission review of three Bitwarden builds.

Artery Blood 0.35.0 accepts a Firefox XPI directly. From another tab in the same regular window, type **password manager** in ⌘K and choose the approved site. The [extension tests](blood-host.md#035-verification) verify account selection in the popup after returning, rejection of an outdated result, and retry after a timeout. The extension receives the same limited permissions whichever package format you choose. A successful permission review says nothing about vault compatibility.

Artery Blood 0.37.0 adds **⌥⌘P** and **Browse → Open Passwords**. The [system app handoff](blood-host.md#open-passwords) leaves the website in place. Artery has no access to a selected item. The [Dashlane test](blood-host.md#037-verification) runs in its own Blood test app and uses an empty site. No XPI ships with Artery.

Artery Blood 0.42.0 adds [Autofill Login with Extension](blood-host.md#autofill-with-a-site-extension). The toolbar key, ⇧⌘L, ⌘K and Browse ask an approved extension for its `autofill_login` action. With a [synthetic provider](blood-host.md#042-verification), all four routes filled the expected account without submitting. The extension controls account selection and all form interaction. Artery does not inspect field values or index vault items.

Artery Blood 0.50.0 adds [⌘K → logins](blood-host.md#find-an-approved-site). Search the approved sites in this window by hostname or port. Choosing a result invokes the site extension. Filling still requires a separate action. The [detached test](blood-host.md#050-verification) covers two sample accounts, a locked response, private isolation and stale choices on reload. The helper sends the synthetic provider command separately because the app rejects a background fill request.

Artery Blood 0.103.0 [tracks in-page URL changes](blood-host.md#0103-verification) for approved providers. An email step, password step and retry in a single WebKit document each received a fresh action in the synthetic test. The host drops stale choices and suppresses login suggestions on recognized callback URLs. Provider scripts still have access to the approved site. The provider still needs to recognize the next step and decide which fields to fill.

Artery Blood 0.104.0 [expires pending choices when an existing field changes](blood-host.md#0104-verification). In the active approved autofill tab, opening ⌘K or a provider popup starts a temporary check in the main frame. It reads no field values. It stops when the choice closes, a tracked control changes or the one-minute limit expires. The two public practice sites use a separate check only after a demo login click. These safeguards cannot undo an action already sent to the provider.

Artery Blood 0.105.0 adds [refresh in ⌘K](blood-host.md#0105-verification). An expired choice on the same site can show **Refresh Autofill** or **Refresh Extension**. Refresh keeps your search open. Check the current step and choose the command again to let the provider act. In that version a changed address, navigation or tab switch required a fresh search.

Artery Blood 0.107.0 [handles login results from other tabs](blood-host.md#0107-verification). While searching, a reload can disable one tab’s result even if a second tab uses the same provider and site. Check the tab number before refreshing. A refresh never selects the tab or contacts the provider. A separate action is required to switch.

Artery Blood 0.106.0 [keeps your query through a reload or step change](blood-host.md#0106-verification). The selected action is unavailable while the page loads or processes a sign-in callback. Refresh becomes available once the original approved site is ready. A tab switch still requires a new search. An outside site gets a clean view without the grant.

The [0.113 checks](blood-host.md#0113-verification) extend URL tracking to pending offline and practice actions. The existing WebKit observer counts URL changes before combining notifications. It remembers no addresses. The temporary form check also expires on a form reset, submission, history traversal event or page hide. A refresh of **Demo Login** in ⌘K only renews the command on the original tab and practice site. The eventual click still needs the HTTPS and form checks.

## What happens in the desktop alpha

1. On macOS 15.4 or later, load an HTTPS test site in a regular tab. Choose **Extensions → Open Site With Extension…** or find it with ⌘K.
2. Choose a ZIP from a source you trust. Artery copies up to 100 MB of compressed input into temporary storage and asks [WebKit to parse the package](https://developer.apple.com/documentation/webkit/wkwebextension/init%28resourcebaseurl%3A%29). This size limit does not bound expanded resource sizes. Artery does not authenticate the publisher. The extension’s displayed name comes from the package.
3. Check the host in the native review sheet. Cancel is the default. **Allow in New Tab** opens the address again with the regular WebKit website store. It does not replay an existing form submission or copy unsaved edits. The user can cancel or switch away before approval to invalidate the request.
4. The puzzle piece beside the address and ⇧⌘E invoke the extension’s toolbar action. The popup requires a recent action in the selected tab. Switching tabs dismisses it. The extension may still run in its own tab in the background.
5. Choose **Extensions → Extension Access…** or search for **Extension Access** in ⌘K. This [Blood panel](../core/extension_access.blood) identifies the site and port, package label, temporary storage, number of withheld permissions and last reported status. Long origins show an ellipsis and the host suffix. Use ⌘L to inspect the full URL. WebKit errors or a missing popup callback for three seconds change the puzzle piece to a warning. Click it to see the status. The panel lets you retry, close the tab or return to the page with Return or Escape. “No errors reported” describes WebKit’s diagnostics only. It does not authenticate the publisher or establish that the provider works.
6. Close the extension tab with ⌘W or **Close Extension Tab** in ⌘K. Closing or quitting ends the grant. Duplicating, restoring or reopening a tab does not carry the extension over. Ending the grant cannot undo page changes, network requests, saved website data or changes to a remote account.

### Scope and trust

The [Mac host](../mac/ExtensionHost.swift) loads a fresh [extension context](https://developer.apple.com/documentation/webkit/wkwebextensioncontext) in a nonpersistent controller for one web view. It waits for confirmation and rechecks the original document and tab before applying [permissions](https://developer.apple.com/documentation/webkit/wkwebextensioncontext/grantedpermissions). It grants an exact HTTPS host pattern for all paths and grants temporary extension storage if requested. The pattern includes matching frames and is not port-specific. A top-level change of scheme, host or effective port triggers unloading. Closing or unloading clears the context’s site and named permissions and retires the instance. Artery does not grant global site access, named tabs or clipboard permissions, private data access, native messaging or a persistent extension installation. New page popups are blocked while the extension is active. The test target alone allows HTTP on 127.0.0.1.

An extension can read and change the matching page, including sign-in fields, and send information over the network. Pages in a regular window share site sessions. The per-tab controller limits injection, but it cannot isolate changes to shared cookies, website storage or an account. An extension can also draw misleading content. Treat page buttons as untrusted. A malicious or compromised package is outside this experiment's trust assumptions.

Blood owns the button, availability state and command choices. The Mac host passes activation flags and a bounded summary of the active grant into Blood. It observes [WebKit’s error updates](https://developer.apple.com/documentation/webkit/wkwebextensioncontext/errorsdidupdatenotification) and maps them to status values. Raw error strings stay out of the panel and command index. No password export, vault indexing, autofill JavaScript or generic page inspection bridge is included in the release app. The [fixture provider](../tests/extensions/fixture/fixture.js) and form use fixed test data and stay out of the app. Site names, titles, URLs and session data can still be sensitive. See [local storage](../README.md#what-stays-on-this-mac).

## Mac app sign-in

When Artery is the selected default browser, [AuthenticationServices](https://developer.apple.com/documentation/authenticationservices/supporting-single-sign-on-in-a-web-browser-app) can ask it to handle an app’s web sign-in. This is a separate workflow from filling passwords on a website. Artery leaves the system browser choice alone.

- The [Mac coordinator](../mac/AppSignIns.swift) accepts one request at a time. On a sign-in launch, it waits up to 15 seconds for the first request without restoring the user’s browser session. A request can use the normal WebKit data store or a fresh temporary store. A regular sign-in can change the cookies and local data of other regular tabs.
- A [dedicated window](../mac/SignInWindow.swift) displays a read-only origin in a fixed Blood toolbar. Artery hides the page during provisional navigation and draws its new origin before showing it. Production sign-in pages require HTTPS and an origin that fits in full. Popups, attachments, file pickers, camera, microphone and site extensions are unavailable here. Artery declines requests that supply [extra HTTP headers](https://developer.apple.com/documentation/authenticationservices/aswebauthenticationsessionrequest/additionalheaderfields).
- [Blood’s navigation policy](../core/sign_in.blood) allows a callback only from the main frame to the same main frame after the original request. The host checks [Apple’s URL matcher](https://developer.apple.com/documentation/authenticationservices/aswebauthenticationsession/callback/matchesurl%28_%3A%29) and restricts the destination. A matching callback goes back to the caller once, including its query and fragment. The requesting app remains responsible for validating its own sign-in response. Cancel or ⌘W closes the request. A caller can also withdraw it.
- The sign-in window has no Artery tab, address editor or saved browser session. Full sign-in URLs, callback values and site titles stay out of the Blood toolbar, history, bookmarks and command index. A page can still display any content in its own area, including an account selector.

For the standalone host, run `scripts/blood-host.sh --test`. The [Blood handler](../native/system_sessions.blood) registers with the system manager and receives a [synthetic request](../native/login_fixture.blood) through the registered object. Its [WebKit delegate](../native/login_delegate.blood) and [Blood window](../native/login_window.blood) use the same core policy and UI as the desktop alpha. The [18 checks](results/blood-host/0.26/login.log) include separate tests using real Launch Services web links. Only ordinary links were delivered by macOS in these tests.

For the Swift desktop alpha, run `scripts/build.sh --release --test` and then `ARTERY_SIGN_IN=1 python3 tests/web.py`. The [sandboxed test](../tests/SignInTests.swift) injects requests at the coordinator boundary, uses Apple’s real custom scheme and HTTPS matchers and loads a [local test site](../tests/app-login.html) in WebKit. Only the test build permits the loopback HTTP origin. The accounts on the page belong to the fixture. They come from no vault or OS account list.

[The checks](results/alpha-0140/checks.txt) cover immediate redirects, blocked frame callbacks, cancellation, process failure, a reused cookie, two independent private requests and a regular browser window with an unchanged tab, focus and saved state. The shared test store is temporary. Verification still needs a separate test Mac or account with a signed Artery build selected as default, an actual calling app, cold and warm launches and a test identity provider.

## Compatibility findings

Measured on an M1 Pro running macOS 27.2.1. A fresh test identity and local loopback site keep the tests away from user profiles.

| Path | Observed behavior | Missing evidence |
| --- | --- | --- |
| Test WebExtension | Native consent, two account buttons, content script, action popup and temporary local storage worked. An original tab, duplicate and reopened page received no injection. | No real authentication or trusted system UI. The open-file picker and real HTTPS provider flows need separate interactive verification. |
| WebAuthn | The sandboxed app reported a secure context, PublicKeyCredential and credentials.create/get. Platform authentication and conditional mediation reported false. | No registration or assertion was attempted. A capability result on the loopback origin does not establish the cause or represent every site. |
| Apple Passwords | The signed test copy resolved the installed app via ⌥⌘P, Browse and ⌘K. The test stopped before launch. No passwords accessed. No managed browser entitlement on the local signature. | Test fill, save, change, multi-account and WebAuthn with approved signing on independent test domains. |
| Dashlane | A native click on the Firefox 6.2651.2 sign-in button reached an email field in the [offline Blood test](results/blood-host/0.42/providers.log). | Ten context errors. No account entry, activation, authentication, fill or passkey request. |
| 1Password | Firefox 8.12.50.20 had no declared popup and displayed none in the [isolated test](results/blood-host/0.37/startup.json). Candidate paths are [system AutoFill](https://support.1password.com/macos-autofill/) and [Universal Autofill](https://support.1password.com/mac-universal-autofill/). | Artery recognition, host matching, unlock, save and passkeys are unverified. |
| Bitwarden | Chrome, Firefox and Safari each exposed the login command. WebKit [received one request per package](results/blood-host/0.42/providers.log) and reported errors in all three. None showed sign-in controls in the isolated startup test. See the [runtime results](#isolated-startup-results). | [Autofill](https://bitwarden.com/help/auto-fill-browser/), background services, account unlock and [passkeys](https://bitwarden.com/help/storing-passkeys/) are unverified. |
| Proton Pass | [Firefox 1.46.0](https://addons.mozilla.org/en-US/firefox/addon/proton-pass/versions/) reached review. A separate offline test rendered a popup with text and controls. | No sign-in option detected. [Mac integration](https://proton.me/support/set-up-proton-pass-macos), vault access, fill, save and passkeys remain unverified. |

[Apple's WebKit guidance](https://developer.apple.com/documentation/authenticationservices/passkey-use-in-web-browsers) places website authentication challenges in WebKit. The [managed browser entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.web-browser.public-key-credential) covers browser access for other relying parties. A developer organization’s account holder must handle the [request](https://developer.apple.com/contact/request/macos-browsers-passkeys/). Artery does not add this entitlement to a local signature. Passkey approval and the design of storage for a password vault are separate matters. See [the platform decisions](architecture.md).

### Bitwarden package evidence

The local checks matched the published SHA-256 digests of the [Bitwarden browser-v2026.11.2 release assets](https://github.com/bitwarden/clients/releases/tag/browser-v2026.11.2). The initial manifest-only comparison below excludes host patterns. The last column includes unrecognized permissions.

| ZIP and manifest | Named requests | Absent from WebKit’s requested permissions | Withheld by Artery |
| --- | ---: | --- | ---: |
| oss-dist-chrome-2026.11.2.zip · v3 | 16 | clipboardRead, idle, offscreen, sidePanel, webRequestAuthProvider | 15 |
| oss-dist-firefox-2026.11.2.zip · v2 | 12 | clipboardRead, idle, webRequestBlocking | 11 |

```text
cc2b928a0eb132266b60f495a672e3f3e46b5900b0033ce13546beb49004c28d  oss-dist-chrome-2026.11.2.zip
fc4700f25796fbb08f93a64e2ed6a307453f60970e83d9de3d7a0f5242192d2b  oss-dist-firefox-2026.11.2.zip
```

The Safari sample came from the [desktop-v2026.11.2 release](https://github.com/bitwarden/clients/releases/tag/desktop-v2026.11.2). Its own manifest reports 2026.11.1 and MV2. Artery withheld 11 named permissions and WebKit did not recognize three of the requested permissions. The [fixture helper](../tests/provider_samples.py) checks the archive digest before using the two original plug-in metadata files and 203 files from the Safari plug-in’s Resources directory. No desktop executable or native plug-in binary is used.

```text
0c0aa5435fdf15431bf1c9ec1b865b66592563ff6c9fb6ac72a5e7b63f9fe8d9  oss-Bitwarden-2026.11.2-universal-mac.zip
```

### Proton Pass package evidence

The [Proton Pass for Firefox](https://proton.me/pass/download/firefox) sample was the 13,924,812-byte XPI for version 1.46.0. Its SHA-256 digest matched [Mozilla’s file metadata](https://addons.mozilla.org/api/v5/addons/addon/proton-pass/). The [Blood permission review](results/blood-host/0.35/manifests.log) reported manifest version 3 and seven withheld named permissions, including one that WebKit did not recognize. The test canceled before loading extension code.

```text
7fa431629d8ca37227179f692ec9f9208943ae1eace29ca90f1075d8f0aeb409  proton_pass-1.46.0.xpi
```

### Dashlane and 1Password package evidence

The test driver checks local files against the [pinned hashes](../tests/provider_samples.py). These matched Mozilla’s metadata for [Dashlane 6.2651.2](https://addons.mozilla.org/en-US/firefox/addon/dashlane/versions/) and [1Password 8.12.50.20](https://addons.mozilla.org/en-US/firefox/addon/1password-x-password-manager/versions/). The [signed Blood copy](results/blood-host/0.37/manifests.log) withheld nine and fifteen permissions respectively and canceled at review. The [desktop test host](results/blood-host/0.37/startup.json) loaded each sample separately. Both reported errors. Only Dashlane showed a detected sign-in option. No conclusion about desktop integrations follows from these extension tests.

To repeat the desktop check after building the test target, supply the two original packages.

```sh
python3 tests/providers.py --dashlane /path/to/dashlane.xpi --1password /path/to/1password.xpi
```

### Isolated startup results

The [driver](../tests/providers.py) uses a dedicated Swift test bundle and pinned samples. For the [Safari run](results/blood-host/0.33/safari-startup.json) it repackages the unchanged web resource files as a ZIP for that harness. Its sandbox permits outgoing connections because the local WebKit process terminated without that entitlement. The [test target](../tests/ProviderProbe.swift) sets a WebKit content rule list and a loopback CONNECT proxy with [failover disabled](https://developer.apple.com/documentation/network/proxyconfiguration/allowfailover). The listener closes connections without forwarding or logging payloads. A control popup rendered a button after its canary request was rejected. That verifies the tested request path. It is not an audit of every possible network transport.

Each sample gets a new WebKit data store, an empty document on the reserved example.invalid origin and temporary extension storage. The probe requests [background startup](https://developer.apple.com/documentation/webkit/wkwebextensioncontext/loadbackgroundcontent%28completionhandler%3A%29), invokes the toolbar action and checks the isolated popup for visible controls. It never types or reads account data. The filtered [results](results/providers/bitwarden-2026.11.2.json) record only categories, codes and structural flags. The test builds and temporary website stores may leave test data in the dedicated sandbox.

| Configuration | Chrome package | Firefox package | Safari resources |
| --- | --- | --- | --- |
| Release permissions | Background failed, empty popup | Background loaded with errors, empty popup | Background loaded with errors, empty popup |
| Add timers | Device identification failed | Device identification failed | Device identification failed |
| Also add an Artery WebKit compatibility label to extension views | Missing navigation API | Missing navigation API | Missing navigation API |
| Also grant navigation events | Background loaded, popup timed out | Background loaded, popup timed out | Popup timed out with notification and request errors |

Only the first row represents release behavior. All three experiments stay in the test target. A separate experiment granting request observation in the same empty test environment removed one script error and still did not show a usable popup. The repeatable matrix omits that permission. Neither the packages nor any experimental grant ships with Artery. These findings apply to the named versions and the restricted test environment. They do not establish how the extensions would behave online. No provider account, actual password, passkey, or live vault was used.

The [Proton Pass results](results/blood-host/0.35/proton-startup.json) cover the same four configurations. In each one, the background loaded, the popup contained text and controls, WebKit reported two context errors and the probe detected no sign-in option. The generated control displayed a sign-in button after the proxy rejected its request. This test can miss unfamiliar wording or controls. The provider’s behavior online remains unknown.

### Reproduce the checks

For the standalone build, run these commands with a local copy of the pinned XPI. The first command also runs the synthetic app, ZIP and XPI tests. The second stops at permission review.

```sh
scripts/blood-host.sh --test
python3 tests/blood_extensions.py ".build/Artery Blood.app" --proton "/absolute/path/to/proton_pass-1.46.0.xpi"
```

Run `scripts/alpha.sh` from the repository root. The [extension suite](../tests/ExtensionTests.swift) signs a separate test copy and uses a local form that intercepts submission and blocks network submission. The [sandbox probe](../tests/sandbox.py) uses the release executable with a distinct bundle ID and reports missing methods and rejected calls separately from false. It never calls credentials.create or credentials.get.

After building the test target, use the commands below for a repeat or an optional local manifest inspection. The latter parses a copy of the supplied ZIP against a placeholder HTTPS site without loading its scripts. Only use verified packages. The test app and copies remain under the ignored build directory.

```sh
ARTERY_EXTENSIONS=1 python3 tests/web.py
ARTERY_EXTENSIONS=1 ARTERY_INSPECT_ZIP="/absolute/path/to/verified.zip" python3 tests/web.py
```

The alpha checks also run the generated positive control. To repeat the isolated startup comparison, supply a local folder containing the two exact packages listed above. Without the flag, the driver tests only the release permissions after the control.

```sh
python3 tests/providers.py "/absolute/path/to/verified-packages" --matrix
python3 tests/providers.py --safari "/absolute/path/to/oss-Bitwarden-2026.11.2-universal-mac.zip" --matrix
python3 tests/providers.py --proton "/absolute/path/to/proton_pass-1.46.0.xpi" --matrix
```

## Criteria for a provider recommendation

Use an isolated profile with two synthetic accounts on a controlled HTTPS domain. Measure discovery, unlock, account choice, fill, submission, save, update and recovery individually. Repeat with the vault locked, an unrelated host, a subdomain, an embedded frame, a redirect, an ambiguous form, MFA and a declined prompt. Verify that the site identity survives focus changes and that stale choices cannot fill a new document. Test passkey creation and use separately. Compare interaction count and time with Aside before recommending a switch.
