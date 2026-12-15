"""Build the static landing page, icons, and install.sh that deploy/deploy-site.sh ships to hirsel-ramshoot-site."""
import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import urllib.request

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
BRAND = ROOT / "assets" / "brand"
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
RELEASE_ASSETS = {"LINUX": "ramshoot-linux-x86_64.tar.gz", "MACOS": "ramshoot-macos-arm64.dmg",
                  "CHECKSUM": "SHA256SUMS.txt"}
INSTALLER = ROOT / "deploy" / "site" / "install.sh"
RELEASES = "https://github.com/hirsel-lang/ramshoot/releases"
LATEST_API = "https://api.github.com/repos/hirsel-lang/ramshoot/releases/latest"


def latest_release() -> tuple[str, datetime] | None:
    """The newest published release, else the newest local v* tag, else None."""
    request = urllib.request.Request(LATEST_API, headers={"Accept": "application/vnd.github+json"})
    if token := os.environ.get("GITHUB_TOKEN"):
        request.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(request, timeout=10) as response:
            release = json.load(response)
        return release["tag_name"], datetime.fromisoformat(release["published_at"].replace("Z", "+00:00"))
    except (OSError, ValueError, KeyError):
        pass
    tags = subprocess.run(
        ["git", "for-each-ref", "--sort=-creatordate", "--count=1",
         "--format=%(refname:short) %(creatordate:iso-strict)", "refs/tags/v*"],
        cwd=ROOT, capture_output=True, text=True, check=False,
    ).stdout.split()
    return (tags[0], datetime.fromisoformat(tags[1])) if len(tags) == 2 else None


def release_markers() -> dict[str, str]:
    if not (release := latest_release()):
        return {"VERSION": "Latest release", "RELEASED": "", "RELEASED_TEXT": "", "RELEASE_URL": f"{RELEASES}/latest"}
    tag, when = release
    when = when.astimezone(timezone.utc)
    return {"VERSION": tag, "RELEASED": when.strftime("%Y-%m-%dT%H:%M:%SZ"),
            "RELEASED_TEXT": f"{when:%b} {when.day}, {when.year}", "RELEASE_URL": f"{RELEASES}/tag/{tag}"}


def assemble(site: Path) -> None:
    mark = (BRAND / "mark-red.svg").read_text().strip().replace("<svg ", '<svg aria-hidden="true" ', 1)
    html = (HERE / "index.html").read_text().replace("@BRAND_MARK@", mark)
    for marker, asset in RELEASE_ASSETS.items():
        html = html.replace(f"@{marker}@", f"{RELEASE_BASE}/{asset}")
    for marker, value in release_markers().items():
        html = html.replace(f"@{marker}@", value)
    if marker := re.search(r"@[A-Z_]+@", html):
        raise ValueError(f"index.html has an unknown marker {marker[0]}")
    (site / "icons").mkdir(parents=True)
    (site / "index.html").write_text(html)
    shutil.copyfile(HERE / "site.js", site / "site.js")
    shutil.copyfile(INSTALLER, site / "install.sh")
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
