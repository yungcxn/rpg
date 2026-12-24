# claws_moves.py: the claws' moves for game.py: the beast rises (claws.py b) with the last rake (lastclaw.py), run by their own scripts on a stage nobody
# draws. he stands at three heights: on all fours, half risen, upright. a landed light lifts him one: its end is _rise, a miss ends in _miss
from game import *
import claws, lastclaw as L, base_moves as base
from claws import UP, aloft, mir, rises, SWAT_W, SWAT
STANDS = ('', 'half_', 'up_')
NAMES = ('idle', 'walk', 'run', 'dash', 'land', 'halt', 'hurt', 'tired', 'half_idle', 'half_walk', 'up_idle', 'up_walk', 'light1', 'light1_rise', 'light1_miss', 'light2', 'light2_rise', 'light2_miss', 'light3', 'light3_end',
    'held', 'half_held', 'up_held', 'last', 'last_rise', 'last_miss', 'fall', 'half_fall', 'up_fall', 'rear', 'half_rear', 'swat1', 'swat2')
CL = ((.5, 'k', 1), (.5, 'k', 1))
class Paws(claws.Claws):
    """no sparks, no grass: those are the game's. at rest level 2 drums with its claws, over level 3's a light runs, both in step with his breath"""
    def __init__(s, *a, **k): super().__init__(*a, **k); s.quiet = True; s.h = 0
    def tick(s):
        t = s.c.t; low = s.calm and s.h == 0 and s.p is s.rest and not s.vx; q = t % 48; s.drum = q // 4 + 1 if low and s.level == 2 and q < 12 and q % 4 < 2 else 0
        if s.calm and s.level == 3 and q % 24 == 5: s.gleam, s.lit_ = t, ('r', q // 24)
        super().tick()
    floor = property(lambda s: 30 if s.dir == 'down' else 4)
    def ribbons(s, h, *a, **k):                     # seen from the front or behind the claws fan along the blow, from a point at his back, not from the shoulder: the hand passes that
        T = [q for q in s.trail if h in q[5] and s.c.t - q[6] < 4]
        if s.dir == 'right' or len(T) < 3: return super().ribbons(h, *a, **k)
        i = 3 if h == 'r' else 4; ys = [q[i][1] - q[2] + s.lift for q in T]; o = (0, min(ys) - 15 if s.dir == 'down' else max(ys) + 15); at = s.at; s.at = lambda n='rh': o if n in ('rs', 'ls') else at(n)
        try: return super().ribbons(h, *a, **k)
        finally: del s.at
@functools.lru_cache(maxsize=None)
def worn(level, drum):
    m = Paws(Stage(8, 8), 0, 0, level); m.drum = drum; return (lambda B, F: m._grow(B, F, m)), (lambda px, F, S, dep: m._ink(px, F, S, dep, m))
WEAR['claws'] = lambda level, drum, f, pose: worn(level, drum)
def capture(level, script, f='right'):               # game.capture, with his smears and the light on his claws. the skeleton is built, no px
    c = Stage(176, 100); me = Paws(c, 80, 62, level, f); out = []; a, b = dict(right=(1, 0), down=(0, 1), up=(0, -1))[f]; beast.DRY = []
    for _ in script(me):
        x, y = me.lastx, getattr(me, 'lasty', me.y); me.drum = 0; me.tick(); me.lasty = me.y; r, l = (ink(q) if q else {} for q in (me.ribbons('r'), me.ribbons('l')))
        out.append(Frame(Pose(me.live()), 2, me.breath, CL, round(me.lift), (me.x - x) * a + (me.y - y) * b, kit=('claws', me.drum), over=me._gleam(me), smear=(l, r) if f == 'right' else tuple({q: v for q, v in {**l, **r}.items() if (q[1] < -8) == up} for up in (True, False)) if f == 'down' else ({**l, **r}, {}))); c.t += 1
    beast.DRY = None; return out
def at(h, gen):                                      # he stands at height h, then gen
    def s(me): rises(me, h); me.h = h; me.p = me.rest; yield from gen(me)
    return s
def after_(pose, h, *keys):                          # out of the last pose of a blow into the stand at h
    def s(me): rises(me, h); me.p = pose; yield from me.play(*keys, Key(me.rest, 5, 0, 'both')); me.calm = True
    return s
def fwd(me, d): return dict(right=(d, 0), down=(0, d), up=(0, -d))[me.dir]
def swat(W, S, h):                                   # claws.tall and swat2: a step upright with the paw drawn back, and the blow
    def s(me):
        yield from me.go(*fwd(me, 8), 1.6, hold=dict(tilt=-46, rh=W.rh, lh=W.lh, twist=W.twist, pitch=14, mane=2, hip=(0, 1, 2), chest=(0, 1, 2), jaw=.4), turn=False)
        yield from me.play(Key(W, 3, 0, 'both'), Key(S, 3, 6, 'line', h), Key(S, 3, 1), Key(UP[2], 3, 0, 'both'))
    return s
RUNGS = dict(light1=(0, (L.LEG_W, claws.LEG, claws.LEG_E), 'r'), light2=(1, tuple(map(mir, (claws.BEL_W, claws.BEL, claws.BEL_E))), 'l'))
def blow(W, S, E, h):
    def s(me): yield from me.play(Key(W, 6, -3, 'both')); yield from me.play(Key(S, 2, 6, 'line', h)); yield from me.play(Key(E, 2, 2, 'out', h), Key(E, 2, 1))
    return s
def top(me): yield from me.play(Key(claws.TOP_W, 7, -2, 'both'), Key(claws.TOP_M, 1, 3, 'line', 'rl'), Key(claws.TOP, 2, 5, 'line', 'rl')); yield from me.play(Key(claws.TOP, 4, 0))
def rake(me): me.p = L.LAST_W; yield from me.play(Key(L.LAST_M, 2, 6, 'line', 'r'), Key(L.LAST_S, 2, 3, 'line', 'r')); yield from me.play(Key(L.LAST_E, 3, 1, 'out', 'r'), Key(L.LAST_E, 6))
def sink(me): yield from L.held(me, L.LAST_W, 7)
def rear(me): rises(me, 2); yield from me.play(Key(UP[2], 5, 0, 'both')); me.calm = True
HIT = dict(light1=7, light2=7, light3=9, last=3, fall=None, half_fall=None, up_fall=None, swat1=10, swat2=10)      # the frame it lands on; a fall on the frame he is down
SCRIPT = {**{n: at(h, blow(*W, r)) for n, (h, W, r) in RUNGS.items()}, 'light3': at(2, top), 'last': at(0, rake), 'swat1': at(2, swat(SWAT_W, SWAT, 'r')), 'swat2': at(2, swat(mir(SWAT_W), mir(SWAT), 'l')),
    **{f'light{i + 1}_{w}': after_(RUNGS[f'light{i + 1}'][1][2], h) for i in (0, 1) for w, h in (('rise', i + 1), ('miss', i))}, 'light3_end': after_(claws.TOP, 2), 'last_rise': after_(L.LAST_E, 2), 'last_miss': after_(L.LAST_E, 0),
    **{STANDS[h] + 'held': at(h, sink) for h in range(3)}, **{STANDS[h] + 'fall': at(h, lambda me: claws.crash(me)) for h in range(3)}, 'rear': at(0, rear), 'half_rear': at(1, rear)}
def idle(h, level, f): return capture(level, at(h, lambda me: (me.mind.update(w=24), me.stand({1: 48, 2: 144, 3: 48}[level]))[1]), f)
def held_up(G, h): k = aloft(h); return [{**g, **k, 'hip': tuple(a + b for a, b in zip(g['hip'], UP[h].hip)), 'chest': tuple(a + b for a, b in zip(g['chest'], UP[h].chest))} for g in G]
@functools.lru_cache(maxsize=None)
def moves(name, f, level):
    if name.endswith('idle'): return idle(STANDS.index(name[:-4]), level, f)
    if name.endswith('walk'): h = STANDS.index(name[:-4]); fr = base.gait(held_up([base.longer(g) for g in WALK], h), base.STEPS, f, level, False, (0, .5))
    elif name in base.NAMES: fr = [copy.copy(k) for k in base.moves(name, f, level)]
    else:
        fr = capture(level, SCRIPT[name], f)
        if name in HIT: i = HIT[name]; i = next(j for j in range(1, len(fr)) if fr[j - 1].lift and not fr[j].lift) if i is None else i; fr[i].hit = name.split('_')[-1]
        return fr
    for k in fr: k.cl, k.kit = CL, ('claws', 0)
    return fr
def prove():                                         # frame for frame the poses of the picked clips' own scripts
    def poses(fr): return [(k.pose.key(), k.lift, round(k.go, 2)) for k in fr]
    for l in (1, 2, 3):
        for n, end, h in (('light1', '_miss', 0), ('light2', '_miss', 1), ('light3', '_end', 2)): print(n, l, 'same' if [q[1:] and (q[0][:-1], *q[1:]) for q in poses(capture(l, at(h, lambda me: claws.rung(me))))] == [(q[0][:-1], *q[1:]) for q in poses(moves(n, 'right', l)) + poses(moves(n + end, 'right', l))] else 'DIFFERS', end='; ')
        a, b = poses(capture(l, at(0, L.last))), [q for n in ('held', 'last', 'last_miss') for q in poses(moves(n, 'right', l))]; print('last', l, 'same' if [(q[0][:-1], *q[1:]) for q in a] == [(q[0][:-1], *q[1:]) for q in b] else f'DIFFERS {len(a)} {len(b)}')
