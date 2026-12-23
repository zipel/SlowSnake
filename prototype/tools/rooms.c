/* Makes rooms for Slow Snake and proves them solvable by trying every move, breadth first. The rules follow engine.js, written
   again on purpose: tools/test.js replays every solution in engine.js, so a mistake in either one shows up.
   usage: rooms <kind: 0 plain, 1 boxes, 2 mouse, 3 both; plus 4 for a blue stone> <seed> <seconds>
   prints: R grid firstDir mouseDir pars(16) difficulty(16), then S length path for each length that can be solved, and in
   stone rooms C length path: everything eaten first, then over the stone, then out */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <time.h>
enum { N = 37, MAXB = 23, L0 = 3, L1 = 18, CAP = 900000, HS = 1 << 21 };
static int nb[N][4], id[7][7], X[N], Y[N];
static uint64_t rs; static uint32_t rnd(void) { rs ^= rs << 13; rs ^= rs >> 7; rs ^= rs << 17; return (uint32_t)(rs >> 20); }
typedef union { struct { uint8_t b[MAXB], len, mask, box[3], mc, md; } s; uint64_t w[4]; } St;
typedef struct { uint8_t wall[N]; int ap[4], na, nbx, exit, hole, first, fd, m0, md0, stone; uint8_t box0[3]; } Room;
static int body_at(const St *a, int c, int n) { for (int i = 0; i < n; i++) if (a->s.b[i] == c) return 1; return 0; }
static int apple_at(const Room *r, int mask, int c) { for (int i = 0; i < r->na; i++) if (r->ap[i] == c && !(mask >> i & 1)) return i + 1; return 0; }
static int box_at(const Room *r, const St *a, int c) { for (int i = 0; i < r->nbx; i++) if (a->s.box[i] == c) return i + 1; return 0; }
static int stone_at(const Room *r, int mask, int c) { return c == r->stone && !(mask & 64); }      /* mask: bits 0-3 eaten apples, 64 stone used, 128 used after the last bite */
static int is_free(const Room *r, const St *a, int c) { return c >= 0 && !r->wall[c] && c != r->exit && !stone_at(r, a->s.mask, c) && !box_at(r, a, c) && !body_at(a, c, a->s.len) && !apple_at(r, a->s.mask, c); }
static int nopush;                                                          /* set: boxes stand still, to see if a room needs a push */
static int step(const Room *r, const St *a, int d, St *o) {               /* 0 not allowed, 1 moved, 2 out */
  int c = nb[a->s.b[0]][d]; if (c < 0 || r->wall[c]) return 0;
  int todo = (((1 << r->na) - 1) & ~a->s.mask) || a->s.mc != 255; if (c == r->exit) return todo ? 0 : 2;
  if (body_at(a, c, a->s.len - 1)) return 0;
  int bi = box_at(r, a, c), to = -1; if (bi) { if (nopush) return 0; to = nb[c][d]; if (!is_free(r, a, to) || a->s.mc == to) return 0; }
  int ea = apple_at(r, a->s.mask, c), em = a->s.mc == c, sh = stone_at(r, a->s.mask, c) && a->s.len > 3, nl = sh ? 3 : a->s.len + (ea || em); if (nl > MAXB) return 0;
  memset(o, 0, sizeof *o); o->s.b[0] = c; memcpy(o->s.b + 1, a->s.b, nl - 1); o->s.len = nl; o->s.mask = a->s.mask | (ea ? 1 << (ea - 1) : 0) | (sh ? (todo ? 64 : 192) : 0); o->s.mc = em ? 255 : a->s.mc; o->s.md = em ? 0 : a->s.md;
  memcpy(o->s.box, a->s.box, 3); if (bi) { o->s.box[bi - 1] = to; for (int i = 0; i < 2; i++) for (int j = 0; j < 2 - i; j++) if (j + 1 < r->nbx && o->s.box[j] > o->s.box[j + 1]) { uint8_t t = o->s.box[j]; o->s.box[j] = o->s.box[j + 1]; o->s.box[j + 1] = t; } }
  if (o->s.mc != 255) { int m = o->s.mc, md = o->s.md, t = nb[m][md]; if (!is_free(r, o, t)) { md = (md + 2) % 4; t = nb[m][md]; if (!is_free(r, o, t)) t = m; } o->s.mc = t; o->s.md = md; }
  return 1; }
static St *Q; static uint32_t *T, *P, *U; static uint8_t *V;
static uint32_t hs(const St *a) { uint64_t x = 0x9E3779B97F4A7C15ULL; for (int i = 0; i < 4; i++) { x ^= a->w[i]; x *= 0xff51afd7ed558ccdULL; x ^= x >> 32; } return (uint32_t)x & (HS - 1); }
static St start(const Room *r, int L) { St s; memset(&s, 0, sizeof s); s.s.b[0] = r->first; for (int i = 1; i < L; i++) s.s.b[i] = r->hole; s.s.len = L; memcpy(s.s.box, r->box0, 3); s.s.mc = r->m0; s.s.md = r->md0; return s; }
static int solve(const Room *r, int L, char *path, int clean) {            /* fewest moves, 0 = can't, -1 = gave up; clean: out short, over the stone after the last bite */
  uint32_t qh = 0, qt = 0; int res = 0; Q[0] = start(r, L); uint32_t i = hs(&Q[0]); T[i] = 1; U[0] = i; qt = 1;
  while (qh < qt && !res) { St s = Q[qh]; for (int d = 0; d < 4; d++) { St o; int k = step(r, &s, d, &o); if (!k) continue;
      if (k == 2 && clean && !(s.s.mask & 128)) continue;
      if (k == 2) { int n = 0; char t[256]; t[n++] = '0' + d; for (uint32_t q = qh; q; q = P[q]) if (n < 255) t[n++] = '0' + V[q]; for (int j = 0; j < n; j++) path[j] = t[n - 1 - j]; path[n] = 0; res = n; break; }
      i = hs(&o); while (T[i] && memcmp(&Q[T[i] - 1], &o, sizeof o)) i = (i + 1) & (HS - 1); if (T[i]) continue;
      if (qt >= CAP) { res = -1; break; } Q[qt] = o; P[qt] = qh; V[qt] = d; U[qt] = i; T[i] = ++qt; } qh++; }
  for (uint32_t j = 0; j < qt; j++) T[U[j]] = 0; return res; }
/* a careful computer player: heads for the nearest thing to eat, never cuts itself off on purpose, but doesn't plan a route */
static int nearest(const Room *r, const St *s, int *cut) {
  int dist[N], q[N], a = 0, b = 0, best = -1, todo = r->na - __builtin_popcount(s->s.mask & 15) + (s->s.mc != 255), all = todo, ex = 0; memset(dist, -1, sizeof dist); dist[s->s.b[0]] = 0; q[b++] = s->s.b[0];
  while (a < b) { int c = q[a++]; if (c == r->exit) { ex = 1; if (!all && best < 0) best = dist[c]; continue; } if (dist[c] && (apple_at(r, s->s.mask, c) || s->s.mc == c)) { todo--; if (best < 0) best = dist[c]; }
    for (int d = 0; d < 4; d++) { int n = nb[c][d]; if (n < 0 || dist[n] >= 0 || r->wall[n] || body_at(s, n, s->s.len - 1)) continue; if (box_at(r, s, n) && !is_free(r, s, nb[n][d])) continue; dist[n] = dist[c] + 1; q[b++] = n; } }
  *cut = todo > 0 || !ex; return best < 0 ? 60 : best; }
static int careful(const Room *r, int L) { St s = start(r, L); for (int t = 0; t < 90; t++) { int best = -1, bv = 1 << 30; St bo; for (int d = 0; d < 4; d++) { St o; int k = step(r, &s, d, &o), cut; if (!k) continue; if (k == 2) return 1;
      int v = nearest(r, &o, &cut); if (o.s.len > s.s.len) v = 0; v = v * 4 + (int)(rnd() % 6) + (cut ? 4000 : 0); if (v < bv) { bv = v; best = d; bo = o; } } if (best < 0) return 0; s = bo; } return 0; }
static int make(Room *r, int kind, int stone) { memset(r, 0, sizeof *r); r->m0 = 255; r->stone = -1; r->nbx = kind & 1 ? 1 + rnd() % 2 : 0; r->na = kind & 2 ? 1 + rnd() % 3 : 2 + rnd() % 3; int nw = 2 + rnd() % 6, sym = rnd() % 4; uint8_t used[N] = {0};
  for (int i = 0, g = 0; i < nw && g < 60; g++) { int c = rnd() % N; if (used[c]) continue; int m = sym < 2 ? N - 1 - c : sym == 2 ? id[Y[c]][6 - X[c]] : c; used[c] = r->wall[c] = 1; i++; if (!used[m]) { used[m] = r->wall[m] = 1; i++; } }
  int seen[N] = {0}, q[N], a = 0, b = 0, fl = 0; for (int c = 0; c < N; c++) if (!r->wall[c]) { fl++; if (!b) { q[b++] = c; seen[c] = 1; } } while (a < b) { int c = q[a++]; for (int d = 0; d < 4; d++) { int n = nb[c][d]; if (n >= 0 && !seen[n] && !r->wall[n]) { seen[n] = 1; q[b++] = n; } } } if (b != fl) return 0;
  int t = 0, c; do { c = rnd() % N; if (++t > 300) return 0; } while (used[c] || (nb[c][0] >= 0 && nb[c][1] >= 0 && nb[c][2] >= 0 && nb[c][3] >= 0)); r->hole = c; used[c] = 1;   /* the hole is on the rim */
  t = 0; do { r->fd = rnd() % 4; c = nb[r->hole][r->fd]; if (++t > 40) return 0; } while (c < 0 || used[c]); r->first = c; used[c] = 1;
#define FAR(p, q, k) (abs(X[p] - X[q]) + abs(Y[p] - Y[q]) >= (k))
  t = 0; do { c = rnd() % N; if (++t > 300) return 0; } while (used[c] || !FAR(c, r->first, 3)); r->exit = c; used[c] = 1;
  for (int i = 0; i < r->na; i++) { t = 0; do { c = rnd() % N; if (++t > 300) return 0; } while (used[c] || !FAR(c, r->first, 2)); r->ap[i] = c; used[c] = 1; }
  if (stone) { t = 0; do { c = rnd() % N; if (++t > 300) return 0; } while (used[c] || !FAR(c, r->first, 2)); r->stone = c; used[c] = 1; }
  for (int i = 0; i < r->nbx; i++) { t = 0; do { c = rnd() % N; if (++t > 300) return 0; } while (used[c]); r->box0[i] = c; used[c] = 1; } if (r->nbx == 2 && r->box0[0] > r->box0[1]) { uint8_t z = r->box0[0]; r->box0[0] = r->box0[1]; r->box0[1] = z; }
  if (kind & 2) { t = 0; do { c = rnd() % N; if (++t > 300) return 0; } while (used[c] || !FAR(c, r->first, 3)); r->m0 = c; r->md0 = rnd() % 4; used[c] = 1; int n = nb[c][r->md0], p = nb[c][(r->md0 + 2) % 4]; if ((n < 0 || used[n]) && (p < 0 || used[p])) return 0; }
  return 1; }
int main(int argc, char **argv) { int kind = atoi(argv[1]) & 3, stone = atoi(argv[1]) >> 2; double lim = atof(argv[3]); rs = 88172645463325252ULL ^ ((uint64_t)atoi(argv[2]) * 0x9E3779B97F4A7C15ULL); for (int i = 0; i < 30; i++) rnd();
  const int rows[] = {3, 5, 7, 7, 7, 5, 3}; int n = 0; memset(id, -1, sizeof id); for (int y = 0; y < 7; y++) for (int x = (7 - rows[y]) / 2; x < (7 + rows[y]) / 2; x++) { X[n] = x; Y[n] = y; id[y][x] = n++; }
  const int dx[] = {0, 1, 0, -1}, dy[] = {-1, 0, 1, 0}; for (int c = 0; c < N; c++) for (int d = 0; d < 4; d++) { int x = X[c] + dx[d], y = Y[c] + dy[d]; nb[c][d] = x < 0 || y < 0 || x > 6 || y > 6 ? -1 : id[y][x]; }
  Q = malloc(sizeof(St) * (CAP + 8)); P = malloc(4 * (CAP + 8)); U = malloc(4 * (CAP + 8)); V = malloc(CAP + 8); T = calloc(HS, 4);
  const char *D62 = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"; int tried = 0, kept = 0; clock_t t0 = clock();
  while ((double)(clock() - t0) / CLOCKS_PER_SEC < lim) { Room r; if (!make(&r, kind, stone)) continue; tried++; static char path[L1 + 1][256], cl[L1 + 1][256]; char pars[17] = "0000000000000000", hard[17] = "9999999999999999"; int top = 0;
    int probe = (int[]){5, 8, 11, 14, 17}[rnd() % 5]; if (solve(&r, probe, path[probe], 0) <= 0) continue;
    if (stone) { int ok = 1; for (int i = 0; ok && i <= L1 - L0; i++) { int L = L0 + (i * 7 + 9) % (L1 - L0 + 1), m = solve(&r, L, cl[L], 1); ok = m > 0 && m <= 45; if (ok && i == 0) ok = m >= solve(&r, L, path[L], 0) + 2; } if (!ok) continue; }   /* reachable for every length, but not simply on the way */                          /* look for rooms that suit long snakes too */
    for (int L = L0; L <= L1; L++) { path[L][0] = 0; int m = solve(&r, L, path[L], 0); if (m <= 0 || m > 45) { path[L][0] = 0; continue; } int ok = 0; for (int j = 0; j < 40; j++) ok += careful(&r, L); pars[L - L0] = D62[m]; int h = (40 - ok) / 4; hard[L - L0] = '0' + (h > 9 ? 9 : h); top = L; }
    if (!top) continue;
    if (r.nbx) { int same = 0; char tmp[256]; nopush = 1; for (int L = 5; L <= 11; L += 6) { int m = solve(&r, L, tmp, 0); if (m > 0 && path[L][0] && m < (int)strlen(path[L]) + 4) same = 1; } nopush = 0; if (same) continue; }   /* the box has to matter */
    kept++; char g[N + 1]; for (int c = 0; c < N; c++) g[c] = r.wall[c] ? '#' : '.'; for (int i = 0; i < r.na; i++) g[r.ap[i]] = 'a'; for (int i = 0; i < r.nbx; i++) g[r.box0[i]] = 'o'; if (r.m0 != 255) g[r.m0] = 'm'; if (stone) g[r.stone] = 's'; g[r.hole] = 'E'; g[r.exit] = 'X'; g[N] = 0;
    printf("R %s %d %d %s %s\n", g, r.fd, r.m0 == 255 ? 0 : r.md0, pars, hard); for (int L = L0; L <= L1; L++) if (path[L][0]) printf("S %d %s\n", L, path[L]); if (stone) for (int L = L0; L <= L1; L++) printf("C %d %s\n", L, cl[L]); }
  fprintf(stderr, "kind %s seed %s: tried %d, kept %d\n", argv[1], argv[2], tried, kept); return 0; }
