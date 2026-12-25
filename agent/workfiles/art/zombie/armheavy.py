# armheavy.py: the arm's new heavy (the user 2026-12-25): the hand takes a small foe, lifts it over his head and smashes it on the one with the least life near him, or into the ground. a tap, no charge
import math
import arm as A
from arm import *
from arm import _do
LIFT = P(sink=0, lean=-.16, head=(-1, -1), tilt=-14, near=(2, -19), feet=((-4, 0), (4, 0)))
DOWN = P(sink=4, lean=.6, head=(3, 3), tilt=26, near=(10, -4), feet=((-8, 0), (6, 0)))
def life(c, foes):                                   # the life of each over its head, so one sees who has the least
    for f in foes: f.full = f.left = getattr(f, 'left', 12)
    def d(sc, t):
        for f in foes:
            if f.hidden: continue
            f.seen = max(f.left, getattr(f, 'seen', f.left) - .5); w = 14 if f.big else 11; n = round(w * f.seen / 12); px = {(x, y): 'k' for x in range(-1, w + 1) for y in range(-1, 2)}; px.update({(x, 0): 'r' if x < n else 'n' for x in range(w)}); sc.put(Cell(px, True), f.x - w // 2, f.y + 1, lift=(31 if f.big else 21) + max(0, f.lift), shadow=False, z=7)
    c.each.append(d)
def hurt(f, n): f.left = max(0, f.left - n); return f.left <= 0
def weakest(me, f, r): q = [o for o in me.c.foes if o is not f and not o.hidden and math.hypot(o.x - me.x, (o.y - me.y) * 1.5) < r]; return min(q, key=lambda o: o.left) if q else None
def crater(c, x, y, L):                              # where it was driven in: the turf broken open, clods up
    c.scorch(x, y + 1, 5 + 2 * L); c.thud(x, y + 1, 1 + .25 * L); c.burst('turf', x, y, 1, 6 + 4 * L, 2.2, lift=2.4 + .3 * L, shape='chip', rest=26, streak=0, life=26, glow=False); c.dust(x + 7 * c.me.f, y, 5, c.me.f)
def smash(me, a, f, twice=False, r=70):
    """he has f by the hand (a.g): up over his head, a beat, down: on the weakest within r or into the ground before him. twice (level 3): the ground first, then up again"""
    c = me.c; L = a.level; k = round(a.g['k']) if a.g else 0; me.dir = 'right' if f.x > me.x else 'left'; a.g = None; a.hold(); a.az = a.azto(); a.pose = (20, 0, -20, 0, .2); a.hopen = .15; a.ang = [l3(a.pose, q) for q in a.f_()]; f.grip = True; f.spin = 0; f.held_ = True; on = [None]
    def carry_():
        while f.grip:
            x, y, u = a.wrist(); h = math.radians(a.hdeg); tx, tl = x + 6 * math.cos(h), max(0, u + 6 * math.sin(h) - 7)
            f.x = lerp(f.x, tx, .75); f.lift = lerp(f.lift, tl, .75); f.y = lerp(f.y, y, .4); f.turn = lerp(f.turn, 172 * me.f if u > 22 else 60 * me.f, .4); f.stunned = 6; yield
    c.go(carry_()); hits = [None, weakest(me, f, r)] if twice else [weakest(me, f, r)]
    for n, t in enumerate(hits):
        if n == 0: yield from me.play(Key(P(sink=4, lean=.3, head=(1, 2), tilt=16, near=(8, -3), feet=((-5, 0), (6, 0))), 5, how='both'))
        a.to((78, 92, 104, 0, .15) if L < 3 else (62, 112, 150, 0, .15), 7, 'out', True); yield from me.play(Key(LIFT, 7, -2, 'out')); yield from me.play(Key(LIFT, 4 if n == 0 else 2))
        if t and (t.x - me.x) * me.f < 0: a.flipx = True; me.dir = 'left' if me.f > 0 else 'right'; a.az = a.azto()
        if t: d = abs(t.x - me.x) - (24 + 8 * L); yield from me.play(Key(LIFT, 3, max(-6, min(16, d)), 'line', side=max(-8, min(8, t.y - me.y))))
        a.to((14, -8, -34, 0, .2), 4, 'into', True); yield from me.play(Key(DOWN, 4, 5, 'into')); w = me.f; at = t or f
        x = t.x if t else me.x + w * max(20 + 7 * L, (f.x - me.x) * w); f.x = x - (3 * w if t else 0); f.lift = 9 if t else 0; f.y = (t.y - 1) if t else f.y; f.turn = 172 * w; f.flash = 2; c.stop = 2 + (L == 3); c.jolt = 3 + L; clap(c, x, f.y, 10 if t else 4, L, 90, 1 + .15 * L + .15 * k); palm_(c, x, f.y + 3, L, 0, 1.1) if not t else None; crater(c, x, f.y, L if not t else 1)
        if t: c.burst('spark', x, t.y + 1, 12, 10 + 4 * L, 3, 90, 180, lift=2, life=16); t.sq = .7; t.flash = 2; t.stunned = 30
        yield; yield
        for o in list(c.foes):                       # who stands beside the landing goes down with it
            if o is not f and o is not t and not o.hidden and L > 1 and abs(o.x - x) < 14 + 8 * L and abs(o.y - f.y) < 16: o.hit(2.4 * sgn(o.x - x), up=2.6, stun=36, spin=14); hurt(o, 3)
        if t: t.sq = 1; (t.wreck(1.9, way=w) if hurt(t, 7 if not t.big else 4) else t.hit(1.8 * w, up=1.6, stun=40))
        last = n == len(hits) - 1; dead = hurt(f, 5 + k)
        if last:
            f.grip = None; f.turn = 0; f.lift = 0; f.held_ = False
            if dead: f.wreck(1.8, way=-w * .6)
            else: f.hit(1.2 * w, up=2.2, stun=46, spin=12)
        a.hopen = None if last else .15; yield from me.play(Key(DOWN, 4 if last else 1))
    a.rest(10); yield from me.settle(9)
def until_(test, n=70):
    while n and not test(): n -= 1; yield
def grab(me, a, f, k=0):                             # the heavy by itself: the arm goes out and has it, whatever hung before
    def on(o):
        if o is f and a.g is None: strike(me, o, a.level, .5, .2, 0, stun=20); latch(me, a, o, k)
    if a.g is None: yield from swing(me, a, 'over', on, wind=6, go=4)
def heavy(level):
    L = level; Y = 60 + 6 * L; c, me, a = begin(level, 44 if L == 3 else 40, Y); D = {1: 32, 2: 40, 3: 48}[L]; f = F(c, me.x + D, Y, dir='left'); g = F(c, 146, Y - 4, dir='left'); h = F(c, 164, Y + 10, dir='left') if L > 1 else None; g.speed = .7; g.way = lambda: (40 + D + 27, Y - 2); fs = [f, g]
    if h: h.speed = .7; h.way = (lambda: (40 + D + 44, Y + 9)) if L == 2 else (lambda: (-20, Y + 4)); fs.append(h)
    if L == 3: h.x, h.y, h.dir = -26, Y + 4, 'right'; h.way = lambda: (me.x - 42, Y + 2); h.left = 4; g.left = 9
    else: g.left = 5
    life(c, fs); home_ = [(o, o.x, o.way, o.speed) for o in fs]
    for i, (o, x, _, _) in enumerate(home_): o.x = x - 74 if x < 0 else x + max(0, 196 + 17 * i - x) if i else 190; o.speed = abs(o.x - x) / 34; o.way = lambda x=x, o=o: (x, o.y)
    def there():                                     # they walk in from outside the view and who is left leaves it again: the clip begins where it ended
        while abs(f.x - home_[0][1]) > 3: yield
        for o, x, w, v in home_: o.way, o.speed = w, v
    def leave():
        for o in c.foes:
            if not o.hidden: o.stunned = min(o.stunned, 6); o.held_ = False; o.speed = 2.6; o.way = lambda o=o: (240 if o.x > me.x else -60, o.y)
    def go():
        if L == 1:
            keys.say('heavy: the hand takes a small one'); yield from there(); g.way = None; yield from me.stand(6); keys.tap('heavy'); yield from grab(me, a, f); keys.say('nobody near: into the ground with it'); yield from smash(me, a, f, r=40); f.way = lambda: (me.x + D, Y); f.speed = .9
            g.way = lambda: (me.x + D + 26, Y - 2); g.speed = 1.1; yield from me.stand(16); yield from close_(me, f, D); f.way = None; keys.say('one near: on the one with the least life'); keys.tap('heavy'); yield from grab(me, a, f); yield from smash(me, a, f)
        else:
            keys.say('light, light: it has it by the belt'); yield from there(); yield from me.stand(4); keys.tap('light'); yield from grab(me, a, f); f.way = None; yield from me.settle(4); keys.tap('light'); yield from me.go(max(2, f.x - me.x - 21), speed=1.9); yield from body(me, 'shoulder', lambda: (strike(me, f, L, .6, 1.2, 0, stun=30), hurt(f, 2), c.go(climb(a, 1, 7))), 5)
            yield from me.stand(6); keys.say('heavy: the higher it hung, the harder' if L == 2 else 'heavy: the ground first, then the weakest'); keys.tap('heavy'); yield from smash(me, a, f, twice=L == 3, r=80)
        yield from me.stand(8); keys.say(); leave(); x0 = 44 if L == 3 else 40; yield from me.go(x0 - me.x, speed=2.2) if abs(me.x - x0) > 2 else me.stand(2); me.dir = 'right'; yield from until_(lambda: all(o.hidden or not -14 < o.x < 190 for o in c.foes)); yield from me.stand(8)
    return film(c, go())
def big(level):
    L = level; c, me, a = begin(level, 34, 70); D = 40; f = F(c, 190, 70, dir='left'); b = F(c, 218, 70, True, dir='left'); f.speed = b.speed = 3; f.way = lambda: (34 + D, 70); b.way = lambda: (34 + D + 26, 70); b.left = 12; life(c, [f, b])
    def go():
        keys.say('too big to lift. so he takes a small one'); yield from until_(lambda: f.x < 37 + D); f.way = None; yield from me.stand(8); keys.tap('heavy'); yield from grab(me, a, f); keys.say('and beats the big one with it'); yield from smash(me, a, f, r=90); yield from me.stand(4); keys.say(); b.way = lambda: (me.x + 46, 70)
        if not f.hidden: f.stunned = 0; f.way = lambda: (me.x + D, 70); f.speed = 1; yield from me.stand(12); yield from close_(me, f, D); keys.tap('heavy'); yield from grab(me, a, f); yield from smash(me, a, f, r=90)
        yield from me.stand(8)
        for o in c.foes: o.stunned = min(o.stunned, 6); o.held_ = False; o.speed = 2.4; o.way = lambda o=o: (240, o.y)
        yield from me.go(34 - me.x, speed=2.2); me.dir = 'right'; yield from until_(lambda: all(o.hidden or o.x > 192 for o in c.foes)); yield from me.stand(8)
    return film(c, go())
SCENES = dict(heavy=heavy, big=big); LEVELS = {'big': (2,)}
