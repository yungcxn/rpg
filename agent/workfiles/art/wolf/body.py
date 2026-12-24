# body.py: the werewolf himself, no weapon: his four sides at rest, his gaits, a blow taken, and the change in and back, three ways
# (a three cracks, b out of the man's back, c his shadow gets up). build.py body
from scene import *
import numpy as np
import scene, stage
N8 = beast.N8; N4 = beast.N4
# ---- his gaits, for all chapters: to take over, move WALK, RUN, BOUND, LANDED, HURT, dash, struck to scene.py and tail to beast.py; steps, frames and ways are as before
def g_(rh, lh, rf, lf, **k): return dict(rh=rh, lh=lh, rf=rf, lf=lf, **{**dict(hip=(0, 0, 0), chest=(0, 0, 0), head=(0, 0, 0), tilt=0, roll=0, twist=0, pitch=0, tail=(0, 0)), **k})
scene.WALK[:] = [g_((6.6, 10, 1.8), (6.6, 2, 1.8), (5, -9, 0), (5, -3, 0), chest=(0, .8, -1.9), hip=(0, 0, .4), tilt=1, roll=-6, twist=7, head=(0, .6, .2), tail=(1, 1)),
     g_((6.6, 7, 1.8), (6.6, 4, 4.5), (5, -7, 2), (5, -5, 0), chest=(0, .4, -1.5), hip=(0, 0, -1.4), roll=-2, twist=3, head=(0, .4, -1), tail=(-1, 0)),
     g_((6.6, 4, 1.8), (6.6, 9, 5), (5, -4, 2.5), (5, -7, 0), chest=(0, 0, .5), hip=(0, 0, 0), tilt=-1, roll=5, twist=-5, head=(0, -.4, 0), tail=(0, -1)),
     g_((6.6, 2, 1.8), (6.6, 10, 1.8), (5, -3, 0), (5, -9, 0), chest=(0, .8, -1.9), hip=(0, 0, .4), tilt=1, roll=6, twist=-7, head=(0, .6, .2), tail=(1, -1)),
     g_((6.6, 4, 4.5), (6.6, 7, 1.8), (5, -5, 0), (5, -7, 2), chest=(0, .4, -1.5), hip=(0, 0, -1.4), roll=2, twist=-3, head=(0, .4, -1), tail=(-1, 0)),
     g_((6.6, 9, 5), (6.6, 4, 1.8), (5, -7, 0), (5, -4, 2.5), chest=(0, 0, .5), hip=(0, 0, 0), tilt=-1, roll=-5, twist=5, head=(0, -.4, 0), tail=(0, 1))]
scene.RUN[:] = [g_((5, 18, 5), (5, 15.5, 6.5), (4, -18, 3), (4, -16, 5.5), hip=(0, -1, -1.5), chest=(0, 3, -5.5), tilt=14, head=(0, 1.5, 0), tail=(1, 0)),
     g_((5, 14, 1.8), (5, 17, 2), (4, -15.5, 5), (4, -17, 6), hip=(0, 0, .5), chest=(0, 2, -7), tilt=20, head=(0, 1, 1), tail=(1, 1)),
     g_((5, 6, 1.8), (5, 10, 1.8), (4, -7, 5), (4, -10, 5.5), hip=(0, 1.5, 1.5), chest=(0, 0, -6), tilt=22, head=(0, .5, 1), tail=(2, 0)),
     g_((5, -1, 2.6), (5, 2, 1.8), (4, 3, 1.5), (4, 0, 3), hip=(0, 3, -.5), chest=(0, -1.5, -6.5), tilt=16, head=(0, .5, -.5), tail=(0, -1)),
     g_((5, 3, 5), (5, 0, 4), (4, 4, 0), (4, 1.5, 0), hip=(0, 2, -3), chest=(0, -1, -5.5), tilt=8, head=(0, .5, .5), tail=(-1, 0)),
     g_((5, 12, 6.5), (5, 9, 6), (4, -8, 0), (4, -11, 0), hip=(0, -.5, -1), chest=(0, 1.5, -4), tilt=6, head=(0, 1, .5), tail=(0, 0))]
def tail(B, a, pts, r, *k, own=beast.model.tail):    # a raised tail streams out behind him, at rest it hangs as it did
    m, e = pts; u = e[2] - a[2] + 7.6
    if u > 0: o = min(6, u * 1.5); m, e = (m[0], m[1] - o * .45, m[2] + .3), (e[0], e[1] - o, e[2] + o * .1)
    return own(B, a, (m, e), r, *k)
beast.model.tail = tail
def become(p, **k): p.__dict__.update(P(**k).__dict__)
COIL = P(squat=5, chest=(0, -3, -6), rh=(6, 4, 1.8), lh=(6, 6, 1.8), rf=(5, -3, 0), lf=(5, -1, 0), tilt=8, hip=(0, -1, 0), tail=(-1, 0), pitch=6)
PUSH = P(tilt=-10, rh=(5, 12, 9), lh=(5, 14, 11), rf=(4, -12, 0), lf=(4, -14, 0), hip=(0, 0, 1), chest=(0, 3, -1), head=(0, 1, 0), tail=(1, 0), jaw=.3)
become(scene.BOUND, tilt=12, rh=(5, 18, 7), lh=(5, 19, 9), rf=(4, -17, 5), lf=(4, -19, 7), hip=(0, -1, 0), chest=(0, 3, -4), head=(0, 1.5, 0), tail=(3, 0), jaw=.5)
REACH = P(tilt=26, rh=(5, 14, 0), lh=(5, 17, 1), rf=(4, -12, 9), lf=(4, -15, 10), hip=(0, 1, 5), chest=(0, 2, -5), head=(0, 1, 1), tail=(5, 0), jaw=.5)
become(scene.LANDED, tilt=24, rh=(6, 8, 1.8), lh=(6, 11, 1.8), rf=(4, -4, 6), lf=(4, -7, 7), hip=(0, 2, 3), chest=(0, 1, -7.5), head=(0, 1, 0), tail=(4, 0), pitch=6)
TUCK = P(tilt=6, squat=4, rh=(6, 9, 1.8), lh=(6, 12, 1.8), rf=(5, 1, 0), lf=(5, -1, 0), chest=(0, 0, -4), tail=(-2, 0), pitch=8)
def dash(s, dx=52, n=9):                             # his roll: coiled, pushed off, stretched, the forepaws reach down and catch him, the hips come after
    s.solid = False; s.dir = 'right' if dx > 0 else 'left'; w = abs(dx); s.c.dust(s.x, s.y, 8, s.f)
    yield from s.play(Key(COIL, 3, -2), Key(PUSH, 2, w * .16, 'line', lift=1), Key(scene.BOUND, 2, w * .3, 'line', lift=6), Key(REACH, n - 6, w * .42, 'line', lift=4), Key(scene.LANDED, 2, w * .12, lift=0)); s.solid = True; s.c.dust(s.x + 8 * s.f, s.y, 7, -s.f)
    yield from s.play(Key(TUCK, 2, 2), Key(s.rest, 3, 0, 'both'))
become(scene.HURT, tilt=2, squat=3, roll=-16, twist=20, chest=(3, -3, -3), head=(2, -2, 1), rh=(9, 1, 3), lh=(8, 10, 1.8), pitch=-14, jaw=1, rf=(6, -6, 0), lf=(6, -10, 0), tail=(-2, 3), mane=1.5)
BUCKLE = P(tilt=14, squat=6, roll=-12, twist=10, chest=(3, -2, -7), head=(1, -1, -1), rh=(9, 4, 1.8), lh=(8, 9, 1.8), pitch=16, jaw=.3, rf=(6, -7, 0), lf=(6, -11, 0), tail=(-2, 2), mane=1.4)
def struck(s, way=-1, n=10):                         # takes a blow: the head is thrown aside, the near foreleg gives, he catches himself
    s.flash = 2; m = (n - 6) // 2; yield from s.play(Key(scene.HURT, 2, way * s.f * 5, 'snap'), Key(BUCKLE, n - 6 - m, way * s.f * 1.5), Key(P(BUCKLE, jaw=0, tilt=10, squat=5), m, way * s.f * .5, 'both'), Key(s.rest, 4, how='both'))
Wolf.dash, Wolf.struck = dash, struck
class Him(Wolf):
    """no weapon: while his hands move, the claws of the far one are a tone darker, so the two paws stay two"""
    def __init__(s, *a, **k): super().__init__(*a, **k); s.key = lambda me: me.cl
    cl = property(lambda s: None if s.p.rh is None or s.dir in ('up', 'down') or max(s.p.rh[2], s.p.lh[2]) > 7 else tuple(((2, 3, 4)[s.level - 1], t, 3) for t in ('Wy' if s.dir == 'right' else 'yW')), lambda s, v: None)
def rest(level):                                    # one breath of him on every side: a loop of 48 frames
    c = Stage(176, 100); W_ = [Wolf(c, x, 64, level, d) for d, x in (('right', 28), ('down', 70), ('left', 112), ('up', 152))]
    return c.film(wait(47), n=48)
def walk(level):                                    # a round over the grass, every way once
    c = Stage(176, 100); me = Him(c, 40, 48, level)
    def s():
        yield from me.stand(12); yield from me.go(88, speed=1.35); yield from me.stand(6); yield from me.go(0, 34, speed=1.2); yield from me.stand(6); yield from me.go(-88, speed=1.35); yield from me.stand(6); yield from me.go(0, -34, speed=1.2); me.dir = 'right'; yield from me.stand(12)
    return c.film(s(), n=234)
STOP = P(tilt=-8, squat=3, chest=(0, -4, -3), rh=(6, 9, 1.8), lh=(7, 12, 1.8), rf=(5, -1, 0), lf=(5, 1, 0), tail=(6, 0), pitch=8)
WHIP = P(tilt=4, squat=4, chest=(0, -2, -4), rh=(7, 6, 1.8), lh=(7, 9, 1.8), rf=(5, -5, 0), lf=(5, -3, 0), tail=(3, 5))
def halt(me):                                       # out of the gallop: the hind feet come under him, he slides on, his weight goes on for a moment
    c = me.c; c.dust(me.x + 10 * me.f, me.y, 10, me.f); c.burst('dirt', me.x + 12 * me.f, me.y, 1, 6, 2, 0 if me.f > 0 else 180, 50, lift=1.8, shape='chip', rest=26, glow=False)
    yield from me.play(Key(STOP, 3, 7), Key(STOP, 5, 5)); skid(c, me.x - 4 * me.f, me.y)
    yield from me.play(Key(WHIP, 4, how='both'))
def skid(c, x, y, life=44):                         # two torn furrows of the claws: turned earth, its shaded lip, gone again
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = (t - t0) / life; px = {}
        if k >= 1: return
        for b0, o in ((-2, 0), (3, 3)):
            for a in range(-10, 11):
                h = .95 - abs(a - o) / 13 - k * .8 + (soft(a, b0, seed) - .5) * .9; b = b0 + (soft(a, b0, seed + 2) > .62)
                if h > .1: px[a, b] = 'w' if h > .45 else 'u'
                if h > .3: px[a, b + 1] = 'u' if h > .6 else 'g'
        sc.flat(Cell(px), x, y)
    c.each.append(d)
def run(level):                                     # gallop, the halt, the bound back, a blow taken, gallop down and up, and home again
    c = Stage(176, 100); me = Him(c, 34, 58, level); off = lambda: me.play(Key(COIL, 3, -1, 'both'), Key(P(**scene.RUN[5]), 2, 4, 'line'))
    def s():
        yield from me.stand(8); yield from off(); yield from me.go(88, run=True); yield from halt(me); me.dir = 'left'; yield from me.play(Key(WHIP, 2)); yield from me.dash(-52); yield from me.stand(6)
        me.dir = 'right'; yield from me.stand(6); yield from me.struck(-1, 13); yield from me.stand(8)
        me.dir = 'down'; yield from me.play(Key(COIL, 3)); yield from me.go(0, 26, run=True); yield from me.play(Key(WHIP, 4)); me.dir = 'up'; yield from me.play(Key(COIL, 3)); yield from me.go(0, 58 - me.y, run=True); yield from me.play(Key(WHIP, 3))
        me.dir = 'left'; yield from off(); yield from me.go(34 - me.x - 4, run=True); yield from me.play(Key(WHIP, 4)); me.dir = 'right'; yield from me.play(Key(WHIP, 2, 4)); yield from me.settle(5); yield from me.stand(14)
    return c.film(s(), n=182)
# ---- parts of him: a limb by itself, any size, his colours
def part(level, P_, groups, k=1.0, dir='right', i=0):
    """-> px of the named groups of his body (arm-1 near arm, arm1, leg-1, leg1, body, head, tail), each k of its size from its own root"""
    def props(B, F):
        ids = {B.g[g] for g in groups if g in B.g}; root = {B.g[g]: r for g, r in (('arm-1', F.rs), ('arm1', F.ls)) if g in B.g}
        for j, (t, a, b, ra, rb, m, g, q) in enumerate(B.p):
            if g not in ids: a[2] -= 500; b[2] -= 500 if t == 'c' else 0; continue
            if k == 1: continue
            o = np_(root.setdefault(g, np_(a)))
            B.p[j] = (t, o + (a - o) * k, o + (b - o) * k if t == 'c' else b * k, ra * k if t == 'c' else ra, rb * k, m, g, q)
        B.stamps[:] = [(V(*(root[B.g[f'arm{s}']] + (p - root[B.g[f'arm{s}']]) * k)), kind, s, d, False) for p, kind, s, d, home in B.stamps if f'arm{s}' in groups]
        if 'head' not in groups: F.head.c[2] -= 500
    def clean(px, F, S, dep): [px.pop(q) for q in [q for q in px if q[1] > 60]]
    return beast.cell(dir, level, P_, i, props=props, draw=clean, key=('part', groups, k))[0]
def np_(a): return V(*a)
def shift(px, dx, dy): return {(x + dx, y + dy): c for (x, y), c in px.items()}
class Man(Act):
    """the player's own frames; under and over: functions of him that give px round his feet, laid beneath and on top"""
    def __init__(s, c, x, y): super().__init__(c, {}, x, y, 'right'); s.act, s.i, s.lean, s.sq, s.up, s.dx, s.over, s.under, s.white, s.show, s.sh, s.clip = 'idle', 0, 0, 1, 0, 0, [], [], 0, True, 6, None; c.acts.append(s); s.z = 1
    def man(s):
        q = stage.player(s.act, 'right', s.i); q = bend(q, s.lean) if s.lean else q; q = squash(q, 2 - s.sq if s.sq > 1 else 1 + (1 - s.sq) * .35, s.sq) if s.sq != 1 else q
        px = shift(q.px, round(s.dx), -round(s.up)); return {q: v for q, v in px.items() if s.clip is None or s.clip(*q)}
    def cell(s):
        px = {}; [px.update(g(s)) for g in s.under]; px.update(s.man() if s.show else {}); [px.update(g(s)) for g in s.over]
        return Cell({q: 'W' if s.white > 0 and v != 'k' else v for q, v in px.items()}, True)
    def draw(s, sc):
        s.white -= 1
        if s.hidden: return
        r = max(1, s.sh); sc.flat(Cell({(x, y): 'g' for x in range(-16, 17) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.x + round(s.dx), s.y); px = s.cell()
        if px.px: sc.put(px, s.x + (s.c.t % 2) * s.shake, s.y, lift=s.lift, shadow=False, z=s.z)
    def stand(s, n):
        s.act = 'idle'
        for _ in range(n): s.i = s.c.t // 16; yield
def cast(px, k, stretch=.42, lean=.55):              # a body's px as its shadow on the grass before it, k how far it has crept out
    out = {}
    for (x, y), v in px.items():
        h = -y
        for q in (0, .5): out[round((x * (.3 + .7 * k)) + (h + q) * lean * k), round((h + q) * stretch * k)] = 'g'
    return out
def rags(c, x, y, up, n, west=1, tones='rrw'):       # the cape goes: torn cloth, whole pieces, turning, blown off west
    for i in range(n):
        l, w, wave = random.randint(5, 10), random.randint(2, 3), random.randint(0, 3); px = {}
        for a in range(l):
            o = round(math.sin((a + wave) * .8) * 1.2); [px.__setitem__((a, b + o), 'i' if b == 0 and a < l // 3 else 'w' if b == w - 1 else 'r') for b in range(w) if b == 0 or a < l - 2 - b]
        c.pieces.append(Piece(ink(px), x + random.uniform(-5, 5), y + random.uniform(-2, 3), up + random.uniform(-4, 5), -west * random.uniform(.5, 2.4), random.uniform(-.3, .5), random.uniform(1.2, 2.8), g=.13, spin=.2, rest=random.randint(10, 26), bounce=.1, glow=True, z=4))
def fur(c, x, y, up, n, level, power=1.8):           # tufts of his own coat, falling as leaves do
    for i in range(n): c.bit(x + random.uniform(-9, 9), y + random.uniform(-2, 2), up + random.uniform(-8, 8), random.uniform(-power, power * .5), random.uniform(-.3, .4), random.uniform(.2, 1.4), .06, random.randint(24, 40), ('uuw', 'unn', 'pnk')[level - 1] if i % 3 else 'unk', shape=('quill', 'leaf', 'chip')[i % 3], drag=.94, sway=.35, rest=12, glow=False)
def steam(c, me, n=3, name='mouth', r=4, ramp='Wyyb'):
    x, y, up = me.world(name)                        # breath: thin tongues out of the jaws, one after another, torn at once
    for i in range(n * 2): c.puff(x + me.f * (3 + r * .6), y, up + random.uniform(-1, 1), r * random.uniform(.45, .7), 'WWy', 11 + i, vx=me.f * random.uniform(1.2, 2.1), vu=random.uniform(-.1, .35), wait=i * 2, grow=1.5)
CROUCH = P(tilt=16, squat=5, chest=(0, -2, -5), rh=(6.5, 10, 1.8), lh=(7, 13, 1.8), rf=(5, -5, 0), lf=(5, -3, 0), pitch=28, tail=(-3, 0), mane=.6)
SHAKE = lambda k: P(tilt=10, squat=3, chest=(k * 1.2, 0, -3), rh=(7, 11, 1.8), lh=(7, 13, 1.8), roll=k * 9, twist=k * 8, head=(k * 2, 0, 0), pitch=10, tail=(2, -k * 5), mane=1.7)
UPHEAD = P(tilt=-12, pitch=-28, jaw=1, chest=(0, 1, 1), mane=1.9, rh=(7, 8, 1.8), lh=(7, 11, 1.8), tail=(4, 0))
def begin(level): c = Stage(176, 100); me = Wolf(c, 88, 66, level); me.hidden = True; m = Man(c, 88, 66); return c, me, m
def wakes(c, me, level):                             # the end of every change in: he comes up out of the crouch, eyes and breath first
    steam(c, me, 2 + level, r=3 + level * .5); yield from me.play(Key(CROUCH, 3)); 
    for k in (1, -1, 1, -.6)[:2 + level // 2 * 1 + level // 3]: fur(c, me.x, me.y, 18, 1 + level, level); yield from me.play(Key(SHAKE(k), 3, how='both'))
    yield from me.play(Key(UPHEAD, 5, 0)); steam(c, me, 3 + level, r=4 + level * .6); c.dust(me.x - 8, me.y, 4 + 2 * level, -1); c.dust(me.x + 8, me.y, 4 + 2 * level, 1)
    if level > 1: c.jolt = max(c.jolt, 2 * level - 1); c.burst('turf', me.x, me.y, 1, 8 * level, 1.6 + .5 * level, lift=1.3, shape='leaf', rest=18, glow=False)
    yield from me.play(Key(UPHEAD, 8 + 2 * level)); yield from me.settle(7)
def pose(m, act, i, n, **k):
    m.act, m.i = act, i; [setattr(m, a, b) for a, b in k.items()]
    for _ in range(n): yield
# ---- between man and wolf: one body on all fours, each part of him at its own size
mat('cloth', 'wrri', .1, .34, .97); mat('skin', 'uo', .3); mat('hose', 'kwu', .2, .75); mat('limb1', 'kwwu', .08, .3, .85); mat('limb2', 'knnb', .08, .3, .92); mat('limb3', 'knb', .1, .8)
HEADS = [q.split() for q in ('''
.....kkkk.....
.....kuwukkk..
...kkuwwuuuuk.
..kwwwwwuwwkwk
..kwwwwwuwwuuk
..kwwoowwwuwk.
...kwoowwwwwuk
...kwoouwoouwk
...kowuoooowwk
...kwwwoooook.
....kwwwoook..
.....kkkook...
.......kkk....''', '''
......k.kkk...
...kkkukwuuk..
..kwuuwwuwwwk.
.kuuwuwwuwuuwk
.kuwwwuwwwuwk.
kkwuwwwwwowwk.
kookwoowwokok.
.kookuuowWkok.
..kwwouuooooook
..kkwowwookkok.
...kwwwwokrWk..
....kwwwwkrrk..
.....kwwwwook..
......kkkkkk...''', '''
..k...k.kkk.....
..kk.kukwuuk....
..kukwuwwuwwk...
.kuuwuwwuwuuwk..
.kuwwwuwwwukkkk.
.kwuwwwwwoskoook..
..kwwouwwooooooukk
..kwwuuuwwoooookkk
...kwwouwwkkWkWk.
...kkwwwwkrrrrk..
....kwwwwwkWkWk..
.....kkwwwwwwk...
.......kkkkkk....''', '''
..k...............
..kk..............
..kEk.............
.kkDEk............
.kDiEEk...........
kPPDiEPkkk........
PPwDEPuuwuk.......
PPPuwukkuuukk.....
PPwuuuwkkuuuukk...
QPwuuuussokuuuukk.
.QPwuwuwwuuuuuukkk
.QwwuwwwwwuuwwkkK.
..QwwwwkkkWkWkkk..
..wwwwwkrrrrrk....
...wwwwwkkWkWk....
....kwwwwwwwwk....
.....kkkkkkkk.....''')]
PAW = {(x - 3, y - 4): c for y, q in enumerate('.kkkkk...|k22211kk.|k221111WWk|k21111kkk.|k211111WWk|k21111kkk.|k1111kWWk.|k1111kkk..|k1111k....|k1111k....|k1111k....|.k11k.....'.split('|')) for x, c in enumerate(q) if c != '.'}
def headstage(level, n, deg=0):
    L = dict(zip('EDPQK', beast.LETTERS[level] + 'k'))
    if n >= 4: px = beast.headpx('side', 2 if n == 4 else 0, deg)
    else: px = beast.rotated({(x - 7, y - (6 if n < 3 else 8)): c for y, r in enumerate(HEADS[n]) for x, c in enumerate(r) if c != '.'}, deg)
    return ink({q: L.get(c, c) for q, c in px.items()})
def grown(level, P_, G, i=0):
    """he between man and wolf, on all fours, one body in one light. G: near, far (the arms), back, legs: 0 a man's to 1 the wolf's, above 1 swollen;
    hump: px his spine stands up; head: 0 to 5 of HEADS, deg how it hangs, at its shift; -> px"""
    near, far, back, legs = (G.get(k, 0) for k in ('near', 'far', 'back', 'legs')); hump = G.get('hump', 0); out = {}
    kb = .56 + .44 * back; O = V(0, -1.0, 0)
    def trunk(p):
        q = O + (V(*p) - O) * kb; m = 1 - min(1, back); q[1] *= 1 + .12 * m; q[2] += hump * math.exp(-((p[1] + 1) / 5.5) ** 2) + 2.6 * m; return q
    def line(ps, old, new, k):                       # px of a limb go from its old joints to the new ones
        best = None
        for (a, b), (c, d) in zip(zip(old, old[1:]), zip(new, new[1:])):
            u = b - a; t = float(np.clip((ps - a) @ u / max(u @ u, 1e-6), 0, 1)); o = ps - a - u * t; r = float(o @ o)
            if best is None or r < best[0] - .01: best = (r, c + (d - c) * t + o * k)
        return best[1]
    def props(B, F):
        ids = {n: B.g[n] for n in B.g}; arms = {}
        for g, s, k in (('arm-1', -1, near), ('arm1', 1, far)):
            L = [p for p in B.p if p[6] == ids[g] and p[0] == 'c']; up = next(p for p in L if p[5] == 'arm'); fore = [p for p in L if p[5] == 'fore']; sh, e, hd = up[1].copy(), up[2].copy(), fore[1][2].copy(); q = .5 + .5 * min(1.25, k)
            sh2 = trunk(sh); sh2[0] = sh[0] * (.62 + .38 * back); man = V(s * 3.6, 6.4 + s * 1.2, 1.4); hd2 = man + (hd - man + V(0, (6 if s > 0 else 7) * (1 - min(1, back)), 0)) * min(1, k); hd2 = hd2 + (V(-4.4, 10.5, 5 + 7 * min(1, back)) - hd2) * (G.get('grab', 0) if s < 0 else 0); 
            x_ = 3.2 * (1 - min(1, back)) * min(1, k); l1, l2 = (4.6 + 4.0 * k + x_, 5.0 + 4.6 * k + x_); d = hd2 - sh2; n = np.linalg.norm(d); hd2 = sh2 + d * min(1, (l1 + l2 - .4) / max(n, .1)); e2 = beast.ik(sh2, hd2, l1, l2, (s * (.35 if k < .5 else .2 + .5 * back), -.55 - .35 * min(1, k) * (1 - min(1, back)), .1 + (1.1 if s < 0 else .8) * min(1, k) * (1 - .9 * min(1, back)))); arms[ids[g]] = ([sh, e, hd], [V(*sh2), V(*e2), V(*hd2)], .55 + .45 * k, k)
        for g, s in (('leg-1', -1), ('leg1', 1)):
            L = [p for p in B.p if p[6] == ids[g]]; hip, kn, hk, ft = L[0][1].copy(), L[0][2].copy(), L[1][2].copy(), L[2][2].copy(); k = legs; h2 = trunk(hip); h2[0] *= .7 + .3 * back; f2 = ft.copy(); f2[1] = -6.5 + (ft[1] + 6.5) * min(1, k); f2[0] *= .7 + .3 * min(1, k); f2[2] = 1.1 + .2 * min(1, k); hk2 = f2 + (hk - ft) * (.45 + .55 * k); r = 6.7 * (.5 + .5 * k); d = hk2 - h2; n = np.linalg.norm(d); r = max(r, n / 2 + .1); kn2 = beast.ik(h2, hk2, r, r, (s * .7, .6 + .4 * k, .5 * k)); arms[ids[g]] = ([hip, kn, hk, ft], [V(*h2), V(*kn2), V(*hk2), V(*f2)], .55 + .45 * k, k)
        for j, (t, a, b, ra, rb, m, g, soft_) in enumerate(B.p):
            if g == ids['head'] : a[2] -= 500; b[2] -= 500; continue
            if g == ids['tail']: 
                r0 = B.p[j][1]; k = min(back, legs); base = trunk(V(0, -9.6 * .87, 14.4)); a2, b2 = (base + (q - V(0, -9.6 * .87, 14.4)) * max(.05, k) for q in (a, b)); B.p[j] = (t, a2, b2, ra * k, rb * k, m, g, soft_); continue
            if g in arms:
                old, new, k, own = arms[g]; hand = m in ('paw', 'claw') ; name = (f'limb{level}' if m in ('arm', 'fore', 'mane') and back < .5 else m) if own > .3 else ('hose' if 'leg' in [n for n in ids if ids[n] == g][0] else 'cloth' if m in ('arm', 'mane') else 'skin')
                f = lambda p: line(V(*p), old, new, k); tuft = rb == .12; B.p[j] = (t, f(a), f(b), ra * k * (.6 if tuft and own <= .3 else .55 if m == 'mane' and back < .5 else .85 if m == 'arm' and back < .5 else 1), rb * k, name, g, soft_); continue
            name = m if back > .3 else 'cloth'; a2 = trunk(a)
            if t == 'c': b2 = a2 + (b - a) * kb if m == 'mane' else trunk(b); B.p[j] = (t, a2, b2, ra * kb, rb * kb, name, g, soft_)
            else: B.p[j] = (t, a2, b * kb * V(.92 if back < .5 else 1, 1, 1), ra, rb, name, g, soft_)
        st = []
        for p, kind, s, d, home in B.stamps:
            k = near if s < 0 else far
            if k > .3: st.append((V(*(arms[ids[f'arm{s}']][1][2] + V(0, 1.4, -.6) * k)), kind, s, d, False))
        B.stamps[:] = st; F.neck = trunk(V(0, 5.0 * .87, 20 - 3.4)); F.head.c[2] -= 500; F.hands = {s: arms[ids[f'arm{s}']][1][2] for s in (-1, 1)}; F.back2 = [trunk(q) for q in F.back]
    def draw(px, F, S, dep):
        for q in [q for q in px if q[1] > 60]: px.pop(q)
        n = G.get('head', 0); x, y, _ = S(F.neck); a, b = G.get('at', (0, 0)); w = min(1, back); ox, oy = round(x + a + 5.4 + (2.6 if n < 3 else 1.2) * w), round(y + b + (2 + 5 * w if n < 3 else -2 + 3 * (n == 3))); H = headstage(level, n, G.get('deg', 0))
        for (u, v), c in H.items():
            if oy + v <= 0: px[ox + u, oy + v] = c
        if G.get('grab', 0) > .4:                    # his own paw over the face, the forearm up to it
            for (u, v), c in PAW.items(): px[ox + u - 1, oy + v + round((1 - G['grab']) * 12)] = {'1': 'wnn'[level - 1], '2': 'unb'[level - 1]}.get(c, c)
        out.update(S=S, hands={s: S(F.hands[s])[:2] for s in (-1, 1)}, spine=[S(q)[:2] for q in F.back2], head=(ox, oy))
    r = lambda v: round(v, 3) if isinstance(v, float) else v
    px, F = beast.cell('right', level, P_, i, props=props, draw=draw, key=('grown', tuple(sorted((k, r(v)) for k, v in G.items()))))
    return px, F
DOWN = P(tilt=16, squat=4, chest=(0, -1, -4), rh=(6.5, 9, 1.8), lh=(7, 14, 1.8), rf=(5, -6, 0), lf=(5, -3, 0), mane=.8, tail=(-2, 0))
class Mid(Act):
    """grown() as an actor: G his sizes; to() eases them, held() waits and trembles"""
    def __init__(s, c, x, y, level): super().__init__(c, {}, x, y, 'right'); s.level, s.G, s.at, s.hidden, s.dx, s.sh = level, {}, None, True, 0, 9; c.acts.append(s); s.z = 1
    def draw(s, sc):
        if s.hidden: return
        px, s.at = grown(s.level, DOWN, s.G); r = s.sh + 4 * min(1, s.G.get('back', 0)); sc.flat(Cell({(x, y): 'g' for x in range(-16, 17) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.7) ** 2 <= 1}), s.x, s.y)
        if s.flash > 0: px = {q: 'W' if v != 'k' else 'k' for q, v in px.items()}
        sc.put(Cell(px, True), s.x + s.dx, s.y, shadow=False, z=s.z)
    def to(s, n, how='out', shake=0, **k):
        a = dict(s.G); at = a.get('at', (0, 0)); step = {q: v for q, v in k.items() if q in ('head', 'deg')}
        for i in range(n):
            t = EASE[how]((i + 1) / n); s.G = {**a, **step, **{q: (round(lerp(at[0], v[0], t)), round(lerp(at[1], v[1], t))) if q == 'at' else round(lerp(a.get(q, 0), v, t), 3) for q, v in k.items() if q not in step}}; s.dx = (i % 2) * shake; yield
        s.dx = 0
    def held(s, n, shake=0):
        for i in range(n): s.dx = (i % 2) * shake; yield
        s.dx = 0
    def swells(s, part, top=1.35, end=1.0, **k): yield from s.to(1, **{part: .55}); yield from s.to(1, **{part: top}, **k); yield from s.to(2, **{part: lerp(top, end, .4)}); yield from s.to(2, 'both', **{part: end})
def rake(c, x, y, l=9, way=1, life=40, n=3):         # claws through the sod: torn grooves, turned earth on the far lip, gone again
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = (t - t0) / life; px = {}
        if k >= 1: return
        for j in range(n):
            o = (j * 5 + seed) % 4
            for a in range(l):
                h = 1 - abs(a - l * .45) / l * 1.1 - k * .95 + (soft(a + o, j * 7, seed) - .5) * .7; q = ((a - o) * way, (j - 1) * 2 + (soft(a, j * 9, seed) > .66))
                if h > .08: px[q] = 'w' if h > .42 else 'u'
                if h > .35 and j == n - 1: px.setdefault((q[0], q[1] + 1), 'g')
        sc.flat(Cell(px), x, y)
    c.each.append(d); sods(c, x, y, 2 + l // 4)
def sods(c, x, y, n, way=50, wide=90):              # earth and grass thrown toward us, clear of his body
    c.burst('dirt', x, y + 3, 1, n, 1.9, way, wide, lift=1.5, shape='chip', rest=16, glow=False); c.burst('turf', x, y + 3, 1, n, 1.7, way, wide, lift=1.2, shape='leaf', rest=14, glow=False)
def shreds(c, x, y, up, n):                          # rags(), every other piece behind him, so that he is seen while it tears
    i = len(c.pieces); rags(c, x, y, up, n)
    for j, q in enumerate(c.pieces[i:]): q.g = .21; q.rest = min(q.rest, 18); q.z = -3 if j % 2 else q.z
def tufts(c, x, y, up, n, level, power=1.2):         # whole tufts of his coat, 3 to 5 px, that drift off west and fall
    for i in range(n):
        a = ('uuw', 'nnu', 'nbn')[level - 1]; l = random.randint(2, 4); px = {(q, round(math.sin(q * .9 + i) * .7)): a[0] if q else a[1] for q in range(l)}; px[0, 1] = a[2]
        c.pieces.append(Piece(px, x + random.uniform(-7, 3), y + random.uniform(-2, 3), max(1, up + random.uniform(-6, 5)), -random.uniform(.25, 1) * power, random.uniform(-.1, .25), random.uniform(.1, .9), g=.07, spin=random.choice((.08, -.1, .12)), rest=random.randint(15, 24), bounce=0, glow=False, z=2))
# ---- a: on hands and knees; each crack makes one part of him too big for the rest; the head last, drawn
SCRAPE = P(tilt=12, squat=4, chest=(0, 1, -4.5), rh=(6.5, 16, 4), lh=(7, 9, 1.8), rf=(5, -6, 0), lf=(5, -3, 0), pitch=14, tail=(0, 0), mane=1.6, jaw=.3); SCRAPE2 = P(SCRAPE, rh=(6.5, 3, 1.8), lh=(7, 17, 4), chest=(0, 0, -5), twist=8); SCRAPE3 = P(SCRAPE, rh=(6.5, 12, 1.8), lh=(7, 4, 1.8), twist=-8)
def bones(level):
    N = (190, 210, 210)[level - 1]; c, me, m = begin(level); h = Mid(c, 88, 66, level)
    def crack(x, size=1.0, up=9):
        c.jolt = max(c.jolt, 1 + level); c.dust(x, h.y + 2, 3 + level, 1 if x > h.x else -1); sods(c, x, h.y, 1 + level, 50 if x > h.x else 130)
        if level > 1: rake(c, x + 3, h.y + 1, 5 + 3 * level, life=34 + 6 * level)
    def s():
        yield from m.stand(8); yield from pose(m, 'hurt', 0, 3, shake=1); yield from pose(m, 'roll', 0, 3, shake=0); yield from pose(m, 'roll', 1, 2); c.dust(m.x + 6, m.y, 5, 1)
        m.hidden = True; h.hidden = False; h.G = dict(head=0, at=(0, 1)); yield from h.to(3, at=(0, 0)); yield from h.held(3, 1)
        for part, x in (('far', 20), ('near', 16)):   # an arm
            h.G.update(head=1, at=(0, -2)); crack(h.x + x); shreds(c, h.x - 1, h.y, 10, 1); yield from h.swells(part, 1.4, 1.08); yield from h.to(3, 'both', head=0, at=(0, 1)); yield
        if level > 1:                                # first the hackles come through the cloth, one after another
            for k in range(3): spike(k); c.jolt = max(c.jolt, 1); yield from h.held(3, 1)
        h.G.update(head=1, at=(0, 1)); crack(h.x - 6, 1.2, 14); shreds(c, h.x - 5, h.y, 13, 4 + 3 * level); c.stop = 1; c.flash = 1 if level == 3 else 0; spikes.clear()
        yield from h.swells('back', 1.22, 1.0, hump=6); yield from h.to(3, 'both', hump=2.5, head=0, at=(0, 1))
        crack(h.x - 11, 1.3, 5); yield from h.swells('legs', 1.35); yield from h.to(3, 'both', hump=0, near=1, far=1, at=(0, 1)); yield from h.held(2); yield from h.held(3, 1)
        # the head: the face is the last of the man
        yield from h.to(3, head=1, at=(0, 0), shake=1); yield from h.to(2, head=1, at=(0, -2), shake=1)
        if level == 3:                               # he takes it off himself
            yield from h.to(3, 'both', grab=1); yield from h.held(2, 1); h.G.update(head=2); yield from h.to(2, 'into', grab=.8, at=(0, 1)); mask(); h.G.update(head=3, at=(0, 1)); yield from h.to(2, 'line', grab=0); c.jolt = 4; rake(c, h.x + 12, h.y + 1, 12)
        else: yield from h.to(3, head=2, at=(0, -1), shake=1); c.burst('blood', h.x + 13, h.y, 12, 3 + 2 * level, 1.4, 0, 100, lift=1, life=12); yield from h.to(3, head=3, at=(0, 1), shake=1)
        yield from h.to(2, head=3, at=(0, -1)); h.hidden = True; me.hidden = False; me.calm = False; me.p = P(DOWN, jaw=1, pitch=-8, chest=(0, 0, -3), mane=1.5); c.jolt = max(c.jolt, 1 + level); yield; steam(c, me, 2 + level, r=3.4 + .5 * level)
        yield from me.play(Key(P(DOWN, jaw=1, pitch=-12, chest=(0, 2, -2.5), mane=2, tilt=10), 4 + 2 * level))
        for k in range(1 + (level > 1)):             # his own end: he tries the new claws, the sod flies back between his legs
            yield from me.play(Key(SCRAPE, 4, how='both')); yield from me.play(Key(SCRAPE2, 3, how='into')); rake(c, me.x + 12, me.y + 2, 7 + 3 * level); c.dust(me.x - 4, me.y, 4 + level, -1); yield from me.play(Key(SCRAPE3, 3, how='into')); rake(c, me.x + 14, me.y - 1, 7 + 3 * level); c.jolt = max(c.jolt, level)
        yield from me.play(Key(P(SCRAPE, rh=(6.5, 9, 1.8), jaw=0, pitch=8), 5, how='both')); yield from me.settle(6); yield from me.stand(10)
        # back: the same way, the head first; what was too big for him shrinks into him, tufts drift off
        me.calm = False; yield from me.play(Key(P(DOWN, pitch=10), 6, how='both')); me.hidden = True; h.hidden = False; h.G = dict(near=1, far=1, back=1, legs=1, head=3, at=(0, 1)); tufts(c, h.x + 10, h.y, 14, 1 + level, level); yield from h.held(2)
        h.G.update(head=2, at=(0, 0)); yield from h.held(2); h.G.update(head=1); yield from h.held(3, 1); yield from h.to(2, head=0, at=(0, 1))
        for part, x, up in (('legs', -10, 6), ('back', -2, 15), ('near', 8, 6), ('far', 12, 6)): tufts(c, h.x + x, h.y, up, 2 + level + 2 * (part == 'back'), level); c.dust(h.x + x, h.y, 2, -1); yield from h.to(1, **{part: 1.12}); yield from h.to(4, 'both', **{part: 0})
        yield from h.held(5); h.hidden = True; m.hidden = False; m.sh = 6; yield from pose(m, 'roll', 1, 4); yield from pose(m, 'lift', 0, 6); c.puff(m.x + 7, m.y, 15, 2.5, 'Wyy', 14, vx=.5, vu=.15); yield from m.stand(max(6, N - len(c.sc.frames) - 1))
    spikes = []
    def spike(k): spikes.append((c.t, (3, 0, -4)[k])); c.burst('blood', h.x + (3, 0, -4)[k] - 2, h.y, 13, 2 + level, 1.2, 270, 80, lift=1.2, life=12); rags(c, h.x - 2, h.y, 12, 1 if level > 2 else 0)
    def quills(sc, t):                               # bristles through the cape
        if h.hidden or not h.at: return
        for t0, x in spikes:
            l = min(1, (t - t0) / 2) * (4 + 1.6 * level); px = {}
            for i in range(round(l)): px[round(x - 3 - i * .7), -13 - i] = 'b' if i > l - 2 and level == 3 else 'n' if level > 1 else 'u'; px[round(x - 4 - i * .7), -13 - i] = 'k' if i < l - 1 else 'n'
            sc.put(Cell(ink(px), True), h.x + h.dx, h.y, shadow=False, z=2)
    c.each.append(quills)
    def mask():                                      # the man's face in his claws, thrown down
        px = {(x - 5, y - 5): v for (x, y), v in {(x, y): v for y, r in enumerate(('.kkk.kk..', 'kookkouk.', 'kokkookok', '.kookkook', '..krruok.', '...kkkk..')) for x, v in enumerate(r) if v != '.'}.items()}
        c.pieces.append(Piece(px, h.x + 16, h.y + 2, 8, 1.5, .1, 1.2, g=.22, spin=.12, rest=20, bounce=.1, glow=True, z=4)); c.burst('blood', h.x + 13, h.y, 10, 10, 2, 10, 90, lift=1.2, life=16)
    return c.film(s(), n=N)
# ---- b: bent double, something pushes from inside; his back opens and the wolf climbs out, forepaws first; he folds under it, an empty cape
def drawn_(rows, ax, ay): return {(x - ax, y - ay): c for y, r in enumerate(rows.split()) for x, c in enumerate(r) if c != '.'}
PUSH_ = [drawn_('''
..kkkk...
.krrirkk.
krirrrrrk
krrrrwrrk
.kwwrrwrk
..kkwwwk.''', 11, 14), drawn_('''
.kk..kk.kk...
kirkkirkirk..
krrkkrrkrrrk.
krrrwrrwrrrrk
.kwrrwwrwrrrk
..kkwwwwrrrwk
....kkkkwwwk.''', 14, 16), drawn_('''
...kkkkkk......
.kkiirrrrkk....
kiirrwrrrrrkk..
krrrrrwwrrrrrk.
krwwwwrrrwrrrrk
.kwwwwwwrrrrrrrk
kirwwwwwrrwrrrrk
krrrrrrrrrrrrrwk
.kkwwwrrrrrwwk.
...kkkkwwwwkk..''', 16, 18)]
LIPS = drawn_('''
..k......k......
.krk.k..krk..k..
.krrkrkkkrrkkrk.
kirrkrrkkrrkrrrk
kirrrrwwwwrrrrrk
.kwrrrrrrrrrwwk.
..kkwwwrrwwwkk..''', 8, 5)
HOOK = drawn_('''
..kkk..
.k11kk.
k1111kk
k1k1k1k
kWkWkWk
.W.W.W.
.k.k.k.''', 6, 2)                                    # a paw out of the seam, its claws over the lip
FOLDS = [drawn_('''
........kkkkk.....
......kkuwwuukk...
.....kwwwwwuwwuk..
..kkkkwwwwwuwwuk..
.kirrkwwoowwwuwk..
kirrrrkwoowwwwuk..
kirrkrrkwouoowwk..
krrkkkwrkwoooook..
krrkkwwrrkwwook...
krrrwwrrrrkkkkk...
krrrwrrrrrrookk...
kwwwwwwwwwuuoouk..
.kkkkkkkkkkkkkkk..''', 8, 12), drawn_('''
............kkkk......
..kkkk....kkwuwukk....
.kirrrkkkkwwwwwwwuk...
kirrkkkirrkwwoowwwuk..
krrkkkkkrrrkwwooowwk..
krwwkkwrrrrrkkwoookkk.
kwwrrrrwwwrrrrkkkooouk
.kkkkkkkkkkkkkkkkkkkk.''', 10, 7), drawn_('''
......kkkk..............
..kkkkirrrkkkkkk........
.kirrrrrkkkkrrrrkkkkk...
kirrwrrkkwwkkrrwrrrrrkk.
krrwwwrrkkkkrrrwwrrrwwrk
.kkwwkkrrrrrrkkkkwwwkkk.
...kk..kkkkkk....kkk....''', 11, 5)]
PELT = '''
........kkkk...........kkkk...........
.......k1222k........kk1222kk.........
.......k11112kk....kk1222211WWk.......
........kk11122kkkk22222111kkk........
..kkk.....k112222uuuuu2221k...kkkk....
.k112kkkkkk1222uuuuuuuuuuk..kkEkuukk..
k1113122211122uuuuuuuuuuuukkuuuukkuukk
.k11312111132kkkkkkkkkkkkuuuwuuuuuuwwkkk
..kkkkk11133krrrwwwwwwrrrkwwuuuuukkuukk.
.......k33111kkkkkkkkkkkkuwwwkkEkwwwkk..
......kk331111333uuwwwuu33kk...kkkkk....
.....k133111kkk333wwwww3331kk...........
....k11331kk...kkkkkkkk3331133kk........
....k131WWk............kkk33111WWk......
.....kkkkk................kkkkkkkk......'''
def pelt(level, gone=0.0, seed=4):
    """his hide on the ground, seen from above, the back slit open -> px of the far half, px of the near half"""
    C = {1: 'wuk', 2: 'nnk', 3: 'nbk'}[level]; T = dict(zip('123', C)); T['E'] = 'i'; T['2'] = {1: 'u', 2: 'b', 3: 'n'}[level]; T['1'] = {1: 'w', 2: 'n', 3: 'n'}[level]; T['3'] = 'k' if level > 1 else 'w'
    if level == 3: T.update({'2': 'b'})
    px = {}
    for (x, y), c in drawn_(PELT, 19, 11).items():
        if level > 1 and c == 'u' and x < 0 and (x * 3 + y * 5) % 7 < level - 1: c = '1'
        if soft(x, y, seed) * .7 + (x + 20) / 40 * .3 < gone: continue
        px[x, y] = T.get(c, c)
    return {q: c for q, c in px.items() if q[1] < -3}, {q: c for q, c in px.items() if q[1] >= -3}
REAR = P(tilt=-38, pitch=-24, jaw=1, rh=(9, 9, 27), lh=(9, 12, 29), mane=.5, chest=(0, 0, 1)); SLAM = P(tilt=8, chest=(0, 3, -3), rh=(6.5, 16, 1.8), lh=(7, 19, 1.8), rf=(5, -6, 0), lf=(5, -4, 0), jaw=1, mane=1.2, pitch=6)
LIE = P(CROUCH, squat=8, chest=(0, 1, -9), tilt=20, rh=(6.5, 13, 1.8), lh=(7, 16, 1.8), pitch=-4, head=(0, 1.5, 4), mane=.4)
class Birth(Act):
    """the man in front, the wolf rising out of his back behind him: p his pose, up how far he is out, groups what of him is out, clip: only above the open seam;
    m what is left of the man: 0 bent, then FOLDS; lump: PUSH_ under the cape; paw: the near foreleg reaches round before him"""
    ALL = ('arm-1', 'arm1', 'leg-1', 'leg1', 'body', 'head', 'tail')
    def __init__(s, c, x, y, level): super().__init__(c, {}, x, y, 'right'); s.level, s.p, s.up, s.groups, s.clip, s.m, s.lump, s.paw, s.lips, s.hidden, s.dx, s.mx, s.wx, s.sh, s.hook = level, REAR, -40, (), True, 0, None, False, 0, True, 0, 0, -5, 7, None; c.acts.append(s); s.z = 1
    def draw(s, sc):
        if s.hidden: return
        r = s.sh; sc.flat(Cell({(x, y): 'g' for x in range(-17, 18) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.7) ** 2 <= 1}), s.x + (0 if s.clip else 3), s.y)
        if s.groups:
            w = shift(part(s.level, s.p, s.groups), s.wx, -round(s.up))
            if s.clip: w = {q: v for q, v in w.items() if q[1] <= -10 + abs(q[0] + 4) * .3 + (soft(q[0], 1, 7) - .5) * 3 and (q[1] < -14 or -13 < q[0] < 5)}
            sc.put(Cell(w, True), s.x, s.y, shadow=False, z=-1)
        if s.m is not None:
            px = dict(stage.player('roll', 'right', 1).px) if s.m == 0 else dict(FOLDS[s.m - 1])
            if s.lump is not None and s.lump < 3: px = {**PUSH_[s.lump], **{q: v for q, v in px.items() if q[0] > -5 or q not in PUSH_[s.lump]}}
            if s.lips and s.m < 2: px = {**px, **shift(LIPS, -4, -11 if s.m == 0 else -6)}
            if s.hook is not None:
                for f in (-1, 1): px.update({(-7 + f * round(s.hook + 1.2) + (a if f < 0 else -a), b - 14 + round(s.hook * .3)): 'wnn'[s.level - 1] if v == '1' else v for (a, b), v in HOOK.items()})
            sc.put(Cell(px, True), s.x + s.mx + s.dx, s.y, shadow=False, z=0)
        if s.paw: sc.put(Cell(shift(part(s.level, s.p, ('arm-1',)), s.wx, -round(s.up)), True), s.x, s.y, shadow=False, z=.6)
    def to(s, n, p=None, how='out', shake=0, **k):
        a, v = s.p, {q: getattr(s, q) for q in k}
        for i in range(n): t = EASE[how]((i + 1) / n); s.p = a.mix(p, t) if p else a; [setattr(s, q, lerp(v[q], k[q], t)) for q in k]; s.dx = (i % 2) * shake; yield
        s.dx = 0
def back(level):
    N = (188, 208, 210)[level - 1]; c, me, m = begin(level); h = Birth(c, 88, 66, level); hide = {'on': False, 'in': True, 'gone': 0.0, 'x': 0.0, 'up': 0.0, 'wave': 0}
    def ground(near):                                # the empty hide lies round the slit he stands up in
        def d(sc, t):
            if not hide['on']: return
            px = pelt(level, hide['gone'])[near]; w = hide['wave']; px = {(x + round(hide['x']), y - round(hide['up'] + (math.sin((x + t * 2) * .35) * w if w else 0))): v for (x, y), v in px.items()}
            if px: sc.put(Cell(px, True), me.x, me.y, shadow=False, z=2 if near and hide['in'] else -4 if near else -5)
        return d
    c.each += [ground(0), ground(1)]
    def s():
        yield from m.stand(8); yield from pose(m, 'hurt', 0, 3, shake=1); yield from pose(m, 'roll', 0, 3, shake=0); m.hidden = True; h.hidden = False; yield from h.to(3)
        for k in range(3):                           # a fist, knuckles, a muzzle: under the cape, each time further
            h.lump = max(0, k - 1); yield; h.lump = k; c.jolt = max(c.jolt, 1 + k // 2); c.burst('blood', h.x - 8, h.y, 12 + 2 * k, 1 + k + level, 1.3, 180, 90, lift=1.2, life=12); yield from h.to(4 + k, shake=1)
            if k < 2: h.lump = max(0, k - 1) if k else None; yield from h.to(3)
        h.lump = None; h.lips = 1; h.sh = 8
        if level == 2:                               # claws first: they take the seam and tear it wide
            h.lips = 0; h.lump = 2; h.hook = 0; c.jolt = 3; yield from h.to(4, shake=1); h.lump = None; h.lips = 1; shreds(c, h.x - 6, h.y, 14, 3); c.burst('blood', h.x - 5, h.y, 14, 6, 1.5, 270, 140, lift=1.4, life=14); yield from h.to(5, hook=5, how='into', shake=1); yield from h.to(2)
        if level == 3:                               # jaws first: they bite their way out
            h.p, h.up, h.groups = P(REAR, pitch=-34, rh=None, lh=None, jaw=1), -20, ('head', 'body')
            for k in range(2): yield from h.to(2, P(h.p, jaw=1, pitch=-34), 'snap', up=-10 + 3 * k); shreds(c, h.x - 6, h.y, 16, 2); c.jolt = 3; yield from h.to(1); yield from h.to(3, P(h.p, jaw=0, pitch=-6), shake=1, up=-14 + 3 * k)
        shreds(c, h.x - 7, h.y, 14, 3 + 2 * level); c.jolt = max(c.jolt, 2 + level); c.burst('blood', h.x - 5, h.y, 14, 5 + 3 * level, 1.8, 270, 120, lift=1.8, life=16); c.flash = 1 if level == 3 else 0
        h.hook = None; h.p, h.up = (REAR, -22) if not h.groups else (h.p, h.up); h.groups = ('arm-1', 'arm1', 'body', 'head'); yield from h.to(7, REAR, up=1, how='out', shake=1); yield from h.to(3)
        h.paw = True; h.clip = False; yield from h.to(3, P(SLAM, squat=-1), 'into', up=2, wx=-3); sods(c, h.x + 17, h.y + 2, 3 + level, 40); c.dust(h.x + 19, h.y + 3, 3 + level, 1); c.jolt = max(c.jolt, 1 + level); h.m = 1; h.sh = 14; rake(c, h.x + 17, h.y + 3, 6 + 2 * level) if level > 1 else None
        yield from h.to(2, up=1); h.groups += ('leg-1',); h.p = P(h.p, rf=(5, -10, 5)); yield from h.to(3, SLAM, up=0); h.m = 2; c.dust(h.x - 12, h.y, 4, -1); h.groups += ('leg1', 'tail'); h.p = P(h.p, lf=(5, -9, 5)); yield from h.to(3, SLAM); h.m = 3; h.lips = 0; c.dust(h.x - 9, h.y, 4, -1)
        me.x = h.x - 3; me.p = SLAM; me.hidden = False; me.calm = False; h.groups = (); h.paw = False; h.sh = 11; h.z = -3
        yield from me.play(Key(P(SLAM, jaw=.6, squat=3, chest=(0, 1, -5)), 4, 1)); steam(c, me, 1 + level, r=3)
        for k in (1, -1, 1, -.7)[:3 if level > 1 else 4]:           # his own end: he shakes the wet of the man off
            c.burst('blood', me.x, me.y, 20, 3 + level, 2.2, 0 if k < 0 else 180, 120, lift=1.6, life=14); yield from me.play(Key(SHAKE(k * 1.2), 3, how='both'))
        if level == 1:                               # and leaves it lying
            c.go(gone(h)); yield from me.play(Key(P(CROUCH, pitch=20, jaw=.3), 5, 1, 'both'))
        if level == 2:                               # kicks it off behind him
            yield from me.play(Key(P(CROUCH, rf=(5, -1, 4), tilt=14), 4, 1, 'both')); h.hidden = True; fling(h.x - 4, h.y, 3, -2.6, 1.6); c.dust(me.x - 9, me.y, 6, -1); yield from me.play(Key(P(CROUCH, rf=(5, -17, 5), tilt=16), 2), Key(P(CROUCH, rf=(5, -15, 3), tilt=12), 3))
        if level == 3:                               # takes the skin in his teeth and throws it over his back
            yield from me.play(Key(P(CROUCH, pitch=40, jaw=.6, chest=(0, -1, -6), rh=(8, 5, 1.8)), 5, how='both')); h.hidden = True; hold = [1]
            def bitten(sc, t):
                if hold: x, y, up = me.world('mouth'); sc.put(Cell(drape(t), True), x, y, lift=up - 2, shadow=False, z=3)
            c.each.append(bitten); yield from me.play(Key(P(CROUCH, pitch=30, jaw=0, chest=(0, -1, -5)), 2)); yield from me.play(Key(P(SHAKE(1.6), jaw=0), 3, how='both'), Key(P(SHAKE(-1.6), jaw=0), 3, how='both'), Key(P(UPHEAD, jaw=.3, tilt=-20), 3, how='into'))
            hold.clear(); x, y, up = me.world('mouth'); fling(x - 4, y, up, -3.6, 2); shreds(c, x - 6, y, up, 4); c.jolt = 3; yield from me.play(Key(P(UPHEAD, tilt=-16), 5))
        yield from me.play(Key(P(rh=(6.6, 7, 1.8), lh=(6.6, 11, 1.8)), 5, 88 - me.x, 'both')); yield from me.settle(4); yield from me.stand(12)
        # back: he lies down and is empty; the man stands up out of the open back
        me.calm = False; yield from me.play(Key(CROUCH, 5, how='both'), Key(LIE, 5, how='into')); c.dust(me.x + 12, me.y, 3, 1); c.dust(me.x - 12, me.y, 3, -1); steam(c, me, 1); yield from wait(3); lastly = dict(me.raw()); me.hidden = True; hide['on'] = True; c.each.append(sinks(lastly, c.t)); yield from wait(4)
        m.hidden = False; m.sh = 0; m.x = me.x + 1; m.y = me.y - 3; m.act, m.i = 'roll', 5; m.under.clear(); m.z = 1
        for i in range(9): m.up = lerp(-8, 0, ease((i + 1) / 9)); m.clip = lambda x, y: y <= 5; m.shake = i % 2; yield
        m.shake = 0; m.clip = None; yield from pose(m, 'roll', 1, 4); c.go(leaves()); yield from pose(m, 'lift', 0, 6)
        hide['in'] = False
        for i in range(6): m.act, m.i = 'walk', i // 2; m.y = lerp(63, 66, (i + 1) / 6); m.x = lerp(89, 88, (i + 1) / 6); m.sh = 6; yield
        c.puff(m.x + 7, m.y, 15, 2.5, 'Wyy', 14, vx=.5, vu=.15); yield from m.stand(max(6, N - len(c.sc.frames) - 1))
    def sinks(px, t0):                               # the last of his height goes out of the hide
        def d(sc, t):
            k = (t - t0) / 5
            if k < 1 and px: q = squash(Cell(px), 1 + .06 * k, 1 - .3 * k).px; sc.put(Cell({p: v for p, v in q.items() if soft(p[0], p[1], 6) > k * 1.1 - .15}, True), me.x, me.y + 1, shadow=False, z=3)
        return d
    def gone(a):                                     # what he left goes to dust where it lies
        px = dict(FOLDS[2]); a.hidden = True; t0 = c.t
        def d(sc, t):
            k = (t - t0) / 26
            if k < 1: sc.put(Cell({q: v if soft(*q, 3) > k * 1.1 else 'w' for q, v in px.items() if soft(*q, 3) > k * 1.1 - .1}, True), a.x, a.y, shadow=False, z=-3)
        c.each.append(d); yield
    def drape(t):                                    # the skin hanging out of his jaws
        px = {}
        for x in range(9):
            l = 11 - abs(x - 4) + (x * 5) % 4
            for y in range(l): px[round(x - 4 + math.sin(y * .5 + t * .9) * y * .22), y] = 'i' if x == 2 and y < 7 else 'w' if x in (5, 8) or y > l - 2 else 'r'
        return ink(px)
    def fling(x, y, up, vx, vu): c.pieces.append(Piece(dict(FOLDS[2]), x, y, up, vx, -.2, vu, g=.13, spin=.14, rest=22, bounce=0, glow=True, z=3))
    def leaves():                                    # the hide goes: 1 to tufts where it lies, 2 creeps away first, 3 whole, the wind takes it
        if level == 2:
            for x in (-7, -16):                      # empty as it is, it drags itself off by its claws, twice
                x0 = hide['x']; rake(c, me.x + x0 - 16, me.y + 2, 7)
                for i in range(8): t = EASE['both']((i + 1) / 8); hide['x'] = lerp(x0, x, t); hide['wave'] = 2.2 * math.sin(t * math.pi); yield
                yield from wait(2)
        n = (26, 16, 26)[level - 1]
        for i in range(n):
            k = (i + 1) / n; hide['gone'] = k * (1.05 if level < 3 else .8)
            if level == 3: hide['x'] = -70 * k ** 1.8; hide['up'] = 22 * k ** 1.5; hide['wave'] = 3 * min(1, k * 2)
            if i % (3 if level == 1 else 5) == 0: tufts(c, me.x + hide['x'] - 12 + i, me.y, 2 + hide['up'], 1, level, 1.2)
            yield
        hide['on'] = False
    return c.film(s(), n=N)
# ---- c: his shadow is the wolf's, gets up behind him and shuts its jaws on him
GRIM = '''
...........#......#.....................
...........##.....##....................
...........###....###...................
...........####..####...................
...........###########..................
..........#####ee######.................
..........#####ee##########.............
..........####################..........
..........######################........
.........###########oooo#######.........
..#......#########oooooooooo............
.##......########oooooooooooo...........
.##.#....#########oooooo###.............
.##.##...################...............
..######.##############.................
...######################...............
....######################..............
......#####################....#..#.....
........################.####.##.##.....
.........##############..#########.#....
.........#############....###########...
..........############......######..##..
..........###########.........###.......
...........##########...................
...........##########...................
..........############..................
..........#####..#####..................
.........#####....#####.................
.........####......####.................
..........####.....####.................
...........###......###.................
...........###.......###................
..........####......#####...............'''.split()   # what lies at his feet, feet up as it is thrown: e eyes, o the open mouth
def thrown(k, jaw, eyes, t, dark=0.0):               # the wolf's shadow on the grass before him, k how far it has crept out
    out = {}; H = len(GRIM); w = .3 + .7 * k
    for Y in range(round((H - 1) * k) + 1):
        for X in range(-24, 34):
            h = Y / max(.05, k); x = (X - h * .16 * k - math.sin(h * .35 + t * .22) * .8 * (1 - k)) / w + 16; r = H - 1 - round(h); v = GRIM[r][round(x)] if 0 <= r < H and 0 <= x < 39.4 else '.'
            if v == '.' or v == 'o' and jaw > abs(x - 18) / 11 or v == 'e' and jaw > .5 and eyes != 1: continue
            out[X, Y] = 's' if v == 'e' and eyes == 1 else 'n' if soft(X, Y, 1) * .3 + 1 - h / H < dark else 'g'
    return out
def shadow(level):
    N = (182, 188, 210)[level - 1]; c, me, m = begin(level); m.y = me.y = 60; HIGH = P(tilt=-40, pitch=-20, jaw=1, rh=(9, 6, 22), lh=(9, 7, 24), mane=1.8, chest=(0, 0, 2)); BITE = P(tilt=20, chest=(0, 5, -4), rh=(5, 13, 3), lh=(5, 15, 5), jaw=0, pitch=30, mane=1.6); LOW = P(jaw=.2, mane=1.6)
    st = {'P': LOW, 'k': 0.0, 'jaw': 0.0, 'look': 0, 'dark': 0.0, 'rise': 0.0, 'eyes': 0, 'on': True, 'fill': 0.0, 'dx': 0, 'z': -1, 'gone': -1.0, 'pool': 0.0}
    def dark(px, fill):                              # one black mass with a torn blue rim, his own colours climb up in it
        out = {}
        for q, v in px.items():
            rim = any((q[0] + a, q[1] + b) not in px for a, b in N4); h = -q[1] / 36 + (soft(*q, 3) - .5) * .35
            out[q] = v if h < fill > 0 or v in 'so' and st['eyes'] or v == 'W' and st['eyes'] else ('b' if rim and soft(q[0], q[1] + c.t // 2, 9) > .5 and level > 1 else 'k') if rim else 'n' if soft(q[0], q[1] - c.t // 2, 2) > .78 else 'k'
        return out
    def blot(r, t):                                  # what of it lies on the ground
        return {(x, y): 'n' if q < .72 else 'g' for x in range(-26, 27) for y in range(-6, 9) if (q := math.hypot(x, (y - .5) * 2.7) / max(.1, r) + (soft(x + t // 3, y, 5) - .5) * .7) < 1}
    def figure(sc, t):                               # from lying before him on the grass to standing behind him
        if not st['on']: return
        r = st['rise']
        if st['pool'] > 0: sc.flat(Cell(blot(st['pool'], t), True), m.x, m.y)
        if st['k'] > 0: sc.flat(Cell(thrown(st['k'], st['jaw'], st['look'], t, st['dark']), True), m.x, m.y + 1)
        if r <= 0: return
        px = beast.cell('right', level, st['P'], 0)[0]
        if not px: return
        if r < 1: d = round((1 - r) * -min(y for _, y in px)); px = {(x, y + d): v for (x, y), v in px.items() if y + d <= 0 + (soft(x, 2, 8) > .6)}      # it comes up out of the grass, back first
        q = dark(px, st['fill'])
        if st['gone'] >= 0: g = st['gone']; q = {(a + round(a * g * .12), b): 'k' if g > .02 and v != 'n' else v for (a, b), v in q.items() if -b < 26 * (1 - g) - 4 + (soft(a, 1, 6) - .5) * 15}      # and runs down off him
        if q: sc.put(Cell(q, True), m.x + st['dx'], m.y, shadow=False, z=st['z'])
    c.each.append(figure)
    def runs(n, out=False):                          # the dark of the whole field runs in to him along the ground, or home again
        t0 = c.t; R = random.Random(9); W = [(a + R.uniform(-.2, .2), R.uniform(52, 80), R.uniform(-.7, .7), R.randint(0, 6)) for a in (.35, .95, 1.6, 2.3, 2.9, 3.6, 4.3, 4.9, 5.6)]
        def d(sc, t):
            px = {}
            for a, far, bow, late in W:
                u = (t - t0 - late) / n; u = 1 - u if out else u
                for i in range(26):
                    q = u - (i * .017 if not out else -i * .017); f = (i / 26 if out else 1 - i / 26)
                    if not 0 < q < 1: continue
                    e = EASE['into'](q) * .7 + q * .3; l = far * (1 - e); b = a + bow * (1 - e); x, y = math.cos(b) * l, math.sin(b) * l * .55; w = 4.4 * f * (1.1 - .35 * (1 - e)); x, y = x - math.sin(b) * math.sin(l * .22 + a * 9) * 3 * (1 - e), y + math.cos(b) * math.sin(l * .22 + a * 9) * 1.8 * (1 - e)
                    if f < .3 or soft(l * .8, a * 40, 2) < .34 - f * .3: continue
                    for g in range(-3, 4):
                        for h in range(-2, 3):
                            if math.hypot(g, h * 1.6) < w + (soft(x + g, y + h, 4) - .5) * 1.6: px[round(x) + g, round(y) + h] = 'n' if math.hypot(g, h * 1.6) < w * .6 else px.get((round(x) + g, round(y) + h), 'g')
            if px: sc.flat(Cell(px, True), m.x, m.y + 1)
        c.each.append(d)
    def s():
        yield from m.stand(10)
        if level == 3: runs(16); yield from wait(14)
        for i in range(14): st['k'] = ease((i + 1) / 14); st['pool'] = 7 * st['k']; yield      # the shadow grows out from under him, another's
        for i in range(6): st['jaw'] = ease((i + 1) / 5); st['dark'] = (.55, .85, 1.3)[level - 1] * (i + 1) / 6; yield     # its jaws open
        if level > 1: st['look'] = 1; yield from wait(5)
        else: yield from wait(3)
        st['dx'] = -8; J = P(HIGH, jaw=0, pitch=-6)
        for i in range(11): t = EASE['both']((i + 1) / 11); st['rise'] = max(.1, t); st['P'] = LOW.mix(J, t); st['k'] = max(0, 1 - t * 1.25); st['pool'] = 8 + 11 * math.sin(t * 2.2); yield
        st['rise'] = 1; st['eyes'] = 1; c.rise_('bnnk', m.x - 14, m.y - 1, 16, 3 * level, 9); m.act, m.i = 'hurt', 0
        for i in range(9 + level):                   # over him: the jaws open, spit runs
            st['P'] = J.mix(HIGH, ease(i / 5)); 
            if i > 2: x, y = beast.cell('right', level, st['P'], 0)[1].at['mouth']; c.bit(m.x - 8 + x + random.uniform(-3, 1), m.y + 1, 2 - y - 2, random.uniform(-.05, .15), 0, 0, .12, 16, 'Wyy', shape='dot', bounce=0)
            yield
        st['z'] = 3
        for i in range(4): t = EASE['into']((i + 1) / 4); st['P'] = HIGH.mix(BITE, t); st['dx'] = lerp(-8, 0, t); yield
        m.hidden = True; st['pool'] = 0; c.thud(m.x + 8, m.y, .8 + .2 * level); c.jolt = 3 + level; c.stop = 2; c.flash = 1 if level == 3 else 0; rags(c, m.x + 6, m.y, 10, 3 + 2 * level); yield
        for i in range(12): t = (i + 1) / 12; st['fill'] = t * 1.5; st['P'] = BITE.mix(CROUCH, ease(t)); yield
        st['on'] = False; me.hidden = False; me.p = CROUCH; me.calm = False; yield; yield from wakes(c, me, level); yield from me.stand(12)
        # back: the colours run out of him, the black runs down off the man who kneels in it, and lies a moment longer than it should
        me.calm = False; yield from me.play(Key(CROUCH, 6, how='both')); st.update(P=CROUCH, on=True, z=2, dx=0, fill=1.5, rise=1, eyes=1, k=0.0, look=0); me.hidden = True
        for i in range(9): st['fill'] = 1.5 - 1.6 * (i + 1) / 9; st['pool'] = 17 * (i + 1) / 9; yield
        st['fill'] = 0; st['eyes'] = 0; m.hidden = False; m.act, m.i = 'roll', 5; m.sh = 1
        for i in range(12): st['gone'] = EASE['both']((i + 1) / 12); st['pool'] = 17 + 4 * math.sin((i + 1) / 12 * math.pi); (c.rise_('bnnk', me.x, me.y, 4, 1, 14, .4, 16) if i % 3 == 0 else None); yield
        st['rise'] = 0; st['gone'] = -1
        if level == 3: runs(18, True)
        for i in range(12): st['pool'] = lerp(17, 7, ease((i + 1) / 12)); m.act, m.i = ('roll', 5) if i < 5 else ('roll', 1); watch(i) if level > 1 else None; yield
        for i in range(7): st['pool'] = 7 * (1 - i / 9); m.act, m.i = 'lift', 0; m.sh = i; yield
        st['on'] = False; m.sh = 6; c.puff(m.x + 7, m.y, 15, 2.5, 'Wyy', 14, vx=.5, vu=.15); yield from m.stand(max(6, N - len(c.sc.frames) - 1))
    def watch(i):                                    # its eyes look up out of the grass once more
        if i == 0:
            t0 = c.t; c.each.append(lambda sc, t: sc.flat(Cell({(4, 3): 's', (5, 3): 'o', (8, 3): 's', (9, 3): 'o'} if t - t0 < 9 and t - t0 != 5 else {(4, 3): 'k', (5, 3): 'k', (8, 3): 'k', (9, 3): 'k'}, True), m.x, m.y) if t - t0 < 11 else None)
    return c.film(s(), n=N)
SCENES = dict(rest=rest, walk=walk, run=run, a=bones, b=back, c=shadow); LEVELS = {}
