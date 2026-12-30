# parts4_L11.py: what L11, L12, L16 share since their second drawing: cloth with places on it, short arrows, gloves and shoes nobody wears, rolled tongues
from parts3_L16 import *
def keys(*k):                                         # soft values between keys (s, value)
    def f(s):
        for (a, p), (b, q) in zip(k, k[1:]):
            if s <= b: return p + (q - p) * ease((s - a) / max(.001, b - a))
        return k[-1][1]
    return f
def line_(*k):                                        # the same, straight
    def f(s):
        for (a, p), (b, q) in zip(k, k[1:]):
            if s <= b: return p + (q - p) * (s - a) / max(.001, b - a)
        return k[-1][1]
    return f
class Cloth:                                          # cloth between two edges A(s), B(s); at(s, v) is a place on it; end(v): where it is torn off, 0..1; tone(s, v)
    def __init__(c, A, B, tone, end=lambda v: 1.):
        c.A, c.B, c.end = A, B, end; c.px = spanned(A, B, lambda s, v: '.' if s > end(v) else tone(s, v))
    def at(c, s, v): (a, b), (p, q) = c.A(s), c.B(s); return a + (p - a) * v, b + (q - b) * v
def hemline(px, letters, below=(0, 1)):               # letters from the lower edge up, only where nothing hangs below
    o = dict(px)
    for (x, y) in px:
        if (x, y + 1) not in px:
            for n, c in enumerate(letters):
                if (x, y - n) in px: o[x, y - n] = c
    return o
LO = {'W': 'y', 'r': 'w', 's': 'o'}
ARROW = {0: "...Wu ..WWy ..uy. .u... r....", 1: "..Wu ..Wy .WWy .uy. .u.. r...", -1: "...WWu ..uWWy .uuyy. r.....", 5: "......Wu .....Wuy ....Wuy. ....uy.. ...u.... ..o..... .y...... W......."}
EDGE = {0: "....Wu ...Wuy ...uy. ..u... .u.... r.....", 1: "..Wuy .Wuy. .Wuy. ..u.. .u... r....", -1: "....WWW ...uuuu .uuyyy. r......"}      # the same where it stands out of the outline: the shaft is seen between the vanes
def stuck(x, y, way=1, tip=0, c='W', hole=True, edge=False):      # an arrow stuck in cloth, short: its hole at x, y, its tail up and to way; tip 1 steeper, -1 flatter: it shakes; 5 it flies
    x, y = round(x), round(y); g = (EDGE if edge and tip < 5 else ARROW)[tip]; h = len(g.split()); q = {(a, b - h + 1): {'W': c, 'y': LO[c]}.get(l, l) for (a, b), l in rows(0, 0, g).items()}
    if not hole: q.pop((0, 0), 0)
    return {(x + a * way, y + b): l for (a, b), l in q.items()}
def shade(px, on, c='n'):                             # dark round the feathers, a shadow beside the shaft: each arrow stands out of the cloth
    o = {(x + 1, y): c for (x, y), l in px.items() if l in 'uo'}
    for (x, y), l in px.items():
        if l in 'Wsyr' and (x, y - 1) in px or l in 'Ws': o |= {(x + a, y + b): c for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))}
    return {p: l for p, l in o.items() if p in on}
# the court nobody sees: white gloves with a gold cuff and small violet shoes with a buckle, no arm, no leg; all drawn as they stand to the left of what they hold
GLOVE = {'grip': 's.WWW. soWWWW soWWkk o.WWWy ...yy.', 'open': 's.WWWW soWWk. soWWWW o.WWk. ..WyyW', 'up': '.W.W.W .WWWWW kWWWWy ..WWy. .ooo.. ssss..', 'push': '..WWW. s.WWWW soWWWy soWWWy ...yy.'}
def glove(kind, x, y, way=1): q = rows(0, 0, GLOVE[kind]); return {(round(x) + (a - 3) * way, round(y) + b - 2): c for (a, b), c in q.items()}     # its middle at x, y; way 1: the fingers point right
SHOE = {'flat': 'ps... pppp.', 'tip': 'ps... .ppp.', 'back': 'pp ss pn'}
def shoe(kind, x, y, way=1): q = rows(0, 0, SHOE[kind]); w = 1 if len(SHOE[kind].split()[0]) < 5 else 2; h = len(SHOE[kind].split()); return {(round(x) + (a - w) * way, round(y) + b - h + 1): c for (a, b), c in q.items()}     # its sole on row y
# a mantle of old arms: cloth that comes out from under the crown and is cut in tongues; they hang, and their tips roll inward and show the lining
TIP = {0: 'rrrrw.... rrrrw.ss. rrrrwksso rrrrwksoo .rrrrrsou ..wwwuuu.', 1: 'rrrrw.. rrrrw.. rrrrwso rrrrsso .rrssoo ..wsou. ...ou..', 2: 'rrrrw rrrrw rrrrw .rrrw .rrrw ..rrw ..rww ...w.'}
def tongue(pts, w0, state, way=1, seam='', fold=True):    # down along pts, from w0 px wide to 5; way 1: its tip rolls to the right, -1 to the left
    f = curve(*pts); px = ribbon(f, lambda s: w0 + (5 - w0) * min(1, s * 1.5), lambda s, v: 'w' if v < .16 or fold and .40 < v < .62 and .12 < s < .8 else 'r', 60)
    x, y = f(1); g = rows(round(x) - 2, round(y) - 1, TIP[state]); px = {p: c for p, c in px.items() if p[1] < round(y) - 1} | g
    if seam: px = {p: seam if c in 'rw' and (p[0] - 1, p[1]) not in px and (c == 'r' or p[1] < round(y) - 1) else c for p, c in px.items()}
    return px if way > 0 else {(-1 - a, b): {'r': 'r'}.get(c, c) for (a, b), c in px.items()}
