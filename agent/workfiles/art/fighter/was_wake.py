# was_wake.py: how it is told that he was quick, in the level's matter and never in a band. Wake he passes, and for six frames there lies
# 1 torn turf in short uneven pieces | 2 a few short blue shreds, hung apart | 3 his shadow, late and torn. clods() the turf jumps under a heel
from was_man import *
def nz(i, j=0, s=0): v = math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - math.floor(v)
CLOD = (('.ggg.', 'ggggn', '.nun.'), ('ggg', 'gnu'), ('.g.gg', 'gggnn', '..un.'), ('gggg', '.nnu'), ('gg.', 'ggn', '.nn'), ('ggggg', 'gnnun', '.n...'), ('gg', 'n.'))
def put_(px, art, x, y, f=1):
    for j, r in enumerate(art):
        for i, c in enumerate(r): c != '.' and px.__setitem__((round(x) + (i if f > 0 else len(r) - 1 - i) - len(r) // 2, round(y) + j - len(art) + 1), c)
def turf(i, age, w, seed=0):                         # one piece of torn turf: up in two frames, down in four, smaller; dust at its foot
    if age > 5: return {}
    px = {}; r = lambda j: nz(i, j, seed); h = (2, 5, 6, 4, 1, 0)[age] * (.4 + .9 * r(1)); a = CLOD[int(r(2) * 7)] if age < 4 else CLOD[4 + int(r(2) * 3) % 3 if age < 5 else 6]; put_(px, a, w * age * (.5 + r(3)), 1 - h, 1 if r(4) > .5 else -1)
    for q in range(4 - age // 2): x = round((r(5 + q) - .5) * 11); [px.setdefault((x + e, 1 + round(r(9 + q) * 2)), 'g') for e in range(1 + int(r(13 + q) * 3))]
    return px
SHRED = (((-4, 1), (-1, -2), (1, 0), (3, -1)), ((-3, -2), (0, 1), (3, 0)), ((-3, 2), (0, 1), (2, -1), (2, -3)), ((-3, 0), (0, 2), (3, -1)))
def shred(i, age, w, seed=0):                        # a shred of blue cloth, nine px at most: it hangs, sinks, folds small
    if age > 6: return {}
    r = lambda j: nz(i, j, seed); k = (1, 1, 1, .9, .8, .6, .45)[age]; f = 1 if r(1) > .5 else -1; px = ink(strip([(x * k * f, y * k + math.sin(age * .8 + i)) for x, y in SHRED[i % 4]], 1.1, 2.3 * k + .3, 'yb')); return {(x + round(w * age * .4), y + round(age * age * .16)): c for (x, y), c in px.items()}
def ghost(px, i, age, w, seed=0):                    # his shadow where he was, torn: holes that widen, gone in six frames
    if age > 5: return {}
    return {(x, y): 'k' if soft(x * .5 + i * 9, y * 1.2, seed) > .3 + age * .07 else 'n' for (x, y) in px if soft(x * .4 + i * 13, y * 1.1 + 5, seed + 2) > .3 + age * .06}
class Wake:
    """to(x, y, up, px) every frame he is quick: where he is now, how high, his shadow's px. what he passed since is set down, uneven"""
    STEP = {1: 7, 2: 24, 3: 32}
    def __init__(s, c, level, x, y, up=0, seed=0, gap=1): s.gap = gap; s.c, s.l, s.at, s.seed, s.d, s.n, s.P = c, level, (x, y, up), seed, 0, 0, []; s.next = (3, 13, 9)[level - 1]; c.each.append(s.draw)
    def to(s, x, y, up=0, shadow=None):
        a, b = s.at, (x, y, up); L = math.hypot(b[0] - a[0], b[1] - a[1]); s.at = b; w = 1 if b[0] >= a[0] else -1
        while s.next <= s.d + L:
            k = (s.next - s.d) / max(.01, L); s.n += 1; s.P.append((s.n, s.c.t, *(lerp(a[z], b[z], k) for z in range(3)), w, shadow)); s.next += s.gap * s.STEP[s.l] * (.55 + 1.1 * nz(s.n, 1, s.seed) if s.l == 1 else .85 + .4 * nz(s.n, 1, s.seed))
        s.d += L
    def draw(s, sc, t):
        for i, t0, x, y, up, w, sh in s.P[-4:] if s.l == 2 else s.P:
            age = s.c.t - t0; r = nz(i, 7, s.seed)
            if age > 6: continue
            if s.l == 1 and up < 7: sc.put(Cell(turf(i, age, w, s.seed), True), x, y + round(r * 5) - 2, shadow=False, z=-1)
            if s.l == 2: sc.put(Cell(shred(i, age, w, s.seed), True), x, y, lift=up + 3 + round(12 * nz(i, 8, s.seed)), shadow=False, z=-1)
            if s.l == 3 and sh: sc.flat(Cell(ghost(sh, i, age, w, s.seed)), x, y)
def clods(c, x, y, n=5, seed=0, w=0, size=1, wait=0):        # the turf jumps: from this frame on, to both sides, gone in seven
    t0 = c.t + wait
    def d(sc, t):
        k = c.t - t0; px = {}
        if not 0 <= k <= 7: return
        for i in range(n):
            a = (i - (n - 1) / 2) / max(1, n - 1) * 2; u = (4.2 + 3 * nz(i, 1, seed)) * size; h = u * (k + 1) * .62 - .42 * (k + 1) ** 2 - 1
            if h > -1.5: put_(px, CLOD[(int(nz(i, 2, seed) * 6)) if k < 5 else 6], a * (5 + k * 1.3) + w * k * .6, 2 - max(0, h), 1 if a > 0 else -1)
        for q in range(8):
            if k < 5: e = -1 if q % 2 else 1; X = round(e * (4 + nz(q, 3, seed) * 7 + k)); px.setdefault((X, 1 + q % 3), 'g'); px.setdefault((X + e, 1 + q % 3), 'g')
        sc.put(Cell(px, True), x, y, shadow=False, z=2)
    c.each.append(d)
class Firm(Stance): both = True; but = lambda s, **k: Firm(**{**s.__dict__, **k})      # both soles flat on the grass
S['firm'] = Firm(sink=-11, lean=0, near=(-11, -3), far=(12, -3), elbow=(1, -1), feet=((-9, 0), (8, 0)), knee=(.2, -.2), hands='low', head=(0, -1))      # planted: feet apart, trunk upright, both fists low and off his hips, skin seen: raised before the chest they are a mug, a maraca
S['firmup'] = S['firm'].but(sink=-12, feet=((-8, -7), (8, 0)), knee=(.6, -.2), lean=-.03); S['firmdown'] = S['firm'].but(sink=-9, feet=((-11, 0), (8, 0)), lean=.04)
