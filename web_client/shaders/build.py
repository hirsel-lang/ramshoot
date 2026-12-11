#!/usr/bin/env python3
"""Compile all Ramshoot game + upstream gfx shaders from Slang to WGSL for hgfx_webgpu.js.

Uses the single Slang sources in `client_app/shaders/` together with upstream
`hirsel.ai/gfx` (`shaders/build_wgsl.py`, `shaders/common.slang`,
`shaders/voxel_cull.slang`, `shaders/ui_im.slang`, and `shaders/web/*`) so desktop
(SPIR-V / Metal) and browser (WebGPU / WGSL) stay 1:1 from one shader source.

Output directory (`web_client/shaders/out/`):
  - `<stage>.wgsl` for all 22 entry points (2 upstream + 20 game)
  - `manifest.json` in `hgfx_webgpu.js` `loadShaderLibrary` format, plus
    top-level `gfx_pin` and `sources_sha256` for drift detection.
"""

from __future__ import annotations

import argparse
import ast
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CLIENT_SHADERS = ROOT / "client_app" / "shaders"
BUILD_ASSETS = ROOT / "client_app" / "build_assets.py"
DEFAULT_OUT = Path(__file__).resolve().with_name("out")

# Upstream gfx@1.5.5 commit matching `hirsel.lock` (contains `ui_ring` in
# common.slang, `ui_im.slang`, and the `HGFX_WGSL` web heap specialization).
GFX_PIN = "56249af8dc84564217d125ed30e33396409a2900"

UPSTREAM_STAGES: dict[str, tuple[str, str, str]] = {
    "voxel_cull": ("voxel_cull.slang", "compute", "cs_voxel_cull"),
    "ui_vs": ("ui_im.slang", "vertex", "vs_ui"),
}

GAME_STAGES: dict[str, tuple[str, str, str]] = {
    "fx_vs": ("fx.slang", "vertex", "vs_fx"),
    "fx_fs": ("fx.slang", "fragment", "fs_fx"),
    "sky_vs": ("sky.slang", "vertex", "vs_sky"),
    "sky_fs": ("sky.slang", "fragment", "fs_sky"),
    "clouds_vs": ("clouds.slang", "vertex", "vs_clouds"),
    "clouds_fs": ("clouds.slang", "fragment", "fs_clouds"),
    "voxel_sun_vs": ("voxel_game.slang", "vertex", "vs_voxel_sun"),
    "sun_depth_fs": ("voxel_game.slang", "fragment", "fs_sun_depth"),
    "voxel_main_vs": ("voxel_game.slang", "vertex", "vs_voxel_main"),
    "voxel_main_fs": ("voxel_game.slang", "fragment", "fs_voxel_main"),
    "mesh_sun_vs": ("mesh_game.slang", "vertex", "vs_mesh_sun"),
    "mesh_main_vs": ("mesh_game.slang", "vertex", "vs_mesh_main"),
    "mesh_main_fs": ("mesh_game.slang", "fragment", "fs_mesh_main"),
    "water_vs": ("water.slang", "vertex", "vs_water"),
    "water_fs": ("water.slang", "fragment", "fs_water"),
    "glass_vs": ("glass.slang", "vertex", "vs_glass"),
    "glass_fs": ("glass.slang", "fragment", "fs_glass"),
    "ui_srgb_fs": ("ui_srgb.slang", "fragment", "fs_ui_srgb"),
    "post_vs": ("post.slang", "vertex", "vs_post"),
    "post_fs": ("post.slang", "fragment", "fs_post"),
}

ALL_STAGES: dict[str, tuple[str, str, str]] = {**UPSTREAM_STAGES, **GAME_STAGES}


def load_desktop_stage_tables() -> tuple[dict[str, str], dict[str, tuple[str, str, str]]]:
    """Parse UPSTREAM_STAGES and GAME_STAGES from client_app/build_assets.py without executing it."""
    tree = ast.parse(BUILD_ASSETS.read_text(), filename=str(BUILD_ASSETS))
    upstream: dict[str, str] | None = None
    game: dict[str, tuple[str, str, str]] | None = None
    for node in tree.body:
        if isinstance(node, ast.Assign) and len(node.targets) == 1 and isinstance(node.targets[0], ast.Name):
            name = node.targets[0].id
            if name == "UPSTREAM_STAGES":
                upstream = ast.literal_eval(node.value)
            elif name == "GAME_STAGES":
                game = ast.literal_eval(node.value)
    if upstream is None or game is None:
        raise SystemExit(f"error: failed to parse UPSTREAM_STAGES / GAME_STAGES from {BUILD_ASSETS}")
    return upstream, game


def check_desktop_parity() -> None:
    desktop_up, desktop_game = load_desktop_stage_tables()
    web_up = {k: v[2] for k, v in UPSTREAM_STAGES.items()}
    if web_up != desktop_up:
        raise SystemExit(f"error: UPSTREAM_STAGES drift vs {BUILD_ASSETS}: {web_up} != {desktop_up}")
    if GAME_STAGES != desktop_game:
        raise SystemExit(f"error: GAME_STAGES drift vs {BUILD_ASSETS}")


def sha256_file(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def current_source_hashes() -> dict[str, str]:
    return {
        p.name: sha256_file(p)
        for p in sorted(CLIENT_SHADERS.glob("*.slang"))
    }


def resolve_slangc(explicit: str | None) -> str:
    if explicit:
        return explicit
    env = os.environ.get("SLANGC")
    if env:
        return env
    found = shutil.which("slangc")
    if found:
        return found
    raise SystemExit("error: slangc not found (pass --slangc or set SLANGC)")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--gfx", required=True, type=Path, help="Path to hirsel-lang/gfx git checkout")
    ap.add_argument("--slangc", default=None, help="Path to slangc binary (default: $SLANGC or PATH)")
    ap.add_argument("--out", default=DEFAULT_OUT, type=Path, help="Output directory for WGSL + manifest.json")
    ap.add_argument("--allow-unpinned-gfx", action="store_true", help="Skip checking gfx checkout HEAD == GFX_PIN")
    args = ap.parse_args()

    check_desktop_parity()
    slangc = resolve_slangc(args.slangc)
    gfx_dir = args.gfx.resolve()

    if not args.allow_unpinned_gfx:
        head = subprocess.check_output(["git", "-C", str(gfx_dir), "rev-parse", "HEAD"], text=True).strip()
        if head != GFX_PIN:
            raise SystemExit(
                f"error: gfx checkout at {head}, expected pinned gfx@1.5.5 {GFX_PIN} "
                "(pass --allow-unpinned-gfx to override)"
            )

    build_wgsl = gfx_dir / "shaders" / "build_wgsl.py"
    if not build_wgsl.is_file():
        raise SystemExit(f"error: {build_wgsl} not found")

    with tempfile.TemporaryDirectory(prefix="ramshoot-wgsl-") as tmp:
        stage_out = Path(tmp) / "out"
        cmd = [
            sys.executable,
            str(build_wgsl),
            "--slangc", slangc,
            "--out", str(stage_out),
            "--source", str(CLIENT_SHADERS),
        ]
        for name, (src, stage, entry) in ALL_STAGES.items():
            cmd += ["--entry", f"{name}={src}:{stage}:{entry}"]
        subprocess.check_call(cmd)

        manifest_path = stage_out / "manifest.json"
        manifest = json.loads(manifest_path.read_text())
        manifest["gfx_pin"] = subprocess.check_output(
            ["git", "-C", str(gfx_dir), "rev-parse", "HEAD"], text=True
        ).strip()
        manifest["sources_sha256"] = current_source_hashes()
        manifest_path.write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n")

        args.out.mkdir(parents=True, exist_ok=True)
        for stale in args.out.glob("*.wgsl"):
            stale.unlink()
        for f in sorted(stage_out.iterdir()):
            shutil.copy2(f, args.out / f.name)

    print(f"Built {len(ALL_STAGES)} WGSL shaders into {args.out} (slangc {manifest['slangc']})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
