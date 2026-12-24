// raster.c: the px of the dragon, tool/px/raster/render.zig's rules in c for drake.py: tubes and skins as triangles, 4x4 samples a px,
// the tone by the light from the upper left, ink where a part lies over another. drake.py compiles it by itself (ctypes), once a change
#include <math.h>
#include <string.h>
#include <stdlib.h>
#define SS 4
#define CW 304
#define CH 208
#define FX 152
#define FY 144
#define SW (CW * SS)
#define SH (CH * SS)
#define RING 14
#define NONE 255
typedef unsigned char u8;
typedef unsigned short u16;
typedef struct { float x, y, d, n[3], a[3]; } V;
static float depth[SW * SH], norm[SW * SH][3], attr[SW * SH][3];
static u8 mats[SW * SH];
static u16 parts[SW * SH];
static float cc, ss_;
static int X0, X1, Y0, Y1;
static const float light[3] = {-0.4615f, 0.5538f, 0.6923f};

void begin(float c, float s) {
    static int first = 1;
    if (first) { first = 0; X0 = 0; X1 = SW; Y0 = 0; Y1 = SH; }
    for (int y = Y0; y < Y1; y++) for (int x = X0; x < X1; x++) { depth[y * SW + x] = -1e9f; mats[y * SW + x] = NONE; }
    cc = c; ss_ = s; X0 = SW; X1 = 0; Y0 = SH; Y1 = 0;
}
static void view(const float *p, float *o) { o[0] = p[0] * cc + p[1] * ss_; o[1] = p[1] * cc - p[0] * ss_; o[2] = p[2]; }
static V vert(const float *v, const float *n, const float *a) {
    V o = {v[0] + FX, FY + 1 - v[2] + v[1] * .25f, v[1] + v[2] * .25f, {n[0], n[1], n[2]}, {0, 0, 0}};
    if (a) memcpy(o.a, a, 12);
    return o;
}
static float edge(const V *a, const V *b, float x, float y) { return (b->x - a->x) * (y - a->y) - (b->y - a->y) * (x - a->x); }
static float min3(float a, float b, float c) { float m = a < b ? a : b; return m < c ? m : c; }
static float max3(float a, float b, float c) { float m = a > b ? a : b; return m > c ? m : c; }
static int clampi(float v, int hi) { return v < 0 ? 0 : v > hi ? hi : (int)v; }

static void tri(const V *a, const V *b, const V *c, int mat, int part, const float *holes, int nh) {
    float area = edge(a, b, c->x, c->y);
    if (fabsf(area) < 1e-6f) return;
    int x0 = clampi(floorf(min3(a->x, b->x, c->x) * SS), SW), x1 = clampi(ceilf(max3(a->x, b->x, c->x) * SS), SW);
    int y0 = clampi(floorf(min3(a->y, b->y, c->y) * SS), SH), y1 = clampi(ceilf(max3(a->y, b->y, c->y) * SS), SH);
    if (x0 < X0) X0 = x0;
    if (x1 > X1) X1 = x1;
    if (y0 < Y0) Y0 = y0;
    if (y1 > Y1) Y1 = y1;
    for (int y = y0; y < y1; y++) for (int x = x0; x < x1; x++) {
        float px = (x + .5f) / SS, py = (y + .5f) / SS, w0 = edge(b, c, px, py) / area, w1 = edge(c, a, px, py) / area, w2 = 1 - w0 - w1;
        if (w0 < 0 || w1 < 0 || w2 < 0) continue;
        float d = w0 * a->d + w1 * b->d + w2 * c->d;
        int i = y * SW + x;
        if (d <= depth[i]) continue;
        float at[3];
        for (int k = 0; k < 3; k++) at[k] = w0 * a->a[k] + w1 * b->a[k] + w2 * c->a[k];
        int gone = 0;
        for (int h = 0; h < nh; h++) {
            float t = at[0] / (at[1] + 1e-4f) - holes[h * 4], u = at[1] - holes[h * 4 + 1];
            if (t * t / (holes[h * 4 + 2] * holes[h * 4 + 2]) + u * u / (holes[h * 4 + 3] * holes[h * 4 + 3]) < 1) gone = 1;
        }
        if (gone) continue;
        depth[i] = d; mats[i] = mat; parts[i] = part;
        for (int k = 0; k < 3; k++) { norm[i][k] = w0 * a->n[k] + w1 * b->n[k] + w2 * c->n[k]; attr[i][k] = at[k]; }
    }
}
static void unit(float *v) { float n = sqrtf(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]); if (n < 1e-6f) n = 1; for (int k = 0; k < 3; k++) v[k] /= n; }
static void cross(const float *a, const float *b, float *o) { o[0] = a[1] * b[2] - a[2] * b[1]; o[1] = a[2] * b[0] - a[0] * b[2]; o[2] = a[0] * b[1] - a[1] * b[0]; }

// pts: n points (out, fwd, up, radius), a smooth line through them in steps a piece; rest: the same at rest, or null; dome: rounded ends, bits 1 and 2
void tube(const float *pts, const float *rest, int n, int steps, float wide, int dome, int mat, int part) {
    static float line[2048][4], calm[2048][4];
    static V ring[2048][RING];
    int m = 0;
    for (int q = 0; q < (rest ? 2 : 1); q++) {
        const float *src = q ? rest : pts;
        float (*out)[4] = q ? calm : line;
        m = 0;
        for (int k = 0; k + 1 < n && m < 2000; k++) {
            const float *p0 = src + 4 * (k ? k - 1 : 0), *p1 = src + 4 * k, *p2 = p1 + 4, *p3 = src + 4 * (k + 2 < n ? k + 2 : n - 1);
            for (int j = 0; j < steps; j++, m++) for (int c = 0; c < 4; c++) {
                float t = (float)j / steps;
                out[m][c] = steps == 1 ? p1[c] : .5f * (2 * p1[c] + (p2[c] - p0[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t * t + (3 * p1[c] - p0[c] - 3 * p2[c] + p3[c]) * t * t * t);
            }
        }
        memcpy(out[m++], src + 4 * (n - 1), 16);
        for (int end = 0; end < 2; end++) if (dome >> end & 1) {
            const float *e = end ? out[m - 1] : out[0], *b = end ? out[m - 2] : out[1];
            float t[3] = {e[0] - b[0], e[1] - b[1], e[2] - b[2]}, r = e[3], o[2][4];
            unit(t);
            for (int c = 0; c < 3; c++) { o[0][c] = e[c] + t[c] * r * .6f; o[1][c] = e[c] + t[c] * r * .95f; }
            o[0][3] = r * .8f; o[1][3] = r * .3f;
            if (end) { memcpy(out[m], o, 32); m += 2; }
            else { memmove(out[2], out[0], m * 16); memcpy(out[0], o[1], 16); memcpy(out[1], o[0], 16); m += 2; }
        }
    }
    for (int i = 0; i < m; i++) {
        const float *a = line[i ? i - 1 : 0], *b = line[i + 1 < m ? i + 1 : m - 1];
        float t[3] = {b[0] - a[0], b[1] - a[1], b[2] - a[2]}, up[3] = {0, 0, 1}, east[3] = {0, 1, 0}, u[3], v[3], len = sqrtf(t[0] * t[0] + t[1] * t[1] + t[2] * t[2]) + 1e-6f, slope = (a[3] - b[3]) / len;
        unit(t);
        cross(t, fabsf(t[2]) < .95f ? up : east, u); unit(u); cross(u, t, v);
        float r = line[i][3] < .1f ? .1f : line[i][3], q = rest ? (calm[i][3] < .1f ? .1f : calm[i][3]) : 0;
        for (int k = 0; k < RING; k++) {
            float ca = cosf(6.2831853f * k / RING), sa = sinf(6.2831853f * k / RING), p[3], nn[3], pv[3], nv[3], at[3] = {0, 0, 0};
            for (int c = 0; c < 3; c++) { float d = u[c] * ca + v[c] * sa; nn[c] = d + t[c] * (i == 0 ? -.6f : i == m - 1 ? .6f : slope); p[c] = line[i][c] + d * r * (c ? 1 : wide); if (rest) at[c] = calm[i][c] + d * q; }
            unit(nn); view(p, pv); view(nn, nv);
            ring[i][k] = vert(pv, nv, at);
        }
    }
    for (int i = 0; i + 1 < m; i++) for (int k = 0; k < RING; k++) {
        const V *a = &ring[i][k], *b = &ring[i][(k + 1) % RING], *c = &ring[i + 1][(k + 1) % RING], *d = &ring[i + 1][k];
        tri(a, b, c, mat, part, 0, 0); tri(a, c, d, mat, part, 0, 0);
    }
    for (int k = 1; k + 1 < RING; k++) { tri(&ring[0][0], &ring[0][k], &ring[0][k + 1], mat, part, 0, 0); tri(&ring[m - 1][0], &ring[m - 1][k], &ring[m - 1][k + 1], mat, part, 0, 0); }
}
// a skin from the hub to n hem points, t along the hem and u out of the hub 0 to 1; billow: how far it is blown out; toward: px nearer to us
void skin(const float *hub, const float *hem, int n, float billow, float toward, float tag, const float *holes, int nh, int mat, int part) {
    float h[3], a[3], b[3], e1[3], e2[3], nn[3];
    view(hub, h); view(hem, a); view(hem + 3 * (n - 1), b);
    for (int c = 0; c < 3; c++) { e1[c] = a[c] - h[c]; e2[c] = b[c] - h[c]; }
    cross(e1, e2, nn); unit(nn);
    if (nn[1] + nn[2] * .25f < 0) for (int c = 0; c < 3; c++) nn[c] = -nn[c];
    float along[3] = {b[0] - a[0], b[1] - a[1], b[2] - a[2]};
    unit(along);
    h[1] += toward;
    for (int j = 0; j + 1 < n; j++) {
        V v[3];
        float p[2][3], t0 = (float)j / (n - 1), t1 = (float)(j + 1) / (n - 1), m[3], q[2][3];
        view(hem + 3 * j, p[0]); view(hem + 3 * (j + 1), p[1]);
        p[0][1] += toward; p[1][1] += toward;
        for (int c = 0; c < 3; c++) { m[c] = nn[c] + along[c] * billow * ((t0 + t1) - 1); q[0][c] = nn[c] + along[c] * billow * (2 * t0 - 1); q[1][c] = nn[c] + along[c] * billow * (2 * t1 - 1); }
        float ah[3] = {0, 0, tag}, a0[3] = {t0, 1, tag}, a1[3] = {t1, 1, tag};
        v[0] = vert(h, m, ah); v[1] = vert(p[0], q[0], a0); v[2] = vert(p[1], q[1], a1);
        tri(&v[0], &v[1], &v[2], mat, part, holes, nh);
    }
}
// -> a px: its material, part, light -1 to 1, nearness, place
void resolve(u8 *om, u16 *op, float *ol, float *od, float *oa) {
    memset(om, NONE, CW * CH);
    for (int y = Y0 / SS; y < CH && y * SS < Y1; y++) for (int x = X0 / SS; x < CW && x * SS < X1; x++) {
        int count[256], seen[SS * SS], ns = 0, total = 0, best = 0, pick = NONE;
        for (int j = 0; j < SS * SS; j++) {
            int m = mats[(y * SS + j / SS) * SW + x * SS + j % SS];
            if (m == NONE) continue;
            int k = 0;
            while (k < ns && seen[k] != m) k++;
            if (k == ns) { seen[ns++] = m; count[m] = 0; }
            count[m]++; total++;
        }
        for (int k = 0; k < ns; k++) if (count[seen[k]] > best || (count[seen[k]] == best && seen[k] < pick)) { best = count[seen[k]]; pick = seen[k]; }
        if (total < 6) continue;
        int o = y * CW + x;
        float sum[3] = {0, 0, 0};
        om[o] = pick; od[o] = -1e9f;
        for (int j = 0; j < SS * SS; j++) {
            int at = (y * SS + j / SS) * SW + x * SS + j % SS;
            if (mats[at] != pick) continue;
            for (int k = 0; k < 3; k++) sum[k] += norm[at][k];
            if (depth[at] > od[o]) { od[o] = depth[at]; op[o] = parts[at]; memcpy(oa + 3 * o, attr[at], 12); }
        }
        unit(sum);
        ol[o] = sum[0] * light[0] + sum[1] * light[1] + sum[2] * light[2];
    }
}
static const u8 *Mt; static const u16 *Pt; static const float *Dp;
static float on(int x, int y, int part, float other) {
    if (x < 0 || y < 0 || x >= CW || y >= CH) return other;
    int i = y * CW + x;
    return Mt[i] != NONE && Pt[i] == part ? Dp[i] : other;
}
static void lone(const u8 *skip, u8 *col) {
    static u8 was[CW * CH];
    memcpy(was, col, CW * CH);
    for (int y = 1; y < CH - 1; y++) for (int x = 1; x < CW - 1; x++) {
        int i = y * CW + x, n[128] = {0}, alone = 1, best = 0;
        if (!was[i] || (skip && skip[i])) continue;
        for (int b = -1; b < 2; b++) for (int a = -1; a < 2; a++) if (a || b) { int c = was[i + b * CW + a]; if (c == was[i]) alone = 0; if (c && ++n[c] > n[best]) best = c; }
        if (alone && best) col[i] = best;
    }
}
// ink where a part lies over another. seam a material: its line shows on its own kind too; ramp: which materials are one; weld a part: who grows together
void contour(u8 *col, const u8 *m, const u16 *p, const float *d, const u8 *seam, const u8 *ramp, const u16 *weld) {
    Mt = m; Pt = p; Dp = d;
    static const int O[4][2] = {{-1, 0}, {1, 0}, {0, -1}, {0, 1}};
    for (int y = 1; y < CH - 1; y++) for (int x = 1; x < CW - 1; x++) {
        int i = y * CW + x;
        if (m[i] == NONE || m[i - 1] == NONE || m[i + 1] == NONE || m[i - CW] == NONE || m[i + CW] == NONE) continue;
        for (int k = 0; k < 4; k++) {
            int a = O[k][0], b = O[k][1], j = i + b * CW + a;
            if (p[j] == p[i]) continue;
            float gap = d[j] - d[i];
            if (!((m[j] != m[i] || seam[m[i]]) && gap > .15f) && !(gap > 2)) continue;
            int welded = weld[p[i]] == weld[p[j]], kin = welded || (!seam[m[i]] && !seam[m[j]] && ramp[m[i]] == ramp[m[j]]);
            float need = welded ? 5 : 2, back = 2 * d[i] - on(x - a, y - b, p[i], d[i]), front = 2 * d[j] - on(x + 2 * a, y + 2 * b, p[j], d[j]);
            if (kin && !(d[j] - back > need && front - d[i] > need)) { if (welded) continue; }
            col[i] = 'k';
            break;
        }
    }
    lone(0, col);
    static u8 was[CW * CH];
    memcpy(was, col, CW * CH);
    for (int y = 1; y < CH - 1; y++) for (int x = 1; x < CW - 1; x++) {
        int i = y * CW + x;
        if (!was[i] && (was[i - 1] || was[i + 1] || was[i - CW] || was[i + CW])) col[i] = 'k';
    }
}
// what every frame ends with (bodies/finish.py): lone px gone but where keep says, ink round him, small holes inked
void finish(u8 *col, const u8 *keep) {
    static u8 was[CW * CH], seen[CW * CH];
    static int st[CW * CH];
    lone(keep, col);
    memcpy(was, col, CW * CH);
    for (int y = 1; y < CH - 1; y++) for (int x = 1; x < CW - 1; x++) {
        int i = y * CW + x;
        if (!was[i] && ((was[i - 1] && was[i - 1] != 'k') || (was[i + 1] && was[i + 1] != 'k') || (was[i - CW] && was[i - CW] != 'k') || (was[i + CW] && was[i + CW] != 'k'))) col[i] = 'k';
    }
    memset(seen, 0, sizeof seen);
    for (int i = CW + 1; i < CW * CH - CW - 1; i++) {
        if (col[i] || seen[i]) continue;
        int n = 0, q = 0;
        st[n++] = i; seen[i] = 1;
        while (q < n) { int j = st[q++]; static const int N[4] = {1, -1, CW, -CW}; for (int k = 0; k < 4; k++) { int t = j + N[k]; if (t >= 0 && t < CW * CH && !col[t] && !seen[t]) { seen[t] = 1; st[n++] = t; } } }
        if (n < 4) for (int k = 0; k < n; k++) col[st[k]] = 'k';
    }
}
