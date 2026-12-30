# Blood upgrades

Artery pins 0.0.27 in [package.blood](../package.blood). Treat every release before 1.0.0 as potentially incompatible. Keep our session format version independent from the compiler version. Do not accept loss of user data as a cost of upgrading the language.

## Procedure

1. Keep a known-good source revision and runnable binary. Generate a synthetic session fixture with the previous core, including selection, pinned order, non-ASCII text and the next ID. Never use a personal session.
2. Read all intermediate release notes. Install the exact compiler and matching standard store side by side. Check the archive against the publisher's digest. Keep the existing global default. Use a clean cache outside the project.
3. Follow the target release's migration instructions. Review the dependency lockfile and preview rewrites before applying. Account for manual migration notes and any required intermediate versions. Review the manifest and source diff.
4. Run Blood tests in both engines, check, lint and compile a fresh release dynamic library and header. Compare generated declarations with [the reviewed contract](../tests/api.txt). Investigate any signature, ownership or layout change before updating the snapshot. Relink the Swift target against that exact library and header.
5. Use [the archive test](../tests/Archive.swift) to read the previous session, open a tab, save atomically and reopen. Test a real WebKit window, sandbox and network behavior. Repeat [the performance workloads](performance.md). Retain failures and performance regressions in the report.
6. Update the pin and release notes together after verification. Roll back the source, compiler and generated artifacts together if the migration fails.

## 0.0.26 → 0.0.27

The baseline is [Artery 0.158.0](https://github.com/nyfeblade/Artery/commit/8d8f814418650e6e18a6f47f3a4c1c6e55f3bca8). The Apple Silicon compiler archive matched the SHA-256 published with [Blood 0.0.27](https://github.com/anomalyco/blood/releases/tag/v0.0.27), `cc95dee3f8a31e936fe7514a99278d6b0498cbb72079a117b37cb08515e1ce2a`. The compiler reported store vintage `b6a0044a`. Use a fresh cache for this migration.

- With the new compiler selected, `blood pkg update` moved all ten dependencies to `635fdfc3b31d20361847ba01d5da6d3fd8193937`. Nine content hashes changed. The dependency graph and FFI allowances stayed the same. The frozen fetch passed. The preview and applied rewrite changed only the compiler pin.
- The new restrictions on `ui.FieldLine` and `ui.doc.Change` needed no edits here. The release changes how borders affect horizontal layout in scroll views and lists. Check the sidebar, palette and long lists in the next visible run. WebKit still handles page networking.
- The [vendored Objective-C sources](../native/objc/README.md) and Blood license matched the release byte for byte. An isolated check of the full upstream Objective-C package refused seven definitions needing `std.Unsafe`. Keep the narrow block bridge.
- Fresh release libraries emitted identical C headers matching [the reviewed API](../tests/api.txt). Both saved identical synthetic JSON with a pinned home URL, the active tab, a Unicode title and next ID. The [archive test](../tests/Archive.swift) reopened both the 0.0.26 session and the 0.0.22 fixture, added a tab, saved and reopened it. The Swift comparison app relinked and passed local signature verification.

See [0.159 verification](blood-host.md#0159-verification) for test coverage and limitations.

## 0.0.25 → 0.0.26

Reviewed the [0.0.26 patch notes](https://github.com/anomalyco/blood/releases/tag/v0.0.26) and API diff against [the last 0.0.25 build](https://github.com/nyfeblade/Artery/commit/a9943abb20712e8c028a799fb32cd5ddc3873f5a). The Apple Silicon archive SHA-256 matched the publisher’s `d057a989731a975d68da322a5cee546b72dff5a0553ae9a7df0bf3cdbe2bf028`. The compiler reported store vintage `33f2e756`. All ten locked packages now resolve to `5e39bf1df33b6f948a10ad29dc8060682bf0233d` and verified offline.

- The rewrite moved three selection constructors to `ui.doc.Selection`. The first test run refused all three until both manifests declared `ui.doc` under `test_deps`. No Artery code used the renamed Odometer methods flagged by the rewrite.
- Native blocks now require explicitly copyable captures. The login worker copies only the borrowed queue handle and immutable system constant handles. The store still owns the queue and drains it on shutdown. Lint flags the size of the two records (144 and 128 bytes). This keeps the constants typed and the worker free of raw pointer access. Review the cost if these operations ever move onto the per-frame path.
- The two [vendored Objective-C files](../native/objc/README.md) matched the tagged package byte for byte. Checking the full package separately still refused seven definitions needing `std.Unsafe`. Keep the narrow local package.
- A fresh 0.0.25 library wrote a synthetic session with a pinned home URL, a selected tab, a Unicode title and a pending next ID. A fresh 0.0.26 library produced identical bytes. The C header was unchanged and matched [the reviewed declarations](../tests/api.txt). A command-line harness ran [the archive assertions](../tests/Archive.swift) against both the 0.0.25 session and the original 0.0.22 fixture. The Swift comparison app relinked and passed local signature verification.

See [0.107 verification](blood-host.md#0107-verification) for host results. No visible windows, live keyboard checks, rendering benchmarks or personal profiles were used. Keep the previous source and preview for rollback.

## 0.0.24 → 0.0.25

Reviewed the [0.0.25 patch notes](https://github.com/anomalyco/blood/releases/tag/v0.0.25). The installed compiler reported store vintage `e480e909`. The recorded macOS arm64 archive SHA-256 matched the published `d480f13c805a11a829297fd5dcc9cb0cef71fbcbbacae87725dd3edaabdbe566`. The migration preview changed only the manifest pin. All ten dependencies moved to `427981f4d5a53da52eaa1f70b75170bd23c2de46` with unchanged content hashes.

The baseline was [23ae244](https://github.com/nyfeblade/Artery/commit/23ae24428100380d1aac1d77cc550f228e1f1716). On a clean copy, both runners passed 109 checks each, seven helper tests passed, and both host targets compiled and signed locally. The C header was byte-identical and its declarations matched [the contract](../tests/api.txt). A synthetic session from a fresh 0.0.24 library matched [the existing fixture](../tests/fixtures/session-0.0.22.json) byte for byte. A command-line harness ran [the archive assertions](../tests/Archive.swift) against the new library with that input, including opening the next tab, saving and reopening.

The two vendored Objective-C files match upstream 0.0.25. Checking the full fetched package separately still refused seven definitions requiring `std.Unsafe`. Keep the narrow local package. Live windows, keyboard input, Metal and WebKit performance were outside the migration run. The previous binary remains a separate local preview.

## 0.0.22 → 0.0.24

Reviewed [0.0.23](https://github.com/anomalyco/blood/releases/tag/v0.0.23) and [0.0.24](https://github.com/anomalyco/blood/releases/tag/v0.0.24). Used the official Apple Silicon archive, SHA-256 `092cfc0b1a1b47b59e237d0ccf419a0c39ccc57e2f88b348fea947490574fac7`, compiler store vintage `e480e909`. The new workspace cache is outside the checkout. There were no external Blood packages in the initial migration. Alpha 0.2.0 adds the official UI package and pins the resolved dependency graph in [package.lock](../package.lock). Recheck the UI host ABI, window focus, input, Metal and packaged library loading with every upgrade.

`blood rewrite --to 0.0.24 --from 0.0.22` proposed only the toolchain pin. Existing Artery entry points retained their C signatures. The new page policy and zoom entry points are intentional application changes. A subsequent cleanup replaced four positional flags with a named C layout checked in the interface test. [The old session fixture](../tests/fixtures/session-0.0.22.json) was encoded by the 0.0.22 library before changing the pin. No language compatibility assumption is required for those bytes.
