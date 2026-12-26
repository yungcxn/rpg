# black_play.py: what he does with it. every way is written from his feet and his facing; nothing reads a foe's place
from black_look import *
from black_lie import *
from dusk import Dusk
from exhale_play import walks, enter
R_ = math.radians
WIND = {1: Key(dict(hip=(-3, 1), chest=(-5, -3), head=(-7, -9), wing=.6, tail=.6, mane=.5, fn=(2, 5)), 8, -4, 'both'), 2: Key(dict(hip=(-3, 3), chest=(-5, 3), head=(-6, 9), wing=.5, tail=-.7, mane=.5, fn=(2, 5)), 7, -3, 'both'), 3: Key(dict(hip=(-5, 2), chest=(-8, -4), head=(-12, -7), wing=.8, tail=.7, mane=.7, fn=(1, 4)), 9, -5, 'both')}
def wash(me, L, k): return Wash(me, L, *((-84, 80, 3, 52, 6, 3), (80, -84, 18, 70, 6, 3), (None, 0, 11, 89, 4, 4))[k - 1])
LEFT = {1: ((40, -20, 1), (64, -3, 3), (43, 18, 5)), 2: ((60, 24, 1), (90, 0, 3), (62, -26, 5)), 3: ((40, 1, 1), (71, 2, 2), (102, 1, 3))}      # where a breath leaves fire: x y from his feet, the frame
def lays(me, L, k, W, spots=None):
    c = me.c
    for x, y, n in spots or LEFT[k]: c.go(lies(c, me.x + me.f * x, me.y + y, L, me.f, n + 2, W))
def lies(c, x, y, L, fw, n, W):                     # it lies where it was breathed; where it burns already, or a foe wears it, it does not lie twice
    yield from wait(n)
    if all(math.hypot(w.x - x, (w.y - y) * 1.6) > 23 if not hasattr(w, 'e') else math.hypot(w.e.x - x, (w.e.y - y) * 1.4) > 13 for w in W if w.on): W.append(Lie(c, x, y, (11, 12, 14)[L - 1], L, fw))
def shape_breath(L):
    """one, two, three over the empty grass, and what lies"""
    c = Ground(); me = Black_(c, 46, 74, L, 'c'); W = []
    def g():
        yield from me.stand(6)
        for k in (1, 2, 3):
            yield from me.play(WIND[k]); wash(me, L, k); lays(me, L, k, W)
            yield from me.play(*BLOW[k]); yield from me.settle(8); yield from wait(8); [w.end() for w in W]; W.clear(); yield from wait(20)
    return done(c, g, 150)
BLOW = {1: (Key(dict(hip=(1, 1), chest=(4, 1), head=(9, -4), grin=1, wing=-.3, tail=0), 2, 4, 'line'), Key(dict(hip=(2, 1), chest=(6, 5), head=(11, 5), grin=1, wing=-.5, tail=-.4, mane=.7), 2, 3, 'line'), Key(dict(hip=(2, 2), chest=(5, 7), head=(7, 13), grin=1, wing=-.4, tail=-.6, mane=.8), 2, 1, 'out'), Key(dict(hip=(2, 2), chest=(4, 7), head=(6, 13), grin=1, wing=-.2, tail=-.4, mane=.5), 5, 0, 'both')),
        2: (Key(dict(hip=(1, 2), chest=(5, 5), head=(9, 9), grin=1, wing=-.4, tail=.1), 2, 4, 'line'), Key(dict(hip=(2, 1), chest=(6, 2), head=(12, 2), grin=1, wing=-.6, tail=.5, mane=.8), 2, 3, 'line'), Key(dict(hip=(2, 0), chest=(5, -2), head=(8, -6), grin=1, wing=-.5, tail=.8, mane=.9), 2, 1, 'out'), Key(dict(hip=(2, 0), chest=(4, -2), head=(7, -6), grin=1, wing=-.2, tail=.6, mane=.5), 5, 0, 'both')),
        3: (Key(dict(hip=(3, 0), chest=(8, 5), head=(12, 9), grin=1, wing=-.7, tail=-.4, mane=.9), 2, 9, 'line'), Key(dict(hip=(2, 1), chest=(6, 5), head=(10, 9), grin=1, wing=-.8, tail=-.2, mane=1), 7, -2, 'out'))}
PUSH = {1: (.6, 1.1), 2: (.7, -1.1), 3: (2.2, 0)}
def wears(c, e, L, W, way=1):
    for w in W:
        if getattr(w, 'e', None) is e and w.on: c.go(flares(w)); return
    u = Worn(c, e, L, 1., way); W.append(u); c.go(catches(u))
def catches(u):
    for i in range(10): u.grow = 1.1 * EASE['out']((i + 1) / 10); yield
def flares(u):
    for i in range(8): u.grow = 1.1 + .4 * math.sin(math.pi * (i + 1) / 8); yield
def strikes(me, w, W, F, push):                     # whoever stands where the lip comes, on the frame it comes
    c = me.c; got = set(); L = me.level
    while c.t - w.t0 < w.n + w.held:
        p = w.at_(c.t - w.t0 + 1)
        for e in F:
            q = None if e in got or e.hidden else w.reach(e.x, e.y)
            if q is not None and q <= p + .05: got.add(e); e.hit(push[0] * me.f, push[1], 0, 16, scrap=False); wears(c, e, L, W, me.f)
        yield
def rules(c, F, L, W):                              # who walks into what lies wears it; from 2 on who wears it gives it on by touch
    while True:
        on = {w.e for w in W if hasattr(w, 'e') and w.on and w.grow > 1 and not w.pull}
        for e in F:
            if e.hidden or any(getattr(w, 'e', None) is e and w.on for w in W): continue
            if any(isinstance(w, Lie) and w.on and w.stop is None and not w.pull and c.t - w.t0 > 14 and math.hypot(e.x - w.x, (e.y - w.y) * 2.2) < w.rx for w in W) or L > 1 and any(math.hypot(a.x - e.x, (a.y - e.y) * 1.3) < 21 for a in on): wears(c, e, L, W)
        yield
def light(me, k, W, F, quick=False):
    """one of his three breaths, 8 to 9 frames back, 4 to 6 through"""
    strip.tap('light'); L = me.level; yield from me.play(WIND[k]); w = wash(me, L, k); lays(me, L, k, W); me.c.go(strikes(me, w, W, F, PUSH[k])); me.c.jolt = 2; blown(me.c, [(me.x + me.f * (30 + 12 * i), me.y + (-24 if i % 2 else 24)) for i in range(5)], me.f * .9, 0)
    if quick: yield from me.play(*BLOW[k][:-1], Key(BLOW[k][-1].pose, 5, 0, 'both')); return
    yield from me.play(*BLOW[k]); yield from me.settle(6)
def fire(me, a, b, n):
    for i in range(n): me.fire = lerp(a, b, EASE['both']((i + 1) / n)); yield
class Cough:                                        # what comes when nothing lies out there: a few black rags out of his jaws, up and away
    def __init__(s, me): s.me = me; x, y, up = me.at('jaws'); s.x, s.y, s.gy, s.f, s.t0 = x, y - up, y, me.f, me.c.t; me.c.each.append(s.draw)
    def draw(s, sc, t):
        k = t - s.t0
        if k > 17: return
        q = Sheet()
        for i, (way, ln, v, d) in enumerate(((-24, 21, 1.3, 0), (-56, 18, .8, 1), (2, 14, 1.0, 1), (-40, 15, .5, 3))):
            u = (k - d) / 15
            if 0 <= u < 1: go = 16 * v * (1 - (1 - u) ** 2); a = math.radians(way); flame(q, s.x + s.f * math.cos(a) * go, s.y + math.sin(a) * go - 6 * u * u, way if s.f > 0 else 180 - way, ln * min(1, .5 + 3 * u) * (1 - .6 * u), (5.4 - .6 * i) * (1 - u) ** .8 + .3, .25 + .28 * u, -34 * s.f, 24, i)
        lay(sc, cut(folds(q.black(k, 'W', .34), k), 3), s.gy + 1, 2, True)
BACK = Key(dict(hip=(-4, 2), chest=(-7, -5), head=(-8, -11), wing=.8, tail=.6, mane=1, fn=(1, 5)), 7, -4, 'both')
DOWN = (Key(dict(hip=(2, 0), chest=(6, 3), head=(9, 4), grin=1, wing=-.3, tail=-.4, mane=.4), 3, 7, 'into'), Key(dict(hip=(2, 2), chest=(7, 7), head=(11, 9), grin=1, wing=-.6, tail=-.5, mane=.2), 2, 3, 'out'), Key(dict(hip=(1, 2), chest=(4, 6), head=(7, 8), grin=1, wing=-.9, tail=.2, mane=1.1), 7, -4, 'out'))
def miss(me):
    c = me.c; strip.tap('heavy'); c.go(fire(me, 1, .25, 7)); yield from me.play(BACK); yield from wait(3); yield from me.play(Key(dict(hip=(0, 1), chest=(4, 4), head=(8, 6), grin=1, wing=-.2, tail=-.3, mane=.3), 3, 4, 'into')); Cough(me); strip.say('nothing burns out there: he coughs')
    for h, g, n in ((11, 0, 3), (7, 1, 2), (12, 0, 3), (12, 0, 5)): yield from me.play(Key(dict(hip=(0, 2), chest=(3, 5), head=(6, h), grin=g, wing=-.1, tail=-.5, mane=.2), n, 0, 'both'))
    c.go(fire(me, .25, 1, 14)); yield from me.settle(8)
def blast(c, w, L, low=None, size=1., dusk=None, W=None):
    off(c, w, L, None, size); e = getattr(w, 'e', None); x, y = (e.x, e.y) if e else w.point
    if dusk: dusk.light(x, y - 12, 34, 2)
    yield from wait(2)
    if e: e.wreck(1.5, 9)
    if low and L == 3 and not isinstance(w, Low): yield from wait(6); W.append(Low(c, x, y + (0 if e else 9), L, low))      # 3: what is left burns on, low, once
def sets_off(me, W, d=None, apart=0, grow=0., low=None):
    """all that burns: 7 frames to its white point, silence, off; apart: one after the other from him outward, each bigger by grow"""
    c = me.c; L = me.level; R = sorted([w for w in W if w.on and not (isinstance(w, Lie) and w.stop is not None)], key=lambda w: math.hypot(w.point[0] - me.x, w.point[1] - me.y)); keep = []
    for w in R:                                     # two that stand on one spot are one
        if all(math.hypot(w.point[0] - q.point[0], (getattr(w, 'e', w).y - getattr(q, 'e', q).y) * 1.6) > 17 for q in keep) or hasattr(w, 'e'): keep.append(w)
    W.clear(); up = {w: (getattr(w, 'up', 0), getattr(w, 'grow', 0)) for w in R}
    for i, w in enumerate(keep): X, Y = w.point; point(c, X, Y, L, 14 + apart * i, getattr(getattr(w, 'e', None), 'y', None), 7)
    for w in R:
        if hasattr(w, 'e'): w.e.held_ = True
    for i in range(7):
        for w in R: w.pull = EASE['into']((i + 1) / 7) ** .7
        yield
    for w in R: w.on = False
    yield from wait(5)
    for i, w in enumerate(keep):
        c.go(blast(c, w, L, low, 1 + grow * i, d, W))
        if apart and i < len(keep) - 1: yield from wait(apart)
def heavy(me, W, low=None, caption=''):
    c = me.c; strip.tap('heavy'); c.go(fire(me, 1, 0, 7)); c.go(sets_off(me, W, low=low)); yield from me.play(BACK); yield from wait(2); caption and strip.say(caption); yield from me.play(DOWN[0]); c.go(fire(me, 0, 1.35, 5)); c.thud(me.x + 14, me.y, .7); yield from me.play(*DOWN[1:]); c.go(fire(me, 1.35, 1, 12)); yield from me.settle(7)
def holds(me, W, d, stages, each=17, low=None, says=('', '')):
    """held: he breathes in, all of it stands up, the day goes; let go: from him outward"""
    c = me.c; strip.press('heavy', stages); yield from me.play(Key(dict(hip=(-3, 2), chest=(-5, -3), head=(-5, -7), wing=.5, tail=.4, mane=.8, fn=(1, 5)), 7, -4, 'both')); c.go(fire(me, 1, 1.45, stages * each)); a = [(w, getattr(w, 'grow', 0)) for w in W]
    for n in range(1, stages + 1):
        c.go(d.to(.96 * n / stages, 11)); b = dict(hip=(-3 - n, 2), chest=(-5 - n, -3 - n), head=(-5 - 2 * n, -7 - 2 * n), wing=.5 + .25 * n, tail=.4 + .2 * n, mane=1)
        for i in range(each):
            u = (n - 1 + EASE['both'](min(1, (i + 1) / 11))) / stages; [setattr(w, 'up', u) if isinstance(w, Lie) else setattr(w, 'grow', g * (1 + .6 * u)) for w, g in a]
            if i % 6 == 0 and i + 6 <= each: c.go(me.play(Key({**b, 'head': (b['head'][0], b['head'][1] + (1 if i % 12 else -1)), 'mane': .8 + .3 * (i % 12 > 0)}, 6, 0, 'both')))
            if i == 9: strip.stage(n); c.jolt = 1
            yield
    strip.let('heavy'); n_ = len(W); c.go(fire(me, 1.45, 0, 6)); c.go(sets_off(me, W, d, 4, .13, low)); yield from me.play(Key(dict(hip=(-6, 3), chest=(-10, -7), head=(-11, -13), wing=1, tail=.8, mane=1.1, fn=(1, 5)), 7, -2, 'both')); yield from wait(2); strip.say(says[1]); yield from me.play(DOWN[0]); c.go(fire(me, 0, 1.5, 5)); c.thud(me.x + 14, me.y, .8); yield from me.play(*DOWN[1:]); yield from wait(max(0, 4 * n_ - 12)); c.go(d.to(0, 16)); c.go(fire(me, 1.5, 1, 12)); yield from me.settle(10)
LONG = {}                                           # a clip's length: his own fire comes round with it
def film(c, g, n=360, name=''):
    """till all of them are gone; the last frame meets the first"""
    me = c.me; me.rate = (lambda m: 128 * max(1, round(m / 128)) / m)(LONG[name, me.level]) if (name, me.level) in LONG else 1.; end = []; x0, y0 = me.x, me.y
    def whole():
        yield from g; leave(c, 4)
        for i, p in enumerate(c.pieces): p.rest = min(p.rest, getattr(p, 'lie', 0) + 2 + i * 5 % 13)
        if abs(me.x - x0) + abs(me.y - y0) > 2: yield from me.go(x0 - me.x, y0 - me.y, turn=False); yield from me.settle(6)
        me.x, me.y = x0, y0; yield from emptied(c, 26); yield from (None for _ in range(max(0, min(20, getattr(c, 'until', 0) - c.t)))); c.pieces.clear(); me.i = -1; yield; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return [mended(f) for f in c.sc.frames[:end[0] if end else n]]
def mended(f):                                      # a jolt in the dark view bares a few rows of day at the rim: the first dark row is laid over them
    day = lambda y: sum(n for n, c in f.crop((0, y, 200, y + 1)).getcolors(200) if c == (136, 196, 77))
    for R in (range(0, 8), range(111, 103, -1)):
        n = next((i for i, y in enumerate(R) if day(y) < 90), 8)
        if 0 < n < 8 and min(day(R[m]) for m in range(n)) > 130: [f.paste(f.crop((0, R[n], 200, R[n] + 1)), (0, R[m])) for m in range(n)]
    return f
LONG.update({('light', 1): 177, ('light', 2): 177, ('light', 3): 177, ('heavy', 1): 207, ('heavy', 2): 217, ('heavy', 3): 225})
def goes_out(W, n=18):                              # burnt down on them: the licks sink
    g = [(w, w.grow) for w in W if isinstance(w, Worn)]
    for i in range(n): [setattr(w, 'grow', g0 * (1 - (i + 1) / n)) for w, g0 in g]; yield
    for w, _ in g: w.on = False
def comes(c, F, n=30, late=0):                      # out of the view till late, then in from the nearer edge
    for e in F: e.hidden = True
    def g(): yield from wait(late); [setattr(e, 'hidden', False) for e in F]; yield from enter(c, *F, n=n)
    c.go(g())
def light_(L):
    """one over the empty grass, they walk into it; two, three; held: he goes and pours"""
    c = Ground(); me = Black_(c, 48, 82, L, 'c'); W = []; A = Foe(c, 94, 63, hp=99); B = Foe(c, 116, 88, big=True, hp=99); C = Foe(c, 153, 78, hp=99); X = Foe(c, 142, 109, hp=99); F = [A, B, C, X]
    def g():
        c.go(rules(c, F, L, W)); comes(c, F, 38, 5); strip.say('one: a sheet from his left to his right'); yield from me.stand(3); yield from light(me, 1, W, F); strip.say('it lies there. who walks in burns'); yield from me.stand(12)
        strip.say('two: back again, further out'); yield from light(me, 2, W, F); strip.say('three: straight, narrow, far'); yield from light(me, 3, W, F)
        strip.say('held: he walks and pours it out'); strip.press('light'); yield from me.play(WIND[3]); w = Wash(me, L, None, 0, 9, 74, 4, 60); w.pour = True; c.go(pours(me, w, W, F)); yield from me.play(BLOW[3][0]); strip.stick(0, -1); H = dict(head=(11, 9), chest=(6, 5), grin=1, wing=-.5, mane=.9); i = 0
        for _ in me.go(0, -40, hold=H, speed=.42, turn=False):
            i += 1
            if i > 36: break
            yield
        strip.stick(); strip.let('light'); w.held = c.t - w.t0 - w.n; yield from me.settle(8); strip.say('all of it burns until he sets it off'); yield from wait(3)
        strip.say('left alone it burns down'); [w.end() for w in W if isinstance(w, Lie)]; c.go(goes_out(W, 16)); yield from me.stand(4)
    return film(c, g(), name='light')
def pours(me, w, W, F):
    c = me.c; got = {}; last = None
    while c.t - w.t0 < w.n + w.held:
        k = c.t - w.t0; p = w.at_(k + 1)
        for e in F:
            q = None if e.hidden else w.reach(e.x, e.y)
            if q is not None and q <= p + .05 and c.t - got.get(e, -99) > 9: got[e] = c.t; e.hit(1.1 * me.f, .2, 0, 14, scrap=False); wears(c, e, me.level, W, me.f)
        if k > 4 and (last is None or abs(me.y - last) > 11): last = me.y; lays(me, me.level, 0, W, ((50, 0, 1), (84, 0, 2)))
        yield
def heavy_(L):
    """nothing there: he coughs. a breath, tapped: all of it at once. two breaths, held by stages: from him outward"""
    c = Ground(); me = Black_(c, 48, 78, L, 'c'); d = Dusk(c); W = []; A = Foe(c, 95, 62, hp=99); B = Foe(c, 112, 86, big=True, hp=99); X = Foe(c, 172, 50, hp=99); D = Foe(c, 100, 66, hp=99); E = Foe(c, 158, 72, hp=99); G = Foe(c, 134, 88, big=True, hp=99); F = [A, B, X, D, E, G]
    for e in (D, E, G): e.hidden = True
    def g():
        c.go(rules(c, F, L, W)); comes(c, [A, B, X], 34); yield from me.stand(1); yield from miss(me); strip.say('a breath lays it on them and on the grass'); yield from light(me, 1, W, F, True)
        strip.say('heavy: all of it to a point. no sound'); comes(c, [D, E, G], 26, 4); yield from heavy(me, W, 90, caption='and off, straight up'); strip.say('one breath, straight, along all of them'); yield from light(me, 3, W, F, True)
        strip.say('held: the fires grow, the day goes'); yield from holds(me, W, d, 1 + (L > 1) + (L > 2), (20, 15, 10)[L - 1], says=('', 'let go: from him outward, each bigger'))
    return film(c, g(), 400, 'heavy')
