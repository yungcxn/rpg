# parts5_DK_21b.py: the big dead hand of DK_21b as letter grids: W light, y flesh, b shade, k nails and ink; n k where it frays
from parts3_DK_6 import *
from man5 import man, head, CAST
def laid(*ds):                                        # one over the other, each closed by its own ink
    o = {}
    for d in ds: o = over(o, ringed(d))
    return o
def g(x0, y0, text): return rows(x0, y0, text)
def bone(keys, up=True, nail=2, lit=.55):             # a long bony finger: keys (x, y, thick) from the tip to the knuckle, thick where a joint is; up: it runs across, else down (x and y change places)
    ks = sorted(keys); xs = [k[0] for k in ks]; tip = keys[0][0]; s = 1 if keys[-1][0] > tip else -1; o = {}
    joints = [k[0] for a, k, b in zip(ks, ks[1:], ks[2:]) if k[2] > a[2] and k[2] >= b[2]]
    for x in range(math.ceil(xs[0]), math.floor(xs[-1]) + 1):
        y = curve([(k[0], k[1]) for k in ks], x); h = curve([(k[0], k[2]) for k in ks], x); a = round(y - h / 2); n = max(2, round(h))
        near = min((s * (x - j) for j in joints), key=abs, default=9)
        for i in range(n):
            c = 'W' if i == 0 and -5 * lit <= near <= 5 * lit or i == 1 and n >= 4 and -2 <= near <= 1 else 'b' if i == n - 1 and (n > 3 or n > 2 and 1 <= near <= 4) or near == 1 and i > n // 2 else 'y'
            o[x, a + i] = c
        if s * (x - tip) < nail:
            for i in range(n): o[x, a + i] = 'k'
    return o if up else {(y, x): c for (x, y), c in o.items()}
T3 = '''
...........kk....
..........WWkk...
.........WWyykk..
........WWyyyk...
.......WWyyyb....
......WWyyyb.....
.....WWyyyb......
....WWyyyb.......
...WWWyyyb.......
..WWyyyyybb......
..Wyyyybyyyb.....
..Wyyybbyyyb.....
...Wyyyyyyyyb....
...WWyyyyyyyyb...
...Wyyyyyyyyyyb..
..WWyyyyyyyyyyb..
..Wyyybyyyyyyb...
.WWyybbyyyyybb...
.Wyybyyyyybbb....
Wyyybyybybbb.....
WWkbkyWkbb.......
.Wnk.kWWk........
....n.kW.........'''
B3 = '''
....................WWWy...........
...................WWyyyb..........
.....WWWWW.........WWyyyb..........
..WWWWyyyWWWWWW....WWyyb...........
.WWyyyyyWWyyyyyWWWWWyyyb...........
.WyyybkWWyyybyyyyyyyyyyb...........
.yyybkWWyyybbbWWWyyyyyyyb..........
..bbkWWWyyyyyybbbWWWyyyyyb.........
.WWWWWyyWWyyyyyybbbyyWyyyyb........
WWyyyyyWWyyybyyyyyybbbyyyyyyb......
WyyybkWWyyybbbWWWWyyyyyyyyyyyyyb...
yyybkWWyyyybbbbbbyWWWyyyyyyyyyyybb.
.bbkWWWyyyyyyyybbbbbyyWWWyyyyyybbkW
.WWWWyyyWyyyyyyyyyyyyyyyyyyyyybbkWW
WWyyyyWWWyyybyyyWWWWWWyyyyyyybbnkb.
WyyybkWWyyybbbWWyyyyyyyyyyybbbkbWW.
yyybkWWyyyybbbbbbyyyyyyyybbbbknbkW.
.bbkkWyyyyyyyyyyybbbbbbb..k.n...
....kbbbyyyybbbbbbb........n....'''
B2 = '''
..............WWWy......
.............WWyyb......
...WWWW......WWyb.......
.WWWyyWWWW..WWyyb.......
WWyyyWWyyyWWWyyyb.......
yybkWWyybyyyyyyyyb......
.bkWWyyyybbWWyyyyyb.....
WWWWyyWyyyybbyyyyyyb....
WyyyyWWyybyyyyyyyyyyb...
yybkWWyyybbWWWyyyyyyybb.
.bkWWyyyyyybbbyyyyyybbkW
WWWWyyWyyyyyyyyWWyyybnkb
WyyyyWWyybyyyyyyyybbbkWW
yybkWWyyybbWWyyyybbbnkb.
.bkWWyyyyyybbyybbbb.k...
...WyyyWyyyyybbbb.......
..WyybWyyybbbbb.........
..yyb.bbbb..............'''
# the long fingers of level 2 and 3: (x, y, thick) from the black nail to the knuckle at his side; every joint sits elsewhere
FAN = {2: [[(-7, -7.4, 2), (-4, -10.6, 3.4), (0, -11, 2.4), (5, -12.2, 3.6), (8, -12, 2.4), (10, -11.4, 4), (12, -11, 1.6)],
           [(-8, -2.4, 2), (-5, -6, 3.4), (0, -7, 2.4), (6, -8.2, 3.6), (9, -7.8, 2.4), (11, -7.2, 4), (13, -7, 1.6)],
           [(-5, 1.6, 2), (-3, -1.8, 3.2), (2, -2.8, 2.4), (7, -4.2, 3.4), (9, -3.8, 2.4), (11, -3.2, 3.8), (12, -3, 1.6)],
           [(4, 2.4, 2), (6, 0, 3), (8, -.4, 2), (10, .4, 3), (11, .6, 1.6)]],
       3: [[(-11, -17, 2.4), (-6, -21, 4.6), (-1, -21, 2.8), (5, -21.4, 5), (10, -20.2, 3), (14, -19.4, 5.4), (17, -19, 2)],
           [(-14, -11.6, 2.4), (-9, -16, 4), (-3, -16.4, 2.8), (3, -16.6, 4.2), (10, -15.4, 3), (15, -14.6, 5.2), (18, -14.2, 2)],
           [(-10, -7, 2.4), (-6, -11.2, 3.8), (0, -12, 2.6), (7, -12, 4), (11, -10.8, 2.8), (15, -10, 4.8), (18, -9.6, 2)],
           [(5, -4, 2), (7, -7, 3.4), (10, -7.6, 2.6), (13, -6.4, 4), (16, -5.8, 1.8)]]}
SIDE = {2: [[(10, -9.6, 2), (7, -12, 2.6), (4, -13, 3.6), (0, -13, 2.2), (-4, -12.6, 3.4)],
            [(12, -5.4, 2), (9, -8, 2.6), (6, -9, 3.4), (0, -9, 2.2), (-4, -8.8, 3.4)],
            [(10, -2, 2), (7, -4.2, 2.6), (4, -5, 3.4), (0, -5, 2.2), (-4, -4.8, 3.4)],
            [(6, .6, 2), (3, -1, 2.4), (1, -1.6, 3), (-4, -1.8, 2.6)]],
        3: [[(14, -15.6, 2.4), (11, -19.6, 3), (7, -21.6, 5), (2, -21.4, 3), (-3, -21, 4.6)],
            [(17, -10, 2.4), (14, -14, 3), (9, -16.6, 5), (2, -16.8, 3), (-3, -16.8, 4.6)],
            [(14, -5.4, 2.4), (11, -9.4, 3), (6, -12, 4.6), (1, -12.4, 2.8), (-3, -12.6, 4.4)],
            [(9, -4, 2), (6, -7.4, 2.6), (3, -8.8, 3.4), (0, -9, 2.6), (-3, -8.8, 3.4)]]}
def pale(px): return {(x, y): 'W' if c == 'y' and px.get((x, y - 1)) == 'W' and 'W' in (px.get((x - 1, y - 1)), px.get((x + 1, y - 1))) else c for (x, y), c in px.items()}      # one more row of light under each light
def calm(px):                                         # a lit or dark px left alone by the finger over it falls back into the flesh
    n8 = [(a, b) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b]
    return {(x, y): 'y' if c in 'Wb' and not any(px.get((x + a, y + b)) == c for a, b in n8) else c for (x, y), c in px.items()}
def nearer(F, x0, k):                                 # the far ends pulled in: x beyond x0 by k
    return {l: [[(x0 + (x - x0) * k if x > x0 else x, y, h) for x, y, h in f] for f in fs] if l == 3 else fs for l, fs in F.items()}
def thinner(px, cols): return {(x - sum(c < x for c in cols), y): c for (x, y), c in px.items() if x not in cols}
def fan(ks, by=lambda i, k: k, nail=2):               # the fingers, the lowest first
    return calm(laid(*[bone([by(i, k) for k in ks[i]], nail=nail) for i in reversed(range(len(ks))) if ks[i]]))
def joined(back, px):                                 # the back of the hand over the ends of its fingers, no ink between them
    return over(px, {p: 'k' for p in grow(back) if p not in px}, back)
def clench(px, y0, k, dx=0):                          # fingers that hang draw in: k rows less, their tips dx sideways
    gone = [y0 + 2, y0 + 5][:k]; return {(x + (dx if y > y0 + 2 else 0), y - sum(q < y for q in gone)): c for (x, y), c in px.items() if y not in gone}
def frays(roots, way, long, t, walk, turn=0.):         # the wrist runs out in black rags: dark core, ink, then crumbs of nothing
    core, end = {}, {}
    for j, (x, y) in enumerate(roots):
        n = long - (j * 5 % 3) * long // 5
        for i in range(n):
            u = i / n; s = math.sin(2 * math.pi * ((t / 6 if walk else t / N) - u * .7) + j * 1.7 + turn) * u * (1.6 if walk else 1.1); a, b = way(j, i); f = (j - (len(roots) - 1) / 2) * u * 1.6
            across = abs(a) >= abs(b); p = (round(x + a + (0 if across else s + f)), round(y + b + (s + f if across else 0)))
            if u < .45: core[p] = 'b' if i == 0 else 'n'
            elif u < .85 or i % 2: end[p] = 'k'; end.setdefault((p[0], p[1] + 1) if across else (p[0] + 1, p[1]), 'k') if u < .7 else None
    return {**ringed(core), **{p: c for p, c in end.items() if p not in core}}
S1 = '''
........WWWWW.......
......WWWyyyyWyy....
...WWWWyyyWyyWyyyy..
.WWyybbyyWWbyWWbyWy.
Wbkyyyybb.WykWWykWWy
.nWybkbb..Wyk.Wyk.Wy
n.kb.n....Wyb.Wyb.Wyk
.n..n....WWy..WWy.WWy
.........yyb..yyb.yyb
.........Wyk..WWk.Wyk
..........kk...Wy..Wy
...........k...Wy..kk
...............kk...k
................k....'''
S3 = '''
..............WWWW...
...........WWWyyyWWW.
.........WWyyyyyWWyyy
.......WWyyyybbyyyyyy
.....WWyyyybbyyyybbbb
...WWWyyyybyyyyWWWyyy
.WWWyyyyyyyyyyWWyyyyy
WWyyyyyWWyyyyyyyyyyyy
kWyybbWyyyybbyyybbbbb
WbyyyyyyyyyyybyWWWyyy
kbbyyybyyyyyyyWWyyyyy
.nkbbyyybbyyyyyyyyyyy
....kbbyyyybbyyybbbbb
......bbyyyyyybWWWyyy
........bbyyyyyyyyyyy
..........bbbbbbbbbbb'''
S2 = '''
.........WWWW..
.......WWyyWWW.
.....WWyyyWWyyy
....WyyybbyWyyy
..WWyyybyyybbbb
WWWyyyyyyyWWyyy
kWyybbWyyWWyyyy
Wbyyyyyyyyyyyyy
kbbyyybyyyybbbb
.nkbyyybbyWWyyy
...kbbyyyWWyyyy
.....bbyyyyyyyy
.......bbyybbbb
.........bbWyyy
...........bbb.'''
B1 = '''
.....WW..WW.........
..WW.Wyk.Wyk.WW.....
..Wyk.Wyk.Wyk.Wyk...
.WWyk.Wyk.Wyk.Wyk...
.yybkWyyk.yybkWyk...
WWWykWWykWWykWWyk...
WyybkWyybkWybkWyb.WW
WyyybWyyybWyybWyyWWy
.yyyybyyyybyyyyyWWyb
.byyybyyybbyybyyyyb.
..byyyybyyybyyyyyb..
...byyybyyybyyybb...
....byyyyyyyybbb....
....WyybyybyyW......
....WkybkWkybk......
...n.kWkkbk.n.......
....k..n..k.........'''
U3 = '''
......WWk
.....WWyk
....WWyyk
...WWyyb.
..WWyyb..
..Wyyyb..
.WWyyb...
.Wyyyb...
WWyyyyb..'''
U2 = '''
....WWk
...WWyk
..WWyb.
..Wyyb.
.WWyb..
.Wyyyb.'''
A3 = '''
uuw....
.uuww..
..kuuw.
....uw.
....uuw
....uuw
....nnk
...nnbn
...n.nk'''
def cut_(px, y0): return {(x, y): c for (x, y), c in ringed(px).items() if (x, y) in px or y < y0 - 1}      # no ink where it grows out of the hand
def lifted(x0, y0, x1, y1, tip, w=1.):               # the first finger off him: up from its knuckle x0 y0 to the joint x1 y1, then over to the tip x, y
    up_ = bone([(y1, x1, 5 * w), ((y0 + y1) / 2, (x0 + x1) / 2 + .5, 3 * w), (y0, x0, 5 * w)], up=False, nail=0)
    m = ((x1 + tip[0]) / 2, (y1 + tip[1]) / 2 - 1.5)
    o = over(up_, bone([(tip[0], tip[1], 2.4), (tip[0] + (x1 - tip[0]) * .35, m[1], 4.2), (tip[0] + (x1 - tip[0]) * .7, y1 - .6, 3), (x1 + (1 if x1 > tip[0] else -1), y1, 4.6)]))
    s = 1 if x1 > tip[0] else -1; o = {(x, y): c for (x, y), c in o.items() if s * (x - x1) <= 0 or y > y1 or (x - x1) ** 2 + (y - y1) ** 2 <= 3}
    return cut_({(x, y): 'W' if (x - 1, y) not in o and y < y0 - 1 and y > y1 or c != 'k' and (x, y - 1) not in o and s * (x1 - x) < 4 else c for (x, y), c in o.items()}, y0)
F1 = '''
......WWWWy......
....WWWWyyyWWy...
...WWWyWyyWyyyyy.
..WWbWWkWWykyybyW
..Wyk.WykWyk.WybW
.Wyk..Wyk.Wyk.Wyb
WWy..WWk.WWy..WWb
yyb..yyb..yyb.yyb
Wyk..Wy...WWk.Wyk
kk...Wy...Wy..kk.
k....kk...kk..k..
.....k.....k.....'''
T2 = '''
........kk..
.......WWkk.
......WWyk..
.....WWyyb..
....WWyyb...
...WWyyb....
..WWyyyb....
..Wyyybyb...
..Wyybyyyb..
..WWyyyyyb..
..WWyyyyyb..
.WWyybyyyb..
.Wyybyyyyb..
WWyybyyybb..
Wyyybyybb...
WkbkyWkb....
.nk.kWk.....'''
FAN = nearer(FAN, 4, .8); SIDE = nearer(SIDE, 0, .86)
