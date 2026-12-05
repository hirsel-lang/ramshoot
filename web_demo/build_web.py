"""Build the static site (poster, browser demo, icons) with Hirsel, Binaryen 130 (WASM_OPT), and Node."""
import argparse
import os
import re
from pathlib import Path
import shutil
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
BRAND = ROOT / "assets" / "brand"
HIRSEL = os.environ.get("HIRSEL", "/workspace/code/ramshoot-toolchain/CURRENT/hirsel")
# Served name under /icons/ and its source under assets/brand.
BRAND_ASSETS = [
    ("favicon.svg", "favicon.svg"),
    ("favicon.ico", "favicon.ico"),
    ("apple-touch-icon.png", "apple-touch-icon.png"),
    ("site.webmanifest", "site.webmanifest"),
    ("android-chrome-192x192.png", "android-chrome-192x192.png"),
    ("android-chrome-512x512.png", "icon-512.png"),
    ("maskable-512x512.png", "maskable-512x512.png"),
    ("social-og-light.png", "social-og-light.png"),
]
RELEASE_BASE = "https://github.com/hirsel-lang/ramshoot/releases/latest/download"
RELEASE_ASSETS = {"LINUX": "ramshoot-linux-x86_64.tar.gz", "MACOS": "ramshoot-macos-arm64.tar.gz",
                  "CHECKSUM": "SHA256SUMS.txt"}

def build(demo):
    with tempfile.TemporaryDirectory(prefix="ramshoot-web-") as directory:
        stage = Path(directory)

        def compile_module(package, name):
            raw = stage / "unoptimized.wasm"
            output = stage / name
            subprocess.run([HIRSEL, "build", package, "--locked", "--target",
                            "wasm32-unknown-unknown", "-o", str(raw)], cwd=ROOT, check=True)
            # Restrict Binaryen to stable browser features. Keep the compute descriptor intact.
            optimizer = os.environ.get("WASM_OPT", "wasm-opt")
            features = ["--enable-multivalue", "--enable-bulk-memory", "--enable-sign-ext",
                        "--enable-simd", "--enable-nontrapping-float-to-int"]
            passes = ["-Oz", "--merge-similar-functions", "--outlining", "-Oz"]
            subprocess.run([optimizer, *features, *passes, str(raw), "-o", str(output)], check=True)
            if name == "ramshoot_demo.wasm":
                # Reloop the size-optimized module to fold the compiler's nested branches.
                subprocess.run([optimizer, *features, "--flatten", "--rereloop", *passes,
                                str(output), "-o", str(output)], check=True)
                # Fold repeated checked loads exposed by the relooped simulation.
                subprocess.run([optimizer, *features, "--flatten", "--rereloop", "--local-cse",
                                "--simplify-locals", *passes[1:], *passes[1:],
                                str(output), "-o", str(output)], check=True)
                # Finalization adds new loops. Repeat the size pass while it shrinks the module.
                subprocess.run([optimizer, *features, "--converge", "--flatten", "--rereloop",
                                "--local-cse", "--simplify-locals", *passes[1:],
                                str(output), "-o", str(output)], check=True)
            subprocess.run(["node", "-e", """
                const module = new WebAssembly.Module(require('node:fs').readFileSync(process.argv[1]));
                if (WebAssembly.Module.imports(module).length) throw Error('unexpected host imports');
                if (!WebAssembly.Module.customSections(module, 'hirsel.compute.v2').length)
                    throw Error('missing Hirsel compute descriptor');
            """, str(output)], check=True)
            if output.stat().st_size >= 2_200_000:
                raise ValueError(f"{name} ({output.stat().st_size} bytes) exceeds the 2.2 MB browser asset budget")

        compile_module("web_demo/rigs", "rigs.wasm")
        compile_module("web_demo", "ramshoot_demo.wasm")
        for name in ["ramshoot_demo.wasm", "rigs.wasm"]:
            shutil.copyfile(stage / name, demo / name)


def assemble(site):
    """Write the static site that deploy/deploy-site.sh ships to the hirsel-ramshoot-site app."""
    mark = (BRAND / "mark-red.svg").read_text().strip().replace("<svg ", '<svg aria-hidden="true" ', 1)
    html = (HERE / "poster.html").read_text().replace("@BRAND_MARK@", mark)
    for marker, asset in RELEASE_ASSETS.items():
        html = html.replace(f"@{marker}@", f"{RELEASE_BASE}/{asset}")
    if marker := re.search(r"@[A-Z_]+@", html):
        raise ValueError(f"poster.html has an unknown marker {marker[0]}")
    (site / "demo").mkdir(parents=True)
    (site / "icons").mkdir()
    (site / "index.html").write_text(html)
    (site / "demo/app.js").write_bytes(b"\n".join(
        (HERE / name).read_bytes() for name in ["shaders.js", "renderer.js", "arena.js", "app.js"]))
    (site / "demo/simulation.js").write_bytes(
        (HERE / "engine.js").read_bytes() + b"\n" + (HERE / "simulation.js").read_bytes())
    shutil.copyfile(HERE / "theme.ogg", site / "demo/theme.ogg")
    for name, filename in BRAND_ASSETS:
        shutil.copyfile(BRAND / filename, site / "icons" / name)
    shutil.copyfile(BRAND / "favicon.ico", site / "favicon.ico")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, default=ROOT / "target/site/srv")
    args = parser.parse_args()
    if args.out.exists():
        shutil.rmtree(args.out)
    assemble(args.out)
    build(args.out / "demo")
