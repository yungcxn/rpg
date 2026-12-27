# w_crack_a.py: a) The Pane in motion. cracks stay where his fist stopped and cut who walks in; a heavy blow sends the net off as shards;
# his hand flat on it, held: the whole picture cracks, stands, falls out with the foes on their slabs, night takes them, it closes
from w_crack_play import *
def cuts(c, net, foes, bits, once=None):             # who walks into a crack is cut and held by it: his picture and he jump, he hangs in it
    once = set() if once is None else once
    def g(sc, t):
        for f in foes:
            q = net.near(f.x, f.y - f.high) if net.shut is None else None
            if q and t - q.t > 6 and (id(f), id(q)) not in once and not f.hidden and not f.grip and f.stunned <= 0:
                once.add((id(f), id(q))); q.hit = t; f.stunned = 10 ** 4 if not f.big else 26; f.flash = 1; f.vx = 0; f.hits += 1; way = 0 if f.x > q.x else 180; bits.spray(q.x, q.y, f.y, 8, way, 120, 2.2, 1.2, .3); slashmark(c, f, -35 if len(once) % 2 else 40, 13 if f.big else 10); c.shake(3)
    c.each.append(g); return once
def smash(c, net, me, x, y, way=1, power=3.4):       # the net flies out as shards, all of it at once
    polys = [q for n in net.q for q in n.B.q]; Burst(c, polys, x - 8 * way, y, way, power, 24, 13); [me.bits.spray(n.x, n.y, me.y, 9, 0 if way > 0 else 180, 100, 3.4, 1.4, .35) for n in net.q]; net.q = []; c.shake(7)
def rule():
    c = Air(seed=5); me = him(c, 42, 2); net = Net(c); f = crab(c, 166, GY + 2, lambda: (60, GY + 2), .85); f.stunned = 0; cuts(c, net, [f], me.bits)
    def play():
        keys.say('his fist leaves a crack'); yield from me.stand(6); keys.stick(1); keys.tap('light'); yield from blow(me, 'wind', 5, 'jab', 3, 1, lambda x, y: net.add(x + 5, y, .8, 1), 4)
        yield from me.play(Key(P['guard'], 4)); keys.tap('light'); keys.say('the next one joins it'); yield from blow(me, 'wind', 5, 'cross', 27, 0, lambda x, y: net.add(x + 13, y - 7, .85, 4), 4, 'n'); keys.stick()
        yield from me.play(Key(P['guard'], 4)); yield from me.play(Key(P['crouch'], 2), Key(P['guard'], 7, -33, 'both')); yield from me.settle(4)
        while f.hits < 1: yield
        keys.say('who walks in is cut and held'); yield from wait(14); keys.tap('heavy'); yield from me.play(Key(P['wind'].but(lean=-.3), 7, 4, 'both')); keys.say('heavy: the cracks fly out')
        def go(x, y): smash(c, net, me, x, y); f.vx = 0; Fall(c, f, [(-34, 0, -8)], 3, 4, 1.4, 70, 1.1)
        yield from blow(me, P['wind'].but(lean=-.35), 1, 'cross', 9, 0, go, 6, 'n', 2); yield from me.play(Key(P['guard'], 4)); yield from me.settle(4); yield from me.stand(3)
        keys.tap('heavy'); keys.say('no crack there: only a fist'); yield from blow(me, 'wind', 5, 'cross', 4, 0, lambda x, y: me.bits.spray(x + 3, y, me.y, 2, 0, 50, 1, .8, 0), 4, 'n'); yield from me.play(Key(P['guard'], 4)); yield from me.settle(5); yield from me.stand(16)
    return c.film(play(), n=130)
class Fallout:
    """the great blow. R(t) how far the cracks have run from his hand; break_(foes): from then on it falls; the slabs hang, then night takes them; close at u = shut"""
    HANG = ((2, 8, -.5, 1), (0, 20, .3, 1.1), (-8, 10, .5, .9)); SHUT = 50
    def __init__(s, c, me, x, y): s.c, s.me, s.t0, s.x, s.y, s.R, s.tb, s.k, s.still = c, me, c.t, x, y, 0, None, .5, False; s.cells = web(x + 3, y, (20, 42, 66, 94, 128, 170), 13, 21, asp=.9, turn=.1); s.I = ids(s.cells); s.mid = [centre(q) for q in s.cells.values()]; s.d = np.array([math.hypot(u - x, v - y) for u, v in s.mid]); on(c, s.draw)
    def break_(s, foes): s.tb, s.foes = s.c.t, foes
    def ground(s, a, keep, k): cracked(a, s.c, s.cells, np.where(keep, s.I, -1), k, 3, power=4, faces=(0, 0, 0, 0, 0, 1, 2))
    def draw(s, a, t):
        c, me = s.c, s.me; about = np.hypot(XX - me.x + 1, (YY - me.y + 13) * .85) < 15 + 4 * noise(XX / 4, YY / 4, 3); D = np.where(s.I >= 0, s.d[s.I], 999)
        if s.tb is None:
            s.ground(a, ~about & (D < s.R), s.k)
            if s.still and t % 5 < 3: spot(a, c, s.x + 5, s.y, 5 - t % 5)
            return
        u = t - s.tb
        if u == 0:
            s.snap = a.copy(); [setattr(f, 'hidden', True) for f in s.foes]; s.gone = []
            for n, (k, q) in enumerate(s.cells.items()):
                X, Y = s.mid[n]; th = abs(math.atan2(Y - s.y, X - s.x))
                if th < 1.2 and 3 < s.d[n] < 134 + 10 * math.sin(k[0] * 5): s.gone.append(n)
            body = lambda x, y, w, h: [(x - w * 1.25, y - h * .55), (x - w * .1, y - h * 1.2), (x + w * .85, y - h * .75), (x + w * 1.45, y + 5), (x - w * .45, y + 6)]; s.slab = [body(f.x, f.y, *((18, 32) if f.big else (15, 23))) for f in s.foes]; r = random.Random(4); s.rnd = {n: (r.uniform(-1.4, 1.4), r.uniform(-.09, .09), r.random()) for n in s.gone}
        if u >= s.SHUT + 26: s.c.front.remove(s.draw); return
        shut = u - s.SHUT; far_ = max(s.d[n] for n in s.gone); out = [n for n in s.gone if u > s.d[n] / 24 and (shut < 0 or s.d[n] < far_ * (1 - ease(shut / 12)))]; hole_ = np.isin(s.I, out)
        s.ground(a, ~hole_ & ~about & (True if shut < 10 else (D < 170 * (1 - (shut - 10) / 14))), 1 if shut < 4 else max(0, 1 - (shut - 4) / 10))
        if out:
            night(a, hole_, t, c.lit); e = hole_ & ~rolled(hole_, 0, 1); a[e | (rolled(e, 0, 1) & hole_)] = NUM['b']; e = hole_ & ~rolled(hole_, 1, 0); a[e] = NUM['b']; e = ~hole_ & (rolled(hole_, 0, 1) | rolled(hole_, 1, 0) | rolled(hole_, 0, -1) | rolled(hole_, -1, 0)); a[e] = NUM['W']; c.lit |= e
        L = []
        for n in s.gone:                             # the field goes: near his hand first, each piece on its own, away into the depth
            v = u - s.d[n] / 24; vx, w, ph = s.rnd[n]
            if 0 < v < 15 + ph * 26: z = 1 - v / (15 + ph * 26); L.append((z, n, vx * v, .05 * v * v + .4 * v, w * v))
        for z, n, dx, dy, w in sorted(L): shard(a, c, list(s.cells.values())[n], s.snap, dx, dy, w, .12 + .88 * z ** .8, max(.35, abs(math.cos(w * 3))), (CLEAR, CLEAR, SKY, SHADE)[n % 4] if z > .55 else DIM[(CLEAR, SHADE)[n % 2]], 1, None)
        for i in (2, 0, 1):                          # they, each on a slab of the field: it breaks loose, hangs, tips, and is small and blue in the night
            if i >= len(s.foes): continue
            dx, dy, z, m = s.HANG[i]; k = ease(u / 9); v = max(0, u - 24 - i * 5)
            if v < 24: g = v / 24; shard(a, c, s.slab[i], s.snap, dx * k + (18, -10, -24)[i] * g, dy * k + math.sin(u * .15 + i * 2) * 1.2 * k - 6 * g + 30 * g * g, z * k * (1 + 2.4 * g), 1 + (m - 1) * k - .8 * g ** .8, 1, CLEAR if g < .3 else DIM if g < .62 else DIM[DIM], 3 if g < .4 else 1, (18, -20, 14)[i] if g < .3 else None)
def fight():
    c = Air(seed=5); me = him(c, 55, 3); net = Net(c); goal = {}; keys.say(''); F = {}
    def foe(n, x, y, to, speed, make=crab): f = F[n] = make(c, x, y, lambda: goal[n], speed); goal[n] = to; return f
    foe('one', 196, GY - 1, (80, GY - 1), .95); foe('back', 6, GY + 3, (40, GY + 3), .5); foe('high', 186, 44, (112, 50), .45); foe('low', 246, 92, (190, 92), .3); foe('big', 214, 78, (160, 78), .32, big); once = cuts(c, net, [F['one'], F['big'], F['high']], me.bits); tomb = []
    def g(a, t):
        if tomb: sky = a.copy(); base = nums(c.sc.ground); night(sky, np.ones_like(sky, bool), t, seed=11, cloud=.95); stuck(a, c, [(q, x, y, w, h, s, max(0, (t0 + 5 - t) / 5) ** .8 * 100 if t < t0 + 5 else 0) for q, x, y, w, h, s, t0 in tomb if t > t0], sky, base, t)
    on(c, g)
    def crack(dx, dy, seed, size=.9): return lambda x, y: (net.add(x + dx * me.f, y + dy, size, seed), me.bits.spray(x, y, me.y, 5, 0, 80, 1.8, 1, .2))
    def play():
        keys.say('three blows, three cracks'); yield from me.stand(6); keys.stick(1); keys.tap('light'); yield from blow(me, 'wind', 4, 'jab', 3, 1, crack(4, 2, 1, .85)); keys.tap('light'); yield from blow(me, 'guard', 4, 'cross', 25, 0, crack(12, -12, 4, .8), smear='n'); keys.tap('light')
        yield from blow(me, P['crouch'].but(near=(-5, -4)), 5, 'cross', 21, 0, crack(16, 5, 8, .8), 4, 'n'); keys.stick(); yield from me.play(Key(P['guard'], 4)); yield from me.play(Key(P['crouch'], 2), Key(P['guard'], 8, -40, 'both'))
        while F['one'].hits < 1: me.p = P['guard']; yield
        keys.say('it walks in and hangs there'); b = F['back']; b.speed = 1.3
        while abs(b.x - me.x) > 21: goal['back'] = (me.x, me.y + 2); yield
        goal['back'] = (b.x, b.y); b.lean = .5; yield from wait(5); b.lean = -.6; keys.say('he looked one way: that hurts'); me.flash = 3; c.shake(5); me.gust = (2.4, .8); star(c, me.x - 5, me.y, 10, .7, 0, 'Wso'); yield from me.play(Key(P['hurt'].but(lean=.5), 3, 9, 'out')); b.lean = 0; yield from me.play(Key(P['crouch'], 6, 2)); me.dir = 'left'; goal['back'] = (b.x - 3, b.y)
        keys.stick(-1); keys.press('light', 2); keys.say('light held: he pulls a crack'); pull = P['dash'].but(lean=.5, hands='palm'); yield from me.play(Key(P['wind'].but(lean=-.2), 5, how='both')); x0, y0 = me.x - 6, me.y - 11; line = NS(x=x0, open=0, end=0); path = jag(x0, y0, 14, y0 + 2, .16, 4, 8); L0 = x0 - 14
        def drawn(a, t):
            if line.end and t - line.end > 26: return
            z = 1 - max(0, t - line.end - 14) / 12 if line.end else 1; q = part(path, (x0 - line.x) / L0)
            if line.open: w = line.open * z; needle(a, c, (x0 + line.x) / 2, y0 + 1, .03, (x0 - line.x) / 2 * (.3 + .7 * z), 5.4 * w, t, 5)
            seam(a, c, q) if z > .3 else None; [seam(a, c, part([p, (p[0] + (4, -5)[i % 2], p[1] + (-7, 8)[i // 2 % 2]), (p[0] + (2, -9)[i % 2], p[1] + (-13, 12)[i // 2 % 2])], z)) for i, p in enumerate(q[1:-1]) if i % 2 == 0]
        on(c, drawn); me.solid = False; me.gust = (-2, .3); x1 = me.x
        for i in range(9): me.p = pull; me.calm = False; me.smear = 'f'; me.x = x1 - (x1 - 18) * EASE['both']((i + 1) / 9); line.x = min(line.x, me.hand(1)[0]); keys.stage(1) if i == 2 else keys.stage(2) if i == 6 else None; freeze(b) if i == 5 else None; yield
        me.smear = ''; me.solid = True; keys.let('light'); keys.stick(); yield from me.keep(8, P['guard'].but(lean=.3, far=(11, -9))); thaw(b); line.open = 1; line.end = c.t; c.shake(5); Fall(c, b, [(2, 0, -8)], 5, 5, 1.3, 50, .9); me.bits.spray(b.x, y0, b.y, 12, -90, 150, 2.6, 1.3, .4); me.flare = .5; yield from me.play(Key(P['cross'], 2, smear='n')); yield from me.keep(6)
        me.flare = 0; me.dir = 'right'; yield from me.play(Key(P['guard'], 5)); yield from me.go(43, 2.6, True); keys.stick(1); keys.tap('heavy'); keys.say('heavy: the net flies out'); one = F['one']
        def go(x, y): smash(c, net, me, x, y, 1, 4); Fall(c, one, [(-34, 0, -8), (50, 2, -6)], 3, 3, 1.5, 60, 1.3); [(f.hit(2.6, 0, 1.5, 18, 0, scrap=False), me.bits.spray(f.x - 6, f.y - 12, f.y, 5, 180, 90, 1.6, 1, .3)) for f in (F['big'], F['high']) if f.x < 176]
        yield from blow(me, P['wind'].but(lean=-.35), 7, 'cross', 9, 0, go, 7, 'n', 2.2); keys.stick(); yield from me.play(Key(P['guard'], 5)); goal['high'] = (100, 60); goal['big'] = (142, 78); F['big'].speed = .6; F['high'].speed = .9; F['low'].speed = .7; yield from me.play(Key(P['crouch'], 2), Key(P['guard'], 6, 34 - me.x, 'both')); yield from me.settle(5)
        yield from me.stand(4); keys.press('heavy', 3); keys.say('heavy held: hand on the air'); hand = P['jab'].but(hands='palm', lean=.45); yield from me.play(Key(P['wind'], 5, how='both'), Key(hand, 6, how='both')); x, y = me.hand(1); A = Fallout(c, me, x, y); me.flare = .3
        for n, (R, k) in enumerate(((36, .3), (78, .45), (215, .6))):
            r0 = A.R; keys.stage(n + 1); c.shake(3 + 2 * n); me.gust = (-.8 - .4 * n, .3); me.flare = .3 + .25 * n; A.k = k
            for i in range(13): A.R = r0 + (R - r0) * ease((i + 1) / 4); me.p = hand; me.tremble = 0; yield
        [freeze(f) for f in (F['high'], F['low'], F['big'])]; A.still = True; keys.say('it is broken, it just stands'); yield from wait(11); keys.let('heavy'); keys.say('now it falls'); A.break_([F['high'], F['big'], F['low']]); c.shake(9); me.flare = .8
        for i in range(A.SHUT): me.p = hand; me.gust = (-1.2 * (i < 26), .5) if i % 5 == 0 else me.gust; yield
        keys.say('the night shuts again'); me.flare = .2; yield from me.play(Key(P['guard'], 10, how='both')); yield from wait(8); keys.say('i broke the picture')
        for f, x, y, w, h, s in ((F['high'], 92, 84, 16, 42, -.16), (F['low'], 124, 64, 15, 38, .12), (F['big'], 160, 92, 20, 58, .1), (None, 190, 78, 8, 20, -.3), (None, 70, 98, 7, 16, .3)):
            tomb.append(({k: z for k, z in rot(f.cell(), 14 if s < 0 else -12).px.items()} if f else None, x, y, w, h, s, c.t)); yield from wait(4); c.thud(x, y, .9 if f else .4); me.bits.spray(x, y - 3, y + 2, 5 if f else 2, -90, 140, 1.8, 1.5, .4)
        yield from me.settle(8); yield from me.stand(60)
    return c.film(play(), n=N_)
N_ = 372
SCENES = dict(a_rule=rule, a_fight=fight)
