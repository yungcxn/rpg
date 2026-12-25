"""treefx.py: what the tree leaves, out of the picked clips' own drawing (tree.py dent, clap, wood, Rock, hand, furrow, CROW), as clawfx.py's sheet: treefx_<level>.png,
.txt; tight.py treefx_1 treefx_2 treefx_3 after it. dents<n>: wood on the ground, small to big; clap<n>: the burst of a blow; trench<n>: the ball as it rolls, by its load;
rock<n>: a lump turning in the air; chip<n>: a splinter turning; hand: roots out of the turf (level 3); crow_*: sits, wings up, mid, down, facing left"""
from game import *
import clawfx, tree
from types import SimpleNamespace as NS
def quiet(c): c.bit = lambda *a, **k: None; c.dust = c.puff = c.thud = c.bit; return c
def turned(px, a):
    ca, sa = math.cos(a), math.sin(a); o = {}
    for x in range(-12, 13):
        for y in range(-12, 13):
            q = px.get((round(x * ca + y * sa), round(-x * sa + y * ca)))
            if q: o[x, y] = q
    return o
def rows(l):
    for i, size in enumerate((.45, .75, 1.0, 1.25)):
        random.seed(40 + i); c, shot = clawfx.tape(); tree.dent(quiet(c), 0, 0, l, size); yield f'dents{i}', 'right', clawfx.gone(shot(0), i * 5 + 3)
    for i, size in enumerate((.55, .9, 1.2)):
        random.seed(50 + i); c, shot = clawfx.tape(); tree.clap(quiet(c), 0, -3, 0, l, size); yield f'clap{i}', 'right', clawfx.shots(c, shot, 6)
    for i in range(4):
        random.seed(60 + i); c, shot = clawfx.tape(); tree.furrow(quiet(c), 0, 0, 1.4 + .5 * i, 36, 6); px = shot(0); yield f'trench{i}', 'right', clawfx.gone(px, i + 21)
        for f in ('down', 'up'): yield f'trench{i}', f, clawfx.gone({(y, round(x * .75)): v for (x, y), v in px.items()}, i + 21)
    for i, r in enumerate((2.8, 3.6, 4.6)):
        c, shot = clawfx.tape(); random.seed(70 + i); me = NS(level=l); k = tree.Rock(quiet(c), me, 0, 0, 90, 0, 0, r, 40); k.vx = k.vy = k.vu = k.g = 0; k.sd = 3 * i + l + 1; yield f'rock{i}', 'right', clawfx.shots(c, shot, 14)
    for i in range(3): w = tree.wood(l, 4 + i * 2, random.Random(80 + i)); yield f'chip{i}', 'right', [(ink(turned(w, j * math.pi / 4)) if l > 1 else turned(w, j * math.pi / 4), 3) for j in range(8)]
    if l == 3:
        c, shot = clawfx.tape(); random.seed(90); tree.dent = lambda *a, **k: None; tree.hand(quiet(c), 0, 0, 3, 1, .9, 9); yield 'hand', 'right', clawfx.shots(c, shot, 20)
        for k in ('sit', 'up', 'mid', 'down'): yield f'crow_{k}', 'right', [(tree.CROW[k] if k == 'sit' else ink(tree.CROW[k]), 4)]
if __name__ == '__main__': [clawfx.sheet(l, rows, 'treefx') for l in (1, 2, 3)]
