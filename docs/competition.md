# The competitive bar

Start with a testable Mac alpha. Measure head-to-head on the same hardware. Never compare a headless Linux run with a foreground Mac window. Current Artery evidence concerns local WebKit workloads only. No competitor has been beaten on the evidence here.

## Search

[Search](https://github.com/driceroland/Search/tree/v1.0.31) is the primary comparison for a small, quiet Mac WebKit browser. The Apple Silicon `Search.zip` in the [1.0.31 release](https://github.com/driceroland/Search/releases/tag/v1.0.31) measures 10,566,553 bytes in [GitHub’s asset metadata](https://api.github.com/repos/driceroland/Search/releases/tags/v1.0.31). Compare app ZIP to app ZIP. [Artery’s size report](blood-host.md#download-size) flags downloads above 8 MB for review. Compare complete builds with the same features and offline artwork.

Search’s [sleep policy](https://github.com/driceroland/Search/blob/v1.0.31/Sources/Search/Sleep.swift) and [site icon cache](https://github.com/driceroland/Search/blob/v1.0.31/Sources/Search/Icons.swift) suggest two everyday tests. Return to a long article after idle time and check scroll, history and time to interaction. Reopen a workspace offline and count recognizable pins before loading any pages. Include startup, keyboard response with 100 tabs, memory, form edits and protected media in the same comparison. Keep profiles synthetic, power conditions equal and report missed input and reloads. Package size alone cannot establish a speed win.

## Hemoglobin

[Hemoglobin](https://github.com/G-man3207/Hemoglobin) is a serious independent browser. Its [Blood workspace](https://github.com/G-man3207/Hemoglobin/blob/main/workspace.blood) separates the browser, [rendering engine](https://github.com/G-man3207/Hemoglobin/blob/main/engine/package.blood) and [Mac window integration](https://github.com/G-man3207/Hemoglobin/blob/main/window/cocoa.blood). Its [page protocol](https://github.com/G-man3207/Hemoglobin/blob/main/engine/page/protocol.blood) makes the boundary explicit. The repository describes a custom rendering and scripting stack. I reviewed source and the [benchmark harness](https://github.com/G-man3207/Hemoglobin/blob/main/bench/browsers.mjs), without running its binaries or importing its code.

The most interesting product idea is user-authorized access to a live tab. A developer can share a specific failing page with a separate tool. The [author describes limitations](https://github.com/G-man3207/Hemoglobin#what-it-lacks) in extensions, camera calls, protected media and security review. These are areas to test independently in Artery. A WebKit view alone cannot prove compatibility.

## Compare on tasks

| Task | Peers | Conditions and outcome |
| --- | --- | --- |
| Start cold, read a page, quit | Hemoglobin, Safari, Chrome, Firefox | Same local server, fresh profiles and visible windows. Measure launch through first displayed text. Include process family and energy. |
| Recover a busy workday | Safari, Chrome, Arc, Ardia, Hemoglobin | Restore 100 tabs, revisit first, middle and last. Time a visible correct edit and verify unsaved work without a reload. Separate live switches from restoration. |
| Sign in with an existing account | Aside, Safari, Chrome | Count steps to choose the correct account on multiple origins. Verify passkeys, cancelled unlock, account changes and revoked access. Synthetic credentials only. |
| Return to a specific page | Raycast for keyboard behavior, other browsers for task time | Find a page using a partial title, act on it, undo close and restore focus. Measure keystrokes, wrong choices and tail latency. |
| Join a call, play protected media, upload and download | Safari, Chrome, Firefox, Hemoglobin | Compare success, permissions, recovery, CPU and battery. Record provider restrictions separately. |
| Optional external automation | Hemoglobin | Compare consent friction, revocation, replay safety and isolation. No embedded AI. Private windows and password material stay inaccessible. |

Revisit competitor versions for each release. Record failures, including tests that could not run. Broaden the matrix as gaps arise.

## Possible independent engine after the alpha

Keep WebKit as the shipping engine while testing the idea. Spend the first experiment on a separate Blood renderer for offline HTML and a small CSS subset. Start with text, links, flow, images, wrapping and keyboard selection. Use fixtures from real documents, layout assertions, reference images and relevant [web-platform tests](https://github.com/web-platform-tests/wpt). Compare against the same WebKit adapter. Record time to correct layout, peak memory and failures.

AI can help during development with fixture generation, test minimization and code review. Keep test oracles independent of generated implementations. Before exposing any untrusted live content, require process isolation, resource limits, adversarial testing and a security update process. Only fund a production engine if it demonstrates a user-visible advantage and has a credible compatibility and maintenance plan. This is an option for later, with no commitment to replace WebKit.
