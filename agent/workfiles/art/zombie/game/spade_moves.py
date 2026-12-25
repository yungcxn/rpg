# spade_moves.py: the shovel itself, by its own level, on the frames of shovel_moves.py, looked up by tick (equal frames are merged in each sheet by itself), for game.py. layers: ushovel is laid
# before him, shovel over him, uair and air: what its edge tears off the air. dash, land: the lurch with it. spin: 36 places about him. num, for the pen and the turf:
#   blade <over him 1> <x y> <x y> <high>: the socket and the point of the blade, and how high over the ground the point is
#   heap <over him 1> <x y> <n>: here lies what is on it: picture n of heap1 2 3 (spadefx_moves.py); no line: the blade is in the ground
#   shade <x y> <x y>: the shadow of its blade on the turf, one end to the other; hair <x y> <long> (level 1): a hair hangs from there, px j at x + sin(t * .11 + i + j * .4) * j * .2, y + j, t in frames of 2 ticks
from game import *
import shovel_moves as B, shovelload as S, shovel as K
from shovel_moves import proj, V
NAMES = B.NAMES; ONLY = B.ONLY; STEPS = 3, .1             # degrees and shares of its length it is drawn in
def heap_at(f, th, psi, ang, sx, sy):                # which picture of a heap: 0..8 the blade lies, sloping -40..40 the way it points; 9.. it stands: 45..135, then -135..-45, by 15
    if abs(math.sin(math.radians(th))) < .7: k = math.degrees(math.atan(sy / sx)) if abs(sx) > .55 * math.hypot(sx, sy) and f == 'right' else 0; return 4 + max(-4, min(4, round(k / 10)))
    a = (ang + 180) % 360 - 180; a = max(45, min(135, abs(a))) * (1 if a > 0 else -1); return 9 + round((a - 45) / 15) if a > 0 else 16 + round((a + 135) / 15)
class Spade(B.Digger):
    """only the thing: its picture is the same wherever his hand has it"""
    def look(s, th=None, psi=None):
        o = s.th, s.psi; s.th, s.psi = s.th if th is None else th, s.psi if psi is None else psi; sx, sy = s.shaft(); s.th, s.psi = o; return sx, sy
    def spade(s, sc):
        L = s.slab; f = s.side_; sx, sy = s.shaft(); m = math.hypot(sx, sy); k = max(.3, min(1, round(m / STEPS[1]) * STEPS[1])); k = 1 if f == 'right' and abs(math.sin(math.radians(s.bearing()))) < .1 else k; ang = round(math.degrees(math.atan2(sy, sx)) / STEPS[0]) * STEPS[0]; ps = math.radians(s.bearing())
        flat = round(.7 + .3 * abs(math.sin(ps) if f == 'right' else math.cos(ps)), 1); a = math.radians(ang); h = s.hand(0); u, v = math.cos(a) * k, math.sin(a) * k; ox, oy = h[0] - u * s.at, h[1] - v * s.at; g = K.shovel_px(L, ang, flat, 0, 0, k); b0, b1 = K.LV[L]['blade']
        g = {(math.floor(x + ox + .5), math.floor(y + oy + .5)): c for (x, y), c in g.items()}
        if f == 'right' and s.cut is not None: g = {q: c for q, c in g.items() if q[1] <= s.cut}
        elif f != 'right' and s.dug > .02: end = (b1 - s.dug * (b1 - b0)) * k; g = {(x, y): c for (x, y), c in g.items() if (x - ox) * math.cos(a) + (y - oy) * math.sin(a) <= end + 1.6 * noise2(x - round(ox), 3, 5)}
        over = s.before(); g = {(x * s.f, y): c for (x, y), c in g.items()}; sc.who = 'shovel' if over else 'ushovel'; sc.put(Cell(g, True), s.x, s.y, lift=s.lift, shadow=False, z=1.4 if over else -1)
        s.N = dict(ox=ox, oy=oy, u=u, v=v, over=int(over), ang=ang, k=k, flat=flat, h=h, sx=sx, sy=sy); s.torn(sc, over); sc.who = s
    def torn(s, sc, over):                           # shovelsets.py trail: a torn band along its point, on the way it really went
        h = s.hand(0); c = s.c; L = s.slab
        if s.air > 0: s.T.append((s.x + h[0] * s.f, s.y + h[1], s.th, s.psi, c.t, s.at)); s.air -= 1; s.keep = 4 if L else 4
        keep = 4.5; T = [q for q in s.T if c.t - q[4] <= keep]; tones = S.TONES[L]; b0, b1 = K.LV[L]['blade']; px = {}
        for p, q in zip(T, T[1:]):
            m = max(2, round(max(abs(q[2] - p[2]), abs(q[3] - p[3])) * .75))
            for i in range(m + 1):
                j = i / m; x, y, th, ps, t, at = (lerp(u, v, j) for u, v in zip(p, q)); old = (c.t - t) / keep; R = b1 - at
                if old > .55: continue
                ux, uy = s.look(th, ps); r0 = lerp(b0 + (b1 - b0) * .45, b1 - 2, min(1, old * 1.1)) - at
                for e in range(int((R - r0) * 1.5) + 1):
                    d = R - e / 1.5; z = (R - d) / max(1, R - r0)
                    if soft(round(d * .8), int(th / 9), 7 + L) < old * 1.15 - .2 * (z < .3): continue
                    px[round(x + ux * d * s.f - s.x), round(y + uy * d - s.y)] = tones[0] if z < .3 and old < .5 else tones[1] if z < .65 else tones[2]
        if px: sc.who = 'air' if over else 'uair'; sc.put(Cell(ink(px), True), s.x, s.y, shadow=False, z=1.2 if over else -1.5)
def part(r, me): return r.who if r.who in ('shovel', 'ushovel', 'air', 'uair') else None
def num(me, R, off):
    n = me.N; L = me.slab; b0, b1 = K.LV[L]['blade']; f = me.f; at = lambda d: ((n['ox'] + n['u'] * d) * f + off[0], n['oy'] + n['v'] * d - me.lift + off[1]); t = math.radians(me.th); p = math.radians(me.bearing()); a, b = math.cos(t) * math.cos(p), math.cos(t) * math.sin(p); s = me.side_
    gx, gy = (a, V * b) if s == 'right' else (-b, V * a) if s == 'down' else (b, -V * a); hx = n['h'][0]; foot = lambda d: ((hx + gx * (d - me.at)) * f + off[0], gy * (d - me.at) + (0 if s == 'right' else 2 * (1 if s == 'down' else -1)) + 1 + off[1]); A, B_, G0, G = at(b0), at(b1), foot(b0 - 5), foot(b1); mid = at((b0 + b1) / 2 + 1)
    out = [f"blade {n['over']} {A[0]:.1f} {A[1]:.1f} {B_[0]:.1f} {B_[1]:.1f} {max(0, G[1] - B_[1]):.1f}"]
    if me.dug < .5: out.append(f"heap {n['over']} {round(mid[0])} {round(mid[1])} {heap_at(s, me.th, me.psi, n['ang'], n['sx'], n['sy'])}")
    out.append(f'shade {G0[0]:.1f} {G0[1]:.1f} {G[0]:.1f} {G[1]:.1f}')
    if L == 1:
        for i in range(4):
            u, v = (b0 + 5 + i * 1.6), K.LV[1]['w'] * n['flat'] * (.8 - .2 * i); w = math.radians(n['ang']); x, y = n['ox'] + n['u'] * u - math.sin(w) * v, n['oy'] + n['v'] * u + math.cos(w) * v
            if me.dug < .3: out.append(f'hair {x * f + off[0]:.1f} {y + off[1]:.1f} {5 + i % 2 * 2}')
    return out
def moves(name, f, level):
    keep, B.Digger = B.Digger, Spade
    try: return B.moves(name, f, 1, slab=level, part=part, num=num, marks=lambda me: {})
    finally: B.Digger = keep
