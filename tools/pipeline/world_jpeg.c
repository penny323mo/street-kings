/* A JPEG written anew with the same numbers in it (world_tight.py): the coefficients of the blocks are read as they are and written in several passes, first the coarse part of all blocks and then what is left of them, every pass with tables of its own. No coefficient changes, so no pixel does.
   Only what our own pictures are: baseline, eight bits, one scan, no restarts. Anything else gives 0 and the file stays as it was. ITU T.81, annexes F and G. */
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
typedef uint8_t u8;
typedef struct { int h, v, tq, w, r, bw, br; int16_t *c; } Comp;             /* w, r: blocks that show something; bw, br: with those that only fill the last unit */
typedef struct { int n, W, H, hm, vm, mw, mh; Comp k[3]; } Pic;
typedef struct { int len[257], code[257]; u8 bits[17], val[256]; int n; } Tab;
typedef struct { u8 *b; size_t n, room; uint32_t acc; int left; long freq[2][257]; Tab t[2]; int count; double bitsum; } Out;

/* ---- reading */
typedef struct { const u8 *p, *e; uint32_t acc; int n; } In;
static int bit(In *s) { if (!s->n) { int c = s->p < s->e ? *s->p++ : 0; if (c == 255) { if (s->p < s->e && *s->p == 0) s->p++; else { s->p--; c = 0; } } s->acc = c; s->n = 8; } s->n--; return s->acc >> s->n & 1; }
static int many(In *s, int k) { int v = 0; while (k--) v = v << 1 | bit(s); return v; }
static int ext(int v, int k) { return k && v < 1 << (k - 1) ? v - (1 << k) + 1 : v; }
typedef struct { int min[17], max[17], at[17]; u8 val[256]; } Dec;
static void table(Dec *d, const u8 *p) { int code = 0, k = 0; for (int l = 1; l < 17; l++) { d->at[l] = k; d->min[l] = code; code += p[l - 1]; k += p[l - 1]; d->max[l] = code - 1; if (!p[l - 1]) d->max[l] = -1; code <<= 1; } memcpy(d->val, p + 16, k); }
static int sym(In *s, Dec *d) { int c = 0; for (int l = 1; l < 17; l++) { c = c << 1 | bit(s); if (d->max[l] >= 0 && c <= d->max[l] && c >= d->min[l]) return d->val[d->at[l] + c - d->min[l]]; } return -1; }

/* ---- writing: once to count, once for real */
static void put(Out *o, int c) { if (o->n < o->room) o->b[o->n] = c; o->n++; }
static void bits(Out *o, unsigned v, int k) { if (o->count) { o->bitsum += k; return; } while (k--) { o->acc = o->acc << 1 | (v >> k & 1); if (++o->left == 8) { put(o, o->acc & 255); if ((o->acc & 255) == 255) put(o, 0); o->acc = 0; o->left = 0; } } }
static void flush(Out *o) { if (o->count) return; while (o->left) bits(o, 1, 1); }
static void huff(Out *o, int t, int s) { if (o->count) o->freq[t][s]++; else bits(o, o->t[t].code[s], o->t[t].len[s]); }
static void best(long *f0, Tab *t) {                                       /* lengths of at most 16, and no code of ones only */
	long f[257]; int size[257] = {0}, next[257], n[64] = {0}; memcpy(f, f0, sizeof f); f[256] = 1; for (int i = 0; i < 257; i++) next[i] = -1;
	for (;;) {
		int a = -1, b = -1; long v = 1L << 60; for (int i = 0; i < 257; i++) if (f[i] && f[i] <= v) { v = f[i]; a = i; }
		v = 1L << 60; for (int i = 0; i < 257; i++) if (f[i] && f[i] <= v && i != a) { v = f[i]; b = i; }
		if (b < 0) break; f[a] += f[b]; f[b] = 0; size[a]++; while (next[a] >= 0) { a = next[a]; size[a]++; } next[a] = b; size[b]++; while (next[b] >= 0) { b = next[b]; size[b]++; }
	}
	for (int i = 0; i < 257; i++) if (size[i]) n[size[i]]++;
	for (int i = 63; i > 16; i--) while (n[i] > 0) { int j = i - 2; while (!n[j]) j--; n[i] -= 2; n[i - 1]++; n[j + 1] += 2; n[j]--; }
	int i = 16; while (!n[i]) i--; n[i]--; memset(t, 0, sizeof *t); int k = 0; for (int l = 1; l < 17; l++) t->bits[l] = n[l];
	for (int l = 1; l < 64; l++) for (int s = 0; s < 256; s++) if (size[s] == l) t->val[k++] = s;
	t->n = k; int code = 0; k = 0; for (int l = 1; l < 17; l++) { for (int q = 0; q < t->bits[l]; q++, k++) { t->code[t->val[k]] = code++; t->len[t->val[k]] = l; } code <<= 1; }
}
typedef struct { int run, be; u8 buf[1100]; } Eob;
static int width(int v) { int k = 0; while (v) { k++; v >>= 1; } return k; }
static void eob(Out *o, Eob *e) { if (!e->run) return; int k = width(e->run) - 1; huff(o, 0, k << 4); if (k) bits(o, e->run & ((1 << k) - 1), k); e->run = 0; for (int i = 0; i < e->be; i++) bits(o, e->buf[i], 1); e->be = 0; }
static void scan(Out *o, Pic *p, int which, int ss, int se, int ah, int al) {   /* which: -1 all of them together */
	if (!ss) {
		int last[3] = {0}, one = which >= 0; Comp *q = one ? &p->k[which] : 0; int X = one ? q->w : p->mw, Y = one ? q->r : p->mh;
		for (int y = 0; y < Y; y++) for (int x = 0; x < X; x++) for (int c = one ? which : 0; c < (one ? which + 1 : p->n); c++) {
			Comp *k = &p->k[c]; int h = one ? 1 : k->h, v = one ? 1 : k->v;
			for (int j = 0; j < v; j++) for (int i = 0; i < h; i++) { int d = k->c[((y * v + j) * (long)k->bw + x * h + i) * 64]; if (ah) { bits(o, d >> al & 1, 1); continue; } d >>= al; int f = d - last[c], a = abs(f), w = width(a); last[c] = d; huff(o, one ? 0 : c > 0, w); if (w) bits(o, (f < 0 ? f - 1 : f) & ((1 << w) - 1), w); }
		}
		return;
	}
	Comp *k = &p->k[which]; Eob e = {0, 0, {0}};
	for (int y = 0; y < k->r; y++) for (int x = 0; x < k->w; x++) {
		int16_t *b = k->c + (y * (long)k->bw + x) * 64; int r = 0;
		if (!ah) {
			for (int i = ss; i <= se; i++) { int a = abs(b[i]) >> al; if (!a) { r++; continue; } eob(o, &e); while (r > 15) { huff(o, 0, 0xF0); r -= 16; } int w = width(a); huff(o, 0, r << 4 | w); bits(o, (b[i] < 0 ? ~a : a) & ((1 << w) - 1), w); r = 0; }
			if (r && ++e.run == 0x7FFF) eob(o, &e);
			continue;
		}
		int A[64], end = 0, br = 0; u8 B[64]; for (int i = ss; i <= se; i++) { A[i] = abs(b[i]) >> al; if (A[i] == 1) end = i; }
		for (int i = ss; i <= se; i++) {
			if (!A[i]) { r++; continue; }
			while (r > 15 && i <= end) { eob(o, &e); huff(o, 0, 0xF0); r -= 16; for (int q = 0; q < br; q++) bits(o, B[q], 1); br = 0; }
			if (A[i] > 1) { B[br++] = A[i] & 1; continue; }
			eob(o, &e); huff(o, 0, r << 4 | 1); bits(o, b[i] >= 0, 1); for (int q = 0; q < br; q++) bits(o, B[q], 1); br = 0; r = 0;
		}
		if (r || br) { e.run++; memcpy(e.buf + e.be, B, br); e.be += br; if (e.run == 0x7FFF || e.be > 930) eob(o, &e); }
	}
	eob(o, &e);
}
static double cost(Out *o, Pic *p, int which, int ss, int se, int ah, int al) {   /* bytes of a pass; leaves its tables in o->t */
	o->count = 1; o->bitsum = 0; memset(o->freq, 0, sizeof o->freq); scan(o, p, which, ss, se, ah, al); double b = o->bitsum / 8 + 10 + (which < 0 ? 2 * p->n : 2); o->count = 0;
	for (int t = 0; t < 2; t++) { long s = 0; for (int i = 0; i < 256; i++) s += o->freq[t][i]; if (!s) { o->t[t].n = 0; continue; } best(o->freq[t], &o->t[t]); b += 21 + o->t[t].n; for (int i = 0; i < 256; i++) b += o->freq[t][i] * (double)o->t[t].len[i] / 8; }
	return b;
}
static void pass(Out *o, Pic *p, const u8 *id, int which, int ss, int se, int ah, int al) {
	cost(o, p, which, ss, se, ah, al);
	for (int t = 0; t < 2; t++) if (o->t[t].n) { Tab *q = &o->t[t]; int l = 19 + q->n; put(o, 255); put(o, 0xC4); put(o, l >> 8); put(o, l & 255); put(o, (ss ? 16 : 0) | t); for (int i = 1; i < 17; i++) put(o, q->bits[i]); for (int i = 0; i < q->n; i++) put(o, q->val[i]); }
	int n = which < 0 ? p->n : 1; put(o, 255); put(o, 0xDA); put(o, 0); put(o, 6 + 2 * n); put(o, n);
	for (int c = 0; c < n; c++) { put(o, id[which < 0 ? c : which]); put(o, ss ? 0 : (which < 0 && c > 0 ? 16 : 0)); }
	put(o, ss); put(o, se); put(o, ah << 4 | al); o->acc = 0; o->left = 0; scan(o, p, which, ss, se, ah, al); flush(o);
}
size_t rejpeg(const u8 *b, size_t len, u8 *out, size_t room) {
	Pic p = {0}; Dec dc[4], ac[4]; Out o; memset(&o, 0, sizeof o); o.b = out; o.room = room; u8 id[3] = {0}; size_t i = 2, sof = 0, done = 0; put(&o, 255); put(&o, 0xD8);
	while (i + 4 < len) {
		if (b[i] != 255) return 0; int m = b[i + 1], l = b[i + 2] << 8 | b[i + 3]; const u8 *q = b + i + 4, *e = b + i + 2 + l; if (i + 2 + l > len) return 0;
		if (m == 0xDB || (m & 0xF0) == 0xE0) for (size_t j = i; j < i + 2 + l; j++) put(&o, b[j]);
		else if (m == 0xC4) while (q < e) { int t = *q++, n = 0; if ((t & 15) > 3) return 0; for (int j = 0; j < 16; j++) n += q[j]; table(t >> 4 ? &ac[t & 15] : &dc[t & 15], q); q += 16 + n; }
		else if (m == 0xC0) {
			if (q[0] != 8) return 0; sof = i; p.H = q[1] << 8 | q[2]; p.W = q[3] << 8 | q[4]; p.n = q[5]; if (p.n != 1 && p.n != 3) return 0;
			for (int c = 0; c < p.n; c++) { Comp *k = &p.k[c]; id[c] = q[6 + 3 * c]; k->h = q[7 + 3 * c] >> 4; k->v = q[7 + 3 * c] & 15; if (p.n == 1) k->h = k->v = 1; if (k->h > p.hm) p.hm = k->h; if (k->v > p.vm) p.vm = k->v; }
			p.mw = (p.W + 8 * p.hm - 1) / (8 * p.hm); p.mh = (p.H + 8 * p.vm - 1) / (8 * p.vm);
			for (int c = 0; c < p.n; c++) { Comp *k = &p.k[c]; k->w = ((p.W * k->h + p.hm - 1) / p.hm + 7) / 8; k->r = ((p.H * k->v + p.vm - 1) / p.vm + 7) / 8; k->bw = p.mw * k->h; k->br = p.mh * k->v; k->c = calloc((size_t)k->bw * k->br, 128); }
			put(&o, 255); put(&o, 0xC2); for (size_t j = i + 2; j < i + 2 + l; j++) put(&o, b[j]);
		} else if (m == 0xDA) {
			if (!sof || q[0] != p.n) return 0; int td[3], ta[3], last[3] = {0}; for (int c = 0; c < p.n; c++) { if (q[1 + 2 * c] != id[c]) return 0; td[c] = q[2 + 2 * c] >> 4; ta[c] = q[2 + 2 * c] & 15; }
			In s = {e, b + len, 0, 0};
			for (int y = 0; y < p.mh; y++) for (int x = 0; x < p.mw; x++) for (int c = 0; c < p.n; c++) for (int v = 0; v < p.k[c].v; v++) for (int h = 0; h < p.k[c].h; h++) {
				Comp *k = &p.k[c]; int16_t *z = k->c + ((y * k->v + v) * (long)k->bw + x * k->h + h) * 64; int t = sym(&s, &dc[td[c]]); if (t < 0 || t > 11) return 0; last[c] += ext(many(&s, t), t); z[0] = last[c];
				for (int a = 1; a < 64; a++) { int g = sym(&s, &ac[ta[c]]); if (g < 0) return 0; if (!(g & 15)) { if (g != 0xF0) break; a += 15; continue; } a += g >> 4; if (a > 63) return 0; z[a] = ext(many(&s, g & 15), g & 15); }
			}
			if (s.p + 2 > s.e || s.p[0] != 255 || s.p[1] != 0xD9) return 0; done = 1; break;          /* nothing may follow */
		} else return 0;
		i += 2 + l;
	}
	if (!done) return 0;
	int one = p.n == 1 ? 0 : -1, low = cost(&o, &p, one, 0, 0, 0, 1) + cost(&o, &p, one, 0, 0, 1, 0) < cost(&o, &p, one, 0, 0, 0, 0); pass(&o, &p, id, one, 0, 0, 0, low);
	for (int c = 0; c < p.n; c++) {
		static const int S[] = {63, 2, 5, 8, 12, 18}; double least = 1e30, later = 0; int al = 0, cut = 63;
		for (int a = 0; a < 4; a++) { if (a) later += cost(&o, &p, c, 1, 63, a, a - 1); for (int j = 0; j < 6; j++) { double w = later + cost(&o, &p, c, 1, S[j], 0, a) + (S[j] < 63 ? cost(&o, &p, c, S[j] + 1, 63, 0, a) : 0); if (w < least) { least = w; al = a; cut = S[j]; } } }
		pass(&o, &p, id, c, 1, cut, 0, al); if (cut < 63) pass(&o, &p, id, c, cut + 1, 63, 0, al); for (int a = al; a > 0; a--) pass(&o, &p, id, c, 1, 63, a, a - 1);
	}
	if (low) pass(&o, &p, id, one, 0, 0, 1, 0);
	put(&o, 255); put(&o, 0xD9); for (int c = 0; c < p.n; c++) free(p.k[c].c); return o.n <= room ? o.n : 0;
}
