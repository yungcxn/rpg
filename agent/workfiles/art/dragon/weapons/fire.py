# fire.py: chapter 7, his fire: a He Takes the Warmth, b My Fire Went Without Me, c Two Fires. fire_kit.py holds what they share
from fire_kit import *
SCENES, LEVELS = {}, {}
def clear(c):                                       # the last deed is done: the turf greens, the pieces go, who is left walks off
    if not hasattr(c, 'heal'): c.heal = c.t; leave(c, 4.5)
    for p in c.pieces: p.rest = min(p.rest, p.lie + 3 + int(12 * noise2(int(p.x), int(p.y), 4)))
def film(c, g, n=345):
    end = []
    def whole():
        yield from g; m = 0
        while m < 60 and (c.t - getattr(c, 'heal', c.t) < 22 or not c.me.calm or any(not f.hidden and -15 < f.x < W + 15 for f in c.foes) or m < 5 and any(p.lie <= p.rest and -4 < p.x < W + 4 and p.y < H + 4 for p in c.pieces)): clear(c); m += 1; yield
        yield from c.me.stand(3); c.pieces[:] = [p for p in c.pieces if not (-4 < p.x < W + 4)]; c.me.i = -4; c.me.stove.off = -4 - c.t; yield from wait(4); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
def both(*G):                                       # on the same frame
    G = list(G)
    while G:
        for g in G[:]:
            try: next(g)
            except StopIteration: G.remove(g)
        if G: yield
def come(c, P, n=24):                              # {foe: place}: they come from the edge while he acts, never seen at their place before
    for f, (x, y) in P.items(): f.x, f.y = x, y
    g = enter(c, *P, n=n); next(g); c.go(g)
def nip(c, f, me):                                  # a crab strikes: in, contact, back
    w = 1 if me.x > f.x else -1; f.held_ = True; f.dir = 'right' if w > 0 else 'left'
    for i in range(5): f.x -= .8 * w; yield
    for i in range(2): f.x += 6 * w; yield
    if abs(f.x - me.x) < 36: me.struck(w, .8)
    for i in range(6): f.x -= 1.6 * w; yield
    f.held_ = False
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
    for f in F: colder(f); haze(c, f, me, 12, len(HITS)); frost(c, f.x, f.y + 1, 13, 5, 60, len(HITS)); f.held_ = False
    yield from me.play(Key(dict(chest=(-1, 0), head=(-1, -5), hot=1), 7, -lunge * .5, 'both')); F and st.warm(len(F)); st.swell = .4 if F else 0; yield from me.play(Key(dict(hot=1), 4, how='both')); st.swell = 0; return F
def breathe_in(c, me, n, reach=62, stages=0, rx=30, walk=0, every=18):
    """light held: his breast opens, warmth comes to him out of all before him, the grass behind it goes stiff"""
    st = me.stove; strip.press('light'); yield from me.play(Key(dict(hip=(-1, 1), chest=(-2, -1), head=(0, 1), grin=1, wing=.6, tail=.4, mane=.4), 7, how='both')); frost(c, me.x + (24 + rx) * me.f, me.y + 1, rx, 14, n + 46, 3, me.f, n * .6); F = [f for f in ahead(c, reach, 16)]
    if walk: strip.stick(me.f); c.go(me.go(walk * me.f, hold=dict(grin=1, head=(1, 1), wing=.4, mane=.4), speed=.6))
    for i in range(n):
        if i % 9 == 0:
            for j, f in enumerate(F): not f.hidden and haze(c, f, me, 15, i + j * 7, .8)
        if i % every == every - 2:
            for f in F: colder(f); f.hits += 1
            st.warm(1)
        if not walk: k = math.sin(i * .5); me.m = {**me.m, 'chest': (-2 + .7 * k, -1 - .7 * k), 'head': (.8 * k, 1 + .5 * k), 'flap': 2 * math.sin(i * .35)}
        st.open = min(1, i / 8); st.swell = .2 + .2 * math.sin(i * .5); yield
    strip.let('light'); walk and strip.stick(); st.open = st.swell = 0; yield from me.settle(6)
def rimed(c, f):                                    # the last warmth is out of it: it falls to rime where it stands
    if not f.hidden: f.hit(.3, stun=3, size=.4, scrap=False); steam(c, f.x, f.y, 6, 5, 6, .5); spikes(c, f.x, f.y + 1, 7, .8, 'WWyb', 8, 7); frost(c, f.x, f.y + 1, 15, 6, 50, 5, slow=4); f.wreck(1.1, 14)
def cracked(c, f, way, lv, power=1.):               # the fire in a cold body: it goes to pieces, steam stands where it was
    n = f.cold; f.hit(1.2 * way, stun=20, size=.8, scrap=False); spikes(c, f.x, f.y + 1, f.high, (.85 + .12 * lv) * power * (1.3 if f.big else 1), ('WWsor', 'WWsor', 'WWWso')[lv - 1], 7 + lv, 8); c.burst('W', f.x, f.y + 1, f.high, 9 + 3 * lv, 3, lift=1.8, shape='shard', rest=36, streak=0, life=26); c.burst('y', f.x, f.y + 1, f.high, 8, 2.4, lift=2.2, shape='shard', rest=30, streak=0, life=26)
    steam(c, f.x, f.y, 8, 5 + lv, 6 + lv); burnt(c, f.x, f.y, 12 + 2 * lv, 5); c.jolt = max(c.jolt, 3); f.cold = 0
    if f.big: f.tint = None; f.speed = f.own
    else: f.wreck(2.2, 12, .8 * way)
def give(c, me, lv, empty=False):
    """the heavy: he rears, all seams run down into the one paw and it comes down on the one before him"""
    st = me.stove; n = st.n; strip.tap('heavy'); yield from me.play(Key(dict(hip=(-3, 2), chest=(-4, -5), head=(-5, -4), fn=(4, 13), wing=.7, tail=.5, mane=.6, hot=2 if n else 0), 9, how='both')); st.swell = .5 if n else 0; yield from me.play(Key(dict(hip=(-3, 2), chest=(-4, -6), head=(-5, -5), fn=(5, 15), wing=.8, tail=.6, mane=.7, hot=2 if n else 0), 3)); me.smear_on()
    yield from me.play(Key(dict(hip=(3, 1), chest=(5, 3), head=(6, 6), fn=(15, 3), wing=-.5, tail=-.4, mane=-.3, grin=1), 3, 9, 'into')); F = ahead(c, 38 + 2 * lv, 9)[:1]; x, y = me.x + 27 * me.f, me.y; cold = [f for f in F if getattr(f, 'cold', 0) >= 2]
    if n: st.cool(0) if False else None; st.cool(); st.swell = 0; c.stop = 2; c.burst('ember', x, y + 1, 6, 8 + 3 * n, 3, 0 if me.f > 0 else 180, 120, lift=1.6, life=24)
    for f in F:
        if n and getattr(f, 'cold', 0) >= 2: cracked(c, f, me.f, lv)
        elif n: f.hit(2 * me.f, stun=26, size=1); f.tint = None; f.cold = 0; spikes(c, f.x, f.y + 1, f.high, .8, 'Wsor', 7, 7); f.burns = c.t + 40; aflame(c, f, 40)
        else: f.hit(3.2 * me.f, stun=16, size=.5, scrap=False); c.puff_dust(x, y, 9, me.f, 1, 14)
    n and F and flames(c, F[0].x, F[0].y + 1, 8 + n, 9 + 2 * n, 30, lv, 3); yield from me.play(Key(dict(hip=(3, 1), chest=(5, 4), head=(5, 6), fn=(14, 0), wing=-.4, tail=-.3), 4)); me.smear_off(); yield from me.play(Key({}, 11, -6, 'both')); return cold
def aflame(c, f, n):                                # burn on a foe: fire on its back, its own frames under it
    t0 = c.t; c.each.append(lambda sc, t: t - t0 < n and not f.hidden and sc.put(Cell(burn(clump(7, 13, 9), t, 9, 'sor', max(0, (t - t0) / n * 1.4 - .4)), True), f.x, f.y, lift=f.lift + 8, shadow=False, z=3))
def let_out(c, me, stages, lv, last=None):
    """the heavy held: he gathers all over the ground, every stage one wave more; let go they run out one after another"""
    st = me.stove; strip.press('heavy', stages); yield from me.play(Key(dict(hip=(-2, 3), chest=(-2, 4), head=(-2, 5), wing=-.8, tail=-.4, mane=-.2, hot=1), 8, how='both'))
    for k in range(stages):
        strip.stage(k + 1); c.burst('ember', me.x, me.y, 4, 9, 1.6, lift=1.4)
        for i in range(9 if k < stages - 1 else 11): s_ = (k + 1) / stages; me.m = {**me.m, 'chest': (-2, 4 + s_ * 1.2 * math.sin(i * 1.3)), 'mane': -.2 + s_ * (.6 + .3 * math.sin(i * .8)), 'flap': 2.5 * s_ * math.sin(i)}; me.tremble = k == stages - 1; st.swell = .3 + .35 * s_; st.open = s_; yield
    strip.let('heavy'); me.tremble = 0; R = (40, 60, 78)
    def lands(f):
        if getattr(f, 'cold', 0) >= 2: cracked(c, f, 1 if f.x > me.x else -1, lv)
        elif not f.hidden: f.hit(2.4 if f.x > me.x else -2.4, stun=20, size=.7); f.tint = None; aflame(c, f, 34)
    yield from me.play(Key(dict(hip=(0, -1), chest=(1, -5), head=(0, -7), grin=1, wing=1, tail=1, mane=1.2, hot=2), 3, how='snap')); pyre(c, me.x - 3 * me.f, me.y - 2, 27 + 2 * lv, 40 + 5 * lv, lv, 17, z=-9); c.stop = 2; c.jolt = 5; st.lit = [min(1, v) if i not in [q for _, q in st.wait] else 1. for i, v in enumerate(st.lit)]; st.wait = []
    for k in range(stages):
        ring(c, me.x, me.y + 1, 14, R[k] + 4 * (stages < 3), 10 + 3 * k, (9, 12, 15)[k] + lv, lv, 7, lands, tones=(('sor', 'sor', 'Wsor')[lv - 1], ('sor', 'Wsor', 'Wsor')[lv - 1], ('Wsor', 'Wsor', 'WWso')[lv - 1])[k], arcs=(5, 6, 7)[k], tall=lambda f: getattr(f, 'cold', 0) >= 2); on = [i for i, v in enumerate(st.lit) if v > .5]
        for i in on[:math.ceil(len(on) / (stages - k))]: st.lit[i] = 0.
        for i in range(9): me.m = {**me.m, 'chest': (1, -5 + 2 * math.sin(i * .7)), 'flap': -5 * math.sin(i * .7)}; yield
    last and last(); st.swell = st.open = 0; [flames(c, me.x + a, me.y + b, 5, 9, 26, lv) for a, b in ((-34, 6), (30, 9), (22, -9), (-20, -10))]; clear(c); yield from me.play(Key(dict(chest=(0, 3), head=(1, 5), hot=0), 6, how='both')); me.calm = True
SEAMS = {1: 3, 2: 4, 3: 5}
@scene(1)
def a_rule(L):
    c, me, st = start(L, 52, 80, SEAMS[L]); st.on = .4; a = Foe(c, 94, 81); b = Foe(c, 118, 81)
    def g():
        strip.say('his seams are dark: he has no warmth'); b.x = 260; yield from enter(c, a, n=20); strip.say('a bite takes it: the foe turns blue, slow')
        for i in range(2): yield from bite(c, me, lunge=5)
        strip.say('heavy gives it all: a cold one cracks'); yield from give(c, me, L); strip.say('nothing taken, nothing to give: a shove'); b.x = me.x + 41; yield from enter(c, b, n=14); yield from give(c, me, L); leave(c); yield from home(c, me, 52)
    return film(c, g())
def home(c, me, x, y=80):                           # backward to where the clip began
    clear(c)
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
                if not f.hidden: rimed(c, f); yield from me.stand(5)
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
    c, me, st = start(L, (58, 58, 92)[L - 1], 80, SEAMS[L]); st.on = .4; P = {1: ((103, 80), (118, 88)), 2: ((104, 80), (130, 73), (128, 91)), 3: ((138, 80), (162, 73), (166, 90), (48, 84), (30, 76))}[L]; F = [Foe(c, *p) for p in P]
    def g():
        strip.say('first he fills his seams'); yield from enter(c, *F, n=24 if L < 3 else 18); yield from breathe_in(c, me, 24 if L < 3 else 16, 100, every=11 if L < 3 else 7); strip.say(('heavy: all of it into one cold body', 'its shards chill who stands behind it', 'from cold to cold his fire runs on')[L - 1]); hit = yield from give(c, me, L)
        if L == 1: yield from breathe_in(c, me, 14, 100, every=8)
        if L > 1 and hit: yield from flung(c, hit[0], F[1:3], L, L == 2); yield from me.stand(4 if L == 2 else 1)
        if L == 2: F[1].speed = F[2].speed = .5; F[1].way = lambda: (me.x + 44, 76); F[2].way = lambda: (me.x + 58, 90); yield from wait(4)
        if L == 3: strip.stick(-1); yield from me.turn('left'); strip.stick(); yield from breathe_in(c, me, 11, 90, every=5)
        strip.say('held: wave after wave, each one wider'); yield from let_out(c, me, 2 if L == 1 else 3, L); clear(c); L == 3 and (yield from me.turn('right')); yield from home(c, me, 58 if L < 3 else 92)
    return film(c, g())
def slam(c, b, me):                                 # the banger strikes: the game's own frame, moved
    for i in range(9): b.x -= .5 * b.f; b.shake = i > 4; yield
    b.shake = 0
    for i in range(3): b.x += 5 * b.f; yield
    if abs(b.x - me.x) < 48 and abs(b.y - me.y) < 14: me.struck(b.f, 1.6); me.x += 3 * b.f; spikes(c, (b.x + me.x) / 2 + 4 * b.f, me.y + 1, 15, .6, 'Wyb', life=5); c.dust(b.x + 12 * b.f, b.y, 8, b.f); c.jolt = 3
    for i in range(6): b.x -= 1.2 * b.f; yield
@scene(2)
def a_big(L):
    c, me, st = start(L, 58, 80, SEAMS[L]); st.on = .4; b = Foe(c, 106, 81, big=True)
    def g():
        strip.say('a big one takes three bites to go cold'); yield from enter(c, b, n=24); yield from bite(c, me, lunge=5); yield from slam(c, b, me); yield from bite(c, me, lunge=5); yield from bite(c, me, lunge=5); strip.say('and none cracks like it'); yield from give(c, me, L)
        ring(c, b.x, b.y, 6, 44, 9, 10, 2, 7, arcs=5); [rag(c, b.x + a, b.y - 1, u, z_, 34, v, wait=w, z=-2) for a, u, z_, v, w in ((-9, 14, 15, .4, 0), (7, 22, 19, .8, 2), (0, 36, 12, .6, 7))]; b.stunned = 14; yield from wait(12); b.wreck(2.6, 20, .8 * me.f); c.jolt = 5; c.stop = 2; yield from me.stand(10); yield from home(c, me, 58)
    return film(c, g())
# b: my fire went without me
def reachof(c, who, r, dy=11): return [f for f in c.foes if not f.hidden and -4 <= (f.x - who.x) * who.f <= r + f.w * .6 and abs(f.y - who.y) <= dy]
def swat(c, who, far=0, hard=1.0):                  # one claw, for him or for his fire: flame on it
    lv = who.level; yield from who.play(Key(dict(hip=(-2, 1), chest=(-3, -1), head=(-2, -3), fn=(-2, 11), wing=.4, tail=.3, hot=1), 6, how='both'), Key(dict(hip=(2, 1), chest=(4, 2), head=(4, 3), fn=(14, 6), wing=-.4, tail=-.3, hot=2, grin=1), 2, 6, 'line')); x = who.x + 24 * who.f
    for f in reachof(c, who, 36 + 3 * lv): f.hit(1.8 * hard * who.f, up=1.4 * hard, stun=16, size=.8); f.vx *= getattr(f, 'at_', -9) != c.t; f.at_ = c.t; spikes(c, f.x - 5 * who.f, f.y + 1, f.high, .7, 'Wsor', 7, 6)
    flames(c, x, who.y + 2, 9, 8 + 3 * lv, 20, lv, 3); yield from who.play(Key(dict(hip=(2, 1), chest=(4, 3), head=(4, 4), fn=(13, 0), wing=-.3, hot=2), 3), Key(who.rest, 9, -6, 'both')); who.calm = True
def runs(c, fire, far, lv, hard=1.0, n=None):       # his fire goes through all of them
    seen = set(); g = fire.go(far, run=True, speed=1.5 if fire.great else 1.35)
    for _ in g:
        for f in c.foes:
            if f not in seen and not f.hidden and abs(f.x - fire.x) < 20 and abs(f.y - fire.y) < 15 + 6 * fire.great: seen.add(f); f.hit(1.6 * fire.f * hard, up=2.6 * hard, stun=24, size=1); spikes(c, f.x, f.y + 1, f.high, .9 * hard, 'WWsor', 8, 7); aflame(c, f, 30); hard > 1.2 and not f.big and f.wreck(2, 12, fire.f)
        yield
    fire.great or (yield from fire.settle(4))
def went(c, me, fire, far, stages=0):
    """heavy: it leaves him in his own shape; he stays behind, black"""
    st = me.stove; strip.press('heavy', stages) if stages else strip.tap('heavy'); yield from me.play(Key(dict(hip=(-3, 2), chest=(-4, 2), head=(-6, 1), wing=-.5, tail=.4, mane=.4, hot=2), 8, how='both')); lv = me.level
    fire.x, fire.y, fire.dir = me.x, me.y, me.dir; fire.m = dict(me.m); fire.calm = False
    for k in range(stages):
        strip.stage(k + 1); q = (k + 1) / stages; fire.hidden = False
        for i in range(8 if stages < 3 else 7): fire.great = lerp((k) / stages, q, min(1, i / 5)) * (1 if lv > 1 else .8); fire.fade = .75 - .55 * q; st.swell = .5 * q; st.open = q; me.m = {**me.m, 'chest': (-4, 2 + q * math.sin(i * 1.4))}; fire.m = dict(me.m); fire.x, fire.y = me.x - 2 * me.f, me.y - 1; yield
    stages and strip.let('heavy'); fire.hidden = False; fire.fade = .15; st.on = 0; st.swell = st.open = 0; me.tint = COAL; c.stop = 2 if stages else 0; steam(c, me.x, me.y, 14, 5, 6, ramp='uwwk', vu=.6); flames(c, me.x + 8 * me.f, me.y + 2, 14, 10, 18, lv, 3); fire.fade = 0.
    c.go(me_back(me)); yield from runs(c, fire, far * me.f, lv, 1.5 if stages else 1.0); between(c, me, fire); fire.great *= .5 * (lv > 1); yield from fire.turn('left' if fire.x > me.x else 'right'); fire.calm = True
def between(c, me, fire):                           # who was run over gets up again in the middle of the two
    m = (me.x + fire.x) / 2; F = [f for f in c.foes if not f.hidden and abs(f.x - m) < 70]
    for i, f in enumerate(F): f.stunned = min(f.stunned, 10); f.speed = max(f.speed, 1.7); to = (m + (0, 5, -5)[i % 3] * (len(F) > 1), me.y + ((1,), (-7, 8), (-8, 1, 10))[min(2, len(F) - 1)][i % 3]); f.way = lambda to=to: to
def me_back(me): yield from me.play(Key(dict(hip=(-2, 2), chest=(-3, 4), head=(-3, 7), wing=-.6, tail=-.3, grin=1), 5), Key(dict(chest=(0, 2), head=(0, 4), wing=-.2, tail=-.2), 14, how='both')); me.settle and (yield from me.settle(6))
def merged(c, me, fire, lv, big=False):             # it goes into the crust: his fire is drawn in, then runs through him from the tail to the brow
    me.calm = False; c.jolt = 3; c.go(fire.gone(7)); st = me.stove; yield from me.play(Key(dict(hip=(-2, 2), chest=(-3, 3), head=(-3, 5), wing=-.5, tail=-.2), 4)); me.tint = None; me.ash = 0.; st.on = .3
    c.go(me.play(Key(dict(hip=(0, 0), chest=(0, -4), head=(-2, -6), wing=1, tail=.8, mane=1, hot=2, grin=1), 9, how='into')))
    for i in range(10): me.ash = (i + 1) / 10; st.on = .3 + .07 * i; x, y, u = me.x + me.f * lerp(-24, 22, me.ash), me.y, 16; i % 2 == 0 and c.burst('ember', x, y + 1, u, 3, 1.4, 90, 80, lift=1.4, life=18); yield
    me.ash = None; st.on = 1.; st.swell = .8; yield from me.play(Key(dict(chest=(0, -3), head=(-1, -5), wing=.9, tail=.7, mane=.9, hot=2, grin=1), 4)); st.swell = 0; yield from me.settle(6)
def came(c, me, fire, lv, then=None):                 # heavy again: home through everyone between
    fire.y = me.y if abs(fire.y - me.y) < 3 else fire.y; strip.tap('heavy'); c.go(me.play(Key(dict(hip=(-1, 1), chest=(-2, 1), head=(-2, -4), grin=1, wing=.5), 8, how='both'))); fire.dir = 'left' if me.x < fire.x else 'right'; yield from fire.play(Key(dict(hip=(-3, 2), chest=(-4, 1), head=(-3, 2), wing=-.6), 6, how='both')); yield from runs(c, fire, me.x - fire.x - 8 * (1 if me.x > fire.x else -1), lv, 1.3); then and then(); yield from merged(c, me, fire, lv)
def joined(c, me, fire, lv):                        # held while it is out: he goes to it, they are one there
    strip.press('heavy', 1); fire.dir = 'left' if me.x < fire.x else 'right'; yield from me.play(Key(dict(hip=(-3, 2), chest=(-4, 2), head=(-4, 3), wing=-.6), 8, how='both')); strip.stage(1); fire.great = .5; yield from me.play(Key(dict(hip=(-3, 2), chest=(-4, 3), head=(-4, 4), wing=-.7), 8, how='both')); strip.let('heavy')
    seen = set()
    for _ in me.go(fire.x - me.x - 10 * me.f, run=True, speed=1.25):
        for f in reachof(c, me, 20, 13):
            if f not in seen: seen.add(f); f.hit(2 * me.f, up=2, stun=26)
        yield
    x, y = fire.x, fire.y; me.x, me.y = x, y; c.stop = 3; c.flash = 1; pyre(c, x, y - 3, 46, 94, 3, 40, z=-8); ring(c, x, y + 1, 12, 74, 14, 13, 3, 7, lambda f: (f.hit(3 if f.x > x else -3, up=3, stun=30), (not f.big or hasattr(f, 'last')) and f.wreck(2.4, 5 + 9 * f.big, 1 if f.x > x else -1))); c.jolt = 6; yield from merged(c, me, fire, lv)
def pair(L, x=44, y=80): c, me, st = start(L, x, y); return c, me, st, Blaze(c, me, x, y)
def mirrored(c, me, fire, dx, dy=0):                # light held: he walks, it walks as in a mirror, whom they brush is burnt
    strip.press('light'); strip.stick((dx > 0) - (dx < 0), (dy > 0) - (dy < 0)); fire.dir = 'left' if me.x < fire.x else 'right'; seen = {}
    c.go(fire.go(-dx, -dy, turn=False)); i = 0
    for _ in me.go(dx, dy, speed=1., hold=dict(grin=1), turn=False):
        for f in reachof(c, fire, 26, 14) + reachof(c, me, 26, 10):
            if c.t - seen.get(f, -99) > 14: seen[f] = c.t; w = fire if abs(f.x - fire.x) < abs(f.x - me.x) else me; f.hit(1.1 * w.f, stun=14, size=.6); spikes(c, f.x - 6 * w.f, f.y + 1, f.high, .6, 'Wsor', 6, 5)
        yield
    strip.let('light'); strip.stick(); fire.calm = True; yield from me.settle(6)
def twice(c, me, fire): strip.tap('light'); yield from both(swat(c, fire), swat(c, me))
@scene(1)
def b_rule(L):
    c, me, st, fire = pair(L, 60); a = Foe(c, 99, 80)
    def g(): yield from enter(c, a, n=26); strip.say('heavy: his fire goes, he stays behind black'); yield from went(c, me, fire, 78); yield from me.stand(6); strip.say('light: both strike, from both its sides'); yield from twice(c, me, fire); strip.say('heavy again: home, through who is between'); a.stunned = 40; yield from came(c, me, fire, L); a.wreck(1.8, 12, -1); yield from home(c, me, 60)
    return film(c, g())
@scene()
def b_light(L):
    c, me, st, fire = pair(L, 60, (80, 78, 76)[L - 1]); y0 = me.y; P = {1: ((99, 81),), 2: ((97, 73), (106, 88)), 3: ((95, 70), (106, 78), (97, 88))}[L]; F = [Foe(c, *p) for p in P]
    def g():
        yield from enter(c, *F, n=24); strip.say('a claw with flame on it'); strip.tap('light'); yield from swat(c, me); yield from went(c, me, fire, 80); yield from me.stand(8); strip.say('his fire is out: one press, two claws'); yield from twice(c, me, fire)
        strip.say(('held: he steps in, and it steps in', 'held: he goes up, it goes down', 'held: round them, he and his fire')[L - 1])
        for dx, dy in (((9, 0),), ((3, -14),), ((2, -13), (-2, 24)))[L - 1]: yield from mirrored(c, me, fire, dx, dy)
        if L > 1: yield from both(back(me, y0), back(fire, y0))
        for f in F: f.stunned = 30; f.y += (me.y - f.y) * (abs(f.y - me.y) > 9) * .3
        yield from twice(c, me, fire); L == 3 and [f.hit(0, up=4.6, stun=30, scrap=False) for f in F]; yield from wait(9 if L == 3 else 0); [f.wreck(1.8, 12 if L < 3 else 5) for f in F if not f.hidden]; strip.say('it burns down, and grows back in him'); yield from wait(6 if L < 3 else 1); yield from merged(c, me, fire, L); yield from home(c, me, 60, y0)
    return film(c, g())
def scorched(c, H):
    yield from wait(9)
    for f in H: spikes(c, f.x, f.y + 1, 4, .5, 'sor', 6, 5); aflame(c, f, 44); f.flash = 2; HITS.append((len(c.sc.frames), 'small', c.foes.index(f))); yield from wait(4)
def back(w, y): yield from w.go(0, y - w.y, turn=False) if abs(y - w.y) > 1 else wait(1); w.y = y; w.calm = True
@scene()
def b_heavy(L):
    c, me, st, fire = pair(L, 60 if L < 3 else 40); F = [Foe(c, *p) for p in {1: ((99, 80),), 2: ((96, 75), (106, 88)), 3: ((78, 79), (86, 70), (96, 90))}[L]]; h = Foe(c, 152, 74); H = [Foe(c, 600, 80) for _ in range(L)]
    def g():
        far = 72 if L < 3 else 76
        if L < 3:
            h.x = 600; yield from enter(c, *F, n=22); strip.say(('his fire runs on ahead of him', 'where it ran, the grass burns on')[L - 1]); yield from went(c, me, fire, far); strip.say('again: it comes home'); yield from came(c, me, fire, L)
            come(c, dict(zip(H, ((99, 80),) if L == 1 else ((97, 74), (108, 88)))), 22); L == 2 and c.go(scorched(c, H)); strip.say('held: it swells out of him, a great one')
            yield from went(c, me, fire, far, 2 if L == 1 else 3); yield from came(c, me, fire, L)
        else:
            H[0].x, H[0].y = 158, 90; yield from enter(c, *F, h, H[0], n=24); strip.say('held: it swells out of him, white hot'); yield from went(c, me, fire, far, 3); strip.say('he is only a crust, his fire has them'); yield from me.stand(16); yield from twice(c, me, fire); strip.say('held while it is out: he goes to it'); yield from joined(c, me, fire, L); clear(c); strip.stick(-1); yield from me.go(40 - me.x, run=True); yield from me.turn('right'); strip.stick()
        yield from home(c, me, 60 if L < 3 else 40)
    return film(c, g())
@scene(2)
def b_big(L):
    c, me, st, fire = pair(L, 56); b = Foe(c, 98, 81, big=True)
    def g():
        yield from enter(c, b, n=24); strip.say('a big one: his fire goes through, behind it'); yield from went(c, me, fire, 86); b.x = min(b.x, 100); yield from slam(c, b, me); strip.say('now it is struck from both its sides')
        for i in range(2): yield from twice(c, me, fire)
        yield from mirrored(c, me, fire, 6); strip.say('and the way home goes through it'); b.stunned = 60; yield from came(c, me, fire, L, lambda: (b.wreck(2.4, 20, -1), setattr(c, 'jolt', 6))); yield from home(c, me, 56)
    return film(c, g())
# c: two fires
def meet(c, lv, F=None):
    def go(x, y):                                   # the air goes up where they meet, with all who are there
        pyre(c, x, y - 2, (25, 30, 36)[lv - 1], (58, 74, 92)[lv - 1], lv, 30 + 3 * lv, z=-7); c.go(blackened(c.me, x, 30 + 6 * lv)); flames(c, x - 9, y + 9, 8, 9, 22, lv, 3); flames(c, x + 12, y + 7, 5, 6, 17, lv, 3); ring(c, x, y + 1, 8, 30 + 4 * lv, 9, 6 + lv, lv, 6, arcs=4); c.jolt = 5; burnt(c, x, y, 20, 9, 70); c.stop = 2
        for i in range(8 + 3 * lv): c.bit(x + random.uniform(-9, 9), y + random.uniform(-3, 5), random.uniform(4, 40), random.uniform(-1, 1), 0, random.uniform(1.6, 3), .05, 30, 'Wsoor', streak=5)
        for f in c.foes:
            if not f.hidden and abs(f.x - x) < 24 and abs(f.y - y) < 20:
                if f.big: c.go(ground_down(f, x))
                else: c.go(taken_up(c, f, x))
    return go
def blackened(me, x, wide, n=17):                   # he is black before the great fire while it stands high
    if me.tint is None and abs(me.x - x) < wide:
        yield from wait(3); me.tint = COAL; yield from wait(n)
        if me.tint is COAL: me.tint = None
def ground_down(f, x):
    w = 1 if f.x > x else -1; f.x = max(min(f.x, x + 9), x - 9)
    for i in range(3): f.hit(.4 * (1 if f.x > x else -1), stun=26, size=1.2); yield from wait(7)
CHAR = [None, dict(W='s', y='o', o='r', s='o', b='u', n='w', u='w'), dict(W='o', y='r', o='w', s='r', b='w', n='k', u='k', r='w')]      # it burns black as it rises
def taken_up(c, f, x):
    f.hit(0, stun=60, size=.8); f.grip = True; x0, l0 = f.x, f.lift
    for i in range(15): k = EASE['out']((i + 1) / 15); f.x = lerp(x0, x, k * .6) + 4 * math.sin(i * .9) * k; f.lift = l0 + 44 * k; f.dir = 'left' if i // 3 % 2 else 'right'; f.tint = CHAR[min(2, i // 5)]; yield
    f.grip = None; f.tint = None; rag(c, f.x, f.y, f.lift + 8, 9, 14, .6, 'sor', z=3); shatter(c, f, 5, 2.0, None, 1.6, 26, 3, 0); c.burst('ember', f.x, f.y, f.lift + 8, 12, 2.2, lift=1.5, life=22)
def kindle(c, me, lv, far=72, both=False, high=0, v=.75, horns=0):
    """light: he strikes a low front of fire off the ground, it creeps away from his paws"""
    strip.tap('light'); yield from me.play(Key(dict(hip=(-2, 1), chest=(-3, -3), head=(-3, -2), fn=(3, 12), wing=.4, tail=.4, mane=.4, hot=1.5), 7, how='both'), me.smear_on, Key(dict(hip=(2, 1), chest=(4, 4), head=(4, 7), fn=(15, 1), wing=-.4, tail=-.3, hot=2, grin=1), 2, 4, 'line')); x = me.x + 25 * me.f; c.burst('spark', x, me.y + 1, 2, 9, 2.4, 0 if me.f > 0 else 180, 100, lift=1.2, life=14); spikes(c, x, me.y + 1, 3, .7, 'Wsor', 7, 5, fl=.6); O = Front(c, x + 2 * me.f, me.y, me.f, 14 + 2 * lv, v, 6 + lv + high, meet(c, lv), far, horns=horns)
    if both: Front(c, me.x - 24 * me.f, me.y, -me.f, 14 + 2 * lv, v, 6 + lv, meet(c, lv), far)
    yield from me.play(Key(dict(hip=(2, 1), chest=(4, 5), head=(4, 7), fn=(14, 0), wing=-.3, hot=2), 3)); me.smear_off(); yield from me.play(Key({}, 9, -3, 'both')); return O
def blow_on(c, me, O, n=26):                        # light held: he blows on the nearest, it runs
    strip.press('light'); yield from me.play(Key(dict(hip=(-2, 1), chest=(-3, -2), head=(-4, -4), wing=.5, mane=.5), 6, how='both'), Key(dict(hip=(1, 1), chest=(2, 2), head=(4, 5), grin=1, wing=-.5, mane=-.2, hot=1), 3))
    for i in range(n):
        O.rush = min(1.3, O.rush + .22); x, y, up = me.world(me.spot('jaws')); me.m = {**me.m, 'chest': (2 + .8 * math.sin(i), 2)}
        if i % 2 == 0: c.bit(x + 2 * me.f, y + random.uniform(-6, 6), up - 2, 4.6 * me.f, random.uniform(-.8, .8), -.35, 0, 11, 'Wyy' if i % 4 else 'soo', streak=8)
        if O.dead is not None: break
        yield
    strip.let('light'); yield from me.settle(7)
def wings_turn(c, me, O, way=None, then=None):                 # heavy: one beat of both wings turns the front round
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
    then(O) if then else O.dead is None and O.turn(w)
    yield from me.play(Key(dict(hip=(1, 2), chest=(3, 4), head=(5, 5), wing=-1, flap=5, tail=-.4), 4), Key({}, 10, -5, 'both'))
def closing(c, me, stages, lv):
    """heavy held: he turns once with fire at his jaws, a ring starts at its edge and closes on the middle; he does not burn"""
    strip.press('heavy', stages); yield from me.play(Key(dict(hip=(-1, 3), chest=(-1, 4), head=(-2, 6), wing=-.8, tail=-.3, hot=1), 7, how='both')); R = (42, 64, 86); me.calm = False
    for k in range(stages):
        strip.stage(k + 1)
        for i in range(9):
            if k == 0 and i % 3 == 0: me.dir = ('down', 'left', 'up')[i // 3]
            a = math.tau * (i / 9) * .5 + k; x, y = me.x + math.cos(a) * R[k], me.y + math.sin(a) * R[k] * .42; me.stove.swell = .5 * (k + 1) / stages; me.m = {**me.m, 'chest': (-1, 4 + math.sin(i * 1.5)), 'grin': 1.}
            q = noise2(i, k, 21); q2 = noise2(i, k + 5, 21); last = 10 + 9 * (stages - k) - i
            for u, (X, Y) in ((q, (x, y)), (q2, (2 * me.x - x, 2 * me.y - y))): u > .34 and 8 < X < 192 and 52 < Y + 5 < 106 and flames(c, X + 5 * u, Y + 5 * (u - .6), 3 + 7 * (u - .3), (4 + 13 * (u - .3)) * (.9 + .12 * lv) * (1.12 - .22 * math.cos(a)), round(last * (.75 + .3 * u)), lv)
            yield
        me.dir = 'right'
    strip.let('heavy'); r = R[stages - 1]; pulled = set()
    def drives(f): f.hit((1.9 if f.x < me.x else -1.9), stun=16, size=.6); aflame(c, f, 24)
    c.go(me.play(Key(dict(hip=(0, 2), chest=(0, 4), head=(0, 7), wing=-1, tail=-.2, hot=2), 14, how='both'))); ring(c, me.x, me.y + 1, r, 14, 18, 12 + 2 * lv, lv, 3, drives, how='both')
    for i in range(18):
        rr = lerp(r, 14, EASE['both']((i + 1) / 18))
        for f in c.foes:
            q = math.hypot(f.x - me.x, (f.y - me.y) / .42)
            if not f.hidden and q > rr and q < r + 14: s_ = max(.0, rr / max(q, 1)) if rr > 24 else 1; f.x = lerp(me.x, f.x, s_) if abs(f.x - me.x) > 20 else f.x; f.y = lerp(me.y, f.y, s_)
        yield
    pyre(c, me.x, me.y - 4, (38, 44, 50)[lv - 1], (62, 80, 96)[lv - 1], lv, 32 + 2 * lv, z=-9); ring(c, me.x, me.y + 1, 14, 52, 9, 10, lv, 8); c.jolt = 6; c.stop = 3; me.tint = COAL
    if lv == 3: c.flash = 1
    for f in c.foes:
        if not f.hidden and abs(f.x - me.x) < 40 and abs(f.y - me.y) < 24:
            if f.big: c.go(ground_down(f, me.x + (26 if f.x > me.x else -26)))
            else: c.go(taken_up(c, f, me.x + (14 if f.x > me.x else -14)))
    yield from me.play(Key(dict(hip=(0, 0), chest=(0, -5), head=(0, -8), wing=1, tail=1, mane=1.2, hot=2, grin=1), 3, how='snap'), Key(dict(hip=(0, 0), chest=(0, -4), head=(0, -7), wing=.9, tail=.9, mane=1.1, hot=2, grin=1), 14)); clear(c); me.tint = None; me.stove.swell = 0; yield from me.settle(5)
def round_them(c, me, x, y=80):                     # past them and round to their other side
    w = 1 if x > me.x else -1; strip.stick(w); yield from me.glide('right' if w > 0 else 'left')
    if (x - me.x) * w > 4: yield from me.go(x - me.x, y - me.y, run=True)
    strip.stick(-w); yield from me.turn('left' if w > 0 else 'right'); strip.stick()
def runs_home(c, me, x): clear(c); strip.stick(-1 if x < me.x else 1); yield from me.go(x - me.x, run=True, speed=1.6); me.x = x; yield from me.turn('right'); strip.stick(); yield from me.settle(4)
def flying(c, x0, x1, y, L, n, lv, land=None, over=22):        # a torn arc of fire in the air: thrown off the wings, over who stands there; land() when it is down
    t0 = c.t; seed = random.randrange(90); w = 1 if x1 > x0 else -1; seen = set()
    def d(sc, t):
        k = (t - t0 + 1) / n
        if k > 1: return
        x = lerp(x0, x1, k); up = over * math.sin(k * math.pi) ** .8; T = []
        for i in range(9):
            b = (i / 8 * 2 - 1); T.append((-w * (15 * b * b + 3 * noise2(i, 2, seed)), b * L - up * (1 - .3 * b * b), (11 + 3 * lv) * (.5 + .7 * noise2(i, 3, seed)), 3.4, -w * (9 + 6 * noise2(i, 4, seed))))
        sc.put(Cell(burn(T, t, seed, ('sor', 'sor', 'Wsor')[lv - 1], 0, .8, None), True), x, y, shadow=False, z=5); sc.flat(Cell({(a, b): 'g' for a in range(-6, 7) for b in range(-round(L * .8), round(L * .8)) if noise2(a // 2, b, seed) > .5 and abs(a + w * 12 * (b / L) ** 2) < 5}), x, y)
        if k == 1 and land: c.go(land())
    c.each.append(d)
@scene(1)
def c_rule(L):
    c, me, st = start(L, 40, 80); a = Foe(c, 84, 81)
    def g(): yield from enter(c, a, n=24); strip.say('light: a low fire creeps off and drives it'); yield from kindle(c, me, L, 84, v=.45); strip.say('he goes round behind it'); yield from round_them(c, me, 150); strip.say('a second one: where they meet it goes up'); yield from kindle(c, me, L); yield from me.stand(8); yield from runs_home(c, me, 40)
    return film(c, g())
@scene()
def c_light(L):
    c, me, st = start(L, (40, 40, 96)[L - 1], 80); P = {1: ((86, 81),), 2: ((84, 70), (94, 90), (104, 80)), 3: ((142, 78), (156, 88), (50, 80), (36, 88))}[L]; F = [Foe(c, *p) for p in P]
    def g():
        yield from enter(c, *F, n=24)
        if L == 3:
            strip.say('grown: one stroke, a fire to each side'); yield from kindle(c, me, L, 60, True, v=.4); strip.say('round, and the second against the first'); strip.stick(1); yield from me.go(170 - me.x, run=True); strip.stick(-1); yield from me.turn('left'); strip.stick(); O = yield from kindle(c, me, L, 90, v=.4); strip.say('held: he blows, it runs, they meet'); yield from blow_on(c, me, O)
            for o in c.fronts: o.dead is None and o.out()
            yield from me.stand(12); yield from runs_home(c, me, 96); return
        strip.say(('one fire alone only drives it', 'half grown: its two ends run ahead')[L - 1]); yield from kindle(c, me, L, 92, v=.5, horns=14 * (L > 1)); strip.say(('he goes round behind it', 'nobody slips by, and he goes round')[L - 1]); yield from round_them(c, me, 152); strip.say('the other against it'); O = yield from kindle(c, me, L, v=.5, horns=14 * (L > 1)); strip.say('held: he blows, it runs, they meet'); yield from blow_on(c, me, O); yield from me.stand(8); yield from runs_home(c, me, 40)
    return film(c, g())
@scene()
def c_heavy(L):
    c, me, st = start(L, 44, 80); F = [Foe(c, *p) for p in {1: ((86, 80),), 2: ((92, 74), (98, 89)), 3: ((92, 80), (118, 72), (124, 90))}[L]]; H = [Foe(c, 600, 80) for _ in range(1 + L)]
    def split(A):                                   # 2: half of it flies over them and shuts from behind
        def shut(): B = Front(c, A.x + 48, 80, -1, 18, .8, 8, meet(c, L), 60); B.rush = .8; yield
        flying(c, A.x, A.x + 48, 80, 13, 9, L, shut); A.rush = .7
    def thrown(A):                                  # 3: all of it, an arc off the wings, down on them
        A.out()
        def down(): meet(c, L)(max(112, A.x + 34), 80); yield
        flying(c, A.x, max(112, A.x + 34), 80, 17, 10, L, down, 30)
    def g():
        yield from enter(c, *F, n=20); strip.say('light: a low fire, it drives them'); A = yield from kindle(c, me, L, 90, v=(1.0, .5, .4)[L - 1]); yield from me.stand((3, 2, 1)[L - 1])
        if L == 1: F[0].way = lambda: (me.x + 46, 80); F[0].speed = 1.3; strip.say('heavy: his wings call it back'); yield from wings_turn(c, me, A, -1); strip.say('over its own black it burns half as high'); yield from kindle(c, me, L, 90, v=.8); yield from me.stand(5)
        else: strip.say(('heavy: half of it flies over, they are shut in', 'heavy: his wings throw it, all of it')[L - 2]); yield from wings_turn(c, me, A, 1, (split, thrown)[L - 2]); yield from me.stand(11)
        come(c, dict(zip(H, ((146, 78), (40, 86), (152, 92), (32, 74))))); strip.stick(1); yield from me.go(96 - me.x, run=True); strip.stick(); yield from me.settle(4); strip.say('held: a ring of fire closes from outside'); yield from closing(c, me, L if L > 1 else 2, L); yield from runs_home(c, me, 44)
    return film(c, g())
@scene(2)
def c_big(L):
    c, me, st = start(L, 40, 80); b = Foe(c, 84, 81, big=True)
    def g(): yield from enter(c, b, n=24); yield from slam(c, b, me); strip.say('a big one cannot step over fire'); yield from kindle(c, me, L, 92, v=.5); yield from round_them(c, me, 154); strip.say('so it stands between'); O = yield from kindle(c, me, L, v=.5); yield from blow_on(c, me, O); yield from me.stand(10); b.wreck(2.6, 20, 1); yield from me.stand(2); yield from runs_home(c, me, 40)
    return film(c, g())
@scene(3)
def a_fight(L):
    c, me, st = start(L, 32, 80, SEAMS[L]); st.on = .4; a = Foe(c, 92, 81); b = Foe(c, 164, 77); d = Foe(c, 178, 90); B = Foe(c, 600, 80, big=True)
    def g():
        yield from enter(c, a, b, d, n=24); strip.say('a glide, and he is between them'); strip.stick(1); yield from me.glide('right'); strip.stick(); me.settle and (yield from me.settle(3)); b.x = max(b.x, me.x + 38); d.x = b.x + 13; strip.say('a bite ahead, a blow in his back, a bite back'); a.x = max(a.x, me.x - 46); c.go(after(16, nip(c, a, me))); yield from bite(c, me, take=2, lunge=3); strip.stick(-1); yield from me.turn('left'); strip.stick(); yield from bite(c, me, lunge=3)
        come(c, {B: (me.x - 74, 80)}, 26); strip.say('the big one comes: he walks at it, breathing in'); yield from breathe_in(c, me, 28, 135, walk=22, every=9); rimed(c, a); B.way = lambda: (me.x - 40, 81); B.speed = 1.5; yield from wait(7); strip.say('one blow of it he takes'); B.dir = 'right'; B.x = max(B.x, me.x - 44); yield from slam(c, B, me); [colder(f, 1) for f in (b, d)]
        for f, x in ((b, 34), (d, 48)): f.speed = 1.6; f.way = lambda f=f, x=x: (me.x + x, 76 if f is b else 91)
        strip.say('held: all seams, wave after wave'); yield from let_out(c, me, 3, L, lambda: B.hidden or B.wreck(2.6, 20, -1)); clear(c); strip.stick(-1); yield from me.go(32 - me.x, run=True, speed=1.5); me.x = 32; yield from me.turn('right'); strip.stick(); yield from home(c, me, 32)
    return film(c, g())
@scene(3)
def b_fight(L):
    c, me, st, fire = pair(L, 50); a = Foe(c, 84, 78); b = Foe(c, 94, 70); d = Foe(c, 98, 90); B = Foe(c, 600, 80, big=True)
    def g():
        yield from enter(c, a, b, d, n=18); strip.say('heavy: he lets it go, through all of them'); yield from went(c, me, fire, 72); strip.say('one press, two claws'); yield from twice(c, me, fire); strip.say('he goes up, it goes down'); yield from mirrored(c, me, fire, 4, -12); yield from both(back(me, 80), back(fire, 80)); strip.say('home, through all of them'); yield from came(c, me, fire, L, lambda: come(c, {B: (92, 77)}, 24)); yield from slam(c, B, me); strip.say('held: the great one, over the big one'); yield from went(c, me, fire, 82, 3); strip.say('held again: he goes to his fire'); B.last = True; yield from joined(c, me, fire, L); clear(c); strip.stick(-1); yield from me.go(50 - me.x, run=True, speed=1.6); me.x = 50; yield from me.turn('right'); strip.stick(); yield from home(c, me, 50)
    return film(c, g())
@scene(3)
def c_fight(L):
    c, me, st = start(L, 40, 80); a = Foe(c, 86, 74); b = Foe(c, 96, 89); B = Foe(c, 600, 80, big=True); H = [Foe(c, 600, 80) for _ in range(3)]
    def g():
        yield from enter(c, a, b, n=24); strip.say('a fire before them'); yield from kindle(c, me, L, 90, v=.6); strip.say('through it, and round'); yield from round_them(c, me, 154); strip.say('a fire behind them'); O = yield from kindle(c, me, L, v=.6); yield from me.stand(16); come(c, {B: (52, 82), H[0]: (146, 76), H[1]: (156, 92), H[2]: (34, 90)}, 30); strip.stick(-1); yield from me.go(100 - me.x, run=True); strip.stick(); yield from me.settle(5); yield from slam(c, B, me); strip.say('they stand all round him, one is big'); yield from closing(c, me, 3, L)
        B.hidden or B.wreck(2.6, 14, -1); yield from runs_home(c, me, 40); yield from home(c, me, 40)
    return film(c, g())
