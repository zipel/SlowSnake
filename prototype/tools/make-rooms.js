/* Makes src/rooms.js: compiles rooms.c, runs it in parallel, and keeps a varied set. Run: node tools/make-rooms.js [seconds] */
const fs = require('fs'), os = require('os'), path = require('path'), { execFileSync, spawn } = require('child_process');
const secs = +process.argv[2] || 36, WANT = [150, 80], dir = fs.mkdtempSync(path.join(os.tmpdir(), 'rooms-')), bin = path.join(dir, 'rooms');
execFileSync('clang', ['-O2', '-Wall', '-o', bin, path.join(__dirname, 'rooms.c')], { stdio: 'inherit' });
const run = (kind, seed, secs) => new Promise(ok => { let out = ''; const p = spawn(bin, [kind, seed, secs], { stdio: ['ignore', 'pipe', 'inherit'] }); p.stdout.on('data', d => out += d); p.on('close', () => ok({ kind, out })); });
(async () => {
  const jobs = await Promise.all([[0, 12], [1, 24], [2, 12], [3, 24], [4, 36], [5, 36], [5, 36], [6, 36], [7, 36], [7, 36]].map(([k, t], i) => run(k, 100 + i, t / 36 * secs))), all = [[], [], [], [], [], [], [], []], seen = new Set();
  for (const { kind, out } of jobs) { let cur = null; for (const l of out.split('\n')) { const f = l.split(' ');
      if (f[0] === 'R') { cur = { r: [f[1], +f[2], +f[3], f[4], f[5]], s: [] }; if (!seen.has(f[1])) { seen.add(f[1]); all[kind].push(cur); } } else if (f[0] === 'S' || f[0] === 'C') cur.s.push(f.join(' ')); } }
  const D62 = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz', kept = [];
  all.forEach((rooms, kind) => {            // fill every pair of length and difficulty evenly, so any run finds a fitting room
    const want = WANT[kind >> 2], got = {}, pick = [], cells = q => [...q.r[4]].map((h, i) => q.r[3][i] === '0' ? null : i + ':' + h).filter(Boolean);
    const good = rooms.filter(q => { const m = D62.indexOf(q.r[3][3]); return q.r[3].indexOf('0') < 0 && (kind % 4 === 0 || m >= 9) && m <= 34; });
    for (let cap = 1; pick.length < want && cap < 60; cap++) for (const q of good) { if (pick.length >= want) break; if (q.used) continue; if (cells(q).some(c => (got[c] || 0) < cap && c[c.length - 1] !== '0') || (cap % 3 === 0 && q.r[4][0] === '0' && (got['0:0'] || 0) < cap)) { q.used = 1; pick.push(q); cells(q).forEach(c => got[c] = (got[c] || 0) + 1); } }
    console.log(`kind ${kind}: ${rooms.length} made, ${good.length} good, ${pick.length} kept`); kept.push(...pick);
  });
  const here = path.join(__dirname, '..', 'src');
  fs.writeFileSync(path.join(here, 'rooms.js'), `/* Made by tools/make-rooms.js. ${kept.length} rooms, each proven solvable for every snake length from 3 to 18. Format: see engine.js. */\n(function (E) { E.ROOMS = [\n${kept.map(q => JSON.stringify(q.r)).join(',\n')}\n]; })(typeof module !== 'undefined' ? module.exports : window.SlowSnake);\n`);
  fs.writeFileSync(path.join(__dirname, 'solutions.txt'), kept.map((q, i) => q.s.map(s => i + ' ' + s).join('\n')).join('\n') + '\n');
  fs.rmSync(dir, { recursive: true });
})();
