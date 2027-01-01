# colonyfx_moves.py: what the Colony's trades leave in the air and on the grass, a frame a phase, all from the kit's own functions. the middle of a thing lies on the feet point of its frame; none of it is ever cut by him
# hit_ hard_ <way of the blow: 0 45 90 to the ground, n45 n90 up; left mirrors>, burst17 burst21 the last great one; flat on the grass: mown, burnt, press, nest; gust, fire by the way he faces, from the bead's mouth;
# old_<kind> the oldest cracks open, left and right half; smoke; mote
from game import *
import colony, colonyview_moves
from colony import bead
ANG = dict(zip(('0', '45', '90', 'n45', 'n90'), (0, 45, 90, -45, -90)))
def stage_(l, seed=5): random.seed(seed); c = Tape(); me = c.me = Alien(c, 0, 0, 'drift', l, 'right'); co = colony.Colony(c, me, ['sting']); c.recs = []; c.each.clear(); return c, me, co
def shown_(fn, l, n, turn=None, lay_=''):            # n phases of what fn(c) hangs on the stage
    c, me, co = stage_(l); fn(c); c.scripts.clear(); out = []
    for i in range(n):
        c.recs = []; c.t += i > 0
        for e in c.each: e(c, c.t)
        px = {}
        for r in sorted(c.recs, key=lambda r: (r.z, r.n)): px.update(r.px)
        if turn: px = turned_(px, turn)
        px and out.append(Frame({lay_: px}, 2))
    return out
def turned_(px, way): return {(-y if way > 0 else y, x * way): c for (x, y), c in px.items()}      # what blew to the right blows down or up
LIES = dict(mown=70, burnt=44, press=40)
def mark(kind, w, h, big=0):                         # stands whole 60 of 100 of its life in the scenes (LIES, frames of two ticks), then goes from its rim in six
    out = []
    for i in range(7):
        c, me, co = stage_(1); c.t = round(100 * (.6 + .455 * i / 7)) if i else 0; co.marks = [(3 + big * 5, 0, w, h, 0, 100, kind)]; co.parts, co.motes = [], []; co.beads = []; co.n = 0; c.recs = []; _cord = colony.Colony.cord
        colony.Colony.cord = lambda *a: None
        try: co.draw(c)
        finally: colony.Colony.cord = _cord
        px = {(x - 3 - big * 5, y): v for r in c.recs if r.flat for (x, y), v in r.px.items()}
        if px: out.append(Frame({'': laid(px) if kind == 'press' else px}, round((.152 if i else 1.2) * LIES[kind])))
    return out
def laid(px):                                        # the game's lawn is the mockup's dark green: pressed blades catch the light, in short streaks that lean away from the middle
    return {(x, y): 'l' if c == 'g' and (x * (1 if x > 0 else -1) + 2 * y) % 5 < 2 else c for (x, y), c in px.items()}
def nest():
    out = []
    for i in range(5):
        c, me, co = stage_(1); p = colony.Part('sting', 0, 0); p.t = 5 * i; co.parts = [p]; co.beads = []; co.n = 0; c.recs = []; co.draw(c); out.append(Frame({'': laid({q: v for r in c.recs if r.flat for q, v in r.px.items()})}, 10))
    return out
def cracked(kind, l):                                # puffed() of colony.py: it falls as <kind>_small 3, lies a frame, then its halves go apart, then smoke
    px = bead(kind, l, 0, 0, 0, 0, True); return [Frame({n: {(a + s_ * g, e - 8 + g // 2): v for (a, e), v in px.items() if (a + (e // 2) % 2 > 0) == (s_ > 0)} for n, s_ in (('left', -1), ('right', 1))}, 2) for g in range(1, 6)]
def smoke(r):
    random.seed(3); p = Puff(0, 0, 0, r, 'WWyb', 24, seed=3); out = []
    while p.t < p.life:
        q = p.cell(); q = getattr(q, 'px', q); q and p.t % 2 == 0 and out.append(Frame({'': dict(q)}, 4)); p.step()
        if len(out) > 14: break
    return out
def breath(l, f, big):                               # imp(): what comes out of it: a tongue, torn, its rear end eaten up last
    c, me, co = stage_(l); b = co.beads[0]; me.x = b.x = 20; b.R = 0; b.y = me.y; got = []; G = colony.imp(c, b, big, 1); me.x = -5 if not big else -2
    for _ in range(5): next(G)
    next(G); d = next(e for e in c.each if 'imp' in getattr(e, '__qualname__', '')); x0, u0 = b.x, b.up; t0 = c.t; out = []
    for i in range(19 if big else 16):
        c.recs = []; d(c, t0 + i); px = {q: v for r in c.recs for q, v in r.px.items()}
        if not px: continue
        ox, oy = round(x0 - me.x), -round(b.up - 2) + 2; px = {(x - ox, y - oy): v for (x, y), v in px.items()}; out.append(Frame({'': px if f == 'right' else turned_(px, 1 if f == 'down' else -1)}, 2))
    return out
def motes(l):
    if l == 1: return [Frame({'': {(0, 0): 'W', (1, 0): 'y'}}, 60)]
    if l == 2: return [Frame({'': {(j, round(1.5 * math.sin(j * 1.3 + i * math.tau / 8))): 'W' if j < 2 else 'y' for j in range(4)}}, 6) for i in range(8)]
    return [Frame({'': ink(px)}, 6) for px in ({(-1, 0): 'W', (0, 0): 'n', (1, 0): 'W', (-2, -1): 'y', (2, -1): 'y'}, {(-1, -1): 'W', (1, -1): 'W', (0, 0): 'n'})]
MARKS = dict(mown=(5, 3), mown_big=(5, 6), mown_v=(5, 4), mown_v_big=(9, 5), burnt=(5, 2.4), burnt_big=(8, 2.4), press_s=(5, 2), press=(7, 2.6), press_big=(10, 3.4))
NAMES = tuple(f'{h}_{a}' for h in ('hit', 'hard') for a in ANG) + ('burst17', 'burst21') + tuple(MARKS) + ('nest', 'gust', 'gust_big', 'fire', 'fire_big', 'smoke', 'smoke_big', 'mote') + tuple('old_' + k for k in colony.SMALL)
WAYS_ = ('gust', 'gust_big', 'fire', 'fire_big'); ONLY = {n: ('right',) for n in NAMES if n not in WAYS_}
def rooted(fr, f, far):                              # a long one is laid round its middle, mark mouth is where it begins
    x, y = dict(right=(far, 0), down=(0, far), up=(0, -far))[f]
    for k in fr: k.L = {n: {(a - x, b - y): c for (a, b), c in px.items()} for n, px in k.L.items()}; k.marks = dict(mouth=(-x, -y))
    return fr
def moves(name, f, l):
    k, _, a = name.partition('_'); w = {'right': None, 'down': 1, 'up': -1}[f]
    if k in ('hit', 'hard'): return shown_(lambda c: colony.pop(c, 0, 0, 0, 9 if k == 'hit' else 13, ANG[a]), l, 6)
    if k[:5] == 'burst': return shown_(lambda c: colony.pop(c, 0, 0, 0, int(k[5:])), l, 9)
    if name in MARKS: return mark(k, *MARKS[name], big=a == 'big')
    if name == 'nest': return nest()
    if k == 'gust': return rooted(shown_(lambda c: colony.gust(c, 0, 0, 0, 1, 100 if a else 60, bool(a)), l, 10, w), f, 50 if a else 30)
    if k == 'fire': return rooted(breath(l, f, bool(a)), f, 42 if a else 22)
    if k == 'smoke': return smoke(9 if a else 5)
    if k == 'mote': return motes(l)
    return cracked(a, l)
