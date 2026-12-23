/* Plays many runs with a computer player, to tune how long a run lasts and whether the blue stone matters.
   Run: node tools/simulate.js <stone: never, early or late> <plan ahead: positions looked at> <runs>
   early: goes for the stone at once; late: only after the last bite, the way it helps most.
   The player plans only as far as its budget reaches, takes steps back when stuck, and never repeats a step that failed. */
const E = require('../src/engine.js'), { ROOMS } = require('../src/rooms.js');
const [use, budget, runs] = [process.argv[2] || 'late', +process.argv[3] || 60, +process.argv[4] || 100];
if (process.env.RULES) Object.assign(E.RULES, JSON.parse(process.env.RULES));       // to try other numbers: RULES='{"undos":6}' node tools/simulate.js ...
let rs = 12345; const rnd = () => (rs = (Math.imul(rs, 1103515245) + 12345) & 0x7fffffff) / 0x7fffffff;

function reach(s) {                        // distance to the nearest thing to eat (or the exit), and whether something is cut off
  const dist = Array(E.N).fill(-1), q = [s.body[0]], solid = new Set(s.body.slice(0, -1)); dist[q[0]] = 0; let best = 60, todo = E.left(s), out = false; const all = todo;
  const stone = s.stone >= 0 && s.body.length > E.BASE && (use === 'early' || (use === 'late' && !todo)); let hit = 0;
  for (let a = 0; a < q.length; a++) {
    const c = q[a]; if (stone && c === s.stone && dist[c]) { hit = dist[c]; }
    if (c === s.exit) { out = true; if (!all) best = Math.min(best, dist[c]); continue; }
    if (dist[c] && (s.apples.includes(c) || (s.mouse && s.mouse.c === c))) { todo--; best = Math.min(best, dist[c]); }
    for (const n of E.NB[c]) if (n >= 0 && dist[n] < 0 && !s.walls[n] && !solid.has(n)) { dist[n] = dist[c] + 1; q.push(n); }
  }
  return { best: hit || best, cut: todo > 0 || !out };
}
const key = s => s.body.join() + s.boxes + '|' + s.apples + '|' + (s.mouse ? s.mouse.c * 4 + s.mouse.d : '');
function plan(s, bad) {                    // looks at up to `budget` positions and returns the first step towards the best one
  let q = [{ s, first: -1, d: 0 }], best = null, fallback = -1, seen = new Set([key(s)]), looked = 0;
  for (let a = 0; a < q.length && looked < budget; a++) {
    const ways = E.ways(q[a].s); if (a === 0) ways.sort(() => rnd() - 0.5);
    for (const d of ways) {
      const o = E.step(q[a].s, d), first = a ? q[a].first : d; if (!a && bad.has(key(o))) continue;
      if (o.out && use === 'late' && o.stone >= 0 && o.body.length > E.BASE && !E.left(o)) { fallback = fallback < 0 ? first : fallback; continue; }
      if (o.out) return first;
      const k = key(o); if (seen.has(k)) continue; seen.add(k); looked++;
      const r = reach(o), v = -40 * (E.left(s) - E.left(o)) + r.best + (r.cut ? 200 : 0) + (E.ways(o).length ? 0 : 500) + (s.stone >= 0 && o.stone < 0 ? (use === 'never' ? 300 : use === 'late' && E.left(o) ? 100 : -60) : 0) + q[a].d * 0.2 + rnd() * 1.5;
      if (!best || v < best.v) best = { v, first }; q.push({ s: o, first, d: q[a].d + 1 });
    }
  }
  return best && !(fallback >= 0 && best.v > 60) ? best.first : fallback >= 0 ? fallback : best ? best.first : -1;
}
const res = { rooms: [], stones: 0, chances: 0, perfect: 0, cleared: 0, back: 0, moves: 0 };
for (let i = 0; i < runs; i++) {
  let run = E.newRun(1000 + i), dead = false;
  while (!dead && run.n < 60) {
    run = E.nextRoom(run, ROOMS); let s = E.enter(E.parse(ROOMS[run.room], run.turn), run.len), hist = [], bad = new Set(), tries = 0;
    while (!s.out) {
      const d = s.moves < 80 && tries < 400 ? plan(s, bad) : -1; tries++;
      if (d >= 0) { hist.push(s); s = E.step(s, d); res.moves++; continue; }
      if (!run.undos || !hist.length) { dead = true; break; }
      bad.add(key(s)); run.undos--; res.back++; s = hist.pop();
    }
    if (dead) break; if (E.stoneIn(run.n)) { res.chances++; if (s.stone < 0) res.stones++; }
    run = E.cleared(run, ROOMS, s); res.cleared++; res.perfect += run.perfect ? 1 : 0; 
  }
  res.rooms.push(run.n);
}
const med = a => a.slice().sort((x, y) => x - y)[a.length >> 1], avg = a => a.reduce((x, y) => x + y, 0) / a.length;
console.log(`stone ${use.padEnd(5)}, plans ${String(budget).padStart(4)}: room ${med(res.rooms)} (middle), ${avg(res.rooms).toFixed(1)} average | stone used in ${(100 * res.stones / Math.max(1, res.chances)).toFixed(0)}% of its rooms | fewest moves in ${(100 * res.perfect / res.cleared).toFixed(0)}% of rooms | ${(res.moves / res.cleared).toFixed(0)} steps a room`);
