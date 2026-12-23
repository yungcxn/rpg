# draw.py: the hag's whole frames from three sides, out of one rig; the stand facing right is the pick px for px
# her stone look is a recolour in fight.py, no frame of its own
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import open1
from open1 import DRESS, SKIN, HAG, hem
VEIL = ('y', 'W', 'W')
CANDLE = '.o.\nosW\noWs\n.s.\nWWW\nsWW\nsWW\nssW'
FACE = '''
...ruurur...
..rwrWrwru..
.WWWWWWWWWs.
WWsnbbbbnWWs
WsbkkbbkkbsW
W.bksbbskb.s
WsbbbyybbbsW
W.nbbyybbn.W
s.nbkbykbn.W
W.bWkkkkWb.s
.W.nbWkbn.W.
.s..nbbn..s.'''
CROWN = '.ru.rur.\nrwrWrwru\nWWWWWWWW'
CLAW = 'y.y.y\nbyb.b\n.bby.'                    # long nails, the palm open
def claw(p, x, y, a):                           # a hand of long nails, a the way they point, 0 right, 90 down
    for d in (-38, -8, 24): c, s = math.cos(math.radians(a + d)), math.sin(math.radians(a + d)); p.solid(tube((x, y, 1.1), (x + c * 6, y + s * 6, .6)), 'n', 'b', 'y'); p.dots('W', (round(x + c * 6.4), round(y + s * 6.4)), (round(x + c * 7.4), round(y + s * 7.4)))
    return p.solid(ell(x, y, 2.2, 2), *SKIN)
# --- facing right. b: the trunk's shift, h: the head's on top of it, train: how far it drags, near: elbow and hand of the clawing arm
SIDE = dict(walk1=dict(b=(0, 0), h=(0, 0), hold=(0, 0), train=0, near=None), walk2=dict(b=(1, -1), h=(1, 0), hold=(1, -1), train=3, near=None),
            wind=dict(b=(-4, -1), h=(-1, 1), hold=(-5, 2), train=-2, near=((-6, -34), (3, -42), -50)), hit=dict(b=(7, 2), h=(3, -2), hold=(-4, -23), train=1, near=((19, -12), (29, -11), 12)))
def side(pose):
    q = SIDE[pose]; (dx, dy), (hx, hy), (cx, cy), t = q['b'], q['h'], q['hold'], q['train']; p = P(); m = lambda x, y, *r: (x + dx, y + dy, *r); g = lambda x, y, *r: (x + cx, y + cy, *r)
    if pose != 'hit': p.limb(SKIN, m(4, -17, 1.8), g(9, -12, 1.5), g(15, -14, 1.3))
    p.shape(DRESS, m(-5, -17), m(6, -17), (8 + dx, -9), (10 + dx, 0), (-20 - t, 0), (-17 - t, -4), (-10 + dx // 2, -8), d=2)
    for a, b in (((-7, -8), (-10, 0)), ((-1, -12), (-3, 0)), ((4, -11), (4, 0))): p.mark(tube((a[0] + dx, a[1], .7), (b[0] + (dx if b[0] > -5 else -t), b[1], .9)), 'u')
    hem(p, ((-16 - t, 0, 3), (-11 - t // 2, 0, 5), (-5 + dx // 2, 0, 4), (1 + dx, 0, 6), (7 + dx, 0, 4))); p.solid(ell(*m(-1, -20), 8.5, 7), *DRESS, d=2)
    open1.veil(p, m(3, -29), m(-6, -28), m(-13, -20), (-17 - t, -9 + dy), (-14 - t, -10 + dy), (-12 - t, -6 + dy), m(-9, -11), m(-6, -16), m(1, -21)); p.mark(tube(m(-3, -26, .6), m(-10, -18, .6), (-13 - t, -10 + dy, .6)), 'y')
    if pose == 'hit': p.limb(SKIN, m(-1, -24, 2), (7, -33, 1.7), (12, -36, 1.4)); p.shape(DRESS, m(-5, -25), m(0, -27), (8, -35), (9, -30), m(2, -22), d=1)
    if q['near']: arm(p, m, q['near'])
    p.art(HAG, 1 + dx + hx, -29 + dy + hy)
    if not q['near']: p.limb(SKIN, m(0, -18, 2.4), g(5, -11, 1.9), g(13, -11, 1.6)); p.shape(DRESS, m(-4, -21), m(2, -21), (6 + dx, -13 + dy), (3 + dx, -10 + dy), m(-1, -13), d=1)
    p.art(CANDLE, 15 + cx, -23 + cy); p.art('nbb\nbyy\n.nb', 14 + cx, -14 + cy)
    return p
def arm(p, m, n):                               # the near arm let go of the light, far longer than it looked; the sleeve hangs from it
    e, h, a = n; p.limb(SKIN, m(0, -19, 2.4), (*e, 1.9), (*h, 1.5)); claw(p, *h, a); mx, my = (m(0, 0)[0] + e[0]) / 2, (m(0, -19)[1] + e[1]) / 2; return p.shape(DRESS, m(-4, -21), m(2, -22), (e[0], e[1] - 2), (e[0] + 1, e[1] + 3), (mx, my + 6), m(-1, -13), d=1)
# --- facing down and up: she stands in her own train; w the side of the clawing hand
EVEN = dict(walk1=(0, 0), walk2=(-1, 3), wind=(-1, 0), hit=(3, 0))
def even(pose, up):
    dy, sw = EVEN[pose]; p = P(); m = lambda x, y, *r: (x, y + dy, *r); arms = pose in ('wind', 'hit'); s = -1 if up else 1
    def candle(x, y): p.art(CANDLE, x, y); p.art('bbn\nyyb\nbn.' if x > 0 else 'nbb\nbyy\n.nb', x, y + 8)
    def skirt(): p.shape(DRESS, m(-7, -15), m(7, -15), (12, -5), (15 + sw, 0), (-15 + sw, 0), (-12, -5), d=2); [p.mark(tube((a, -11, .6), (b + sw, 0, .8)), 'u') for a, b in ((-4, -8), (0, 0), (4, 8))]; hem(p, ((-12 + sw, 0, 4), (-6 + sw, 0, 6), (0 + sw, 0, 4), (6 + sw, 0, 6), (12 + sw, 0, 4)))
    def reach():
        e, h, a = {('wind', 0): ((-13, -30), (-9, -41), -75), ('wind', 1): ((13, -30), (9, -41), -105), ('hit', 0): ((-12, -13), (-7, 1), 84), ('hit', 1): ((12, -30), (7, -42), -98)}[pose, up]
        p.limb(SKIN, m(-7 * s, -20, 2.4), (*e, 1.9), (*h, 1.5)); claw(p, *h, a); p.shape(DRESS, m(-3 * s, -23), m(-8 * s, -24), (e[0] - s, e[1] - 1), (e[0] + s, e[1] + 3), m(-8 * s, -14), d=1)
    if up:
        if arms: reach()
        p.limb(SKIN, m(-7, -18, 2), (-13, -15 + dy, 1.7), (-14, -19 + dy, 1.4)); candle(-15, -28 + dy); p.solid(ell(*m(0, -31), 7, 5.4), 'u', 's', 'W', d=1); [p.dots('W', m(g * 7, -31), m(g * 8, -30), m(g * 7, -29)) for g in (-1, 1)]; p.art('..ru.rur..\n.rwrWrwru.\nrurWrwrurw\nWWWWWWWWWW', -5, -37 + dy)   # bent double, her head is beyond the hump: hair and wreath stand over it
        p.shape(DRESS, m(-8, -16), m(8, -16), (13 + sw, -4), (16 + sw, 2), (8 + sw, 4), (0 + sw, 5), (-8 + sw, 4), (-16 + sw, 2), (-13 + sw, -4), d=2); [p.mark(tube((a, -9, .7), (b + sw, 3, .8)), 'u') for a, b in ((-7, -11), (-3, -4), (3, 4), (7, 11))]
        for x, y, h in ((-13, 1, 4), (-7, 3, 6), (0, 4, 5), (7, 3, 6), (13, 1, 4)): p.mark(poly((x + sw - 3, y + 1), (x + sw - .5, y - h), (x + sw + 3, y + 1)), 'u'); p.mark(poly((x + sw - 1.5, y + 1), (x + sw, y - h + 3), (x + sw + 1.5, y + 1)), 'w')
        k = sw // 2; p.shape(VEIL, m(-4, -30), m(4, -30), m(10, -25), m(11, -18), m(10, -13), (13 + k, -5), (9 + k, -7), (6 + k, -1), (3 + k, -5), (0 + k, 0), (-4 + k, -5), (-7 + k, -2), (-10 + k, -7), (-13 + k, -4), m(-10, -13), m(-11, -18), m(-10, -25), d=2)
        p.mark({q for q in ell(*m(0, -21), 10, 8.5) - ell(*m(-1.5, -23), 10, 8.5) if q[1] > -20 + dy}, 'y')
        for a, b, c, d in ((-6, -8, -9, -7), (-1, -9, -2, -4), (4, -9, 5, -5), (8, -12, 11, -8)): p.mark(tube(m(a, b - 3, .6), (c + k, d, .9)), 'y')
        for a, b, c, d in ((-5, -27, -8, -20), (3, -28, 5, -22)): p.mark(tube(m(a, b, .5), m(c, d, .5)), 'y')
        return p
    p.shape(VEIL, m(-5, -29), m(5, -29), m(11, -21), m(14, -10), (17 + sw, -2), (12, -4), (-12, -4), (-17 + sw, -2), m(-14, -10), m(-11, -21), d=2); [p.mark(tube(m(a * 7, -25, .5), m(a * 11, -14, .5), (a * 13, -6, .5)), 'y') for a in (-1, 1)]
    skirt(); p.solid(ell(*m(0, -20), 9, 7.5), *DRESS, d=2); p.shape(VEIL, m(-5, -30), m(5, -30), m(9, -23), m(6, -21), m(-6, -21), m(-9, -23), d=1)
    if pose == 'wind': reach()
    p.art(FACE, -6, -25 + dy + (2 if pose == 'hit' else 0))
    if not arms: p.limb(SKIN, m(-8, -17, 2.2), m(-9, -10, 1.8), m(-3, -5, 1.5)); p.shape(DRESS, m(-10, -20), m(-6, -19), m(-6, -11), m(-10, -8), m(-12, -13), d=1)
    p.limb(SKIN, m(8, -17, 2.2), m(9, -10, 1.8), m(3, -5, 1.5)); p.shape(DRESS, m(10, -20), m(6, -19), m(6, -11), m(10, -8), m(12, -13), d=1); candle(-1, -14 + dy)
    if pose == 'hit': reach()
    return p
def fig(way, pose): return side(pose) if way == 'r' else even(pose, way == 'u')
WICK = {'r': (16, -23), 'd': (0, -14), 'u': (-14, -28)}          # the flame's place at the stand
def load():
    F = {f'{n}_{w}': Cell(ink(fig(w, n).px)) for w in 'dru' for n in ('walk1', 'walk2', 'wind', 'hit')}
    assert F['walk1_r'].px == cell(open1.hag_a()).px, 'the stand is not the picked one'
    F['_count'] = (len(F), 0); return F
if __name__ == '__main__':
    F = load(); print(F['_count']); contact([(k, c) for k, c in F.items() if k != '_count'], '/home/can/Documents/rpg/agent/scratch/mobs/check/hag_sheet.png', 5, 230)
