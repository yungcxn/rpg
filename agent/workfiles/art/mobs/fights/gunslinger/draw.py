# draw.py: the gunslinger's whole frames from three sides, out of one rig; the stand facing right is the pick px for px
# six ribs of pipe, three rows of two: from the front between the coat's edges, from behind as light through six burnt slits;
# load() keeps which px are which rib in F['_ribs'], so the fight can put them out one by one, and each gun's mouth in F['_mouth']
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import open4
from open4 import STEEL, IRON
COAT, LINE, HATC, SCARF = ('w', 'u', 'o'), ('k', 'w', 'w'), ('k', 'w', 'u'), ('w', 'r', 'r')
def gun(p, x, y, t, k=1.0, m=1):                # the pick's gun; k shortens it toward the eye, m -1 its grip on the other side
    p.shape(STEEL, *[(a * k if a > 4 else a, b * m) for a, b in ((0, -1.6), (13, -1.6), (13, 1), (4, 1), (1, 5), (-2, 4))], at=(x, y), turn=t)
    a = math.radians(t); p.mouths.append((round(x + 14 * k * math.cos(a)), round(y + 14 * k * math.sin(a)))); return p
def rib(p, x, y, w=3):                          # one pipe, two px thick
    q = {(x + i, y) for i in range(w)}; low = {(x + i, y + 1) for i in range(w)}
    for a in q: p.px[a] = 'y'
    for a in low: p.px[a] = 'b'
    p.ribs.append(q | low)
def ribs(p, x, y, w=3, gap=1, pitch=3, lean=0):         # three rows of two
    for r in range(3): [rib(p, x + g * (w + gap) + round(lean * r), y + r * pitch, w) for g in (0, 1)]
MUZZLE = '''
.nbbbn.
.byyyb.
byWWyyb
byWkkyb
bbykkbn
.bbbbn.
..nbn..'''
def eye_on(p, x, y): p.art(MUZZLE, x - 3, y - 3); p.shape(IRON, (x - 1, y + 4), (x + 3, y + 4), (x + 3, y + 8), (x, y + 8)); p.mouths.append((x, y + 2)); return p     # the gun looks at you
def new(): p = P(); p.ribs = []; p.mouths = []; return p
def leg(p, hip, foot, toe=0, l=0):              # two px of pipe, a flat iron foot; toe: seen from the front
    p.bone(hip, (foot, -1 - l), 'nb'); return p.art('kkkk' if not toe else 'kkk', foot - 1, -l)
def iron(p, *q, r=(1.6, 1.4, 1.3)): return p.limb(IRON, *[(*a, s) for a, s in zip(q, r)])
def sleeve(p, *q, r=(2.6, 2.2, 1.8)): return p.limb(COAT, *[(*a, s) for a, s in zip(q, r)])
def scarf(p, dx, dy, way):
    if way == 'r': return p.shape(SCARF, *[(x + dx, y + dy) for x, y in ((-5, -33), (5, -33), (3, -29), (-6, -28))])
    if way == 'd': return p.shape(SCARF, *[(x + dx, y + dy) for x, y in ((-6, -33), (6, -33), (6, -30), (1, -26), (-1, -26), (-6, -30))])
    p.shape(SCARF, *[(x + dx, y + dy) for x, y in ((-6, -33), (6, -33), (6, -29), (-6, -29))]); return p.shape(SCARF, *[(x + dx, y + dy) for x, y in ((-2, -31), (2, -31), (2.6, -22), (0, -19), (-2, -22))])
def head(p, dx, dy, way, hat=(0, 0), turn=0):   # hat: how far it has left the head
    m = lambda *q: [(x + dx, y + dy) for x, y in q]
    if way == 'r': p.shape(IRON, *m((-3, -39), (6, -39), (6, -33), (-3, -33))); p.art('oss\nsWW\noss', 3 + dx, -37 + dy); crown = ((-11, -39), (-5, -40), (-4, -46), (0, -45), (5, -46), (6, -40), (15, -40), (12, -37), (-9, -37))
    else:
        p.shape(IRON, *m((-5, -39), (5, -39), (5, -33), (-5, -33))); crown = ((-14, -40), (-6, -40), (-5, -46), (0, -44.5), (5, -46), (6, -40), (14, -40), (11, -37), (-11, -37))
        if way == 'd': p.art('osso\nsWWs\nosso', -2 + dx, -37 + dy)
        else: p.dots('b', *m((-2, -35), (1, -35))); p.dots('n', *m((-2, -34), (1, -34)))
    x, y = dx + hat[0], dy - 38 + hat[1]; return p.shape(HATC, *[(a, b + 38) for a, b in crown], at=(x, y), turn=turn, d=1)
# --- facing right
def side(pose):
    p = new(); w = pose == 'walk2'
    if pose in ('walk1', 'walk2'):
        if not w: q = open4.gun_c(); q.ribs = [{(1, -26), (4, -25)}, {(2, -26), (3, -26)}, {(0, -23), (1, -23)}, {(2, -23), (3, -23), (4, -22)}, {(2, -20)}, {(3, -20), (4, -19)}]; q.mouths = [(29, -31), (15, -14)]; return q
        leg(p, (2, -11), 1, l=2); leg(p, (-1, -11), -1); iron(p, (4, -28), (10, -25), (15, -26)); gun(p, 15, -27, -4); p.part(poly((-3, -30), (4, -30), (4, -13), (-3, -13)), 'k')
        for y in (-27, -24, -21): p.dots('y', *[(x, y) for x in range(-1, 4)]); p.dots('b', (4, y + 1)); p.ribs += [{(0, y), (1, y)}, {(2, y), (3, y), (4, y + 1)}]
        p.shape(COAT, (-3, -32), (1, -31), (-1, -21), (4, -5), (0, -2), (-4, -4), (-9, -2), (-11, -5), (-8, -15), (-8, -27), d=2); p.mark(tube((-5, -25, .6), (-6, -8, .7)), 'w')
        scarf(p, 0, -1, 'r'); head(p, 0, -1, 'r'); sleeve(p, (-4, -29), (-8, -21), (0, -18)); return gun(p, 1, -18, 20)
    if pose[:3] in ('aim', 'kic'):              # planted wide, the coat pushed back off the ribs
        far, kick = pose[-1] == '1', pose[0] == 'k'; b = -1 if kick else 0; leg(p, (3, -10), 9); leg(p, (-2, -10), -8)
        if far: iron(p, (4 + b, -27), *(((9, -26), (12, -32)) if kick else ((11, -28), (18, -28)))); gun(p, *((13, -34, -48) if kick else (19, -29, 0)))
        else: iron(p, (4 + b, -26), (9, -21), (13, -17)); gun(p, 13, -17, 36)
        p.part(poly((-5 + b, -30), (4 + b, -30), (6 + b, -25), (5 + b, -15), (3, -9), (-5, -9)), 'k'); ribs(p, -3 + b, -24, 3, 1, 4 if far else 3); p.dots('n', (1, -11), (2, -11), (-1, -11))
        p.shape(COAT, (-4 + b, -31), (0 + b, -30), (-3 + b, -25), (-4, -12), (-1, -7), (-5, -3), (-9, -6), (-14, -1), (-17, -5), (-11, -14), (-9 + b, -26), d=2); p.mark(tube((-7, -23, .6), (-11, -7, .7)), 'w')
        scarf(p, b, 0, 'r'); head(p, b, 0, 'r')
        if far: sleeve(p, (-5, -28), (-9, -20), (-5, -13)); return gun(p, -4, -12, 26)
        sleeve(p, (-4 + b, -28), *(((3, -26), (7, -31)) if kick else ((4, -29), (11, -28)))); return gun(p, *((8, -34, -48) if kick else (13, -29, 0)))
    if pose == 'open':                          # arms thrown wide, an edge of the coat in each fist: nothing before the pipes
        leg(p, (3, -10), 7); leg(p, (-2, -10), -7); gun(p, 18, -29, -74)
        p.shape(LINE, (2, -30), (9, -29), (18, -27), (19, -20), (15, -9), (12, -11), (9, -6), (3, -9), d=1); p.mark(tube((18, -26, .6), (16, -11, .6)), 'u'); p.mark(tube((10, -27, .5), (10, -10, .5)), 'k')
        gun(p, -19, -32, -112, 1, -1); p.shape(COAT, (-2, -31), (-10, -31), (-19, -31), (-23, -22), (-21, -8), (-17, -11), (-13, -4), (-8, -8), (-4, -4), (-3, -14), d=2); p.mark(tube((-10, -28, .6), (-14, -8, .6)), 'w'); p.mark(tube((-16, -28, .5), (-19, -13, .5)), 'w')
        p.part(poly((-5, -30), (6, -30), (6, -11), (-5, -11)), 'k'); ribs(p, -4, -26, 4, 1, 5); p.dots('n', *[(0, y) for y in range(-27, -12)]); p.shape(IRON, (-4, -12), (5, -12), (4, -9), (-3, -9))
        scarf(p, 0, 0, 'r'); head(p, 0, 0, 'r'); iron(p, (7, -28), (13, -30), (18, -28)); sleeve(p, (-4, -28), (-12, -32), (-18, -30)); return p
    leg(p, (0, -11), 9, l=4); leg(p, (-4, -10), -7)                                                         # hit: folded round the blow, the hat leaves him
    iron(p, (0, -27), (9, -30), (15, -24)); gun(p, 16, -23, 48); p.shape(LINE, (-4, -29), (4, -30), (13, -25), (15, -14), (10, -16), (7, -10), (0, -11), d=1); p.mark(tube((12, -25, .6), (13, -16, .6)), 'u')
    p.part(poly((-9, -30), (1, -30), (4, -11), (-6, -11)), 'k'); ribs(p, -7, -26, 4, 1, 5, .9); p.dots('n', *[(-3 + (y + 27) // 5, y) for y in range(-27, -12)])
    p.shape(COAT, (-7, -31), (-3, -31), (-8, -24), (-6, -12), (-5, -6), (-11, -5), (-15, -9), (-22, -7), (-22, -12), (-16, -18), (-13, -27), d=2); p.mark(tube((-11, -25, .6), (-15, -11, .6)), 'w'); scarf(p, -6, 0, 'r'); head(p, -8, 1, 'r', (-2, -4), -20)
    sleeve(p, (-9, -28), (-17, -25), (-20, -31)); return gun(p, -21, -33, -100, 1, -1)
# --- facing down and up
def even(pose, up):                             # w: the step
    p = new(); w = pose == 'walk2'; b = -1 if w else 0; g = -1 if up else 1; way = 'u' if up else 'd'; far = pose[-1] == '1'; kick = pose[0] == 'k'; m = lambda x, y: (x * g, y)
    limb = lambda s, *q: (iron if s > 0 else sleeve)(p, *[m(*a) for a in q])            # the pick's far arm is bare iron, the near one a sleeve
    def hold(x, y, t, k=1.0, s=1): gun(p, x * g, y, 180 - t if up else t, k, s * g)
    def body(open_=0):
        if up:
            p.shape(COAT, (-7, -31 + b), (7, -31 + b), (9, -20 + b), (11, -4), (7, -2), (4, -5), (1, -3), (-1, -3), (-4, -5), (-7, -2), (-11, -4), (-9, -20 + b), d=2); p.mark(tube((0, -12 + b, .6), (0, -3, .6)), 'k')
            for s in (-1, 1): p.mark(tube((s * 6, -16 + b, .6), (s * 7, -6, .6)), 'w')
            slits(0, b); return
        p.part(poly((-6, -30 + b), (6, -30 + b), (6, -11 + b), (-6, -11 + b)), 'k'); ribs(p, -4, -24 + b, 4, 1, 4); p.dots('n', *[(0, y + b) for y in range(-25, -11)])
        for s in (-1, 1): p.shape(COAT, *[(s * x, y) for x, y in ((3, -32 + b), (8, -31 + b), (9, -20 + b), (12 + open_, -4), (8 + open_, -2), (6 + open_, -5), (3 + open_, -3), (5, -20 + b))], d=2); p.mark(tube((s * 8, -18 + b, .5), (s * (9 + open_), -6, .5)), 'w')
    def slits(dx, dy):
        for r in range(3):
            for s in (-1, 1): x = dx + (-6 if s < 0 else 2); y = -26 + r * 4 + dy; p.part({(x + i, y - 1 + j) for i in range(4) for j in range(3)} | {(x + (4 if s > 0 else -1), y)}, 'k', edge=False); rib(p, x, y, 4)
    def top(dx=0, dy=0, **k): scarf(p, dx, dy, way); head(p, dx, dy, way, **k)
    if pose in ('walk1', 'walk2'):
        leg(p, (3, -10), 3 if w else 4, 1, 3 if w else 0); leg(p, (-4, -10), -4 if w else -5, 1)
        if up:                                  # the guns are before him: the arms go in, only the barrels show
            for s in (-1, 1): hold(s * 11, -17 + b, 90 - s * 22, .8, s)
            body(); limb(1, (8, -28 + b), (12, -22 + b), (11, -18 + b)); limb(-1, (-8, -28 + b), (-13, -22 + b), (-11, -18 + b)); top(0, b); return p
        body(); limb(1, (8, -28 + b), (13 + w, -23 + b), (11 + w, -18)); hold(11 + w, -17, 74 - 14 * w, .8, -1); limb(-1, (-8, -28 + b), (-13 + w, -21 + b), (-10 + 2 * w, -16)); hold(-10 + 2 * w, -15, 106 - 14 * w, .8); top(0, b); return p
    if pose[:3] in ('aim', 'kic'):
        leg(p, (3, -10), 7, 1); leg(p, (-4, -10), -8, 1); s = 1 if far else -1
        if up:
            hold(-s * 12, -16, 90 - -s * 26, .8, -s); hold(*((s * 18, -37, -90 + s * 44, .9, s) if kick else (s * 16, -35, -90 - s * 4, .95, s))); body(); limb(-s, (-s * 8, -28), (-s * 13, -22), (-s * 12, -17))
            limb(s, (s * 7, -28), *(((s * 15, -29), (s * 17, -35)) if kick else ((s * 14, -27), (s * 16, -33)))); top(); return p
        body(1); limb(-s, (-s * 8, -28), (-s * 14, -22), (-s * 13, -16)); hold(-s * 13, -15, 90 - -s * 28, .8, s)
        top(); limb(s, (s * 8, -28), *(((s * 14, -26), (s * 14, -33)) if kick else ((s * 14, -26), (s * 11, -20)))); hold(s * 14, -35, -90 + s * 24, .9, s) if kick else eye_on(p, s * 11, -22); return p
    if pose == 'open':
        leg(p, (3, -10), 5, 1); leg(p, (-4, -10), -6, 1); wing = ((4, -31), (11, -33), (20, -32), (24, -24), (22, -9), (18, -12), (14, -5), (9, -8), (4, -4))
        for s in (-1, 1): hold(s * 20, -33, -90 + s * 18, .9, s)
        for s in (-1, 1): p.shape(COAT if up else LINE, *[(s * x, y) for x, y in wing], d=2 if up else 1); p.mark(tube((s * 11, -29, .5), (s * 13, -8, .5)), 'w' if up else 'k'); p.mark(tube((s * 17, -29, .5), (s * 19, -13, .5)), 'w' if up else 'k'); p.mark(tube((s * 20, -31, .6), (s * 23, -23, .6), (s * 21, -11, .6)), 'u')
        if up: p.shape(COAT, (-7, -31), (7, -31), (8, -18), (7, -4), (4, -6), (0, -3), (-4, -6), (-7, -4), (-8, -18), d=2); p.mark(tube((0, -14, .6), (0, -4, .6)), 'k'); slits(0, 0)
        else: p.part(poly((-7, -30), (7, -30), (6, -10), (-6, -10)), 'k'); ribs(p, -5, -26, 5, 1, 5); p.dots('n', *[(0, y) for y in range(-27, -12)]); p.shape(IRON, (-5, -12), (5, -12), (4, -9), (-4, -9))
        for s in (-1, 1): limb(s, (s * 7, -29), (s * 14, -33), (s * 20, -31))
        top(); return p
    leg(p, (3, -11), 8, 1, 3); leg(p, (-4, -10), -8, 1)                                                     # hit
    hold(16, -36, -50, .9, 1); hold(-17, -20, 130, .9)
    for s in (-1, 1): p.shape(COAT if up else LINE, *[(s * x, y) for x, y in ((3, -30), (10, -29), (16, -25), (19, -13), (14, -15), (12, -7), (7, -10), (3, -5))], d=2 if up else 1); p.mark(tube((s * 15, -25, .6), (s * 17, -15, .6)), 'u')
    if up: p.shape(COAT, (-7, -30), (7, -30), (9, -18), (6, -5), (2, -7), (-2, -4), (-7, -6), (-8, -18), d=2); p.mark(tube((1, -14, .6), (0, -5, .6)), 'k'); slits(0, 1)
    else: p.part(poly((-7, -29), (6, -29), (7, -10), (-5, -10)), 'k'); ribs(p, -6, -25, 5, 1, 5, .6); p.dots('n', *[(-1 + (y + 27) // 7, y) for y in range(-26, -12)]); p.shape(IRON, (-4, -12), (6, -12), (5, -9), (-3, -9))
    limb(1, (7, -28), (14, -28), (15, -34)); limb(-1, (-7, -28), (-14, -27), (-17, -21)); top(-2 * g, 2, hat=(-2 * g, -5), turn=-16 * g); return p
POSES = ('walk1', 'walk2', 'aim1', 'kick1', 'aim2', 'kick2', 'open', 'hit')
def fig(way, pose): return side(pose) if way == 'r' else even(pose, way == 'u')
def stone(p):                                   # a standing stone, as high as a man
    p.shape(('n', 'b', 'y'), (-11, 0), (-13, -7), (-10, -16), (-4, -21), (4, -20), (10, -13), (13, -5), (12, 1), (-9, 1), d=3); p.mark(tube((-3, -17, .5), (0, -10, .5), (-3, -5, .5)), 'n'); p.mark(tube((5, -12, .5), (8, -6, .5)), 'n'); p.dots('y', (-7, -9), (-6, -9), (3, -15), (4, -15), (1, -4)); p.dots('g', (-11, -1), (-10, -1), (-10, 0), (9, 0), (10, 0), (10, -1), (3, 0)); return p
def halves(p):                                  # six rounds were enough for it
    q = stone(P()).px; cut = lambda y: round(1.5 * math.sin(y * .9))
    for (x, y), v in q.items():
        k = x - cut(y)
        if abs(k) < 1: continue
        p.px[x + (-3 + round(y * .34) if k < 0 else 4 - round(y * .26)), y + (k > 0)] = 'n' if abs(k) < 2.5 else v
    return p
def empty(p):                                   # the coat with nobody in it
    p.shape(LINE, (-4, -30), (5, -30), (6, -12), (-4, -12)); p.shape(COAT, (3, -32), (10, -31), (19, -27), (20, -23), (11, -23), (11, -12), (16, -2), (10, -4), (7, -1), (4, -6), (5, -20), d=2); p.shape(COAT, (-3, -32), (-9, -31), (-18, -34), (-21, -31), (-11, -23), (-10, -12), (-17, -4), (-11, -4), (-8, 0), (-4, -5), (-4, -20), d=2); return scarf(p, 0, 0, 'd')
def heap(p):                                    # and what is left of it on the grass, over his iron feet
    p.shape(COAT, (-22, 0), (-20, -4), (-13, -5), (-8, -10), (-1, -13), (5, -11), (10, -6), (17, -5), (23, -1), (20, 2), (8, 1), (2, 3), (-6, 1), (-15, 3), d=2); p.mark(tube((-3, -11, .6), (-9, -3, .7)), 'w'); p.mark(tube((3, -10, .6), (5, -2, .7)), 'w'); p.mark(tube((10, -4, .5), (15, -1, .5)), 'w')
    p.shape(SCARF, (-3, -13), (4, -12), (7, -8), (3, -6), (-1, -9)); p.dots('y', (-15, 1), (-14, 1), (-13, 1)); p.dots('b', (-15, 2), (-14, 2)); return p
def things():
    a = P(); a.shape(HATC, (-14, -3), (-6, -3), (-5, -9), (0, -7.5), (5, -9), (6, -3), (14, -3), (11, 0), (-11, 0), d=1); g = new(); gun(g, -6, -3, 0); b = P(); b.art('.bb.\nbssn\nbsWn\n.nn.', -2, -4)
    shot = {**{(x, y): 'W' for x in (2, 3, 4) for y in (-1, 0, 1)}, **{(x, y): 's' for x in (-1, 0, 1) for y in (-1, 0, 1)}, **{(x, 0): 'o' for x in range(-6, -1)}, (-2, -1): 'o', (-2, 1): 'o', (5, 0): 'W'}
    return dict(fx_shot=Cell(ink(shot), True), fx_stone=cell(stone(P())), fx_split=cell(halves(P())), fx_coat=cell(empty(P())), fx_heap=cell(heap(P())), fx_hat=cell(a), fx_gun=cell(g), fx_eye=cell(b))
def load():
    F, R, M = {}, {}, {}
    for w in 'dru':
        for n in POSES: p = fig(w, n); k = f'{n}_{w}'; F[k] = Cell(ink(p.px)); R[k] = [{q for q in r if p.px[q] in 'yb'} for r in p.ribs]; M[k] = p.mouths
    assert F['walk1_r'].px == ink(open4.gun_c().px); F.update(things()); F['_count'] = (24, 8); F['_ribs'], F['_mouth'] = R, M; return F
if __name__ == '__main__':
    F = load(); print(F['_count']); contact([(k, c) for k, c in F.items() if k[0] != '_'], '/home/can/Documents/rpg/agent/scratch/mobs/check/gunslinger.png', 5, 300)
