# him_moves.py: his body without a weapon, for game.py: the picked moves (../night/going.py), both coats of a frame: him by day, 'white' the one of the night, the same px in both.
# marks: near and far, the knuckles; s0 .. the stars that come out on him at dusk, in their order (../night/stars.py): the first AT_REST[..] of him with his cloak shut, as picked, from
# OPEN on those of his open wings, only while they are. each sits on a part of him (../night/carried.py). hit: step, land, skid, go and wake are where grass and dust come from
import functools, os, sys
from game import *
sys.modules.pop('kit', None)                         # the fights' kit; the night has one of its own
sys.path.insert(0, os.path.join(MINE, 'night'))
import night, going, carried
NAMES = going.NAMES; OPEN = 24
COAT = {}
for _c in ('violet', 'white'): os.environ['COAT'] = _c; COAT[_c] = night.load('shroud.l1w')
def traced(F, i, level, facing):
    with carried.Trace() as t: px = going.drawn(COAT['violet'], F, i, level, facing)
    return px, t
@functools.lru_cache(maxsize=None)
def stars(facing, level):
    """[anchor ..] of him at rest, [anchor ..] of him in the air"""
    side = facing == 'right'; F = going.moves('idle', level); px, t = traced(F, 0, level, facing); dark = {p for p, c in px.items() if c in 'knp'}; rest = carried.scattered(dark, 11 * level + side); shut = [carried.hold(t, p) for p in rest]
    F = going.moves('skim', level); wings = []           # what lies bare in the air, seen at a beat up, one down and as he glides
    for i in (len(F) // 2, 7, 10, 4, len(F) - 9):
        px, t = traced(F, i, level, facing); at = [q for q in (carried.find(t, a) for a in shut + wings) if q]; dark = {p for p, c in px.items() if c in 'knp'}; wings += [carried.hold(t, p) for p in carried.scattered(dark, 23 * level + side, 8.5, at)]
    return shut, wings
def moves(name, facing, level):
    F = going.moves(name, level); shut, wings = stars(facing, level); assert len(shut) <= OPEN and len(wings) <= 64 - OPEN, (len(shut), len(wings)); out = []
    for i, k in enumerate(F):
        px, t = traced(F, i, level, facing); white = going.drawn(COAT['white'], F, i, level, facing); assert px.keys() == white.keys(); r = lambda q: (round(q[0]), round(q[1])); marks = {}
        for n in ('near', 'far'): marks[n] = r(t.curve['arm', n][-1])
        for n, a in [*enumerate(shut), *((OPEN + j, a) for j, a in enumerate(wings) if t.open > .3)]:
            at = carried.find(t, a)
            if at: marks[f's{n}'] = r(at)
        out.append(Frame({'': px, 'white': white}, k.ticks, marks, k.go, round(k.m['lift']), k.hit))
    return out
