# inside.py: level set "Someone Inside": a man in him pushes from under the hide. level 2 his arm, level 3 his head and both hands
from scene import *
from beast import Form, V
import numpy as np
FORM = {2: Form(1, m=.1, coat=1, claw=2), 3: Form(1, m=.5, coat=1, claw=3)}
SIDE = dict(right=0, down=1, left=2, up=3)
FACE = dict(shut='''
...uuuu..
..ueeeuw.
.ueeeeuuw
.eewueeww
.wkkuwkkw
.wkkewkkw
.eewewweu
.ueeuuuew
..wwwwuw.
..wkkkkw.
...ueew..
....ww...''', open='''
...uuuu..
..ueeeuw.
.ueeeeuuw
.eewueeww
.wkkuwkkw
.wkkewkkw
.eewewweu
.ueeuuuew
.ewkkkkew
.uwkkkkww
..ukkkuw.
..wueew..
...www...''', cry='''
...uuuu..
..ueeeuw.
.eewueeww
.wkkuwkkw
.wkkewkkw
.ewwuwweu
.eeuuuuew
.eukkkkew
.ewkkkkew
.uwkkkkww
.uwkkkkww
.uukkkkww
..ueeuuw.
...wuww..''')
HAND = dict(up='''
....e.e...
..e.ewe...
..ewewewe.
..ewewewe.
e.euewewu.
ew.ueueuu.
.ewueuuuw.
..euuuuw..
...uuuw...
...wuuw...''', fan='''
..e..e....
..e..e..e.
..ew.ew.e.
e.wewewew.
ew.ewewew.e
.euueueuwee
.wuueeuuue.
...uuuuuw..
...wuuuw...
....wuw....''', grab='''
...ee.ee...
.eeweewee..
.euwuuwuee.
eewuuwuuwu.
euwwuwwuww.
.uuuuuuuw..
..uuuuuw...
...wuuw....
....ww.....''')
def sprite(s): R = s.strip('\n').split('\n'); w = max(map(len, R)); return {(x - w // 2, y - len(R) // 2): c for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}
FACE, HAND = ({n: sprite(s) for n, s in D.items()} for D in (FACE, HAND))
flip = lambda px: {(-x, y): c for (x, y), c in px.items()}
# where he is in the trunk at rest (to his left, forward, up), by the side he shows us: root, what he is born from; head; hands; look: each hand's drawing, - mirrored
RIGHT = [dict(head=(-2.5, -8.5, 26), hands=((-1, -19, 16.5), (-7, -4, 12.5)), root=(-1, -4, 15), look=('fan-', 'up'), lean=0),
         dict(hands=((-1, -14.5, 23.5),), root=(-1, -5, 14), look=('fan-',), alt=((-1, -9, 26.5),))]
DOWN = [dict(head=(12.5, -1, 24.5), hands=((-12, 0, 24), (14, 1, 13)), root=(3, -1, 17), look=('fan-', 'fan'), lean=0),
        dict(hands=((13, -1, 23.5),), root=(3, -1, 16), look=('fan',), alt=((-13, -1, 21.5),))]
UP = [dict(head=(0, -11, 17), hands=((-11.5, -7, 22.5), (11.5, -7, 22.5)), root=(0, -3, 16), look=('fan', 'fan-'), lean=0),
      dict(hands=((-12, -8, 21),), root=(-2, -5, 15), look=('fan',), alt=((11, -8, 24),))]
turned = lambda s: {n: tuple((-q[0], *q[1:]) for q in v) if n in ('hands', 'alt') else (-v[0], *v[1:]) if n in ('head', 'root') else tuple(q[:-1] if q[-1] == '-' else q if q == 'up' else q + '-' for q in v) if n == 'look' else -v for n, v in s.items()}
SPOT = {3: [RIGHT[0], DOWN[0], turned(RIGHT[0]), UP[0]], 2: [RIGHT[1], DOWN[1], turned(RIGHT[1]), UP[1]]}
OUT = (0, .45, .72, .88, 1.05, 1.2)
BORN = dict(head=(-2, -11, 33.5), hands=((0, -22, 27), (-6, 1.5, 20)))       # only in the peak: out to the waist, one hand in the beast's own neck
# me.st: side, how far the head is out, the hands (0 to 5), mouth 0 1 2, fists, an arm struck out ahead 0 to 3 (+ 3: both), thrown back by the gallop 0 1 2, the lump that wanders 0 to 3, the other place
REST = (0, 3, 3, 0, 0, 0, 0, 0, 0)
MAN = []
mat('limb', 'kwue', .1, .34, .72)
def parts(lv, st):
    d, hr, ha, _, _, lunge, drag, lump, alt = st; s = SPOT[lv][d]; R = np.array(s['root'], float); at = lambda p, k: R + (np.array(p) - R) * OUT[k]; hands = [at(h, ha) for h in (s['alt'] if alt else s['hands'])]
    if hr == 5: q = turned(BORN) if d == 2 else BORN; return np.array(q['head']), [np.array(h) for h in q['hands']], R
    if drag: hands[0] = hands[0] + (0, -1.5 * drag, 1.2 * drag)
    if drag and len(hands) > 1: hands[1] = hands[1] + (0, 2.5 * drag, 2 * drag)
    return at(s['head'], hr) + (0, -1.5 * drag, -1.2 * drag) if lv == 3 and hr else None, hands if ha else [], R
def mass(B, F, lv, i, P):
    st = P.st or REST; head, hands, root = parts(lv, st); T = F.T; F.man = {}; q_ = V(1, beast.Q, 1); r = T(root); at = []; near = -1 if st[0] in (0, 1) else 1
    cap = lambda a, b, u, v, k: B.cap(a, b, u, v, 'man', 'body', k)
    if head is not None:
        h = T(head); cap(r, h, 4.6, 3.6, 4); B.ell(h + V(0, 0, .3), (3.9, 3.7, 4.9), 'man', 'body', 3); F.man['head'] = h * q_; at.append(h * q_); cap(h, T((0, .5, 21)), 1.8, 2.0, 5)
        if st[1] == 5: cap(T(root + (0, -1, 0)), T(root * .4 + head * .6 + (0, -1, 0)), 5.6, 4.0, 4); cap(T(root * .35 + head * .65 + (0, -4, -1)), T(root * .35 + head * .65 + (0, 4, -1)), 2.4, 2.4, 4)
    gone = int(st[5] > 0) + int(st[5] > 3)
    for n, p in enumerate(hands):
        if n >= len(hands) - gone: continue
        g = T(p); tip = g + (g - r) / np.linalg.norm(g - r) * 1.6; cap(r, g, 4.2, 2.6, 5); B.ell(g, (2.6, 2.4, 2.6), 'man', 'body', 2); F.man[f'hand{n}'] = tip * q_; at.append(g * q_)
        if head is not None and st[0] != 1 - n: cap(h - V(0, 0, 1), g, 1.3, 1.0, 5)
    for n in range(gone):                           # from behind the beast's head, over it and out ahead, clear of its face; in the body's own axes, so its bow does not press them down
        s = -near * (3 + 3 * n); big = (st[5] - 1) % 3; g = V(s, (13, 25, 9)[big] - 7 * n, (35, 23, 25)[big] + 7 * n) + V(*P.hip); a = T((s, -2, 22)); m = a * .45 + g * .55 + V(0, -1, 4); [B.cap(*q, 'limb', 'limb', 1.5) for q in ((a, m, 2.4, 1.7), (m, g, 1.7, 1.3))]; F.man[f'hit{n}'] = g * q_
    if st[7]:
        x, y, z = LUMP[st[7]]; g = T((x if st[0] == 1 else 1.5 * x * near if st[0] != 3 else -x, y if st[0] != 3 else y - 2, z)); B.ell(g, (4.4, 4.2, 4.2), 'man', 'body', 3); at.append(g * q_)
    MAN[:] = [(q, (q - r * q_) / (np.linalg.norm(q - r * q_) + 1e-6)) for q in at]
LUMP = (None, (3, 0, 21.5), (3.5, -5, 18.5), (3.5, -10, 14.5))
def fold(p):                                        # the hide runs in folds to what pushes it: -> how far from it, in a fold or on its ridge
    if not MAN: return 99, 0
    d, q, a = min(((np.linalg.norm(p - q), k, a) for k, (q, a) in enumerate(MAN)), key=lambda t: t[0]); w = p - MAN[q][0]; u = np.cross(a, (0, .31, .95)); u = u / (np.linalg.norm(u) + 1e-6); v = np.cross(a, u); return d, int((math.atan2(w @ v, w @ u) + 3.15) / math.tau * 14) % 2
def colour(lv, st, i, facing, own, name, v, p, x, y):
    d, ridge = fold(p)
    if name == 'man' or d < 9 and name in ('body', 'mane', 'haunch', 'arm'):
        if v < .07: return 'k'
        if st and st[1] == 5 and name == 'man' and d > 5 and p[2] > 19: q = (p[2] + abs(p[1] + 7) * .5) % 3.2; return ('u' if v > .55 else 'w') if q < 1.4 else 'n' if v > .2 else 'k'
        if d < (4.6 if st and st[7] else 2.2): return 'u' if v > .3 else 'w'
        if ridge and d < 9 and v > .2: return 'w' if lv == 3 or d > 6 else 'u'
        return 'k' if v < .25 or lv == 2 and d < 7 else 'nw'[lv == 2]
    c = own()
    if lv == 3: return {'u': 'n', 'w': 'n' if v > .3 else 'k'}.get(c, c)
    return {'u': 'u' if v > .84 else 'w', 'w': 'w' if v > .2 else 'k'}.get(c, c)
CROWN = {2: dict(E='w', D='k', P='w', Q='k'), 3: dict(E='n', D='k', P='n', Q='k')}
def head(px, view, jaw, lv, st): return {q: CROWN[lv].get(c, c) for q, c in px.items()}
def lay(px, sp, x, y, near, dep, off, slack=6):
    put = {}
    for (a, b), c in sp.items():
        q = (round(x) + a, round(y) + b)
        if q not in off and dep.get(q, -99) <= near + slack: put[q] = c
    for (a, b) in put:
        for d, e in beast.N4:
            if (a + d, b + e) not in put and (a + d, b + e) not in px: px[a + d, b + e] = 'k'
    px.update(put)
F_left = lambda S, F: S(F.head.c + F.head.f)[0] < S(F.head.c)[0]
def paint(px, F, S, dep, lv, i, P, view):
    st = P.st or REST; d, hr, ha, mouth, fist, lunge = st[:6]; s = SPOT[lv][d]; off = ()
    if view != 'back':
        hx, hy, _ = S(F.head.c); m = -1 if view == 'side' and F_left(S, F) else 1; off = {(math.floor(hx + .5) + m * x, math.floor(hy - .5) + y) for x, y in beast.headpx(view, 2 if P.jaw > .4 else 0, round(P.pitch / 15) * 15, lv, st)}
    for n, l in enumerate(s['look']):
        if f'hand{n}' in F.man and ha > 1: sp = HAND['grab' if fist or ha == 2 else l.strip('-')]; mir = (l[-1] == '-') != bool(st[8] and d in (1, 3)); lay(px, flip(sp) if mir else sp, *S(F.man[f'hand{n}']), dep, off)
    if 'head' in F.man and hr > 1: lay(px, beast.rotated(FACE[('shut', 'open', 'cry')[mouth]], s['lean']), *S(F.man['head']), dep, off)
    for n in (0, 1):
        if f'hit{n}' in F.man: sp = beast.rotated(HAND['fan'], (50, 105, 40)[(lunge - 1) % 3]) if view == 'side' else HAND['fan' if view == 'back' else 'grab']; lay(px, flip(sp) if view == 'side' and m < 0 else sp, *S(F.man[f'hit{n}']), dep, off, 30)
class Tuft(Bit):                                    # a lock of his fur, torn loose where the hide is stretched: turns over, falls, lies
    ART = [ink({q: 'n' for q in g}) for g in (((0, 0), (1, 0), (2, -1), (3, -1)), ((0, 0), (0, 1), (1, 2), (1, 3)), ((0, 0), (1, 1), (2, 1)), ((0, 1), (1, 0), (2, 0)))]
    def cell(s): g = Tuft.ART[int(s.seed) % 4 if s.down else (s.t // 4 + int(s.seed)) % 4]; return Cell({q: s.ramp if c == 'n' else c for q, c in g.items()} if s.life - s.t > 5 else {q: 'k' for q, c in g.items() if c == 'n'}, True)
def fur(me, at, n, power=1.4, way=None):
    if me.c.t - me.mind.get('fur', -99) < 5: return
    x, y, up = me.world(at); me.mind['fur'] = me.c.t
    for _ in range(n): a = random.uniform(-1, 1); me.c.bits.append(Tuft(x + a * 4, y + 1, max(2, up + random.uniform(-2, 3)), (a if way is None else way * random.uniform(.3, 1.3)) * power, random.uniform(-.2, .3), random.uniform(.9, 2), .13, 60, 'n' if me.level == 3 else 'w', drag=.96, rest=20, bounce=0)); me.c.bits[-1].ramp = 'n' if me.level == 3 else 'w'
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
    me.mind['hit'] = me.c.t; fur(me, 'nape', 1, 1.8, -way)
    if size >= 1.6 and me.mind.get('slam', -99) < me.c.t - 6: me.mind['slam'] = me.c.t; [print_(me, 'palm', me.x + me.f * 21, me.y + s * 5, 130) for s in ((-1, 1) if me.level == 3 else (1,))]
def cycle(lv, t):                                   # one round of his tries while the beast stands: how far the head, the hands, mouth, fists, lump, the other place
    if lv == 2:
        t, alt = t % 144, 0 if t % 144 < 50 or t % 144 > 120 else 1
        for end, *v in ((22, 3, 0, 0), (30, 4, 0, 0), (36, 3, 1, 0), (42, 0, 1, 0), (47, 0, 0, 2), (52, 0, 0, 1), (58, 2, 1, 0), (78, 3, 0, 0), (96, 4, 0, 0), (104, 3, 1, 0), (110, 0, 1, 0), (116, 0, 0, 1), (121, 0, 0, 2), (126, 0, 0, 3), (134, 2, 1, 0), (144, 3, 0, 0)):
            if t < end: return 0, v[0], 0, v[1], v[2], alt
    for end, *v in ((26, 3, 3, 0, 0, 0), (36, 2, 3, 0, 1, 0), (46, 3, 3, 1, 1, 0), (88, 4, 4, 2, 0, 0), (96, 0, 4, 1, 1, 0), (103, 0, 2, 0, 1, 0), (109, 0, 0, 0, 0, 1), (115, 0, 0, 0, 0, 2), (121, 0, 0, 0, 0, 3), (128, 0, 3, 0, 1, 0), (134, 2, 3, 0, 0, 0), (144, 3, 3, 0, 0, 0)):
        if t % 144 < end: return (*v, 0)
def live(me):
    m, t = me.mind, me.c.t; d = SIDE[me.dir]; fast = abs(me.vx) > 2.6; fresh = 'hr' not in m
    if fresh: q = cycle(me.level, (0, 12, 36, 24)[d]); m.update(hr=q[0], ha=q[1], d=d, t0=t - (0, 12, 36, 24)[d], wind=-99, go=-99, drag=0, both=False)
    if m['d'] != d: m.update(d=d, hr=0, ha=0, t0=t + 6)
    if not me.calm: m['t0'] = t
    hr, ha, mouth, fist, lump, alt = m.get('force') or (cycle(me.level, t - m['t0']) if me.calm else (3, 3, 0, 0, 0, 0))
    if not me.calm and not m.get('force'):
        mouth, fist = t // 38 % 2, int(t // 19 % 2); p = me.p; up = p.rh is not None and max(p.rh[2], p.lh[2]) > 15
        if up: m['wind'] = t; m['both'] = min(p.rh[2], p.lh[2]) > 12; hr, ha, mouth, fist = 4, 4, 1, 1
        elif 0 < t - m['wind'] < 4 and t - m['go'] > 8: m['go'] = t
        if fast: hr, ha, mouth, fist = 3, 3, 2, 0
    g = t - m['go']; lunge = 0 if g > 9 else 1 if g < 1 else 3 if g > 7 else 2
    if lunge: mouth, hr = 2, 3
    m['drag'] = min(6, m['drag'] + 1) if fast else max(0, m['drag'] - 1)
    for n, v in (('hr', hr), ('ha', ha)):
        if v != m[n] and (t % 2 == 0 or v < m[n] or lunge): m[n] += 1 if v > m[n] else -1
    if m['hr'] == 4 and mouth == 2 and t % 17 == 0 and me.level == 3: fur(me, 'nape', 1, .9)
    if me.level == 2 and m['ha'] == 4 and t % 12 == 0: fur(me, 'nape', 1, .8)
    me.st = (d, m['hr'] if me.level == 3 else 0, m['ha'], mouth if m['hr'] > 1 and me.level == 3 else 0, fist, lunge + 3 * (m['both'] and lunge > 0 and me.level == 3), (m['drag'] + 2) // 4 if fast or m['drag'] else 0, lump if m['ha'] == 0 and m['hr'] == 0 else 0, alt)
def PEAK(level):
    c = Stage(176, 100); me = Wolf(c, 80, 62, 3); F = lambda hr, ha, mouth=0, fist=0, lump=0: me.mind.__setitem__('force', (hr, ha, mouth, fist, lump, 0))
    LOW = P(squat=4, tilt=5, chest=(0, 0, -4), head=(0, 1, -1), rh=(6.6, 7, 1.8), lh=(6.6, 11, 1.8), pitch=8); PRESS = P(LOW, squat=6, tilt=9, chest=(0, 0, -6), jaw=.3)
    BOTH = P(LOW, squat=5, tilt=-4, chest=(0, -1, -3), head=(0, 0, 1), pitch=-30, jaw=1); REAR = P(tilt=-46, rh=(8, 6, 32), lh=(8, 8, 33), chest=(0, -2, 1), head=(0, 1, 0), pitch=-10, jaw=1, mane=1.6, rf=(5, -6, 0), lf=(5, -3, 0)); FALL = P(tilt=20, squat=3, rh=(5, 15, 1.8), lh=(5, 17, 1.8), chest=(0, 3, -5), rf=(5, -7, 0), lf=(5, -4, 0), jaw=1, mane=1.4)
    def s():
        F(3, 3); yield from me.stand(12); F(0, 0, 0, 1); yield from me.play(Key(LOW, 6, how='both'))
        for k in (1, 2, 3): F(0, 0, lump=k); yield from me.play(Key(P(LOW, roll=(0, 5, -5, 0)[k]), 5))
        F(0, 0); yield from me.play(Key(LOW, 8))
        F(0, 3, 0, 1); yield from me.play(Key(P(LOW, squat=6), 3, -2, 'snap')); fur(me, 'nape', 3); F(0, 4); yield from me.play(Key(LOW, 9, 1)); F(3, 4, 0, 1); yield from me.play(Key(PRESS, 12, how='both')); F(4, 4, 1); yield from me.play(Key(PRESS, 6))
        F(5, 5, 2); me.mind.update(hr=5, ha=5); yield from me.play(Key(BOTH, 5, 0, 'snap')); fur(me, 'nape', 5, 2); me.tremble = 1
        for k in range(6): F(5, 5, 2); yield from me.play(Key(P(BOTH, roll=(-7, 6)[k % 2], pitch=(-30, -45)[k % 2], squat=5 + k % 2, head=(0, -.5, 1 + k % 2)), 5, how='both')); fur(me, 'nape', 1, 1.6)
        me.tremble = 0; F(4, 5, 2, 0); yield from me.play(Key(REAR, 9, -3, 'both'), Key(P(REAR, tilt=-50), 4)); F(0, 4, 0, 1); yield from me.play(Key(FALL, 3, 12, 'into')); c.thud(me.x + 14, me.y + 2, 1.4); c.stop = 2; [print_(me, 'palm', me.x + 21, me.y + q * 5, 60) for q in (-1, 1)]
        yield from me.play(Key(FALL, 7)); F(0, 0, 0, 1); yield from me.play(Key(LOW, 6, -4, 'both')); F(0, 0, lump=2); yield from me.play(Key(LOW, 5, -4)); F(0, 0, lump=1); yield from me.play(Key(me.rest, 6, 80 - me.x, 'both')); me.x = 80; me.calm = True; F(0, 3); yield from me.stand(6); F(3, 3); yield from me.stand(20)
    return c.film(s(), n=168)
GL2, GL3 = (0, 3, 0, 0, 0, 0, 0, 0), (3, 3, 0, 0, 0, 0, 0, 0)
