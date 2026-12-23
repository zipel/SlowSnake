/* Packs prototype/src/rooms.js for the watch and writes the data for its unit tests. Run: node tools/pack-rooms.js
   resources/rooms/rooms0.json to rooms7.json, one per kind (0 plain, 1 boxes, 2 mouse, 3 both, plus 4 with a blue stone):
   [number of the first room, base64]. A room is 35 bytes: 14 for 37 cells of 3 bits, 1 for the way out of the hole (2 bits),
   the way the mouse looks (2) and the number of things to eat (4), 12 for the fewest moves for lengths 3 to 18 (6 bits
   each), 8 for the difficulty (4 bits each). Lowest bit first. */
const fs = require('fs'), path = require('path'), E = require('../prototype/src/engine.js'), { ROOMS } = require('../prototype/src/rooms.js');
const root = path.join(__dirname, '..'), CODE = '.#oamEXs';
function pack(r, len) {
  const b = Buffer.alloc(35), put = (at, bits, v) => { for (let i = 0; i < bits; i++) if (v >> i & 1) b[(at + i) >> 3] |= 1 << ((at + i) & 7); };
  [...r[0]].forEach((ch, c) => put(c * 3, 3, CODE.indexOf(ch))); put(112, 2, r[1]); put(114, 2, r[2]); put(116, 4, E.food(r));
  for (let L = 3; L <= 18; L++) { put(120 + (L - 3) * 6, 6, E.par(r, L)); put(216 + (L - 3) * 4, 4, E.hard(r, L)); } return b;
}
const kind = r => E.kindOf(r) + (E.stony(r) ? 4 : 0); let xml = '';
for (let k = 0; k < 8; k++) {
  const list = ROOMS.map((r, i) => [r, i]).filter(q => kind(q[0]) === k); list.forEach((q, j) => { if (q[1] !== list[0][1] + j) throw new Error('rooms of one kind must follow each other'); });
  fs.writeFileSync(path.join(root, 'resources/rooms', `rooms${k}.json`), JSON.stringify([list[0][1], Buffer.concat(list.map(q => pack(q[0]))).toString('base64')]) + '\n');
  xml += `    <jsonData id="Rooms${k}" filename="rooms${k}.json" />\n`;
}
fs.writeFileSync(path.join(root, 'resources/rooms/rooms.xml'), `<!-- Made by tools/pack-rooms.js -->\n<resources>\n${xml}</resources>\n`);

// ---- what the prototype does, for source/Tests.mc -----------------------------------------------------------------------
let rs = 99; const rnd = n => { rs = (Math.imul(rs, 1103515245) + 12345) & 0x7fffffff; return (rs >> 8) % n; };
const MOD = 1000003, add = (a, v) => (a * 31 + v + 100) % MOD;
const sum = (a, s) => { for (const v of [...s.body, -1, ...s.boxes, -1, ...s.apples, -1, s.mouse ? s.mouse.c : -1, s.mouse ? s.mouse.d : 0, s.stone, s.power, s.moves, s.out ? 1 : 0]) a = add(a, v); return a; };
const rooms = Array.from({ length: 8 }, (_, k) => ROOMS.filter(r => kind(r) === k).reduce((a, r) => { const q = E.parse(r, 5); for (let c = 0; c < E.N; c++) a = add(a, q.walls[c]); return [...q.boxes, ...q.apples, q.mouse ? q.mouse.c * 4 + q.mouse.d : -1, q.stone, q.hole, q.exit, q.first, E.par(r, 9), E.hard(r, 14)].reduce(add, a); }, 7));
const hashes = [[1, 2, 3], [20261223, 5, 77], [2147483647, 24, 872], [0, 0, 0]].map(v => [...v, String(E.hash(...v))]);
const picks = [20261223, 7, 1234567, 2000000011, 31337, 5].map(seed => { let run = E.newRun(seed), o = [seed]; for (let i = 0; i < 24; i++) { run = E.nextRoom(run, ROOMS); o.push(run.room * 8 + run.turn); run = { ...run, len: run.n % 3 ? Math.min(18, run.len + 3) : 3 }; } return o; });
const walks = []; while (walks.length < 96) {          // random games: every step of the watch has to match
  const i = rnd(ROOMS.length), k = rnd(8), len = 3 + rnd(16), snake = rnd(3); let s = E.enter(E.parse(ROOMS[i], k), len, snake), p = '', a = sum(1, s);
  for (let t = 0; t < 40 && !s.out; t++) {
    if (E.canTurn(s) && rnd(12) === 0) { s = E.turnRound(s); p += 'T'; } else { const w = E.ways(s); if (!w.length) break; let d = w[rnd(w.length)]; const good = w.filter(q => ['eat', 'push', 'short', 'out', 'break'].includes(E.look(s, q))); if (good.length) d = good[rnd(good.length)]; s = E.step(s, d); p += d; }
    a = sum(a, s); a = add(a, E.ways(s).reduce((x, d) => x + (1 << d), 0)); }
  if (p.length > 5) walks.push([i, k, len, snake, p, a]);
}
const sols = {}; for (const l of fs.readFileSync(path.join(root, 'prototype/tools/solutions.txt'), 'utf8').trim().split('\n')) { const [i, what, L, p] = l.split(' '); if (what === (E.stony(ROOMS[i]) ? 'C' : 'S') && +L === 3 + (i * 5) % 16) sols[i] = [+i, +L, p]; }
fs.writeFileSync(path.join(root, 'resources-test/vectors.json'), JSON.stringify({ hashes, picks, rooms, walks }) + '\n');
fs.writeFileSync(path.join(root, 'resources-test/solutions.json'), JSON.stringify(Object.values(sols).filter((_, j) => j % 9 === 0)) + '\n');
fs.writeFileSync(path.join(root, 'resources-test/tests.xml'), '<!-- Made by tools/pack-rooms.js, only in test builds -->\n<resources>\n    <jsonData id="Vectors" filename="vectors.json" />\n    <jsonData id="Solutions" filename="solutions.json" />\n    <jsonData id="Demo" filename="demo.json" />\n</resources>\n');
// for Demo.mc: room number to show, room, turn, length, snake, steps
const show = [[3, 1, 0, 0], [4, 0, 1, 0], [7, 0, 0, 1], [12, 1, 1, 1], [18, 1, 0, 1], [21, 1, 1, 0]].map(([n, ...want], j) => { const s = Object.values(sols).find(([i, L]) => i % 7 === j && L > 7 && L < 13 && [E.stony(ROOMS[i]), ROOMS[i][0].includes('o'), ROOMS[i][0].includes('m')].every((q, k) => +q === want[k])); return [n, s[0], j, s[1], j % 3, s[2]]; });
fs.writeFileSync(path.join(root, 'resources-test/demo.json'), JSON.stringify(show) + '\n');
const kinds = walks.flatMap(w => { let s = E.enter(E.parse(ROOMS[w[0]], w[1]), w[2], w[3]); return [...w[4]].map(ch => { const q = ch === 'T' ? 'turn' : E.look(s, +ch); s = ch === 'T' ? E.turnRound(s) : E.step(s, +ch); return q; }); }).reduce((o, q) => (o[q] = (o[q] || 0) + 1, o), {});
console.log('packed', ROOMS.length, 'rooms;', walks.length, 'walks with', JSON.stringify(kinds), ';', Object.values(sols).filter((_, j) => j % 9 === 0).length, 'solutions');
