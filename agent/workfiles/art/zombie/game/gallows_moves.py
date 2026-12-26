# gallows_moves.py: him at the gallows (gallowsmix.py, page 3: Room on the Rope with What Hangs There), for game.py: a sheet by the body's level. post, ropes and who hangs there are no px here: post_moves.py has
# the post by its angles, hanged.py is the rule for all that hangs. grip: his fists, laid over the post
# idle, walk, run, halt end in 1 2 3: the gallows' level, each is carried its own way; every other move is one for all three. light: a noose; again: the next one, fast, 22 on: the one after it may cut in; a miss
# holds the frame before 'haul' for 4 more; drag: light on a big one that hangs by its arm; sway_in, sway (there 0 to 12, back 13 to 25), sway_out from there, sway_outb from back: light held; heavy: a tap, and the
# first beat of the hold; then plant, down, stand while it runs, pull1 2 3 hand over hand, bow: down again for the next run, back. dash, land: the lurch, the post falls with him and helps him up; hurt, tired
# num: the sword at rest (blade.py), then a line for each level of the gallows: post <level> <ang> <yaw> <hold> <x> <y> <z> <reel> <sag> <way>: how upright, where its arm points (0 right, 90 toward us), how far up
# the post x y z lies (px from his feet: y on the ground, in depths of hanged.D, z up), how much of its rope is out, how much it gives under who hangs there (3 degrees each), way: 1 over him, -1 under him, 0 by depth
from game import *
import him_moves as H, gallows as G, gallowsround as R, gallowsmix as M, himself, zombie
from him_moves import P, Key, numbers
D = G.D; LV = G.LV; AHEAD = dict(right=0, down=90, up=270); YAW = dict(right=0, down=128, up=308); ASIDE = dict(down=10, up=7)      # from the front and behind the post is held at the side of his iron hand, its arm points past that shoulder; nearer it hid his face
BLOWS = ('light', 'again', 'drag', 'sway_in', 'sway', 'sway_out', 'sway_outb', 'heavy', 'plant', 'down', 'stand', 'pull1', 'pull2', 'pull3', 'bow', 'back', 'dash', 'land', 'hurt', 'tired')
NAMES = (*(f'{n}{i}' for n in ('idle', 'walk', 'run', 'halt') for i in (1, 2, 3)), *BLOWS)
HIT = dict(light=((12, 'noose'), (18, 'haul')), again=((9, 'noose'), (14, 'haul'), (22, 'next')), drag=((8, 'pull'),), plant=((9, 'stands'),), down=((5, 'falls'),), back=((4, 'out'),))
class Who:                                           # the picked moves speak to who hangs there: here nobody listens
    reel = 1.0; wild = 0; N = {}; O = {}; L = 2
    def push(s, *a, **k): pass
    def mid(s): return [0, 0, 9]
class Post:
    def __init__(s, me): s.me = me; q = LV[me.level]; s.ang, s.hold = q['ang'], q['hold']; s.yaw = float(YAW[me.dir]); s.who = Who(); s.count = s.rate = 0; s.sense = 1; s.at_ = 1.0; s.round = 0.0; s.set = False; s.sag = 1.0; s.z = 0
    def held(s):                                     # the place on the post his near hand holds, px from his feet, y in depths
        m, a, y = s.me, math.radians(s.ang), math.radians(s.yaw); f = m.side_; h = m.hand(0)
        if f == 'right': return [math.cos(y) * h[0], .5 + math.sin(y) * h[0], -h[1]]
        if s.set: d = 1 if f == 'down' else -1; r = math.cos(a) * s.hold; return [-d * ASIDE[f] + math.cos(y) * r, .5 + d * M.FOOT + math.sin(y) * r, math.sin(a) * s.hold - M.SUNK]
        d = 1 if m.dir == 'down' else -1; one = [h[0], .5 + 5 * d, -h[1] + 5 * d * D]; two = [5.5 * math.cos(y), .5 + 5.5 * math.sin(y), 10.0]; return [lerp(u, v, s.round) for u, v in zip(one, two)]
class Hangman(H.Him):
    """level: the gallows' (the picked moves ask it), body: his own; mute: only the numbers are wanted"""
    body = 1; mute = False; fall = False
    def __init__(s, c, x, y, level, f): super().__init__(c, x, y, s.body, f); s.level = s.gal; s.rest = s.p = copy.copy(G.CARRY[s.gal]); s.ga = Post(s); s.lines = []
    def live(s):
        p = super().live(); p.t = p.t if s.calm or s.still is not None else p.t // 3 * 3
        if s.side_ == 'right' or not p.near or s.ga.round > .5 or s.fall: return p
        d = 1 if s.dir == 'down' else -1; g = s.ga; a, y = math.radians(g.ang), math.radians(g.yaw); ux, uy = math.cos(a) * math.cos(y), math.cos(a) * math.sin(y) * D - math.sin(a)
        if g.set: r = g.hold; p.near = (-d * ASIDE[s.side_] + ux * r, (.5 + d * M.FOOT) * D + M.SUNK + uy * r)
        else: p.near = (-d * (ASIDE[s.side_] + .1 * (abs(p.near[0]) - 7)), p.near[1])
        p.far = (p.near[0] - ux * 4.5, p.near[1] - uy * 4.5); return p
    def hand(s, which=0): p = s.live(); h = p.far if which else p.near; return zombie.arm(s.side_, h, which, p)[1] if h else (0, -9)
    def draw(s, sc):
        s.flash = 0
        if s.mute: return
        l, s.level = s.level, s.body; s.fall and H.wake(s, sc); super().draw(sc); p = s.live()
        if s.side_ == 'right' or s.dir == 'down' and s.ga.round < .5:
            g = {}
            for h, w in ((p.near, 0), (p.far, 1)):
                if h: x, y = s.hand(w); g.update({(x * s.f + a, y + b): 'ep'[(a + b) > 0] for a in (0, 1) for b in (0, 1)})
            sc.who = 'grip'; sc.put(Cell(ink(g), True), s.x, s.y, lift=s.lift, shadow=False, z=1.6); sc.who = s
        s.level = l
def part(r, me): return 'grip' if r.who == 'grip' else H.part(r, me)
def num(me, R_, off):
    l, me.level = me.level, me.body; sword = numbers(me, R_, off); me.level = l; g = me.ga; x, y, z = g.held(); way = 0 if g.round > .02 or me.side_ == 'right' and g.yaw % 360 else -1 if me.dir in ('right', 'up') else 1
    return [*sword, f'post {me.gal} {g.ang:.2f} {g.yaw % 360:.2f} {g.hold * g.at_:.2f} {x + off[0]:.2f} {y + off[1] / D:.2f} {z:.2f} {g.who.reel:.3f} {g.sag:.2f} {way}']
# the picked moves (gallowsround.py, gallowsroom.py, gallowsmix.py) without what hangs there
_hands = R.hands
def hands(me, *a):
    p = _hands(me, *a)
    if me.side_ != 'right': p.seen = me.dir
    return p
R.hands = hands
def to(me, pose, n, ang=None, how='out', go=0, reel=None, yaw=None, round_=None, sag=None, at_=None):
    g = me.ga; a = dict(round=round_, sag=sag, at_=at_); a = {k: (getattr(g, k), v) for k, v in a.items() if v is not None}; w = R.to(me, pose, n, ang, how, go * (1 if me.side_ == 'right' else .62), reel, yaw)
    for i in range(n): next(w, None); q = EASE[how]((i + 1) / n); [setattr(g, k, lerp(u, v, q)) for k, (u, v) in a.items()]; yield
    next(w, None)
def rest(me, n=9, how='both', go=0): y1 = YAW[me.home]; g = me.ga; g.yaw = y1 + (g.yaw - y1 + 180) % 360 - 180; yield from to(me, me.rest, n, LV[me.gal]['ang'], how, go, 1, y1, 0, 1, 1); g.set = False; me.p = me.rest; me.calm = True
def cast(me, a0, n0, go0, down, n1, go1, fly, haul, k, a1, back):       # a noose: back, whipped ahead, it flies, and he hauls
    A = LV[me.gal]['ang']; w = lambda y: None if me.side_ == 'right' else y; h = AHEAD[me.dir] + 14 * (YAW[me.dir] > 0)
    yield from to(me, P(sink=2, lean=-.22, head=(-1, 0), near=(3, -12), far=(0, -9), feet=((-4, 0), (4, 0))), n0, A + a0, 'both', go0); yield from to(me, P(sink=2.6, lean=.36, head=(1, 1), near=(9, -10), far=(6, -8), feet=((-6, 0), (5, 0))), n1, A - down, 'into', go1, yaw=w(h))
    yield from wait(fly); g = to(me, P(sink=3, lean=-.3, head=(-1, 0), near=(1, -12), far=(-2, -9), feet=((-6, 0), (5, 0))), 5, None, 'out', back, yaw=w(YAW[me.dir]))
    for i in range(haul): next(g, None); me.ga.ang = lerp(A - down, A + a1, EASE['out'](min(1, (i + 1) / k))); yield
def drag(me): A = LV[me.gal]['ang']; g = to(me, P(sink=3.4, lean=-.4, head=(-1, 0), near=(0, -11), far=(-3, -8), feet=((-7, 0), (5, 0))), 9, A + 9, 'out', -3); yield from g; yield from rest(me, 8, 'both', 3)
def sway(me, n=1):
    g = me.ga; A = LV[me.gal]['ang']; y0 = AHEAD[me.home]; m = 13; go = 4 * (1 if me.side_ == 'right' else .62); u, v = dict(right=(1, 0), down=(0, 1), up=(0, -1))[me.dir]
    for i in range(2 * n):
        a, b = (-55, 65) if i % 2 == 0 else (65, -55)
        for j in range(m):
            q = EASE['both']((j + 1) / m); g.yaw = y0 + lerp(a, b, q); s_ = math.sin(q * math.pi); g.ang = A - 10 - 12 * s_; me.x += u * go / m; me.y += v * go / m; w = math.sin(j / m * math.tau)
            if me.side_ == 'right': me.p = P(near=(6, -10), far=(4, -7), sink=1.5 + s_, lean=.1 + .16 * s_, feet=((-3 + 3 * w, 0), (3 - 2 * w, 0)))
            else: me.p = P(near=(-2 + 5 * math.cos(math.radians(g.yaw)), -6), far=(3 + 5 * math.cos(math.radians(g.yaw)), -6), sink=1.5 + s_, feet=((-3, 1.2 * w), (3, -1.2 * w))); me.p.pitch = 8 + 6 * s_; me.p.seen = me.dir
            yield
def swayed(way): return lambda me: rest(me, 9)
def heavy(me):                                       # gallowsmix.py throw, its last round calm()'s
    g = me.ga; d0 = me.home; y0 = AHEAD[d0]; me.lock = False; g.count = 2; g.rate = 0; me.calm = False; yield from to(me, P(near=(5, -11), far=(3, -8), sink=2, lean=-.14), 6, 60, 'out', yaw=y0 - 40, round_=1, sag=0)
    yield from R.turn(me, 418, 26); me.freed = True; y1 = YAW[d0]; left = (y1 - g.yaw) % 360; left += 360 * (left < 40); n = max(16, round(left / (g.rate or 8) * 1.7)); y, a, l = g.yaw, g.ang, g.who.reel
    for i in range(n): q = (i + 1) / n; g.yaw = y + left * (1 - (1 - q) ** 2); me.dir = R.spun(g.yaw) if i < n - 6 or d0 == 'right' else d0; g.ang = lerp(a, LV[me.gal]['ang'], EASE['both'](q)); g.who.reel = lerp(l, 1, q); g.round = min(1, (n - 1 - i) / 6); me.p = hands(me, 1.4 * (1 - q) + .6, -.1 * (1 - q)); yield
    me.dir = d0; me.lock = True; g.yaw = y1; g.round = 0; me.p = me.rest; me.calm = True; g.sag = 1; yield
def plant(me):
    g = me.ga; h = g.hold; p1 = math.radians(86); g.sag = 0; yield from to(me, P(near=(M.FOOT + math.cos(p1) * h, M.SUNK - 6 - math.sin(p1) * h), far=(M.FOOT, M.SUNK - 6 - math.sin(p1) * (h - 4)), sink=0, lean=-.06, head=(0, -1), feet=((-4, 0), (4, 0))), 7, 86, 'both', reel=1)
    g.set = True
    for i in range(3): M.grip(me, 86, 6 * (1 - ((i + 1) / 3) ** 2), sink=1.3 * (i + 1), lean=.03 * i, head=(0, 1), feet=((-5, 0), (5, 0))); yield
    for i in range(9): M.grip(me, 86, sink=3.9 - .06 * i, lean=.06, head=(1, 2), feet=((-5, 0), (5, 0))); yield
def level_(me): return LV[me.gal]['ang'] - 14
def down(me): yield from M.lever(me, 6, level_(me), 'into', 3.2, .3)
def pull(me, e):                                     # one pull of gallowsmix.py haul
    a0, l0, s0, B = me.ga.ang, me.p.lean, me.p.sink, level_(me)
    for i in range(9):
        q = EASE['out'](max(0, i - 2) / 6); k = min(1, (i + 1) / 3)
        M.grip(me, lerp(a0, B, EASE['both'](k)) + (12 + 4 * e) * q, sink=lerp(s0, 3.4, k) - .4 * q, lean=lerp(l0, .28, EASE['both'](k)) - .56 * q, head=(1 if i < 3 else -1, 1), feet=((-7, 0), (5, 0))); yield
def bow(me): yield from M.lever(me, 6, level_(me), 'both', 3.2, .3)
def back(me): yield from M.lever(me, 5, LV[me.gal]['ang'] + 4, 'both', 3, -.2); me.ga.set = False; yield from rest(me, 12)
def lurch(me):                                       # new: it falls with him, his hand at its foot, and he climbs up along it
    g = me.ga; A = LV[me.gal]['ang']; low = max(20, R.down_ang(me.gal) + 1); me.fall = True; me.named = ['back', 'one', 'two', 'one', 'lies', 'lies', 'up', 'up2']; w = himself.lurch(me, 40, lambda: None); y1 = AHEAD[me.dir] + (22 if YAW[me.dir] else 0)
    steps = ((5, 'both', A + 8, 1, g.yaw), (13, 'into', low, .3, y1), (10, 'line', low, .3, y1), (10, 'both', 62, .8, y1), (99, 'both', A, 1, YAW[me.dir])); left = 48 - 38; a, b, y = g.ang, 1.0, g.yaw
    for n, how, ang, at_, yaw in steps:
        n = min(n, left) if n == 99 else n
        for i in range(n):
            if next(w, 7) == 7: return
            q = EASE[how]((i + 1) / n); g.ang, g.at_, g.yaw = lerp(a, ang, q), lerp(b, at_, q), lerp(y, yaw, q); yield
        a, b, y = ang, at_, yaw
    yield from w
def hurt(me):
    me.struck(-1 if me.dir != 'down' else 1); A = me.ga.ang
    for i, _ in enumerate(me.stand(12)): me.ga.ang = A + (7, 9, 6, 2, -2, -3, -2, -1, 0, 0, 0, 0)[min(i, 11)]; yield
def halt(me):
    c = G.CARRY[me.gal]; h = dict(near=c.near, far=c.far); me.p = P(sink=1, lean=.55, head=(1, 1), tilt=14, feet=((-6, 0), (6, 0)), **h); me.calm = False
    yield from to(me, P(sink=3, lean=.5, head=(1, 2), tilt=18, feet=((-2, 0), (6, 0)), **h), 3, None, 'out', 5); yield from to(me, P(sink=2, lean=-.08, head=(-1, 0), tilt=-4, feet=((-2, 0), (3, 0)), **h), 5, None, 'both', 1); yield from rest(me, 5)
def after_(*first):                                  # a move that goes on from another one's last frame
    def put(me):
        for g in first:
            for _ in g(me): pass
    return put
SCRIPT = dict(light=lambda me: _then(cast(me, 20, 8, -2, 16, 4, 5, 6, 12, 8, 6, -5), rest(me, 6)), again=lambda me: _then(cast(me, 18, 6, -1, 14, 3, 3, 5, 8, 6, 4, -2), rest(me, 6)), drag=drag, heavy=heavy, plant=plant, down=down, bow=bow, back=back, hurt=hurt,
    sway_in=lambda me: to(me, hands(me), 6, LV[me.gal]['ang'] - 10, 'both', yaw=AHEAD[me.home] - 55, round_=1, sag=0), sway=sway, sway_out=swayed(1), sway_outb=swayed(0), pull1=lambda me: pull(me, 0), pull2=lambda me: pull(me, 1), pull3=lambda me: pull(me, 2))
def _then(*gs):
    for g in gs: yield from g
one = lambda me: pull(me, 0); two = lambda me: pull(me, 1); three = lambda me: pull(me, 2)
def half(me): return itertools.islice(sway(me), 13)
FIRST = dict(sway=(SCRIPT['sway_in'],), sway_out=(SCRIPT['sway_in'], half), sway_outb=(SCRIPT['sway_in'], sway), down=(plant,), pull1=(plant, down), pull2=(plant, down, one), pull3=(plant, down, one, two), bow=(plant, down, one, two), back=(plant, down, one, two, three), stand=(plant, down))
def who(body, gal, mute=False): return type('Hangman', (Hangman,), dict(body=body, gal=gal, mute=mute))
def begun(cls, name, ahead_=0):                      # the actor as this move finds him
    def m(c, x, y, l, f):
        me = cls(c, x, y, l, f); me.home = f; log = c.t
        after_(*FIRST.get(name, ()))(me); me.x, me.y = x, y; me.lift = 0; me.t0 = ahead_; return me
    return m
def filmed(name, f, body, gal, mute=False):
    cls = who(body, gal, mute); how = dict(part=part, marks=H.marks, num=num); c_ = G.CARRY[gal]
    def hold(me): q = copy.copy(me.p); h = P(near=c_.near, far=c_.far); h = h if me.side_ == 'right' else H.faced(h, 1 if me.dir == 'down' else -1); q.near, q.far = h.near, h.far; me.p = q
    make = begun(cls, name)
    if name in ('walk', 'run'): return (H.limp if name == 'walk' else H.falls)(f, body, make, hold, **how)
    if name in ('idle', 'stand', 'tired'):
        def g(me):
            me.ga.sag = name != 'stand'; me.still = None if name == 'idle' else 12 if name == 'tired' else H.SWAY
            for i in range(73):
                if name == 'tired': k = .5 - .5 * math.cos(i / 12 * math.tau); me.calm = False; me.p = P(sink=3 - k, lean=.34 - .1 * k, head=(1, 2 - .8 * k), tilt=16 - 3 * k, near=(8, -9 - k), far=(6, -5 - k), feet=((-3, 0), (3, 0)), sword=(0, 0, -4 + 3 * k)); me.ga.ang = 80 - 2 * k
                yield
        fr = film(make, g, body, f, **how)
        if name == 'tired': fr = fr[:12]; [setattr(k, 'ticks', 6) for k in fr]; return fr
        n = 16 if name == 'idle' else 8; out = [fr[int(i * 72 / n)] for i in range(n)]; [setattr(k, 'ticks', 144 // n) for k in out]; return out
    script = halt if name == 'halt' else lurch if name in ('dash', 'land') else SCRIPT[name]; n = 1
    if name not in ('sway_in', 'sway', 'plant', 'down', 'pull1', 'pull2', 'pull3', 'bow'): n = film(make, script, body, f, count=True); make = begun(cls, name, 1 - n)
    fr = film(make, script, body, f, **how)
    if name in ('dash', 'land'): fr[H.DROP - 1].hit = 'lands'; fr = fr[:H.DROP] if name == 'dash' else fr[H.DROP:]
    return fr
def moves(name, f, level):
    if name[-1] in '123' and name[:-1] in ('idle', 'walk', 'run', 'halt'): return filmed(name[:-1], f, level, int(name[-1]))
    fr = filmed(name, f, level, 2); a, b = (filmed(name, f, level, g, True) for g in (1, 3)); assert len(fr) == len(a) == len(b), (name, f, len(fr), len(a), len(b))
    for k, p, q in zip(fr, a, b): k.num = (k.num[0], p.num[1], k.num[1], q.num[1])
    for i, w in HIT.get(name, ()): fr[i].hit = w
    if name == 'heavy': i = next(i for i, k in enumerate(fr) if i > 6 and float(k.num[2].split()[2]) and i >= 6 + 0 and _let(fr, i)); fr[i].hit = 'let'
    return fr
def _let(fr, i):                                     # he lets go once the round is through: 418 degrees from where it began
    go = 0; y = [float(k.num[2].split()[3]) for k in fr]
    for a, b in zip(y[5:], y[6:i + 1]): go += (b - a) % 360
    return go >= 417
