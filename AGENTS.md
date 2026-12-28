# Working on Artery

Start with `git status -sb` and `git log -4 --oneline`. Keep other contributors’ changes intact. The primary browser is the **standalone Blood host** in [native](native) and [core](core). The [mac](mac) directory contains a separate Swift comparison target. Put new browser features in Blood. Keep WebKit for interactive pages. Product direction is in [the product tests](docs/product.md) and [delivery plan](docs/plan.md).

## Safe local loop

Use an Apple Silicon Mac with the macOS 15+ SDK. Read the exact compiler pin in [package.blood](package.blood). Pre-1.0 releases can be incompatible. Follow [the migration procedure](docs/toolchain.md) when it changes. On a fresh checkout or after pruning the package cache, run `blood pkg fetch` once after sourcing the toolchain. The frozen check below requires cached dependencies.

```sh
source scripts/toolchain.sh
blood --version
blood pkg fetch --frozen
BLOOD_NO_VERDICT_CACHE=1 scripts/blood-host.sh --no-windows
```

This runs both core runners, helper tests, host check, lint, build and signature validation. A plain `scripts/blood-host.sh` builds only. For packaging, stage the intended files, inspect `git diff --cached --check` and `git write-tree`, then use `scripts/blood-alpha.sh --no-windows`. The archive uses the Git index. Verify SHA256SUMS inside the reported output directory.

## Keep the desktop undisturbed

Ask and wait for explicit approval before any foreground test. Never launch, focus, quit or control a running browser during unattended checks. Unflagged packaging, `--test` variants, `scripts/test.sh`, many Python fixtures and the live benchmarks open windows. Review scripts before running. Use synthetic data and isolated test directories. Never copy personal history, account details, cookies, real profiles, local machine paths or tokens into the repo.

## Work that can ship

Preserve the borderless site area, neutral palette, Split red A, accessible focus and minimal controls. Keep command search local. No built-in AI. Test tab identity, private isolation and stale callbacks. Distinguish windowless results from native interaction evidence. Verify all performance claims against comparable workloads. Keep the GitHub main branch current with verified changes, respect concurrent updates and avoid force pushes. Recheck the remote SHA and working tree after a push.
