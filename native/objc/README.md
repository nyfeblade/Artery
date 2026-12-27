# Objective-C block support

The files below come from the [Blood 0.0.24 source tree](https://github.com/anomalyco/blood/tree/41b020de0f8213cccfbd1d538d937ca0eb4b9c1a/pkg/objc) under the [MIT license](../../licenses/Blood.txt). They are unmodified. The local package manifest restricts imports to the two block functions and four runtime symbols used in these files.

- `block.blood` contains the compiler-recognized block types and ownership operations.
- `objc.blood` contains their validation helper and the runtime definitions.

The 0.0.24 compiler refuses the fetched package’s class builder because it requires `std.Unsafe`. Artery compiles the two files it needs as a local workspace member. This excludes the class builder and requires no `std.Unsafe` grant. Recheck the full package when changing the toolchain.

## SHA-256

    9d4fbf5f98351a3d98e1e2615e84487519d570580243dd746f59873c8e2b34db  block.blood
    f9295652ac6461785a999047244db09cf00c56c558efc534dc89627e22d6aaf5  objc.blood
