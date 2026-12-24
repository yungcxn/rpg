"""arches.py: Ten Fingers. he climbs off his feet onto the tips of his wing fingers, a cathedral that walks. drawn flat, by hand: every part is a shape in px round his feet
(x right, y down, ground 0), laid back to front, each with its own ink; the kit only calls paint. st: which finger is up and how far, how deep the body hangs."""
from scene import *
from skulls import curve
FORM = {2: Form(2), 3: Form(3)}
FACES = {('front', 3): '''
...kkkkkkk...
..krrrrrrwk..
.krrrrrrrrwk.
krrrrrrrrrwwk
kkkrrrrrrrkkk
kwkkkrrrkkkwk
krookkrkkoowk
.krrorrrorwk.
.kwrrrrrrwwk.
..kwrrrrrwk..
..kkrrrrwkk..
...krrrrwk...
...krrrrwk...
...krrrrwk...
...krrrrwk...
...krrrrwk...
...krrrrwk...
...kWrrwWk...
...kWkkkWk...
...kkwwwkk...
.....kkk.....''', ('side', 3): '''
...kkkkkk...........
.kkrrrrrrkk.........
krrrrrrrrrrk........
krrkkkrrrrrrkk......
krrrrkkkrrrrrrk.....
kwrrwookkrrrrrrk....
kwwrrwwrrrrrrrrrk...
.kwwrrrrrrrrrrrrrk..
.kwwwkkkrrrrrrrrrrk.
..kwwwwkWkkrrrrrkrk.
...kwwwwkkWkkrrrrrrk
....kkwwwwkkWkkrrrrk
......kwwwwwwkkWkkrk
.......kkwwwwwwkkWk.
.........kkwwwwwkWk.
...........kkkkkkk..''', ('front', 2): '''
...kkk...
..krrwk..
.krrrrwk.
krrrrrwwk
kkrrrrwkk
kokkrkkok
krookoowk
.krrrwwk.
.kwrrrwk.
..krrwk..
..krrwk..
..krrwk..
.kkrrwkk.
.kWrrwWk.
.kWkkkWk.
.kkwwwkk.
...kkk...''', ('side', 2): '''
..kkkkkk........
.krrrrrrkk......
krrrrrrrrrk.....
krrkkkrrrrrkk...
krrrrkkkrrrrrk..
kwrrwookkrrrrrk.
kwwrrwwrrrrrrrrk
.kwwkkkrrrrrrkrk
..kwwwkWkkrrrrrk
...kkwwwkkWkkrrk
.....kwwwwwkkWkk
......kkwwwwwkWk
........kkkkkkk.'''}
FACES = {k: {(x, y): c for y, r in enumerate(g.split()) for x, c in enumerate(r) if c != '.'} for k, g in FACES.items()}
def shaded(own, dark, dx=1, dy=1): return {(x, y): dark if (x + dx, y) not in own or (x, y + dy) not in own and (x + dx, y + dy) not in own else c for (x, y), c in own.items()}
def tube(pts, a='r', b='w', dx=1, dy=1):             # a tapered curve, lit from the upper left
    own = {}
    for cx, cy, r in curve(pts):
        for y in range(math.floor(cy - r), math.ceil(cy + r) + 1):
            for x in range(math.floor(cx - r), math.ceil(cx + r) + 1):
                if math.hypot(x - cx, y - cy) <= r: own[x, y] = a
    return shaded(own, b, dx, dy)
horn = lambda pts: tube(pts, 's', 'u')
class Post:                                          # a wing finger: from the wrist through its knuckle down to the claw it stands on, a run of px a row
    def __init__(s, pts, w=3, tone='rw', claw='su'):
        s.mid = {}; s.px = {}; s.y0, s.y1, s.w = round(pts[0][1]), round(pts[-1][1]), w; ky = pts[1][1]; way = 1 if pts[1][0] > pts[0][0] else -1
        for y in range(s.y0, s.y1 + 1):
            (a, b), (d, e) = pts[:2] if y < ky else pts[1:]; m = s.mid[y] = a + (d - a) * (y - b) / ((e - b) or 1)
            left = s.y1 - y; m = s.mid[max(s.y0, s.y1 - 3)] if left < 3 else m; full = w - (w > 3 and left < 11); n = min(full, left + 1); x0 = round(m - (w - 1) / 2) + (full - n + 1) // 2 * (n < full); lit, dim = claw if left < max(4, full) else tone
            for j in range(n): s.px[x0 + j, y] = dim if 0 < j == n - 1 else lit
def vault(a, b, spring, rise, c='w'):                # the skin between two fingers, its hem a pointed arch
    out = {}
    for y in range(max(a.y0, b.y0), spring + 1):
        p, q = sorted((a.mid[min(y, a.y1)], b.mid[min(y, b.y1)])); half = max(1, (q - p) / 2 - a.w / 2)
        for x in range(round(p), round(q) + 1):
            if y <= spring - rise * (max(0, min(x - p, q - x) - a.w / 2) / half) ** .6: out[x, y] = c
    return out
def lay(px, *forms, weld=()):                        # weld: (x, y, r) places where he grows out of what lies under it, no ink there
    u = {}; [u.update(f) for f in forms]; near = lambda x, y: ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)); gaps = {q for p in u for q in near(*p) if q not in u}; u.update({q: 'w' for q in gaps if all(n in u for n in near(*q))})
    for x, y in u:
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if q not in u and not any(q in px and math.hypot(q[0] - a, q[1] - b) < r for a, b, r in weld): px[q] = 'k'
    px.update(u)
def face(px, k, x, y): px.update({(a + x, b + y): c for (a, b), c in FACES[k].items()})
def rows(poly, c='w'):                               # a flat filled shape
    out = {}
    for y in range(math.floor(min(p[1] for p in poly)), math.ceil(max(p[1] for p in poly)) + 1):
        xs = sorted(a + (y + .01 - b) * (d - a) / (e - b) for (a, b), (d, e) in zip(poly, poly[1:] + poly[:1]) if (b <= y + .01) != (e <= y + .01))
        for a, b in zip(xs[::2], xs[1::2]): out.update({(x, y): c for x in range(math.ceil(a - .3), math.floor(b + .3) + 1)})
    return out
def sides(s): return lambda *q: [(p[0] * s, *p[1:]) for p in q]
def fingers(m, s, W, spec, up, w):                   # (knuckle x y, tip x y) each, a lifted one bends at its knuckle
    out = []
    for j, (kx, ky, tx, ty) in enumerate(spec): u = up.get(s * (j + 1), 0); out.append(Post(m(W, (kx + u * .4, ky - max(0, u) * .4), (tx - u * .4 * (1 if tx > W[0] else -1), ty - u)), w))
    return out
def hand(px, m, s, W, inner, outer, spar, rib, body, hem, up, w):
    """one wing from the front: two fingers planted, a pointed arch of skin between them, half an arch to the body; outside the raised spar and a short rib carry the open sail"""
    F = fingers(m, s, W, (inner, outer), up, w); u = up.get(3 * s, 0); spring, rise = hem; mid = sum(f.mid[spring - rise // 2] for f in F) / 2; mix = lambda p, q, t, x, y: (p[0] + (q[0] - p[0]) * t + x, p[1] + (q[1] - p[1]) * t + y)
    tip = (spar[0] + u * .5, spar[1] + u * .6); end = (rib[0], rib[1] - u * .4); foot = mix(outer[:2], outer[2:], .55, 0, 0)
    sail = rows(m(W, tip, mix(tip, end, .3, -3.4, 0), mix(tip, end, .62, -3.4, 0), end, mix(end, foot, .4, -2.4, 0), foot, outer[:2])); arch = vault(F[0], F[1], spring, rise); half = rows(m(*body, W, inner[:2], (inner[0] + .5, spring - 4), (inner[0] - 2.6, spring - rise * .5)))
    px.update({q: 'k' for q in vault(F[0], F[1], spring + 1, rise - 1)}); arch.update({(x, y): 'r' for x, y in arch if (x, y + 1) not in arch and abs(x - mid) < 3})
    lay(px, sail, half, arch, tube(m((*W, 1), (*mix(W, end, .5, 0, -1.5), 1), (*mix(W, end, .93, 0, 0), .8)), 'r', 'r'), tube(m((*W, 2), (*mix(W, tip, .5, 1, 0), 1.5), (*tip, .6))), *[f.px for f in F])
def front3(up, dip, br):
    px = {}; dy = dip - br; W = (13, -30 + dip)
    lay(px, tube([(22, -7, 1.5), (26, -6, 1.5), (28.4, -9.6, 1.3), (28, -13, 1), (26, -15.4, .5)]))
    lay(px, tube([(0, -27 + dy, 5.4), (0, -21 + dy, 3.6)], 'w', 'w')); lay(px, horn([(0, -31 + dy, 1.5), (0, -36 + dy, .4)]))
    for s in (-1, 1):
        m = sides(s); hand(px, m, s, W, (11, -14, 9, 1), (21.4, -19, 23, -2), (25, -40 + dip), (29, -22 + dip), ((4, -27 + dy), (4, -20 + dy)), (-9, 9), up, 5); lay(px, tube(m((3, -26 + dy, 3.6), (8, -28 + dy, 3), (13, -30 + dip, 2.6))))
    lay(px, tube([(0, -29 + dy, 2.6), (0, -25 + dy, 3)], 'r', 'w'))
    for s in (-1, 1): lay(px, horn([(4 * s, -23, 1.8), (7.6 * s, -28, 1.6), (6.6 * s, -38, .5)]))
    face(px, ('front', 3), -6, -26); return px
def side3(up, dip, br):
    px = {}; dy = dip - br; W = (-1, -33 + dip); far = [Post(((5, -31 + dip), (14, -18), (20 - up.get(4, 0) * .4, -1 - up.get(4, 0))), 3, 'ww', 'uu'), Post(((5, -31 + dip), (8, -18), (10, -1)), 3, 'ww', 'uu')]
    lay(px, vault(*far, -10, 11), *[f.px for f in far]); lay(px, tube([(-11, -22 + dy, 3), (-20, -19 + dy, 2.2), (-26, -23 + dy, 1.8), (-27, -32 + dy, 1.4), (-21, -36 + dy, .5)]))
    lay(px, horn([(-23, -8 + dy, 1.4), (-22, -4 + dy, .4)])); lay(px, tube([(-12, -18 + dy, 4), (-18, -17 + dy, 2.8), (-22, -14 + dy, 1.9), (-23, -9 + dy, 1.5)], 'w', 'w'))
    for x, y in ((-14, -24), (-8, -27)): lay(px, horn([(x, y + dy, 1.6), (x - 3, y - 7 + dy, .4)]))
    lay(px, tube([(-14, -21 + dy, 2.8), (-4, -23 + dy, 4.6), (7, -24 + dy, 4.4)]), weld=((-14, -21 + dy, 4),))
    lay(px, tube([(6, -24 + dy, 4.4), (10, -31 + dy, 3.4), (15, -34, 2.6), (17, -28, 2.4)]), weld=((5, -24 + dy, 6),))
    F = fingers(lambda *q: list(q), 1, W, ((-11, -20, -16.6, 0), (-3, -20, -4, 0), (7, -20, 11, 0)), up, 4)
    lay(px, vault(F[0], F[1], -10, 11), vault(F[1], F[2], -10, 11), *[f.px for f in F]); lay(px, horn([(-1, -34 + dip, 1.7), (2, -36 + dip, 1.2), (3, -39 + dip, .5)])); lay(px, tube([(6, -23 + dy, 3), (4, -28 + dy, 2.7), (-1, -33 + dip, 2.2)]), weld=((7, -21 + dy, 5.5),))
    for a in ([(21, -25, 1.4), (22, -32, 1.2), (20, -40, .4)], [(17, -25, 1.8), (17, -32, 1.6), (14, -41, .5)]): lay(px, horn(a))
    face(px, ('side', 3), 11, -27); return px
def front2(up, dip, br):
    px = {}; dy = dip - br; W = (12, -23 + dip)
    lay(px, tube([(20, -5, 1.3), (24, -5, 1.2), (25.4, -8, 1), (25, -11, .4)]))
    for s in (-1, 1): m = sides(s); lay(px, Post(m((4, -15 + dy), (5, -8), (4, -2)), 3, 'ww', 'uu').px)
    lay(px, tube([(0, -19 + dy, 4.6), (0, -15 + dy, 4)], 'w', 'w'))
    for s in (-1, 1):
        m = sides(s); hand(px, m, s, W, (12, -12, 11, 1), (19, -14, 21.4, -1), (22, -32 + dip), (25.4, -17 + dip), ((4, -20 + dy), (4, -15 + dy)), (-7, 7), up, 4); lay(px, tube(m((3, -21 + dy, 3), (7, -22 + dy, 2.5), (12, -23 + dip, 2.1))))
    for s in (-1, 1): lay(px, horn([(3 * s, -20, 1.5), (6 * s, -24, 1.2), (6.6 * s, -32, .4)]))
    face(px, ('front', 2), -4, -22); return px
def side2(up, dip, br):
    px = {}; dy = dip - br; W = (-2, -26 + dip); far = [Post(((5, -24 + dip), (13, -13), (17, -1)), 3, 'ww', 'uu')]
    lay(px, far[0].px); lay(px, tube([(-11, -17 + dy, 2.6), (-19, -15 + dy, 2), (-25, -18 + dy, 1.6), (-26, -26 + dy, 1.1), (-22, -30 + dy, .4)]))
    lay(px, Post(((-9, -14 + dy), (-8, -8), (-10, -1)), 3, 'ww', 'uu').px); lay(px, tube([(-10, -16 + dy, 3.4), (-7, -11 + dy, 2.4)], 'w', 'w'))
    lay(px, horn([(-8, -21 + dy, 1.4), (-11, -26 + dy, .4)])); lay(px, tube([(-13, -16 + dy, 2.6), (-4, -18 + dy, 4), (5, -20 + dy, 3.8)]), weld=((-13, -16 + dy, 4),))
    lay(px, tube([(4, -20 + dy, 3.8), (9, -26 + dy, 3), (12, -26, 2.4), (13, -21, 2.2)]), weld=((3, -20 + dy, 5),))
    F = fingers(lambda *q: list(q), 1, W, ((-11, -17, -15, -7), (-2.4, -16, -3, 0), (5, -16, 9, 0)), up, 3)
    lay(px, vault(F[0], F[1], -10, 5), vault(F[1], F[2], -7, 10), *[f.px for f in F]); lay(px, horn([(-2, -27 + dip, 1.5), (1, -29 + dip, 1), (2, -31.4 + dip, .4)])); lay(px, tube([(5, -18 + dy, 2.7), (3, -22 + dy, 2.4), (-2, -26 + dip, 2)]), weld=((6, -17 + dy, 5),))
    lay(px, horn([(15, -20, 1.6), (14, -26, 1.4), (10, -33, .4)])); face(px, ('side', 2), 9, -23); return px
BREATH = (0, 0, 0, 1, 1, 1, 1, 0)
FRONT, SIDE = (-3, -2, -1, 1, 2, 3), (1, 2, 3, 4, 5, 6)      # who lifts in the six beats of the drumming; from the side the far hand's front finger is the fourth
TAP, BEATS = (1, 3, 4, 5, 5, 4, 2, 0), (44, 58, 69, 77, 83, 88)      # a finger's way up and down, and when each begins: slow, then faster
FEEL = (-1, -1, -2, -3, -4, -5, -5, -5, -4, -3, -2, -1)      # level 2: the outer finger, still in the air, feels for the ground
def beat(t, a, way, slow=1): return way[(t - a) // slow] if 0 <= t - a < len(way) * slow else 0
def paint(px, F, S, dep, lv, i, P, view):
    st = P.st or (0,) * 7; px.clear(); draw = {(2, 'front'): front2, (3, 'front'): front3, (2, 'side'): side2}.get((lv, view), side3)
    px.update(draw({k: u for k, u in zip(FRONT if view == 'front' else SIDE, st) if u}, st[6], BREATH[i % 8]))
def under(me, sc):                                   # a shadow as wide as he stands
    r = {2: 21, 3: 27}[me.level]; sc.flat(Cell({(x, y): 'g' for x in range(-r, r + 1) for y in range(-3, 5) if (x / r) ** 2 + ((y - .5) / 3.6) ** 2 <= 1}), me.x - (3 * me.f if me.dir in ('left', 'right') else 0), me.y); return True
def live(me):
    t = me.c.t % 144
    if me.level == 2: a, b = beat(t, 50, FEEL, 2), beat(t, 66, FEEL, 2); me.st = (a, 0, 0, 0, 0, b, 0) if me.dir == 'down' else (a, 0, 0, 0, 0, 0, 0)
    else: me.st = (*(beat(t, b, TAP, 2 if j < 2 else 1) for j, b in enumerate(BEATS)), 1 if 46 <= t < 92 else 2 if 92 <= t < 102 else 1 if 102 <= t < 112 else 0)
