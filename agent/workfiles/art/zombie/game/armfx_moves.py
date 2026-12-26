# armfx_moves.py: what his own far arm leaves where it strikes, by its level, for game.py; all round their own middle, no clock but their own (arm.py clap, palm_, rut; armheavy.py crater)
# clap: five fingers thrown open along the blow, at the foe where it was hit (light; shoulder, head: where the hand hangs); smash: the heavy's, downward, bigger by .15 for each step the hand hung higher (the game
# keeps to one); hurled: level 3, he brings one down behind him. palm, palmbig (hurled): the hand it leaves in the turf, flat, 42 frames; crater: the turf broken where a foe was driven in, flat; rut: the
# fingers' tracks, 6 px, under what is dragged or crawls every 4 frames, flat, 34 frames. sparks, splinters, dust, clods: the game's
from game import *
import arm as A, armheavy
from himfx_moves import turned_
from spadefx_moves import stage_, shot, phases
NAMES = ('clap', 'smash', 'hurled', 'palm', 'palmbig', 'crater', 'rut1', 'rut2'); ONLY = dict(smash=('right',), crater=('right',))
DEG = dict(right=0, down=90, up=-90); FADE = (0, 3, 9, 16, 20, 24, 28, 32, 36, 39, 42)
def moves(name, f, level):
    L = level; way = -1 if f == 'left' else 1
    if name in ('hurled', 'palmbig') and L < 3: return []
    c, me = stage_(L, 4 + (name[-1] == '2')); c.each.clear()
    if name in ('clap', 'smash', 'hurled'):
        A.clap(c, 88, 50 - 2, -2, L, 90 if name == 'smash' else DEG[f], dict(clap=.8, smash=1.15 + .15 * L, hurled=1.35)[name]); n = {1: 5, 2: 6, 3: 8}[L]; return phases(range(n + 1), lambda t: shot(c, t))
    if name[:4] == 'palm': A.palm_(c, 88, 50, L, DEG[f], 1.1 if name == 'palm' else 1.4); return phases(FADE, lambda t: shot(c, t), 'flat')
    if name == 'crater':
        armheavy.crater(c, 88, 49, L); return phases((0, 4, 10, 18, 24, 30, 36, 42, 48, 54, 60), lambda t: shot(c, t, True), 'flat')
    A.rut(c, 88, 50, L); return phases((0, 14, 18, 22, 26, 30, 34), lambda t: turned_(shot(c, t), f), 'flat')
