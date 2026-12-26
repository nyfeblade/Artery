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

## Local alpha checkpoint

Stages 1 and 2 have working evidence. Alpha 0.2.0 moves the window, location editor, sidebar and new-tab screen to Blood UI. WebKit remains the first page engine. Stage 3 has real tabs, pins, close recovery, session restoration, a nonpersistent private store, find, zoom, WebKit file handling and local workload tests. The alpha is ad-hoc signed for local use. Validate memory pressure, failed navigation, interactive downloads and recovery before broad distribution. Keep the credential and passkey investigation high priority. The first release command is `scripts/alpha.sh`. [Competitive tests](competition.md) include Hemoglobin. A standalone Blood engine remains an optional research project after the alpha.

Start measurement and regression tests with the first window. Continue them throughout. Stages overlap when platform approvals or third-party tests are pending. A fast demo alone cannot clear the product bar.
