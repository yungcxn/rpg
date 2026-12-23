# draw.py: the knife thrower from the parts of ../../knife_thrower/figure.py -> cells.txt (change poses here)
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.dont_write_bytecode = True; sys.path.insert(0, os.path.join(D, '..', '..', 'knife_thrower'))
from figure import *
NAPE = '''
...knnkk...
.knnkknnkk.
knnkkkknnkk
knkkkkkkkkk
knkkkkkkkkk
okkkkkkkkko
okkkkkkkkko
.kkkkkkkku.
.ookkkkkou.
..oooouuu..'''
SPINE = '''
.sssssssss.
ssssssssWwo
ssssssWwwoo
sssssWwwsoo
.sssWwwsso.
.ssWwwssoo.
.sWwwsssoo.
..uuuuuww..'''
def nape(f, x, y): return f.grid(x - 5, y, NAPE)
def step(f, a, b, w=4): leg(f, (-w, -5 - a // 2), (-w, -3 - a)); return leg(f, (w - 1, -5 - b // 2), (w - 1, -3 - b))
def walk_d(i):
    f = step(Fig(), (0, 3)[i], (0, 0)[i]); u = i
    arm(f, (6, -12 - u), (8, -8 - u), (7 - 2 * i, -5 - u)); arm(f, (-6, -12 - u), (-9, -9 - u), (-11, -11 - u))
    f.grid(-5, -14 - u, CHEST); head(f, 0, -24 - u, False); return fan(f, -12, -13 - u, 132 + 4 * i, 5, 30)
def walk_r(i):
    f = Fig(); u = i; arm(f, (-4, -12 - u), (-6, -8 - u), (-5 + 4 * i, -5 - u))
    if i: leg(f, (-4, -6), (-8, -4)); leg(f, (1, -6), (4, -3))
    else: leg(f, (-3, -5), (-3, -3)); leg(f, (1, -5), (1, -3))
    torso(f, (-5, -14 - u), (3, -14 - u), (4, -10 - u), (3, -5 - u), (-4, -5 - u), strap=((-3, -14 - u), (3, -8 - u)))
    head(f, 0, -24 - u); arm(f, (0, -11 - u), (4, -8 - u), (8, -10 - u)); return fan(f, 10, -12 - u, 44 - 3 * i, 5, 30)
def walk_u(i):
    f = Fig(); u = i; fan(f, 12, -13 - u, 48 - 4 * i, 5, 30); arm(f, (6, -12 - u), (9, -9 - u), (11, -11 - u)); arm(f, (-6, -12 - u), (-8, -8 - u), (-7 + i, -5 - u))
    step(f, 0, (0, 3)[i]); f.grid(-5, -14 - u, SPINE); return nape(f, 0, -24 - u)
def wind_d():               # the fan gone over to the other shoulder, the body wound up behind it, low on wide legs
    f = Fig(); leg(f, (-6, -5), (-8, -3)); leg(f, (4, -5), (6, -3)); arm(f, (-6, -10), (-11, -8), (-9, -4))
    f.grid(-4, -12, CHEST); head(f, 1, -21, False); fan(f, 13, -15, 40, 5, 28); return arm(f, (-3, -8), (4, -7), (11, -13))
def wind_r():               # the fan swung back behind him, his weight on the hind leg
    f = Fig(); fan(f, -13, -14, 146, 5, 28); leg(f, (-3, -6), (3, -5), (7, -3)); leg(f, (-7, -6), (-8, -3))
    torso(f, (-10, -14), (-2, -14), (1, -10), (0, -5), (-8, -5), strap=((-8, -14), (0, -8))); arm(f, (-1, -11), (4, -9), (7, -12))
    head(f, -4, -23); return arm(f, (-7, -11), (-11, -9), (-13, -14))
def wind_u():
    f = Fig(); fan(f, -13, -15, 140, 5, 28); arm(f, (6, -10), (11, -9), (12, -13)); arm(f, (-5, -9), (-10, -8), (-12, -14)); leg(f, (-7, -5), (-9, -3)); leg(f, (4, -5), (6, -3))
    f.grid(-6, -12, SPINE); return nape(f, -1, -21)
def hit_d():                # all five let go: laid out over the front foot, the empty hand still down there
    f = Fig(); arm(f, (6, -11), (12, -12), (15, -8)); leg(f, (6, -7), (10, -5)); leg(f, (-4, -4), (-6, -1))
    f.grid(-5, -12, CHEST); head(f, -1, -19, False); return arm(f, (-6, -9), (-11, -6), (-10, 0))
def hit_r(): return heaved(True)
def hit_u():
    f = Fig(); arm(f, (5, -14), (12, -15), (11, -21)); arm(f, (-6, -11), (-12, -9), (-13, -4)); leg(f, (-4, -6), (-7, -3)); leg(f, (3, -7), (7, -5))
    f.grid(-4, -14, SPINE); return nape(f, 1, -24)
def fallen():               # on his back across the picture, one arm thrown out, a knife in the turf where it fell
    f = Fig(); arm(f, (3, -6), (7, -9), (12, -8)); f.bar(LEG, (-5, -4), (-11, -5), (-15, -3), w=4); f.bar(LEG, (-5, -3), (-12, -1), (-17, 0), w=4)
    f.grid(-19, -5, 'nn\nkk\nkk\nkk'); f.grid(-21, -1, 'nn\nkk\nkk'); torso(f, (-5, -7), (5, -8), (6, -1), (-5, 0), strap=((-4, -5), (4, -2)))
    g = [r for r in SIDE.replace('eoWko.', 'eokko.').split()]; w = max(map(len, g)); f.grid(6, -9, '\n'.join(''.join(g[w0][x] if x < len(g[w0]) else '.' for w0 in range(len(g))) for x in range(w - 1, -1, -1)))
    arm(f, (1, -3), (4, 1), (-1, 3)); return f
def blade(deg): return Fig().knife(round(-5 * math.cos(math.radians(deg))), round(5 * math.sin(math.radians(deg))), deg, 10, 5)
F = dict(walk1_d=walk_d(0), walk2_d=walk_d(1), wind_d=wind_d(), hit_d=hit_d(), walk1_r=walk_r(0), walk2_r=walk_r(1), wind_r=wind_r(), hit_r=hit_r(),
         walk1_u=walk_u(0), walk2_u=walk_u(1), wind_u=wind_u(), hit_u=hit_u(), dead=fallen(), fx_knife=flying(), fx_knife18=blade(18), fx_knife36=blade(36), fx_stuck=stuck(118))
F['fx_stuck'].grid(-4, 0, '...ww..\nuwkkkwu', line=False)
dump(__file__, F, 'made by draw.py: change the poses there')
