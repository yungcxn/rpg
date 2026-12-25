# fire.py: chapter 7, his fire: a He Takes the Warmth, b My Fire Went Without Me, c Two Fires. fire_kit.py holds what they share
from fire_kit import *
SCENES, LEVELS = {}, {}
def scene(*lv):
    def g(fn): SCENES[fn.__name__] = fn; LEVELS[fn.__name__] = lv or (1, 2, 3); return fn
    return g
def start(L, x=60, y=80, count=0, on=1.):
    c = Stage(); me = Him(c, x, y, L); st = Stove(me, on, count); L == 3 and tremble(c, me, lambda: st.on > .5); life_of(c, me, st); me.track('jaws'); me.track('near'); c.each.append(smear(me, 'jaws', 4, 4)); c.each.append(smear(me, 'near', 3, 3.6, 'sor', .6)); return c, me, st
@scene()
def arms(L):
    c, me, st = start(L, 74, 82)
    def g():
        strip.say(('one crack in his breast, it beats', 'ribs like bars, a fire behind them', 'the ribs stand open, a white heart')[L - 1]); yield from me.stand(36); strip.stick(1); yield from me.go(34); strip.stick(); yield from me.stand(12); strip.stick(-1); yield from me.go(-34); strip.stick(); yield from me.turn('right'); yield from me.stand(12)
    return film(c, g())
# a: he takes the warmth
def bite(c, me, reach=10, take=1, lunge=6, hang=2, who=None, small=False):
    """a bite that does not tear: back on his haunches, out with the neck, held shut on it, the warmth comes out as he draws back"""
    st = me.stove; strip.tap('light'); yield from me.play(Key(dict(hip=(-2, 1), chest=(-4, 0), head=(-5, -3), grin=1, wing=.25, tail=.3, mane=.2), 6, how='both'), me.smear_on, Key(dict(hip=(2, 1), chest=(4, 2), head=(reach, 6), grin=1, wing=-.4, tail=-.2, mane=-.2), 2, lunge, 'line'))
    F = [f for f in ahead(c, 40 + 2 * me.level, 9) if who is None or f in who][:take]
    for f in F: f.hit(.5 * me.f, stun=13, size=.5, scrap=False); f.held_ = True; spikes(c, f.x - 7 * me.f, f.y + 1, f.high, .5, 'WWyb', 6, 5); c.burst('steel', f.x - 5 * me.f, f.y + 1, f.high, 5, 1.5, 0 if me.f > 0 else 180, 150, lift=1, shape='flake', life=16)
    yield from me.play(Key(dict(hip=(2, 1), chest=(4, 2), head=(reach, 7), wing=-.3, tail=-.1), 3)); me.smear_off()
    for f in F: colder(f); drawn_out(c, f, me, 12, len(HITS)); frost(c, f.x, f.y + 1, 13, 5, 60, len(HITS)); f.held_ = False
    yield from me.play(Key(dict(chest=(-1, 0), head=(-1, -5), hot=1), 7, -lunge * .5, 'both')); F and st.warm(len(F)); st.swell = .4 if F else 0; yield from me.play(Key(dict(hot=1), 4, how='both')); st.swell = 0; return F
def breathe_in(c, me, n, reach=62, stages=0, rx=30, walk=0):
    """light held: his breast opens, warmth comes to him out of all before him, the grass behind it goes stiff"""
    st = me.stove; strip.press('light'); yield from me.play(Key(dict(hip=(-1, 1), chest=(-2, -1), head=(0, 1), grin=1, wing=.6, tail=.4, mane=.4), 7, how='both')); frost(c, me.x + (24 + rx) * me.f, me.y + 1, rx, 14, n + 46, 3, me.f, n * .6); F = [f for f in ahead(c, reach, 16)]
    if walk: strip.stick(me.f); c.go(me.go(walk * me.f, hold=dict(grin=1, head=(1, 1), wing=.4, mane=.4), speed=.6))
    for i in range(n):
        if i % 9 == 0:
            for j, f in enumerate(F): not f.hidden and drawn_out(c, f, me, 15, i + j * 7, .8)
        if i % 18 == 16:
            for f in F: colder(f); f.hits += 1
            st.warm(1)
        if not walk: k = math.sin(i * .5); me.m = {**me.m, 'chest': (-2 + .7 * k, -1 - .7 * k), 'head': (.8 * k, 1 + .5 * k), 'flap': 2 * math.sin(i * .35)}
        st.open = min(1, i / 8); st.swell = .2 + .2 * math.sin(i * .5); yield
    strip.let('light'); walk and strip.stick(); st.open = st.swell = 0; yield from me.settle(8)
def cracked(c, f, way, lv, power=1.):               # the fire in a cold body: it goes to pieces, steam stands where it was
    n = f.cold; f.hit(1.2 * way, stun=20, size=.8, scrap=False); spikes(c, f.x, f.y + 1, f.high, (.85 + .12 * lv) * power * (1.3 if f.big else 1), ('WWsor', 'WWsor', 'WWWso')[lv - 1], 7 + lv, 8); c.burst('W', f.x, f.y + 1, f.high, 9 + 3 * lv, 3, lift=1.8, shape='shard', rest=36, streak=0, life=26); c.burst('y', f.x, f.y + 1, f.high, 8, 2.4, lift=2.2, shape='shard', rest=30, streak=0, life=26)
    steam(c, f.x, f.y, 8, 5 + lv, 6 + lv); burnt(c, f.x, f.y, 12 + 2 * lv, 5); c.jolt = max(c.jolt, 3); f.cold = 0
    if f.big: f.tint = None; f.speed = f.own
    else: f.wreck(2.2, 12, .8 * way)
def give(c, me, lv, empty=False):
    """the heavy: he rears, all seams run down into the one paw and it comes down on the one before him"""
    st = me.stove; n = st.n; strip.tap('heavy'); yield from me.play(Key(dict(hip=(-3, 2), chest=(-4, -5), head=(-5, -4), fn=(4, 13), wing=.7, tail=.5, mane=.6, hot=2 if n else 0), 9, how='both')); st.swell = .5 if n else 0; yield from me.play(Key(dict(hip=(-3, 2), chest=(-4, -6), head=(-5, -5), fn=(5, 15), wing=.8, tail=.6, mane=.7, hot=2 if n else 0), 3)); me.smear_on()
    yield from me.play(Key(dict(hip=(3, 1), chest=(5, 3), head=(6, 6), fn=(15, 3), wing=-.5, tail=-.4, mane=-.3, grin=1), 3, 9, 'into')); F = ahead(c, 38 + 2 * lv, 9)[:1]; x, y = me.x + 27 * me.f, me.y; cold = [f for f in F if getattr(f, 'cold', 0) >= 2]
    if n: st.cool(0) if False else None; st.lit = [0.] * st.count; st.swell = 0; c.stop = 2; c.burst('ember', x, y + 1, 6, 8 + 3 * n, 3, 0 if me.f > 0 else 180, 120, lift=1.6, life=24)
    for f in F:
        if n and getattr(f, 'cold', 0) >= 2: cracked(c, f, me.f, lv)
        elif n: f.hit(2 * me.f, stun=26, size=1); f.tint = None; f.cold = 0; spikes(c, f.x, f.y + 1, f.high, .8, 'Wsor', 7, 7); f.burns = c.t + 40; aflame(c, f, 40)
        else: f.hit(3.2 * me.f, stun=16, size=.5, scrap=False); c.puff_dust(x, y, 9, me.f, 1, 14)
    n and F and flames(c, F[0].x, F[0].y + 1, 8 + n, 9 + 2 * n, 30, lv, 3); yield from me.play(Key(dict(hip=(3, 1), chest=(5, 4), head=(5, 6), fn=(14, 0), wing=-.4, tail=-.3), 4)); me.smear_off(); yield from me.play(Key({}, 11, -6, 'both')); return cold
def aflame(c, f, n):                                # burn on a foe: fire on its back, its own frames under it
    t0 = c.t; c.each.append(lambda sc, t: t - t0 < n and not f.hidden and sc.put(Cell(ink(tongues(-7, 7, 10 * (1 - (t - t0) / n) + 2, t, 9, 'sor', 4)), True), f.x, f.y, lift=f.lift + 8, shadow=False, z=3))
def let_out(c, me, stages, lv, kill=True):
    """the heavy held: he gathers all over the ground, every stage one wave more; let go they run out one after another"""
    st = me.stove; strip.press('heavy', stages); yield from me.play(Key(dict(hip=(-2, 3), chest=(-2, 4), head=(-2, 5), wing=-.8, tail=-.4, mane=-.2, hot=1), 8, how='both'))
    for k in range(stages):
        strip.stage(k + 1); steam(c, me.x, me.y, 16, 2, 4, ramp='sour'); c.burst('ember', me.x, me.y, 4, 7, 1.6, lift=1.4)
        for i in range(11 if k < stages - 1 else 13): s_ = (k + 1) / stages; me.m = {**me.m, 'chest': (-2, 4 + s_ * 1.2 * math.sin(i * 1.3)), 'mane': -.2 + s_ * (.6 + .3 * math.sin(i * .8)), 'flap': 2.5 * s_ * math.sin(i)}; me.tremble = k == stages - 1; st.swell = .3 + .35 * s_; st.open = s_; yield
    strip.let('heavy'); me.tremble = 0; R = (40, 62, 84)
    def lands(f):
        if getattr(f, 'cold', 0) >= 2: cracked(c, f, 1 if f.x > me.x else -1, lv)
        elif not f.hidden: f.hit(2.4 if f.x > me.x else -2.4, stun=20, size=.7); f.tint = None; aflame(c, f, 34)
    yield from me.play(Key(dict(hip=(0, -1), chest=(1, -5), head=(0, -7), grin=1, wing=1, tail=1, mane=1.2, hot=2), 3, how='snap')); column(c, me.x, me.y - 3, 46 + 6 * lv, 15 + 2 * lv, 20, ('sor', 'ssor', 'Wsor')[lv - 1], z=-9); c.stop = 2; c.jolt = 5; st.lit = [min(1, v) for v in st.lit]
    for k in range(stages):
        ring(c, me.x, me.y + 1, 14, R[k] + 4 * (stages < 3), 10 + 3 * k, 8 + 3 * k + lv, lv, 6, lands); on = [i for i, v in enumerate(st.lit) if v > .5]
        for i in on[:math.ceil(len(on) / (stages - k))]: st.lit[i] = 0.
        for i in range(9): me.m = {**me.m, 'chest': (1, -5 + 2 * math.sin(i * .7)), 'flap': -5 * math.sin(i * .7)}; yield
    st.swell = st.open = 0; [flames(c, me.x + a, me.y + b, 5, 9, 26, lv) for a, b in ((-34, 6), (30, 9), (22, -9), (-20, -10))]; yield from me.play(Key(dict(chest=(0, 3), head=(1, 5), hot=0), 9, how='both')); yield from me.stand(12)
SEAMS = {1: 3, 2: 4, 3: 5}
@scene(1)
def a_rule(L):
    c, me, st = start(L, 52, 80, SEAMS[L]); st.on = .4; a = Foe(c, 94, 81); b = Foe(c, 118, 81)
    def g():
        strip.say('his seams are dark: he has no warmth'); b.x = 260; yield from enter(c, a, n=30); strip.say('a bite takes it: the foe turns blue, slow')
        for i in range(3): yield from bite(c, me, lunge=5)
        strip.say('heavy gives it all: a cold one cracks'); yield from give(c, me, L); strip.say('nothing taken, nothing to give: a shove'); b.x = me.x + 41; yield from enter(c, b, n=22); yield from give(c, me, L); leave(c); yield from home(c, me, 52)
    return film(c, g())
def home(c, me, x, y=80):                           # backward to where the clip began
    d = math.hypot(x - me.x, y - me.y)
    if d > 2: strip.stick(-1 if x < me.x - 2 else 1 if x > me.x + 2 else 0, 1 if y > me.y + 2 else -1 if y < me.y - 2 else 0); yield from me.go(x - me.x, y - me.y, turn=False)
    strip.stick(); me.x, me.y = x, y; yield from me.settle(6)
@scene()
def a_light(L):
    c, me, st = start(L, 58, 80, SEAMS[L]); st.on = .4
    if L == 1:
        a = Foe(c, 101, 80); b = Foe(c, 124, 90)
        def g(): strip.say('the bite takes its warmth, a seam lights'); yield from enter(c, a, b); yield from bite(c, me); yield from bite(c, me, lunge=4); strip.say('held: he breathes it in out of both'); yield from breathe_in(c, me, 36, 78); leave(c, 1.6); yield from home(c, me, 58)
    elif L == 2:
        a = Foe(c, 103, 74); b = Foe(c, 101, 89); d = Foe(c, 138, 81)
        def g(): strip.say('half grown: one bite goes through two'); yield from enter(c, a, b, d); yield from bite(c, me, take=2, who=(a, b)); yield from bite(c, me, take=2, lunge=3, who=(a, b)); strip.say('held: he walks, and takes on his way'); yield from breathe_in(c, me, 34, 84, walk=16); leave(c, 1.8); yield from home(c, me, 58)
    else:
        me.x = 96; a = Foe(c, 142, 79); b = Foe(c, 50, 81); d = Foe(c, 164, 90)
        def g():
            strip.say('he takes from both sides'); yield from enter(c, a, b, d); yield from bite(c, me); strip.stick(-1); yield from me.turn('left'); yield from bite(c, me); yield from me.turn('right'); strip.stick(); strip.say('held to the end: the last warmth goes'); yield from breathe_in(c, me, 44, 90, rx=34)
            strip.say('nothing is left in them, they fall to rime')
            for f in (a, d):
                if not f.hidden: f.hit(.3, stun=3, size=.4, scrap=False); steam(c, f.x, f.y, 6, 5, 6, .5); spikes(c, f.x, f.y + 1, 7, .8, 'WWyb', 8, 7); f.wreck(1.1, 14); yield from me.stand(5)
            leave(c, 2); yield from home(c, me, 96)
    return film(c, g())
def flung(c, a, F, lv, ice):                        # what the cracked one does to who stands by: 2 its shards chill, 3 its fire runs on
    for i, f in enumerate(F):
        if f.hidden: continue
        t0 = c.t; x0, y0 = a.x, a.y; n = 7
        def d(sc, t, f=f, t0=t0):
            k = (t - t0 + 1) / n
            if k > 1: return
            x, y = lerp(x0, f.x, k), lerp(y0, f.y, k); up = 8 + 12 * math.sin(k * math.pi); w = 1 if f.x > x0 else -1
            if ice: sc.put(Cell(ink({(q * w, j): 'W' if j < 1 else 'y' for q in range(-4, 4) for j in range(-1, 2) if abs(j) <= (4 - q) * .4}), True), x, y, lift=up, shadow=False, z=6)
            else: sc.put(Cell(ink({(-q * w, j): 'W' if q < 3 else 's' if q < 7 else 'o' for q in range(-3, 11) for j in range(-3, 4) if abs(j + math.sin(q - t)) <= 2.6 * (1 - q / 11)}), True), x, y, lift=up, shadow=False, z=6)
        c.each.append(d); yield from wait(n)
        if ice: f.hit(.7 if f.x > x0 else -.7, stun=14, size=.5, scrap=False); colder(f, 2); spikes(c, f.x, f.y + 1, 9, .6, 'WWyb', 6, 5); frost(c, f.x, f.y + 1, 14, 6, 60, i)
        else: cracked(c, f, 1 if f.x > x0 else -1, lv); yield from wait(3); x0, y0 = f.x, f.y
@scene()
def a_heavy(L):
    c, me, st = start(L, 58, 80, SEAMS[L]); st.on = .4; P = {1: ((103, 80), (127, 89)), 2: ((104, 80), (130, 73), (128, 91)), 3: ((106, 80), (131, 72), (152, 88))}[L]; F = [Foe(c, *p) for p in P]; H = [Foe(c, 600, 80) for _ in range(L)]
    def g():
        strip.say('first he fills his seams'); yield from enter(c, *F); yield from breathe_in(c, me, 36, 100); strip.say(('heavy: all of it into one cold body', 'its shards chill who stands behind it', 'from cold to cold his fire runs on')[L - 1]); hit = yield from give(c, me, L)
        if L > 1 and hit: c.go(flung(c, hit[0], F[1:], L, L == 2)); yield from me.stand(14)
        if L > 1:
            for f, (x, y) in zip(H, ((me.x + 40, 78), (me.x - 42, 84), (me.x + 62, 92))): f.x, f.y = x, y
            H[1].x > 14 or H.pop(1); yield from enter(c, *H[:L], n=24)
        else: yield from breathe_in(c, me, 18, 100)
        if L == 3: yield from breathe_in(c, me, 36, 90)
        strip.say('held: wave after wave, each one wider'); yield from let_out(c, me, 2 if L == 1 else 3, L); leave(c); yield from home(c, me, 58)
    return film(c, g(), 420)
def slam(c, b, me):                                 # the banger strikes: the game's own frame, moved
    for i in range(9): b.x -= .5 * b.f; b.shake = i > 4; yield
    b.shake = 0
    for i in range(3): b.x += 4 * b.f; yield
    if abs(b.x - me.x) < 48 and abs(b.y - me.y) < 14: me.struck(b.f); c.dust(b.x + 12 * b.f, b.y, 8, b.f); c.jolt = 3
    for i in range(6): b.x -= 1.2 * b.f; yield
@scene(2)
def a_big(L):
    c, me, st = start(L, 58, 80, SEAMS[L]); st.on = .4; b = Foe(c, 106, 81, big=True)
    def g():
        strip.say('a big one takes three bites to go cold'); yield from enter(c, b); yield from bite(c, me, lunge=5); yield from slam(c, b, me); yield from bite(c, me, lunge=5); yield from bite(c, me, lunge=5); strip.say('and none cracks like it'); yield from give(c, me, L); b.stunned = 60
        ring(c, b.x, b.y, 6, 40, 9, 12, 2); column(c, b.x, b.y, 58, 9, 26, 'WWyb', z=-3); yield from me.stand(8); strip.say('while it kneels: again, to the last'); b.hit(.1, stun=60, scrap=False, size=.3) if False else None; yield from breathe_in(c, me, 40, 80); yield from give(c, me, L); b.wreck(2.6, 20, .8 * me.f); c.jolt = 6; yield from me.stand(10); yield from home(c, me, 58)
    return film(c, g(), 420)
# b: my fire went without me
def reachof(c, who, r, dy=11): return [f for f in c.foes if not f.hidden and -4 <= (f.x - who.x) * who.f <= r + f.w * .6 and abs(f.y - who.y) <= dy]
def swat(c, who, far=0, hard=1.0):                  # one claw, for him or for his fire: flame on it
    lv = who.level; yield from who.play(Key(dict(hip=(-2, 1), chest=(-3, -1), head=(-2, -3), fn=(-2, 11), wing=.4, tail=.3, hot=1), 6, how='both'), Key(dict(hip=(2, 1), chest=(4, 2), head=(4, 3), fn=(14, 6), wing=-.4, tail=-.3, hot=2, grin=1), 2, 6, 'line')); x = who.x + 24 * who.f
    for f in reachof(c, who, 36 + 3 * lv): f.hit(1.8 * hard * who.f, up=1.4 * hard, stun=16, size=.8); spikes(c, f.x - 5 * who.f, f.y + 1, f.high, .7, 'Wsor', 7, 6)
    flames(c, x, who.y + 2, 9, 8 + 3 * lv, 20, lv, 3); yield from who.play(Key(dict(hip=(2, 1), chest=(4, 3), head=(4, 4), fn=(13, 0), wing=-.3, hot=2), 3), Key(who.rest, 9, -6, 'both')); who.calm = True
def runs(c, fire, far, lv, hard=1.0, n=None):       # his fire goes through all of them
    seen = set(); g = fire.go(far, run=True, speed=1.25 if fire.great else 1.1)
    for _ in g:
        for f in c.foes:
            if f not in seen and not f.hidden and abs(f.x - fire.x) < 20 and abs(f.y - fire.y) < 15 + 6 * fire.great: seen.add(f); f.hit(1.6 * fire.f * hard, up=2.6 * hard, stun=24, size=1); spikes(c, f.x, f.y + 1, f.high, .9 * hard, 'WWsor', 8, 7); aflame(c, f, 30); hard > 1.2 and not f.big and f.wreck(2, 12, fire.f)
        yield
    fire.settle and (yield from fire.settle(6))
def went(c, me, fire, far, stages=0):
    """heavy: it leaves him in his own shape; he stays behind, black"""
    st = me.stove; strip.press('heavy', stages) if stages else strip.tap('heavy'); yield from me.play(Key(dict(hip=(-3, 2), chest=(-4, 2), head=(-6, 1), wing=-.5, tail=.4, mane=.4, hot=2), 8, how='both')); lv = me.level
    fire.x, fire.y, fire.dir = me.x, me.y, me.dir; fire.m = dict(me.m); fire.calm = False
    for k in range(stages):
        strip.stage(k + 1); q = (k + 1) / stages; fire.hidden = False
        for i in range(11): fire.great = lerp((k) / stages, q, min(1, i / 5)) * (1 if lv > 1 else .8); fire.fade = .75 - .55 * q; st.swell = .5 * q; st.open = q; me.m = {**me.m, 'chest': (-4, 2 + q * math.sin(i * 1.4))}; fire.m = dict(me.m); fire.x, fire.y = me.x - 2 * me.f, me.y - 1; yield
    stages and strip.let('heavy'); fire.hidden = False; fire.fade = .15; st.on = 0; st.swell = st.open = 0; me.tint = COAL; c.stop = 2 if stages else 0; steam(c, me.x, me.y, 14, 5, 6, ramp='uwwk', vu=.6); flames(c, me.x + 8 * me.f, me.y + 2, 14, 10, 18, lv, 3); fire.fade = 0.
    c.go(me_back(me)); yield from runs(c, fire, far * me.f, lv, 1.5 if stages else 1.0); fire.great = 0 if stages and lv == 1 else fire.great * .5
def me_back(me): yield from me.play(Key(dict(hip=(-2, 2), chest=(-3, 4), head=(-3, 7), wing=-.6, tail=-.3, grin=1), 5), Key(dict(chest=(0, 2), head=(0, 4), wing=-.2, tail=-.2), 14, how='both')); me.settle and (yield from me.settle(6))
def merged(c, me, fire, lv, big=False):             # they are one again: the seams light up from his breast outward
    fire.hidden = True; fire.great = 0; me.tint = None; me.stove.on = 1.; me.stove.swell = 1.; column(c, me.x, me.y - 3, 40 + 6 * lv, 14 + 2 * lv, 18, ('sor', 'ssor', 'Wsor')[lv - 1], z=-9); c.jolt = 3; me.calm = False
    yield from me.play(Key(dict(hip=(0, 0), chest=(0, -4), head=(-2, -6), wing=1, tail=.8, mane=1, hot=2, grin=1), 4, how='snap'), Key(dict(chest=(0, -3), head=(-1, -5), wing=.9, tail=.7, mane=.9, hot=2, grin=1), 5)); me.stove.swell = 0; yield from me.settle(9)
def came(c, me, fire, lv, dash=1.):                 # heavy again: home through everyone between
    strip.tap('heavy'); c.go(me.play(Key(dict(hip=(-1, 1), chest=(-2, 1), head=(-2, -4), grin=1, wing=.5), 8, how='both'))); fire.dir = 'left' if me.x < fire.x else 'right'; yield from fire.play(Key(dict(hip=(-3, 2), chest=(-4, 1), head=(-3, 2), wing=-.6), 6, how='both')); yield from runs(c, fire, me.x - fire.x - 8 * (1 if me.x > fire.x else -1), lv, 1.3); yield from merged(c, me, fire, lv)
def joined(c, me, fire, lv):                        # held while it is out: he goes to it, they are one there
    strip.press('heavy', 1); fire.dir = 'left' if me.x < fire.x else 'right'; yield from me.play(Key(dict(hip=(-3, 2), chest=(-4, 2), head=(-4, 3), wing=-.6), 8, how='both')); strip.stage(1); fire.great = .5; yield from me.play(Key(dict(hip=(-3, 2), chest=(-4, 3), head=(-4, 4), wing=-.7), 8, how='both')); strip.let('heavy')
    seen = set()
    for _ in me.go(fire.x - me.x - 10 * me.f, run=True, speed=1.25):
        for f in reachof(c, me, 20, 13):
            if f not in seen: seen.add(f); f.hit(2 * me.f, up=2, stun=26)
        yield
    x, y = fire.x, fire.y; me.x, me.y = x, y; c.stop = 3; c.flash = 1; column(c, x, y, 82, 17, 36, 'WWsor', z=-8); ring(c, x, y + 1, 12, 74, 14, 13, 3, 7, lambda f: (f.hit(3 if f.x > x else -3, up=3, stun=30), not f.big and f.wreck(2.4, 12, 1 if f.x > x else -1))); c.jolt = 6; yield from merged(c, me, fire, lv)
def pair(L, x=44, y=80): c, me, st = start(L, x, y); return c, me, st, Blaze(c, me, x, y)
def mirrored(c, me, fire, dx, dy=0):                # light held: he walks, it walks as in a mirror, whom they brush is burnt
    strip.press('light'); strip.stick((dx > 0) - (dx < 0), (dy > 0) - (dy < 0)); fire.dir = 'left' if me.x < fire.x else 'right'; seen = {}
    c.go(fire.go(-dx, -dy, turn=False)); i = 0
    for _ in me.go(dx, dy, speed=1., hold=dict(grin=1), turn=False):
        for f in reachof(c, fire, 26, 14) + reachof(c, me, 26, 10):
            if c.t - seen.get(f, -99) > 14: seen[f] = c.t; w = fire if abs(f.x - fire.x) < abs(f.x - me.x) else me; f.hit(1.1 * w.f, stun=14, size=.6); spikes(c, f.x - 6 * w.f, f.y + 1, f.high, .6, 'Wsor', 6, 5)
        yield
    strip.let('light'); strip.stick(); fire.calm = True; yield from me.settle(6)
def twice(c, me, fire): strip.tap('light'); c.go(swat(c, fire)); yield from swat(c, me)
@scene(1)
def b_rule(L):
    c, me, st, fire = pair(L); a = Foe(c, 100, 80); a.held_ = True
    def g(): yield from enter(c, a); strip.say('heavy: his fire goes, he stays behind black'); yield from went(c, me, fire, 104); yield from me.stand(8); strip.say('light: both strike, each where it stands'); a.x = max(a.x, 112); yield from twice(c, me, fire); yield from twice(c, me, fire); strip.say('heavy again: home, through who is between'); yield from came(c, me, fire, L); yield from me.stand(6)
    return film(c, g(), 420)
@scene()
def b_light(L):
    c, me, st, fire = pair(L, 44, 78 if L < 3 else 74); P = {1: ((86, 79), (112, 82)), 2: ((88, 79), (108, 74), (118, 89)), 3: ((90, 76), (108, 84), (124, 72), (140, 88))}[L]; F = [Foe(c, *p) for p in P]
    def g():
        yield from enter(c, *F); strip.say('claws with flame on them')
        for _ in range(2 if L < 3 else 1): strip.tap('light'); yield from swat(c, me)
        strip.say('when his fire is out, one press is two'); yield from went(c, me, fire, 108); yield from twice(c, me, fire); L > 1 and (yield from twice(c, me, fire)); strip.say(('held: he walks and it walks mirrored', 'held: they close on who is between', 'he goes down, it comes up round them')[L - 1]); yield from mirrored(c, me, fire, 16 if L < 3 else 14, 0 if L < 3 else 14)
        if L == 3: yield from mirrored(c, me, fire, 8, -14)
        yield from twice(c, me, fire); [not f.hidden and not f.big and f.wreck(1.8, 12) for f in reachof(c, fire, 44) + reachof(c, me, 44)]; strip.say('it burns down, and grows back in him'); c.go(fire.gone(12)); yield from me.stand(12); yield from merged(c, me, fire, L); leave(c); yield from home(c, me, 44, 78 if L < 3 else 74)
    return film(c, g(), 420)
@scene()
def b_heavy(L):
    c, me, st, fire = pair(L); F = [Foe(c, *p) for p in ((92, 79), (116, 86), (112, 72))[:1 + (L > 1) + (L > 2)]]; H = [Foe(c, 600, 80) for _ in range(1 + L)]
    def g():
        yield from enter(c, *F); strip.say(('his fire runs on ahead of him', 'where it ran, the grass burns on', 'white hot, and he is only a crust')[L - 1]); yield from went(c, me, fire, 112); yield from me.stand(8); strip.say('again: it comes home'); yield from came(c, me, fire, L)
        for f, p in zip(H, ((96, 80), (120, 88), (118, 72), (142, 80))): f.x, f.y = p
        yield from enter(c, *H, n=22); strip.say('held: it swells out of him, a great one'); yield from went(c, me, fire, 112, 2 if L == 1 else 3)
        if L == 3: strip.say('held while it is out: he goes to it'); a = H[0]; yield from me.stand(6); yield from joined(c, me, fire, L); strip.stick(-1); yield from me.go(44 - me.x, run=True); yield from me.turn('right'); strip.stick()
        else: yield from me.stand(6); yield from came(c, me, fire, L)
        leave(c); yield from home(c, me, 44)
    return film(c, g(), 440)
@scene(2)
def b_big(L):
    c, me, st, fire = pair(L); b = Foe(c, 92, 81, big=True)
    def g():
        yield from enter(c, b); strip.say('a big one: his fire goes round behind it'); yield from went(c, me, fire, 100); b.x = min(b.x, 98); yield from slam(c, b, me); strip.say('now it stands between the two')
        for i in range(3): yield from twice(c, me, fire)
        yield from mirrored(c, me, fire, 8); strip.say('and the way home goes through it'); yield from came(c, me, fire, L); b.wreck(2.4, 20, -1); c.jolt = 6; yield from me.stand(10); yield from home(c, me, 44)
    return film(c, g(), 420)
# c: two fires
def meet(c, lv, F=None):
    def go(x, y):                                   # the air goes up where they meet, with all who are there
        high = (56, 68, 80)[lv - 1]; column(c, x, y + 4, high, (10, 12, 14)[lv - 1], 30 + 3 * lv, ('ssor', 'Wsor', 'WWssoor')[lv - 1], z=-3); ring(c, x, y + 1, 5, 26 + 4 * lv, 8, 8, lv, 6); spikes(c, x, y, 10, 1.1 + .15 * lv, 'Wsor', 10, 7, fl=.7); c.jolt = 5; burnt(c, x, y, 20, 9, 70); c.stop = 2
        for i in range(8 + 3 * lv): c.bit(x + random.uniform(-9, 9), y + random.uniform(-3, 5), random.uniform(4, 40), random.uniform(-1, 1), 0, random.uniform(1.6, 3), .05, 30, 'Wsoor', streak=5)
        for f in c.foes:
            if not f.hidden and abs(f.x - x) < 24 and abs(f.y - y) < 20:
                if f.big: c.go(ground_down(f, x))
                else: c.go(taken_up(c, f, x))
    return go
def ground_down(f, x):
    for i in range(3): f.hit(.4 * (1 if f.x > x else -1), stun=26, size=1.2); spikes(f.c, f.x, f.y + 1, 10 + 6 * i, .9, 'WWsor', 8, 6); yield from wait(7)
def taken_up(c, f, x):
    f.hit(0, stun=60, size=.8); f.grip = True; x0, l0 = f.x, f.lift
    for i in range(15): k = EASE['out']((i + 1) / 15); f.x = lerp(x0, x, k * .6) + 4 * math.sin(i * .9) * k; f.lift = l0 + 44 * k; f.dir = 'left' if i // 3 % 2 else 'right'; yield
    f.grip = None; f.flash = 2; spikes(c, f.x, f.y + 1, f.lift + 8, .9, 'Wsor', 8, 6); shatter(c, f, 12, 2.0, None, 1.6, 26, 3, 0); c.burst('ember', f.x, f.y, f.lift + 8, 12, 2.2, lift=1.5, life=22)
def kindle(c, me, lv, far=72, both=False, high=0, v=.75):
    """light: he strikes a low front of fire off the ground, it creeps away from his paws"""
    strip.tap('light'); yield from me.play(Key(dict(hip=(-2, 1), chest=(-3, -3), head=(-3, -2), fn=(3, 12), wing=.4, tail=.4, mane=.4, hot=1.5), 7, how='both'), me.smear_on, Key(dict(hip=(2, 1), chest=(4, 4), head=(4, 7), fn=(15, 1), wing=-.4, tail=-.3, hot=2, grin=1), 2, 4, 'line')); x = me.x + 25 * me.f; c.burst('spark', x, me.y + 1, 2, 9, 2.4, 0 if me.f > 0 else 180, 100, lift=1.2, life=14); spikes(c, x, me.y + 1, 3, .7, 'Wsor', 7, 5, fl=.6); O = Front(c, x + 2 * me.f, me.y, me.f, 15 + 2 * lv, v, 9 + 2 * lv + high, meet(c, lv), far)
    if both: Front(c, me.x - 24 * me.f, me.y, -me.f, 15 + 2 * lv, v, 9 + 2 * lv, meet(c, lv), far)
    yield from me.play(Key(dict(hip=(2, 1), chest=(4, 5), head=(4, 7), fn=(14, 0), wing=-.3, hot=2), 3)); me.smear_off(); yield from me.play(Key({}, 9, -3, 'both')); return O
def blow_on(c, me, O, n=26):                        # light held: he blows on the nearest, it runs
    strip.press('light'); yield from me.play(Key(dict(hip=(-2, 1), chest=(-3, -2), head=(-4, -4), wing=.5, mane=.5), 6, how='both'), Key(dict(hip=(1, 1), chest=(2, 2), head=(4, 5), grin=1, wing=-.5, mane=-.2, hot=1), 3))
    for i in range(n):
        O.rush = min(1.3, O.rush + .22); x, y, up = me.world(me.spot('jaws')); me.m = {**me.m, 'chest': (2 + .8 * math.sin(i), 2)}
        if i % 2 == 0: c.bit(x + 2 * me.f, y + random.uniform(-6, 6), up - 2, 4.6 * me.f, random.uniform(-.8, .8), -.35, 0, 11, 'Wyy' if i % 4 else 'soo', streak=8)
        if O.dead is not None: break
        yield
    strip.let('light'); yield from me.settle(7)
def wings_turn(c, me, O, way=None):                 # heavy: one beat of both wings turns the front round
    strip.tap('heavy'); yield from me.play(Key(dict(hip=(-2, 1), chest=(-4, -5), head=(-4, -5), wing=1, tail=.6, mane=.8), 8, how='both'), Key(dict(hip=(-2, 1), chest=(-4, -6), head=(-4, -6), wing=1, flap=-4, tail=.7, mane=.9), 3), Key(dict(hip=(1, 2), chest=(3, 3), head=(6, 4), wing=-.9, flap=6, tail=-.4, mane=-.3, grin=1), 3, 5, 'into')); w = me.f if way is None else way; c.jolt = 3; x0, y0 = me.x + 10 * me.f, me.y; t0 = c.t
    def gust(sc, t):
        k = t - t0
        if k > 11: return
        px = {}
        for j in range(5):
            y = (j - 2) * 7; L = 16 + 5 * noise2(j, 1); a = 8 + k * 8 + 6 * noise2(j, 2)
            for i in range(round(L * (1 - k / 13))):
                h = 1.6 * math.sin(math.pi * i / L) + .4
                for e in (-1, 0, 1):
                    if abs(e) <= h and soft(i, j * 9 + t, 4) > k / 16: px[round(a + i) * me.f, round(y * (1 + k * .05) + e + 3 * math.sin((a + i) * .06))] = 'W' if e < 1 else 'y'
        sc.put(Cell(px, True), x0, y0, lift=6, shadow=False, z=4)
    c.each.append(gust); yield from wait(3)
    if O.dead is None: O.turn(w)
    yield from me.play(Key(dict(hip=(1, 2), chest=(3, 4), head=(5, 5), wing=-1, flap=5, tail=-.4), 4), Key({}, 10, -5, 'both'))
def closing(c, me, stages, lv):
    """heavy held: he turns once with fire at his jaws, a ring starts at its edge and closes on the middle; he does not burn"""
    strip.press('heavy', stages); yield from me.play(Key(dict(hip=(-1, 3), chest=(-1, 4), head=(-2, 6), wing=-.8, tail=-.3, hot=1), 7, how='both')); R = (42, 64, 86); me.calm = False
    for k in range(stages):
        strip.stage(k + 1)
        for i in range(12):
            if k == 0 and i % 3 == 0: me.dir = ('down', 'left', 'up', 'right')[i // 3]
            a = math.tau * (i / 12); x, y = me.x + math.cos(a) * R[k], me.y + math.sin(a) * R[k] * .42; me.stove.swell = .5 * (k + 1) / stages; me.m = {**me.m, 'chest': (-1, 4 + math.sin(i * 1.5)), 'grin': 1.}
            if i % 2 == 0: flames(c, x, y, 6, 8 + 2 * lv, 12 + 12 * (stages - k) - i, lv); flames(c, 2 * me.x - x, 2 * me.y - y, 6, 8 + 2 * lv, 12 + 12 * (stages - k) - i, lv)
            yield
    strip.let('heavy'); r = R[stages - 1]; pulled = set()
    def drives(f): f.hit((1.9 if f.x < me.x else -1.9), stun=16, size=.6); aflame(c, f, 24)
    c.go(me.play(Key(dict(hip=(0, 2), chest=(0, 4), head=(0, 7), wing=-1, tail=-.2, hot=2), 14, how='both'))); ring(c, me.x, me.y + 1, r, 14, 18, 12 + 2 * lv, lv, 3, drives, how='both')
    for i in range(18):
        rr = lerp(r, 14, EASE['both']((i + 1) / 18))
        for f in c.foes:
            q = math.hypot(f.x - me.x, (f.y - me.y) / .42)
            if not f.hidden and q > rr and q < r + 14: s_ = max(.0, rr / max(q, 1)) if rr > 24 else 1; f.x = lerp(me.x, f.x, s_) if abs(f.x - me.x) > 20 else f.x; f.y = lerp(me.y, f.y, s_)
        yield
    column(c, me.x, me.y - 3, 84, 24, 32, ('ssor', 'Wsor', 'WWssoor')[lv - 1], z=-9); ring(c, me.x, me.y + 1, 12, 50, 9, 12, lv, 7); c.jolt = 6; c.stop = 3; me.tint = COAL
    if lv == 3: c.flash = 1
    for f in c.foes:
        if not f.hidden and abs(f.x - me.x) < 40 and abs(f.y - me.y) < 24:
            if f.big: c.go(ground_down(f, me.x))
            else: c.go(taken_up(c, f, me.x + (14 if f.x > me.x else -14)))
    yield from me.play(Key(dict(hip=(0, 0), chest=(0, -5), head=(0, -8), wing=1, tail=1, mane=1.2, hot=2, grin=1), 3, how='snap'), Key(dict(hip=(0, 0), chest=(0, -4), head=(0, -7), wing=.9, tail=.9, mane=1.1, hot=2, grin=1), 14)); me.tint = None; me.stove.swell = 0; yield from me.settle(10)
def round_them(c, me, x, y=80):                     # past them and round to their other side
    w = 1 if x > me.x else -1; strip.stick(w); yield from me.glide('right' if w > 0 else 'left')
    if (x - me.x) * w > 4: yield from me.go(x - me.x, y - me.y, run=True)
    strip.stick(-w); yield from me.turn('left' if w > 0 else 'right'); strip.stick()
@scene(1)
def c_rule(L):
    c, me, st = start(L, 34, 80); a = Foe(c, 84, 81)
    def g(): yield from enter(c, a); strip.say('light: a low fire creeps off and drives it'); yield from kindle(c, me, L, 84, v=.5); yield from me.stand(6); strip.say('he goes round behind it'); yield from round_them(c, me, 156); strip.say('a second one: where they meet it goes up'); yield from kindle(c, me, L); yield from me.stand(42); strip.stick(-1); yield from me.go(34 - me.x, run=True); yield from me.turn('right'); strip.stick()
    return film(c, g(), 420)
@scene()
def c_light(L):
    c, me, st = start(L, (34, 34, 96)[L - 1], 80); P = {1: ((86, 81), (104, 76)), 2: ((84, 74), (92, 88), (112, 80)), 3: ((142, 78), (156, 88), (50, 80), (36, 88))}[L]; F = [Foe(c, *p) for p in P]
    def g():
        yield from enter(c, *F)
        if L == 3:
            strip.say('grown: one stroke, a fire to each side'); yield from kindle(c, me, L, 120, True, v=.4); strip.say('round, and the second against the first'); strip.stick(1); yield from me.go(162 - me.x, run=True); strip.stick(-1); yield from me.turn('left'); strip.stick(); O = yield from kindle(c, me, L, 90, v=.4); strip.say('held: he blows, it runs, they meet'); yield from blow_on(c, me, O, 20); yield from me.stand(26)
            strip.stick(-1); yield from me.go(96 - me.x, run=True); yield from me.turn('right'); strip.stick(); return
        strip.say('one fire alone only drives them'); yield from kindle(c, me, L, 92, v=.5); yield from round_them(c, me, 158); strip.say('the other against it'); O = yield from kindle(c, me, L, v=.5); strip.say('held: he blows, it runs, they meet'); yield from blow_on(c, me, O); yield from me.stand(18)
        strip.stick(-1); yield from me.go(34 - me.x, run=True); yield from me.turn('right'); strip.stick()
    return film(c, g(), 420)
@scene()
def c_heavy(L):
    c, me, st = start(L, 40, 80); F = [Foe(c, *p) for p in ((88, 80), (128, 106), (122, 54))[:max(2, L)]]; H = [Foe(c, 600, 80) for _ in range(1 + L)]
    def g():
        yield from enter(c, *F); strip.say('light: a low fire, they run round it'); A = yield from kindle(c, me, L, 90, v=1.0)
        for f, s_ in zip(F[1:], (1, -1)): f.speed = 2.6; f.way = lambda f=f, s_=s_: (f.x - 20, 80 + 26 * s_) if f.x > A.x - 18 and A.turned < 0 else (me.x + 50 + 4 * s_, 80 + 8 * s_)
        yield from me.stand(26); strip.say('heavy: his wings call the fire back'); yield from wings_turn(c, me, A, -1); strip.say('and the next one meets it under them'); yield from kindle(c, me, L, 90, v=.7); yield from me.stand(30)
        strip.stick(1); yield from me.go(96 - me.x); strip.stick()
        for f, p in zip(H, ((140, 80), (52, 84), (150, 92), (44, 74))): f.x, f.y = p
        yield from enter(c, *H, n=22); strip.say('held: a ring of fire closes from outside'); yield from closing(c, me, L if L > 1 else 2, L); leave(c); yield from home(c, me, 40)
    return film(c, g(), 440)
@scene(2)
def c_big(L):
    c, me, st = start(L, 34, 80); b = Foe(c, 80, 81, big=True)
    def g(): yield from enter(c, b); yield from slam(c, b, me); strip.say('a big one cannot step over fire'); yield from kindle(c, me, L, 92, v=.5); yield from round_them(c, me, 160); strip.say('so it stands between'); O = yield from kindle(c, me, L, v=.5); yield from blow_on(c, me, O); yield from me.stand(20); b.hidden or b.wreck(2.6, 20, 0); c.jolt = 6; yield from me.stand(8); strip.stick(-1); yield from me.go(34 - me.x, run=True); yield from me.turn('right'); strip.stick()
    return film(c, g(), 420)
@scene(3)
def a_fight(L):
    c, me, st = start(L, 60, 80, SEAMS[L]); st.on = .4; a = Foe(c, 106, 80); b = Foe(c, 126, 72); d = Foe(c, 14, 84); e = Foe(c, 600, 80); B = Foe(c, 600, 80, big=True)
    def g():
        strip.say('cold, in the middle of them'); yield from enter(c, a, b, d); yield from bite(c, me, lunge=5); strip.say('he breathes them in'); yield from breathe_in(c, me, 36, 90); strip.say('one is struck, and it runs on to the next'); hit = yield from give(c, me, L); hit and c.go(flung(c, hit[0], [b], L, False)); yield from me.stand(8)
        B.x, B.y, e.x, e.y = me.x + 42, 81, me.x + 66, 92; yield from enter(c, B, e, n=22); strip.say('the big one, and one more'); strip.stick(); yield from slam(c, B, me); yield from breathe_in(c, me, 36, 90); strip.say('held: all seams, wave after wave'); yield from let_out(c, me, 3, L); B.hidden or B.wreck(2.6, 20, 1); leave(c); yield from home(c, me, 60)
    return film(c, g(), 460)
@scene(3)
def b_fight(L):
    c, me, st, fire = pair(L); a = Foe(c, 86, 80); b = Foe(c, 108, 72); d = Foe(c, 114, 90); B = Foe(c, 600, 80, big=True)
    def g():
        yield from enter(c, a, b, d); strip.tap('light'); strip.say('a claw, and then he lets it go'); yield from swat(c, me); yield from went(c, me, fire, 116); strip.say('one press, two dragons'); yield from twice(c, me, fire); strip.say('he goes up, it goes down'); yield from mirrored(c, me, fire, 10, -10); strip.say('home through all of them'); fire.y = me.y; yield from came(c, me, fire, L)
        B.x, B.y = 104, 81; yield from home(c, me, 44); yield from enter(c, B, n=20); yield from slam(c, B, me); strip.say('held: the great one, over the big one'); yield from went(c, me, fire, 112, 3); strip.say('held again: he goes to his fire'); yield from joined(c, me, fire, L); B.hidden or B.wreck(2.6, 20, -1); strip.stick(-1); yield from me.go(44 - me.x, run=True); yield from me.turn('right'); strip.stick()
    return film(c, g(), 460)
@scene(3)
def c_fight(L):
    c, me, st = start(L, 40, 80); a = Foe(c, 86, 76); b = Foe(c, 104, 86); B = Foe(c, 600, 80, big=True); H = [Foe(c, 600, 80) for _ in range(3)]
    def g():
        yield from enter(c, a, b); strip.say('a fire before them'); yield from kindle(c, me, L, 90, v=.6); strip.say('through it, and round'); yield from round_them(c, me, 160); strip.say('a fire behind them'); O = yield from kindle(c, me, L, v=.6); yield from blow_on(c, me, O); yield from me.stand(12); strip.stick(-1); yield from me.go(100 - me.x); strip.stick(); B.x, B.y = 54, 82
        for f, p in zip(H, ((146, 78), (156, 92), (36, 92))): f.x, f.y = p
        yield from enter(c, B, *H, n=22); yield from slam(c, B, me); strip.say('they stand all round him: good'); yield from closing(c, me, 3, L); B.hidden or B.wreck(2.6, 20, -1); yield from me.stand(8); leave(c); yield from home(c, me, 40)
    return film(c, g(), 460)
