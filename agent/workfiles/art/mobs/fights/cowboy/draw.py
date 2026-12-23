# draw.py: the zombie cowboy and his bike of bones from three sides, out of one rig; the ride facing right is the pick px for px
# the jacket arm is the rope arm (his right one), the green bare arm keeps the bars; off the saddle he and the bike have frames of their own
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import open6
from open6 import BONE, STEEL, CLOTH, SKULL, HAT
HERE = os.path.dirname(os.path.abspath(__file__))
JACKET, GREEN, JEANS, SEAT = ('k', 'w', 'u'), ('n', 'g', 'y'), ('k', 'n', 'b'), ('k', 'w', 'u')
STEER = '''
.WWWWs....
WWWWWWWss.
WWkkWWWWss
.WkrkWWWkk
.ssssssWWs
...ukWkWk.'''
STEERFACE = '''
...WWWWWs...
.WWWWWWWWWs.
WWWWWWWWWWss
WkkkWWWWkkks
WkrkWWWWkrks
.WkWWWWWsks.
...WWWWss...
...WWWWss...
...WkWWks...
...WkWWks...
....ussu....'''
FACE = '''
..WWWWWWs..
.WWWWWWWss.
WWWWWWWWWss
WkkkWWkkkss
WkrkWWkkkss
WWkkWkWkkss
.WWWkkWsss.
..kWWWWsk..
..WkWkWks..
..kkkkkkk..
..sWkWkWs..
...ussss...'''
NAPE = '''
..WWWWWWs..
.WWWWWWWss.
WWWWWWWkWss
WWWWWWkkWss
WWWWWWWksss
WWWWWWkWsss
.WWWWWWWss.
.sWWWWWsss.
..kssssssk.
...kuuuk...'''
HATBACK = '''
.......uuuuu.......
.....uuuuuuuw......
.....uuuuuuww......
.....kkkkkkkk......
uu..wwwwwwwwwww..uu
.uuuuuuuuuuuuuuuuu.
...wwwwwwwwwwwww...'''
HAND = 'WsW\nsss\n.s.'
SPLAY = 's.s\nsWs\n.s.'
def turn(a, o):                                 # points turned round o, clockwise
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    def f(x, y): return (x, y) if not a else (o[0] + (x - o[0]) * c - (y - o[1]) * s, o[1] + (x - o[0]) * s + (y - o[1]) * c)
    return f
def r2(q): return tuple(round(v) for v in q)
def hand(p, h, art=HAND): return p.art(art, round(h[0]) - 1, round(h[1]) - 1)
def arm(p, tones, s, e, h, art=HAND, r=(2.6, 2.2, 1.8)):
    p.limb(tones, (*s, r[0]), (*e, r[1]), (*h, r[2])); return hand(p, h, art)
# --- facing right: tilt of the bike round a wheel, lean of the rider round his hip, his arms; near is the rope arm
SIDE = dict(walk1=dict(), walk2=dict(up=-1, roll=1),
            swing=dict(lean=-5, near=((-10, -32), (-17, -38), (-16, -46))),
            throw=dict(lean=13, near=((-9, -31), (1, -30), (12, -33)), art=SPLAY),
            tow=dict(tilt=-9, on=(-14, -7), lean=17, near=((-10, -31), (-18, -29), (-25, -27))),
            off=dict(tilt=13, on=(16, -7), lean=20, near=((-10, -31), (-19, -36), (-21, -45)), far=((-1, -31), (8, -35), (14, -41)), art=SPLAY, hat=-6, leg=1))
def wheel(p, x, y, roll=0):
    open6.wheel(p, round(x), round(y))
    if roll: [p.dots('n', r2((x + 6 * math.cos(a), y + 6 * math.sin(a))), r2((x + 5 * math.cos(a), y + 5 * math.sin(a)))) for a in (.5, 2.1, 3.7, 5.3)]
    return p
def machine(p, m, roll=0):                      # the bike as in the pick, each point through m
    q = lambda *l: [m(*v) for v in l]
    wheel(p, *m(-14, -7), roll); wheel(p, *m(16, -7), roll); p.bone(*map(r2, q((9, -20), (16, -8))), 'by'); p.shape(CLOTH, *q((-14, -14), (-4, -13), (8, -17), (11, -13), (4, -6), (-8, -6))); p.solid(ell(*m(-2, -9), 4.4, 4), *STEEL); p.mark({r2(m(x, y)) for x in range(-6, 3) for y in (-11, -9, -7)}, 'n')
    p.bone(*map(r2, q((-6, -5), (-20, -4))), 'by'); p.shape(BONE, *q((-1, -19), (8, -20), (11, -15), (4, -12), (-2, -13)), d=2); p.shape(SEAT, *q((-18, -17), (-12, -17), (-1, -16), (-3, -13), (-16, -13))); p.bone(*map(r2, q((9, -21), (6, -26))), 'by')
    x, y = m(14, -20); p.art(STEER, round(x) - 4, round(y) - 3); [p.bone(*map(r2, q((-16 + i * 3, -17), (-20 + i * 2, -11)))) for i in range(3)]; return p
def horn(p, m): return p.solid(tube(*[(*m(x, y), r) for x, y, r in ((14, -22, 1.6), (18, -27, 1.4), (24, -26, .6))]), *BONE)
def side(pose):
    q = SIDE[pose]; p = P(); m = turn(q.get('tilt', 0), q.get('on', (0, 0))); l = turn(q.get('lean', 0), (-5, -18)); u = q.get('up', 0); b = lambda x, y: m(*(lambda v: (v[0], v[1] + u))(l(x, y))); near = q.get('near')
    machine(p, m, q.get('roll', 0))
    if q.get('leg'): p.limb(JEANS, (*m(-7, -19), 3), (*m(-10, -12), 2.6), (*m(-19, -12), 2)); x, y = r2(m(-23, -14)); p.art('uu\nuu\nuw\nww', x, y)
    else: p.limb(JEANS, (*m(-7, -19 + u), 3), (*m(1, -17), 2.6), (*m(1, -9), 2)); x, y = r2(m(0, -8)); p.art('uuuuu\nwwwwww', x, y)
    f = q.get('far'); f = [m(*v) for v in f] if f else [b(-3, -31), m(3, -28), m(7, -27)]; p.limb(GREEN, *[(*v, r) for v, r in zip(f, (1.8, 1.6, 1.5))])
    if q.get('far'): p.art('g.g\nggy\n.g.', *r2((f[2][0] - 1, f[2][1] - 2)))
    p.shape(JACKET, *[b(*v) for v in ((-11, -34), (-2, -35), (0, -26), (-2, -18), (-12, -17), (-13, -26))], d=2)
    p.part(poly(*[b(*v) for v in ((-5, -30), (-1, -30), (-1, -22), (-5, -22))]), 'k'); [p.dots('W', *[r2(b(x, y)) for x in range(-5, -1)]) for y in (-29, -26, -23)]; x, y = r2(b(-4, -35)); p.art('rr.\nrrr\nwrrr', x - 1, y - 1); horn(p, m)
    x, y = r2(b(-5, -36)); p.art(SKULL, x - 4, y - 9)
    if near and pose != 'throw' and pose != 'tow': arm(p, JACKET, m(*near[0]), m(*near[1]), m(*near[2]), q.get('art', HAND))
    p.art(HAT, x - 8, y - 15 + q.get('hat', 0))
    if not near: p.limb(JACKET, (-10, -32 + u, 2.6), (-15, -25 + u, 2.2), (-9, -21 + u, 1.8)); [p.dots('s', (-11 + i, -19 + (i % 2) + u), (-11 + i, -18 + (i % 2) + u)) for i in range(5)]
    elif pose in ('throw', 'tow'): arm(p, JACKET, m(*near[0]), m(*near[1]), m(*near[2]), q.get('art', HAND))
    return p
# --- facing down and up. g is the side of the rope arm on the screen: left when he comes, right when he goes
EVEN = dict(walk1=dict(), walk2=dict(up=-1, roll=1),
            swing=dict(d=(((9, -32), (16, -37), (13, -46)), HAND), u=(((9, -32), (16, -37), (13, -46)), HAND)),
            tow=dict(d=(((8, -32), (15, -35), (21, -40)), HAND), u=(((9, -31), (16, -26), (21, -20)), HAND), sway=3),
            off=dict(d=(((8, -32), (17, -34), (20, -42)), SPLAY), u=(((8, -32), (17, -34), (20, -42)), SPLAY), sway=-4, hat=-6, both=1))
def tyre(p, x, y, a, b, roll):                  # end on: a narrow black tread with its blocks
    p.solid(ell(x, y, a, b), 'k', 'k', 'n'); [p.dots('n', (round(x) - 2 + (i % 2), v), (round(x) + 1, v)) for i, v in enumerate(range(round(y - b) + 2 + roll, round(y + b) - 1, 3))]; return p
def grips(p, g, u, both, up):                   # the bars and the hands that keep them; g the rope arm's side
    p.bone((-13, -26), (0, -23), 'by'); p.bone((0, -23), (13, -26), 'by')
def even(pose, up):
    q = EVEN[pose]; p = P(); u = q.get('up', 0); w = 'u' if up else 'd'; g = 1 if up else -1; sw = q.get('sway', 0) * -g; near = q.get(w); both = q.get('both'); roll = q.get('roll', 0)
    def rope():
        if not near: p.limb(JACKET, (g * 8, -32 + u, 2.6), (g * 14, -28 + u, 2.2), (g * 12, -25, 1.8)); return hand(p, (g * 12, -25))
        return arm(p, JACKET, *[(g * x + (sw if i == 0 else 0), y + u) for i, (x, y) in enumerate(near[0])], near[1])
    def green():
        if both: p.limb(GREEN, (-g * 8 + sw, -32, 1.9), (-g * 15 + sw, -36, 1.7), (-g * 17 + sw, -43, 1.5)); return p.art('g.g\nggy\n.g.', -g * 17 + sw - 1, -45)
        p.limb(GREEN, (-g * 8 + sw, -31 + u, 1.9), (-g * 13, -28 + u, 1.7), (-g * 12, -26, 1.6)); return p.art('gy\ngg', -g * 12 - 1, -27)
    def legs():
        for k in (-1, 1): p.limb(JEANS, (k * 4, -18 + u, 3), (k * 9, -15, 2.8), (k * 9, -8, 2)); p.art('uuuu\nwwwww' if k > 0 else '.uuuu\nwwwww', 8 if k > 0 else -12, -7)
    def torso():
        p.shape(JACKET, *[(x + round(sw * (-y - 17) / 17), y + u) for x, y in ((-9, -34), (9, -34), (10, -26), (8, -17), (-8, -17), (-10, -26))], d=2)
        if up: x = round(sw * .7); p.mark(tube((x, -33 + u, .6), (x - sw // 3, -19 + u, .6)), 'k'); p.dots('u', (-6 + x, -24 + u), (-5 + x, -23 + u), (5 + x, -27 + u), (-5 + x, -30 + u)); [p.dots('s', (v, -18 + u + v % 2)) for v in range(-7, 8)]
        else:
            x = round(sw * .6); p.part(poly((-4 + x, -34 + u), (4 + x, -34 + u), (3, -18 + u), (-3, -18 + u)), 'k'); [p.dots('W', *[(v + round(sw * (-y - 17) / 17), y + u) for v in range(-3, 4) if v]) for y in (-30, -27, -24, -21)]; p.dots('s', *[(round(sw * (-y - 17) / 17), y + u) for y in range(-31, -19)])
    def head():
        x = sw + (1 if sw > 0 else -1 if sw < 0 else 0); y = u
        if up: p.art(NAPE, x - 5, -45 + y); p.art('.rrrrr.\nwrrrrrw\n..wrw..', x - 3, -36 + y)
        else: p.art('rrrrrrr\n.rrrrr.\n..wrw..', x - 3, -35 + y); p.art(FACE, x - 5, -46 + y)
        return x
    if up:                                      # going away: the front only shows past him, the tail with its ribs is near
        tyre(p, 0, -13, 3, 7, roll); grips(p, g, u, both, up); [p.solid(tube((k * 6, -24, 1.6), (k * 12, -29, 1.4), (k * 17, -28, .7)), *BONE) for k in (-1, 1)]
        green(); near and pose != 'tow' or rope(); legs(); p.solid(ell(-7, -9, 3, 3.4), *STEEL); p.solid(ell(7, -9, 3, 3.4), *STEEL); torso(); p.shape(SEAT, (-6, -18), (6, -18), (7, -13), (-7, -13)); tyre(p, 0, -7, 4.4, 7, roll)
        p.art('r.r', -1, -14, edge=False); [p.bone((k * 2, -16), (k * 7, -11 + 0)) for k in (-1, 1)]; [p.bone((k * 3, -13), (k * 6, -8)) for k in (-1, 1)]; [p.bone((k * 9, -5), (k * 9, -2), 'by') for k in (-1, 1)]
        if near and pose != 'tow': rope()
        if pose == 'tow': rope()
        x = head(); p.art(HATBACK, x - 9, -52 + u + q.get('hat', 0))
        if pose == 'swing': rope()
    else:
        [p.solid(ell(k * 7, -10, 3.4, 4), *STEEL) for k in (-1, 1)]; torso(); legs(); green()
        tyre(p, 0, -8, 4.4, 8, roll); [p.bone((k * 5, -21), (k * 5, -8), 'by') for k in (-1, 1)]; p.shape(('k', 'n', 'b'), (-5, -17), (5, -17), (5, -13), (3, -12), (-3, -12), (-5, -13)); grips(p, g, u, both, up)
        [p.solid(tube((k * 5, -21, 1.8), (k * 12, -23, 1.6), (k * 17, -29, .7)), *BONE) for k in (-1, 1)]; p.art(STEERFACE, -6, -25)
        if not both: p.art('gy\ngg', 11, -27)
        x = head(); p.art(HAT, x - 9, -52 + u + q.get('hat', 0)); rope()
    return p
def three(up):                                  # the turns: half way between the side and the way down or up
    p = P()
    if up:
        wheel_(p, 9, -12, 5, 6.4); p.bone((5, -23), (9, -13), 'by'); p.solid(tube((9, -24, 1.6), (14, -29, 1.4), (19, -28, .6)), *BONE); p.art('WWs\nWWWs\nsWss\n.ks', 8, -25); p.limb(GREEN, (-1, -31, 1.9), (3, -29, 1.7), (6, -27, 1.5)); p.shape(CLOTH, (-9, -15), (6, -19), (8, -13), (-3, -6)); p.solid(ell(1, -9, 4.2, 4), *STEEL); p.limb(JEANS, (-3, -18, 3), (5, -16, 2.6), (5, -9, 2)); p.art('uuuuu\nwwwwww', 4, -8)
        p.shape(JACKET, (-11, -34), (3, -34), (4, -26), (1, -17), (-11, -17), (-13, -26), d=2); p.mark(tube((-3, -33, .6), (-4, -19, .6)), 'k'); p.dots('u', (-9, -25), (-8, -24), (0, -28)); p.shape(SEAT, (-13, -18), (-1, -18), (-1, -13), (-13, -13)); wheel_(p, -9, -7, 5.4, 7); [p.bone((-12 + i * 4, -17), (-15 + i * 4, -11)) for i in range(3)]; p.bone((-1, -5), (-11, -3), 'by')
        p.art(NAPE, -10, -45); p.art('.rrrrr.\nwrrrrrw\n..wrw..', -7, -36); p.art(HATBACK, -14, -52); p.limb(JACKET, (0, -32, 2.6), (6, -27, 2.2), (3, -22, 1.8)); return hand(p, (3, -21))
    wheel_(p, -9, -10, 5, 6.4); p.shape(CLOTH, (-9, -16), (6, -17), (9, -12), (2, -5), (-6, -7)); p.solid(ell(-2, -9, 4.2, 4), *STEEL); p.mark({(x, y) for x in range(-5, 2) for y in (-11, -9, -7)}, 'n'); p.shape(SEAT, (-14, -18), (0, -17), (-2, -13), (-13, -14)); [p.bone((-12 + i * 3, -18), (-16 + i * 2, -12)) for i in range(2)]; p.limb(GREEN, (2, -31, 1.9), (9, -29, 1.7), (13, -26, 1.5))
    p.shape(JACKET, (-11, -34), (3, -34), (4, -26), (1, -17), (-10, -17), (-13, -26), d=2); p.part(poly((-4, -33), (2, -33), (2, -20), (-2, -19)), 'k'); [p.dots('W', *[(x, y) for x in range(-3, 2)]) for y in (-30, -27, -24, -21)]; p.shape(BONE, (-2, -19), (6, -20), (9, -15), (2, -12), (-3, -13), d=2); p.limb(JEANS, (-6, -18, 3), (-3, -16, 2.8), (-2, -8, 2)); p.art('uuuuu\nwwwwww', -4, -7)
    wheel_(p, 8, -7, 5.4, 7.4); p.bone((4, -21), (6, -8), 'by'); p.bone((11, -21), (12, -8), 'by'); p.bone((1, -25), (13, -26), 'by'); p.solid(tube((4, -22, 1.6), (0, -27, 1.4), (-1, -31, .6)), *BONE); p.solid(tube((13, -22, 1.6), (18, -25, 1.4), (21, -30, .6)), *BONE); p.art(STEERFACE, 3, -25); p.art('gy\ngg', 13, -27)
    p.art('rrrrrr\n.rrrrr\n..wrw.', -5, -35); p.art(SKULL, -8, -46); p.art(HAT, -13, -52); p.limb(JACKET, (-10, -32, 2.6), (-14, -25, 2.2), (-7, -22, 1.8)); return hand(p, (-6, -22))
def wheel_(p, x, y, a, b): p.solid(ell(x, y, a, b), 'k', 'k', 'n'); p.part(ell(x, y, a - 2.4, b - 3), 'n'); return p.solid(ell(x, y, max(1.2, a - 3.6), b - 4), *STEEL)
def gone(up):                                   # the bike with nobody on it
    if not up: return horn(machine(P(), turn(0, (0, 0))), turn(0, (0, 0)))
    p = tyre(P(), 0, -14, 3, 7, 0); grips(p, 1, 0, 0, 1); [p.solid(tube((k * 5, -24, 1.6), (k * 12, -29, 1.4), (k * 17, -28, .7)), *BONE) for k in (-1, 1)]; p.art('.WWWWs.\nWWWWWss\n.WWWss.', -3, -28); [p.solid(ell(k * 6, -10, 3.4, 4), *STEEL) for k in (-1, 1)]; p.shape(BONE, (-4, -24), (4, -24), (6, -17), (-6, -17), d=2); p.shape(SEAT, (-6, -18), (6, -18), (7, -13), (-7, -13))
    tyre(p, 0, -7, 4.4, 7, 1); p.art('r.r', -1, -14, edge=False); [p.bone((k * 2, -16), (k * 7, -11)) for k in (-1, 1)]; [p.bone((k * 3, -13), (k * 6, -8)) for k in (-1, 1)]; [p.bone((k * 9, -5), (k * 9, -2), 'by') for k in (-1, 1)]; return p
def boot(p, x, y, down=False): return p.art('uu.\nuuu\nwww' if down else 'uuuuu\nwwwwww', x, y)
def body(p, a, b, w=5):                         # his trunk on its own way: jacket open on black and ribs; a neck, b hip
    p.limb(JACKET, (*a, w), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, w), (*b, w - 1), d=2); return p
def man(pose):
    p = P()
    if pose == 'fall':                          # on his back in the air: legs over him, arms out
        p.limb(GREEN, (-7, -9, 1.9), (-9, -16, 1.7), (-14, -20, 1.5)); p.art('g.g\nggy', -16, -22); p.limb(JEANS, (6, -8, 3), (13, -13, 2.6), (12, -21, 2)); p.art('.uu\nuuu\nwwu', 11, -25); body(p, (-6, -7), (5, -6)); p.part(poly((-6, -11), (3, -11), (3, -8), (-6, -8)), 'k'); [p.dots('W', (x, -11), (x, -10), (x, -9)) for x in (-5, -2, 1)]
        p.limb(JEANS, (6, -6, 3), (14, -8, 2.6), (20, -13, 2)); p.art('.uu\nuuu\nuuw\n.ww', 20, -17); p.art('rr\nrrr\nrr', -10, -9); q = P().art(SKULL, -5, -10); p.over(rotated(q, -1), -9, -6); q = P().art(HAT, -9, -6); p.over(rotated(q, -1), -16, -7); return arm(p, JACKET, (-4, -6), (-1, -13), (-4, -19), SPLAY)
    if pose == 'call':                          # on one knee, the arm up for his bike
        p.limb(JEANS, (-4, -10, 3), (-7, -4, 2.8), (-15, -3, 2)); p.art('uu\nuu\nww', -19, -4); p.limb(JEANS, (-1, -10, 3), (6, -10, 2.6), (6, -4, 2)); boot(p, 5, -2); p.limb(GREEN, (0, -23, 1.8), (6, -19, 1.6), (7, -14, 1.5)); p.art('gy\ngg', 6, -14); p.shape(JACKET, (-9, -26), (1, -27), (3, -18), (1, -9), (-9, -8), (-11, -18), d=2); p.part(poly((-2, -22), (2, -22), (2, -13), (-2, -13)), 'k'); [p.dots('W', *[(x, y) for x in range(-2, 2)]) for y in (-20, -17, -14)]
        p.art('rr.\nrrr\nwrrr', -3, -28); p.art(SKULL, -6, -37); p.art(HAT, -11, -43); return arm(p, JACKET, (-7, -24), (-14, -29), (-13, -38), SPLAY)
    a = pose == 'crawl1'                        # on his belly, hand over hand; the legs only trail
    p.limb(GREEN, (6, -9, 1.9), (13 if a else 9, -9 if a else -7, 1.7), (19 if a else 12, -3, 1.5)); p.art('ggy\ng.g', 19 if a else 12, -3); p.limb(JEANS, (-10, -6, 3), (-17, -4, 2.6), (-24, -4 if a else -3, 2)); p.art('uu\nuu\nuw\nww', -29, -6 if a else -5); p.limb(JEANS, (-10, -5, 3), (-16, -3, 2.6), (-21 if a else -20, -1, 2)); p.art('uu\nuw\nww', -25 if a else -24, -3)
    body(p, (3, -9), (-9, -5)); [p.dots('u', (x, y)) for x, y in ((-5, -10), (-4, -9), (-8, -6))]; [p.dots('s', (-13 + (i % 2), -8 + i)) for i in range(6)]; p.art('rrr\nrrr\n.wr', 4, -13); p.art(SKULL, 5, -20 + (0 if a else 1)); p.art(HAT, 0, -26 + (0 if a else 1))
    return arm(p, JACKET, (1, -9), (4 if a else 9, -3 if a else -8), (9 if a else 17, -1 if a else -3))
def rotated(p, k):                              # by quarters; k 1 clockwise
    q = P(); q.px = {((-y, x) if k > 0 else (y, -x)): v for (x, y), v in p.px.items()}; return q
def armbit(): p = P().limb(GREEN, (0, 0, 1.9), (2, 7, 1.7), (0, 13, 1.5)); return p.art('ggy\ng.g', -1, 14)     # what stays on the horn
def legbit(): p = P().limb(JEANS, (-8, -3, 2.6), (-2, -4, 2.4), (4, -2, 2)); p.art('.uu\nuuu\nuuw\n.ww', 5, -4); return p.art('W\ns', -11, -4)
def trunk(): p = P().limb(JACKET, (-7, -5, 4.4), (0, -6, 4.8), (6, -5, 4), d=2); p.part(ell(1, -5, 5.4, 2.6), 'k'); [p.dots('W', (x, -7), (x, -6), (x, -5), (x, -4)) for x in (-3, 0, 3, 5)]; p.art('rr\nrr\nwr', -12, -7); return p
HANDS = {'walk1_r': (-9, -21), 'walk2_r': (-9, -22), 'swing_r': (-16, -47), 'throw_r': (13, -33), 'tow_r': r2(turn(-9, (-14, -7))(-25, -28)), 'off_r': r2(turn(13, (16, -7))(-21, -46)), 'swing_d': (-13, -47), 'tow_d': (-21, -41), 'off_d': (-20, -43), 'swing_u': (13, -47), 'tow_u': (21, -20), 'off_u': (20, -43)}
def load():
    F = {f'{n}_r': Cell(ink(side(n).px)) for n in SIDE}
    for w in 'du': F.update({f'{n}_{w}': Cell(ink(even(n, w == 'u').px)) for n in EVEN})
    F['turnd_r'], F['turnu_r'] = Cell(ink(three(False).px)), Cell(ink(three(True).px)); F['bike_r'], F['bike_u'] = Cell(ink(gone(False).px)), Cell(ink(gone(True).px))
    F.update({n: Cell(ink(man(n).px)) for n in ('fall', 'crawl1', 'crawl2', 'call')})
    assert F['walk1_r'].px == cell(open6.cow_b()).px, 'the ride is not the picked one'
    F['_count'] = (len(F), 5); F['fx_leg'], F['fx_trunk'] = Cell(ink(legbit().px)), Cell(ink(trunk().px)); F['fx_arm'] = Cell(ink(armbit().px)); F['fx_skull'] = Cell(ink(P().art(SKULL, -5, -10).px)); F['fx_hat'] = Cell(ink(P().art(HAT, -9, -6).px)); return F
if __name__ == '__main__':
    F = load(); print(F['_count']); contact([(k, c) for k, c in F.items() if k != '_count'], '/home/can/Documents/rpg/agent/scratch/mobs/check/cowboy.png', 5, 330)
