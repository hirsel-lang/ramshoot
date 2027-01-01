# HUD, post-processing and voxel visibility

The ui_im HUD, post pair and voxel culler compile from Hirsel functions. The CPU visibility laws use the same [face and plane predicates](visibility.hirsel) as the culler. The culler writes one eight-word record per visible block. Each record drives 64 instances regardless of workgroup width. Clear all five indirect words and issue the transfer barrier before dispatch. The first nonempty reservation writes the index count.

Build the optional `tools/hirsel-gpu` program from the Hirsel checkout. From this game’s root, regenerate both the shader modules and host argument records with that executable on PATH.

```sh
set -eu
scene=tools/scene_assets
device=$scene/device
out=$(mktemp -d)
hirsel-gpu assets graphics vs_ui fs_ui_srgb "$device/hud.hirsel" > "$out/hud_gpu.hirsel"
hirsel-gpu assets graphics vs_post fs_post "$device/post.hirsel" > "$out/post_gpu.hirsel"
hirsel-gpu bindings graphics vs_ui fs_ui_srgb "$device/hud.hirsel" > "$out/hud_arguments.hirsel"
hirsel-gpu bindings graphics vs_post fs_post "$device/post.hirsel" > "$out/post_arguments.hirsel"
hirsel-gpu assets compute cs_voxel_cull 64 1 1 "$device/visibility.hirsel" "$device/cull.hirsel" > "$out/cull_gpu.hirsel"
hirsel-gpu bindings compute cs_voxel_cull 64 1 1 "$device/visibility.hirsel" "$device/cull.hirsel" > "$out/cull_arguments.hirsel"
(cd "$out" && hirsel fmt ./*.hirsel)
cp "$out"/*_gpu.hirsel "$scene/"
cp "$out"/*_arguments.hirsel client_render/
hirsel build "$scene" --frozen --grant Exec=host -o "$out/scene_assets"
"$out/scene_assets"
```

This updates the embedded assets too. The macOS build compiles the complete scene library through Xcode. The Linux build embeds Vulkan modules and entry names.

For Vulkan readback, set `GFX_CULL_SPV` to an absolute file produced by the same compute request with product `spirv`. Set `GFX_CULL_BINDINGS` to the absolute path of the matching `client_render/cull_arguments.hirsel`. Run the Gfx checkout’s `tools/headless.sh` with the absolute Hirsel executable as its argument. Set `VK_DRIVER_FILES` to select a software ICD. The law checks indirect counts and unordered records including the partial final group.
