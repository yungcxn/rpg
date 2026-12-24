# coffin.py: the Box he drags by a chain. It is a true solid (a six sided prism, its lid another), turned in space and seen from above and in front as the houses are, so every side,
# upright, falling and open are the same thing. a Room for One, b The Nails, c Pushed Ahead (scratch/zombie/coffin/page.txt)
from scene import *
import scene, stage
D = .6                                               # a px of depth on the ground is .6 px of the view, a px of height is one
SIZE = {1: (23, 6.8, 4.2, 5.4, 1.4), 2: (29, 9, 4, 7.4, 2.2), 3: (34, 11.6, 5, 9, 2.6)}      # length, half its shoulders, half its ends, depth of the trough, lid
MAT = {1: ('suu', 'w'), 2: ('nkk', 'k'), 3: ('Wyb', 'k')}
LINKN, COIL = {1: 5, 2: 6, 3: 7}, {1: 7, 2: 11, 3: 14}      # links from his hand to it as he drags it, links that hang wound up on it: its chain has no more than both
def vec(*q): return q
def add(a, b, k=1): return tuple(p + q * k for p, q in zip(a, b))
def dot(a, b): return sum(p * q for p, q in zip(a, b))
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def unit(a): m = math.sqrt(dot(a, a)) or 1; return tuple(q / m for q in a)
def spin(p, axis, deg): a = math.radians(deg); c, s = math.cos(a), math.sin(a); d = dot(p, axis); q = cross(axis, p); return tuple(p[i] * c + q[i] * s + axis[i] * d * (1 - c) for i in range(3))
CAM, SUN = unit((0, 1, D)), unit((-.5, .28, .85))
def facing(deg, pitch=0, roll=0):                    # its head points deg on the ground (0 right, 90 toward us), raised by pitch, rolled about its length: (axis, lid's way)
    g = math.radians(deg); h = (math.cos(g), math.sin(g), 0); side = (-h[1], h[0], 0); a = spin(h, side, -pitch); return a, spin((spin((0, 0, 1), side, -pitch)), a, roll)
UP = ((0, 0, 1), (0, 1, 0)); UPR = ((0, 0, 1), (1, 0, 0)); UPL = ((0, 0, 1), (-1, 0, 0))      # on its foot, the lid to us, to the right, to the left
def outline(L, grow=0):
    l, w, e, *_ = SIZE[L]; l = l / 2 + grow; w += grow; e = max(1, e + grow * .7); s = l * .4; q = w * .56; return [(-l, -e), (s, -w), (l, -q), (l, q), (s, w), (-l, e)]
def wood(L, kind, u, v, tone, t, st):                # what a face is made of at a place of it (u along, v across or up), tone 0 lit to 2 dark
    ramp, dark = MAT[L]; l = SIZE[L][0] / 2
    if kind == 'floor': return ('W' if abs(v) < 2 and abs(u) < 11 else 'y' if abs(v) < 4 else 'b') if L == 3 and st['lit'] > .5 else 'k'
    if kind == 'end': kind, tone = 'side', max(1, tone)
    if kind == 'post': return 'bbn'[tone]
    if kind == 'inner': return {1: 'w', 2: 'p', 3: 'n'}[L] if tone < 2 else 'k'
    if L == 1:                                       # raw boards, a rope round them twice
        rope = min(abs(u + 6), abs(u - 6))
        if kind != 'edge' and rope < 1.1: return ('W' if tone == 0 else 'y' if tone == 1 else 'b') if (u * 2 + v * 1.5) % 3 < 2 else ('y' if tone == 0 else 'b')
        if kind == 'lid':
            if abs(v - 1.4) < .5 or abs(v + 2) < .45: return 'u'
            return 'o' if soft(u * .4, v * 2 + 9, 4) > .72 or math.hypot(u - 1, (v - 3.4) * 1.5) < 1.2 else ramp[tone]
        if kind == 'side': return 'w' if abs(v - 2.6) < .5 or tone == 2 and soft(u * .4, v * 3, 8) > .6 else ramp[tone]
        return ('s', 'u', 'w')[tone]
    if L == 2:
        band = min(abs(u + 8), abs(u - 5)); 
        if kind in ('lid', 'side') and band < 1.4: return 'W' if tone == 0 and band < .6 and abs(v) < 5 else ('y', 'b', 'n')[tone]
        if kind == 'lid':
            m = .9 * math.sin(u * .9) + u * .12
            if abs(v - m) < .75 and -13 < u < 12: return 'p' if abs(v - m) < .4 and st['lit'] > .3 else 'k'
            return 'b' if soft(u * .45, v * 2.2, 3) > .8 and tone < 1 else 'n' if tone < 1 else 'k'
        return 'n' if tone < 2 and (abs(v - 4) < .5 or soft(u * .5, v * 3, 6) > .76) else 'k'
    if kind == 'lid':                                # an iron lid on a trough of stone
        q = min(abs(u - 7 - v * .35), abs(u + 6 - v * .35))
        if q < 1.6: return ('W', 'y', 'b', 'k')[int((v + 40) % 4)] if q < .9 else 'k'
        if abs(abs(u) - 13.6) < .8: return 'b' if tone < 2 else 'n'
        return 'n' if soft(u, v, 5) < .72 or tone > 1 else 'k' if tone else 'b'
    if kind == 'edge': return 'b' if tone < 1 else 'n'
    crack = abs((v - 5) - 2.4 * math.sin(u * .55 + 1)) < .5 and soft(u, 3, 9) > .45
    return 'n' if crack and tone < 2 else 'k' if crack else ramp[min(2, max(0, tone - (soft(u * .5, v * .7, 7) > .62) + (abs(u) > 13 and tone > 0)))]
@functools.lru_cache(maxsize=20000)
def solid_(L, a, n, lid, gone, t, lit, only, wide):
    b = cross(n, a); l, w, e, H, T = SIZE[L]; o = outline(L); br = .5 * lit if L == 3 else 0; faces = []; st = dict(lit=lit)
    def at(u, v, h): return add(add(tuple(q * u for q in a), b, v), n, h)
    hinge = -1 if (cross(n, a)[1] > 0) == (not wide) else 1                       # the lid hangs on its far long side
    def lp(u, v, h):                                                          # a place of the lid, open by lid degrees
        if gone: return at(u, v, h)
        q = spin((0, v - hinge * w, h - H), (1, 0, 0), -lid * hinge); return at(u, q[1] + hinge * w, q[2] + H + br)
    def prism(P, h0, h1, put, top, side, bottom=None):
        faces.append(([put(u, v, h1) for u, v in P], [(u, v) for u, v in P], top)); N = len(P)
        if bottom: faces.append(([put(u, v, h0) for u, v in P][::-1], [(u, v) for u, v in P][::-1], bottom))
        for i in range(N):
            p, q = P[i], P[(i + 1) % N]; d = math.dist(p, q); s0 = p[0] if abs(q[0] - p[0]) > 2 else -d / 2; s1 = q[0] if abs(q[0] - p[0]) > 2 else d / 2
            faces.append(([put(*p, h0), put(*q, h0), put(*q, h1), put(*p, h1)], [(s0, 0), (s1, 0), (s1, h1 - h0), (s0, h1 - h0)], 'end' if side == 'side' and i in (2, 5) else side))
    if only != 'lid':
        prism(o, 0, H, at, 'rim', 'side', 'side'); s = outline(L, -1.3)
        if lid > 3 or gone:
            faces.append(([at(u, v, 1) for u, v in s], s, 'floor'))
            for i in range(6): p, q = s[i], s[(i + 1) % 6]; faces.append(([at(*q, 1), at(*p, 1), at(*p, H), at(*q, H)], [(0, 0), (1, 0), (1, H), (0, H)], 'inner'))
    if (not gone or only == 'lid') and L == 1:         # three boards that were never sawn to one length
        k, w1, e1 = l / 2, w + .35, e + .5; c0 = k * .42
        for P in ([(-k + 1.5, -e1), (c0, -w1), (k + 1.6, -e1), (k + 1.6, -1.9), (-k + 1.5, -1.9)], [(-k - 2.4, -1.9), (k - 1, -1.9), (k - 1, 1.7), (-k - 2.4, 1.7)], [(-k, 1.7), (k + 2.4, 1.7), (k + 2.4, e1), (c0, w1), (-k, e1)]): prism(P, H, H + T, lp, 'lid', 'edge', 'inner')
    elif not gone or only == 'lid': prism(outline(L, 1.6 if L == 3 else .35), H, H + T, lp, 'lid', 'edge', 'inner')
    if L == 3 and (not gone or only == 'lid'): prism(outline(L, -3), H + T, H + T + 2, lp, 'lid', 'edge'); prism(outline(L, -5.6), H + T + 2, H + T + 4, lp, 'lid', 'edge')      # stepped up to a ridge
    mid = at(0, 0, H / 2); buf = {}
    for P, U, kind in faces:
        P = [add(p, mid, -1) for p in P]; N = cross(add(P[1], P[0], -1), add(P[2], P[0], -1)); N = unit(N)
        if dot(N, CAM) <= .02: continue
        S = [(p[0], p[1] * D - p[2]) for p in P]; k = dot(N, SUN); tone = 0 if k > .62 else 1 if k > .1 else 2
        (x0, y0), (x1, y1), (x2, y2) = S[0], S[1], S[2]; det = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(det) < .5: continue
        dep = [dot(p, CAM) for p in P[:3]]; m = len(S); sg = 1 if sum(S[i][0] * S[(i + 1) % m][1] - S[(i + 1) % m][0] * S[i][1] for i in range(m)) > 0 else -1
        E = [(S[i], S[(i + 1) % m]) for i in range(m)]
        for y in range(math.floor(min(q[1] for q in S)), math.ceil(max(q[1] for q in S)) + 1):
            for x in range(math.floor(min(q[0] for q in S)), math.ceil(max(q[0] for q in S)) + 1):
                if any(((q[0] - p[0]) * (y - p[1]) - (q[1] - p[1]) * (x - p[0])) * sg < -.01 for p, q in E): continue
                f = ((x - x0) * (y2 - y0) - (x2 - x0) * (y - y0)) / det; g = ((x1 - x0) * (y - y0) - (x - x0) * (y1 - y0)) / det; z = dep[0] + (dep[1] - dep[0]) * f + (dep[2] - dep[0]) * g
                u = U[0][0] + (U[1][0] - U[0][0]) * f + (U[2][0] - U[0][0]) * g; v = U[0][1] + (U[1][1] - U[0][1]) * f + (U[2][1] - U[0][1]) * g
                if kind == 'rim' and (lid > 3 or gone):
                    ins = min(((q[1] - p[1]) * -(u - p[0]) + (q[0] - p[0]) * (v - p[1])) / math.dist(p, q) for p, q in zip(o, o[1:] + o[:1]))
                    if ins > 1.3: continue
                if (x, y) in buf and buf[x, y][0] >= z: continue
                buf[x, y] = (z, kind, tone, u, v)
    px = {}
    for (x, y), (z, kind, tone, u, v) in buf.items():
        c = wood(L, kind if kind != 'rim' else 'edge', u, v, tone, t, st); q = buf.get((x, y + 1)); r = buf.get((x, y - 1))
        if q and q[1] != kind and tone < q[2] and kind == 'lid': c = {1: 'W', 2: 'b', 3: 'y'}[L] if L != 2 or c != 'k' else c      # the lit edge
        if r and r[1] in ('edge', 'lid') and kind in ('side', 'end') and not (lid > 3 or gone): c = 'k' if L < 3 or lit < .2 else 'W' if lit > .45 else 'b'      # the seam under the lid
        px[x, y] = c
    low = min(add(at(u, v, h), mid, -1)[2] for u, v in o for h in (0, H + (0 if gone else T))) if only != 'lid' else 0
    return px, low, frozenset(q for q, (z, kind, tone, u, v) in buf.items() if kind in ('side', 'end') or kind == 'rim' and at(0, v, 0)[1] - at(0, 0, 0)[1] > 0), frozenset(q for q, v in buf.items() if v[1] in ('floor', 'inner'))
def r3(q): return tuple(round(p, 2) for p in q)
def yaw(a, b, p0=0, p1=0, r0=0, r1=0): return lambda t: facing(lerp(a, b, t), lerp(p0, p1, t), lerp(r0, r1, t))
def fx(c, n, fn, wait=0):                            # fn(k, sc) for n frames
    t0 = c.t + wait; c.each.append(lambda sc, t: fn(t - t0, sc) if 0 <= t - t0 < n else None)
def film(c, g, *more, n=330):
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), *more, n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
X0 = {1: 48, 2: 55, 3: 63}                           # where he stands at rest: the box behind him whole in the view
SLOT = {1: ((7, 0), (0, 0), (-7, 0)), 2: ((9.5, 0), (1, 0), (-10.5, 0)), 3: ((12, 0), (.5, 0), (-12, 0))}
def hull(P):
    P = sorted(set(P)); half = []
    for Q in (P, P[::-1]):
        h = []
        for p in Q:
            while len(h) > 1 and (h[-1][0] - h[-2][0]) * (p[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (p[0] - h[-2][0]) <= 0: h.pop()
            h.append(p)
        half += h[:-1]
    return half
def plan(b, all_=False):                             # the ground it covers at any angle: where it touches it, or (all_) all that is under it
    H, T = SIZE[b.L][3:]; pts = [b.at(u, v, h) for u, v in outline(b.L) for h in (0, H + T)]; return hull([(p[0], p[1]) for p in pts if all_ or p[2] - b.lift < 4])
def pushed(P, x, y, rx, ry):                         # a body of rx, ry whose feet are inside it: the nearest place outside it, else None
    Q = hull([(px + rx * math.cos(i * .785), py + ry * math.sin(i * .785)) for px, py in P for i in range(8)]); best = None
    for (ax, ay), (bx, by) in zip(Q, Q[1:] + Q[:1]):
        if (bx - ax) * (y - ay) - (by - ay) * (x - ax) <= .01: return None
        d2 = (bx - ax) ** 2 + (by - ay) ** 2 or 1; t = max(0, min(1, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / d2)); p = (ax + (bx - ax) * t, ay + (by - ay) * t); d = math.hypot(p[0] - x, (p[1] - y) / D)
        if best is None or d < best[0]: best = (d, p)
    return best[1]
def span(P, x):                                      # its far and its near edge at x
    x = max(min(p[0] for p in P) + .01, min(max(p[0] for p in P) - .01, x)); ys = [a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0]) for a, b in zip(P, P[1:] + P[:1]) if (a[0] - x) * (b[0] - x) <= 0 and a[0] != b[0]] or [P[0][1]]; return min(ys), max(ys)
class Solid:
    """the box is a thing: once a frame, after all have moved and before one is drawn. Who stands in its footprint is set at its edge (he moves it when he drags it, it moves him when it comes by itself);
    small ones stand clear of him and of each other; who is behind its near edge or under what of it hangs over is drawn beneath it, who is before it above. a.free: shut in, held in the lid or leaping out"""
    hidden = False
    def __init__(s, b): s.b = b
    def tick(s): pass
    def draw(s, sc):
        b, c = s.b, s.b.c; m = c.me; foot = plan(b) if b.lift < 8 and not b.hidden else None; F = [a for a in c.acts if isinstance(a, Foe) and not a.hidden]
        if foot and not m.on:
            q = pushed(foot, m.x, m.y, 6, 2)
            if q and b.dragged: b.x += m.x - q[0]; b.y += m.y - q[1]; foot = plan(b)
            elif q: m.x, m.y = q
        S = [f for f in F if f.lift < 4 and not getattr(f, 'free', False)]
        for f in S:
            q = foot and pushed(foot, f.x, f.y, f.w, 3)
            if q: f.x, f.y = q
            w = 21 if f.big else 17
            if not m.on and not getattr(f, 'nails', 0) and abs(f.x - m.x) < w and abs(f.y - m.y) < 9: f.x += max(-2, min(2, m.x + (w if f.x >= m.x else -w) - f.x))
            for o in S:
                if o is not f and not f.grip and not getattr(f, 'nails', 0) and abs(f.x - o.x) < 16 and abs(f.y - o.y) < 7 and abs(f.x - m.x) >= abs(o.x - m.x): f.x += .8 if f.x >= o.x else -.8
        al = plan(b, True); x0, x1 = min(p[0] for p in al), max(p[0] for p in al); top = b.y + b.z
        for a in [m] + F:
            if getattr(a, 'free', False): continue
            far, near_ = span(al, a.x); a.z = max(0, top + .6 - a.y) if a is m and m.on or a.y >= (near_ - .6 if x0 <= a.x <= x1 else (far + near_) / 2) else min(0, top - 1.1 - a.y)
class Box(Act):
    """x, y the ground under its middle, lift, (a, n) which way its head and its lid point, lid degrees open. drag: it hangs on his chain and follows; to(..) moves it by hand, one after another"""
    def __init__(s, c, me, dir=0, dist=None):
        super().__init__(c, {}, me.x, me.y, 'right'); s.me, s.L = me, me.level; me.drop_chains(); s.a, s.n = facing(dir); s.lid = 0; s.gone = False; s.lit = 0; s.jobs = []; s.job = None; s.dragged = True; s.pitch = 0; s.nails = [0] * len(SLOT[s.L]); s.hist = []; s.fast = 0; s.marks = {}; s.free = False; s.alive = 0; s.shut = 0; s.on = None; s.over = []; s.under = []; s.inside = []; s.z = -.5; s.last = (0, 0); s.quiet = False; s.wide = False; s.roll = 0; s.home = False; me.on = False; c.acts.insert(0, Solid(s))
        s.R = LINKN[s.L] * C.LINK - 1.5; l = SIZE[s.L][0] / 2; g = math.radians(dir); d = s.R + l if dist is None else dist; r = s.root(); s.x, s.y = r[0] - (d + .5) * math.cos(g), me.y - (d + .5) * math.sin(g) * D; h = s.handle()
        s.ch = C.Chain([tuple(lerp(p, q, i / LINKN[s.L]) for p, q in zip(r, h)) for i in range(LINKN[s.L] + 1)], end=1e9); c.acts.append(s); c.box = s; s.px, s.low, s.front, s.dark = s.body()
        for _ in range(30): s.pull()
    def at(s, u, v=0, h=None):                       # a place of it -> x, ground y, height over the ground
        H = SIZE[s.L][3]; b = cross(s.n, s.a); q = add(add(tuple(p * u for p in s.a), b, v), s.n, (H / 2 if h is None else h) - H / 2); return s.x + q[0], s.y + q[1] * D, q[2] - s.low + s.lift
    def end(s, k=1): return s.at(k * SIZE[s.L][0] / 2)
    low = 0
    def side(s): b = cross(s.n, s.a); return (1 if b[1] > 0 else -1) if abs(b[1]) > .3 else (1 if (b[0] > 0) == (s.me.x > s.x) else -1)      # which long side is toward us, or him
    def handle(s): l, w, e, H, T = SIZE[s.L]; k = max(0, min(1, s.a[2] * 1.6 - .5)); return s.at(l / 2 + .5 - 5 * k, s.side() * w * k, H * lerp(.7, .5, k))
    def root(s):
        m = s.me; w = 0 if m.p.near or not m.p.far else 1; x, y, z = m.world(m.hand(w)); return x, y + .6, max(1, z)
    def body(s): return solid_(s.L, r3(s.a), r3(s.n), round(s.lid / 4) * 4, s.gone, 0, round(s.lit * 5) / 5, None, s.wide)
    def to(s, n, how='both', x=None, y=None, ori=None, lid=None, lift=None, hop=0, smear=False, pivot=None, on=None, then=None, path=None): s.dragged = False; s.jobs.append(dict(n=n, how=how, x=x, y=y, ori=ori, lid=lid, lift=lift, hop=hop, smear=smear, pivot=pivot, on=on, then=then, path=path, i=0)); return s
    def go(s): s.dragged = True
    def pull(s):                                     # the chain between hand and box: as many links as the way needs, taken off the coil and wound up again, never one longer
        r, h = s.root(), s.handle(); q = s.ch; n = len(q.p) - 1; need = math.dist(r, h) / C.LINK; q.p[-1] = list(h); q.o[-1] = list(h)
        while n < min(LINKN[s.L] + COIL[s.L], math.ceil(need + .5)): at = [lerp(a, b, .5) for a, b in zip(q.p[-2], q.p[-1])]; q.p.insert(-1, at); q.o.insert(-1, at[:]); q.w.insert(-1, 1.0); n += 1
        if n > LINKN[s.L] and need < n - 1.6: del q.p[-2], q.o[-2], q.w[-2]; n -= 1
        q.tick(r); q.p[-1] = list(h); s.out = n - LINKN[s.L]
        if need > n - .3: q.p = [list(lerp(p, o, i / n) for p, o in zip(r, h)) for i in range(n + 1)]; q.o = [p[:] for p in q.p]
    out = 0
    def yank(s):                                     # it has flown to the end of its chain, and he is what hangs at the other end
        m = s.me
        if m.on: l, w, e, H, T = SIZE[s.L]; m.x, m.y, m.lift = s.x - m.f * (l / 2 + 1), s.y + 1, H + T - 1 + s.lift; return
        r, h = s.root(), s.handle(); d = math.dist(r, h); e = d - (LINKN[s.L] + COIL[s.L]) * C.LINK
        if e > 0: m.x += (h[0] - r[0]) / d * e; m.jolt = min(3, m.jolt + e * .3); m.jway = -m.f
    def tick(s):
        super().tick(); c, m, L = s.c, s.me, s.L; x0, y0 = s.x, s.y; s.fast = max(0, s.fast - 1)
        if s.jobs or s.job:
            j = s.job
            if j is None: j = s.job = s.jobs.pop(0); j['from'] = (s.x, s.y, s.lift, s.a, s.n, s.lid); j['held'] = s.end(j['pivot']) if j['pivot'] else None; j['met'] = set()
            j['i'] += 1; t = EASE[j['how']](j['i'] / j['n']); X, Y, l0, a0, n0, d0 = j['from']
            if j['ori']:
                if callable(j['ori']): s.a, s.n = j['ori'](t)
                else: a = unit(add(tuple(q * (1 - t) for q in a0), j['ori'][0], t)); n = tuple(q * (1 - t) + p * t for q, p in zip(n0, j['ori'][1])); s.a, s.n = a, unit(add(n, a, -dot(n, a)))
            if j['path']: s.x, s.y = j['path'](t)
            else: s.x = lerp(X, j['x'], t) if j['x'] is not None else s.x; s.y = lerp(Y, j['y'], t) if j['y'] is not None else s.y
            s.lid = lerp(d0, j['lid'], t) if j['lid'] is not None else s.lid; s.lift = (lerp(l0, j['lift'], t) if j['lift'] is not None else l0) + j['hop'] * 4 * t * (1 - t)
            if j['pivot']: s.px, s.low, s.front, s.dark = s.body(); q = s.end(j['pivot']); s.x += j['held'][0] - q[0]; s.y += j['held'][1] - q[1]
            if j['smear']: s.fast = 3
            if j['on']:
                s.px, s.low, s.front, s.dark = s.body()
                for f in s.touched():
                    if f not in j['met']: j['met'].add(f); j['on'](f)
            if j['i'] >= j['n']: s.job = None; s.lift = j['lift'] if j['lift'] is not None else l0; j['then']() if j['then'] else None
        elif s.dragged:
            r, h = s.root(), s.handle(); dx, dy = r[0] - h[0], (r[1] - h[1]); d = math.hypot(dx, dy); far = max(0, d - s.R); s.pitch += ((9 if far > .15 else 0) - s.pitch) * .3
            if far > 0:
                k = min(1, 5 / far) * far / d; hx, hy = h[0] + dx * k, h[1] + dy * k; l = SIZE[L][0] / 2; g0 = math.degrees(math.atan2(s.a[1], s.a[0])); g = math.degrees(math.atan2((hy - s.y) / D, hx - s.x)); e = (g - g0 + 180) % 360 - 180; g = g0 + max(-11, min(11, e)); s.a, s.n = facing(g, s.pitch, s.roll); q = s.handle(); s.x += hx - q[0]; s.y += hy - q[1]
                if s.roll: s.roll = max(0, s.roll - 22); s.roll or thump(c, s.x, s.y, .6)
            else: s.a, s.n = facing(math.degrees(math.atan2(s.a[1], s.a[0])), s.pitch, s.roll)
            if s.home:                               # the last two steps: what still lies askew is drawn straight behind him
                h = s.handle(); g = math.degrees(math.atan2(s.a[1], s.a[0])) * .78; s.a, s.n = facing(g, s.pitch, s.roll); q = s.handle(); s.x += h[0] - q[0]; s.y += h[1] - q[1] + (m.y - h[1]) * .2
        s.px, s.low, s.front, s.dark = s.body(); s.pull(); s.pull(); s.yank(); v = math.hypot(s.x - x0, s.y - y0); s.v = v
        if v > .3 and s.lift < 1.5 and abs(s.a[2]) < .5: s.furrow(v)
        s.living(v)
    def furrow(s, v):
        c, L = s.c, s.L; l, w, e, *_ = SIZE[L]; k = -1
        for i in range(-round(e) - 1, round(e) + 2):
            x, y, _ = s.at(-l / 2 + 1, i, 0)
            for j in range(-1, round(v) + 1):
                q = (round(x + s.a[0] * j), round(y + s.a[1] * j * D)); wide = e + .6 - (4.2 if L == 3 else 2.4) * soft((q[0] + q[1]) * .5, 40 * (i > 0), 11); edge = abs(i) >= wide - 1.3
                if abs(i) > wide: continue
                n = noise2(*q, 3); tone = ('g' if n > (.35 if not edge else .1) else None) if L == 1 else ('u' if edge and n > .3 and soft(q[0], q[1], 13) > .5 else 'g' if n > .35 else None) if L == 2 else ('w' if edge and i < 0 or n > .8 else 'u' if n > .3 else 'g')
                if tone: s.marks[q] = (c.t, tone)
        if L == 1 and c.t % 5 == 0: x, y, _ = s.at(-l / 2, 0, 0); c.bit(x, y, 1, random.uniform(-.5, .5), .1, .8, .12, 16, 'so', shape='chip', rest=10, glow=False)
        if L == 2 and c.t % 2 == 0: x, y, _ = s.at(-l / 2, (e if c.t % 4 else -e), 0); c.bit(x, y, 1, -s.a[0] * random.uniform(.6, 1.6), -s.a[1] * .4, random.uniform(.6, 1.4), .16, 11, 'Wsso', streak=3)
        if L == 3 and c.t % 3 == 0: x, y, _ = s.at(-l / 2, random.uniform(-e, e), 0); c.bit(x, y, 1, random.uniform(-.7, .7), .1, random.uniform(.8, 1.5), .16, 20, 'uw', shape='chip', rest=14, glow=False)
    def living(s, v):
        c, L, t = s.c, s.L, s.c.t
        if L == 3 and not s.quiet:
            s.lit = .4 + .4 * math.sin(t * .11) if not s.lid else 1
            if t % 7 == 0 and s.lift < 3: l, w, e, H, T = SIZE[3]; u = random.uniform(-15, 15); x, y, z = s.at(u, w if s.a[1] < .5 else 0, H); c.puff(x, y + 1, z, random.uniform(2, 3.4), 'WWy', 22, vx=-.1 + random.uniform(-.15, .15), vu=.16, z=1)
        if L == 2 and t % 9 == 0 and abs(s.n[2]) > .5: x, y, z = s.at(random.uniform(-10, 10), 0, 12); c.rise_('kpn', x, y, z, 1, 1, .4, 22, shape='dot')
        if L == 1 and t % 14 == 0 and s.lift < 1 and abs(s.n[2]) > .5: x, y, z = s.at(random.uniform(-9, 9), 4, 6); c.bit(x, y + 2, z, .05, .05, 0, .03, 18, 'so', shape='dot')
        if s.alive and not all(s.nails) and t % 17 == 0 and not s.job and not s.jobs: s.knock(1.15 - sum(q > 0 for q in s.nails) / len(s.nails))
        if s.shut > 0: s.shut -= 1; s.lid = (0, 5, 12, 8, 3)[min(4, s.shut)] * s.kick if s.shut else 0
    def knock(s, k=1.0):                            # what is in there wants out: the lid jumps, dust out of the seam
        s.shut = 5; s.kick = k; x, y, z = s.at(random.uniform(-6, 6), 5, SIZE[s.L][3]); s.c.burst('smoke', x, y + 2, z, round(4 * k) + 1, 1, 90, 160, lift=.5, life=12, glow=False)
    def touched(s, pad=2, deep=8):
        xs = [q[0] for q in s.px]; ys = [s.at(k * SIZE[s.L][0] / 2)[1] for k in (-1, 1)]; return [f for f in s.c.foes if not f.hidden and min(xs) - pad - f.w <= f.x - s.x <= max(xs) + pad + f.w and min(ys) - deep <= f.y <= max(ys) + deep and s.lift < f.high + 8]
    def nail_px(s):
        px = {}; H, T = SIZE[s.L][3:]
        if s.gone or s.lid > 20: return px
        for (u, v), o in zip(SLOT[s.L], s.nails):
            if o <= 0: continue
            q = {}
            for i in range(round(o) + 1): x, y, z = s.at(u, v, H + T + i + 3.4 * (s.L == 3)); X, Y = round(x - s.x), round(y - s.y - z); q[X, Y] = 'y'; q[X + 1, Y] = 'b'
            for i, r in enumerate(('WWWy', 'Wyyb')): q.update({(X - 1 + a, Y - 1 + i): t for a, t in enumerate(r)})
            px.update(ink(q))
        return px
    def hank(s):                                     # what is left of the chain hangs wound up on its side at the head, a loop less for every third paid out
        l, w, e, H, T = SIZE[s.L]; n = max(0, math.ceil(3 * (1 - s.out / COIL[s.L]) - .01)); x, y, z = s.at(l / 2 - 5, s.side() * (w + .5), H * .8); X, Y = round(x - s.x), round(y - s.y - z); px = {}; long = 4 + (s.L > 1)
        for k in range(n):
            for j in range(long + k % 2): px[X + 2 * k - 3, Y + j] = ('W' if j % 3 < 2 else 'y') if s.L == 1 else 'Wby'[(j + k) % 3]; px[X + 2 * k - 2, Y + j] = 'yb'[j % 2] if s.L == 1 else 'k' if (j + k) % 3 == 1 else 'b'
        if n: px.update({(X + a - 3, Y): 'y' for a in range(2 * n)})
        return ink(px)
    def fingers(s):                                  # what is in there holds the lid's free edge: a hand for every nail that is gone
        if s.gone or not s.wide or s.lid < 12 or s.a[2] < .9: return {}
        l, w, e, H, T = SIZE[s.L]; px = {}; h = -1 if (cross(s.n, s.a)[1] > 0) == (not s.wide) else 1; q = spin((0, -2 * h * w * .86, 0), (1, 0, 0), -s.lid * h)
        for i in range(out_(s)):
            x, y, z = s.at((.3, .05, -.2)[i] * l, q[1] + h * w, q[2] + H + T); X, Y = round(x - s.x), round(y - s.y - z)
            for j in range(3): px.update({(X - h * a, Y + 2 * j): t for a, t in ((-1, 'W'), (0, 'y'), (1, {1: 'w', 2: 'p', 3: 'b'}[s.L]))})
        return ink(px)
    def screen(s): dy = round(s.low - s.lift); return {(x, y + dy): c for (x, y), c in s.px.items()}
    def draw(s, sc):
        c, t = s.c, s.c.t
        for q in [q for q, (a, _) in s.marks.items() if t - a > 44]: del s.marks[q]
        if s.marks: sc.flat(Cell({q: ('g' if t - a > 24 else v) for q, (a, v) in s.marks.items() if soft(*q, 4) > (t - a - 14) / 34}, True), 0, 0)
        for g in s.under: g(sc)
        if s.hidden: return
        H, T = SIZE[s.L][3:]; o = outline(s.L, .5); pts = [s.at(u, v, h) for u, v in o for h in (0, H + T)]; fall = [(p[0] - s.x, p[1] - s.y) for p in pts if p[2] - s.lift < 5 or abs(s.a[2]) < .5]; sh = {}
        for y in range(-22, 24):
            row = [];
            for i, p in enumerate(fall):
                for q in fall[i + 1:]:
                    if (p[1] - y) * (q[1] - y) <= 0 and p[1] != q[1]: row.append(p[0] + (q[0] - p[0]) * (y - p[1]) / (q[1] - p[1]))
            if row: sh.update({(x, y + 1): 'g' for x in range(round(min(row)) - 1, round(max(row)) + 2)})
        sc.flat(Cell(sh), s.x, s.y); cur = s.screen(); X, Y = round(s.x), round(s.y)
        if s.fast: s.hist.append((t, X, Y, set(cur)))
        s.hist = [h for h in s.hist if t - h[0] <= 4]
        if len(s.hist) > 1: sc.put(Cell(s.smear_(X, Y), True), X, Y, shadow=False, z=min(s.z - .1, s.me.y - 1.5 - Y))
        px = {**ink(cur), **s.hank(), **s.nail_px(), **s.fingers()}
        for g in s.inside: px.update(g(s, cur) or {})
        if s.flash > 0: px = {q: 'W' if v != 'k' else v for q, v in px.items()}
        for y, g in C.draw(s.ch, 'ring')[:-1] if s.L > 1 else [(s.ch.p[-1][1], s.rope())]: sc.put(Cell(ink({(x - X, b - round(y)): v for (x, b), v in g.items()}), True), X, round(y), shadow=False, z=-.4)
        sc.put(Cell(px, True), X, Y, shadow=False, z=s.z)
        for g in s.over: g(sc)
    def rope(s):
        px = {}; P = curve([(p[0], p[1] - p[2]) for p in s.ch.p]); y0 = s.ch.p[-1][1]
        for i, (x, y) in enumerate(P): px[round(x), round(y)] = 'W' if i % 7 < 4 else 'y'
        return {(x, y): v for (x, y), v in px.items()}
    def smear_(s, X, Y):                             # where it just was, drawn out: pale splinter lines, black iron with hot edges, cold light
        px = {}; H = s.hist; t = s.c.t; L = s.L; N = (len(H) - 1) * 4
        for i in range(N):
            j, f = divmod(i, 4); a, b = H[j], H[j + 1]; k = i / N; f /= 4; dx, dy = round(lerp(a[1], b[1], f)) - X, round(lerp(a[2], b[2], f)) - Y; top = min(q[1] for q in a[3]); hi = max(1, max(q[1] for q in a[3]) - top)
            for x, y in a[3]:
                r = (y - top) / hi; q = (x + dx, y + dy); n = soft(y * 1.9 + 3, i * .25, 6); 
                if n < .75 - k * .8: continue
                px[q] = ('W' if n > .72 else 's' if r < .55 else 'u') if L == 1 else ('W' if r < .12 or .5 < r < .56 else 'o' if r > .93 else 'n' if n > .7 else 'k') if L == 2 else ('W' if .3 < r < .62 or n > .75 else 'y' if r < .85 else 'b')
        return {q: v for q, v in px.items() if q[1] < 6}
HOLD = dict(near=(-7, -4), lean=.3, sink=1.5)          # he hangs in the chain and it comes
WIND = P(sink=2, lean=-.28, head=(-1, 0), tilt=-8, near=(-9, -6), far=(-7, -8), feet=((-4, 0), (5, 0))); HAUL = P(sink=3, lean=.6, head=(1, 1), tilt=16, near=(8, -5), far=(10, -7), feet=((-7, 0), (5, 0)))
UPFIST = P(sink=0, lean=-.3, head=(-1, 0), tilt=-14, near=(-5, -18), far=(-1, -19), feet=((-3, 0), (3, 0))); DOWN = P(sink=4, lean=.75, head=(2, 2), tilt=20, near=(9, -4), far=(11, -5), feet=((-7, 0), (4, 0)))
LEAN = P(sink=3, lean=.62, head=(2, 1), tilt=18, near=(8, -7), far=(11, -7), feet=((-7, 0), (1, 0))); PUSH = dict(sink=3, lean=.62, near=(6, -7), far=(9, -7), head=(1, 1), tilt=16)
BACK = P(sink=1, lean=-.45, head=(-1, 1), tilt=-10, near=(-7, -9), far=(-5, -11), feet=((-3, 0), (-2, -4))); KICK = P(sink=2, lean=-.4, head=(-1, 1), near=(-8, -6), far=(-6, -8), feet=((-4, 0), (9, -4)))
LIFT = P(sink=0, lean=.05, head=(0, 0), tilt=-14, near=(6, -15), far=(8, -16), feet=((-4, 0), (3, 0))); KNEEL = P(sink=4, lean=.5, head=(1, 3), tilt=24, near=(3, -1), far=(6, -1), feet=((-7, 0), (1, 0)))
def thump(c, x, y, size=1):                          # weight on the ground: clods and grass, one low puff
    c.burst('dirt', x, y, 1, round(5 * size), 1.6 * size, lift=1.8 * size, shape='chip', rest=20, glow=False); c.burst('turf', x, y, 1, round(6 * size), 1.9 * size, lift=1.5 * size, shape='leaf', rest=18, glow=False); c.puff(x, y, 2, 2.5 + 2 * size, 'yyb', 11, vu=.1, z=-1); c.jolt = max(c.jolt, round(1 + 2 * size))
def boom(c, x, y, L, size=1.0, up=5, light=False):   # what a blow of the box leaves in the air: splinters, hot iron, cold light torn low over the grass
    seed = random.randrange(99); s_ = size
    def d(k, sc):
        W = (9, 17, 21, 23, 24, 25)[k] * s_ * (.8 + .13 * L); H = (7, 8, 6, 4.5, 3, 2)[k] * s_ * (.85 + .1 * L); px = {}
        for X in range(-round(W) - 1, round(W) + 2):
            for Y in range(-round(H) - 1, round(H * .5) + 2):
                q = math.hypot(X / W, Y / (H if Y < 0 else H * .55)) + (soft(X * (1 if L > 1 else 1.6), Y * 1.3 + k, seed) - .5) * .75
                if (.0, .3, .56, .72, .8, .86)[k] < q < 1: px[X, Y] = ('W' if q < .8 else 's') if L == 1 else ('W' if q < .7 else 'o' if q < .85 else 'k') if L == 2 else ('W' if q < .82 else 'y')
        sc.put(Cell(ink(px) if k < 3 else px, True), x, y, lift=up * .4, shadow=False, z=-1.2)
    fx(c, 6, d); thump(c, x, y, .55 + .2 * L * s_)
    if L == 1: c.burst('suw', x, y + 1, up, round(8 * s_), 2, None, 360, lift=1.7, shape='shard', rest=16, life=20, glow=False)
    elif L == 2: c.burst('spark', x, y + 1, up, round(10 * s_), 3, None, 360, lift=1.2, life=13); c.burst('kn', x, y + 1, up, round(5 * s_), 1.8, None, 360, lift=1.9, shape='shard', rest=18, life=22, glow=False)
    else:
        c.burst('WWy', x, y + 1, up, round(12 * s_), 3.2, None, 360, lift=.9, life=13, streak=7); c.lit(x, y, 30 * s_, 5, 'W')
        for i in range(round(6 * s_)): a = i * 1.05 * 2; c.puff(x + math.cos(a) * 10 * s_, y + math.sin(a) * 4, 3, 4.5, 'WWyb', 22, vx=math.cos(a) * 1.3, vu=.15, z=-1)
def print_(c, b, life=42):                           # the shape of it pressed into the turf
    L = b.L; o = outline(L, .5); seed = random.randrange(99); px = {}; l = SIZE[L][0] // 2 + 2; w = round(SIZE[L][1]) + 2; X0, Y0 = round(b.x), round(b.y); ax = b.a if abs(b.a[2]) < .7 else (b.n[0], b.n[1], 0); m = math.hypot(ax[0], ax[1]) or 1; ux, uy = ax[0] / m, ax[1] / m
    for u in range(-l * 2, l * 2 + 1):
        for v in range(-w * 2, w * 2 + 1):
            U, V = u / 2, v / 2; e = min(((q[1] - p[1]) * -(U - p[0]) + (q[0] - p[0]) * (V - p[1])) / math.dist(p, q) for p, q in zip(o, o[1:] + o[:1])) + (soft(U, V, seed) - .5) * 2.4
            if e > -1.4: px[round(U * ux - V * uy), round((U * uy + V * ux) * D)] = 'g' if e < .5 else ('u' if L == 1 else 'w') if e < 2 or soft(U, V, seed + 4) > .5 else ('g' if L == 1 else 'u' if L == 2 else 'n')
    fx(c, life, lambda k, sc: sc.flat(Cell({q: ('g' if k > life * .6 else v) for q, v in px.items() if soft(q[0] + seed, q[1], 5) > (k / life - .4) * 1.6}, True), X0, Y0))
def ang_(b, me): return math.degrees(math.atan2((b.y - me.y) / D, b.x - me.x))
def front(me, b, gap=9): return me.x + me.f * (gap + SIZE[b.L][0] / 2), me.y + 1
def bump(c, L):                                      # the box comes against it: shoved off, no more
    def on(f): w = 1 if f.x >= c.box.x else -1; boom(c, f.x - 8 * w, f.y, L, .4, 6); f.hit(2.1 * w, stun=13)
    return on
def haul(me, b, on=None, lid=0, step=5):             # he throws his weight and it comes round from behind him, low over the grass, to lie before him
    c = me.c; g0 = ang_(b, me) % 360; g1 = 0 if me.f > 0 else 180; r0 = math.hypot(b.x - me.x, (b.y - me.y) / D); r1 = 9 + SIZE[b.L][0] / 2; w = (0, 7, 8, 8)[b.L]; h0 = math.degrees(math.atan2(b.a[1], b.a[0])); e = (g0 + 180 - h0 + 180) % 360 - 180; back = 9 * me.f
    if abs(g0 - g1) < 40:                            # it lies there already: a short jerk back, then the whole weight into it
        b.to(w, 'both', x=b.x - 6 * me.f, lid=lid); b.to(4, 'into', x=me.x + me.f * (r1 + step + 9), smear=True, on=on, hop=3)
    else:
        th = lambda t: lerp(g0, g1, t); at = lambda t: (me.x + lerp(r0, r1, t) * math.cos(math.radians(th(t))), me.y + lerp(r0, r1, t) * math.sin(math.radians(th(t))) * D * lerp(1, .9, t))
        b.to(w, 'both', ori=lambda t: facing(h0 + e * t, 6 * t, b.roll * (1 - t)), lid=lid * .4, then=lambda: setattr(b, 'roll', 0)); b.to(6, 'into', path=at, ori=lambda t: facing(th(t) + 180, 8 * (1 - t)), lid=lid, smear=True, on=on, lift=0, hop=3)
    yield from me.play(Key(WIND, w, -2), Key(HAUL, 6 if abs(g0 - g1) >= 40 else 4, step, 'into'))
    x, y, _ = b.end(-1); thump(c, x, me.y + 2, .4 + .2 * b.L); yield from me.play(Key(HAUL, 3))
def swat(c, L, way, up=2.4, dead=True, power=1.0):   # a small foe is thrown and breaks, a big one only takes it
    def on(f):
        w = way(f) if callable(way) else way; boom(c, f.x, f.y, L, .55, 7); f.hit(2.6 * w * power, .2 * (1 if f.y >= c.me.y else -1), up=up, spin=14 * w)
        if dead and not f.big: c.go(after(9, die(f)))
    return on
def broken(c, f, way=0):                             # it breaks: few pieces, soon gone
    if f.hidden: return
    f.stunned = 0; f.flash = 0; q = f.cell(); f.hidden = True; [c.pieces.append(Piece(px, f.x + mx, f.y + random.uniform(-3, 3), -my + f.lift, mx * .16 + way, random.uniform(-.4, .4), random.uniform(1.4, 2.8), spin=.15, rest=12)) for px, mx, my in parts(q, 6 if not f.big else 9, 3)]; c.burst('spark', f.x, f.y, f.high, 9, 2.4, lift=1.3, life=12); c.puff(f.x, f.y, f.high, 4.5, 'Wyyb', 11)
def die(f): broken(f.c, f); yield
def under(b, pad=9): P = plan(b, True); xs, ys = [p[0] for p in P], [p[1] for p in P]; return [f for f in b.c.foes if not f.hidden and f.lift < 8 and min(xs) - pad <= f.x <= max(xs) + pad and min(ys) - 7 <= f.y <= max(ys) + 6]
def press(c, b, f):                                  # it lies under the box: flat, legs and a claw stick out at its near edge; the box gone, it falls to bits
    if f.hidden: return
    f.grip = None; f.flash = 0; f.stunned = 9; f.turn = 0; f.lean = 0; q = squash(f.cell(), 1.25, .45); f.hidden = True; P = plan(b, True); x = max(min(p[0] for p in P) + 6, min(max(p[0] for p in P) - 6, f.x)); y = span(P, x)[1] + 2; st = [0]
    def d(k, sc):
        if st[0] < 0: return
        P = plan(b, True); lies = min(p[0] for p in P) - 4 < x < max(p[0] for p in P) + 4 and span(P, x)[1] > y - 5; st[0] = 0 if lies and k < 60 else st[0] + 1
        if st[0] > 12: st[0] = -1; [c.pieces.append(Piece(px, x + mx, y, 1, mx * .1, .1, 1.2, rest=8)) for px, mx, my in parts(q, 4, 3)]; return
        sc.put(q, x, y, shadow=False, z=min(-.2, b.y + b.z - .7 - y) if lies else -.2)
    fx(c, 200, d)
def lunge(f, me, hard=1.0):                          # its own strike, seen: it draws back, throws itself at him, and is thrown off by what it hit
    c = f.c; w = 1 if me.x > f.x else -1; f.held_ = True
    for k in (.1, .2, .26, .26, 0, -.3): f.lean = -k * w; f.x += (4 if k <= 0 else 0) * w; yield
    if not f.hidden: me.struck(w, hard); c.burst('spark', me.x - 6 * w, me.y + 2, 10, 6, 2, None, 360, lift=1, life=10); f.vx = -1.6 * w
    yield; yield; f.lean = 0; f.held_ = False
def star(sc, L, x, y, up, k):                        # a nail's head struck
    px = {}
    for a, l in ((0, 7), (52, 4), (128, 5), (180, 7), (232, 5), (270, 9), (308, 4)):
        for r in range(1, round((l + L) * (1, 1, .6)[k])): px[round(math.cos(math.radians(a)) * r), round(math.sin(math.radians(a)) * r * .7)] = 'W' if r < 5 or L == 3 else 'so'[L - 1]
    sc.put(Cell(ink(px), True), x, y + 6, lift=up + 6, shadow=False, z=1)
def slam(me, b, on=None, nail=None, go=10, hard=1.0):  # both fists, his whole trunk after them, on the lid: a nail goes in, the box jumps ahead at who stands there
    c = me.c; f = me.f
    if nail is not None: b.nails[nail] = .5; 
    def tall(k): b.nails[nail] = lerp(1, 6, k)
    gen = me.play(Key(UPFIST, 7 + b.L // 2, -2))
    for i, _ in enumerate(gen): tall(min(1, i / 5)) if nail is not None else None; yield
    yield from me.play(Key(DOWN, 2, 4, 'into'))
    u, v = SLOT[b.L][nail if nail is not None else 0]; x, y, z = b.at(u, v, sum(SIZE[b.L][3:])); fx(c, 3, lambda k, sc: star(sc, b.L, x, y, z, k)); c.jolt = 3; me.c.burst('spark' if b.L != 3 else 'WWy', x, y + 2, z, 6, 2, None, 360, lift=1.4, life=11, streak=4)
    if nail is not None: b.nails[nail] = 2
    b.to(2, 'line', lift=0); b.to(5, 'out', x=b.x + go * f, hop=2 + b.L, smear=True, on=on, lift=0, then=lambda: thump(c, b.end(-1)[0], b.y + 1, .35 + .15 * b.L)); yield from me.play(Key(DOWN, 4)); yield from me.play(Key(LEAN, 5, go - 3, 'both'))
def swallow(b, foe):                                 # it stumbles over the edge, the lid comes down on it, comes down again
    c = b.c; foe.grip = True; foe.free = True; foe.z = 1; foe.held_ = True; foe.stunned = 30; x0, y0, l0 = foe.x, foe.y, foe.lift; foe.flash = 2
    for i in range(5): t = (i + 1) / 5; foe.x, foe.y, foe.lift = lerp(x0, b.x, t), lerp(y0, b.y, t), l0 + 15 * math.sin(t * math.pi * .72); yield
    foe.hidden = True; st = dict(k=0, sq=1)
    def inside(b, cur):
        q = squash(foe.cell(), 1.04, st['sq']); dy = round(b.y - b.y - 2 + st['k'] - 5 - b.lift); fr = {(x, y + round(b.low - b.lift)) for x, y in b.front}; return {(x, y + dy): v for (x, y), v in q.px.items() if (x, y + dy) not in fr and ((x, y + dy) in cur or y + dy < min(p[1] for p in b.front) + 1)}
    b.inside.append(inside)
    for k in (-7, -4, 0, 2): st['k'] = k; yield
    b.to(4, 'into', lid=30); yield; yield; st['sq'] = .8; yield; st['sq'] = .62; yield; boom(c, b.x, b.y + 2, b.L, .4, 9); b.to(3, 'out', lid=46); st['sq'] = .8; yield; yield; yield
    b.to(3, 'into', lid=0); yield; st['sq'] = .5; st['k'] = 5; yield; yield; b.inside.remove(inside); c.jolt = 4; boom(c, b.x, b.y + 2, b.L, .75, 4); b.alive = 1
def pins(b, n):                                      # the nails that were driven in go with it: they stand out of its shell
    return lambda f: {(-4 + 4 * i, -13 - i % 2 - j): 'W' if j > 1 else 'y' for i in range(n) for j in range(4)}
def mine(b, foe, targets, x, y, how=1, reach=15):    # what comes out is his: it climbs, it leaps, or it steps out of the light
    c = b.c; L = b.L; n = sum(q > 0 for q in b.nails); b.alive = 0; b.nails = [0] * len(b.nails); foe.grip = True; foe.free = True; foe.held_ = False; foe.tint = MOSS; foe.sq = 1; foe.over.append(pins(b, n)); foe.x, foe.y = b.x, b.y + 1; foe.z = 1; foe.stunned = 0; k = (12, 9, 14)[how - 1]; x0, y0 = foe.x, foe.y
    foe.dir = b.me.dir if b.me.dir in ('left', 'right') else 'right'
    if how < 3:                                      # first its head and claws over the rim, the lid held open above it
        st = dict(k=6)
        def rim(b, cur): q = foe.cell(); fr = {(a, v + round(b.low - b.lift)) for a, v in b.front}; low = min(p[1] for p in fr) + 1; return {(a, v + st['k'] - 7): t for (a, v), t in q.px.items() if (a, v + st['k'] - 7) not in fr and v + st['k'] - 7 < low + 4}
        b.inside.append(rim)
        for q in (6, 3, 0, -2, -1, -3, -5): st['k'] = q; yield
        b.inside.remove(rim)
    foe.hidden = False
    for i in range(k): t = (i + 1) / k; foe.x, foe.y, foe.lift = lerp(x0, x, t if how > 1 else t ** 2), lerp(y0, y, t), (8 * (1 - t) + 14 * math.sin(t * math.pi) if how == 1 else 9 * (1 - t) + 26 * math.sin(t * math.pi) if how == 2 else 10 * math.sin(t * math.pi)); yield
    foe.lift = 0; foe.grip = None; foe.free = False; thump(c, x, y, .6); foe.life = 70 + 45 * n
    if how == 2: [swat(c, b.L, foe.f)(f) for f in list(c.foes) if f is not foe and abs(f.x - x) < 16 and abs(f.y - y) < 9]
    risen(foe, targets, reach, 14); need = 3 - min(2, n)
    def wins():                                      # the more nails, the fewer blows it needs; none left, and it falls in
        was = {}; idle = 0
        while not foe.hidden:
            left = [t for t in targets() if not t.hidden and abs(t.x - 88) < 90]
            for t in left:
                was.setdefault(t, t.hits)
                if t.hits - was[t] >= need + 2 * t.big: broken(c, t, .5 * foe.f)
            idle = idle + 1 if not left else 0; foe.life = 0 if idle > 12 else foe.life; yield
    c.go(wins())
    if b.L == 3:
        def mist():
            while not foe.hidden: c.puff(foe.x - 5 * foe.f, foe.y, 5, 3, 'WWy', 16, vu=.2, z=-1) if c.t % 4 == 0 else None; yield
        c.go(mist())
def until(test, n=60):
    while n > 0 and not test(): n -= 1; yield
def shoulder(me, f):                                 # who stands in his lurch is shoved off its feet
    for _ in range(24):
        if (f.x - me.x) * me.f < 15 and abs(f.y - me.y) < 10 and me.lean_(): boom(me.c, f.x, f.y, 1, .5, 7); f.hit(3.4 * me.f, up=1.4, stun=30); return
        yield
Zombie.lean_ = lambda s: s.p.lean > .3
def back(me, b, x0, y0=62, on=None, stay=9, speed=2.6, lurch=None):      # he drags it back past where he stood, swings it round behind him, and two steps on the chain has pulled it straight: as it lay
    L = b.L; xl = x0 - (13, 17, 19)[L - 1]; b.go(); me.on = False; keys.say('')
    if lurch:                                        # one stands behind him: he falls on it, and the box that comes after him takes it
        if me.x - xl > 28: keys.stick(-1); yield from me.go(xl + 24 - me.x, y0 - me.y, speed=speed, run=True, hold=dict(near=(-7, -5)))
        keys.stick(-1); keys.say('he lurches, and the box comes after him'); c = me.c; c.go(shoulder(me, lurch)); yield from me.dash(xl - me.x); keys.tap('light')
    elif me.x - xl > 3: keys.stick(-1); yield from me.go(xl - me.x, y0 - me.y, speed=speed, run=True, hold=dict(near=(-7, -5)))
    me.dir = 'left'; keys.stick(); yield from haul(me, b, on, step=2); me.dir = 'right'; keys.stick(1); b.go(); b.home = True; yield from me.go(x0 - me.x, 0, speed=1.6, hold=HOLD); yield from me.settle(5); me.y = y0; keys.stick(); yield from me.stand(stay)
def arms(L):
    c = Stage(); x0 = 66 + 4 * L; me = Zombie(c, x0, 60, L); b = Box(c, me)
    def nails():
        while L == 2:                                # its long nails work themselves out and sink back
            for i in range(3):
                for k in range(16): b.nails[i] = 1.6 + 3 * math.sin(k / 15 * math.pi); yield
        if L == 1:
            while True: yield from wait(34); b.knock(.6)
        yield
    b.nails = {1: [1] * 3, 2: [1.6] * 3, 3: [0] * 3}[L]
    def go():
        yield from me.stand(11); yield from me.go(24, speed=1.15, hold=HOLD); yield from me.stand(2); me.dir = 'down'; yield from me.stand(8); yield from me.go(0, 5); yield from me.go(-44, 0, speed=2.1, run=True, hold=dict(near=(-8, -5))); yield from me.stand(6)
        yield from me.go(0, -5, speed=1.4); yield from back(me, b, x0, 60, stay=10)
    b.go(); end = []
    return film(c, go(), nails() if L != 3 else wait(1))
# a, Room for One
def crab(c, x, y, way=None, speed=.55, dir='left'): f = Foe(c, x, y, dir=dir); f.way = way; f.speed = speed; return f
LIE = P(sink=1, lean=.1, head=(1, 0), fall=70, near=(5, -18), far=(-1, -17), feet=((-3, 0), (2, -2)))
def nail_out(b, f, power=1.0):                       # a kick from inside works one loose, it flies
    i = max((i for i, q in enumerate(b.nails) if q), default=None)
    if i is not None: x, y, z = b.at(*SLOT[b.L][i], sum(SIZE[b.L][3:])); b.nails[i] = 0; b.c.pieces.append(Piece(ink({(0, 0): 'W', (0, 1): 'W', (1, 0): 'y', (2, 0): 'y', (3, 0): 'b'}), x, y + 3, z, -.7 * f, .25, 2.6 * power, spin=.3, rest=14, z=3))
def climb(me, b, n=8):                               # he lets himself fall along the lid and holds on; his feet hang over its end
    l, w, e, H, T = SIZE[b.L]; yield from me.play(Key(P(sink=2, lean=.5, head=(1, 1), tilt=14, near=(8, -10), far=(10, -11), feet=((-5, 0), (3, 0))), 4), Key(LIE, n - 4, (b.x - me.f * (l / 2 + 1) - me.x) * me.f, 'both', lift=H + T - 1)); me.on = True
def off(me, b, n=8): me.on = False; yield from me.play(Key(LEAN, n, -9, 'both', lift=0))
def ride(me, b, n, on, hopx):                        # he lies on the lid and lets it kick: each kick throws box and man ahead, and one nail loose
    c = me.c; yield from climb(me, b)
    for j in range(n):
        b.knock(1.6); nail_out(b, me.f); b.to(6, 'out', x=b.x + hopx * me.f, hop=6, smear=True, on=on, lift=0, then=lambda: thump(c, b.end(-1)[0], b.y + 1, .7)); b.shut = 5
        for i in range(12): me.p = LIE.mix(P(sink=0, lean=.1, head=(0, -2), fall=58, near=(5, -17), far=(-1, -16), feet=((-6, -1), (3, -3))), math.sin(min(1, i / 7) * math.pi)); yield
    yield from off(me, b)
def bolt(me, b, on, way):                            # level 3: all nails go at once behind the light, it runs with him on it, ploughs, and light stands out of its seam behind
    c = me.c; yield from climb(me, b); b.knock(1.6); yield from wait(4); b.knock(2); c.jolt = 4; [nail_out(b, me.f, .8 + .2 * i) for i in range(3)]; c.go(gust(c, b, -me.f, 16, -1)); b.to(22, 'out', x=b.x + way * me.f, smear=True, on=on, lift=0)
    for i in range(24): me.p = LIE.mix(P(sink=0, lean=.1, head=(0, -1), fall=62, near=(5, -18), far=(-1, -17), feet=((-6, -1), (3, -3))), .5 + .5 * math.sin(i * 1.1)); b.shut = 3 if i % 3 == 0 and i < 18 else b.shut; b.kick = .5; thump(c, b.end(-1)[0], b.y + 1, .3) if i % 5 == 1 else None; yield
    yield from off(me, b)
def rear(me, b):                                     # level 2: he hangs his weight on the near end, what is inside kicks, the far end goes up, stands, and comes down on who came near
    c = me.c; f = me.f; g = 180 if f > 0 else 0; yield from me.play(Key(UPFIST, 7, -2)); yield from me.play(Key(DOWN, 2, 3, 'into')); b.knock(1.5); c.jolt = 3; b.to(8, 'out', ori=yaw(g, g, 0, -46), pivot=1, smear=True); yield from me.play(Key(KNEEL, 8, -1)); yield from wait(4); b.to(4, 'into', ori=yaw(g, g, -46, 0), pivot=1, smear=True, lift=0, then=lambda: [press(c, b, t) for t in under(b)]); yield from me.play(Key(DOWN, 4, 2, 'into'))
    boom(c, b.x + 8 * f, b.y + 3, b.L, 1.05, 5); print_(c, b); c.jolt = 5; yield from me.play(Key(DOWN, 5)); yield from me.play(Key(LEAN, 5))
def a_light(L):
    c = Stage(); x0 = X0[L]; me = Zombie(c, x0, 62, L); b = Box(c, me); b.alive = 1; e = SIZE[L][0]; A = crab(c, x0 + e + 38, 63, speed=.8); B = crab(c, 172, 60, speed=.9); G = crab(c, 194, 65, speed=1.2 if L > 1 else 1.9); on = swat(c, L, 1); go_ = (10, 6, 3)[L - 1]
    def go():
        keys.say('something sits in the box and knocks'); A.way = (x0 + e + 22, 63); yield from me.stand(12)
        keys.tap('light'); keys.say('light: he hauls it round to the front'); yield from haul(me, b, bump(c, L), step=2); A.way = lambda: (edge(b, 1) + 9, 63); yield from me.play(Key(LEAN, 5)); B.way = lambda: (edge(b, 1) + (9 if A.hidden or A.hits > 1 else 26), 61); yield from wait(4)
        keys.tap('light'); keys.say('light: a nail goes in, the box jumps ahead'); yield from slam(me, b, on, 0, go_); G.way = lambda: (edge(b, 1) + (9 if B.hidden or B.hits else 26), 64)
        keys.tap('light'); keys.say('each nail: it knocks less and grows stronger') if L > 1 else 0; 
        if L == 3: yield from slam(me, b, on, 1, 3); keys.tap('light'); c.go(after(12, gust(c, b, 1, 11))); yield from slam(me, b, on, 2, 3)
        else: yield from slam(me, b, on, 1, go_)
        if L == 2: b.nails[2] = 3; keys.tap('light'); keys.say('the third: it rears up and falls on them'); B.way = lambda: (b.x + 7, 62) if b.a[2] < -.2 else (edge(b, 1) + 9, 61); B.speed = 1.6; yield from rear(me, b)
        keys.press('light'); keys.say('light held: he lies on it, its kicks ram' if L < 3 else 'light held: all nails go, it runs with him')
        if L < 3: yield from ride(me, b, 3 - L, on, (15, 17)[L - 1])
        else: yield from bolt(me, b, on, 30)
        keys.let('light'); b.nails = [0] * 3; yield from me.settle(4); yield from back(me, b, x0)
    return film(c, go())
def upright(b, me, n=12, gap=None):                   # up on its foot, its lid to us
    b.to(n, 'both', ori=UP, x=me.x - me.f * (gap or 9 + SIZE[b.L][1]), y=me.y - 2, lift=0)
def a_heavy(L):
    c = Stage(); x0 = X0[L]; me = Zombie(c, x0, 62, L); b = Box(c, me); e = SIZE[L][0]; A = crab(c, x0 + e + 30, 63, speed=.8); B = crab(c, 178 if L > 1 else 162, 65, speed=.9 if L > 1 else 1.4); G = crab(c, 200 if L == 3 else 900, 60); got = []
    def take(f): 
        if not got: got.append(f); c.go(swallow(b, f))
        else: swat(c, L, 1)(f)
    def go():
        keys.say('heavy: the lid opens and takes one in'); A.way = (x0 + e + 16, 63); yield from me.stand(12)
        keys.tap('heavy'); yield from haul(me, b, take, lid=84, step=2); yield from me.play(Key(P(sink=2, lean=.2, near=(6, -7), feet=((-5, 0), (4, 0))), 8)); yield from (until(lambda: b.alive) if got else wait(9)); yield from wait(3)
        keys.say('light: a nail. it makes what is in stronger')
        for i in range(min(L, 2)): keys.tap('light'); yield from slam(me, b, swat(c, L, 1), i, 3)
        B.way = (me.x + e + (30, 40, 34)[L - 1], 64); yield from wait(3); keys.press('heavy', L); keys.say('heavy held: what comes out is his')
        if L == 3:
            G.way = (me.x + 72, 59); yield from me.play(Key(WIND, 6, -2)); keys.stage(1); b.to(9, 'both', ori=UPR if me.f > 0 else UPL, x=b.x + 4, y=b.y - 3, lift=0); yield from me.play(Key(LIFT, 9)); keys.stage(2); yield from wait(4); keys.stage(3); keys.let('heavy'); b.wide = False; b.to(4, 'into', lid=104); yield from wait(4); boom(c, b.x + 18, b.y + 2, 3, 1.2, 9); c.go(gust(c, b, 1)); c.go(mine(b, got[0], lambda: c.foes, b.x + 24, 65, 3)); [f.hit(1.8, up=1, stun=26) for f in near(c, b.x + 30, 62, 34)]; yield from me.play(Key(LEAN, 6)); yield from me.settle(8); yield from wait(9); b.to(6, 'into', lid=0, then=lambda: thump(c, b.x, b.y, .5)); yield from me.stand(6)
        else:
            for i in range(L): yield from me.play(Key(P(sink=3, lean=.3 + .1 * i, head=(1, 1), tilt=14, near=(8, -6), far=(10, -6), feet=((-6, 0), (3, 0))), 6)); keys.stage(i + 1); b.shut = 5; b.kick = .5
            keys.let('heavy'); b.shut = 0; b.to(4, 'out', lid=100); c.go(mine(b, got[0], lambda: c.foes, *((b.x + 22, 68) if L == 1 else (B.x - 2, B.y + 1)), L)); yield from me.play(Key(P(sink=1, lean=-.3, near=(3, -17), far=(5, -17), feet=((-4, 0), (3, 0))), 4, 0, 'snap')); boom(c, b.x, b.y - 2, L, .5, 12); yield from wait(12); yield from me.settle(8); b.to(6, 'into', lid=0, then=lambda: thump(c, b.x, b.y, .5)); yield from me.stand(30 if L == 1 else 6)
        keys.say('it fights for him till none is left'); b.to(6, 'both', ori=facing(180), lift=0) if L == 3 else None; yield from wait(7 if L == 3 else 0); keep = keys.say; yield from back(me, b, x0)
    return film(c, go())
def gust(c, b, f, n=11, end=None):                   # the light that was shut in there: tongues out of the seam under the lid, each its own length, torn off from behind, no edge to them
    seed = 7
    def d(k, sc):
        L = SIZE[b.L][0]; H = SIZE[b.L][3]; px = {}; up = b.a[2] > .7; x0 = b.x + (6 if up else L / 2 - 2) * f
        for j in range(5):
            r = noise2(j, 3, seed); a = (-24 + 13 * j) * .8; l = (26 + 30 * r) * min(1, (k + 1) / 4); s0 = max(0, (k - 3) * (5 + 4 * r)); z0 = (6 + 6 * j if up else H - 1 + (j - 2) * .8); w = 2.6 if j == 2 else 1.7
            for i in range(round(s0), round(l)):
                q = i / (26 + 30 * r); h = w * (1 - q) ** .6 * (.6 + .9 * soft(i * .8 - k * 3, j * 9, 5)); y = z0 - math.sin(math.radians(a)) * i * .55 + 1.4 * math.sin(i * .28 + j * 2 - k * .8)
                if soft(i * .7 - k * 3, j * 5, 8) < q * .75 + k * .025: continue
                for v in range(-round(h), round(h) + 1): px[round(i * f), -round(y) + v] = 'W' if abs(v) < h * .6 and q < .6 else 'y'
        sc.put(Cell({q: t for q, t in px.items() if q[1] <= 4}, True), x0, b.y + 3, shadow=False, z=.4)
    fx(c, n, d); yield
# b, The Nails: something in there, never seen whole, that wants out
class Limb:
    """one arm of what is in there: many joints, from the open side of the lid to a tip that is moved by hand; claw 0 open to 1 shut"""
    def __init__(s, b, h, bow=8): s.b, s.h, s.bow = b, h, bow; s.tip = s.home(); s.k = 0; s.claw = 0; s.job = None; s.f = 1; s.prev = []
    def home(s): x, y, z = s.b.at(s.h, 0, SIZE[s.b.L][3] * .6); return x, z
    def to(s, n, x=None, z=None, how='both', claw=None, bow=None): p = (x, z) if x is not None else s.home(); s.job = (n, 0, s.tip, p, how, s.claw, s.claw if claw is None else claw, s.bow, s.bow if bow is None else bow, x is None)
    def step(s):
        if s.job: n, i, a, p, how, c0, c1, b0, b1, back = s.job; i += 1; t = EASE[how](i / n); p = s.home() if back else p; s.tip = (lerp(a[0], p[0], t), lerp(a[1], p[1], t)); s.claw = lerp(c0, c1, t); s.bow = lerp(b0, b1, t); s.job = (n, i, a, p, how, c0, c1, b0, b1, back) if i < n else None
        else: s.tip = (s.tip[0] + .25 * math.sin(s.b.c.t * .3 + s.h), s.tip[1] + .2 * math.cos(s.b.c.t * .23 + s.h))
    def draw(s, sc, y):
        L = s.b.L; a = s.home(); b = s.tip; d = math.dist(a, b); s.step()
        if d < 5: return
        N = 3 + (d > 34); P = [a]; f = 1 if b[0] >= a[0] else -1
        for i in range(1, N): t = i / N; w = s.bow * math.sin(t * math.pi) + (3.2 if i % 2 else -2.6) * min(1, d / 26); P.append((lerp(a[0], b[0], t), max(2, lerp(a[1], b[1], t) + w)))
        P.append(b); px = {}; hl = {1: 'w', 2: 'p', 3: 'b'}[L]; ax = round(a[0]); W = (0, 2.2, 2.7, 3.2)[L]
        for i, (p, q) in enumerate(zip(P, P[1:])):
            n = max(1, round(math.dist(p, q) * 2)); w0 = W * (1 - i / (N + 1.4))
            for j in range(n + 1):
                t = j / n; X, Z = lerp(p[0], q[0], t), lerp(p[1], q[1], t); r = w0 * (.62 + .38 * abs(2 * t - 1))
                for u in range(-3, 4):
                    for v in range(-3, 4):
                        if u * u + v * v <= r * r: k = (round(X + u) - ax, -round(Z + v)); px[k] = hl if v > r * .35 and .15 < t < .85 else px.get(k, 'k')
        for p in P[1:-1]: px[round(p[0]) - ax, -round(p[1])] = 'W' if L == 3 else 'y'
        x, z = b
        for g in (-1, 0, 1):                         # three long nails of its own
            o = math.radians(g * (46 - 34 * s.claw) - 12); l = 5 + L
            for j in range(l): r = o + g * j * .09 * (1 if s.claw < .5 else -2); px[round(x + f * math.cos(r) * j) - ax, -round(z - math.sin(r) * j)] = 'W' if j > 1 else 'y'
        sc.put(Cell(ink({q: v for q, v in px.items() if q[1] <= 1}), True), ax, y, shadow=False, z=.6)
OPEN = (0, 28, 48, 66)
def stand_up(c, me, b): b.dragged = False; b.a, b.n = UP; b.wide = True; b.x, b.y = me.x - 9 - SIZE[b.L][1], me.y - 3; b.nails = [1] * 3; b.limbs = []; b.over.append(lambda sc: [l.draw(sc, me.y + .2) for l in b.limbs]); b.z = -1
def follow(me, b, n=7): b.to(2, 'line', ori=facing(0, 78)); b.to(n, 'both', x=me.x - me.f * (9 + SIZE[b.L][1]), ori=lambda t: facing(90 * 0, 90) if False else UP, then=lambda: thump(b.c, b.x, b.y + 2, .3))
def scrape(me, b, dx, n=7):                          # it is dragged on, standing, a little askew
    x = b.x; b.to(n, 'both', path=lambda t: (x + dx * t, b.y), ori=lambda t: (unit((.22 * math.sin(t * math.pi) * sgn(dx), 0, 1)), (0, 1, 0)), then=lambda: thump(b.c, b.x, b.y + 2, .3))
def sgn(v): return 1 if v >= 0 else -1
def out_(b): return sum(q == 0 for q in b.nails)
def pull_nail(me, b, foe, go=8):                     # a nail out of the lid, into its foot; the lid has one less to hold it
    c = me.c; L = b.L; i = max(i for i, q in enumerate(b.nails) if q); x, _, z = b.at(*SLOT[L][i], sum(SIZE[L][3:])); h = ((x - me.x) * me.f + 1, -min(17, z)); go = max(0, min([go] + [(t.x - me.x) * me.f - 18 for t in c.foes if not t.hidden and 0 < (t.x - me.x) * me.f < 40 and abs(t.y - me.y) < 14])); rod = {'on': False}
    def held(at, ang, m): return ink({(at[0] + round(j * .5), at[1] + 1 + j): 'W' if j > 3 else 'y' if j else 'b' for j in range(7)}) if rod['on'] else {}
    me.held = held; yield from me.play(Key(P(sink=1, lean=-.25, head=(-1, 0), near=h, far=(-4, -8), feet=((-3, 0), (3, 0))), 6)); b.nails[i] = 0; rod['on'] = True; c.burst('spark' if L < 3 else 'WWy', x, b.y + 5, z, 5, 1.6, None, 360, lift=1, life=9, streak=3); b.to(4, 'out', lid=OPEN[out_(b)])
    yield from me.play(Key(P(sink=0, lean=-.3, head=(-1, -1), tilt=-14, near=(-2, -19), far=(1, -18), feet=((-3, 0), (4, 0))), 5)); yield from me.play(Key(P(sink=4, lean=.8, head=(2, 2), tilt=20, near=(9, -3), far=(10, -4), feet=((-7, 0), (4, 0))), 2, go, 'into')); rod['on'] = False
    near_ = foe and abs(foe.x - me.x) < 27 and abs(foe.y - me.y) < 14
    if near_:
        n = foe.nails = getattr(foe, 'nails', 0) + 1; foe.speed *= .45; foe.held_ = not foe.big; foe.hit(.6 * me.f, stun=8, scrap=False); c.burst('spark', foe.x, foe.y + 2, 2, 7, 2, None, 360, lift=1.3, life=11); c.jolt = 3; k = n; foe.over.append(lambda f: ink({(-6 + 4 * k, 1 - j): 'W' if j > 3 else 'y' for j in range(6)}))
        if L > 1: print_nail(c, foe)
        fx(c, 3, lambda k, sc: star(sc, L, foe.x - 5, foe.y, 3, k))
    else: thump(c, me.x + 12 * me.f, me.y + 1, .4)
    yield from me.play(Key(P(sink=4, lean=.7, head=(1, 2), tilt=18, near=(9, -2), far=(10, -3), feet=((-7, 0), (4, 0))), 3)); scrape(me, b, go, 6); yield from me.play(Key(me.rest, 7, how='both')); me.p = me.rest; me.calm = True; me.held = None
def print_nail(c, foe): x, y = foe.x, foe.y + 2; px = {(round(math.cos(a * 1.26 + 2) * r), round(math.sin(a * 1.26 + 2) * r * .5)): 'w' if r < 5 else 'g' for a in range(5) for r in range(2, 6 + a % 3 * 2)}; fx(c, 34, lambda k, sc: sc.flat(Cell({q: v for q, v in px.items() if soft(*q, 3) > k / 34 - .3}), x, y))
def nails_back(b, n):                                # who was pinned is gone: its nails are back in the lid
    for _ in range(n):
        i = min((i for i, q in enumerate(b.nails) if not q), default=None)
        if i is None: break
        b.nails[i] = 4; b.to(2, 'into', lid=OPEN[out_(b)]); yield; yield; b.nails[i] = 1; x, y, z = b.at(*SLOT[b.L][i], sum(SIZE[b.L][3:])); b.c.burst('spark', x, y + 4, z, 5, 1.5, None, 360, lift=.8, life=8); b.c.jolt = 2; yield; yield
def strike(me, b, foes, pose=True):                  # it reaches out, an arm for each nail that is gone, as far as the lid lets it
    c = me.c; f = me.f; n = max(1, out_(b)); R = 18 + 17 * n; ls = [Limb(b, (6, -1, 11)[i], 11 + 5 * i) for i in range(n)]; b.limbs += ls; b.to(4, 'out', lid=OPEN[n] + 14)
    if pose: c.go(me.play(Key(P(sink=3, lean=.35, head=(1, 2), tilt=14, near=(-8, -7), feet=((-6, 0), (3, 0))), 5), Key(P(sink=4, lean=.5, head=(1, 3), tilt=20, near=(-7, -5), feet=((-6, 0), (4, 0))), 8)))
    for i, l in enumerate(ls): l.to(5, me.x + f * (2 - 5 * i), 25 + 4 * i, 'both', 0)
    yield from wait(5); aim = [q for q in foes if not q.hidden and 0 < (q.x - me.x) * f <= R + 8]
    for i, l in enumerate(ls): t = aim[i % len(aim)] if aim else None; l.to(3, t.x - 3 * f if t else me.x + f * (R - 9 * i), (t.high * .7 + 3 * i) if t else 3 + 3 * i, 'into', 0)
    yield from wait(3)
    for t in aim: boom(c, t.x, t.y, b.L, .55 + .1 * n, 6); t.hit((.8 + .5 * n) * f, up=1.2 * (not getattr(t, 'nails', 0)), stun=16)
    for l in ls: l.claw = 1
    yield from wait(4)
    for l in ls: l.to(8, None, None, 'both', .5)
    yield from wait(4); b.to(5, 'both', lid=OPEN[out_(b)]); yield from wait(5); b.limbs = [l for l in b.limbs if l not in ls]
def grope(me, b, foes, n=2, walk=0):                 # the lid held a hand open: it feels about low, and what it finds it breaks on the edge
    c = me.c; f = me.f; k = min(b.L, 3); ls = [Limb(b, (-4, 5, 11)[i], (6, 13, 18)[i]) for i in range(k)]; b.limbs += ls; b.to(5, 'out', lid=46); c.go(me.play(Key(P(sink=2, lean=-.1, head=(0, 1), tilt=8, near=(-9, -12), far=(-5, -9), feet=((-4, 0), (3, 0))), 6)))
    for j in range(n):
        for i, l in enumerate(ls): l.to(6, me.x + f * (17 + 5 * i), 3 + 7 * i, 'both', 0)
        yield from wait(6); aim = [t for t in foes if not t.hidden and abs(t.x - me.x) < 54]
        for i, l in enumerate(ls): t = aim[i % len(aim)] if aim else None; l.to(4, t.x - 4 * f if t else me.x + f * (28 - 4 * i), 5 + 3 * i, 'into', 1)
        yield from wait(4)
        for t in aim[:k]: t.hit(-1.0 * f if j < n - 1 else 1.6 * f, stun=16); boom(c, t.x, t.y, b.L, .45, 5)
        yield from wait(3)
        for i, l in enumerate(ls): l.to(5, me.x + f * (12 + 6 * i), 9 + 6 * i, 'both', .3)
        yield from wait(4)
        if j == n - 1:
            m = 0
            for t in aim[:k]: m += getattr(t, 'nails', 0); broken(c, t, .5 * f) if not t.big else None
            c.go(nails_back(b, m)) if m and not any(t.big for t in aim) else None
    for l in ls: l.to(6)
    yield from wait(6); b.limbs = [l for l in b.limbs if l not in ls]
def all_out(me, b, foes, stages=1):                  # he goes down on his knees out of its way; it comes, takes what stands there with it, the lid falls to
    c = me.c; f = me.f; L = b.L; c.go(me.play(Key(P(sink=2, lean=-.2, head=(-1, 0), near=(-9, -13), far=(-6, -11), feet=((-3, 0), (3, 0))), 6), Key(P(sink=2, lean=-.32, head=(-1, 0), tilt=-8, near=(-9, -14), far=(-7, -12), feet=((-3, 0), (4, 0))), 7 * stages - 4)))
    for i in range(stages): yield from wait(7); keys.stage(i + 1); b.nails[min(2, i)] = 0; b.to(3, 'out', lid=OPEN[i + 1] * .7); x, y, z = b.at(0, 0, 10); c.burst('spark' if L < 3 else 'WWy', x, y + 3, z, 6, 2, None, 360, lift=1, life=10, streak=4)
    keys.let('heavy'); b.nails = [0] * 3; aside = any(t.big and not t.hidden for t in foes); yield from me.play(Key(KNEEL, 6 if aside else 4, 2, 'into', side=15 if aside else 0)); b.to(3, 'into', lid=112); boom(c, b.x + 4, b.y + 1, L, .8, 12); n = (3, 5, 7)[L - 1]; ls = [Limb(b, (8, 1, -6, 12, 4, -2, 14)[i], 13 + 1.7 * i) for i in range(n)]; b.limbs += ls; aim = [t for t in foes if not t.hidden and 0 < (t.x - me.x) * f < 56 + 14 * L]
    for i, l in enumerate(ls): l.to(6, me.x + f * (-8 + 6 * i), 25 + 5 * math.sin(i * 2.1) + i, 'out', 0)
    yield from wait(7 if L < 3 else 10); far = 40 + 12 * L
    for i, l in enumerate(ls):                       # every claw closes on something: the big one is held from foot to neck, what is over goes into the turf at a small one's feet
        t = aim[i % len(aim)] if aim else None; j = i // max(1, len(aim))
        if t and t.big: gx, gz = t.x - f * (7 - 5 * (j % 3)), 4 + 4.5 * j
        elif t: gx, gz = t.x - f * (4, -1, 9)[min(2, j)], (5, 11, 2)[min(2, j)]
        else: gx, gz = me.x + f * (16 + (far - 16) * i / n), 2
        l.to(4, gx, gz, 'into', 1)
    yield from wait(4); c.jolt = 5
    for t in aim: boom(c, t.x, t.y, L, .8, 6); t.hit(0, stun=40); t.grip = True
    c.stop = 2 if L == 3 else 0; yield from wait(5)
    n = 16
    for l in ls: l.to(n, b.x + 3 * f, 15, 'into', 1, 26)
    at = [(t.x, t.y, t.lift) for t in aim]; into = {}; [setattr(t, 'free', True) for t in aim]
    def dark(b, cur):                                # only what the open box shows of them: shrinking behind its rim
        dy = round(b.low - b.lift); hole = {(a, v + dy) for a, v in b.dark}; px = {}
        for t, j in into.items(): q = squash(t.cell(), .8 - .08 * j, .8 - .1 * j) if j < 7 else None; px.update({(a, v - 7 - j // 2): w for (a, v), w in q.px.items() if (a, v - 7 - j // 2) in hole} if q else {})
        return px
    b.inside.append(dark)
    for i in range(n + 3):
        for j, ((x, y, z), t) in enumerate(zip(at, aim)):
            k = EASE['hang'](min(1, (i + 1) / (n - 1 + j)))
            if t.big: t.x = lerp(x, b.x + f * (12 + SIZE[L][1]), EASE['into'](min(1, (i + 1) / n))); t.y = lerp(y, b.y + 2, k); t.z = -1.6; continue
            if t in into: into[t] += 1; continue
            t.x = lerp(x, b.x + f, k); t.y = lerp(y, me.y + 1, k); t.lift = lerp(z, 9, k) + 34 * math.sin(k * math.pi); t.z = 1.2; t.turn = -50 * k * f
            if (t.x - b.x) * f < 9: t.turn = 0; t.lift = 0; t.hidden = True; into[t] = 0
        yield
    for t in aim: t.hidden = t.hidden or not t.big
    b.inside.remove(dark)
    b.limbs = [l for l in b.limbs if l not in ls]; big = next((t for t in aim if t.big), None)
    if big: yield from lid_on(me, b, big)
    else: b.to(3, 'into', lid=0); yield from wait(3); boom(c, b.x + 5, b.y + 3, L, .9, 10)
    b.shut = 0; yield from wait(3); yield from nails_back(b, 3)
def lid_on(me, b, big):                              # too big to go in: it lies in the opening to the shoulders and the lid comes down on it, and again, till it breaks
    c = b.c; f = me.f; L = b.L; big.grip = True; big.free = True; big.z = -1.6
    for i in range(2):
        b.to(4, 'both', lid=70); yield from wait(4); b.to(2, 'into', lid=22 - 10 * i); yield from wait(2); boom(c, b.x + 12 * f, b.y + 3, L, .6 + .3 * i, 10); c.jolt = 4 + i; big.flash = 2; big.sq = .85 - .15 * i; big.lean = .2 * f; yield from wait(4)
    big.z = 0; broken(c, big, .7 * f); b.to(3, 'into', lid=0); yield from wait(4)
def b_home(me, b, x0, stay=8):
    dx = x0 - me.x; dy = 62 - me.y; keys.stick(sgn(dx)) if abs(dx) > 3 else None
    if abs(dx) > 2:
        gx = -9 - SIZE[b.L][1]; b.to(max(8, round(abs(dx) / 1.15)), 'both', x=x0 + gx, ori=UP); yield from me.play(Key(P(sink=2, lean=-.35, head=(-1, 1), near=(3, -9), far=(5, -9), feet=((-5, 0), (3, 0))), 7)); d = me.dir; yield from me.play(*[Key(P(sink=1 + i % 2, lean=-.3, head=(-1, 1), near=(3, -9), far=(5, -9), feet=((-5 + 5 * (i % 2), 0), (3 - 4 * (i % 2), 0))), 7, (dx * me.f) / 3, 'both', side=dy / 3) for i in range(3)])
    elif dy: yield from me.play(Key(P(sink=2, lean=.1, near=(3, -9)), 10, side=dy))
    me.x, me.y = x0, 62; yield from me.settle(5); keys.stick(); yield from me.stand(stay)
def b_light(L):
    c = Stage(); x0 = 50 + 4 * L; me = Zombie(c, x0, 62, L); b = Box(c, me); stand_up(c, me, b); A = crab(c, 112, 63, speed=1.0); B = crab(c, 150 if L > 1 else 900, 66, speed=1.0); G = crab(c, 186, 60, speed=1.3)
    def go():
        A.way = (x0 + 24, 63 if L == 1 else 58); keys.say('nails hold the lid. it wants out'); b.knock(.7); yield from me.stand(20); b.knock(.7); yield from me.stand(6 if L < 3 else 16)
        keys.tap('light'); keys.say('light: a nail out of the lid, into its foot'); yield from pull_nail(me, b, A); B.way = (me.x + 24, 72) if L > 1 else None; yield from wait(4)
        keys.tap('light'); keys.say('each nail gone, the lid stands wider open'); yield from pull_nail(me, b, A if L == 1 else B, 5 if L == 1 else 8)
        if L > 1: G.way = (me.x + 42, 64) if L == 3 else (190, 63); yield from wait(8); keys.tap('light'); yield from pull_nail(me, b, B, 5)
        yield from wait(3); keys.press('light'); keys.say('light held: it gropes. nails come back'); yield from grope(me, b, [A, B, G], 2); keys.let('light'); yield from wait(8); b.lid and b.to(4, lid=0); b.nails = [1] * 3; yield from b_home(me, b, x0)
    return film(c, go())
def b_heavy(L):
    c = Stage(); x0 = 50 + 4 * L; me = Zombie(c, x0, 62, L); b = Box(c, me); stand_up(c, me, b); A = crab(c, x0 + 46, 63, speed=1.0); B = crab(c, 168, 66, speed=1.5); G = crab(c, 190, 58, speed=1.5)
    def go():
        A.way = (x0 + 23, 63); B.way = (x0 + 56, 66); keys.say('one nail out: a short reach' if L < 3 else 'light: nail after nail, the lid gives way'); yield from me.stand(14 if L != 2 else 8); keys.tap('light'); yield from pull_nail(me, b, A, 5)
        if L < 3: keys.tap('heavy'); yield from strike(me, b, [A, B]); yield from me.settle(3)
        B.way = (me.x + 48 + 4 * L, 65)
        if L == 3: yield from wait(2)
        if L > 1: keys.say('more nails out: more arms, further'); keys.tap('light'); yield from pull_nail(me, b, A, 4); keys.tap('heavy'); yield from strike(me, b, [A, B])
        G.way = (me.x + 82, 60) if L == 3 else (190, 58); keys.press('heavy', L); keys.say('heavy held: it comes and takes them all'); yield from all_out(me, b, [A, B, G] if L == 3 else [A, B], L); yield from wait(2); yield from b_home(me, b, x0, 4)
    return film(c, go())
# c, Pushed Ahead
def edge(b, f): return b.x + f * (SIZE[b.L][0] / 2)
def shove(me, b, row, n, speed=1.15, most=3):        # his shoulder to it: who stands before it goes along, and the next, and the next
    c = me.c; f = me.f; q = 0; gap = SIZE[b.L][0] / 2 + 8; me.calm = False
    for i in range(n):
        h, v = scene._limp(me, q, 1); k = speed * .86 ** len(row) * (1 if i > 4 else .3 + .14 * i); q += v * k; me.x += v * k * f; me.p = P(**{**h, **PUSH, 'sink': 2.6 + (h['sink'] > 1) * .8}); b.x += (me.x + gap * f - b.x) * .5
        for t in c.foes:
            if t not in row and not t.hidden and not t.grip and len(row) < most and abs(t.y - b.y) < 11 and 0 < (t.x - b.x) * f < edge(b, f) * f - b.x * f + 14 + 16 * len(row): row.append(t); t.grip = True; t.held_ = False; t.flash = 2; thump(c, t.x, t.y, .4); c.burst('spark', t.x - 6 * f, t.y, 5, 6, 1.8, None, 360, lift=1, life=10)
        carry(b, row, f); yield
def carry(b, row, f):
    for i, t in enumerate(row): x = edge(b, f) + f * ((10 if not row[0].big else 13) + 16 * i); t.x += (x - t.x) * .6; t.y += (b.y + (-1, 2, 0, 1)[i % 4] - t.y) * .2; t.lean = .16 * f * math.sin(b.c.t * .5 + i); t.dir = 'left' if f > 0 else 'right'
def crush(c, L, row, x, y, f):
    boom(c, x, y + 2, L, .8 + .18 * len(row), 7); c.jolt = 5
    for i, t in enumerate(row): t.grip = None; t.lean = 0; c.go(after(i * 2, die(t))) if not t.big else t.hit(2 * f, stun=20)
def kick(me, b, row, dist, stop=None, n=13):         # all of it slides off with his boot behind it, till something stops it
    c = me.c; f = me.f; yield from me.play(Key(BACK, 7, -4)); yield from me.play(Key(KICK, 2, 5, 'into')); boom(c, me.x + 10 * f, me.y + 1, b.L, .5, 5); x = b.x + dist * f; b.to(n, 'line' if stop else 'out', x=x, smear=True); c.go(me.play(Key(KICK, 4), Key(P(sink=3, lean=.3, near=(3, -3), feet=((-4, 0), (4, 0))), 6)))
    for i in range(n + 1): carry(b, row, f); [t.__setattr__('x', edge(b, f) + f * (10 + 16 * j)) for j, t in enumerate(row)]; yield
    if row: crush(c, b.L, row, (row[0].x + row[-1].x) / 2, b.y, f)
    if stop: stop()
def falls_at(b, f, i): return edge(b, f) + f * SIZE[b.L][0] * (i + .5)       # where the middle of its i-th fall lies
def topple(me, b, falls, on=None, lead=9):           # on its end, and over; as often as it was held for, end over end; he goes after it, the chain runs off the coil, at its end it hauls him along
    c = me.c; f = me.f; g = 180 if f > 0 else 0; st = dict(done=False); keys.press('heavy', b.L); b.to(lead, 'both', ori=yaw(g, g, 0, 88), pivot=-1); c.go(me.play(Key(P(sink=4, lean=.6, head=(1, 2), near=(7, -3), far=(9, -4), feet=((-5, 0), (3, 0))), 3), Key(LIFT, lead - 3, 5)))
    yield from wait(lead + 1); keys.stage(1)
    for i in range(1, falls): b.shake = 1; yield from wait(5 if falls < 3 else 4); keys.stage(i + 1); b.lit = 1; thump(c, b.x, b.y, .4)
    keys.let('heavy')
    def land(i):
        def d():
            hit = under(b, 11 if i < falls - 1 else 13); print_(c, b); boom(c, b.x, b.y + 3, b.L, .9 + .2 * i, 6); c.jolt = 5
            for t in hit:
                if t.big: t.free = True; t.z = -1.6; t.x += max(-6, min(6, b.x - t.x))
                else: press(c, b, t)
            on(i, hit) if on else None
        return d
    def fall():
        for i in range(falls):
            p = -1 if i % 2 == 0 else 1; a0 = 88 + 180 * i
            b.to(7, 'into', ori=yaw(g, g, a0, a0 + 92), pivot=p, smear=True, then=land(i)); yield from wait(7 + (3 if i < falls - 1 else 6))
            if i < falls - 1: b.to(6, 'both', ori=yaw(g, g, a0 + 92, a0 + 180), pivot=-p); yield from wait(6)
        st['done'] = True
    c.go(fall()); yield from me.play(Key(DOWN, 5, 5, 'into'))
    for _ in me.go(90 * f, 0, speed=1.25, hold=dict(near=(8, -6), lean=.35)):
        if st['done']: break
        yield
    b.roll = 180 * (falls % 2)
def rock(c, x, y): q = stage.prop('rock'); c.still.append((q, x, y)); return (q, x, y)
def plough(me, b, row, step=9):                      # level 3: the row is full, and the stone goes over them, one after the other, he behind it
    c = me.c; f = me.f; g = 180 if f > 0 else 0; gap = me.x - b.x; q = 0
    while row:
        t = row.pop(0); b.to(9, 'both', x=b.x + step * f, ori=lambda k: facing(g, -9 * math.sin(k * math.pi)), lift=0)
        for i in range(9):
            h, v = scene._limp(me, q, 1); q += 1.1; me.p = P(**{**h, **PUSH, 'sink': 3}); me.x = b.x + gap
            if i == 3: t.x = edge(b, f) - 6 * f; press(c, b, t); boom(c, edge(b, f), b.y + 3, b.L, .5 + .12 * (3 - len(row)), 5); c.jolt = 4
            carry(b, row, f); yield
def c_light(L):
    c = Stage(); x0 = X0[L]; me = Zombie(c, x0, 62, L); b = Box(c, me); e = SIZE[L][0]; row = []; A = crab(c, x0 + e + 38, 63, speed=.9); B = crab(c, 172, 60, speed=(.6, 1, 1.2)[L - 1]); G = crab(c, 188 if L > 1 else 900, 65, speed=1.5)
    def go():
        keys.say('light: he hauls it round to the front'); A.way = (x0 + e + (25 if L < 3 else 20), 63); yield from me.stand(12); keys.tap('light'); yield from haul(me, b, None, step=(2, -3, -5)[L - 1]); yield from me.play(Key(LEAN, 5)); B.way = lambda: (min(166, edge(b, 1) + 26 + (14 if L == 1 and not row else 0)), 60)
        keys.tap('light'); keys.say('light: a shove with his shoulder'); yield from me.play(Key(P(sink=2, lean=.15, near=(5, -8), far=(8, -8), feet=((-4, 0), (4, 0))), 6, -3)); p = (10, 7, 6)[L - 1]; b.to(4, 'into', x=b.x + p - 2, smear=True, on=lambda f: (f.hit(2.2, up=0, stun=20), boom(c, f.x - 8, f.y, L, .5, 6))); yield from me.play(Key(LEAN, 4, p, 'into')); thump(c, edge(b, 1), b.y, .5); yield from me.play(Key(LEAN, 5))
        G.way = (lambda: (min(166, edge(b, 1) + (56 if L == 2 else 43)), 65)) if L > 1 else None; A.way = lambda: (edge(b, 1) + 9, 62); keys.press('light'); keys.stick(1); keys.say('light held: he pushes on, the row grows'); yield from shove(me, b, row, (30, 30, 30)[L - 1], (1.0, .6, .5)[L - 1], 2 if L < 3 else 3)
        keys.say(('each one more makes him slower', 'each one more makes him slower', 'the row is full: it goes over them')[L - 1]); yield from shove(me, b, row, (16, 14, 10)[L - 1], (1.0, .6, .5)[L - 1], 2 if L < 3 else 3); 
        if L == 3: yield from plough(me, b, row); keys.let('light'); keys.stick(); yield from me.play(Key(LEAN, 5))
        else:
            keys.let('light'); keys.stick(); keys.say('let go: it throws them off' if L == 1 else 'let go: the last one flies into the next'); yield from me.play(Key(P(sink=2, lean=.1, near=(5, -8), far=(8, -8), feet=((-4, 0), (4, 0))), 5, -2)); b.to(4, 'into', x=b.x + 9, smear=True); yield from me.play(Key(LEAN, 4, 9, 'into')); boom(c, edge(b, 1) + 6, b.y + 2, L, .9, 7); c.jolt = 4; last = row[-1] if row else None
            for i, t in enumerate(row): t.grip = None; t.lean = 0; t.hit((2.2 + 1.6 * i) if L == 1 or t is not last else 5.4, (-.3, .5)[i % 2] if L == 1 or t is not last else 0, up=1.6 + .5 * i if L == 1 or t is not last else 1.2, spin=16); c.go(after(12 + 3 * i, die(t))) if L == 1 or t is not last else None
            def into():
                for _ in range(14):
                    if abs(last.x - G.x) < 14: break
                    yield
                boom(c, (last.x + G.x) / 2, G.y + 2, L, .8, 7); c.jolt = 4; G.hit(1.6, up=1.6, spin=12); broken(c, last); yield from after(7, die(G))
            if L == 2 and last: c.go(into())
            yield from me.play(Key(LEAN, 6))
        yield from me.settle(4); yield from back(me, b, x0)
    return film(c, go())
def c_heavy(L):
    c = Stage(); x0 = X0[L]; me = Zombie(c, x0, 62, L); b = Box(c, me); e = SIZE[L][0]; row = []; A = crab(c, x0 + e + 34, 63, speed=.9); B = crab(c, x0 + e + 54, 60, speed=.9); r = rock(c, 165, 64) if L > 1 else None
    def stop():
        if not r: return
        thump(c, 164, 63, 1.0)
        if L == 3: c.still.remove(r); [c.pieces.append(Piece(px, 164 + mx, 64, -my, random.uniform(-1, .3), random.uniform(-.5, .5), 2.4, spin=.2, rest=14)) for px, mx, my in parts(r[0], 6)]
    def go():
        A.way = (x0 + e + 18, 63); B.way = (x0 + e + 35, 61); keys.say('he puts his shoulder to it'); yield from me.stand(8 if L < 3 else 4); keys.tap('light'); yield from haul(me, b, None, step=2 if L < 3 else -4); keys.press('light'); keys.stick(1); yield from shove(me, b, row, 16 if L < 3 else 13, 1.2 if L < 3 else .9, 2); keys.let('light'); keys.stick()
        keys.tap('heavy'); keys.say('heavy: a kick, all of it slides off' if L == 1 else 'heavy: a kick, it slides till it is stopped'); d = 30 if L == 1 else 156 - (edge(b, 1) + 10 + 16 * max(0, len(row) - 1) + 8); yield from kick(me, b, list(row), max(8, d), stop, 12 if L < 3 else 9); yield from me.settle(4)
        xs = (52, 48, 16)[L - 1]; new = [crab(c, *(((140, -12),), ((112, -10), (194, 61)), ((78, -12), (196, 61), (150, 114)))[L - 1][i], speed=2.4) for i in range(L)]; p0 = xs + 9 + e
        def come():
            yield from wait(5)
            for i, t in enumerate(new): t.way = (p0 + e * (i + .5) + 4, (64, 61, 65)[i])
        c.go(come()); keys.say('they come again, one behind the other' if L > 1 else 'and another comes'); b.go(); keys.stick(-1); yield from me.go(xs - me.x, 0, speed=2.6, run=True, hold=dict(near=(-7, -5))); me.dir = 'right'; keys.stick(); b.to(7, 'both', x=xs + 9 + e / 2, y=me.y + 1, ori=facing(180)); yield from me.play(Key(LEAN, 7)); yield from until(lambda: all(t.way and math.dist((t.x, t.y), t.way) < 24 + 30 * i for i, t in enumerate(new)), 40)
        keys.say(('heavy held: on its end, and over it', 'heavy held: end over end, over both', 'heavy held: end over end, over all three')[L - 1]); yield from topple(me, b, L); yield from me.settle(4 if L < 3 else 2); yield from back(me, b, x0, stay=7 if L < 3 else 5, speed=2.7 if L < 3 else 3.2)
    return film(c, go())
# the big one, and the whole fights
def blow(me, big):                                   # the big one's own blow lands on him; he goes on
    f = 1 if me.x > big.x else -1
    for k in (-.1, -.2, -.28, -.3, .1, .42): big.lean = k * f * -1 * (-1); yield
    me.struck(f, 1.2) if abs(me.x - big.x) < 70 else None; boom(me.c, me.x - 5 * f, me.y, 1, .4, 10); yield; yield
    for k in (.3, .15, 0): big.lean = k * f; yield
def a_big(L):
    c = Stage(); x0 = X0[L]; me = Zombie(c, x0, 62, L); b = Box(c, me); e = SIZE[L][0]; big = Foe(c, x0 + e + 32, 63, True); big.speed = .8; st = dict(on=False)
    def clamp(f):
        if st['on']: return
        st['on'] = True; big.grip = True; big.way = None; big.free = True; big.z = -1.6; b.to(3, 'into', lid=18); boom(c, edge(b, 1), b.y, L, .8, 8); c.go(tied())
    def tied():
        while st['on']: big.x += (edge(b, 1) + 5 - big.x) * .5; big.y += (b.y - big.y) * .5; big.lean = big.lean * .9 + .03 * math.sin(c.t * .3); yield
    def go():
        big.way = (x0 + e + 10, 63); keys.say('too big for the box'); yield from me.stand(20); keys.tap('heavy'); keys.say('heavy: the lid shuts on its foot'); yield from haul(me, b, clamp, lid=84); yield from me.play(Key(LEAN, 6))
        keys.say('it drags the box about and is slow'); b.to(22, 'both', x=b.x + 16); yield from me.go(16, speed=.8, hold=dict(near=(8, -6), lean=.3)); c.go(blow(me, big)); yield from me.play(Key(LEAN, 9))
        for i in range(2): keys.tap('light'); keys.say('light: nailed fast, foot and all'); big.stunned = 14; yield from slam(me, b, None, i, 0); boom(c, big.x - 3, big.y, L, .45, 4); big.flash = 2; big.sq = 1 - .05 * (i + 1)
        keys.press('heavy', L); keys.say('heavy held: he tears it from under it'); yield from me.play(Key(P(sink=2, lean=.4, near=(8, -5), far=(10, -6), feet=((-5, 0), (5, 0))), 7)); keys.stage(1); b.shake = 1; yield from me.play(Key(P(sink=3, lean=-.2, near=(6, -6), far=(8, -7), feet=((-5, 0), (6, 0))), 8)); keys.stage(2); yield from wait(3); keys.let('heavy'); st['on'] = False; big.free = False
        b.to(4, 'into', x=b.x - 13, hop=5, smear=True, lid=50); b.to(4, 'into', lid=0); yield from me.play(Key(P(sink=4, lean=-.6, head=(-1, 1), tilt=-10, near=(-2, -6), far=(0, -7), feet=((-2, 0), (7, 0))), 4, -8, 'into')); big.lean = 0
        for i in range(9): big.turn = 86 * EASE['into']((i + 1) / 9); big.stunned = 9; big.x += .6; yield
        boom(c, big.x + 8, big.y + 2, L, 1.2, 4); yield from wait(3); big.turn = 0; broken(c, big); b.nails = [0] * 3; yield from me.settle(5); yield from back(me, b, x0, stay=7)
    return film(c, go())
def b_big(L):
    c = Stage(); x0 = 58; me = Zombie(c, x0, 62, L); b = Box(c, me); stand_up(c, me, b); big = Foe(c, 106, 63, True); big.speed = .8
    def go():
        big.way = lambda: (me.x + 24, 63); keys.say('too big for the lid'); yield from me.stand(20)
        for i in range(2):
            keys.tap('light'); keys.say(('light: a nail into its foot, it is slow', 'it strikes him, he goes on. a second nail', '')[i]); yield from pull_nail(me, b, big, (5, 4, 3)[i])
            if i < 1: c.go(blow(me, big)); yield from wait(9)
        keys.press('heavy', L); keys.say('heavy held: hauled to the lid and broken on it'); yield from all_out(me, b, [big], L); yield from b_home(me, b, x0, 6)
    return film(c, go())
def c_big(L):
    c = Stage(); x0 = X0[L]; me = Zombie(c, x0, 62, L); b = Box(c, me); e = SIZE[L][0]; row = []; big = Foe(c, 150, 63, True); big.speed = .9
    def go():
        big.way = (x0 + e + 24, 63); keys.say('the big one does not give way'); yield from me.stand(16); keys.tap('light'); yield from haul(me, b, None); yield from me.play(Key(LEAN, 4)); keys.press('light'); keys.stick(1); keys.say('light held: he pushes'); yield from shove(me, b, row, 26, 1.1, 1)
        keys.say('it pushes back, he digs in'); big.lean = 0
        for i in range(20): v = -1.1 if i < 12 else 0; me.x += v; b.x += v; me.p = P(sink=3.5, lean=.72, near=(6, -7), far=(9, -7), head=(1, 1), tilt=16, feet=((-9, 0), (-1, 0))); carry(b, row, 1); c.burst('dirt', me.x - 8, me.y, 1, 1, 1, 180, 60, lift=1, rest=10, glow=False) if i % 3 == 0 and i < 12 else None; yield
        keys.let('light'); keys.stick(); big.grip = None; big.way = None; big.held_ = True; keys.say('heavy held: on its end, and down on it, twice')
        def on(i, hit):
            big.sq = .8; big.stunned = 40; big.flash = 2; big.vx = 4.2 if i == 0 else 0
            if i == 1: press(c, b, big)
        big.x += 8; yield from topple(me, b, 2, on, 11); yield from me.settle(6); yield from back(me, b, x0)
    return film(c, go())
def a_fight(L):
    c = Stage(); x0 = X0[L]; me = Zombie(c, x0, 62, L); b = Box(c, me); e = SIZE[L][0]; A = crab(c, x0 + e + 34, 63, speed=.9); B = crab(c, 178, 60, speed=2.2); G = crab(c, -14, 63, speed=1.1, dir='right'); big = Foe(c, 200, 68, True); big.speed = .7; got = []; on = swat(c, L, lambda f: 1 if f.x > b.x - 9 else -1)
    def take(f):
        if not got and not f.big: got.append(f); c.go(swallow(b, f))
        else: on(f)
    def last():
        for i in range(2): yield from until(lambda: big.hits > i, 40)
        broken(c, big, .5); setattr(got[0], 'life', 8)
    def go():
        A.way = (x0 + e + 14, 63); keys.say('heavy: one is in'); yield from me.stand(8); keys.tap('heavy'); yield from haul(me, b, take, lid=84, step=0); yield from me.play(Key(P(sink=2, lean=.2, near=(6, -7), feet=((-5, 0), (4, 0))), 6)); yield from wait(17)
        B.way = lambda: (edge(b, 1) + 9, 61); big.way = (146, 68); keys.tap('light'); keys.say('light, light: nailed shut, and the box rams'); yield from slam(me, b, on, 0, 3); keys.tap('light'); c.go(after(12, gust(c, b, 1))); yield from slam(me, b, on, 1, 3, 1.4)
        G.way = lambda: (me.x - 18, 63); keys.press('heavy', L); keys.say('heavy held: what comes out is his'); yield from me.play(Key(WIND, 5)); keys.stage(1); b.to(8, 'both', ori=UPR, y=b.y - 3, lift=0); yield from me.play(Key(LIFT, 8)); keys.stage(2); yield from wait(4); keys.stage(3); keys.let('heavy'); b.to(4, 'into', lid=104); yield from wait(4); boom(c, b.x + 14, b.y + 2, 3, 1.2, 9); c.go(gust(c, b, 1)); c.go(mine(b, got[0], lambda: [big], b.x + 19, 66, 3)) if got else None; big.stunned = 24; big.speed = .2; c.go(last()); yield from me.play(Key(LEAN, 5)); yield from me.settle(5)
        yield from until(lambda: abs(G.x - me.x) < 24, 30); yield from lunge(G, me); b.to(6, 'into', lid=0); b.to(7, 'both', ori=facing(180), lift=0); yield from wait(9)
        yield from back(me, b, x0, on=on, stay=8, lurch=G)
    return film(c, go())
def b_fight(L):
    c = Stage(); x0 = 60; me = Zombie(c, x0, 62, L); b = Box(c, me); stand_up(c, me, b); A = crab(c, 118, 63); B = crab(c, 172, 65, speed=.9); G = crab(c, 196, 60, speed=1); big = Foe(c, 200, 66, True); big.speed = .8
    def go():
        A.way = (x0 + 27, 63); yield from me.stand(4); keys.tap('light'); keys.say('light: a miss, but the lid is looser'); yield from pull_nail(me, b, None, 6)
        keys.tap('light'); keys.say('light: nailed to the ground'); yield from pull_nail(me, b, A, 5); B.way = (me.x + 44, 65); G.way = lambda: (me.x + 66 if not B.hidden else me.x + 44, 61); big.way = (me.x + 74, 67); c.go(lunge(A, me)); yield; keys.tap('heavy'); keys.say('heavy: two nails out, two arms'); yield from strike(me, b, [A, B])
        keys.press('light'); keys.say('light held: it gropes. the nail comes back'); yield from grope(me, b, [A, B], 1); keys.let('light')
        keys.press('heavy', 2); keys.say('heavy held: it comes and takes them all'); yield from all_out(me, b, [A, B, G, big], 2); yield from b_home(me, b, x0, 2)
    return film(c, go())
def c_fight(L):
    c = Stage(); x0 = X0[L]; me = Zombie(c, x0, 62, L); b = Box(c, me); e = SIZE[L][0]; row = []; A = crab(c, x0 + e + 34, 63, speed=.9); B = crab(c, 170, 60, speed=1.1); G = crab(c, 190, 66, speed=1.2); H = crab(c, -12, 63, speed=1.4, dir='right'); big = Foe(c, 240, 62, True); big.speed = 1.5; on_ = swat(c, L, -1)
    def go():
        A.way = (x0 + e + 16, 63); keys.say('light: the box comes round'); yield from me.stand(6); keys.tap('light'); yield from haul(me, b, None, step=-5); B.way = lambda: (edge(b, 1) + 26, 61); G.way = lambda: (edge(b, 1) + 42, 65); H.way = lambda: (me.x - 18, 63); keys.press('light'); keys.stick(1); keys.say('light held: one, two, three before him'); yield from shove(me, b, row, 36, .7, 3)
        c.go(lunge(H, me)) if abs(H.x - me.x) < 26 else None; keys.let('light'); keys.stick(); keys.tap('heavy'); keys.say('heavy: a kick, all of them at once'); yield from kick(me, b, list(row), 10, None, 7); row.clear(); yield from me.settle(3)
        xl = 47; b.go(); keys.stick(-1); keys.say('one at his back: he lurches into it'); c.go(shoulder(me, H)); c.go(after(16, die(H))); yield from me.dash(xl - me.x) if me.x - xl > 14 else me.go(xl - me.x, 0, run=True); keys.stick(); me.dir = 'right'
        p0 = me.x + 9 + e; A2 = crab(c, 132, -12, speed=3.2); A2.way = (p0 + e * .5 + 4, 64); big.x = 196; big.way = (p0 + e * 1.5 + 2, 63); b.to(7, 'both', x=me.x + 9 + e / 2, y=me.y + 1, ori=facing(180)); yield from me.play(Key(LEAN, 8)); yield from until(lambda: abs(A2.y - 64) < 14, 8); keys.say('heavy held: end over end, over both')
        def on(i, hit):
            if big in hit: big.stunned = 40; big.flash = 2; press(c, b, big)
        yield from topple(me, b, 2, on); yield from me.settle(4); yield from back(me, b, x0, stay=8)
    return film(c, go())
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight); LEVELS = {f'{q}_{n}': (l,) for q in 'abc' for n, l in (('big', 2), ('fight', 3))}
if __name__ == '__main__':
    poses = [facing(0), facing(180), facing(90), facing(-90), facing(35), facing(145), facing(0, 14), facing(180, 45), UP, UPR, UPL, facing(0, 0), UP, UPR, facing(90, 0)]; lids = [0] * 11 + [70, 110, 100, 75]
    im = Image.new('RGB', (15 * 50, 150), stage.RGB['l']); 
    for L in (1, 2, 3):
        for i, ((a, n), l) in enumerate(zip(poses, lids)):
            px, low, _ = solid_(L, r3(a), r3(n), l, False, 0, .6, None, False)
            for (x, y), c in ink(px).items(): 
                if 0 <= 25 + x + i * 50 < 750 and 0 <= y + L * 50 - 24 < 150: im.putpixel((25 + x + i * 50, y + L * 50 - 24), stage.RGB[c])
    o = Image.new('RGB', (400 * 4, 300 * 4)); a = im.crop((0, 0, 400, 150)); b = im.crop((400, 0, 750, 150)); o.paste(a.resize((1600, 600), 0), (0, 0)); o.paste(b.resize((1400, 600), 0), (0, 600)); o.save(sys.argv[1])
