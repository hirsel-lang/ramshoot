# HUD, post-processing and voxel visibility

The HUD, post-processing pair and voxel culler compile from Hirsel functions.
Each plan produces one module in [generated](generated). It contains Vulkan
code, Metal source and entry names, argument packing and dispatch metadata.
The game and the [scene asset builder](../tools/scene_assets/shaders.hirsel)
import that same module. Only the builder compiles the full Metal library.

The [visibility predicates](visibility.hirsel) also run in CPU tests. Each
resident block occupies three words. The culler writes one eight-word record
per visible block and reserves 64 instances for it. The
[frame encoder](../client_render/frame_encoder.hirsel) passes the generated
compaction descriptor and actual buffer sizes to Gfx. Gfx clears the five
indirect words, makes the clear visible, dispatches when there is work and
orders the depth and color draws after the writes. Empty input clears stale
counts without dispatching.

Run from the game root with a matching Hirsel compiler and the locked packages.
Regenerate the modules and asset bundle after a source or plan change.

```sh
set -eu
mkdir -p target
for pass in hud post cull; do
  hirsel build scene_shaders --gpu "$pass.gpu.json" -o "scene_shaders/generated/$pass.hirsel"
done
hirsel fmt scene_shaders/generated
hirsel build tools/scene_assets --frozen --grant Exec=host -o target/scene_assets
target/scene_assets
```

Add `--remote` to a shader build to use the commissioned pool. A repeat with
the same plan, sources and compiler can reuse the build store. For an edit
session, use `hirsel dev scene_shaders --gpu cull.gpu.json -o scene_shaders/generated/cull.hirsel --json`.
Format the module and rerun the asset builder before committing. On macOS
the builder uses Xcode to compile Metal. On other hosts it can take a
precompiled library with `--metal-library PATH`.
