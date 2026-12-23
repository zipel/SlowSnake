/* Slow Snake: the rules. Nothing is drawn here, so the page, the tests and later the watch code can follow the same file.
   The board is a 7 x 7 square with cut corners: 37 cells, numbered row by row. Directions: 0 up, 1 right, 2 down, 3 left. */
(function (E) {
  const ROWS = [3, 5, 7, 7, 7, 5, 3], W = 7, X = [], Y = [], ID = {};
  for (let y = 0; y < W; y++) for (let x = (W - ROWS[y]) / 2; x < (W + ROWS[y]) / 2; x++) { ID[x + ',' + y] = X.length; X.push(x); Y.push(y); }
  const N = X.length, DX = [0, 1, 0, -1], DY = [-1, 0, 1, 0];
  const at = (x, y) => ID[x + ',' + y] ?? -1;
  const NB = X.map((x, c) => DX.map((dx, d) => at(x + dx, Y[c] + DY[d])));
  const BASE = 3, MAXLEN = 18;             // shortest snake, and the longest that may enter a room

  // ---- rooms -------------------------------------------------------------------------------------------------------
  // A stored room is [grid, way out of the hole, way the mouse looks, fewest moves per length, difficulty per length].
  // grid: '.' floor  '#' rock  'o' box  'a' apple  'm' mouse  's' blue stone  'E' hole the snake comes from  'X' way out
  const D62 = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
  const turnCell = (c, k) => {             // k: 0 to 7, quarter turns plus a mirror
    let x = X[c] - 3, y = Y[c] - 3; if (k & 4) x = -x; for (let i = 0; i < (k & 3); i++) [x, y] = [-y, x]; return at(x + 3, y + 3);
  };
  const turnDir = (d, k) => { if (k & 4 && d % 2) d = 4 - d; return (d + (k & 3)) % 4; };
  function parse(r, k = 0) {
    const room = { walls: Array(N).fill(0), boxes: [], apples: [], mouse: null, stone: -1, hole: -1, exit: -1 };
    [...r[0]].forEach((ch, c0) => {
      const c = turnCell(c0, k);
      if (ch === '#') room.walls[c] = 1; else if (ch === 'o') room.boxes.push(c); else if (ch === 'a') room.apples.push(c);
      else if (ch === 'm') room.mouse = { c, d: turnDir(+r[2], k) }; else if (ch === 's') room.stone = c; else if (ch === 'E') room.hole = c; else if (ch === 'X') room.exit = c;
    });
    room.first = NB[room.hole][turnDir(+r[1], k)]; return room;
  }
  const par = (r, len) => D62.indexOf(r[3][len - BASE]);   // fewest moves for a snake that enters with this length; 0 = can't be solved
  const hard = (r, len) => +r[4][len - BASE];               // 0 to 9: in how many of ten tries a careful computer player gets stuck

  // ---- moving ------------------------------------------------------------------------------------------------------
  function enter(room, len, snake = 0) {
    const body = [room.first]; while (body.length < len) body.push(room.hole);
    return { body, walls: room.walls.slice(), boxes: room.boxes.slice(), apples: room.apples.slice(), mouse: room.mouse && { ...room.mouse }, stone: room.stone,
      hole: room.hole, exit: room.exit, snake, power: snake ? 1 : 0, moves: 0, out: false };
  }
  const left = s => s.apples.length + (s.mouse ? 1 : 0);
  const free = (s, c, body) => c >= 0 && !s.walls[c] && c !== s.exit && c !== s.stone && !s.boxes.includes(c) && !body.includes(c) && !s.apples.includes(c);
  // what a step in direction d would do: '' (not allowed), 'go', 'eat', 'push', 'short', 'out' or 'break'
  function look(s, d) {
    if (s.out) return '';
    const c = NB[s.body[0]][d]; if (!(c >= 0)) return '';
    if (s.walls[c]) return s.snake === 2 && s.power ? 'break' : '';
    if (c === s.exit) return left(s) ? '' : 'out';
    const i = s.body.indexOf(c); if (i >= 0 && i < s.body.length - 1) return '';        // the tip of the tail moves away in time
    if (c === s.body.find(q => q !== s.body[0])) return '';                              // never straight back onto its own neck
    if (s.boxes.includes(c)) { const to = NB[c][d]; return free(s, to, s.body) && !(s.mouse && s.mouse.c === to) ? 'push' : ''; }
    if (c === s.stone && s.body.length > BASE) return 'short';                           // the blue stone: only the front three cells go on
    return s.apples.includes(c) || (s.mouse && s.mouse.c === c) ? 'eat' : 'go';
  }
  function step(s, d) {                    // gives a new state, or null if the step isn't allowed
    const what = look(s, d); if (!what) return null;
    const c = NB[s.body[0]][d], o = { ...s, walls: s.walls, moves: s.moves + 1 };
    if (what === 'out') { o.out = true; o.body = [c, ...s.body.slice(0, -1)]; return o; }
    if (what === 'break') { o.walls = s.walls.slice(); o.walls[c] = 0; o.power = 0; }
    if (what === 'push') o.boxes = s.boxes.map(b => b === c ? NB[c][d] : b);
    if (what === 'eat') { o.apples = s.apples.filter(a => a !== c); if (s.mouse && s.mouse.c === c) o.mouse = null; }
    if (what === 'short') { o.stone = -1; o.body = [c, ...s.body.slice(0, BASE - 1)]; }
    else o.body = [c, ...(what === 'eat' ? s.body : s.body.slice(0, -1))];              // eating: the tail stays where it is
    if (o.mouse) {                         // the mouse takes one step too, and turns round when its way is blocked
      let { c: m, d: md } = o.mouse, to = NB[m][md];
      if (!free(o, to, o.body)) { md = (md + 2) % 4; to = NB[m][md]; if (!free(o, to, o.body)) to = m; }
      o.mouse = { c: to, d: md };
    }
    return o;
  }
  const ways = s => [0, 1, 2, 3].filter(d => look(s, d));
  function heading(s) {                    // the way the snake looks: away from the first body cell that isn't under its head
    const h = s.body[0], n = s.body.find(c => c !== h); return NB[n].indexOf(h);
  }
  // Two-head: once per room the tail becomes the head
  const canTurn = s => s.snake === 1 && s.power > 0 && !s.out;
  const turnRound = s => canTurn(s) ? { ...s, body: s.body.slice().reverse(), power: 0, moves: s.moves + 1 } : null;
  // three buttons are enough: Start goes straight on, Up is up or left, Down is down or right
  function buttons(s) { const h = heading(s); return h % 2 ? { up: 0, start: h, down: 2 } : { up: 3, start: h, down: 1 }; }

  // ---- a run -------------------------------------------------------------------------------------------------------
  const hash = (...v) => { let h = 2166136261; for (const x of v) { h ^= x; h = Math.imul(h, 16777619); h ^= h >>> 13; h = Math.imul(h, 1540483477); h ^= h >>> 15; } return h >>> 0; };
  const RULES = { undos: 5, perRoom: 1, perfect: 1, maxUndos: 9, stoneEvery: 3 };   // steps back: at the start, for each room, for the fewest moves, at most; a blue stone in every third room
  const kindOf = r => (r[0].includes('o') ? 1 : 0) + (r[0].includes('m') ? 2 : 0);   // 0 plain, 1 boxes, 2 mouse, 3 both
  const stony = r => r[0].includes('s'), stoneIn = n => n % RULES.stoneEvery === 0;
  const food = r => r[0].split('a').length - 1 + (r[0].includes('m') ? 1 : 0);
  function kindFor(seed, n) {              // new things come one at a time
    if (n <= 3) return 0; if (n === 4) return 1; if (n === 7) return 2;                  // room 3 the blue stone, 4 boxes, 7 a mouse
    const pool = n < 7 ? [0, 1] : n < 9 ? [0, 1, 2] : [0, 1, 2, 3, 3]; return pool[hash(seed, n, 77) % pool.length];
  }
  // whole numbers only, so a watch picks the same rooms: 100000 = always gets stuck
  const target = (n, len) => Math.min(95000, 5000 * (n - 1) + 2200 * (len - BASE));  // how hard a room should be: deeper is harder, and so is a longer snake
  const newRun = (seed, snake = 0, daily = '') => ({ seed, snake, daily, n: 0, len: BASE, undos: RULES.undos, used: [], room: -1, turn: 0 });
  function pick(run, pool, len = run.len, n = run.n + 1) {       // the same seed, room number and length always give the same room
    const kind = kindFor(run.seed, n), t = target(n, len); let best = -1, bs = 1e9;
    for (const want of [kind, 1, 0, 2, 3]) {
      pool.forEach((r, i) => {
        if (kindOf(r) !== want || stony(r) !== stoneIn(n) || !par(r, len) || run.used.includes(i) || (n === 1 && food(r) > 2)) return;
        const sc = Math.abs(hard(r, len) * 10000 - t) + (hash(run.seed, n, i) % 1000) * 22; if (sc < bs) { bs = sc; best = i; }
      });
      if (best >= 0) break;
    }
    return { room: best, turn: hash(run.seed, n, 5) % 8 };
  }
  function nextRoom(run, pool) { const p = pick(run, pool); return { ...run, ...p, n: run.n + 1, used: [...run.used, p.room] }; }
  function cleared(run, pool, s) {         // the snake is out: it keeps its length, and gets take-backs
    const best = par(pool[run.room], run.len), perfect = !!best && s.moves <= best;
    return { ...run, len: Math.min(MAXLEN, s.body.length), perfect, best, undos: Math.min(RULES.maxUndos, run.undos + RULES.perRoom + (perfect ? RULES.perfect : 0)) };
  }

  Object.assign(E, { N, W, X, Y, NB, BASE, MAXLEN, RULES, parse, par, hard, enter, left, look, step, ways, heading, canTurn, turnRound, buttons, hash, kindOf, stony, stoneIn, food, kindFor, target, newRun, pick, nextRoom, cleared });
})(typeof module !== 'undefined' ? module.exports : (window.SlowSnake = {}));
