"""gills: 10 Gills, a pale thing that moves as if under water: feathery gill plumes for ears, one soft sail from nape to tail end, veils for wings that hang and drag; blue runs through plumes, pores and sail
E S the eye and its slit; inner lines are role Z (soft in the light coats), ink only at the outer edge: parts are laid with ink K (the plumes Q, their inner line is the darker Y), body() sorts it at the end"""
from night import *
from cat import calm, lit, leaf, line, spread, art, both, twitch, FAR, far
COAT = 'pink'
TONES = dict(pink=dict(Y='p', Z='i', E='b', S='k', D='e'), white=dict(Y='n', X='p', Z='b', N='y', E='b', S='k'), violet=dict(Y='k', N='k', Z='k', E='i', S='k'), black=dict(Z='k', E='y', S='k'))
def see(q): return dict(zip('123', 'GSF' if q.glow > .4 else 'ESF'))      # blue under a heavy lid, one light px; all of it lights up with him
def behind(o): return {k: {'A': 'B', 'B': 'C', 'C': 'D'}.get(c, c) for k, c in o.items()}      # the far veil
SIDE2 = lambda o: {k: {'A': 'B', 'C': 'D'}.get(c, c) for k, c in o.items()}      # the half of a front view that is turned a little from the light
put = lambda px, *p: lay(px, *p, ink='K')

cut = lambda rows, n, more: '\n'.join(rows.strip('\n').split('\n')[:n]) + more
HEAD = {3: '''
.....AAAAAA......
..AAABBBBBBAAA...
.ABBBBBBBBBBBBAA.
ABBYYYYYBBBBBBBBA
BBBY3121YYCCCCBBB
BBCCY121YCCBBBYCB
BCBBCYYYCCBBBBBBB
CCBBCCCCBBBBBCCCC
.CCCCCYYYYYYYYYY.
.CCBYYBBBBBBBBCC.
..CCCBBBBBBCCCC..
....DDCCCCCDD....''', 2: '''
....AAAAA.....
..AABBBBBAAA..
.ABBBBBBBBBBA.
ABYYYYYBBBBBBA
BBY3121YYCCCBB
BCCY121YCCBYCB
CBBCYYYCCBBBBB
CCCCCYYYYYYYYC
.CCBYBBBBBBCC.
...CCCBBBCCC..
....DDCCCD....''', 1: '''
...AAAAA....
.AABBBBBAA..
ABYYYYBBBBA.
BBY312YBBBBB
BCY1121YBBYB
BCCY11YCBBBB
CCCCYYCCBBCC
.CCCYYYYYYY.
..CCCBBBCC..
....DDDDD...'''}
OPEN = {3: cut(HEAD[3], 7, '''
CBCCBYYYYYYYYYYYC
CBCCYkGHHkkkWkWk.
.CCCYkFGHkkkkkk..
.CCCCYkGGHHkkk...
..CCCYYkkkkWkkB..
...CCCBBYYYYBBB..
.....DCCCCCCCD...'''), 2: cut(HEAD[2], 6, '''
BCCBYYYYYYYYYB
.CCYkGHHkkWkW.
.CCYkFGHkkkk..
..CCYkGGHkk...
...CCYYYYYBB..
.....DCCCCD...'''), 1: cut(HEAD[1], 7, '''
.CCBBBYYkkkC
..CCBBYkGGk.
...DCCCCkkC.''')}
FACE = {3: '''
.....AAAAAA
..AAABBBBBB
.ABBBBBBBBB
ABBBBBBBBBB
YYYYYBBBBBB
Y3121YYBBBB
CY1211YCBBB
.CCYYYCCABB
.CBCCCCABBB
..CCCCABBBB
..CCCCBBBYB
...CCBBBBBB
...DCBBCYYY
....CCYYCBB
....DCCCBBB
......DDCCC''', 2: '''
....AAAAA
.AAABBBBB
ABBBBBBBB
YYYYBBBBB
Y312YYBBB
CY121YCBB
.CCYYCCAB
.CCCCCABB
..CCCABYB
...CCBBBB
...DCBCYY
....CYYBB
....DCCBB
.....DDCC''', 1: '''
...AAAAA
.AABBBBB
ABBBBBBB
YYYYBBBB
Y312YBBB
Y1121YBB
.CYYYCCB
..CCCBYB
..CCBBBB
...CCCYY
....DYCC
.....DDD'''}
OPENF = {3: cut(FACE[3], 12, '''
...CCYYYYYY
....CYWkkkk
....CYWkkHH
....CCYkHGG
.....CYkHGF
.....CCYkHG
......CYYkk
......DCBBB
.......DDCC'''), 2: cut(FACE[2], 10, '''
...CCYYYY
....CYWkk
....CYkkH
....CCYHG
.....CYHF
.....CCYH
......DBB'''), 1: cut(FACE[1], 9, '''
...CCYYY
...CCYkk
....CYHG
....CCYG
.....DCB''')}
def talk(q): return 45 <= q.t < (67 if q.lv > 1 else 58)
def head(px, q, x, y): put(px, art((OPEN if talk(q) else HEAD)[q.lv], x, y, see(q), q.blink))
def face(px, q, y): put(px, both((OPENF if talk(q) else FACE)[q.lv], 0, y, q.blink, see(q)))
PAW = '''
..ABB..
.BBBBBB
BNBNBNB'''
PAWF = '''
..BB..
.BBBB.
BNBBNB'''
def leg(px, P, paw, at, b=-.1, tone=lambda o: o): put(px, tone({**lit(P, b), **art(paw, *at)}))
def pol(p, deg, l): r = math.radians(deg); return p[0] + l * math.cos(r), p[1] - l * math.sin(r)
def ray(p, a, l, curl, t, seed, amp, n=22):
    """a soft ray from p at a degrees (180 back, 270 down), bending by curl to its end, a slow wave running out along it"""
    o = [p]
    for i in range(1, n + 1): s = i / n; p = pol(p, a + curl * s + amp * s * wave(t, 2, seed - s * .55), l / n); o.append(p)
    return o
def veil(px, p, rays, t, seed=0., tone=lambda o: o, late=0., notch=.16, amp=9, turn=1, rest=.84):
    """a wing of rays: each ((angle, length, curl) folded, (..) open), the skin between them white at the root, rose at the hem; every ray follows the one before a little later"""
    R = []
    for i, (f, o) in enumerate(rays): k = spread(t, late + .16 * i, .05); a, l, c = mix(f, o, k); R.append(ray(p, a, l, c + turn * 15 * (bump(t, 34, 38, 40, 50) - bump(t, 68, 73, 76, 90)), t, seed + i * .06, amp * turn))
    n = len(R[0]) - 1; o = {}; open_ = clamp(spread(t, .5)); fair = rest + (.58 - rest) * clamp(spread(t, .5))
    for u, v in zip(R, R[1:]):
        for g in range(33):
            f = g / 32; end = 1 - notch * (.25 + .75 * clamp(spread(t) * 3)) * math.sin(math.pi * f) ** .7
            for h in range(n * 3 + 1):
                s = h / (n * 3)
                if s > end: break
                i = min(n - 1, int(s * n)); w = s * n - i; q = mix(mix(u[i], u[i + 1], w), mix(v[i], v[i + 1], w), f); k = s / end; k += .16 * (f - .5) * open_
                o[round(q[0]), round(q[1])] = 'B' if k < fair else 'M' if k < fair + .22 - .45 * (fair - .58) else 'N'
    o.update({p: 'M' if o[p] == 'B' else 'B' for i, u in enumerate(R[1:-1]) if clamp(spread(t)) > .15 or i % 2 for x, y in zip(u[8:], u[9:]) for p in line(x, y, 'B') if p in o and (spread(t) > .15 or o[p] == 'B')})
    put(px, tone(o)); put(px, tone(lit([(*R[0][j], 1.9 - 1.5 * j / n) for j in range(0, n + 1, 3)], -.5)))
    return R
def plume(px, p, a, l, wide, q, at, tone=lambda o: o, seed=0., curl=34):
    """a gill bough: a pale stem, light skin above it, rose below, barbs that stand out over the rim; blue climbs it from the root when the light swells. a and l: at rest, with the wings open"""
    k = clamp(spread(q.t, .4)); a, l, wide, curl = (mix(*v, k) if isinstance(v, tuple) else v for v in (a, l, wide, curl)); a -= 10 * twitch(q.t, at); n = max(3, round(l)); C = ray(p, a, l, curl, q.t, seed, 12, n); vane, stem = {}, {}; way = q.glow * 1.25; flip = 1 if math.cos(math.radians(a)) > 0 else -1
    for i in range(1, n + 1):
        (u, v), (x, y) = C[i - 1:i + 1]; s = i / n; dx, dy = x - u, y - v; d = math.hypot(dx, dy) or 1; dx, dy = dx / d, dy / d; hot = q.glow > .3 and s < way; w = wide * math.sin(math.pi * min(1, .25 + s * .68)) ** .7
        for m in (1, -1):
            for j in range(1, round(w * 2 + ((1.9 if m * flip > 0 else .9) + 1.1 * k if i % 3 == 1 else 0)) + 1): z = j / 2; vane[round(x + (m * -dy * .8 + dx * .6) * z), round(y + (m * dx * .8 + dy * .6) * z)] = ('GH' if hot else 'MN')[m * flip > 0]
    for u, v in zip(C, C[1:]): stem.update(line(u, v, 'B'))
    for i, (x, y) in enumerate(C): stem[round(x), round(y)] = 'F' if q.glow > .3 and i / n < way else 'B'
    lay(px, tone({**vane, **stem}), ink='Q')
def sail(px, C, high, q, start=44, stop=58, side=1, gap=6, lean=.6):
    """the fin along the curve C on its upper side; high(f): px at f of its way; the light runs along its rays"""
    W = [0]; [W.append(W[-1] + math.hypot(b[0] - a[0], b[1] - a[1])) for a, b in zip(C, C[1:])]; o = {}; L = W[-1]; k = 0
    for m in range(round(L * 3) + 1):
        d = m / 3
        while k < len(C) - 2 and W[k + 1] < d: k += 1
        f = d / L; a, b = C[max(0, k - 3)], C[min(len(C) - 1, k + 4)]; e = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; tx, ty = (b[0] - a[0]) / e, (b[1] - a[1]) / e; nx, ny = ty * side, -tx * side; w = (d - W[k]) / ((W[k + 1] - W[k]) or 1); x, y, r = mix(C[k], C[k + 1], w)
        g = d % gap / gap; h = high(f) * (1 - .2 * math.sin(math.pi * g)) + .7 * wave(q.t, 2, -f * 1.6); s = start + (stop - start) * f; up = bump(q.t, s, s + 4, 66 + 10 * f, 72 + 10 * f); on = g < .7 / gap
        for j in range(math.floor(r * 2), round((r + h) * 2) + 1):
            v = j / 2 - r; c = 'B' if on or v < h * .25 else 'M' if v < h * .65 else 'N'
            if up > .25 and on: c = 'F' if up > .75 and v < h * .75 else 'G'
            elif up > .6 and v < h * .4: c = 'G'
            p = round(x + nx * (r + v) + tx * lean * v), round(y + ny * (r + v) + ty * lean * v)
            if c in 'BFG' or o.get(p) not in ('B', 'F', 'G'): o[p] = c
    put(px, o)
def pores(px, P, q, start=42):
    """the lateral line: pores along the flank, that light up one after the other"""
    for i, (x, y) in enumerate(P):
        up = bump(q.t, start + i * 1.5, start + 3 + i * 1.5, 66 + i, 74 + i); x, y = round(x), round(y)
        if px.get((x, y)) in ('A', 'B', 'C', 'D'): px[x, y] = 'F' if up > .7 else 'G' if up > .3 else 'X'; px[x + 1, y] = 'G' if up > .6 else 'H' if up > .3 else px.get((x + 1, y), 'B')

def veils(px, p, rays, t, m, seed=0., **k):
    """veil() for a front view, drawn for the right side, m -1 mirrors it"""
    f = lambda r: r if m > 0 else (180 - r[0], r[1], -r[2])
    veil(px, (p[0] * m, p[1]), [(f(a), f(b)) for a, b in rays], t, seed, turn=-m, rest=.92, **k)
def plumes(px, q, x, y, set_, f, m):
    for i, (dx, dy, a, l, w, at) in enumerate(set_): a = mix(*a, clamp(spread(q.t, .4))) + f * (1 - i * .6); plume(px, (m * (x + dx), y + dy), a if m > 0 else 180 - a, l, w, q, at + (40 if m > 0 else 0), SIDE2, .1 * i, 34 * m)
SPIT = ("""
.H..
HGH.
.GGH
HGH.""", """
..H...
HGGH.H
GFFGH.
HGFGGH
.HGH..""", """
.H...H..
..HGH..H
HGFGGH..
GFFFGGHH
.HGFGH..
H..HH..H""", """
...H..H
.H..GH.
..HGFGH
H..GGH.
..H...H""", """
..H....
.....G.
.H..GFG
.....G.
...H...""", """
.....H.
..H....
......H
...H...""")
FLARE = ("""
.H.
HGH
.G.""", """
.H..H
..HGH
HGFGH
.GFFG
HHGH.
..H.H""", """
H...H..
.H.HGH.
.HGFGGH
HGFFFG.
.GFFFGH
H.HGHH.
...H..H""", """
...H...
.H.HG.H
..GGFH.
H.GFFG.
..HGH.H
.H...H.""", """
..H.H..
.H.G...
...GG.H
H.GFG..
....H.H""", """
..H..H.
......G
.H..G..
...G...
......H""")
def spit(px, q, x, y, down=False):
    """level 1: a small spit of blue fire: it bursts from his mouth, tears off and goes out; down: seen head on"""
    a = q.t - 46
    if 0 <= a < 22:
        n = (0, 1, 1, 2, 2, 2, 2, 3, 3, 4, 5)[a // 2]; r = (FLARE if down else SPIT)[n].strip('\n').split('\n'); far_ = max(0, a - 8) // 3
        for j, l in enumerate(r):
            for i, c in enumerate(l):
                if c != '.': u, v = i + far_, j - len(r) // 2; px[(x + i - len(l) // 2, y + v - far_) if down else (x + u, y + v)] = c

def side3(px, q):
    b, h, t = q.b, q.h, q.t; o = spread(t, .3); sw = wave(t, 2); s2 = wave(t, 2, -.2); b += round(2 * o); h += round(3 * o); f = q.b * 4; out = ease(t, 31, 38) - ease(t, 77, 89)
    S = crv([(12, -18 - h, 3.2), (5, -17 - b, 4.6), (-4, -15 - b, 3.8), (-12, -15 - b, 4), *((*mix(u, v, out), r) for u, v, r in (((-18, -12 - b), (-19, -13), 2.8), ((-22, -13), (-26, -10), 2.1), ((-23 - sw * .3, -18), (-33, -10 - sw * .4), 1.7), ((-21 - sw * .6, -23), (-38, -14 - sw), 1.3), ((-20.5 - s2, -27), (-42, -17 - 2 * s2), 1)))], 10)
    tall = lambda f: 1 + 7 * abs(math.sin(math.pi * min(1, f * 2.1))) ** 1.2 if f < .5 else 1 + mix(1.2, 3, out) * abs(math.sin(math.pi * (f - .5) * 2)) ** .7
    sail(px, S[:46], lambda f: tall(f * .56), q, 44, 52, side=-1)
    veil(px, (6, -20 - b), [((190, 22, 40), (50, 38, 62)), ((198, 20, 45), (64, 44, 56)), ((208, 17, 40), (82, 40, 50)), ((220, 11, 20), (104, 28, 40))], t, .3, behind)
    leg(px, [(7, -14 - b, 2.8), (14, -9, 1.9), (14, -3, 1.4)], PAW, (13, -2), tone=far)
    leg(px, [(-9, -13 - b, 3.2), (-3, -8, 1.9), (-6, -5, 1.4), (-4, -2, 1.2)], PAW, (-5, -2), tone=far)
    put(px, lit(S[36:], -.1, raw=True), lit([(-12, -14 - b, 4.4), (-4, -15 - b, 3.8), (4, -16 - b, 4.8), (9, -17 - (b + h) / 2, 3.8), (13, -18 - h, 3.4)], -.2))
    leg(px, [(-13, -14 - b, 4), (-10, -8, 2.3), (-16, -5, 1.5), (-15, -2, 1.2)], PAW, (-16, -2))
    pores(px, [(8, -17 - b), (4, -14 - b), (0, -13 - b), (-4, -13 - b), (-8, -13 - b), (-12, -11 - b)], q)
    leg(px, [(4, -15 - b, 3.3), (8, -9, 2.1), (5, -5, 1.6), (6, -2, 1.3)], PAW, (5, -2))
    veil(px, (1, -19 - b), [((182, 25, 38), (92, 44, 52)), ((189, 27, 36), (108, 50, 52)), ((197, 27, 34), (122, 50, 46)), ((204, 21, 30), (134, 42, 40)), ((211, 14, 26), (146, 30, 32))], t)
    sail(px, S[44:], lambda f: tall(.54 + f * .46), q, 51, 58, side=-1); put(px, lit(S[45:], -.1, raw=True))
    x, y, _ = S[-1]; k = out; put(px, far(leaf((x + k, y + 2 - k), (x + 5 - s2 - 9 * k, y - 5 - 2 * k), 1.8, 1, 'BMN'))); put(px, leaf((x + k, y + 2 - k), (x - 3 - .5 * s2 - 4 * k, y - 6 + 8 * k), 2, -1, 'BMN'))
    x, y = 10, -24 - h
    plume(px, (x + 4, y + 2), (148 - f, 76), 11, 2.4, q, 60, far, .5, 40); plume(px, (x + 2, y + 5), (172 - f, 126), (5, 10), (1.4, 2.4), q, 70, far, .6); head(px, q, x, y)
    plume(px, (x + 1, y + 9), (208 - f * .5, 192), (7, 10), (1.2, 2.2), q, 26, seed=.2, curl=14); plume(px, (x + 1, y + 6), (178 - f, 152), (11, 14), (1.9, 2.6), q, 8, seed=.1, curl=(14, 26)); plume(px, (x + 3, y + 2), (152 - f, 112), (11, 14), (1.9, 2.5), q, 4, seed=0, curl=(18, 34))
def side2(px, q):
    b, h, t = q.b, q.h, q.t; o = clamp(spread(t, .3)); sw = wave(t, 2); s2 = wave(t, 2, -.2); b += round(o); h += round(2 * o); f = q.b * 4
    S = crv([(8, -25 - h, 2.6), (5, -19 - b, 3.6), (-2, -16 - b, 3), (-8, -16 - b, 3.2), (-13, -13, 2.2), (-17, -10, 1.7), (-20 - sw * .4, -11 - sw * .4, 1.3), (-22, -15 - sw, 1)], 10)
    sail(px, S[8:38], lambda f: 1 + 3.4 * abs(math.sin(math.pi * min(1, f + .08))) ** .7, q, 46, 54, side=-1)
    veil(px, (5, -20 - b), [((215, 13, 40), (62, 24, 50)), ((228, 12, 35), (82, 26, 46)), ((245, 9, 20), (106, 18, 36))], t, .3, behind)
    leg(px, [(7, -16 - b, 2.2), (12, -10, 1.5), (12, -3, 1.2)], PAW, (11, -2), tone=far)
    leg(px, [(-6, -15 - b, 2.6), (-1, -10, 1.6), (-4, -6, 1.2), (-3, -2, 1.1)], PAW, (-4, -2), tone=far)
    put(px, lit(S[24:44], -.1, raw=True), lit([(-8, -15 - b, 3.4), (-2, -16 - b, 3), (4, -17 - b, 3.8), (7, -21 - (b + h) / 2, 2.9), (9, -25 - h, 2.7)], -.2))
    leg(px, [(-9, -15 - b, 3.2), (-7, -9, 1.9), (-13, -6, 1.3), (-12, -2, 1.1)], PAW, (-13, -2))
    pores(px, [(6, -20 - b), (3, -16 - b), (-1, -14 - b), (-5, -14 - b), (-8, -13 - b)], q)
    leg(px, [(4, -16 - b, 2.7), (6, -10, 1.7), (4, -6, 1.3), (5, -2, 1.1)], PAW, (4, -2))
    veil(px, (1, -19 - b), [((196, 19, 34), (104, 30, 50)), ((205, 19, 32), (122, 33, 46)), ((214, 18, 28), (140, 30, 40)), ((223, 16, 24), (160, 19, 30))], t)
    x, y, _ = S[-1]; put(px, far(leaf((x, y + 1), (x + 3 - s2, y - 4), 1.3, .6, 'BMN'))); put(px, lit(S[41:], -.1, raw=True)); put(px, leaf((x, y + 1), (x - 3 - s2, y - 5), 1.5, -.6, 'BMN'))
    x, y = 6, -32 - h
    plume(px, (x + 2, y + 3), (160 - f, 88), (7, 10), (1.6, 2), q, 60, far, .5, 40); head(px, q, x, y); plume(px, (x + 1, y + 8), (208 - f, 186), (6, 8), (1.2, 1.9), q, 26, seed=.2, curl=12); plume(px, (x + 1, y + 4), (182 - f, 126), (9, 12), (1.7, 2.3), q, 8, curl=(16, 36))
def side1(px, q):
    b, h, t = q.b, q.h, q.t; o = clamp(spread(t, .3)); sw = wave(t, 2); f = q.b * 4
    S = crv([(3, -6 - b, 3.6), (-2, -5 - b, 3.6), (-7, -4, 2.8), (-11, -3, 1.9), (-14, -4 - sw * .5, 1.4), (-16, -7 - sw, 1)], 10)
    sail(px, S[24:], lambda f: 1 + 1.8 * math.sin(math.pi * clamp(f)), q, 48, 54, side=-1)
    veil(px, (2, -9 - b), [((190, 7, 30), (92, 10, 50)), ((215, 6, 30), (120, 10, 40)), ((240, 4, 20), (150, 7, 30))], t, .3, far)
    leg(px, [(5, -4, 1.8), (9, -2, 1.3)], PAW, (8, -2), tone=far)
    put(px, lit(S, -.2, raw=True)); x, y, _ = S[-1]; put(px, leaf((x, y + 1), (x - 1 - sw, y - 4), 1.4, -.4, 'BMN'))
    leg(px, [(-6, -4, 2.2), (-8, -2, 1.3)], PAW, (-9, -2)); leg(px, [(1, -4, 2), (2, -2, 1.4)], PAW, (1, -2))
    veil(px, (-1, -8 - b), [((186, 8, 30), (112, 13, 46)), ((206, 7, 30), (136, 14, 40)), ((232, 5, 20), (165, 10, 30))], t, amp=6)
    x, y = 3, -15 - h
    plume(px, (x + 1, y + 2), (152 - f, 104), 6, 1.9, q, 60, far, .5); head(px, q, x, y); plume(px, (x + 1, y + 4), (184 - f, 142), 7, 2.1, q, 8); spit(px, q, x + 11, y + 7)

def front3(px, q):
    b, h, t = q.b, q.h, q.t; o = clamp(spread(t, .3)); sw = wave(t, 2); s2 = wave(t, 2, -.2); b += round(2 * o); h += round(3 * o); f = q.b * 4
    T = crv([(2, -15, 3.6), (10, -14, 3), (17, -12, 2.3), (21, -14, 1.8), (22 + sw * .5, -19, 1.3), (22 + sw * .8, -23, 1)], 10); sail(px, T[8:], lambda f: 1.4 + 2.6 * math.sin(math.pi * clamp(f)) ** .7, q, 50, 58, side=1); x, y, _ = T[-1]
    put(px, far(leaf((x, y + 2), (x + 5 + s2, y - 5), 2, .8, 'BMN'))); put(px, lit(T, -.1, raw=True)); put(px, leaf((x, y + 2), (x - 5 + s2, y - 6), 2, -.8, 'BMN'))
    R = [((-30, 22, -22), (66, 36, -52)), ((-44, 23, -14), (48, 41, -50)), ((-57, 21, -8), (30, 41, -46)), ((-70, 19, -6), (12, 35, -40)), ((-84, 16, 0), (-8, 26, -34))]
    for m in (1, -1): veils(px, (6, -19 - b), R, t, m, .2 * m, tone=SIDE2 if m > 0 else lambda o: o)
    for m in (1, -1): leg(px, [(m * 7, -11, 3), (m * 11, -8, 2), (m * 13, -5, 1.4)], PAWF, (m * 13 - 3, -7), tone=far)
    put(px, {k: 'D' if c == 'D' else 'C' for k, c in lit([(-6, -11 - b, 4.4), (0, -12 - b, 4.4), (6, -11 - b, 4.4)], d=-.2).items()})
    for m in (1, -1): leg(px, [(m * 6, -15 - b, 3.6), (m * 10, -10, 2.3), (m * 8, -5, 1.7), (m * 9, -2, 1.4)], PAWF, (m * 9 - 3, -2), tone=SIDE2 if m > 0 else lambda o: o)
    put(px, lit([(-2, -13.4 - b, 4.6), (2, -13.4 - b, 4.6)], -.5))
    y = -25 - h; P = [(0, 5, (-2, 52), 13, 2.6, 4), (1, 8, (-26, 20), 12, 2.6, 14), (0, 11, (-52, -14), 9, 2.2, 26)]
    for m in (1, -1): plumes(px, q, 9, y, P[::-1], f, m)
    face(px, q, y); pores(px, [(-2, y + 2), (-5, y + 3), (1, y + 2), (4, y + 3)], q, 46)
def front2(px, q):
    b, h, t = q.b, q.h, q.t; o = clamp(spread(t, .3)); sw = wave(t, 2); s2 = wave(t, 2, -.2); b += round(o); h += round(2 * o); f = q.b * 4
    T = crv([(2, -17, 2.6), (8, -15, 2.1), (13, -13, 1.6), (16, -16 - sw * .4, 1.2), (17 + sw * .6, -20, 1)], 10); x, y, _ = T[-1]
    put(px, far(leaf((x, y + 1), (x + 4 + s2, y - 4), 1.5, .6, 'BMN'))); put(px, lit(T, -.1, raw=True)); put(px, leaf((x, y + 1), (x - 3 + s2, y - 5), 1.5, -.6, 'BMN'))
    R = [((-34, 14, -24), (56, 27, -50)), ((-50, 15, -14), (34, 33, -46)), ((-66, 13, -8), (12, 28, -40)), ((-82, 10, -4), (-12, 17, -32))]
    for m in (1, -1): veils(px, (4, -20 - b), R, t, m, .2 * m, tone=SIDE2 if m > 0 else lambda o: o)
    for m in (1, -1): leg(px, [(m * 4, -14, 2.4), (m * 9, -10, 1.5), (m * 10, -6, 1.2)], PAWF, (m * 10 - 3, -7), tone=far)
    put(px, {k: 'D' if c == 'D' else 'C' for k, c in lit([(-5, -12 - b, 3.4), (0, -13 - b, 3.4), (5, -12 - b, 3.4)], d=-.2).items()})
    for m in (1, -1): leg(px, [(m * 4, -15 - b, 2.8), (m * 8, -10, 1.8), (m * 6, -5, 1.3), (m * 7, -2, 1.2)], PAWF, (m * 7 - 3, -2), tone=SIDE2 if m > 0 else lambda o: o)
    put(px, lit([(0, -18 - (b + h) / 2, 3), (-1, -14.5 - b, 3.8), (1, -14.5 - b, 3.8)], -.4))
    y = -28 - h; P = [(0, 5, (-8, 38), 11, 2.3, 4), (0, 8, (-42, -8), 8, 1.9, 26)]
    for m in (1, -1): plumes(px, q, 7, y, P[::-1], f, m)
    face(px, q, y)
def front1(px, q):
    b, h, t = q.b, q.h, q.t; o = clamp(spread(t, .3)); sw = wave(t, 2); f = q.b * 4
    T = crv([(3, -9, 2.6), (8, -11, 1.9), (12, -10, 1.4), (14, -14 - sw * .6, 1)], 10); x, y, _ = T[-1]; put(px, lit(T, -.1, raw=True)); put(px, leaf((x, y + 1), (x + 1 + sw, y - 4), 1.5, .4, 'BMN'))
    R = [((10, 6, -30), (70, 11, -46)), ((-12, 7, -25), (40, 14, -40)), ((-36, 6, -15), (8, 10, -30))]
    for m in (1, -1): veils(px, (4, -9 - b), R, t, m, .2 * m, tone=SIDE2 if m > 0 else lambda o: o, amp=6)
    put(px, lit([(0, -9 - b, 4.6), (0, -5, 5)], -.1))
    for m in (1, -1): leg(px, [(m * 5, -4, 2), (m * 8, -2, 1.4)], PAWF, (m * 9 - 3, -2), tone=SIDE2 if m > 0 else lambda o: o)
    y = -14 - h
    for m in (1, -1): plumes(px, q, 6, y, [(1, 5, (-4, 34), 6, 2, 4)], f, m)
    face(px, q, y); spit(px, q, 0, y + 11, True)
def body(px, q):
    globals()[('side' if q.side else 'front') + str(q.lv)](px, q)
    was = set(px); close(px); px.update({p: 'K' for p in px if p not in was})
    for (x, y), c in list(px.items()):
        if c in 'KQ': px[x, y] = 'ZY'[c == 'Q'] if all(p in px for p in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))) else 'k'
    calm(px, 'ABCDMNZ')
