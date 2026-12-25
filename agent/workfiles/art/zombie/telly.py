# telly.py: the old Screen made anew (the user 2026-12-25: dark and old, thrown around, its cable, its rods, a picture that comes out, sound waves), new at three levels. a box in space (solid.py) in any
# turn, on a cable that hangs by itself. its light is dead: grey green in the tube, and the grass before it goes dark. The sets: tellycable.py a, tellyout.py b, tellyloud.py c
from scene import *
from rot import fx
import solid
D = .6; G = .2
LV = {1: dict(box=(13, 15, 10), cable=17, at=17, drag=0), 2: dict(box=(25, 23, 12), cable=21, at=23, drag=22), 3: dict(box=(29, 31, 15), cable=25, at=29, drag=27)}      # height, width, depth; cable at rest; how far before him it stands; how far behind it drags
SNOW = 'Wggk'                                        # what the tube throws: snow, dead green
def grain(u, v, seed): return soft(u * .45, v * 1.3, seed) * .7 + noise2(int(u), int(v * 2), seed) * .3
def figure(X, Y, t, s=1.0):                          # who is in there, seen small and far: a long pale one, its face a hole; X across, Y up from the foot of the glass
    X, Y = X / s, Y / s; X -= .5 * math.sin(t * .05) + (.8 if noise2(int(Y), t // 3, 2) > .86 else 0)
    if 6 <= Y < 9.4 and abs(X) < 1.7: return 'k' if Y < 8 and abs(X) > .3 and abs(X) < 1.4 else 'W'
    if 5 <= Y < 6 and abs(X) < .7: return 'W'
    if 0 <= Y < 5 and abs(X) < 2.4 - .5 * (Y < 2.5): return 'W' if abs(X) < 1 else 'l'
    if 1.2 < Y < 4.6 and 2.4 <= abs(X) < 3.2: return 'l'
def pic(X, Y, t, m, big=1.0):
    """a place on the glass -> letter. m: snow, who (someone stands in the snow), near (its face at the glass), dark, white, line (it dies to a line)"""
    if m == 'dark': return 'k'
    if m == 'white': return 'W'
    if m == 'line': return 'W' if abs(Y - 5) < .7 else 'k'
    if m == 'near':                                   # its face against the glass, from within
        x, y = X, Y - 5.5
        if abs(x) < 4.6 and abs(y) < 5.4: return 'k' if (1 < abs(x) < 3.2 and .4 < y < 2.8) or (abs(x) < 1.2 and -3.8 < y < -1.4) else 'W' if abs(x) + abs(y) < 5.6 else 'l'
    if m == 'who':
        if c := figure(X, Y, t, big): return c
        if any(figure(X + a, Y + b, t, big) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): return 'k'
    roll = (Y + t * .45) % 15 < 1.2; z = noise2(math.floor(X), math.floor(Y), t // 2)
    return 'l' if roll and z > .3 else 'W' if z > .95 else 'l' if z > .86 else 'g' if z > .45 else 'k'
class Telly:
    """p: its middle in space (y in depth, seen at D), a the way it stands, n the way its glass looks. mode: hang (on his fist), drag (behind him), set (stands), free (a script moves it). m: the picture"""
    def __init__(s, me, mode=None):
        s.me, s.c, s.L = me, me.c, me.level; q = LV[s.L]; s.h, s.w, s.d = q['box']; s.mode = mode or ('hang' if s.L == 1 else 'drag'); s.m = 'who'; s.t = 0; s.v = [0.0, 0.0, 0.0]; s.cable = q['cable']; s.flash = 0; s.holes = []; s.hold = True; s.rut = 0; s.shake = 0; s.dents = 0; s.cord = None; s.extra = []; s.rods = 1; s.z = None; me.tv = s; s.lit = 1.0; s.tilt = 0; s.stub = {}
        f = me.f; s.a, s.n = solid.stand(24 * f); s.p = [me.x + (q['at'] if s.mode != 'drag' else -q['drag']) * f, me.y / D + 1.5, s.h / 2]; s.c.each.append(s.draw)
        for _ in range(60): s.tick()
    def fist(s): m = s.me; h = m.hand(0) if m.side_ == 'right' else (5, -9); return [m.x + m.f * h[0], m.y / D + 1, m.lift - h[1]]
    def pt(s, u, v, w): b = solid.cross(s.n, s.a); return [s.p[i] + s.a[i] * u + b[i] * v + s.n[i] * w for i in range(3)]      # a place on it: up, across, out of the glass
    def plug(s): return s.pt(-s.h * .2, 0, -s.d / 2)
    def glass(s): return s.pt(*GLASS[s.L][:2], s.d / 2)
    def tick(s):
        s.t += 1; f = s.me.f; q = LV[s.L]; h = s.fist()
        if s.mode == 'hang':                          # a weight on a string: it lags, swings, turns a little
            want = [h[0] + 9 * f, h[1] + 1, max(s.h / 2 + .5, h[2] - 1 - s.h * .62)]
            for i in range(3): s.v[i] = (s.v[i] + (want[i] - s.p[i]) * .16) * .8; s.p[i] += s.v[i]
            s.a, s.n = solid.stand(24 * f + s.v[0] * 4); k = max(-34, min(34, -s.v[0] * 9)); s.a, s.n = (solid.spin(e, (0, 1, 0), k) for e in (s.a, s.n)); s.p[2] = max(s.h / 2, s.p[2])
        if s.mode == 'drag':                          # tipped on its hind edge, the cable over his shoulder
            x0 = s.p[0]; gap = (s.me.x - s.p[0]) * f; go = max(0, gap - q['drag']); s.p[0] += f * min(go, 3.5); s.p[1] += (s.me.y / D - 1 - s.p[1]) * .2; d = abs(s.p[0] - x0); s.rut += d; s.tilt += ((17 if d > .1 else 7) - s.tilt) * .2
            s.a, s.n = solid.stand(16 * f); s.a, s.n = (solid.spin(e, (0, 1, 0), s.tilt * f + (1.5 * (s.t % 2) if d > .1 else 0)) for e in (s.a, s.n)); s.p[2] = s.h / 2 + math.sin(math.radians(s.tilt)) * s.w * .42
            if d > .1: x = s.p[0] - f * s.w * .4; rut(s.c, x, s.me.y - .5, d, s.L); s.t % 5 == 0 and s.c.burst('uwk', x, s.me.y, 0, 1 + (s.L > 2), .9, 180 if f > 0 else 0, 50, lift=1, shape='chip', rest=14, glow=False)
    def stood(s, x=None, yaw=24): f = s.me.f; s.mode = 'set'; s.p = [s.me.x + LV[s.L]['at'] * f if x is None else x, s.me.y / D + 1.5, s.h / 2]; s.a, s.n = solid.stand(yaw * f)
    def draw(s, sc, t):
        s.tick(); me, L = s.me, s.L; X, Y = round(s.p[0]), round(s.p[1] * D); Z = s.p[2]; low = max(0, Z - s.h / 2); r = s.w * .6 - min(4, low * .1)
        sc.flat(Cell({(x, y): 'g' for x in range(-22, 23) for y in range(-5, 7) if (x / (r + 2)) ** 2 + ((y - 1) / (2.6 + L * .5)) ** 2 <= 1}), X, Y)
        if s.m not in ('dark', 'line') and low < 3 and s.n[1] > .3 and s.lit: s.dead(sc)
        if s.hold: s.draw_cable(sc)
        g = s.px(); z = s.z if s.z is not None else (.6 if Y >= me.y - 1 else -1); sc.put(Cell(g, True), X + (t % 2 if s.shake else 0), Y, lift=0, shadow=False, z=z); s.flash = max(0, s.flash - 1)
        if s.hold and me.side_ == 'right': h = me.hand(0); sc.put(Cell(ink({(round(h[0]) * me.f + a, round(h[1]) + b): 'ep'[(a + b) > 0] for a in (0, 1) for b in (0, 1)}), True), round(me.x), round(me.y), lift=me.lift, shadow=False, z=.7)
    def px(s):
        L = s.L; oz = s.p[2]; g = ink({(x, y - round(oz)): c for (x, y), c in solid.box((s.h, s.w, s.d), s.a, s.n, lambda *q: s.tex(*q)).items()}); X0, Y0 = round(s.p[0]), round(s.p[1] * D); see = lambda p: (p[0] - X0, p[1] * D - p[2] - Y0); under = {}
        for i_, (way, tones) in enumerate(LIMBS[L]):  # rods, legs, torn cables: thin things that stand off it, seen where the box does not hide them; stub: how much of rod i is there
            k_ = s.stub.get(i_, 1)
            if way[0] == 'rod' and (not s.rods or k_ < .1): continue
            pts = [see(s.pt(*(lerp(b, e, k_) for b, e in zip(way[1], q)))) for q in way[1:]]; one = {}
            for i, (p, q) in enumerate(zip(pts, pts[1:])): line(one, p, q, 1, tones[min(i, len(tones) - 1)])
            under.update(one if way[0] == 'rod' else ink(one))
        out = {**under, **g}
        if L == 3 and s.n[1] > .1:                    # cables hang out of it, over its front, and swing late
            for i, (v, l) in enumerate(((-11, 9), (-7, 13), (12, 11))): a = see(s.pt(s.h * -.08 - 2 * i, v, s.d / 2 + .5)); sw = -s.v[0] * .8 + math.sin(s.t * .06 + i) * .8; one = {}; [one.__setitem__((round(x), round(y)), 'w' if j % 5 else 'u') for j, (x, y) in enumerate(curve([a, (a[0] + sw * .3, a[1] + l * .5), (a[0] + sw, min(-1 + 2, a[1] + l))]))]; out.update(ink(one))
        for fn in s.extra: out.update(fn(s, see) or {})
        if s.p[2] > 0: out = {q: v for q, v in out.items() if q[1] <= 5}
        return {q: 'W' if s.flash and v != 'k' else v for q, v in out.items()}
    def tex(s, face, u, v, tone, l, w):
        L = s.L; gu, gv, gh, gw = GLASS[L]
        if face == 'front':
            U, V = u - gu, v - gv
            if L == 1:                                # a round tube in black bakelite, one knob left of two, a crack from its rim
                if abs(u) > l / 2 - 2 and abs(v) > w / 2 - 2 and abs(u) + abs(v) > l / 2 + w / 2 - 2: return
                r = math.hypot(U, V)
                if r < gh / 2: return 'k' if s.m != 'white' and abs(V - 2.6 + .7 * U + (U > 1.5) * 1.2) < .6 and U > -1.5 else pic(V, U + gh / 2, s.t, s.m, .8)
                if r < gh / 2 + 1.2: return 'u' if U - V > 0 else 'w'
                if math.hypot(u - 2.6, v - 5.4) < 1.2: return 'o'
                if math.hypot(u + 2.4, v - 5.4) < 1.2: return 'k'
                return 'u' if u > l / 2 - 1.2 and noise2(int(v), 1, 3) > .25 else 'n' if v < -w / 2 + 1.4 else 'k' if u < -l / 2 + 1.5 else 'w' if grain(u, v, 4) > .55 else 'n'
            if L == 2:                                # wet boards, split; the tube deep in them; the cloth before the speaker torn open
                if abs(U) <= gh / 2 and abs(V) <= gw / 2:
                    if abs(U) > gh / 2 - 1.6 and abs(V) > gw / 2 - 1.6: return 'k'
                    return pic(V, U + gh / 2, s.t, s.m, 1.0)
                if abs(U) <= gh / 2 + 1.3 and abs(V) <= gw / 2 + 1.3: return 'u' if U > gh / 2 else 'k'
                if u < -3.4 and abs(v) < 8.6 and u > -10:
                    if math.hypot((u + 6.6) * 1.2, v - 2.5) < 2.9 + 1.6 * noise2(int(math.atan2(u + 6.6, v - 2.5) * 3), 5): return 'k'
                    return 'u' if (int(u + 40) + int(v + 40)) % 2 else 'w' if v < 6 else 'n'
                if abs(v - 9.8 - .5 * math.sin(u * .6)) < .5 and u < 6: return 'k'
                n = grain(v * .5, u * .8, 11) - .1 * (v > 6); return 'g' if u < -9 and noise2(int(v), int(u), 6) > .78 else 'u' if u > l / 2 - 1.2 and n > .3 else 'u' if n > .62 else 'w' if n > .26 else 'n'
            a = math.atan2(U, V); jag = 1 + .3 * noise2(int((a + 4) * 2.6), 7) - .3 * noise2(int((a + 4) * 2.6 + 1), 9)      # broken in: only teeth of glass left round the hole, and it is deep in there
            k = max(abs(U) / (gh / 2), abs(V) / (gw / 2))
            if k < .82 * jag: return s.inside(V, U + gh / 2)
            if k < 1: return 'W' if noise2(int(u), int(v), 5) > .7 else 'l' if noise2(int(u), int(v), 6) > .45 else 'g'
            if k < 1.1: return 'w'
            if abs(abs(v) - w / 2 + 2.2) < .6 or abs(u - l / 2 + 2) < .6: return 'u' if noise2(int(u / 2), int(v / 2), 3) > .4 else 'w'      # iron bands, rusted
            if abs(abs(v) - w / 2 + 2.2) < 1.6 and int(u + 40) % 7 == 0: return 'o'
            if u < -8 and abs(v) < 9 and int(u + 30) % 2: return 'k'
            return 'n' if grain(u, v, 9) > .66 else 'k' if grain(u, v, 9) < .3 else 'w' if noise2(int(u / 2), int(v), 4) > .8 else 'n'
        if L == 1 and (face in ('end', 'back') and abs(v) > w / 2 - 1.4 or face in ('side', 'back') and abs(u) > l / 2 - 1.4): return
        if face == 'back': return {1: 'k' if int(u + 40) % 3 == 0 and abs(v) < 5 else 'n', 2: 'k' if int(u + 40) % 4 == 0 and abs(v) < 7 and u > -4 else 'w' if grain(v, u, 3) > .3 else 'n', 3: 'k' if int(u + 40) % 3 == 0 or int(v + 40) % 6 == 0 else 'w' if noise2(int(u), int(v), 2) > .7 else 'n'}[L]
        if L == 1: return (('w' if noise2(int(u), int(v), 8) > .25 else 'u' if v < 0 else 'n') if face == 'end' else 'k' if int(u + 40) % 3 == 0 and abs(v) < 3.6 else 'wnk'[tone])
        if L == 2: n = grain(v * .6, u, 21); return 'k' if abs(v - 2 - .6 * math.sin(u * .5)) < .4 and noise2(int(u / 5), 3) > .3 else ('uuw' if n > .66 else 'wwn' if n > .28 else 'nnk')[tone]
        return 'u' if noise2(int(u / 2), int(v / 2), 12) > .9 else ('wnk' if grain(v, u, 5) > .55 else 'nnk' if grain(v, u, 5) > .25 else 'kkk')[tone]
    def inside(s, X, Y):                              # level 3: something moves behind it, long, slowly; two eyes stop now and then
        if s.m == 'white': return 'W'
        if s.m in ('dark', 'line'): return 'k'
        t = s.t; x = 5.5 * math.sin(t * .045); y = 9.5 + 1.2 * math.sin(t * .08); stare = t % 90 > 34
        if s.m != 'snow' and stare and abs(abs(X - x) - 2.4) < .9 and abs(Y - y) < .8 and t % 90 not in (60, 61, 62): return 'W'
        if s.m != 'snow' and math.hypot((X - x) * .8, Y - y) < 4.6: return 'n' if math.hypot((X - x) * .8, Y - y - .8) < 3.6 else 'g' if noise2(int(X), int(Y), t // 4) > .4 else 'k'
        if s.m != 'snow' and Y < 7 and abs(X - x * .6 - 2.2 * math.sin(Y * .5 + t * .06)) < 2.2 + Y * .2: return 'n' if noise2(int(X), int(Y)) > .25 else 'k'
        z = noise2(int(X), int(Y), t // 3); return 'g' if z > (.86 if s.m != 'snow' else .55) else 'W' if s.m == 'snow' and z < .06 else 'k'
    def dead(s, sc):                                  # its light: the grass before it goes dark in torn lines, new ones every few frames
        L, f = s.L, (1 if s.n[0] > 0 else -1); R = (30, 38, 46)[L - 1] * s.lit; px = {}; sd = s.t // 4; x0, y0, _ = s.glass()
        for b in range(-9 - 2 * L, 13 + 2 * L):
            for a in range(4, round(R)):
                h = s.w * .3 + a * .22
                if abs(b - a * .16) > h * .7: continue
                if soft(a * .8 + sd * 1.7, b * 1.6, sd % 7) < .4 * (1.1 - a / R) and noise2(a, b, sd) > .25: px[a * f, b] = 'g'
        sc.flat(Cell(px), x0, s.p[1] * D + 2)
    def draw_cable(s, sc):
        h, p = s.fist(), s.plug(); d = math.dist(h, p); s.cord = s.cord or Cord(h, p, s.cable); s.cord.long = max(s.cable, d); s.cord.tick(h, p); X0, Y0 = round(s.me.x), round(s.me.y); g = {}; last = None; n = 0
        for x, y in curve([(q[0] - X0, q[1] * D - q[2] - Y0) for q in s.cord.p]):
            q = round(x), round(y)
            if q == last: continue
            last = q; n += 1; g[q] = 'uw'[n % 4 == 0] if s.L < 3 else 'wu'[n % 5 == 0]
            if s.L == 3: g[q[0], q[1] + 1] = 'n'
        sc.put(Cell(ink(g), True), X0, Y0, shadow=False, z=.55 if s.p[1] * D >= s.me.y - 2 else -.8)
class Cord:                                           # a rope between two places: it sags, lies on the ground, lags
    def __init__(s, a, b, long, n=9): s.n, s.long = n, long; s.p = [[lerp(a[e], b[e], i / n) for e in range(3)] for i in range(n + 1)]; s.o = [q[:] for q in s.p]
    def tick(s, a, b):
        for _ in range(2):
            for i, p in enumerate(s.p): o = s.o[i]; v = [(p[e] - o[e]) * .94 for e in range(3)]; s.o[i] = p[:]; p[0] += v[0]; p[1] += v[1]; p[2] = max(.4, p[2] + v[2] - G)
            for _ in range(10):
                s.p[0][:] = a; s.p[-1][:] = b; l = s.long / s.n
                for i in range(s.n):
                    p, q = s.p[i], s.p[i + 1]; m = math.dist(p, q) or 1e-6
                    if m <= l: continue
                    k = (m - l) / m / 2; d = [(q[e] - p[e]) * k for e in range(3)]; [p.__setitem__(e, p[e] + d[e]) or q.__setitem__(e, q[e] - d[e]) for e in range(3)]
            s.p[0][:] = a; s.p[-1][:] = b
GLASS = {1: (.2, -1.6, 10, 10), 2: (5, 0, 12, 16), 3: (3, 0, 17, 22)}      # its middle up and across, how high, how wide
LIMBS = {1: [(('rod', (6, -2, -2), (11, -5, -2), (12, -3, -2), (18, -1, -2)), 'kkw')],
         2: [(('rod', (12, -1, 0), (19, -7, 0), (21, -6, 0), (28, -15, 0)), 'kku'), (('rod', (12, 1, 0), (18, 4, 0), (17, 10, 0), (13, 15, 0)), 'kku'), (('leg', (-12, -9, 4), (-16, -11, 5)), 'w'), (('leg', (-12, 9, 4), (-16, 10, 5)), 'w')],
         3: [(('rod', (14, -10, 0), (21, -13, 0), (23, -11, 0), (32, -18, 0)), 'kkw'), (('rod', (14, -9, 0), (19, -4, 0), (24, -9, 0), (29, -6, 0)), 'kwu'), (('rod', (14, -2, 0), (26, 1, 0), (27, 5, 0), (36, 2, 0)), 'kkw'), (('rod', (14, 6, 0), (20, 9, 0), (18, 13, 0), (25, 17, 0)), 'kwu'), (('rod', (14, 9, 0), (19, 18, 0), (14, 21, 0), (8, 20, 0)), 'kkw'), (('rod', (26, -12, 0), (24, -3, 0), (27, 3, 0)), 'kw'), (('wire', (14, -4, 0), (18, 0, 0), (17, 5, 0), (14, 8, 0)), 'www')]}
def rut(c, x, y, d, L):                               # its foot tears the grass
    g = {}; r = random.Random(round(x) * 31 + round(y))
    for side in ((-3, 4) if L < 3 else (-4, 5)):      # sods and crumbs, never a line
        for _ in range(max(1, round(d * .45))): a, b = r.randint(-1, math.ceil(d)), side + r.choice((-2, -1, 0, 0, 1)); g.update({(a - 1, b): 'g', (a, b + 1): 'g', (a, b): 'w', (a + 1, b): r.choice('wug')})
    fx(c, 42, lambda k, sc: sc.flat(Cell({q: v for q, v in g.items() if noise2(q[0] + round(x), q[1], 5) > (k - 24) / 18}), x, y))
def drips(tv):                                        # what never stops: water out of the wood, sparks where the cable goes in, snow that falls out of the glass
    c, L = tv.c, tv.L
    def d(sc, t):
        if L > 1 and t % (19 if L == 2 else 13) == 4: p = tv.pt(-tv.h * .3, random.uniform(-.4, .4) * tv.w, tv.d / 2); c.bit(p[0], p[1] * D, max(1, p[2]), 0, 0, 0, .14, 26, 'wnk', shape='dot', rest=12, glow=False)
        if t % (57, 43, 31)[L - 1] < 2: p = tv.plug(); c.burst('spark', p[0], p[1] * D, max(1, p[2]), 2 + L, 1.3, lift=1, life=9)
        if tv.m not in ('dark', 'line') and t % (9, 7, 5)[L - 1] == 0: p = tv.glass(); c.bit(p[0] + random.uniform(-3, 3), p[1] * D + 1, p[2], .35 * tv.me.f, 0, .1, .05, 20, random.choice(SNOW[:3]), shape='dot', glow=False)
    c.each.append(d)
CARRY = {1: P(near=(7, -9), lean=.06, sink=.6), 2: P(near=(-2, -12), far=(3, -12), lean=.24, sink=1.4, head=(1, 1)), 3: P(near=(-2, -12), far=(3, -12), lean=.32, sink=2.2, head=(1, 1), tilt=6)}
BEHIND = {1: P(near=(8, -11), far=(5, -5), lean=.12, sink=1), 2: P(near=(9, -11), far=(6, -5), lean=.14, sink=1.4), 3: P(near=(10, -11), far=(7, -5), lean=.18, sink=1.8)}      # it stands before him, a hand on its lid
def begin(L, x=60, y=66, stands=False):
    c = Stage(); c.rows = []; me = Zombie(c, x, y, L, 'right', rest=BEHIND[L] if stands else CARRY[L]); tv = Telly(me, 'set' if stands else None); drips(tv); stands and tv.stood(); return c, me, tv
def carry(me, dx, dy=0, speed=1.0): p = CARRY[me.level]; yield from me.go(dx, dy, speed=speed, hold=dict(near=p.near, far=p.far, lean=p.lean)); me.p = me.rest; me.calm = True
def turnto(me, dir, n=12):                            # he turns; what he drags stays where it was, he walks round it
    tv = me.tv
    if me.dir == dir: return
    if tv.mode == 'drag': x0, x1 = tv.p[0], me.x + (LV[me.level]['drag'] * (1 if dir == 'left' else -1)); tv.mode = 'free'; y0 = tv.p[1]
    else: x0 = None
    for i in range(n):
        q = EASE['both']((i + 1) / n)
        if q > .5: me.dir = dir
        if x0 is not None: an = lerp(0, math.pi, q); mx = (x0 + x1) / 2; tv.p = [mx + (x0 - mx) * math.cos(an), y0 + 9 * math.sin(an), tv.h / 2 + 1.5 * math.sin(an)]; tv.a, tv.n = solid.stand(lerp(16, -16, q) * (1 if dir == 'left' else -1))
        yield
    if x0 is not None: tv.mode = 'drag'; tv.tilt = 0
def putdown(me, n=11):                                # round before him, on its foot, and it stands
    tv = me.tv; f = me.f; L = me.level; a = tv.p[:]; x1 = me.x + LV[L]['at'] * f; m = tv.mode; tv.mode = 'free'; yaw = 24 if m == 'hang' else 16; me.calm = False; g = me.play(Key(P(near=(-6, -9), far=(-4, -7), lean=-.2, sink=2), 4), Key(P(near=(9, -6), far=(7, -5), lean=.3, sink=2.4), n - 4, 0, 'out'))
    for i in range(n): next(g, None); q = EASE['both']((i + 1) / n); tv.p = [lerp(a[0], x1, q), lerp(a[1], me.y / D + 1.5, q) + 14 * math.sin(q * math.pi) * (m == 'drag'), lerp(a[2], tv.h / 2, q) + 5 * math.sin(q * math.pi)]; tv.a, tv.n = solid.stand(lerp(yaw, 24, q) * f); yield
    tv.stood(); me.c.thud(x1, me.y + 1, .5 + .25 * L); me.c.stop = L > 1; yield from me.play(Key(BEHIND[L], 6, 0, 'both')); me.p = BEHIND[L]; me.calm = True
def takeup(me, n=11):
    tv = me.tv; L = me.level; f = me.f; tv.mode = 'free' if L > 1 else 'hang'; a = tv.p[:]; x1 = me.x - LV[L]['drag'] * f
    if L > 1:
        for i in range(n): q = EASE['both']((i + 1) / n); tv.p = [lerp(a[0], x1, q), a[1] + 14 * math.sin(q * math.pi), tv.h / 2 + 5 * math.sin(q * math.pi)]; tv.a, tv.n = solid.stand(lerp(24, 16, q) * f); me.p = BEHIND[L].mix(CARRY[L], q); yield
        tv.mode = 'drag'; tv.tilt = 0
    yield from me.play(Key(CARRY[L], 5, 0, 'both')); me.p = me.rest = CARRY[L]; me.calm = True
def arms(L):
    x0 = (54, 66, 66)[L - 1]; c, me, tv = begin(L, x0)
    def go(): yield from me.stand(10); yield from carry(me, 26, speed=1.2); yield from me.stand(4); yield from putdown(me); [None for _ in ()]; yield from wait(26); yield from takeup(me); yield from turnto(me, 'left'); yield from carry(me, -26, speed=1.5); yield from me.stand(3); yield from turnto(me, 'right'); yield from me.stand(10)
    return c.film(go(), n=150)
SCENES = dict(arms=arms); LEVELS = {}
