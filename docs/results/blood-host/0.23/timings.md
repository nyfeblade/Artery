# Artery Blood 0.23.0 · 100 live tabs

With the web page focused, ⌘K opened in **3.59 ms** at the median, down from **155.69 ms**. Next Tab reached the end of Artery’s first render pass in **1.68 ms**, down from **152.92 ms**. Each value for 0.23 pools two runs. WebKit page confirmation still exceeded the 50 ms p95 goal.

Each run started in a separate temporary window on the same 32 GB M1 Pro Mac running macOS 27.2.1 on AC power with Low Power Mode off. The test loaded 100 distinct pages from a local HTTP server. All retained their unsent text and DOM markers. Each page loaded exactly once. The test used synthetic events posted directly to the app. It excludes physical keyboard latency and display scanout.

## Browser controls

All times are in milliseconds. Select any build label to open its raw measurements. Each ⌘K run includes 100 openings and 992 individual characters. The opening times include the first use.

| Action | Build | Median | p95 | Worst |
| --- | --- | ---: | ---: | ---: |
| Open ⌘K | [0.22](baseline-palette.json) | 155.69 | 159.36 | 171.60 |
| Open ⌘K | [0.23 · 1](run1-palette.json) | 3.53 | 8.87 | 17.92 |
| Open ⌘K | [0.23 · 2](run2-palette.json) | 3.66 | 7.62 | 18.81 |
| Filter one character | [0.22](baseline-palette.json) | 8.20 | 15.01 | 26.54 |
| Filter one character | [0.23 · 1](run1-palette.json) | 8.22 | 8.88 | 33.35 |
| Filter one character | [0.23 · 2](run2-palette.json) | 8.22 | 8.92 | 22.68 |
| Next Tab to selection | [0.22](baseline-keys.json) | 151.90 | 152.96 | 154.83 |
| Next Tab to selection | [0.23 · 1](run1-keys.json) | 0.72 | 1.12 | 1.35 |
| Next Tab to selection | [0.23 · 2](run2-keys.json) | 0.76 | 1.05 | 1.19 |
| Next Tab through render | [0.22](baseline-keys.json) | 152.92 | 154.20 | 157.58 |
| Next Tab through render | [0.23 · 1](run1-keys.json) | 1.71 | 6.86 | 8.29 |
| Next Tab through render | [0.23 · 2](run2-keys.json) | 1.68 | 2.45 | 7.28 |
| Return through render | [0.22](baseline-palette.json) | 7.32 | 9.71 | 9.99 |
| Return through render | [0.23 · 1](run1-palette.json) | 5.05 | 9.84 | 10.12 |
| Return through render | [0.23 · 2](run2-palette.json) | 5.05 | 9.85 | 10.04 |

## Page confirmation

The clock starts when the test posts Next Tab or Return, or calls Select by ID. It stops after the document reports visibility, completes two animation callbacks, verifies its draft and marker, changes its title and Artery reads that title. This includes the browser work above. It cannot establish exactly when the first pixels became visible.

| Action | Build | Median | p95 | Worst | At least 50 ms |
| --- | --- | ---: | ---: | ---: | ---: |
| Next Tab | [0.22](baseline-keys.json) | 166.16 | 183.24 | 349.23 | 100/100 |
| Next Tab | [0.23 · 1](run1-keys.json) | 82.45 | 99.89 | 115.40 | 86/100 |
| Next Tab | [0.23 · 2](run2-keys.json) | 82.77 | 101.44 | 148.76 | 100/100 |
| Return in ⌘K | [0.22](baseline-palette.json) | 22.14 | 165.39 | 214.75 | 10/100 |
| Return in ⌘K | [0.23 · 1](run1-palette.json) | 16.48 | 115.24 | 215.75 | 10/100 |
| Return in ⌘K | [0.23 · 2](run2-palette.json) | 15.53 | 148.20 | 207.46 | 8/100 |
| Select by ID | [0.23 · 1](run1-100.json) | 16.08 | 147.02 | 217.71 | 12/100 |
| Select by ID | [0.23 · 2](run2-100.json) | 16.14 | 199.12 | 220.58 | 11/100 |

## How to read these runs

Next Tab walks sequentially from the last tab through every tab. Both ⌘K and direct selection use a different fixed order, stepping by 37. Opening the palette and typing the query add time between switches. Compare releases within a row group. The runs do not establish that one way of switching is faster for every user.

The first 0.23 run used Next Tab, ⌘K, then direct selection. The second reversed that order. The 0.22 comparison used the host from commit `1ebfcbf` rebuilt with the same [test driver](../../../../tests/blood_host.py), [keyboard fixture](../../../../native/shortcut_checks.blood), [trial state](../../../../native/smoke.blood), test argument parsing and selection timer. Its production input handling and wait policy are unchanged.

A local result under 30 ms p95 meets the initial command target on this workload. The page target is under 50 ms p95. More runs on mixed websites, other Macs and battery power are needed. This test provides no comparison with another browser.
