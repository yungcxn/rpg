# breath_fire.py: the fire of the breath: a stream with a body. slugs leave the teeth, each keeps its own way (so it bends late), lumps roll along its top, stretch into tongues and tear off
import numpy as np
from arena import *
_R = np.random.RandomState(11).rand(64, 64)
def nz(x, y):                                       # smooth noise over arrays, cells of 1
    i, j = np.floor(x).astype(int), np.floor(y).astype(int); u, v = x - i, y - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v); a = lambda p, q: _R[(i + p) & 63, (j + q) & 63]
    return (a(0, 0) * (1 - u) + a(1, 0) * u) * (1 - v) + (a(0, 1) * (1 - u) + a(1, 1) * u) * v
fl = lambda v: math.floor(v + .5)
RAMP = {0: 'soorrw', 1: 'ssoorr', 2: 'WWssoo'}      # lumps: hottest .. coolest, by heat 0 orange 1 gold 2 snow
CORE = {0: 'Wsoo', 1: 'Wsso', 2: 'WWWs'}
def flames(H, C, t, tall=7):                         # heat over 0 and how far out (0 root, 1 tip) to colours: licks climb off every upper edge, white in gold, thin orange, red at the torn tips alone
    x = np.arange(H.shape[1]) + .5; cost = .035 + .5 * np.abs(nz(x * .21 + 40, x * 0 + t * .42) - .5) + .16 * nz(x * .5, x * 0 + t * .8 + 9); O, K = H.copy(), C.copy()
    for d in range(1, tall + 1): U = np.full(H.shape, -9.); U[:-d] = np.minimum(H[d:], .34) - d * cost; c = U > O; O[c] = U[c]; Kd = np.zeros(C.shape); Kd[:-d] = C[d:] + d * .07; K[c] = Kd[c]
    X, Y = np.meshgrid(x, np.arange(H.shape[0]) + .5); red = (K > .66) & (O < .3 * (K - .5) * (nz(X * .13 - t * .5, Y * .16 + 7) * 2.6 - .8))
    return np.where(O <= 0, ' ', np.where(O > .4 + .3 * K, 'W', np.where(O > .11 + .09 * K, 's', np.where(red, 'r', 'o'))))
def ramp(T, heat, seed): a = int(heat); return T[min(2, a + (heat - a > .5))]
class Lump:
    """a rolling clot of flame: round while it rides the stream, then a hooked tongue, then torn"""
    def __init__(s, x, y, up, r, vx=0, vy=0, vu=0, life=16, heat=0., ride=5, lean=0, st=1.3, spin=.5): s.x, s.y, s.up, s.r, s.vx, s.vy, s.vu, s.life, s.heat, s.ride, s.lean, s.st, s.spin = x, y, up, r, vx, vy, vu, life, heat, ride, lean, st, spin; s.t = 0; s.drag, s.climb = .8, 1.7; s.seed = random.random() * 60; s.ph = random.random() * 6
    def step(s):
        s.t += 1; s.x += s.vx; s.y += s.vy; s.up = max(0, s.up + s.vu)
        if s.t > s.ride: s.vx *= s.drag; s.vy *= s.drag; s.vu = min(s.climb, s.vu + s.climb * .18)
    def lay(s, g, box, C=None):
        X0, Y0, w, h = box; k = s.t / s.life; r = s.r * min(1, .42 + .6 * s.t / max(1, s.ride * .8)) * (1 - max(0, k - .6) * 1.1); st = s.st * max(0, min(1, (s.t - s.ride) / 7)); R = math.ceil(r * 1.3) + 1; cx, cy = s.x - X0, s.y - s.up - Y0
        x0, x1, y0, y1 = max(0, fl(cx - R - r)), min(w, fl(cx + R + r) + 1), max(0, fl(cy - R * (1 + st))), min(h, fl(cy + R) + 1)
        if x1 <= x0 or y1 <= y0: return
        x, y = np.meshgrid(np.arange(x0, x1) + .5 - cx, np.arange(y0, y1) + .5 - cy); v = -y / r; tall = 1 + st; u = np.where(v > 0, v / tall, v)
        bow = np.where(v > 0, s.lean * v * v * .28, 0); a = (x / r - bow) * (1 + np.where(v > 0, u * st * .9, 0)); d = np.hypot(a, u) + (nz(x * .33 + s.seed, y * .33 + s.t * .35 + s.seed) - .5) * (.45 + k * .5)
        roll = .2 * np.sin(np.arctan2(u, a) * 1 + d * 4.2 - s.ph - s.t * s.spin); q = d * .62 + u * .4 + roll * (d < .85) + max(0, k - .45) * .8; T = ramp(RAMP, s.heat, 0); i = np.clip((q + .12) * len(T) / 1.38, 0, len(T) - 1).astype(int)
        hole = nz(x * .3 + 20 + s.seed, y * .28 + s.t * .5) - (k - .42) * 1.5
        if C is not None: d = d + (np.abs(a) + np.abs(u) - np.hypot(a, u)) * .7 + (nz(x * .5 + s.seed, y * .16 + s.t * .6) - .5) * .7; h = np.minimum(1 - d - .1 * k, hole * 1.2) * (1 - .4 * k) * min(1, .2 + r / 13); h = np.minimum(h, .4); G = g[y0:y1, x0:x1]; c = h > G; G[c] = h[c]; C[y0:y1, x0:x1][c] = .55 + .5 * k; return
        on = (d < 1) & (hole > 0); L = np.array(list(T))[i]; g[y0:y1, x0:x1] = np.where(on, L, g[y0:y1, x0:x1])
class Stream:
    """mouth(): x y height, way in degrees over the ground (0 right, 90 down the view), pitch (height a frame). on: he breathes. heat 0..2. reach px, body: how thick, wall: [Foe] it breaks on"""
    def __init__(s, c, mouth, level=1, reach=None, speed=7.5, body=None, heat=0., z=2): s.c, s.mouth, s.L, s.speed, s.heat, s.z = c, mouth, level, speed, heat, z; s.reach = reach or (70, 88, 108)[level - 1]; s.body = body or (1, 1.15, 1.35)[level - 1]; s.pierce = False; s.stops = (); s.on = False; s.slugs = []; s.lumps = []; s.next = 0; s.age = 0; s.touch = {}; s.rnd = random.Random(7); s.burn = {}; s.lumpy = 1.; s.gold = getattr(c, 'gold', False); s.sink = True; s.air = .8, 1.7; s.back = 1.; c.each.append(s.draw)
    def step(s):
        c = s.c; life = s.reach / s.speed; hit = {}
        for q in s.slugs:
            q['t'] += .5 if q['new'] else 1; f = 1 if not q['new'] else .5; q['new'] = False
            if q['dead']: continue
            q['x'] += q['vx'] * f; q['y'] += q['vy'] * f; q['up'] += q['vu'] * f; low = 3.4 * s.body
            if s.sink and q['up'] < low + 2: q['vu'] *= .5; q['up'] = max(low, q['up'])
            for e in c.foes:
                if e.hidden or abs(q['y'] - e.y) > 8: continue
                w = e.w * .55; f_ = 1 if q['vx'] > 0 else -1
                if abs(q['vy']) > abs(q['vx']) * 1.4:
                    if abs(q['x'] - e.x) < e.w and (q['y'] - e.y) * (1 if q['vy'] > 0 else -1) > -4: q['y'] = e.y + (-1 if q['vy'] > 0 else 2); q['dead'] = e; hit[id(e)] = (e, q)
                    continue
                if (q["x"] - (e.x - f_ * w)) * f_ > 0 and (q['x'] - (e.x + f_ * w)) * f_ < 0:
                    if s.pierce and e not in s.stops: hit.setdefault(id(e), (e, dict(q, x=e.x - f_ * w))); continue
                    q['x'] = e.x - f_ * w; q['dead'] = e; hit[id(e)] = (e, q)
        s.slugs = [q for q in s.slugs if q['t'] < life and not (q['dead'] and q.setdefault('d', 0) >= 1)]
        for q in s.slugs: q['dead'] and q.__setitem__('d', q['d'] + 1)
        s.touch = {k: (*v, s.touch.get(k, (0, 0, 0))[2] + 1) for k, v in hit.items()}
        if s.on:
            x, y, up, a, p = s.mouth(); a = math.radians(a); vx, vy = math.cos(a) * s.speed, math.sin(a) * s.speed * .75; s.age += 1
            if s.slugs and not s.slugs[-1].get('last'): o = s.slugs[-1]; s.slugs.append(dict(x=x + vx * .5, y=y + vy * .5, up=up + p * .5, vx=(vx + o['vx']) / 2, vy=(vy + o['vy']) / 2, vu=(p + o['vu']) / 2, t=.5, new=False, dead=None, heat=s.heat))
            s.slugs.append(dict(x=x, y=y, up=up, vx=vx, vy=vy, vu=p, t=0, new=False, dead=None, heat=s.heat)); s.next -= s.lumpy
            if s.next <= 0:                         # uneven: a big one, two small ones close behind it, a gap
                big = s.rnd.random() < .45; r = (s.rnd.uniform(8.6, 10.6) if big else s.rnd.uniform(4.6, 6.6)) * s.body; s.next = s.rnd.choice((1.2, 2)) if not big else s.rnd.choice((1.6, 2.6)); f = 1 if vx >= 0 else -1; sl = s.rnd.uniform(.72, .95)
                l = Lump(x + vx * .7, y + vy * .7, up + 1, r, vx * sl, vy * sl, p + .42 + .3 * big, fl(life / sl * s.rnd.uniform(1, 1.35)) + 5, s.heat, life * s.rnd.uniform(.6, 1.05), -f * s.rnd.uniform(.4, 1.3), s.rnd.uniform(.8, 1.9), .5 * f); l.drag, l.climb = s.air; l.lean *= s.back
                if abs(vy) > abs(vx) * 1.4: s.sd = -getattr(s, 'sd', 1); l.x += s.sd * r * .55; l.vx += s.sd * s.rnd.uniform(.5, 1.1); l.lean = s.sd * s.rnd.uniform(.5, 1.6); l.vu -= .3
                s.lumps.append(l)
        elif s.slugs: s.slugs[-1]['last'] = True; s.age = 0
        for l in s.lumps:
            l.step(); l.up = max(l.up, l.r * .5 if s.sink else 0)
            for e in c.foes:
                if e.hidden or abs(l.y - e.y) > 9 or l.t > l.ride: continue
                f_ = 1 if l.vx > 0 else -1
                if 0 < (l.x - (e.x - f_ * e.w)) * f_ < 12: l.vx *= .25; l.vu = s.rnd.uniform(2, 3.6); l.ride = l.t; l.life = min(l.life, l.t + 9); l.y += .1
        for e, q, n in s.touch.values():            # it climbs him and goes on over his top; drops fly back low
            f = (1 if q['vx'] > 0 else -1) if abs(q['vy']) <= abs(q['vx']) * 1.4 else s.rnd.choice((-1, 1)); b = s.body
            if s.c.t % 2 == 0: s.lumps.append(Lump(q['x'] - f * 2, e.y + .5, q['up'] + 2, s.rnd.uniform(3.4, 5.6) * b, f * s.rnd.uniform(-.9, 1.7), 0, s.rnd.uniform(1.8, 3.6), s.rnd.randint(8, 13), s.heat, 2, f * s.rnd.uniform(-.3, .9), 1.7, .7))
            if s.c.t % 3 == 0: s.lumps.append(Lump(q['x'] - f * 3, e.y + 1.5, 2, s.rnd.uniform(2.6, 3.8) * b, -f * s.rnd.uniform(1.4, 3), s.rnd.uniform(-.6, .9), .3, 8, s.heat, 1, f, 1.1, .7)); c.burst('ember', q['x'], e.y + 1, q['up'], 2, 2.2, lift=1.8, life=12)
        s.lumps = [l for l in s.lumps if l.t < l.life]
    def draw(s, sc, t):
        s.step()
        if not s.slugs and not s.lumps: return
        P = [q for q in s.slugs]; xs = [q['x'] for q in P] + [l.x for l in s.lumps]; ys = [q['y'] - q['up'] for q in P] + [l.y - l.up for l in s.lumps]; X0, Y0 = fl(min(xs)) - 22, fl(min(ys)) - 24; w, h = fl(max(xs)) - X0 + 24, fl(max(ys)) - Y0 + 20; g = np.full((h, w), ' ')
        for l in sorted(s.lumps, key=lambda l: (l.t <= l.ride, -l.t if l.t > l.ride else l.t * 0 - l.x * (1 if l.vx >= 0 else -1))): l.lay(g, (X0, Y0, w, h))
        if len(P) > 1: s.ribbon(g, P, X0, Y0, w, h, t)
        for e, q, n in s.touch.values(): s.pad(g, e, q, X0, Y0, w, h, t)
        gy = max([q['y'] for q in P] + [l.y for l in s.lumps[:1]]); px = {}; yy, xx = np.nonzero(g != ' '); base = {}
        for y, x in zip(yy.tolist(), xx.tolist()): px[x + X0, y + Y0 - fl(gy)] = g[y, x]
        sc.put(Cell(px, True), 0, fl(gy), shadow=False, z=s.z); sh = {}
        for l in s.lumps:                           # its shadow: rags under the thick lumps, nothing between them
            if l.r > 5 and 3 < l.t < l.ride + 3:
                for a in range(-fl(l.r * 1.3), fl(l.r * 1.3) + 1):
                    for b in range(-3, 4):
                        if math.hypot(a / l.r / 1.2, b / 2.8) + (soft(a + l.seed * 9, b * 2, 5) - .5) * .9 < .85: sh[fl(l.x) + a, fl(l.y) + b] = 'g'
        for q in P:                                 # the light that falls out of it on the blades
            if q['up'] < 8 and s.rnd.random() < .12:
                X, Y = fl(q['x'] + s.rnd.uniform(-6, 6)), fl(q['y'] + s.rnd.uniform(4, 9)); s.burn.update({(X + i * 2, Y + (i & 1)): t for i in range(3)})
        s.burn = {k: v for k, v in s.burn.items() if t - v < 4}; sh.update({(X, Y - i): 's' if i else 'o' for X, Y in s.burn for i in range(2 + (X & 1))}); sc.flat(Cell(sh, True), 0, 0)
    def ribbon(s, g, P, X0, Y0, w, h, t):
        P = P[::-1]; n = len(P); out = not s.on or P[0]['t'] > 1.6; life = s.reach / s.speed     # from the teeth outward
        A = np.array([(q['x'] - X0, q['y'] - q['up'] - Y0) for q in P]); D = np.gradient(A, axis=0); D /= np.maximum(1e-6, np.hypot(*D.T))[:, None]; far = np.array([q['t'] for q in P]) / life; m = 14; x0, y0 = np.maximum(0, np.floor(A.min(0) - m)).astype(int); x1, y1 = np.minimum((w, h), np.ceil(A.max(0) + m)).astype(int)
        x, y = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5); best = np.full(x.shape, 1e9); u = np.zeros(x.shape); v = np.zeros(x.shape)
        for i in range(n - 1):
            a, b = A[i], A[i + 1]; e = b - a; L2 = max(1e-6, e @ e); k = np.clip(((x - a[0]) * e[0] + (y - a[1]) * e[1]) / L2, 0, 1); dx, dy = x - a[0] - k * e[0], y - a[1] - k * e[1]; dd = np.hypot(dx, dy); c = dd < best; best[c] = dd[c]; L = math.sqrt(L2); sg = (e[0] * dy - e[1] * dx) / L; sg = sg if e[0] >= -.01 else -sg; u[c] = (far[i] + (far[i + 1] - far[i]) * k)[c]; v[c] = np.where(sg >= 0, dd, -dd)[c]
        B = s.body * (1.45 if abs(P[0]['vy']) > abs(P[0]['vx']) * 1.4 else 1); px = u * s.reach; low = (1.1 + 2.6 * np.minimum(1, px / 34) ** .8) * B * (1 + .35 * (nz(px * .17 - t * 1.15, px * 0 + 3) - .5)); upw = (1.2 + 3.4 * np.minimum(1, px / 40)) * B
        if s.L == 3: low = low * (1 + .16 * np.sin(px * .42 - 1) * (px < 60)); upw = upw * (1 + .22 * np.sin(px * .42 - 1) * (px < 60))
        q = np.where(v >= 0, v / low, -v / upw); f = nz(px * .13 - t * .95, v * .4 + 9); fine = nz(px * .22 - t * 1.6, v * .7 + 30); end = np.clip((u - .62) / .38, 0, 1)
        hot = min(1, max(0, float(np.mean([z['heat'] for z in P[:4]])) - .5)); tooth = np.abs(nz(px * .17 - np.abs(v) * .22 - t * 1.25, px * 0 + 21) - .5) * 2; tooth = (1 - tooth) ** 2.2 * np.clip((px - 1) / 6, 0, 1); q = np.where(v >= 0, v / np.maximum(.1, low * (1 - .3 * hot) + hot * tooth * (3.2 + 1.2 * low)), -v / (upw + hot * 4.5 * tooth * np.clip(1 - px / 60, 0, 1)))
        if out: tail = np.clip((u - far[0]) * s.reach / 16, 0, 1); q = q / np.maximum(.05, tail ** .7); low = low * tail
        k = q + (f - .5) * np.where(v < 0, 1.5, .12) * np.minimum(1, px / 14) + end * (.1 + fine * 1.3); heat = float(np.mean([z['heat'] for z in P[:4]])); T = ramp(CORE, heat, 0); tone = q * .62 + u * .62 + (fine - .5) * .5 * np.minimum(1, px / 20) + np.where(v > 0, .12, 0) - .1; tone = np.where(px < 9 + 10 * heat, np.minimum(tone, .2), tone)
        L = np.array(list(T))[np.clip(tone * len(T), 0, len(T) - 1).astype(int)]; on = k < 1
        if hot > 0 and not s.gold: Z = np.where(v >= 0, v / np.maximum(.1, low), k) + .3 * end + (fine - .5) * .45; L = np.where(Z < 1 - .44 * hot, 'W', np.where(Z < 1.35 - .1 * hot, 's', np.where((end > .35) & (k > .8), 'r', 'o')))
        L = np.where(L == 'W', 's', L) if s.gold else L; rim = on & (hot < .3) & (v > 0) & (v > low - 1.25) & (u < .86); L = np.where(rim, {0: 'r', 1: 'o', 2: 'o'}[min(2, fl(heat))], L); G = g[y0:y1, x0:x1]; near_ = (hot < .3) & np.where(v >= 0, v <= low + 1.05, False) & ~on & (px > 5) & (low > 1.2) & (end < .3 + (fine - .5)) & (best < 12); wipe = (v > low + hot * tooth * (3.2 + low) + .2) & (best < low + 7) & (u < .8) & (u > .02)
        G[wipe] = ' '; G[near_] = 'w'; G[on] = L[on]
    def pad(s, g, e, q, X0, Y0, w, h, t):           # where it is stopped: pressed flat and white against him, thrown up and down him
        if abs(q['vy']) > abs(q['vx']) * 1.4:
            for f in (-1, 1): s.pad(g, e, {**q, 'vx': f, 'vy': 0, 'x': q['x'] - f * 3}, X0, Y0, w, h, t)
            return
        f = 1 if q['vx'] > 0 else -1; b = s.body; cx, cy = q['x'] - X0, q['y'] - q['up'] - Y0; T = ramp(CORE, s.heat, 0); H = (12, 15, 11, 13)[t // 2 % 4] * b
        for y in range(fl(cy - H), fl(cy + 6 * b) + 1):      # a bowed sheet: thin and white where it meets him, thrown back below, over his top above
            k = (cy - y) / H if y < cy else (y - cy) / (6 * b); wd = (2.6 * (1 - k) + 1.3 + 1.6 * float(nz(np.array(y * .3 + 7), np.array(t * .6)))) * b; o = (7 * k ** 2.2 if y < cy else -8 * k * k) * f + 1.5 * f
            for x in range(fl(cx - wd + o), fl(cx + wd * .6 + o) + 1):
                m = abs(x - cx - o + f * wd * .2) / wd + k * .75 + (float(nz(np.array(x * .35), np.array(y * .3 + t * .9))) - .5) * .8
                if 0 <= y < h and 0 <= x < w and m < 1.15: g[y, x] = ('s' if s.gold else 'W') if m < .3 else T[1 + (m > .62) + (m > .95)]
def comet(g, dx, dy, r, long, k, seed, heat, gold=False):
    """a flying fist of fire on a 120 x 90 field, its head at 60 52: blunt ahead, fatter above, flat below, torn behind"""
    H0, W0 = g.shape; n = max(1e-6, math.hypot(dx, dy)); dx, dy = dx / n, dy / n; x, y = np.meshgrid(np.arange(W0) + .5 - 60, np.arange(H0) + .5 - 52); a = -(x * dx + y * dy) + r * .7; b = (x * dy - y * dx) * (1 if dx < 0 else -1); u = a / max(1, long)
    half = r * np.where(u < .3, np.clip(1 - (1 - u / .3) ** 2, 0, 1) ** .62, 1 - .62 * np.clip((u - .3) / .7, 0, 1)); half = half * np.where(b < 0, 1.15, .8)
    m = np.abs(b) / np.maximum(.1, half) + (nz(a * .16 - k * .9 + seed, b * .42 + 7) - .5) * (.3 + 1.7 * np.clip(u - .2, 0, 1)); on = (u > 0) & (u < 1.05) & (m < 1) & (nz(a * .2 - k + 30, b * .6 + seed) > (u - .5) * 1.25)
    tone = np.clip(u * .95 + np.abs(b) / r * .32 + (nz(a * .3 - k, b * .5) - .5) * .28 - .06, 0, .99); T = 'ssoorr' if gold else {0: 'Wsoorr', 1: 'WWssor', 2: 'WWWsso'}[min(2, fl(heat))]; L = np.array(list(T))[(tone * len(T)).astype(int)]; rim = on & (b > half - 1.2) & (u > .05) & (u < .6); L = np.where(rim, 'w' if heat < .5 or gold else 'r', L); g[on] = L[on]
class Fist:
    """a thrown fist of fire: blunt and white ahead, long, its tail in rags behind it, flat along its way. it breaks on a body or at the end of its way: hit(foe) once for each in it"""
    def __init__(s, c, x, y, up, ang, pitch, level, heat=0., reach=54, speed=7.5, r=None, hit=None, end=None, through=False):
        s.c, s.x, s.y, s.up, s.L, s.heat, s.reach, s.speed, s.hit, s.end, s.through = c, x, y, up, level, heat, reach, speed, hit, end, through; a = math.radians(ang); s.vx, s.vy, s.vu = math.cos(a) * speed, math.sin(a) * speed * .75, pitch
        s.r = r or (4.6, 5.8, 7)[level - 1]; s.t = 0; s.seed = random.randrange(90); s.bits = []; s.gone = None; s.struck = []; s.rag = random.Random(s.seed); c.each.append(s.draw)
    def break_(s, e=None):
        s.gone = s.t; f = 1 if s.vx >= 0 else -1; z = s.r; s.on_ = e
        for i in range(7): s.bits.append(Lump(s.x + s.rag.uniform(-3, 2) * f, s.y + s.rag.uniform(-1, 1), max(3, s.up) + s.rag.uniform(-2, 3), z * s.rag.uniform(.45, .95), f * s.rag.uniform(-1.4, 2.6), s.rag.uniform(-1, 1), s.rag.uniform(.6, 3.2) if e else s.rag.uniform(0, 1.6), s.rag.randint(8, 14), s.heat, 1, f * s.rag.uniform(-1, 1.6), s.rag.uniform(.7, 1.9), .5))
        s.c.burst('ember', s.x, s.y, s.up + 2, 7, 2.2, 0 if f > 0 else 180, 130, lift=1.6, life=16); s.end and s.end(s.x, s.y, e)
    def draw(s, sc, t):
        s.t += 1
        if s.gone is None:
            s.x += s.vx; s.y += s.vy; s.up = max(s.r * .7, s.up + s.vu); f = 1 if s.vx >= 0 else -1
            for e in s.c.foes:
                if e in s.struck or e.hidden or abs(e.y - s.y) > 9 or abs(e.x - s.x) > e.w * .6 + abs(s.vx) * .7 or s.up > e.high * 2 + 6: continue
                s.struck.append(e); s.hit and s.hit(e)
                if not s.through: s.x = e.x - f * e.w * .4; s.break_(e); break
            if s.gone is None and s.t * s.speed >= s.reach: s.break_()
            if s.t % 2: s.bits.append(Lump(s.x - s.vx * 1.8, s.y - s.vy * 1.8, s.up + 1, s.r * s.rag.uniform(.35, .6), s.vx * .3, s.vy * .3, .5, 9, min(s.heat, 1), 1, -f, 1.2, .5))
        e = getattr(s, 'on_', None)
        if e and not e.hidden and s.t - s.gone < 7:          # the splash climbs him while he flies: a sheet up his near side, a hook over his top
            f = 1 if s.vx >= 0 else -1; k = s.t - s.gone; X = e.x - f * e.w * .45
            s.bits.append(Lump(X + s.rag.uniform(-1, 2) * f, e.y + 1, e.lift + 2 + k * e.high * .22, s.r * (.95 - k * .07) * s.rag.uniform(.7, 1), f * (.3 + k * .22), 0, 2.6, 8 + k // 2, s.heat, 2, f * (.4 + k * .2), 1.9, .6))
            if k in (1, 3): s.bits.append(Lump(X, e.y + 2, 2, s.r * .55, -f * (2.4 - k * .3), .5, .3, 8, s.heat, 1, f, 1.1, .7))
        for l in s.bits: l.step()
        s.bits = [l for l in s.bits if l.t < l.life]
        if s.gone is not None and not s.bits: return
        W0, H0 = 120, 90; X0, Y0 = fl(s.x) - 60, fl(s.y - s.up) - 52; g = np.full((H0, W0), ' ')
        for l in s.bits: l.lay(g, (X0, Y0, W0, H0))
        if s.gone is None:
            comet(g, s.vx, s.vy - s.vu, s.r, min(1, s.t / 3.5) * s.r * 4.6, s.t, s.seed, s.heat, getattr(s.c, 'gold', False))
        gy = fl(s.y); px = {(i + X0, j + Y0 - gy): str(g[j, i]) for j, i in zip(*(q.tolist() for q in np.nonzero(g != ' ')))}; sc.put(Cell(px, True), 0, gy, shadow=False, z=2)
        if s.gone is None: sc.flat(Cell({(fl(s.x - s.vx * 1.1) + a, gy + b): 'g' for a in range(-9, 10) for b in range(-2, 3) if math.hypot(a / 9, b / 2.2) + (soft(a, b * 2, s.seed) - .5) * .8 < .8}), 0, 0)
def gout(c, mouth, level, heat=0., reach=None, body=None, n=4, **k):
    """one short spit, thrown on its first frame; a script: runs n frames"""
    x, y, up, a, p = mouth(); Fist(c, x, y, up, a, p, level, heat, reach or (46, 54, 62)[level - 1], r=body, **k); yield from wait(n)
def drop(g, x, y, r, st, lean, T, seed, t, cool=0.):   # one tongue on a dict: a round foot, a hooked torn tip; lean: px its tip is blown aside
    for a in range(-fl(r + abs(lean)) - 2, fl(r + abs(lean)) + 3):
        for b in range(-fl(r * (1 + st)) - 1, fl(r) + 1):
            v = -b / r; k = max(0, v) / (1 + st); A = (a - lean * k * k) / r * (1 + .9 * k * st / 1.4); d = math.hypot(A, v if v < 0 else k) + (soft(a * 1.3 + seed, b * 1.1 + t * 1.5, 7) - .5) * .5
            if d < 1: g[fl(x) + a, fl(y) + b] = T[min(len(T) - 1, max(0, int((d * .6 + k * .5 + cool) * len(T))))]
BUILD = (((-3, 2.2, .5, 0), (1, 3, 3.1, 4)),                                                     # one tall lean one with a low one at its foot
    ((-6, 1.8, .6, 0), (6.4, 2.4, 1.2, 2), (2, 2.1, .4, 5), (-1.8, 2.9, 1.7, 4)),                 # low and wide
    ((3.4, 2.4, 2.4, 1), (-2.6, 3.2, 1.2, 4)),                                                    # two unlike ones, a gap between
    ((-7.6, 1.3, .3, 0), (-3.6, 1.7, .9, 2), (5, 1.5, .5, 5), (1, 2.3, 1.3, 4)),                  # it creeps
    ((4.4, 2, .8, 0), (-4, 2.6, 2, 2), (.4, 3.6, 2.3, 4)))                                        # a big one
KIND = [0]
class Little:
    """the small fire a gout leaves: three uneven tongues on a black foot. home(mouth): they lie down toward the jaws, let go, and run in along the ground, thin ahead, torn behind"""
    def __init__(s, c, x, y, level=1, heat=0., size=1., life=150, foe=None): s.c, s.x, s.y, s.L, s.heat, s.size, s.life, s.foe = c, x, y, level, heat, size, life, foe; s.t0 = c.t; s.kind = KIND[0]; KIND[0] += 1; s.go = None; s.seed = random.randrange(90); s.gone = False; s.way = []; s.eaten = None; c.until = max(getattr(c, 'until', 0), c.t + 40); c.each.append(s.draw); s.mark = [(a, b, soft(a * .8, b, s.seed + 2)) for a in range(-13, 14) for b in range(-4, 6) if math.hypot(a / 9.5, b / 3.2) + (soft(a * .9, b * 1.3, s.seed) - .5) * 1.1 < 1 and (math.hypot(a / 6, b / 2) < .8 or soft(a * 2.3, b * .4, s.seed + 5) > .68)]
    def home(s, mouth, wait_=0): s.go = s.c.t + wait_; s.mouth = mouth
    def draw(s, sc, t):
        k = t - s.t0; u = -1 if s.go is None else t - s.go; end = s.t0 + s.life if s.eaten is None else s.eaten + 10
        if t < end + 16: sc.flat(Cell({(a, b): 'n' if math.hypot(a / 5, b / 1.8) + h * .5 < .8 else 'g' if h > .62 else 'w' for a, b, h in s.mark if h > (t - end) / 16}), s.x, s.y)
        if s.gone or k > s.life and s.go is None: return
        T = 'sssoorr' if getattr(s.c, 'gold', False) else ramp({0: 'Wssoorr', 1: 'WWsssoo', 2: 'WWWWsso'}, s.heat, 0); up = s.foe.high + s.foe.lift if s.foe else 0; x, y = (s.foe.x, s.foe.y + 1) if s.foe else (s.x, s.y); g = {}
        if u < 7:
            f = 0
            if u >= 0: mx = s.mouth()[0]; f = (1 if mx > x else -1) * EASE['into']((u + 1) / 7)
            b = min(1, (k + 1) / 5) * min(1, max(.2, (s.life - k) / 14)); z = s.size * b
            for i, (dx, r, st, ph) in enumerate(BUILD[s.kind % 5]):
                w = math.sin(t * .42 + ph + s.seed); drop(g, dx * z + f * abs(f) * 3, -r * z * .6 + (i < 2), r * z, st * (1 + .3 * math.sin(t * .8 + ph)) * (1 - .55 * abs(f)), 2.4 * w + f * 17, T, s.seed + i * 9, t)
            low = {}; [low.__setitem__(a, max(low.get(a, -99), b_)) for a, b_ in g if b_ > -3]; 
            sc.put(Cell(g, True), x, y, lift=up, shadow=False, z=1); return
        mx, my, mh = s.mouth()[:3]; n = max(9, math.hypot(mx - x, my - y) / 6.5)
        def spot_(q): q = max(0, min(1, q)); e = q ** 1.7; return lerp(x, mx, e), lerp(y, my, e), lerp(2.4 + up, mh, max(0, (e - .55) / .45) ** 1.6)
        q = (u - 7) / n; P = [spot_(q - i * .035 * 9 / n - i * .012) for i in range(12)]; f = 1 if mx > x else -1
        if q > 1.32: s.gone = True; s.eaten = t; return
        if q > 1 and s.eaten is None: s.eaten = t
        if not hasattr(s, 'bits'): s.bits = []; s.rag = random.Random(s.seed)
        (hx, hy, hu), (bx, by, bu) = P[0], spot_(q - 1 / n); gy = fl(hy); g = np.full((90, 120), ' '); X0, Y0 = fl(hx) - 60, fl(hy - hu) - 52; dx, dy = hx - bx, (hy - hu) - (by - bu); r_ = (5.8 + .5 * s.L) * s.size ** .5
        if q < 1: s.bits.append(Lump(hx - dx * 2, hy - dy * 1.6, hu + 1, r_ * s.rag.uniform(.4, .75), dx * .35, 0, .5, 10, 0, 1, -f, 1.3, .5))
        for l in s.bits: l.step()
        s.bits = [l for l in s.bits if l.t < l.life]; [l.lay(g, (X0, Y0, 120, 90)) for l in s.bits]
        if q < 1: comet(g, dx or f, dy, r_, min(1.15, .35 + math.hypot(dx, dy) / 6) * r_ * 4.8, u, s.seed, s.heat, True)
        sc.put(Cell({(x_ + X0, y_ + Y0 - gy): str(g[y_, x_]) for y_, x_ in zip(*(v.tolist() for v in np.nonzero(g != ' ')))}, True), 0, gy, shadow=False, z=2)
        if q < 1: sc.flat(Cell({(fl(hx) - f * 4 + a, gy + b): 'g' for a in range(-10, 11) for b in range(-2, 3) if math.hypot(a / 10, b / 2.2) + (soft(a, b * 2, s.seed) - .5) * .8 < .8}), 0, 0)
class Wide:
    """all of it at once: n great tongues out of one root, open like a hand over the grass, dark between them, each its own length, torn at its end. half: degrees to each side. mark: how long the burnt patches lie"""
    def __init__(s, c, mouth, level, n=5, half=38, reach=None, heat=0., body=None, mark=60):
        s.c, s.L, s.n, s.half, s.mouth, s.mark = c, level, n, half, mouth, mark; s.reach = reach or (74, 92, 112)[level - 1]; s.t = -1; s.off = None; c.wides = getattr(c, 'wides', 0) + 1; r = s.r = random.Random(n * 3 + level * 7 + c.wides * 31); s.F = []; s.lumps = []; s.root = None; c.each.append(s.draw); long = {r.randrange(0, n // 2), r.randrange(n // 2, n)} | ({n // 2} if n > 5 else set())
        for i in range(n):
            a = ((i / (n - 1) * 2 - 1) * half + r.uniform(-.75, .75) * half / n) if n > 1 else 0; e = abs(a / half); far = i in long
            s.F.append(dict(a=a, R=s.reach * (1 - .22 * e * e) * (r.uniform(1.14, 1.3) if far else r.uniform(.56, .8)), w=(r.uniform(.8, .95) if far else r.uniform(.62, 1.02)) * (body or 1.15) * (5.5 / max(4, n)) ** .5, d=r.uniform(0, 2.2), ph=r.uniform(0, 6), seed=r.uniform(0, 50)))
        s.F.sort(key=lambda q: q['a'] if math.cos(math.radians(mouth()[3])) >= 0 else -q['a'])
        r = random.Random(n * 5 + level * 11 + c.wides * 17); s.B = []; m = 8 + fl(n * 1.6)             # its birth: clots, the late ones faster, so they run over the first
        for i in range(m):
            q = s.F[(i * 2 + r.randrange(2)) % n]; z = r.choice((.68, .8, 1, 1.25)); s.B.append(dict(q=q, b=10.5 * (i / m) ** 1.2, v=r.uniform(8, 11) + 6 * i / m, da=r.uniform(-.35, .35) * half / n * 2, r=z, st=r.uniform(.7, 1.9), seed=r.uniform(0, 50), ph=r.uniform(0, 6), spin=r.choice((-.6, .6))))
    def run(s, n=12):
        s.t = 0
        for i in range(n):
            if i == 6:
                x, y, _, w, _ = s.root
                for j, q in enumerate(s.F):
                    a = math.radians(w + q['a']); m = q['R'] * (.62, .9, .74)[j % 3]; z = q['w'] * (1, .75, .9)[j % 3]; burnt(s.c, fl(x + math.cos(a) * m), fl(y + math.sin(a) * m * .75), 15 * z, 2.6 * z, s.mark); burnt(s.c, fl(x + math.cos(a) * m * 1.22), fl(y + math.sin(a) * m * .9 + 2), 6 * z, 1.6, s.mark - 6)
            yield
        s.off = s.t
        for q in s.F:                                # the ends let go as tongues of their own
            for u in (.55, .82): P = s.line(q, [u])[0]; s.lumps.append(Lump(P[0], s.root[1] + 1, s.root[1] + 1 - P[1], 6.4 * q['w'] * (1.25 - .4 * u), math.cos(math.radians(s.root[3] + q['a'])) * 2.4, 0, .8, s.r.randint(13, 19), 0, 0, s.r.uniform(-1, 1), 2.6, .3))
    def line(s, q, U):
        x, y, up, w, _ = s.root; a = math.radians(w + q['a']); X, Y = math.cos(a), math.sin(a) * .75; sw = lambda u: 10 * u ** 2.2 * math.sin(q['ph'] + s.t * .3 - u * 2) + 5 * u * math.sin(q['ph'] * 3 + s.t * .75 - u * 7.5)
        return [(x + X * q['R'] * u - Y * sw(u), y + Y * q['R'] * u + X * sw(u) - (up * (1 - min(1, u * 1.6)) + 4 + 15 * u ** 3)) for u in U]
    def draw(s, sc, t):
        if s.t < 0: return
        s.root = s.mouth() if s.off is None else s.root; s.t += 1; x, y = s.root[:2]; W0, H0 = 300, 230; X0, Y0 = fl(x) - 150, fl(y) - 130; g = np.full((H0, W0), -9.); C = np.zeros((H0, W0)); live = False
        for l in s.lumps: l.step(); l.lay(g, (X0, Y0, W0, H0), C)
        s.lumps = [l for l in s.lumps if l.t < l.life]
        if s.off is None and s.t > 6:                # rags fly out of the ends while it stands
            for q in s.F[s.t % 2::2]:
                if s.t - q['d'] > q['R'] / 10.5: P = s.line(q, [s.r.uniform(.8, 1)])[0]; w_ = math.radians(s.root[3] + q['a']); s.lumps.append(Lump(P[0], y + 1, y + 1 - P[1], s.r.uniform(3.2, 6.4) * q['w'], math.cos(w_) * s.r.uniform(3.5, 6), math.sin(w_) * 2.2, s.r.uniform(-.3, .9), s.r.randint(7, 12), 0, 3, s.r.uniform(-1.4, 1.4), 1.2, .4))
        J = []
        for q in s.F:
            u1 = min(1, max(0, (s.t - q['d']) * 10.5 / q['R'])); u0 = 0 if s.off is None else ((s.t - s.off) * 9 - 3 * q['d']) / q['R']; u0 = max(0, u0)
            if u1 - u0 < .06: continue
            live = True; J.append((q, u0, u1, *s.field(q, u0, u1, X0, Y0, W0, H0)))
        for q, u0, u1, box, u, v, hw, px in J:       # one body of heat: where two tongues meet there is gold between their white, never a line
            k = s.t; f = nz(px * .055 - k * .55 + q['seed'], v * .11 + q['seed']); fine = nz(px * .1 - k * 1.1 + 9, v * .3 + q['seed']); roll = lambda n, o: nz(px / n - k * .6 + o + q['seed'], px * 0 + o); lick = np.where(v < 0, .45 + 1.35 * roll(13, 3) ** 1.5 + .35 * roll(5, 8), .5 + .9 * roll(9, 20)); lick = np.minimum(lick, 1.1 + max(0, k - 9) * .16); far = u / max(.01, u1)
            Q = np.abs(v) / np.maximum(.1, hw * (1 + (lick - 1) * np.clip(px / 24, 0, 1))) + (f - .5) * .8 * np.minimum(1, px / 26) + (fine - .5) * 1.3 * np.clip(px / 60, 0, .8); hole = nz(px * .085 - k * .62 + 5, v * .2 + q['seed']) * .72 + fine * .28 - np.maximum(0, far - .34) * 1.0 - max(0, 8 - k) * .16
            h = np.minimum(1 - Q, np.where(px > 24 + 26 * f, hole * 2.2 - .04, 9)) - (0 if s.off is None else .035 * (s.t - s.off)) - 1.1 * np.clip(1 - (px - 10 - 26 * f) / 26, 0, 1); h = np.where(far < 1, h, -9); G = g[box]; c = h > G; G[c] = h[c]; C[box][c] = far[c]
        if s.off is None or s.t - s.off < 3: live = True; s.birth(g, C, X0, Y0)
        if not live and not s.lumps: return
        g = flames(g, C, s.t)
        gy = fl(y) + 1; sc.put(Cell({(a + X0, b + Y0 - gy): str(g[b, a]) for b, a in zip(*(q.tolist() for q in np.nonzero(g != ' ')))}, True), 0, gy, shadow=False, z=2)
    def birth(s, g, C, X0, Y0):                      # a thick torn jet, then clots that overtake each other, gold where one runs over the next
        H0, W0 = g.shape
        for i, l in enumerate(s.B):
            age = s.t - l['b']; q = l['q']
            if age <= 0: continue
            far = min(q['R'] * .86, 5 + l['v'] * age * (1 - .03 * min(12, age))); k = max(0, age - 4) / 5 + max(0, s.t - 10) * .14 if far > 40 else max(0, age - 6.5) / 5
            if k >= 1: continue
            way = lambda D: s.line(dict(q, a=(q['a'] + l['da']) * min(1, .25 + D / 62)), [D / q['R']])[0]; (x, y), (bx, by) = way(far), way(max(0, far - 7)); mx, my = s.root[0], s.root[1] - s.root[2]; o = max(1, math.hypot(x - mx, y - my)); dx, dy = (x - bx) / 7 + (x - mx) / o * 1.6, (y - by) / 7 + (y - my) / o * 1.6; n = max(1e-6, math.hypot(dx, dy)); dx, dy = dx / n, dy / n; f = 1 if math.cos(math.radians(s.root[3])) >= 0 else -1
            r = l['r'] * (5.2 + 5.6 * min(1, far / 55)) * min(1, .55 + age * .25) * (1 - .3 * k); R = fl(r * (2.4 + l['st'])) + 2; cx, cy = x - X0, y - Y0; x0, x1, y0, y1 = max(0, fl(cx - R)), min(W0, fl(cx + R)), max(0, fl(cy - R)), min(H0, fl(cy + R))
            if x1 <= x0 or y1 <= y0: continue
            X, Y = np.meshgrid(np.arange(x0, x1) + .5 - cx, np.arange(y0, y1) + .5 - cy); a = (X * dx + Y * dy) / r; b = (Y * dx - X * dy) / r; back = np.maximum(0, -a) / (1 + min(l['st'], far / r * .7)); d = (np.where(a > 0, a * .8, back) ** 1.25 + np.abs(b * (1 + back * .7)) ** 1.25) ** .8
            A_, B_ = a * r, b * r; e = nz(A_ * .13 + l['seed'] - s.t * .25, B_ * .22 + l['seed']); fine = nz(A_ * .13 + 9 + l['seed'] - s.t * .5, B_ * .36 + 4 + .7 * np.sin(A_ * .3 + l['ph'])); th = np.arctan2(b, a); peak = 1 - 2 * np.abs(nz(np.cos(th) * 2.3 + l['seed'] + 9, np.sin(th) * 2.3 + s.t * .22 + l['ph']) - .5); D = d * (1.14 - .4 * peak ** 3) + (e - .5) * .65 + (fine - .5) * (.7 + back * .9); h = np.minimum(1 - D, (fine * .5 + e * .5 - k * .8) * 2) * (1 - .3 * k); h = np.where((X + x) * f > mx * f - 1, h, -9)
            G = g[y0:y1, x0:x1]; G[D < 1.12] -= .3 * min(1, far / 20); G[D < 1.12] = np.maximum(G[D < 1.12], np.where(G[D < 1.12] > -.3, .05, -9)); c = h > G; G[c] = h[c]; C[y0:y1, x0:x1][c] = (np.clip(D, 0, 1) * .4 + .5 * min(1, far / 75) + .2 * k)[c]
    def field(s, q, u0, u1, X0, Y0, W0, H0):
        U = np.linspace(u0, u1, 11); A = np.array(s.line(q, U)) - (X0, Y0); m = 22; x0, y0 = np.clip(np.floor(A.min(0) - m), 0, (W0 - 2, H0 - 2)).astype(int); x1, y1 = np.clip(np.ceil(A.max(0) + m), 2, (W0, H0)).astype(int); x, y = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
        best = np.full(x.shape, 1e9); u = np.zeros(x.shape); v = np.zeros(x.shape)
        for i in range(10):
            a, e = A[i], A[i + 1] - A[i]; L2 = max(1e-6, e @ e); k = np.clip(((x - a[0]) * e[0] + (y - a[1]) * e[1]) / L2, 0, 1); dx, dy = x - a[0] - k * e[0], y - a[1] - k * e[1]; dd = np.hypot(dx, dy); c = dd < best; best[c] = dd[c]; u[c] = (U[i] + (U[i + 1] - U[i]) * k)[c]; v[c] = np.where(dy >= 0, dd, -dd)[c]
        px = u * q['R']; hw = (1.6 + 8.2 * np.sin(np.minimum(1, u / .6) * math.pi / 2) ** 1.3) * (1 - .55 * np.clip((u - .5) * 2, 0, 1)) * q['w'] * np.clip((u1 - u) * q['R'] / 46, 0, 1) ** .95 * (np.clip((u - u0) * q['R'] / 30, 0, 1) if u0 else 1); return np.s_[y0:y1, x0:x1], u, v, hw * np.where(v < 0, 1.25, .85), px
