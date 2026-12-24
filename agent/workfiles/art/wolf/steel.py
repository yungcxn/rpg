# steel.py: What They Left in Him: the hunters' weapons stuck in the wolf's back. a Out of his Own Back, b Hedge, c Nailed
# grids point right: butt at u 0, point at the end. on his back, in his paws, in a foe, in the grass: one drawing, turned and cut
from scene import *
import numpy as np
from beast import rotated, Q
def grid(t): r = t.strip('\n').split('\n'); w = max(map(len, r)); return [q.ljust(w, '.') for q in r]
G = {k: grid(v) for k, v in dict(
arrow='''
WWW............
.eeouuuuuuuyyW.
WWW............''',
fist='''
WW...............
.WWo.............
WW..uu...........
......ouu........
.........uuu.....
WWW.........uu...
.eWoouuuuuuuuuyyW
WWW.........uu...
.........uuu.....
......ouu........
WW..uu...........
.WWo.............
WW...............''',
knife='''
......b.........
ouououbyyyyyWW..
uwuwuwbyyyyyyyW.
......bbbbbby...''',
stump='''
s..................b........
.sossosossosossosseobyyyWW..
ououououououououououwbyyyyyW
.w.................bbbbyy...
...................b........''',
boar='''
.....................y...........
.....................yy..yyyy....
wowwowwowwwowwwwwowwybyyWWWWWyy..
wwuwwuwwuwwwuwwwwuwwybyyyyyyyyyWW
.....................yb..bbbbbb..
.....................y...........''',
axe='''
................bbbb.....
.owoowowoowowowwbbbbowo..
wuuwuwuuwuwuuwuwbbbbwuw..
................byyb.....
...............bbyyyb....
...............byyyyy....
..............byyyyyyy...
.............byyyyyyyyy..
............Wyyyyyyyyyyyy
............WWyyyyyyyyyyW
.............WWWyyyyWWWW.
...............WWWWWW....''',
sword='''
.....y....................
.....yb...................
n....yb...................
ynwnwybyyWWWWWWWWWWWWWy...
nwnwnybbbbybbbbybbbbyyyyyW
n....ybyyyyyyyyyyyyyyyy...
.....yb...................
.....y....................''',
halberd='''
..........................y..WWWW...........
.........................yyWWyyyyWW.........
.........................yyyyyyyyyyW........
sknnnsnnnnsnnnnsnnnnsnnnsksyyyyybbssWWWWWWWW.
sknkksnkkksnkkksnkkksnkksksyybbbbbssyyyyyyyyW
.........................yybbyyy............
........................WyyyWWW.............
.......................WWWW.................''',
great='''
.........s................................
........ss................................
.......ss..s..............................
s......ss.sWWWWWWWWWWWWWWWWWWWWWWWWWW.....
ssknknkssssyyyyyyyyyyyyyyyyyyyyyyyyyWWW...
ssknknkssssbbbbbkbbbbkbbbbkbbbbkbbbbyyWWWW
s......ss.syyyyyyyyyyyyyyyyyyyyyyyyyyyy...
.......ss..s..............................
........ss................................
.........s................................''',
harpoon='''
.ss.......................W............
s..s.....................WWW...........
s..skyyyyWyyyyWyyyyWyyyyyyyWWWWWWWWW...
s..skbbbbbbbbbbbbbbbbbbbbbyyyyyyyyyyyWW
.ss......................yyy...........
........................yy.............''',
fang='''
.....WWWWW........
sknksyyyyyWWWWW...
sknksbbbbbyyyyyWWW
.....yyyy.........''',
bolt='''
b...........
yybbybbyyyW.
b...........''').items()}
LEN = {k: len(g[0]) for k, g in G.items()}; MID = {k: (len(g) - 1) / 2 for k, g in G.items()}; MID['axe'] = 1.5; MID['halberd'] = 3.5
@functools.lru_cache(maxsize=None)
def _turned(kind, ang, k, up):
    g = G[kind]; h, w, m = len(g), len(g[0]), MID[kind]; a = math.radians(ang); c, s = math.cos(a), math.sin(a); r = math.ceil(w * k + h); out = {}
    for x in range(-r, r + 1):
        for y in range(-r, r + 1):
            u = (x * c + y * s) / k; v = -x * s + y * c; v = -v if up else v; i, j = math.floor(u + .5), math.floor(v + m + .5)
            if 0 <= i < w and 0 <= j < h and g[j][i] != '.': out[x, y] = (g[j][i], u)
    for (x, y), (l, u) in list(out.items()):
        for a, b in N4: out.setdefault((x + a, y + b), ('k', u))
    return out
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
def steel(kind, ang, grip=0, k=1.0, lo=-9, hi=99, up=None):
    """px of a weapon that points to ang (0 right, 90 down) round its place grip px from the butt, only from lo to hi of its length"""
    ang = round((ang + 180) % 360 - 180); k = round(max(.3, k) * 20) / 20; T = _turned(kind, ang, k, abs(ang) > 90 if up is None else up); a = math.radians(ang); X, Y = round(math.cos(a) * grip * k), round(math.sin(a) * grip * k)
    return {(x - X, y - Y): q for (x, y), q in T.items() if lo <= q[1] <= hi}
def cols(px): return {q: v[0] for q, v in px.items()}
# where each sits: (kind, place on the resting trunk, way out of him, how much of it is in him, which end stands out)
BACK = {1: [('stump', (.6, -1.6, 21.5), (.4, -.5, 1), 11, 'butt'), ('knife', (-1.6, 2, 23), (-.75, .12, 1), 5, 'butt'), ('fist', (0, -5.4, 18), (.1, -.95, .62), 3, 'butt')],
        2: [('boar', (.6, -3, 21), (.5, -.74, .95), 9, 'butt'), ('axe', (-1.8, 1.4, 23), (-.8, -.12, 1), 3, 'head'), ('sword', (0, -6.6, 16.6), (.1, -1, .42), 8, 'butt')],
        3: [('halberd', (1, .6, 22.4), (.45, -.1, 1), 13, 'head'), ('great', (-1.4, -2.6, 21), (-.5, -.72, 1), 15, 'butt'), ('harpoon', (0, -7, 16), (-.1, -1, .4), 11, 'head')]}
STAY = {1: [('arrow', (1.8, 3, 22), (.8, .3, .8), 7, 'butt')], 2: [('bolt', (2, 3.4, 22), (.9, .4, .8), 3, 'butt'), ('arrow', (-1, -4.8, 18.5), (-.7, -1, .8), 6, 'butt')],
        3: [('fang', (1.6, 4, 23), (.9, .45, 1), 5, 'head'), ('fang', (.6, -5.4, 18.4), (.6, -1, .85), 6, 'head'), ('fang', (-1, -9.6, 13.5), (-.5, -1, .12), 7, 'head')]}
FAN = {1: (-24, -78, -158, -118), 2: (-26, -82, -166, -52, -126), 3: (-24, -96, -168, -58, -132, -200)}      # where each points while he is the hedge: to both sides
KINDS = {l: [q[0] for q in BACK[l]] for l in BACK}
GRIP = dict(arrow=3, fist=4, knife=2, stump=7, boar=11, axe=4, sword=3, halberd=14, great=4, harpoon=9, fang=2, bolt=2)
class K(Key):                                        # a key of his with the way of the steel: ang of the near paw's, ang2 the other's; cut: it smears; flat 0..1: swung level round him
    def __init__(s, pose, n, go=0, how='out', cut=False, ang=None, ang2=None, flat=None, lift=None, side=0, smear=''): super().__init__(pose, n, go, how, smear, lift, side); s.cut, s.ang, s.ang2, s.flat = cut, ang, ang2, flat
def scr(ang, flat): a = math.radians(ang); x, y = math.cos(a), math.sin(a) * (1 - .62 * flat); return math.degrees(math.atan2(y, x)), math.hypot(x, y)
class Steel(Wolf):
    """have: which of his three stand in his back; held: what is in the near paw and the far one. grow 0.. how far the ridge stands out"""
    def __init__(s, c, x, y, level, dir='right'):
        super().__init__(c, x, y, level, dir); s.have = [True] * 3; s.held = [None, None]; s.ang = [0, 0]; s.flat = 0; s.hist = []; s.jar = [0] * 3; s.jv = 0; s.sway = 0; s.sv = 0; s.grow = 1; s.ball = None; s.bristle = 0; s.cutting = False; s.w = 12; s.load = []; s.shaft = None; s.spit = []; s.rcut = 0; s.rh = []
        s.paint = lambda px, F, S, dep, me: px.__setitem__('dep', dict(dep)); s.key = lambda me: 1; s.tone = 'Wyb' if level > 1 else 'Wsu'; s.cords = []
        if level == 2: s.cords = [Cord(7, 2.3, 'rag')]
        if level == 3: s.cords = [Cord(15, 2.6, 'rope')]
    def live(s): q = super().live(); return q
    def tick(s):
        s.x = max(22, min(148, s.x)); super().tick(); s.sv += (s.vx * .02 - s.sway * .25); s.sv *= .8; s.sway += s.sv; s.jar = [j * -.72 if abs(j) > .6 else 0 for j in s.jar]
        s.hist = [q for q in s.hist if s.c.t - q[0] < 5]; s.shed(); s.rcut -= 1; s.rh = [q for q in s.rh if s.c.t - q[0] < 4]
        if s.rcut > 0 and s.ball is None: s.rh.append((s.c.t, [s.ends(i) for i in range(3) if s.have[i]]))
        for i, f in enumerate(s.load):
            x0, y0, x, y = s.ends(((1, 2, 0), (0, 2, 1), (1, 2, 0))[s.level - 1][i]) if s.ball is None else (0, 0, s.x + math.cos(math.radians(s.ball * s.f + 120 * i - 120)) * 13, s.y - s.lift - 13 + math.sin(math.radians(s.ball * s.f + 120 * i - 120)) * 10); f.x, f.y, f.lift = lerp(x0, x, .74), s.y - .6, max(0, s.y - lerp(y0, y, .74) - f.high); f.stunned = max(f.stunned, 6); f.turn = 14 * math.sin(s.c.t * .5 + i)
        for f, off in s.spit: x, y = s.tip(0, LEN[s.held[0]] - GRIP[s.held[0]] - off) if s.held[0] else (0, -9); f.x, f.y, f.lift = s.x + x, s.y + (.6 if s.flat < .5 else -1), max(0, s.lift - y - f.high); f.stunned = 6
        if s.shaft: s.shaft.step()
        for cd in s.cords:
            p = s.tie()
            if p: cd.step(p, s.y - 1, -s.f)
            else: cd.P = None
    def ends(s, i): q = s.stuck(BACK[s.level][i], i); b = q['end'] == 'butt'; w = math.radians(q['ang'] + (180 if b else 0)); d = (LEN[q['kind']] - q['emb'] if b else q['emb']) * 0 + (LEN[q['kind']] - q['emb']) * q['k'] * s.grow; x, y = s.x + q['x'], s.y - s.lift + q['y']; return x, y, x + math.cos(w) * d, y + math.sin(w) * d
    def wake(s):                                     # the whole ridge dragged through the air: a torn comb, each point its own line
        o = {}; l = s.level; T = s.rh
        if len(T) < 2 or s.c.t - T[-1][0] > 1: return o
        N = len(T) - 1
        for g, (a, b) in enumerate(zip(T, T[1:])):
            for i, (p, q) in enumerate(zip(a[1], b[1])):
                n = max(4, int(math.dist(p[2:], q[2:]) * 1.5)); n = min(n, 70)
                for j in range(n):
                    k = (g + j / n) / N; x0, y0, x1, y1 = (lerp(p[m], q[m], j / n) for m in range(4)); m = math.dist((x0, y0), (x1, y1)) or 1; r0 = 1 - min(.4, (2 + 1.3 * l) * k ** .7 / m); r = r0       # only the points leave a line
                    while r <= 1:
                        w = (r - r0) / max(.02, 1 - r0); e = int(r * m); r += .6 / m
                        if noise2(int((1 - r) * m), i, 6) * .8 > k: continue
                        o[round(lerp(x0, x1, r) - s.x), round(lerp(y0, y1, r) - s.y)] = ('Wso', 'Wyr', 'Wyb')[l - 1][0 if w > .7 and k > .4 else 1 if w > .35 else 2]
        return {q: c for q, c in o.items() if q[1] <= 3}
    def tie(s):                                      # where rag or rope is bound: to the first weapon at level 2, the harpoon at 3
        i = 0 if s.level == 2 else 2; u = 2 if s.level == 2 else 21
        if s.hidden or s.ball is not None: return
        if s.have[i]: q = s.stuck(BACK[s.level][i], i); a, k = q['ang'], q['k']; d = ((LEN[q['kind']] - q['emb']) - u) * k if q['end'] == 'butt' else (u - q['emb']) * k; w = math.radians(a + (180 if q['end'] == 'butt' else 0)); return s.x + q['x'] + math.cos(w) * d, s.y - s.lift + q['y'] + math.sin(w) * d
        for h in (0, 1):
            if s.held[h] == KINDS[s.level][i]: x, y, a, k = s.hand(h); w = math.radians(a); d = (u - GRIP[s.held[h]]) * k; return s.x + x + math.cos(w) * d, s.y - s.lift + y + math.sin(w) * d
    def stuck(s, item, i=None):                      # -> where a weapon in his back is on the screen, and how it lies
        kind, at, way, emb, end = item; F = s.F; p = F.T(at); d = F.D(way); d = V(d[0], d[1], d[2]); d = d / np.linalg.norm(d); p = V(p[0], p[1] * Q, p[2]); S = F.S; a = S(p); b = S(p + d * 10); L = math.hypot(b[0] - a[0], b[1] - a[1]) / 10; j = (s.jar[i] if i is not None else 0) + s.sway * 40 * (.6 if i is None else 1)
        out = math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])) + j; L = max(.45, L); near = a[2]; nd = (b[2] - a[2]) / 10
        if s.bristle: to = FAN[s.level][(BACK[s.level] + STAY[s.level]).index(item)]; to = to if s.f > 0 else 180 - to; m = min(1, s.bristle); out += ((to - out + 180) % 360 - 180) * m; L = lerp(L, 1, m); nd *= 1 - m; near += 4 * m; far = emb - 2 if end == 'butt' else emb - 1; emb = max(emb - far, round(emb - far * min(1, s.bristle / s.level) * .85)) if end == 'butt' else max(1, round(emb - far * min(1, s.bristle / s.level) * .6))
        return dict(kind=kind, x=a[0], y=a[1], ang=out + (180 if end == 'butt' else 0), k=L, near=near, nd=nd, emb=emb, end=end)
    def onback(s): return [q for i, q in enumerate(BACK[s.level]) if s.have[i]] + STAY[s.level]
    def hand(s, h=0): n = 'rh' if h == 0 else 'lh'; x, y = s.at(n); a, k = scr(s.ang[h], s.flat); return x, y, (a if s.f > 0 else 180 - a), k
    def tip(s, h=0, r=None): x, y, a, k = s.hand(h); kind = s.held[h]; r = (LEN[kind] - GRIP[kind] - 1 if r is None else r) * k; a = math.radians(a); return x + math.cos(a) * r, y + math.sin(a) * r
    def cell(s):
        base = s.raw()
        if s.ball is not None: return s.balled()
        dep = base.get('dep', {}); px = {q: v for q, v in base.items() if q != 'dep'}; body = set(px); hc = s.F.S(s.F.head.c); front = s.F.yaw < 45 or s.F.yaw > 315; top = {}
        items = [(s.stuck(q, i), q) for i, q in enumerate(BACK[s.level]) if s.have[i]] + [(s.stuck(q), q) for q in STAY[s.level]]; items.sort(key=lambda e: e[0]['near'] + e[0]['nd'] * 12)
        for q, _ in items:
            L, e = LEN[q['kind']], q['emb']; butt = q['end'] == 'butt'; g = L - e if butt else e; long = q['k'] * s.grow; lo, hi = (-9, g) if butt else (g, 99)
            for (x, y), (c, u) in steel(q['kind'], q['ang'], g, long, lo, hi).items():
                p = (round(q['x']) + x, round(q['y']) + y); v = q['near'] + q['nd'] * abs(u - g)
                if p[1] > 0 or (p in body and ((dep.get(p, -99) > v + 1.4) or (v < hc[2] + 2 and math.hypot(p[0] - hc[0], (p[1] - hc[1]) * .85) < 9.5 and (front or s.F.yaw % 180)))): continue
                top[p] = c if s.level < 3 or abs(u - g) > 2 or c == 'k' else 'so'[(s.c.t // 7 + int(u)) % 2]
        px.update(top)
        for h in (1, 0) if s.f > 0 else (0, 1):
            if not s.held[h]: continue
            x0, y0, a, k = s.hand(h); kind = s.held[h]; far = (h == 1) == (s.f > 0) and s.dir in ('left', 'right'); near = s.F.S(s.F.rh if h == 0 else s.F.lh)[2]
            for (x, y), (c, u) in steel(kind, a, GRIP[kind], k, up=s.f < 0).items():
                p = (round(x0) + x, round(y0) + y)
                if abs(u - GRIP[kind]) < 1.8 and p in body: continue
                if p in body and (dep.get(p, -99) > near + (3 if far else 9) or p not in top and math.hypot(p[0] - hc[0], p[1] - hc[1]) < (9 if far else 0 if s.cutting else 7.5)): continue
                if p[1] <= 2: px[p] = c
        for g in s.over: px.update(g(s))
        return Cell({q: s.tint.get(v, v) for q, v in px.items()} if s.tint else px, True)
    # ---- the smear: the steel's own way, a kind of band a level
    def note(s, k):                                  # called at the end of each frame of a swing
        for h in (0, 1):
            if s.held[h]: x, y = s.at('rh' if h == 0 else 'lh'); s.hist.append((s.c.t, h, s.x + x, y - s.lift + s.y, s.ang[h], s.flat, s.held[h], k))
    def streak(s):                                   # a stab: the steel drawn out behind its point
        T = [q for q in s.hist if q[1] == 0 and q[7] == 'stab' and s.c.t - q[0] < 4]; o = {}
        if len(T) < 2: return o
        kind = T[-1][6]; R = LEN[kind] - GRIP[kind]; a = math.radians(T[-1][4]); x, y = T[-1][2] + math.cos(a) * R * s.f, T[-1][3] + math.sin(a) * R; n = 16 + 7 * s.level + R // 2; k = s.c.t - T[-1][0]
        for i in range(n):
            q = i / n; w = (1.6, 2.4, 3.4)[s.level - 1] * math.sin(min(1, q * 1.4 + .12) * math.pi) ** .7 * (1 - k * .25)
            for j in range(-4, 5):
                if abs(j) > w or noise2(i // 3, j, 4) < q * .8 + k * .2 - .25: continue
                o[round(x - s.f * i * math.cos(a) - s.x), round(y - i * math.sin(a) + j - s.y)] = ('Wso', 'Wyr', 'Wyo')[s.level - 1][0 if abs(j) < w * .4 and q < .5 else 1 if q < .55 else 2]
        return o
    def band(s, h):
        T = [q for q in s.hist if q[1] == h]; l = s.level; out_ = {}
        if len(T) < 2 or not T[-1][7] or T[-1][7] == 'stab' or s.c.t - T[-1][0] > 3: return out_
        run = []
        for a, b in zip(T, T[1:]):
            if not b[7] or a[6] != b[6]: continue
            n = max(3, int(abs(b[4] - a[4]) / 1.6 + abs(b[2] - a[2]))); run += [tuple(lerp(a[i], b[i], j / n) for i in (2, 3, 4, 5)) for j in range(n)]
        if not run: return out_
        if l == 3:                                   # no closed ring: the way of 150 degrees, then it is torn off
            for i in range(len(run) - 1, -1, -1):
                if abs(run[i][2] - run[-1][2]) > 150: run = run[i:]; break
        N = len(run); kind = T[-1][6]; R = LEN[kind] - GRIP[kind]; old = (s.c.t - T[-1][0]) * .28; run = run[-400:]
        for i, (hx, hy, ang, fl) in enumerate(run):
            k = (i + 1) / N; a, sh = scr(ang, fl); a = math.radians(a if s.f > 0 else 180 - a); q = max(0, (k - old) / max(.05, 1 - old))
            if q <= 0: continue
            wide = (.24, .42, .27)[l - 1] * R * q ** .7; r = R - wide
            while r <= R + (1, 1, 2)[l - 1]:
                w = (r - R + wide) / max(1, wide); x, y = hx + math.cos(a) * r * sh, hy + math.sin(a) * r * sh; e = int(r * 2); r += .5
                if l == 1: c = None if e % 7 in (2, 3) and q < .85 else 'W' if q > .7 and w > .55 else 's' if q > .4 else 'o'; edge_ = noise2(e // 3, 3, 1) * .5 > q
                elif l == 2: c = 'W' if w > .72 and q > .35 else 'y' if w > .45 else 'r' if q > .22 or e % 5 < 3 else None; edge_ = noise2(e // 2, 5, 2) * .45 > q
                else: c = 'W' if w > .62 and q > .3 or q > .86 else 'y' if q > .5 else 'b' if q > .24 else 'n'; edge_ = q < .62 * noise2(e // 3, 9, 3) + (.12 if w < .5 else 0)
                if c and not edge_: out_[round(x), round(y)] = c
        return out_
    def draw(s, sc):
        for cd in s.cords: cd.draw(sc, s.y - .2)
        for h in (0, 1):
            b = s.band(h)
            if b: G_ = s.y + 3; b = {(x - round(s.x), y - round(s.y)): c for (x, y), c in b.items() if y <= G_}; sc.put(Cell(ink(b), True), s.x, s.y, shadow=False, z=.8 if h == 0 or s.flat else .1)
        for px, z in ((s.wake(), -.6), (s.streak(), .9)):
            if px: sc.put(Cell(ink(px), True), s.x, s.y, shadow=False, z=z)
        if s.shaft: s.shaft.draw(sc)
        super().draw(sc)
    def play(s, *ks):
        for k in ks:
            a0, f0 = list(s.ang), s.flat; cut = getattr(k, 'cut', False); s.cutting = cut
            for i, _ in enumerate(super().play(k)):
                t = EASE[k.how]((i + 1) / k.n)
                for h, to in ((0, getattr(k, 'ang', None)), (1, getattr(k, 'ang2', None))):
                    if to is not None: s.ang[h] = lerp(a0[h], to, t)
                if getattr(k, 'flat', None) is not None: s.flat = lerp(f0, k.flat, t)
                s.raw(); s.note(cut); yield
            s.cutting = False
    def balled(s):                                   # curled up: a ball of fur, all steel outward; turned as one thing
        px = {q: v for q, v in s.raw().items() if q != 'dep'}; xs = [x for x, _ in px] or [0]; ys = [y for _, y in px] or [0]; cx, cy = (min(xs) + max(xs)) // 2, (min(ys) + max(ys)) // 2 - (4 if s.lift > 0 else 1); r = 0; o = {}; ks = [q[0] for q in BACK[s.level]] + [q[0] for q in STAY[s.level]]; ks = (ks * 3)[:(6, 8, 10)[s.level - 1]]; n = len(ks); turn = s.ball * s.f
        for i, kind in enumerate(ks):
            a = 360 / n * i + turn - 90 + 11 * math.sin(i * 7); big = LEN[kind] > 20; L = LEN[kind]; out_ = (6, 9, 12, 15)[min(3, round(s.grow))] + (3 if i % 2 else 0) + 2 * (s.level == 3); e = max(1, L - out_); hd = kind in ('axe', 'halberd', 'harpoon', 'fang', 'great', 'sword', 'boar', 'stump'); ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); sit = (max(xs) - min(xs)) * (max(ys) - min(ys)) / 2 / max(1, math.hypot((max(ys) - min(ys)) * ca, (max(xs) - min(xs)) * sa)) - 3
            for (x, y), (c, u) in steel(kind, a if hd else a + 180, e if hd else L - e, 1, *((e, 99) if hd else (-9, L - e))).items():
                p = (round(cx + ca * sit) + x, round(cy + sa * sit) + y)
                if p[1] <= 2: o[p] = c
        fur = rotated({(x - cx, y - cy): v for (x, y), v in px.items()}, round(turn / 45) * 45 % 360) if px else {}; o.update({(x + cx, y + cy): v for (x, y), v in fur.items()}); low = max([y + cy for _, y in fur] or [0]); return Cell({(x, y - low): v for (x, y), v in o.items() if y - low <= 2}, True)
    # ---- what lives on him
    def shed(s):
        c, t, l = s.c, s.c.t, s.level
        if s.hidden or not s.F: return
        its = s.onback(); q = s.stuck(its[t // 9 % len(its)]); w = math.radians(q['ang'] + (180 if q['end'] == 'butt' else 0)); far = 9 * q['k']; x, y = s.x + q['x'], s.lift - q['y']; tx, ty = x + math.cos(w) * far, y - math.sin(w) * far; fast = abs(s.vx) > 2.4 or s.cutting
        if l == 1:
            if t % (6 if fast else 26) == 3: down_(c, tx, s.y, ty, s.vx * .2)
            if t % 34 == 11: s.jar = [j + 9 * (1 if i % 2 else -1) for i, j in enumerate(s.jar)]
        elif l == 2:
            if t % (6 if fast else 17) == 4: drop_(c, x - s.f * 2 + random.uniform(-4, 4), s.y + random.uniform(0, 4), y, s.vx * .1)
        else:
            if t % (4 if fast else 9) == 2: smoke_(c, tx - s.vx, s.y - 1, ty, 8 + t % 4, 24)
            if t % (4 if fast else 9) == 5: c.bit(x, s.y + 1, y + 1, random.uniform(-.3, .3), 0, .8, -.01, 20, 'sorrw', shape='dot', sway=.3)
class Cord:                                          # a rag or a rope's end: knots that fall, drag and swing
    def __init__(s, n, seg, kind): s.n, s.seg, s.kind, s.P, s.t = n, seg, kind, None, 0
    def step(s, p, ground, way=-1):
        s.t += 1; low = lambda i: ground + (0 if s.kind == 'rag' else 2 + 2 * math.sin(i * 1.15) - .12 * (s.n - i))
        if s.P is None or math.dist(s.P[0], p) > 40: d = max(0, low(9) - p[1]) * .8; s.P = [(p[0], p[1] + i * s.seg) if i * s.seg < d else (p[0] + way * (i * s.seg - d) * .85, low(i)) for i in range(s.n)]; s.O = list(s.P)
        new = []
        for i, (a, o) in enumerate(zip(s.P, s.O)):
            if a[1] >= low(i) - 1.2 and s.kind == 'rope': new.append((a[0] + (a[0] - o[0]) * .35, a[1] + .3)); continue       # it drags on the turf
            vx, vy = (a[0] - o[0]) * .86, (a[1] - o[1]) * .86; new.append((a[0] + vx + (math.sin(s.t * .22 + i * .7) * .12 - .1 if s.kind == 'rag' else 0), a[1] + vy + (.28 if s.kind == 'rag' else .55)))
        s.O = s.P; new[0] = p
        for _ in range(8):
            for i in range(1, s.n):
                a, b = new[i - 1], new[i]; d = math.dist(a, b) or 1; m = (d - s.seg) / d * (1 if i == 1 else .5)
                if i > 1: new[i - 1] = (a[0] + (b[0] - a[0]) * m, a[1] + (b[1] - a[1]) * m)
                new[i] = (b[0] - (b[0] - a[0]) * m, b[1] - (b[1] - a[1]) * m)
            new[0] = p; new = [(x, min(y, low(i))) for i, (x, y) in enumerate(new)]
        s.P = new
    def draw(s, sc, y):
        if not s.P: return
        px = {}; X, Y = round(s.P[0][0]), round(y); m = 0
        for i, (a, b) in enumerate(zip(s.P, s.P[1:])):
            for j in range(4):
                x, v = lerp(a[0], b[0], j / 4), lerp(a[1], b[1], j / 4); m += 1; k = (i + j / 4) / (s.n - 1)
                if s.kind == 'rag':
                    w = 2 if k < .75 else 1
                    for e in range(-w + 1, w + 1): px[round(x) - X, round(v + e) - Y] = 'w' if (e == w or (m // 3) % 4 == 3) else 'r'
                else: px[round(x) - X, round(v) - Y] = 's' if m // 3 % 2 else 'u'; px[round(x) - X, round(v) + 1 - Y] = 'u' if m // 3 % 2 else 'w'
        if s.kind == 'rope': x, v = s.P[-1]; px.update({(round(x) - X + a, round(v) - Y + b): 's' for a, b in ((-1, 1), (1, 1), (0, 2), (-1, 3), (2, 2))})
        sc.put(Cell(ink(px), True), X, y, shadow=False)
def down_(c, x, y, up, vx=0, vu=.4): c.bit(x, y, max(1, up), vx + random.uniform(-.3, .3), 0, vu, .035, 60, 'WWWe', shape='quill', sway=.5, drag=.96, rest=18, bounce=0)
def drop_(c, x, y, up, vx=0, vu=0): c.bit(x, y, max(1, up), vx, 0, vu, .16, 40, 'rrw', streak=3, shape='splat', rest=13, bounce=0, glow=False)
class Wisp:                                          # smoke of silver: a thread that climbs, curls and tears from below
    wait = 0
    def __init__(s, x, y, up, n=9, life=24, vx=0, vu=.6, w=1.3, z=-3): s.x, s.y, s.up, s.n, s.life, s.vx, s.vu, s.w, s.z, s.t, s.sd = x, y, up, n, life, vx, vu, w, z, 0, random.randrange(99)
    def step(s): s.t += 1; s.x += s.vx - .12; s.up += s.vu; s.vx *= .88; s.vu *= .97
    def cell(s):
        k = s.t / s.life; n = round(s.n * min(1, .35 + s.t / 7)); px = {}
        for i in range(n):
            q = i / max(1, s.n); x = math.sin(i * .62 - s.t * .17 + s.sd) * (.5 + 2.1 * q) - s.vx * i * .5; w = s.w * math.sin(min(1, .25 + q) * math.pi * .8) * (1 - k * .5)
            if q < (k - .45) * 1.6 or noise2(i // 2, s.sd) < (k - .5) * 1.3: continue
            for e in range(-2, 3):
                if abs(e) <= w: px[round(x) + e, -i] = 'W' if e < 0 or (w < 1 and k < .4) else 'y' if k < .55 else 'b'
        return px
def smoke_(c, x, y, up, n=9, life=24, vx=0): c.puffs.append(Wisp(x, y, max(0, up), n, life, vx))
SHAPE.update(splat=((0, 0), (1, 0), (2, 0), (1, 1), (-1, 1), (3, 1), (4, 0)))
# ---- what steel does: bursts, scars in the turf, steel in foes, steel in the air and in the grass
def flare(c, x, y, up, l, way=0, size=1.0):          # the hit: rays along the blow, none like the next; 1 wood and down, 2 blood and iron, 3 silver and smoke
    t0 = c.t; R = random.Random(int(x * 7 + up * 3)); rays = [(way + a + R.uniform(-12, 12), n * R.uniform(.8, 1.2) * size * (1, 1.2, 1.3)[l - 1], w) for a, n, w in ((0, 13, 2.2), (38, 7, 1.4), (-44, 8, 1.4), (100, 6, 1.2), (-105, 7, 1.2), (180, 5, 1.6), (160, 4, 1), (-150, 5, 1))]
    def d(sc, t):
        k = t - t0
        if k > 3: return
        px = {}
        for a, n, w in rays:
            ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); r0 = (0, 1, 5, 8)[k]; n = n * (.7, 1, 1, .95)[k]; r = r0
            while r < n:
                h = w * (1 - r / n) * (1, 1, .6, .3)[k]; e = -h
                while e <= h: px[round(ca * r - sa * e), round(sa * r + ca * e)] = 'W' if k < 2 and r < n * .7 else ('s', 'r', 'y')[l - 1]; e += .5
                r += .5
        sc.put(Cell(ink(px) if k < 3 else px, True), x, y + 2, lift=up, shadow=False, z=6)
    c.each.append(d)
    if l == 1: c.burst('splinter', x, y, up, round(8 * size), 2.4, way, 120, lift=1.6, shape='shard', rest=26, streak=0, life=24); [down_(c, x, y, up, math.cos(math.radians(way)) * 1.2, 1) for _ in range(2)]
    elif l == 2: c.burst('blood', x, y, up, round(13 * size), 3.3, way, 95, lift=1.5, life=18, rest=20); c.burst('steel', x, y, up, round(3 * size), 2, way, 140, lift=2, shape='shard', rest=26, streak=0, life=22)
    else: c.burst('ember', x, y, up, round(12 * size), 3.4, way, 120, lift=1.6, life=20); [c.puffs.append(Wisp(x + math.cos(math.radians(way + a)) * 6, y, up + 2 - math.sin(math.radians(way + a)) * 5, 8, 15, math.cos(math.radians(way + a)) * 1.7, .8, 1.5, 3)) for a in (-50, 40)]
def scar(c, x, y, l, long=14, ang=0, life=42):       # torn turf: 1 a scratch with splinters, 2 a gash with blood in it, 3 a cut that glows and dies to ash
    t0 = c.t; sd = random.randrange(99); ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang)) * .55; w = (1.1, 1.7, 2.3)[l - 1]
    def d(sc, t):
        k = (t - t0) / life; px = {}
        if k > 1: return
        n = long * 2
        for i in range(-n, n + 1):
            q = i / n; h = w * (1 - q * q) * (.5 + 1.1 * soft(i * .7, 1, sd)) + .2; bow = 2.6 * math.sin(q * 2.3 + sd) + 1.6 * soft(i * .5, 7, sd)
            if abs(q) > 1.25 - k * 1.1 - .3 * soft(i, 3, sd) or (noise2(i // 5, 2, sd) < .22 and abs(q) > .25) or soft(i * .8, 5, sd) < (k - .5) * 1.7: continue
            for j in range(-4, 5):
                if abs(j) > h: continue
                p = (round(ca * i / 2 - sa * (j + bow) * .4), round(sa * i / 2 + (j + bow) * .8)); hot = abs(j) < h * .55 and noise2(i // 2, j, sd + 1) > k * 1.6
                px[p] = 'w' if l == 1 else ('r' if hot and k < .6 else 'w') if l == 2 else (('s' if k < .18 else 'o' if k < .4 else 'r') if hot else 'n' if abs(j) < h * .6 else 'w')
            px.setdefault((round(ca * i / 2), round(sa * i / 2 + bow * .8 + h + 1)), 'g')
        sc.flat(Cell(px, l == 3), x, y)
    c.each.append(d)
    if life > 36: c.burst('dirt', x, y, 1, 3 + 2 * l, 1.4, lift=1.6 + .3 * l, shape='chip', rest=22, glow=False); c.burst('turf', x, y, 1, 4 + l, 1.7, lift=1.4, shape='leaf', rest=20, glow=False)
def halt(c, n):
    def g(): c.stop = max(c.stop, n); yield
    if n: c.go(after(2, g()))
class Mob(Foe):
    """the shared foe with steel in it: pins [kind, x, up, way of its point, how deep, slot]. it rocks when struck, keeps 17 px of its own"""
    lv = 0; thrown = None
    def __init__(s, c, x, y, big=False, dir='left'): super().__init__(c, x, y, big, dir); s.pins = []; s.gap = 26 if big else 22; s.dy = y - c.me.y if c.me else 0; s.foot = None
    def comes(s, gap=None, speed=.5, dy=None): me = s.c.me; s.gap = gap or s.gap; s.speed = speed; s.dy = s.dy if dy is None else dy; s.way = lambda: (me.x + (s.gap if s.x > me.x else -s.gap) if s.big or abs(s.x - me.x) > s.gap else s.x, me.y + s.dy); return s      # a small one stands its ground
    def hit(s, vx=1.5, *a, **k):
        super().hit(vx, *a, **k)
        if s.big: s.vx = vx * .45; s.lv += max(-.15, min(.15, vx * .04)); s.sq = .92
        elif not s.vu: s.lv += max(-.2, min(.2, vx * .06))
    def tick(s):
        if s.hidden or s.thrown is not None and s.lift > 0 and s.throw_(): return
        s.vx = s.vx if s.thrown is not None else 0 if (s.x > 164 and s.vx > 0) or (s.x < 12 and s.vx < 0) else s.vx; x0 = s.x; super().tick()
        if s.thrown is not None and s.lift <= 0 and not s.hidden and not s.grip: s.c.thud(s.x, s.y, .6); s.wreck(1.4, way=1.4 if s.x > s.c.me.x else -1.4); return
        s.lean = max(-.45, min(.45, s.lean + s.lv)); s.lv = (s.lv - s.lean * .22) * .74; s.sq += (1 - s.sq) * .3
        if s.foot is not None and not s.grip: s.x += (s.foot - s.x) * .5
        if s.big and s.pins and s.stunned <= 0: s.x -= (s.x - x0) * min(.8, .27 * len(s.pins))      # each weapon in it weighs
        if s.lift <= 0 and not s.grip and not s.hidden:
            for o in s.c.foes:
                d = s.x - o.x; m = 17 + 7 * (s.big or o.big)
                if o is not s and not o.hidden and o.lift < 6 and not o.grip and abs(d) < m and abs(s.y - o.y) < 8: s.x += (1 if d > 0 or (d == 0 and id(s) > id(o)) else -1) * min(1.2, (m - abs(d)) * .3) * (.3 if s.big else 1)
    def throw(s, vx, vu=2.4, spin=9):                # off his steel: it flies, and breaks on whom or what it strikes
        s.hit(vx, 0, vu, 60, spin * (1 if vx > 0 else -1)); s.thrown = None if s.big else s.c.t
    def throw_(s):
        w = 1 if s.vx > 0 else -1
        for o in s.c.foes:
            if o is s or o.hidden or o.grip or o.thrown is not None or abs(o.x - s.x) > 13 + 4 * o.big or abs(o.y - s.y) > 12 or abs(o.lift - s.lift) > 15: continue
            flare(s.c, (o.x + s.x) / 2, max(o.y, s.y), o.high + 2, s.c.me.level, 0 if w > 0 else 180, 1); o.hit(3 * w, 0, 0, 16) if o.big else o.throw(2.6 * w, 2.2); s.wreck(1.5, way=-.4 * w); return True
    def die(s, vx=2, power=1.8, size=1.0, ang=None):  # the blow that breaks it: struck and in pieces on one frame
        w = 1 if vx > 0 else -1; s.hit(vx, 0, 0, 10, scrap=False); flare(s.c, s.x - 3 * w, s.y, s.high + 1 + s.lift, s.c.me.level, (0 if w > 0 else 180) if ang is None else ang, size); s.wreck(power, way=1.5 * w)
    def cell(s): k = s.lean; s.lean = k if abs(k) > .03 else 0; q = super().cell(); s.lean = k; return q
    def pin(s, kind, ang, slot=None, up=None, emb=None, dx=0): s.pins.append([kind, dx, up or s.high, ang, emb or (9 if LEN[kind] > 20 else 6), slot])
    def draw(s, sc):
        super().draw(sc)
        if s.hidden: return
        for kind, dx, up, ang, emb, _ in s.pins:
            L = LEN[kind]; j = 5 * math.sin(s.c.t * 1.4) * max(0, min(1, s.stunned / 12)) + s.lean * 40; px = cols(steel(kind, ang + j, L - emb, 1, -9, L - emb)); sc.put(Cell(px, True), s.x + dx - up * s.lean * -1 * .5, s.y, lift=s.lift + up, shadow=False, z=s.z + .3)
    def wreck(s, power=1.7, n=9, way=0):
        if s.hidden: return
        s.pins, P_ = [], s.pins; s.stunned = 0; s.sq = 1; s.lean = 0; X = s.c.me.x; way = way or (1 if s.x > X else -1) * .8; shatter(s.c, s, min(n, 4 + s.big * 4), power * 1.15, None, 1.5, 15, 3, way); s.c.burst('ember', s.x, s.y, s.high, 9, 2.4, lift=1.5, life=16); s.c.burst('steel', s.x, s.y, s.high, 4, 2, lift=2.2, shape='shard', rest=14, streak=0, life=20); s.c.dust(s.x, s.y, 8, 1 if way > 0 else -1)
        for kind, dx, up, ang, emb, slot in P_: slot is None or Loose(s.c, kind, s.x + dx, s.y, up, 75 if way >= 0 else 105, way * .6 + random.uniform(-.6, .6), 2.4, slot=slot, grav=.3)
def item_fly(c):
    for q in list(c.loose): q.step()
class Loose:                                         # steel on its own: thrown, dropped, standing in the turf, or flying back to its place in him
    def __init__(s, c, kind, x, y, up, ang, vx=0, vu=0, slot=None, grav=0, hits=False, home=None, wait=0, emb=7):
        s.c, s.kind, s.x, s.y, s.up, s.ang, s.vx, s.vu, s.slot, s.grav, s.hits, s.home, s.wait, s.emb = c, kind, x, y, up, ang, vx, vu, slot, grav, hits, home, wait, min(emb, LEN[kind] // 3); s.t = 0; s.rope = False; s.stand = False; s.gone = False; s.o = (x, y - up); s.old = []
        if not hasattr(c, 'loose'): c.loose = []; c.each.append(lambda sc, t: (item_fly(c), [q.draw(sc) for q in c.loose if not q.gone]))
        c.loose.append(s)
    def step(s):
        if s.gone: return
        if s.wait > 0: s.wait -= 1; return
        s.t += 1; me = s.c.me
        if s.home:                                   # over his shoulder, point first, and he feels it
            q = me.stuck(BACK[me.level][s.slot], s.slot); n = s.home; k = min(1, s.t / n); X, Y = me.x + q['x'], me.y - me.lift + q['y']; s.old = (s.old + [(s.x, s.y - s.up, s.ang)])[-4:]
            s.x = lerp(s.o[0], X, k); s.y = me.y; s.up = me.y - lerp(s.o[1], Y, k) + math.sin(k * math.pi) * 20; to = q['ang'] if k > .7 else s.ang + 34 * me.f; s.ang += max(-60, min(60, (to - s.ang + 180) % 360 - 180))
            if k >= 1:
                s.gone = True; me.have[s.slot] = True; me.jar = [j + random.choice((-14, 14)) for j in me.jar]; me.jar[s.slot] = 20; flare(s.c, X, me.y, me.y - Y, me.level, q['ang'], .55)
            return
        if s.stand: s.gone = s.slot is None and s.t > 14; return
        s.old = (s.old + [(s.x, s.y - s.up, s.ang)])[-4:]; s.x += s.vx; s.up += s.vu; s.vu -= s.grav
        if s.hits:
            for f in s.c.foes:
                if not f.hidden and not f.grip and (abs(f.x - s.x) < f.w * .55 + abs(s.vx) * .5 or s.t == 1 and s.slot is not None and 0 < (f.x - me.x) * s.vx < (s.x - me.x) * s.vx) and abs(f.y - s.y) < 10 and f.lift < 12:
                    w = 1 if s.vx > 0 else -1; s.gone = True; f.pin(s.kind, s.ang, s.slot, up=min(f.high + 2, max(6, s.up))); f.hit(2 * w, 0, 1.0, 18); flare(s.c, f.x - 4 * w, f.y, f.high, s.c.me.level, 0 if w > 0 else 180, .9); halt(s.c, 1); return
        if s.x < 6 or s.x > 170: s.vx *= -.2; s.x = max(6, min(170, s.x)); s.ang = 90; s.grav = .4
        if s.up <= 0 and s.vu <= 0: s.up = 0; s.stand = True; s.t = 0; scar(s.c, s.x, s.y + 1, s.c.me.level, 5, 0, 60)
    def draw(s, sc):
        L = LEN[s.kind]; me = s.c.me
        if s.rope:                                   # taut from his jaws to its butt, slack where it comes back
            x0, y0 = me.x + me.at('mouth')[0], me.y - me.lift + me.at('mouth')[1]; a = math.radians(s.ang); x1, y1 = s.x - math.cos(a) * L / 2, s.y - s.up - math.sin(a) * L / 2; n = max(2, round(math.dist((x0, y0), (x1, y1)))); sag = 3 + (9 if s.home else 0); px = {}
            for i in range(n + 1): k = i / n; q = (round(lerp(x0, x1, k) - s.x), round(min(s.y + 2, lerp(y0, y1, k) + sag * 4 * k * (1 - k)) - s.y)); px[q] = 's' if i // 3 % 2 else 'u'
            sc.put(Cell(ink(px), True), s.x, s.y, shadow=False, z=.1)
        if s.wait > 0: s.old = []
        for i, (x, y, a) in enumerate(s.old if not s.stand else ()):
            px = cols(steel(s.kind, a, L / 2, 1, L * (.72 if s.home else .45))); tone = ('sou', 'yrw', 'Wyb')[s.c.me.level - 1]; sc.put(Cell({p: tone[2 - i // 2] for p, v in px.items() if v != 'k' and noise2(p[0] // 2, p[1], i) < .3 + .2 * i}, True), x, s.y, lift=s.y - y, shadow=False, z=1)
        if s.stand: a = s.ang + 9 * math.exp(-s.t * .16) * math.sin(s.t * 1.3); px = cols(steel(s.kind, a, L - s.emb, 1, -9, L - s.emb))
        else: px = cols(steel(s.kind, s.ang, L / 2 if s.home else L - 2))
        sc.put(Cell(px, True), s.x, s.y, lift=s.up, shadow=False, z=.2)
# ---- his poses. low, from the back and the hips, the head leads
W = lambda p, **k: Pose(p, **k)
REACH = P(tilt=-26, twist=-34, rh=(2, -6, 31), lh=(8, 9, 2), pitch=-10, jaw=.5, squat=1, mane=1.5, rf=(5, -7, 0), lf=(6, -2, 0))
STAB_W = P(tilt=8, twist=-42, rh=(9, -7, 13), lh=(8, 11, 1.8), chest=(0, -4, -3), squat=4, pitch=4, rf=(6, -9, 0), lf=(6, 1, 0), tail=(3, 0))
STAB = P(tilt=20, twist=42, rh=(3, 19, 13), lh=(9, -1, 4), chest=(0, 4, -3), squat=2, jaw=1, rf=(5, -14, 0), lf=(5, 4, 0), tail=(8, 0))
HEW_W = P(tilt=-44, twist=-26, rh=(5, -5, 37), lh=(9, 9, 22), pitch=-18, jaw=.6, mane=1.8, rf=(6, -8, 0), lf=(6, -2, 0))
HEW_M = P(tilt=-8, twist=10, rh=(4, 14, 30), lh=(9, 6, 12), pitch=0, jaw=1, chest=(0, 3, 0), rf=(5, -10, 0), lf=(5, 1, 0))
HEW = P(tilt=26, twist=30, rh=(2, 17, 5), lh=(8, 10, 2), chest=(0, 4, -5), squat=4, pitch=14, jaw=1, rf=(5, -12, 0), lf=(6, 3, 0), tail=(9, 0))
SWEEP_W = P(tilt=2, twist=-50, rh=(12, -9, 15), lh=(8, 10, 1.8), squat=4, chest=(0, -3, -3), look=20, rf=(6, -9, 0), lf=(6, 0, 0), jaw=.3)
SWEEP_M = P(tilt=6, twist=0, rh=(15, 8, 11), lh=(9, 5, 4), squat=4, chest=(0, 1, -3), jaw=1, rf=(6, -9, 0), lf=(6, 1, 0))
SWEEP = P(tilt=10, twist=50, rh=(-3, 16, 13), lh=(10, -4, 6), squat=3, chest=(0, 3, -2), jaw=1, rf=(5, -12, 0), lf=(6, 3, 0), tail=(5, 4))
THROW = P(tilt=22, twist=46, rh=(1, 18, 15), lh=(9, -4, 6), chest=(0, 4, -3), squat=3, jaw=1, rf=(5, -14, 0), lf=(5, 3, 0), tail=(9, 0))
CROUCH = P(squat=6, chest=(0, -4, -6), tilt=10, rh=(7, 6, 1.8), lh=(7, 8, 1.8), rf=(6, -8, 0), lf=(6, -6, 0), mane=1.6, tail=(4, 0), pitch=4)
CLAMP = P(tilt=24, squat=4, chest=(0, 4, -5), rh=(6, 16, 12), lh=(6, 17, 12), rf=(5, -9, 2), lf=(5, -7, 0), jaw=1, tail=(9, 0), pitch=10)
RIP = P(tilt=-52, rh=(8, 5, 37), lh=(8, 3, 36), jaw=1, pitch=-28, mane=2, rf=(6, -9, 0), lf=(6, -1, 0), tail=(-3, 0))
REAR = P(tilt=-46, rh=(10, 3, 24), lh=(10, 5, 25), jaw=1, pitch=-30, mane=2, rf=(6, -8, 0), lf=(6, -3, 0))
def take(me, i, h=0):                                # out of his own flesh: the others shake, fur and blood go with it
    q = me.stuck(BACK[me.level][i], i); a = q['ang'] if me.f > 0 else 180 - q['ang']; me.have[i] = False; me.held[h] = KINDS[me.level][i]; me.ang[h] = (a + 270) % 360 - 270; me.jar = [j + 12 for j in me.jar]; x, y, up = me.x + q['x'], me.y, me.lift - q['y']; way = math.degrees(math.atan2(-1, -me.f))
    me.c.burst('blood', x, y, up, 7, 2.1, way, 80, lift=1.6, life=16, rest=18); me.c.burst('splinter' if me.level == 1 else 'meat', x, y, up, 3, 1.4, way, 120, lift=1.5, shape='flake', rest=20, streak=0, life=20)
def tear(me, i, n=4, h=0, pose=REACH):
    me.flat = 0; yield from me.play(K(W(pose), n, -1, 'both')); take(me, i, h); yield from me.play(K(W(pose, tilt=pose.tilt + 14, pitch=6), 1, 0, 'snap'))
def lands(me, reach=8, dy=11, r=None):               # who touches the steel in his near paw now
    a, b = me.at('rh')[0], me.tip(0)[0]; lo, hi = sorted((0, b)); return [f for f in me.c.foes if not f.hidden and not f.grip and lo - 2 <= (f.x - me.x) <= hi + reach and abs(f.y - me.y) <= dy] if me.f > 0 else [f for f in me.c.foes if not f.hidden and not f.grip and lo - reach <= f.x - me.x <= hi + 2 and abs(f.y - me.y) <= dy]
def leave(me, f, i, ang, up=None, h=0):              # it stays in the foe
    me.held[h] = None; me.hist = [q for q in me.hist if q[1] != h]; f.pin(KINDS[me.level][i], ang if me.f > 0 else 180 - ang, i, up, dx=-3 * me.f)
def drop(me, i, h=0):                                # a blow that met nobody: it goes into the turf there, he has to fetch it
    x, y = me.tip(h); me.held[h] = None; Loose(me.c, KINDS[me.level][i], me.x + x - 4 * me.f, me.y + 2, 0, 62 if me.f > 0 else 118, slot=i).stand = True; scar(me.c, me.x + x - 4 * me.f, me.y + 2, me.level, 8)
def thrust(me, i=0):                                 # light 1: low, a stab with the whole back behind it
    l = me.level; keys.tap('light'); yield from tear(me, i); yield from me.play(K(STAB_W, 4, -4, 'both', ang=6)); yield from me.play(K(STAB, 2, 11 + l, 'line', cut='stab', ang=5)); F_ = sorted(lands(me), key=lambda f: abs(f.x - me.x))[:1]
    for f in F_: x, y = me.tip(); f.hit(1.8 * me.f, 0, .6, 20); flare(me.c, f.x - 3 * me.f, f.y, f.high + 1, l, 0 if me.f > 0 else 180); halt(me.c, 1)
    me.c.dust(me.x - 10 * me.f, me.y, 6, me.f); yield from me.play(K(W(STAB, chest=(0, 5, -3)), 3, 2, ang=6)); leave(me, F_[0], i, 6) if F_ else drop(me, i)
    yield from me.play(K(W(CROUCH, tilt=4), 4, -2, 'both'))
def hew(me, i=1):                                    # light 2: reared up, straight down
    l = me.level; keys.tap('light'); yield from tear(me, i); yield from me.play(K(HEW_W, 5, -2, 'both', ang=-150)); yield from me.play(K(HEW_M, 1, 5, 'line', cut=True, ang=-60)); yield from me.play(K(HEW, 2, 8, 'line', cut=True, ang=42)); F_ = lands(me, 10); x, y = me.tip()
    for f in F_: f.hit(.8 * me.f, 0, 0, 24); f.sq = .62; flare(me.c, f.x, f.y, f.high + 3, l, 70 if me.f > 0 else 110, 1.1)
    scar(me.c, me.x + x, me.y + 2, l, 7 + 2 * l, 8); me.c.thud(me.x + x, me.y + 1, .5 + .2 * l, turf=False); halt(me.c, 2 if F_ else 0); yield from me.play(K(W(HEW, squat=5), 3, 1, ang=46)); leave(me, F_[0], i, 60, F_[0].high + 4) if F_ else drop(me, i)
    yield from me.play(K(CROUCH, 4, -3, 'both'))
def sweep(me, i=2):                                  # light 3: level round him, at level 3 with a whole turn of his body
    l = me.level; keys.tap('light'); yield from tear(me, i); a = me.ang[0]; a = a if a > -100 else a + 0; yield from me.play(K(SWEEP_W, 5, -4, 'both', ang=-190, flat=1)); got = []
    def on(vx, vu):
        for f in lands(me, 6, 15):
            if f not in got: got.append(f); f.hit(vx * me.f, .3 if f.y > me.y else -.3, vu, 26, 8 * me.f if vu > 2 else 0); flare(me.c, f.x, f.y, f.high, l, 0 if me.f > 0 else 180, 1.1); halt(me.c, 2)
    if l == 3:
        for j in range(1, 7): yield from me.play(K(W(SWEEP_M, spin=60 * j), 1, 2.5, 'line', cut=True, ang=-190 - 60 * j)); on(2, 2.2)
        me.ang[0] += 360; me.hist = [q[:4] + (q[4] + 360,) + q[5:] for q in me.hist]
    yield from me.play(K(SWEEP_M, 1, 3, 'line', cut=True, ang=-285)); on(2.4 + .2 * l, 1.3 + .3 * l); yield from me.play(K(SWEEP, 2, 6, 'line', cut=True, ang=-385)); on(2.4 + .2 * l, 1.3 + .3 * l); me.ang[0] += 360; me.hist = [q[:4] + (q[4] + 360,) + q[5:] for q in me.hist]
    scar(me.c, me.x + 16 * me.f, me.y + 5, l, 10 + 4 * l, 4); yield from me.play(K(W(SWEEP, twist=58), 3, 2, ang=-34)); me.flat = 0
    if got: leave(me, got[-1], i, -8)
    else: drop(me, i)
    yield from me.play(K(CROUCH, 5, -2, 'both'))
def cast(me, i, last=False):                         # light held: what is left goes after them, one by one, straight along his nose
    l = me.level; yield from tear(me, i); yield from me.play(K(W(SWEEP_W, tilt=-14, rh=(8, -8, 26)), 4, -3, 'both', ang=-12)); yield from me.play(K(THROW, 2, 6, 'line', cut='stab', ang=2)); x, y = me.tip(0, LEN[KINDS[l][i]] * .5); me.held[0] = None; me.hist = []
    Loose(me.c, KINDS[l][i], me.x + x, me.y, max(7, -y), 2 if me.f > 0 else 178, (6.2 + .5 * l) * me.f, .35, i, .07, True); me.c.dust(me.x - 8 * me.f, me.y, 5, me.f); yield from me.play(K(W(THROW, chest=(0, 5, -4)), 3, 1))
    if last: yield from me.play(K(CROUCH, 3, -2, 'both'))
def pounce(me, far=None):                            # heavy tapped: a flat leap along his nose onto the first in it; all steel there comes home. a level leaps further
    c, l = me.c, me.level; far = far or (54, 60, 74)[l - 1]; keys.tap('heavy'); yield from me.play(K(CROUCH, 6, -4, 'both')); c.dust(me.x - 6 * me.f, me.y, 9, me.f); c.burst('turf', me.x - 8 * me.f, me.y, 1, 6, 2.2, 180 if me.f > 0 else 0, 60, lift=1.6, shape='leaf', rest=20, glow=False); me.solid = False; hit = None; me.calm = False; n = round(far / 7.5); p0 = me.p
    for j in range(n):
        k = (j + 1) / n; me.p = p0.mix(BOUND, min(1, (j + 1) / 2)) if k < .75 else BOUND.mix(CLAMP, (k - .7) / .3); me.x += 7.5 * me.f; me.lift = math.sin(k * math.pi) * 9; yield
        hit = next((f for f in sorted(c.foes, key=lambda f: abs(f.x - me.x)) if not f.hidden and 4 < (f.x - me.x) * me.f < 19 + f.w * .4 and abs(f.y - me.y) < 12), None)
        if hit: break
    me.solid = True; yield from me.play(K(CLAMP, 2, 0, 'line', lift=0)); c.dust(me.x + 10 * me.f, me.y, 8, -me.f); X = me.x + 15 * me.f; near_ = [f for f in c.foes if not f.hidden and -13 < (f.x - X) * me.f < 33 and abs(f.y - me.y) < 14]; pins = [(f, q) for f in near_ for q in f.pins if q[5] is not None]; grass = [q for q in getattr(c, 'loose', []) if q.stand and not q.gone and abs(q.x - X) < 30 and q.slot is not None]
    for f in near_: f.hit(.8 * me.f, 0, 0, 30); f.sq = .7
    n = len(pins) + len(grass); halt(c, 2 if near_ else 0); yield from me.play(K(W(CLAMP, squat=6), 3, 1)); j = 0
    for f, q in pins: f.pins.remove(q); Loose(c, q[0], f.x + q[1], me.y, f.lift + q[2] + 4, q[3], slot=q[5], home=10 + 2 * j, wait=j * 2); flare(c, f.x + q[1], f.y, f.high + 2, l, -100 - 25 * j if me.f > 0 else -80 + 25 * j, .9 + .25 * len(pins)); j += 1
    for q in grass: q.gone = True; Loose(c, q.kind, q.x, me.y, 8, q.ang, slot=q.slot, home=10 + 2 * j, wait=j * 2); j += 1
    for f in near_:
        k = len([1 for g, _ in pins if g is f])
        if f.big and k > (1 if l == 3 else 2): f.hit(2 * me.f, 0, 0, 40); f.wreck(2.2, 14, 1.4 * me.f); c.thud(f.x, f.y, 1.4)
        elif f.big: f.hit(6 * me.f, 0, 0, 40); f.lv += .15 * me.f; k and c.burst('steel', f.x, f.y, f.high + 4, 5 * k, 2.6, -90, 160, lift=2.4, shape='shard', rest=30, streak=0, life=28)
        elif k >= 2 or (k and l == 3): f.die(2 * me.f, 1.6 + .3 * k)
        else: f.throw(2.6 * me.f, 2.8 + .3 * k)
    if n: c.jolt = 3 + n
    yield from me.play(K(RIP, 3, -5, 'snap')); yield from me.play(K(W(RIP, tilt=-56, pitch=-34), 4 + n, -2)); yield from me.play(K(W(CROUCH, squat=4), 5, 0, 'into')); c.dust(me.x + 8 * me.f, me.y, 6, -me.f)
def homes(me, h, j=0):                               # from his paw back over the shoulder
    if me.held[h]: i = KINDS[me.level].index(me.held[h]); x, y = me.tip(h, 8); me.held[h] = None; Loose(me.c, KINDS[me.level][i], me.x + x, me.y, -y, me.ang[h], slot=i, home=9, wait=j)
def bothfull(me, a=0, b=1, stages=None, line='let go: both come down at once', quick=False):   # heavy held: rears, shakes, two at once; hunched on his hind legs he cuts across, faster each stage
    c, l = me.c, me.level; stages = stages or l; keys.press('heavy', l); yield from me.play(K(W(REAR, tilt=-24, squat=4), 5, -2, 'both'))
    for j in range(3 - quick): yield from me.play(K(W(REAR, tilt=-30, squat=3, spin=22 * (-1) ** j, roll=12 * (-1) ** j, rh=(5, -4, 31), lh=(5, -3, 30)), 2, 0, 'both')); me.jar = [q + 16 * (-1) ** j for q in me.jar]
    take(me, a, 0); take(me, b, 1); c.jolt = 3; me.hist = []; yield from me.play(K(W(REAR, rh=(13, 2, 26), lh=(13, 4, 26), tilt=-30, squat=4, pitch=-16), 4, 0, 'snap', ang=-130, ang2=-50)); hit = {}
    def on(vx, vu, dy=12, fly=False):
        for h in (0, 1):
            if not me.held[h]: continue
            x = me.x + me.tip(h)[0]; lo, hi = sorted((me.x - 4 * me.f, x))
            for f in c.foes:
                if f.hidden or f.thrown is not None or not (lo - 4 <= f.x <= hi + 6 and abs(f.y - me.y) <= dy and c.t - hit.get(id(f), -99) > 5): continue
                hit[id(f)] = c.t; w = 1 if f.x > me.x else -1; way = 20 if w > 0 else 160
                if f.big: f.hit(vx * w, 0, 0, 22); flare(c, f.x - 3 * w, f.y, f.high + 1, l, way, .85)
                elif fly: f.throw(vx * w, vu); flare(c, f.x - 3 * w, f.y, f.high + 1, l, way, 1); halt(c, 1)
                elif f.hits >= 1 + l: f.die(vx * w, 2)
                else: f.hit(vx * w, 0, vu, 22, 5 * w); flare(c, f.x - 3 * w, f.y, f.high + 1, l, way, .85)
    A0 = P(tilt=-22, twist=-42, rh=(10, -4, 29), lh=(3, 15, 10), jaw=1, pitch=-4, mane=1.8, squat=4, chest=(0, 1, -2)); A1 = P(tilt=-4, twist=38, rh=(3, 17, 10), lh=(10, -3, 28), jaw=1, pitch=4, mane=1.8, squat=4, chest=(0, 2, -3)); FT = [((5, -9, 0), (5, 1, 0)), ((5, -3, 3), (5, -4, 0)), ((5, 2, 0), (5, -8, 0)), ((5, -4, 0), (5, -3, 3))]; m = 0
    for st in range(stages):
        n = (4, 3, 2)[st]
        for r in range(1 if l == 3 or st else 2):
            for A, x, y in ((A1, 40, -140), (A0, -140, 40))[:1 if quick and st < 2 else 2]:
                rf, lf = FT[m % 4]; m += 1; yield from me.play(K(W(A0 if A is A1 else A1, rf=rf, lf=lf), n, 1.2 * n / 2, 'both')); rf, lf = FT[m % 4]; m += 1; yield from me.play(K(W(A, rf=rf, lf=lf), 3, 1.5 if quick else 4, 'line', cut=True, ang=x, ang2=y)); on(1.6, .8); m % 2 or c.dust(me.x, me.y, 4, me.f)
        keys.stage(st + 1)
    keys.let('heavy'); line and keys.say(line)
    if l == 3 and stages == 3:                       # both arms out, one whole turn: whoever stands round him
        yield from me.play(K(W(SWEEP_W, tilt=-6), 5, -3, 'both', ang=-190, ang2=-10, flat=1))
        for j in range(1, 10): yield from me.play(K(W(SWEEP_M, tilt=-2, lh=(15, 4, 11), spin=60 * j % 360), 1, 0 if quick else 2, 'line', cut=True, ang=-190 - 60 * j, ang2=-10 - 60 * j)); on(3.4, 2.4, 17, True)
        me.flat = 0; me.ang = [-30, 10]; me.hist = []
        if quick: yield from me.play(K(W(SWEEP, tilt=-10, squat=4), 4, 2)); homes(me, 0); homes(me, 1, 3); yield from me.play(K(W(REAR, tilt=-34), 5, -3, 'both')); yield from me.play(K(CROUCH, 4, 0, 'both')); return
    yield from me.play(K(W(HEW_W, tilt=-34, rh=(5, -5, 32), lh=(5, -4, 31)), 6, -2, 'both', ang=-150, ang2=-130)); yield from me.play(K(W(HEW_M, lh=(4, 14, 26), rh=(4, 14, 28)), 1, 5, 'line', cut=True, ang=-60, ang2=-50)); yield from me.play(K(W(HEW, lh=(2, 16, 5)), 2, 16 if l == 2 else 7, 'line', cut=True, ang=50, ang2=30))
    x = me.x + 28 * me.f; scar(c, x, me.y + 2, l, 9 + 3 * l, 14); scar(c, x - 3 * me.f, me.y + 3, l, 7 + 2 * l, -18); c.thud(x, me.y, .7 + .2 * l, turf=False); [f.die(2.4 * me.f, 2, 1.2) for f in ahead(c, 34, 12, 12) if not f.big and f.thrown is None]; [f.hit(5 * me.f, 0, 0, 30) for f in ahead(c, 34, 12) if f.big]; halt(c, 2)
    yield from me.play(K(W(HEW, lh=(2, 16, 5), squat=6), 5, 1)); homes(me, 0); homes(me, 1, 3); yield from me.play(K(W(REAR, tilt=-34), 6, -3, 'both')); yield from me.play(K(CROUCH, 6, 0, 'both'))
RAKE_W = P(tilt=-14, twist=-28, rh=(9, -3, 20), lh=(7, 9, 3), chest=(0, -2, 0), rf=(5, -8, 0), lf=(5, -2, 0), jaw=.3)
RAKE = P(tilt=6, twist=30, rh=(1, 17, 8), lh=(8, 4, 3), chest=(0, 3, -1), rf=(5, -9, 0), lf=(5, 1, 0), jaw=1)
def rake(me, tap=True, power=2, kill=False):                     # a bare paw
    if tap: keys.tap('light')
    yield from me.play(K(RAKE_W, 5, -2, 'both')); yield from me.play(K(RAKE, 2, 8, 'line', smear='r'))
    F_ = ahead(me.c, 24); halt(me.c, 1 + kill if F_ else 0)
    for f in F_: f.die(power * me.f, 2, 1.1 + .4 * f.big, 20 if me.f > 0 else 160) if kill else (f.hit(power * me.f, 0, .8, 14), flare(me.c, f.x - 4 * me.f, f.y, f.high, me.level, 20 if me.f > 0 else 160, .9))
    yield from me.play(K(W(RAKE, tilt=12, rh=(-4, 14, 4)), 3, 1, smear='r')); yield from me.play(K(CROUCH, 3, 0, 'both'))
def ram(G, me, n=9):                                 # the big one's own blow: it draws back and throws its head forward
    w = G.way; G.way = None
    for i in range(n): G.lean = -.03 * i * G.f; G.lv = 0; yield
    for i in range(4): G.x += 4 * G.f; G.lean = .3 * G.f; yield
    if me.solid and 0 < (me.x - G.x) * G.f < 34 and abs(me.y - G.y) < 12: G.landed = True
    G.c.dust(G.x + 8 * G.f, G.y, 7, -G.f); G.way = w
def hurled(me, d):                                   # the big one's blow lands: off his feet, back, and down on all fours
    me.flash = 2; flare(me.c, me.x + 10 * me.f, me.y, 16, 1, 180 if me.f > 0 else 0, .9); me.c.jolt = 4; yield from me.play(K(HURT, 3, -d, 'snap', lift=5)); yield from me.play(K(HURT, 2, -3, lift=0)); me.c.dust(me.x - 8 * me.f, me.y, 7, me.f); yield from me.play(K(CROUCH, 3, 0, 'both'))
# ---- b Hedge: the steel stays in, his back is the blow
BACKTO = P(spin=180, tilt=-64, rh=(9, 1, 12), lh=(9, 1, 14), squat=2, rf=(6, 0, 0), lf=(6, -5, 0), jaw=1, pitch=26, mane=2, tail=(6, 0))
CURL = P(squat=6, tilt=38, chest=(0, -5, -5), head=(0, -5, -4), pitch=40, rh=(4, 2, 6), lh=(4, 3, 6), rf=(4, 0, 2), lf=(4, 1, 2), mane=2, tail=(0, 0))
def bite(c, x, y, l, big=1.0):                       # where the steel goes in as he rolls: one torn hole a turn, sods thrown up behind it
    t0 = c.t; sd = random.randrange(99); w = (5, 7, 9)[l - 1] * big; h = (1.8, 2.4, 3)[l - 1]
    def d(sc, t):
        k = (t - t0) / 34
        if k > 1: return
        px = {}
        for a in range(-11, 12):
            for b in range(-4, 5):
                q = math.hypot(a / w, b / h) + (soft(a * 1.4 + sd, b * 1.6, sd) - .5) * 1.1 + max(0, k - .5) * 1.5
                if q < 1: px[a, b] = ('k' if b < 0 else 'w') if q < .55 else 'w' if b <= 0 else 'u' if noise2(a, b, sd) > .4 else 'g'
        for a, b in ((-w * .7, -2), (w * .3, -3), (w * .9, 1)): e = round(a + sd % 3); k < .7 and px.update({(e, round(b)): 'g', (e + 1, round(b)): 'g', (e + 1, round(b) - 1): 'l'})
        sc.flat(Cell(px), x, y)
    c.each.append(d)
def aboard(me, f):                                   # run through: it hangs there. one at level 1, two, three
    if f.big or f.hidden or f in me.load or len(me.load) >= me.level: return False
    f.grip = me; me.load.append(f); f.z = -.3; f.stunned = 20; me.jar = [j + 10 for j in me.jar]; me.c.burst('blood', f.x, f.y, f.high, 8, 2.4, None, 360, lift=1.5, life=18, rest=20); return True
def ridgehit(me, reach=26, power=2.4, vu=.8, take_=1, seen=None, x=None, fly=False):
    n = 0; w = me.f; c = me.c; x = me.x if x is None else x
    for f in sorted(c.foes, key=lambda f: abs(f.x - me.x)):
        if f.hidden or f.grip or not -6 <= (f.x - x) * w <= reach + f.w * .5 or abs(f.y - me.y) > 13 or f.lift > 16 or (seen is not None and f in seen): continue
        if seen is not None: seen.append(f)
        k = 1 + .35 * len(me.load); flare(c, f.x - 5 * w, f.y, f.high + 2, me.level, 0 if w > 0 else 180, .8 + .15 * len(me.load)); n += 1
        if take_ and aboard(me, f): take_ -= 1; continue
        if f.big and f.tint: f.die(2 * w, 2.2, 1.6); c.jolt = 6; c.thud(f.x, f.y, 1.4); continue      # bare of its plates
        if fly and not f.big: f.throw(power * k * w, vu * k); continue
        f.hit(power * k * w, 0, vu * k, 24, 6 * w if vu > 1.5 else 0)
    if n: halt(c, 1 + (len(me.load) > 1))
    return n
def round_(me): me.p = Pose(me.p, spin=(me.p.spin + 180) % 360 - 180)
def turnback(me, n=5): yield from me.play(K(W(CROUCH, spin=me.p.spin + 180 if me.p.spin > 0 else 0), n, 0, 'both')); round_(me)
def backslam(me):                                    # light 1: whips round, the ridge first
    keys.tap('light'); yield from me.play(K(W(CROUCH, spin=-35, twist=-20), 6, -4, 'both')); me.rcut = 5; yield from me.play(K(W(BACKTO, spin=110, tilt=-24), 2, 6, 'line')); yield from me.play(K(BACKTO, 2, 9, 'line')); ridgehit(me); bite(me.c, me.x + 20 * me.f, me.y + 3, me.level, .7); me.c.dust(me.x + 8 * me.f, me.y, 5 + 2 * len(me.load), me.f)
    yield from me.play(K(W(BACKTO, tilt=-70, squat=4), 4, 2)); yield from turnback(me)
def tumble(me, far=30, tap=True, take_=1):           # light 2: over his own back, all steel outward
    if tap: keys.tap('light')
    yield from me.play(K(W(HUNCH, squat=5, chest=(0, -7, 0)), 4, -2, 'both')); me.p = CURL; me.ball = 0; seen = []; n = round(far / 5); me.solid = False
    for j in range(n): me.ball += 51; me.x += 5 * me.f; me.lift = 3 * math.sin((j + 1) / n * math.pi); m = len(me.load); ridgehit(me, 16, 2.2, 1.8, take_ if j else 0, seen, fly=len(me.load) >= me.level); take_ -= len(me.load) - m; j % 4 == 1 and bite(me.c, me.x, me.y + 2, me.level, .8); yield
    me.lift = 0; me.ball = None; me.solid = True; me.c.dust(me.x + 8 * me.f, me.y, 6, -me.f); me.jar = [j + 14 for j in me.jar]; yield from me.play(K(W(LANDED, squat=5), 2, 2, 'snap')); yield from me.play(K(CROUCH, 4, 0, 'both'))
def backfall(me):                                    # light 3: up, and down on them with all he carries
    c = me.c; keys.tap('light'); yield from me.play(K(W(CROUCH, squat=7), 5, -3, 'both')); c.dust(me.x, me.y, 7, me.f); me.rcut = 12; yield from me.play(K(W(RIP, spin=60), 3, 8, 'out', lift=16)); yield from me.play(K(W(BACKTO, tilt=-80), 4, 10, 'line', lift=20)); yield from me.play(K(W(BACKTO, tilt=-96, squat=8), 3, 8, 'into', lift=0)); k = len(me.load)
    x = me.x + 12 * me.f; ridgehit(me, 30, 2.6, 2.4, fly=True); c.thud(x, me.y, .9 + .25 * k); bite(c, x + 12 * me.f, me.y + 1, me.level, 1.2); bite(c, x - 6 * me.f, me.y + 4, me.level, .8); bite(c, x + 28 * me.f, me.y + 4, me.level, .6); c.jolt = 4 + k; yield from me.play(K(W(BACKTO, tilt=-90, squat=9), 6, 1)); yield from turnback(me, 7)
def backrun(me, far=62, take_=1):                             # light held: backward through the row
    keys.press('light'); yield from me.play(K(W(CROUCH, spin=-20), 4, -3, 'both')); yield from me.play(K(W(BACKTO, tilt=-40), 4, 2)); seen = []; n = round(far / 3.6); me.rcut = n; me.solid = False
    for j in range(n):
        q = j * .62; g = RUN[5 - int(q) % 6]; h = RUN[5 - int(q + 1) % 6]; me.p = Pose(**{**g, 'tilt': -34, 'spin': 180, 'jaw': 1, 'mane': 2}).mix(Pose(**{**h, 'tilt': -34, 'spin': 180, 'jaw': 1, 'mane': 2}), q % 1); me.x += 3.6 * me.f; me.calm = False; m = len(me.load); ridgehit(me, 20, 2.6, 2.2, take_, seen, fly=True); take_ -= len(me.load) - m; j % 4 or me.c.dust(me.x - 8 * me.f, me.y, 5, me.f); yield
    keys.let('light'); me.solid = True; me.rcut = 0; yield from me.play(K(W(BACKTO, tilt=-70, squat=5), 4, 5)); yield from turnback(me, 6)
BARE = {'b': 'u', 'y': 'o', 'n': 'w'}
HUNCH = P(squat=2.5, tilt=16, chest=(0, -5, 0), head=(0, -3.5, -6.5), pitch=42, rh=(6, 4, 1.8), lh=(6, 6, 1.8), rf=(6, -5, 0), lf=(6, -3, 0), mane=2)
def shake(me):                                       # heavy tapped: four feet in the turf, and everything flies
    c, l = me.c, me.level; keys.tap('heavy'); yield from me.play(K(W(CROUCH, squat=4, rh=(9, 9, 1.8), lh=(9, 11, 1.8), rf=(8, -9, 0), lf=(8, -7, 0), pitch=20, mane=2), 6, 0, 'both')); B = me.p; n = 6 + l; L = list(me.load)
    for j in range(n):
        w = (-1) ** j; a = 14 + 34 * min(1, j / 3); me.rcut = 3; me.rh = []; yield from me.play(K(W(B, spin=a * w, roll=18 * w, look=-30 * w, tilt=-6 * (j % 2), jaw=1), 2, 0, 'line')); me.jar = [q + 22 * w for q in me.jar]; c.dust(me.x + 12 * w, me.y, 5, w)
        c.burst('meat' if l == 1 else 'blood', me.x, me.y, 24, 3, 2.8, 0 if w > 0 else 180, 60, lift=1.6, life=16, rest=16)
        if j >= 2 and me.load: f = me.load.pop(0); f.grip = None; f.z = 0; v = me.f if len(L) == 1 else w; f.x = me.x + 12 * v; f.lift = 16; f.throw(3.3 * v, 1.8); c.jolt = 3; flare(c, f.x, f.y, 24, l, 0 if v > 0 else 180, .9)
        if j == 3:
            for f in near(c, me.x, me.y, 32, 13):
                if f.grip or f.thrown is not None: continue
                v = 1 if f.x > me.x else -1; flare(c, f.x, f.y, f.high, l, 0 if v > 0 else 180, .8); f.throw(2.8 * v, 2.2) if l > 1 and not f.big else f.hit(3 * v, 0, 1.2, 24)
        if l == 3 and j in (3, 4, 5, 6): [Loose(c, 'bolt', me.x + 10 * q, me.y + e, 20, 0 if q > 0 else 180, 5.4 * q, 1.2 + .5 * (j % 2), None, .22, True) for q, e in ((w, -3), (w, 4))]
    c.jolt = 4; yield from me.play(K(W(B, squat=6), 5)); yield from me.play(K(CROUCH, 4, 0, 'both'))
def hedge(me, stages=None, line='let go: he rolls, and what he meets flies', far=None, again=0):       # heavy held: hunched over his own paws, the steel climbs out of his back a hand more each stage; let go, he rolls
    c, l = me.c, me.level; stages = stages or l; keys.press('heavy', l); yield from me.play(K(HUNCH, 6, -2, 'both'))
    for st in range(stages):
        n = (15 if stages > 1 else 34, 12, 12)[st]
        for j in range(n):
            if j == 4: keys.stage(st + 1); c.dust(me.x, me.y, 8, 1); c.dust(me.x, me.y, 8, -1); c.jolt = 2 + st; c.burst('blood' if l > 1 else 'splinter', me.x, me.y, 22, 4 + 2 * st, 1.8, -90, 200, lift=1.6, life=16, rest=14); [bite(c, me.x + q * (14 + 2 * st), me.y + 1, l, .5) for q in (-1, 1)] if st else None
            me.bristle = st + max(0, min(1.25, (j - 2) / 3)) - (.25 if j > 6 else 0); me.p = W(HUNCH, squat=3 + 1.6 * math.exp(-((j - 3) / 1.6) ** 2), roll=5 * math.sin(j * 2.2) * (3 < j < 9)); me.calm = False; me.tremble = 0
            for f in near(c, me.x, me.y, 23 + 4 * st, 13):
                if f.grip or f.stunned > 0 or f.thrown is not None: continue
                w = 1 if f.x > me.x else -1
                if f.big and st and not f.tint: f.hit(5 * w, 0, 0, 30); f.tint = BARE; c.jolt = 4; flare(c, f.x - 9 * w, f.y, f.high, l, 0 if w > 0 else 180, 1.4); c.burst('steel', f.x, f.y, 16, 9, 2.6, -90, 200, lift=2.4, shape='shard', rest=18, streak=0, life=26)     # its plates break on the points
                elif f.hits and not f.big: f.die(2.2 * w, 1.7, .9)
                else: f.hit((2.4 + .5 * st) * w, 0, .8, 14); flare(c, f.x - 7 * w, f.y, f.high, l, 0 if w > 0 else 180, .75)
            yield
    keys.let('heavy'); line and keys.say(line); far = far or 40 + 14 * stages; seen = []; me.solid = False; yield from me.play(K(W(HUNCH, squat=5, chest=(0, -7, 0)), 3, -5, 'both')); me.bristle = 0; me.ball = -20; me.p = CURL; me.grow = stages - .4
    way = [(1, j, round(far / 6)) for j in range(round(far / 6))] + [(-1, j, round(again / 6)) for j in range(round(again / 6))]
    for side, j, n in way:
        if side < 0 and j == 0: me.dir = 'left' if me.f > 0 else 'right'; me.ball = 0; seen = []; me.lift = 0; c.thud(me.x, me.y, .9); bite(c, me.x, me.y + 2, l, 1.2); c.jolt = 4
        me.ball += 47; me.x += 6 * me.f; me.lift = abs(math.sin(j / n * math.pi * 2)) * 6; ridgehit(me, 20, 3.8, 2.2, 0, seen, fly=True); j % 4 == 2 and bite(c, me.x - 4 * me.f, me.y + 1 + j % 3, l); c.burst('dirt', me.x - 8 * me.f, me.y, 1, 2, 1.8, 180 if me.f > 0 else 0, 40, lift=1.2, shape='chip', rest=4, glow=False) if j % 3 == 0 else None
        yield
    me.lift = 0; me.ball = None; me.grow = 1; me.solid = True; c.thud(me.x + 8 * me.f, me.y, .8); bite(c, me.x + 6 * me.f, me.y + 3, l, .8); me.jar = [16, -16, 16]; yield from me.play(K(W(RIP, tilt=-40), 4, 4, 'snap')); yield from me.play(K(W(RIP, tilt=-44), 5, 1)); yield from me.play(K(CROUCH, 6, 0, 'both'))
# ---- c Nailed: one shaft, driven through whoever stands in its line
class Shaft:
    def __init__(s, me, i, x, up, foes): s.me, s.i, s.x, s.up, s.ang, s.foes, s.kind, s.f, s.y = me, i, x, up, 0, foes, KINDS[me.level][i], me.f, me.y; s.shiver = 0; s.down = False; s.low = 0
    def spot(s, off): a = math.radians(s.ang); return s.x - s.f * math.cos(a) * off, s.up + math.sin(a) * off
    def butt(s): return s.spot(LEN[s.kind] - 2)
    def step(s):
        s.shiver *= .75
        for f, off in s.foes: x, u = s.spot(off); f.x, f.y, f.lift, f.stunned = x, s.y + .3, max(0, u - f.high), max(6, f.stunned)
        if not s.down and s.foes and s.ang == 0 and s.me.c.t % 9 == 0: x, u = s.spot(1); drop_(s.me.c, x, s.y + 1, u) if s.me.level > 1 else None
    def draw(s, sc):
        L = LEN[s.kind]; a = s.ang + s.shiver * math.sin(s.me.c.t * 2); a = a if s.f > 0 else 180 - a; T = steel(s.kind, a, L - 1, 1, -9, L - s.low); sc.put(Cell(cols(T), True), s.x, s.y, lift=s.up, shadow=False, z=-.4)
        if s.foes and s.ang < 9: near_ = {q: c for q, (c, u) in T.items() if u < L - 1 - max(o for _, o in s.foes) - 4}; sc.put(Cell(near_, True), s.x, s.y, lift=s.up, shadow=False, z=1)
SPEAR = {1: 0, 2: 0, 3: 2}
def spear(me):                                       # light 1: into the first
    c, l, i = me.c, me.level, SPEAR[me.level]; keys.tap('light'); yield from tear(me, i); yield from me.play(K(STAB_W, 4, -4, 'both', ang=4)); yield from me.play(K(STAB, 2, 11 + l, 'line', cut='stab', ang=0)); F_ = sorted([f for f in lands(me) if not f.big], key=lambda f: abs(f.x - me.x))[:1]
    if not F_: yield from me.play(K(W(STAB, chest=(0, 5, -3)), 3, 2)); drop(me, i); return
    f = F_[0]; f.hit(0, 0, 0, 30); f.grip = me; me.held[0] = None; me.hist = []; me.shaft = Shaft(me, i, f.x + 7 * me.f, f.high + 2, [(f, 7)]); me.shaft.shiver = 5; flare(c, f.x - 4 * me.f, f.y, f.high + 1, l, 0 if me.f > 0 else 180); halt(c, 1); c.dust(me.x - 9 * me.f, me.y, 6, me.f); yield from me.play(K(W(STAB, chest=(0, 5, -3)), 4, 0)); yield from me.play(K(CROUCH, 4, -3, 'both'))
APART = 14                                           # so many px from one to the next on a shaft
def drive(me, d, push=.25, quiet=False):             # the shaft goes d px on: out at the back, into the next
    s = me.shaft; c = me.c; w = s.f; s.x += d * w; s.foes = [(f, o + d * (1 - push)) for f, o in s.foes]; cap = (2, 2, 3)[me.level - 1]; s.shiver = 6
    for f, o in s.foes:
        f.hit(0, 0, 0, 24, scrap=False)
        if quiet: f.flash = 0
    x, u = s.spot(0); c.burst('blood' if me.level < 3 else 'ember', x - 4 * w, s.y, u, 9, 3, 0 if w > 0 else 180, 50, lift=1.2, life=16, rest=18)
    for g in sorted(c.foes, key=lambda g: abs(g.x - me.x)):
        if g.big or g.hidden or g.grip or abs(g.y - s.y) > 12 or len(s.foes) >= cap or not -14 < (g.x - s.x) * w < 10: continue
        g.grip = me; g.hit(0, 0, 0, 30); s.foes.append((g, max(3, (s.x - g.x) * w))); flare(c, g.x - 5 * w, g.y, g.high + 1, me.level, 0 if w > 0 else 180, .9)
    n = len(s.foes); L = LEN[s.kind] - 7; o_ = [o for _, o in s.foes]
    for i in range(n - 1, -1, -1): o_[i] = max(o_[i], 4 if i == n - 1 else o_[i + 1] + APART)
    for i in range(n): o_[i] = min(o_[i], L - APART * i)
    s.foes = [(f, o) for (f, _), o in zip(s.foes, o_)]
PALM_W = P(tilt=-22, twist=-46, rh=(8, -8, 24), lh=(8, 9, 4), chest=(0, -4, 0), jaw=.4, rf=(6, -9, 0), lf=(6, -1, 0), squat=2)
PALM = P(tilt=18, twist=46, rh=(4, 18, 12), lh=(9, -4, 6), chest=(0, 4, -3), squat=3, jaw=1, rf=(5, -14, 0), lf=(5, 3, 0), tail=(8, 0))
def hammer(me, both=False, tap=True, quick=False, quiet=False):   # light 2, 3: the flat of the paw, then both, on the end of the shaft
    s = me.shaft; w = me.f; tap and keys.tap('light')
    if not s: return
    A, B = (W(RIP, rh=(6, -4, 34), lh=(6, -4, 33)), W(PALM, lh=(4, 18, 12), twist=0, tilt=26)) if both else (PALM_W, PALM); n = 2 if quick else 8 if both else 6; go = s.butt()[0] - 21 * w - me.x; yield from me.play(K(A, n, go * w - (0 if quick else 3), 'both')); yield from me.play(K(B, 1 if quick else 2, 3 if quick else 6, 'line', smear='' if quick else 'rl' if both else 'r')); d = 4 if quick else 13 if both else 10; x, u = s.butt()
    flare(me.c, x, me.y, u, me.level, 180 if w > 0 else 0, .5 if quick else .75 + .3 * both); drive(me, d, quiet=quiet); halt(me.c, 0 if quick else 1 + both); me.c.dust(me.x - 8 * w, me.y, 4, w); yield from me.play(K(W(B, chest=(0, 6, -3)), 2 if quick else 4, 2 if quick else 5))
    if not quick: yield from me.play(K(CROUCH, 4, -3, 'both'))
def rattle(me, n=6):                                 # light held: a row of short blows, the last goes clean through. he bounds after his spear; at level 3 the rope brings the harpoon back
    keys.press('light')
    for j in range(n): yield from hammer(me, False, False, True, quiet=0 < j < n - 1)
    keys.let('light')
    if not me.shaft: yield from me.play(K(CROUCH, 4, -3, 'both')); return
    s, c, w, l = me.shaft, me.c, me.f, me.level; keys.say('clean through: the rope brings it back' if l == 3 else 'clean through: he bounds after it'); yield from me.play(K(W(RIP, rh=(6, -4, 34), lh=(6, -4, 33), tilt=-36), 6, -4, 'both')); yield from me.play(K(W(PALM, lh=(4, 18, 12), twist=0, tilt=26), 2, 8, 'line', smear='rl')); x, u = s.butt(); flare(c, x, me.y, u, l, 180 if w > 0 else 0, 1.1); halt(c, 2); c.jolt = 2 + l; me.shaft = None; L = list(s.foes)
    q = Loose(c, s.kind, s.x + s.f * 4 - w * LEN[s.kind] / 2, me.y, s.up, 0 if w > 0 else 180, (3.4, 3.4, 6.5)[l - 1] * w, .5, slot=s.i, grav=(.3, .3, .07)[l - 1]); q.rope = l == 3
    for f, _ in L: f.grip = None; f.vx = 0
    for m, (f, _) in enumerate(L): f.die(1.2 * w, 1.6, 1); yield from me.play(K(W(PALM, chest=(0, 6, -3)), 2, 1))
    if l < 3:
        yield from me.play(K(CROUCH, 3)); yield from me.play(K(BOUND, 3, 12, 'line', lift=7)); yield from me.play(K(BOUND, 3, max(0, abs(q.x - me.x) - 22), 'line', lift=5)); yield from me.play(K(CLAMP, 2, 5, lift=0)); c.dust(me.x + 8 * w, me.y, 8, -w); yield from me.play(K(W(CLAMP, squat=6), 3)); q.home, q.o, q.t, q.stand = 10, (q.x, q.y - q.up), 0, False; q.old = []; flare(c, q.x, q.y, 6, l, -90, .8); yield from me.play(K(RIP, 3, -4, 'snap')); yield from me.play(K(W(RIP, tilt=-44), 5, 0)); yield from me.play(K(CROUCH, 5, 0, 'both')); return
    yield from me.play(K(CLAMP, 4, -1, 'both')); q.home, q.o, q.t, q.stand, q.wait = 11, (q.x, q.y - q.up), 0, False, 1; q.old = []; yield from me.play(K(RIP, 3, -6, 'snap')); yield from me.play(K(W(RIP, tilt=-40), 6, 0)); yield from me.play(K(CROUCH, 5, 0, 'both'))
def nail(me):                                        # heavy tapped: up on end and down into the ground, with all that is on it
    s, c, l = me.shaft, me.c, me.level; keys.tap('heavy'); w = me.f; n = len(s.foes); go = (s.butt()[0] - 14 * w - me.x) * w; yield from me.play(K(CLAMP, 5, go, 'both')); a = [o for _, o in s.foes]
    for j in range(6): e = EASE['both']((j + 1) / 6); s.ang = 66 * e; s.up = 9 + 16 * e; me.p = CLAMP.mix(W(RIP, rh=(4, 14, 34), lh=(4, 14, 33), tilt=-30), e); s.foes = [(f, lerp(o, 7 + 10 * (len(s.foes) - 1 - m), e)) for m, ((f, _), o) in enumerate(zip(s.foes, a))]; yield
    u0 = s.up
    for j in range(2): s.up = lerp(u0, 0, (j + 1) / 2); me.p = me.p.mix(W(HEW, lh=(3, 17, 8), rh=(3, 17, 9)), .6); yield
    s.down = True; s.low = 5; s.up = 0; s.shiver = 9; X = s.x; c.thud(X, me.y, .7 + .25 * l, turf=False); scar(c, X, me.y + 2, l, 9 + 4 * l, 6, 60); scar(c, X, me.y + 2, l, 7 + 3 * l, -20, 60); flare(c, X, me.y, 8, l, -90, 1.1); halt(c, 2); c.jolt = 4 + l
    for f, _ in s.foes: f.hit(0, 0, 0, 60, scrap=False)
    for f in near(c, X, me.y, 26 + 4 * l, 14): f.grip or f.hit(2.5 if f.x > X else -2.5, 0, 1.6 + .3 * l, 20)
    me.p = W(HEW, lh=(3, 17, 8), rh=(3, 17, 9)); yield from me.play(K(W(me.p, squat=6), 5, 0)); yield from me.play(K(CROUCH, 4, -4, 'both'))
def unnail(me):                                      # both paws on the shaft, one jerk: out it comes, who hung on it falls apart, and it is back over his shoulder
    s = me.shaft; c = me.c; w = s.f; yield from me.play(K(CLAMP, 5, (s.butt()[0] - 14 * w - me.x) * w, 'both')); s.shiver = 8; yield from me.play(K(W(CLAMP, squat=6), 3)); yield from me.play(K(W(RIP, tilt=-30), 1, -2, 'line')); x, u = s.spot(LEN[s.kind] / 2); me.shaft = None; Loose(c, s.kind, x, me.y, u + 4, s.ang if s.f > 0 else 180 - s.ang, slot=s.i, home=11)
    for m, (f, _) in enumerate(s.foes): f.grip = None; f.die((1.6 - .4 * (m % 2)) * w, 1.7, .9, -90)
    c.jolt = 4; halt(c, 1); yield from me.play(K(RIP, 3, -4, 'snap')); yield from me.play(K(W(RIP, tilt=-44), 4, 0)); yield from me.play(K(CROUCH, 5, 0, 'both'))
def tearout(me, stages=None, line='let go: torn out sideways, they fly'):       # heavy held: he lifts them all on it, swings back further each stage, and tears it out through them
    s, c, l = me.shaft, me.c, me.level; stages = stages or l; w = me.f; keys.press('heavy', l); go = (s.butt()[0] - 15 * w - me.x) * w; yield from me.play(K(CLAMP, 6, go, 'both')); me.shaft = None; me.held[0] = s.kind; me.ang[0] = s.ang; c.jolt = 3 if s.down else 0; me.flat = 0; me.spit = [(f, o) for f, o in s.foes]; L = [f for f, _ in s.foes]
    UP = P(tilt=-30, rh=(5, 13, 22), lh=(4, 10, 20), jaw=1, pitch=-14, squat=3, mane=1.8, rf=(6, -9, 0), lf=(6, 1, 0))
    for st, (p, a, n) in enumerate(((UP, -48, 9), (W(HEW_W, lh=(4, -2, 34)), -118, 8), (W(SWEEP_W, tilt=-10), -190, 7))[:stages]): yield from me.play(K(p, n, -1.5, 'both', ang=a, flat=1 if st == 2 else 0)); keys.stage(st + 1); c.jolt = 2; c.dust(me.x, me.y, 7, -w); me.tremble = 1; yield from me.play(K(W(p, squat=5), 4, 0)); me.tremble = 0
    keys.let('heavy'); line and keys.say(line)
    if stages < 3: yield from me.play(K(SWEEP_W, 5, -3, 'both', ang=-190, flat=1))
    gone_ = []                                       # each flies its own way: they part, never one heap
    def on():
        for f in lands(me, 8, 15):
            if f.thrown is None and not f.hidden: f.hit(4 * f.f, 0, 0, 20) if f.big else (f.throw((2.8, -2.6, 1.7, -1.6)[len(gone_) % 4] * w if stages == 3 else 3 * w, (2.4, 3.2, 2, 2.8)[len(gone_) % 4]), setattr(f, 'vy', (0, -1.3, 1, -.6)[len(gone_) % 4]), gone_.append(f)); flare(c, f.x, f.y, f.high, l, 0 if w > 0 else 180, .55)
    if stages == 3:
        for j in range(1, 13): yield from me.play(K(W(SWEEP_M, spin=60 * j % 360), 1, 1, 'line', cut=True, ang=-190 - 60 * j)); on(); j % 3 or c.dust(me.x, me.y, 5, w)
        me.ang[0] += 720; me.hist = [q[:4] + (q[4] + 720,) + q[5:] for q in me.hist]
    yield from me.play(K(SWEEP_M, 1, 4, 'line', cut=True, ang=-285)); on()
    for j, a in enumerate((-335, -385)):
        yield from me.play(K(SWEEP_M.mix(SWEEP, .5 + j / 2), 1, 4, 'line', cut=True, ang=a)); on()
        for m, (f, _) in enumerate(me.spit[:1 if j == 0 else 9]): f.grip = None; f.lift = max(4, f.lift); f.throw((2.6 + stages * .25 + .45 * m) * w, 1.8 + .4 * stages, 13); m or flare(c, f.x, f.y, f.lift + 9, l, 0 if w > 0 else 180, .9)
        me.spit = me.spit[1:] if j == 0 else []
    me.ang[0] += 360; me.hist = [q[:4] + (q[4] + 360,) + q[5:] for q in me.hist]; scar(c, me.x + 18 * w, me.y + 5, l, 8 + 4 * l, 4); halt(c, 2); c.jolt = 4; yield from me.play(K(W(SWEEP, twist=60, squat=5), 6, 3, ang=-38)); me.flat = 0; homes(me, 0); yield from me.play(K(W(REAR, tilt=-34), 5, -3, 'both')); yield from me.play(K(CROUCH, 6, 0, 'both'))
def arms(l):
    c = Stage(176, 100); me = Steel(c, 60, 72, l)
    def s():
        yield from me.stand(20); yield from me.go(26); yield from me.stand(3); yield from me.go(34, run=True); yield from me.stand(3)
        for d in ('down', 'left', 'up', 'right'): me.dir = d; yield from me.stand(9)
        me.dir = 'left'; yield from me.go(-60, speed=3.4, run=True); me.dir = 'right'; yield from me.stand(16)
    return c.film(s(), n=122)
def film(c, g, most=290):                             # as long as its script runs
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=most); c.sc._close(); return c.sc.frames[:end[0] if end else most]
def place(l, *foes, x=44, y=70): c = Stage(176, 100); me = Steel(c, x, y, l); return c, me, [Mob(c, a, y + b, *r).comes(g, .45 if a > 0 else 1.1) for a, b, g, *r in foes]
def later(c, n, *xs, speed=2.6):
    def g(): come(c, *xs, speed=speed); yield
    c.go(after(n, g()))
def rush(c, gap=13, speed=1.9): [setattr(f, 'gap', gap) or setattr(f, 'speed', speed) for f in c.foes if not f.big]     # they run at him
def back(me, x=44, n=16):                            # home, and still
    if abs(x - me.x) > 5: yield from me.go(x - me.x, speed=2.6 if abs(x - me.x) < 36 else 4.2, run=abs(x - me.x) >= 36)
    me.x = x; me.dir = 'right'; yield from me.settle(5); yield from me.stand(n)
def come(c, *xs, speed=1.8): return [Mob(c, x, c.me.y + dy).comes(g, speed, dy) for x, dy, g in xs]
def meet(me, d=34, most=30):                         # till one is in reach before him; a stride if need be
    for _ in range(most):
        q = [abs(f.x - me.x) for f in me.c.foes if not f.hidden and not f.grip and (f.x - me.x) * me.f > 0 and abs(f.y - me.y) < 13]
        if q and min(q) <= d: break
        if q and min(q) < d + 50 and 20 < me.x < 150: i = me.c.t // 3 % 6; me.p = me.p.mix(Pose(**WALK[i]), .5); me.x += 1.6 * me.f; me.calm = False
        yield
def a_light(l):
    c, me, fs = place(l, (98, 0, 34), (118, 5, 52), x=60)
    def s():
        keys.say('light: out of his back, into them'); yield from me.stand(5); yield from thrust(me); yield from hew(me)
        if l > 1: yield from sweep(me)
        come(c, *((-10, 0, 46), (-30, 4, 63))[:min(l, 2)], speed=1.7); keys.say('heavy: a leap, and he rips it all out again'); yield from pounce(me); me.dir = 'left'; keys.stick(-1, 0); yield from me.settle(2); keys.say('light held: thrown. and the leap fetches it'); keys.press('light')
        for i in range(min(l, 2)): yield from cast(me, i, i == min(l, 2) - 1)
        keys.let('light'); yield from meet(me, 62, 8); yield from pounce(me); keys.stick(); yield from back(me, 60, 12)
    return film(c, s())
def a_heavy(l):
    c, me, fs = place(l, (88, 0, 34), (106, 5, 52), x=50)
    def s():
        keys.say('the lights leave steel in them'); yield from me.stand(6); yield from thrust(me); yield from hew(me); keys.say('heavy: he leaps on it and rips it all out'); later(c, 20, (184, -3, 30), (204, 5, 48), *(((214, 0, 58),) if l == 2 else ((-14, 4, 30),) if l == 3 else ())); yield from pounce(me); me.dir = 'right'; yield from me.settle(2)
        keys.say('heavy held: two at once, he walks and cuts'); yield from bothfull(me, line='let go: a whole turn, then both come down' if l == 3 else 'let go: both come down at once'); yield from back(me, 50, 12)
    return film(c, s())
def a_big(l):
    c, me, (G,) = place(l, (112, 0, 34, True), x=50)
    def s():
        keys.say('the big one: he sticks his steel in it'); yield from me.stand(8); yield from meet(me, 36); yield from thrust(me); yield from meet(me, 36); yield from hew(me); keys.say('each weapon in it makes it slower'); c.go(ram(G, me, 16)); yield from me.go(-16, turn=False, speed=2); yield from wait(4); yield from me.settle(4); yield from meet(me, 36); yield from sweep(me); yield from me.go(-26, turn=False, speed=2.2); yield from me.stand(10)
        keys.say('heavy: all torn out at once, plates and all'); yield from pounce(me, 54); yield from back(me, 50)
    return film(c, s())
def a_fight(l):
    c, me, fs = place(l, (113, 0, 34), (131, 5, 52), x=77)
    def s():
        keys.say('lights: his weapons go into them'); yield from me.stand(3); G = Mob(c, -14, 70, True).comes(32, 1); yield from thrust(me); yield from hew(me); keys.say('heavy: a leap, all of it back'); yield from pounce(me); me.dir = 'left'; keys.stick(-1, 0)
        keys.say('light held: thrown at the big one'); keys.press('light'); yield from cast(me, 0); c.go(after(5, ram(G, me, 6))); yield from cast(me, 1, True); keys.let('light'); yield from hurled(me, 18) if getattr(G, 'landed', 0) else wait(1); later(c, 24, (-14, 4, 28), (-34, -3, 46), (186, -3, 28), speed=2.8); keys.say('hurt, he leaps: it goes to pieces'); yield from pounce(me)
        keys.say('heavy held: both paws full'); yield from bothfull(me, 0, 1, 3, 'let go: whoever stands round him flies', True); keys.stick(); yield from back(me, 77, 10)
    return film(c, s(), 360)
def b_light(l):
    c, me, fs = place(l, (84, 0, 32), (106, 5, 52), *(((128, -3, 72),) if l > 1 else ()), x=50)
    def s():
        keys.say('light: who is run through hangs on him'); yield from me.stand(6); yield from backslam(me); yield from me.play(K(CROUCH, 2)); yield from tumble(me, 25)
        if l > 1: keys.say('heavier, he falls on them harder'); yield from backfall(me)
        come(c, (-10, 0, 30), (-30, 4, 50), *(((-50, -3, 68),) if l > 2 else ()), speed=2.6); me.dir = 'left'; keys.stick(-1, 0); yield from me.settle(4); yield from me.stand(6); keys.say('light held: backward through the whole row'); yield from backrun(me, max(40, me.x - 34)); yield from me.settle(2); keys.say('heavy: he shakes, and all on him fly'); yield from shake(me); keys.stick(); yield from back(me, 50, 14)
    return film(c, s())
def b_heavy(l):
    c, me, fs = place(l, (90, 0, 32), (112, 5, 52), *(((-4, 4, 44),) if l > 1 else ()), x=56)
    def s():
        keys.say('the light hung one on his back' if l == 1 else 'the lights hung them on his back'); yield from me.stand(6); yield from backslam(me)
        if l > 1: yield from tumble(me, 25, take_=l - 1)
        keys.say('heavy: he shakes, and they fly into the rest'); yield from me.settle(3); yield from shake(me); come(c, (172 if l == 1 else 184, 0, 14), (192 if l == 1 else 204, 5, 14), *(((-10, 4, 14), (-30, -2, 14)) if l > 2 else ((224, -3, 14),) if l > 1 else ())); rush(c, 13, 2.7); yield from me.settle(3); keys.say('heavy held: they run into his steel'); yield from hedge(me, None, 'let go: he rolls through them, and back' if l == 3 else 'let go: he rolls, and what he meets flies', 54 if l == 3 else None, 90 if l == 3 else 0)
        yield from back(me, 56, 12)
    return film(c, s())
def b_big(l):
    c, me, (G, f) = place(l, (112, 0, 36, True), (80, 4, 30), x=40)
    def s():
        keys.say('the small one hangs on him: more weight'); yield from me.stand(8); yield from meet(me, 32); yield from backslam(me); keys.say('the big one: under its plates, and he heaves'); yield from meet(me, 34); keys.tap('light'); yield from me.play(K(W(CROUCH, spin=-30), 6, -3, 'both')); me.rcut = 5; yield from me.play(K(W(BACKTO, spin=110, tilt=-30), 2, 6, 'line')); yield from me.play(K(W(BACKTO, tilt=-84, squat=8), 2, max(4, abs(G.x - me.x) - 30), 'line')); ridgehit(me, 40); c.jolt = 4; G.way = None
        yield from me.play(K(W(BACKTO, tilt=-88, squat=9), 6, 2)); yield from me.play(K(W(BACKTO, tilt=-52, squat=-1), 5, 3, 'into')); G.hit(5, 0, 0, 70); G.lv = .25; G.tint = BARE; c.burst('steel', G.x, G.y, 20, 10, 2.8, -90, 200, lift=2.6, shape='shard', rest=20, streak=0, life=30); flare(c, G.x - 8, G.y, 14, l, -60, 1.6); c.thud(G.x, G.y, 1); yield from me.play(K(W(BACKTO, tilt=-46), 6, 0)); yield from turnback(me); yield from me.settle(3); keys.say('bare it stands open for his whole weight'); yield from meet(me, 34, 20); yield from backfall(me); yield from me.settle(4); keys.say('heavy: and the small one flies off'); yield from shake(me); yield from back(me, 40, 14)
    return film(c, s())
def b_fight(l):
    c, me, fs = place(l, (90, 0, 32), (111, 5, 52), (132, -3, 72), x=52)
    def s():
        keys.say('each one on his back makes him heavier'); yield from me.stand(5); yield from backslam(me); yield from tumble(me, 25); G = Mob(c, -6, 70, True).comes(36, 1.6); come(c, (-26, 4, 60), speed=1.5); yield from backfall(me); yield from me.settle(2); me.dir = 'left'; keys.say('heavy: all of them fly'); yield from shake(me); keys.stick(-1, 0); c.go(ram(G, me, 4)); yield from me.settle(11); yield from hurled(me, 6) if getattr(G, 'landed', 0) else wait(1); G.landed = False; come(c, (182, -3, 14), speed=3); keys.say('hurt, he curls up: it breaks its head'); G.gap = 28; c.go(after(28, ram(G, me, 6))); yield from hedge(me, None, 'let go: through all of it', 62); keys.stick(); yield from back(me, 52, 14)
    return film(c, s(), 330)
def c_light(l):
    c, me, fs = place(l, (102, 0, 34), (123, 2, 55), *(((144, -2, 76),) if l > 2 else ()), x=66)
    def s():
        keys.say('light: the spear goes in, each blow deeper'); yield from me.stand(3); yield from spear(me); yield from hammer(me)
        if l > 1: yield from hammer(me, True)
        keys.say('heavy nails them down, he jerks it out'); yield from nail(me); come(c, *((-14, 0, 34), (-35, 2, 55), (-56, -2, 76))[:max(2, l)], speed=3.2); yield from unnail(me); me.dir = 'left'; keys.stick(-1, 0); yield from me.settle(2); yield from meet(me, 35); keys.say('light held: short blows, on and on'); yield from spear(me); yield from rattle(me, 3 + (l > 2))
        keys.stick(); yield from back(me, 66, 10)
    return film(c, s())
def c_heavy(l):
    c, me, fs = place(l, (88, 0, 34), (109, 2, 55), (130, -2, 76) if l > 2 else (-14, 3, 40), x=52)
    def s():
        keys.say(f'{("two", "two", "three")[l - 1]} on one shaft'); yield from me.stand(6); yield from spear(me); yield from hammer(me)
        if l > 2: yield from hammer(me, True)
        keys.say('heavy: nailed down. he has time for the rest'); yield from nail(me)
        if l < 3: me.dir = 'left'; keys.stick(-1, 0); yield from meet(me, 28, 14); yield from rake(me, power=2, kill=True); keys.stick(); me.dir = 'right'; yield from me.settle(3)
        else: yield from me.settle(4)
        come(c, *((186, 0, 50), (206, 3, 68))[:2 if l < 3 else 1], speed=2.2); keys.say('heavy held: he lifts them all on it'); yield from tearout(me); yield from back(me, 52, 20 if l < 3 else 14)
    return film(c, s())
def c_big(l):
    c, me, (G,) = place(l, (104, 0, 34, True), x=52)
    def s():
        keys.say('the big one: he nails one foot down'); yield from me.stand(8); yield from meet(me, 36); keys.tap('light'); yield from tear(me, 0); yield from me.play(K(HEW_W, 6, -2, 'both', ang=-120)); yield from me.play(K(HEW_M, 1, 4, 'line', cut=True, ang=-20)); yield from me.play(K(HEW, 2, 6, 'line', cut=True, ang=62)); G.hit(.5, 0, 0, 26); G.foot = G.x; me.held[0] = None; me.hist = []; G.pin('boar', 66, 0, 2, 7, -7); flare(c, G.x - 7, G.y, 4, l, -90, 1.2); scar(c, G.x - 7, G.y + 2, l, 12); c.thud(G.x - 6, G.y, .8); halt(c, 2); yield from me.play(K(W(HEW, squat=6), 5, 0)); yield from me.play(K(CROUCH, 5, -4, 'both'))
        keys.say('it can not follow: he goes round to its back'); c.go(ram(G, me, 12)); yield from me.go(-18, turn=False, speed=2.4); yield from me.stand(8); yield from me.go(16, 17, speed=2.6); yield from me.go(66, 0, speed=3.4, run=True); yield from me.go(0, -17, speed=2.8); me.dir = 'left'; me.dir = 'left'; G.way = None; keys.stick(-1, 0); yield from me.settle(3); yield from rake(me); yield from rake(me, power=3); G.lv = -.2; keys.say('heavy held: the shaft torn out sideways'); keys.press('heavy', 2); yield from me.play(K(CLAMP, 6, max(0, me.x - G.x - 20), 'both')); keys.stage(1); G.pins = []; me.held[0] = 'boar'; me.ang[0] = 66; yield from me.play(K(W(CLAMP, squat=7), 6)); keys.stage(2); keys.let('heavy'); me.flat = 1; yield from me.play(K(SWEEP_M, 2, 3, 'line', cut=True, ang=20)); yield from me.play(K(HEW_W, 2, -6, 'line', cut=True, ang=-110)); G.foot = None; G.hit(-1, 0, 0, 9); G.wreck(2.4, 14, -1.2); c.thud(G.x, G.y, 1.4); flare(c, G.x, G.y, 12, l, -120, 1.8); me.flat = 0; halt(c, 2); yield from me.play(K(W(HEW_W, tilt=-50), 8, 0)); homes(me, 0); yield from me.play(K(CROUCH, 6, 0, 'both')); keys.stick(); yield from back(me, 52, 14)
    return film(c, s())
def c_fight(l):
    c, me, fs = place(l, (100, 0, 34), (120, 2, 54), (140, -2, 74), x=64)
    def s():
        keys.say('one shaft, blow after blow: three on it'); yield from me.stand(4); yield from spear(me); yield from hammer(me); G = Mob(c, -14, 70, True).comes(42, 1.5); yield from hammer(me, True); keys.say('heavy: nailed to the ground'); yield from nail(me); me.dir = 'left'; keys.stick(-1, 0); G.way = None; c.go(ram(G, me, 5)); yield from me.settle(2)
        keys.say('no shaft for the big one: past it, to its back'); yield from me.dash(G.x - me.x - 27, 8); me.dir = 'right'; keys.stick(1, 0); yield from rake(me, power=1); yield from rake(me, power=3, kill=True)
        come(c, (180, 0, 33), (198, 3, 50), speed=2); yield from me.go(me.shaft.butt()[0] - 17 - me.x, run=True, speed=4.4); keys.stick(); keys.say('heavy held: the shaft with all three on it'); yield from tearout(me, 2, 'let go: they fly into those who come'); yield from back(me, 64, 10)
    return film(c, s(), 340)
SCENES = dict(arms=arms, **{f'{s}_{k}': globals()[f'{s}_{k}'] for s in 'abc' for k in ('light', 'heavy', 'big', 'fight')}); LEVELS = {f'{s}_{k}': (n,) for s in 'abc' for k, n in (('big', 2), ('fight', 3))}
