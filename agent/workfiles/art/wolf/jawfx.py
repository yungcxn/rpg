"""jawfx.py: what the iron jaw leaves, out of the picked clips' own drawing (muzzle.py rake, trap.py dents, skid), as clawfx.py's sheet: jawfx_<level>.png, .txt;
tight.py jawfx_1 jawfx_2 jawfx_3 after it. cut_*: its teeth on a body, by the way the bite went. dents<n>: where it shut on the ground, bigger with the notches let off;
skid, skid_far: two furrows of ripped sod behind him, down and up too. their green is the layer turf, as the claws'"""
from game import *
import clawfx, trap, muzzle
CUTS = dict(cut_aside=(10, .84), cut_over=(-60, .84), cut_under=(60, .84), cut_off=(0, .95), cut_down=(90, .9), cut_up=(-90, .9), cut_burst=(20, 1.2))
def quiet(c): c.bit = lambda *a, **k: None; c.dust = c.bit; c.thud = c.bit; return c
def rows(l):
    for i, (n, (ang, size)) in enumerate(CUTS.items()):
        random.seed(20 + i); c, shot = clawfx.tape(); muzzle.rake(quiet(c), 0, -3, 0, l, ang, size); yield n, 'right', clawfx.shots(c, shot, 5)
    for i, size in enumerate((.7, 1.02, 1.1, 1.18, 1.26)):
        c, shot = clawfx.tape(); trap.dents(quiet(c), 0, 0, l, size); c.t = 0; yield f'dents{i}', 'right', clawfx.gone(shot(0), i * 5 + 3)
    for n, size in (('skid', 1), ('skid_far', 1.6)):
        c, shot = clawfx.tape(); trap.skid(quiet(c), 0, 0, -1, round(20 * size), .8 * size); px = {(-x, y): v for (x, y), v in shot(0).items()}; px = {(-abs(x), y): v for (x, y), v in px.items()}; px = {(x, y): v for (x, y), v in px.items() if -x >= 7 * noise2(y, 5, 11)}      # torn off ragged where he left, no straight edge
        yield n, 'right', clawfx.gone(px, 11)
        for f, s in (('down', 1), ('up', -1)): yield n, f, clawfx.gone({(y, round(x * .75) * s): v for (x, y), v in px.items()}, 11)
if __name__ == '__main__': [clawfx.sheet(l, rows, 'jawfx') for l in (1, 2, 3)]
