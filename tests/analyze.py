"""Report the combined time and separate durations without conflating clocks."""
import json, sys
from math import ceil
from statistics import median
from pathlib import Path
for file in sys.argv[1:]:
    data = json.loads(Path(file).read_text())
    print(file)
    if "queryThroughSelectionMs" in data:
        for name in ("openMs", "queryThroughSelectionMs", "queryThroughEditedFrameCallbacksMs",
                     "toFirstCallbackMs", "betweenCallbacksMs"):
            if name not in data:
                continue
            values = data[name]
            high = sorted(values)[ceil(.95 * len(values)) - 1]
            print(name, "first/median/p95/max",
                  *(round(n, 2) for n in (values[0], median(values), high, max(values))))
        continue
    total = data["selectionToEditedFrameCallbacksMs"]
    for name in ("selectionMs", "selectionToChromeTickMs", "selectionAndEditEstimateMs", "toFirstCallbackMs", "betweenCallbacksMs", "selectionToEditedFrameCallbacksMs"):
        if name not in data: continue
        values = sorted(data[name])
        print(name, "p50/p95/max", *(round(values[i], 2) for i in (49,94,99)))
    if "toFirstCallbackMs" not in data: continue
    for i in sorted(range(len(total)), key=lambda i: -total[i])[:5]:
        host,first,second = (data[k][i] for k in ("selectionMs","toFirstCallbackMs","betweenCallbacksMs"))
        rest = total[i]-host-first-second
        print(f"Tab {data['order'][i]} total {total[i]:.1f} native {host:.1f} to first callback {first:.1f} to second {second:.1f} remainder {rest:.1f} ms")
