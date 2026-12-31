# parts6_DK_l6.py: what DK_l6 and DK_l7 share: torn tongues of smoke with a cold and a violet edge, long arms with drawn hands, gold that runs up from crown to crown, a crown that burns, its light on the grass
from parts5_DK_l5 import *
from parts3_DK_h3 import sunk
from parts3_DK_l3 import *
over = put
man5 = again('DK_l5').man                              # the king himself, px for px as DK_l5 wears him
TAU = 2 * math.pi
def keys(t, *K):                                       # a value over the 24 steps: (step, value) .., eased between them, the last runs into the first
    t %= N; K = list(K); a, b = next(((p, q) for p, q in zip(K, K[1:] + [(K[0][0] + N, K[0][1])]) if p[0] <= t < q[0]), (K[-1], (K[0][0], K[0][1])))
    if t < a[0]: a = (a[0] - N, a[1])
    k = ease((t - a[0]) / (b[0] - a[0])); f = lambda u, v: u + (v - u) * k
    return tuple(f(u, v) for u, v in zip(a[1], b[1])) if isinstance(a[1], tuple) else f(a[1], b[1])
def band(pts, w0, w1, t=0, amp=0., turns=1, ph=0., belly=0., n=16):      # the px of a tongue: thick at its root, a wave runs down it, it ends in a point
    L = curve(pts, n); o = set(); m = len(L) - 1
    for i, (x, y) in enumerate(L):
        k = i / m; a, b = L[max(0, i - 1)], L[min(m, i + 1)]; h = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; s = amp * k ** 1.3 * math.sin(TAU * (turns * t / N + ph) - k * 4)
        x, y = x - (b[1] - a[1]) / h * s, y + (b[0] - a[0]) / h * s; r = max(.45, (w0 + (w1 - w0) * k ** 1.2 + belly * math.sin(math.pi * k)) / 2)
        for p in range(math.floor(x - r), math.ceil(x + r) + 1):
            for q in range(math.floor(y - r), math.ceil(y + r) + 1):
                if math.hypot(p - x, q - y) <= r: o.add((p, q))
    return o
def soot(px, tones='bnkp', deep=2):                   # black smoke in the light from the upper left: a cold edge there, violet on the edge away from it and not without a break, its foot goes over into the ink
    o = {}; f = lambda x, y: (x, y) not in px
    for x, y in px:
        lit = f(x - 1, y) or f(x, y - 1) and not f(x - 1, y - 1) and (x + y) % 5; far = f(x + 1, y); low = f(x, y + 1)
        o[x, y] = tones[0] if lit and not far and not low else tones[1] if lit and not low else (tones[3] if (y * 2 + x) % 9 > 1 else tones[1]) if far and not low else tones[2] if low else tones[1] if any(f(x - k, y) or f(x, y - k + 1) for k in range(2, deep + 1)) else tones[2]
    return o
def dusk(px, tones='bnkp', deep=2, under=1): return ink4(sunk(px, tones, deep, under))     # black smoke: a cold edge up left, a violet one away from the light, ink round it
def tongues(L, t, turns, tones='bnkp', deep=2):        # (pts, w0, w1, amp, phase) back to front, each with its own edges
    return over(*(dusk(band(p, a, b, t, m, turns, ph), tones, deep) for p, a, b, m, ph in L))
def mass(polys, L, t, turns, tones='bnkp', deep=1, folds=(), under=1):    # one body of smoke: shapes and tongues melted into one, lit once; folds: a few long lines inside it (pts, letter)
    m = set().union(*polys, *(band(p, a, b, t, w, turns, ph) for p, a, b, w, ph in L)); o = soot(m, tones, deep + 1); i = {p for p in m if all((p[0] + a, p[1] + b) in m for a, b in ((2, 0), (-2, 0), (0, 2), (0, -2)))}
    for pts, c in folds: o.update({q: c for q in {(round(x), round(y)) for x, y in curve(pts, 16)} if q in i and o[q] in 'kn'})
    return ink4(o)
def limb(P, tones='bnk', w0=3.6, w1=2.2, hand=None, at_=(0, 0)):   # an arm through its shoulder, elbow, wrist; hand: a drawing whose wrist lies at at_
    o = ink4(stroke(P, w0, w1, tones)); return over(o, rows(round(P[-1][0]) - at_[0], round(P[-1][1]) - at_[1], hand)) if hand else o
HANG = '''
.kbnk.
kbbnnk
kbnbnk
kbnbnk
kbknkn
nk.nk.
.k..k.'''
GRIP = '''
.kkkkk..
kbybnnk.
kbbnbnnk
kbkbknnk
kbknkkbk
knk.kknk
.k...k..'''
PLANT = '''
...kkkk...
.kkbbnnk..
kbbnbnnnk.
bkkbkknknk
k.bk..nk.n
..k...k..k'''
def turnover(g): return '\n'.join(r[::-1] for r in g.split())
FLAME = ('.s. .so sWo sWo', 's.. ss. sWo .Wo', '... .s. sso sWo', '..s .so ss. sWo')
def blaze(P, t, turns=6):                              # small flames that stand on the points P (x, y of the point, how high 1 or 2), each at another moment
    o = {}
    for i, (x, y, h) in enumerate(P):
        g = FLAME[(t * turns // N + i * 3 + (t + i) // 2) % 4].split(); g = g[4 - (4 if h > 1 else 2):] if h < 2 else g; o.update(rows(x - 1, y - len(g), ' '.join(g)))
    return o
RUN = 'Wsso.u.o'                                       # a drop of gold and its thin tail
def stream(pts, t, speed=1, ph=0, n=20):               # gold that runs up a line: drops with tails, one behind the other
    L = []
    for x, y in curve(pts, n):
        p = (round(x), round(y))
        if not L or p != L[-1]: L.append(p)
    o = {}; m = len(L)
    for i, (x, y) in enumerate(L):
        c = RUN[(speed * t - i + ph) % 8]
        if c == '.': continue
        o[x, y] = c
        if c in 'Ws' and (speed * t - i + ph) % 8 < 2: o[x + 1, y] = 'o' if c == 's' else 's'
    return o
def lawn(text, x0, y0): return rows(x0, y0, text)
def left_of(dress): return lambda fr, level, t: turned(dress, fr, level, t) if fr.dir == 'left' else dress(fr, level, t)
def fly(t, t0, life, pts, pics, turn=False):           # one drawn cluster on its way along a line, its pictures one after the other
    a = (t - t0) % N
    if a >= life: return {}
    L = curve(pts, 12); x, y = L[round(a / life * (len(L) - 1))]; g = pics[min(len(pics) - 1, int(a / life * len(pics)))].replace('|', ' ').split(); h, w = len(g), len(g[0]); return rows(round(x - w / 2), round(y - h / 2), ' '.join(g))
EMBER = ('.sW|sWs|os.', '..sW|.sWo|oos.|u...', '...s|.sWo|oso.|u...', '..s.|.oWo|uo..', '.so|oou|u..', '.o.|ou.|..u', 'o..|..u')
GOLD = ('ss|so', '.s.|sWs|oso|.u.', '.s.|sWs|oso|.o.|.u.', '.ss|sWs|oo.|u..', 'sW|os')
DROP = ('kkk|kbk|.k.', '.k.|kbk|knk|.k.', '.k.|.k.|kbk|knk|.k.', '.k.|knk|kbnk|.kk.', '..kk..|kbnnnk|.kkkk.', 'k.nn.k|.kkkk.')
WISP = ('.kkk.|kbnnk|.kkpk|...k.', '.kkk.|kbnkk|kpk..|.k...', '.kk.|kbpk|.kk.', '.kk|kpk|.k.', 'k.|.k')
SHRED = ('..kkk..|.kyybk.|kyWbnk.|.kbnnpk|..kkpk.|....k..', '.kkkk..|kyybnk.|.kbnnpk|..kkpk.|....k..', '.kkk..|kybnk.|.kbppk|..kk..', '.kkk.|kbnpk|.kkk.', '.kk|kpk|.k.')      # a torn piece of the cape that took the cold light of its lining along
def warmed(px, x, y, r, m=dict(b='u', y='s', p='w', n='w')):       # the light of a burning crown on the edges of the smoke round it
    return {(i, j): m.get(c, c) if c in 'bp' and math.hypot(i - x, (j - y) * .9) < r else c for (i, j), c in px.items()}
LIT = """
......l....l..............
...l..l..l.l...l..l.......
...l.ll..l.ll..l..l..l....
.l.ll.ll.ll.lsll.ll..l..l.
.ll.lll.lllllsl.lllll.ll..
..l.l.lllsl.lllll.lll.l...
.....l.llslll.lllsl.lll.l.
......l..l.lll.ll.sl..l...
..........l..l..l..l......"""
def grasslight(x, y, big=1, way=1):                    # one ragged patch of lit grass, its blades stand out of its edge; big: the blades at its rim are lit too
    g = LIT.split(); n = len(g); return {(x + way * i, y + j): c for (i, j), c in rows(0, 0, LIT).items() if big or 1 < j < n - 1 and 1 < i < 23}
