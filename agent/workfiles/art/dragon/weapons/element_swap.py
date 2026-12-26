# element_swap.py: twister.py's clips run as they are, only the matter of the wind is another. run(fn, L, kit): every wind class and wind function of the three old files
# is swapped for one that steps like the old one (same place, same draws from random) and lets the kit draw. used by element.py; proof: scratch/dragon/weapons/element/equal.py
import sys
import strip, twister_moves as TM, twister_play as TP, twister_ruff as TR
from arena import *
OLD = (TM, TP, TR); NAMES = {m.__name__ for m in OLD}; KIT = [None]
class Null:
    def put(s, *a, **k): pass
    flat = over = put
NULL = Null()
def turned(s, t):                               # one frame of the old band: how far each has come
    if isinstance(s, TR.Load):
        for e in s.E: e[0] += s.v * e[2]; e[4] += 1
    elif isinstance(s, TM.Ring):
        for i in range(3): s.on[i] = max(0, min(1, s.on[i] + (.09 if i < s.goal else -.09)))
        for e in s.riders: e[1] += .19 * e[3]
    else: s.step()
def own(old, what):
    def draw(s, sc, t): turned(s, t); getattr(KIT[0], what)(s, sc, t)
    return type('E' + old.__name__, (old,), dict(draw=draw, eye=what == 'storm'))
def quiet(c, d):                                # what the old one still draws from random later on, unseen
    def q(sc, t): n = len(c.bits); d(NULL, t); del c.bits[n:]
    return q
def instead(old, what):
    def f(c, *a, **k): n, m = len(c.each), len(c.bits); old(c, *a, **k); c.each[n:] = [quiet(c, d) for d in c.each[n:]]; del c.bits[m:]; getattr(KIT[0], what)(c, *a, **k)
    return f
class Field(Stage):
    def __init__(s, *a, **k): super().__init__(*a, **k); KIT[0].c = s; s.each.append(KIT[0].tick)
    def burst(s, kind, x, y, up=12, n=12, power=2.4, way=None, *a, **k):
        m = len(s.bits); super().burst(kind, x, y, up, n, power, way, *a, **k)
        if kind in ('ember', 'dirt', 'stone') and sys._getframe(1).f_globals['__name__'] in NAMES: del s.bits[m:]; KIT[0].spray(kind, x, y, up, n, power, way)
class Taken(TM.Ride):
    def __init__(s, c, w, foe, *a, **k): super().__init__(c, w, foe, *a, **k); KIT[0].takes(foe, w)
    def let(s, *a, **k): super().let(*a, **k); KIT[0].lets(s.foe)
SWAP = dict(Stage=Field, Ride=Taken, Whirl=own(TM.Whirl, 'whirl'), Storm=own(TM.Storm, 'storm'), Ring=own(TM.Ring, 'ring'), Bore=own(TR.Bore, 'bore'), Load=own(TR.Load, 'wheel'),
    burnt=instead(TM.burnt, 'mark'), scuffed=instead(TM.scuffed, 'scuff'), waft=instead(TM.waft, 'waft'), puffs=instead(TR.puffs, 'puffs'), licks=lambda *a, **k: KIT[0].licks(*a, **k), swath=lambda me, name, *a, **k: KIT[0].swath(me, name))
def run(fn, L, kit):
    was = [(m, n, getattr(m, n)) for m in OLD for n in SWAP if hasattr(m, n)]; say = strip.say; KIT[0] = kit; kit.film = fn.__name__
    for m, n, _ in was: setattr(m, n, SWAP[n])
    strip.say = lambda text='': say(kit.SAYS.get(text, text))
    try: return fn(L)
    finally:
        for m, n, v in was: setattr(m, n, v)
        strip.say = say; KIT[0] = None
