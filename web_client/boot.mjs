import { createRamshootBrowserApp } from './client_app.mjs';

const params = new URLSearchParams(location.search);
const canvas = document.getElementById('viewport');
const overlay = document.getElementById('overlay');
const playBtn = document.getElementById('play-btn');
const onlineBtn = document.getElementById('online-btn');
const leaveBtn = document.getElementById('leave-btn');
const statusEl = document.getElementById('status');

const explicitW = Number(params.get('width'));
const explicitH = Number(params.get('height'));
if (explicitW > 0 && explicitH > 0) {
  canvas.style.width = `${explicitW}px`;
  canvas.style.height = `${explicitH}px`;
  canvas.width = explicitW;
  canvas.height = explicitH;
} else {
  const dpr = Math.min(window.devicePixelRatio || 1, 2);
  canvas.width = Math.max(1, Math.round(window.innerWidth * dpr));
  canvas.height = Math.max(1, Math.round(window.innerHeight * dpr));
}

const pageErrors = [];
let bootEpoch = 0;
window.addEventListener('error', (e) => pageErrors.push(String(e.message || e.error || e)));
window.addEventListener('unhandledrejection', (e) => pageErrors.push(String(e.reason?.stack || e.reason || e)));

const app = createRamshootBrowserApp({
  canvas,
  onStatus(text, isErr = false) {
    statusEl.textContent = text;
    statusEl.classList.toggle('err', !!isErr);
  },
  onEnd: showMenu,
});

const opts = {
  bots: params.has('bots') ? Number(params.get('bots')) : 8,
  tickHz: params.has('hz') ? Number(params.get('hz')) : 60,
  samples: params.has('samples') ? Number(params.get('samples')) : 4,
  shadowPx: params.has('shadow') ? Number(params.get('shadow')) : 2048,
};

function showMenu() {
  bootEpoch++;
  playBtn.disabled = false;
  onlineBtn.disabled = false;
  leaveBtn.hidden = true;
  overlay.classList.remove('hidden');
}

async function boot(mode = 'offline', options = {}) {
  const epoch = ++bootEpoch;
  playBtn.disabled = true;
  onlineBtn.disabled = true;
  leaveBtn.hidden = false;
  const admission = await app.start({ ...opts, ...options, mode });
  if (epoch === bootEpoch) overlay.classList.add('hidden');
  return admission;
}

async function leave() {
  bootEpoch++;
  await app.stop();
  showMenu();
  statusEl.textContent = 'Ready';
  statusEl.classList.remove('err');
}

playBtn.addEventListener('click', () => { boot().catch(() => {}); });
onlineBtn.addEventListener('click', () => { boot('online').catch(() => {}); });
leaveBtn.addEventListener('click', () => { leave().catch(() => {}); });
window.addEventListener('pagehide', () => { app.stop().catch(() => {}); });

window.__ramshoot = {
  app,
  boot,
  pageErrors,
  stats: () => ({ ...app.stats(), pageErrors: [...pageErrors] }),
  workerStats: () => app.workerStats(),
  capturePixels: () => app.capturePixels(),
  setLocked: (v) => app.setLocked(v),
  injectKey: (k, d) => app.injectKey(k, d),
  injectButton: (b, d) => app.injectButton(b, d),
  injectLook: (dx, dy) => app.injectLook(dx, dy),
  stop: leave,
};
window.__ramshootReady = true;

if (params.get('autostart') === '1') {
  boot().catch((e) => pageErrors.push(String(e && e.stack || e)));
}
