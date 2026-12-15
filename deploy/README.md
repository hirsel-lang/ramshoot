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
(`deploy/site`). `site_build` assembles the page, icons and `install.sh` into
`target/site/srv`, and `site_server` serves that tree from a `scratch` image: it
reads the tree once at startup and answers only exact paths from it, sends the
page with `no-store` and its Content-Security-Policy, answers everything else
with `must-revalidate` and an ETag, gzips text when the client accepts it, and
redirects `/play` and everything below it to `/`. The game server answers every
GET it does not route itself with `fly-replay: app=hirsel-ramshoot-site`, and Fly
Proxy replays the request to the site app, so the site shares the
`ramshoot.hirsel.ai` origin with the lobby and `/status.json`, and a site deploy
never restarts a match. The page points players to the desktop downloads in the
latest GitHub release.
`.github/workflows/site.yml` runs `deploy/deploy-site.sh` on each push to `main`
that touches `site/`, the brand assets, the two site packages or the site deploy
files, using the `FLY_SITE_API_TOKEN` deploy token scoped to the site app, then
checks that `ramshoot.hirsel.ai` serves the new `index.html` and `/install.sh`.

`deploy/site/install.sh` is the install and update command
(`curl -fsSL https://ramshoot.hirsel.ai/install.sh | sh`). It resolves the latest
tag from the `/releases/latest` redirect, which is not a rate-limited API call,
checks the tarball against the release's `SHA256SUMS.txt`, and compares the tag
with the `VERSION` file inside the installed bundle to skip a current install.

## Releases

1. Run **Build Ramshoot playtest artifact** at the release commit with
   `version` set to the tag and `build_macos` on, then confirm the run built that
   commit and wait for it:

   ```sh
   gh workflow run build-client-artifact.yml --ref main -f version=v0.5.8-alpha -f build_macos=true
   gh run list --workflow build-client-artifact.yml --limit 1 --json databaseId,headSha
   gh run watch <run-id> --exit-status
   ```

   Twelve Linux qualify shards run every workspace law fresh in release mode
   (`--locked --rerun`, no cached verdicts, the loopback soak required), and the
   Linux and macOS builds run beside them on the same commit and toolchain. The
   run takes as long as its slowest shard, since the builds (measured at 5 to 10
   minutes) no longer wait for qualification. That is an estimated 30 minutes,
   projected from earlier runs' job timings rather than measured on a run with
   this layout, and shard compile times vary between runs. The shards and builds
   share one fail-fast matrix, so the first failed job cancels every running and
   queued job and the run fails within minutes. Within a shard each member's
   laws run with `--fail-fast`: after the first failed law no further law of that
   member starts, and the log names each one left unstarted as `NOT RUN`. If a shard gets HTTP 429 from
   `pkg.hirsel.ai` while listing its laws, before any law has run, it lists once
   more after a short pause (or after the registry's own delay, when that is at
   most 60 seconds). Nothing else is retried. The bundles upload before
   the shards finish, so a run's artifacts are qualified only once the whole run
   has succeeded. The `version` input fills each bundle's `VERSION` file and the
   app's `CFBundleShortVersionString`; the macOS job also builds the
   drag-to-Applications `ramshoot-macos-arm64.dmg`.
2. Publish that run: `deploy/publish-release.sh v0.5.8-alpha <run-id> [notes.md]`.
   It requires a successful run whose bundles carry that tag, and one successful
   job for each qualify shard in the workflow at the built commit plus both
   builds, so it refuses a run whose shards were skipped or missing. It refuses a
   tag that points elsewhere, writes `SHA256SUMS.txt` over both tarballs and the
   disk image, and creates the release as latest.

`bash deploy/test-release-helpers.sh` checks the qualify matrix guard, the
publish gate, the fail-fast job matrix with and without macOS, the law run's
release flags and unstarted-law report, the listing retry and the signed compile
cache's trust and key handling, against stub `gh`, `git` and `hirsel` commands,
without reaching GitHub or the registry.

### Signed compile cache

Qualify rows marked `cache: true` (now `fleet-control` and `server-app`, the
slowest members whose laws need no foreign grant) share release compile products
through a Hirsel file depot kept in the Actions cache. `deploy/release-cache.sh`
runs each stage. Every row restores the newest entry for its row, toolchain,
lock and builder key. Hirsel then uses only entries signed by the one builder
key the repository names. It trusts no tester or checker, so every law still
runs fresh. A main `workflow_dispatch` row also runs a signed link-only build
before qualification, exports the products (at most 1 GiB) and saves them under
a new key. Signing happens only in that step, and the qualification step never
sees the key. Each cache row's job summary reports the restored entry, the
entries received from the builder, the export size and the step times. Compare
those with earlier runs before marking more rows.

It is off until the repository is configured:

- Repository variable `RAMSHOOT_CACHE_PUBLIC_KEY`: the builder's Ed25519 public
  key as 64 lowercase hex digits. Rows read the cache only while it is set.
  Unset it to turn the cache off.
- Environment `ramshoot-cache-main`, limited to the `main` branch with no
  required reviewers, holding the secret `RAMSHOOT_CACHE_SIGNING_KEY_B64`: the
  matching private key as base64 PKCS#8 DER. Only main's cache rows enter it.
  Keep this key out of repository and organization secrets, and never use a
  developer's `store.key`.

To make or rotate a key pair, keep the private key off shared disks:

```bash
openssl genpkey -algorithm ed25519 -outform DER -out builder.pk8
openssl pkey -inform DER -in builder.pk8 -pubout -outform DER | tail -c 32 | xxd -p -c 64
base64 -w0 builder.pk8   # paste into the environment secret, then delete builder.pk8
```

A new key changes every cache key, so the next main dispatch starts cold. A
missing, malformed or mismatched setting only produces a warning and a cold
compile; it never fails qualification. A restored entry with unexpected files,
an untrusted signer or more than 1 GiB is discarded. Hirsel rejects any product
whose signature or digest does not check. To drop a bad entry, delete it under
Actions → Caches (keys start `ramshoot-hpack-1-`).
