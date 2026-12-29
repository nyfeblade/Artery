# How fast is Artery?

The first build held 100 live pages and preserved a different unsaved draft in each of them. Native selection stayed quick. Page timing varied enough that a speed claim would be premature.

## Standalone Blood 0.147.0

In the [local command trials](blood-host.md#command-speed-with-100-tabs), a final search keystroke through selecting the destination and laying out the window took a median 0.383 ms during a profile save with 100 tabs and 10,000 bookmarks. A fresh bookmark search after restoring that library took a median 3.01 ms from opening ⌘K to dispatching the selected URL. Both tests used offscreen controls. Measuring visible page updates or comparing browsers requires a separate live test.

## Standalone Blood 0.32.0

The [Control–Tab and full-window trials](blood-host.md#032-verification) measure different work. Switching between two live editors asks how quickly you can resume writing. Visiting all 100 pages once includes the cost of reactivating a wide range of background tabs. Compare the same route and the same idle interval. Include slow responses even if the new page accepted keys promptly.

## Standalone Blood 0.28.0

The [edit and command trials](blood-host.md#028-verification) time two different workflows with 100 live local pages. The editing trial posts Next Tab and a unique text marker together. It estimates when the destination receives input and separately times confirmation back in the host. The command trial opens ⌘K, types part of each tab title and measures through two animation callbacks after Return. Keep both measurements. A page can accept an edit well before its title changes reach Artery.

## Standalone Blood 0.23.0

The [100-tab measurements](results/blood-host/0.23/timings.md) separate shortcut dispatch, the Blood render pass and confirmation from the web document. The same test harness exercised the 0.22 host. The desktop alpha results below use a different host and workload.

## Alpha 0.16.0

### Switching among live pages

The [live trial](results/alpha-0160/live-commands-100.json) kept all 100 local pages loaded on a single origin. Every page retained its draft and DOM marker. Opening ⌘K took 19.29 ms the first time and 5.31 ms at p95 across all openings. From the start of the search, selection took 6.56 ms at p95. Including the edit and two page frame callbacks took 36.12 ms at p95 and 51.22 ms at worst. These figures use the Swift desktop host. The separate Rust experiment checks interoperability without measuring speed.

The full suite passed on rerun. One earlier toolbar test timed out waiting for a WebKit snapshot. It passed in isolation and in the final suite with its original timeout. The file tests still emitted eight sandbox file warnings. Transfer assertions passed with generated fixtures. Real file panel access outside the container remains unverified.

### Finding an imported page

[Scale.swift](../tests/Scale.swift) creates 1,000 restored tab records, 512 history items and 10,001 bookmark candidates in nested folders. It confirms that 10,000 are admitted and the extra address stays out. The timer covers opening ⌘K, entering `project 993` and processing the UI events. Three WebKit views are live during timing. After timing, a folder search in Saved Pages opens bookmark 10,000. This last check tests correctness only.

The final [release checks](results/alpha-0160/checks.txt) recorded these elapsed times. Each scale test has 60 switches, one first open, 12 repeat opens and 143 typed keys. With 12 repeat opens nearest-rank p95 is the maximum. The three development trials below are separate.

| Saved pages | Switch and draw p95, ms | First ⌘K, ms | Warm p95, ms | Key median, ms | Key p95, ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| [1,000](results/alpha-0160/packaged-1000.json) | 15.18 | 19.87 | 10.19 | 8.27 | 9.53 |
| [10,000](results/alpha-0160/large-library.json) | 19.80 | 29.07 | 21.13 | 8.41 | 33.33 |

With the larger library, 15 of 143 keys took over 30 ms. Key p95 on the main-thread CPU clock was 2.26 ms. The elapsed time includes two event-loop steps. The sample does not isolate the cause of the remaining latency. The [100-record command run](results/alpha-0160/commands.json) measured a first open of 18.91 ms and p95 of 11.06 ms for subsequent opens.

### Choosing when to index

These development trials used one M1 Pro, the same optimized Swift test host and three versions of the Blood search code. The first six runs alternated in pairs, reversing the order for the middle pair. The final three ran later, so differences in scheduling and frame cadence are possible. The table pools 36 repeat opens and 429 typed keys for each version. It uses nearest-rank p95 and reports main-thread CPU separately from elapsed time. Each row includes three first opens after import. A normal launch builds its index on demand.

| Implementation | First opens, ms | Warm open p95, ms | Key p95, ms | Median warm open CPU, ms | Median key CPU, ms |
| --- | --- | ---: | ---: | ---: | ---: |
| Rebuild on every open | 30.24, 33.16, 28.82 | 24.95 | 33.20 | 8.40 | 2.10 |
| Cache on first open and skip previous misses | 33.00, 33.33, 36.93 | 25.02 | 25.07 | 3.77 | 1.20 |
| Also index on import confirmation | 27.46, 26.03, 25.59 | 17.16 | 17.37 | 4.05 | 1.45 |

Moving indexing into confirmation cost time once. Median confirmation rose from 19.38 ms with lazy caching to 30.09 ms with preparation. This timer includes the Return event, persistence, index preparation when enabled and two event-loop steps. Parsing the source HTML and choosing the file happen before measurement. Results vary across runs. The timings do not measure photons on screen or compare Artery against another browser.

The [raw trials](results/alpha-0160/) use `base`, `cached` and `ready` in table order. [Blood regression tests](../core/bookmark_import_tests.blood) compare cached and full search results through edits, scope changes and invalidation. To run the current version after `scripts/test.sh`, use `ARTERY_LARGE_LIBRARY=1 ARTERY_SCALE=1000 python3 tests/web.py`.

## Alpha 0.15.0

Split View changes how the Mac host attaches pages. The [100-page run](results/alpha-0150/live-commands-100.json) exercised ordinary ⌘K switches with the new host. All 100 local pages kept their drafts and DOM markers. The run used one origin and no active pairs.

| 100 loaded pages, milliseconds | First | Median | p95 | Worst |
| --- | ---: | ---: | ---: | ---: |
| Open ⌘K | 18.12 | 3.30 | 4.47 | 18.12 |
| Search and Return through selection | 12.93 | 4.53 | 6.50 | 12.93 |
| Search and Return through edit and two page callbacks | 45.73 | 20.91 | 37.78 | 120.91 |

The last row includes selection. The p95 was under 50 ms but the slowest sample took over 120 ms. The callback timer ends before any display verification. Separate runs on different builds vary enough that this does not establish a speedup.

The [restored-tab run](results/alpha-0150/commands.json) opened ⌘K in 16.80 ms on first use, with 12.67 ms p95 for 25 subsequent opens. At [1,000 restored records](results/alpha-0150/packaged-1000.json), selection and drawing reached 8.41 ms p95, palette opening 25.65 ms p95 and key updates 12.24 ms p95.

A separate [Split View test](../tests/SplitTests.swift) opened the thousandth restored tab next to the first and verified that only two views were loaded. It checks behavior, including live drafts and divider movement, without measuring input latency. The [full checks](results/alpha-0150/checks.txt) retain the file sandbox warnings from successful transfer tests.

## Alpha 0.14.0

The [100-page run](results/alpha-0140/live-commands-100.json) selected every loaded tab with ⌘K. All pages retained their unsaved drafts and DOM markers. The pages use the same local origin. This run included the updated window event loop with no sign-in request pending.

| 100 loaded pages, milliseconds | First | Median | p95 | Worst |
| --- | ---: | ---: | ---: | ---: |
| Open ⌘K | 21.63 | 3.53 | 5.87 | 21.63 |
| Search and Return through selection | 12.05 | 3.81 | 7.52 | 12.05 |
| Search and Return through edit and two page callbacks | 72.21 | 29.89 | 72.21 | 95.68 |

The last interval includes selection. Its p95 exceeded the 61.54 ms recorded in the prior run. These single runs do not isolate a regression or measure the time until pixels reach the display. The tests still need a mix of origins and workloads.

In the [restored-session check](results/alpha-0140/commands.json), the first ⌘K open took 31.83 ms and 25 subsequent opens reached 10.21 ms at p95. With [1,000 restored tabs](results/alpha-0140/packaged-1000.json), tab selection and drawing took 15.25 ms at p95. Opening ⌘K reached 24.74 ms and key updates reached 8.58 ms at p95. [Full checks](results/alpha-0140/checks.txt) include file sandbox warnings during successful local transfer tests.

## Alpha 0.13.0

A [100-live-page run](results/alpha-0130/live-commands-100.json) selected every page through ⌘K. Each page retained its own unsaved draft and DOM marker. These local fixtures share one origin. They lack the variety of a real browsing session. The timer ends on a host callback or a WebKit callback, before any verification of what reached the display.

| 100 loaded pages, milliseconds | First | Median | p95 | Worst |
| --- | ---: | ---: | ---: | ---: |
| Open ⌘K | 36.27 | 5.35 | 7.99 | 36.27 |
| Search and Return through selection | 17.92 | 4.79 | 8.21 | 17.92 |
| Search and Return through edit and two page callbacks | 54.37 | 35.55 | 61.54 | 102.46 |

The final row includes selection. The 61.54 ms p95 is higher than the earlier 40.38 ms run. The interval between the two WebKit frame callbacks alone reached 46 ms p95 in this run. First opening, page readiness and the slowest switches still need work. None of these runs establishes a speed advantage over another browser.

The [packaged test run](results/alpha-0130/commands.json) uses a different workload with 100 restored records and a few active views. The first open took 20.19 ms. Warm opens took 18.93 ms at p95. At [1,000 restored tabs](results/alpha-0130/packaged-1000.json) with three live views, 1,000 saved pages and 512 history entries, the p95 time through selection and drawing was 16.95 ms. Opening ⌘K including first use reached 34.45 ms at p95, with 17.03 ms p95 per key. The [checks](results/alpha-0130/checks.txt) include sandbox file warnings during successful loopback tests.

### Same-session command comparison

The earlier 0.12 figures below came from a faster session. The [comparison runner](../tests/compare_commands.py) repeated the restored-record workload on this Mac using the two optimized binaries in the order previous, current, current, previous, previous, current. Each row pools 75 warm opens and 525 key updates. The two medians differ by 0.07 ms. This does not isolate the cost of any individual change. The workload does not include icon fetching or live theme changes.

| Build and runs | First open median | Warm median | Warm p95 | Worst warm | Key p95 | Worst key |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.12 [1](results/alpha-0130/previous1.json) [2](results/alpha-0130/previous2.json) [3](results/alpha-0130/previous3.json) | 24.60 | 18.89 | 20.37 | 22.11 | 17.47 | 34.10 |
| 0.13 [1](results/alpha-0130/current1.json) [2](results/alpha-0130/current2.json) [3](results/alpha-0130/current3.json) | 22.75 | 18.96 | 20.63 | 23.49 | 17.21 | 33.24 |

## Alpha 0.12.0

### Opening the command palette

The Mac host checks two default shortcuts when it drains the event queue. With a page or the Blood editor focused, the default ⌘K and ⌘L actions can request focus directly. A separate development trace had shown waits of roughly 26 ms inside menu handling on repeated opens. Remapped and modified keys, sheets, and Find retain standard menu routing. The [shortcut tests](../tests/PaletteURLTests.swift) exercise in-process changes to the menu. Other input sources, real system remaps and VoiceOver still need hands-on checks.

| Build and runs | First open median | Warm median | Warm p95 | Worst warm | Key p95 | Worst key |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.11 [1](results/alpha-0120/previous1.json) [2](results/alpha-0120/previous2.json) [3](results/alpha-0120/previous3.json) | 21.28 | 29.34 | 29.81 | 30.27 | 8.79 | 9.56 |
| 0.12 [1](results/alpha-0120/current1.json) [2](results/alpha-0120/current2.json) [3](results/alpha-0120/current3.json) | 15.45 | 9.77 | 10.99 | 11.07 | 8.70 | 9.46 |

These are milliseconds on the same M1 Pro Mac, measured from posting the shortcut through two passes of the event and drawing loop. The first open starts with 100 restored records. Repeated opens use 101 records and a few live views. Each row pools 75 repeated opens and 525 key updates. The [comparison runner](../tests/compare_commands.py) runs previous, current, current, previous, previous, current. Both optimized test apps use the same isolated keyboard fixture, with phase tracing disabled. The old application code comes from `fef379d`. The new app also includes the changes to menu and window layout, so this is a comparison of builds. The 63% reduction in warm p95 applies to the measured workload. Recheck under varied display, power and system load.

An earlier comparison stopped after extra characters reached the previous build’s test field before tab selection. The cause of those events was not established. I discarded those results, isolated the fixture from external keystrokes and repeated all six runs. The harness now queues private markers for synthetic keys and checks that an unmarked key is rejected. To reproduce the final comparison, apply the same test-only event handling to the earlier build and pass the two optimized `ArteryTests.app` paths to `python3 tests/compare_commands.py`. A separate trace can be captured with `ARTERY_COMMANDS=1 ARTERY_PHASES=1 python3 tests/web.py`.

The [release run](results/alpha-0120/commands.json) measured 15.02 ms first open, 11.01 ms warm p95 and 8.94 ms per key at p95. A development build earlier in this cycle measured 31.24 ms on first use. Three final comparison samples do not establish a first-use guarantee. The [1,000-record run](results/alpha-0120/packaged-1000.json) with 1,000 saved pages, 512 visits and three live views recorded 8.44 ms p95 through selection and drawing, 18.76 ms p95 for ⌘K including first use, and 8.61 ms p95 per key. See the [release checks](results/alpha-0120/checks.txt), including the file sandbox warnings.

### Selecting a loaded page with ⌘K

The [loaded-page test](../tests/LiveCommands.swift) uses the regular waiting event loop and a fresh private window. Each local page has its own DOM marker, draft, input listener and 160 cards. It opens ⌘K from WebKit, sends a full search and Return in one burst, verifies the intended selection and checks the draft and marker. It then edits the field and waits for two animation frame callbacks. All pages passed in the [2](results/alpha-0120/live-commands-2.json), [10](results/alpha-0120/live-commands-10.json) and [100](results/alpha-0120/live-commands-100.json) page runs.

| 100 loaded pages, milliseconds | First | Median | p95 | Worst |
| --- | ---: | ---: | ---: | ---: |
| ⌘K to first completed open pass | 18.65 | 3.11 | 4.71 | 18.65 |
| Search and Return to tab selection | 12.77 | 2.88 | 4.88 | 12.77 |
| Search and Return through edit and two page callbacks | 40.38 | 21.88 | 40.38 | 70.92 |

The third row includes the second. Only the first row times opening the palette. The single-pass timing and event pacing differ from the restored-record comparison. A prior development run reached 51.39 ms p95 and 105.50 ms worst through the edit and two callbacks. These runs use one loopback origin and do not measure physical keypress-to-display latency. No conclusion about competing browsers follows from them. Run `scripts/live.sh --commands` to repeat, or `python3 tests/analyze.py docs/results/alpha-0120/live-commands-100.json` to inspect the recorded sample.

## Alpha 0.11.0

The [release check](results/alpha-0110/commands.json) measured 22.76 ms on the first ⌘K open with 101 tab records. Warm opens took 31.27 ms at p95, up from 20.42 ms in the previous release check. To test repeatability, I rebuilt 0.10.0 from revision `094256b` and repeated the same [command workload](../tests/CommandTests.swift) against both optimized builds on the same Mac. The site picker was closed. No website data records were requested.

| Build and raw samples | First open median | Warm open median | Warm open p95 | Worst open | Key p95 | Worst key |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.10 [1](results/alpha-0110/previous1.json) [2](results/alpha-0110/previous2.json) [3](results/alpha-0110/previous3.json) | 30.70 | 29.89 | 32.26 | 35.77 | 16.32 | 29.00 |
| 0.11 [1](results/alpha-0110/current1.json) [2](results/alpha-0110/current2.json) [3](results/alpha-0110/current3.json) | 37.62 | 30.20 | 32.53 | 33.19 | 16.30 | 33.88 |

All numbers are milliseconds. Each build contributed three completed runs, with 75 warm opens and 525 keys pooled per build. The order was previous, current, current, previous, previous, current. The first attempt at the third previous-build run [failed a tab selection check](results/alpha-0110/previous3-attempt.txt) before generating timing data. The repeat passed. The cause remains unverified.

In this comparison the difference between warm p95 values was 0.27 ms. The current build’s first opens ranged from 25.12 to 41.46 ms. The 30 ms first-open target remains unmet across runs. Three samples cannot establish a cause. Timings cover two software passes with restored tabs and a few live views. They exclude end-to-end display latency and cannot establish performance with 100 live sites.

[Separate 1,000-tab run](results/alpha-0110/packaged-1000.json) with three live views, 1,000 saved pages and 512 visits recorded 8.46 ms p95 for selection and a Blood tick, 32.17 ms p95 for opening ⌘K and 12.49 ms p95 for typing. See [the full checks](results/alpha-0110/checks.txt).

## Alpha 0.10.0

The [release checks](results/alpha-0100/checks.txt) include the new Downloads panel. The command benchmarks ran with Downloads closed and no active transfers. They measure time through Artery’s software passes on this Mac.

| Workload | First ⌘K | Open p95 | Key p95 |
| --- | ---: | ---: | ---: |
| [101 tab records](results/alpha-0100/commands.json), first use followed by 25 warm opens and 175 keys | 27.35 ms | 20.42 ms warm | 18.42 ms |
| [1,000 restored tabs](results/alpha-0100/packaged-1000.json), three live views, full library | Included in p95 | 28.11 ms | 9.09 ms |

These are individual runs with different workloads. The first open met 30 ms in this sample. Previous samples exceeded the target. Neither workload times 100 fully loaded pages or measures when pixels reach the display. Repeated first-use measurements, the loaded-page workload and testing while files transfer remain important.

## Alpha 0.8.0

⌘K now opens in the first input and drawing pass. The [URL fixture](../tests/PaletteURLTests.swift) verifies that the shortcut can arrive in the same queue as the whole address and Return, even with a focused WebKit text area. Before the fix, the page received some of the keys. A separate limit in the pinned UI host could drop the end of a long burst. We now deliver those keys to the correct field in bounded batches.

The [command benchmark](../tests/CommandTests.swift) still measures **two** passes for each interaction, starting just before posting the event. These timings include the native event loop and rendering. They do not measure when the screen lights up. Both builds used the same fixture with 100 initial restored tabs, then 101 during the repeated workload. There were three runs per build, in old, new, new, old, old, new order. The table pools 75 warm opens and 525 keys per build. Times are in ms.

| Build and raw runs | First open median | Warm open median | Warm open p95 | Key p95 | Worst key |
| --- | ---: | ---: | ---: | ---: | ---: |
| 0.7 [1](results/alpha-080/old1.json) [2](results/alpha-080/old2.json) [3](results/alpha-080/old3.json) | 43.90 | 17.54 | 19.90 | 17.68 | 41.10 |
| 0.8 [1](results/alpha-080/new1.json) [2](results/alpha-080/new2.json) [3](results/alpha-080/new3.json) | 41.67 | 18.66 | 21.64 | 17.76 | 41.29 |

Warm opens cost an extra 1.74 ms at p95. First-open samples still exceed the 30 ms target. The previous one-second outlier did not recur in this comparison. Its cause remains open.

The [separate trace](results/alpha-080/commands-traced.json) recorded [individual phases](results/alpha-080/command-phases.json) in pairs of passes per event. During the first pass of a typical key, the median input time was 0.28 ms and rendering took 15.08 ms, of which the main thread used 0.64 ms of CPU at the median. The [Metal trace](results/alpha-080/metal-trace.txt) shows 14.69 ms median drawable acquisition in the second set of 60 frames. During the first ⌘K, preparing focus and the snapshot took 0.16 ms, drawing took 16.99 ms and the following pass spent 17.73 ms polling. The next investigation should isolate presentation waits and AppKit polling during first use.

Run `scripts/build.sh --release --test` and `ARTERY_COMMANDS=1 python3 tests/web.py`. For the reference comparison, place the release test bundle built from revision `4913a47` at `.build/v070.app` and set `ARTERY_PALETTE_REFERENCE=1` for those runs. For a separate instrumented run on the current build, enable `ARTERY_PHASES=1 BLOOD_UI_METAL_TRACE=60`. The phase trace stores durations only. The instrumentation is compiled out of the shipping build.

[Release checks](results/alpha-080/checks.txt) cover URL selection in regular and private windows, restoring a draft with Escape, and the broader suite. The [packaged test run](results/alpha-080/commands.json) took 41.32 ms for the first open, 21.16 ms at p95 for repeated opens, and 17.69 ms at p95 for keys. The slowest key took 37.86 ms. With [1,000 restored records](results/alpha-080/packaged-1000.json), three live pages, 1,000 bookmarks and 512 history entries, the key p95 was 17.52 ms and the open p95 was 35.49 ms. The latter is the maximum of just 13 samples, including first use.

## Alpha 0.7.0

[Session recovery](recovery.md) now sends autosave file I/O to a serial background queue. Blood still prepares the snapshot on the main thread. The [release workload](results/alpha-070/packaged-1000.json) with 1,000 restored tab records and three live pages took 16.67 ms median and 16.85 ms p95 for a tab selection through one Blood update. This workload exercises memory-backed sessions. It cannot measure disk overhead or establish time to visible page content.

The [command test](../tests/CommandTests.swift) uses a real temporary session file. It starts with 100 tab records and exercises navigation and tab actions before timing 25 more opens and 175 key updates with 101 records. Durations below are milliseconds through the native test event loop. The first open happens in a window that has already drawn its home screen.

| Run | First ⌘K | Warm open p95 | Key p95 | Worst key |
| --- | ---: | ---: | ---: | ---: |
| [Release](results/alpha-070/commands.json) | 49.23 | 34.55 | 16.77 | 1,028.72 |
| [Repeat 1](results/alpha-070/commands-2.json) | 26.58 | 21.50 | 17.21 | 33.35 |
| [Repeat 2](results/alpha-070/commands-3.json) | 29.91 | 22.00 | 17.07 | 33.16 |
| [Tracing on](results/alpha-070/commands-traced.json) | 33.99 | 20.04 | 17.09 | 33.72 |

The release run missed the 30 ms target. The 37th key update spent 1,027.92 ms in its first input and render pass. This single stall did not recur in the three follow-up runs. Its cause remains unknown. Include the worst case when comparing future changes.

The [Blood UI Metal trace](results/alpha-070/metal-trace.txt) covers the separate traced run. For the second group of 60 onscreen frames, median time in drawable acquisition was 15.29 ms and median time in the complete presentation routine was 15.73 ms. The next three groups had similar medians. The overlay acquisition time is included in drawable acquisition. These aggregates do not identify the cause of the earlier stall. Profile the window event loop, renderer waits and snapshot creation individually during a slow run. The trace reported zero drops over 323 onscreen frames. Use `BLOOD_UI_METAL_TRACE=60 ARTERY_COMMANDS=1 python3 tests/web.py` after building the test app.

[Release checks](results/alpha-070/checks.txt) cover the interrupted writes, native window, command, extension and sandbox fixtures.

## Alpha 0.6.0

Adding three layouts left the median time for one sidebar switch and one UI update within 0.01 ms of the previous build in this run. The first ⌘K open exceeded the 30 ms target in both session sizes. The next twelve openings stayed under 21 ms.

These are milliseconds on the M1 Pro in the default sidebar layout. Each run has 60 switches between three loaded WebKit views, 1,000 saved pages, 512 history items and 13 command searches. Restored records represent the full tab list. Only the three active test pages were loaded during timing. The test measures a selection through one Blood UI update and excludes the wait for web content to repaint.

| Restored records and build | Switch median | Switch p95 | First ⌘K | Slowest later ⌘K | Key update p95 |
| --- | ---: | ---: | ---: | ---: | ---: |
| [100, 0.5](results/alpha-060/before-100.json) | 16.65 | 16.91 | 33.56 | 18.85 | 17.02 |
| [100, 0.6](results/alpha-060/after-100.json) | 16.64 | 16.88 | 30.55 | 20.37 | 17.31 |
| [1,000, 0.5](results/alpha-060/before-1000.json) | 16.65 | 16.93 | 42.15 | 18.83 | 17.33 |
| [1,000, 0.6](results/alpha-060/after-1000.json) | 16.66 | 16.84 | 31.22 | 18.41 | 16.87 |

[Run order and CPU measurements](results/alpha-060/comparison.txt) show a mixed picture. At 100 records, median key processing used 1.47 ms of main-thread CPU, up from 0.97 ms. At 1,000 it fell to 0.93 ms from 1.12 ms. These are single sequential runs with an uncontrolled display cadence. They cannot establish a speedup or compare Artery with another browser.

The [release repeat](results/alpha-060/packaged-1000.json) with 1,000 records had a 16.91 ms switch p95 and a 23.16 ms key update p95. Its first open took 37.64 ms, and the slowest subsequent open took 19.27 ms. In the [separate command test](results/alpha-060/commands.json), the first open took 33.99 ms and the 25 warm opens had a 21.85 ms p95. First-use work merits separate profiling. [Release checks](results/alpha-060/checks.txt) include native layout and sandbox tests.

Use `scripts/scale.sh` for the current build. In a Git checkout containing commit 81fc58a, `scripts/scale.sh --compare` builds 0.5.0 with its matching host because the appearance work changed the generated interface. Both builds run the same [workload](../tests/Scale.swift).

## Alpha 0.5.0

The sidebar now lays out a window of rows instead of the entire list. Selection alone no longer copies all the tab records into the Blood desktop. A quiet browser waits for events for up to 500 ms, with a shorter wait during active frames. WebKit signals and input wake the event loop.

### A full library and large restored session

[Scale.swift](../tests/Scale.swift) loads 1,000 bookmarks, 512 history entries and a restored session. Three WebKit views are live during timing. It jumps between the first, middle and last tab 60 times, then opens ⌘K 13 times, types a query each time and selects the expected page. The test also checks click targets after scrolling and pinning on the current build. Use **scripts/scale.sh** for the current results. The 0.5.0 comparison script rebuilt the 0.4.0 core against the same optimized Swift test host. The original comparison below used the retained 0.4.0 test library.

The table reports medians in milliseconds on the M1 Pro. The CPU clock is for the main thread alone. The elapsed clock covers a host selection and one Blood input and presentation pass. A loop of back-to-back changes can wait for the display cadence. A reduction in CPU time does not guarantee a visibly faster frame.

| Tab records and Blood library | Switch CPU | Switch elapsed | ⌘K open CPU | Key CPU |
| --- | ---: | ---: | ---: | ---: |
| [100, 0.4](results/alpha-050/before-100.json) | 3.19 | 16.66 | 3.96 | 1.38 |
| [100, 0.5](results/alpha-050/after-100.json) | 2.68 | 16.66 | 3.87 | 1.29 |
| [1,000, 0.4](results/alpha-050/before-1000.json) | 6.09 | 16.65 | 7.95 | 2.48 |
| [1,000, 0.5](results/alpha-050/after-1000.json) | 2.86 | 16.64 | 4.79 | 1.47 |

A second [comparison](results/alpha-050/comparison.txt) rebuilt the 0.4.0 library from its commit. With 1,000 tab records, main-thread switch CPU medians were 6.09 ms on the earlier library and 2.80 ms on the new one. Both elapsed medians were 16.66 ms. At 100 records the CPU difference was smaller, 2.75 ms versus 2.54 ms.

The [release repeat](results/alpha-050/packaged-1000.json) recorded 2.76 ms median switch CPU with 1,000 records. The 13 ⌘K opens took 17.55 ms at the median and 31.73 ms at worst. The [101-record run](results/alpha-050/commands.json) recorded a 26.20 ms first open, 20.61 ms warm p95 and 18.01 ms key update p95. A separate [wake test](../tests/Wake.swift) let the window settle before each event. Opening ⌘K, dismissing it and receiving a WebKit title update took 34.13, 2.57 and 10.08 ms respectively in that run. [Release checks](results/alpha-050/checks.txt) include the test counts and package digest.

### 100 loaded WebKit views

Each row below covers 100 selections on local pages with unique unsaved drafts. All drafts survived in these runs. Values are **p95 milliseconds** for three overlapping intervals starting at selection. The right column includes editing a textarea and waiting for two page animation callbacks. A callback is an imperfect proxy for actual presentation. No visible-speed claim follows from these samples.

| Configuration | Host returns | Chrome tick | Edit and two callbacks |
| --- | ---: | ---: | ---: |
| [0.4 reference](results/alpha-050/baseline-040-100.json) | 1.12 | 6.03 | 76.90 |
| [Throttle detached pages](results/alpha-050/throttle-040-100.json) | 1.08 | 4.83 | 108.10 |
| [Keep hidden views attached](results/alpha-050/retain-040.json) | 1.51 | 12.12 | 134.58 |
| [New sidebar and idle loop](results/alpha-050/virtual-100.json) | 1.11 | 5.91 | 191.53 |
| [Reference after idle](results/alpha-050/idle-040-suspend.json) | 1.15 | 5.74 | 190.25 |
| [Throttled after idle](results/alpha-050/idle-040-throttle.json) | 1.22 | 5.36 | 151.56 |
| [Attached after idle](results/alpha-050/idle-040-retain.json) | 1.51 | 10.71 | 158.05 |
| [New sidebar after idle](results/alpha-050/idle-virtual-100.json) | 1.30 | 4.98 | 192.79 |

The 50 ms p95 target is still open. In the new immediate run, the combined median was 17.14 ms, but the longest switch took 216.96 ms. The page measured 198 ms from script entry to the first callback in that case. The immediate result was substantially worse than the first reference run. The idle results for the reference and new build were close. These sequential single runs on a partially visible test window cannot distinguish changes in WebKit scheduling, power conditions or the app. Repeat interleaved foreground trials with actual presentation timing before attributing the difference.

The shipping build retains [WebKit’s default inactive scheduling](https://developer.apple.com/documentation/webkit/wkpreferences/inactiveschedulingpolicy-swift.property). Throttling and keeping every hidden view attached are separate test-only experiments. Neither consistently improved both workloads. No test discards web views or reloads pages to save memory.

### Idle cost

The idle test adds a 100 ms timer to each local page, waits ten seconds, and collects counters over the next five seconds. [family.py](../tests/family.py) matches the host directly. WebKit helpers run under launchd, so their attribution is an estimate. It excludes processes present before launch and those still present two seconds after exit. It keeps only aggregate figures. Other apps starting and stopping helpers during that interval could affect the results. Each measured group included 100 web content processes, one GPU process and one networking process.

The reference host recorded 155 interrupt wakeups in 5.13 seconds and the new host recorded 15 in 5.01 seconds. Across the estimated group, the corresponding rates were about **539 and 514 wakeups per second**. The pages account for most of that activity. No battery-life improvement has been established. The new run measured 113.53 MiB of host physical footprint, 1,253.94 MiB for web content, 24.63 MiB for the GPU helper and 5.45 MiB for networking. These per-process counters can include shared allocations. CPU time from ps is rounded to hundredths of a second for each process.

After building the test app with scripts/test.sh, run these commands separately on a machine with ample memory. The workload stops on a macOS memory pressure warning. Every run overwrites .build/live-100.json. Save it before comparing the next configuration.

~~~sh
ARTERY_LIVE=100 python3 tests/web.py
python3 tests/analyze.py .build/live-100.json
ARTERY_LIVE=100 ARTERY_FAMILY=1 ARTERY_PULSE=1 python3 tests/web.py
~~~

To repeat the alternative scheduling experiments, add either ARTERY_SCHEDULING=throttle or ARTERY_RETAIN=1 to a live test command.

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
