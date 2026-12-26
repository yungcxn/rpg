# shape_f.py: page six of the Shard (the user 2026-12-26): three picked shapes with his changes (hellhound, vulture, mecha), three new heavies for the hag's veil,
# three for the imp's tail, which is the alien's own now. python3 build.py shape_f '<name>_2' look <frames>; shapes and helpers of shape_a to shape_e stay as picked
import math, random
import moves, mob, shard, metal_scale as ms, scale, body_scale, scene
import shape_a, shape_b, shape_c, shape_d, shape_e
from scene import stage, Cell, EASE, P, Key, ink, lerp, soft, noise2, wait, after, curve
from shard import SHAPES, G, keys, Mob, bite, blow, film, sod, scar, out_, near_to, reach_, quiet, flame
from metal_scale import FORMS, build, poly, fish
from shape_b import rope, scaled, studded, DOG, PUP, palm, embers, by, burnt
FAR = 1.5                                            # a step down the view counts more than one along it
def far_(ax, ay, bx, by_): return math.hypot(ax - bx, (ay - by_) * FAR)
def pose_(me, p, k=.3): me.p = me.p.mix(p, k)
def alive(c): return [f for f in c.foes if not f.hidden and not f.flee]
def goes(f, x, y, v=2.2): f.way = (x, y); f.speed = v; f.stunned = min(f.stunned, 3)
# ---- hellhound: the neck bites one, out of each bite two go on, to the nearest two within REACH of whom it bit; past it a neck is drawn out to its end, snaps, and hangs short
REACH = 42
def hounds(c, me, m, key='auto', deep=2):
    keys.tap('heavy') if key else None; yield from me.play(Key(P(sink=4, lean=-.3, near=(5, -14), head=(-3, 1), hang=G(-24)), 8, -4, 'both', ang=-20)); yield from me.play(Key(out_((21, -13), 0, 30), 2, 6, 'snap', ang=-2, smear=True)); m.hide = True; U = palm(me)[2]; N = []; got = []; st = dict(on=1)
    def neck(x, y, to, d, short=False, foe=None): n = dict(x=x, y=y, to=to, u=0.0, d=d, foe=foe, short=short, bit=0, wait=3 * (d > 0), done=0, kids=0, limp=0, taut=0); N.append(n); return n
    def end(n):
        x, y = n['to']() if callable(n['to']) else n['to']; return lerp(n['x'], x, n['u']), lerp(n['y'], y, n['u'])
    def d(sc, t):
        if not st['on']: return
        hx_, _, hu = palm(me)
        for i, n in sorted(enumerate(N), key=lambda q: q[1]['y']):
            if n['wait'] > 0 or n['u'] <= .06: continue
            x1, y1 = end(n); x0, y0 = (hx_, me.y) if not n['d'] else (n['x'], n['y']); f = 1 if x1 >= x0 else -1; l = math.dist((x0, y0), (x1, y1)); slack = 0 if n['taut'] else 5 * math.sin(t * .55 + i * 2) * min(1, l / 30) * (.3 if n['done'] else 1); g = 3 - .6 * n['d']; A, B = (0, -hu if not n['d'] else -U), (x1 - x0, y1 - y0 - U + n['limp']); mx, my = (A[0] + B[0]) / 2, (A[1] + B[1]) / 2
            px = rope([A, (mx - 4, my + slack - 3 + n['limp'] * .7), (mx + 6, my - slack + n['limp']), B], g - .5 * (n['taut'] > 0), g - .3 - .5 * (n['taut'] > 0), t, 3 - n['d'], n['bit'] > 0); hd = px if not n['d'] else {}
            if not n['kids']: hd.update(studded((B[0] - 4 * f, B[1]), f, 0, 3.6) if not n['d'] else {}); hd.update(scaled(DOG if not n['d'] else PUP, (B[0] + 5 * f, B[1] - 1), f, t, n['bit'] > 0))
            sc.flat(Cell({(round(lerp(0, x1 - x0, r / 30)), round(lerp(0, y1 - y0, r / 30)) + q): 'g' for r in range(31) for q in (0, 1)}, True), x0, y0); sc.put(Cell(body_scale.clear_at(px, me, x0 - me.x, y0 - me.y), True), x0, y0 + 1, shadow=False, z=1 if not n['d'] else -12); n['d'] and hd and sc.put(Cell(hd, True), x0, y0 + 1, shadow=False, z=9)
    c.each.append(d); f0 = [f for f in alive(c) if 0 < f.x - me.x < 66 and abs(f.y - me.y) < 10]; f0 = min(f0, key=lambda f: f.x) if f0 else None; X, Y, _ = palm(me); neck(X, Y, (lambda: (f0.x - 7, f0.y)) if f0 else (X + 62, Y), 0, foe=f0)
    for i in range(70):
        live = [n for n in N if not n['done']]
        if not live: break
        for n in live:
            if n['wait'] > 0: n['wait'] -= 1; continue
            x, y = n['to']() if callable(n['to']) else n['to']; n['u'] = min(1, n['u'] + 6.5 / max(8, math.dist((n['x'], n['y']), (x, y))))
            if n['u'] < 1: continue
            n['done'] = 1
            if n['foe']:
                f = n['foe']; got.append(f); n['bit'] = 4; bite(c, f, .3, 0, .45, dmg=1, jolt=3, stun=60); f.shake = 1; near = sorted((o for o in alive(c) if o not in got and not any(q['foe'] is o for q in N)), key=lambda o: far_(o.x, o.y, f.x, f.y))
                if n['d'] >= deep: continue
                x1, y1 = f.x + 3, f.y; n['kids'] = 0
                within = [o for o in near if far_(o.x, o.y, f.x, f.y) <= REACH][:2]
                for o in within or near[:1]:          # near enough: it gets there; nobody is: it is drawn out as far as it goes, along that way
                    k = far_(o.x, o.y, f.x, f.y); s = 1 if o.x > f.x else -1
                    if k <= REACH: neck(x1, y1, lambda o=o, s=s: (o.x - 6 * s, o.y), n['d'] + 1, foe=o)
                    elif k < REACH * 1.9: q = (REACH - 15) / k; neck(x1, y1, (f.x + (o.x - f.x) * q, f.y + (o.y - f.y) * q), n['d'] + 1, True)
            else: n['bit'] = 3; n['taut'] = 12; c.burst('spark', *end(n), U, 3, 1.4, lift=1, life=8)
        for n in N: n['bit'] -= 1; n['taut'] -= 1; n['limp'] = lerp(n['limp'], 9, .3) if n['short'] and n['done'] and n['taut'] < 0 else n['limp']; n['kids'] = n['bit'] <= 0 and any(q['d'] == n['d'] + 1 and q['wait'] <= 0 and abs(q['x'] - 3 - (n['foe'].x if n['foe'] else 999)) < 2 for q in N)
        pose_(me, P(sink=4, lean=.16, near=(20, -14), head=(2, 0), feet=((-7, 0), (7, 0)), hang=G(24)), .4); yield
    yield from wait(5)
    for f in c.foes: f.shake = 0
    for n in N: n['bit'] = 3 * (not n['short'])      # all shut at once, and tear
    c.jolt = 5; c.stop = 2; [bite(c, f, 2.2, 1.5, .6, dmg=3, stun=50) for f in got]; yield from wait(5)
    for T, k in ((2, 4), (1, 5), (0, 7)):            # drawn in from its ends, neck into neck
        Q = [(n, n['u']) for n in N if n['d'] == T]
        for i in range(k if Q else 0):
            for n, u in Q: n['bit'] = 0; n['taut'] = 0; n['u'] = lerp(u, 0 if T else .25, EASE['both']((i + 1) / k)); n['limp'] *= .8
            pose_(me, P(sink=2, lean=-.12, near=(12, -14), hang=G(-14)), .2); yield
        N[:] = [n for n in N if n['d'] != T or not T]
        for n in N: n['kids'] = any(q['d'] == n['d'] + 1 for q in N)
    st['on'] = 0; c.each.remove(d); m.hide = False; me.ang = -10; yield from me.play(Key(me.rest, 5, how='both', ang=me.restang))
def hellhound(c, me, m, F, X):
    A, B, C_, D, E = F[1:]; quiet(F[1:]); goes(A, X + 42, 71, 3.4); goes(B, X + 72, 53, 3); goes(C_, X + 68, 89, 3); keys.say('heavy: each bite sends out two more'); yield from wait(7); quiet(F[1:]); keys.stick(1); c.go(after(29, says('one stands too far from every bite'))); yield from hounds(c, me, m)
    for f in (A, B, C_, D): f.stunned = 6
    quiet(F[1:]); goes(A, X + 42, 70, 2.6); goes(B, X + 70, 53, 2.6); goes(C_, X + 66, 88, 2.6); goes(D, X + 100, 52, 2.6); goes(E, X + 98, 86, 2.6); keys.say('now it stands nearer: bitten too'); yield from wait(12); quiet(F[1:]); yield from hounds(c, me, m); keys.stick()
def says(line): keys.say(line); yield
# ---- vulture: as long as heavy is down the bird hunts by itself: one after the other, in a fixed round, a fall every BEAT frames, however far; it drinks his stamina
BEAT = 22
def vulture(c, me, m, F, X):
    keys.meter(1.0); keys.say('heavy held: it hunts by itself'); W = shape_d.WAIT; keys.press('heavy'); yield from me.play(Key(W((10, -10), -.1, 5), 6, -2, 'both', ang=10)); m.hide = True; y = me.y; UP = P(sink=0, lean=-.2, near=(16, -24), far=(3, -8), head=(-3, -1), hang=G(-26)); b = shape_d.Beast(c, 'vulture', me.x + 28, y, 1, 6, 14, .7); b.shade = 0; b.z = 3; c.go(me.play(Key(UP, 4, 2, 'out', ang=-70), Key(P(sink=1), 9, 0, 'both')))
    st = dict(x=me.x + 28, y=y + 1, r=9, on=1, dark=1, flap=1); shape_d.shadow(c, st); shape_d.feathers(c, me.x + 28, y, 18, 5); c.go(b.to(b.x + 10, y, 8, 'into', cols=(6, 5), up=112)); run = dict(on=True, s=1.0)
    def drinks():
        while run['on']: run['s'] = max(0, run['s'] - .0072); keys.meter(run['s']); yield
    def walks():                                     # meanwhile he is free: he keeps away from who comes for him
        yield from wait(13); m.busy = 0
        for dx, dy in ((20, 14), (-26, 2), (4, -22), (2, 6)):
            keys.stick((dx > 0) - (dx < 0) if abs(dx) > 9 else 0, (dy > 0) - (dy < 0) if abs(dy) > 9 else 0); yield from me.go(dx, dy, turn=False, speed=1.5); keys.stick(); yield from me.play(Key(P(sink=1, near=(13, -12)), 5, 0, 'both')); yield from wait(4)
    c.go(drinks()); c.go(walks()); round_ = F[1:]; order = [*round_, round_[0]]; T0 = c.t + 8
    for i, f in enumerate(order):
        while f.hidden and any(not o.hidden for o in round_): f = round_[(round_.index(f) + 1) % len(round_)]
        x0, y0 = st['x'], st['y']; n = max(3, T0 + BEAT * i + 9 - c.t); s_ = b.f = st['f'] = 1 if f.x >= x0 else -1; i == 1 and keys.say('one after the other, always the same beat'); i == 3 and keys.say('and round again, while stamina lasts')
        for j in range(n): t = EASE['both']((j + 1) / n); st['x'], st['y'] = lerp(x0, f.x, t), lerp(y0, f.y + 1, t); st['r'] = lerp(st['r'], 17, .3); yield
        st['flap'] = 0
        for j in range(3): st['r'] = 17 - 2.6 * j; st['x'], st['y'] = f.x, f.y + 1; yield
        x1, y1 = f.x, f.y; b.x, b.y, b.up, b.H, b.col, b.shade = x1 - 14 * s_, y1 + 1, 100, [], 4, 0; shape_d.streak(c, x1 + 3, y1 + 1); yield from b.to(x1 - 6 * s_, y1 + 1, 3, 'line', cols=(4,), up=4); st['on'] = 0; b.up = 0; b.shade = 1; b.col = 3; sod(c, x1, y1, 16, 10); scar(c, x1, y1 + 2, 12); c.stop = 2; bite(c, f, 1.0 * s_, 0 if f.big else 2.4, 1.1, way=-90, wide=230, dmg=3, stun=26, jolt=5); shape_d.feathers(c, x1, y1, 10, 4); yield from wait(4); b.shade = 0; st.update(on=1, x=x1, y=y1 + 1, r=7, flap=1); c.go(b.to(b.x + 12 * s_, y1, 5, 'into', cols=(6, 5), up=112))
    yield from wait(5); keys.let('heavy'); run['on'] = False; keys.say('let go, or stamina gone: it comes home'); st['on'] = 0; b.f = -1 if b.x > me.x else 1; b.y = me.y; b.up = 70; b.x = min(b.x, 150); b.shade = 1; c.go(me.play(Key(P(sink=1, near=(15, -14)), 8, 0, 'both', ang=-20)))
    def fill():
        for i in range(26): keys.meter(min(1, run['s'] + (1 - run['s']) * (i + 1) / 26)); yield
    c.go(fill()); x0, y0, u0 = b.x, me.y, b.up
    for i in range(13): t = EASE['both']((i + 1) / 13); b.x, b.y, b.up = lerp(x0, me.x + 30, t), me.y, lerp(u0, 10, t); b.col = (6, 5)[i // 3 % 2]; yield
    b.end(); m.hide = False; yield from wait(3)
# ---- mecha: a press a sword, up to four; with every press all that stand spring open and get hotter: dark, red, orange, white. they come down in a row and burn as hot as they are
SWORD = shape_a.sword
def hot_sword(h, at, ang, k, t, hot, l, w):
    o = {}; u, v = shape_a.cos(ang), shape_a.sin(ang)
    for i in range(3):                               # fins along its back, one by one
        e = max(0, min(1, h * 1.3 - i * .8)); b = 11 + 7 * i
        if e > .05: o.update(build([poly((b, -1), (b + 5, -1), (b + 4 - 5 * e, -2 - 6.5 * e), (b - .5 - 6 * e, -2 - 5 * e), base=(b, 0), to=-120)], at, ang, k, t + 4 * i, hot))
    o.update(SWORD(at, ang, k, t, hot, l, w + .3 * min(1, h)))
    for q, c in list(o.items()):
        p = ((q[0] - at[0]) * u + (q[1] - at[1]) * v) / k; z = h - .35 * p / l + .3 * (noise2(q[0] // 2, q[1] // 2, t // 3) - .5)
        if p > 7 and z >= .55: o[q] = shape_a.HOT[min(3, max(1, round(z)))].get(c, c)
    return o
def mecha_heavy(c, me, m, n):
    m.want = n; m.glow_ = 0.0; run = dict(on=True, to=0.0, fall=.35); SC = shape_a.scar
    def heats():
        while run['on']:
            up = sum(v >= 0 for v in m.four); run['to'] = max(run['to'], (0, .75, 1.5, 2.3, 3.1)[min(4, up)]) if not run.get('cool') else 0
            m.glow_ += max(-.13, min(run['fall'], run['to'] - m.glow_))
            if m.glow_ > .6 and c.t % 2 == 0: i = random.randrange(4); q, b = shape_a.UP[i]; 0 <= m.four[i] <= 1 and c.rise_('ember', me.x + q[0] + shape_a.cos(b) * 24, me.y, -(q[1] + shape_a.sin(b) * 24), 1, 7, 1.0, 16)
            yield
    def lands(c_, x, y, l, f, life):                 # the turf round it answers its heat
        g = m.glow_; SC(c_, x, y, l, f, life); embers(c, x, y, 4, round(3 + 4 * g)); g > 1 and c.lit(x, y, 9 + 6 * g, 4, 's' if g > 2 else 'o'); burning(c, x, y, 3 + 2.4 * g, round(8 + 8 * g)); near = [f_ for f_ in alive(c) if abs(f_.x - x) < 11 + f_.w * .5 and abs(f_.y - y) < 12]; [burnt(f_, max(1, round(g)) - f_.burn) for f_ in near if f_.burn < round(g)]
        if x > me.x + 26 + 23 * (n - 1) - 4: c.go(cools())
    def cools(): yield from wait(5); run['cool'] = 1
    was = shape_a.sword, shape_a.scar; shape_a.sword = lambda at, ang, k, t, hot=False, l=36, w=1.9: hot_sword(m.glow_, at, ang, k, t, hot, l, w) if m.glow_ > .1 else SWORD(at, ang, k, t, hot, l, w); shape_a.scar = lands; c.go(heats())
    try: yield from shape_a.mecha_a(c, me, m, True)
    finally: run['on'] = False; shape_a.sword, shape_a.scar = was
def burning(c, x, y, r, life):                       # a small fire where hot iron stands in the grass
    t0 = c.t; Q = [(random.uniform(-r, r), random.uniform(-r * .35, r * .35), random.uniform(.7, 1.2)) for _ in range(max(2, round(r * .8)))]
    def d(sc, t):
        k = (t - t0) / life
        if k >= 1: return
        for i, (a, b, s) in enumerate(Q): px = {}; flame(px, 0, 0, (3 + r * .9) * s * math.sin(math.pi * min(1, k + .3)), t, i * 1.9); sc.put(Cell(ink(px), True), x + a, y + b, shadow=False, z=-1)
    c.each.append(d)
def mecha(c, me, m, F, X):
    for f in F[1:3]: f.life_ = 6
    goes(F[1], me.x + 26, 82, 3); goes(F[2], me.x + 50, 73, 3); shape_a.come(c, 192, 80, 'crab', (me.x + 74, 82), 3.2, 3); O = shape_a.come(c, 214, 74, 'ogre', (me.x + 100, 74), 3, 7); keys.say('heavy, twice: two swords, red'); yield from wait(6); quiet(F[1:3]); yield from mecha_heavy(c, me, m, 2); keys.say('heavy, four times: four, and white'); goes(O, me.x + 92, 74, 2); yield from mecha_heavy(c, me, m, 4)
def lite(name): return dict(hellhound=lambda c, me, m: shape_b.hellhound_b(c, me, m), vulture=lambda c, me, m: shape_d.vulture_a(c, me, m), mecha=lambda c, me, m: shape_a.mecha_a(c, me, m), imp=imp_light, hag=lambda c, me, m: shape_e.hag_c(c, me, m))[name]
# ---- the course: one is learnt, one light, the heavy
def course(kind, form, act, more, teach, say, x=40, y=70, life=8, light=True, setup=None, off=(214, 44), end=None):
    def scene_(level):
        ms.wear(level); ms.LOOP[0] = 115; was = {k: (SHAPES.get(k), FORMS.get(k)) for k in (kind,)}; SHAPES[kind], FORMS[kind] = SHAPES[form], FORMS[form]; (tx, ty), (fx, fy) = teach; c, me, m, F = shard.stage_(level, [(fx, fy, kind), *more], x=x, y=y); X = me.x; T = F[0]; T.way = (tx, ty); T.speed = 1.6; c.X = X
        if kind == 'mecha': [setattr(m, n, v) for n, v in shape_a.STATE.items()]
        for f in F: f.life_ = life if not f.big else 99
        def go():
            keys.say(say[0]); yield from me.stand(4); T.show = 'wind'; yield from wait(3); yield from shard.learn(c, me, m, T, True); T.show = T.way = None; keys.say(say[1]); T.free = T.flee = True; T.stunned = 0; T.way = off; T.speed = 3.4; setup(c, me, m, F) if setup else None; yield from me.play(Key(me.rest, 4, 0, 'both', ang=me.restang))
            if light: goes(F[1], X + 42, y + 2, 3); yield from wait(4); F[1].way = None; yield from (light if callable(light) else lite(kind))(c, me, m); yield from me.play(Key(P(sink=1, near=(13, -12)), 5, (X - me.x) * me.f, 'both', ang=me.restang)); F[1].stunned = min(F[1].stunned, 3)
            yield from act(c, me, m, F, X); keys.stick(); quiet(alive(c)); m.hide = m.gone_hand if hasattr(m, 'gone_hand') else False
            if me.dir != 'right': me.dir = 'right'
            m.hide or m.to(kind, 5, 1.0); y0 = me.y
            if abs(me.y - y) > 1 or abs(me.x - X) > 40: yield from me.go(X - me.x, y - me.y, turn=False, speed=2.4)
            else: c.go(shard.back(me, me.x, X, 10))
            yield from me.settle(9); yield from me.stand(9)
        try: return film(c, go())
        finally:
            for k, (a, b) in was.items(): SHAPES[k], FORMS[k] = a, b
    return scene_
# ---- hag: her veil. nothing of it ever lies, hangs or is drawn on a mob
VCRACK = lambda me, go=-4: me.play(Key(P(sink=4, lean=-.34, near=(0, -19), head=(-2, 0), hang=G(-24)), 8, go, 'both', ang=-150))
def closed(o):                                       # turned px leave holes
    for (a, b) in list(o):
        for u, v in ((1, 0), (0, 1)): (a + u, b + v) not in o and (a + 2 * u, b + 2 * v) in o and o.__setitem__((a + u, b + v), o[a, b])
    return o
def flung(c, me, x1, y1, h1, n, wide=1.0):           # open like a hand on its way from his fist to a place h1 px over the grass
    h = me.hand(); x0, y0, u0 = me.x + me.f * (h[0] + 6), me.y, 4 - h[1]; t0 = c.t
    def d(sc, t):
        k = t - t0
        if k >= n: return
        u = (k + 1) / n; w = math.sin(math.pi * min(1, u * 1.05)); o = {}; a = math.radians(lerp(-20, 90, u ** 1.6))
        for (p, q), v in shape_e.cloth(20, 5 + 6 * w * wide, 10 + 6 * w * wide, t).items(): o[round((p * math.cos(a) - q * math.sin(a)) * me.f), round(p * math.sin(a) + q * math.cos(a))] = v
        x, y = lerp(x0, x1, u), lerp(y0, y1, u); sc.flat(Cell({(a, b): 'g' for a in range(-9, 10) for b in (-1, 0, 1)}), x, y); sc.put(Cell(ink(closed(o)), True), x, y + 2, lift=lerp(u0, h1, u) + 10 * math.sin(math.pi * u), shadow=False, z=3)
    c.each.append(d); return d
FOLD = lambda q, w, p, t: math.sin(q / max(3, w) * 5.6 + .7 * math.sin(p * .22 - t * .2))
def nobody(t, f=1, up=1.0, lean=0.0, sleeves=0.0):   # the veil stands, tall and thin, as if one stood under it: a bowed head, shoulders, a hem that does not touch the grass; its front hangs open, and there is nothing
    o = {}; H = 45 * up; hem = 3
    for j in range(round(H) + 1):
        p = j / max(1, up); y = -round(H + hem - j); w = 5.6 * math.sqrt(max(0, 1 - ((p - 6.5) / 6.8) ** 2)) if p < 9 else lerp(5, 9.4, EASE['both']((p - 9) / 7)) if p < 16 else lerp(9.4, 7.6, (p - 16) / 10) if p < 26 else lerp(7.6, 13.5, (p - 26) / 19)
        off = lean * (1 - p / 45) * 9 * f + 1.4 * math.sin(p * .16 - t * .22) * p / 45 + (1.6 * f if p < 12 else 0); s_ = sleeves * 5.5 * max(0, min(1, (p - 14) / 11)) * max(0, min(1, (37 - p) / 5))
        for q in range(-round(w + s_), round(w + s_) + 1):
            if p > 42 - 3.4 * abs(math.sin(q * .5 + t * .1)) + 3: continue
            z = FOLD(q, w, p, t); k = 1 + (z > -.55) + (z > .35) - ((round(p) + round(1.6 * z)) % 5 == 0); v = 'nbyWW'[max(0, min(4, k + (q * f < -w * .3)))]; a = (q - 2.6 * f) / 3.1; b = (p - 8) / 5
            if a * a + b * b < 1 or p > 12 and abs(q - 2.4 * f - .8 * math.sin(p * .3 - t * .15)) < (1.7 if p < 30 else 1.1) and p < 38: v = 'k'
            o[round(q + off), y] = v
    return ink(o)
def whirl(t, R, h):                                  # it spins open: a wide torn skirt of cloth seen from above and aside, its hem the edge that cuts
    o = {}
    for x in range(-round(R) - 1, round(R) + 2):
        for y in range(-round(R * .46) - 1, round(R * .46) + 2):
            r = math.hypot(x, y / .46); a = math.atan2(y / .46, x); e = R - 4.5 * abs(math.sin(a * 5 - t * .9))
            if r > e or r < 3: continue
            z = math.sin(a * 9 - t * 1.5 + r * .16); v = 'W' if r > e - 2.2 else 'nbyW'[max(0, min(3, 1 + (z > -.3) + (z > .5) - (round(r) % 6 == 0)))]; o[x, y - round(h * (1 - r / R) ** .8)] = v
    return ink(o)
def cold(c, x, y, i):                                # where it went the grass stands pale and stiff, blade by blade, and thaws
    t0 = c.t; px = {(a, b): 'W' if soft(a, b, i) > .62 else 'y' for a in range(-8, 9) for b in range(-3, 4) if math.hypot(a / 8, b / 3.2) < 1 and noise2(a, b, i) > .55}
    c.each.append(lambda sc, t: t - t0 < 70 and sc.flat(Cell({q: v for q, v in px.items() if noise2(q[0], q[1], i + 7) > (t - t0 - 34) / 36}, True), x, y))
def still(f):                                        # it stands in the very frame it stood in: no colour, no mark, it only does not move
    q = f.cell(); f.way = None; f.held_ = True; f.stunned = 0; f.cell = lambda: q
def moves_(f):
    if 'cell' in f.__dict__: del f.cell
    f.held_ = False
def hag_a(c, me, m, F, X):                           # thrown ahead it stands up, nobody in it, and walks the way he points; whoever it goes past stops in his step; heavy again: it whirls open among them
    foes = F[1:]; goes(foes[0], X + 6, 83, .85); goes(foes[1], X + 6, 56, .72); goes(foes[2], X + 6, 80, .6); goes(foes[3], X + 30, 92, 1.15); keys.say('heavy: it stands up, and nobody is in it'); keys.tap('heavy'); yield from VCRACK(me); c.go(me.play(Key(out_((20, -17)), 3, 5, 'snap', ang=-30, smear=True), Key(P(sink=1, near=(16, -14), lean=.05), 7, -2, 'both'))); yield from wait(3); m.hide = True; g = dict(x=me.x + 32, y=me.y, up=.3, lean=0, sl=0, on=True, R=0); flung(c, me, g['x'], g['y'], 22, 7); yield from wait(7)
    def d(sc, t):
        if not g['on']: return
        sc.flat(Cell({(a, b): 'g' for a in range(-11, 12) for b in range(-3, 4) if (a / 11) ** 2 + (b / 3) ** 2 <= 1}), g['x'], g['y']); g['R'] and sc.put(Cell(whirl(t, g['R'], 20), True), g['x'], g['y'] + 1, lift=6, shadow=False, z=3); g['R'] or sc.put(Cell(nobody(t, 1, g['up'], g['lean'], g['sl']), True), g['x'], g['y'], shadow=False, z=1)
    c.each.append(d)
    for i in range(7): g['up'] = lerp(.3, 1, EASE['out']((i + 1) / 7)); yield
    keys.stick(1); keys.say('who it goes past stops in his step'); held = []
    for i in range(32):
        g['x'] += 1.8 * min(1, (i + 1) / 5) * min(1, (33 - i) / 5); g['lean'] = lerp(g['lean'], .5, .2); near = [f for f in foes[:3] if f not in held and abs(f.x - g['x']) < 15 and abs(f.y - g['y']) < 24]; g['sl'] = lerp(g['sl'], 1 if any(abs(f.x - g['x']) < 22 for f in foes) else .2, .25)
        for f in near: held.append(f); still(f); c.metal.shed(g['x'], g['y'], 20, 0, 0, .6)
        i % 5 == 2 and cold(c, g['x'], g['y'] + 1, i); pose_(me, P(sink=2, lean=.12, near=(18, -15), head=(1, 0), feet=((-6, 0), (6, 0)), hang=G(12)), .2); yield
    keys.stick()
    for i in range(6): g['lean'] = lerp(g['lean'], 0, .4); g['sl'] = lerp(g['sl'], .1, .4); yield
    keys.say('out of its way: he walks on'); yield from wait(12); keys.say('heavy again: it whirls open among them'); keys.tap('heavy'); c.go(me.play(Key(P(sink=4, lean=-.2, near=(7, -20), hang=G(-24)), 4, -2, 'both', ang=-90), Key(out_((21, -9), .4), 3, 4, 'snap'), Key(P(sink=1, near=(14, -13)), 12, -2, 'both')))
    for i in range(4): g['up'] = lerp(1, .8, (i + 1) / 4); g['sl'] = .6; yield
    for i in range(15):
        g['R'] = (15, 27, 34, 36, 36, 36, 35, 35, 34, 33, 30, 26, 21, 16, 11)[i]
        if i in (2, 6, 10):
            for f in held:
                if f.hidden or math.hypot(f.x - g['x'], (f.y - g['y']) * 1.6) > 46: continue
                last = i == 10; last and moves_(f); bite(c, f, (3 if f.x > g['x'] else -3) * last, 2.6 * last, .6 + .3 * last, dmg=3 if last else 1, jolt=2 + 3 * last, stun=30 if last else 2); not last and setattr(f, 'vx', 0)
            i == 10 and setattr(c, 'stop', 2); sod(c, g['x'], g['y'], 34, 9)
        yield
    [moves_(f) for f in held]; g['on'] = False; c.each.remove(d); yield from veilhome(c, me, m, [(g['x'] + random.uniform(-12, 12), g['y'] - random.uniform(4, 26)) for _ in range(20)])
def veilhome(c, me, m, pts, n=10): d = shape_c.schoolhome(c, me, m, pts, n); yield from me.play(Key(P(sink=1, near=(14, -13)), n - 2, 0, 'both', ang=-20)); m.hide = False; m.big = .3; m.to(m.name, 5, 1.0); yield from wait(3)
def sheet_(l, w, t, wave=0.0, lit=0):                # it lies: flat cloth on the grass, seen from above, folds across it, a torn edge; wave: a fold that runs along it, 0 .. 1
    o = {}
    for x in range(round(l)):
        e = w + 1.6 * math.sin(x * .33) + .8 * math.sin(x * .9 + 2); hump = 5 * math.exp(-((x - wave * l) / 7) ** 2) * (0 < wave < 1)
        for y in range(-round(e), round(e) + 1):
            if x < 3 and abs(y) > w - 4 + x or x > l - 4 - 2.6 * abs(math.sin(y * .7)): continue
            z = math.sin(x * .24 + .9 * math.sin(y * .28)) + .4 * math.sin(y * .5 + x * .07); f = (x + round(1.6 * math.sin(y * .4))) % 6; o[x, y - round(hump)] = 'nbyWW'[max(0, min(4, 1 + (z > -.5) + (z > .55) + (hump > 2) - (f == 0)))]
    return ink(o)
def hag_b(c, me, m, F, X):                           # laid out over the grass; who walks onto it stands on it; heavy again: he tears it home from under them
    foes = F[1:]; keys.say('heavy: he lays it out on the grass'); goes(foes[0], X + 112, 78, 4); keys.tap('heavy'); yield from VCRACK(me); yield from me.play(Key(P(sink=6, lean=.26, near=(20, -5), head=(2, 3), feet=((-7, 0), (8, 0)), hang=G(26)), 3, 6, 'snap', ang=10, smear=True)); m.hide = True; g = dict(l=6.0, x=me.x + 27, wave=0, on=True, pull=0); y0 = me.y + 3; LEN = 92
    def d(sc, t):
        if not g['on']: return
        h = me.hand(); a = me.x + h[0] - g['x'], h[1] - (y0 - me.y); px = {}; W = curve([a, (a[0] * .5, a[1] * .35 + 1), (3, 0)])
        for i, (x, y) in enumerate(W): k = i / max(1, len(W) - 1); [px.__setitem__((round(x), round(y) + q), 'W' if q < 0 else 'y' if q < 1 + 2 * k else 'b') for q in range(-round(1 + 3 * k), round(2 + 4 * k) + 1)]
        sc.flat(Cell(sheet_(g['l'], 12, t, g['wave']), True), g['x'], y0); sc.put(Cell(ink(px), True), g['x'], y0 + (me.y - y0) + 1, lift=me.y + 1 - y0, shadow=False, z=2)
    c.each.append(d)
    for i in range(10): u = EASE['out']((i + 1) / 10); g['l'] = lerp(6, LEN, u); g['wave'] = .2 + .8 * u; yield
    g['wave'] = 0; keys.say('they walk onto it'); goes(foes[0], X + 56, 74, 2.3); goes(foes[1], X + 80, 70, 2.0); goes(foes[2], X + 102, 82, 1.5); c.go(me.play(Key(P(sink=5, lean=.1, near=(17, -6), head=(1, 2), feet=((-6, 0), (7, 0)), hang=G(8)), 10, 0, 'both'))); yield from wait(27); quiet(foes)
    keys.say('heavy again: he tears it from under them'); keys.tap('heavy'); yield from me.play(Key(P(sink=6, lean=.2, near=(20, -6), head=(2, 3), feet=((-7, 0), (8, 0)), hang=G(20)), 4, 1, 'both')); on = [f for f in foes if g['x'] - 6 < f.x < g['x'] + LEN + 4 and abs(f.y - y0) < 15]; done = []; x0 = g['x']; c.go(me.play(Key(P(sink=2, lean=-.42, near=(-4, -20), head=(-4, 0), feet=((-9, 0), (5, 0)), hang=G(-40)), 4, -9, 'snap'), Key(P(sink=3, lean=-.3, near=(-2, -17), head=(-3, 1), feet=((-9, 0), (5, 0)), hang=G(-20)), 9, -1)))
    for i in range(8):
        u = (i + 1) / 8; e = u ** 1.5; g['l'] = max(5, LEN * (1 - e)); g['x'] = lerp(x0, me.x + 16, min(1, u * 1.3)); g['wave'] = min(.98, .1 + u); w_ = x0 + LEN * u
        for f in on:
            if f not in done and f.x < w_ + 8: done.append(f); f.flash = 2; f.stunned = 66; f.vx = 0 if f.big else -.9; f.vu = 0 if f.big else 3.9; f.lift += .1; f.big and setattr(f, 'shake', 1); f.steps += 1; c.dust(f.x, f.y, 7, 1); c.jolt = 3
        yield
    g['on'] = False; c.each.remove(d); m.hide = False; m.big = .4; m.to(m.name, 5, 1.0); sod(c, x0 + 40, y0, 40, 12); down = []
    for i in range(16):
        for f in on:
            if f not in down and f.lift <= 0 and not f.big and i > 2: down.append(f); f.vx = 0; bite(c, f, 0, 0, .5, dmg=2, stun=54, jolt=4, star=False); c.thud(f.x, f.y, .7)
        yield
    for f in on: f.shake = 0
    keys.say('off their feet, before him'); g_ = next((f for f in on if not f.big), None); g_ and setattr(g_, 'life_', 3); yield from me.play(Key(P(sink=1, near=(13, -12)), 5, 4, 'both', ang=-40)); yield from lite('hag')(c, me, m)
LEFT = ((0, 3), (5, -1), (11, -8), (18, -12), (38, -16)); RIGHT = ((0, 9), (4, 13), (9, 16), (14, 13), (24, 14), (38, 18))      # him under it: his brow ahead, his bent back behind
def at_y(T, p): return next((lerp(a[1], b[1], (p - a[0]) / (b[0] - a[0])) for a, b in zip(T, T[1:]) if p <= b[0]), T[-1][1])
def draped(t, k=1.0, breath=0.0):                    # the veil over himself, down to the grass
    o = {}; H = 37
    for p in range(round((H + 1) * k) + 1):
        a, b = at_y(LEFT, p) + breath * p / H, at_y(RIGHT, p) - breath * p / H; m_ = (a + b) / 2; w = (b - a) / 2
        for x in range(round(a), round(b) + 1):
            if p > H - 3.4 * abs(math.sin(x * .5 + t * .06)): continue
            z = FOLD(x - m_, w, p, t * .5); o[x, p - H] = 'nbyWW'[max(0, min(4, 1 + (z > -.55) + (z > .35) + (p < 4) - ((p + round(1.6 * z)) % 5 == 0)))]
    return ink(o)
def fallen(t, u):                                    # and the same cloth fallen in on itself: a flat heap, its edge torn
    o = {}
    for x in range(-19, 21):
        for y in range(-9, 6):
            e = 1 - (x / 19.5) ** 2; h = (6.5 + 2 * math.sin(x * .5)) * u
            if e <= 0 or not -h * e ** .5 - 1 < y < 4.4 * e ** .5 + math.sin(x * .9): continue
            z = math.sin(x * .42 + .5 * y) + .5 * math.sin(y * 1.1 - x * .15); o[x, y] = 'nbyW'[max(0, min(3, 1 + (z > -.5) + (z > .6) - (y > 2)))]
    return ink(o)
def hag_c(c, me, m, F, X):                           # over himself. who strikes the veil strikes cloth: it falls empty, and he stands behind him
    foes = F[1:]; S = foes[1]; quiet(foes); goes(foes[0], X + 112, 92, 3); goes(S, X + 60, 70, 2.4); keys.say('heavy: he draws it over himself'); keys.tap('heavy'); yield from me.play(Key(P(sink=3, lean=-.1, near=(4, -34), head=(-1, 1), hang=G(-20)), 7, -2, 'both', ang=-90)); m.hide = True; g = dict(k=0.0, on=True, fall=0.0)
    def d(sc, t):
        if not g['on']: return
        u = g['fall']; px = draped(t, g['k'], math.sin(t * .25)) if u < .5 else fallen(t, 2.6 - 1.6 * min(1, (u - .5) * 2)); px = {(x, round(y * (1 - u))): v for (x, y), v in px.items()} if 0 < u < .5 else px
        sc.put(Cell(px, True), hx0, hy0, shadow=False, z=2 if u < .5 else -2)
    hx0, hy0 = me.x, me.y; c.each.append(d)
    for i in range(6): g['k'] = (i + 1) / 6; me.p = me.p.mix(P(sink=2), .4); yield
    c.go(me.play(Key(P(sink=3, near=(9, -10)), 5, 0, 'both'))); keys.say('he waits for one to strike it'); goes(S, hx0 + 25, 71, 2.4); yield from wait(17); S.way = None; S.dir = 'left'; hit = [0]
    def struck(): hit[0] = 1; me.hidden = True; me.solid = False; c.jolt = 4; splash_(c, hx0 + 4, hy0, 18)
    c.go(shape_e.swings(S, struck, 9, 12, 12))
    while not hit[0]: yield
    keys.say('struck: it was only cloth'); x1 = S.x + 30; t0 = c.t
    def swim(sc, t):                                 # he runs out under its hem as a school of scales, low through the grass, round the striker
        k = (t - t0) / 13
        if k > 1.15: return
        px = {}
        for i in range(24): u = max(0, min(1, k * 1.25 - i * .011)); a = lerp(hx0, x1, u), hy0 + 13 * math.sin(math.pi * u) + 3 * math.sin(i * 2.1); u < 1 and fish(px, a[0] - hx0, a[1] - hy0, 0 if u > .1 else 20, 5.5, i + t * .5)
        sc.put(Cell(ink(px), True), hx0, hy0 + 14, lift=14, shadow=False, z=1)
    c.each.append(swim)
    for i in range(14): g['fall'] = min(1, (i + 1) / 6); yield
    me.x, me.dir = x1, 'left'; me.hidden = False; me.p = P(sink=6, lean=-.1, near=(4, -20), head=(-1, 2), hang=G(-20)); keys.say('and he stands behind him'); c.dust(x1, me.y, 6, 1); yield from me.play(Key(P(sink=4, lean=-.3, near=(-2, -27), head=(-2, 0), hang=G(-26)), 5, -2, 'both')); yield from me.play(Key(out_((21, -9), .5, 34), 3, 10, 'snap')); shape_c.claws(c, S, -40, 14); bite(c, S, -3.4, 2.2, 1.2, dmg=9, jolt=6); c.stop = 3; yield from me.play(Key(out_((22, -8), .6, 34), 5, 1)); n = [o for o in foes if not o.hidden and o is not S]
    P0 = [(hx0 + random.uniform(-14, 14), hy0 - random.uniform(0, 5)) for _ in range(20)]; g['on'] = False; c.each.remove(d); yield from veilhome(c, me, m, P0); me.solid = True; yield from shard.turned(me, m, 'right')
def splash_(c, x, y, up): c.burst('steel', x, y, up, 5, 1.6, 0, 200, lift=1.6, shape='shard', rest=10, streak=0, life=16); c.burst('turf', x, y, 2, 5, 1.6, lift=1.4, shape='leaf', rest=14, glow=False)
# ---- imp: nothing in his hands. he takes the shape in, and his own long tail grows its burning barb: carried high behind him as a scorpion does
CARRY = ((-5, -13), (-14, -9), (-23, -15), (-26, -28), (-17, -39)); BACK_ = ((-5, -13), (-15, -8), (-26, -12), (-34, -24), (-30, -37)); STING = ((-5, -13), (-15, -27), (0, -50), (24, -42), (39, -15)); LOW = ((-5, -12), (-12, -5), (-19, -2), (-25, 0), (-30, 1))
def grown_tail(me, m):                               # m.tp: its five px, his frame; m.tk how much of it there is; m.fire its fire; m.tend: its end held at a place of the land
    m.tp = CARRY; m.tk = 1.0; m.fire = 0.0; m.barb = 0.0; m.tend = None; L0 = me.live
    def live(): p = L0(); p.hide = (*(p.hide or ()), 'tail'); return p
    me.live = live
    def g(me_):
        t = me.c.t; p = me.p; W = [(x + (.9 * math.sin(t * .13 - i * .8) - max(-9, min(9, me.soft)) * .35) * i / 4 + p.lean * -4 * (i == 0), y + p.sink * (1 - i / 5) + .8 * math.sin(t * .11 - i) * i / 4) for i, (x, y) in enumerate(m.tp)]
        if me.side_ != 'right': W = [(0, -12), (0, -7), *W[2:]] if not m.tend else [(0, -12), (0, -6)]
        if m.tend: ex, ey = (m.tend[0] - me.x) * me.f, m.tend[1] - me.y; W = [W[0], (lerp(W[0][0], ex, .3), -6), (lerp(W[0][0], ex, .65), lerp(-8, ey, .6)), (ex, ey)]
        return barbed(W, m, t)
    me.under.append(g)
def barbed(W, m, t, w0=3.4, w1=1.7, hot=False):
    Q = curve(W); Q = Q[:max(2, round(len(Q) * m.tk))]; n = len(Q); S = Q[::3] + [Q[-1]]; o = body_scale.own(body_scale.D.limb([(x + body_scale.CX, y + body_scale.FEET, lerp(w0, w1, i / max(1, len(S) - 1))) for i, (x, y) in enumerate(S)], 'nk')); e = Q[-1]; b = Q[max(0, n - 7)]; a = math.atan2(e[1] - b[1], e[0] - b[0])
    for i, (x, y) in enumerate(Q): i % 6 == (t // 4) % 6 and o.get((round(x), round(y) - 1)) == 'n' and o.__setitem__((round(x), round(y) - 1), 'b')
    if m.barb > .2: shape_b.spade(o, e, a, .95 * m.barb, hot); fl = {}; E = (e[0] + 6 * math.cos(a), e[1] + 6 * math.sin(a)); m.fire > .1 and [flame(fl, E[0] + (i - 1) * 3.6, E[1] + 1, (8 + 5 * (i == 1) + 2 * ((t // 2 + i) % 2)) * m.fire, t, i * 2.2) for i in range(3)]; o = {**ink(fl), **o}
    return ink(o)
def tailto(m, to, n, how='both'):
    a = m.tp
    for i in range(n): u = EASE[how]((i + 1) / n); m.tp = tuple((lerp(x, X, u), lerp(y, Y, u)) for (x, y), (X, Y) in zip(a, to)); yield
OVERBACK = ((-5, -13), (-17, -22), (-22, -42), (-10, -57), (8, -54))
def homeward(m, n=9): yield from tailto(m, OVERBACK, 3, 'line'); yield from tailto(m, CARRY, n - 3, 'out')
def iset(c, me, m, F):                               # it runs through him, out of his hand into his tail
    grown_tail(me, m); m.hide = True; m.gone_hand = True; h = palm(me); embers(c, *h, 7)
    def g():
        for i in range(12): m.barb = min(1, (i + 1) / 7); m.fire = max(0, (i - 5) / 6); i == 6 and embers(c, me.x - 17, me.y, 42, 8); yield
    c.go(g())
def lash(c, me, m, on_, key='light', at=STING, hold=3):      # over his head, from behind, down on whoever stands before him; its fire hangs in the air a moment
    keys.tap(key) if key else None; c.go(tailto(m, BACK_, 6)); yield from me.play(Key(P(sink=4, lean=.1, near=(12, -9), head=(1, 2), feet=((-6, 0), (7, 0)), hang=G(-18)), 6, 2, 'both')); t0 = c.t
    def trail(sc, t):
        k = t - t0; px = {}
        if k > 7: return
        for i in range(110):
            u = i / 109; a = math.radians(lerp(-165, -14, u)); r = 33 + 3 * math.sin(u * 3); w = 4.4 * math.sin(math.pi * min(1, u * 1.1)) * (1 - k / 8)
            if u > (k + 1) / 2 or u < (k - 1) / 7: continue
            for j in range(-5, 6):
                z = abs(j) / max(.4, w) + (soft(i / 3, j + k * 2, 4) - .5) * .7
                if z < 1: px[round(6 + math.cos(a) * (r + j) * 1.02), round(-20 + math.sin(a) * (r + j) * .9)] = 'W' if z < .3 and k < 2 else 's' if z < .55 else 'o' if z < .8 else 'r'
        sc.put(Cell(body_scale.clear_at(ink(px) if k < 5 else px, me, 0, 0), True), me.x, me.y, shadow=False, z=-1)
    c.each.append(trail); c.go(me.play(Key(P(sink=5, lean=.24, near=(10, -6), head=(2, 3), feet=((-8, 0), (8, 0)), hang=G(28)), 3, 4, 'snap'))); yield from tailto(m, at, 2, 'line'); on_(); yield from wait(hold)
def imp_light(c, me, m): yield from lash(c, me, m, lambda: [(bite(c, f, .8, 0, .8, way=60, dmg=1), burnt(f), embers(c, f.x, f.y, f.high, 8)) for f in by(c, me.x + 42, me.y, 16, 12)[:1]]); c.go(homeward(m)); yield from me.play(Key(me.rest, 9, -2, 'both'))
def imp_a(c, me, m, F, X):                           # its fire draws a line in the grass wherever he runs; the line meets its own beginning, and all it encloses goes up
    foes = F[1:]; keys.say('heavy: it draws a line of fire'); goes(foes[0], 100, 72, 3); goes(foes[1], 118, 64, 2); goes(foes[2], 126, 78, 2); Y = me.y; keys.tap('heavy'); cx, cy, rx, ry = X + 71, 70, 46, 22; yield from me.play(Key(P(sink=6, lean=.1, near=(12, -5), head=(1, 3), hang=G(-20)), 6, 0, 'both')); quiet(foes); R = foes[2]; L = []; g = dict(shut=None); N = 46
    at = lambda u: (cx - rx * math.cos(u * math.tau), cy + ry * math.sin(u * math.tau)); x0, y0 = me.x, me.y; yield from tailto(m, LOW, 3); m.tend = (me.x - 26, me.y)
    def d(sc, t):
        k = 0 if g['shut'] is None else t - g['shut']; px = {}
        for x, y, t0 in L:
            for a in range(-3, 4):
                for b in (-1, 0, 1): (a + b + round(x)) % 4 and px.setdefault((round(x + a - cx), round(y + b - cy)), 'n')
        k < 60 and sc.flat(Cell(px, True), cx, cy)
        for i, (x, y, t0) in enumerate(L):
            if i % 2: continue
            fl = {}; h = min(1, (t - t0) / 3) * (7 if g['shut'] is None else 7 + 11 * min(1, k / 4) if k < 9 else max(0, 18 - (k - 9) * 1.6)); h > 1.5 and flame(fl, 0, 0, h * (.8 + .3 * noise2(i, 3)), t, i * 1.7); fl and sc.put(Cell(ink(fl), True), x, y + 1, shadow=False, z=-1)
        if g['shut'] is None or k < 4: return
        fl = {}; q = (k - 4) / 7                     # from its rim it runs inward, stands, burns down to black
        for x in range(-rx, rx + 1):
            for y in range(-ry, ry + 1):
                r = math.hypot(x / rx, y / ry); z = soft(x * .8 + t, y * 1.2 - t * 1.3, 5)
                if r > 1 or r < 1 - q + .2 * (z - .5): continue
                if k < 24: z - (k - 14) * .06 * (k > 14) > .22 and fl.__setitem__((x, y), 'W' if z > .8 and k < 16 else 's' if z > .6 else 'o' if z > .4 else 'r')
                elif noise2(x // 2, y, 9) > (k - 24) / 40 and noise2(x, y, 4) > .35: fl[x, y] = 'n' if noise2(x, y, 6) > .4 else 'w'
        sc.flat(Cell(fl, True), cx, cy)
        if 6 < k < 26:
            for i in range(22): a = i * 2.4; r = math.sqrt((i + .5) / 22) * .9; f_ = {}; h = (15 + 14 * noise2(i, 1)) * math.sin(math.pi * min(1, max(0, (k - 6 - i % 4) / 18))); h > 2 and flame(f_, 0, 0, h, t, i * 1.3); f_ and sc.put(Cell(ink(f_), True), cx + rx * r * math.cos(a), cy + ry * r * math.sin(a), shadow=False, z=0)
    c.each.append(d); a0 = at(0)
    for i in range(N + 5):
        u = min(1.02, (i - 4) / N); x, y = (lerp(x0, a0[0], (i + 1) / 5), lerp(y0, a0[1], (i + 1) / 5)) if i < 5 else at(u); dx, dy = x - me.x, y - me.y; me.dir = ('right' if dx > 0 else 'left') if abs(dx) > abs(dy) * 1.1 else ('down' if dy > 0 else 'up'); keys.stick((dx > 1) - (dx < -1), (dy > 1) - (dy < -1)); me.x, me.y = x, y; me.calm = False; me.p = P(**scene.GAIT['scale'](me, i, i * 4.6, 1, True)); q = at(max(0, u - .07)) if i > 7 else (me.x - 20, me.y); m.tend = q
        if i > 7: L.append((*q, c.t)); i % 3 == 0 and embers(c, *q, 3, 2)
        i == 22 and keys.say('who runs into the line is burnt'); i == 24 and goes(R, cx + rx + 14, 73, 2.6); i == 40 and keys.say('once round them, then shut it')
        if i > 24 and not g.get('burnt') and R.x > cx + rx - 15: g['burnt'] = 1; R.way = None; burnt(R, 2); bite(c, R, -3.2, 2.2, .8, dmg=1, stun=22, jolt=3); embers(c, R.x + 7, R.y, 6, 9)
        for f in foes: f.way or setattr(f, 'dir', 'left' if me.x < f.x else 'right')
        yield
    for v in (.96, .98, 1.0): L.append((*at(v), c.t))
    keys.stick(); me.dir = 'right'; m.tend = None; m.tp = LOW; g['shut'] = c.t; c.jolt = 3; keys.say('shut: all it goes round burns'); c.go(tailto(m, BACK_, 5)); c.go(me.play(Key(P(sink=5, lean=-.2, near=(8, -12), head=(-2, 1), hang=G(-24)), 5, -3, 'both'))); yield from wait(8); c.jolt = 6; c.stop = 2
    for f in foes: f.burn = 3; bite(c, f, .4, 0 if f.big else 3.2, 1.0, dmg=9, stun=44, jolt=6)
    embers(c, cx - 14, cy, 12, 14); embers(c, cx + 14, cy, 12, 14); yield from wait(16); c.go(tailto(m, CARRY, 9)); yield from me.play(Key(me.rest, 10, 0, 'both')); yield from wait(8)
def imp_b(c, me, m, F, X):                           # as a lizard does: he leaves it, it thrashes and burns where it lies, then it bursts; a new one grows
    foes = F[1:]; keys.say('heavy: he leaves his tail behind'); goes(foes[0], X + 74, 74, 3); goes(foes[1], X + 62, 46, 3); goes(foes[2], X + 70, 97, 3); yield from wait(8); keys.tap('heavy'); SW = ((-5, -12), (-14, -3), (-4, 4), (14, 5), (30, 1)); c.go(tailto(m, LOW, 4)); yield from me.play(Key(P(sink=5, lean=-.05, near=(8, -8), head=(-1, 2), hang=G(-10)), 5, 2, 'both')); yield from tailto(m, SW, 4, 'line'); c.dust(me.x + 14, me.y + 4, 6, 1)
    g = dict(x=me.x + 26, y=me.y + 3, t0=c.t, on=True, a=0.0, r=1.0, fat=1.0); fake = type('T', (), dict(tk=1.0, fire=1.0, barb=1.0))(); m.tk = .16; m.barb = m.fire = 0; c.burst('ember', me.x + 4, me.y, 6, 5, 1.6, lift=1.4, life=12)
    def shape(t):                                    # root in the grass, it stands up in one arch and beats down to all sides
        a = g['a']; r = 33 * g['r']; h = g['h']; ex, ey = r * math.cos(a), r * .5 * math.sin(a); return [(-6 * math.cos(a), 1), (0, -4 - 6 * h), (ex * .35, -10 - 20 * h + ey * .3), (ex * .75, -8 - 18 * h + ey * .7), (ex, ey - 12 * h)]
    g['h'] = 0.0
    def d(sc, t):
        if not g['on']: return
        sc.flat(Cell({(a, b): 'n' for a in range(-7, 8) for b in range(-2, 3) if (a / 7) ** 2 + (b / 2.4) ** 2 <= 1 and noise2(a, b, 3) > .3}, True), g['x'], g['y']); sc.put(Cell(barbed(shape(t), fake, t, 3.4 * g['fat'], 1.9 * g['fat'], g['fat'] > 1.2), True), g['x'], g['y'], shadow=False, z=1)
    c.each.append(d); c.go(me.play(Key(P(sink=1, lean=-.4, near=(10, -18), far=(6, -8), head=(-3, 0), feet=((4, -3), (9, -4)), hang=G(-30)), 4, -14, 'out', lift=7), Key(P(sink=4, lean=-.1, near=(13, -9), feet=((-7, 0), (6, 0)), hang=G(-8)), 4, -8, 'both', lift=0), Key(P(sink=1, near=(13, -12)), 8, 0, 'both'))); keys.stick(-1); keys.say('it beats at whoever comes near')
    SEAT = ((34, 1), (3, -22), (10, 22)); [goes(f, g['x'] + a, g['y'] + b, 1.5) for f, (a, b) in zip(foes, SEAT)]
    for j in range(5):
        near = sorted((f for f in foes if not f.hidden), key=lambda f: (f.hits, far_(f.x, f.y, g['x'], g['y']))); f = near[0] if near else None; a1 = math.atan2((f.y - g['y']) * 2, f.x - g['x']) if f else j * 2.1; a0 = g['a']; h0 = g['h']; j == 1 and keys.stick()
        for i in range(8): u = EASE['both']((i + 1) / 8); g['a'] = lerp(a0, a1, u); g['h'] = lerp(h0, 1, u); g['r'] = lerp(1, .8, u); yield
        for i in range(2): g['h'] = (.45, 0)[i]; g['r'] = min(1.15, max(.5, far_(f.x, f.y, g['x'], g['y']) / 33)) if f else 1; yield
        ex, ey = g['x'] + 33 * g['r'] * math.cos(g['a']), g['y'] + 16.5 * g['r'] * math.sin(g['a']); got = by(c, ex, ey, 13, 11); sod(c, ex, ey, 9, 6); embers(c, ex, ey, 6, 6); burning(c, ex, ey, 4, 14); [(bite(c, f_, 2.2 * math.cos(g['a']), 0, .7, dmg=1, stun=16, vy=1.1 * math.sin(g['a'])), burnt(f_)) for f_ in got[:1]]; yield; yield
        [goes(o, g['x'] + a, g['y'] + b, 1.5) for o, (a, b) in zip(foes, SEAT)]
    keys.say('then it bursts'); a0, h0 = g['a'], g['h']
    for i in range(9): u = (i + 1) / 9; g['a'] = a0 + 4 * u * u; g['h'] = lerp(h0, .6, u); g['r'] = lerp(g['r'], .28, .3); g['fat'] = 1 + .7 * u; fake.fire = 1 + .8 * u; yield
    g['on'] = False; c.each.remove(d); c.bang(g['x'], g['y'], 1.05); c.stop = 2; [(burnt(f, 3), bite(c, f, 3.4 * (f.x - g['x']) / 34, 3.0, 1.0, dmg=9, stun=40, jolt=6)) for f in foes if not f.hidden and far_(f.x, f.y, g['x'], g['y']) < 48]; c.go(me.play(Key(P(sink=4, lean=-.18, near=(7, -14), head=(-2, 1), hang=G(-24)), 4, -3, 'snap'), Key(me.rest, 14, 0, 'both'))); m.tp = CARRY; yield from wait(14); keys.say('and a new one grows')
    for i in range(16): u = (i + 1) / 16; m.tk = lerp(.16, 1, EASE['both'](u)); m.barb = max(0, (u - .6) / .4); m.fire = max(0, (u - .8) / .2); yield
    embers(c, me.x - 17, me.y, 42, 8); yield from wait(4)
def imp_c(c, me, m, F, X):                           # his hands are free: they hold one fast, the tail stings it over his shoulder, a press a sting; then it is thrown, burning, into the rest
    foes = F[1:]; S = foes[0]; goes(S, X + 36, 72, 3); goes(foes[1], X + 84, 60, 2); goes(foes[2], X + 92, 78, 2); keys.say('heavy: his hands hold one fast'); yield from wait(7); quiet(foes); keys.tap('heavy'); HOLD_ = P(sink=3, lean=-.04, near=(17, -9), far=(19, -15), head=(-1, 0), feet=((-7, 0), (6, 0)), hang=G(-8)); yield from me.play(Key(P(sink=4, lean=-.16, near=(4, -13), far=(6, -16), head=(-2, 1), hang=G(-18)), 5, -3, 'both')); d = max(4, S.x - me.x - 27); yield from me.play(Key(P(sink=4, lean=.24, near=(21, -9), far=(23, -14), head=(2, 1), feet=((-8, 0), (9, 0)), hang=G(24)), 3, d, 'snap')); S.grip = True; S.stunned = 99; S.flash = 2; c.jolt = 3; c.dust(S.x, S.y, 6, 1); st = dict(on=True)
    def held():
        while st['on']: S.x += (me.x + 27 - S.x) * .6; S.y += (me.y + 1 - S.y) * .5; S.lift = lerp(S.lift, 5, .3); S.stunned = 60; S.x += 1.6 * math.sin(c.t * 1.9); S.flash -= 1; yield
    c.go(held()); yield from me.play(Key(HOLD_, 5, -4, 'both')); OVER = ((-5, -13), (-14, -28), (-2, -50), (18, -44), (27, -24)); keys.say('a press a sting: hotter each time')
    for j in range(3):
        keys.tap('heavy'); c.go(me.play(Key(P(sink=4 + j, lean=-.02, near=(17, -9), far=(19, -15), head=(-2, 1), feet=((-7, 0), (6, 0)), hang=G(-10)), 4, 0, 'both'))); m.fire = 1 + .25 * j; j and (yield from tailto(m, OVERBACK, 2, 'line')); yield from tailto(m, BACK_, 4); yield from tailto(m, OVER, 2, 'line'); burnt(S); S.flash = 3; bite(c, S, 0, 0, .5 + .2 * j, dmg=1, stun=60, jolt=3 + j, way=-90); S.grip = True; embers(c, S.x, S.y, 16, 7 + 4 * j); j == 2 and setattr(c, 'stop', 2); yield from wait(3)
    c.go(homeward(m, 8)); keys.say('then thrown, burning, into the rest'); keys.stick(1); yield from me.play(Key(P(sink=4, lean=-.34, near=(2, -20), far=(4, -24), head=(-3, 0), feet=((-9, 0), (4, 0)), hang=G(-30)), 6, -4, 'both')); st['on'] = False; m.fire = 1; c.go(me.play(Key(out_((21, -15), .2, 36), 3, 8, 'snap'), Key(P(sink=1, near=(14, -13)), 12, -4, 'both'))); x0, y0 = S.x, S.y; tgt = (foes[1].x + foes[2].x) / 2 - 4, (foes[1].y + foes[2].y) / 2
    for i in range(9):
        u = (i + 1) / 9; S.x, S.y, S.lift = lerp(x0, tgt[0], u), lerp(y0, tgt[1], u), 7 + 15 * math.sin(math.pi * min(1, u * .95)); S.flash = -1; c.burst('ember', S.x - 5, S.y, S.lift + 8, 3, 1.4, 180, 60, lift=.8, life=14); c.puff(S.x - 6, S.y, S.lift + 8, 4, 'Wsor', 9); yield
    S.grip = None; S.lift = 0; keys.stick(); c.bang(S.x, S.y, .9); c.stop = 3; S.hits = 99; S.scrap(1); [(burnt(f, 2), bite(c, f, 3 if f.x > tgt[0] else -3, 2.6, .9, dmg=4, stun=40, jolt=6)) for f in foes[1:] if far_(f.x, f.y, *tgt) < 40]; yield from wait(16)
def mset(c, me, m, F): shape_a.take(me, m, 'mecha_a'); F[1].life_ = 9
H_ = 'hold light on a hellhound: its neck'
SCENES = dict(
    hellhound=course('hellhound', 'hellhound_b', hellhound, [(82, 71, 'crab'), (112, 53, 'imp'), (108, 89, 'crab'), (139, 51, 'imp'), (162, 90, 'crab')], ((84, 66), (98, 62)), (H_, 'light: it bites and shakes him')),
    vulture=course('vulture', 'vulture_a', vulture, [(106, 82, 'crab'), (134, 50, 'imp'), (158, 84, 'banger')], ((86, 66), (100, 60)), ('hold light on a vulture: the bird itself', 'light: it hacks down from his fist')),
    mecha=course('mecha', 'mecha_a', mecha, [(128, 86, 'crab'), (140, 60, 'crab')], ((100, 72), (110, 68)), ('hold light on a mecha: four swords', 'light: a long low sweep'), x=42, y=77, setup=mset))
HAG = (((92, 66), (102, 64)), ('hold light on a hag: her veil', 'light: the veil cracks'))
SCENES.update(
    hag_a=course('hag', 'hag_c', hag_a, [(130, 84, 'crab'), (146, 56, 'imp'), (166, 80, 'skeleton'), (206, 98, 'crab')], *HAG, life=6),
    hag_b=course('hag', 'hag_c', hag_b, [(126, 84, 'crab'), (150, 58, 'imp'), (162, 84, 'crab')], *HAG, life=6),
    hag_c=course('hag', 'hag_c', hag_c, [(126, 86, 'crab'), (150, 60, 'skeleton')], *HAG, life=6))
IMP = (((82, 66), (94, 62)), ('hold light on an imp: his own tail burns', 'light: over his head it stings'))
SCENES.update(
    imp_a=course('imp', 'imp_b', imp_a, [(104, 72, 'crab'), (132, 60, 'skeleton'), (142, 80, 'crab')], *IMP, x=44, life=6, setup=iset),
    imp_b=course('imp', 'imp_b', imp_b, [(104, 74, 'crab'), (138, 56, 'skeleton'), (150, 82, 'crab')], *IMP, x=52, life=7, setup=iset),
    imp_c=course('imp', 'imp_b', imp_c, [(104, 74, 'crab'), (138, 60, 'skeleton'), (150, 80, 'crab')], *IMP, x=44, life=6, setup=iset))
LEVELS = {n: (2,) for n in SCENES}
