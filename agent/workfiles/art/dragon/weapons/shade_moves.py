# shade_moves.py: the clips of chapter shade: light, heavy (1 2 3), big (2), fight (3). body, steps, foes, hits and frames are those of sky set a (compared by agent/scratch/dragon/weapons/shade/same.py), only the wings, how he goes up (LIFT),
# what they leave in the air and on the grass, and the embers are new. used by shade.py only
import shade as chapter, sky
from shade_wing import *
from sky_moves import Up, strike, over, hold_, look_about, bitten, gather, run_, RUN
from sky_play import club, comes
MOVES = {}; WHERE = {}
def scene(*levels):
    def put(f): MOVES[f.__name__] = f; WHERE[f.__name__] = levels; return f
    return put
def start(L, x=58, y=126):
    c, me = chapter.stage_(L, x, y)
    def last(n): me.i = -n; me.x, me.y = x, y; yield from Dragon.stand(me, n)
    me.last = last; me.stand = last; return c, me
def swing(me, *K): T = me.tips; me.m.setdefault('open', 0.); me.smear_on(); T.cock(); yield from me.play(*K); me.smear_off(); T.loose()      # as the finger ends stop, the wind goes on off them
def paddle(c, x, y, f, lv):
    def go_(): sods(c, x + 14 * f, y + 1, 22, 1 + lv, .7, 5, 30, 0 if f > 0 else 180, 200); blades(c, x + 16 * f, y, 4 + 3 * lv, 0 if f > 0 else 180, 150, 1.5, 12, 1., 7); c.thud(x + 14 * f, y, 1.)
    later(c, 1, go_); c.jolt = 2
FORK = (0, 32, 0., 38), (17, 41, -.2, 27), (11, 46, .18, 24)      # where it leaves the first crack, how long, whither, how many frames: the ends go first, the root last
def fork(c, x, y, L, f, i): at, l, sl, life = FORK[i]; rift(c, x + at * f, y + (crack_(32, L, 4, 0.)[0][at][0] if i else 0), l, L, life, f, (4, 6, 10)[i], sl, True)
def splits(c, x, y, L, f=1, wreck=0, hit=()):       # sky_moves.splits, whom it throws and when is the same; the gap is seen after the finger ends are
    hit = set(hit)
    def one(n, a, b, l, sl, i):
        yield from wait(n); x0, y0 = x + a * f, y + b; later(c, 1, lambda: rift(c, x0, y0, l, L, 29, f, (4, 8, 11)[i], sl) if L < 3 else fork(c, x, y, L, f, i))
        for k in range(round(l / 7) + 1):
            for g in c.foes:
                u = (g.x - x0) * f
                if not g.hidden and g not in hit and -6 < u < min(l + 6, 7 * k + 9) and abs(g.y - y0 - sl * u) < 9: hit.add(g); strike(c, [g], 1.3, f, 3.4, wreck if g.hits and not g.big else 0); g.vx = .5 * f; g.vy = (-.25, -.3, .3)[i]
            yield
    [c.each.append(run_(one(*q, i))) for i, q in enumerate(RUN[L - 1])]
# where his fingers go. the first is always the lowest of the three, so they never cross
LAID = (-26, 11, 34, 15), (-196, 30, -218, 28, -242, 21)                       # the wing that waits: half shut along his side
REAR = W3((-104, 13, -70, 16), (-150, 32, -178, 30, -206, 24), (-92, 13, -58, 16), (-142, 32, -168, 30, -196, 24), chest=(-3, -5), head=(-3, -5), hip=(-2, 2), tail=.5, fn=(2, 5), ff=(3, 6), grin=1)
TOPS = W3((-58, 13, -26, 16), (-34, 32, -62, 30, -92, 24), (-46, 13, -14, 16), (-24, 32, -52, 30, -82, 24), chest=(2, -3), head=(2, -2), hip=(0, 1), tail=.8, fn=(4, 5), ff=(5, 5), grin=1)
SLAM = W3((-20, 13, 10, 16), (86, 26, 64, 31, 44, 34), (-10, 14, 2, 18), (80, 26, 60, 31, 40, 34), chest=(5, 3), head=(3, 2), hip=(3, -3), tail=1, grin=1)
LAND = W3((-26, 13, 2, 17), (86, 26, 64, 31, 46, 34), (-16, 14, -4, 19), (80, 26, 60, 31, 42, 34), chest=(4, 6), head=(3, 6), hip=(2, 4), tail=1, grin=1)
def a_fist(c, me, hard=1.1, wreck=0):               # the near wing strikes across, its three finger ends through them
    yield from me.play(Key(W3((-140, 13, -148, 15), (-196, 32, -220, 29, -246, 23), *LAID, chest=(-4, 0), head=(-4, 0), hip=(-3, 1), tail=.4, fn=(2, 3)), 7))
    me.m.setdefault('open', 0.); me.smear_on(); me.tips.cock(); sweep(c, me); q = dict(chest=(3, 0), head=(2, 0), tail=.7, grin=1)
    yield from me.play(Key(W3((-100, 13, -78, 16), (-92, 32, -122, 29, -152, 23), *LAID, **q), 1)); half = W3((-52, 13, -24, 17), (-28, 34, -54, 33, -82, 27), *LAID)      # high behind, half way over, then through them: three frames, three places
    for i, _ in enumerate(me.play(Key(W3((-12, 15, 8, 20), (30, 36, 10, 36, -12, 30), *LAID, chest=(5, 1), head=(3, 0), hip=(2, 0), tail=.9, grin=1), 2, go=3, how='into'))): i or me.m.update(wa=half['wa'], wf=half['wf']); yield
    me.smear_off(); me.tips.loose()
    strike(c, ahead(c, 58), hard, wreck=wreck); blades(c, me.x + 46 * me.f, me.y, 2 + 2 * me.level, 0 if me.f > 0 else 180, 50, 1.7, 6, 1.2, 4); c.jolt = 2; yield from hold_(me, 3); yield from me.play(Key(W3((-2, 12, 44, 15), (88, 30, 66, 28, 42, 23), *LAID, chest=(3, 1), tail=.5), 5, how='both'))
def a_paddle(c, me, L, hard=.8, wreck=0):           # the far one comes down flat, the whole hand of it
    W = (-60, 11, -20, 14), (-176, 30, -200, 28, -226, 21)
    yield from me.play(Key(W3(*W, (-90, 14, -70, 17), (-118, 33, -146, 31, -176, 25), chest=(-2, -4), head=(-2, -5), hip=(-1, 1), tail=.3, ff=(2, 6)), 8))
    sweep(c, me, True, 8)
    yield from swing(me, Key(W3(*W, (-44, 14, -18, 18), (-22, 34, -50, 32, -80, 26), chest=(3, -1), head=(2, 0), tail=.8, grin=1), 1), Key(W3(*W, (-10, 16, 8, 21), (54, 28, 34, 37, 18, 42), chest=(6, 3), head=(4, 3), hip=(3, -1), tail=1, grin=1, ff=(4, 0)), 2, go=4, how='into'))
    strike(c, ahead(c, 74), hard, up=2.2, wreck=wreck); paddle(c, me.x + 34 * me.f, me.y, me.f, L); yield from hold_(me, 4); yield from me.play(Key(W3((-120, 11, -76, 13), (-194, 29, -216, 26, -240, 20), chest=(2, 0), tail=.4), 6, how='both'))
def a_slabs(c, me, L, n=9, wreck=0):                # both into the ground: the turf splits, 1 it only bursts under them, 2 one gap, 3 it forks
    f = me.f; yield from me.play(Key(REAR, n), Key({}, 2)); yield from swing(me, Key(TOPS, 2, go=5, how='into'), Key(SLAM, 2, go=5, how='into'))
    F = ahead(c, 50 if L > 1 else 58); strike(c, F, 1.5, f, 3.4); splits(c, me.x + 34 * f, me.y + 2, L, f, wreck, F); x = me.x + 38 * f; later(c, 1, lambda: (sods(c, x, me.y + 2, 24 + 5 * L, 2 + L, 1. + .1 * L, 1, 36, 0 if f > 0 else 180, 230), blades(c, x, me.y + 2, 3 + 3 * L, 0 if f > 0 else 180, 120, 1.5, 10, 1.5, 9), c.thud(x - 2 * f, me.y, 1.2 + .2 * L))); c.jolt = 3 + L; c.stop = 1 + (L > 1)
    [g.wreck(1.8, wreck, f) for g in F] if wreck else None; yield from hold_(me, 6)
def step_off(c, x, y, f, i): later(c, 1, lambda: (sods(c, x, y + (1 if i % 2 == 0 else -3), 22, 2, .9, i + 2, 24, 0 if f > 0 else 180, 200), blades(c, x, y, 6, 0 if f > 0 else 180, 110, 1.4, 8, 1.2, i), rift(c, x + 2 * f, y + (3 if i % 2 == 0 else -4), 13, 1, 19, f, 5 + i, .2 if i % 2 == 0 else -.2), c.thud(x, y, 1.2)))
def a_walk(c, me, L, n=3, go=12, wreck=0):          # held: he goes on his wing ends, each step a blow
    f = me.f; up_ = W3((-84, 13, -40, 16), (-40, 32, -68, 30, -98, 24), (-14, 14, 22, 18), (98, 27, 78, 29, 60, 30), chest=(1, -1), head=(1, -2), hip=(0, 1), tail=.4, fn=(3, 4)); dn = W3((-18, 13, 12, 17), (86, 26, 64, 31, 44, 34), (-34, 14, 30, 16), (124, 28, 104, 28, 84, 27), chest=(4, 3), head=(3, 2), hip=(2, -1), tail=.8, grin=1)
    flip = lambda q: {**q, 'wa': q['va'], 'wf': q['vf'], 'va': q['wa'], 'vf': q['wf'], 'fn': q.get('ff', (0, 0)), 'ff': q.get('fn', (0, 0))}
    for i in range(n):
        g = flip if i % 2 else dict; yield from me.play(Key(g(up_), 6, go=go * .4, how='both')); yield from swing(me, Key(g(dn), 2, go=go * .6, how='into'))
        x = me.x + 38 * f; last = i == n - 1; F = ahead(c, 47); [strike(c, [g], 1.5, f, 2.6, 0 if g.big and not last else wreck) for g in F]; step_off(c, x, me.y, f, i); c.jolt = 3 + i; yield from hold_(me, 3 + last)
# off the ground, a frame each: he comes out of the crouch, the hind legs push him off, trail long behind him under the whole stroke of both wings, are drawn in as the wings go up again
LIFT = (W3((-84, 13, -56, 16), (-128, 33, -156, 31, -184, 25), (-72, 13, -44, 16), (-116, 33, -142, 31, -170, 25), chest=(3, 0), head=(3, -5), hip=(2, 4), tail=-.2, fn=(1, 3), ff=(2, 5), grin=1, coal=2., lift=5 * EASE['into'](.5)),
        W3((-70, 12, -30, 15), (-150, 33, -172, 31, -196, 25), (-40, 12, 0, 15), (-24, 33, -50, 30, -78, 24), chest=(3, -1), head=(2, -3), hip=(4, -1), tail=.35, hn=(-9, 0), hf=(-7, -2), fn=(2, 6), ff=(4, 8), grin=1, coal=2., lift=5, fly=1, tilt=-18.),
        W3((-140, 12, -176, 15), (-184, 33, -208, 31, -232, 25), (-10, 12, 30, 16), (34, 33, 60, 30, 86, 24), open=1., chest=(2, -1), head=(3, -3), hip=(1, 0), tail=.2, hn=(-9, -3), hf=(-7, -5), fn=(0, 7), ff=(1, 8), grin=1, coal=2., lift=22, fly=1, tilt=-28.),
        W3((-150, 12, -176, 14), (-198, 33, -222, 31, -246, 25), (0, 12, 40, 14), (60, 33, 84, 30, 108, 24), open=1., chest=(1, 0), head=(3, -2), tail=.1, hn=(0, 3), hf=(-2, 4), fn=(-3, 6), ff=(-2, 7), coal=2., lift=48, fly=1, tilt=-22.),
        W3((-130, 12, -110, 15), (-190, 32, -214, 30, -238, 24), (-120, 12, -96, 15), (-180, 32, -204, 30, -228, 24), chest=(1, 0), head=(3, -1), tail=.45, hn=(1, 6), hf=(0, 7), fn=(-4, 5), ff=(-3, 6), coal=2., lift=80, fly=1, tilt=-14.),
        W3((-108, 12, -80, 15), (-160, 32, -186, 30, -212, 24), (-96, 12, -66, 15), (-150, 32, -174, 30, -200, 24), chest=(1, 1), head=(2, 0), tail=.5, hn=(1, 7), hf=(0, 8), fn=(-4, 5), ff=(-3, 6), coal=2., lift=118, fly=1, tilt=-8.),
        W3((-108, 12, -80, 15), (-160, 32, -186, 30, -212, 24), (-96, 12, -66, 15), (-150, 32, -174, 30, -200, 24), chest=(1, 1), head=(2, 0), tail=.5, hn=(1, 7), hf=(0, 8), fn=(-4, 5), ff=(-3, 6), coal=2., lift=160, fly=1, tilt=-8.))
# up there -------------------------------------------------------------------------------------------
def stoop3(k=0.):                                   # sky_moves.stoop with his three fingers; the coal is blown bright
    q, v = 7 * math.sin(k * 2.4), 7 * math.sin(k * 2.4 + 2); return W3((128, 11, 66, 15), (190 - q, 25, 170 - q, 31, 148 + q, 34), (-118, 11, -44, 17), (-138 + v, 34, -162 - v, 30, -186 - v, 24), fly=1, chest=(1, 1), head=(4, -2), hn=(-6, 2), hf=(-6, 2), fn=(-5, 3), ff=(-5, 3), tail=.1, tilt=78., coal=2.)
class Sky_(Up):
    """Up with his wings, wind and embers: they burst off him as he goes, hang over the place, and sink on his shadow while he is not seen"""
    due = 4; stroke = 1.; wide = 1.
    def draw(s, sc, t):
        me = s.me; s.on and sc.flat(Cell(outline(s.size * 1.18, s.head, math.sin(t * .45) if me.hidden else s.stroke, s.fray, t, s.wide)), s.x + (t % 2 if s.fray > .25 else 0), s.y - 1)
        if s.on and me.hidden:
            s.due -= 1
            if s.due <= 0: k = s.c.t; me.sink(s.x + 26 * s.size * (noise2(k, 1, 3) * 2 - 1), s.y + 9 * s.size * (noise2(k, 2, 3) * 2 - 1), 46 + 40 * noise2(k, 3, 3)); s.due = (5, 3, 2)[me.level - 1] + round(3 * noise2(k, 4, 3))
    def rise(s, text='heavy held: one beat and he is off the ground'):
        me, c = s.me, s.c; L = me.level; strip.press('heavy'); strip.say(text)
        yield from me.play(Key(W3((-108, 13, -74, 16), (-150, 33, -178, 30, -206, 24), (-96, 13, -62, 16), (-142, 33, -168, 30, -196, 24), coal=2., chest=(-2, 6), head=(-1, 6), hip=(0, 5), tail=-.3), 8, how='both'))
        me.m.setdefault('open', 0.); me.smear_on(); me.tips.cock()
        me.m = {**me.rest, **LIFT[0]}; yield
        me.m = {**me.rest, **LIFT[1]}; me.shadow_ = False; s.on = True; s.x, s.y = me.x, me.y; s.size = .8; s.fray = 0; s.head = 0; s.wide = .08; s.stroke = -1.; yield
        gust(c, me, me.x, me.y, 46, me.f, 1.5); sods(c, me.x, me.y, 40 + 6 * L, 2 + L, 1.15, 5, 58); scars(c, me.x, me.y, 34 + 5 * L, 2 + L, 58); me.shed(3 + 3 * L, 0, .2, spread=1.8); c.jolt = 3; c.each.remove(s.draw); c.each.append(s.draw)      # his shadow over the laid grass
        for i, q in enumerate(LIFT[2:]): u = (i + 1) / 5; me.m = {**me.rest, **q}; me.shed(L + 1, 0, -.3, spread=.7); s.size = .8 - .045 * (i + 1); s.wide = (.26, .5, .78, 1, 1)[i]; s.stroke = lerp(-1., math.sin(c.t * .45), u); yield; i == 1 and (me.smear_off(), me.tips.loose())
        me.hidden = True
    def fall(s, land, high=122, n=6, dir=None):
        me, c = s.me, s.c; strip.let('heavy'); s.stroke = -1.; me.dir = dir or me.dir; me.x, me.y = s.x, s.y; z = s.size; s.fray = 0; s.beat = 0; me.calm = False; me.black = False; h0 = me.m['lift'] if not me.hidden else high; me.shadow_ = False
        a = {**me.rest, **stoop3()}; b = {**me.rest, **land, 'fly': 1, 'tilt': 24., 'hn': (-5, 3), 'hf': (-5, 3)}; t0 = me.m.get('tilt', 0) if not me.hidden else 78.
        for i in range(n):
            u = (i + 1) / n; q = {**a, **stoop3(i)} if i < n - 2 else b if i == n - 2 else {**me.rest, **land}; q['lift'] = h0 * (1 - u ** 1.7) if i < n - 1 else 0
            if i < 2: q['tilt'] = lerp(t0, 78., (i + 1) / 2)
            me.m = q; me.hidden = False; s.size = lerp(z, .95, u); s.head = lerp(s.head, 0, .4); s.wide = {n - 3: .72, n - 2: .4, n - 1: .14}.get(i, 1.); i < n - 2 and (me.cell(), me.shed(1 + me.level, 0, .5, spread=.5)); yield
        s.on = False; s.wide = 1.; me.shadow_ = True
        for q in me.air_: q[4] = min(q[4], .1)
SKY = [W3((-96, 13, -60, 16), (-168, 32, -192, 30, -218, 24), (-84, 13, -48, 16), (-160, 32, -184, 30, -210, 24), lift=86, fly=1, hn=(-3, 0), hf=(-3, 0), tail=.8, coal=1.6),
       W3((-40, 13, -10, 16), (-20, 32, -50, 30, -82, 24), (-120, 13, -96, 16), (-176, 32, -200, 30, -226, 24), lift=46, fly=1, chest=(2, 2), head=(3, 5), hn=(-4, 0), hf=(-4, 0), tail=1, grin=1),
       W3((36, 14, 50, 17), (92, 31, 74, 32, 56, 31), (-104, 13, -70, 16), (-150, 32, -176, 30, -204, 24), lift=24, fly=1, chest=(2, 3), head=(3, 7), hn=(-4, 1), hf=(-4, 1), fn=(-3, 4), ff=(-2, 4), tail=1, grin=1),      # the near wing down, its three ends in the shadow
       W3((36, 13, 64, 15), (118, 30, 96, 29, 72, 23), (10, 13, 30, 15), (-10, 32, -36, 30, -64, 24), lift=40, fly=1, chest=(1, -2), head=(1, -3), hn=(-4, 0), hf=(-4, 0), tail=.6, coal=.6),
       W3((-80, 13, -50, 16), (-160, 32, -184, 30, -210, 24), (-70, 13, -40, 16), (-154, 32, -178, 30, -204, 24), lift=92, fly=1, chest=(1, -3), head=(1, -4), hn=(-4, 0), hf=(-4, 0), tail=.7, coal=2.)]
def a_wing(c, me, s, f, wreck=0, reach=24):         # up there: one wing comes down out of the sky where the shadow is, for a few frames he is in the view
    strip.tap('light'); me.dir = 'right' if f > 0 else 'left'; me.calm = False; me.hidden = False; K = SKY; me.shadow_ = False; me.x, me.y = s.x, s.y; me.m = {**me.rest, **K[0], 'lift': 120., 'tilt': 40.}
    yield from me.play(Key({**K[1], 'lift': 50, 'tilt': 22.}, 3, how='into')); yield from swing(me, Key({**K[2], 'lift': 26, 'tilt': 0.}, 2, how='into'))
    x = s.x + 26 * f; strike(c, near(c, x, s.y, reach, 12), 1.3, f, 1.6, wreck); y = s.y; later(c, 1, lambda: (sods(c, x, y + 2, 24, 1 + me.level, .9, 3, 34, 0 if f > 0 else 180, 240), blades(c, x, y + 2, 4 + 3 * me.level, 0 if f > 0 else 180, 140, 1.5, 9, 1.3, 3), c.thud(x, y, 1.2), rift(c, x - 2 * f, y + 3, 24, 1, 29, f))); c.jolt = 3; yield from hold_(me, 3)
    yield from me.play(Key({**K[3], 'tilt': -14.}, 4)); me.shed(2 + 2 * me.level, 0, .2, spread=.9); yield from me.play(Key({**K[4], 'lift': 100, 'tilt': -30.}, 4, how='into'), lambda: me.shed(1 + me.level, 0, -.2, spread=.9), Key({**K[4], 'lift': 165, 'tilt': -30.}, 2)); me.hidden = True
def landing(c, x, y, L, head):                      # his outline pressed into the grass: dark green, earth only where it is torn
    flat_grass(c, x, y, 26 + 9 * L, 40, 5); print_(c, x, y, 'shade', L, 40 + 4 * L, head=head); pressed = c.each.pop(); c.each.append(lambda sc, t: pressed(types_(flat=lambda q, a, b: sc.flat(Cell({p: 'g' if v == 'u' else 'n' if v == 'w' and noise2(p[0] // 3, p[1], 4) > .35 else v for p, v in q.px.items()}), a, b)), t))
    sods(c, x, y, 34 + 8 * L, 2 + L, .9 + .2 * L, 8, 40 + 2 * L); c.thud(x, y, .4 + .2 * L); c.jolt = 2 + L
def a_drop(c, me, s, L, dir='right', wreck=4, long=0):     # he lands beside them, all his finger ends ahead; turf and dust go up, more of it before him
    yield from s.fall(LAND, dir=dir); f = me.f; F = ahead(c, 56 + long, 18, 14); [strike(c, [g], 1.7, None, 3.6, 0 if g.big and L > 2 else wreck) for g in F]; landing(c, s.x, s.y, L, 0 if f > 0 else 180); c.stop = 2 + (L > 1)
    blades(c, s.x + 10 * f, s.y, 6 + 6 * L, 0 if f > 0 else 180, 170, 2., 18, 1.9, 6)
    for i, (a, r) in enumerate(((0, 30), (3.14, 26), (.5, 38), (2.7, 34))[:1 + L]): x = s.x + f * math.cos(a) * r; combed(c, x, s.y + 6 * math.sin(a), 1 if f * math.cos(a) > 0 else -1, L, i + 2, 9 + 2 * i, 20 + 3 * L)
    if L > 2: splits(c, s.x + 40 * f, s.y + 3, L, f, 0, F)
    yield from hold_(me, 6)
class Late(Foe):                                    # stands aside, nearer to us, till the first wing has gone by, then comes up into the second
    off = 0.
    def tick(s): u = 1 - EASE['both'](max(0, min(1, (s.c.t - 38) / 13))); s.y -= s.off; super().tick(); s.off = 10 * u; s.y += s.off
@scene(1, 2, 3)
def light(L):
    c, me = start(L, (62, 58, 46)[L - 1]); A, B, C = Foe(c, 104, 126), (Foe if L < 3 else Late)(c, 122, 131), Foe(c, 138, 124, big=True); D = [Foe(c, 184, 128)] if L > 2 else []
    def g():
        strip.say('they come'); yield from enter(c, A, B, C, *D, n=24); strip.tap('light'); strip.say('light: the near wing strikes across'); gather((A, B, C), ((me.x + 44, 126), (me.x + 60, 131), (me.x + (74 if L < 3 else 88), 124))); yield from a_fist(c, me, 1.1, 3 if L > 2 else 0)
        if L > 1: strip.tap('light'); strip.say('the far one comes down flat'); yield from a_paddle(c, me, L)
        if L < 3: strip.tap('light'); strip.say('then both, ends first' + (': the turf splits' if L > 1 else ' at once')); yield from a_slabs(c, me, L, wreck=4); yield from over(c, me, 62 if L < 2 else 58); return
        strip.press('light'); strip.say('then both, and he keeps it held'); D[0].way = (152, 129); D[0].speed = 1.1; yield from a_slabs(c, me, L, 8, 3); strip.say('he goes on his wing ends: each step a blow'); D[0].way = (114, 128); D[0].speed = 2.2; C.way = (142, 123); C.speed = 1.; yield from a_walk(c, me, L, 3, 14, 3); strip.let('light'); yield from over(c, me, 46, left=30)
    return film(c, g(), 230)
@scene(1, 2, 3)
def heavy(L):
    x0 = (66, 104, 88)[L - 1]; c, me = start(L, x0, 124); s = Sky_(c, me)
    F = [lambda: [Foe(c, 118, 121), Foe(c, 138, 127)], lambda: [Foe(c, 52, 121), Foe(c, 36, 127), Foe(c, 150, 125, big=True)], lambda: [Foe(c, 48, 120), Foe(c, 34, 126), Foe(c, 132, 119), Foe(c, 150, 129), Foe(c, 166, 124, big=True)]][L - 1]()
    def g():
        yield from enter(c, *F, n=24); yield from s.rise(); look_about(F, c); strip.say('nobody there. sparks sink on his shadow')
        if L < 2:
            gather(F, ((94, 121), (112, 127))); yield from s.gone(14, -8); strip.say('it goes where he is steered'); yield from s.steer(34, 112, 16); yield from s.steer(62, 124, 18, fray=.12)
            strip.say('let go: he drops where it lies'); yield from a_drop(c, me, s, L); yield from over(c, me, x0, 124); return
        yield from s.gone(12, -4); strip.say('it goes where he is steered'); yield from s.steer(76, 122, 18, fray=.12); strip.say('light up there: a wing comes down'); yield from a_wing(c, me, s, -1, 4)
        strip.say('it cost him breath: the shadow frays'); L > 2 and gather(F[2:], ((122, 119), (138, 129), (154, 124))); yield from s.steer(*((106, 125) if L < 3 else (74, 124)), 22 if L < 3 else 14, fray=.46)
        strip.say('let go: he drops where it lies'); yield from a_drop(c, me, s, L, wreck=4 if L < 3 else 0)
        if L > 2: strip.press('light'); strip.say('and on, on his wing ends'); gather(F[2:], ((126, 121), (140, 128), (154, 124))); yield from a_walk(c, me, L, 3, 14, 3); strip.let('light')
        yield from over(c, me, x0, 124)
    return film(c, g(), 230)
@scene(2)
def big(L):
    c, me = start(L, 66, 126); s = Sky_(c, me); o = Ogre(c, 150, 122)
    def g():
        yield from enter(c, o, n=30); o.way = (118, 122); o.speed = .8; strip.say('the ogre'); yield from wait(22); club(c, o, me, wait_=2); yield from s.rise('its club goes up. so does he'); strip.say('it strikes where he was'); yield from s.gone(14)
        o.way = None; strip.say('his shadow goes round behind it'); yield from s.steer(110, 113, 14); yield from s.steer(158, 122, 16, fray=.2); strip.say('light up there: a wing in its back'); yield from a_wing(c, me, s, -1)
        o.dir = 'right'; o.pose = 'wind'; o.held_ = True; strip.say('it turns. he is not there any more'); yield from s.steer(120, 134, 14, fray=.4); o.pose = 'toss'; yield from s.steer(76, 126, 16, fray=.6); o.pose = None
        strip.say('let go: both wings down in front of it'); yield from a_drop(c, me, s, L, wreck=0, long=10); o.dir = 'left'; o.x = max(o.x, 118); strip.tap('light'); strip.say('and the next light, while it reels'); yield from a_slabs(c, me, L, 7, 12); yield from over(c, me, 66, 126)
    return film(c, g(), 280)
@scene(3)
def fight(L):
    c, me = start(L, 92, 126); s = Sky_(c, me); A, B = Foe(c, 146, 124), Foe(c, 164, 130); C, D = Foe(c, -16, 122), Foe(c, -30, 129); N = [Foe(c, 216, 119), Foe(c, 232, 128), Foe(c, 250, 123, big=True)]
    def g():
        strip.say('from both sides'); comes((C, D), ((66, 124), (50, 129)), 1.7); yield from enter(c, A, B, n=20); comes((A, B), ((138, 124), (154, 129)), 1.2); strip.tap('light'); strip.say('one wing'); yield from a_fist(c, me, 1.4)
        strip.say('one gets at his flank'); bitten(c, me, C); strip.tap('light'); yield from a_paddle(c, me, L, 1.2, 4); me.dir = 'left'; C.way = (me.x - 42, 125); D.way = (me.x - 56, 129); strip.tap('light'); strip.say('round, and both wings'); yield from a_slabs(c, me, L, 7, 4)
        me.dir = 'right'; look_about(N, c); comes(N, ((106, 119), (124, 128), (152, 123)), 2.4); yield from s.rise('heavy held: up'); strip.say('they come to where he was'); yield from s.gone(8, -10); yield from s.steer(70, 112, 12); strip.say('light up there: a wing comes down'); s.y = 118; yield from a_wing(c, me, s, 1, 0, 30)
        strip.say('his shadow slips round them'); comes(N, ((118, 120), (134, 127), (150, 123)), 1.); yield from s.steer(60, 132, 10, fray=.3); yield from s.steer(86, 125, 10, fray=.5); strip.say('let go: the split runs under them all'); yield from a_drop(c, me, s, L, wreck=0, long=16)
        strip.press('light'); strip.say('and he walks it home'); comes(N[2:], ((144, 124),), 1.6); yield from a_walk(c, me, L, 3, 14, 3); strip.let('light'); yield from over(c, me, 92, 126)
    return film(c, g(), 300)
