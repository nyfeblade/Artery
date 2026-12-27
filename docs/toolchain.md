# Blood upgrades

Artery pins 0.0.25 in [package.blood](../package.blood). Treat every release before 1.0.0 as potentially incompatible. Keep our session format version independent from the compiler version. Do not accept loss of user data as a cost of upgrading the language.

## Procedure

1. Keep a known-good source revision and runnable binary. Generate a synthetic session fixture with the previous core, including selection, pinned order, non-ASCII text and the next ID. Never use a personal session.
2. Read all intermediate release notes. Install the exact compiler and matching standard store side by side. Check the archive against the publisher's digest. Keep the existing global default. Use a clean cache outside the project.
3. Follow the target release's migration instructions. Review the dependency lockfile and preview rewrites before applying. Account for manual migration notes and any required intermediate versions. Review the manifest and source diff.
4. Run Blood tests in both engines, check, lint and compile a fresh release dynamic library and header. Compare generated declarations with [the reviewed contract](../tests/api.txt). Investigate any signature, ownership or layout change before updating the snapshot. Relink the Swift target against that exact library and header.
5. Use [the archive test](../tests/Archive.swift) to read the previous session, open a tab, save atomically and reopen. Test a real WebKit window, sandbox and network behavior. Repeat [the performance workloads](performance.md). Retain failures and performance regressions in the report.
6. Update the pin and release notes together after verification. Roll back the source, compiler and generated artifacts together if the migration fails.

## 0.0.24 → 0.0.25

Reviewed the [0.0.25 patch notes](https://github.com/anomalyco/blood/releases/tag/v0.0.25). The installed compiler reported store vintage `e480e909`. The recorded macOS arm64 archive SHA-256 matched the published `d480f13c805a11a829297fd5dcc9cb0cef71fbcbbacae87725dd3edaabdbe566`. The migration preview changed only the manifest pin. All ten dependencies moved to `427981f4d5a53da52eaa1f70b75170bd23c2de46` with unchanged content hashes.

The baseline was [23ae244](https://github.com/nyfeblade/Artery/commit/23ae24428100380d1aac1d77cc550f228e1f1716). On a clean copy, both runners passed 109 checks each, seven helper tests passed, and both host targets compiled and signed locally. The C header was byte-identical and its declarations matched [the contract](../tests/api.txt). A synthetic session from a fresh 0.0.24 library matched [the existing fixture](../tests/fixtures/session-0.0.22.json) byte for byte. A command-line harness ran [the archive assertions](../tests/Archive.swift) against the new library with that input, including opening the next tab, saving and reopening.

The two vendored Objective-C files match upstream 0.0.25. Checking the full fetched package separately still refused seven definitions requiring `std.Unsafe`. Keep the narrow local package. Live windows, keyboard input, Metal and WebKit performance were outside the migration run. The previous binary remains a separate local preview.

## 0.0.22 → 0.0.24

Reviewed [0.0.23](https://github.com/anomalyco/blood/releases/tag/v0.0.23) and [0.0.24](https://github.com/anomalyco/blood/releases/tag/v0.0.24). Used the official Apple Silicon archive, SHA-256 `092cfc0b1a1b47b59e237d0ccf419a0c39ccc57e2f88b348fea947490574fac7`, compiler store vintage `e480e909`. The new workspace cache is outside the checkout. There were no external Blood packages in the initial migration. Alpha 0.2.0 adds the official UI package and pins the resolved dependency graph in [package.lock](../package.lock). Recheck the UI host ABI, window focus, input, Metal and packaged library loading with every upgrade.

`blood rewrite --to 0.0.24 --from 0.0.22` proposed only the toolchain pin. Existing Artery entry points retained their C signatures. The new page policy and zoom entry points are intentional application changes. A subsequent cleanup replaced four positional flags with a named C layout checked in the interface test. [The old session fixture](../tests/fixtures/session-0.0.22.json) was encoded by the 0.0.22 library before changing the pin. No language compatibility assumption is required for those bytes.
