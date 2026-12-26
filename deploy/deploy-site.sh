#!/usr/bin/env bash
# Build the static landing page, icons, install.sh, and the Hirsel site_server, then deploy to hirsel-ramshoot-site.
# Match machines keep running: the game server replays page paths to this app (server_app/status_http.hirsel).
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
HIRSEL=${HIRSEL:-hirsel}
PACKAGE_STORE=${PACKAGE_STORE:-.store}
site=target/site
"$HIRSEL" run site_build --locked --package-store "$PACKAGE_STORE" \
    --approve sha256:d1dbbdc3a170a81456dd8bb74c7c40a604c9ddc85e3c29362d66ec885d78e3c3 -- --out "$site/srv"
# Hirsel writes owner-only files; the image runs the server as nobody, so open the tree for reading.
chmod -R a+rX,go-w "$site/srv"
"$HIRSEL" build site_server --locked --package-store "$PACKAGE_STORE" --release --target x86_64-unknown-linux-gnu \
    --approve sha256:5e47f316d9329fa73db63bdd519b48928daf1e2a4c99a063b2cee298d2df09f6 -o "$site/ramshoot-site"
install -m644 deploy/site/Dockerfile deploy/site/fly.toml "$site/"
if [[ ${GITHUB_ACTIONS:-} == true ]]; then
    bash deploy/site/test-image.sh "$site"
fi
cd "$site"
flyctl deploy --config fly.toml --regions ams --remote-only --ha=false --yes
