# example.py: what a level set may do, every hook once, plain and ugly on purpose: not on the page. WOLF_LOOK=example python3 build.py show_levels
from scene import *
from beast import Form, V
FORM = {2: Form(1, m=0, coat=1, claw=2), 3: Form(1, m=.6, coat=1, claw=3)}      # body and coat of level 1 (no blue), bulk between, claws by level
mat('ridge', 'npb')                                 # a material of its own: tones dark to light
def mass(B, F, lv, i, P):                           # 3d masses, in every pose and facing; the same number of them for one lv and st
    n = P.st[0] if P.st else 0
    for q in F.back: B.tuft(q, F.D((0, -.6, 1)), 3 + lv + n, 1.6, 'ridge')
def colour(lv, st, i, facing, own, name, v, p, x, y):    # a px of him: name its part, v its light 0 to 1, p (out, fwd, up) its place on the body at rest, own() the coat's
    c = own(); return 'n' if name in ('leg', 'haunch') and c == 'w' and p[2] < 6 + 3 * lv else c
def head(px, view, jaw, lv, st):                    # {(x, y): letter} round the skull's middle, view front side back; E D ears, P Q crown (light, dark), k line. the face stays
    return {q: 'y' if c == 'i' else c for q, c in px.items()}
def paint(px, F, S, dep, lv, i, P, view):           # px laid on last; S(3d point) -> x, y, nearness; dep[x, y] how near his body lies there
    x, y, near = S(F.nape); px[round(x), round(y) - 3] = 'W'
def live(me):                                       # once a frame: particles, what he remembers in me.mind, how he looks in me.st (small whole numbers)
    c = me.c; me.st = (c.t // 12 % 3,)
    if c.t % 9 == me.seen: c.rise_('ash', me.x, me.y, 24, 1)
def step(me, i, run): me.c.burst('dirt', me.x, me.y, 1, 1, 1, shape='chip', glow=False, life=10)      # a sixth of a gait gone by: 0 and 3 a forepaw lands
def blow(me, foe, way, size): me.c.burst('ash', foe.x, foe.y, foe.high, 6, 2, 0 if way > 0 else 180, 90)
def under(me, sc): return False                     # before him, on the ground; True: his shadow was drawn here instead
def over(me, sc): pass                              # after him
def PEAK(level):                                    # level 3's own moment, 120 to 170 frames
    c = Stage(176, 100); me = Wolf(c, 88, 64, level); return c.film(me.stand(119), n=120)
