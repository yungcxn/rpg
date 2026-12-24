# inside.py: level set "Someone Inside": a man under the hide. never seen: only what he presses into it from below. level 2 one hand, level 3 one face that never sinks
from scene import *
from beast import Form, V
import numpy as np
FORM = {2: Form(1, m=-.4, coat=1, claw=2), 3: Form(1, m=0, coat=1, claw=3)}
SIDE = dict(right=0, down=1, left=2, up=3)
# the relief he presses into the hide, drawn from outside. k sunk hollow, n w his coat, u stretched over bone. small letters stand out over his outline and take the ink along with them,
# capitals are folds of the hide round it: they lie on him only
FACE = {1: '''
.......nnnnnn........
.....nnwuuwwnnnn...WW
....nwuuuuuwwnwwnnWNK
...nwuuuuuuuwuuuuwNKN
...uuuwwwuuuwwwwuwnKN
..nwkkkkwuuwkkkkwnnN.
..nwkkkkwuunkkkkwnnK.
...wwwwwnuunwwwwwnnKK
...uuuwnuuuwnuuwwnNNK
..wuuwnnuuuwnnuuwnnWN
..wuuuwnwkwnnwuuuwnNW
...wuwnnnnnnnnwuuwnKN
...nwnnwwwwwwnnwuwnNK
....nnwkkkkkkwnwuwnNN
....nnkkkkkkkknuuwnKN
....nnkkkkkkkknnwwnNK
....nnnwkkkkwnnwnnNN.
...N.nnnwuuwnnnnNKN..
....NNNnnnnnnNNNKNN..
......KNNWNNKN.......
.......KNNWNNK.......''', 2: '''
.......nnnnnn........
.....nnwuuwwnnnn...WW
....nwuuuuuwwnwwnnWNK
...nwuuuuuuuwuuuuwNKN
...uuuwwwuuuwwwwuwnKN
..nwkkkkwuuwkkkkwnnN.
..nkkkkkwuunkkkkknnK.
...kkkkwnuunwkkkwnnKK
...wwwwnuuuwnwwwnnNNK
..wuuwnnuuuwnnuuwnnWN
..wuuuwnwkwnnwuuuwnNW
...wuwnnnnnnnnwuuwnKN
...nwnwkkkkkkwnwuwnNK
....nnkkkkkkkknwuwnNN
....nnkkkkkkkknnuwnKN
....nnkkkkkkkknnwwnNK
....nnwkkkkkkwnnwnnNN
...N.nnwkkkkwnnnnNKN.
....N.nwuuuwnnnnNKNN.
....NN.wuuuwnnNNKNN..
.....NNNwwwNNKKNN....
......KNNWNNKN.......
.......KNNWNNK.......''', 3: '''
.......nnnnnn........
.....nwuuuwwnnn....WW
...nwuuuuuuuwwwnnnWNK
..nuuuuuuuuuuuuuwnNKN
..uuuwwwuuuwwwwuuwnKN
.nwkkkkwuuwkkkkkwnnN.
.nkkkkkwuuwkkkkkwnnK.
.nwkkkwnuunwkkkwnnnKK
..wwwwnuuuwnwwwwnnNNK
.wuuwnuuuuwnnuuuwnnWN
.wuuwnwkwkwnnwuuuwnNW
..wuwnnnnnnnnnwuuwnKN
...nwkkkkkkkwnnwuwnNK
...nkkkkkkkkkwnwuwnNN
...nkkkkkkkkkknnuwnKN
...nkkkkkkkkkknnwwnNK
...nkkkkkkkkkwnnwnnNN
...nwkkkkkkkkwnwwNNK.
....nwkkkkkkwnnwnNKN.
.....nwkkkwwnnnnNKNN.
.....nwuuuuwnnNNKNN..
......wuuuwNNKKNN....
......KNNWNNKN.......
.......KNNWNNK.......'''}
HAND = {1: '''
.................
......uu.uuw.....
.....wuuwuuuw.u..
..uuwwuukuuuwuuw.
.wuuukuukuuukuuuw
.wuuuwuukwuukuuuw
.wwuuukwwwwwkwuuw
..wwwwwuuuwwwwuw.
uuwwuuuuuuuuuuuw.
wuuuuuuuuuuuuuuw.
.wuuuuuuuwwuuuw..
wwwuuuuuwwwuuuw..
wwwwuuuuwwuuuw...
.wwwwwuuuuuuuw...
..wwwwwuuuuuw....
...wwwwwwuuw.....
.....wwwwuww.....''', 2: '''
.................
.....uu...uu.....
....wuuw.wuuw....
..u.wuuukwuuw.uu.
.uuuwkuukwuukwuuw
.wuuuwkuuwuuwkuuw
..wwuuwkuuuukwuuw
.wwwwuuwuuuukuuw.
uuw.wwuuuuuuuuuw.
wuuuwwuuuuuuuuuw.
.wuuuuuuuwwuuuw..
wwwuuuuuwwwuuuw..
wwwwuuuuwwuuuw...
.wwwwwuuuuuuuw...
..wwwwwuuuuuw....
...wwwwwwuuw.....
.....wwwwuww.....''', 3: '''
....uu...........
...wuuw...uu.....
...wwuuw.wuuw....
.uu.wwuukwuuw....
wuuuwkuuuwuukwu..
wwuuuwkuuwuukwuuw
..wwuuwkuuuukwuuw
.wwwwuuwuuuukuuw.
uuw.wwuuuuuuuuuw.
wuuuwwuuuuuuuuuw.
.wuuuuuuuwwuuuw..
wwwuuuuuwwwuuuw..
wwwwuuuuwwuuuw...
.wwwwwuuuuuuuw...
..wwwwwuuuuuw....
...wwwwwwuuw.....
.....wwwwuww.....''', 4: '''
...uu............
..wuuw....uu.....
..wwuuw..wuuw....
uu.wwuuw.wuuw....
wuuwwkuukwuuw..uu
.wuuuwkuuwuukwuuw
..wuuuwkuuuukwuuw
.wwwwuuwuuuukuuw.
uuw.wwuuuuuuuuuw.
wuuuwwuuuuuuuuuw.
.wuuuuuuuwwuuuw..
wwwuuuuuwkwuuuw..
wwwwuuuuwwuuuw...
.wwwwwuuuuuuuw...
..wwwwwuuuuuw....
...wwwwwwuuw.....
.....wwwwuww.....'''}
REACH = '''
.....wuuuuu......
...wuuuuuuuuou...
..wuuuuw....uoo..
.wuuuuuuuuuuu....
wuuuuuuuuuuuuuou.
wuuuuuuk.....uuoo
wuuuuuuuuuuuuu...
wuuuuuuuuuuuuuou.
wuuuuuuk.....uuoo
.wuuuuuuuuuuu....
.wuuuuuuuuuuuou..
..uuuuww....uuo..
..wuuuuw.........
...wuuuuuo.......
....wwuuuoo......
......ww.........'''
OUTER = '''
......uuuwuuu.....
....wuuuwuooouu...
...wuuuwuuoooouu..
..uwuuuwuuuuouuwu.
.wuuwuuuwuuuuuuwu.
.wuuuwwwwwuuuowwwu
wuuuwkkkkkwuoowkkw
wuuukkkkkkkuoowkkk
wuuukkkkkkkuooukkk
wuuuwkkkkkwuooowkw
wuuuuwkkkwuuoooouu
wuuoouuuuuuuooooou
.wuoooouuwuuwooowu
.wuuooouwwuuwkwkw.
.wuuuuuuuwwkkkkww.
..wuuuuwkkkkkkkkw.
..wuuuukkkkkkkkkk.
..wuuuukkkkkkkkkk.
..wuuuukkkkkkkkkk.
...wuuukkkkkkkkkk.
...wuuuwkkkkkkkkw.
....wuuuwkkkkkkw..
.....wuuuuwwwwu...
......wuuuuuuu....'''
def sprite(s): R = s.strip('\n').split('\n'); w = max(map(len, R)); return {(x - w // 2, y - len(R) // 2): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}
FACE, HAND = ({n: sprite(s) for n, s in D.items()} for D in (FACE, HAND)); OUTER, REACH = sprite(OUTER), sprite(REACH)
flip = lambda px: {(-x, y): c for (x, y), c in px.items()}
# where he presses, by the side he shows us: his place on the body at rest (to his left, forward, up), the way out of the hide, mirrored, degrees turned
FSPOT = [((-3.6, -8.8, 19.2), (-.5, -.6, .5), 0, 0), ((9, 4, 15.8), (.8, .2, -.1), 1, 10), ((3.6, -8.8, 19.2), (.5, -.6, .5), 1, 0), ((3.4, -4, 17.5), (.9, -.2, .3), 0, 0)]
HSPOT = [((-3.0, -6.0, 20.5), (-.2, -.6, .7), 0, 0), ((9.6, 2.5, 18), (.8, 0, .4), 1, 0), ((3.0, -6.0, 20.5), (.2, -.6, .7), 1, 0), ((9.2, -3, 18.4), (.8, 0, .4), 0, 0)]
DRAG = [(0, -.12, -.8), (-.08, 0, -.8), (0, -.12, -.8), (-.08, 0, -.8)]
OUT = {2: (0, 0, 0, .3, 1.6), 3: (0, -.6, .8, 1.6, 2.8)}
# me.st: side, the step of the hand's drag 0 to 6 (level 3: of the face's strain, 0 to 2), how it stands: hand 1 a fist under the hide 2 half open 3 spread 4 pushed hard, face 1 pressed flat 2 at rest 3 the scream 4 out with it, 5 6 7 he breaks forward out of him: coming, out, torn back
REST = (0, 0, 2)
def spot(lv, P): d, way, st, *_ = P.st or REST; p, o, m, a = (HSPOT if lv == 2 else FSPOT)[d]; u = max(0, min(15, P.tilt - 5)) * (d % 2 == 0); p = (p[0], p[1] + u * .2, p[2] - u * .3); k = OUT[lv][min(4, st)] if st < 5 else -2; g = DRAG[d]; return d, st, V(*p) + V(*o) * k + (V(*g) * way if lv == 2 else V(*o) * way * .5), m, a
def mass(B, F, lv, i, P):
    d, st, p, m, a = spot(lv, P); T = F.T; c = T(p); F.man = c * V(1, beast.Q, 1)
    if lv == 2: B.ell(c, (3.4, 3.6, 3.6), 'man', 'body', 5); return
    thin = dict(tail=.6, tailtip=.6, arm=.86, fore=.88, leg=.86, haunch=.9); B.p[:] = [(q[0], q[1], q[2], q[3] * thin.get(q[5], 1), q[4] * thin.get(q[5], 1), *q[5:]) if q[0] == 'c' else q for q in B.p]     # the hide is drawn off his limbs, over the man
    r = 5 + .4 * (st == 4); B.ell(c, (5, r, 6.5), 'man', 'body', 4); B.cap(c, T((0, 0, 21.5) if d % 2 == 0 else (3, 1 if d == 1 else -3, 21)), 3.8, 3.2, 'man', 'body', 3)
def colour(lv, st, i, facing, own, name, v, p, x, y):
    if name == 'man': return ('n' if v > .14 else 'k') if lv == 3 else 'k' if v < .06 else 'w'
    c = own()
    if lv == 3: return {'u': 'n', 'w': 'n' if v > .3 else 'k'}.get(c, c)
    return {'u': 'u' if v > .88 else 'w', 'w': 'w' if v > .2 else 'k'}.get(c, c)
CROWN = {2: dict(E='u', D='w', P='w', Q='w'), 3: dict(E='n', D='k', P='n', Q='k', i='w')}
def head(px, view, jaw, lv, st): return {q: CROWN[lv].get(c, c) for q, c in px.items()}
def lay(px, sp, x, y, near, dep, off, slack, line=False, claw=False):     # the relief on the bulge; where it stands out over the body it takes the ink line with it
    x, y = round(x), round(y); new = {}
    for (a, b), c in sp.items():
        q = (x + a, y + b)
        if q in off or dep.get(q, -99) > near + slack or q[1] > -1 or claw and q[1] > -10 and (px.get(q) == 'W' or px.get(q) == 'k' and 'W' in (px.get((q[0] - 1, q[1])), px.get((q[0] + 1, q[1])))): continue
        if c.islower(): new[q] = c
        elif px.get(q, 'k') != 'k' or c == 'K' and q in px: px[q] = c.lower()
    px.update(new)
    for a, b in new:
        for e, f in beast.N4:
            q = (a + e, b + f)
            if q not in px or line and q not in new and q not in off: px[q] = 'k'
def band(px, A, B, w0, w1, off, t0=0):          # hide pulled long between two places: narrow in the middle, its folds run along it
    n = round(math.dist(A, B) * 2) or 1; u, v = (B[0] - A[0]) * 2 / n, (B[1] - A[1]) * 2 / n; new = {}
    for j in range(n + 1):
        t = j / n; w = (w0 + (w1 - w0) * t) * (1 - .4 * math.sin(math.pi * t)); e = -w
        while e <= w: q = (round(A[0] + (B[0] - A[0]) * t - v * e), round(A[1] + (B[1] - A[1]) * t + u * e)); g = e / w; new[q] = 'n' if t < .16 + .1 * (round(e) % 3) else 'u' if abs(g + .62 - .1 * t) < .16 or abs(g + .05) < .1 and t > .25 or abs(g - .5) < .1 and t > .4 else 'k' if g > .86 else 'w'; e += .4
    lay(px, new, 0, 0, 99, {}, off, 0, t0 > 0)
def breakout(px, S, F, st, off, m):                 # his face and both hands out ahead of the beast, the hide still round them
    x, y, _ = S(F.T(V(0, 0, 19)) * V(1, beast.Q, 1)); at = lambda a, b: (x + m * a, y + b); f = flip if m < 0 else dict; f_ = dict if m < 0 else flip; go = lambda a, b: (a, min(b, -9 - y))
    if st == 6:
        band(px, at(2, -4), at(37, -26), 4.5, 2.6, off, 1); lay(px, f({(a, -b): c for (a, b), c in REACH.items()}), *at(43, -27), 99, {}, off, 0, True)
        band(px, at(0, -2), at(20, -13), 10, 8, off, 1); lay(px, f(OUTER), *at(26, -12), 99, {}, off, 0, True)
        e = go(33, 11); band(px, at(13, 3), at(*e), 4, 2.4, off, 1); lay(px, f(REACH), *at(e[0] + 6, e[1]), 99, {}, off, 0, True)
    else: a, b = (15, -8) if st == 5 else (12, -7); band(px, at(-2, 0), at(a - 2, b), 9, 6, off); lay(px, f_(FACE[3 if st == 5 else 2]), *at(a, b), 99, {}, off, 0)
def paint(px, F, S, dep, lv, i, P, view):
    d, st, p, m, a = spot(lv, P); off = (); x, y, near = S(F.man)
    if view != 'back': hx, hy, _ = S(F.head.c); w = -1 if view == 'side' and S(F.head.c + F.head.f)[0] < hx else 1; off = {(math.floor(hx + .5) + w * u, math.floor(hy - .5) + v) for u, v in beast.headpx(view, 2 if P.jaw > .4 else 0, round(P.pitch / 15) * 15, lv, P.st)}
    if st > 4: return breakout(px, S, F, st, off, 1 if d == 0 else -1)
    turn = round((P.tilt * (1 if d == 0 else -1) if d % 2 == 0 else -P.roll * (1 if d == 1 else -1)) / 10) * 10
    sp = HAND[st] if lv == 2 else FACE[min(3, st)]; lay(px, beast.rotated(flip(sp) if m else sp, a + turn), x, y, near, dep, off, 6 + 4 * (d % 2), claw=d == 1)
class Tuft(Bit):                                    # a lock of his fur, torn loose where the hide is stretched: a bent hair or two, turns over, falls, lies, goes
    ART = [{q: 'n' for q in g} for g in (((0, 0), (1, 0), (2, 1), (3, 1), (1, 1)), ((0, 0), (0, 1), (1, 2), (1, 3), (1, 1)), ((0, 1), (1, 1), (2, 0), (3, 0), (2, 1)), ((1, 0), (1, 1), (0, 2), (0, 3), (0, 1)))]
    hold = 1; wait = 0                              # while he stands it moves on threes like he does
    def step(s):
        s.wait = (s.wait + 1) % s.hold
        if not s.wait: [Bit.step(s) for _ in range(s.hold)]
    def cell(s): left = s.life - s.t; g = Tuft.ART[int(s.seed) % 2 * 2 if s.down else (s.t // 6 + int(s.seed)) % 4]; return Cell({q: s.ramp for j, q in enumerate(g) if left > 8 or j in (1, 2, 4)}, True)
def fur(me, at, n, power=1.4, way=None):
    if me.c.t - me.mind.get('fur', -99) < 5: return
    x, y, up = me.world(at); me.mind['fur'] = me.c.t
    for _ in range(n): a = random.uniform(-1, 1); me.c.bits.append(Tuft(x + a * 4, y + 1, max(2, up + random.uniform(-2, 3)), (a if way is None else way * random.uniform(.3, 1.3)) * power, random.uniform(-.2, .3), random.uniform(.9, 2), .13, 60, 'n' if me.level == 3 else 'w', drag=.96, rest=20, bounce=0)); me.c.bits[-1].ramp = 'n' if me.level == 3 else 'w'; me.c.bits[-1].hold = 3 if me.calm else 1
STEP = dict(paw=sprite("""
.gg.w.
gwwg..
gwwg.w
.gg.w."""), foot=sprite("""
.gg..ggww
gwwggwwwgw
gwwwwwwwgw
.gg..ggg.w"""), palm=sprite("""
...g.....
...www.ww
.ggg.....
gwwwgwwww
gwwww....
gwwwgwwww
.ggg.....
....gwww."""))
def print_(me, kind, x, y, life=120, d=None):
    px = STEP[kind]; d = d or me.dir; px = dict(right=px, left=flip(px), down={(b, a): c for (a, b), c in px.items()}, up={(b, -a): c for (a, b), c in px.items()})[d]; me.mind.setdefault('prints', []).append((px, x, y, me.c.t, life))
def under(me, sc):
    L = me.mind.setdefault('prints', []); L[:] = [q for q in L if me.c.t - q[3] < q[4]]
    for px, x, y, t, life in L: k = (me.c.t - t) / life; sc.flat(Cell({q: 'g' if k > .45 else c for q, c in px.items() if k < .7 or c == 'w'}), x, y)
def step(me, i, run):
    if i not in (0, 3): return
    n = me.mind['n'] = me.mind.get('n', 0) + 1; man = n % (2 if me.level == 3 else 4) == 0; side = 2 if n % 2 else -2; fx, fy = dict(right=(1, 0), left=(-1, 0), down=(0, 1), up=(0, -1))[me.dir]
    print_(me, 'foot' if man else 'paw', me.x + fx * 4 + side * fy, me.y + fy * 2 + side * abs(fx) * .8, 110)
def blow(me, foe, way, size):
    me.mind['hit'] = me.c.t; fur(me, (-10 * me.f, -15), 1, 1.8, -way)
    if size >= 1.6 and me.mind.get('slam', -99) < me.c.t - 6: me.mind['slam'] = me.c.t; [print_(me, 'palm', me.x + me.f * 21, me.y + s * 5, 130) for s in ((-1, 1) if me.level == 3 else (1,))]
def smear(me, h, sw):                               # 2: his claws, a rim of hide torn along with them; 3: the hide hangs between them like a hand's skin, the fingers press through it
    if me.level == 2: return {q: dict(W='W', y='e', b='u')[c] for q, c in sw.items()}
    out = {}
    for x, y in {(x + a, y + b) for x, y in sw for a in (-2, -1, 0, 1, 2) for b in (-2, -1, 0, 1, 2)} - set(sw):
        for a, b in ((1, 0), (0, 1), (1, 1), (1, -1)):
            p, q = (next((sw[x + s * a * r, y + s * b * r] for r in (1, 2, 3) if (x + s * a * r, y + s * b * r) in sw), None) for s in (1, -1))
            if p and q: out[x, y] = 'w' if 'W' not in (p, q) else 'u'; break
    return out | {q: dict(W='e', y='o', b='u')[c] for q, c in sw.items()}
# one round of his tries while the beast stands, 144 frames: until when, the step from, to, how he stands
TRY = {2: ((16, 0, 0, 3), (54, 0, 4, 4), (64, 4, 4, 3), (70, 4, 4, 2), (88, 4, 0, 1), (94, 0, 0, 2), (100, 0, 0, 3), (112, 0, 1, 4), (118, 1, 0, 4), (144, 0, 0, 3)),
       3: ((20, 0, 1, 2), (44, 1, 0, 2), (56, 0, 0, 1), (59, 0, 0, 2), (66, 0, 2, 3), (78, 2, 1, 3), (88, 1, 2, 3), (98, 2, 0, 3), (106, 0, 0, 2), (120, 0, 0, 1), (144, 0, 0, 2))}
def cycle(lv, t):
    t %= 144; t0 = 0
    for end, a, b, st in TRY[lv]:
        if t < end: k = (t - t0) / (end - t0); return round(a + (b - a) * k * k * (3 - 2 * k)), st
        t0 = end
def live(me):
    m, t = me.mind, me.c.t; d = SIDE[me.dir]; fast = abs(me.vx) > 2.6; lv = me.level; late = (0, 6, 64, 104)[d]
    if 'st' not in m: q = cycle(lv, late); m.update(way=q[0], st=q[1], d=d, t0=t - late, wind=-99, go=-99)
    if m['d'] != d: m.update(d=d, t0=t)
    if not me.calm: m['t0'] = t - 2
    way, st = m.get('force') or cycle(lv, t - m['t0'])
    if not me.calm and 'force' not in m:
        way, st = (1 + round(math.sin(t / 7)), 2 + (t // 22 % 3 == 2)) if lv == 3 else (1 + round(math.sin(t / 9)), 3 + (t // 24 % 2)); p = me.p; hi = [q[2] if q else 0 for q in (p.rh, p.lh)]
        if fast: way, st = (0, 2) if lv == 3 else (3, 3)              # the gallop throws him back towards the haunches
        if max(hi) > 15: m['wind'] = t; st = 3 + (lv == 2)
        elif 0 < t - m['wind'] < 4 and t - m['go'] > 8: m['go'] = t
        if t - m['go'] < 12: way, st = 2 if lv == 3 else 0, 4
    beat = t % 3 == 0 or t - m['go'] < 12 or 'force' in m      # every look is held three frames, on the beat of his breath: no px blinks
    if st > 4 or m['st'] > 4: m['st'] = st
    elif st != m['st'] and beat: m['st'] += 1 if st > m['st'] else -1
    if beat: m['way'] += (way > m['way']) - (way < m['way'])
    if m['st'] >= 3 + (lv == 2) and me.calm and t % 23 == 0: fur(me, (-8 * me.f if d % 2 == 0 else 12 * (1 if d == 1 else -1), -20), 1, .8, -me.f if d % 2 == 0 else 2 - d)
    me.st = (d, m['way'], m['st'])
def PEAK(level):                                    # both scream, he forces him down; at the blow the man breaks out ahead of him and hits first
    c = Stage(176, 100); me = Wolf(c, 62, 64, 3); g = Foe(c, 178, 63, big=True); F = lambda st, way=0: me.mind.__setitem__('force', (way, st)); g.way = (126, 63); g.speed = .8
    LOW = P(squat=4, tilt=5, chest=(0, 0, -4), head=(0, 1, -1), rh=(6.6, 7, 1.8), lh=(6.6, 11, 1.8), pitch=8); PRESS = P(LOW, squat=6, tilt=9, chest=(0, 0, -6), jaw=.3, pitch=14)
    BOTH = P(LOW, squat=5, tilt=-4, chest=(0, -1, -3), head=(0, 0, 1), pitch=-30, jaw=1); REAR = P(tilt=-46, rh=(8, 6, 32), lh=(8, 8, 33), chest=(0, -2, 1), head=(0, 1, 0), pitch=-10, jaw=1, mane=1.6, rf=(5, -6, 0), lf=(5, -3, 0)); FALL = P(tilt=20, squat=3, rh=(5, 15, 1.8), lh=(5, 17, 1.8), chest=(0, 3, -5), rf=(5, -7, 0), lf=(5, -4, 0), jaw=1, mane=1.4)
    def s():
        F(2); yield from me.stand(12); F(1); yield from me.play(Key(LOW, 7, how='both'))
        for k in range(3): yield from me.play(Key(P(LOW, roll=(5, -5, 3)[k]), 4))
        F(3); yield from me.play(Key(P(LOW, squat=6), 3, -2, 'snap')); F(4, 1); g.way = None; me.mind.update(st=3); yield from me.play(Key(BOTH, 5, 0, 'snap')); fur(me, (-11, -22), 3, 2, -1); me.tremble = 1; g.shake = True
        for k in range(7): F(4, k % 3); g.x += .8; yield from me.play(Key(P(BOTH, roll=(-7, 6)[k % 2], pitch=(-30, -45)[k % 2], squat=5 + k % 2, head=(0, -.5, 1 + k % 2)), 5, how='both')); k % 3 == 1 and fur(me, (-11, -22), 1, 1.6, -1)
        me.tremble = 0; g.shake = False; g.way = (104, 63); F(1); yield from me.play(Key(P(PRESS, roll=-9), 4, 0, 'snap'), Key(P(PRESS, roll=7), 6, 0, 'both'), Key(PRESS, 8, 0, 'both'))
        F(2); yield from me.play(Key(REAR, 9, -3, 'both')); F(3, 2); yield from me.play(Key(P(REAR, tilt=-50), 5)); F(5); yield from me.play(Key(REAR.mix(FALL, .55), 2, 6, 'line')); F(6); yield from me.play(Key(FALL, 2, 8, 'line'))
        c.thud(me.x + 52, me.y + 3, .9); c.stop = 3; g.way = None; g.hit(9, 0, 0, stun=60, scrap=False); g.vx, g.vu, g.lift, g.spin = 3.6, 3.4, .1, 16; [print_(me, 'palm', me.x + u, me.y + v, 60) for u, v in ((25, 5), (39, -4))]
        yield from me.play(Key(P(FALL, tilt=23), 8)); F(7); yield from me.play(Key(P(FALL, tilt=14, squat=5), 3, -2)); me.mind.update(st=3); F(3); yield from me.play(Key(P(LOW, jaw=.6), 5, -2)); F(1); yield from me.play(Key(LOW, 9, 62 - me.x + 3, 'both')); F(2); yield from me.play(Key(me.rest, 6, 62 - me.x, 'both')); me.x = 62; me.calm = True; yield from me.stand(40)
    return c.film(s(), n=164)
