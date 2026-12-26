# candlefx_moves.py: what the candelabra leaves for the game to lay, by its own level, for game.py, all round their own middle or foot. lump0 1 2: a lump of burning wax, as it flies, on a foe, in the grass (stander.py clump; a
# tongue of 9 px stands on it); crust: what falls off cold, flat, 40 ticks; pillar: a fire that goes up (candlelights.py pillar), 17 frames, its lift in it; bang: the heavy with more than half its heat (scene.py bang), 9
# frames, at the most of it (hot .88; colder it is up to a tenth smaller); burnt0: the grass under one fire (bed), burnt1: under the heavy's, flat, the last 26 frames it closes. fires are tongues of fire_moves.py; soot,
# embers, crumbs and the grass that is lit up are the game's
from game import *
import candlelights as CL, stander as S
from doorfx_moves import phases, shot, stage_
from tallow import flame
NAMES = ('lump0', 'lump1', 'lump2', 'crust', 'pillar', 'bang', 'burnt0', 'burnt1'); ONLY = {n: ('right',) for n in NAMES}; HEAT = .88
def lump(L, seed):
    r = 2.3 + .4 * L; px = {(a, b): S.LUMP[L][0] if a + b < 0 else S.LUMP[L][1] for a in range(-4, 5) for b in range(-3, 4) if math.hypot(a, b * 1.25) < r + (noise2(a, b, seed) - .5)}; px[1, round(r)] = S.LUMP[L][1]; return ink(px)
def pillar(L):
    out = []
    for k in range(17): t = k / 17; h = 30 * (1 + .12 * L) * math.sin(min(1, t * 1.9) * math.pi / 2) * (1 if t < .5 else 1 - (t - .5) * 1.2); up = round(max(0, t - .45) * 40); out.append(Frame({'': {(x, y - up): c for (x, y), c in ink(flame(max(4, h), 4.2 * (1 - .6 * t), .05, k + 5, S.HOT[L], 5)).items()}}))
    return out
def moves(name, f, level):
    if name[:4] == 'lump': return [Frame({'': lump(level, 3 + 7 * int(name[4]))}, 60)]
    if name == 'crust': return [Frame({'': ink({(a, b): S.LUMP[level][1] if b else S.LUMP[level][0] for a in range(-2, 3) for b in range(2) if abs(a) < 2 + b})}, 40, hit='flat')]
    if name == 'pillar': return pillar(level)
    c, me = stage_(level, 4 + level); c.t = 0
    if name == 'bang':
        c.scorch = c.lit = c.thud = c.burst = c.puff = lambda *a, **k: None; n = len(c.each); c.bang(88, 50, .45 + .5 * HEAT, 4); return [Frame({'': px}) for t in range(9) for px in (shot(c, t),) if px]
    r, life = (4.5, 70) if name == 'burnt0' else (12 + 12 * HEAT + 2 * level, 66); c.scorch(88, 50, r, life); a = life - 26; return phases((0, a, a + 4, a + 8, a + 12, a + 16, a + 21, life), lambda t: shot(c, t))
