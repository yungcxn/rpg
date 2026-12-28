# w_crack_c.py: c) Behind Glass in motion. he strikes and the air stands as a pane; what they throw sticks in it; a kick sends it off with all of
# that. it holds three blows, then it breaks on him. held heavy: three panes corner to corner round one of them, and they break inward
from w_crack_plate import *
from w_crack_play import *
from w_crack_shapes import slot
RAYS_ = (-118, -52, -8, 38, 96, 158)
class Sheet:
    """a pane from its birth to its end: struck at (u, v), its edge and foot stand first, the last great pieces come in; hits: what sticks, (u, v, seed, frame)"""
    def __init__(s, c, me, p, u=22, v=27, seed=5, face=(0, 1, 0, 2, 0, 0), back=False, slow=1, late=(), rays_=RAYS_, bare=False, rise=0): s.rays, s.bare, s.rise = rays_, bare, rise; s.c, s.me, s.p, s.u, s.v, s.t0, s.slow, s.late, s.hits, s.jump, s.back = c, me, p, u, v, c.t, slow, late, [], -99, back; s.G = Broken(panes(p, u, v, rays_), seed, reach=16); s.G.face = list(face); on(c, s.draw, back)
    def xy(s, u=None, v=None): return s.p.at(s.u if u is None else u, s.v if v is None else v)
    def struck(s): s.jump = s.c.t
    def draw(s, a, t):
        c, p = s.c, s.p; k = (t - s.t0) / s.slow; snap = a.copy(); n = len(s.G.q); x, y = s.xy(); slot(a, c, p, 0, p.w * min(1, (k + 1) / 3)); j = t - s.jump; sh = 1 + (.5 * math.cos(j * 2.2) * math.exp(-j / 4) if j < 14 else 0)
        if s.bare and s.rise: s.G.face = [1 if i % 2 == s.rise % 2 and t - s.t0 < 12 + 3 * i else 0 for i in range(len(s.G.face))]
        if s.bare and t - s.t0 < 7:                  # one of the three: it comes up out of the turf whole, blue in the light, the turf breaks along its foot
            z = 1 - ease((t - s.t0 + 1.6) / 7); d = snap.copy(); was = s.G.r.getstate(); slot(d, c, p); s.G.off = None if k == 2 else s.G.off; stood(d, c, p, s.G, s.u, s.v, t, 0); s.G.r.setstate(was) if k < 2 else None; m = d != snap; h = round(z * (max(v for _, v in p.out) + 4)); (x0, y0), (x1, y1) = p.at(0, 0), p.at(p.w, 0); base = np.interp(XX, [x0, x1], [y0, y1]); m = rolled(m, 0, h) & (YY <= base + 1); a[m] = rolled(d, 0, h)[m]; c.lit |= m
            for i in range(0, round(p.w) + 1, 2): X, Y = map(round, p.at(i, 0)); e = round(3 * z * hash_(i, 3, s.rise)) + 1; a[Y - e:Y + 1, X:X + 2] = NUM['g']; a[Y - e, X] = NUM['l']; a[Y + 1, X:X + 2] = NUM['k']
            return
        if k < 2: rays(a, c, x, y, [(g, 34 * (k + 1) / 2) for g in s.rays]); s.bare or hole(a, c, x, y, 7, t, 3, 6); return
        near_ = sorted(range(n), key=lambda i: math.dist(centre(s.G.q[i]), (x, y)))[:max(1, round(n * (k - 1) / 4))]; stood(a, c, p, s.G, s.u, s.v, t, 0 if s.bare else 6 if j > 2 else 9, sh, near_)
        if k < 7 and s.late:
            z = 1 - ease((k - 2) / 5)
            for i, dx, dy, w in ((s.late[0], 24, -14, .4), (s.late[1], 30, 8, -.4)): shard(a, c, s.G.q[i], snap, dx * z, dy * z, w * z, .8 + .2 * (1 - z), face=FACES[s.G.face[i]], deep=2, band=None)
            hole(a, c, x, y, 7, t, 3, 6)
        for u, v, e, t1 in s.hits: q = t - t1; X, Y = s.xy(u, v); shot(a, c, X + (2, -1, 1, 0)[min(3, q)], Y, e, star=min(1, (q + 1) / 2)); star_hit(a, c, X, Y, q, .6, e)
        if 7 <= k < 9: M = p.mask(); e = M & (np.abs(XX + YY - (p.x + p.y) + 20 - (k - 7) * 40) < 9); a[e] = GLINT[a[e]]
    def off(s, way=1, power=4.2, n=24, x=None, y=None, up=1.2):          # it goes along its own lines: first the same pieces 1 to 2 px apart, then each its way; no night behind
        L = s.c.back if s.back else s.c.front; L.remove(s.draw); r = random.Random(3); X, Y = s.xy(); X, Y = X - 14 * way if x is None else x, Y if y is None else y; q_ = [(h, i) for i, q in enumerate(s.G.q) for h in halve(q, *centre(q), r.uniform(.6, 1.5)) if len(h) > 2]; v = []; t0 = s.c.t; st = NS(snap=None)
        for h, i in q_: a, b = centre(h); d = math.hypot(a - X, b - Y) + 8; z = r.uniform(.7, 1.3); v.append((((a - X) / d * (.5 if way else 1) + way) * power * z, (b - Y) / d * power * .75 - r.uniform(.2, up), r.uniform(-.13, .13), r.uniform(.12, .22)))
        def g(a, t):
            k = t - t0
            if st.snap is None: bare = a.copy(); s.draw(a, t); st.snap = a.copy(); a[:] = bare
            if k >= n: s.c.front.remove(g); return
            for (h, i), (vx, vy, w, fl) in zip(q_, v): m = centre(s.G.q[i]); d = math.dist(m, (X, Y)) + 1; e = min(1.8, .9 * (k + 1)); j = max(0, k - 1); u = j * (1 - .011 * j); plate(a, s.c, st.snap, inset(h, .3 if k < 2 else .7), (m[0] - X) / d * e + vx * u, (m[1] - Y) / d * e + vy * u + .085 * j * j, w * j, 1 - max(0, (k - n * .45) / (n * .55)) ** 1.2 * .85, max(.24, abs(math.cos(j * fl))), fly=min(1, .2 + k / 4))
        s.c.front.append(g)
class Leaning(Pane):                                 # a pane whose top leans over by lean px a px of height
    lean = 0
    def at(s, u, v): x, y = super().at(u, v); return x + v * s.lean, y
def leaning(l, *q): p = Leaning(*q); p.lean = l; return p
def fired(c, f, s, u, v, n=11, seed=1, hit=None):    # the big one shoots: fire out of its mouth, a ball that flies n frames and sticks in the pane at (u, v), or hits
    f.held_ = True; f.lean = .3; yield from wait(3); f.lean = -.5; x0, y0 = f.x - 15, f.y - 21; star(c, x0 - 4, f.y, 19, .6, 180, 'Wso', 4); c.cloud_(x0 - 6, f.y, 21, 4, 2.6, 'WWyy', 180, 1.8, 10); at = NS(k=0)
    def g(a, t):
        X, Y = s.xy(u, v) if s else (c.me.x + 6, c.me.y - 11); k = (at.k + 1) / n; x, y = x0 + (X - x0) * k, y0 + (Y - y0) * k - math.sin(k * math.pi); shot(a, c, x, y, seed, star=0)
        for i in range(1, 4): q = max(0, k - i * .07); trace(a, [(x0 + (X - x0) * q + 6, y0 + (Y - y0) * q - math.sin(q * math.pi))] * 2, 'or'[i % 2], 2 if i < 2 else 1, c.lit)
    on(c, g)
    for i in range(n): at.k = i; f.lean = -.5 * (1 - i / n); yield
    c.front.remove(g); f.held_ = False; f.lean = 0
    if s: s.hits.append((u, v, seed, c.t)); s.struck(); x, y = s.xy(u, v); c.me.bits.spray(x, y, y + v, 5, 180, 110, 1.6, 1, .3); c.shake(3)
    if hit: hit()
class Pins:                                          # flat thin triangles of the pane that fly into the big one, point in, and stay: long, middle, short; in the long one grass is seen
    Q = (((-33, -37), (-27, -44), (3, -23)), ((-26, -9), (-22, -17), (-6, -13)), ((-16, 2), (-18, -4), (-5, -6)))
    def __init__(s, c, f, x, y, n=4): s.c, s.f, s.x, s.y, s.t0, s.n = c, f, x, y, c.t, n; h = scene.stage.SHEET.crop((32, 0, 48, 16)).convert('RGBA'); g = Image.new('RGB', (16, 16), scene.stage.RGB['l']); g.paste(h, (0, 0), h); s.grass = np.tile(nums(g), (H // 16, W // 16)); on(c, s.draw)
    def draw(s, a, t):
        k = min(1, (t - s.t0 + 1) / s.n)
        if s.f.hidden: return
        if getattr(s, 'end', 0):
            s.c.front.remove(s.draw); [s.c.me.bits.spray(s.f.x - 16, s.f.y - 28 + i * 9, s.f.y, 4, 180, 120, 1.3, 1, .7, .8) for i in range(3)]; return
        for i, q in enumerate(s.Q): p = moved(q, s.f.x, s.f.y); X, Y = centre(p); shard(a, s.c, p, a, (s.x + i * 4 - X) * (1 - k), (s.y + i * 9 - Y) * (1 - k), 0, deep=0, band=None if i else 9, see=s.grass if i == 0 else SKY[s.grass] if i == 1 else np.where((XX - X) * .5 + YY - Y < 0, NUM['W'], NUM['y'])); s.c.me.bits.spray(s.f.x - 8, s.f.y - 24 + i * 8, s.f.y, 4, 180, 100, 1.8, 1, .2) if t - s.t0 == s.n else None
class Foot:                                          # what a kicked pane leaves: its foot in the slot, four great pieces that fly, turn and lie
    LIE = (((104, 58), (120, 50), (125, 58), (111, 64)), CLEAR, (14, 6)), (((110, 100), (132, 95), (140, 103), (119, 108)), SKY, (8, -9)), (((186, 60), (200, 50), (204, 66)), SHADE, (5, 9)), (((188, 98), (204, 94), (198, 103)), CLEAR, (9, 9))
    def __init__(s, c, p): s.c, s.p, s.t0 = c, p, c.t; on(c, s.draw, True); on(c, s.fly)
    def take(s, x, y): s.gone = s.c.t; s.to = (x, y)      # what lies about gets up and flies into the new panes
    gone = None
    def lay(s, a, k): snap = a.copy(); x, y = s.p.at(26, 22); [shard(a, s.c, q, a, (x - centre(q)[0]) * (1 - k), (y - centre(q)[1]) * (1 - k) - math.sin(k * math.pi) * 22, (1 - k) * (5, -4, 6, -5)[i], 1, max(.3, abs(math.cos((1 - k) * 7))), deep=1, band=None, see=None if k < 1 else far(snap, o, f), face=f) for i, (q, f, o) in enumerate(s.LIE)]
    def fly(s, a, t):
        k = (t - s.t0) / 13
        if k < 1: s.lay(a, k * .6 + .4 * k * k)
        else: s.c.front.remove(s.fly); s.c.shake(3); [s.c.me.bits.spray(*centre(q), centre(q)[1] + 3, 4, -90, 160, 1.3, 1, .6) for q, _, _ in s.LIE]
    def draw(s, a, t):
        c, p, w, v_ = s.c, s.p, s.p.w / 50, 1 - max(0, t - s.t0 - 9) / 9; snap = a.copy(); v_ <= 0 or slot(a, c, p); at = lambda *q: [p.at(u * w, v * v_) for u, v in q]
        for q, f, o, z in ((at((0, 0), (0, 33), (4, 26), (9, 24), (15, 8), (16, 0)), SKY, (6, 9), -8), (at((16, 0), (15, 8), (20, 5), (26, 0)), CLEAR, (4, 0), None), (at((33, 0), (35, 7), (41, 11), (44, 22), (50, 19), (50, 0)), SHADE, (-9, 7), 2)) if v_ > 0 else (): shard(a, c, q, a, face=CLEAR, deep=2, band=z, see=far(snap, o, f))
        if t - s.t0 >= 13 and s.gone is None: s.lay(a, 1)
        if s.gone is not None and t - s.gone < 9: z = ((t - s.gone + 1) / 9) ** 2; [shard(a, c, q, a, (s.to[0] - centre(q)[0]) * z, (s.to[1] - centre(q)[1]) * z - 10 * math.sin(z * math.pi), z * (3, -4, 4, -3)[i], 1 - .4 * z, deep=1, band=None, face=f) for i, (q, f, o) in enumerate(s.LIE)]
def streak(c, x0, y0, x1, y1):                       # the crack that runs from his fist to where the pane is struck
    q = jag(x0, y0, x1, y1, .16, 3, 8); c.lay(lambda a, k: seam(a, c, q if k < 2 else q[len(q) * (k - 1) // 4:]) if k < 5 else None, 5)
def kick(me, s, fn, wide=1):                         # drawn up, the sole flat into the pane, it goes on that frame
    yield from me.play(Key(P['knee'], 7, -3, 'both')); me.gust = (-2, .6); yield from me.play(Key(P['front'], 2, 9, 'snap', smear='N')); fn(*me.foot(0)); yield from me.keep(6); yield from me.play(Key(P['knee'], 4)); yield from me.play(Key(P['guard'], 5, -5, 'both'))
def upright(f, n=20):
    for i in range(n): f.lean = -.7 * (1 - i / n) ** .7; yield
    f.lean = 0
def rule():
    c = Air(seed=5); me = him(c, 56, 2); f = big(c, 178, 92); f.dir = 'left'; S = []
    def play():
        keys.say('light: the air stands as glass'); yield from me.stand(6); keys.stick(1); keys.tap('light')
        def set_(x, y): p = Pane(x - 2, 80, 60, 56, .3, 3); S.append(Sheet(c, me, p, 5, 82 - y)); c.shake(4); me.bits.spray(*p.at(30, 0), 76, 6, -90, 160, 1.8, 1.4, .4)
        yield from blow(me, 'wind', 5, 'jab', 3, 1, set_, 5); keys.stick(); yield from me.play(Key(P['guard'], 4)); behind = P['crouch'].but(near=(9, -8), far=(8, -10), hands='palm'); yield from me.play(Key(behind, 5, -2, 'both')); keys.say('what is thrown sticks in it')
        yield from fired(c, f, S[0], 38, 24, 9, 3); me.gust = (-1, .3); yield from wait(12); keys.tap('heavy'); keys.say('heavy: it all goes back')
        def go(x, y): S[0].off(1, 4.4); c.shake(7); Foot(c, S[0].p); Pins(c, f, x + 20, y - 10); f.stunned = 30; f.vx = 2.4; f.flash = 2; c.go(upright(f)); c.go(back(c, f, S[0].xy(38, 24)))
        yield from kick(me, S[0], go); yield from me.settle(5); yield from me.stand(4); keys.say('no glass: it hits him'); f.stunned = 0
        def ouch(): me.flash = 3; me.gust = (-2.4, .8); c.shake(5); star(c, me.x + 5, me.y, 11, .7, 180, 'Wso')
        yield from fired(c, f, None, 0, 0, 10, 2, ouch); yield from me.play(Key(P['hurt'], 3, -9)); yield from me.play(Key(P['crouch'], 5, -1)); yield from me.settle(6); yield from me.stand(20)
    return c.film(play(), n=126)
def back(c, f, at, seed=1):                          # a shot that stuck goes home with the glass and bursts on the big one
    st = NS(k=0); on(c, g := lambda a, t: shot(a, c, at[0] + (f.x - 6 - at[0]) * st.k, at[1] + (f.y - 18 - at[1]) * st.k, seed, star=0))
    for i in range(5): st.k = (i + 1) / 5; yield
    c.front.remove(g); boom(c, f.x - 9, f.y - 18, f.y, .34, 'fire', 'smoke', 'nwg', False); f.stunned = max(f.stunned, 26); f.vx += 1
def fight():
    c = Air(seed=5); me = him(c, 60, 3); goal = {}; F = {}; S = []; feet, pins = [], []; behind = P['crouch'].but(near=(9, -8), far=(8, -10), hands='palm')
    def foe(n, x, y, to, speed, make=crab): f = F[n] = make(c, x, y, lambda: goal[n], speed); goal[n] = to; return f
    B = foe('big', 196, 92, (178, 92), .4, big); foe('one', 226, 46, (200, 50), .4); foe('two', -26, GY + 3, (-26, GY + 3), .9)
    def set_(p_, slow=1, **k):
        def fn(x, y): p = p_(x, y); S.append(Sheet(c, me, p, 5, p.y + 2 - y, slow=slow, **k)); c.shake(4); me.bits.spray(*p.at(p.w / 2, 0), p.y + 20, 6, -90, 160, 1.8, 1.4, .3)
        return fn
    def play():
        keys.say('light: the air stands as glass'); yield from me.stand(5); keys.stick(1); keys.tap('light'); yield from blow(me, 'wind', 5, 'jab', 3, 1, set_(lambda x, y: Pane(x - 2, 80, 40, 42, .3, 5)), 5); keys.stick(); yield from me.play(Key(behind, 6, -8, 'both')); keys.say('it holds three blows')
        for i, (u, v) in enumerate(((16, 23), (31, 26))): yield from fired(c, B, S[0], u, v, 7, i + 2); me.gust = (-.8, .3)
        def ouch(): S[0].off(-1, 3.4, 20); me.flash = 3; me.gust = (-2.6, .9); c.shake(7); keys.say('the third breaks it on him')
        yield from fired(c, B, S[0], 24, 20, 7, 4, ouch); yield from me.play(Key(P['hurt'], 3, -6)); yield from me.keep(4); yield from me.play(Key(P['crouch'], 6, 2)); goal['one'] = (143, 86); F['one'].speed = 1.0
        keys.stick(1); keys.press('light', 2); keys.say('light held: a greater one'); two = P['palms'].but(near=(7, -9), far=(8, -11)); yield from me.play(Key(P['hip'], 7, how='both')); keys.stage(1); c.shake(2); me.flare = .3; pull = lambda i: c.drawn_in(lambda: (me.x + 14, me.y - 11), 26, 1, 'yW', 8) if i % 3 == 0 else None; yield from me.keep(8, None, pull); keys.stage(2); c.shake(3); me.flare = .6; yield from me.keep(8, None, pull, 1); keys.let('light')
        yield from blow(me, P['hip'], 1, 'palms', 8, 0, set_(lambda x, y: Pane(x - 2, 80, 60, 56, .3, 3)), 6, 'nf', 2); me.flare = .2; keys.stick(); yield from me.play(Key(behind, 6, 56 - me.x, 'both')); q = F['one']; p = S[1]
        while q.x > 146: yield
        X_ = p.p.x + p.p.w; q.x, q.y, q.lift, q.turn, q.z = X_ + 9, 88, 14, -24, 2000; freeze(q); p.struck(); x, y = X_ + 2, 72; me.bits.spray(x, y, 90, 7, 180, 120, 2, 1.2, .3); c.shake(4); keys.say('claws and shots stick in it'); c.lay(lambda a, k: star_hit(a, c, x, y, k, .8, 4), 5)
        yield from fired(c, B, p, 24, 24, 7, 2); yield from fired(c, B, p, 41, 28, 7, 3); keys.stick(1); keys.tap('light'); keys.say('light: he strikes through it')
        def thru(n):                                 # out of the hole of his fist a splinter stabs through to the one that hangs there
            def fn(x, y):
                X, Y = p.xy(); p.struck(); c.shake(3); T_ = (q.x - 4, q.y - 20 + 5 * n); me.bits.spray(*T_, q.y, 8, 0, 110, 2.4, 1.2, .3); q.shake = True; q.flash = 1
                def g(a, k): e = (1, 1, 1, .7, .4)[k]; w = 3.4 * e; d = math.dist((X, Y), T_); o, s_ = (T_[0] - X) / d, (T_[1] - Y) / d; r = 1 if k > 1 else .7; shard(a, c, [(X - s_ * w, Y + o * w), (X + s_ * w, Y - o * w), (X + (T_[0] - X) * .55 + s_ * w * 1.5, Y + (T_[1] - Y) * .55 - o * w * 1.5), (X + (T_[0] - X) * 1.1 * r, Y + (T_[1] - Y) * 1.1 * r)], a, face=None, deep=1); star_hit(a, c, *T_, k, .8, n + 3)
                c.lay(g, 5)
            return fn
        yield from blow(me, 'wind', 4, 'jab', 5, 1, thru(0), 4); q.shake = False; keys.tap('light'); yield from blow(me, 'guard', 4, 'cross', 2, 0, thru(1), 4, 'n'); q.shake = False; yield from me.play(Key(P['guard'], 4, -7)); c.go(fired(c, B, p, 33, 17, 7, 4)); yield from me.keep(9, behind)
        keys.tap('heavy'); keys.say('heavy: it all goes back')
        def go(x, y):
            p.off(1, 5.2, 26); c.shake(8); feet.append(Foot(c, p.p)); thaw(q); q.z = 0; q.stunned = 9999; q.vx, q.vy, q.vu, q.spin = -.9, -1.6, 3.4, 17; q.way = None; B.held_ = False; B.x = max(B.x, 170); pins.append(Pins(c, B, x + 24, y - 14)); B.stunned = 44; B.vx = -1.2; B.flash = 1; me.flare = .6
            for i, (u, v, e, _) in enumerate(p.hits): c.go(later(3 * i, back(c, B, p.xy(u, v), e)))
        yield from kick(me, p, go); q.turn = 180; me.flare = 0; keys.stick(); F['two'].speed = 1.5; goal['two'] = (me.x - 20, GY + 2); goal['big'] = (166, 82); yield from me.settle(6); z = F['two']
        while z.x < me.x - 36: yield
        keys.stick(-1); keys.tap('light'); keys.say('behind him: glass again'); me.dir = 'left'; yield from me.play(Key(P['wind'], 4, how='both')); me.gust = (-1.6, .3); yield from me.play(Key(P['cross'], 2, 7, 'snap', smear='n')); x, y = me.hand(0); c.lay(lambda a, k: star_hit(a, c, x - 4, y + 2, k, 1, 6), 5); me.bits.spray(x, y, GY, 10, 180, 100, 2.8, 1.2, .4); c.shake(4); S.append(w_ := Sheet(c, me, Pane(x - 22, 88, 24, 36, -.3, 5), 20, 82 - y, 4, rays_=(-160, -95, 20, 110, 170))); z.x = min(z.x, x - 22); z.lift = 5; z.turn = 14; z.flash = 2; freeze(z); yield from me.keep(9); w_.off(-1, 3.2, 20); thaw(z); z.lift = z.turn = 0; Cloven(c, z); yield from me.play(Key(P['guard'], 5)); me.dir = 'right'; keys.stick(); goal['big'] = (165, 82); B.speed = .8; pins[0].end = 1; yield from me.play(Key(P['guard'], 5, 50 - me.x, 'both')); yield from me.settle(4)
        while abs(B.x - 165) > 5: yield
        feet[0].take(150, 66)
        keys.press('heavy', 3); keys.say('heavy held: a pane a stage'); up = P['raise_'].but(near=(5, -12), far=(9, -13), hands='palm'); yield from me.play(Key(P['crouch'].but(near=(6, -3), far=(8, -4), hands='palm'), 8, how='both')); three = []
        hx, hy = me.x + 13, GY + 3; run = [jag(hx, hy, 134, 88, .3, 4, 9), jag(134, 88, 166, 70, .3, 5, 8), jag(166, 70, 197, 88, .3, 6, 8) + jag(197, 88, 136, 90, .2, 7, 9)[1:]]; T0 = []
        def ground(a, t):                            # the crack in the turf: it runs from his hand and raises each pane where it comes by
            for i, t1 in enumerate(T0): q = part(run[i], (t - t1 + 1) / 5); trace(a, [(u, v + 1) for u, v in q], 'n', 2, c.lit); trace(a, q, 'k', 1, c.lit)
        on(c, ground, True)
        for n, (p_, u, v, bk) in enumerate(((leaning(.16, 134, 86, 30, 46, -.6, 3, [(0, 30), (6, 41), (12, 36), (21, 50), (30, 39)]), 16, 24, True), (leaning(-.14, 166, 68, 32, 50, .6, 5, [(0, 44), (9, 54), (15, 41), (24, 47), (32, 28)]), 15, 26, True), (Pane(136, 91, 60, 17, -.03, 7, [(0, 9), (8, 17), (17, 11), (29, 20), (40, 10), (51, 16), (60, 8)]), 33, 8, False))):
            keys.stage(n + 1); T0.append(c.t); c.shake(3 + n); me.flare = .3 * (n + 1); me.gust = (-.9 - .5 * n, .5); yield from me.play(Key(up.but(sink=2 - n), 3, how='snap')); B.way = None; three.append(Sheet(c, me, p_, u, v, 5 + n, (0,) * 5, bk, rays_=((-100, 20, 140), (-80, 50, 170), (-70, 25, 155))[n], bare=True, rise=n + 1)); me.bits.spray(*p_.at(p_.w / 2, 0), 90, 7, -90, 160, 2, 1.6, .3); yield from me.keep(9)
        keys.say('it shoots: the glass holds'); yield from fired(c, B, three[0], 20, 24, 5, 3); yield from me.keep(3); freeze(B); SN = NS(a=None); on(c, lambda a, t: setattr(SN, 'a', a.copy()) if SN.a is None else None)
        keys.let('heavy'); keys.say('his fist shuts: they close in'); yield from me.play(Key(P['crouch'].but(near=(7, -7), far=(5, -6)), 2, how='snap')); me.flare = 1; me.gust = (1.8, .9); c.shake(9)
        for w in three: w.off(0, -2.6, 24, 165, 64, .4)
        yield from me.keep(5); thaw(B); B.hidden = True; c.shake(7); star(c, 165, 84, 20, 1.3); me.bits.spray(165, 62, 84, 22, -90, 300, 3.6, 1.8, .6); left(c, B, SN.a); yield from me.keep(9); keys.say('only pieces of it are left'); me.flare = .3; yield from me.play(Key(P['guard'], 6, how='both')); me.flare = 0; yield from me.settle(8); yield from me.stand(80)
    return c.film(play(), n=N_)
def left(c, B, snap):                                # what is left: plates that lie round the place, in each a part of its picture
    Q = ((((-10, -5), (4, -9), (13, -2), (3, 6), (-8, 4)), 142, 82, -13, -22), (((-7, -7), (8, -5), (10, 4), (-3, 8)), 170, 72, 0, -14), (((-8, -4), (3, -8), (9, 0), (0, 6)), 192, 92, 2, -5), (((-6, -4), (5, -5), (3, 5)), 160, 98, 3, -20)); t0 = c.t
    def g(a, t):
        k = min(1, (t - t0 + 1) / 9)
        for i, (q, x, y, u, v) in enumerate(Q): X, Y = 165 + (x - 165) * k, 66 + (y - 66) * k - 22 * math.sin(k * math.pi) * (1 - i * .15); plate(a, c, snap, [(B.x + u + e, B.y + v + f) for e, f in q], X - B.x - u - centre(q)[0], Y - B.y - v - centre(q)[1], (1 - k) * (5, -6, 7, -4)[i], 1, 1 if k == 1 else max(.3, abs(math.cos(k * 8))), fly=1)
    on(c, g, True)
class Cloven:                                        # the crab at his back: cut slantwise, a beat as one, then its halves slip apart, tip outward and lie 5 px from each other, the cut faces lit
    def __init__(s, c, f, ang=128, lie=58):
        s.c, s.t0, s.x, s.y, s.lie = c, c.t, f.x, f.y, lie; o, i = math.cos(math.radians(ang)), math.sin(math.radians(ang)); s.p = [{}, {}]; f.hidden = True
        for (x, y), v in f.cell().px.items():
            z = x * i - (y + 8) * o; e = abs(z); s.p[z > 0][x, y] = v if e >= 1.7 else 'W' if e < .9 else 'n'
        on(c, s.draw)
    def draw(s, a, t):
        k = t - s.t0; e = ease((k - 1) / 7)
        if k > s.lie + 12: s.c.front.remove(s.draw); return
        if k == 7: s.c.me.bits.spray(s.x, s.y - 4, s.y, 6, -90, 150, 1.6, 1.1, .6)
        for n, w in ((0, -1), (1, 1)): q = s.p[n] if k <= s.lie else {p: v for p, v in s.p[n].items() if hash_(*p, 7) > (k - s.lie) / 12}; len(q) > 3 and blit(a, s.c, q, s.x - 1 + w * (1 + 2.6 * e), s.y + (3 if n == 0 else -1) * e - math.sin(e * math.pi) * 3, w * 9 * e)
def later(n, g): yield from wait(n); yield from g
N_ = 380
SCENES = dict(c_rule=rule, c_fight=fight)
