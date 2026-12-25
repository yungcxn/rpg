# lurebeast_moves.py: the beast of the deep as rise() of lure.py moves it, and the greatest one of The Last One as bites() of lastone.py does, for game.py. a sheet of its own: it hits by itself,
# where his lamp is, and outlives his move. px round the middle of its hole. seen the same from every side; its back looks left, the game mirrors it.
# wider or higher than 80 px it lies in up to four pictures: <layer>, <layer>x right of it, y below it, xy both; all of one layer are one thing
# layers from the back: uground flat (the swelling turf, then the hole), uback what lies behind those in its mouth (z -.36 R - 1), body before them (z .36 R + .6), lip the torn sods before all
# marks: foe1..3 where a swallowed one's feet hang (his lift is in it), big where one too big hangs in the teeth, bait where the lamps ride
# bite: one came. feast: more than one, or a big one: a bigger beast. hold: the big one in its teeth, 16 frames round; gulp: it shuts, swallows, looks about, sinks; crush: before gulp, level 3 breaks him
from game import *
import lure as base, lastone as LO
from lurefx_moves import whole
from lure import BEAST, Beast, Lamp, Prey, rise
SIZE = {1: (1.0, 1.08), 2: (1.0, 1.16), 3: (.88, 1.0)}      # one, many. level 3 with one alone is new, all others as picked
SEED = 21; HOLD = 16; TAU = math.tau
NAMES = ('bite', 'bite_gulp', 'feast', 'feast_gulp', 'hold', 'hold_end', 'scar', 'feast_scar', 'great', 'great_hold', 'great_gulp', 'great_scar'); ONLY = {n: ('right',) for n in NAMES}
class Nobody(Alien):
    def draw(s, sc): pass
def make(c, x, y, level, f):
    me = Nobody(c, x, y, 'lampb', level, f); me.hidden = True; me.solid = False; lu = type('L', (), {})(); lu.l = level; lu.lamps = []; lu.blades = lambda *a, **k: None; lu.mote = lambda *a, **k: None; lu.orb = lambda *a: {}; c.lu = lu; c.on = dict(n=0, hit=0, show=0); c.gl = dict(x=0, y=0, r=300., deep=0); return me
def part(r, me):
    if r.name in ('Beast.draw', 'Great.draw') or isinstance(r.who, (Beast,)) or r.name.startswith('Beast') or r.name.startswith('Great'): return 'uground' if r.flat else 'uback' if r.z < 0 else 'lip' if r.z > r_(me) * .36 + 1 else ''
    return 'uveins' if r.name.startswith('veins') else None
def r_(me): b = getattr(me.c, 'beast', None); return b.R if b else 0
def marks(me):
    o = {}; c = me.c
    for j, q in enumerate(c.small): o[f'foe{j + 1}'] = q.x - me.x, q.y - q.lift - me.y
    for q in c.big_: o['big'] = q.x - me.x, q.y - q.lift - me.y
    L = c.lu.lamps
    if L and not L[0].hide: o['bait'] = L[0].x - me.x, L[0].y - L[0].up - me.y
    return {k: (round(x), round(y)) for k, (x, y) in o.items()}
def set_(me, n, big):
    c = me.c; random.seed(SEED); x, y = me.x, me.y; c.small = [Prey(c, x + d, y, 'collie') for d in ((0,), (-9, 9), (-12, 0, 12))[n - 1]] if n else []; c.big_ = [Prey(c, x, y, 'banger')] if big else []; [setattr(o, 'draw', lambda sc: None) for o in c.foes]
    for o in c.foes: o.seat = None
    if not c.lu.lamps: L = Lamp(0); L.x, L.y, L.up, L.out = x, y, 20, True; c.lu.lamps = [L]
class Bob:                                           # the lamps ride up on it, as bob() lets them
    def __init__(s, c): s.c = c; c.acts.append(s)
    def tick(s): L = s.c.lu.lamps[0]; L.up += ((L.want or 19) - L.up) * .45 if not L.hide else 0
    def draw(s, sc): pass
def script(n, big, size, hold=0, crush=False):
    def s(me):
        set_(me, n, big); Bob(me.c); yield from rise(me.c, me.c.lu.lamps[0], f=1, size=size, hold=hold, crush=crush); me.c.beast.on = False
    return s
def great(n, big, hold=0):
    def s(me):
        c = me.c; set_(me, n, big); c.lu.lamps[0].hide = True; Lm = c.lu.lamps; S = type('S', (), {})(); yield from LO.bites(c, S, me.x, me.y, 1, big_hold=hold, V=me.level == 3)
    return s
@functools.lru_cache(maxsize=None)
def run(kind, level, hold=0): 
    if kind == 'bite': g = script(1, False, SIZE[level][0])
    elif kind == 'feast': g = script(3, False, SIZE[level][1])
    elif kind == 'big': g = script(0, True, SIZE[level][1], hold)
    elif kind == 'crush': g = script(0, True, SIZE[level][1], hold, True)
    elif kind == 'great': g = great(3, False)
    else: g = great(0, True, hold)
    return film(make, g, level, 'right', part, marks, go=False)
def scar(level, R, life):
    def s(me): random.seed(SEED); base.scar(me.c, me.x, me.y, level, R, life); yield from wait(life)
    return film(make_scar, s, level, 'right', lambda r, me: 'uflat', go=False)
def make_scar(c, x, y, level, f): me = make(c, x, y, level, f); c.small, c.big_ = [], []; return me
def cp(fr): return [copy.copy(k) for k in fr]
def with_big(fr, own):                               # where one too big rides up between the jaws: his own way, not a small one's
    for k, o in zip(fr, own): k.marks = {**k.marks, **{n: q for n, q in o.marks.items() if n == 'big'}}
    return fr
def moves(name, f, level): return whole(made(name, level))
def made(name, l):
    up = 9 + (11 if l == 3 else 7)         # the frame it shuts, on it the hit
    if name in ('bite', 'feast'): return with_big(cp(run(name, l)[:up]), run('big', l, HOLD) if name == 'feast' else ())
    if name in ('bite_gulp', 'feast_gulp'): fr = cp(run(name.split('_')[0], l)[up:]); fr[0].hit = 'shut'; return fr
    if name == 'hold': return looped(l, 'big', 17, SIZE[l][1])
    if name == 'hold_end': return cp(run('crush', l, 1)[18:20]) if l > 1 else []      # opens once more and breaks him; then gulp
    if name in ('scar', 'feast_scar'): fr = scar(l, BEAST[l][4] * SIZE[l][name[0] == 'f'], 46)[::4]; [setattr(k, 'ticks', 8) for k in fr]; return fr
    if name == 'great_scar': fr = scar(l, BEAST[l][4] * LO.SIZE[l - 1], 34)[::3]; [setattr(k, 'ticks', 6) for k in fr]; return fr
    G = 8 + (11 if l == 3 else 9)
    if name == 'great': return with_big(cp(run('great', l)[:G]), run('greatbig', l, HOLD))
    if name == 'great_gulp': fr = cp(run('great', l)[G:]); fr[0].hit = 'shut'; return fr
    if name == 'great_hold': fr = run('greatbig', l, HOLD); return cp(fr[17:26] + fr[34:35])      # it shuts on him, shakes, opens once more; great_gulp comes next. level 3: with a big one great ends a frame sooner
def looped(l, kind, at, size):                       # hold of rise(): jaws and gills on one round of 16 frames; its shaking to and fro is the game's: 2.4 sin(.9 i) px, 9 frames of 16
    def s(me):
        c = me.c; set_(me, 0, True); b = Beast(c, me.x, me.y, 1, size); c.beast = b; b.seed = 0; b.up = b.hole = 1
        for i in range(HOLD): b.op = 29 + 3 * (i // 3 % 2) if i < 15 else 29; b.gill = .5 + .5 * math.sin(i * TAU / HOLD); o = c.big_[0]; o.grip = b; o.lift = b.high() + BEAST[l][0] * size * .5; yield
    random.seed(SEED); return film(make, s, l, 'right', part, marks, go=False)
