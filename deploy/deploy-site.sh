#!/usr/bin/env bash
# Build the static landing page, install.sh and /play/ WebGPU client, then deploy to hirsel-ramshoot-site.
# Match machines keep running: the game server replays page paths to this app (server_app/status_http.hirsel).
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
site=target/site
if [[ "${SKIP_WEB_CLIENT_BUILD:-0}" != "1" ]]; then
  python3 web_client/build.py
fi
python3 site/build.py --out "$site/srv"
install -m644 deploy/site/Caddyfile deploy/site/Dockerfile deploy/site/fly.toml "$site/"
cd "$site"
flyctl deploy --config fly.toml --regions ams --remote-only --ha=false --yes
