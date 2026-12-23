# draw.py: the vulture's whole frames from three sides, out of one rig; the stand facing right is the pick px for px
# torn coat, bare spined neck, half a ruff, hooked beak; open wings only for the way down and up
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import again
from again import ROTHEAD, DARK
RUST, MEAT = ('w', 'u', 's'), ('w', 'r', 'i')
FACE = '''
...rrrr...
..rrWWrrr.
.rWWWWWWs.
.WkkWWkks.
.WkoWWoks.
..WWWWWs..
...ssss...
.r.ssss.r.
.r.kssk.r.
....ssk...
....uk....'''
CROWN = '''
......su...
....ssk....
...ssss....
...ssss....
..rWWWWs...
.rrWWWWks..
.rrrWWWWs..
.rrrrWWs...
..rrrrrs...
...wrrw....'''
def neck(p, *pts):                              # raw meat, the bare spine along its upper edge
    p.limb(MEAT, *pts); n = 0
    for (x0, y0, r0), (x1, y1, r1) in zip(pts, pts[1:]):
        l = math.hypot(x1 - x0, y1 - y0) or 1; a, b = (y1 - y0) / l, -(x1 - x0) / l; a, b = (a, b) if b < 0 or (b == 0 and a < 0) else (-a, -b)
        for i in range(int(l)): u = i / l; r = r0 + (r1 - r0) * u - .4; p.dots('W' if n % 2 else 's', (round(x0 + (x1 - x0) * u + a * r), round(y0 + (y1 - y0) * u + b * r))); n += 1
    return p
def wing(p, arm, quills, tones=DARK, torn=()):  # a ragged hand of feathers, a web of short ones over their roots, the thin arm along the edge; torn: quills gone
    mid = lambda a, b: tuple((u + v) / 2 for u, v in zip(a, b)); full = []
    for i, q in enumerate(quills): full += [(q, i in torn)] + ([((mid(q[0], quills[i + 1][0]), mid(mid(q[1], quills[i + 1][1]), q[0] if i % 2 else mid(q[1], quills[i + 1][1])), 2), False)] if i + 1 < len(quills) else [])
    for (s, e, w), gone in full:
        if gone: e = (s[0] + (e[0] - s[0]) * .62, s[1] + (e[1] - s[1]) * .62)
        l = math.hypot(e[0] - s[0], e[1] - s[1]); p.shape(tones, (0, -w * .8), (l * .55, -w * 1.1), (l, -.4), (l * .8, w), (0, w), at=s, turn=math.degrees(math.atan2(e[1] - s[1], e[0] - s[0])))
    web = [(s[0] + (e[0] - s[0]) * (.5 if i % 2 else .38), s[1] + (e[1] - s[1]) * (.5 if i % 2 else .38)) for i, ((s, e, w), _) in enumerate(full)]
    p.shape((tones[0], tones[1], tones[1]), *[(x, y) for x, y, _ in arm], *reversed(web), d=1); p.limb((tones[1], tones[2], tones[2]), *[(x, y, r * .62) for x, y, r in arm], edge=False); x, y, _ = arm[-1]; p.dots('s', (round(x), round(y)), (round(x), round(y) + 1)); x, y, _ = arm[1]; return p.dots('w', (round(x), round(y)), (round(x) + 1, round(y)))
# --- facing right
SIDE = dict(walk1=dict(d=(0, 0), lean=0, legs=((1, 1), (-3, -3))), walk2=dict(d=(0, -1), lean=.03, legs=((1, 4), (-3, -5)), neck=((2, -28, 2), (9, -32, 1.6), (15, -28, 1.6)), head=(13, -32)),
            wind=dict(d=(-2, 1), lean=-.12, legs=((1, 3), (-3, -3)), neck=((-1, -28, 2), (-1, -36, 1.7), (6, -38, 1.6)), head=(4, -41)), hit=dict(d=(3, 2), lean=.22, legs=((1, 4), (-3, -5)), neck=((8, -23, 2), (15, -24, 1.7), (20, -18, 1.6)), head=(18, -20)))
def side(pose):
    q = SIDE[pose]; p = P(); (dx, dy), k = q['d'], q['lean']; m = lambda x, y, *r: (x + dx + k * -y if k or dx else x, y + dy if y < -3 else y, *r); i = lambda x, y: tuple(round(v) for v in m(x, y))
    for h, f in q['legs']: p.bone(i(h, -5), (f + 1, -1), 'uu')
    for h, f in q['legs']: p.art('u.u.u', f - (h < 0), 0, edge=False)
    p.shape(DARK, *[m(*c) for c in ((2, -29), (-5, -29), (-11, -22), (-12, -12), (-16, -1), (-12, -6), (-11, -2), (-9, -8), (-7, 0), (-5, -7), (-2, -1), (-1, -9), (2, -3), (3, -9), (6, -4), (7, -16))], d=2)
    for a, b in (((-6, -22), (-9, -10)), ((-2, -20), (-4, -9))): p.mark(tube(m(*a, .6), m(*b, .8)), 'k')
    p.mark(poly(*[m(*c) for c in ((1, -22), (5, -23), (6, -15), (4, -10), (1, -13))]), 'k'); [p.dots('W', i(2, y), i(3, y), i(4, y)) or p.dots('s', i(5, y), i(1, y + 1)) for y in (-21, -18, -15)]; p.mark(poly(*[m(*c) for c in ((-11, -13), (-8, -14), (-8, -8), (-10, -5))]), 'k'); p.dots('s', i(-10, -11), i(-9, -11), i(-10, -8), i(-9, -8)); p.mark(tube(m(-5, -24, .5), m(-6, -19, .5)), 'w')
    if 'neck' not in q: p.limb(MEAT, (2, -27, 2), (8, -31, 1.6), (13, -28, 1.6)); [p.dots('W', c) for c in ((4, -30), (6, -32), (8, -33), (10, -32))]; [p.dots('s', c) for c in ((5, -30), (7, -32), (9, -32), (11, -31))]
    else: neck(p, *q['neck'])
    p.shape(RUST, *[m(*c) for c in ((-4, -31), (2, -32), (6, -28), (3, -24), (1, -27), (-1, -21), (-3, -26), (-7, -23))]); p.dots('W', i(-3, -30), i(-1, -31), i(1, -31)); p.dots('r', i(4, -27), i(3, -26))
    return p.art(ROTHEAD, *q.get('head', (11, -32)))
def body_r(p, t, x, y):                         # the coat gathered under open wings: trunk, ribs, tail; turned round its middle
    s = lambda *pts: [((a * math.cos(t) - b * math.sin(t)) + x, (a * math.sin(t) + b * math.cos(t)) + y) for a, b in pts]; r = lambda a, b: tuple(round(v) for v in s((a, b))[0])
    for e in ((-22, -3), (-23, 1), (-20, 4)): p.shape(DARK, *s((-6, -3), e, (-6, 4)))
    p.shape(DARK, *s((8, -4), (2, -6), (-7, -4), (-9, 1), (-5, 5), (4, 6), (9, 3)), d=2); p.mark(poly(*s((-1, 1), (6, 0), (7, 4), (2, 5), (-2, 4))), 'k'); [p.dots('W', r(a, 2), r(a, 3)) or p.dots('s', r(a, 4)) for a in (0, 3, 6)]; return s
def ruff(p, *pts): p.shape(RUST, *pts); x, y = map(round, pts[1]); return p.dots('W', (x, y + 1), (x + 2, y + 1))
def air_r(pose):
    p = P()
    if pose == 'dive':                          # head first, wings swept back, half shut
        wing(p, ((-2, -20, 2), (-4, -30, 1.8), (-12, -36, 1.4)), [((-4, -29), (-24, -30), 2), ((-8, -33), (-29, -36), 2), ((-11, -36), (-30, -43), 2)], ('k', 'k', 'n')); body_r(p, .5, 0, -17)
        neck(p, (6, -13, 2), (13, -11, 1.7), (17, -7, 1.6)); ruff(p, (1, -20), (6, -20), (11, -14), (7, -9), (6, -13), (3, -12)); p.art(ROTHEAD, 15, -10); p.bone((-1, -11), (4, -6), 'uu'); p.art('u.u\n.u.', 4, -5)
        return wing(p, ((-2, -20, 2.4), (-10, -27, 2), (-19, -28, 1.5)), [((-3, -19), (-16, -12), 2.2), ((-7, -23), (-25, -16), 2.2), ((-11, -26), (-32, -20), 2.2), ((-15, -27), (-36, -25), 2), ((-18, -28), (-37, -31), 1.8)], torn=(1,))
    up = pose == 'land'; body = body_r
    if up: wing(p, ((2, -22, 2), (6, -31, 1.8), (4, -40, 1.4)), [((5, -30), (16, -39), 2), ((5, -34), (15, -47), 2), ((4, -39), (9, -52), 2)], ('k', 'k', 'n'))
    else: wing(p, ((3, -22, 2), (11, -23, 1.8), (18, -19, 1.4)), [((9, -22), (13, -8), 2), ((13, -21), (20, -7), 2), ((17, -19), (27, -9), 2)], ('k', 'k', 'n'))
    body(p, -1.05, -1, -16); [p.bone(a, b, 'uu') or p.art('u.u.u\n.u.u.', b[0] - 1, b[1], edge=False) for a, b in (((0, -9), (3, -2)), ((4, -10), (9, -4)))]
    neck(p, (2, -24, 2), (7, -29, 1.7), (12, -27, 1.6)); ruff(p, (-5, -26), (0, -29), (6, -26), (4, -21), (1, -23), (-2, -18), (-4, -22)); p.art(ROTHEAD, 10, -31)
    if up: return wing(p, ((-3, -22, 2.4), (-9, -31, 2), (-10, -41, 1.5)), [((-4, -22), (-20, -18), 2.2), ((-6, -26), (-25, -25), 2.2), ((-8, -30), (-28, -34), 2.2), ((-9, -34), (-27, -43), 2.2), ((-10, -38), (-22, -50), 2), ((-10, -41), (-14, -54), 1.8)], torn=(2,))
    return wing(p, ((-3, -22, 2.4), (-12, -22, 2), (-20, -17, 1.5)), [((-4, -21), (-7, -6), 2.2), ((-8, -21), (-14, -4), 2.2), ((-12, -21), (-21, -3), 2.2), ((-16, -19), (-28, -5), 2), ((-19, -17), (-33, -10), 1.8)], torn=(1,))
# --- facing down and up
EVEN = dict(walk1=dict(y=0, legs=(0, 0), nd=((3, -26, 2.2), (8, -32, 1.8), (6, -38, 1.7), (0, -37, 1.6)), hd=(-7, -37), nu=((0, -28, 2), (-2, -35, 1.7), (3, -37, 1.6)), hu=(1, -41)), walk2=dict(y=-1, legs=(-2, 1), nd=((3, -26, 2.2), (8, -31, 1.8), (6, -36, 1.7), (0, -35, 1.6)), hd=(-7, -35), nu=((0, -28, 2), (-2, -36, 1.7), (4, -38, 1.6)), hu=(2, -42)),
            wind=dict(y=1, legs=(0, 0), nd=((2, -26, 2.2), (7, -33, 1.8), (7, -42, 1.7), (2, -45, 1.6)), hd=(-5, -46), nu=((0, -28, 2), (-4, -33, 1.7), (1, -34, 1.6)), hu=(0, -37)), hit=dict(y=3, legs=(1, -1), nd=((1, -24, 2), (3, -26, 1.8), (0, -18, 1.8)), hd=(-6, -17), nu=((0, -26, 2), (1, -34, 1.8), (0, -41, 1.8)), hu=(-5, -50)))
def coat(p, dy, up):
    m = lambda x, y: (x, y + dy if y < -4 else y); p.shape(DARK, *[m(*c) for c in ((-4, -29), (4, -29), (10, -25), (12, -14), (14, -1), (10, -6), (8, 0), (6, -7), (3, -2), (1, -8), (-2, -3), (-4, -8), (-7, 1), (-8, -6), (-12, 0), (-11, -14), (-10, -25))], d=2)
    for a, b in (((-7, -21), (-8, -9)), ((7, -21), (9, -8))) + ((((-2, -20), (-3, -8)), ((3, -20), (3, -9))) if up else ()): p.mark(tube((*m(*a), .6), (*m(*b), .8)), 'k')
    h = 1 if up else -1; p.mark(poly(*[m(*c) for c in ((h * 8, -14), (h * 11, -15), (h * 11, -8), (h * 9, -6))]), 'k'); p.dots('s', *[m(h * 9 + j, y) for j in (0, 1) for y in (-12, -9)])
    if not up: p.mark(poly(*[m(*c) for c in ((-1, -20), (5, -21), (6, -13), (3, -9), (-1, -12))]), 'k'); [p.dots('W', m(0, y), m(1, y), m(2, y), m(3, y)) or p.dots('s', m(4, y), m(-1, y + 1)) for y in (-18, -15, -12)]
    else: p.dots('W', *[m(0, y) for y in (-23, -21, -19, -17)]); p.dots('s', *[m(0, y) for y in (-22, -20, -18)]); p.dots('w', m(-1, -21), m(1, -19), m(-1, -17))
def half(p, dy, up): w = 1 if up else -1; p.shape(RUST, *[(w * x, y + dy) for x, y in ((-3, -31), (5, -31), (10, -27), (9, -22), (6, -25), (4, -20), (1, -25), (-3, -24), (-5, -28))]); return p.dots('W', (w * 3, -30 + dy), (w * 6, -29 + dy), (w * 8, -27 + dy)).dots('r', (w * -4, -27 + dy), (w * -3, -26 + dy))
def even(pose, up):
    q = EVEN[pose]; p = P(); dy = q['y']
    for w, f in zip((-1, 1), q['legs']): p.bone((w * 4, -6), (w * 4, -1), 'uu'); p.art('u.u.u', w * 4 - 2, f if f > 0 else 0, edge=False)
    if up and pose == 'hit': neck(p, *q['nu']); p.art(CROWN, *q['hu'])
    coat(p, dy, up)
    if up:
        half(p, dy, up)
        if pose != 'hit': neck(p, *q['nu']); p.art(ROTHEAD, *q['hu'])
    else: half(p, dy, up); neck(p, *q['nd']); p.art(FACE, *q['hd'])
    return p
WINGS = dict(dive=(((4, -20, 2.4), (15, -28, 2), (22, -25, 1.5)), (((5, -19), (10, -9), 2.2), ((9, -21), (17, -10), 2.2), ((13, -24), (24, -12), 2.2), ((18, -25), (31, -14), 2), ((21, -25), (35, -20), 1.8))),
             land=(((4, -22, 2.4), (13, -30, 2), (17, -40, 1.5)), (((5, -21), (18, -14), 2.2), ((8, -25), (24, -20), 2.2), ((12, -29), (29, -28), 2.2), ((14, -33), (31, -38), 2.2), ((16, -37), (29, -46), 2), ((17, -40), (24, -52), 1.8))),
             flap=(((4, -22, 2.4), (14, -24, 2), (22, -19, 1.5)), (((5, -21), (8, -6), 2.2), ((9, -22), (15, -4), 2.2), ((13, -23), (22, -4), 2.2), ((18, -21), (29, -6), 2), ((21, -19), (34, -11), 1.8))))
def air(pose, up):                              # both wings out; w -1 has a feather more missing than the other
    p = P(); arm, quills = WINGS[pose]; f = lambda w: (tuple((w * x, y, r) for x, y, r in arm), [((w * a, b), (w * u, v), k) for (a, b), (u, v), k in quills]); dy = 0 if pose != 'dive' else 3
    if up and pose == 'dive': neck(p, (0, -24, 2), (1, -31, 1.8), (0, -35, 1.8)); p.art(CROWN, -5, -43)
    def wings(): [wing(p, *f(w), torn=(1, 3) if w < 0 else (2,)) for w in (-1, 1)]
    def feet(): [p.bone((w * 3, -10), (w * 4, -4), 'uu') or p.art('u.u.u\n.u.u.', w * 4 - 2, -3, edge=False) for w in (-1, 1)]
    if not up: wings()
    else: feet() if pose != 'dive' else None
    [p.shape(DARK, (-2.4, -12), (e, -2 + abs(e) // 3), (2.4, -12)) for e in (-5, 5, 0)] if up else None
    p.solid(ell(0, -18, 7, 8), *DARK, d=2)
    if up: wings(); p.dots('W', *[(0, y) for y in (-22, -20, -18, -16)]); p.dots('s', *[(0, y) for y in (-21, -19, -17, -15)])
    else: p.mark(poly((-3, -20), (4, -21), (4, -13), (0, -11), (-3, -14)), 'k'); [p.dots('W', *[(x, y) for x in range(-2, 2)]) or p.dots('s', (2, y), (-3, y + 1)) for y in (-19, -16, -13)]; feet()
    p.shape(RUST, *[((1 if up else -1) * x, y + 3) for x, y in ((-3, -31), (5, -31), (9, -28), (7, -23), (4, -26), (2, -21), (-1, -25), (-4, -27))])
    if up and pose != 'dive': neck(p, (0, -26, 2), (-2, -33, 1.7), (3, -35, 1.6)); p.art(ROTHEAD, 1, -39)
    if not up: neck(p, *(((1, -24, 2), (3, -26, 1.8), (0, -17, 1.8)) if pose == 'dive' else ((3, -25, 2.2), (8, -31, 1.8), (6, -37, 1.7), (0, -36, 1.6)))); p.art(FACE, *((-6, -16) if pose == 'dive' else (-7, -36)))
    return p
def fig(pose, w): return (air_r(pose) if w == 'r' else air(pose, w == 'u')) if pose in WINGS else side(pose) if w == 'r' else even(pose, w == 'u')
def load():
    F = {f'{n}_{w}': Cell(ink(fig(n, w).px)) for w in 'rdu' for n in ('walk1', 'walk2', 'wind', 'hit', 'dive', 'land', 'flap')}
    assert F['walk1_r'].px == cell(again.vul_r1()).px, 'the stand is not the picked one'
    F['_count'] = (len(F), 2); F['fx_shade1'], F['fx_shade2'] = cell(again.shade(0)), cell(again.shade(1)); return F
if __name__ == '__main__':
    F = load(); print(F['_count']); contact([(k, c) for k, c in F.items() if k != '_count'], '/home/can/Documents/rpg/agent/scratch/mobs/check/vul_sheet.png', 4, 390)
