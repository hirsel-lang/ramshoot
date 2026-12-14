const el = (id) => document.getElementById(id);
let refreshTimer, request;
async function refresh() {
  clearTimeout(refreshTimer);
  request?.abort();
  if (document.hidden) return;
  const controller = new AbortController();
  request = controller;
  const timeout = setTimeout(() => controller.abort(), 8000);
  try {
    const response = await fetch('/status.json', {
      cache: 'no-store',
      signal: controller.signal,
    });
    if (!response.ok) throw Error(response.status);
    const s = await response.json();
    el('livemap').textContent = s.map;
    el('rate').textContent = s.tick_hz + ' Hz / ' + s.max_players + ' cap';
    el('players').textContent = s.humans + ' / ' + s.bots;
    el('tickets').textContent = s.tickets_a + ' vs ' + s.tickets_b;
    el('teamA').textContent = 'A ' + s.tickets_a;
    el('teamB').textContent = 'B ' + s.tickets_b;
    el('balance').style.width = (100 * s.tickets_a) / Math.max(1, s.tickets_a + s.tickets_b) + '%';
    el('address').textContent = s.udp_endpoint;
    el('wake').textContent = s.accepting ? 'Online' : 'Match full';
    el('wake').dataset.online = true;
  } catch {
    if (request === controller) {
      el('wake').textContent = 'Waking';
      el('wake').dataset.online = false;
    }
  } finally {
    clearTimeout(timeout);
    if (request === controller && !document.hidden) refreshTimer = setTimeout(refresh, 8000);
  }
}
document.addEventListener('visibilitychange', refresh);
refresh();
// Copy the text of `node`; select it instead where the clipboard is unavailable.
function copyButton(button, node) {
  const label = button.lastElementChild,
    idle = label.textContent;
  button.onclick = async () => {
    try {
      await navigator.clipboard.writeText(node.textContent);
      label.textContent = 'Copied ✓';
    } catch {
      const selection = getSelection(),
        range = document.createRange();
      range.selectNodeContents(node);
      selection.removeAllRanges();
      selection.addRange(range);
      label.textContent = 'Selected';
    }
    setTimeout(() => (label.textContent = idle), 1800);
  };
}
copyButton(el('copy'), el('address'));
copyButton(el('install-copy'), el('install-command'));
// Lead with the visitor's own build; the install command is the same everywhere.
{
  const ua = navigator.userAgentData?.platform || navigator.platform || navigator.userAgent;
  const os = /android|iphone|ipad/i.test(navigator.userAgent)
    ? 'other'
    : /mac/i.test(ua) && navigator.maxTouchPoints < 2
      ? 'macOS'
      : /linux|x11/i.test(ua)
        ? 'Linux'
        : 'other';
  if (os === 'macOS') {
    const main = el('download'),
      alt = el('download-alt'),
      linux = main.href;
    main.href = alt.href;
    main.firstChild.textContent = 'Download for macOS Apple Silicon (.dmg) ';
    alt.href = linux;
    alt.textContent = 'Linux x86-64 (.tar.gz) ↓';
  }
  el('install-os').textContent =
    os === 'other' ? 'macOS · Linux · or play in browser' : os + ' detected';
}
function svgNode(parent, name, attrs) {
  const node = document.createElementNS('http://www.w3.org/2000/svg', name);
  for (const [k, v] of Object.entries(attrs)) node.setAttribute(k, v);
  parent.append(node);
  return node;
}
function anatomy() {
  const svg = el('drawing'),
    layer = +el('slice').value;
  svg.replaceChildren();
  const names = ['ROOF', 'STRUCTURE', 'WALLS', 'VOIDS'];
  el('slice').setAttribute('aria-valuetext', names[layer]);
  const pt = (o, x, y, z) => [o + (x - z) * 6.6, 149 + (x + z) * 3 - y * 6];
  function block(group, o, x, y, z, w, h, d, palette) {
    const A = pt(o, x, y + h, z),
      B = pt(o, x + w, y + h, z),
      C = pt(o, x + w, y + h, z + d),
      D = pt(o, x, y + h, z + d);
    const face = (points, fill) =>
      svgNode(group, 'polygon', {
        points: points.map((p) => p.join(',')).join(' '),
        fill,
        stroke: '#373a33',
        'stroke-width': 0.55,
        'stroke-linejoin': 'round',
      });
    face([D, C, pt(o, x + w, y, z + d), pt(o, x, y, z + d)], palette[1]);
    face([B, C, pt(o, x + w, y, z + d), pt(o, x + w, y, z)], palette[2]);
    face([A, B, C, D], palette[0]);
  }
  const concrete = ['#eee5d3', '#bcaf96', '#a09380'],
    wood = ['#db9a74', '#bd6346', '#99442f'],
    steel = ['#849aab', '#58738c', '#395574'];
  // The roof floats above its bearings, beams and cut walls. Removing
  // each level exposes the one beneath in the same projection.
  const o = 255,
    rows = [
      { y: 23, text: 'ROOF SLAB' },
      { y: 15, text: 'BEAM FRAME' },
      { y: 7, text: 'MASONRY' },
      { y: 0, text: 'DOOR & WINDOW VOIDS' },
    ];
  for (let i = 3; i >= layer; i--) {
    const g = svgNode(svg, 'g', {}),
      row = rows[i],
      y = row.y;
    if (i === 3) {
      block(g, o, 0, 0, 0, 15, 0.45, 9, concrete);
      for (const [x, w] of [
        [2, 2],
        [6, 3],
        [11, 2],
      ])
        block(g, o, x, 0.45, 7, w, 0.2, 1.6, ['#edbb98', '#c83e2b', '#a84d35']);
    } else if (i === 2) {
      for (const z of [0, 8])
        for (let x = 0; x < 15; x++) {
          const opening = x === 6 || x === 7 || x === 8;
          if (!opening) block(g, o, x, y, z, 1, x % 4 === 2 || x % 4 === 3 ? 1.5 : 4, 1, wood);
          block(g, o, x, y + 4, z, 1, 0.65, 1, wood);
        }
      for (const z of [1, 3, 5, 7]) block(g, o, 14, y, z, 1, 4.6, 1, wood);
    } else if (i === 1) {
      for (const z of [0, 8])
        for (const x of [0, 7, 14]) block(g, o, x, y - 2.5, z, 0.7, 3.8, 0.7, steel);
      for (const z of [0, 4, 8]) block(g, o, 0, y + 1, z, 15, 0.6, 0.65, steel);
      for (const x of [0, 7, 14]) block(g, o, x, y + 0.5, 0, 0.7, 0.5, 9, steel);
    } else for (let x = 0; x < 15; x++) block(g, o, x, y, 0, 0.97, 0.65, 9, concrete);
    const a = pt(o, 15, y + 0.5, 0),
      b = [a[0] + 22, a[1] - 12],
      right = 425;
    svgNode(svg, 'polyline', {
      points: [a, b, [right, b[1]]].map((p) => p.join(',')).join(' '),
      fill: 'none',
      stroke: '#9d998e',
      'stroke-width': 0.8,
    });
    const label = svgNode(svg, 'text', {
      x: right + 7,
      y: b[1] + 3,
      fill: i === layer ? '#c83e2b' : '#514e47',
      'font-size': 9,
      'font-family': 'monospace',
      'letter-spacing': 1,
    });
    label.textContent = '0' + (i + 1) + ' / ' + row.text;
  }
}
el('slice').addEventListener('input', anatomy);
anatomy();
