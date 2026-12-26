# Sign-in in Artery 0.4.0

**Use test sites and synthetic accounts only.** A sandboxed Mac build ran a test extension on a local page. A single scripted button press completed the test form for either of two accounts. No production vault, password saving, MFA, trusted account picker or passkey ceremony has passed. Keep using your existing browser for sensitive sign-ins.

## What happens in the app

1. On macOS 15.4 or later, load an HTTPS test site in a regular tab. Choose **Extensions → Open Site With Extension…** or find it with ⌘K.
2. Choose a ZIP from a source you trust. Artery copies up to 100 MB of compressed input into temporary storage and asks [WebKit to parse the package](https://developer.apple.com/documentation/webkit/wkwebextension/init%28resourcebaseurl%3A%29). This size limit does not bound expanded resource sizes. Artery does not authenticate the publisher. The extension’s displayed name comes from the package.
3. Check the host in the native review sheet. Cancel is the default. **Allow in New Tab** opens the address again with the regular WebKit website store. It does not replay an existing form submission or copy unsaved edits. The user can cancel or switch away before approval to invalidate the request.
4. The puzzle piece beside the address and ⇧⌘E invoke the extension’s toolbar action. The popup requires a recent action in the selected tab. Switching tabs dismisses it. The extension may still run in its own tab in the background.
5. Close the extension tab with ⌘W or **Close Extension Tab** in ⌘K. Closing or quitting ends the grant. Duplicating, restoring or reopening a tab does not carry the extension over. Ending the grant cannot undo page changes, network requests, saved website data or changes to a remote account.

### Scope and trust

The [Mac host](../mac/ExtensionHost.swift) loads a fresh [extension context](https://developer.apple.com/documentation/webkit/wkwebextensioncontext) in a nonpersistent controller for one web view. It grants an exact HTTPS host pattern for all paths and grants temporary extension storage if requested. The pattern includes matching frames and is not port-specific. A top-level change of scheme, host or effective port triggers unloading. Artery does not grant global site access, named tabs or clipboard permissions, private data access, native messaging or a persistent extension installation. New page popups are blocked while the extension is active. The test target alone allows HTTP on 127.0.0.1.

An extension can read and change the matching page, including sign-in fields, and send information over the network. Pages in a regular window share site sessions. The per-tab controller limits injection, but it cannot isolate changes to shared cookies, website storage or an account. An extension can also draw misleading content. Treat page buttons as untrusted. A malicious or compromised package is outside this experiment's trust assumptions.

Blood owns the button, availability state and command choices. The Mac host passes two extension state bits into Blood. No password export, vault indexing, autofill JavaScript or generic page inspection bridge is included in the release app. The [fixture provider](../tests/extensions/fixture/fixture.js) and form use fixed test data and stay out of the app. Site names, titles, URLs and session data can still be sensitive. See [local storage](../README.md#what-stays-on-this-mac).

## Compatibility findings

Measured on an M1 Pro running macOS 27.2.1. A fresh test identity and local loopback site keep the tests away from user profiles.

| Path | Observed behavior | Missing evidence |
| --- | --- | --- |
| Test WebExtension | Native consent, two account buttons, content script, action popup and temporary local storage worked. An original tab, duplicate and reopened page received no injection. | No real authentication or trusted system UI. The open-file picker and real HTTPS provider flows need separate interactive verification. |
| WebAuthn | The sandboxed app reported a secure context, PublicKeyCredential and credentials.create/get. Platform authentication and conditional mediation reported false. | No registration or assertion was attempted. A capability result on the loopback origin does not establish the cause or represent every site. |
| Apple Passwords | No passwords accessed. No managed browser entitlement on the local signature. | Test fill, save, change, multi-account and WebAuthn with approved signing on independent test domains. |
| 1Password | Candidate paths are [system AutoFill](https://support.1password.com/macos-autofill/) and [Universal Autofill](https://support.1password.com/mac-universal-autofill/). | Artery recognition, host matching, unlock, save and passkeys are unverified. |
| Bitwarden | Both official open-source ZIPs parsed without execution. See the permission results below. | [Autofill](https://bitwarden.com/help/auto-fill-browser/), background services, account unlock and [passkeys](https://bitwarden.com/help/storing-passkeys/) are unverified. |
| Proton Pass | [Mac setup](https://proton.me/support/set-up-proton-pass-macos) reviewed. | No verified Artery path yet. |

[Apple's WebKit guidance](https://developer.apple.com/documentation/authenticationservices/passkey-use-in-web-browsers) places website authentication challenges in WebKit. The [managed browser entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.web-browser.public-key-credential) covers browser access for other relying parties. A developer organization’s account holder must handle the [request](https://developer.apple.com/contact/request/macos-browsers-passkeys/). Artery does not add this entitlement to a local signature. Passkey approval and the design of storage for a password vault are separate matters. See [the platform decisions](architecture.md).

### Bitwarden package evidence

The local checks matched the published SHA-256 digests of the [Bitwarden browser-v2026.11.2 release assets](https://github.com/bitwarden/clients/releases/tag/browser-v2026.11.2). Neither package was started. The comparison below excludes host patterns. The last column includes unrecognized permissions.

| ZIP and manifest | Named requests | Absent from WebKit’s requested permissions | Withheld by Artery |
| --- | ---: | --- | ---: |
| oss-dist-chrome-2026.11.2.zip · v3 | 16 | clipboardRead, idle, offscreen, sidePanel, webRequestAuthProvider | 15 |
| oss-dist-firefox-2026.11.2.zip · v2 | 12 | clipboardRead, idle, webRequestBlocking | 11 |

```text
cc2b928a0eb132266b60f495a672e3f3e46b5900b0033ce13546beb49004c28d  oss-dist-chrome-2026.11.2.zip
fc4700f25796fbb08f93a64e2ed6a307453f60970e83d9de3d7a0f5242192d2b  oss-dist-firefox-2026.11.2.zip
```

### Reproduce the checks

Run `scripts/alpha.sh` from the repository root. The [extension suite](../tests/ExtensionTests.swift) signs a separate test copy and uses a local form that intercepts submission and blocks network submission. The [sandbox probe](../tests/sandbox.py) uses the release executable with a distinct bundle ID and reports missing methods and rejected calls separately from false. It never calls credentials.create or credentials.get.

After building the test target, use the commands below for a repeat or an optional local manifest inspection. The latter parses a copy of the supplied ZIP against a placeholder HTTPS site without loading its scripts. Only use verified packages. The test app and copies remain under the ignored build directory.

```sh
ARTERY_EXTENSIONS=1 python3 tests/web.py
ARTERY_EXTENSIONS=1 ARTERY_INSPECT_ZIP="/absolute/path/to/verified.zip" python3 tests/web.py
```

## Criteria for a provider recommendation

Use an isolated profile with two synthetic accounts on a controlled HTTPS domain. Measure discovery, unlock, account choice, fill, submission, save, update and recovery individually. Repeat with the vault locked, an unrelated host, a subdomain, an embedded frame, a redirect, an ambiguous form, MFA and a declined prompt. Verify that the site identity survives focus changes and that stale choices cannot fill a new document. Test passkey creation and use separately. Compare interaction count and time with Aside before recommending a switch.
