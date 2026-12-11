#!/usr/bin/env python3
"""Headless Chrome WebGPU offline-vs-bots E2E smoke test for Ramshoot web_client/dist/.

Uses Chrome for Testing at ~/.local/share/hirsel-browser/current/{chrome,chromedriver}
(never --no-sandbox — AppArmor profile hirsel-browser-chrome).
Verifies:
  1. MatchCore server Web Worker starts, spawns bots, advances ticks, and emits snapshots.
  2. BrowserClient ingests snapshots and renders real WebGPU frames through hgfx_webgpu.js.
  3. Canvas pixel readback is genuinely non-black and non-flat (multiple distinct RGB colors,
     opaque alpha, real sky/world/HUD variance).
  4. Synthetic movement (KeyW), look (pointer dx), and fire (mouse button 0) inputs advance
     player position, camera yaw, and weapon fire/ammo/audio state.
  5. Zero uncaught page errors, zero console errors, and zero WebGPU validation errors.
"""

from __future__ import annotations

import argparse
import http.server
import json
import math
import socket
import subprocess
import sys
import threading
import time
import urllib.request
from pathlib import Path

sys.dont_write_bytecode = True

DEFAULT_DIST = Path(__file__).resolve().with_name("dist")
DEFAULT_CHROME = Path.home() / ".local/share/hirsel-browser/current/chrome"
DEFAULT_DRIVER = Path.home() / ".local/share/hirsel-browser/current/chromedriver"

MIME_TYPES = {
    ".html": "text/html; charset=utf-8",
    ".js": "text/javascript; charset=utf-8",
    ".mjs": "text/javascript; charset=utf-8",
    ".json": "application/json; charset=utf-8",
    ".wasm": "application/wasm",
    ".wgsl": "text/plain; charset=utf-8",
    ".bin": "application/octet-stream",
    ".css": "text/css; charset=utf-8",
}


def free_port() -> int:
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def wd(base: str, method: str, path: str, body=None, timeout: int = 120):
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(
        base + path,
        data=data,
        method=method,
        headers={"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.load(r)["value"]


def run_smoke(
    dist_dir: Path,
    chrome: Path,
    driver: Path,
    bots: int,
    width: int,
    height: int,
    samples: int,
    shadow_px: int,
    mount_prefix: str = "/",
) -> dict:
    dist_root = dist_dir.resolve()
    prefix = "/" + mount_prefix.strip("/") + "/" if mount_prefix.strip("/") else "/"
    entry_index = dist_root / prefix.lstrip("/") / "index.html" if prefix != "/" else dist_root / "index.html"
    if not entry_index.is_file():
        raise SystemExit(f"error: missing {entry_index} (run web_client/build.py / site/build.py first)")
    if not chrome.is_file() or not driver.is_file():
        raise SystemExit(f"error: Chrome for Testing / chromedriver not found at {chrome} / {driver}")

    class Handler(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            raw_path = self.path.split("?", 1)[0]
            if raw_path.endswith("/"):
                rel = (raw_path + "index.html").lstrip("/")
            else:
                rel = raw_path.lstrip("/")
            p = (dist_root / rel).resolve()
            if not str(p).startswith(str(dist_root)) or not p.is_file():
                self.send_error(404)
                return
            data = p.read_bytes()
            ct = MIME_TYPES.get(p.suffix, "application/octet-stream")
            self.send_response(200)
            self.send_header("Content-Type", ct)
            self.send_header("Content-Length", str(len(data)))
            self.send_header("Cache-Control", "no-store")
            self.send_header("X-Content-Type-Options", "nosniff")
            self.send_header("Cross-Origin-Opener-Policy", "same-origin")
            self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
            self.send_header("Cross-Origin-Resource-Policy", "same-origin")
            if p.suffix == ".html":
                self.send_header(
                    "Content-Security-Policy",
                    "default-src 'none'; style-src 'unsafe-inline'; script-src 'self' 'wasm-unsafe-eval'; "
                    "worker-src 'self'; img-src 'self' data:; connect-src 'self'; "
                    "frame-ancestors 'none'; base-uri 'none'",
                )
            self.end_headers()
            self.wfile.write(data)

        def log_message(self, *args):
            pass

    hp = free_port()
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", hp), Handler)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    wp = free_port()
    proc = subprocess.Popen(
        [str(driver), f"--port={wp}"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    base = f"http://127.0.0.1:{wp}"
    sess = None
    try:
        for _ in range(100):
            try:
                wd(base, "GET", "/status", timeout=2)
                break
            except Exception:
                time.sleep(0.1)
        caps = {
            "capabilities": {
                "alwaysMatch": {
                    "browserName": "chrome",
                    "goog:chromeOptions": {
                        "binary": str(chrome),
                        "args": [
                            "--headless=new",
                            "--enable-unsafe-webgpu",
                            "--enable-unsafe-swiftshader",
                            "--use-vulkan=swiftshader",
                            "--enable-features=Vulkan",
                            "--use-angle=vulkan",
                            "--autoplay-policy=no-user-gesture-required",
                        ],
                    },
                    "goog:loggingPrefs": {"browser": "ALL"},
                }
            }
        }
        sess = wd(base, "POST", "/session", caps)["sessionId"]
        s = f"/session/{sess}"
        wd(base, "POST", s + "/timeouts", {"script": 120000})
        url = (
            f"http://127.0.0.1:{hp}{prefix}?autostart=1&bots={bots}&width={width}&height={height}"
            f"&samples={samples}&shadow={shadow_px}"
        )
        wd(base, "POST", s + "/url", {"url": url})

        for _ in range(200):
            if wd(base, "POST", s + "/execute/sync", {"script": "return !!window.__ramshootReady", "args": []}):
                break
            time.sleep(0.05)

        smoke_js = """
const done = arguments[arguments.length - 1];
(async () => {
  const sleep = (ms) => new Promise(r => setTimeout(r, ms));
  const api = window.__ramshoot;

  async function waitFor(pred, timeoutMs, label) {
    const end = performance.now() + timeoutMs;
    while (performance.now() < end) {
      const st = api.stats();
      if (st.errors.length || st.pageErrors.length) {
        throw new Error(`Runtime error while waiting for ${label}: ${JSON.stringify(st.errors.concat(st.pageErrors))}`);
      }
      if (pred(st)) return st;
      await sleep(50);
    }
    throw new Error(`Timeout waiting for ${label}: ${JSON.stringify(api.stats())}`);
  }

  // 1. Wait for live match boot, >= 4 rendered frames, and >= 3 ingested snapshots.
  const baseline = await waitFor(
    st => st.running && st.framesRendered >= 4 && st.snapshotsIngested >= 3 && st.lastCamera && st.lastHud,
    60000,
    'initial frames and snapshots',
  );

  // 2. Capture and analyze rendered WebGPU canvas pixels.
  const cap = await api.capturePixels();
  const data = cap.data;
  const totalPx = cap.width * cap.height;
  let nonBlack = 0;
  let opaqueCount = 0;
  let lumaSum = 0;
  let lumaSqSum = 0;
  let minLuma = 255;
  let maxLuma = 0;
  const buckets = new Set();
  for (let i = 0; i < data.length; i += 4) {
    const r = data[i], g = data[i + 1], b = data[i + 2], a = data[i + 3];
    if (a === 255) opaqueCount++;
    if (r > 8 || g > 8 || b > 8) nonBlack++;
    const y = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    lumaSum += y;
    lumaSqSum += y * y;
    if (y < minLuma) minLuma = y;
    if (y > maxLuma) maxLuma = y;
    buckets.add(((r >> 4) << 8) | ((g >> 4) << 4) | (b >> 4));
  }
  const meanLuma = lumaSum / totalPx;
  const lumaStd = Math.sqrt(Math.max(0, lumaSqSum / totalPx - meanLuma * meanLuma));
  const pixelStats = {
    width: cap.width,
    height: cap.height,
    nonBlackRatio: nonBlack / totalPx,
    opaqueRatio: opaqueCount / totalPx,
    distinctBuckets: buckets.size,
    minLuma: Number(minLuma.toFixed(1)),
    maxLuma: Number(maxLuma.toFixed(1)),
    meanLuma: Number(meanLuma.toFixed(1)),
    lumaStd: Number(lumaStd.toFixed(2)),
  };

  // 3. Send synthetic movement (W), look (dx), and fire (left mouse button) while locked.
  const beforeCam = structuredClone(baseline.lastCamera);
  const beforeHud = structuredClone(baseline.lastHud);
  const beforeFrames = baseline.framesRendered;
  const beforeInputs = baseline.inputsEmitted;
  const beforeAudio = baseline.audioEventsTotal;

  api.setLocked(true);
  // First step with locked=true so capture reset settles cleanly before pressing keys/buttons.
  await waitFor(st => st.framesRendered >= beforeFrames + 2, 20000, 'capture lock settle');

  api.injectKey('KeyW', true);
  api.injectLook(180, -25);
  api.injectButton(0, true);
  const afterHoldFrames = api.stats().framesRendered;
  await waitFor(st => st.framesRendered >= afterHoldFrames + 6, 30000, 'synthetic move+look+fire frames');
  api.injectButton(0, false);
  api.injectKey('KeyW', false);
  const afterReleaseFrames = api.stats().framesRendered;
  await waitFor(st => st.framesRendered >= afterReleaseFrames + 2, 20000, 'post-release frames');

  const finalStats = api.stats();
  const wStats = await api.workerStats();

  done({
    baseline: {
      framesRendered: baseline.framesRendered,
      snapshotsIngested: baseline.snapshotsIngested,
      camera: beforeCam,
      hud: beforeHud,
      inputsEmitted: beforeInputs,
      audioEventsTotal: beforeAudio,
    },
    final: finalStats,
    worker: wStats,
    pixels: pixelStats,
  });
})().catch(e => done({ error: String(e && e.stack || e) }));
"""
        res = wd(base, "POST", s + "/execute/async", {"script": smoke_js, "args": []}, timeout=120)
        try:
            logs = wd(base, "POST", s + "/se/log", {"type": "browser"}, timeout=15)
        except Exception:
            logs = []
        res["browserLogs"] = logs
    finally:
        if sess:
            try:
                wd(base, "DELETE", f"/session/{sess}", timeout=15)
            except Exception:
                pass
        proc.terminate()
        proc.wait(timeout=15)
        srv.shutdown()

    if "error" in res:
        raise SystemExit(f"FAIL: browser smoke threw: {res['error']}")
    return res


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dist", default=DEFAULT_DIST, type=Path, help="Built web_client/dist (or site/srv with --prefix /play/) directory")
    ap.add_argument("--prefix", default="/", help="URL mount prefix under --dist (default: /, e.g. /play/ for target/site/srv)")
    ap.add_argument("--chrome", default=DEFAULT_CHROME, type=Path, help="Chrome for Testing binary")
    ap.add_argument("--driver", default=DEFAULT_DRIVER, type=Path, help="Matching chromedriver binary")
    ap.add_argument("--bots", default=8, type=int, help="Number of offline bots")
    ap.add_argument("--width", default=640, type=int, help="Canvas width in pixels")
    ap.add_argument("--height", default=360, type=int, help="Canvas height in pixels")
    ap.add_argument("--samples", default=4, type=int, choices=[1, 4], help="MSAA sample count (default: 4)")
    ap.add_argument("--shadow", default=512, type=int, help="Sun shadow map size in px (default: 512 for SwiftShader speed)")
    args = ap.parse_args()

    res = run_smoke(args.dist, args.chrome, args.driver, args.bots, args.width, args.height, args.samples, args.shadow, args.prefix)
    failures: list[str] = []

    final = res["final"]
    base = res["baseline"]
    w = res["worker"] or {}
    wm = w.get("metrics") or {}
    ws = w.get("status") or {}
    px = res["pixels"]

    # Console/page/WebGPU validation errors must be zero.
    severe_logs = [entry for entry in res.get("browserLogs", []) if entry.get("level") == "SEVERE"]
    if severe_logs:
        failures.append(f"console SEVERE errors: {severe_logs}")
    if final.get("pageErrors"):
        failures.append(f"uncaught page errors: {final['pageErrors']}")
    if final.get("errors"):
        failures.append(f"app errors: {final['errors']}")
    if final.get("validationErrors"):
        failures.append(f"WebGPU validation errors: {final['validationErrors']}")

    # Server worker tick + snapshot progression.
    if wm.get("ticks", 0) < 10:
        failures.append(f"server worker ticks too low: {wm}")
    if wm.get("snapshotsSent", 0) < 3:
        failures.append(f"server worker snapshotsSent too low: {wm}")
    if ws.get("bots", 0) != args.bots or ws.get("humans", 0) != 1:
        failures.append(f"unexpected MatchCore status: {ws}")

    # Client snapshot ingestion + frame rendering.
    if final.get("framesRendered", 0) < 12:
        failures.append(f"framesRendered too low: {final.get('framesRendered')}")
    if final.get("snapshotsIngested", 0) < 3:
        failures.append(f"snapshotsIngested too low: {final.get('snapshotsIngested')}")
    if final.get("pageUploadsTotal", 0) <= 0:
        failures.append("no voxel chunk pages uploaded")
    if final.get("occUploadsTotal", 0) <= 0:
        failures.append("no occupancy chunks uploaded")

    # Pixel readback must be non-black & non-flat.
    if px["nonBlackRatio"] < 0.25:
        failures.append(f"canvas readback looks black: {px}")
    if px["opaqueRatio"] < 0.99:
        failures.append(f"canvas readback has transparent pixels: {px}")
    if px["distinctBuckets"] < 8 or px["lumaStd"] < 4.0:
        failures.append(f"canvas readback looks flat: {px}")

    # Synthetic input response (movement + look + fire).
    c0 = base["camera"]
    c1 = final["lastCamera"]
    h0 = base["hud"]
    h1 = final["lastHud"]
    pos_delta = math.hypot(c1["pos_m"]["x"] - c0["pos_m"]["x"], c1["pos_m"]["z"] - c0["pos_m"]["z"])
    yaw_delta = abs(c1["yaw_rad"] - c0["yaw_rad"])
    mag_delta = h0["mag"] - h1["mag"]
    audio_delta = final["audioEventsTotal"] - base["audioEventsTotal"]
    if yaw_delta < 0.05:
        failures.append(f"camera yaw did not respond to synthetic look: {c0['yaw_rad']} -> {c1['yaw_rad']}")
    if pos_delta < 0.15:
        failures.append(f"player position did not respond to KeyW movement: delta={pos_delta:.3f}m")
    if mag_delta <= 0:
        failures.append(f"fire input did not consume local magazine ammo ({h0['mag']}->{h1['mag']})")
    if final["inputsEmitted"] <= base["inputsEmitted"]:
        failures.append("client did not emit outbound input packets")

    if failures:
        for f in failures:
            sys.stderr.write(f"FAIL: {f}\n")
        return 1

    print(
        f"PASS browser offline-vs-bots smoke: "
        f"server_ticks={wm['ticks']} (avg={wm['avgTickMs']:.2f}ms max={wm['tickMaxMs']:.2f}ms bots={ws['bots']}) | "
        f"frames={final['framesRendered']} (avg={final['avgFrameMs']:.1f}ms) snaps={final['snapshotsIngested']} "
        f"uploads=(pages:{final['pageUploadsTotal']} occ:{final['occUploadsTotal']} roof:{final['roofUploadsTotal']}) | "
        f"pixels={px['width']}x{px['height']} nonBlack={px['nonBlackRatio']*100:.1f}% buckets={px['distinctBuckets']} "
        f"luma={px['meanLuma']}±{px['lumaStd']} | "
        f"input_resp=(move={pos_delta:.2f}m yaw={yaw_delta:.2f}rad mag={h0['mag']}->{h1['mag']} audio_ev={final['audioEventsTotal']}) | "
        f"errors=0"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
