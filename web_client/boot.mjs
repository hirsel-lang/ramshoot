import { createRamshootBrowserApp } from './client_app.mjs';
import { inviteCode, quickPlayTarget } from './online_match.mjs';
import { describeWebGpuIssue, probeWebGpuSupport } from './webgpu_init.mjs';

const params = new URLSearchParams(location.search);
const canvas = document.getElementById('viewport');
const overlay = document.getElementById('overlay');
const webgpuNotice = document.getElementById('webgpu-notice');
const webgpuTitle = document.getElementById('webgpu-title');
const webgpuBody = document.getElementById('webgpu-body');
const webgpuHint = document.getElementById('webgpu-hint');
const webgpuRetryBtn = document.getElementById('webgpu-retry');
const quickBtn = document.getElementById('quick-btn');
const quickNote = document.getElementById('quick-note');
const refreshBtn = document.getElementById('refresh-btn');
const serverList = document.getElementById('server-list');
const listNote = document.getElementById('list-note');
const codeForm = document.getElementById('code-form');
const codeInput = document.getElementById('code-input');
const playBtn = document.getElementById('play-btn');
const inviteBtn = document.getElementById('invite-btn');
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

let webGpuIssue = null;
let checkingWebGpu = false;
let webGpuProbeEpoch = 0;

const app = createRamshootBrowserApp({
  canvas,
  onStatus(text, isErr = false) {
    setStatus(text, !!isErr);
  },
  onWebGpuUnavailable(err) {
    showWebGpuNotice(err);
  },
  onEnd: showMenu,
});

const opts = {
  bots: params.has('bots') ? Number(params.get('bots')) : 8,
  tickHz: params.has('hz') ? Number(params.get('hz')) : 60,
  samples: params.has('samples') ? Number(params.get('samples')) : 4,
  shadowPx: params.has('shadow') ? Number(params.get('shadow')) : 2048,
};

function setStatus(text, isErr = false) {
  statusEl.hidden = false;
  statusEl.textContent = text;
  statusEl.classList.toggle('err', isErr);
}

function showWebGpuNotice(err) {
  webGpuIssue = err;
  const info = describeWebGpuIssue(err);
  webgpuTitle.textContent = info.title;
  webgpuBody.textContent = info.body;
  webgpuHint.textContent = info.hint;
  webgpuNotice.hidden = false;
  statusEl.hidden = true;
  statusEl.classList.remove('err');
  setMenuEnabled(bootEpoch === menuEpoch);
}

function clearWebGpuNotice() {
  if (!webGpuIssue && webgpuNotice.hidden) return;
  webGpuIssue = null;
  webgpuNotice.hidden = true;
  if (statusEl.hidden) setStatus('Ready');
  setMenuEnabled(bootEpoch === menuEpoch);
}

async function checkWebGpu() {
  const epoch = ++webGpuProbeEpoch;
  checkingWebGpu = true;
  setMenuEnabled(bootEpoch === menuEpoch);
  const res = await probeWebGpuSupport();
  if (epoch !== webGpuProbeEpoch) return;
  checkingWebGpu = false;
  if (res.ok) {
    clearWebGpuNotice();
  } else {
    showWebGpuNotice(res.error);
  }
}

function setMenuEnabled(enabled) {
  const canPlay = enabled && !webGpuIssue;
  for (const control of overlay.querySelectorAll('.servers button, .servers input')) {
    if (control === refreshBtn) {
      control.disabled = !enabled;
    } else {
      control.disabled = !canPlay || control.dataset.closed === '1';
    }
  }
  webgpuRetryBtn.disabled = !enabled || checkingWebGpu;
}

function serverOpen(row) {
  return row.accepting || row.status === 'sleeping';
}

function serverRow(row) {
  const item = document.createElement('li');
  const text = document.createElement('div');
  const name = document.createElement('div');
  name.className = 'row-name';
  const badge = document.createElement('span');
  badge.className = row.room ? 'badge' : 'badge official';
  badge.textContent = row.room ? 'CUSTOM' : 'OFFICIAL';
  const title = document.createElement('span');
  title.textContent = row.name || row.room || 'Server';
  name.append(badge, title);
  const info = document.createElement('p');
  info.className = 'row-info';
  const map = typeof row.map === 'string' ? row.map : '';
  info.textContent = [`${row.players ?? 0}/${row.max_players ?? '?'} players`, map, row.region]
    .filter(Boolean).join(' · ');
  text.append(name, info);
  const join = document.createElement('button');
  join.type = 'button';
  join.className = 'secondary small';
  join.textContent = !serverOpen(row) ? 'FULL' : row.status === 'sleeping' ? 'WAKE' : 'JOIN';
  if (!serverOpen(row)) join.dataset.closed = '1';
  join.addEventListener('click', () => {
    boot('online', { target: { kind: 'listed', matchId: row.match_id } }).catch(() => {});
  });
  item.append(text, join);
  return item;
}

let listEpoch = 0;

async function refreshServers() {
  const epoch = ++listEpoch;
  listNote.hidden = false;
  listNote.textContent = 'Loading servers…';
  try {
    const response = await fetch('/api/v1/servers', { cache: 'no-store', redirect: 'error' });
    if (!response.ok) throw new Error(`HTTP ${response.status}`);
    const data = JSON.parse(await response.text(), (key, value, context) =>
      key === 'match_id' && typeof value === 'number' ? BigInt(context.source) : value,
    );
    if (epoch !== listEpoch) return;
    const servers = Array.isArray(data.servers) ? data.servers : [];
    serverList.replaceChildren(...servers.map(serverRow));
    listNote.hidden = servers.length > 0;
    listNote.textContent = 'No servers are listed.';
    const pick = quickPlayTarget(servers);
    quickNote.hidden = !pick;
    quickNote.textContent = pick ? `Joins ${pick.name || pick.room}` : '';
    setMenuEnabled(bootEpoch === menuEpoch);
  } catch {
    if (epoch !== listEpoch) return;
    serverList.replaceChildren();
    quickNote.hidden = true;
    listNote.textContent = 'Server list unavailable. Quick Play and codes still work when the lobby is up.';
  }
}

let menuEpoch = 0;

function showMenu() {
  menuEpoch = ++bootEpoch;
  setMenuEnabled(true);
  inviteBtn.hidden = true;
  leaveBtn.hidden = true;
  overlay.classList.remove('hidden');
  refreshServers();
  if (!webGpuIssue) checkWebGpu();
}

async function boot(mode = 'offline', options = {}) {
  const epoch = ++bootEpoch;
  setMenuEnabled(false);
  inviteBtn.hidden = true;
  leaveBtn.hidden = false;
  const admission = await app.start({ ...opts, ...options, mode });
  if (epoch === bootEpoch) {
    clearWebGpuNotice();
    overlay.classList.add('hidden');
    inviteBtn.hidden = !app.invite();
  }
  return admission;
}

function inviteLink(invite) {
  const url = new URL(location.pathname, location.origin);
  if (invite.room) url.searchParams.set('room', invite.room);
  else url.searchParams.set('squad', invite.squad);
  return url.href;
}

async function copyInvite() {
  const invite = app.invite();
  if (!invite) return;
  const link = inviteLink(invite);
  try {
    await navigator.clipboard.writeText(link);
    setStatus(`Invite link copied: ${link}`);
  } catch {
    setStatus(`Share this invite link: ${link}`);
  }
}

function joinByCode(event) {
  event.preventDefault();
  const code = inviteCode(codeInput.value);
  if (!code) {
    setStatus('Enter a server code: letters, digits, - or _.', true);
    codeInput.focus();
    return;
  }
  codeInput.value = '';
  boot('online', { target: { kind: 'room', code } }).catch(() => {});
}

async function leave() {
  bootEpoch++;
  await app.stop();
  showMenu();
  if (!webGpuIssue) setStatus('Ready');
}

webgpuRetryBtn.addEventListener('click', () => { checkWebGpu(); });
quickBtn.addEventListener('click', () => { boot('online', { target: { kind: 'quick' } }).catch(() => {}); });
refreshBtn.addEventListener('click', () => { refreshServers(); });
codeForm.addEventListener('submit', joinByCode);
playBtn.addEventListener('click', () => { boot().catch(() => {}); });
inviteBtn.addEventListener('click', () => { copyInvite(); });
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

// A shared `/play/?room=CODE` or `/play/?squad=CODE` link joins straight away; a room wins.
const linkRoom = params.has('room') ? inviteCode(params.get('room')) : null;
const linkSquad = params.has('squad') ? inviteCode(params.get('squad')) : null;
const linkTarget = linkRoom ? { kind: 'room', code: linkRoom } : linkSquad ? { kind: 'squad', code: linkSquad } : null;

if (params.get('autostart') === '1') {
  boot().catch((e) => pageErrors.push(String(e && e.stack || e)));
} else if (linkTarget) {
  boot('online', { target: linkTarget }).catch(() => {});
} else {
  if (params.has('room') || params.has('squad')) setStatus('This invite link has an invalid code.', true);
  showMenu();
}
