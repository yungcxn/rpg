# tellyfx_moves.py: what the old screen's blow throws out and what it and who comes out of it leave in the ground, by the set's level, for game.py. all round their own middle, no clock but their own
# picture1 2 3: heavy tapped, on heavy's hit: the face jumps out of the glass, flat, in lines, 22 frames, wider and torn, till it is only lines; level 1 one of them, 2 two, 3 three, 8 frames apart, the second
#   and third aside by .22 of 26 px, left and right. go: ahead of where the set landed (up and down the game takes .6 of it), 2 px over the ground; hits who it passes for 16 frames, 9 px aside. up: it is seen
#   from its back: W and l are g (BACK)
# crater: where a corner of it went in, flat, 60 frames. scrape1 2 (2: level 3's other hand): what its fingers tear, flat, 40 frames, the hand at 0, 0 when it comes down. print1 2 3: a foot of the one, her and the
#   black one, flat, 40 frames: under each foot that comes down (tellymix.py Runner.step says when). all drawn right, down, up
from game import *
from telly import pic
from tellyout import scrape
from tellymix import paw_
from tellycable import crater
from himfx_moves import turned_
from spadefx_moves import stage_, shot, phases
BACK = dict(W='g', l='g'); NAMES = ('picture1', 'picture2', 'picture3', 'crater', 'scrape1', 'scrape2', 'print1', 'print2', 'print3'); ONLY = dict(picture1=('right',), picture2=('right',), picture3=('right',))
def picture(L, i, n=22):                              # tellycable.py picture, its own px
    seed = (7, 19, 31)[i]; size = 1 + .12 * i; out = []; way = lambda k: round(4 + (32 + 5 * L) * EASE['out'](k / n))
    for k in range(n):
        q = k / n; z = (1.0 + .2 * L) * size * (.6 + .75 * EASE['out'](q)); h, w = 12.5 * z, 14.5 * z; px = {}
        for v in range(round(h)):
            tear = noise2(v // 2, k // 2, seed); off = round((tear - .5) * (2 + 22 * max(0, q - .5)) * (1 if tear > .3 else .2))
            if noise2(v // 2, seed, 5) < (q - .55) * 2.2 or v % 3 == 2 and q > .55: continue
            for u in range(-round(w / 2), round(w / 2) + 1):
                a, b = u / z, v / z
                if abs(a) > 6 and (b < 1.4 or b > 11): continue
                px[u + off, -v] = pic(a, b, k + v, 'near')
        px = ink(px) if q < .6 else px; out.append(Frame({'': px} if px else {}, 2, go=way(k) - (way(k - 1) if k else 0), hit='' if k else 'jumps'))
    return out
def moves(name, f, level):
    L = level; n = int(name[-1]) if name[-1].isdigit() else 0
    if name[:7] == 'picture': return picture(L, n - 1) if n <= L else []
    if name == 'scrape2' and L < 3 or name[:5] == 'print' and n != {1: 1, 2: 2}.get(L, n): return []
    c, me = stage_(L, 7 + n); c.each.clear()
    if name == 'crater': crater(c, 88, 50, L); ages = (0, 40, 43, 46, 49, 52, 55, 58, 60)
    elif name[:6] == 'scrape': scrape(c, 88, 50, L, 6 + 2 * L if n == 1 else 9, 1); ages = (0, 24, 27, 30, 33, 36, 40)
    else: paw_(c, 88, 50, 1, n); ages = (0, 26, 29, 32, 35, 38, 40)
    return phases(ages, lambda t: turned_(shot(c, t), f), 'flat')
