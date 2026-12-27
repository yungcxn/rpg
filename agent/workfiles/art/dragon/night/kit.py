"""kit: small shapes of the round, taken from raven.py: mass (a limb in three tones), blade (a feather, a finger, a tuft), tip, dim (the far side), edge (the outline, last of all), ring (parts closed in shade), face (a front head from its left half), candle (a small flame), soften and seen (a head this frame), PAW PAWF"""
from night import *
rad = math.radians
def G(rows, x, y, flip=False): o = {}; grid(o, rows, x, y, flip); return o
def mass(P, at=(.1, -.5), tone='ABC', n=12):
    """rows x y radius: lit edge, plane, shade; at: down to where plane and shade reach"""
    C = crv(P, n) if len(P) > 1 else P; o = {}
    for x in range(math.floor(min(c[0] - c[2] for c in C)), math.ceil(max(c[0] + c[2] for c in C)) + 1):
        for y in range(math.floor(min(c[1] - c[2] for c in C)), math.ceil(max(c[1] + c[2] for c in C)) + 1):
            d, a, b, r = min((math.hypot(x - a, y - b) / max(r, .3), a, b, max(r, .3)) for a, b, r in C)
            if d <= 1: o[x, y] = tone[1] if (-(x - a) * .5 - (y - b) * .87) / max(r, 1) >= at[0] else tone[2]
    for (x, y), c in list(o.items()):
        if c == tone[1] and (x, y - 1) not in o: o[x, y] = tone[0]
    return o
def blade(a, deg, ln, w, bow=0., tone='123', lit=None, blunt=.55, end=0):
    """one feather from a, deg 0 ahead 90 up, w wide; lit: 0 to 1, how far blue has run down its shaft; end: how much of its tip is lit"""
    ux, uy = math.cos(rad(deg)), -math.sin(rad(deg)); nx, ny = uy, -ux
    if nx * -.5 + ny * -.87 < 0: nx, ny, bow = -nx, -ny, -bow
    R = math.ceil(ln + w); o = {}
    for x in range(math.floor(a[0]) - R, math.ceil(a[0]) + R + 1):
        for y in range(math.floor(a[1]) - R, math.ceil(a[1]) + R + 1):
            dx, dy = x - a[0], y - a[1]; u = (dx * ux + dy * uy) / ln
            if not -.02 <= u <= 1: continue
            v = dx * nx + dy * ny - bow * math.sin(math.pi * u); h = w / 2 * min(1, .55 + u * 1.6) * (1 if u < blunt else math.sqrt(max(0, 1 - ((u - blunt) / (1 - blunt)) ** 2)))
            if abs(v) <= max(h, .5): o[x, y] = tone[0] if v > h - 1 else tone[1] if v > -h * .35 else tone[2]
            if end and u > 1 - end and v > -h * .5 and (x, y) in o: o[x, y] = tone[0]
            if abs(v) <= .55 and lit is not None and u < lit: o[x, y] = 'F' if u > lit - .2 else 'G' if u > lit - .5 else 'H'
    return o
def tip(a, deg, ln): return a[0] + math.cos(rad(deg)) * ln, a[1] - math.sin(rad(deg)) * ln
def dim(o): d = {'1': '2', '2': '3', '3': 'C', 'A': 'B', 'B': 'C'}; return {k: d.get(c, c) for k, c in o.items()}
def edge(px):
    for x, y in [p for p in px if any(e not in px for e in ((p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1)))]: px[x, y] = 'k'
def ring(px, *parts, ink='D'): lay(px, *parts, ink=ink)
def face(rows, x, y):
    """a head from the front, its left half; the right one: A is B, 4 (B on the left) is C"""
    o = {}
    for j, r in enumerate(rows.strip('\n').split('\n')):
        n = len(r)
        for i, c in enumerate(r):
            if c not in '. ': o[x - n + i, y + j] = c.replace('4', 'B'); o[x + n - 1 - i, y + j] = {'A': 'B', '4': 'C'}.get(c, c)
    return o
def candle(px, x, y, high, t, seed):
    """a small flame on the tip of a feather, its foot at x y"""
    if high < 1.5: return
    n = high * (1 + .16 * math.sin(t * 1.1 + seed * 2.3)); lean = math.sin(t * .6 + seed * 1.7) * 1.2; o = {}
    for r, up, c in ((1.9, 1, 'H'), (1.2, .72, 'G'), (.6, .45, 'F')): o.update({k: c for k in tube([(x, y - .5, r), (x, y - n * .35 * up, r * .95), (x + lean, y - n * up, .3)], 'HH')})
    px.update(o)
def soften(o):
    """a head's rim is C and its mouth line D, black in the dark coats, shades in the white ones; ink stays round eyes and jaws"""
    at = lambda x, y: 'D' if all(e in o for e in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))) else 'C'
    return {(x, y): at(x, y) if c == 'k' and not any(o.get((x + a, y + b)) in ('W', 'y', 's', '!', 'H') for a in (-1, 0, 1) for b in (-1, 0, 1)) else c for (x, y), c in o.items()}
def seen(rows, q, mouth, eye='Wy!'):
    """the head as it is this frame: jaws, lids"""
    r = (mouth if q.glow > .55 and (q.lv > 1 or q.t % 10 < 7) else rows)[q.lv]
    if not q.blink: return r.replace('!', 'k')
    L = r.split('\n'); at = [i for i, l in enumerate(L) if any(c in l for c in eye[1:])]; return '\n'.join(l if i not in at else ''.join(('k' if i == at[-1] else 'C') if c in eye else c for c in l) for i, l in enumerate(L))
PAW = '''
..BBB..
.BBBBB.
CBBABAB
CCkCkCk'''
PAWF = '''
.ABBB.
ABBBBC
ABABAC
CkCkCk'''
