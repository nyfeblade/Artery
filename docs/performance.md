# How fast is Artery?

The first build held 100 live pages and preserved a different unsaved draft in each of them. Native selection stayed quick. Page timing varied enough that a speed claim would be premature.

## Alpha 0.4.0 and ⌘K

[An optimized repeat](results/alpha-040/commands.json) on the same Mac with 101 tab records measured **28.52 ms** for the first open, **21.90 ms p95** across 25 warm opens and **18.29 ms p95** across 175 typing updates. This includes the browser shortcut routing change described below. No extension was active. As in 0.3.0, only a few pages were loaded. These samples measure software work and exclude display latency. Both warm p95 figures were higher than the prior published run. More repeated, interleaved runs would be necessary to attribute the change.

The first release check caught a missed ⌘K event after the active WebKit view received focus. Blood's fields had invoked menu actions directly, while the web view received AppKit events first. [Menu routing](../mac/Menus.swift) now gives browser menus priority when a page has focus. The test exercises the actual shortcut and verifies that dismissing the palette returns focus to the same page.

The 0.4.0 release repeat used the same [comparison method](#is-blood-slower-than-swift) as 0.3.0. The same byte loop on 1,000 labels took **11.16 µs** per query in Blood and **16.34 µs** in Swift on the median batch. All 18,700 individual scores matched per variant across the two list sizes. See the [loop](results/alpha-040/loop.json), [specialized scan](results/alpha-040/short.json) and [system routine](results/alpha-040/general.json) data. These runs time only the scorer.

## Alpha 0.3.0 and ⌘K

On this M1 Pro with macOS 27.2.1, [the optimized test app](../tests/CommandTests.swift) created 100 tab records, selected a page by abbreviation, saved and reopened it, then closed and recovered it. The timed repeat had 101 records and only a few loaded WebKit views. The first open took **33.96 ms**. The 25 subsequent opens had **19.44 ms p95**. Typing seven characters on each run produced 175 updates with **17.09 ms p95**. [Raw samples](results/alpha-030/commands.json) cover a synthetic AppKit event pair and two calls through the real input and presentation loop. They exclude hardware input and pixel presentation.

[The first implementation](results/alpha-030/initial.json) recorded 37.81 ms and 35.31 ms respectively. We then reused unchanged tab declarations, skipped idle presentation, added autorelease pools in the test and timed the first pass separately. See the [first repeat](results/alpha-030/optimized.json) and [scrolling repeat](results/alpha-030/scroll.json). No single change accounts for the entire difference on this evidence.

A separate [100-loaded-page run](results/alpha-030/live-100.json) preserved every draft. The native selection p95 was **1.18 ms**, Blood’s scene update p95 was **4.31 ms**, and the combined selection, edit and two page callbacks took **16.78 ms** at the median, **42.43 ms** at p95 and **91.73 ms** at worst. The hardware and partially visible window setup match alpha 0.2.0. This uses a single local origin and the test host. Normal profile history writes, mixed sites and input-to-display latency still need measurement.

### Is Blood slower than Swift?

On this search task either implementation can lead. [The benchmark](../scripts/compare-search.sh) extracts the actual scoring function from [search.blood](../core/search.blood), compiles it with Blood 0.0.24 in release mode and calls it through a native boundary once per query. [The Swift test](../tests/matcher/Compare.swift) compiles with Swift 6.4.4, `-O` and whole-module optimization. Both score the same previously normalized UTF-8 labels. Each pair first agrees on every score across 17 synthetic queries. Then, after six warm-up pairs, 40 paired batches alternate which language goes first. Each batch executes 102 queries.

The table shows the median of the batch averages, in **microseconds per query**. Each row represents a new run of the two implementations. These results exclude case folding, loading the list, ranking, WebKit and drawing.

| Swift variant | Blood, 100 labels | Swift, 100 | Blood, 1,000 | Swift, 1,000 |
| --- | ---: | ---: | ---: | ---: |
| [System substring routine](results/alpha-030/final-general.json) | 1.28 | 4.33 | 11.11 | 40.51 |
| [Short labels with memcmp](results/alpha-030/final-short.json) | 1.13 | 1.59 | 11.19 | 17.00 |
| [Same byte loop](results/alpha-030/final-loop.json) | 1.13 | 1.51 | 11.55 | 16.39 |

Before tuning Blood, its 100-label score averaged 2.05 µs on the median batch. Swift with the [system routine](results/alpha-030/general.json) used 3.98 µs and [the short-label scan](results/alpha-030/short.json) used 1.59 µs. An [earlier repeat](results/alpha-030/matcher-a.json) is also preserved. Avoiding a second scan when a match is impossible improved Blood on these inputs. The small difference between the tuned versions does little to explain the full UI timings. Rendering and event scheduling need their own measurements. These runs cannot establish a generally faster language or browser.

## Alpha 0.2.0 with Blood UI

An Apple M1 Pro with 32 GiB ran the optimized test app on macOS 27.2.1 using Blood 0.0.24 and system WebKit. One [100-page run](results/blood-ui/live-100.json) switched to every loaded page, preserved each draft and verified that an edit took effect. For 95 of 100 switches, the native page swap returned within **1.16 ms**. The first Blood tick for the new tab returned within **6.81 ms** at p95. WebKit responded after the edit and two animation callbacks in **24.34 ms** at the median, **26.00 ms** at p95 and **52.44 ms** at the maximum. The three timings start at the same instant and overlap. None measures physical display latency.

A [repeat with the black, off-white and red interface](results/alpha-020/live-100.json) again verified all 100 drafts. The native swap p95 was **1.06 ms** and the Blood update p95 was **5.53 ms**. The page response median was **16.81 ms**, p95 **41.34 ms**, maximum **109.06 ms**. The two longest waits each spent more than 90 ms before the first page callback. Investigate those delays before drawing conclusions from the median.

Both runs used a narrow exposed edge of the test window to allow page callbacks without taking keyboard focus. The whole page retained its usual dimensions. An earlier attempt loaded all 100 pages but timed out on the first switch. macOS reported the window was fully occluded and memory pressure was normal. The [2-page](results/blood-ui/live-2.json) and [10-page](results/blood-ui/live-10.json) runs before changing window positioning and event wakeups had combined p95 values of 98.74 and 49.94 ms. We cannot attribute the difference to a single change.

The initial Blood UI restore runs with [one](results/blood-ui/tabs-1.json), [ten](results/blood-ui/tabs-10.json) and [one hundred](results/blood-ui/tabs-100.json) tab records created one web view each. The 100-record window took **420 ms** to create from in-memory data. Its first title arrived after **870 ms**. This is slower than the previous local snapshot and warrants profiling. That experiment exercised only three live views. Its synchronous host display calls exclude the next Blood presentation.

## Alpha 0.1.0 on Blood 0.0.24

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

Run `scripts/test.sh --bench` and then `scripts/live.sh` on a Mac with available memory. The second command leaves an edge of the test window visible and stops if macOS reports pressure. Keep the window partially exposed. Raw samples are under `.build`. Analyze existing evidence with `python3 tests/analyze.py docs/results/repeat/live-100.json`.

Next comparisons need a consistent power source, fixed display settings, mixed origins and realistic documents, aggregate process accounting, a physical presentation metric, and matched clean profiles in competing browsers. Publish cold and warm results independently.
