"""the Frost Antlers, round 4 (chapter 8): rime.py with a new side, edge, his pick. nothing of it stands ahead of his eye. front, back and play are rime's"""
import rime_horn
from rime_horn import SIDE, SET
SIDE['edge'] = {
    1: [[(0, 0, 1.6), (-3, -6, 1.4), (-5, -12, 1.1), (-9, -19, .5)], [(-2, -4, 1), (0, -9, .8), (0, -14, .5)], [(-4, -9, 1), (-9, -11, .8), (-12, -16, .5)]],
    2: [[(0, 0, 2), (-4, -9, 1.7), (-8, -19, 1.2), (-14, -30, .5)], [(-2, -4, 1.3), (3, -10, 1), (3, -19, .5)], [(-5, -10, 1.1), (-14, -12, .9), (-20, -19, .5)], [(-7, -16, 1), (-3, -23, .8), (-5, -31, .5)], [(-10, -22, .9), (-17, -24, .7), (-22, -29, .5)]],
    3: [[(0, 0, 2.4), (-5, -10, 2), (-10, -23, 1.5), (-19, -37, .5)], [(-2, -5, 1.5), (3, -12, 1.1), (3, -23, .5)], [(-6, -12, 1.3), (-16, -15, 1), (-23, -24, .5)], [(-8, -18, 1.3), (-3, -26, 1), (-6, -38, .5)], [(-3, -6, 1.1), (-13, -6, .8), (-20, -11, .5)], [(-12, -27, 1), (-21, -29, .8), (-27, -35, .5)], [(-3, -26, .8), (3, -30, .7), (4, -35, .5)]]}
SET['edge'] = dict(near=(-3, 2), far=(2, -1), turn=-7, coat=.42, thin=.72)
NOD = 8.
def lean(s):                                         # a low head alone lays them no further ahead than a nod: they come down with the blow (smearing), stay down till he lifts his head, never in the crouch before it
    m = s.me.live(); full = s.tilt + 4.5 * max(-2, m['head'][1]) + 1.5 * m['nod']; s.down = getattr(s.me, 'smearing', False) or getattr(s, 'down', False) and full > NOD; return full if s.down else min(full, NOD)
rime_horn.Rime.lean = lean
import rime, frost_levels, frost_play
from rime_play import played
PICK = 'edge'; SETS = ('edge',)
SCENES = {**{f'arms_{k}': rime.arms(k) for k in SETS}, **{f'grow_{k}': rime.grow(k) for k in SETS}, **{n: played({**frost_levels.LEVELLED, **frost_play.PLAYS}['a_' + n], PICK) for n in ('light', 'heavy', 'big', 'fight')}}
LEVELS = dict(big=(2,), fight=(3,))
