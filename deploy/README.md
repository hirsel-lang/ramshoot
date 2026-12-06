# Ramshoot on Fly.io

Run `./deploy/deploy.sh` from the checkout to build the locked Linux release,
deploy one match Machine in Amsterdam (`ams`), and upsert the DNS-only Cloudflare
records. The script uses the pinned Ramshoot toolchain, an authenticated Fly
CLI in the `personal` organization, and `~/.config/hirsel/cloudflare.env`.
The Fly entrypoint requests 212,992-byte UDP socket buffers, the read and
write limit on this Machine's kernel.

The client or lobby must call `GET https://ramshoot.hirsel.ai/status.json` before
connecting to `ramshoot.hirsel.ai:27015` over UDP. Fly Proxy can wake a stopped
Machine on HTTPS, and raw UDP cannot wake it. The status response gives the
public endpoint and the live human and bot counts.

The server exits successfully after 600 seconds of inactivity once no human
is connected. If a client
vanishes without disconnecting, the server releases its slot after 30 seconds
without authenticated UDP. Fly restarts the Machine on failure. Its periodic
`/readyz` check, health, status and site replays leave the idle timer alone.
A stopped Machine still retains
its dedicated IPv4 allocation.

## Site

The landing page and icons are a separate Fly app, `hirsel-ramshoot-site`
(Caddy, `deploy/site`). The game server answers every GET it does not route itself
with `fly-replay: app=hirsel-ramshoot-site`, and Fly Proxy replays the request to
the site app, so the site shares the `ramshoot.hirsel.ai` origin with the lobby
and `/status.json`, and a site deploy never restarts a match. The page points
players to the desktop downloads in the latest GitHub release.
`.github/workflows/site.yml` runs `deploy/deploy-site.sh` on each push to `main`
that touches `site/`, the brand assets or the site deploy files, using the
`FLY_SITE_API_TOKEN` deploy token scoped to the site app, then checks that
`ramshoot.hirsel.ai` serves the new `index.html`.
