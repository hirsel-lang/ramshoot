#!/usr/bin/env python3
"""Build the Ramshoot browser online and offline bundle into web_client/dist/.

Builds the two freestanding Wasm32 compute modules (`server` MatchCore and
`client_render` BrowserClient) with `hirsel sdk ts --locked --target wasm32`,
and bundles:
  - web_client/shaders/out/* (22 validated WGSL shaders + manifest.json)
  - gfx@1.5.6 (94d81465) web/hgfx_webgpu.js + web/hgfx_cmd.wasm
  - pinned hirsel-sdk compute-worker/index.mjs -> compute-worker.mjs
  - stencil_atlas.bin (1024x256 R8 SDF decal atlas from client_app/build_assets.py)
  - thin browser shell JS/HTML (index.html, boot.mjs, client_app.mjs,
    server_worker.mjs, web_audio.mjs, input_map.mjs)
"""

from __future__ import annotations

import argparse
import hashlib
import importlib.util
import os
import shutil
import subprocess
import sys
import urllib.request
from pathlib import Path

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
WEB_CLIENT = Path(__file__).resolve().parent
DEFAULT_OUT = WEB_CLIENT / "dist"
DEFAULT_CACHE = Path(os.environ.get("HIRSEL_CACHE_DIR", str(Path.home() / ".cache/hirsel/store")))
DEFAULT_DOWNLOAD_CACHE = Path(
    os.environ.get("XDG_CACHE_HOME", str(Path.home() / ".cache"))
) / "ramshoot" / "web_client"
LOCAL_TOOLCHAIN_HIRSEL = Path("/workspace/code/ramshoot-toolchain/CURRENT/hirsel")
LOCAL_COMPUTE_WORKER = Path("/workspace/code/hirsellang/crates/hirsel-sdk/compute-worker/index.mjs")

GFX_VERSION = "1.5.6"
GFX_PIN = "94d81465963170547d22922c33ca44614e765ad9"
GFX_RAW_BASE = f"https://raw.githubusercontent.com/hirsel-lang/gfx/{GFX_PIN}/web"
GFX_FILES = {
    "hgfx_webgpu.js": "997ebf24ef2422b6e12bb36b3821c9d7b2929692f7b3db6ecdc88ded991ff9bd",
    "hgfx_cmd.wasm": "ef53dcd38b7086689b4a6f54c321fe3bc7171d51a1b87510cf95f3252e7027b9",
}

HIRSEL_PIN = "19b2b163ce151f8ee016996a9c7e10975ac8b31d"
COMPUTE_WORKER_URL = (
    f"https://raw.githubusercontent.com/hirsel-lang/hirsel/{HIRSEL_PIN}/"
    "crates/hirsel-sdk/compute-worker/index.mjs"
)
COMPUTE_WORKER_SHA256 = "5fe5f8cf59725474b7d98dcbd4883c3d9382db23e4444afba03c3ed3571643cd"

SHELL_FILES = [
    "index.html",
    "boot.mjs",
    "client_app.mjs",
    "webgpu_init.mjs",
    "online_match.mjs",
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
    "ramshoot.ai/client_render@0/client_render/browser_client_open_online",
    "ramshoot.ai/client_render@0/client_render/browser_client_admit_online",
    "ramshoot.ai/client_render@0/client_render/browser_client_release_packets",
    "ramshoot.ai/client_render@0/client_render/browser_ticket_context",
    "ramshoot.ai/client_render@0/client_render/browser_challenge",
    "ramshoot.ai/client_render@0/client_render/browser_connect_request",
    "ramshoot.ai/client_render@0/client_render/browser_client_step_session",
    "ramshoot.ai/client_render@0/client_render/browser_client_step_frame",
    "ramshoot.ai/client_render@0/client_render/browser_client_latch_view",
    "ramshoot.ai/client_render@0/client_render/browser_client_static_assets",
    "ramshoot.ai/client_render@0/client_render/browser_client_set_resources",
]


def sha256_file(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def fetch_pinned(url: str, dst: Path, expected_sha256: str) -> Path:
    if dst.is_file() and sha256_file(dst) == expected_sha256:
        return dst
    dst.parent.mkdir(parents=True, exist_ok=True)
    req = urllib.request.Request(url, headers={"User-Agent": "ramshoot-web-client-build"})
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = resp.read()
    got = hashlib.sha256(data).hexdigest()
    if got != expected_sha256:
        raise SystemExit(
            f"error: sha256 mismatch for {url}: expected {expected_sha256}, got {got}"
        )
    tmp = dst.with_name(f".{dst.name}.tmp.{os.getpid()}")
    tmp.write_bytes(data)
    os.replace(tmp, dst)
    return dst


def resolve_hirsel(explicit: Path | None) -> Path:
    if explicit is not None:
        return explicit
    if env_hirsel := os.environ.get("HIRSEL"):
        return Path(env_hirsel)
    if which_hirsel := shutil.which("hirsel"):
        return Path(which_hirsel)
    return LOCAL_TOOLCHAIN_HIRSEL


def resolve_gfx_web(explicit: Path | None, download_cache: Path) -> Path:
    override = explicit
    if override is None and (env_gfx := os.environ.get("GFX_DIR")):
        override = Path(env_gfx)
    if override is not None:
        web = override / "web"
        missing = [name for name in GFX_FILES if not (web / name).is_file()]
        if missing:
            raise SystemExit(
                f"error: --gfx/GFX_DIR {override} missing web/{', web/'.join(missing)}"
            )
        return web

    cache_dir = download_cache / f"gfx-{GFX_PIN[:12]}"
    for name, expected_sha in GFX_FILES.items():
        fetch_pinned(f"{GFX_RAW_BASE}/{name}", cache_dir / name, expected_sha)
    return cache_dir


def resolve_compute_worker(explicit: Path | None, download_cache: Path) -> Path:
    override = explicit
    if override is None and (env_cw := os.environ.get("HIRSEL_COMPUTE_WORKER")):
        override = Path(env_cw)
    if override is not None:
        if not override.is_file():
            raise SystemExit(f"error: compute-worker not found at {override}")
        return override

    if LOCAL_COMPUTE_WORKER.is_file() and sha256_file(LOCAL_COMPUTE_WORKER) == COMPUTE_WORKER_SHA256:
        return LOCAL_COMPUTE_WORKER

    cache_path = download_cache / f"hirsel-{HIRSEL_PIN[:12]}" / "compute-worker.mjs"
    return fetch_pinned(COMPUTE_WORKER_URL, cache_path, COMPUTE_WORKER_SHA256)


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
for (const path of process.argv.slice(1)) {
  const bytes = readFileSync(path);
  const mod = new WebAssembly.Module(bytes);
  const imports = WebAssembly.Module.imports(mod);
  if (imports.length !== 0) throw new Error(`${path} has ${imports.length} host imports`);
  const sec = WebAssembly.Module.customSections(mod, 'hirsel.compute.v2');
  if (sec.length !== 1) throw new Error(`${path} missing hirsel.compute.v2 section`);
  const { descriptor } = JSON.parse(new TextDecoder().decode(sec[0]));
  if (path.endsWith('/client_sdk/compute.wasm')) {
    const opens = descriptor.entries.filter(entry => entry.role === 'open');
    const online = opens.find(entry => entry.definition.endsWith('/browser_client_open_online'));
    const offline = opens.find(entry => entry.definition.endsWith('/browser_client_open'));
    if (!online?.packetGrants || !offline || offline.packetGrants || !descriptor.privateMemory) {
      throw new Error(`${path} missing the reserved online or ordinary offline open`);
    }
  }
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
    ap.add_argument("--hirsel", default=None, type=Path, help="Path to hirsel toolchain binary (default: $HIRSEL, PATH, or local toolchain)")
    ap.add_argument("--gfx", default=None, type=Path, help=f"Optional local hirsel-lang/gfx checkout (default: fetch pinned gfx@{GFX_VERSION} {GFX_PIN[:8]})")
    ap.add_argument("--compute-worker", default=None, type=Path, help=f"Optional local hirsel-sdk compute-worker/index.mjs (default: fetch pinned {HIRSEL_PIN[:8]})")
    ap.add_argument("--download-cache", default=DEFAULT_DOWNLOAD_CACHE, type=Path, help="Cache directory for pinned gfx/compute-worker fetches")
    ap.add_argument("--skip-wasm", action="store_true", help="Reuse existing server_sdk/client_sdk Wasm outputs in --out")
    args = ap.parse_args()

    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    gfx_web = resolve_gfx_web(args.gfx, args.download_cache)
    compute_worker = resolve_compute_worker(args.compute_worker, args.download_cache)

    env = os.environ.copy()
    env.setdefault("HIRSEL_CACHE_DIR", str(DEFAULT_CACHE))

    if not args.skip_wasm:
        hirsel = resolve_hirsel(args.hirsel)
        if not hirsel.is_file():
            raise SystemExit(f"error: hirsel binary not found at {hirsel}")
        run_hirsel_sdk(
            hirsel,
            "server",
            "ramshoot.ai/server@0/server/MatchCore",
            SERVER_ENTRIES,
            out / "server_sdk",
            env,
        )
        run_hirsel_sdk(
            hirsel,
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
    shutil.copy2(compute_worker, out / "compute-worker.mjs")
    for name in SHELL_FILES:
        shutil.copy2(WEB_CLIENT / name, out / name)

    # Generate 1024x256 R8 SDF stencil atlas from the single desktop generator.
    generate_stencil_atlas(out / "stencil_atlas.bin")

    verify_wasm_modules(out)
    print(f"Built Ramshoot web_client bundle (gfx@{GFX_VERSION} {GFX_PIN[:8]}) in {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
