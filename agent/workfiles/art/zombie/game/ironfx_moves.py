# ironfx_moves.py: what the irons leave, by their level, for game.py; all round their own middle, no clock but their own (irons.py blow, scar)
# blow0 to 3: they meet a foe, by heat, along the blow to the right, laid half way to it, 8 up; two of each, a and b, so that no two in a row are alike; slam0 to 3: a heavy comes down, by heat; fly: let go
# hole0 to 3, holefly: what a heavy leaves in the turf by heat, flat, 46 frames, the grass closes it. splinters, sparks, stones, dust, embers and the smoke of 3: the game's
from game import *
import irons as I
from spadefx_moves import stage_, shot, phases
NAMES = (*(f'blow{h}{k}' for h in range(4) for k in 'ab'), *(f'slam{h}' for h in range(4)), 'fly', *(f'hole{h}' for h in range(4)), 'holefly'); ONLY = {n: ('right',) for n in NAMES}
AGES = (0, 1, 2, 3, 5, 8, 12, 18, 22, 26, 30, 34, 38, 42, 46)
class Told:                                          # what blow and scar want to know of the irons
    def __init__(s, c, level, heat): s.c, s.level = c, level; s.load = lambda: 0; s.load.heat = heat
def size_(name, L):
    if name[-3:] == 'fly': return 1.2 + .15 * L
    h = int(name[4]); return 1 + .35 * h if name[:4] in ('slam', 'hole') else .8 + .25 * h if L < 3 else .8 + .12 * h
def moves(name, f, level):
    L = level; heat = 2 if name[-3:] == 'fly' else int(name[4]); c, me = stage_(L, 4 + 3 * (name[-1] == 'b') + heat); q = Told(c, L, heat); size = size_(name, L)
    if name[:4] == 'hole': r = 8 + 4 * L if name == 'holefly' else (6 + 3 * L) * size ** .7; I.Irons.scar(q, 88, 50, r); return phases(AGES, lambda t: shot(c, t, True), 'flat')
    I.Irons.blow(q, 88, 54, 0, 1, size); n = {1: 4, 2: 5, 3: 6}[L]; c.puffs = []; return phases(range(n + 1), lambda t: shot(c, t))
