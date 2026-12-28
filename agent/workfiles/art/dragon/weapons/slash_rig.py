# slash_rig.py: him with the tail of Three Ends: Blade (lash_rig.py's tail as drawn, fire on its edges), Wyvern (turns and goes over himself, his tail one chain with him), film (a move as two tables: body, tail)
from slash_air import *
import him
from slash_ring import ring
WOUND = {'right': ((184, -56), (150, -20), (96, 0), (40, 0), (8, 0), (-14, 0)), 'down': ((14, -50), (50, -20), (96, 0), (136, 0), (166, 0), (186, 0)), 'up': ((30, -50), (-30, -20), (-80, 0), (-120, 0), (-150, 0), (-172, 0))}      # flat on the turf close round him: from behind his hip along his near side, the ends beside the near forepaw; from the front before his paws
HEAT = {0: ('n', 'b'), 1: ('b', 'b'), 2: ('b', 'y'), 3: ('y', 'W')}
class Blade(Lash):
    """mode a: hangs behind him, b: wound round him, c: carried high. heat 0 to 3: how hot its edges are, hand: [az el st] of each link while a film leads it"""
    def __init__(s, c, me=None, lv=None, root=None, mode='a'): s.mode = mode; s.hand = s.held = None; s.heat = None; s.flare = 0.; s.gleam = 0.; s.gone = False; s.lain = 9; super().__init__(c, me, lv, root, 'c'); s.open = .35 if mode == 'b' else 1.
    def goal(s, i):
        a, e, st = super().goal(i); d = s.me.dir if s.me else 'right'; u = i / max(1, s.N - 1)
        if s.mode == 'c': e += 34 * u
        if s.mode == 'b':
            R = WOUND['right' if d in ('right', 'left') else d]; q = u * (len(R) - 1); j = min(int(q), len(R) - 2); a, e = (lerp(p, r, q - j) for p, r in zip(R[j], R[j + 1])); a = 180 - a if d == 'left' else a; st = (.98, .86, .8)[s.lv - 1] * ((1.3, 1.4, 1.1)[s.lv - 1] if d == 'down' else 1)
        return a, e, st
    def nodes(s, P=None, base=None, n=None):
        if s.mode != 'b' or s.hand or not s.me or s.me.dir != 'down': return super().nodes(P, base, n)
        s.me.dir_ = 'right'; o = super().nodes(P, base or (s.me.x + 5, s.me.y - (3, 3, 0)[s.lv - 1], max(1.4, 7 - s.me.m['hip'][1] * .8)), n); s.me.dir_ = 'down'; return o       # the kit folds a tail behind him seen from the front: wound it lies before his paws
    def base(s):
        me = s.me
        if not me or (me.yaw is None and not me.roll): return super().base()
        x, y = s.root; up = me.m['lift']
        if me.yaw is not None: a = math.radians(me.yaw); r = him.Z[me.body] * 11; return me.x - math.cos(a) * r, me.y - math.sin(a) * 6 - 1, -y + up
        x, y = me.rolled(x, y); return me.x + me.f * x, me.y, -y + up
    def tick(s):
        s.lain = 0 if s.hand or s.mode != 'b' or s.gone else s.lain + 1
        if not s.hand and s.mode != 'b': return super().tick()
        if not s.hand:                              # wound: each link the short way round to where it lies
            s.old = s.now if hasattr(s, 'now') else (s.nodes(), [list(p) for p in s.P], s.base()); s.flash -= 1; s.pin = s.tw = None
            for i in range(s.N): g = s.goal(i); k = .4 - .12 * i / s.N; d = (g[0] - s.P[i][0] + 180) % 360 - 180; s.P[i] = [s.P[i][0] + d * k, lerp(s.P[i][1], g[1], k), lerp(s.P[i][2], g[2], k)]
            s.now = (s.nodes(), [list(p) for p in s.P], s.base()); return
        s.old = s.now if hasattr(s, 'now') else (s.nodes(), [list(p) for p in s.P], s.base()); s.flash -= 1; s.pin = s.held; s.tw = None; s.arch = s.arch_to = 0.; s.P = [list(q) for q in s.hand]; s.now = (s.nodes(), [list(p) for p in s.P], s.base()); s.smearing and s._trace()
    def tip(s): N = s.nodes(); (a, b, h), (x, y, g) = N[-2:]; d = math.dist((a, b - h), (x, y - g)) or 1; k = (9, 13, 16)[s.lv - 1]; return x + (x - a) / d * k, y - g + (y - g - b + h) / d * k
    def layer(s, i, N):
        if s.me and (s.me.yaw is not None or s.me.roll): return 1 if (N[i][1] + N[i + 1][1]) / 2 > s.me.y - 1.2 and (s.me.yaw is None or math.sin(math.radians(s.me.yaw)) < .5) or (s.me.roll and i > 0) else 0
        if s.mode == 'b' and not s.hand and s.me and s.me.dir == 'up': return 1 if N[i + 1][1] > s.me.y - 1 else 0
        return super().layer(i, N)
    def paint(s, which):
        if s.gone: return {}                    # faster than one sees: only its rags are drawn (slash_air.py whip)
        if s.lain > 0 and s.me and s.me.yaw is None and not s.me.roll:      # it lies: one ring round him
            if which: return {}
            heat = s.heat if s.heat is not None else (0, .6, 1.)[s.lv - 1]; lull = (s.now_ % 84) / 40; return ring(s, s.me.dir, heat, s.gleam if s.gleam > 0 else lull if lull < 1.05 else None, (s.lain + 1) / 5)
        px = super().paint(which); return s.fire(px) if px else px
    def fire(s, px):                                # the upper edge of the outer half glows; now and then a flame runs along it to the end and leaves it
        N = s.nodes(); f, X0, Y0 = (s.me.f, s.me.x, s.me.y) if s.me else (1, s.x, s.y); up0 = round(s.me.m['lift']) if s.me else 0; V = [((x - X0) * f, y - Y0 - h + up0) for x, y, h in N]; L = s.lv; t = s.now_; n = len(V) - 1; heat = s.heat if s.heat is not None else (0, .6, 1.)[L - 1]; o = dict(px); gl = {}
        S = [(lerp(a[0], b[0], j / 4), lerp(a[1], b[1], j / 4), (i + j / 4) / n) for i, (a, b) in enumerate(zip(V, V[1:])) for j in range(4)] + [(*V[-1], 1.)]; ends = [(x, y) for x, y, _ in getattr(s, 'ends', [])]
        def far(x, y):                              # 0 at his hips, 1 where the ends part, 1.6 at a point
            d, u = min((math.hypot(x - a, y - b), w) for a, b, w in S); return u + (min(1, d / 26) * .6 if u > .9 else 0)
        z = (74, 56, 46)[L - 1]; run = [((t + k * z * .5) % z) / z * 2.6 for k in range(1)]; hot = HEAT[max(0, min(3, int(heat + 1)))]
        for (x, y), v in px.items():
            top = (x, y - 1) not in px
            if not top and (x, y - 2) in px: continue
            u = far(x, y)
            if u < .45: continue
            g = soft(x * .5 + t * .07, y * .5 - t * .05, 11) + .16 * math.sin(t * .13 + u * 5)
            if not top and v in ('wknp' if L == 3 else 'wknpu') and g < .3 + .16 * max(0, heat) + .1 * L: o[x, y] = hot[1 if g < .16 + .1 * heat else 0]
            elif top and v == 'k' and heat > 1.2 and g < .1 + .14 * heat: o[x, y] = 'n' if heat < 2.4 else 'b'
            if not top: continue
            for r in run:
                w = u - r; c_ = math.exp(-(w / (.12 + .04 * L)) ** 2) if w > 0 else math.exp(-(w / (.26 + .05 * L)) ** 2); h = c_ * (3.2, 4.8, 5.6)[L - 1] * (.4 + 1.1 * soft(x * .9, t * .6, 7)) * (1 - max(0, r - 1.7) / .5)
                if h > 1.2 and (s.mode != 'b' or u > 1): gl.update({(x - fl(q * q * .06), y - q): ('W' if q < h * .5 and c_ > .8 else 'y' if q < h * .7 else 'b') for q in range(0, int(h) + 1) if q < h * .6 or noise2(x, y - q - t, 4) > .35})
            if s.flare > .1 and (s.mode != 'b' or s.smearing):
                h = s.flare * (4, 6, 8)[L - 1] * min(1, (u - .4) * 1.6) * (soft(x * .8, t * .8, 5) * 1.7 - .5)
                if h > 1: gl.update({(x - fl(q * .3), y - q): ('W' if q < h * .28 else 'y' if q < h * .7 else 'b') for q in range(0, int(h) + 1) if q < h * .6 or noise2(x, y - q - t, 4) > .4})
        if s.mode == 'b' and not s.hand and not s.gleam: s.lull = (t % 84) / 46
        else: s.lull = 0
        if s.lull and s.lull < 1.1: o = {q: (HOTTER.get(v, v) if v != 'k' and abs(far(*q) - s.lull * 1.7) < .13 else v) for q, v in o.items()}      # at rest a light goes along it now and then
        if s.gleam > 0: o = {q: (HOTTER.get(v, v) if v != 'k' and abs(far(*q) - (s.gleam * 1.7)) < .16 else v) for q, v in o.items()}
        return {**{q: v for q, v in gl.items() if q not in o or o[q] == 'k'}, **{q: v for q, v in o.items() if not (v == 'k' and q in gl)}}
class Wyvern(Beast):
    """yaw: where he looks while he turns, 0 right, 90 to us, 180 left, 270 away; roll: degrees he has gone over backward"""
    yaw = None; roll = 0.
    def rolled(s, x, y): py = round(-15 * him.Z[s.body]); a = math.radians(s.roll); u, v = math.cos(a), math.sin(a); y -= py; return x * u + y * v, -x * v + y * u + py
    def cell(s):
        if not s.roll: return super().cell()
        U, O, s.under, s.over = s.under, s.over, [], []; q = super().cell(); s.under, s.over = U, O; q = (q.flip() if s.f < 0 else q).px; near = lambda p: any((p[0] + a, p[1] + b) not in q for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        src = {p: v for p, v in q.items() if not (v == 'k' and near(p))}; a = math.radians(s.roll); u, v = math.cos(a), math.sin(a); px = {}; py = round(-15 * him.Z[s.body])
        for X in range(-46, 47):
            for Y in range(-62, 32):
                n = {}
                for i in (-.33, 0, .33):
                    for j in (-.33, 0, .33): x, y = X + i, Y + j - py; c = src.get((fl(x * u - y * v), fl(x * v + y * u) + py)); n[c] = n.get(c, 0) + (1.35 if c == 'k' else 1)
                c = max(n, key=n.get)
                if c: px[X, Y] = c
        px = ink(px); g = {}
        for f in U: g.update(f(s) or {})
        g.update(px)
        for f in O: g.update(f(s) or {})
        s.seen = px; q = Cell(g, True); return q.flip() if s.f < 0 else q
def mixed(R, t):                                    # rows (frame, values.., how it gets there); before the first and past the last it stands
    if t <= R[0][0]: return R[0][1]
    for (f, a, *_), (g, b, *h) in zip(R, R[1:]):
        if t <= g:
            u = EASE[h[0] if h else 'both']((t - f) / (g - f))
            if isinstance(a, dict): return {n: (tuple(lerp(p, q, u) for p, q in zip(a.get(n, gait.REST.get(n, 0)), b.get(n, gait.REST.get(n, 0)))) if isinstance(gait.REST.get(n, 0), tuple) else lerp(a.get(n, gait.REST.get(n, 0)), b.get(n, gait.REST.get(n, 0)), u)) for n in {*a, *b}}
            return [lerp(p, q, u) for p, q in zip(a, b)]
    return R[-1][1]
TURNS = ('right', 'down', 'left', 'up')
def film(me, T, B, W_, n, on={}, lag=2.2, turning=False, pins=((0, (0, 0, 0)),), opens=((0, (1,)),)):
    """B: (frame, numbers of his pose and x y yaw roll, how); W_: (frame, (az behind him, more at the end, el, more at the end, stretch), how). every link reads the table lag * its place late: the hips throw, the end comes last. on: {frame: fn}"""
    x0, y0 = me.x, me.y; me.calm = False; me.breath = (0, 0); f = me.f; home = me.dir
    for k in range(n):
        m = mixed(B, k); me.x, me.y = x0 + f * m.get('x', 0), y0 + m.get('y', 0); me.roll = m.get('roll', 0) % 360; me.roll = 0 if me.roll < 2 or me.roll > 358 else me.roll; yaw = m.get('yaw', 0); p = {**gait.REST, **{a: b for a, b in m.items() if a in gait.REST}}
        if turning and 1 < yaw % 360 < 359:
            q = math.floor(yaw / 90 + .5); r = yaw - 90 * q; d = TURNS[q % 4]; e = r / 45; me.yaw = yaw
            if q % 2 == 0: b = 1 if q % 4 == 0 else -1; p['hip'] = (p['hip'][0] + 4.5 * abs(e), p['hip'][1]); p['chest'] = (p['chest'][0] - 4.5 * abs(e), p['chest'][1])
            else: w = -1 if q % 4 == 1 else 1; p['turn'] += w * e * 5; p['sway'] += w * e * 3; p['rump'] -= w * e * 4
            d != me.dir and setattr(me, 'dir', d)
        else: me.yaw = None; me.dir != home and setattr(me, 'dir', home)
        me.m = p; H = []
        for i in range(T.N):
            u = i / (T.N - 1); a, ka, e, ke, st = mixed(W_, k - lag * u); q = mixed(B, k - lag * u); a = 180 + a + ka * u; a = 180 - a if home == 'left' else a; H.append((a + q.get('yaw', 0), e + ke * u - q.get('roll', 0), st * (.86 if turning and T.lv == 3 and 20 < q.get('yaw', 0) % 360 < 340 else 1)))
        T.hand = H; X, h, w, *Y = mixed(pins, k); T.held = (X, Y[0] if Y else y0, h, w) if w > .01 else None; T.open = mixed(opens, k)[0]; k in on and on[k](); yield
    T.hand = T.held = None; T.open = .3 if T.mode == 'b' else 1.; me.yaw = None; me.roll = 0
