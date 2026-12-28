# w_crack_a.py: a) The Pane in motion. cracks stay where his fist stopped and cut who walks in; a heavy blow sends the net off as shards;
# his hand flat on it, held: the whole picture cracks, stands, falls out with the foes on their slabs, night takes them, it closes
from w_crack_plate import *
from w_crack_play import *
def cuts(c, net, foes, bits):                        # who walks into the broken field is cut by a plate's edge and held in it
    L = {}
    def g(sc, t):
        for f in foes:
            if id(f) not in L and not f.hidden and not f.grip and f.stunned <= 0 and any(net.at(f.x + e, f.y - f.high) for e in (-6, 0, 6)): L[id(f)] = Caught(c, net.F, list(net.b), f, bits)
    c.each.append(g); return L
def passing(c, net, foes):                           # who only brushes the broken field: as long as he is in it his picture is cut too. foes: (foe, angle, x of the line)
    def g(sc, t):
        for f, ang, x in foes:
            here = not f.hidden and any(net.at(f.x + e, f.y - f.high) for e in (-9, 0, 9)); mine = getattr(f, 'cut_', None); k = f.k_ = max(0, min(1, getattr(f, 'k_', 0) + (.34 if here else -.34)))
            if k and 'cell' not in f.__dict__: f.cell = f.cut_ = lambda f=f, ang=ang, x=x: Cell(parted(type(f).cell(f).px, (ang, x, -f.high), 4 * f.k_, 3 * f.k_), True)
            elif not k and mine and f.__dict__.get('cell') is mine: del f.cell; f.cut_ = None
    c.each.append(g)
def smash(c, net, me, x, y, foes=(), touch=None, power=3.4, seed=2, up=1.0):       # the plates go off as they lay, all of them at once
    L = net.take(); Flight(c, net.F, L, x - 10 * me.f, y, me.f, power, 26, 13, me.y, up, foes, touch, me.bits, seed); mid = [net.F.mid[i] for i in L][::3]; [me.bits.spray(X, Y, me.y, 4, 0 if me.f > 0 else 180, 100, 3.2, 1.4, .3) for X, Y in mid]; c.shake(7)
def rule():
    c = Air(seed=5); me = him(c, 42, 2); F = Field([(62, 69), (92, 64)], 4); net = Panes(c, F); f = crab(c, 166, GY + 2, lambda: (60, GY + 2), 1.0); f.stunned = 0; two = crab(c, 128, 142, lambda: (me.x + 20, me.y + 3) if c.t > 66 else (128, 142), 1.95); held = cuts(c, net, [f], me.bits); crack = lambda X, Y: lambda x, y: (net.hit(X, Y), me.bits.spray(x + 2, y, me.y, 4, 0, 80, 1.8, 1, .2), spot_(c, x + 2, y))
    def play():
        keys.say('his fist breaks the air'); yield from me.stand(6); keys.stick(1); keys.tap('light'); yield from blow(me, 'wind', 5, 'jab', 3, 1, crack(62, 69), 4)
        yield from me.play(Key(P['guard'], 4)); keys.tap('light'); keys.say('the next crack joins it'); yield from blow(me, 'wind', 5, 'cross', 27, 0, crack(92, 64), 4, 'n'); keys.stick()
        yield from me.play(Key(P['guard'], 4)); yield from me.play(Key(P['crouch'], 2), Key(P['guard'], 7, -33, 'both')); yield from me.settle(4)
        while not held: yield
        keys.say('who walks in is cut and held'); yield from wait(9); keys.tap('heavy'); yield from me.play(Key(P['wind'].but(lean=-.3), 7, 4, 'both')); keys.say('heavy: the broken air flies')
        def go(x, y): smash(c, net, me, x, y); held[id(f)].free(); f.vx = 0; apart(Fall(c, f, [(-58, 0, -8)], 3, 2, 1.0, 70, 1.1), ((.5, 1.2), (2.6, 2.6)))
        yield from blow(me, P['wind'].but(lean=-.35), 1, 'cross', 9, 0, go, 6, 'n', 2); yield from me.play(Key(P['guard'], 4)); yield from me.settle(4); yield from me.stand(6)
        keys.tap('heavy'); keys.say('nothing broken: only a fist'); yield from blow(me, 'wind', 5, 'cross', 4, 0, lambda x, y: me.bits.spray(x + 3, y, me.y, 2, 0, 50, 1, .8, 0), 4, 'n'); yield from me.play(Key(P['guard'], 4)); keys.say('no crack holds it: he is hit')
        while two.x - me.x > 23: me.p = P['guard']; yield
        two.way = None; two.lean = .5; yield from wait(4); two.lean = -.6; two.x -= 4; me.flash = 3; c.shake(5); me.gust = (-2.4, .8); star(c, me.x + 6, me.y, 10, .7, 180, 'Wso'); yield from me.play(Key(P['hurt'], 3, -11, 'out')); two.lean = 0; yield from me.play(Key(P['crouch'], 3, -1)); yield from me.settle(5); yield from me.stand(20)
    return c.film(play(), n=132)
def spot_(c, x, y): c.lay(lambda a, k: star_hit(a, c, x, y, k, .55, 3), 5)
class Fallout:
    """the great blow. R(t) how far the cracks have run from his hand; break_(foes): from then on it falls; the slabs hang, then night takes them; close at u = shut"""
    HANG = ((2, 8, -.5, 1), (0, 20, .3, 1.1), (-8, 10, .5, .9)); SHUT = 50
    def __init__(s, c, me, x, y, net): s.c, s.me, s.t0, s.x, s.y, s.R, s.tb, s.still = c, me, c.t, x, y, 0, None, False; s.F, s.net = net.F, net; s.I = s.F.I; s.mid = s.F.mid; s.d = np.array([math.hypot(u - x, v - y) for u, v in s.mid]); q = jag(x + 3, y, W + 4, y + 3, .42, 6, 13); s.yl = np.round(np.interp(XX, [p[0] for p in q], [p[1] for p in q])); on(c, s.draw)
    def break_(s, foes): s.tb, s.foes = s.c.t, foes
    def draw(s, a, t):
        c, me = s.c, s.me; about = {n for n, (X, Y) in enumerate(s.mid) if math.hypot(X - me.x, (Y - me.y + 13) * .85) < 12}
        if s.tb is None:                             # the net itself grows: one plate after the other as the cracks reach it
            [s.net.b.setdefault(n, t) for n in range(len(s.mid)) if s.d[n] < s.R and n not in about]
            if s.still and t % 5 < 3: spot(a, c, s.x + 5, s.y, 5 - t % 5)
            return
        u = t - s.tb
        if u == 0:
            s.snap = a.copy(); [setattr(f, 'hidden', True) for f in s.foes]; s.gone = []
            for n in range(len(s.mid)):
                X, Y = s.mid[n]; th = abs(math.atan2(Y - s.y, X - s.x))
                if th < 1.2 and 3 < s.d[n] < 134 + 10 * math.sin(n * 5): s.gone.append(n)
            body = lambda x, y, w, h: [(x - w * 1.25, y - h * .55), (x - w * .1, y - h * 1.2), (x + w * .85, y - h * .75), (x + w * 1.45, y + 5), (x - w * .45, y + 6)]; s.slab = [body(f.x, f.y, *((18, 32) if f.big else (15, 23))) for f in s.foes]; r = random.Random(4); s.rnd = {n: (r.uniform(-1.4, 1.4), r.uniform(-.09, .09), r.random()) for n in s.gone}
        shut = u - s.SHUT; out = [n for n in s.gone if u > s.d[n] / 24]; z = 1 if shut < 0 else 1 - ease(shut / 12) if shut < 12 else 0; hole_ = np.isin(s.I, out)
        for n in out: s.net.b.pop(n, None)
        if u == s.SHUT - 14: s.net.heal = t           # the cracks round the hole close while the night still stands
        if shut >= 0:                                # its edges run together: a mouth, a slit, one white line that goes out at his hand
            v = s.y + (YY - s.yl) / max(.02, z); hole_ = hole_[np.clip(np.round(v).astype(int), 0, H - 1), IX] & (np.abs(v - H / 2) < H / 2) & (z > 0); e = max(0, (shut - 9) / 7); far_ = s.x + 6 + 134 * (1 - e); m = (np.abs(YY - s.yl) < np.where(XX < far_ - 40, 1.1, .6)) & (XX > s.x + 3) & (XX < far_)
            if e >= 1: s.c.front.remove(s.draw); return
            if shut > 6: a[rolled(m, 0, 1)] = NUM['n']; a[m] = NUM['W']; c.lit |= m; hole_ &= ~m
            if shut > 12: spot(a, c, s.x + 4, s.y, 3)
        if hole_.any():
            night(a, hole_, t, c.lit); e = hole_ & ~rolled(hole_, 0, 1); a[e | (rolled(e, 0, 1) & hole_)] = NUM['b']; e = hole_ & ~rolled(hole_, 1, 0); a[e] = NUM['b']; e = ~hole_ & (rolled(hole_, 0, 1) | rolled(hole_, 1, 0) | rolled(hole_, 0, -1) | rolled(hole_, -1, 0)); a[e] = NUM['W']; c.lit |= e
        L = []
        for n in s.gone:                             # the field goes: near his hand first, each piece on its own, away into the depth
            v = u - s.d[n] / 24; vx, w, ph = s.rnd[n]
            if 0 < v < 15 + ph * 26: z = 1 - v / (15 + ph * 26); L.append((z, n, vx * v, .05 * v * v + .4 * v, w * v))
        for z, n, dx, dy, w in sorted(L): shard(a, c, s.F.q[n], s.snap, dx, dy, w, .12 + .88 * z ** .8, max(.35, abs(math.cos(w * 3))), s.F.tone[n] if z > .55 else DIM[s.F.tone[n]], 1, None)
        for i in (2, 0, 1):                          # they, each on a slab of the field: it breaks loose, hangs, tips, and is small and blue in the night
            if i >= len(s.foes): continue
            dx, dy, z, m = s.HANG[i]; k = ease(u / 9); v = max(0, u - 24 - i * 5)
            if v < 24: g = v / 24; shard(a, c, s.slab[i], s.snap, dx * k + (18, -10, -24)[i] * g, dy * k + math.sin(u * .15 + i * 2) * 1.2 * k - 6 * g + 30 * g * g, z * k * (1 + 2.4 * g), 1 + (m - 1) * k - .8 * g ** .8, 1, CLEAR if g < .3 else DIM if g < .62 else DIM[DIM], 3 if g < .4 else 1, (18, -20, 14)[i] if g < .3 else None)
def fight():
    c = Air(seed=5); me = him(c, 55, 3); FD = Field([(76, 70), (104, 58), (122, 74)], 11); net = Panes(c, FD); goal = {}; keys.say(''); F = {}
    def foe(n, x, y, to, speed, make=crab): f = F[n] = make(c, x, y, lambda: goal[n], speed); goal[n] = to; return f
    foe('one', 196, GY - 1, (80, GY - 1), .95); foe('back', 6, GY + 3, (40, GY + 3), .5); foe('high', 186, 44, (112, 50), .45); foe('low', 246, 92, (190, 92), .3); foe('big', 218, 80, (176, 80), .32, big); held = cuts(c, net, [F['one']], me.bits); passing(c, net, ((F['back'], -52, 3), (F['high'], 38, 0))); tomb = []
    def g(a, t):
        if tomb: sky = a.copy(); base = nums(c.sc.ground); night(sky, np.ones_like(sky, bool), t, seed=11, cloud=.95); stuck(a, c, [(q, x, y, w, h, s, max(0, (t0 + 5 - t) / 5) ** .8 * 100 if t < t0 + 5 else 0) for q, x, y, w, h, s, t0 in tomb if t > t0], sky, base, t)
    on(c, g)
    def crack(X, Y, on_=None): return lambda x, y: ((on_ or net).hit(X, Y), me.bits.spray(x + 2, y, me.y, 5, 0, 80, 1.8, 1, .2), spot_(c, x + 2, y))
    def play():
        keys.say('three blows, three cracks'); yield from me.stand(6); keys.stick(1); keys.tap('light'); yield from blow(me, 'wind', 4, 'jab', 3, 1, crack(76, 70)); keys.tap('light'); yield from blow(me, 'guard', 4, 'cross', 25, 0, crack(104, 58), smear='n'); keys.tap('light')
        yield from blow(me, P['crouch'].but(near=(-5, -4)), 5, 'cross', 21, 0, crack(122, 74), 4, 'n'); keys.stick(); yield from me.play(Key(P['guard'], 4)); yield from me.play(Key(P['crouch'], 2), Key(P['guard'], 8, -40, 'both'))
        while not held: me.p = P['guard']; yield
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
        me.smear = ''; me.solid = True; keys.let('light'); keys.stick(); yield from me.keep(8, P['guard'].but(lean=.3, far=(11, -9))); thaw(b); line.open = 1; line.end = c.t; c.shake(5); apart(Fall(c, b, [(-28, 0, -8)], 5, 4, 1.0, 34, .9), ((-1.6, 2.6), (.2, 1))); me.bits.spray(b.x, y0, b.y, 12, -90, 150, 2.6, 1.3, .4); me.flare = .5; yield from me.play(Key(P['cross'], 2, smear='n')); yield from me.keep(6)
        me.flare = 0; me.dir = 'right'; yield from me.play(Key(P['guard'], 5)); yield from me.go(43, 2.6, True); keys.stick(1); keys.tap('heavy'); keys.say('heavy: the net flies out'); one = F['one']
        def touch(q): q.flash = 3; q.hit(2.2 if q.big else 3.2, 0, 1.6, 20, 0, scrap=False); me.bits.spray(q.x - 7, q.y - q.high, q.y, 6, 180, 100, 1.8, 1, .3); c.shake(4)
        def go(x, y): held[id(one)].free(); smash(c, net, me, x, y, (F['big'], F['high'], F['low']), touch, 4.2); apart(Fall(c, one, [(-58, 0, -8)], 3, 2, 1.0, 60, 1.3), ((.4, 1.2), (2.8, 3)))
        yield from blow(me, P['wind'].but(lean=-.35), 7, 'cross', 9, 0, go, 6, 'n', 2.2); keys.stick(); yield from me.play(Key(P['guard'], 4)); goal['high'] = (106, 58); goal['big'] = (156, 80); F['big'].speed = .6; F['high'].speed = .8; F['low'].speed = .7
        me.solid = False; h = (34 - me.x) / 2; yield from me.play(Key(P['crouch'], 2), Key(P['leap'].but(lean=-.1), 5, h, 'both', lift=5), Key(P['crouch'], 3, 0, lift=0), Key(P['leap'].but(lean=-.1), 5, h, 'both', lift=4), Key(P['guard'], 2, lift=0)); me.solid = True; c.dust(me.x - 4, me.y, 4, -1)
        G = Field([(54, 70), (66, 60)], 5, 520, 13); web2 = Panes(c, G); keys.stick(1); keys.tap('light'); keys.say('two quick cracks first'); yield from blow(me, 'wind', 3, 'jab', 1, 1, crack(54, 70, web2), 2); keys.tap('light'); yield from blow(me, 'guard', 3, 'cross', 2, 0, crack(66, 60, web2), 3, 'n'); keys.stick()
        keys.press('heavy', 3); keys.say('heavy held: hand on the cracks'); hand = P['jab'].but(hands='palm', lean=.45); yield from me.play(Key(P['wind'], 3, how='both'), Key(hand, 4, how='both')); x, y = me.hand(1); A = Fallout(c, me, x, y, web2); me.flare = .3
        for i in range(36):                          # they run on from the lines that lie there, on in every frame
            n = i // 12; A.R = 34 + (i % 12 + 1) / 12 * (20, 46, 130)[n] + (0, 20, 66)[n]; me.p = hand; me.gust = (-.8 - .4 * n, .3) if i % 4 == 0 else me.gust; me.flare = .3 + .02 * i; me.tremble = 0
            if i % 12 == 0: keys.stage(n + 1); c.shake(3 + 2 * n)
            yield
        [freeze(f) for f in (F['high'], F['low'], F['big'])]; A.still = True; keys.say('all is broken, all stands still'); yield from wait(9); keys.let('heavy'); keys.say('now it falls'); A.break_([F['high'], F['big'], F['low']]); c.shake(9); me.flare = .8
        for i in range(A.SHUT): me.p = hand; me.gust = (-1.2 * (i < 26), .5) if i % 5 == 0 else me.gust; yield
        keys.say('the night shuts again'); me.flare = .2; yield from me.play(Key(P['guard'], 10, how='both')); yield from wait(8); keys.say('i broke the picture')
        for f, x, y, w, h, s in ((F['high'], 92, 84, 16, 42, -.16), (F['low'], 124, 64, 15, 38, .12), (F['big'], 160, 92, 20, 58, .1), (None, 190, 78, 8, 20, -.3), (None, 70, 98, 7, 16, .3)):
            tomb.append(({k: z for k, z in rot(f.cell(), 14 if s < 0 else -12).px.items()} if f else None, x, y, w, h, s, c.t)); yield from wait(4); c.thud(x, y, .9 if f else .4); me.bits.spray(x, y - 3, y + 2, 5 if f else 2, -90, 140, 1.8, 1.5, .4)
        yield from me.settle(8); yield from me.stand(60)
    return c.film(play(), n=N_)
N_ = 372
SCENES = dict(a_rule=rule, a_fight=fight)
