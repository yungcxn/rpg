# w_bolt.py: Three Steps: every kick is a bolt to where he lands, and where he lands a print burns (the matter: w_bolt_art.py). a the figure: the ground
# he ran round goes up, one plate of lawn with light under it, b the rope: the thread between two prints gives and throws back, c hair on end: the grass
# charges him, then all of it comes from the sky through him. SHAPES: frames of the clips. python3 blaze.py w_bolt shapes
from w_bolt_ends import *
from w_bolt_kicks import KICKS as K, Hopper as Lad
class Soles(mane.Gear):
    """what he wears: 1 straw soles with iron nails | 2 violet threads wound round his shins | 3 the shins are lit, bones for a blink (bones True)"""
    def __init__(s, level, c=None, bones=False): super().__init__(); s.level, s.c, s.bones, s.hot, s.still = level, c, bones, 0, False; s.shin = (('so', 'ou'), ('ip', 'pn'), ('Wi', 'ip'))[level - 1]
    def foot(s, at, ang, n, man):
        if s.level > 1: return {}
        x, y = math.floor(at[0]), math.floor(at[1]); return {(x - 1, y + 1): 'W', (x + 1, y + 1): 'W'} if y >= -1 else {(x + 1, y - 1): 'W', (x + 1, y + 1): 'W'}
    def on(s, man):
        q = {}; s.hot -= 1
        if s.hot >= 0 or s.still:                     # the leg that strikes: his own cloth to the ankle, the light only a thin line along the shin and flat on the sole, splinters off the toes
            n = 0 if man.footat[0][1] <= man.footat[1][1] else 1; (kx, ky), (x, y) = man.kneeat[n], man.footat[n]; L = math.dist((kx, ky), (x, y)) or 1; u, v = (x - kx) / L, (y - ky) / L; o = (v, -u) if u >= 0 else (-v, u)
            if v > .8: o = (1, 0)                     # o: where his toes point, up out of the shin
            at = lambda e, m: (round(x + o[0] * e + u * m), round(y + o[1] * e + v * m)); cloth, low = ('n', 'k') if s.level == 1 else ('w', 'n') if s.level == 2 else ('r', 'w')
            shin = {(round(X + o[0] * e), round(Y + o[1] * e)): c for e, c in ((-1, low), (0, cloth), (1, 'i' if s.level > 1 else 'b')) for X, Y in ((kx + (x - kx) * i / 24, ky + (y - ky) * i / 24) for i in range(25))}
            foot_ = {at(e / 2, m): c for e in range(-3, 8) for m, c in ((0, 'u'), (1, 'o'), (2, 'W'))}; all_ = {**shin, **foot_}
            q.update({(X + i, Y + j): 'k' for X, Y in all_ for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))}); q.update(all_)
            if s.level > 1 and (s.hot % 2 or s.still): q.update({at(e, m): c for e, m, c in ((5, 1, 'W'), (6, 0, 'i'), (-3, 2, 'W'), (-4, 1, 'i'), (1, 3, 'i'), (3, 4, 'W'))})
        if s.bones:
            for n in (1, 0):
                P_ = [man.hip[n], man.kneeat[n], man.footat[n]]; q.update({(x, y + j): 'k' for x, y in dots(P_) for j in (-1, 1)}); q.update({p: 'W' for p in dots(P_)}); kx, ky = map(round, man.kneeat[n]); q.update({(kx, ky - 1): 'W', (kx, ky + 1): 'W', (kx - 1, ky): 'W', (kx + 1, ky): 'W'})
        return q
def still(level, x, fn, y=GY, n=5, f=1, bones=False):
    random.seed(7); c = Air(seed=43); me = Lad(c, x, y, level, Soles(level, c, bones)); me.dir = 'right' if f > 0 else 'left'; me.calm = False; fn(c, me)
    def go():
        for _ in range(n + 2): yield
    return c.film(go(), n=n)
def on(c, g, back=False): BARE[0] = nums(c.sc.ground); (c.back if back else c.front).append(lambda a, t: g(a, t))
class Lit(Foe):                                      # rim light and bones are laid on the px of this very frame (last_)
    xray = None
    def cell(s): o, s.over = s.over, []; q = super().cell(); s.over = o; s.last_ = q.px; px = dict(q.px); [px.update(g(s)) for g in ([s.xray] if s.xray else o)]; return Cell(px, q.glow)
def foe(c, x, y, big_=False, lift=0, turn=0, sq=1, face=None, z=None, lean=0, rim=None):       # one that is held at the moment it is struck; rim (dx, dy): where the light on it comes from
    q = Lit(c, x, y, big_, dir=face or ('left' if c.me and x > c.me.x else 'right')); q.grip = True; q.lift, q.turn, q.sq, q.lean = lift, turn, sq, lean; q.stunned = 18
    if rim: q.over.append(lambda s: rimlit(None, s.last_, *rim))
    if z: q.z = z
    return q
def nails(a, lit, x, y, h, i):                       # iron nails on a stone in the grass: two scratches, thin sparks jump up from them, the older the lower
    for k in (0, 1, 2): trace(a, [(x - 5 + k * 3, y + 2 - k % 2), (x - 1 + k * 3, y - k % 2)], 'n', 1)
    for dx, dy in ((-.45, .8), (.3, 1.15), (1.0, .55), (-1.0, .35), (.75, .95))[:1 + int(h // 4)]: trace(a, [(x + dx * h * .4, y - 1 - dy * h * .35), (x + dx * h * .8, y - dy * h)], 'W', 1, lit)
def on_seg_w(q, w): return [(p, r, w) for p, r in on_seg(q)]
def standing(a, me, x0, high, wide, seed=5, n=380):  # the lawn he slid over stands on end and leans to him, from far to near; only the heads nearest to him are lit
    g = random.Random(seed); f = me.f
    for d, x in sorted((g.uniform(-wide, wide), g.random()) for _ in range(n)):
        X, u = x0 + (me.x - 6 * f - x0) * x, x; Y = me.y + 2 + d * (.35 + .65 * u)
        if abs(d) < 3 and u > .8: continue
        h = round((3 + high * u ** 1.4) * g.uniform(.5, 1.1) * (1 - .4 * (abs(d) / wide)))
        lone = u < .5 or g.random() < .6
        for j in range(h + 1):
            q = j / h if h else 0; xx, yy = round(X + 3 * f * u * q * q), round(Y - j)
            if 0 <= xx < W and 0 <= yy < H: a[yy, xx] = Z['n' if q < .3 else 'g' if q < .82 or lone else 'i' if q < .95 else 'W']
def spark(a, lit, x, y, A, l):                       # a small one that jumps off him: a crooked thread, white where it leaves, violet where it ends
    u, v = math.cos(math.radians(A)), math.sin(math.radians(A)); q = [(x, y), (x + u * l * .45 - v * 2.4, y + v * l * .45 + u * 2.4), (x + u * l * .5 + v * 1.6, y + v * l * .5 - u * 1.6), (x + u * l, y + v * l)]; trace(a, [(X + 1, Y + 1) for X, Y in q], 'p', 1, lit); trace(a, q[2:], 'i', 1, lit); trace(a, q[:3], 'W', 1, lit)
def clip(mod, fn): return lambda: getattr(__import__(mod), fn)()
SCENES = {'look': clip('w_bolt_look', 'look_all'), 'a_rule': clip('w_bolt_a', 'rule'), 'a_fight': clip('w_bolt_a', 'fight'), 'b_rule': clip('w_bolt_b', 'rule'), 'b_fight': clip('w_bolt_b', 'fight'), 'c_rule': clip('w_bolt_c', 'rule'), 'c_fight': clip('w_bolt_c', 'fight')}
SHAPES = {n: (SCENES[s], f) for n, s, f in (('look_1', 'look', 16), ('look_2', 'look', 36), ('look_3', 'look', 117), ('a_birth', 'a_fight', 150), ('a_peak', 'a_fight', 167), ('a_end', 'a_fight', 214), ('b_birth', 'b_fight', 38), ('b_peak', 'b_fight', 222), ('b_end', 'b_fight', 262), ('c_birth', 'c_fight', 56), ('c_peak', 'c_fight', 151), ('c_end', 'c_fight', 206))}      # frames of the clips
