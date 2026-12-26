/* Deflate as small as it gets, for files that are packed once and unpacked by everybody (world_tight.py). zlib takes the first good match; here every match is known and the cheapest way through a block is taken, with the prices of its own code, again and again until it gets no smaller (RFC 1951, no code from elsewhere). What comes out any inflate reads. */
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
typedef unsigned char u8; typedef uint16_t u16; typedef uint32_t u32; typedef uint64_t u64;
enum { WIN = 32768, MOST = 258, NL = 286, ND = 30 };
static const int LB[29] = {3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258}, LX[29] = {0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0};
static const int DB[30] = {1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577}, DX[30] = {0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13};
static u8 LS[MOST + 1], DS[WIN + 1];
static void tables(void) { for (int l = 3, s = 0; l <= MOST; l++) { while (s < 28 && LB[s + 1] <= l) s++; LS[l] = s; } for (int d = 1, s = 0; d <= WIN; d++) { while (s < 29 && DB[s + 1] <= d) s++; DS[d] = s; } }

/* what a block says: tokens (len 0: the byte itself), its counts */
typedef struct { u16 *len, *dist; size_t n, room; } Text;
typedef struct { u32 l[NL], d[ND]; } Count;
static void put(Text *t, int len, int dist) { if (t->n == t->room) { t->room = t->room ? t->room * 2 : 4096; t->len = realloc(t->len, t->room * 2); t->dist = realloc(t->dist, t->room * 2); } t->len[t->n] = len; t->dist[t->n++] = dist; }
static void count(const Text *t, size_t a, size_t b, Count *c) { memset(c, 0, sizeof *c); for (size_t i = a; i < b; i++) if (t->len[i]) { c->l[257 + LS[t->len[i]]]++; c->d[DS[t->dist[i]]]++; } else c->l[t->dist[i]]++; c->l[256] = 1; }

/* the best code no longer than `most` bits: coins are merged level by level, then counted back */
static void code(const u32 *f, int n, int most, u8 *out) {
    int s[NL], m = 0; memset(out, 0, n); for (int i = 0; i < n; i++) if (f[i]) s[m++] = i;
    if (!m) return; if (m == 1) { out[s[0]] = 1; return; }
    for (int i = 1; i < m; i++) { int q = s[i], j = i; while (j && f[s[j - 1]] > f[q]) { s[j] = s[j - 1]; j--; } s[j] = q; }
    static __thread u64 w[16][2 * NL]; static __thread u8 leaf[16][2 * NL]; int k[16];
    for (int i = 0; i < m; i++) { w[1][i] = f[s[i]]; leaf[1][i] = 1; } k[1] = m;
    for (int l = 2; l <= most; l++) { int a = 0, p = 0, q = 0, np = k[l - 1] / 2; while (a < m || p < np) { u64 x = p < np ? w[l - 1][2 * p] + w[l - 1][2 * p + 1] : ~0ull; if (a < m && f[s[a]] <= x) { w[l][q] = f[s[a++]]; leaf[l][q++] = 1; } else { w[l][q] = x; leaf[l][q++] = 0; p++; } } k[l] = q; }
    for (int l = most, take = 2 * m - 2; l && take; l--) { int a = 0, p = 0; for (int i = 0; i < take; i++) { if (leaf[l][i]) a++; else p++; } for (int i = 0; i < a; i++) out[s[i]]++; take = 2 * p; }
}

typedef struct { u8 *b; size_t n, room; u64 hold; int held; } Bits;
static void bits(Bits *o, u32 v, int n) { o->hold |= (u64)v << o->held; o->held += n; while (o->held >= 8) { if (o->n == o->room) { o->room = o->room ? o->room * 2 : 65536; o->b = realloc(o->b, o->room); } o->b[o->n++] = o->hold; o->hold >>= 8; o->held -= 8; } }
static void words(const u8 *len, int n, u16 *w) { int c = 0; for (int l = 1; l < 16; l++) { c <<= 1; for (int i = 0; i < n; i++) if (len[i] == l) { int r = 0; for (int j = 0; j < l; j++) r |= (c >> j & 1) << (l - 1 - j); w[i] = r; c++; } } }

/* the two codes at the head of a block; runs are written shorter where that pays (three ways, on or off) */
static int head(const u8 *l, const u8 *d, int how, Bits *o) {
    static const u8 order[19] = {16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15}; u8 a[NL + ND], sym[NL + ND], ex[NL + ND], cl[19]; u32 f[19] = {0}; int nl = NL, nd = ND, n = 0; while (nl > 257 && !l[nl - 1]) nl--; while (nd > 1 && !d[nd - 1]) nd--;
    memcpy(a, l, nl); memcpy(a + nl, d, nd); int all = nl + nd;
    for (int i = 0; i < all;) { int v = a[i], r = 1; while (i + r < all && a[i + r] == v) r++; i += r;
        if (!v) { while (r >= 11 && how & 1) { int t = r > 138 ? 138 : r; sym[n] = 18; ex[n++] = t - 11; r -= t; } while (r >= 3 && how & 2) { int t = r > 10 ? 10 : r; sym[n] = 17; ex[n++] = t - 3; r -= t; } }
        else if (how & 4 && r >= 4) { sym[n] = v; ex[n++] = 0; r--; while (r >= 3) { int t = r > 6 ? 6 : r; if (r == 7) t = 4; if (r == 8) t = 5; sym[n] = 16; ex[n++] = t - 3; r -= t; } }
        while (r--) { sym[n] = v; ex[n++] = 0; } }
    for (int i = 0; i < n; i++) f[sym[i]]++; code(f, 19, 7, cl); int nc = 19; while (nc > 4 && !cl[order[nc - 1]]) nc--;
    int size = 14 + nc * 3; for (int i = 0; i < n; i++) size += cl[sym[i]] + (sym[i] == 16 ? 2 : sym[i] == 17 ? 3 : sym[i] == 18 ? 7 : 0);
    if (o) { u16 w[19] = {0}; words(cl, 19, w); bits(o, nl - 257, 5); bits(o, nd - 1, 5); bits(o, nc - 4, 4); for (int i = 0; i < nc; i++) bits(o, cl[order[i]], 3); for (int i = 0; i < n; i++) { bits(o, w[sym[i]], cl[sym[i]]); if (sym[i] > 15) bits(o, ex[i], sym[i] == 16 ? 2 : sym[i] == 17 ? 3 : 7); } }
    return size;
}
/* counts made even over runs of nearly equal ones: the code gets a little worse, its head shorter */
static void even(u32 *f, int n) { for (int i = 0; i < n;) { int j = i + 1; u64 s = f[i]; while (j < n && f[j] && f[i] && llabs((long long)f[j] - (long long)(s / (j - i))) * 8 <= (long long)(s / (j - i)) + 8) s += f[j++]; if (j - i >= 4 && f[i]) { u32 v = (s + (j - i) / 2) / (j - i); if (!v) v = 1; for (int k = i; k < j; k++) f[k] = v; } i = j; } }
static double size_of(const Count *c, u8 *l, u8 *d, int *how) {
    double best = 1e300; for (int e = 0; e < 2; e++) { Count q = *c; if (e) { even(q.l, NL); even(q.d, ND); } u8 a[NL], b[ND]; code(q.l, NL, 15, a); code(q.d, ND, 15, b); double body = 0; for (int i = 0; i < NL; i++) body += (double)c->l[i] * (a[i] + (i > 256 ? LX[i - 257] : 0)); for (int i = 0; i < ND; i++) body += (double)c->d[i] * (b[i] + DX[i]);
        for (int h = 0; h < 8; h++) { double s = 3 + body + head(a, b, h, 0); if (s < best) { best = s; if (l) { memcpy(l, a, NL); memcpy(d, b, ND); *how = h; } } } }
    return best;
}

/* every match: for each place the lengths at which the nearest distance grows */
typedef struct { u32 *at; u16 *len, *dist; size_t n, room; } Found;
static void find(const u8 *s, size_t n, Found *F, int depth) {
    int *last = malloc(sizeof(int) << 16), *prev = malloc(sizeof(int) * (n + 1)); memset(last, 255, sizeof(int) << 16); F->at = malloc(4 * (n + 1));
    for (size_t i = 0; i < n; i++) {
        F->at[i] = F->n; if (i + 3 > n) continue; u32 h = (s[i] | s[i + 1] << 8 | s[i + 2] << 16) * 2654435761u >> 16; int best = 2, most = n - i < MOST ? n - i : MOST, left = depth;
        for (int p = last[h]; p >= 0 && i - p <= WIN && left--; p = prev[p]) if (s[p + best] == s[i + best] && s[p] == s[i] && s[p + 1] == s[i + 1]) { int k = 0; while (k < most && s[p + k] == s[i + k]) k++; if (k > best) { if (F->n == F->room) { F->room = F->room ? F->room * 2 : 1 << 16; F->len = realloc(F->len, F->room * 2); F->dist = realloc(F->dist, F->room * 2); } F->len[F->n] = k; F->dist[F->n++] = i - p; best = k; if (k == most) break; } }
        prev[i] = last[h]; last[h] = i;
    }
    F->at[n] = F->n; free(last); free(prev);
}
typedef struct { double l[NL], d[ND]; } Price;
static void price(const double *l, const double *d, Price *p) { double a = 0, b = 0; for (int i = 0; i < NL; i++) a += l[i]; for (int i = 0; i < ND; i++) b += d[i]; a = log2(a > 0 ? a : 1); b = log2(b > 0 ? b : 1); for (int i = 0; i < NL; i++) p->l[i] = l[i] > 0 ? a - log2(l[i]) : a + 1; for (int i = 0; i < ND; i++) p->d[i] = d[i] > 0 ? b - log2(d[i]) : b + 1; }
/* the cheapest way from a to b at these prices */
static void way(const u8 *s, size_t a, size_t b, const Found *F, const Price *p, Text *t, float *cost, u16 *len, u16 *dist) {
    size_t n = b - a; double L[MOST + 1]; for (int l = 3; l <= MOST; l++) L[l] = p->l[257 + LS[l]] + LX[LS[l]]; double D[ND]; for (int i = 0; i < ND; i++) D[i] = p->d[i] + DX[i];
    for (size_t i = 0; i <= n; i++) cost[i] = 1e30f; cost[0] = 0;
    for (size_t i = 0; i < n; i++) { if ((i & 4095) == 0 && i) { float m = cost[i]; for (size_t j = i; j <= n && j <= i + MOST; j++) if (cost[j] < 1e29f) cost[j] -= m; }
        float c = cost[i], q = c + p->l[s[a + i]]; if (q < cost[i + 1]) { cost[i + 1] = q; len[i + 1] = 0; dist[i + 1] = s[a + i]; } int l = 3;
        for (u32 k = F->at[a + i]; k < F->at[a + i + 1]; k++) { double e = c + D[DS[F->dist[k]]]; int m = F->len[k]; if ((size_t)m > n - i) m = n - i; for (; l <= m; l++) { float x = e + L[l]; if (x < cost[i + l]) { cost[i + l] = x; len[i + l] = l; dist[i + l] = F->dist[k]; } } } }
    size_t k = 0; for (size_t i = n; i;) { cost[k++] = i; i -= len[i] ? len[i] : 1; } t->n = 0; while (k--) { size_t i = (size_t)cost[k]; put(t, len[i], dist[i]); }
}
static u32 dice = 1; static u32 roll(void) { dice = dice * 1664525u + 1013904223u; return dice >> 8; }
static double best_way(const u8 *s, size_t a, size_t b, const Found *F, const Count *from, int rounds, Text *best, float *cost, u16 *len, u16 *dist) {
    double fl[NL], fd[ND], least = 1e300, was = 0; Text t = {0}; Price p; for (int i = 0; i < NL; i++) fl[i] = from->l[i]; for (int i = 0; i < ND; i++) fd[i] = from->d[i]; int still = 0, wild = 0; double bl[NL], bd[ND]; memcpy(bl, fl, sizeof fl); memcpy(bd, fd, sizeof fd);
    for (int r = 0; r < rounds; r++) { price(fl, fd, &p); way(s, a, b, F, &p, &t, cost, len, dist); Count c; count(&t, 0, t.n, &c); double z = size_of(&c, 0, 0, 0);
        for (int i = 0; i < NL; i++) fl[i] = wild ? (c.l[i] + .5 * fl[i]) / 1.5 : c.l[i]; for (int i = 0; i < ND; i++) fd[i] = wild ? (c.d[i] + .5 * fd[i]) / 1.5 : c.d[i];
        if (z < least) { least = z; best->n = 0; for (size_t i = 0; i < t.n; i++) put(best, t.len[i], t.dist[i]); for (int i = 0; i < NL; i++) bl[i] = c.l[i]; for (int i = 0; i < ND; i++) bd[i] = c.d[i]; }
        still = fabs(z - was) < 1 ? still + 1 : 0; was = z;
        if (still && r > 3) { memcpy(fl, bl, sizeof fl); memcpy(fd, bd, sizeof fd); for (int i = 0; i < NL; i++) if (roll() % 3 == 0) fl[i] = fl[roll() % NL]; for (int i = 0; i < ND; i++) if (roll() % 3 == 0) fd[i] = fd[roll() % ND]; fl[256] = 1; wild = 1; still = 0; } }
    free(t.len); free(t.dist); return least;
}
static double part(const Text *t, size_t a, size_t b) { Count c; count(t, a, b, &c); return size_of(&c, 0, 0, 0); }
/* where a new code pays */
static void split(const Text *t, size_t a, size_t b, size_t *cut, int *n, int most) {
    if (b - a < 64 || *n >= most) return; double whole = part(t, a, b), least = 1e300; size_t lo = a + 1, hi = b, at = a;
    while (hi - lo > 8) { size_t q = 0; double m = 1e300; size_t step = (hi - lo) / 17; if (!step) step = 1; for (int i = 1; i <= 16; i++) { size_t x = lo + step * i; if (x >= hi) break; double z = part(t, a, x) + part(t, x, b); if (z < m) { m = z; q = x; } } if (m >= least) break; least = m; at = q; lo = q > lo + step ? q - step : lo; hi = q + step < hi ? q + step : hi; }
    if (least >= whole || at <= a || at >= b) return; split(t, a, at, cut, n, most); if (*n < most) { cut[(*n)++] = at; split(t, at, b, cut, n, most); }
}
size_t tight(const u8 *s, size_t n, u8 *out, size_t room, int rounds, int depth) {
    tables(); dice = 1; Found F = {0}; find(s, n, &F, depth); float *cost = malloc(4 * (n + 2)); u16 *len = malloc(2 * (n + 2)), *dist = malloc(2 * (n + 2)); enum { MANY = 400 }; Bits least = {0};
    Text t = {0}; Price p; double l[NL], d[ND]; for (int i = 0; i < NL; i++) l[i] = i < 256 ? 1 : 4; for (int i = 0; i < ND; i++) d[i] = 1; for (int r = 0; r < 4; r++) { price(l, d, &p); way(s, 0, n, &F, &p, &t, cost, len, dist); Count c; count(&t, 0, t.n, &c); for (int i = 0; i < NL; i++) l[i] = c.l[i]; for (int i = 0; i < ND; i++) d[i] = c.d[i]; }
    for (int again = 0; again < 3; again++) {
        size_t cut[MANY + 2]; int k = 0; split(&t, 0, t.n, cut, &k, MANY); cut[k++] = t.n; Bits o = {0}; Text all = {0}; size_t a = 0, x = 0;
        for (int j = 0; j < k; j++) { size_t b = a; for (size_t i = x; i < cut[j]; i++) b += t.len[i] ? t.len[i] : 1; Count c; count(&t, x, cut[j], &c); Text q = {0}; double z = best_way(s, a, b, &F, &c, rounds, &q, cost, len, dist); int last = j == k - 1;
            if (z > 8.0 * (b - a) + 40 * ((b - a) / 65535 + 1)) { for (size_t e = a; e < b;) { size_t m = b - e > 65535 ? 65535 : b - e; bits(&o, last && e + m == b, 1); bits(&o, 0, 2); if (o.held) bits(&o, 0, 8 - o.held); bits(&o, m, 16); bits(&o, m ^ 65535, 16); for (size_t i = 0; i < m; i++) bits(&o, s[e + i], 8); e += m; } }
            else { u8 ll[NL], dl[ND]; int how; u16 lw[NL] = {0}, dw[ND] = {0}; count(&q, 0, q.n, &c); size_of(&c, ll, dl, &how); words(ll, NL, lw); words(dl, ND, dw); bits(&o, last, 1); bits(&o, 2, 2); head(ll, dl, how, &o);
                for (size_t i = 0; i < q.n; i++) if (q.len[i]) { int e = LS[q.len[i]], g = DS[q.dist[i]]; bits(&o, lw[257 + e], ll[257 + e]); bits(&o, q.len[i] - LB[e], LX[e]); bits(&o, dw[g], dl[g]); bits(&o, q.dist[i] - DB[g], DX[g]); } else bits(&o, lw[q.dist[i]], ll[q.dist[i]]);
                bits(&o, lw[256], ll[256]); }
            for (size_t i = 0; i < q.n; i++) put(&all, q.len[i], q.dist[i]); free(q.len); free(q.dist); a = b; x = cut[j]; }
        if (o.held) bits(&o, 0, 8 - o.held); free(t.len); free(t.dist); t = all; int better = !least.b || o.n < least.n; if (better) { free(least.b); least = o; } else free(o.b); if (!better) break;
    }
    size_t z = least.n <= room ? least.n : 0; if (z) memcpy(out, least.b, z); free(least.b); free(t.len); free(t.dist); free(cost); free(len); free(dist); free(F.at); free(F.len); free(F.dist); return z;
}
