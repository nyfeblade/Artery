# How fast is Artery?

The first build held 100 live pages and preserved a different unsaved draft in each of them. Native selection stayed quick. Page timing varied enough that a speed claim would be premature.

## Blood 0.0.24 alpha

A [100-page run](results/blood-024/live-100.json) preserved every draft. Native selection p95 was **3.23 ms**. Including the scripted edit and two frame callbacks, median was **33.20 ms**, p95 **41.16 ms** and maximum **67.31 ms**. An earlier run loaded 100 pages but stalled during switching. The machine reported a memory warning and the run was stopped. The cause is unresolved. The test now times out and reports visibility if a switch receives no callback within four seconds. That guard is in the test harness only.

[One](results/blood-024/tabs-1.json), [ten](results/blood-024/tabs-10.json) and [one hundred](results/blood-024/tabs-100.json) restored tabs initially used one web view each. On 100 records, in-memory window creation was 150 ms and the first title arrived at 503 ms. With three of those pages loaded, native selection through host display calls was 2.77 ms p95. The live and restored workloads measure different things. These are snapshots during migration, before a final refactor that grouped navigation policy flags into a named structure.

## Earlier live workloads on Blood 0.0.22

Every row below is a separate run of 100 switches. Times are milliseconds. Host p95 ends when the synchronous tab selection returns. The other three columns include selection, a scripted edit, two page animation callbacks and the response to the host. p95 means 95 of the 100 samples finished in that time or less.

| Loaded tabs | Run | Host p95 | Combined median | Combined p95 | Worst |
| ---: | :--- | ---: | ---: | ---: | ---: |
| 2 | [A](results/initial/live-2.json) | 5.09 | 24.93 | 25.82 | 41.70 |
| 10 | [A](results/initial/live-10.json) | 3.35 | 25.02 | 32.59 | 40.99 |
| 100 | [A](results/initial/live-100.json) | 5.99 | 33.29 | 41.76 | 116.88 |
| 100 | [B](results/instrumented-100.json) | 4.64 | 41.51 | 97.48 | 153.09 |
| 2 | [C](results/repeat/live-2.json) | 4.61 | 33.25 | 34.19 | 43.90 |
| 10 | [C](results/repeat/live-10.json) | 4.76 | 33.31 | 34.59 | 48.71 |
| 100 | [C](results/repeat/live-100.json) | 4.60 | 49.91 | 50.60 | 116.69 |

A preceded caching of native toolbar icons. B and C include that change and progressively finer timing around frame callbacks. The variation prevents attributing the results to caching. In B's worst switch, 3.8 ms went to native selection and about 132 ms elapsed between the two page callbacks. In C's worst, 87 ms elapsed before the first callback. The long waits warrant investigating frame scheduling and visibility changes. The samples do not establish their cause.

### Method

Apple M1 Pro, 32 GiB, macOS 27.2.1, arm64, Blood 0.0.22, Swift release optimization, native 1180 × 760 pt window, ephemeral WebKit store. The optimized test bundle has instrumentation and a different signing configuration from the sandboxed app. The display refresh rate and other activity were uncontrolled.

[The server](../tests/web.py) serves distinct loopback URLs. Each page contains an editor, an input listener, and 160 generated cards. [The workload](../tests/Live.swift) loads every URL, enters a unique draft, and writes a volatile marker. It visits pages in strides of 37, checks the live DOM and draft, focuses the field, appends text, checks the echoed change, waits two requestAnimationFrame callbacks, then checks visibility and focus. An invalid result fails the run. The test detects silent reloads. It does not time physical keystrokes, pixels reaching the screen or an actual remote site. All pages share an origin and code. Calls, media, ad-heavy sites and sustained background CPU need separate tests. A first 10-tab attempt stopped on an OS memory-pressure warning and was rerun once pressure returned to normal.

The host footprint in the raw files **excludes WebKit content, network and GPU processes**. It cannot establish memory efficiency. The edit estimates in C subtract the page's callback intervals from wall time, with rounding and message overhead. They are diagnostic only.

### Restore experiment

[One](results/initial/tabs-1.json), [ten](results/initial/tabs-10.json) and [one hundred](results/initial/tabs-100.json) tab records each caused one initial web view to be created. In the 100-record run, creating the native window from in-memory state took 134 ms. WebKit reported the first local title at 468 ms. Switching among three loaded views took 5.21 ms p95 through native layout and display calls. These measure a different workload from the live test. They exclude process launch, session disk reads and final page presentation.

## Reproduce

Run `scripts/test.sh --bench` and then `scripts/live.sh` on a Mac with available memory. The second command opens a foreground test window and stops if macOS reports pressure. Keep the test window visible. Raw samples are under `.build`. Analyze existing evidence with `python3 tests/analyze.py docs/results/repeat/live-100.json`.

Next comparisons need a consistent power source, fixed display settings, mixed origins and realistic documents, aggregate process accounting, a physical presentation metric, and matched clean profiles in competing browsers. Publish cold and warm results independently.
