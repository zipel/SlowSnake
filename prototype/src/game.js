/* Slow Snake: screens, drawing and input of the browser prototype. The rules are in engine.js, the rooms in rooms.js.
   Everything on the watch is drawn on 454 x 454 pixels, the fēnix 8 47 mm's screen, with shapes Connect IQ can draw too. */
{
const E = window.SlowSnake, ROOMS = E.ROOMS, $ = id => document.getElementById(id);
const cv = $('screen'), c = cv.getContext('2d'), S = 454, M = S / 2, CELL = 48;
const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
const px = k => M + (E.X[k] - 3) * CELL, py = k => M + (E.Y[k] - 3) * CELL;
const INK = '#fbf1e4', SOFT = '#b9a793', DIM = '#4d4137', GOLD = '#f6bd48', RED = '#ef4f38', GREEN = '#8fdc5c';
const SNAKES = [
  { name: 'Grass snake', text: 'No tricks', at: 0, a: [156, 226, 98], b: [54, 128, 60], edge: '#15300f' },
  { name: 'Two-head', text: 'Turns round once a room', at: 15, a: [112, 206, 232], b: [38, 104, 150], edge: '#0c2638' },
  { name: 'Rock python', text: 'Breaks one rock a room', at: 45, a: [240, 190, 112], b: [150, 88, 44], edge: '#351c0c' },
];
const DEPTH = [                            // the ground changes every five rooms
  { f: ['#241a13', '#2c2119'], s: ['#7a7069', '#4b443f'] }, { f: ['#2c1713', '#371e18'], s: ['#8d6a5e', '#573d35'] },
  { f: ['#13202b', '#1a2a37'], s: ['#6d8397', '#40515f'] }, { f: ['#14241b', '#1b3024'], s: ['#6c8a70', '#405846'] },
  { f: ['#221634', '#2b1d42'], s: ['#8c76b8', '#544480'] },
];

// ---- what is kept between visits (only in this browser) ----------------------------------------------------------------
const KEY = 'slow-snake-2', save = { best: 0, total: 0, snake: 0, day: '', dayBest: 0, seen: {} };   // best: deepest room, total: rooms cleared
try {
  const old = JSON.parse(localStorage.getItem('slow-snake-1') || 'null');                          // the first version counted points: keep the deepest room and the snakes
  if (old && !localStorage.getItem(KEY)) Object.assign(save, { best: old.deep || 0, total: old.total >= 300 ? 45 : old.total >= 100 ? 15 : old.deep || 0, snake: old.snake || 0 });
  Object.assign(save, JSON.parse(localStorage.getItem(KEY) || '{}'));
} catch { /* no storage: play without it */ }
const keep = () => { try { localStorage.setItem(KEY, JSON.stringify(save)); } catch { /* same */ } };
const today = () => { const d = new Date(); return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`; };
const open = i => $('all').checked || save.total >= SNAKES[i].at;

// the run itself is kept after every step, so closing the page loses nothing
const POOL = ROOMS.length + ROOMS[0][0], keepRun = () => { try { const on = ['play', 'pause'].includes(G.mode); on ? localStorage.setItem(KEY + '-run', JSON.stringify({ pool: POOL, G: { ...G, mode: 'play', hist: G.hist.slice(-12) } })) : localStorage.removeItem(KEY + '-run'); } catch { /* no storage */ } };
const fresh = () => ({ mode: 'menu', sel: 0, run: null, s: null, hist: [], note: '', skin: null, end: null });
let G = fresh();
let anim = null, raf = 0;

// ---- playing -----------------------------------------------------------------------------------------------------------
const MENU = ['Play', 'Daily run', 'Snakes', 'How to play'];
const pauseItems = () => ['Go on', ...(E.canTurn(G.s) ? ['Turn round'] : []), 'Give up'];
const say = t => { $('say').textContent = t; };
function begin(daily, at = 1) {
  const day = today(), seed = daily ? +day.replace(/-/g, '') : (Math.random() * 2 ** 31) | 0;
  G.run = E.newRun(seed, open(save.snake) ? save.snake : 0, daily ? day : ''); G.run.jump = at > 1 ? at : 0; if (at > 1) { G.run.n = at - 1; G.run.len = 6; }
  room();
}
function room() {
  const bonus = G.run.perfect; G.run = { ...E.nextRoom(G.run, ROOMS), perfect: false }; G.s = E.enter(E.parse(ROOMS[G.run.room], G.run.turn), G.run.len, G.run.snake); G.hist = []; G.skin = null; G.mode = 'play';
  const first = (k, t) => { if (save.seen[k]) return ''; save.seen[k] = 1; keep(); return t; };
  G.note = G.run.n === 1 && !save.best ? 'One press, one step' : (G.s.stone >= 0 && first('stone', 'Cross the blue stone')) || (G.s.boxes.length && first('box', 'You can push boxes')) || (G.s.mouse && first('mouse', 'The mouse moves too')) || '';
  const record = !G.run.jump && save.best > 1 && G.run.n > save.best; say(`Room ${G.run.n}. ${E.left(G.s)} to eat.${record ? ' Your deepest yet.' : ''}`);
  play({ kind: 'title', bonus, record, ms: 700, then: () => play({ kind: 'step', from: { ...G.s, body: G.s.body.map(() => G.s.hole) }, ms: 220 }) });
}
const onTitle = () => anim && anim.kind === 'title';          // a press while the room number shows only skips it
function go(d) {
  if (G.mode !== 'play') return; if (onTitle()) return settle();
  settle(); const s = G.s, what = E.look(s, d);
  if (!what) {
    const n = E.NB[s.body[0]][d]; G.note = n >= 0 && n === s.exit ? 'Eat everything first' : n >= 0 && s.boxes.includes(n) ? "It won't move" : G.note;
    return play({ kind: 'bump', d, ms: 130 });
  }
  G.hist.push(s); G.s = E.step(s, d); G.note = ''; G.skin = null;
  if (what === 'out') return play({ kind: 'sink', ms: 160 + 22 * s.body.length, then: out });
  if (what === 'short') { G.skin = s.body.slice(); G.note = 'Short again'; say('Short again.'); }
  if (what === 'eat') { const l = E.left(G.s); if (!l) { G.note = G.run.n < 3 ? 'Now the hole' : ''; say('The hole is open.'); } else say(l + ' left.'); }
  play({ kind: 'step', from: s, ms: 95 }); stuck();
}
function stuck() {
  if (E.ways(G.s).length) return;
  if (E.canTurn(G.s)) { G.note = 'Stuck. Start: turn'; return say('Stuck. Start turns the snake round.'); }
  if (G.run.undos) { G.note = 'Stuck. Step back'; return say('Stuck. Take a step back.'); }
  G.note = 'Stuck'; anim.then = () => setTimeout(() => { if (G.mode === 'play' && !E.ways(G.s).length) over(); }, still ? 300 : 650);
}
function back() {
  if (onTitle()) return settle();
  settle(); if (!G.hist.length) return; if (!G.run.undos) { G.note = 'No steps back left'; return play({ kind: 'none', ms: 1 }); }
  const from = G.s; G.s = G.hist.pop(); G.run.undos--; G.note = ''; G.skin = null; say(G.run.undos + ' steps back left.'); play({ kind: 'back', from, ms: 80 });
}
function turn() { const o = E.turnRound(G.s); if (!o) return; G.hist.push(G.s); G.s = o; G.note = ''; G.mode = 'play'; play({ kind: 'none', ms: 1 }); }
function out() { G.run = E.cleared(G.run, ROOMS, G.s); room(); }      // straight on to the next room, as long as you are
function over(gaveUp = false) {
  const r = G.run, end = { gaveUp, n: r.n, was: save.total, record: false };
  if (!r.jump) {
    end.record = r.n > save.best; save.best = Math.max(save.best, r.n); save.total += r.n - 1;
    if (r.daily) { if (save.day !== r.daily) { save.day = r.daily; save.dayBest = 0; } save.dayBest = Math.max(save.dayBest, r.n); }
    keep();
  }
  G.end = end; G.mode = 'over'; keepRun(); say(`${gaveUp ? 'Gave up' : 'Stuck'} in room ${r.n}.${end.record ? ' Your deepest yet.' : ''}`); draw();
}

// ---- buttons, keys and taps ---------------------------------------------------------------------------------------------
function list(items, b, pickItem) { const n = items.length; if (b === 'up') G.sel = (G.sel + n - 1) % n; else if (b === 'down') G.sel = (G.sel + 1) % n; else if (b === 'start') return pickItem(items[G.sel]); draw(); }
function press(b) {                        // up, down, start, back, menu
  const m = G.mode;
  if (m === 'menu') return b === 'back' || b === 'menu' ? 0 : list(MENU, b, choice);
  if (m === 'help') { G.mode = 'menu'; return draw(); }
  if (m === 'snakes') { if (b === 'back' || b === 'menu') { G.mode = 'menu'; G.sel = 2; return draw(); } return list(SNAKES, b, wear); }
  if (m === 'pause') { if (b === 'back' || b === 'menu') { G.mode = 'play'; return draw(); } return list(pauseItems(), b, paused); }
  if (m === 'over') { if (b === 'start') return begin(!!G.run.daily, G.run.jump || 1); if (b === 'back' || b === 'menu') { G.mode = 'menu'; G.sel = 0; draw(); } return; }
  if (onTitle()) return settle();
  if (b === 'back') return back();
  if (b === 'menu') { settle(); G.mode = 'pause'; G.sel = 0; return draw(); }
  settle(); if (!E.ways(G.s).length) { if (b === 'start' && E.canTurn(G.s)) turn(); return; }
  go(E.buttons(G.s)[b]);
}
function choice(i) { if (i === 'Play') begin(false); else if (i === 'Daily run') begin(true); else { G.mode = i === 'Snakes' ? 'snakes' : 'help'; G.sel = i === 'Snakes' ? save.snake : 3; draw(); } }
function wear(k) { const i = SNAKES.indexOf(k); if (!open(i)) return draw(); save.snake = i; keep(); G.mode = 'menu'; G.sel = 0; draw(); }
function paused(i) { if (i === 'Go on') { G.mode = 'play'; draw(); } else if (i === 'Turn round') turn(); else over(true); }

const KEYS = { KeyQ: 'up', KeyA: 'down', KeyP: 'start', KeyL: 'back', Enter: 'start', Backspace: 'back', Escape: 'menu', KeyM: 'menu', KeyZ: 'back' }, ARROWS = { ArrowUp: 0, ArrowRight: 1, ArrowDown: 2, ArrowLeft: 3 };
addEventListener('keydown', e => {
  if (e.ctrlKey || e.metaKey || e.altKey || (e.target.closest('button,input,a') && (e.code === 'Enter' || e.code === 'Space'))) return;
  if (e.repeat && (e.code in ARROWS || KEYS[e.code])) return e.preventDefault();      // holding a key is one press, as on the watch
  if (e.code in ARROWS) { e.preventDefault(); const d = ARROWS[e.code]; if (G.mode === 'play') return go(d); return press(['up', 'start', 'down', 'back'][d]); }
  const b = KEYS[e.code]; if (!b) return; e.preventDefault(); const el = $('b-' + (b === 'menu' ? 'up' : b)); el.classList.add('on'); setTimeout(() => el.classList.remove('on'), 110); press(b);
});
for (const b of ['up', 'down', 'start', 'back']) {
  const el = $('b-' + b); let t = 0, held = false;
  el.addEventListener('pointerdown', () => { held = false; if (b === 'up') t = setTimeout(() => { held = true; press('menu'); }, 550); });
  for (const n of ['pointerup', 'pointerleave', 'pointercancel']) el.addEventListener(n, () => clearTimeout(t));
  el.addEventListener('click', () => { if (!held) press(b); held = false; });
  el.addEventListener('contextmenu', e => e.preventDefault());
}
let down = null;
const spot = e => { const r = cv.getBoundingClientRect(); return { x: (e.clientX - r.left) / r.width * S, y: (e.clientY - r.top) / r.height * S }; };
cv.addEventListener('pointerdown', e => { down = spot(e); });
cv.addEventListener('pointerup', e => {
  const p = spot(e), q = down; down = null; if (!q) return;
  if (Math.hypot(p.x - q.x, p.y - q.y) > 40) { if (G.mode === 'play') { G.note = 'Tap where to go'; draw(); } return; }   // on a real watch a swipe to the right leaves the game
  if (G.mode === 'play') {
    if (Math.hypot(p.x - 394, p.y - 329) < 40) return back();
    const tail = G.s.body[G.s.body.length - 1]; if (E.canTurn(G.s) && Math.hypot(p.x - px(tail), p.y - py(tail)) < 22) return turn();
    const h = G.s.body[0], dx = p.x - px(h), dy = p.y - py(h); if (Math.hypot(dx, dy) < 16) return;
    return go(Math.abs(dx) > Math.abs(dy) ? (dx > 0 ? 1 : 3) : dy > 0 ? 2 : 0);
  }
  if (G.mode === 'over') return press(p.y > M ? 'start' : 'back');
  if (G.mode === 'help') return press('back');
  const rows = G.mode === 'menu' ? [MENU.length, 208, 48] : G.mode === 'pause' ? [pauseItems().length, 160, 56] : [SNAKES.length, 134, 88], i = Math.round((p.y - rows[1]) / rows[2]);
  if (i >= 0 && i < rows[0]) { G.sel = i; press('start'); }
});
$('tools').addEventListener('click', e => { const n = e.target.dataset?.n; if (n) { begin(false, +n); $('screen').focus({ preventScroll: true }); $('watch').scrollIntoView({ block: 'nearest', behavior: still ? 'auto' : 'smooth' }); } });
$('all').addEventListener('change', () => draw());

// ---- drawing ------------------------------------------------------------------------------------------------------------
const mix = (a, b, t) => `rgb(${a.map((v, i) => Math.round(v + (b[i] - v) * t)).join()})`;
const disc = (x, y, r, f) => { c.fillStyle = f; c.beginPath(); c.arc(x, y, r, 0, 7); c.fill(); };
const box = (x, y, w, h, r, f) => { c.fillStyle = f; c.beginPath(); c.roundRect(x, y, w, h, r); c.fill(); };
const line = (pts, w, col) => { c.strokeStyle = col; c.lineWidth = w; c.lineCap = c.lineJoin = 'round'; c.beginPath(); pts.forEach((p, i) => i ? c.lineTo(p[0], p[1]) : c.moveTo(p[0], p[1])); c.stroke(); };
function txt(t, x, y, size, col, align = 'center', bold = false) {      // shrinks a line that the round edge would cut
  const half = Math.sqrt(Math.max(0, M * M - (Math.abs(y - M) + size * 0.36) ** 2)) - 8, room = align === 'center' ? 2 * Math.min(half, half + (x > M ? M - x : x - M)) : align === 'left' ? M + half - x : x - (M - half);
  for (c.font = `${bold ? 700 : 500} ${size}px "Roboto Condensed","Arial Narrow",system-ui,sans-serif`; size > 15 && c.measureText(t).width > room; c.font = `${bold ? 700 : 500} ${size}px "Roboto Condensed","Arial Narrow",system-ui,sans-serif`) size--;
  c.fillStyle = col; c.textAlign = align; c.textBaseline = 'middle'; c.fillText(t, x, y);
}
function arrow(x, y, d, col, r = 11) { c.save(); c.translate(x, y); c.rotate(d * Math.PI / 2); c.fillStyle = col; c.beginPath(); c.moveTo(0, -r); c.lineTo(r * 0.95, r * 0.75); c.lineTo(-r * 0.95, r * 0.75); c.closePath(); c.fill(); c.restore(); }
function backSign(x, y, col, r = 9) { c.strokeStyle = col; c.lineWidth = 3.4; c.lineCap = 'round'; c.beginPath(); c.arc(x, y, r, -2.6, 1.9); c.stroke(); c.fillStyle = col; c.beginPath(); c.moveTo(x - r - 5.5, y - 3); c.lineTo(x - r + 6, y - 1); c.lineTo(x - r + 0.5, y - 12); c.closePath(); c.fill(); }
function apple(x, y) { disc(x, y + 2, 14, '#a52c1d'); disc(x - 1, y, 13, RED); disc(x - 5, y - 5, 4, '#ff9d86'); line([[x, y - 11], [x + 2, y - 18]], 3, '#7a4c2a'); c.fillStyle = GREEN; c.beginPath(); c.ellipse(x + 8, y - 16, 6.5, 3.4, -0.5, 0, 7); c.fill(); }
function mouse(x, y, d) { c.save(); c.translate(x, y); c.rotate((d - 1) * Math.PI / 2); if (d === 3) c.scale(1, -1); line([[-12, 2], [-19, 5], [-22, -1]], 2.4, '#e8a9a0'); c.fillStyle = '#cbbdb0'; c.beginPath(); c.ellipse(-1, 1, 14, 10, 0, 0, 7); c.fill(); c.beginPath(); c.moveTo(6, -7); c.lineTo(18, 2); c.lineTo(6, 9); c.fill(); disc(3, -8, 6, '#a8988a'); disc(3, -8, 3.4, '#e8a9a0'); disc(9, -1, 2, '#1d1512'); disc(18, 2, 2.4, '#e8a9a0'); c.restore(); }
function crate(x, y) { box(x - 19, y - 17, 38, 38, 6, '#5f3817'); box(x - 19, y - 19, 38, 37, 6, '#c98a45'); line([[x - 12, y - 12], [x + 12, y + 11]], 6, '#a56a2e'); c.strokeStyle = '#8b5522'; c.lineWidth = 4; c.beginPath(); c.roundRect(x - 16, y - 16, 32, 31, 3); c.stroke(); }
function stone(x, y, col, k) { box(x - 22, y - 20, 44, 43, 12, col[1]); box(x - 22, y - 23, 44, 41, 12, col[0]); line([[x - 12 + k % 5, y - 12], [x - 4 + k % 7, y - 14]], 4, '#ffffff33'); line([[x + 4, y + 4 - k % 4], [x + 10, y + 8]], 3, '#00000030'); }
function clean(p) { return p.filter((q, i) => !i || Math.hypot(q[0] - p[i - 1][0], q[1] - p[i - 1][1]) > 0.01); }
function cutTail(p, len) { const o = [p[0]]; for (let i = 1; i < p.length && len > 0; i++) { const [a, b] = [p[i - 1], p[i]], l = Math.hypot(b[0] - a[0], b[1] - a[1]), t = Math.min(1, len / l); o.push([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]); len -= l; } return o; }
function head(x, y, d, look, r = 18) {
  disc(x, y, r, look.edge); disc(x, y, r - 3.5, mix(look.a, look.a, 0)); const f = [[0, -1], [1, 0], [0, 1], [-1, 0]][d], s = [-f[1], f[0]];
  for (const k of [-1, 1]) { const ex = x + f[0] * 4 + s[0] * 7 * k, ey = y + f[1] * 4 + s[1] * 7 * k; disc(ex, ey, 5, '#fff'); disc(ex + f[0] * 1.8, ey + f[1] * 1.8, 2.6, '#14100d'); }
}
function snakeBody(p, look) {              // p runs from head to tail
  if (p.length < 2) return; line(p, 33, look.edge); const n = p.length - 1;
  for (let i = n; i > 0; i--) line([p[i], p[i - 1]], i === n ? 21 : 26, mix(look.a, look.b, i / Math.max(6, n)));
  for (let i = n - 1; i > 0; i--) disc(p[i][0], p[i][1], 5, look.edge + '66');
}
function oldSkin(p) { line(p, 26, '#e9dfc83d'); for (const q of p) disc(q[0], q[1], 5, '#e9dfc84d'); }           // left behind on the blue stone
function blueStone(x, y) { disc(x, y + 2, 20, '#0e4356'); disc(x, y, 20, '#2b9dbd'); disc(x, y, 16, '#5fd0ea'); arrow(x - 7, y, 1, '#0b3444', 6.5); arrow(x + 7, y, 3, '#0b3444', 6.5); }   // two arrows pushing together: shorter
function drawRoom() {
  const s = G.s, a = anim, t = a ? a.t : 1, look = SNAKES[s.snake], pal = DEPTH[Math.floor((G.run.n - 1) / 5) % DEPTH.length], at = k => [px(k), py(k)], lerp = (p, q, u) => [p[0] + (q[0] - p[0]) * u, p[1] + (q[1] - p[1]) * u];
  const from = a && (a.kind === 'step' || a.kind === 'back') ? a.from : s, sink = a && a.kind === 'sink';
  for (let k = 0; k < E.N; k++) if (s.walls[k]) stone(px(k), py(k), pal.s, k); else box(px(k) - 22.5, py(k) - 22.5, 45, 45, 9, pal.f[(E.X[k] + E.Y[k]) % 2]);
  if (s.body.includes(s.hole)) { disc(px(s.hole), py(s.hole), 21, '#0b0705'); } else { c.strokeStyle = '#0000004d'; c.lineWidth = 3; c.beginPath(); c.arc(px(s.hole), py(s.hole), 16, 0, 7); c.stroke(); }
  const l = E.left(s), [ex, ey] = at(s.exit); disc(ex, ey, 21, l ? '#5b4a3c' : '#ffe59a'); disc(ex, ey, 16, l ? '#17100b' : '#0b0705'); if (l) txt(String(l), ex, ey + 1, 25, '#d9c4ab', 'center', true);
  if (!a && !sink) for (const d of E.ways(s)) { const k = E.NB[s.body[0]][d]; if (E.look(s, d) === 'go') disc(px(k), py(k), 4, '#fbf1e480'); }
  if (s.mouse && !a) { const free = k => k >= 0 && !s.walls[k] && k !== s.exit && k !== s.stone && !s.boxes.includes(k) && !s.body.includes(k) && !s.apples.includes(k); let k = E.NB[s.mouse.c][s.mouse.d]; if (!free(k)) k = E.NB[s.mouse.c][(s.mouse.d + 2) % 4]; if (free(k)) disc(px(k), py(k), 5, '#e8a9a0'); }   // where it goes next
  if (s.stone >= 0) blueStone(...at(s.stone)); else if (a && a.kind === 'step' && from.stone >= 0) blueStone(...at(from.stone));
  if (G.skin) oldSkin(clean(G.skin.map(at)));
  s.apples.forEach(k => apple(...at(k)));
  s.boxes.forEach((k, i) => crate(...lerp(at(from.boxes[i] ?? k), at(k), t)));
  if (s.mouse) mouse(...lerp(at(from.mouse ? from.mouse.c : s.mouse.c), at(s.mouse.c), t), s.mouse.d);
  let p, d = E.heading(s.out ? G.hist[G.hist.length - 1] : s);
  if (sink) { const b = [s.exit, ...G.hist[G.hist.length - 1].body], all = clean(b.map(at)), len = all.reduce((u, q, i) => i ? u + Math.hypot(q[0] - all[i - 1][0], q[1] - all[i - 1][1]) : 0, 0); p = cutTail(all, len * (1 - t)); snakeBody(p, look); disc(ex, ey, 14, '#0b0705'); return; }
  if (a && a.kind === 'step') { const grew = s.body.length !== from.body.length, b = s.body.map(at); p = [lerp(at(from.body[0]), b[0], t), ...b.slice(1)]; if (!grew) p.push(lerp(at(from.body[from.body.length - 1]), b[b.length - 1], t)); }
  else if (a && a.kind === 'back') { const b = s.body.map(at); p = t < 1 ? [lerp(at(from.body[0]), b[0], t), ...b] : b; }
  else p = s.body.map(at);
  if (a && a.kind === 'bump') { const k = Math.sin(t * Math.PI) * 8; p = [[p[0][0] + [0, 1, 0, -1][a.d] * k, p[0][1] + [-1, 0, 1, 0][a.d] * k], ...p.slice(1)]; }
  p = clean(p); snakeBody(p, look);
  if (s.snake === 1 && s.power && p.length > 1) { const [q, r] = [p[p.length - 1], p[p.length - 2]], dx = q[0] - r[0], dy = q[1] - r[1]; head(q[0], q[1], Math.abs(dx) > Math.abs(dy) ? (dx > 0 ? 1 : 3) : dy > 0 ? 2 : 0, look, 15); }
  if (!a && E.look(s, d) === 'eat') { const f = [[0, -1], [1, 0], [0, 1], [-1, 0]][d]; line([[p[0][0] + f[0] * 16, p[0][1] + f[1] * 16], [p[0][0] + f[0] * 25, p[0][1] + f[1] * 25]], 3, '#ff8f86'); }
  head(p[0][0], p[0][1], d, look);
}
function drawTitle(a) {                    // down the hole into the next room
  const pal = DEPTH[Math.floor((G.run.n - 1) / 5) % DEPTH.length], t = 1 - (1 - a.t) ** 2;
  for (let i = 5; i >= 0; i--) disc(M, M, Math.max(1, (i + t) * 46 - 8), i % 2 ? pal.f[0] : pal.f[1]); disc(M, M, 96, '#0b0705');
  txt(`Room ${G.run.n}`, M, M, 52, INK, 'center', true); if (a.record) txt('Your deepest yet', M, 352, 31, GREEN, 'center', true); else if (G.run.daily && G.run.n === 1) txt('Daily run', M, 352, 30, GOLD, 'center', true);
  if (a.bonus) txt('Fewest moves: +1 step back', M, 104, 27, INK);
}
function drawPlay() {
  if (onTitle()) return drawTitle(anim);
  drawRoom(); const s = G.s, r = G.run;
  txt('Room ' + r.n, M, 31, 28, INK, 'center', true);
  if (G.note) txt(G.note, M, 422, 27, INK, 'center', true);
  if (!s.out) { const b = E.buttons(s), at = { up: [26, 227], down: [50, 329], start: [404, 125] }, none = !E.ways(s).length; for (const k in at) { const w = E.look(s, b[k]); arrow(...at[k], b[k], none && k === 'start' && E.canTurn(s) ? GOLD : w === 'break' ? '#f0a35a' : w ? INK : DIM); } }
  backSign(376, 329, r.undos && G.hist.length ? INK : DIM); txt(String(r.undos), 401, 330, 28, r.undos ? INK : RED, 'center', true);
}
// Garmin's own sign for "press this button": a short arc at the edge of the screen, next to it
function hint(b) { const a = { start: -30, back: 30, up: 180, down: 150 }[b] * Math.PI / 180; c.lineCap = 'round'; for (const [w, col] of [[17, '#000'], [7, INK]]) { c.strokeStyle = col; c.lineWidth = w; c.beginPath(); c.arc(M, M, 221, a - 0.13, a + 0.13); c.stroke(); } }
function rows(items, y, step, line2) { hint('start'); items.forEach((t, i) => { const on = i === G.sel; if (on) box(78, y + i * step - step / 2 + 3, 298, step - 6, 16, '#3d291b'); txt(t, M, y + i * step + 1, 31, on ? INK : SOFT, 'center', on); }); void line2; }
function coil(x, y, look, r = 1) { const p = []; for (let i = 0; i <= 26; i++) { const g = i / 26, q = 4.7 - g * 9.6, R = (15 + 22 * (1 - g)) * r; p.push([x + Math.cos(q) * R * 1.35, y + Math.sin(q) * R * 0.8]); } line(p, 19 * r, look.edge); for (let i = p.length - 1; i > 0; i--) line([p[i], p[i - 1]], 13 * r, mix(look.a, look.b, i / 26)); head(p[0][0], p[0][1], 3, look, 14 * r); }
function drawMenu() { coil(M + 4, 62, SNAKES[open(save.snake) ? save.snake : 0]); txt('Slow Snake', M, 132, 47, INK, 'center', true); if (save.best) txt(`Deepest: room ${save.best}`, M, 169, 25, GOLD); rows(MENU, 208, 48); if (G.sel === 1) txt(save.day === today() ? `Today: room ${save.dayBest}` : 'Not played', M, 409, 24, GOLD); else if (G.sel === 2) txt(SNAKES[save.snake].name, M, 409, 24, GOLD); }
function drawHelp() { txt('How to play', M, 72, 34, INK, 'center', true); ['One press moves one square.', 'Eat all, then leave by the hole.', 'Every bite makes you longer.', 'The blue stone: short again.', 'Back takes one step back.', 'How deep can you get?'].forEach((t, i) => txt(t, M, 126 + i * 42, 28, i % 2 ? SOFT : INK)); txt('Back', M, 398, 26, GOLD, 'center', true); }
function drawSnakes() {
  txt('Snakes', M, 52, 32, INK, 'center', true);
  SNAKES.forEach((k, i) => { const y = 134 + i * 88, on = i === G.sel, ok = open(i); if (on) box(38, y - 40, 378, 80, 20, '#3d291b'); c.globalAlpha = ok ? 1 : 0.35; coil(104, y, k, 0.8); c.globalAlpha = 1; txt(k.name, 160, y - 15, 30, on ? INK : SOFT, 'left', true); txt(ok ? k.text : `At ${k.at} rooms in total`, 160, y + 17, 25, ok ? SOFT : GOLD, 'left'); });
  txt(`Rooms cleared: ${save.total}`, M, 404, 25, GOLD); hint('start');
}
function drawOver() {
  const e = G.end, k = SNAKES.findIndex((q, i) => i && save.total < q.at), fresh = SNAKES.find(q => q.at > e.was && q.at <= save.total);
  txt(e.gaveUp ? 'Gave up in' : 'Stuck in', M, 66, 30, SOFT); txt(`Room ${e.n}`, M, 132, 60, INK, 'center', true);
  txt(G.run.jump ? 'A try-out, not counted' : e.record ? 'Your deepest yet' : `Deepest: room ${save.best}`, M, 196, 30, e.record ? GREEN : SOFT, 'center', e.record);
  if (fresh) txt(`New snake: ${fresh.name}`, M, 262, 31, GOLD, 'center', true); else if (k > 0 && !G.run.jump) { const lo = SNAKES[k - 1].at, m = SNAKES[k].at - save.total; txt(`${m} more ${m === 1 ? 'room' : 'rooms'} to ${SNAKES[k].name}`, M, 254, 28, INK); box(127, 280, 200, 9, 5, '#3a2c20'); box(127, 280, Math.max(9, 200 * (save.total - lo) / (SNAKES[k].at - lo)), 9, 5, GREEN); }
  box(127, 330, 200, 54, 27, '#3f7a34'); txt('Again', M, 358, 32, INK, 'center', true); hint('start'); hint('back'); txt('Again', 398, 126, 24, SOFT, 'right'); txt('Menu', 398, 330, 24, SOFT, 'right');
}
function drawPause() { txt('Slow Snake', M, 62, 30, SOFT, 'center', true); txt(`Room ${G.run.n}`, M, 100, 28, GOLD, 'center', true); rows(pauseItems(), 160, 56); }
const VIEW = { play: drawPlay, menu: drawMenu, help: drawHelp, snakes: drawSnakes, over: drawOver, pause: drawPause };
function draw() {
  const w = cv.clientWidth || 340, k = Math.min(3, window.devicePixelRatio || 1), size = Math.round(w * k); if (cv.width !== size || cv.height !== size) cv.width = cv.height = size; // a new canvas is 300 x 150
  c.setTransform(size / S, 0, 0, size / S, 0, 0); c.fillStyle = '#000'; c.fillRect(0, 0, S, S); VIEW[G.mode]();
}
function play(a) { if (still && a.kind !== 'none') a.ms = 1; anim = { ...a, t: 0, t0: performance.now() }; cancelAnimationFrame(raf); raf = requestAnimationFrame(tick); }
function tick(now) { if (!anim) return; anim.t = Math.min(1, Math.max(0, (now - anim.t0) / anim.ms)); if (anim.t >= 1) return settle(); draw(); raf = requestAnimationFrame(tick); }
function settle() { if (!anim) return; const f = anim.then; anim = null; cancelAnimationFrame(raf); if (f) f(); keepRun(); draw(); }   // a new press never waits for a movement to finish

// ---- start --------------------------------------------------------------------------------------------------------------
new ResizeObserver(() => draw()).observe(cv);
window.claude?.hot?.snapshot(() => { settle(); return { G }; });
const start = d => {
  if (!d || !d.G) { try { const k = JSON.parse(localStorage.getItem(KEY + '-run') || 'null'); if (k && k.pool === POOL) d = k; } catch { /* no storage */ } }
  try { if (d && d.G && VIEW[d.G.mode]) G = d.G; if (G.mode === 'play') E.heading(G.s); if (G.mode === 'play' && G.s.out) return out(); draw(); }
  catch { G = fresh(); keepRun(); draw(); }                // a kept run that can't be read: start at the menu
};
window.claude?.hot?.ready ? window.claude.hot.ready(start) : start(window.claude?.hot?.data);
window.SlowSnake.debug = { get G() { return G; }, press, go, draw, settle, begin, save };
}
