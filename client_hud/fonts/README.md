# HUD type atlas

The HUD and menus read the checked-in [atlas](../type_atlas.hirsel). Only regeneration
needs the Hirsel generator and the two static Inter faces. Keep the [SIL Open Font
License](Inter-OFL.txt) with the asset.

## Pinned inputs

Use [ui_im at e99358358312537101d63808dcbdf22d227c5296](https://github.com/hirsel-lang/ui_im/tree/e99358358312537101d63808dcbdf22d227c5296).
Its `font_atlas` directory provides `hirsel.ai/font_atlas@0` with root
`sha256:7a8c64de8eb495b54754c5b1bb02f03fad5f142101c99068e5f50b2008182985`.
The generator uses `ui_text.sdf` to shape, rasterize and pack the glyphs, then
encodes the texture and tables for `ui_im.font`.

Use local files from [Inter 4.1](https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip).

| Input | SHA-256 |
| --- | --- |
| `Inter-4.1.zip` | `9883fdd4a49d4fb66bd8177ba6625ef9a64aa45899767dde3d36aa425756b11e` |
| `extras/ttf/Inter-Medium.ttf` | `97ad806f526e41546d46365bb3a393145f75b7b1568913db74549ad8b8dba872` |
| `extras/ttf/Inter-Bold.ttf` | `288316099b1e0a47a4716d159098005eef7c0066921f34e3200393dbdb01947f` |

## Regenerate

From the Ramshoot root, set `UI_IM` to the absolute path of the pinned checkout and
`FONT_DIR` to the absolute path of a writable directory containing the two TTFs.
Keep the face order below because both weights share one texture.

```sh
(cd "$UI_IM" && hirsel build font_atlas/generate --release -o "$FONT_DIR/generate")
(cd "$FONT_DIR" && ./generate type_atlas.hirsel medium Inter-Medium.ttf bold Inter-Bold.ttf)
cp "$FONT_DIR/type_atlas.hirsel" client_hud/type_atlas.hirsel
hirsel fmt client_hud/type_atlas.hirsel
```

The defaults produce a 1024 × 436 R8 signed-distance texture at 48 texels per em
with a 12-texel distance range. Each face has 105 glyphs, tabular digits and 917
kerning pairs. The baker limits kerning to preserve a 0.03 em ink gap. The HUD law
checks the decoded glyph tiles and the gap on every shared row, allowing for quantization.

```sh
hirsel test --member client_hud --all --exact ramshoot.ai/client_hud@0/client_hud/law_kerned_pairs_keep_their_ink_apart --grant Stdout --release -j 4 --test-timeout 300 --frozen
```
