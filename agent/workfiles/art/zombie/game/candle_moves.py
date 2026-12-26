# candle_moves.py: him at the standing candelabra (stander.py, candlelights.py c: Felled), for game.py: a sheet by the body's level, one for all three candelabras. the stand is no px here: lamp.py is the rule for it
# idle, walk, run, halt; light: fell, then (its last frame held while the wheel of level 3 rolls) sweep, it ends facing the other way, then tear; up: no second press, he hauls it up again; fellb, grind, tearb, upb: the
# same on a big one, who holds it half way; push: light held (push1 the first round of it, it tips; let go: idle and a push of -3); ram: heavy; draw1, draw (held on), draw2: heavy held; about: round to his other
# side, he ends facing there; dash, land: the lurch, it goes over with him and he climbs up along it; hurt, tired. grip: his fists, laid over the shaft from the front
# num: the sword at rest (blade.py), then a line for each level of the candelabra: lamp <level> <x> <y> <grab> <tilt> <az> <yaw> <free>: its foot, px from his; grab 1: the place it is drawn to, 0: there it is; free 0: it
# leans tilt degrees to az (0 right, 90 toward us), 1: it swings by itself, tilt is the push it gets on this frame; yaw: turned on its foot. its own frames count on: how far it goes lies in go, as his
from game import *
import him_moves as H, stander as S, candlelights as CL, himself, zombie
from him_moves import P, Key, numbers
AZ = dict(right=0, down=90, left=180, up=270); GAP = (0, 14, 16, 15); ASIDE = dict(down=-11, up=5); DEEP = .5; SHORT = .62      # from the front it stands beside him, on the side of his iron hand: ahead of him its wax hid him; a blow shoves it ahead first (deep 0..1)
FLAT = CL.FLAT; REST = S.REST(1); HOLD = dict(near=(9, -10), far=(9, -13)); SHOVE = dict(near=(11, -10), far=(11, -13), lean=.38)
NAMES = ('idle', 'walk', 'run', 'halt', 'fell', 'sweep', 'tear', 'up', 'fellb', 'grind', 'tearb', 'upb', 'push1', 'push', 'ram', 'draw1', 'draw', 'draw2', 'about', 'dash', 'land', 'hurt', 'tired')
HIT = dict(fell=((17, 'falls'),), fellb=((15, 'falls'),), grind=((9, 'grinds'),), ram=((16, 'falls'),), draw2=((0, 'lit'),))
class Lamp:                                          # what his hands know of it
    def __init__(s, me): s.me = me; s.deep = 0.0; s.L = me.lamp; s.tilt = s.yaw = s.push = 0.0; s.az = AZ[me.dir]; s.grab = s.free = True; s.x, s.y = s.spot()
    def spot(s, dir=None): m = s.me; d = dir or m.dir; g = GAP[s.L]; a = math.radians(AZ[d]); return m.x + g * math.cos(a) + ASIDE.get(d, 0), m.y - 2 + g * DEEP * math.sin(a) * (s.deep if d == 'down' else 1)
    def tick(s):
        if s.grab: s.x, s.y = s.spot()
    def at(s, u):                                    # a place on its shaft, px from his feet
        a, z = math.radians(0 if s.free else s.tilt), math.radians(s.az); p = S.FOOT[s.L] * (1 if a >= 0 else -1); q = p - p * math.cos(a) + u * math.sin(a); h = u * math.cos(a) + p * math.sin(a); return s.x - s.me.x + q * math.cos(z), s.y - s.me.y + q * math.sin(z) * .5 - h
class Bearer(H.Him):
    """lamp: the candelabra's level; mute: only the numbers are wanted; grips 0..1: his hands are on the shaft"""
    lamp = 2; mute = False; fall = False
    def __init__(s, c, x, y, level, f): super().__init__(c, x, y, level, f); s.rest = s.p = REST; s.grips = 1.0; s.st = Lamp(s); c.acts.append(s.st); s.st.draw = lambda sc: None
    def live(s):
        p = super().live(); p.t = p.t if s.calm or s.still is not None else p.t // 3 * 3
        if s.side_ == 'right' or not p.near or s.grips <= 0: return p
        d = 1 if s.dir == 'down' else -1; k = s.grips; (a, b), (u, v) = (s.st.at(12 - 1.5 * d), s.st.at(15 - 1.5 * d)); p.near = (lerp(p.near[0], a, k), lerp(p.near[1], b, k)); p.far = (lerp(p.far[0], u, k), lerp(p.far[1], v, k)); return p
    def draw(s, sc):
        s.flash = 0
        if s.mute: return
        s.fall and H.wake(s, sc); super().draw(sc); p = s.live()
        if s.dir == 'down' and s.grips > .5 and p.near:
            g = {}
            for h, w in ((p.near, 0), (p.far, 1)): x, y = zombie.arm('down', h, w, p)[1]; g.update({(x + a, y + b): 'ep'[(a + b) > 0] for a in (0, 1) for b in (0, 1)})
            sc.who = 'grip'; sc.put(Cell(ink(g), True), s.x, s.y, lift=s.lift, shadow=False, z=12); sc.who = s
def part(r, me): return 'grip' if r.who == 'grip' else H.part(r, me)
def num(me, R, off):
    s = me.st; push, s.push = s.push, 0.0; return [*numbers(me, R, off), f'lamp {s.L} {s.x - me.x + off[0]:.2f} {s.y - me.y + off[1]:.2f} {int(s.grab)} {push if s.free else s.tilt:.2f} {s.az % 360:.1f} {s.yaw:.2f} {int(s.free)}']
def go_(me): return 1 if me.side_ == 'right' else SHORT
def K(me, pose, n, go=0, how='out'): return Key(pose, n, go * go_(me), how)
def grip(me, to, n):
    a = me.grips
    for i in range(n): me.grips = lerp(a, to, (i + 1) / n); yield
def tip(me, to, n, how='into'):                      # stander.py tip_
    s = me.st; s.free = False; a = s.tilt
    for i in range(n): s.tilt = lerp(a, to, EASE[how]((i + 1) / n)); yield
def slide(me, to, n):                                # from the front: ahead of him, and back beside him
    s = me.st; a = s.deep
    if me.dir != 'down': return
    for i in range(n): was = s.deep; s.deep = lerp(a, to, EASE['both']((i + 1) / n)); s.y += (s.deep - was) * GAP[s.L] * DEEP * (not s.grab); yield
def side(me): return me.side_ == 'right'
def calm(me): me.p = me.rest; me.calm = True; me.tremble = 0
# the picked moves (candlelights.py, stander.py): his part and the way it leans; what it does to foes and grass is in lamp.py
push_ = P(sink=3, lean=.5, head=(1, 1), tilt=14, near=(10, -11), far=(10, -14), feet=((-8, 0), (3, 0))); let_ = P(sink=2, lean=.22, head=(1, 1), tilt=16, near=(9, -4), far=(9, -6), feet=((-5, 0), (5, 0)))
def fell(me, big=False):
    s, L = me.st, me.lamp; s.free = False; s.grab = False; s.az = AZ[me.dir]; me.c.go(tip(me, 13, 9, 'both')); me.c.go(slide(me, 1, 9)); yield from me.play(Key(push_, 9, 0, 'out')); yield; to = 47 if big else FLAT[L]; a = s.tilt; n = 6 if big else 8; me.c.go(grip(me, 0, 4))
    for i in range(n): t = EASE['into']((i + 1) / n); s.tilt = lerp(a, to, t); s.yaw = 82 * t if L < 3 and not big and side(me) else 0; me.p = push_.mix(let_, t); yield
    if not big:
        for i in range(4): s.tilt = FLAT[L] - ((5, 3, 1, 0)[i] if L < 3 else 0); yield
    yield from me.play(Key(let_, 4))
def felled(big=False):                               # as fell leaves him, for the move after it
    def put(me): s = me.st; s.deep = 1.0; s.x, s.y = s.spot(); s.free = s.grab = False; s.az = AZ[me.dir]; s.tilt = 47 if big else FLAT[me.lamp]; s.yaw = 82 if me.lamp < 3 and not big and side(me) else 0; me.p = let_; me.calm = False; me.grips = 0
    return put
def up(me, n=13):
    s = me.st; a, y0 = s.tilt, s.yaw; p = me.p; pull = P(sink=3, lean=-.45, head=(-1, 1), tilt=-10, near=(9, -9), far=(9, -11), feet=((0, 0), (7, 0))); me.c.go(grip(me, 1, 6)); me.c.go(slide(me, 0, n))
    for i in range(n): t = EASE['both']((i + 1) / n); s.tilt = lerp(a, 0, t); s.yaw = lerp(y0, 0, t); me.p = p.mix(pull, min(1, t * 2.5)); yield
    s.yaw = 0; s.grab = True; yield from me.play(Key(me.rest, 6, 0, 'both')); s.free = True; calm(me)
def sweep(me):                                       # low round over the grass, he is the post it turns on: from the side through the front, else past his iron hand
    s, L = me.st, me.lamp; d0 = me.dir; f0 = me.f; g = P(sink=4, lean=.3, head=(1, 2), tilt=14, near=(9, -4), far=(9, -6), feet=((-5, 0), (5, 0))); yield from me.play(Key(g, 5, 0, 'out')); haul = P(sink=4, lean=-.4, head=(-1, 1), tilt=-8, near=(9, -5), far=(9, -7), feet=((-2, 0), (7, 0))); a0 = AZ[d0]
    for i in range(4): s.az = a0 + (i % 2) * 2; me.p = g.mix(haul, (i + 1) / 4); me.tremble = i % 2; yield
    me.tremble = 0; n = 15; mx, my = me.x, me.y; me.lock = False; bx, by = s.x - me.x, s.y - me.y; m1 = dict(right='left', down='up', up='down')[d0]; end = ASIDE.get(m1, 0)
    for i in range(n):
        t = (i + 1) / n; q = EASE['both'](t ** 1.25); s.az = a0 + 180 * q * f0; z = math.radians(s.az); d = s.az % 360; h = 22 * q
        if d0 in ('right', 'left'): me.x = mx + h * f0; s.x = me.x + math.cos(z) * GAP[L]; s.y = me.y - 2 + math.sin(z) * GAP[L] * .5; me.dir = 'right' if d < 48 else 'down' if d < 132 else 'left'
        else: me.y = my + h * SHORT * (1 if d0 == 'down' else -1); s.x = me.x + math.cos(z) * GAP[L] + lerp(ASIDE[d0], end, q); s.y = me.y - 2 + math.sin(z) * GAP[L] * .5; s.yaw = s.az - a0; me.dir = 'down' if 45 <= d < 135 else 'left' if d < 225 and d >= 135 else 'up' if 225 <= d < 315 else 'right'
        me.p = haul if side(me) else P(sink=3, near=(-3, -4), far=(3, -4)) if me.dir == 'down' else P(sink=3, near=(5, -5), far=(-4, -5)); yield
    me.dir = m1; me.lock = True; s.y = me.y - 2 + (0 if side(me) else math.sin(math.radians(AZ[m1])) * GAP[L] * .5); s.az = AZ[m1]; s.yaw = 82 if L < 3 and side(me) else 0; yield from me.play(Key(P(sink=4, lean=.2, head=(1, 2), tilt=12, near=(9, -4), far=(9, -6), feet=((-4, 0), (5, 0))), 4))
def swept(big=False):                                # as sweep leaves him
    def put(me): felled(big)(me); me.p = me.p if big else P(sink=4, lean=.2, head=(1, 2), tilt=12, near=(9, -4), far=(9, -6), feet=((-4, 0), (5, 0)))
    return put
def tear(me):
    s = me.st; low = P(sink=4, lean=.4, head=(1, 2), tilt=18, near=(10, -3), far=(10, -5), feet=((-4, 0), (6, 0))); pull = P(sink=2, lean=-.6, head=(-2, 0), tilt=-20, near=(8, -12), far=(8, -14), feet=((1, 0), (8, 0))); yield from me.play(Key(low, 7, 0, 'out')); me.tremble = 1; yield; yield; me.tremble = 0; a, y0 = s.tilt, s.yaw; n = 7; me.c.go(grip(me, 1, 5))
    for i in range(n): t = EASE['into']((i + 1) / n); s.tilt = lerp(a, -14, t); s.yaw = lerp(y0, 0, t); me.p = low.mix(pull, t); yield
    s.yaw = 0; s.push = 2; s.free = True; me.c.go(slide(me, 0, 6)); yield from me.play(Key(pull, 6)); s.grab = True; yield from me.play(Key(me.rest, 9, 0, 'both')); calm(me)
def grind(me):                                       # light 2 on a big one: his weight on the foot end
    s = me.st; p = P(sink=3, lean=.62, head=(2, 2), tilt=20, near=(11, -10), far=(11, -12), feet=((-8, 0), (3, 0))); me.c.go(grip(me, 1, 5)); yield from me.play(K(me, P(sink=1, lean=-.1, near=(8, -9), far=(8, -11), feet=((-5, 0), (3, 0))), 6, -1), K(me, p, 4, 3, 'into')); t0 = s.tilt
    for i in range(22): s.tilt = t0 + 9 * EASE['both'](i / 21) + (i % 4 < 2); me.tremble = i % 2; yield
    me.tremble = 0
def ground_(me): felled(True)(me); me.st.tilt = 56; me.grips = 1; me.p = P(sink=3, lean=.62, head=(2, 2), tilt=20, near=(11, -10), far=(11, -12), feet=((-8, 0), (3, 0)))      # as grind leaves him
def ram(me):
    back = P(sink=1, lean=-.35, head=(-1, 0), tilt=-12, near=(7, -11), far=(7, -14), feet=((-5, 0), (3, 0))); down = P(sink=4, lean=.7, head=(2, 2), tilt=22, near=(11, -4), far=(11, -7), feet=((-7, 0), (6, 0))); go = me.c.go; s = me.st
    go(tip(me, -24, 10, 'out')); go(slide(me, 1, 12)); yield from me.play(K(me, back, 10, -4)); yield; yield; go(tip(me, 84, 5, 'into')); go(grip(me, 0, 4)); yield from me.play(K(me, down, 5, 9, 'into')); yield from me.play(Key(down, 9)); go(tip(me, 0, 13, 'both')); go(slide(me, 0, 13)); go(grip(me, 1, 6)); yield from me.play(K(me, P(sink=2, lean=-.2, near=(8, -11), far=(8, -14), feet=((-5, 0), (3, 0))), 9, -5, 'both'), Key(me.rest, 6, 0, 'both')); s.free = True; calm(me)
BENT = P(sink=3, lean=.18, near=(10, -6), far=(10, -9), feet=((-5, 0), (4, 0)))
def draw1(me): yield; yield from me.play(Key(BENT, 9, 0, 'both'))
def draw2(me): me.p = BENT; me.st.push = 5; yield from me.play(Key(me.rest, 8, 0, 'both')); calm(me)
def about(me, n=10):                                 # behind his back; from the front and behind round by the side of his iron hand
    s, d0, f0 = me.st, me.dir, me.f; x0, y0 = s.x, s.y; me.lock = False; d1 = dict(right='left', left='right', down='up', up='down')[d0]; s.grab = s.free = False; me.dir = d1 if side(me) else d0
    for i in range(n):
        q = EASE['both']((i + 1) / n); w = math.sin(q * math.pi); X, Y = s.spot(d1); s.x, s.y = lerp(x0, X, q), lerp(y0, Y, q)
        if side(me): s.y = me.y - 2 - 5 * w
        else: s.x += 13 * w * (-1 if d0 == 'down' else 1); me.dir = d1 if q > .5 else d0
        s.tilt = -9 * w; s.az = AZ[d1] if q > .5 else AZ[d0]; me.p = P(sink=2, lean=-.2 + .35 * q, near=(-7 + 16 * q, -9), far=(-6 + 15 * q, -11), feet=((-3, 0), (4, 0))); yield
    me.dir = d1; me.lock = True; s.tilt = 0; s.grab = s.free = True; calm(me)
def lurch(me):                                       # new: it goes over ahead of him, its flames first, and he climbs up along it
    s = me.st; me.fall = True; me.named = ['back', 'one', 'two', 'one', 'lies', 'lies', 'up', 'up2']; w = himself.lurch(me, 40, lambda: None); s.free = False; a = 0.0; me.grips = 1; me.c.go(grip(me, 0, 6))
    for n, how, to in ((7, 'both', -10), (13, 'line', 30), (4, 'into', 62), (3, 'out', 56), (4, 'both', 60), (12, 'both', 0)):
        n == 12 and me.c.go(grip(me, 1, 6))
        for i in range(n):
            if next(w, 7) == 7: s.free = True; return
            s.tilt = lerp(a, to, EASE[how]((i + 1) / n)); yield
        a = to
    s.free = True; yield from w
def hurt(me): me.struck(-1 if me.dir != 'down' else 1); me.st.push = -4; yield from me.stand(12)
def halt(me): me.p = P(sink=1, lean=.55, head=(1, 1), tilt=14, near=(10, -10), far=(10, -13), feet=((-6, 0), (6, 0))); me.calm = False; me.st.push = 5; yield from me.play(K(me, P(sink=3, lean=.5, head=(1, 2), tilt=18, near=(11, -9), far=(11, -12), feet=((-2, 0), (6, 0))), 3, 5), K(me, P(sink=2, lean=-.08, head=(-1, 0), tilt=-4, near=(8, -10), far=(8, -13), feet=((-2, 0), (3, 0))), 5, 1, 'both'), Key(me.rest, 5, 0, 'both')); calm(me)
SCRIPT = dict(fell=fell, fellb=lambda me: fell(me, True), sweep=sweep, tear=tear, tearb=tear, up=up, upb=up, grind=grind, ram=ram, draw1=draw1, draw2=draw2, about=about, dash=lurch, land=lurch, hurt=hurt, halt=halt)
FIRST = dict(sweep=felled(), up=felled(), tear=swept(), grind=felled(True), tearb=ground_, upb=ground_)
RESTS = ('tear', 'up', 'tearb', 'upb', 'ram', 'draw2', 'about', 'dash', 'land', 'hurt', 'halt')      # end on the first frame of idle, the thorn's sway too
def filmed(name, f, body, lamp, mute=False):
    cls = type('Bearer', (Bearer,), dict(lamp=lamp, mute=mute)); how = dict(part=part, marks=H.marks, num=num)
    def make(c, x, y, l, f, t0=0):
        me = cls(c, x, y, l, f); me.t0 = t0; g = FIRST.get(name); g and g(me); return me
    if name in ('walk', 'run', 'push', 'push1'):
        def hold(me):
            q = copy.copy(me.p); h = SHOVE if name[:4] == 'push' else HOLD; q.near, q.far = h['near'], h['far']; me.p = q
            if name[:4] == 'push':
                me.st.free = False; me.st.tilt = 26.0
                if side(me): q.lean = .38
                else: q.pitch += 14
        fr = (H.falls if name == 'run' else H.limp)(f, body, make, hold, **how)
        if name == 'push1':
            for i, k in enumerate(fr[:8]): l = k.num[-1].split(); l[5] = f"{26 * EASE['both']((i + 1) / 8):.2f}"; k.num = (*k.num[:-1], ' '.join(l))
        return fr
    if name in ('idle', 'draw', 'tired'):
        def g(me):
            me.still = 12 if name == 'tired' else None if name == 'idle' else H.SWAY
            for i in range(73):
                if name == 'tired': k = .5 - .5 * math.cos(i / 12 * math.tau); me.calm = False; me.p = P(sink=3 - k, lean=.34 - .1 * k, head=(1, 2 - .8 * k), tilt=16 - 3 * k, near=(9, -9 - k), far=(9, -12 - k), feet=((-3, 0), (3, 0)), sword=(0, 0, -4 + 3 * k))
                if name == 'draw': me.calm = False; me.p = BENT
                yield
        fr = film(make, g, body, f, **how)
        if name == 'tired': fr = fr[:12]; [setattr(k, 'ticks', 6) for k in fr]; return fr
        n = 16 if name == 'idle' else 8; out = [fr[int(i * 72 / n)] for i in range(n)]; [setattr(k, 'ticks', 144 // n) for k in out]; return out
    script = SCRIPT[name]
    if name in RESTS: n = film(make, script, body, f, count=True); mk = lambda c, x, y, l, f: make(c, x, y, l, f, 1 - n)
    else: mk = make
    fr = film(mk, script, body, f, **how)
    if name in ('dash', 'land'): fr[H.DROP - 1].hit = 'lands'; fr = fr[:H.DROP] if name == 'dash' else fr[H.DROP:]
    return fr
def moves(name, f, level):
    fr = filmed(name, f, level, 2); a, b = (filmed(name, f, level, l, True) for l in (1, 3)); assert len(fr) == len(a) == len(b), (name, f, len(fr), len(a), len(b))
    for k, p, q in zip(fr, a, b): k.num = (k.num[0], p.num[1], k.num[1], q.num[1])
    for i, w in HIT.get(name, ()): fr[i].hit = w
    return fr
