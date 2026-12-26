# jaws.py: the rule for the box: how it comes after him on its chain, its lid, its arms, whom they strike and take in, by the frames of box_moves.py. to be ported as it stands:
#   boxjaw.py Jaw (tick, mouth, open), Limb (to, back, step, px), seen, hand_, clack, stiff; coffin.py spin, solid_ only for the pictures of case_moves.py
# arms, the threads behind a hand and the chain are the pen's; box, lid and mark are pictures. a part is a generator, one step a frame: light, fetch then bite as often as told (or as long as he holds) then spit,
# grab for who is too big. he only pulls: box_moves.py pull begins with light and with fetch, and again PULLS frames into spit. the foe between box and lid is the game's: its own picture, squashed
import math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import functools
import boxjaw as J, case_moves as CM
from boxjaw import SIZE, N, BITES, FEAR, REACH, seen, hand_, clack, stiff
from scene import Cell, EASE, ink, lerp, wait, after, curve, squash
D = .6; WAYS = dict(right=(1, 0), left=(-1, 0), down=(0, 1), up=(0, -1)); PULLS = 2
@functools.lru_cache(maxsize=None)
def solid(L, f, tilt, lid=None): return CM.solid(L, f, tilt, lid)
class Share(J.Jaw):
    """the box. exact: leans by any angle, as filmed, else by the pictures there are. hand: where his hand is on this frame, px of his picture (mark hand), None: from his pose"""
    exact = False; hand = None
    def want(s): x, y = super().want(); return x, y - (s.away * D if s.me.dir == 'down' else 0)
    def draw(s, sc):
        L, f, side, m = s.L, s.f, s.me.side_, s.me; l, w, *_ = SIZE[L]; up = side == 'up'; lid = round(min(s.lid, 24 if up else 99) / 4) * 4; T = CM.tilts(side)
        tilt = s.tilt if s.exact else max(T[0], min(T[-1], round(s.tilt / CM.STEP) * CM.STEP)); flip = lambda g: {(-x, y): c for (x, y), c in g.items()} if f < 0 else g; put = lambda g, z: sc.put(Cell(flip(g), True), s.x, s.y, lift=s.jump, shadow=False, z=z)
        sc.flat(Cell({(x, y): 'g' for x in range(-round(w) - 5, round(w) + 6) for y in range(-3, 5) if (x / (w + 3)) ** 2 + ((y - .5) / 3.2) ** 2 <= 1}), s.x, s.y)
        arms = sorted((q for q in s.limbs if q.out), key=lambda q: -abs(q.tip[0] - s.x) - abs(q.tip[1] - s.y))
        def limbs(z):
            for i, q in enumerate(arms):
                sc.put(Cell(ink({(x - round(s.x), y - round(s.y)): c for (x, y), c in q.px().items()}), True), round(s.x), s.y, shadow=False, z=z + i * .01)
                if len(q.last) > 3 and math.dist(q.last[0], q.tip) > 14: s.whip(sc, q, z + i * .01 - .005)
        if up: limbs(-.4)
        if s.what:                                   # what sticks out between box and lid; from behind the box is before it
            c = Cell(s.what.cell().px, True); jaw = s.lid > 24; c = squash(c, .72 + .1 * (s.lid > 30), 1.06); x, z, h = {'right': (f * (4 + jaw), .1, 0), 'down': (w * .75 + jaw, .1, 0), 'up': (-w * .6 - 2 * jaw, -.1, 3 + jaw)}[side]; sc.put(c, s.x + x, s.y, lift=l * .42 + s.jump + h, shadow=False, z=z)
        put(solid(L, side, tilt), 0); put(solid(L, side, tilt, lid), -.2 if up else .2 if s.lid < 24 else .15)
        if not up: limbs(.3 if side == 'right' else 12)
        sc.put(Cell(ink(s.chain()), True), s.x, s.y, shadow=False, z=.25)
    def chain(s):
        m = s.me; l, w, *_ = SIZE[s.L]; h = s.hand or m.hand(0); p = m.world(h); q = (s.x + s.f * (w - 1), s.y, l * .55); a, b = (p[0], p[1] - p[2]), (q[0], q[1] - q[2]); return {(round(x - s.x), round(y - s.y)): 'y' if i // 3 % 2 else 'b' for i, (x, y) in enumerate(curve([a, ((a[0] + b[0]) / 2, max(a[1], b[1]) + 4), b]))}
def ahead(b): return WAYS[b.me.dir]
def light(me, b, power=1.0):                         # a hand for each of the nearest it can reach in the cone he looks at; nobody there: one feels about ahead
    L = b.L; c = b.c; T = seen(me, REACH[L] - 6)[:N[L]]; b.open(44, 5); yield from wait(3); side = me.side_ == 'right'; far = sorted(T, key=lambda f: (f.y - me.y) / max(12, abs(f.x - b.x)) if side else (f.x - b.x) * b.f); row = list(zip(b.limbs, far)); x, y = ahead(b)
    for q, f in row: q.tip = b.mouth(q.n); q.to(lerp(b.x, f.x, .3 + .05 * q.n), b.y - SIZE[L][0] - 12 + 8 * q.n, 4, 'out', 1)
    if not row: b.limbs[0].tip = b.mouth(0); b.limbs[0].to(me.x + 34 * x - 12 * (y > 0), me.y - 4 + (24 if y > 0 else -30) * abs(y), 6, 'both', 1)
    yield from wait(4)
    for i, (q, f) in enumerate(row): c.go(after(i * 2, hand_(b, q, f, power)))
    yield from wait(8 + 2 * len(row)); [q.back(8) for q in b.limbs if q.out]; yield from wait(5); b.open(0, 4, 'into'); yield from wait(4); clack(b, .7)
def fetch(me, b, f):                                 # heavy: one hand has the nearest small one and brings it in; from the front it goes round him, on the side of the box
    L = b.L; q = b.limbs[0]; q.bow = -(b.me.dir == 'down'); b.open(66, 5); c = b.c; yield from wait(4); q.tip = b.mouth(0); q.to(lerp(b.x, f.x, .4), b.y - SIZE[L][0] - 10, 4, 'out', 1); yield from wait(4); q.to(f.x, f.y - f.high - 3, 3, 'into', 1); yield from wait(3); q.open_ = .1; f.hit(0, stun=60, scrap=False); f.grip = True; c.jolt = 2; yield; yield
    y = f.y; b.away = 13 + 2 * L; mx, my = b.mouth(2); n = 9; wx, wy = ahead(b); mx -= b.away * wx * .8; my -= b.away * D * .8 * (wy > 0)
    if wy > 0: q.to(me.x - 24, me.y - 16, 5, 'into', .1)
    else: q.to(mx, my - 6, n, 'into', .1)
    for i in range(n):
        if wy > 0 and i == 5: q.to(mx, my - 6, n - 5, 'line', .1)
        f.x = q.tip[0]; f.lift = max(0, f.y - q.tip[1] - f.high - 2); f.turn = -24 * b.f * (i / n); f.y = lerp(y, b.y + (1 if wy >= 0 else -1), i / n); yield
    f.hidden = True; f.turn = 0; f.stunned = 99; b.what = f; q.out = False; q.bow = 0
OPEN = dict(right=1, left=-1, down=1, up=-1)         # where the gap under the lid is: from the front on the right, from behind on the side away from him
def bite(b, f, n=1, hard=1.0):                       # each time the lid falls to is a blow
    c, L, o = b.c, b.L, OPEN[b.me.dir]; back = b.me.dir == 'up'
    for _ in range(n):
        b.open(12, 2, 'into'); yield; yield; clack(b, 1.1 * hard); f.flash = 2; f.sq = .9; c.burst('spark', b.x + 6 * o * (1 + .4 * back), b.y + (-2 if back else 1), SIZE[L][0] * .5, 7 + 2 * L, 2.8, 0 if o > 0 else 180, 120, lift=1.6, life=14); c.stop = 1; yield; yield; yield; b.open(48, 4, 'out'); f.sq = 1; yield from wait(5)
def spit(me, b, f, stacks):                          # thrown out ahead, stiff with fear; from the front over his shoulder
    b.open(74, 3, 'out'); yield; yield; b.what = None; b.away = 0; f.hidden = False; f.grip = None; x, y = ahead(b); c = b.c
    if x: f.x, f.y, f.lift = b.x + x * 14, me.y + 1, 14; f.hit(4.6 * x, up=2.2, stun=16, spin=16 * x)
    else: f.x, f.y, f.lift = b.x, b.y + (4 if y > 0 else -6), 16; f.hit(0, vy=4.6 * D * y, up=2.2, stun=16, spin=16)
    c.puff(b.x + 6 * x, b.y - 3 * (y < 0), 14, 6, {1: 'suuw', 2: 'pnnk', 3: 'bnnk'}[b.L], 20, vx=1.6 * x); stiff(c, f, stacks); yield from wait(12); b.open(0, 5, 'into'); yield from wait(5); clack(b)
def grab(me, b, f, move=True):                       # too big to go in: it is pulled up to the box, he makes room, and the lid bites it; one stack
    c = b.c; q = b.limbs[0]; x, y = ahead(b); q.bow = -(y > 0); b.open(66, 5); yield from wait(4); q.tip = b.mouth(0); q.to(f.x - 6 * x, f.y - 18, 5, 'into', 1); yield from wait(5); q.open_ = .1; x0, y0, mx, my = f.x, f.y, me.x, me.y
    for i in range(10):
        k = EASE['into']((i + 1) / 10); f.stunned = 6; f.lean = -.2 * x
        if x: f.x = lerp(x0, b.x + 24 * x, k)
        else: f.x = lerp(x0, b.x, k); f.y = lerp(y0, b.y + (17 if y > 0 else -5 - 5 * b.L), k)
        q.tip = (f.x - 6 * x, f.y - 18)
        if move: a = i / 9; me.x = mx + (-6 * a * x if x else (20 if y > 0 else 6) * (i + 1) / 10); me.y = my + (6 * (i + 1) / 10 if x else 0)
        yield
    q.back(5)
    for i in range(BITES[b.L]): b.open(20, 2, 'into'); yield; yield; clack(b, 1.3); f.hit(0, stun=20); f.lean = -.24 * x; yield; yield; b.open(56, 4, 'out'); yield from wait(5)
    q.bow = 0; f.lean = 0; f.hit(9 * x, vy=9 * D * y, stun=40); stiff(c, f, 1); b.open(0, 5, 'into'); yield from wait(5); clack(b)
if __name__ == '__main__':                           # scratch/zombie/tight/jaws.txt, a line a frame: level, facing, part, frame : the box's x y lift lid tilt : an arm's tip, spread .. : the foe's x y lift, in it or not; every 9th the pen's px
    import random
    import scene
    out = []; most = 0
    class Rec:
        def __init__(s): s.px = {}; s.n = 0
        def put(s, c, x, y, lift=0, flip=False, shadow=True, z=0): s.n += len(c.px); s.px.update({(a + round(x), b + round(y) - round(lift)): v for (a, b), v in c.px.items()})
        def flat(s, c, x, y): pass
    class Pen(Rec):
        def put(s, c, x, y, z=0, **k): z in (0, -.2, .15, .2) or super().put(c, x, y, z=z, **k)
    class He:
        lift = 0; f = property(lambda s: -1 if s.dir == 'left' else 1); side_ = property(lambda s: 'right' if s.dir in ('left', 'right') else s.dir)
        def world(s, q): return s.x + s.f * q[0], s.y, -q[1]
        def hand(s, n): return (0, -2) if s.side_ == 'right' else (-5, -2)
    for L in (1, 2, 3):
        for d in ('right', 'left', 'down', 'up'):
            random.seed(5); c = scene.Stage(176, 112); c.scripts = []; me = He(); me.c, me.level, me.dir, me.x, me.y = c, L, d, 88., 60.; c.me = me; b = Share(c, me); wx, wy = WAYS[d]
            def foe(a, e, big=False): return scene.Foe(c, me.x + wx * a + (e if wy else 0), me.y + wy * a * .7 + (e if wx else 0), big, dir='left' if wx > 0 else 'right')
            def run(name, fx, f=None):
                global most
                i = 0
                for _ in fx:
                    for g in list(c.scripts):
                        try: next(g)
                        except StopIteration: c.scripts.remove(g)
                    for a in list(c.acts): a.tick()
                    c.bits.clear(); c.puffs.clear(); c.pieces.clear(); r = Pen(); w = b.what; b.what = None; b.draw(r); b.what = w; most = max(most, r.n); c.t += 1; h = f or c.foes[0]
                    out.append(f'{L} {d} {name} {i} : {b.x:.3f} {b.y:.3f} {b.jump:.3f} {b.lid:.2f} {b.tilt:.3f} : ' + ' '.join(f'{q.tip[0]:.2f} {q.tip[1]:.2f} {q.open_:.3f}' for q in b.limbs if q.out) + f' : {h.x:.2f} {h.y:.2f} {max(0, h.lift):.2f} {int(b.what is h)}'); i += 1
                    if len(out) % 10 == 9: out.append('px : ' + ' '.join(f'{x},{y},{v}' for (x, y), v in sorted(r.px.items())))
            for a, e in ((38, -8), (45, 10), (50, -4), (52, 14)): foe(a, e)
            run('light', light(me, b)); [setattr(f, 'hidden', True) for f in c.foes]; run('empty', light(me, b)); f = foe(44, 2); run('fetch', fetch(me, b, f), f); run('bite', bite(b, f, BITES[L]), f)
            def go(): 
                for i in range(20): me.x += wx; me.y += wy * D; yield
            run('go', go(), f); run('spit', spit(me, b, f, FEAR[L]), f); f.hidden = True; f = foe(56, 0, True); run('grab', grab(me, b, f), f)
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), *['..'] * 4, 'scratch/zombie/tight/jaws.txt'), 'w').write('\n'.join(out) + '\n'); print(len(out), 'lines, the pen draws at most', most)
