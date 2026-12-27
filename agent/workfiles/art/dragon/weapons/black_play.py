# black_play.py: what he does with it. every way is written from his feet and his facing; nothing reads a foe's place
from black_look import *
from black_lie import *
from black_wall import Wall
from dusk import Dusk
from exhale_play import walks, enter
R_ = math.radians
WIND = {1: Key(dict(hip=(-3, 1), chest=(-5, -3), head=(-7, -9), wing=.6, tail=.6, mane=.5, fn=(2, 5)), 8, -4, 'both'), 2: Key(dict(hip=(-3, 3), chest=(-5, 3), head=(-6, 9), wing=.5, tail=-.7, mane=.5, fn=(2, 5)), 7, -3, 'both'), 3: Key(dict(hip=(-5, 2), chest=(-8, -4), head=(-12, -7), wing=.8, tail=.7, mane=.7, fn=(1, 4)), 9, -5, 'both')}
def wash(me, L, k): return Wash(me, L, *((-84, 80, 3, 52, 6, 3), (80, -84, 18, 70, 6, 3), (None, 0, 11, 89, 4, 4))[k - 1])
LEFT = {1: ((42, -19, 1), (66, -1, 3), (42, 19, 5)), 2: ((66, 26, 1), (95, 0, 3), (68, -28, 5)), 3: ((44, 1, 1), (100, 1, 3))}      # where a breath leaves fire: x y from his feet, the frame
def lays(me, L, k, W, spots=None):
    c = me.c
    for x, y, n in spots or LEFT[k][:1 if L > 2 and k == 3 else 3]: c.go(lies(c, me.x + me.f * x, me.y + y, L, me.f, n + 2, W))
def lies(c, x, y, L, fw, n, W):                     # it lies where it was breathed; where it burns already, or a foe wears it, it does not lie twice
    yield from wait(n)
    if all(math.hypot(w.x - x, (w.y - y) * 1.5) > 29 if not hasattr(w, 'e') else math.hypot(w.e.x - x, (w.e.y - y) * 1.4) > 20 for w in W if w.on): W.append(Lie(c, x, y, (9, 10, 11)[L - 1], L, fw))
def shape_breath(L):
    """one, two, three over the empty grass, and what lies"""
    c = Ground(); me = Black_(c, 46, 74, L, 'cd'); W = []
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
    for w in W:                                     # what lay at his feet he takes with him
        if isinstance(w, Lie) and w.stop is None and math.hypot(w.x - e.x, (w.y - e.y) * 1.4) < 17: w.stop = c.t - 6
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
def stands(me, W, w):                               # 3: where the third breath ends it stands up across its way
    for e in W: isinstance(e, Lie) and setattr(e, 'sink', me.c.t)      # what one and two laid burns low by now
    yield from wait(w.n + 1); q = Wall(me.c, w.x + w.f * (w.r1 + 1), w.y + 2, me.level, w.f); W.append(q); me.c.jolt = 2; blown(me.c, [(q.x + w.f * 12, q.y + 9 * i) for i in range(-3, 4)], w.f * 1.2, 0); q.got = {}; [e.end() for e in W if isinstance(e, Lie) and abs(e.x - q.x) < 36 and abs(e.y - q.y) < 16]      # what lay in its way goes up in it
def rules(c, F, L, W):                              # who walks into what lies wears it; from 2 on who wears it gives it on by touch; the wall throws back who runs into it
    while True:
        for w in W:
            for e in F if isinstance(w, Wall) and w.solid() else ():
                if not e.hidden and w.near(e.x, e.y) and c.t - w.got.get(e, -99) > 24: w.got[e] = c.t; way = 1 if e.x > w.at_((e.y - w.y) / w.deep)[0] else -1; e.hit(2.7 * way, 0, 0, 22, scrap=False); wears(c, e, L, W, way)
        on = {w.e for w in W if hasattr(w, 'e') and w.on and w.grow > 1 and not w.pull}
        for e in F:
            if e.hidden or any(getattr(w, 'e', None) is e and w.on for w in W): continue
            if any(isinstance(w, Lie) and w.on and w.stop is None and not w.pull and c.t - w.t0 > 3 and math.hypot(e.x - w.x, (e.y - w.y) * 1.7) < w.rx + 6 for w in W) or L > 1 and any(math.hypot(a.x - e.x, (a.y - e.y) * 1.3) < 21 for a in on): wears(c, e, L, W)
        yield
def light(me, k, W, F, quick=False):
    """one of his three breaths, 8 to 9 frames back, 4 to 6 through"""
    strip.tap('light'); L = me.level; yield from me.play(WIND[k]); w = wash(me, L, k); lays(me, L, k, W); me.c.go(strikes(me, w, W, F, PUSH[k])); L > 2 and k == 3 and me.c.go(stands(me, W, w)); me.c.jolt = 2; blown(me.c, [(me.x + me.f * (30 + 12 * i), me.y + (-24 if i % 2 else 24)) for i in range(5)], me.f * .9, 0)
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
# the heavy. he strikes at nobody: he draws the breath in, neck back and high, throat and ridge swell; shuts his jaws and stands dead still; the pressure of it throws him back a step, claws ploughing
def draws_in(n=0): return Key(dict(hip=(-3 - n, 2), chest=(-6 - n, -5 - n), head=(-7 - 1.5 * n, -9 - 1.5 * n), wing=.7 + .1 * n, tail=.5 + .15 * n, mane=1, grin=1), 7, 0, 'both'), Key(dict(hip=(-3 - n, 2), chest=(-7 - n, -6 - n), head=(-9 - 1.5 * n, -11 - 1.5 * n), wing=.8 + .1 * n, tail=.6 + .15 * n, mane=1), 3, 0, 'out')
def thrown(me, far=16, hold=4, up=False):            # far 0: it goes off on both sides of him, it presses him down where he stands
    c = me.c; LOW = dict(hn=(1, 0), hf=(1, 0), fn=(2, 0), ff=(2, 0)); c.go(gust(me, 9 + hold)); far and c.go(ploughs(me, 8)); me.c.jolt = max(me.c.jolt, 3)
    blown(c, [(me.x + me.f * (34 - 13 * i), me.y + (-13, 8, -3, 12, -9, 5)[i % 6]) for i in range(6)], -me.f * 1.3, 0, 16 + hold)
    yield from me.play(Key(dict(hip=(-5, 1), chest=(-7, -1), head=(-11, -5), wing=-.8, tail=-.2, mane=.6, **LOW), 2, -far * .5, 'line'), Key(dict(hip=(-5, 3), chest=(-4, 3), head=(-6, -1), wing=-1, tail=.1, mane=.4, **LOW), 6, -far * .5, 'out'))
    yield from me.play(Key(dict(hip=(-4, 3), chest=(-3, 4), head=(-4, 0), wing=-1, tail=0, mane=.3, **LOW), hold, 0, 'both'), Key(dict(hip=(-2, 1), chest=(-1, 1), head=(-1, -2), wing=-.3, tail=.2, mane=.8), 3 if up else 6, 0, 'both'))
def gust(me, n):                                    # his ridge blown flat back, then his own spring gets it up, late
    for i in range(n): me.air = max(me.air, min(1.06, .55 * (i + 1))); me.pushed = 0.; yield
def ploughs(me, n):                                 # three furrows from where the claws stood to where they stop, a lip of earth behind each, clods
    c = me.c; f = me.f; t0 = c.t; P = [(me.at(p)[0] + 2 * f, me.y + dy) for p, dy in (('near', 2), ('far', -4), ('hnear', 3))]; X = [x for x, _ in P]
    def d(sc, t):
        k = t - t0
        if k > 46: return
        o = {}
        for i, (x, y) in enumerate(P):
            for a in range(abs(fl(X[i]) - fl(x)) + 1):
                if 42 - a * 1.0 + 4 * noise2(a // 3, i, 7) < k: continue
                for b in (-2, -1, 0, 1, 2):
                    if b in (-2, 2) and soft(a * .6, i * 5 + b, 3) < .5 or b in (-1, 1) and soft(a * .5, i * 3 + b, 9) < .22: continue
                    o[fl(x) - f * a, fl(y) + b] = 'g' if abs(b) == 2 else 'k' if b == -1 else 'w'
        sc.flat(Cell(o), 0, 0)
    c.each.append(d)
    for i in range(n):
        for j, p in enumerate(('near', 'far', 'hnear')): X[j] = me.at(p)[0]
        if i < 5: Clod(c, me.at('near')[0] + 5 * f, me.y + 2 - 5 * (i % 2), f, i)
        yield
class Clod:                                         # turf his claws tear out: up, over, down, lies a while
    def __init__(s, c, x, y, f, i): s.x, s.y, s.up, s.vx, s.vu, s.i, s.t = x, y, 2., f * (.5 + .5 * rnd(i, 3)), 1.5 + 1.1 * rnd(i, 5), i, 0; c.each.append(s.draw)
    def draw(s, sc, t):
        s.t += 1
        if s.up > 0 or s.vu > 0: s.x += s.vx; s.up = max(0, s.up + s.vu); s.vu -= .3
        if s.t < 30 + 3 * s.i: p = {(0, 0): 'g', (1, 0): 'g', (2, 0): 'n', (0, 1): 'w', (1, 1): 'w', (2, 1): 'w', (1, 2): 'k', (-1, 1): 'g'}; sc.put(Cell({((a if s.t // 4 % 2 or not s.up else 1 - a), b - 2): v for (a, b), v in p.items() if s.i % 3 or a < 2}), s.x, s.y, lift=s.up, shadow=False, z=1)
def fills(me, a, b, n):                             # throat 0..1.5
    for i in range(n): me.swell = lerp(a, b, EASE['both']((i + 1) / n)); yield
def swallows(me, a, b):                             # the ridge swells with the breath, is gone as the jaws shut
    yield from fire(me, a, b, 7); yield from fire(me, b, 0, 4)
def steps_up(me, far=11):                           # back to where he stood, by the stick
    strip.stick(me.f); yield from me.go(far * me.f, turn=False); strip.stick()
def miss(me):
    c = me.c; strip.tap('heavy'); c.go(fire(me, 1, .25, 7)); yield from me.play(Key(dict(hip=(-4, 2), chest=(-7, -5), head=(-8, -11), wing=.8, tail=.6, mane=1, fn=(1, 5)), 7, -4, 'both')); yield from wait(3); yield from me.play(Key(dict(hip=(0, 1), chest=(3, 4), head=(3, 8), grin=1, wing=-.2, tail=-.3, mane=.3), 3, 4, 'into')); Cough(me); strip.say('nothing burns out there: he coughs')
    for h, g, n in ((11, 0, 3), (7, 1, 2), (12, 0, 3), (12, 0, 5)): yield from me.play(Key(dict(hip=(0, 2), chest=(2, 5), head=(2, h), grin=g, wing=-.1, tail=-.5, mane=.2), n, 0, 'both'))
    c.go(fire(me, .25, 1, 14)); yield from me.settle(5)
def blast(c, w, L, low=None, size=1., dusk=None, W=None, crowd=False):
    off(c, w, L, None, size * (1.35 if isinstance(w, Wall) else 1), clean=crowd); e = getattr(w, 'e', None); x, y = (e.x, e.y) if e else w.point
    if dusk: dusk.light(x, y - 12, 34, 2)
    if e and e.big:                                 # as high as it has climbed: part after part, 6 frames apart
        for i in range(w.more):
            yield from wait(6); off(c, w, L, None, size * (1.1 + .1 * i)); c.jolt = 4
    if crowd and e and not e.big: e.vu = 5.6; e.z = 3; yield from wait(5)      # in a crowd he is seen flying up out of it, whole, before he breaks
    yield from wait(2)
    if e and (not e.big or e.burnt > 2): e.wreck(1.5 + .4 * e.big, 9 + 4 * e.big)
    elif e: e.held_ = False
    if low and L == 3 and e and math.hypot(x - c.me.x, (y - c.me.y) * 2) > 34: yield from wait(6); W.append(Low(c, x, y, L, low))      # 3: where one went off on a foe it burns on, low, once
PULL = 10                                           # frames till all of it has run to its points; then 5 of silence
def sets_off(me, W, d=None, apart=0, grow=0., low=None, heap=True):
    """all that burns: PULL frames to its white point, silence, off; apart: one after the other from him outward, each bigger by grow"""
    c = me.c; L = me.level; R = sorted([w for w in W if w.on and not (isinstance(w, Lie) and w.stop is not None)], key=lambda w: math.hypot(w.point[0] - me.x, w.point[1] - me.y)); keep = []
    for w in R:                                     # two that stand on one spot are one
        if all(math.hypot(w.point[0] - q.point[0], (getattr(w, 'e', w).y - getattr(q, 'e', q).y) * 1.6) > 17 for q in keep) or hasattr(w, 'e'): keep.append(w)
    W.clear(); up = {w: (getattr(w, 'up', 0), getattr(w, 'grow', 0)) for w in R}
    for i, w in enumerate(keep):
        for j, (X, Y) in enumerate(w.points() if hasattr(w, 'e') else [w.point]): point(c, X, Y, L, PULL + 7 + apart * i + 6 * j, getattr(getattr(w, 'e', None), 'y', None), PULL)
    for w in R:
        if hasattr(w, 'e'): w.e.held_ = True
    for i in range(PULL):
        for w in R: w.pull = (i + 1) / PULL
        yield
    for w in R: w.on = False
    yield from wait(5)
    crowd = heap and len(keep) > 2; at = lambda w: (getattr(w, 'e', w).x, getattr(w, 'e', w).y)
    for i, w in enumerate(keep):
        front = 1 if apart or not crowd else .74 if any(abs(at(q)[0] - at(w)[0]) < 42 and at(q)[1] > at(w)[1] for q in keep) else 1.22      # all at once: the foremost of a heap is the big one, who stands behind it is lower
        c.go(blast(c, w, L, low, (1 + grow * i) * front, d, W, crowd))
        if apart and i < len(keep) - 1: yield from wait(apart)
def heavy(me, W, low=None, caption='', up=0, far=16, heap=True):
    c = me.c; strip.tap('heavy'); c.go(swallows(me, 1, 1.5)); c.go(fills(me, 0, 1, 8)); c.go(sets_off(me, W, low=low, heap=heap)); yield from me.play(*draws_in()); yield from wait(6)
    caption and strip.say(caption); yield; c.go(fills(me, 1, 0, 4)); c.go(after(3, fire(me, 0, 1.35, 5))); yield from thrown(me, far, up=up > 0); c.go(fire(me, 1.35, 1, 12)); yield from steps_up(me, up) if up else me.settle(6)
def holds(me, W, d, stages, each=17, low=None, says=('', '')):
    """held: he breathes in, all of it stands up, the day goes; let go: from him outward"""
    c = me.c; strip.press('heavy', stages); yield from me.play(Key(dict(hip=(-3, 2), chest=(-5, -3), head=(-5, -7), wing=.5, tail=.4, mane=.8, fn=(1, 5)), 7, -4, 'both')); c.go(fire(me, 1, 1.45, stages * each)); a = [(w, getattr(w, 'grow', 0)) for w in W]; [setattr(w, 'life', 999) for w in W if isinstance(w, Wall) and w.solid()]      # the wall stands as long as he holds
    for n in range(1, stages + 1):
        c.go(d.to(.96 * n / stages, 11)); c.go(fills(me, me.swell, .5 + .3 * n, 10)); b = dict(hip=(-3 - n, 2), chest=(-4 - 1.3 * n, -3 - n), head=(-4 - 2.6 * n, -6 - 2.2 * n), wing=.5 + .2 * n, tail=.4 + .2 * n, mane=1)
        for i in range(each):
            u = (n - 1 + EASE['both'](min(1, (i + 1) / 11))) / stages; [setattr(w, 'up', u) if isinstance(w, (Lie, Wall)) else setattr(w, 'grow', g * (1 + .6 * u)) for w, g in a]; [setattr(w, 'more', max(0, min(2 - getattr(w.e, 'burnt', 0), n - 2 + EASE['both'](min(1, (i + 1) / 9))))) for w, _ in a if hasattr(w, 'e') and w.e.big]
            if i % 6 == 0 and i + 6 <= each: c.go(me.play(Key({**b, 'head': (b['head'][0], b['head'][1] + (1 if i % 12 else -1)), 'mane': .8 + .3 * (i % 12 > 0)}, 6, 0, 'both')))
            if i == 8: strip.stage(n); c.jolt = 1
            yield
    me.tremble = 1; yield from wait(max(0, 18 - each)); me.tremble = 0      # the last stage is seen 10 frames full before he lets go
    strip.let('heavy'); [setattr(w, 'more', round(w.more)) for w in W if hasattr(w, 'e')]; n_ = len(W) + 2 * any(getattr(w, 'more', 0) for w in W); c.go(swallows(me, 1.45, 1.75)); c.go(sets_off(me, W, d, 4, .13, low)); yield from me.play(*draws_in(stages)); yield from wait(6)
    strip.say(says[1]); yield; c.go(fills(me, me.swell, 0, 4)); c.go(after(3, fire(me, 0, 1.5, 5))); yield from thrown(me, 17, up=True, hold=max(6, 4 * n_ - 13)); c.go(d.to(0, 13)); c.go(fire(me, 1.5, 1, 10))
LONG = {}                                           # a clip's length: his own fire comes round with it
def film(c, g, n=360, name=''):
    """till all of them are gone; the last frame meets the first"""
    me = c.me; me.rate = (lambda m: 128 * max(1, round(m / 128)) / m)(LONG[name, me.level]) if (name, me.level) in LONG else 1.; end = []; x0, y0 = me.x, me.y
    def whole():
        yield from g; c.gone = True; leave(c, 4)
        for i, p in enumerate(c.pieces): p.rest = min(p.rest, getattr(p, 'lie', 0) + 2 + i * 5 % 13)
        if abs(me.x - x0) + abs(me.y - y0) > 2: strip.stick(max(-1, min(1, fl((x0 - me.x) / 3))), max(-1, min(1, fl((y0 - me.y) / 3)))); yield from me.go(x0 - me.x, y0 - me.y, turn=False, speed=1.6); strip.stick(); yield from me.settle(4)
        me.x, me.y = x0, y0; yield from emptied(c, 15); yield from (None for _ in range(max(0, min(14, getattr(c, 'until', 0) - c.t)))); c.pieces.clear(); me.i = -1; me.air = me.pushed = 0.; yield; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
LONG.update({('light', 1): 177, ('light', 2): 195, ('light', 3): 203, ('heavy', 1): 201, ('heavy', 2): 216, ('heavy', 3): 225})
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
    c = Ground(); me = Black_(c, 48, 82, L, 'cd'); W = []; A = Foe(c, 94, 63, hp=99); B = Foe(c, 116, 88, big=True, hp=99); C = Foe(c, 153, 78, hp=99); X = Foe(c, 160 if L < 3 else 180, 109 if L < 3 else 32, hp=99); Y = Foe(c, 180, 84, hp=99); F = [A, B, C, X, Y] if L < 3 else [A, B, X, Y]; Y.hidden = C.hidden = True
    def g():
        c.go(rules(c, F, L, W)); comes(c, F[:-1], 38, 5); c.go(paces(X, X.x, X.y)); strip.say('one: a sheet from his left to his right'); yield from me.stand(3); yield from light(me, 1, W, F); strip.say('it lies there. who walks in burns'); yield from me.stand(12)
        strip.say('two: back again, further out'); yield from light(me, 2, W, F); strip.say('three: straight, narrow, far'); L > 1 and c.go(late(c, Y, L)); yield from light(me, 3, W, F)
        if L == 2: strip.say('who comes near a burning one burns too'); yield from me.stand(18)
        if L == 3: strip.say('where it ends it stands up: a wall'); yield from me.stand(26)
        strip.say('held: he walks and pours it out'); strip.press('light'); yield from me.play(WIND[3]); w = Wash(me, L, None, 0, 9, 74, 4, 60); w.pour = True; c.go(pours(me, w, W, F)); yield from me.play(BLOW[3][0]); strip.stick(0, -1); H = dict(head=(11, 9), chest=(6, 5), grin=1, wing=-.5, mane=.9); i = 0
        for _ in me.go(0, -40, hold=H, speed=.42, turn=False):
            i += 1
            if i > 36: break
            yield
        strip.stick(); strip.let('light'); w.held = c.t - w.t0 - w.n; yield from me.settle(8); strip.say('all of it burns until he sets it off'); yield from wait(3)
        strip.say('left alone it burns down'); [w.end() for w in W if isinstance(w, Lie)]; c.go(goes_out(W, 16)); yield from me.stand(4)
    return film(c, g(), name='light')
def paces(e, x, y):                                 # the one who is spared: to and fro beside it
    yield from wait(46)
    i = 0
    while not e.hidden and not hasattr(e.c, 'gone'):
        i % 28 or walks(e, x + (9 if i // 28 % 2 == 0 else -5), y, .45); i += 1; yield
def late(c, Y, L):                                  # one more comes in from the right: at 2 up to one who burns, at 3 into the wall
    yield from wait(4); Y.x, Y.y = 214, (84, 82, 80)[L - 1]; Y.hidden = False; walks(Y, 176 if L == 2 else 150, Y.y, 1.5)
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
    c = Ground(); me = Black_(c, 48, 78, L, 'cd'); d = Dusk(c); W = []; A = Foe(c, 95, 62, hp=99); B = Foe(c, 112, 86, big=True, hp=99); X = Foe(c, 172, 50, hp=99); D = Foe(c, 98, 66, hp=99); E = Foe(c, 158, 72, hp=99); F = [A, B, X, D, E]
    for e in (D, E): e.hidden = True
    def g():
        c.go(rules(c, F, L, W)); comes(c, [A, B, X], 34); yield from me.stand(1); yield from miss(me); strip.say('a breath lays it on them and on the grass'); yield from light(me, 1, W, F, True)
        strip.say('heavy: all of it to a point. no sound'); comes(c, [D, E], 26, 4); yield from heavy(me, W, 90, caption='and off, straight up. it throws him back', up=15); walks(B, 128, 87, .8); strip.say('one breath, straight, along all of them'); yield from light(me, 3, W, F, True)
        strip.say('held: the fires grow, the day goes'); yield from holds(me, W, d, 1 + (L > 1) + (L > 2), (20, 15, 9)[L - 1], says=('', 'let go: from him outward, each bigger'))
    return film(c, g(), 400, 'heavy')
