# w_blow_art.py: the matter of The One Blow. the still field: wind bends the grass outside and stops at a shore, inside every blade stands straight and
# drops hang (meadow, stood, hung, rain). the great blow: a picture cut in two tones (paper, two, air), its furrow and the dust that comes after it.
from blaze import *
from scene import Foe as Foe_, CRAB, BANG
from ground import grow, poly
Pose = mane.Pose; K_, W_, L_, G_, N_, Y_, B_ = (NUM[c] for c in 'kWlgnyb')
SQ = 2.1                                             # the field lies flat: a px of depth counts for two of width
def on(c, g, back=False): (c.back if back else c.front).append(lambda a, t: g(a, t))
def dot(a, x, y, c):
    x, y = round(x), round(y)
    if 0 <= x < W and 0 <= y < H: a[y, x] = NUM[c]
def at(D, x, y): return D[min(H - 1, max(0, round(y))), min(W - 1, max(0, round(x)))]
def rimmed(a, me, c='b', n=1, low=-6):               # a line of light (or n px of clear paper) round a figure that stands before black, down to low px from its foot
    m = np.zeros((H, W), bool); q = me.cell()
    for (dx, dy), v in q.px.items():
        X, Y = round(me.x) + dx, round(me.y - me.lift) + dy
        if 0 <= X < W and 0 <= Y < H: m[Y, X] = True
    for _ in range(n): m = grow(m)
    a[m & (YY < me.y + low)] = NUM[c]
def roomy(a, me, n=10, ahead=4):                     # plain paper n px round him, less before his fist, where the blow begins
    m = np.zeros((H, W), bool)
    for (dx, dy) in me.cell().px:
        X, Y = round(me.x) + dx, round(me.y - me.lift) + dy
        if 0 <= X < W and 0 <= Y < H: m[Y, X] = True
    q = m
    for i in range(n):
        q = grow(q)
        if i == ahead - 1: m = q
    a[q & ((XX - me.x) * me.f < 7) | m] = W_
def shore(x, y, r, seed=2):                          # how far each px is out, 1 at an uneven shore with bays; below 1 it is still
    dx, dy = XX - x, (YY - y) * SQ; th = np.arctan2(dy, dx); u, v = np.cos(th), np.sin(th)
    return np.hypot(dx, dy) / (max(1, r) * (1 + .4 * (noise(u * 1.8 + 9, v * 1.8 + 9, seed) - .5) + .22 * (noise(u * 5 + 30, v * 5 + 30, seed + 1) - .5)))
@functools.lru_cache(maxsize=None)
def lattice(sx, sy, seed, w=W, h=H):                 # where things stand: shaken rows, back to front: x, y, two numbers of its own
    g = random.Random(seed); return sorted([(i * sx + (j % 2) * sx / 2 + g.uniform(-.4, .4) * sx, j * sy + g.uniform(-.4, .4) * sy, g.random(), g.random()) for j in range(-1, int(h / sy) + 2) for i in range(-1, int(w / sx) + 2)], key=lambda q: q[1])
def blade(a, x, y, h, lean, tones):                  # from its foot up, bent more toward its tip
    for k in range(h): dot(a, x + lean * (k / max(1, h - 1)) ** 1.7, y - k, tones[min(len(tones) - 1, k * len(tones) // h)])
def meadow(a, D, t, way=1, force=1.0, tones=('gg', 'gW'), step=(8, 5.6)):      # outside: gusts run over the grass, blades bow under them and come up again; pale threads of air that break off at the shore
    for x, y, v, w in lattice(*step, 5):
        d = at(D, x, y); g = float(noise((x * way - t * 3) / 30, y / 16 + x / 90, 4)) * force
        if d > 1.03 and g > .36: b = min(1, (d - 1) * 5); [blade(a, x + q * 2, y + (q == 1), 4 + (q == 1), way * (1 + g * 7) * b, tones[g > .66]) for q in range(3)]
    G = random.Random(1)
    for i in range(10):
        y = G.uniform(4, H - 4); n = G.randint(14, 34); x = (G.uniform(0, W + 80) + t * G.uniform(4, 7)) % (W + 80) - 40; x = x if way > 0 else W - x
        for k in range(n):
            X, Y = x + k * way, y + math.sin((k + i * 7) / 9) * 1.7
            if 0 <= X < W and 0 <= Y < H and at(D, X, Y) > 1.06 and k % 11 < 9: dot(a, X, Y, 'W' if k > n * .4 else 'y')
STAND = dict(green=('gggW', 'nggl', 'ngg'), iron=('nkkk', 'nkky', 'nkk'), ink=('kkk', 'kkk', 'kk'), pale=('WWW', 'WW', 'yW'))
def stood(a, D, x0, y0, front, tones='green', high=1.3, step=(7.6, 5.0), to=None, skip=None):       # inside: every blade stands up straight, low round him and highest at the shore: he stands in a bowl of it. to: a point they all lean at
    T = STAND[tones]
    if not front and tones == 'green': m = (D < 1) & (a == G_); a[m] = L_
    for x, y, v, w in lattice(*step, 3):
        d = at(D, x, y)
        if d >= 1 or (y > y0) != front or skip and skip(x, y): continue
        u = math.hypot(x - x0, (y - y0) * SQ)
        if u < 17: continue
        h = round((3 + 3.5 * w + 6 * d ** 2.2) * high * (1 if d < .93 else .6) * (.62 if front and abs(x - x0) < 20 else 1)); l = 0 if to is None else max(-1, min(1, (to[0] - x) / 26)) * h * .55
        blade(a, x, y, h, l, T[0] if v > .62 else T[1] if v > .3 else T[2]); blade(a, x + (1 if v > .5 else -1), y, max(2, h - 3 - int(v * 9) % 3), l * .7, T[2])
DROP = ('.k.\nkWk\nkyk\n.k.', '..k..\n.kWk.\n.kyk.\nkWyyk\nkyybk\n.kkk.', '...k...\n..kWk..\n..kWk..\n.kWyyk.\nkWWyybk\nkWyyybk\n.kyybk.\n..kkk..')
def stampa(a, x, y, art, flip=False, tint=None):
    q = art.split('\n')
    for j, r in enumerate(q):
        for i, ch in enumerate(r[::-1] if flip else r):
            if ch != '.': dot(a, x + i - len(r) // 2, y + j - len(q) // 2, (tint or {}).get(ch, ch))
def hung(a, D, x0, y0, front, step=(13, 9), seed=11, clear=None, tint=None, high=30, shade='g', fall=0):      # what falls stands in the air, each over its own small shadow
    for x, y, v, w in lattice(*step, seed):
        up = 9 + w * high - fall
        if up < 0: [dot(a, x + i * (1 - up / 4), y - 1 - (up > -5), 'W' if i else 'y') for i in (-2, 0, 2)] if up > -10 and at(D, x, y) < .92 and (y > y0) == front else None; continue
        if at(D, x, y) >= .92 or (y > y0) != front or abs(x - x0) < 17 and y0 - 34 < y - up < y0 + 4 or clear and clear(x, y - up): continue
        if shade: [dot(a, x + i, y, shade) for i in (-1, 0, 1)]
        stampa(a, x, y - up, DROP[2 if v > .82 else 1 if v > .4 else 0], tint=tint)
def rain(a, D, t, x0, y0, r, n=130, tones='yW', slant=-.5, seed=5):       # outside it falls; over his head it has stopped
    g = random.Random(seed)
    for i in range(n):
        x, y = (g.uniform(0, W + 50) - t * 4) % (W + 50), (g.uniform(0, H) + t * 9) % H; m = g.randint(7, 14); foot = y + m > H * g.random()
        for k in range(m):
            X, Y = x + k * slant, y + k
            if 0 <= X < W and 0 <= Y < H and at(D, X, Y) > 1.02 and not (abs(X - x0) < r * (.9 + .1 * g.random()) and y0 - 52 < Y < y0): dot(a, X, Y, tones[1] if k > m * .5 else tones[0])
# the two tones ----------------------------------------------------------------
def ring_(px): return {(x + i, y + j) for x, y in px for i in (-1, 0, 1) for j in (-1, 0, 1)} - set(px)
FACE = [-13]                                         # above it his skin stays light: the slit of a face under the cap
def two(q, him=False, night=False):                  # a figure cut in two tones. he is one solid black shape with a white rim, day and night; a foe is white, its legs, folds and outline black, a line round it keeps it off the air
    px = {p: 'W' if him and c in 'oe' and p[1] < FACE[0] else 'k' if him else 'W' if c in 'Wosyebu' else 'k' for p, c in q.px.items()}
    for _ in range(2): px.update({p: 'k' if night and not him else 'W' for p in ring_(px)})
    return Cell(px, True)
STILL = Pose(near=(-2, -9), far=(5, -4), feet=((-2.6, 0), (2.8, 0)))      # how he stands: the one fist at his ribs, elbow out behind, the other arm hangs free
def capped(q, m):                                    # the black shape, but his cap keeps its colours: by it he is known
    cx, cy = m.crown; hx, hy = m.head; keep = {p: c for p, c in m.px.items() if c in 'rsogb' and math.hypot(p[0] - (cx + hx) / 2, p[1] - (cy + hy) / 2 + 1) < 10.5 and (p[1] - hy) * (cy - hy) + (p[0] - hx) * (cx - hx) > 16}; ink_ = {p: c if c in 'oe' and p[1] < FACE[0] and 0 else 'k' for p, c in q.px.items()}; return Cell({**{p: 'W' for p in ring_(ink_)}, **ink_, **keep}, True)
class Inked(Lad):                                    # he, as the picture has him: s.cut = 'day' (black on paper), 'night' (white on black), 'cap' (black, the cap in colour), None: himself
    cut = None; home = STILL
    def __init__(s, *a, **k): super().__init__(*a, **k); s.rest = s.p = s.home
    def live(s): p = super().live(); return p.but(sink=p.sink + int(s.c.t // 6 % 8 in (3, 4, 5, 6)), near=(p.near[0], p.near[1])) if s.calm and p.near == s.home.near and not s.step else p
    def settle(s, n=6): yield from s.play(Key(s.home, n, how='both', lift=0)); s.p = s.rest = s.home; s.calm = True
    def cell(s):
        if s.cut == 'cap': s.cut, w = None, s.f; s.dir = 'right'; q = super().cell(); s.dir = 'right' if w > 0 else 'left'; s.cut = 'cap'; q = capped(q, s._m); return q if w > 0 else q.flip()
        q = super().cell(); return two(q, True, s.cut == 'night') if s.cut else q
class InkedFoe(Foe_):
    cut = ash = None
    def cell(s):                                     # in two tones it plays the last of its hurt frames: horn, claws and legs apart, no heap
        if s.ash: return s.dusty()
        if not s.cut: return super().cell()
        n, s.stunned = s.stunned, min(s.stunned, 4); q = super().cell(); s.stunned = n; return two(q, False, s.cut == 'night')
    def dusty(s):                                    # grey, whole; then gone from its top down along a torn line
        t0, still, n, seed = s.ash; k = s.c.t - t0 - still; s.stunned = 4; q = super().cell(); s.stunned = 99; px = {p: ASH.get(c, 'y') for p, c in q.px.items()}; s.body = px; top, bot = min(y for _, y in px), max(y for _, y in px)
        return Cell({(x, y): c for (x, y), c in px.items() if k < (y - top) / max(1, bot - top) * (n - 4) + 3.5 * hash_((x + 40) // 2, (y + 40) // 2, seed)}, True)
def foe(c, x, y, big_=False, lift=0, turn=0, sq=1, hurt=9, face=None, over=(), z=None, flash=0, lean=0, cut=None):       # one that is held at the moment it is struck
    q = InkedFoe(c, x, y, big_, dir=face or ('left' if c.me and x > c.me.x else 'right')); q.grip = True; q.lift, q.turn, q.sq, q.lean = lift, turn, sq, lean; q.stunned = hurt + 9; q.over = list(over); q.flash = flash and 99; q.cut = cut
    if hurt < 0: q.stunned = 0
    if z: q.z = z
    return q
def paper(a, c='W'): a[:] = NUM[c]
def air(a, M, u, v, t=0, seed=3, per=3.6, long=44, wide=11, ink='k', white='W', deep=.0, lit=None, rim=None):
    """torn air as a cut in wood. M where it is, u px along its way, v px across: folds that run along it, each lit from above and black below, between
    them lines as thick as the shade is deep; an outline, broken on the lit side. deep: darker, a number or a field; rim: the outline's own tone"""
    q = u - t * 6; w = v + 3.2 * np.sin(q / 23 + v / 19) + 5 * (noise(q / 37 + 60, v / 26 + 60, seed + 5) - .5)
    f = lambda z: noise(q / long + 80, z / wide + 80, seed) + .42 * noise(q / (long * .5) + 80, z / (wide * .45) + 80, seed + 1)
    l = .54 + (f(w - 1.6) - f(w + 1.6)) * 1.9 - deep; p = np.abs(((w / per) % 1) * 2 - 1); k = l < .24 + .5 * p * (.55 + .8 * noise(q / 9 + 5, w / per + 90, seed + 2))
    a[M] = NUM[white]; a[M & k] = NUM[ink]; e = M & ~(np.roll(M, 1, 0) & np.roll(M, -1, 0) & np.roll(M, 1, 1) & np.roll(M, -1, 1)); a[e & ((l < .75) | np.roll(~M, -1, 0))] = NUM[rim or ink]
    if lit is not None: lit[M] = True
def torn(u, v, seed=3, long=30, wide=5): return noise(u / long + 40, v / wide + 40, seed) * .65 + noise(u / (long * .4) + 40, v / (wide * .5) + 40, seed + 1) * .35      # 0 to 1, for edges that end in strips
def turned(x, y, ang): r = math.radians(ang); c, s_ = math.cos(r), math.sin(r); return (XX - x) * c + (YY - y) * s_, -(XX - x) * s_ + (YY - y) * c      # px along a way and across it
def blast(a, x, y, ang, L, w, t=0, seed=3, open_=.2, tail=0, k=1.0, skip=None, rag=1.0, **q):
    """what leaves a back: a wall of torn air, at once as wide as it gets (w half), its far end in strips of unequal length. tail: how far its near end is torn too; k 0..1: worn from its near end"""
    u, v = turned(x, y, ang); half = w * np.clip((u + 3) / (L * open_), 0, 1) ** .5 * (1 + .1 * np.sin(u / 17 + seed)); s_ = torn(v * 0 + 7, v, seed + 6, 30, 2.4 + w / 9); far = L * (.38 + 1.15 * s_ ** 1.2); e = torn(u, v * 0 + 5 + 9 * (v > 0), seed + 9, 14, 5) - .5
    M = (np.abs(v + .1 * half) < half * (1 + .36 * e)) & (u > -1 + tail * torn(v * 0, v, seed + 4, 30, 4)) & (u < far * rag + L * (1 - rag)); split = (u > far * .5) & (torn(u * .4, v, seed + 12, 30, 2 + w / 16) < .3 + .2 * (u / np.maximum(1, far)) ** 2); M &= ~split
    if k < 1: M &= u / L > (1 - k) * torn(v * 0 + 3, v, seed + 2, 30, 4) * 1.4
    if skip is not None: M &= ~skip
    air(a, M, u, v, t, seed, deep=.1 * np.clip(v / np.maximum(1, half), -1, 1) + .02, **q); return M
def lance(a, x, y, n, ang=0):                        # a drop that is driven: a round white head before, its tail thin and blue behind, dark under it
    r = math.radians(ang); h_ = 1 if n < 12 else 2
    for k in range(n):
        q = k / (n - 1); h = round(h_ * q ** 1.6 * (1 if k < n - 1 else .5)); X, Y = x + math.cos(r) * k, y + math.sin(r) * k; dot(a, X, Y + h + 1, 'n') if q > .3 else None
        for j in range(-h, h + 1): dot(a, X, Y + j, 'W' if q > .62 and j < h or q > .8 and h_ == 1 else 'y' if q > .3 else 'b')
def flung(a, pts, tones=('gg', 'gW')):               # blades torn off: (x, y, degrees, length, which)
    for x, y, ang, n, w in pts:
        r = math.radians(ang)
        for k in range(n): dot(a, x + math.cos(r) * k, y + math.sin(r) * k + (k / n) ** 2 * 1.5, tones[w % len(tones)][min(len(tones[w % len(tones)]) - 1, 2 * k // n)])
def spray(x, y, ang, wide, r0, r1, n, seed=1, long=(4, 8)):      # such blades in a fan
    g = random.Random(seed); o = []
    for i in range(n): A = ang + g.uniform(-1, 1) * wide; r = g.uniform(r0, r1); o.append((x + math.cos(math.radians(A)) * r, y + math.sin(math.radians(A)) * r, A * .7 + ang * .3, g.randint(*long), i))
    return o
SODS = ('..gg.g..\n.gllgggk\nglggggnk\nkbnnbnkk\n.kknnkk.\n...kk...', '.g.gg.\nglglgk\nkbngnk\n.knnk.\n..kk..', '.gg.\nglgk\nknbk\n.kk.')
def sod(a, x, y, i=0, bw=False): stampa(a, x, y, SODS[i % 3], i % 2 == 1, dict(g='k', l='W', n='W', b='k', k='k') if bw else None)
def furrow(a, x0, x1, y, w=7, seed=4, bw=False, slope=0.0, k=1.0, open_=.5):
    """the one straight cut in the land. it begins as a scratch, opens and runs on out of the picture: never an end that could be a head or a tail. blades hang over its near lip and are
    blown up along the far one, clods lie beside it. k 0..1 how far it has run"""
    g = random.Random(seed); s_ = 1 if x1 > x0 else -1; L = abs(x1 - x0); n = round(L * k); step = []; T = dict(e='W' if bw else 'n', f='k' if bw else 'b', d='k', g='k' if bw else 'g', l='k' if bw else 'l', h='W' if bw else 'g', i='W' if bw else 'l', r='k' if bw else 'n')
    while len(step) < n + 2: step += [(g.uniform(.72, 1.2), g.uniform(.6, 1.15), g.random())] * g.randint(3, 9)
    P_ = [(x0 + s_ * i, y + slope * i, w * min(1, (i + 2) / (L * open_)) ** .8, *step[i]) for i in range(n)]; up = [round(Y - h * A) for _, Y, h, A, B, q in P_]; dn = [round(Y + h * .75 * B) for _, Y, h, A, B, q in P_]
    for i, (X, Y, h, A, B, q) in enumerate(P_):
        wall = up[i] + round(h * (.3 + .3 * q if bw else .5 + .35 * q)); new = i and step[i] is not step[i - 1]
        for Z in range(up[i], dn[i] + 1): dot(a, X, Z, T['d'] if Z > wall or new and h > 3 and q > .72 else T['f'] if (Z - up[i] + int(q * 9)) % 4 == 1 and q > .45 else T['e'])
    for i, (X, Y, h, A, B, q) in enumerate(P_):      # tufts, some px of bare lip between them
        if h < 1.5: continue
        r = g.random()
        if (i // 4 + seed) % 3 and r < .75: m = round(2 + h * .6 * g.uniform(.4, 1.1)); blade(a, X, up[i], m, s_ * m * .8, T['r'] + T['g'] + (T['l'] if r < .3 else T['g']))
        if (i // 5 + seed) % 4 and r > .3: m = round(1 + h * .5 * g.uniform(.3, 1)); [dot(a, X + s_ * (j // 2), dn[i] + 1 - j, T['i'] if j == 0 and r > .6 else T['h']) for j in range(m)]; dot(a, X, dn[i] + 2, T['g']) if bw else None
    for i in range(round(L * k / 13)): u = (i + g.uniform(.2, .9)) * 13; h = w * min(1, u / (L * open_)) ** .8; sd = g.choice((-1, 1)); sod(a, x0 + s_ * u, y + slope * u + sd * (h + g.uniform(3, 11)) + (sd > 0) * 2, 2 if h < w * .6 else g.randint(0, 2), bw) if h > 2 else None
def dust(a, x0, x1, y, h, t=0, seed=6, k=1.0, tones='WWy', slope=0.0):       # it comes last: fine grains, thick over the cut and thin above, in standing drifts of their own heights; no outline, it is only seen
    q = (XX - x0) / max(1, x1 - x0); foot = y + slope * (XX - x0); z = np.clip((foot - YY) / max(1, h * k), -1, 9); col = noise(XX / 11 + z * 1.4 - t * .02 + 30, z * .8 + 20, seed); D = (.95 * col + .42 - z * .95) * np.clip(q * 6, 0, 1) * np.clip((1 - q) * 6, 0, 1) * (z > -.12)
    X, Y = XX.astype(int), YY.astype(int); th = np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W] * .6 + .4 * hash_(X // 2, Y // 2, seed); m = D * .95 > th + .12; a[m] = NUM[tones[1]]; a[m & (D > .72)] = NUM[tones[0]]; a[m & (D < .34) & (hash_(X, Y, seed) > .5)] = NUM[tones[2]]
class One(Gear):
    """what he wears: the one fist, his near one. 1 grey cloth round it | 2 black as iron to the elbow, a glint | 3 the same, broken open, white light in the cracks. c: the stage, for the time"""
    def __init__(s, level, c=None): s.l, s.c = level, c; s.fore = (None, (('kn', 'ou')), ('kW', 'ou'))[level - 1]
    def hand(s, at, ang, n, man):
        if n: return {}
        X, Y = math.floor(at[0]), math.floor(at[1]); t = (s.c.t if s.c else 0) // 7 % 4; cut = getattr(s.c.me, 'cut', None) if s.c and s.c.me else None
        R = 'WWWW\nWkWW\nWWkW\n.WWW'.split('\n') if cut == 'night' else 'kkkk\nkWkk\nkkWk\n.kkk'.split('\n') if cut else ('yWWy\nWyWW\nyWyn\n.nyn', 'nyyn\nyWbk\nybkk\n.kkk', ('nWkn\nkkWk\nWWkW\n.kWk', 'nWkn\nkkWk\nyWkW\n.kyk', 'nykn\nkkWk\nyWky\n.kyk', 'nWkn\nkkWk\nyWkW\n.kyk')[t])[s.l - 1].split('\n')
        if s.l > 1 and not cut:                      # iron: black, square, a glint | the same broken open: white in the cracks, light that leaks out by turns
            o = {(X - 2 + i, Y - 2 + j): k for j, r in enumerate((None, '.bbb.\nnkkyk\nkkkkk\nkkkkk\n.kkk.', '.bWb.\nnkWkk\nkkkWW\nkWWkk\n.kWk.')[s.l - 1].split('\n')) for i, k in enumerate(r) if k != '.'}
            if s.l > 2: o.update({(X + a_ * q, Y + b_ * q): 'W' if q < 4 else 'y' for m, (a_, b_) in enumerate(((0, -1), (1, 0), (-1, -1))) if (t + m) % 4 < 2 for q in (3, 4)})
            return o
        return {(X - 1 + i, Y - 1 + j): k for j, r in enumerate(R) for i, k in enumerate(r) if k != '.'}
    def on(s, man):                                  # 1: a loose end of the cloth at the wrist, short
        if s.l != 1: return {}
        x, y = man.handat[0]; a = math.radians(man.arm_ang[0]); return {(round(x - math.cos(a) * 3), round(y - math.sin(a) * 3 + j)): 'yW'[j % 2] for j in (1, 2, 3)}
ASH = {c: v for v, t in dict(n='kw', y='nrugpb', W='iosleyW').items() for c in t}
def spent(c, q, way=1, seed=3, still=7, n=15):       # one that is through: it stands pale and still, then it falls to grey dust from its top, thin. never black and white: that is his blow's alone
    if q.hidden or getattr(q, 'ash', None) is not None: return
    q.grip = True; q.stunned = 99; q.flash = 0; q.tint = None; q.ash = (c.t, still, n, seed); me = c.me
    def g(a, k):
        k -= still
        if k < 0: return
        px = q.body; top, bot = min(y for _, y in px), max(y for _, y in px); X0, Y0 = round(q.x), round(q.y - q.lift); f = -1 if q.f < 0 else 1
        if k >= n: q.hidden = True
        for (x, y), v in px.items():
            h = hash_(x + 40, y + 40, seed); b = (y - top) / max(1, bot - top) * (n - 4) + 3.5 * h; e = k - b
            if e < 0 or h > .5: continue
            w = hash_(x + 7, y + 90, seed + 1); X = X0 + x + way * (.5 + 1.5 * w) * e * (1 + .03 * e); Y = min(Y0 + 1 + w * 2, Y0 + y + .15 * e + .1 * e * e); lies = Y >= Y0 + 1 + w * 2
            if e < 8 + 9 * w: dot(a, X, Y, 'y' if lies or w < .35 else 'W')
    c.lay(g, still + n + 18)
