const $ = (id) => document.getElementById(id);
const calm = matchMedia('(prefers-reduced-motion: reduce)');

// Live server: one poll drives the hero pill and the Conquest ticket bar.
{
  const pill = $('live'),
    text = $('live-text');
  let timer, inflight;
  const poll = async () => {
    clearTimeout(timer);
    inflight?.abort();
    if (document.hidden) return;
    const controller = new AbortController();
    inflight = controller;
    const timeout = setTimeout(() => controller.abort(), 8000);
    try {
      const response = await fetch('/status.json', { cache: 'no-store', signal: controller.signal });
      if (!response.ok) throw Error(response.status);
      const s = await response.json();
      pill.dataset.state = s.accepting ? 'live' : 'full';
      text.textContent = [
        s.accepting ? 'Live' : 'Match full',
        s.map,
        s.humans + (s.humans === 1 ? ' human' : ' humans') + ' + ' + s.bots + ' bots',
      ].join(' · ');
      const a = s.tickets_a,
        b = s.tickets_b;
      $('team-a').textContent = 'A ' + a;
      $('team-b').textContent = b + ' B';
      $('balance').style.transform = `scaleX(${a + b > 0 ? a / (a + b) : 0.5})`;
    } catch {
      if (inflight === controller) {
        pill.dataset.state = 'waking';
        text.textContent = 'Waking the server';
      }
    } finally {
      clearTimeout(timeout);
      if (inflight === controller && !document.hidden) timer = setTimeout(poll, 8000);
    }
  };
  document.addEventListener('visibilitychange', poll);
  poll();
}

// Keep the build stamp when GitHub is unavailable or hasn't published a newer release.
{
  const time = $('released'), stamp = Date.parse(time.dateTime) || 0;
  const showAge = (released) => {
    const days = Math.round((Date.now() - released) / 864e5),
      rtf = new Intl.RelativeTimeFormat('en', { numeric: 'auto' });
    $('age').textContent =
      days < 60 ? rtf.format(-days, 'day') : rtf.format(-Math.round(days / 30), 'month');
  };
  if (stamp) showAge(stamp);
  fetch('https://api.github.com/repos/hirsel-lang/ramshoot/releases/latest')
    .then((response) => response.ok && response.json())
    .then(({ tag_name: tag, published_at: date }) => {
      if (!tag || !(Date.parse(date) > stamp)) return;
      const link = time.closest('a');
      link.href = 'https://github.com/hirsel-lang/ramshoot/releases/tag/' + encodeURIComponent(tag);
      link.querySelector('b').textContent = tag;
      time.dateTime = date;
      time.textContent = new Date(date).toLocaleDateString('en-US', { dateStyle: 'medium', timeZone: 'UTC' });
      showAge(Date.parse(date));
    })
    .catch(() => {});
}

// Install: one command for both systems; the tabs pick the direct download.
const install = $('install');
const isMac = (() => {
  const ua = navigator.userAgentData?.platform || navigator.platform || navigator.userAgent;
  if (/android|iphone|ipad/i.test(navigator.userAgent)) return null;
  if (/mac/i.test(ua) && navigator.maxTouchPoints < 2) return true;
  return /linux|x11/i.test(ua) ? false : null;
})();
{
  const tabs = [...install.querySelectorAll('[role=tab]')];
  const pick = (os, focus) => {
    install.dataset.os = os;
    for (const tab of tabs) {
      const on = tab.dataset.os === os;
      tab.setAttribute('aria-selected', on);
      tab.tabIndex = on ? 0 : -1;
      if (on && focus) tab.focus();
    }
    $('dl').setAttribute('aria-labelledby', 'tab-' + os);
  };
  for (const tab of tabs) tab.addEventListener('click', () => pick(tab.dataset.os));
  install.querySelector('.tabs').addEventListener('keydown', (e) => {
    if (e.key !== 'ArrowLeft' && e.key !== 'ArrowRight') return;
    e.preventDefault();
    pick(install.dataset.os === 'macos' ? 'linux' : 'macos', true);
  });
  if (isMac !== null) {
    const os = isMac ? 'macos' : 'linux';
    const ink = install.querySelector('.ink');
    ink.style.transition = 'none';
    pick(os);
    ink.offsetWidth;
    ink.style.transition = '';
    $('detected').textContent = (isMac ? 'macOS' : 'Linux') + ' detected';
  }
}

// Copy with a checkmark and a burst of voxel chips; select the text where the clipboard is closed.
{
  const button = $('copy'),
    label = $('copy-label'),
    command = $('command'),
    chips = ['#c83e2b', '#2c5aa0', '#e3a82b', '#e6ddd0'];
  let reset;
  button.addEventListener('click', async () => {
    clearTimeout(reset);
    delete button.dataset.done;
    try {
      await navigator.clipboard.writeText(command.textContent);
      button.offsetWidth;
      button.dataset.done = '';
      label.textContent = 'Copied';
      if (!calm.matches)
        for (let i = 0; i < 9; i++) {
          const bit = document.createElement('i'),
            angle = Math.PI * (0.85 + Math.random() * 1.3),
            reach = 26 + Math.random() * 30;
          bit.className = 'bit';
          bit.style.background = chips[i % chips.length];
          bit.style.setProperty('--dx', Math.cos(angle) * reach + 'px');
          bit.style.setProperty('--dy', Math.sin(angle) * reach + 'px');
          bit.style.setProperty('--r', (Math.random() * 360 - 180).toFixed(0) + 'deg');
          bit.addEventListener('animationend', () => bit.remove());
          button.append(bit);
        }
    } catch {
      const range = document.createRange();
      range.selectNodeContents(command);
      getSelection().removeAllRanges();
      getSelection().addRange(range);
      label.textContent = isMac ? 'Press ⌘C' : 'Press Ctrl+C';
    }
    reset = setTimeout(() => {
      label.textContent = 'Copy';
      delete button.dataset.done;
    }, 2200);
  });
}

// Reveal the feature sheet as it scrolls in; anything already on screen stays put.
if (!calm.matches && 'IntersectionObserver' in window) {
  const io = new IntersectionObserver(
    (entries) => {
      for (const entry of entries)
        if (entry.isIntersecting) {
          entry.target.classList.replace('pending', 'shown');
          io.unobserve(entry.target);
        }
    },
    { rootMargin: '0px 0px -8% 0px' },
  );
  document.querySelectorAll('.field h2, .facts li').forEach((node, i) => {
    if (node.getBoundingClientRect().top < innerHeight) return;
    node.classList.add('pending');
    node.style.setProperty('--i', i % 3);
    io.observe(node);
  });
}

// Hall A3: a Swiss Works facade of 0.5 m voxels. Load climbs from the ground: concrete bridges one
// voxel sideways, steel beams four; glass and doors only hang on what is held. Cut the load path and
// whatever it carried falls.
{
  // prettier-ignore
  const MAP = [
    'cccc..gc..gc..gc..gc',
    'cccc.gcc.gcc.gcc.gcc',
    'ccccrrrrrrrrrrrrrrrr',
    'ccccccgggccgggccgggc',
    'ccccccgggccgggccgggc',
    'cccccccccccccccccccc',
    'cccccccccccccccccccc',
    'ccccbbbbbbbbbbbbbbbb',
    'cggccgggccddddccgggc',
    'cggccgggccddddccgggc',
    'cggccgggccddddccgggc',
    'ccccccccccddddcccccc',
    'ccccccccccddddcccccc',
    'ooooooocccddddcccooo',
  ];
  const KIND = {
    c: { front: '#e6ddd0', top: '#f3eee6', side: '#c2b6a2', span: 1 },
    r: { front: '#c83e2b', top: '#de6b55', side: '#8f2a1d', span: 4 },
    b: { front: '#2c5aa0', top: '#5f86c2', side: '#1d3d70', span: 4 },
    g: { front: '#a9bdd3', top: '#cfdbe8', side: '#7b93ae', hangs: true },
    d: { front: '#2f6f5e', top: '#4f8c79', side: '#1f4c40', hangs: true },
    o: { front: '#e3a82b', top: '#f0c767', side: '#b07d17', span: 1 },
  };
  const W = MAP[0].length,
    H = MAP.length,
    at = (x, y) => y * W + x,
    plan = new Array(W * H).fill(null);
  for (let y = 0; y < H; y++)
    for (let x = 0; x < W; x++) {
      const k = MAP[H - 1 - y][x];
      if (k !== '.') plan[at(x, y)] = k;
    }
  const TOTAL = plan.filter(Boolean).length;
  const canvas = $('yard'),
    ctx = canvas.getContext('2d'),
    say = $('say'),
    down = $('down'),
    rebuild = $('rebuild'),
    stamp = $('stamp'),
    paint = document.createElement('canvas'),
    pen = paint.getContext('2d');
  $('total').textContent = TOTAL;
  let grid = plan.slice(),
    bodies = [],
    bits = [],
    hover = -1,
    built = 0,
    collapses = 0,
    told = 0,
    shake = 0,
    frame = 0,
    last = 0;
  // Device-pixel layout: an integer voxel edge C, the front-plane origin, and the depth offset.
  let dpr = 1,
    C = 10,
    ox = 0,
    gy = 0,
    DX = 0,
    DY = 0;

  const hash = (x, y) => {
    let h = (x * 374761393 + y * 668265263) ^ 0x5bd1e995;
    h = Math.imul(h ^ (h >>> 13), 1274126177);
    return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
  };

  function layout() {
    const r = canvas.getBoundingClientRect();
    if (!r.width) return false;
    dpr = Math.min(devicePixelRatio || 1, 2);
    canvas.width = Math.round(r.width * dpr);
    canvas.height = Math.round(r.height * dpr);
    const left = 44 * dpr,
      right = 10 * dpr,
      top = 16 * dpr,
      bottom = 34 * dpr;
    C = Math.floor(
      Math.min((canvas.width - left - right) / (W + 0.42), (canvas.height - top - bottom) / (H + 0.3)),
    );
    DX = Math.round(C * 0.42);
    DY = -Math.round(C * 0.3);
    ox = Math.round(left + (canvas.width - left - right - (W * C + DX)) / 2);
    gy = canvas.height - bottom;
    paintFronts();
    return true;
  }

  // Bake every voxel's front face, stencils included, so a breach takes its share of the paint.
  function paintFronts() {
    paint.width = W * C;
    paint.height = H * C;
    const line = Math.max(1, Math.round(C / 14));
    for (let y = 0; y < H; y++)
      for (let x = 0; x < W; x++) {
        const k = plan[at(x, y)];
        if (!k) continue;
        const px = x * C,
          py = (H - 1 - y) * C,
          n = hash(x, y);
        pen.fillStyle = KIND[k].front;
        pen.fillRect(px, py, C, C);
        pen.fillStyle = n < 0.5 ? `rgba(0,0,0,${n * 0.08})` : `rgba(255,255,255,${(n - 0.5) * 0.3})`;
        pen.fillRect(px, py, C, C);
        pen.save();
        pen.beginPath();
        pen.rect(px, py, C, C);
        pen.clip();
        if (k === 'r') {
          pen.strokeStyle = '#8f2a1d';
          pen.lineWidth = line * 1.6;
          pen.beginPath();
          pen.moveTo(px, x % 2 ? py : py + C);
          pen.lineTo(px + C, x % 2 ? py + C : py);
          pen.stroke();
          pen.fillStyle = '#f1b7a8';
          for (const [u, v] of [[0.18, 0.16], [0.82, 0.16], [0.18, 0.84], [0.82, 0.84]]) {
            pen.beginPath();
            pen.arc(px + u * C, py + v * C, line * 0.9, 0, 7);
            pen.fill();
          }
        } else if (k === 'b') {
          pen.fillStyle = '#e6ddd0';
          pen.fillRect(px, py + C * 0.22, C, line);
          if (x % 2 === 0) pen.fillRect(px + C * 0.1, py + C * 0.22, line, C * 0.42);
          if (x % 4 === 1) {
            pen.strokeStyle = '#e3a82b';
            pen.lineWidth = line * 1.8;
            pen.beginPath();
            pen.moveTo(px + C * 0.38, py + C * 0.5);
            pen.lineTo(px + C * 0.62, py + C * 0.72);
            pen.lineTo(px + C * 0.38, py + C * 0.94);
            pen.stroke();
          }
        } else if (k === 'g') {
          pen.fillStyle = 'rgba(255,255,255,0.45)';
          pen.beginPath();
          pen.moveTo(px + C * 0.15, py + C);
          pen.lineTo(px + C * 0.45, py + C);
          pen.lineTo(px + C * 0.95, py);
          pen.lineTo(px + C * 0.65, py);
          pen.fill();
          pen.fillStyle = '#55657a';
          pen.fillRect(px, py + C / 2 - line / 2, C, line);
        } else if (k === 'd') {
          pen.fillStyle = 'rgba(0,0,0,0.22)';
          for (let i = 1; i < 4; i++) pen.fillRect(px + (i * C) / 4, py, line, C);
        } else if (k === 'o') {
          pen.fillStyle = '#191c20';
          for (let i = -1; i < 3; i++) {
            pen.beginPath();
            pen.moveTo(px + i * C * 0.5, py + C);
            pen.lineTo(px + i * C * 0.5 + C * 0.25, py + C);
            pen.lineTo(px + i * C * 0.5 + C * 1.25, py);
            pen.lineTo(px + i * C * 0.5 + C, py);
            pen.fill();
          }
        }
        pen.restore();
        pen.strokeStyle = 'rgba(25,28,32,0.24)';
        pen.lineWidth = 1;
        pen.strokeRect(px + 0.5, py + 0.5, C - 1, C - 1);
      }
    // Stencil decal across the stair tower, sprayed over the voxel joints.
    pen.save();
    pen.globalAlpha = 0.9;
    pen.fillStyle = '#191c20';
    pen.font = `900 ${Math.round(C * 2.5)}px 'Helvetica Neue', Arial, sans-serif`;
    pen.textAlign = 'center';
    pen.textBaseline = 'middle';
    pen.fillText('A3', C * 2, C * 4.7);
    pen.restore();
  }

  const easeOut = (t) => 1 - Math.pow(1 - Math.min(1, Math.max(0, t)), 4);

  function face(points, fill) {
    ctx.beginPath();
    ctx.moveTo(points[0], points[1]);
    for (let i = 2; i < points.length; i += 2) ctx.lineTo(points[i], points[i + 1]);
    ctx.closePath();
    ctx.fillStyle = fill;
    ctx.fill();
    ctx.stroke();
  }

  // One voxel at grid cell (x, y), lifted by `lift` device pixels.
  function voxelSides(x, y, k, lift, solidAbove, solidRight) {
    const X = ox + x * C,
      Y = gy - (y + 1) * C - lift;
    if (!solidAbove) face([X, Y, X + C, Y, X + C + DX, Y + DY, X + DX, Y + DY], KIND[k].top);
    if (!solidRight)
      face([X + C, Y, X + C + DX, Y + DY, X + C + DX, Y + C + DY, X + C, Y + C], KIND[k].side);
  }
  function voxelFront(x, y, lift) {
    ctx.drawImage(paint, x * C, (H - 1 - y) * C, C, C, ox + x * C, gy - (y + 1) * C - lift, C, C);
  }

  function draw(now) {
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.clearRect(0, 0, canvas.width, canvas.height);
    if (shake > 0) ctx.translate((Math.random() - 0.5) * shake * dpr, (Math.random() - 0.5) * shake * dpr);
    // Ground line, hatch and dimensions: a construction sheet, not a game screen.
    const right = ox + W * C + DX;
    ctx.fillStyle = '#191c20';
    ctx.fillRect(ox - 30 * dpr, gy, right - ox + 36 * dpr, 2 * dpr);
    ctx.strokeStyle = 'rgba(25,28,32,0.28)';
    ctx.lineWidth = dpr;
    ctx.beginPath();
    for (let x = ox - 24 * dpr; x < right; x += 9 * dpr) {
      ctx.moveTo(x, gy + 10 * dpr);
      ctx.lineTo(x + 8 * dpr, gy + 2 * dpr);
    }
    ctx.stroke();
    ctx.font = `600 ${10 * dpr}px ui-monospace, 'Liberation Mono', monospace`;
    ctx.fillStyle = '#55524b';
    ctx.strokeStyle = '#55524b';
    const dimX = ox - 16 * dpr;
    ctx.beginPath();
    ctx.moveTo(dimX, gy);
    ctx.lineTo(dimX, gy - H * C);
    for (const yy of [gy, gy - H * C]) {
      ctx.moveTo(dimX - 4 * dpr, yy + 4 * dpr);
      ctx.lineTo(dimX + 4 * dpr, yy - 4 * dpr);
    }
    ctx.moveTo(ox, gy + 22 * dpr);
    ctx.lineTo(ox + C, gy + 22 * dpr);
    for (const xx of [ox, ox + C]) {
      ctx.moveTo(xx - 3 * dpr, gy + 25 * dpr);
      ctx.lineTo(xx + 3 * dpr, gy + 19 * dpr);
    }
    ctx.stroke();
    ctx.save();
    ctx.translate(dimX - 6 * dpr, gy - (H * C) / 2);
    ctx.rotate(-Math.PI / 2);
    ctx.textAlign = 'center';
    ctx.fillText(H / 2 + ' M', 0, 0);
    ctx.restore();
    ctx.textBaseline = 'middle';
    ctx.fillText('0.5 M', ox + C + 6 * dpr, gy + 22 * dpr);
    ctx.textAlign = 'right';
    ctx.fillText('HALL A3 · SWISS WORKS', right, gy + 22 * dpr);
    ctx.textAlign = 'left';
    ctx.textBaseline = 'alphabetic';

    // Standing voxels: rows rise into place on the first frames after a build.
    const lift = (y) => (built ? (1 - easeOut((now - built - y * 55) / 520)) * C * 5 : 0);
    const alive = (x, y) => x >= 0 && x < W && y >= 0 && y < H && grid[at(x, y)];
    ctx.strokeStyle = 'rgba(25,28,32,0.3)';
    ctx.lineWidth = 1;
    ctx.lineJoin = 'round';
    for (let y = 0; y < H; y++) {
      const l = lift(y);
      for (let x = 0; x < W; x++) {
        const k = grid[at(x, y)];
        if (k) voxelSides(x, y, k, l, alive(x, y + 1) && lift(y + 1) === l, alive(x + 1, y));
      }
    }
    for (let y = 0; y < H; y++) {
      const l = lift(y);
      for (let x = 0; x < W; x++) if (grid[at(x, y)]) voxelFront(x, y, l);
    }
    for (const body of bodies) {
      const l = -body.drop * C;
      for (const [x, y, k] of body.cells) voxelSides(x, y, k, l, false, false);
      for (const [x, y] of body.cells) voxelFront(x, y, l);
    }
    if (hover >= 0 && grid[hover]) {
      const x = hover % W,
        y = (hover / W) | 0,
        X = ox + x * C,
        Y = gy - (y + 1) * C - lift(y),
        t = Math.max(2, C * 0.28);
      ctx.strokeStyle = '#c83e2b';
      ctx.lineWidth = 2 * dpr;
      ctx.beginPath();
      for (const [cx, cy, sx, sy] of [[X, Y, 1, 1], [X + C, Y, -1, 1], [X, Y + C, 1, -1], [X + C, Y + C, -1, -1]]) {
        ctx.moveTo(cx - sx * dpr, cy + sy * t);
        ctx.lineTo(cx - sx * dpr, cy - sy * dpr);
        ctx.lineTo(cx + sx * t, cy - sy * dpr);
      }
      ctx.stroke();
    }
    for (const b of bits) {
      ctx.globalAlpha = Math.min(1, (b.life / b.max) * 3);
      if (b.dust) {
        ctx.fillStyle = '#c2b6a2';
        ctx.globalAlpha *= 0.16;
        ctx.beginPath();
        ctx.arc(b.x, b.y, b.s, 0, 7);
        ctx.fill();
      } else {
        ctx.save();
        ctx.translate(b.x, b.y);
        ctx.rotate(b.a);
        ctx.fillStyle = b.color;
        ctx.fillRect(-b.s / 2, -b.s / 2, b.s, b.s);
        ctx.restore();
      }
    }
    ctx.globalAlpha = 1;
  }

  function shatter(x, y, k, lift, from, soft) {
    if (calm.matches) return;
    const pieces = KIND[k].hangs ? 3 : 2,
      s = C / pieces,
      X = ox + x * C,
      Y = gy - (y + 1) * C - lift;
    for (let i = 0; i < pieces; i++)
      for (let j = 0; j < pieces; j++) {
        const px = X + (i + 0.5) * s,
          py = Y + (j + 0.5) * s,
          dx = soft ? 0 : px - from[0],
          dy = soft ? 0 : py - from[1],
          d = Math.hypot(dx, dy) || 1,
          v = soft ? C * (1 + Math.random() * 3) : C * (6 + Math.random() * 12),
          life = 0.8 + Math.random() * 0.7;
        bits.push({
          x: px,
          y: py,
          vx: soft ? (Math.random() - 0.5) * C * 6 : (dx / d) * v + (Math.random() - 0.5) * C * 4,
          vy: soft ? -Math.random() * C * 7 : (dy / d) * v - C * (3 + Math.random() * 6),
          a: Math.random() * 6,
          va: (Math.random() - 0.5) * 14,
          s: s * (0.7 + Math.random() * 0.35),
          color: Math.random() < 0.3 ? KIND[k].side : KIND[k].front,
          life,
          max: life,
        });
      }
    if (soft)
      bits.push({ dust: true, x: X + C / 2, y: Y + C * 0.8, vx: 0, vy: 0, s: C * 0.45, life: 0.6, max: 0.6 });
    if (bits.length > 1400) bits.splice(0, bits.length - 1400);
  }

  const near = (c) => {
    const x = c % W;
    return [x > 0 && c - 1, x < W - 1 && c + 1, c >= W && c - W, c + W < W * H && c + W].filter(
      (n) => n !== false,
    );
  };
  const hangs = (c) => KIND[grid[c]].hangs;

  // Each carrier's reach is its sideways distance from a carrier standing under it; it holds while
  // that reach is within its span. Load never flows down, so one bottom-up sweep settles the hall.
  function settle() {
    const reach = new Array(W * H).fill(Infinity),
      held = new Uint8Array(W * H),
      carries = (c) => grid[c] && !hangs(c);
    for (let y = 0; y < H; y++) {
      const row = y * W;
      for (let c = row; c < row + W; c++)
        if (carries(c) && (y === 0 || (held[c - W] && carries(c - W)))) reach[c] = 0;
      for (const [from, to, dir] of [[row + 1, row + W, 1], [row + W - 2, row - 1, -1]])
        for (let c = from; c !== to; c += dir)
          if (carries(c) && carries(c - dir) && reach[c - dir] <= KIND[grid[c - dir]].span)
            reach[c] = Math.min(reach[c], reach[c - dir] + 1);
      for (let c = row; c < row + W; c++)
        if (grid[c] && (y === 0 || reach[c] <= (KIND[grid[c]].span ?? -1))) held[c] = 1;
    }
    const queue = [];
    for (let c = 0; c < W * H; c++) if (held[c]) queue.push(c);
    for (let i = 0; i < queue.length; i++)
      for (const n of near(queue[i])) if (grid[n] && !held[n] && hangs(n)) (held[n] = 1), queue.push(n);
    let fell = 0;
    for (let c = 0; c < W * H; c++) {
      if (!grid[c] || held[c]) continue;
      const cells = [],
        stack = [c];
      held[c] = 1;
      while (stack.length) {
        const d = stack.pop();
        cells.push([d % W, (d / W) | 0, grid[d]]);
        for (const n of near(d)) if (grid[n] && !held[n]) (held[n] = 1), stack.push(n);
      }
      for (const [x, y] of cells) grid[at(x, y)] = null;
      fell += cells.length;
      if (calm.matches) continue;
      bodies.push({ cells, drop: 0, v: 0 });
    }
    return fell;
  }

  // How far a falling body can drop before any cell meets standing voxels or the ground.
  function room(body) {
    let min = Infinity;
    for (const [x, y] of body.cells) {
      let floor = 0;
      for (let r = y - 1; r >= 0; r--)
        if (grid[at(x, r)]) {
          floor = r + 1;
          break;
        }
      min = Math.min(min, y - floor);
    }
    return min;
  }

  const lines = [
    (n) => `Structural collapse: ${n} voxels lost their load path.`,
    (n) => `${n} voxels had nothing left to stand on.`,
    (n) => `Down come ${n} voxels of Hall A3.`,
  ];
  function report(fell) {
    const gone = TOTAL - grid.filter(Boolean).length;
    down.textContent = String(gone).padStart(3, '0');
    const share = gone / TOTAL;
    if (share >= 0.9 && told < 3) {
      told = 3;
      say.textContent = 'Hall A3 is flat. Rebuild it and go again.';
      rebuild.dataset.urge = '';
    } else if (fell >= 3) {
      say.textContent = lines[collapses++ % lines.length](fell);
      if (!calm.matches) {
        stamp.textContent = `Collapse ×${fell}`;
        stamp.animate(
          [
            { opacity: 0, transform: 'scale(1.7)' },
            { opacity: 1, transform: 'scale(1)', offset: 0.18 },
            { opacity: 1, transform: 'scale(1)', offset: 0.78 },
            { opacity: 0, transform: 'scale(0.96)' },
          ],
          { duration: 1500, easing: 'cubic-bezier(0.16, 1, 0.3, 1)' },
        );
      }
    } else if (share >= 0.5 && told < 2) {
      told = 2;
      say.textContent = 'Half of Hall A3 is rubble. Take out a pier and see what it was holding.';
    } else if (told < 1) {
      told = 1;
      say.textContent = 'Breached. Glass shatters whole; cut a pier and everything above it drops.';
    }
  }

  function breach(cell) {
    if (!grid[cell]) return;
    const x0 = cell % W,
      y0 = (cell / W) | 0,
      from = [ox + (x0 + 0.5) * C, gy - (y0 + 0.5) * C],
      hit = new Set([cell]);
    if (KIND[grid[cell]].hangs) {
      // A pane or door goes all at once.
      const stack = [cell];
      while (stack.length)
        for (const n of near(stack.pop()))
          if (!hit.has(n) && grid[n] === grid[cell]) hit.add(n), stack.push(n);
    } else
      for (const [dx, dy, p] of [[1, 0, 0.6], [-1, 0, 0.6], [0, 1, 0.6], [0, -1, 0.45], [1, 1, 0.2], [-1, 1, 0.2], [1, -1, 0.15], [-1, -1, 0.15]]) {
        const x = x0 + dx,
          y = y0 + dy;
        if (x >= 0 && x < W && y >= 0 && y < H && grid[at(x, y)] && Math.random() < p) hit.add(at(x, y));
      }
    for (const c of hit) {
      shatter(c % W, (c / W) | 0, grid[c], 0, from, false);
      grid[c] = null;
    }
    const fell = settle();
    report(fell);
    run();
  }

  function step(now) {
    const dt = Math.min(0.033, (now - last) / 1000 || 0.016);
    last = now;
    const g = C * 48;
    for (let i = bodies.length - 1; i >= 0; i--) {
      const body = bodies[i],
        limit = room(body);
      body.v += 34 * dt;
      body.drop = Math.min(limit, body.drop + body.v * dt);
      if (body.drop >= limit) {
        bodies.splice(i, 1);
        const lift = -body.drop * C;
        for (const [x, y, k] of body.cells) shatter(x, y, k, lift, null, true);
        shake = Math.min(7, 2 + body.cells.length / 8);
      }
    }
    for (let i = bits.length - 1; i >= 0; i--) {
      const b = bits[i];
      b.life -= dt;
      if (b.life <= 0) {
        bits.splice(i, 1);
        continue;
      }
      if (b.dust) {
        b.s += C * 0.9 * dt;
        continue;
      }
      b.vy += g * dt;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      b.a += b.va * dt;
      if (b.y > gy - b.s / 2) {
        b.y = gy - b.s / 2;
        b.vy *= -0.32;
        b.vx *= 0.6;
        b.va *= 0.5;
      }
    }
    shake = Math.max(0, shake - 40 * dt);
    if (built && now - built > H * 55 + 560) built = 0;
  }

  function tick(now) {
    step(now);
    draw(now);
    frame = bodies.length || bits.length || shake || built ? requestAnimationFrame(tick) : 0;
  }
  function run() {
    if (frame) return;
    last = performance.now();
    frame = requestAnimationFrame(tick);
  }
  const still = () => frame || draw(performance.now());

  function raise() {
    grid = plan.slice();
    bodies = [];
    told = 0;
    collapses = 0;
    hover = -1;
    delete rebuild.dataset.urge;
    down.textContent = '000';
    if (calm.matches) return still();
    built = performance.now();
    run();
  }

  function cellAt(event) {
    const r = canvas.getBoundingClientRect(),
      X = ((event.clientX - r.left) * canvas.width) / r.width,
      Y = ((event.clientY - r.top) * canvas.height) / r.height;
    // A front face wins; otherwise walk back along the depth axis onto a top or side face.
    for (let t = 0; t <= 1; t += 0.2) {
      const x = Math.floor((X - t * DX - ox) / C),
        y = Math.floor((gy - (Y - t * DY)) / C);
      if (x >= 0 && x < W && y >= 0 && y < H && grid[at(x, y)]) return at(x, y);
    }
    return -1;
  }

  canvas.addEventListener('pointermove', (e) => {
    if (e.pointerType !== 'mouse') return;
    const cell = cellAt(e);
    if (cell !== hover) (hover = cell), still();
  });
  canvas.addEventListener('pointerleave', () => {
    if (hover >= 0) (hover = -1), still();
  });
  canvas.addEventListener('pointerdown', (e) => {
    const cell = cellAt(e);
    if (cell >= 0) breach(cell);
  });
  canvas.addEventListener('keydown', (e) => {
    if (e.key !== 'Enter' && e.key !== ' ') return;
    e.preventDefault();
    const exposed = [];
    grid.forEach((k, c) => {
      const x = c % W;
      if (k && (!grid[c + W] || (x < W - 1 && !grid[c + 1]) || (x > 0 && !grid[c - 1]))) exposed.push(c);
    });
    if (exposed.length) breach(exposed[(Math.random() * exposed.length) | 0]);
  });
  rebuild.addEventListener('click', () => {
    say.textContent = 'Hall A3 is back up.';
    raise();
  });
  new ResizeObserver(() => layout() && still()).observe(canvas);
  if (layout()) raise();
}

console.log(
  '%cRamshoot%c is open source and written in Hirsel: https://github.com/hirsel-lang/ramshoot',
  'color:#c83e2b;font-weight:900',
  '',
);
