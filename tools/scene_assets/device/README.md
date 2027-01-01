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

## Resident voxel data

The camera reads three words per block. The first is a global quad offset. The next two words store the low and high voxel corners in three bytes each. Their fourth bytes hold the count and face direction, respectively. A block never crosses a page or a face boundary. Each chunk has space for 261 blocks, enough for 32 full pages and five extra face splits.

The first 32 words of the culling buffer hold the widened frustum and eye. The next 128 six-word entries hold each chunk’s origin in metres and voxels, relative to the camera chunk. Integer subtraction precedes conversion to floating point. Starting at word 800, the ordered references put the chunk slot in the high byte and the resident word offset in the low 24 bits. Replacing a page with the same block count keeps its references valid. Each acquired frame slot catches up to the latest page revisions before dispatch.

Shadows draw all sun-facing blocks, including offscreen casters. Their five-word records hold the first quad, count and three integer origin coordinates.

For Vulkan readback, run the game’s `ramshoot.ai/client_app@0/main/law_carved_terrain_matches_serial_uploads_across_frame_slots` with the Khronos validation layer available. It compares every rendered carve against a full upload and checks the traffic across a quiet camera move.
