# colony.py: the Colony, the pale shell's line of beads: each is cast off a light mob he felled and does that mob's one trade. page.txt has the rules
import keys, mob
from scene import *
N = (0, 3, 5, 7); sind, cosd = lambda a: math.sin(math.radians(a)), lambda a: math.cos(math.radians(a))
def clamp(v, a=0, b=1): return max(a, min(b, v))
FIRE = 'Wsorw'
# the small ones, on the line and in the grass, facing right: 1 2 3 light to dark, k a hole, o s flame. shut, then open
SMALL = dict(
    sting=('.222......../11122......./1k1112211111/21122233..../.333........', '..22......./.11222...../.1k1112211111/.21122233..../..333......./.3.3.......'),
    grazer=('.............../.122.........../11112211111111./1k2222222222233/11223333333333./.233...........', '..........1111./.122...11112221/111221112222.../1k1222222....../2k2122222....../.2332..22222.../..33....33332221/..........3333.'),
    crab=('....11111..../..1111111122./.11111222222k1/.1111kkkkkk.22/1111222222222./.12222222223../..333333333...', '....111111.../..11111111122/.1111122k...12/.1111kk.....1./1111k......../.1222k.....2./..22222222222./...3333333.../'),
    collie=('..11........./..122......../.1112211...../1111111111122/111kk11112223/122222222333./.2233333...../..33.........', '..11........./..122......../.1112211...../1111111111122/111kk11112223/1222kkk2.2.../.2222kkkk..../..3322222222./....33333333.'),
    kite=('.....1.....11/....112...../...11k22..../..111k222.../.kkkkkkkkkk./..222k333.../...22k33..../2...233...../.222.3......', '.....11....../....1112...../...111k222.../..1111k2222../.11111k22222./kkkkkkkkkkkkk/.22222k33333./..2222k3333../2..222k33..../.2..2233...../..2...3......'),
    imp=('..1111......./.11..111...../11.....12.oo./1......112oso/...1111122so./..11k1122o.../..1222223..../...23333.....', '..1111....o../.11..111..oo./11.....12.oso/1......112oss/...1111122sso/..11k1122oo../..122kk33..../...23333.....'),
    wolf=('.11.........../.1121........./111111222222../1111kk11111222/11222k1kk1k122/.1222222222223/..23333333333.', '.11......12222/.112..1122222./1111112222k1../1111k221kk1.../1122kkkkk....../1122kkkkk....../.1222kk1kk1.../..222222222k1./...33333322222/......333333..'),
    vulture=('....1111...../...111111..../2..11kkk12.../.2211kWk1221../2.2111k122222./.222111222.322/3.3.2333...32/.........../', '....1111...../...111111..../2..11kkk12221./.2211kWk122222/2.2111k122..32/.222111kk....2/3.3.22223...../......333....'),
    skeleton=('.1........1111/112..111111112/1112112222222./.1k2222222222./2112333333333./222...3333.33./.2............', '.1........1111/112..111111112/1112112222222./.1k2222222222./2112333333333./222...3333.33./.2............'))
def poly(pts, u, v):                                 # inside, even odd
    c = False; j = len(pts) - 1
    for i, (x, y) in enumerate(pts):
        X, Y = pts[j]; j = i
        if (y > v) != (Y > v) and u < (X - x) * (v - y) / (Y - y) + x: c = not c
    return c
def turned(pts, a, o=(-.7, 0)): u, v = cosd(a), sind(a); return tuple((o[0] + (x - o[0]) * u - (y - o[1]) * v, o[1] + (x - o[0]) * v + (y - o[1]) * u) for x, y in pts)
def disc(x, y, r, n=12, q=1): return tuple((x + r * cosd(i * 360 / n), y + r * q * sind(i * 360 / n)) for i in range(n))
def shapes(kind, op):                                # the large ones, R = 1: (outline, darker by, tone or None), the last lies on top; op: jaws, degrees
    if kind == 'sting': return [(((-.2, -.5), (.5, -.42), (1.1, -.2), (3, 0), (1.1, .22), (.5, .4), (-.2, .5)), 0, 0), (((.1, -.3), (.45, -.62), (.8, -.28)), 0, 0), (((.3, .3), (.5, .68), (.95, .22)), 1, 0), (disc(-.7, 0, .82, q=.9), 0, 0), (disc(-1, -.1, .26), 0, 'k')]
    if kind == 'grazer':
        a = ((-.9, -.1), (-.3, -.55), (.6, -.62), (2, -.42), (3, -.02), (1.2, .06), (-.5, .16)); b = tuple((x, -y) for x, y in a); return [(turned(b, op), 1, 0), (turned(((-.1, .1), (2.6, .02), (1.2, .22), (.1, .3)), op), -1, 0), (turned(a, -op), 0, 0), (turned(((.2, -.26), (2.7, -.04), (1.1, .04), (.2, .02)), -op), -1, 0), (disc(-.95, 0, .62), 0, 0), (disc(-1, 0, .27), 0, 'k')]
    if kind == 'crab':
        up = ((-.9, .1), (-.8, -.8), (-.1, -1.3), (.9, -1.35), (1.8, -.85), (2.25, .1), (1.75, -.12), (1.5, -.45), (1.2, -.2), (1, -.5), (.65, -.2), (.4, -.4), (0, .15)); low = ((-.9, 0), (0, .05), (.4, .3), (.65, .08), (1, .42), (1.4, .2), (2, .1), (1.8, .62), (1, 1), (0, 1.05), (-.7, .7)); return [(turned(low, op * .8), 1, 0), (((-.8, -.5), (.2, -.5), (.6, 0), (.2, .5), (-.8, .5)), 0, 'n'), (turned(up, -op), 0, 0), (disc(-1.05, .1, .45), 1, 0)]
    if kind in ('collie', 'wolf'):
        w = kind == 'wolf'; L = 2.1 if w else 2.7; h = 1.0 if w else .72
        up = ((-1.1, .2), (-1.1, -.6 * h), (-.5, -1.05 * h), (.2, -.95 * h), (.7, -.62 * h), (L - .3, -.5 * h), (L, -.2), (L - .1, .1), (.3, .18), (-.2, .4)); low = ((-1, 0), (-.2, .15), (.5, .12), (L - .25, .1), (L - .35, .42), (.6, .62 * h), (-.6, .7 * h))
        fang = [((x, .08), (x + .3, .08), (x + .12, .08 + d)) for x, d in (((L - .55, .62), (L - 1.05, .36), (L - 1.5, .3)) if w else ((L - .55, .34),))]; tooth = [((x, .14), (x + .28, .14), (x + .16, .14 - d)) for x, d in (((L - .75, .5), (L - 1.3, .3)) if w else ((L - .75, .26),))]
        ear = (((-.9, -.7 * h), (-1.25, -1.75), (-.35, -.95 * h)), ((-.35, -.8 * h), (-.4, -1.6), (.15, -.85 * h))) if w else (((-.9, -.5), (-.75, -1.75), (-.15, -.7)),); c = (((-.6, -.2), (1.1, -.2), (.9, .3), (-.4, .4)), 0, 'n')
        return [(e, 1 - i, 0) for i, e in enumerate(ear)] + [(turned(low, op, (-.8, .1)), 1, 0), c] + [(turned(t, op, (-.8, .1)), 0, 'W') for t in tooth] + [(turned(t, -op * .8, (-.8, .1)), 0, 'W') for t in fang] + [(turned(up, -op * .8, (-.8, .1)), 0, 0), (turned(((-.05, -.5 * h), (.55, -.42 * h), (.2, -.22 * h)), -op * .8, (-.8, .1)), 0, 'k')]
    if kind == 'kite':
        s = 1 + op / 90; T, B, L, R_ = (.1, -1.75 * s), (-.2, 1.9), (-1.35 * s, -.15), (1.4 * s, -.2); m = (0, -.2); t = [(-.5, 2.2), (-1.1, 2.1), (-1.5, 2.6), (-2.1, 2.35)]
        return [(((-.3, 1.8), (-.9, 1.9), (-1.4, 2.4), (-2.3, 2.1), (-1.5, 2.6), (-.8, 2.2)), 1, 0), (((-1, 1.7), (-.8, 2.05), (-1.3, 2.5)), -1, 0), (((-1.9, 1.8), (-1.9, 2.3), (-2.4, 2.6)), -1, 0), ((T, L, m), -1, 0), ((T, m, R_), 0, 0), ((L, m, B), 0, 0), ((m, R_, B), 1, 0)]
    if kind == 'imp': return [(((.1, -.5), (0, -1.1), (-.6, -1.6), (-1.4, -1.6), (-2.1, -1), (-2.3, -.1), (-1.8, -.7), (-1.3, -1), (-.8, -.9), (-.6, -.3)), -1, 0), (((-.8, -.5), (0, -.8), (.7, -.6), (1.1, -.1), (.9, .1), (.2, .5), (-.6, .5)), 0, 0), (turned(((-.5, .3), (.3, .3), (1, .15), (.8, .6), (0, .8)), op * .5), 1, 0), (((.1, -.4), (.6, -.25), (.25, -.05)), 0, 'k')]
    if kind == 'vulture':
        ruff = [(((-.6, y), (-1.9 - .3 * (i % 2), y + .15 * (i - 1)), (-.7, y + .45)), i // 2, 0) for i, y in enumerate((-.6, -.2, .2, .55))]; return ruff + [(turned(((.2, .2), (1.2, .3), (1.5, .75), (.4, .7)), op, (0, .2)), 1, 0), (disc(-.1, 0, .92), 0, 0), (((.4, -.65), (1.3, -.6), (2.1, -.1), (2.25, 1.1), (1.8, .5), (1.2, .28), (.4, .3)), 0, 0), (disc(.1, -.15, .4), 0, 'k'), (disc(.15, -.15, .17, 6), 0, 'W')]
    return [(((-1.9, -.18), (-.6, -.18), (-.6, .2), (-1.9, .2)), 0, 0), (disc(-2, -.25, .3), 0, 0), (disc(-2, .28, .3), 1, 0), (((-.7, -.42), (.6, -.55), (1.5, -.75), (2.8, -.95), (2.5, .1), (2.1, .28), (1.9, .55), (1.5, .4), (1.1, .62), (.4, .45), (-.7, .4)), 0, 0), (((-.4, .1), (2.4, .02), (1.9, .55), (1.5, .4), (1.1, .62), (.4, .45), (-.4, .4)), 1, 0)]
def level_(px, l, R, op=0):                          # 1 whole 2 cracked, dark looks out 3 burst open, dark in it and an eye
    body = [q for q, c in px.items() if c in 'Wyb']
    if l == 1 or not body: return px
    x0 = min(x for x, _ in body); y0 = sum(y for _, y in body) / len(body); px = dict(px)
    for (x, y) in body:
        u, v = (x - x0) / R, (y - y0) / R
        if l == 2 and abs(v - .2 * math.sin(u * 9) + .1) < .14 and .7 < u < 2.1: px[x, y] = 'n'
        if l == 3:
            d = math.hypot((u - 1.1) / .75, (v + .1) / .42) + .25 * math.sin(u * 13 + v * 7)
            if d < 1: px[x, y] = 'n'
    if l == 3: a, b = round(x0 + 1.15 * R), round(y0 - .1 * R); r = max(1, round(R / 8)); px.update({(a + i, b + j): 'W' for i in range(r + 1) for j in range(r)})
    return px
@functools.lru_cache(maxsize=4000)
def bead(kind, l, R=0, ang=0, op=0, dim=0):          # px of one of them: R 0 the small one, dim: asleep in the line
    ramp = 'Wyb' if not dim else 'yyb' if dim == 1 else 'ybn'
    if not R:
        rows = SMALL[kind][op > 8].split('/'); w = max(map(len, rows)); px = {(x - 6, y - len(rows) // 2): ramp['123'.index(c)] if c in '123' else c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}
        if l > 1:                                    # what lives in it: feet of the dark one under its shell
            low = {}; [low.__setitem__(x, max(y, low.get(x, -9))) for x, y in px if -5 <= x <= 1]
            for j, x in enumerate((-4, -1, 1) if l == 3 else (-3, 0)):
                if x in low: [px.setdefault((x - (i > 1), low[x] + i), 'n') for i in range(1, 3 + (l == 3))]
        px = ink(px)
    else:
        S = shapes(kind, op); r = math.ceil(R * 3.1) + 1; U, V = cosd(ang), sind(ang); who = {}
        mids = [((min(p[0] * V + p[1] * U for p in s[0]) + max(p[0] * V + p[1] * U for p in s[0])) / 2, max(.3, (max(p[0] * V + p[1] * U for p in s[0]) - min(p[0] * V + p[1] * U for p in s[0])) / 2)) for s in S]; px = {}
        for X in range(-r, r + 1):
            for Y in range(-r, r + 1):
                u, v = (X * U + Y * V) / R, (-X * V + Y * U) / R
                for i in range(len(S) - 1, -1, -1):
                    if poly(S[i][0], u, v):
                        who[X, Y] = i; m, h = mids[i]; sh = ((Y / R - m) / h) + X / R * .18 + S[i][1] * .45; px[X, Y] = S[i][2] or ramp[0 if sh < -.05 else 1 if sh < .62 else 2]; break
        px = level_(px, l, R)
        for (X, Y), i in who.items():                # ink where one part lies on another
            if not S[i][2]:
                if any(who.get(q, i) < i and S[who[q]][2] == 0 for q in ((X + 1, Y), (X, Y + 1), (X - 1, Y), (X, Y - 1))) and kind != 'kite' or kind == 'kite' and i > 2 and any(who.get(q, i) > i for q in ((X + 1, Y), (X, Y + 1))): px[X, Y] = 'k' if kind != 'kite' else 'n'
        px = ink(px)
    return px
class Bead:
    def __init__(s, kind, age=0): s.kind, s.age = kind, age; s.x = s.y = s.up = s.vx = s.vu = s.ang = s.op = s.R = 0; s.free = s.hidden = s.wake = s.back = False; s.f = 1; s.face = None; s.way = []; s.i = random.randrange(99)
class Part:                                          # what a felled one leaves: it falls, lies in the grass, stirs, never goes away
    def __init__(s, kind, x, y, up=0, vx=0, vu=0): s.kind, s.x, s.y, s.up, s.vx, s.vu, s.t = kind, x, y, up, vx, vu, 0
FREE = {1: [(23, 15), (-20, 24), (-31, 15)], 2: [(24, 16), (-19, 26), (-31, 29), (-41, 22), (-44, 9)], 3: [(27, 16), (-20, 25), (-31, 32), (-43, 30), (-50, 20), (-47, 8), (-34, 6)]}
ASIDE = [(13, 9), (15, 30), (26, 35), (37, 29), (41, 17), (34, 6), (22, 3)]
class Colony:
    """beads in order, the first is the next to strike and hangs awake before him; the rest sleep behind the hood; knots of the cord: room for more. parts: what lies in the grass"""
    def __init__(s, c, me, row): s.c, s.me, s.l = c, me, me.level; s.n = N[s.l]; s.beads = [Bead(k, i) for i, k in enumerate(row)]; s.oldest(row); s.parts, s.marks, s.motes = [], [], []; c.shots.append(s); c.co = s; s.stamp = 99; s.closed = False; [s.home(i, b) for i, b in enumerate(s.beads)]
    def oldest(s, row): [setattr(b, 'age', -i) for i, b in enumerate(s.beads)]
    def home(s, i, b): b.x, b.up, b.y = s.slot(i); b.f = s.me.f; b.R = R1[s.l] if i == 0 else 0
    def old(s): q = [b for b in s.beads if b.kind != 'sting']; return min(q, key=lambda b: b.age) if q and len(s.beads) >= s.n else None
    def slot(s, i):
        me, t = s.me, s.c.t; q = FREE[s.l][i] if me.side_ == 'right' else ASIDE[i]; lag = 0 if i == 0 else clamp(i, 1, 5); a = 1.2 if i else .8
        return me.x + (me.f if me.side_ == 'right' else 1) * q[0] - me.vx * lag + math.cos(t * .1 - i * .8) * a, max(5, q[1] + me.lift * .6 + math.sin(t * .12 - i * .9) * a), me.y + (1 if i == 0 else -1) * (me.side_ != 'up' or -1)
    def tick(s):
        c, me, t = s.c, s.me, s.c.t
        for i, b in enumerate(s.beads):
            b.way.append((b.x, b.up, b.y, t)); del b.way[:-7]
            if not b.free:
                x, u, y = s.slot(i); g = .24 - .014 * i; b.vx = clamp((b.vx + (x - b.x) * g) * .6, -9, 9); b.vu = clamp((b.vu + (u - b.up) * g) * .6, -9, 9); b.x += b.vx; b.up = max(3, b.up + b.vu); b.y += clamp((y - b.y) * .4, -4, 4); b.f = me.f; b.face = None
                b.ang += (clamp(-b.vu * 4, -30, 30) - b.ang) * .3; b.op = (12 + 10 * math.sin(t * .28)) if i == 0 else 20 if b.wake else 0; want = R1[s.l] if i == 0 and abs(b.x - x) < 24 else 0; b.R += clamp(want - b.R, -1.5, .8)
        for p in list(s.parts):
            p.t += 1; p.x += p.vx; p.up += p.vu
            if p.up > 0: p.vu -= .5
            elif p.vu < 0: p.up = 0; p.vu = -p.vu * .35 if p.vu < -1.4 else 0; p.vx = 0; c.burst('turf', p.x, p.y, 0, 4, 1, 0, 360, lift=1.1, shape='leaf', rest=12, glow=False)
            if p.up <= 0 and not p.vu:
                p.vx = 0
                if p.t % 26 in (20, 24): p.vu = 1.15
                if p.t > 10 and p.up <= 5 and abs(p.x - me.x) < 10 and abs(p.y - me.y) < 11 and not s.closed: s.take(p)
        old = s.old()
        if old and not old.free and t % 7 == 0: c.bit(old.x, old.y, old.up - 2, random.uniform(-.3, .3), 0, 0, .06, 18, 'Wyb', shape='flake', sway=.2, rest=8, glow=False)
        if t % (15, 11, 8)[s.l - 1] == 0 and me.calm: q = random.choice(s.beads); s.motes.append([q.x, q.y, q.up + 3, 0, random.random() * 6])
        for q in s.motes: q[3] += 1; q[0] += math.sin(q[3] * .22 + q[4]) * (.5 if s.l < 3 else 1.1); q[2] += (-.35, .45, .5 + math.sin(q[3] * .5) * .8)[s.l - 1]
        s.motes = [q for q in s.motes if q[3] < 30 and q[2] > 0]; s.marks = [m for m in s.marks if t - m[4] < m[5]]
    def take(s, p):                                  # it swims up and is the next in line; one too many: the oldest falls out
        s.parts.remove(p); b = Bead(p.kind, s.stamp); s.stamp += 1; b.x, b.y, b.up, b.f = p.x, p.y, 3, s.me.f; b.vu = 7; b.vx = -s.me.f * 4; s.beads.insert(0, b); c = s.c
        c.burst('turf', p.x, p.y, 1, 6, 1.4, 270, 160, lift=1.6, shape='leaf', rest=14, glow=False); c.burst('Wyb', p.x, p.y, 5, 6, 1.4, lift=1.6, life=14, shape='flake', glow=False); s.me.led_ = dict(high=16)
        if len(s.beads) > s.n: o = min((q for q in s.beads if q.kind != 'sting'), key=lambda q: q.age); s.beads.remove(o); c.go(puffed(c, o))
    def draw(s, sc):
        c, me, l, t = s.c, s.me, s.l, s.c.t
        for x, y, w, h, t0, n, kind in s.marks:      # mown short, or pressed: torn at its rim, grows back from its ends
            k = (t - t0) / n; px = {}
            for a in range(-round(w), round(w) + 1):
                for b in range(-round(h), round(h) + 1):
                    d = math.hypot(a / w, b / h) if kind != 'mown' else max(abs(a / w), abs(b / h)); d += (soft(a + x, b * 2, 4) - .5) * .5
                    if d < 1 - max(0, k - .6) * 2.2: px[a, b] = ('W' if (a * 3 + b * 5) % 11 == 0 else 'g' if (a + b * 2) % 4 < 2 else 'l') if kind == 'mown' else 'n' if d < .3 and kind == 'hurt' else 'g'
            sc.flat(Cell(px), x, y)
        for p in s.parts:                            # a nest of pressed grass, pale blades stand round it, it stirs
            st = p.t % 26; px = {}
            if p.up < 6:
                for a in range(-9, 10):
                    for b in range(-3, 4):
                        d = math.hypot(a / 9, b / 3.2) + (soft(a + 7, b + 3, 2) - .5) * .4
                        if d < 1: px[a, b] = 'g' if d < .72 else 'W' if (a * 2 + b + t // 5) % 5 == 0 else 'g'
                sc.flat(Cell(px), p.x, p.y)
            sc.put(Cell(bead(p.kind, l, 0, 0, 20 if st > 17 else 0), True), p.x, p.y + 1, lift=p.up + 4, shadow=False, z=.2)
            if st % 13 == 5: c.bit(p.x + random.uniform(-7, 7), p.y, 6, 0, 0, .35, -.005, 22, 'Wyb', sway=.3, glow=True)
        root = (me.x + me.f * (4 if me.side_ == 'right' else 3), 18 + me.lift); back = (me.x - me.f * 7 if me.side_ == 'right' else me.x + 6, 25 + me.lift); at = back; row = [b for b in s.beads if not b.hidden]
        if row and row[0] is s.beads[0]: s.cord(sc, root, (row[0].x - row[0].f * (row[0].R or 4), row[0].up), row[0].y - 1, .3)
        for b in row[1:] if row and row[0] is s.beads[0] else row:
            if b.free: s.cord(sc, root, (b.x, b.up), min(b.y, me.y) - 1, .1); continue
            s.cord(sc, at, (b.x, b.up), me.y - 3, 0); at = (b.x, b.up)
        for i in range(s.n - len(s.beads)):          # room for more: bare knots at its end, one a bead that is missing
            x, u = at[0] - me.f * (5 if i else 8) - me.vx * .4 * i, at[1] - (1 if i else 3) - i * 2.2 + math.sin(t * .13 - i) * .8; n = max(2, round(math.dist(at, (x, u)))); sc.put(Cell(ink({(round((x - at[0]) * j / n), round((at[1] - u) * j / n)): 'b' for j in range(n)}), True), at[0], me.y - 3, lift=at[1], shadow=False, z=0); at = (x, u)
            sc.put(Cell(ink({(0, 0): 'W', (1, 0): 'y', (0, 1): 'y', (1, 1): 'b'}), True), x, me.y - 2, lift=u, shadow=False, z=.4)
        old = s.old()
        for i, b in reversed(list(enumerate(s.beads))):
            if b.hidden: continue
            first = i == 0; f = b.face or b.f; R = round(b.R * 2) / 2; px = bead(b.kind, l, R if R >= 3 else 0, round(b.ang / 12) * 12, round(b.op / 6) * 6, 0 if first or b.free or b.wake else 1); s.smear(sc, b, px, f)
            if b is old: px = {q: 'n' if v in 'Wyb' and (q[0] * 2 + q[1] * 3) % 7 == 0 and q[1] < 3 else v for q, v in px.items()}
            sc.put(Cell(px if f > 0 else {(-x, y): v for (x, y), v in px.items()}, True), b.x, b.y if first or b.free else me.y - 2, lift=b.up + (b.y - b.y), shadow=False, z=-6 if b.back else 1.2 if b.free else .8)
        for x, y, u, n, sd in s.motes:               # 1 flakes of old skin 2 threads that curl up 3 pale moths, they crumble
            px = {(0, 0): 'W', (1, 0): 'y'} if l == 1 else {(j, round(1.5 * math.sin(j * 1.3 + n * .3 + sd))): 'W' if j < 2 else 'y' for j in range(4)} if l == 2 else ({(-1, -1): 'W', (1, -1): 'W', (0, 0): 'n'} if n // 3 % 2 else {(-1, 0): 'W', (0, 0): 'n', (1, 0): 'W', (-2, -1): 'y', (2, -1): 'y'})
            if n < 24 or n % 2: sc.put(Cell(ink(px) if l == 3 else px, True), x, y, lift=u, shadow=False, z=1)
    def cord(s, sc, a, b, y, z):                     # 1 a sinew 2 two strands wound 3 a spine
        d = math.dist(a, b); n = max(3, round(d * 1.6)); px = {}; t = s.c.t; sag = min(5, max(0, 30 - d) * .16)
        if d < 4: return
        for i in range(n + 1):
            k = i / n; x, v = (b[0] - a[0]) * k, -(b[1] - a[1]) * k + math.sin(k * math.pi) * sag + math.sin(k * 6 - t * .3); X, Y = round(x), round(v)
            if s.l == 1: px[X, Y] = 'W' if i % 5 < 3 else 'y'
            elif s.l == 2: px[X, Y + (i // 4 % 2)] = 'W'; px.setdefault((X, Y + 1 - (i // 4 % 2)), 'b')
            else: px[X, Y] = px[X, Y + 1] = 'n'
        if s.l == 3: 
            for i in range(2, n, 5): k = i / n; X, Y = round((b[0] - a[0]) * k), round(-(b[1] - a[1]) * k + math.sin(k * math.pi) * sag + math.sin(k * 6 - t * .3)); px.update({(X, Y - 1): 'W', (X, Y): 'W', (X, Y + 1): 'y', (X + 1, Y): 'y'})
        sc.put(Cell(ink(px), True), a[0], y, lift=a[1], shadow=False, z=z)
    def smear(s, sc, b, px, f):                      # itself, one to three times over behind it on its way, thinner and darker, torn
        if not b.free or len(b.way) < 3: return
        T = b.way[::-1][1:]; at = (b.x, b.up); got = 0
        for j, (x, u, y, _) in enumerate(T):
            if math.dist((x, u), at) < 7: continue
            got += 1; at = (x, u); tone = ('W', 'y', 'b')[min(2, got - 1)] if s.l < 3 else ('y', 'b', 'n')[min(2, got - 1)]; q = {(a * f, e): tone if v in 'Wso' else 'y' if v == 'y' and got < 2 else 'b' for (a, e), v in px.items() if v != 'k' and soft(a + j * 3, e * 2, got) > .3 + got * .13}; sc.put(Cell(q, True), x, y - 1, lift=u, shadow=False, z=.2)
            if got >= s.l + 1: break
R1 = (0, 4.5, 5, 5.5)
def puffed(c, b):                                    # the oldest: lets go, drops, cracks open on the ground, is dust
    l = c.co.l; px = {q: 'n' if v in 'yb' and (q[0] * 2 + q[1] * 3) % 7 == 0 else v for q, v in bead(b.kind, l, 0, 0, 0, 0).items()}; px = px if b.f > 0 else {(-x, y): v for (x, y), v in px.items()}; at = [b.x, b.up, 1.6]; y = c.me.y + 1; st = [0]
    def d(sc, t):
        if st[0] == 0: sc.put(Cell(px, True), at[0], y, lift=at[1], shadow=True, z=2)
        elif st[0] < 5: g = st[0]; [sc.put(Cell({(a + s_ * g, e + g // 2): v for (a, e), v in px.items() if (a + (e // 2) % 2 > 0) == (s_ > 0)}, True), at[0], y, lift=3, shadow=False, z=2) for s_ in (-1, 1)]
    c.each.append(d); f = c.me.f
    while at[1] > 4: at[0] -= f * .6; at[1] += at[2]; at[2] -= .3; yield
    at[1] = 4; c.co.marks.append((at[0], y, 9, 3, c.t, 40, 'press'))
    for i in range(1, 5): st[0] = i; yield
    st[0] = 9; [c.puff(at[0] + q * 5, y + 1, 5 + (q == 0) * 4, 5 + (q == 0) * 2, 'WWyb', 22 + 4 * q, vx=q * .7, vu=.35) for q in (-1, 0, 1)]; c.burst('Wyb', at[0], y, 5, 12, 1.7, lift=1.9, life=24, shape='flake', sway=.3, rest=10, glow=False); c.each.remove(d) if 0 else None
class F(Foe):
    """a mob of the game in its own frames only: moved, lifted, flashed, tinted, shaken; .burn: flames on it as the game stacks them"""
    burn = 0; near_ = 0; show = None; gap = 25; dying = False; slide = 0
    def __init__(s, c, x, y, kind='crab', dir='left', hp=3, gap=25, speed=.55):
        super().__init__(c, x, y, kind == 'banger', dir, hp); s.kind = kind; K = mob.ON_SHEET if kind in mob.ON_SHEET else mob.PACKED; s.high = 12 if s.big else 7 if kind == 'crab' else K[kind][4 if K is mob.ON_SHEET else 7]; s.gap, s.speed = gap, speed; s.way = s.to
    def to(s): me = s.c.me; g = s.gap + (24 if s.near_ < 0 else 0); return (me.x + (g if s.x > me.x else -g), me.y + (s.y - me.y) * .4 + .5) if abs(abs(s.x - me.x) - g) > 3 or abs(s.y - me.y) > 6 else None
    def cell(s):
        hurt = s.stunned > 0 or s.held_ or s.lift > 0
        if s.kind in ('crab', 'banger'): K = BANG if s.big else CRAB; q = K('hurt')[0 if s.held_ or s.lift > 0 else min(len(K('hurt')) - 1, max(0, len(K('hurt')) - 1 - s.stunned // 5))] if hurt else CRAB('jab')[min(2, (s.near_ - 6) // 4)] if s.near_ > 5 and not s.big else K('walk')[s.steps // 4 % len(K('walk'))]
        else: w = mob.frames(s.kind, 'walk'); q = mob.frames(s.kind, 'hurt')[0] if hurt else mob.frames(s.kind, 'wind')[0] if s.near_ > 5 else w[s.steps // 4 % len(w)]
        q = q.flip() if s.f < 0 else q; px = dict(q.px); s.burn and px.update(flames(s.burn, s.c.t, s.high, s.w)); return Cell(px, q.glow)
    def tick(s):
        super().tick(); s.lean = s.turn = s.spin = 0; s.sq = 1; me = s.c.me
        if s.hidden or s.held_ or s.grip: return
        s.near_ += 1 if s.near_ < 0 or abs(s.x - me.x) < s.gap + 6 and abs(s.y - me.y) < 9 and s.stunned <= 0 else -s.near_
        if s.near_ > 18: s.near_ = -34
        for o in s.c.foes:
            d = s.x - o.x; m = 25 + 5 * (s.big or o.big)
            if o is not s and not o.hidden and o.lift < 6 and s.lift < 6 and abs(d) < m and abs(s.y - o.y) < 9: s.x += (1 if d > 0 or (d == 0 and id(s) > id(o)) else -1) * min(1.2, (m - abs(d)) * .3) * (.3 if s.big else 1)
        d = s.x - me.x
        if abs(d) < 17 and abs(s.y - me.y) < 8 and s.lift < 4: s.x += (1 if d > 0 else -1) * min(2, 17 - abs(d))
    def hurt(s, dmg=1, vx=1.5, up=0, stun=16, r=8, ang=None, vy=0):
        if s.hidden or s.dying: return
        s.near_ = 0; lift = s.lift; s.hit(vx, vy, up, stun, scrap=False); s.lift = max(s.lift, lift); s.hp -= dmg; pop(s.c, s.x + (3 if vx > 0 else -3), s.y + 2, s.high + s.lift, r, ang if ang is not None else 0 if vx >= 0 else 180)
        if s.hp <= 0: s.dying = True; s.c.go(cast(s.c, s))
PALE = {**{q: 'W' for q in 'Wseg'}, **{q: 'y' for q in 'yoil'}, **{q: 'b' for q in 'bnruwp'}}
def cast(c, o):                                      # felled: it goes pale, falls apart as a shell does, its part drops out of it
    for i in range(3): o.shake = True; o.tint = PALE; o.held_ = True; yield
    o.shake = False; o.burn = 0
    if o.big: big = o.cell().recolour(PALE); shatter(c, o, 13, 2.2, PALE, 2.2, 16, 3); c.thud(o.x, o.y, .9); pop(c, o.x, o.y + 2, o.high, 22); return
    shatter(c, o, 6, 1.3, PALE, 1.5, 6, 3); c.puff(o.x, o.y, 6, 6, 'WWyb', 12, vu=.3)
    if o.kind in TRADE: c.co.parts.append(Part(o.kind, o.x, o.y, o.high + o.lift, clamp((c.me.x + (13 if o.x > c.me.x else -13) - o.x) / ((2.4 + math.sqrt(5.8 + o.high + o.lift)) / .5), -1.7, 1.7), 2.4))
def flames(n, t, high, w):                           # one tongue a stack, drawn on it, the third stands over it
    px = {}
    for j in range(n):
        x0 = (0, -w * .45, w * .5)[j]; h = (9, 7, 12)[j] + 2 * math.sin(t * .9 + j * 2); wd = 3.2
        for y in range(round(h) + 1):
            k = y / h; hw = wd * (math.sin(min(1, k * 1.5 + .3) * 2.6)) * (1 - k * .75); mid = x0 + math.sin(t * .7 + y * .55 + j) * 1.6 * k
            for x in range(-4, 5):
                if abs(x) <= hw: px[round(mid + x), -round(high * .55) - y] = 's' if abs(x) < hw * .45 and k < .6 else 'o' if k < .7 else 'r'
    return ink(px)
def pop(c, x, y, up, r=8, ang=0, l=None):            # their hit, thrown along the blow out of the far side of the foe: 1 long bone splinters 2 hot torn tongues 3 plates of glass; from 15 px on to all sides
    l = l or c.co.l; t0 = c.t; sd = random.randrange(99); big = r >= 15; OFF = ((-34, .7), (-9, 1.25), (17, .85), (46, .6)) if not big else tuple((d + 34 * noise2(d, sd), .4 + .95 * noise2(d, 3, sd) ** 1.4) for d in range(-170, 180, (45, 40, 51)[l - 1]) if noise2(d, 9, sd) > .16); L_ = r * ((1.35, 1.25, 1.1)[l - 1] if not big else 1.15); W_ = (1.5, 2.4, 3.1)[l - 1] * (r / 8) ** .7
    def d(sc, t):
        k = t - t0
        if k > (5 if not big else 8): return
        g = (.6, 1, 1.12, 1.2, 1.25, 1.28, 1.3, 1.32, 1.33)[k]; hole = (0, .12, .34, .55, .72, .86, .9, .93, .96)[round(k * (1 if not big else .66))] if not big else (.1, .4, .55, .64, .72, .8, .86, .9, .94)[k]; px = {}; m = math.ceil(L_ * g * 1.3) + 2
        for j, (o, ln) in enumerate(OFF):
            a_ = math.radians(ang + o); ca, sa = math.cos(a_), math.sin(a_); E = L_ * ln * g; q = E * hole
            while q < E:
                u = q / E; v = (q / E - hole) / max(.05, 1 - hole); w = W_ * ((1 - v) if l == 1 else (.35 + math.sin(min(1, v * 1.05) * 3) * .8 + .25 * math.sin(q * .9 + j)) if l == 2 else (v / .6 if v < .6 else (1 - v) / .4)) * (1 - k * .07); z = -w
                while z <= w:
                    X, Y = round(ca * q - sa * z), round((sa * q + ca * z) * (1 if not big else .8)); px[X, Y] = ('W' if k < 2 or u > .7 else 'y' if k < 4 else 'b') if l == 1 else ('W' if k == 0 or v < .45 and k < 4 else 'y' if v < .8 and k < 5 else 'n') if l == 2 else ('W' if k == 0 or z < -w * .1 else 'y' if k < 4 else 'n'); z += .5
                q += .5
        if px: sc.put(Cell(ink(px), True), x + 4 * math.cos(math.radians(ang)) * (not big), y - 5, lift=up - 5, shadow=False, z=0)
    c.each.append(d); c.burst('Wyb', x, y, up, (4 if not big else 9), 2.2, ang, 90 if not big else 360, lift=1.4, life=14, **(dict(shape='shard', streak=0, rest=6) if l != 2 else dict(streak=3))); c.jolt = max(c.jolt, 2)
# ---- the trades: fn(c, b, g, k): the bead b goes out and does it, g: huge, all the others in it, k: how often. What it touches is hit, nothing else
BIG = dict(sting=1.0, grazer=.95, crab=1.0, collie=.95, kite=.8, imp=1.0, wolf=1.0, vulture=.95, skeleton=.85)
def fly(c, b, x, up, n, how='out', y=None, arc=0, ang=None, op=None, hit=None, w=9, h=14, spin=0):
    x0, u0, y0, a0, o0 = b.x, b.up, b.y, b.ang, b.op; done = set(); y = y0 if y is None else y; b.free = True
    for i in range(n):
        t = EASE[how]((i + 1) / n); px = b.x; b.x, b.up, b.y = lerp(x0, x, t), lerp(u0, up, t) + arc * math.sin(math.pi * t), lerp(y0, y, t); b.ang = b.ang + spin if spin else a0 if ang is None else lerp(a0, ang, t); b.op = b.op if op is None else lerp(o0, op, t)
        for o in c.foes if hit else ():
            if o not in done and not o.hidden and not o.dying and min(px, b.x) - w <= o.x <= max(px, b.x) + w and abs(o.y - b.y) <= 12 and abs(o.lift + o.high - b.up) <= h: done.add(o); hit(o)
        yield
def nap(n):
    for _ in range(n): yield
def out(c, reach=70, back=-4): return sorted((o for o in c.foes if not o.hidden and not o.dying and back < (o.x - c.me.x) * c.me.f < reach and abs(o.y - c.me.y) < 14), key=lambda o: abs(o.x - c.me.x))
def sting(c, b, g, k):                               # straight through all that stand in line
    me = c.me; f = me.f
    for i in range(k):
        yield from fly(c, b, me.x + f * 8, 13, 5 if not i else 4, 'both', me.y + 1, ang=0); hit = lambda o: o.hurt(3 if g else 1, 2.4 * f if g else 1.5 * f, r=14 if g else 9); reach = 104 if g else 62; b.vx = 0
        yield from fly(c, b, me.x + f * reach, 9, 5 if g else 3, 'out', hit=hit, w=12 if g else 10); yield from nap(2)
def grazer(c, b, g, k):                              # low over the ground, a row is mown, whatever stands in it
    me = c.me; f = me.f
    for i in range(k):
        go_ = f if i % 2 == 0 else -f; x0 = me.x + f * (18 if go_ == f else (86 if g else 66)); x1 = me.x + f * ((86 if g else 66) if go_ == f else 18); y = me.y + 1 + (5 if i % 2 else 0); b.face = go_; yield from fly(c, b, x0, 5, 4, 'both', y, ang=0, op=32); n = 12; seen = set(); step = 3 if g else 2
        for j in range(n):
            a = b.x; b.x = lerp(x0, x1, EASE['both']((j + 1) / n)); b.op = 34 if j % 4 < 2 else 4; c.co.marks.append((b.x - go_ * 4, y, 5, 6 if g else 3, c.t, 70, 'mown'))
            c.burst('turf', b.x + go_ * 8, y, 2, step, 1.6, 270, 150, lift=2.0, shape='leaf', rest=16, glow=False); c.bit(b.x + go_ * 6, y - 1, 5, -go_ * .5, 0, 1.9, .2, 18, 'Wyb', shape='flake', rest=8)
            for o in c.foes:
                if o not in seen and not o.hidden and not o.dying and min(a, b.x) - 6 <= o.x - go_ * b.R * 1.6 <= max(a, b.x) + 8 and abs(o.y - y) < 14 and o.lift < 9: seen.add(o); o.hurt(3 if g else 1, .9 * go_, 2.0 if g else 0, r=13 if g else 9, ang=-50 if go_ > 0 else -130)
            yield
def crab(c, b, g, k):                                # takes hold of one: it can not go nor strike, it is nipped
    me = c.me; f = me.f; q = out(c); o = q[0] if q else None
    if not o: yield from fly(c, b, me.x + f * 40, 9, 5, op=34); b.op = 0; yield from nap(5); return
    b.back = g
    yield from fly(c, b, o.x - f * (b.R * 2.0 + 3), o.high + 2, 6, 'out', o.y + 1, op=38, ang=0); o.held_ = True; b.op = 2; x = o.x
    for i in range(2 * k):
        last = i == 2 * k - 1; yield from fly(c, b, o.x - f * b.R * 1.15, o.high + 2, 2, op=4); o.shake = True; o.hurt(1, 0, r=8 if not g else 12 + 2 * i, ang=(-60, 40, -100, 80)[i % 4]); o.vx = 0
        if g:
            for e in [e for e in c.foes if e is not o and not e.hidden and abs(e.x - o.x) < 24 and abs(e.y - o.y) < 12]: e.hurt(2, 2 * f)
        yield from nap(3); o.shake = o.dying; b.op = 26 if not last else 4; yield from nap(1 + (not last))
    o.shake = False
    b.back = False
    if not o.dying: o.held_ = False; o.hurt(0, 2.6 * f, r=8)
def collie(c, b, g, k):                              # over the near ones to the farthest, takes it, brings it to his feet
    me = c.me; f = me.f; q = out(c, 112)
    if not q: yield from fly(c, b, me.x + f * 60, 9, 8, arc=16, op=30); b.op = 0; yield from nap(4); return
    o = q[-1]; b.back = g; yield from fly(c, b, o.x - f * b.R * 2.0, o.high + 1, 7, 'both', o.y + 1, arc=22, ang=0, op=36); b.op = 6; o.hurt(1, 0, r=9 if not g else 13); o.held_ = True; got = [o]; end = me.x + f * (30 if len(q) > 1 and not g else 24); yield from nap(2); x0 = b.x; n = 9
    for i in range(n):                               # who stands in its way comes along
        t = EASE['both']((i + 1) / n); b.x = lerp(x0, end, t)
        for e in c.foes:
            if e not in got and not e.hidden and not e.dying and (e.x - b.x) * f > -14 and abs(e.y - b.y) < 13 and (e.x - me.x) * f > 0:
                if g: e.held_ = True; got.append(e); e.hurt(1, 0, r=9)
                else: got.append(e); e.hurt(0, 1.4 * f, 2.4, r=7)
        for j, e in enumerate([e for e in got if e.held_]): e.x = lerp(e.x, b.x + f * (b.R * 2 - 1 + 15 * j), .8); e.dir = 'left' if f > 0 else 'right'
        i % 2 or c.dust(o.x, o.y, 3, f); i % 3 or c.co.marks.append((o.x, o.y, 5, 2, c.t, 34, 'press')); yield
    for i in range(k):
        b.op = 30; yield from nap(2); b.op = 4; [e.hurt(2 if g else 1, 0, r=10 if not g else 14, ang=-70 + 50 * j) for j, e in enumerate([e for e in got if e.held_])]; yield from nap(4)
    b.back = False
    for e in got: e.held_ = e.dying
def heave(o):                                        # the big one's weight: it comes up three px and no more, and its belly is bare
    o.open_ = True
    for i in range(24): o.lift = 3.2 * math.sin(math.pi * min(1, (i + 1) / 24) ** .6); yield
    o.lift = 0; o.open_ = False; o.c.thud(o.x, o.y, .6)
def landing(o, dmg, r=9):
    while o.lift > 0 and not o.hidden: yield
    if not o.hidden: o.hurt(dmg, .6 * (1 if o.vx > 0 else -1), r=r, ang=-90); o.c.dust(o.x, o.y, 6, 1)
def kite(c, b, g, k):                                # opens like a sail: all before it are blown up and away, the fall is the blow
    me = c.me; f = me.f
    for i in range(k):
        yield from fly(c, b, me.x + f * 22, 16 if not g else 22, 5, 'both', me.y + 1, ang=16, op=0); b.op = 0; yield; q = out(c, 60); yield from fly(c, b, me.x + f * (clamp(abs(q[0].x - me.x) - 15, 26, 40) if q else 31), 17 if not g else 23, 2, ang=-14, op=54); gust(c, b.x + f * 6, me.y, b.up, f, 60 if not g else 100, g); r = 40 if not g else 88
        for o in out(c, r + 12):
            if o.big: o.hurt(1, .5 * f, stun=26, r=11, ang=-60); c.go(heave(o)); continue
            o.hurt(0, (2.6 if not g else 3.4) * f, 4.6 if not g else 5.6, stun=40, r=8); c.go(landing(o, 1 if not g else 2, 10 if not g else 14))
        for j in range(7): b.op = 54 - 6 * j; b.ang = -14 + 10 * math.sin(j); yield
def gust(c, x, y, up, f, L, g):                      # wind one sees by what it bends: three torn streaks, curled at the end, grass laid flat
    t0 = c.t; sd = random.randrange(99); rows = [(-8, .8), (0, 1), (7, .7)] if not g else [(-16, .8), (-7, 1), (3, .9), (13, .7)]
    def d(sc, t):
        k = t - t0
        if k > 9: return
        for j, (o, ln) in enumerate(rows):
            a, b = L * ln * EASE['out'](min(1, (k + 1) / 5)), L * ln * max(0, (k - 2) / 8) ** .8; px = {}
            for i in range(round(b), round(a)):
                e = i / (L * ln); w = 1.4 * math.sin(min(1, e * 1.15) * math.pi) + .4; m = math.sin(i * .11 + j + sd) * 2.5 - (max(0, e - .8) * 20) ** 1.2 * .5
                for q in range(-2, 3):
                    if abs(q) <= w and soft(i + sd, j * 9 + q, 1) > .22 + .06 * k: px[f * i, round(m + q)] = 'W' if q < 1 else 'y'
            px and sc.put(Cell(ink(px), True), x, y + 1 + j, lift=up - o, shadow=False, z=3)
    c.each.append(d); [c.burst('turf', x + f * i, y, 1, 3, 2.4, 0 if f > 0 else 180, 50, lift=1.6, shape='leaf', rest=16, glow=False) for i in range(8, L - 10, 14)]
def burning(o):                                      # the game's burn: a stack is a flame on it, each hurts for a while, all go out together
    n = 0
    while o.burn and not o.hidden and n < 46:
        n += 1; yield
        if n % 15 == 0 and not o.dying: o.hp -= .5 * o.burn; o.flash = 2; o.c.burst('ember', o.x, o.y, o.high, 5, 1.2, lift=1.8, life=14); o.hp > 0 or (setattr(o, 'dying', True), o.c.go(cast(o.c, o)))
    o.burn = 0
def imp(c, b, g, k):                                 # spits fire: a stack of burn on all it licks, one more each time
    me = c.me; f = me.f; yield from fly(c, b, me.x + f * 25, 14, 5, 'both', me.y + 1, ang=-14, op=0)
    for i in range(k):
        L = 46 if not g else 92; W = 6 if not g else 13; st = c.t; hit = set(); b.op = 30; n = 9
        def d(sc, t, st=st, n=n, b=b, x=b.x + f * b.R, up=b.up - 1):
            q = t - st; px = {}
            if q > n + 4: return
            a, z = L * EASE['out'](min(1, (q + 1) / 5)), L * max(0, (q - n + 4) / 9)
            for u in range(round(z), round(a) + 1):
                e = u / L; h = W * (e ** .7 * .9 + .16) * (1 - max(0, e - .8) * 3.4); m = math.sin(u * .16 - q * 1.1) * 2 * e
                for v in range(-W - 3, W + 4):
                    j = abs(v - m) / max(.5, h) + (soft(u * 1.3 - q * 7, v * 1.5, 3) - .5) * 1.1 * (e + .2) + max(0, e - .62) * 3.4 * soft(v * 1.6, q * 2, 8)
                    if j < 1: px[f * u, v] = 'W' if j < .35 and e < .5 else 's' if j < .62 else 'o' if j < .86 else 'r'
            px and sc.put(Cell(ink(px), True), x, me.y + 2, lift=up, shadow=False, z=3)
        c.each.append(d); c.lit(b.x + f * L * .5, me.y, L * .7, n)
        for j in range(n):
            b.x += -f * .3
            for o in out(c, 26 + b.R + L * min(1, (j + 1) / 5)):
                if o not in hit: hit.add(o); first = not o.burn; o.burn = min(3, o.burn + (1 if not g else 2)); o.hurt(0, .8 * f, r=7); first and c.go(burning(o))
            yield
        b.op = 0; yield from nap(3)
def wolf(c, b, g, k):                                # round it and out of the dark behind it: thrown to him
    me = c.me; f = me.f; q = out(c, 80); o = q[0] if q else None
    if not o: yield from fly(c, b, me.x + f * 60, 9, 6, arc=20, op=34); b.op = 0; yield from nap(4); return
    for i in range(k):
        s_ = f if i % 2 == 0 or g else -f; far = b.R * 2.4 + 12; b.face = b.f; yield from fly(c, b, o.x + s_ * far, o.high + 2, 6 if not i else 5, 'both', o.y - 2, arc=24 + b.R, op=4); b.face = -s_; yield from fly(c, b, b.x + s_ * 3, o.high + 1, 2, op=40, y=o.y + 1); yield from fly(c, b, o.x + s_ * b.R * .9, o.high, 2, 'into', op=40); b.op = 2
        o.held_ = False; [e.hurt(3 if g and i == k - 1 else 1, -s_ * (3 if not g else 1.6), 1.6, r=10 if not g else 15) for e in c.foes if e is o or g and abs(e.x - o.x) < 26 and abs(e.y - o.y) < 12]; yield from nap(5)
def vulture(c, b, g, k):                             # up, hangs, falls beak first; the great one plucks it up and lets it fall on the next
    me = c.me; f = me.f; q = out(c, 92); o = q[0] if q else None
    if not o: yield from fly(c, b, me.x + f * 40, 60, 6); yield from fly(c, b, me.x + f * 46, 9, 4, 'into', ang=60); return
    for i in range(1 if g else k):
        yield from fly(c, b, o.x - f * 12, 56 if not g else 62, 5, 'out', o.y + 1, ang=-34); yield from fly(c, b, o.x - f * 9, b.up + 3, 2, ang=34); yield from fly(c, b, o.x - f * b.R * .8, o.high + 3 + b.R * .8, 3, 'into', ang=58)
        if not g: o.hurt(1, 0, stun=34, r=10, ang=90); o.vx = 0; yield from nap(3); yield from fly(c, b, b.x - f * 4, b.up + 7, 3); yield from fly(c, b, b.x + f * 4, b.up - 7, 2, 'into'); o.hurt(1, .4 * f, r=10, ang=70); yield from nap(3)
        else:
            up_ = [e for e in q if e.x * f >= o.x * f][:k]; [(e.hurt(1, 0, r=12), setattr(e, 'held_', True), setattr(e, 'grip', b)) for e in up_]; yield from nap(2); nx = [e for e in out(c, 118) if e not in up_]; tx = nx[0].x if nx else o.x + f * 20; dx = o.x - b.x; n = 9
            x0, u0 = b.x, b.up
            for j in range(n): t = EASE['both']((j + 1) / n); b.x, b.up = lerp(x0, tx - dx, t), lerp(u0, 50, t); b.ang = 40; [(setattr(e, 'x', lerp(e.x, b.x + dx + f * 13 * m, .7)), setattr(e, 'lift', max(0, b.up - u0 - 7 * m))) for m, e in enumerate(up_)]; yield
            yield; [(setattr(e, 'grip', None), setattr(e, 'held_', False), setattr(e, 'vu', -2.6), setattr(e, 'stunned', 30)) for e in up_]; b.op = 20; yield from landing_on(c, o); [e.hurt(2, f, r=9) for e in up_[1:]]
def landing_on(c, o):
    while o.lift > 0: yield
    for e in [e for e in c.foes if not e.hidden and abs(e.x - o.x) < 20 and abs(e.y - o.y) < 12]: e.hurt(2, 2.4 * (1 if e.x > o.x else -1) if e is not o else 0, r=14, ang=-60 if e is o else None)
    c.dust(o.x, o.y, 8, 1)
def skeleton(c, b, g, k):                            # thrown, turns, cuts on the way out and on the way back
    me = c.me; f = me.f; L = 62 if not g else 98; yield from fly(c, b, me.x + f * 8, 16, 4, 'both', me.y + 1, ang=-60); n = 16
    for i in range(k):
        done = {}
        for j in range(n):
            t = (j + 1) / n; b.x = me.x + f * (10 + L * math.sin(math.pi * t) ** .8); b.y = me.y + 1 - 7 * math.sin(math.tau * t); b.up = 10 + 2 * math.sin(t * 9); b.ang += 48; half = t > .5
            for o in c.foes:
                if (o, half) not in done and not o.hidden and not o.dying and abs(o.x - b.x) < 9 + b.R and abs(o.y - me.y) < 14: done[o, half] = 1; o.hurt(2 if g else 1, (1.4 if not half else -1.2) * f, r=9 if not g else 13)
            yield
TRADE = dict(grazer=grazer, crab=crab, collie=collie, kite=kite, imp=imp, wolf=wolf, vulture=vulture, skeleton=skeleton); DEED = dict(sting=sting, **TRADE)      # in the game: one switch over the mob, none left out
def body_(c, big=False):                             # he swings back under his hood, then is thrown after what he lets go; the head stays level
    me = c.me; claw = me.level > 1; W = [(20, -7), (26, -9), (24, -8)] if not big else [(8 + 3 * i, -8) for i in range(9)]; S = [(-8, 6), (-34, 14), (-42, 15), (-38, 13), (-28, 10), (-14, 5), (4, 1)]; me.calm = False
    for i, (a, tl) in enumerate(W + S): j = i - len(W); me.led_ = dict(ang=a * (1.25 if big and j >= 0 else 1), tilt=tl, arms=[-a * .6, -a * .4], high=16.5 if j < 0 else 18); me.p = P(near=(2, -14) if j < 0 else (14, -15) if j < 4 else (9, -10), far=None) if claw and j < 5 else P(); yield
    me.p = me.rest; me.calm = True
def last(c, b): co = c.co; b in co.beads and (co.beads.remove(b), co.beads.append(b)); b.free = False; b.vx = b.vu = 0      # it comes home and goes last
def ready(c):                                        # the next one has to hang there first
    b = c.co.beads[0]; n = 9
    while n and (abs(b.x - c.co.slot(0)[0]) > 9 or b.free): n -= 1; yield
def light(c, line=None, k=1, held=False, n=1, wait_=6):    # n go at once (three levels in: the first two)
    co = c.co; yield from ready(c); line and keys.say(line); keys.press('light') if held else keys.tap('light'); c.go(body_(c)); bs = [b for b in co.beads if not b.free][:n]; run = []
    for i, b in enumerate(bs): b.free = True; b.R = 6; b.wake = True; run.append(after(3 + 6 * i, DEED[b.kind](c, b, False, k)))
    yield from both(*[grow(c, b, 6) for b in bs], *run); held and keys.let('light')
    for b in bs: b.wake = False; last(c, b)
    yield from nap(wait_)
def grow(c, b, R, n=3):
    a = b.R
    for i in range(n): b.R = lerp(a, R, (i + 1) / n); yield
def both(*gs):
    gs = list(gs)
    while gs:
        for g in list(gs):
            try: next(g)
            except StopIteration: gs.remove(g)
        if gs: yield
def heavy(c, line=None, wait_=8):                    # all the others go into the first, it is huge; as often as its own kind is among them
    co, me = c.co, c.me; yield from ready(c); line and keys.say(line); keys.tap('heavy'); b = co.beads[0]; rest = [q for q in co.beads[1:] if not q.free]; k = sum(q.kind == b.kind for q in co.beads); top = (7.5 + .75 * co.n) * BIG[b.kind]; b.free = True; c.go(body_(c, True)); co.closed = True
    y = me.y + 1; bx, bu = b.x, b.up; r0 = b.R; T = 7 + len(rest); c.go(fly(c, b, me.x + me.f * 24, 18, T, 'both', y, ang=-10, op=24)); from_ = [(q.x, q.up, q.y) for q in rest]
    for t in range(T):
        for i, q in enumerate(rest):
            u = clamp((t + 1 - i) / 6); q.free = True; e = EASE['into'](u) * .9 + u * .1; q.x, q.up, q.y = lerp(from_[i][0], b.x - me.f * 6, e), lerp(from_[i][1], b.up, e) + 13 * math.sin(math.pi * u), lerp(from_[i][2], y - 1, e); q.wake = True
            if u >= 1 and not q.hidden: q.hidden = True; b.R = lerp(r0, top, (i + 1) / len(rest)); c.burst('Wyb', b.x, y, b.up, 5, 1.8, lift=1.2, life=10, shape='flake', glow=False)
        yield
    b.R = top; yield from nap(2); yield from DEED[b.kind](c, b, True, k); a = b.R
    for i, q in enumerate(rest): q.hidden = q.wake = False; q.x, q.up, q.y = b.x, b.up, b.y; q.free = False; q.vx, q.vu = -me.f * (3 + i), 5 - 2 * (i % 3)
    c.burst('Wyb', b.x, y, b.up, 12, 2, lift=1.5, life=14, shape='flake', glow=False); b.R = 5; last(c, b); co.closed = False; yield from nap(wait_)
def line_up(c, line=None, line2=None, wait_=8, power=3):    # held: they wake one by one; let go: all that woke go in, one after another, on one spot
    co, me = c.co, c.me; f = me.f; line and keys.say(line); n = len(co.beads); keys.press('heavy', n); co.closed = True
    for i, b in enumerate(co.beads):
        for j in range(5 if co.l < 3 else 3): me.led_ = dict(ang=6 + 2.6 * i, tilt=-6, high=18 - .2 * i, arms=[-10, -14]); yield
        b.wake = True; b.vu += 3; keys.stage(i + 1); c.burst('Wyb', b.x, b.y, b.up, 4, 1.2, lift=1, life=10, shape='flake', glow=False)
    for j in range(9): me.led_ = dict(ang=26, tilt=-8, high=16, arms=[-16, -20]); yield
    keys.let('heavy'); line2 and keys.say(line2); q = out(c, 80); o = q[0] if q else None; c.go(body_(c)); spot = o.x if o else me.x + f * 40; o and setattr(o, 'held_', True); bs = list(co.beads); S = [(-1, 2), (1, 10), (-1, 20), (1, -2), (-1, 12), (1, 20), (-1, -3)]; run = []
    def one(i, b):                                   # in, bites, on past it and home: one or two at it at a time, so it stays seen
        end = i == n - 1; s_, u = S[i] if not end else (1, 6); s_ *= f; m = o.high if o else 9; b.free = True; b.face = -s_; c.go(grow(c, b, 6.5, 5) if not end else after(7, grow(c, b, (9, 11, 13)[co.l - 1] * BIG[b.kind], 5)))
        yield from fly(c, b, spot + s_ * (30 if not end else 40), m + u * 1.2, 5 if not end else 9, 'both', me.y + 2, arc=8, op=34, ang=clamp(u * 1.4, -10, 34)); yield from fly(c, b, spot + s_ * (b.R * 1.2 + 4), m + u * .5, 2, 'into', op=4)
        if end: pop(c, spot, me.y, 12, (15, 19, 24)[co.l - 1]); c.jolt = 6
        if o and not o.dying:
            o.shake = not end; o.held_ = not end; o.hurt(.1 if not end else power, .8 * f if end else 0, 2.4 if end else 0, r=9 + i if not end else 10, ang=-90 if end else 180 + b.ang if s_ > 0 else -b.ang, stun=20)
            for e in out(c, 200) if end else (): e is o or abs(e.x - spot) > 16 + 6 * co.l or e.hurt(2, 2.5 * (1 if e.x > spot else -1), 2)
        elif o is None: c.dust(spot, me.y, 3, f)
        if end: yield from nap(5)
        else: yield from fly(c, b, spot - s_ * 16, m + 22 + i % 3 * 5, 3, 'line', op=20)
        b.free = b.wake = False; b.vx, b.vu = -f * 5, 3
    yield from both(*[after(i * (7 if n < 6 else 6), one(i, b)) for i, b in enumerate(bs)])
    co.beads.sort(key=lambda b: -b.age); co.closed = False; yield from nap(wait_)      # after it the line hangs again as he gathered it, the newest first
# ---- scenes
def start(level, row, x=52, y=74, seed=5): c = Stage(seed=seed); me = Alien(c, x, y, 'palec', level); return c, me, Colony(c, me, row)
def whole(c, g, tail=16):                                     # as long as its script runs; he goes home for the loop
    end = []; me = c.me; x0, y0 = me.x, me.y
    def run():
        yield from nap(4); yield from g
        if math.hypot(me.x - x0, me.y - y0) > 3: yield from walk(c, x0 - me.x, y0 - me.y)
        me.dir = 'right'; yield from me.stand(tail); end.append(len(c.sc.frames))
    c.run(run(), n=300); c.sc._close(); return c.sc.frames[:end[0] if end else 300]
def walk(c, dx, dy=0, run=True, v=1.4): keys.stick((dx > 2) - (dx < -2), (dy > 2) - (dy < -2)); yield from c.me.go(dx, dy, speed=v, run=run); keys.stick()
def fetch(c, line=None, run=True, wait_=0):          # he walks over what lies nearest
    t = 0
    while not c.co.parts and t < 30: t += 1; yield
    while c.co.parts and (c.co.parts[0].t < 10 or c.co.parts[0].up > 0): yield
    if c.co.parts: p = min(c.co.parts, key=lambda p: abs(p.x - c.me.x)); line and keys.say(line); yield from walk(c, p.x - c.me.x + 1, clamp(p.y - c.me.y, -8, 8), run)
def till(c, d=46, most=40):
    while most and not out(c, d): most -= 1; yield
NAME = dict(grazer=('Shears: they mow a whole row', 'Two shears in line: they mow twice, wide'), crab=('A claw: it holds and nips', 'Two claws in line: the great claw, twice'), collie=('A hound: it fetches the far one', 'Two hounds in line: it brings them all'),
    kite=('A sail: up and away', 'Two sails in line: all fly, twice'), imp=('A flame: they burn', 'Two flames in line: a great fire, twice'), wolf=('A jaw: it bites from behind', 'Two jaws in line: from behind, twice'), vulture=('A beak: it falls from above', 'Two beaks in line: it plucks them up'), skeleton=('A bone blade: cuts out and back', 'Two blades in line: twice round'))
def gallery(kind):                                   # one is felled, its part taken: next in line, its light, then all in it, its own kind too: twice
    def fn(level):
        c, me, co = start(level, ['sting', kind], 54); F(c, 88, 74, kind, hp=1, gap=30); A, B = ('grazer', 'crab') if kind != 'grazer' else ('crab', 'collie')
        def g():
            F(c, 146, 76, A, hp=3, gap=32, speed=1); F(c, 172, 74, B, hp=3, gap=58, speed=1); keys.say('It falls and leaves its part'); yield from light(c, wait_=0); yield from fetch(c, 'Walk over it: it is next in line'); yield from nap(1)
            yield from light(c, NAME[kind][0], wait_=0); yield from heavy(c, NAME[kind][1], wait_=0)
        return whole(c, g(), 6)
    return fn
SET = {1: ['sting', 'grazer', 'crab'], 2: ['collie', 'crab', 'kite', 'sting', 'grazer'], 3: ['crab', 'sting', 'collie', 'kite', 'wolf', 'imp', 'grazer']}
def arms(level):
    c, me, co = start(level, SET[level], 60, 78)
    def g(): yield from me.stand(22); yield from walk(c, 36, run=False); yield from me.stand(8); yield from walk(c, -36); yield from me.stand(8); me.dir = 'down'; yield from me.stand(16)
    fr = whole(c, g()); keys.LOG.clear(); return fr
def more(c, x, y, kind, hp=2, gap=28, speed=.9, dir='left'): return F(c, x, y, kind, dir, hp, gap, speed)
def a_light(level):                                  # as many presses as bring the line round. 1 one trade a press 2 each sets up the next 3 two at one press
    c, me, co = start(level, SET[level], (54, 60, 64)[level - 1]); a = more(c, (92, 142, 98)[level - 1], 74, 'crab', (2, 9, 3)[level - 1], 32 if level != 2 else 88)
    def one():
        keys.say('Light: the first in line strikes'); yield from nap(8); yield from light(c, wait_=6); keys.say('It comes home and goes last'); yield from nap(4); more(c, 150, 75, 'grazer', 1, 32, 1.4); more(c, 178, 73, 'collie', 1, 58, 1.4); yield from nap(22); yield from light(c, 'Now the shears: they mow the row', wait_=4)
        more(c, 156, 75, 'crab', 4, 34, 1.4); yield from till(c, 48); yield from nap(4); yield from light(c, 'Held: the claw holds on and nips on', 3, True, wait_=16)
    def two():
        yield from nap(4); yield from light(c, 'The hound fetches the far one', wait_=3); yield from light(c, 'The claw holds it', wait_=2); a.hp = 1.5; yield from light(c, 'The sail throws it away', wait_=0)
        more(c, 160, 75, 'grazer', 1, 34, 1.7); more(c, 184, 73, 'crab', 3, 60, 1.7); yield from till(c, 44); yield from light(c, 'The sting: through all in line', wait_=0); more(c, 176, 75, 'kite', 1.5, 34, 1.7); yield from nap(8); yield from light(c, 'Held: the shears mow on and on', 3, True, wait_=4)
    def three():
        yield from nap(4); yield from light(c, 'Two go at one press: held, and stung', n=2, wait_=0); more(c, 156, 74, 'collie', 2, 64, 2.2); yield from till(c, 80); yield from light(c, 'Fetched, and thrown away', n=2, wait_=0)
        more(c, 156, 75, 'crab', 3, 36, 2.2); yield from till(c, 48); yield from light(c, 'Bitten from behind, and burnt', n=2, wait_=0); more(c, 156, 75, 'grazer', 2, 32, 2.2); more(c, 182, 74, 'kite', 2, 58, 2.2); yield from till(c, 48); yield from light(c, 'Held: the shears mow on and on', 2, True, wait_=4)
    return whole(c, (one, two, three)[level - 1]())
def a_heavy(level):                                  # 1 the sting, huge 2 two claws: twice 3 three hounds: the pack brings all; then the whole line on one spot
    row = (['sting', 'grazer', 'crab'], ['crab', 'kite', 'sting', 'crab', 'grazer'], ['collie', 'kite', 'collie', 'sting', 'collie', 'grazer', 'imp'])[level - 1]; c, me, co = start(level, row, (54, 60, 74)[level - 1]); K = (('crab', 'grazer'), ('crab', 'collie'), ('grazer', 'crab', 'kite'))[level - 1]; [more(c, x, y, k, (2, 4, 4)[level - 1], g) for x, y, k, g in zip((94, 122, 150) if level < 3 else (108, 134, 160), (75, 73, 75), K, (36, 62, 88))]
    def g():
        yield from nap(8); yield from heavy(c, ('Heavy: all go into the first', 'Two claws in line: it shuts twice', 'Three hounds in line: they bring all')[level - 1], wait_=10); keys.say(('One great sting, through them all', 'More of a kind: more often', 'One great bite for the whole heap')[level - 1]); yield from nap(2)
        if level == 3: me.dir = 'left'; more(c, -20, 75, 'crab', 9, 30, 1.9, 'right')
        else: more(c, 170, 75, ('collie', 'crab', 'crab')[level - 1], (5, 7, 9)[level - 1], 34, 1.9)
        level == 2 and more(c, 194, 73, 'grazer', 2, 58, 1.9); yield from till(c, 44); yield from line_up(c, 'Heavy held: they wake one by one', 'All that woke, on one spot', wait_=0)
    return whole(c, g())
def a_big(level):                                    # it gives no part, but the right row opens it
    c, me, co = start(level, ['crab', 'kite', 'sting', 'collie', 'grazer'], 60); o = more(c, 106, 75, 'banger', 14, 38, .5)
    def g():
        keys.say('The big one swings'); yield from nap(5); o.near_ = 0; yield from light(c, 'The claw holds it: its blow never comes', 2, wait_=2); yield from light(c, 'The sail heaves it up', wait_=0); keys.say('The sting goes in under it'); b = co.beads[0]; yield from light(c, wait_=0); o.hurt(3, .5, r=14, ang=-90); yield from nap(12)
        yield from line_up(c, 'Now the whole line', 'It gives no part, it only breaks', wait_=16, power=20)
    return whole(c, g())
def a_fight(level):
    c, me, co = start(level, ['sting', 'collie', 'kite', 'grazer', 'crab', 'wolf'], 62, 76, 7); more(c, 100, 76, 'crab', 2, 34); more(c, 146, 74, 'grazer', 1, 60, 1)
    def g():
        yield from nap(3); yield from light(c, 'One place in line is free', n=2, wait_=0); keys.say('His leap takes the part along'); p = max((q.x for q in co.parts), default=100) - me.x; yield from me.dash(clamp(p, 34, 56)); more(c, me.x - 56, 76, 'collie', 2, 34, 1.7, 'right'); more(c, 210, 76, 'banger', 13, 36, 1.5); me.dir = 'left'; keys.stick(-1); yield from till(c, 46); keys.stick()
        yield from light(c, 'One from behind: two trades at it', n=2, wait_=0); yield from fetch(c, 'The line is full: the oldest falls out'); me.dir = 'right'; keys.stick(); yield from till(c, 52, 14); keys.say('A blow taken'); yield from me.struck(); yield from line_up(c, 'Held: all seven wake', 'All seven, on one spot', wait_=0, power=20)
    return whole(c, g(), 10)
def queue(level):                                    # full; two more taken up: each time the oldest is out
    c, me, co = start(level, ['crab', 'sting', 'collie', 'kite', 'grazer'], 62); co.parts += [Part('vulture', 96, 75), Part('skeleton', 126, 75)]
    def g(): keys.say('The line is full, the last is cracked: oldest'); yield from nap(20); yield from walk(c, 35, run=False); keys.say('One more: the oldest falls out, is dust'); yield from nap(24); yield from walk(c, 30, run=False); keys.say('Never more than five, the sting stays'); yield from nap(30)
    return whole(c, g())
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, queue=queue, **{f'bead_{k}': gallery(k) for k in TRADE}); LEVELS = dict(a_big=(2,), a_fight=(3,), queue=(2,), **{f'bead_{k}': (2,) for k in TRADE})
