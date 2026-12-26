"""rime_play: the light, the heavy, the big one and the fight of frost.py's set a, run from its own files: only what is seen of the frost is another"""
import contextlib, frost_ice, frost_moves, frost_levels, frost_play
import show
from rime_trail import *
WHERE = (frost_ice, horn, frost_moves, frost_levels, frost_play); hits_, shiver0, broken0 = frost_moves.hits, frost_moves.shiver_, frost_ice.broken

class Lives(Alive):
    """the head of the plays: casts in glitter, and when the antlers are torn up through a blow the snow comes out of them"""
    snowed = -99; slow = .72
    def __init__(s, me, set_): super().__init__(me, set_); s.on.append(lambda ks: glitter(s, ks)); comes_round(s)
    def breathes(s, sc, t):
        super().breathes(sc, t); s.me.z = 12 if t < getattr(s.me.c, 'woods', 0) + 40 else 0; T = s.me.tracks.get('ant', (0, []))[1]
        if s.me.smearing and len(T) > 2 and T[-1][1] - T[-3][1] < -13 and t - s.snowed > 14: s.snowed = t; snowfall(s)
def hits(me, F, vx=1.4, up=0, stun=16, size=1., cold=0):
    F = list(F); c, q = me.c, me.ant; [setattr(f, 'fern', c.t) for f in F if cold]; B = boughs_(q, 'near') + boughs_(q, 'far') if not q.bare else []; at = None
    for i, f in enumerate(sorted(F, key=lambda f: abs(f.x - me.x))):
        way = 1 if f.x >= me.x else -1; f.touch = f.touch or -way; b = (f.x - way * f.w * .3, f.y, f.high * .8 + f.lift)
        if B or at: a = at or (lambda p: (p[0], me.y, p[1]))(min(B, key=lambda p: math.hypot(p[0] - b[0] - 5 * way, p[1] - b[2] + b[1] - me.y - 9) + 40 * (p[2] < .5))); jump(c, a, b, me.level, i, .3 if i else .1, (me.f, me.at('jaws')[0] + 1 * me.f))
        at = (f.x + way * f.w * .4, f.y, f.high)
    hits_(me, F, vx, up, stun, size, cold); cold >= 3 and not up and me.level == 1 and snowfall(q)
def shiver_(c, f):
    if through(c.me): return
    shiver0(c, f); r = random.Random(c.t); L = c.me.level; flakes(c, [(f.x + r.uniform(-6, 6), f.y + r.uniform(-4, 5), f.high + f.lift + r.uniform(-4, 6), r.gauss(0, 1.9), r.uniform(.4, 3), r.randrange(5), 1, r.randint(20, 40)) for _ in range(8 + 5 * L)])
def broken(c, f, *a):
    """who is run down in the wood flies with it: ahead and to both sides, out of his lane"""
    n = len(c.pieces); broken0(c, f, *a)
    if through(c.me): r = random.Random(c.t); [aside(p, c.me, r, 1 if j % 2 else -1) for j, p in enumerate(c.pieces[n:])]
@contextlib.contextmanager
def dressed(set_):
    new = dict(Head=lambda me, look: Lives(me, set_), Cold=Fern, thicket=wood, hits=hits, shiver_=shiver_, broken=broken, swathe=swathe); old = [(m, k, getattr(m, k)) for m in WHERE for k in new if hasattr(m, k)] + [(show, 'impact', show.impact)]; new['impact'] = white; [setattr(m, k, new[k]) for m, k, _ in old]
    try: yield
    finally: [setattr(m, k, v) for m, k, v in old]
def played(fn, set_='b'):
    def scene(L):
        with dressed(set_): return fn(L)
    return scene
PICK = 'b'
PLAYS = {n: played({**frost_levels.LEVELLED, **frost_play.PLAYS}['a_' + n], PICK) for n in ('light', 'heavy', 'big', 'fight')}
