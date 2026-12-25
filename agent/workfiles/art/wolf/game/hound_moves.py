# hound_moves.py: one wolf of the pack for game.py (pack.py Hound), a sprite of its own, its feet = the cell's. whole: the grass that hides its legs, the blades and the prints are the game's.
# a name ends in which wolf it is, SIZES. _slant: down = towards us and right, up = away and right. layers: blink (its eyes shut), fray (level 3, its dark licks out of the ground, stands on
# the turf, never sunk with it), torn (the leap's smear, under it)
from game import *
import pack as K, types
import numpy as np
SIZES = {1: (100,), 2: (108, 100), 3: (112, 98, 104)}
KINDS = ('run', 'run_slant', 'walk', 'walk_slant', 'watch', 'leap')
NAMES = tuple(f'{k}{n}' for n in range(3) for k in KINDS)
YAW = dict(right=90, down=0, up=180); SLANT = dict(down=45, up=135); SINK = 6
def seen_(level, q): how, yaw, i, jaw, low, big, _ = q; return K.hound(level, yaw, how, i, jaw, low, big)
def wear(level, q, f, pose):
    def draw(px, F, S, dep):
        got, eyes, nose, mouth = seen_(level, q); px.clear(); px.update(got); o = S(V(0, 0, 0)); M = [[S(V(*e))[a] - o[a] for e in ((1, 0, 0), (0, 1, 0), (0, 0, 1))] for a in (0, 1)]
        for n in ('rh', 'lh', 'mouth', 'nape', 'tail', 'rs', 'ls'): x, y = nose if n == 'nape' else mouth; setattr(F, n, V(*np.linalg.lstsq(np.array(M), np.array([x - o[0], y - o[1]]), rcond=None)[0]))      # the marks: mouth is between its teeth, nape its nose
    return None, draw
def finish(px, k, f, level, at):
    how, yaw, i, jaw, low, big, t = k.kit[1]; got, eyes, _, _ = seen_(level, k.kit[1]); L = {'': px}; r = math.radians(yaw); v = 9 if how == 'leap' else 5
    h = K.Hound.__new__(K.Hound); h.__dict__.update(lv=level, n=SIZES[level].index(big), c=types.SimpleNamespace(t=t), x=t * v, vx=v * math.sin(r), vy=v * math.cos(r) * .5, v=v, streak=1.35, lift=9)
    if eyes: L['blink'] = {q: 'k' for q in eyes if q in px}
    if how == 'run' and level == 3: low_ = [x for (x, y) in px if y <= -SINK]; L['fray'] = K.Hound.fray(h, px, min(low_), max(low_))
    if how == 'leap': L['torn'] = {q: c for q, c in K.Hound.torn(h, px).items() if q not in px}
    return L
WEAR['hound'], FINISH['hound'] = wear, finish
@functools.lru_cache(maxsize=None)
def moves(name, f, level):
    kind, n = name[:-1], int(name[-1])
    if n >= len(SIZES[level]): return []
    yaw = (SLANT if kind.endswith('slant') else YAW).get(f); big = SIZES[level][n]
    if yaw is None or kind in ('leap',) and f != 'right': return []
    if kind[:3] == 'run': S_ = [('run', yaw, i, 0, 0, big, i * 2 + 1) for i in range(6)]; ticks = 3
    elif kind[:4] == 'walk': S_ = [('stand', yaw, i, 0, .5, big, 0) for i in range(4)]; ticks = 6
    elif kind == 'watch': S_ = [('stand', yaw, 0, 0, low, big, 0) for low in (-.7, -.3, 0)]; ticks = 8
    else: S_ = [('leap', yaw, 0, jaw, 0, big, t) for jaw, t in ((0, 2), (0, 4), (.5, 6), (.5, 8), (1, 10), (1, 12), (.25, 14))]; ticks = 2
    fr = [Frame(P(), ticks, kit=('hound', q)) for q in S_]
    if kind == 'leap': fr[-1].hit = 'shut'
    return fr
