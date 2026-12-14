"""Build the static landing page, icons, install.sh, and /play/ WebGPU client that deploy/deploy-site.sh ships to hirsel-ramshoot-site."""
import argparse
from pathlib import Path
import re
import shutil

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
BRAND = ROOT / "assets" / "brand"
DEFAULT_WEB_CLIENT = ROOT / "web_client" / "dist"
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
WEB_CLIENT_REQUIRED = [
    "index.html",
    "boot.mjs",
    "client_app.mjs",
    "server_worker.mjs",
    "compute-worker.mjs",
    "hgfx_webgpu.js",
    "hgfx_cmd.wasm",
    "stencil_atlas.bin",
    "shaders/manifest.json",
    "server_sdk/index.js",
    "server_sdk/compute.wasm",
    "client_sdk/index.js",
    "client_sdk/compute.wasm",
]
RELEASE_BASE = "https://github.com/hirsel-lang/ramshoot/releases/latest/download"
RELEASE_ASSETS = {"LINUX": "ramshoot-linux-x86_64.tar.gz", "MACOS": "ramshoot-macos-arm64.dmg",
                  "CHECKSUM": "SHA256SUMS.txt"}
INSTALLER = ROOT / "deploy" / "site" / "install.sh"


def assemble(site: Path, web_client: Path) -> None:
    missing = [rel for rel in WEB_CLIENT_REQUIRED if not (web_client / rel).is_file()]
    if missing:
        raise SystemExit(
            f"error: web_client bundle at {web_client} is missing {', '.join(missing)} "
            "(run `python3 web_client/build.py` first)"
        )
    mark = (BRAND / "mark-red.svg").read_text().strip().replace("<svg ", '<svg aria-hidden="true" ', 1)
    html = (HERE / "index.html").read_text().replace("@BRAND_MARK@", mark)
    for marker, asset in RELEASE_ASSETS.items():
        html = html.replace(f"@{marker}@", f"{RELEASE_BASE}/{asset}")
    if marker := re.search(r"@[A-Z_]+@", html):
        raise ValueError(f"index.html has an unknown marker {marker[0]}")
    (site / "icons").mkdir(parents=True)
    (site / "index.html").write_text(html)
    shutil.copyfile(HERE / "site.js", site / "site.js")
    shutil.copyfile(INSTALLER, site / "install.sh")
    for name, filename in BRAND_ASSETS:
        shutil.copyfile(BRAND / filename, site / "icons" / name)
    shutil.copyfile(BRAND / "favicon.ico", site / "favicon.ico")
    shutil.copytree(web_client, site / "play")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, default=ROOT / "target/site/srv")
    parser.add_argument("--web-client", type=Path, default=DEFAULT_WEB_CLIENT)
    args = parser.parse_args()
    if args.out.exists():
        shutil.rmtree(args.out)
    assemble(args.out, args.web_client)
