#!/usr/bin/env bash
# Build the static landing page, icons, and install.sh, then deploy to hirsel-ramshoot-site.
# Match machines keep running: the game server replays page paths to this app (server_app/status_http.hirsel).
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
site=target/site
python3 site/build.py --out "$site/srv"
install -m644 deploy/site/Caddyfile deploy/site/Dockerfile deploy/site/fly.toml "$site/"
cd "$site"
flyctl deploy --config fly.toml --regions ams --remote-only --ha=false --yes
