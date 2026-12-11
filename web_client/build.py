#!/usr/bin/env python3
"""Build the Ramshoot browser offline-vs-bots bundle into web_client/dist/.

Builds the two freestanding Wasm32 compute modules (`server` MatchCore and
`client_render` BrowserClient) with `hirsel sdk ts --locked --target wasm32`,
and bundles:
  - web_client/shaders/out/* (22 validated WGSL shaders + manifest.json)
  - gfx@1.5.5 web/hgfx_webgpu.js + web/hgfx_cmd.wasm
  - hirsel-sdk compute-worker/index.mjs -> compute-worker.mjs
  - stencil_atlas.bin (1024x256 R8 SDF decal atlas from client_app/build_assets.py)
  - thin browser shell JS/HTML (index.html, client_app.mjs, server_worker.mjs,
    web_audio.mjs, input_map.mjs)
"""

from __future__ import annotations

import argparse
import importlib.util
import os
import shutil
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
WEB_CLIENT = Path(__file__).resolve().parent
DEFAULT_OUT = WEB_CLIENT / "dist"
DEFAULT_HIRSEL = Path(os.environ.get("HIRSEL", "/workspace/code/ramshoot-toolchain/CURRENT/hirsel"))
DEFAULT_CACHE = Path(os.environ.get("HIRSEL_CACHE_DIR", str(Path.home() / ".cache/hirsel/store")))
DEFAULT_COMPUTE_WORKER = Path(
    os.environ.get(
        "HIRSEL_COMPUTE_WORKER",
        "/workspace/code/hirsellang/crates/hirsel-sdk/compute-worker/index.mjs",
    )
)
GFX_PIN = "56249af8dc84564217d125ed30e33396409a2900"

SHELL_FILES = [
    "index.html",
    "client_app.mjs",
    "server_worker.mjs",
    "web_audio.mjs",
    "input_map.mjs",
]

SERVER_ENTRIES = [
    "ramshoot.ai/server@0/server/match_core_open",
    "ramshoot.ai/server@0/server/match_core_fill_bots",
    "ramshoot.ai/server@0/server/match_core_admit_local",
    "ramshoot.ai/server@0/server/match_core_ingest_plain",
    "ramshoot.ai/server@0/server/match_core_step_tick",
    "ramshoot.ai/server@0/server/match_core_step_fow",
    "ramshoot.ai/server@0/server/match_core_status",
]

CLIENT_ENTRIES = [
    "ramshoot.ai/client_render@0/client_render/browser_client_open",
    "ramshoot.ai/client_render@0/client_render/browser_client_step_session",
    "ramshoot.ai/client_render@0/client_render/browser_client_step_frame",
    "ramshoot.ai/client_render@0/client_render/browser_client_latch_view",
    "ramshoot.ai/client_render@0/client_render/browser_client_static_asset",
    "ramshoot.ai/client_render@0/client_render/browser_client_drain_uploads",
    "ramshoot.ai/client_render@0/client_render/browser_client_set_resources",
]


def resolve_gfx_web(explicit: Path | None) -> Path:
    candidates: list[Path] = []
    if explicit is not None:
        candidates.append(explicit)
    if env_gfx := os.environ.get("GFX_DIR"):
        candidates.append(Path(env_gfx))
    candidates.extend([
        Path("/tmp/ref-gfx"),
        Path("/tmp/hirsel-scout-6/gfx"),
        Path("/workspace/code/gfx"),
    ])
    for root in candidates:
        web = root / "web"
        if (web / "hgfx_webgpu.js").is_file() and (web / "hgfx_cmd.wasm").is_file():
            return web
    raise SystemExit(
        f"error: could not locate gfx@1.5.5 ({GFX_PIN}) web/hgfx_webgpu.js + web/hgfx_cmd.wasm; "
        "pass --gfx <checkout> or set GFX_DIR"
    )


def generate_stencil_atlas(dst: Path) -> None:
    spec = importlib.util.spec_from_file_location("ramshoot_build_assets", ROOT / "client_app" / "build_assets.py")
    if spec is None or spec.loader is None:
        raise SystemExit("error: failed to load client_app/build_assets.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    raw = mod.build_sdf_atlas_1024x256()
    if len(raw) != 1024 * 256:
        raise SystemExit(f"error: unexpected stencil atlas size {len(raw)}")
    dst.write_bytes(raw)


def run_hirsel_sdk(hirsel: Path, pkg: str, state: str, entries: list[str], out_dir: Path, env: dict[str, str]) -> None:
    if out_dir.exists():
        shutil.rmtree(out_dir)
    cmd = [
        str(hirsel),
        "sdk",
        "ts",
        pkg,
        "--locked",
        "--target",
        "wasm32",
        "--state",
        state,
    ]
    for e in entries:
        cmd += ["--entry", e]
    cmd += ["-o", str(out_dir)]
    subprocess.check_call(cmd, cwd=ROOT, env=env)


def verify_wasm_modules(out_dir: Path) -> None:
    node = shutil.which("node")
    if not node:
        return
    script = """
import { readFileSync } from 'node:fs';
for (const path of process.argv.slice(2)) {
  const bytes = readFileSync(path);
  const mod = new WebAssembly.Module(bytes);
  const imports = WebAssembly.Module.imports(mod);
  if (imports.length !== 0) throw new Error(`${path} has ${imports.length} host imports`);
  const sec = WebAssembly.Module.customSections(mod, 'hirsel.compute.v2');
  if (sec.length !== 1) throw new Error(`${path} missing hirsel.compute.v2 section`);
  const { descriptor } = JSON.parse(new TextDecoder().decode(sec[0]));
  console.log(`verified ${path}: ${bytes.length} B, 0 imports, ${descriptor.entries.length} entries, ${descriptor.memoryPages} pages, stack=${descriptor.stackBytes} B`);
}
"""
    subprocess.check_call([
        node,
        "--input-type=module",
        "-e",
        script,
        "--",
        str(out_dir / "server_sdk" / "compute.wasm"),
        str(out_dir / "client_sdk" / "compute.wasm"),
    ])


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", default=DEFAULT_OUT, type=Path, help="Output bundle directory (default: web_client/dist)")
    ap.add_argument("--hirsel", default=DEFAULT_HIRSEL, type=Path, help="Path to hirsel toolchain binary")
    ap.add_argument("--gfx", default=None, type=Path, help="Path to hirsel-lang/gfx checkout (web/hgfx_webgpu.js)")
    ap.add_argument("--compute-worker", default=DEFAULT_COMPUTE_WORKER, type=Path, help="Path to hirsel-sdk compute-worker/index.mjs")
    ap.add_argument("--skip-wasm", action="store_true", help="Reuse existing server_sdk/client_sdk Wasm outputs in --out")
    args = ap.parse_args()

    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    gfx_web = resolve_gfx_web(args.gfx)
    if not args.compute_worker.is_file():
        raise SystemExit(f"error: compute-worker not found at {args.compute_worker}")

    env = os.environ.copy()
    env.setdefault("HIRSEL_CACHE_DIR", str(DEFAULT_CACHE))

    if not args.skip_wasm:
        if not args.hirsel.is_file():
            raise SystemExit(f"error: hirsel binary not found at {args.hirsel}")
        run_hirsel_sdk(
            args.hirsel,
            "server",
            "ramshoot.ai/server@0/server/MatchCore",
            SERVER_ENTRIES,
            out / "server_sdk",
            env,
        )
        run_hirsel_sdk(
            args.hirsel,
            "client_render",
            "ramshoot.ai/client_render@0/client_render/BrowserClient",
            CLIENT_ENTRIES,
            out / "client_sdk",
            env,
        )

    # Copy validated WGSL shaders + manifest.
    shaders_src = WEB_CLIENT / "shaders" / "out"
    shaders_dst = out / "shaders"
    if shaders_dst.exists():
        shutil.rmtree(shaders_dst)
    shutil.copytree(shaders_src, shaders_dst)

    # Copy gfx WebGPU host + decoder wasm, compute-worker, and thin shell sources.
    shutil.copy2(gfx_web / "hgfx_webgpu.js", out / "hgfx_webgpu.js")
    shutil.copy2(gfx_web / "hgfx_cmd.wasm", out / "hgfx_cmd.wasm")
    shutil.copy2(args.compute_worker, out / "compute-worker.mjs")
    for name in SHELL_FILES:
        shutil.copy2(WEB_CLIENT / name, out / name)

    # Generate 1024x256 R8 SDF stencil atlas from the single desktop generator.
    generate_stencil_atlas(out / "stencil_atlas.bin")

    verify_wasm_modules(out)
    print(f"Built Ramshoot web_client bundle in {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
