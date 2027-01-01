# HUD, post-processing and voxel visibility

The ui_im HUD, post pair and voxel culler compile from Hirsel functions. The CPU visibility laws use the same [face and plane predicates](visibility.hirsel) as the culler. The culler writes one eight-word record per visible block. Each record drives 64 instances regardless of workgroup width. Clear all five indirect words and issue the transfer barrier before dispatch. The first nonempty reservation writes the index count.

Run from the game root with a Hirsel kit that supports `build --gpu`. Each plan names the ordered files in the device directory. The build store reuses unchanged products. Add `--release --remote` to the GPU builds to use a matching pool.

```sh
set -eu
scene=tools/scene_assets
device=$scene/device
mkdir -p target
out=$(mktemp -d target/scene.XXXXXX)
for pass in hud post cull; do
  hirsel build "$device" --gpu "$pass.assets.gpu.json" -o "$out/${pass}_gpu.hirsel"
  hirsel build "$device" --gpu "$pass.bindings.gpu.json" -o "$out/${pass}_arguments.hirsel"
done
hirsel fmt "$out"/*.hirsel
cp "$out"/*_gpu.hirsel "$scene/"
cp "$out"/*_arguments.hirsel client_render/
hirsel build "$scene" --frozen --grant Exec=host -o "$out/scene_assets"
"$out/scene_assets"
```

This updates the embedded assets too. The macOS build compiles the complete scene library through Xcode. The Linux build embeds Vulkan modules and entry names.

For Vulkan readback, run `hirsel build tools/scene_assets/device --gpu cull.spirv.gpu.json -o target/cull.spv` and set `GFX_CULL_SPV` to its absolute output path. Set `GFX_CULL_BINDINGS` to the absolute path of the matching `client_render/cull_arguments.hirsel`. Run the Gfx checkout’s `tools/headless.sh` with the absolute Hirsel executable as its argument. Set `VK_DRIVER_FILES` to select a software ICD. The law checks indirect counts and unordered records including the partial final group.
