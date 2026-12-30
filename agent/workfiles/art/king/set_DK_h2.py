# set_DK_h2.py: the king of shadow, mended: level 1 as in DK_h; at 2 and 3 the same man, his cape is smoke in few large licks
from parts2_h import *
import set_DK_h as old
NAME = 'the king of shadow'; LINE = 'A man of black smoke under a cold blue crown: his cape does not hang, it rises.'
LEVELS = ('from the knees down he comes apart into smoke', 'he stands on two feet, a short cape of smoke lifts off his shoulders', 'the cape is three tall licks of smoke, the crown lights them and his face')
FLOATS = True
C2 = """.......kk.......
......kWyk......
......kWyk......
kk....kWyk....kk
kWk..kWWybk..kyk
kWyk.kWyybk.kybk
.kWykkWyybkkybk.
.kWWykWyybkyybk.
.kWWyyWyybyybbk.
.kWknkykbkbnkbk.
.kkyyyybbbbbnkk.
...kkkkkkkkkk..."""
C3 = """.......kk.......
......kWyk......
......kWyk......
.kk..kWWybk..kk.
kWk..kWipyk..kyk
kWk..kWpkyk..kyk
kWyk.kWWybk.kybk
.kWykkWWybkkybk.
.kWWykWyybkyybk.
.kWWWyWyybyybbk.
.kWWyyyyyyybbbk.
.kWkpykypkbkpbk.
.kWWyyyyyybbbnk.
..kkyybbbbbbkk..
....kkkkkkkk...."""
FACE = dict(o='n', u='k', w='k', W='k', r='k', s='n')
COAT = folds((0, 0, 'k'), (.36, .3, 'n'), (.46, .42, 'k'), (.72, .76, 'p'), (.8, .84, 'k'))
SIDE = folds((0, 0, 'k'), (.8, .8, 'p'))
PIECE = ('.kk. knkk kkpk .kk.', '.nk. kkpk .kk.', 'k.k .nk k..', '.p. k.n')
def dress(fr, level, t, head):
    d, b, walk = fr.dir, fr.bob, fr.act == 'walk'; side = d == 'right'; f = level - 2; behind, body, front, glow, ground = {}, {}, {}, {}, {}
    w = {'down': 25, 'up': -28, 'right': 20}[d] if walk else 0                  # the walk lays the smoke back
    if side: L = [((-2, -7), 8, 5, .6, 215, 175 - w), ((-2, -8), 15, 6, .1, 165 + w * .6, 100 + w)] if level == 2 else [((-2, -6), 12, 5, .6, 205, 170), ((-2, -7), 14, 5, .35, 175 + w * .3, 130 + w), ((-1, -9), 20, 5, .05, 150 + w * .8, 85 + w)]
    else: L = [((-5, -7), 9, 5, .55, 262, 225 - w * .5), ((4, -7), 15, 6, 0., 5 + w * .5, 85 + w * .4)] if level == 2 else [((-5, -7), 11, 5, .55, 258, 205 - w), ((3, -5), 15, 5, .3, -12, 45 + w), ((3, -8), 24, 6, 0., 12 + w * .5, 95 + w * .3)]
    smoke = {}
    for r, *a in L: smoke.update(edged(lick((r[0], r[1] + b), a[0], a[1], t, *a[2:], curl=24 if side else 38, red=(.25, .42) if side else (.2, .55))))
    body.update(legs(fr, 'b', 'n')); body.update(trunk(fr, SIDE if side else COAT, -4)); body.update(arms(fr, 'b', 'n', 'b') if d != 'up' else {})
    hd = {p: FACE.get(c, 'k') for p, c in head.items()}; front.update(edged(hd))
    if f:                                                                       # the light of the crown on brow, cheek and shoulder
        hd = {p: 'n' if head[p] == 'u' and p[0] < 3 else c for p, c in hd.items()}; front.update(hd)
        body.update({p: 'y' for p, c in body.items() if c == 'b' and p[1] in (-9 + b, -8 + b)})
    if d == 'up':
        K = [(-11 + b, -4, 3), (-8, -6, 5), (-4, -7, 6)]; front.update(edged(cloth(span(K), folds((0, 0, 'b'), (.1, .1, 'n'), (.25, .2, 'k'), (.45, .4, 'n'), (.55, .52, 'k'), (.8, .8, 'p'), (.88, .88, 'k')), 0, cut=lambda u: 1.5 + 1.5 * math.sin(u * 9 + 2 * math.pi * t / N))))
        front.update({p: c for p, c in edged(hd).items() if p[1] < -12 + b})
    behind.update(smoke)
    g, y0 = ((C2, -28), (C3, -31))[f]; cr = rows(-8, y0 + b, g); front.update(cr)
    front.update(glint(cr, t, 'yb', .1, 2))
    if t not in (13, 14):
        E = {'down': ((-5, -15, 'y'), (-4, -14, 'W'), (-3, -14, 'W'), (-3, -13, 'b'), (4, -15, 'y'), (3, -14, 'W'), (2, -14, 'W'), (2, -13, 'b')), 'right': ((5, -15, 'y'), (4, -14, 'W'), (3, -14, 'W'), (3, -13, 'b')), 'up': ()}[d]
        front.update({(x, y + b): c for x, y, c in E})
    vx, vy = SPEED[d] if walk else (0, 0)
    for j in range((6, 8)[f] if walk else 2):
        n = (6, 8)[f] if walk else 2; a = (t + j * N // n) % N; k = a / (5 if walk else 24); r = random.Random(j * 7 + level)
        if k < 1: ground.update(cell(PIECE[int(k * 4)], r.uniform(-7, 4) - vx * a, r.uniform(-3, 2) - vy * a) if walk else cell(PIECE[int(k * 4)], (-1) ** j * (11 + 3 * k), -2 - 8 * k))
    return Look(*map(keep, (body, {**plug(behind, body, front), **behind}, front, glow, ground)))
new = turned(dress)
def dress(fr, level, t): return old.dress(fr, 1, t) if level == 1 else new(fr, level, t)
