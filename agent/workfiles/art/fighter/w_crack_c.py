# w_crack_c.py: c) Behind Glass in motion. he strikes and the air stands as a pane; what they throw sticks in it; a kick sends it off with all of
# that. it holds three blows, then it breaks on him. held heavy: three panes corner to corner round one of them, and they break inward
from w_crack_play import *
from w_crack_shapes import slot
RAYS_ = (-118, -52, -8, 38, 96, 158)
class Sheet:
    """a pane from its birth to its end: struck at (u, v), its edge and foot stand first, the last great pieces come in; hits: what sticks, (u, v, seed, frame)"""
    def __init__(s, c, me, p, u=22, v=27, seed=5, face=(0, 1, 0, 2, 0, 0), back=False, slow=1, late=(1, 2), rays_=RAYS_): s.rays = rays_; s.c, s.me, s.p, s.u, s.v, s.t0, s.slow, s.late, s.hits, s.jump, s.back = c, me, p, u, v, c.t, slow, late, [], -99, back; s.G = Broken(panes(p, u, v, rays_), seed, reach=16); s.G.face = list(face); on(c, s.draw, back)
    def xy(s, u=None, v=None): return s.p.at(s.u if u is None else u, s.v if v is None else v)
    def struck(s): s.jump = s.c.t
    def draw(s, a, t):
        c, p = s.c, s.p; k = (t - s.t0) / s.slow; snap = a.copy(); n = len(s.G.q); x, y = s.xy(); slot(a, c, p, 0, p.w * min(1, (k + 1) / 3)); j = t - s.jump; sh = 1 + (.5 * math.cos(j * 2.2) * math.exp(-j / 4) if j < 14 else 0)
        if k < 2: rays(a, c, x, y, [(g, 34 * (k + 1) / 2) for g in s.rays]); hole(a, c, x, y, 8, t, 3, 6); return
        near_ = [i for i in range(n) if i not in s.late] if k < 7 else range(n); stood(a, c, p, s.G, s.u, s.v, t, 7 if j > 2 else 10, sh, near_)
        if k < 7 and n > 3:
            z = 1 - ease((k - 2) / 5)
            for i, dx, dy, w in ((s.late[0], 24, -14, .4), (s.late[1], 30, 8, -.4)): shard(a, c, s.G.q[i], snap, dx * z, dy * z, w * z, .8 + .2 * (1 - z), face=FACES[s.G.face[i]], deep=2, band=None)
            hole(a, c, x, y, 7, t, 3, 6)
        for u, v, e, t1 in s.hits: q = t - t1; X, Y = s.xy(u, v); shot(a, c, X + (2, -1, 1, 0)[min(3, q)], Y, e, star=min(1, (q + 1) / 2)); star_hit(a, c, X, Y, q, .6, e)
        if 7 <= k < 9: M = p.mask(); e = M & (np.abs(XX + YY - (p.x + p.y) + 20 - (k - 7) * 40) < 9); a[e] = GLINT[a[e]]
    def off(s, way=1, power=4.2, dark=10, n=24, x=None, y=None, up=1.2):          # it goes: all its pieces at once
        (s.c.back if s.back else s.c.front).remove(s.draw); M = s.p.mask(); box = s.p.poly([(0, 0), (0, s.p.h * 1.02), (s.p.w, s.p.h * 1.02), (s.p.w, 0)]); r = random.Random(3); P_ = []
        for q in s.G.q:                              # each great piece breaks once more on its way
            X, Y = centre(q); cut_ = r.uniform(.35, .65); i = r.randrange(len(q)); q = q[i:] + q[:i]; m = max(2, len(q) // 2); e = (q[0][0] + (q[m][0] - q[0][0]) * cut_, q[0][1] + (q[m][1] - q[0][1]) * cut_); P_ += [q[:m + 1], q[m:] + [q[0], e]]
        X, Y = s.xy(); return Burst(s.c, P_, X - 10 * way if x is None else x, Y if y is None else y, way, power, n, dark, up=up)
def fired(c, f, s, u, v, n=11, seed=1, hit=None):    # the big one shoots: fire out of its mouth, a ball that flies n frames and sticks in the pane at (u, v), or hits
    f.held_ = True; f.lean = .3; yield from wait(3); f.lean = -.5; x0, y0 = f.x - 15, f.y - 21; star(c, x0 - 4, f.y, 19, .6, 180, 'Wso', 4); c.cloud_(x0 - 6, f.y, 21, 4, 2.6, 'WWyy', 180, 1.8, 10); at = NS(k=0)
    def g(a, t):
        X, Y = s.xy(u, v) if s else (c.me.x + 6, c.me.y - 11); k = (at.k + 1) / n; x, y = x0 + (X - x0) * k, y0 + (Y - y0) * k - math.sin(k * math.pi) * 7; shot(a, c, x, y, seed, star=0)
        for i in range(1, 4): q = max(0, k - i * .07); trace(a, [(x0 + (X - x0) * q + 6, y0 + (Y - y0) * q - math.sin(q * math.pi) * 7)] * 2, 'or'[i % 2], 2 if i < 2 else 1, c.lit)
    on(c, g)
    for i in range(n): at.k = i; f.lean = -.5 * (1 - i / n); yield
    c.front.remove(g); f.held_ = False; f.lean = 0
    if s: s.hits.append((u, v, seed, c.t)); s.struck(); x, y = s.xy(u, v); c.me.bits.spray(x, y, y + v, 5, 180, 110, 1.6, 1, .3); c.shake(3)
    if hit: hit()
class Pins:                                          # great splinters that fly into the big one and stay in it
    Q = (((-25, -32), (-19, -36), (-16, -32), (0, -22)), ((-32, -16), (-27, -22), (-25, -18), (-1, -13)), ((-19, -6), (-16, -11), (-12, -8), (2, -5)))
    def __init__(s, c, f, x, y, n=4): s.c, s.f, s.x, s.y, s.t0, s.n = c, f, x, y, c.t, n; on(c, s.draw)
    def draw(s, a, t):
        k = min(1, (t - s.t0 + 1) / s.n)
        if s.f.hidden: return
        if getattr(s, 'end', 0):
            s.c.front.remove(s.draw); [s.c.me.bits.spray(s.f.x - 16, s.f.y - 28 + i * 9, s.f.y, 4, 180, 120, 1.3, 1, .7, .8) for i in range(3)]; return
        for i, q in enumerate(s.Q): p = moved(q, s.f.x, s.f.y); X, Y = centre(p); shard(a, s.c, p, a, (s.x + i * 4 - X) * (1 - k), (s.y + i * 9 - Y) * (1 - k), 0, face=None, deep=1); s.c.me.bits.spray(s.f.x - 8, s.f.y - 24 + i * 8, s.f.y, 4, 180, 100, 1.8, 1, .2) if t - s.t0 == s.n else None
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
        c, p, w = s.c, s.p, s.p.w / 50; snap = a.copy(); slot(a, c, p); at = lambda *q: [p.at(u * w, v) for u, v in q]
        for q, f, o, z in ((at((0, 0), (0, 33), (4, 26), (9, 24), (15, 8), (16, 0)), SKY, (6, 9), -8), (at((16, 0), (15, 8), (20, 5), (26, 0)), CLEAR, (4, 0), None), (at((33, 0), (35, 7), (41, 11), (44, 22), (50, 19), (50, 0)), SHADE, (-9, 7), 2)): shard(a, c, q, a, face=CLEAR, deep=2, band=z, see=far(snap, o, f))
        if t - s.t0 >= 13 and s.gone is None: s.lay(a, 1)
        if s.gone is not None and t - s.gone < 9: z = ((t - s.gone + 1) / 9) ** 2; [shard(a, c, q, a, (s.to[0] - centre(q)[0]) * z, (s.to[1] - centre(q)[1]) * z - 10 * math.sin(z * math.pi), z * (3, -4, 4, -3)[i], 1 - .4 * z, deep=1, band=None, face=f) for i, (q, f, o) in enumerate(s.LIE)]
def streak(c, x0, y0, x1, y1):                       # the crack that runs from his fist to where the pane is struck
    q = jag(x0, y0, x1, y1, .16, 3, 8); c.lay(lambda a, k: seam(a, c, q if k < 2 else q[len(q) * (k - 1) // 4:]) if k < 5 else None, 5)
def kick(me, s, fn, wide=1):                         # drawn up, the sole flat into the pane, it goes on that frame
    yield from me.play(Key(P['knee'], 7, -3, 'both')); me.gust = (-2, .6); yield from me.play(Key(P['front'], 2, 9, 'snap', smear='N')); fn(*me.foot(0)); yield from me.keep(6); yield from me.play(Key(P['knee'], 4)); yield from me.play(Key(P['guard'], 5, -5, 'both'))
def rule():
    c = Air(seed=5); me = him(c, 56, 2); f = big(c, 178, 92); f.dir = 'left'; S = []
    def play():
        keys.say('light: the air stands as glass'); yield from me.stand(6); keys.stick(1); keys.tap('light')
        def set_(x, y): p = Pane(76, 56, 60, 54, .6, 3); S.append(Sheet(c, me, p)); streak(c, x, y, *S[0].xy()); c.shake(4); me.bits.spray(*p.at(30, 0), 76, 6, -90, 160, 1.8, 1.4, .4)
        yield from blow(me, 'wind', 5, 'jab', 3, 1, set_, 5); keys.stick(); yield from me.play(Key(P['guard'], 4)); behind = P['crouch'].but(near=(9, -8), far=(8, -10), hands='palm'); yield from me.play(Key(behind, 5, -2, 'both')); keys.say('what is thrown sticks in it')
        yield from fired(c, f, S[0], 41, 42, 9, 3); me.gust = (-1, .3); yield from wait(12); keys.tap('heavy'); keys.say('heavy: it all goes back')
        def go(x, y): S[0].off(1, 4.4); c.shake(7); Foot(c, S[0].p); Pins(c, f, x + 20, y - 10); f.stunned = 30; f.vx = 2; f.flash = 1; c.go(back(c, f, S[0].xy(41, 42)))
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
    B = foe('big', 196, 92, (178, 92), .4, big); foe('one', 236, 84, (198, 70), .5); foe('two', -14, GY + 3, (-14, GY + 3), .9)
    def set_(p, slow=1, **k):
        def fn(x, y): S.append(Sheet(c, me, p, slow=slow, **k)); streak(c, x, y, *S[-1].xy()); c.shake(4); me.bits.spray(*p.at(p.w / 2, 0), p.y + 20, 6, -90, 160, 1.8, 1.4, .3)
        return fn
    def play():
        keys.say('light: the air stands as glass'); yield from me.stand(5); keys.stick(1); keys.tap('light'); yield from blow(me, 'wind', 5, 'jab', 3, 1, set_(Pane(82, 62, 40, 40, .6, 5), u=15, v=20), 5); keys.stick(); yield from me.play(Key(behind, 6, -3, 'both')); keys.say('it holds three blows')
        for i, (u, v) in enumerate(((8, 32), (30, 30))): yield from fired(c, B, S[0], u, v, 7, i + 2); me.gust = (-.8, .3)
        def ouch(): S[0].off(-1, 2.6, 8, 20); me.flash = 3; me.gust = (-2.6, .9); c.shake(7); keys.say('the third breaks it on him')
        yield from fired(c, B, S[0], 24, 8, 7, 4, ouch); yield from me.play(Key(P['hurt'], 3, -11)); yield from me.keep(4); yield from me.play(Key(P['crouch'], 6, 2)); goal['one'] = (143, 86); F['one'].speed = 1.0
        keys.stick(1); keys.press('light', 2); keys.say('light held: a greater one'); two = P['palms'].but(near=(7, -9), far=(8, -11)); yield from me.play(Key(P['hip'], 7, how='both')); keys.stage(1); c.shake(2); me.flare = .3; pull = lambda i: c.drawn_in(lambda: (me.x + 14, me.y - 11), 26, 1, 'yW', 8) if i % 3 == 0 else None; yield from me.keep(8, None, pull); keys.stage(2); c.shake(3); me.flare = .6; yield from me.keep(8, None, pull, 1); keys.let('light')
        yield from blow(me, P['hip'], 1, 'palms', 8, 0, set_(Pane(76, 56, 60, 54, .6, 3)), 6, 'nf', 2); me.flare = .2; keys.stick(); yield from me.play(Key(behind, 6, 56 - me.x, 'both')); q = F['one']; p = S[1]
        while q.x > 146: yield
        q.x, q.y, q.lift, q.turn, q.z = 143, 86, 12, -24, 2000; freeze(q); p.struck(); x, y = 136, 72; me.bits.spray(x, y, 90, 7, 180, 120, 2, 1.2, .3); c.shake(4); keys.say('claws and shots stick in it'); c.lay(lambda a, k: star_hit(a, c, x, y, k, .8, 4), 5)
        yield from fired(c, B, p, 10, 45, 7, 2); yield from fired(c, B, p, 41, 42, 7, 3); keys.stick(1); keys.tap('light'); keys.say('light: he strikes through it')
        def thru(n):                                 # out of the hole of his fist a splinter stabs through to the one that hangs there
            def fn(x, y):
                X, Y = p.xy(); p.struck(); c.shake(3); T_ = (q.x - 4, q.y - 20 + 5 * n); me.bits.spray(*T_, q.y, 8, 0, 110, 2.4, 1.2, .3); q.shake = True; q.flash = 1
                def g(a, k): e = (1, 1, 1, .7, .4)[k]; w = 3.4 * e; d = math.dist((X, Y), T_); o, s_ = (T_[0] - X) / d, (T_[1] - Y) / d; r = 1 if k > 1 else .7; shard(a, c, [(X - s_ * w, Y + o * w), (X + s_ * w, Y - o * w), (X + (T_[0] - X) * .55 + s_ * w * 1.5, Y + (T_[1] - Y) * .55 - o * w * 1.5), (X + (T_[0] - X) * 1.1 * r, Y + (T_[1] - Y) * 1.1 * r)], a, face=None, deep=1); star_hit(a, c, *T_, k, .8, n + 3)
                c.lay(g, 5); streak(c, x, y, X, Y)
            return fn
        yield from blow(me, 'wind', 4, 'jab', 5, 1, thru(0), 4); q.shake = False; keys.tap('light'); yield from blow(me, 'guard', 4, 'cross', 2, 0, thru(1), 4, 'n'); q.shake = False; yield from me.play(Key(P['guard'], 4, -7)); c.go(fired(c, B, p, 34, 9, 7, 4)); yield from me.keep(9, behind)
        keys.tap('heavy'); keys.say('heavy: it all goes back')
        def go(x, y):
            p.off(1, 5); c.shake(8); feet.append(Foot(c, p.p)); thaw(q); q.z = 0; q.stunned = 9999; q.vx, q.vy, q.vu, q.spin = -.9, -1.6, 3.4, 17; q.way = None; B.held_ = False; B.x = max(B.x, 170); pins.append(Pins(c, B, x + 24, y - 14)); B.stunned = 44; B.vx = -1.2; B.flash = 1; me.flare = .6
            for i, (u, v, e, _) in enumerate(p.hits): c.go(later(3 * i, back(c, B, p.xy(u, v), e)))
        yield from kick(me, p, go); q.turn = 180; me.flare = 0; keys.stick(); F['two'].speed = 1.5; goal['two'] = (me.x - 20, GY + 2); goal['big'] = (166, 82); yield from me.settle(6); z = F['two']
        while z.x < me.x - 36: yield
        keys.stick(-1); keys.tap('light'); keys.say('one more, behind him'); me.dir = 'left'; yield from me.play(Key(P['wind'], 4, how='both')); me.gust = (-1.6, .3); yield from me.play(Key(P['cross'], 2, 7, 'snap', smear='n')); x, y = me.hand(0); c.lay(lambda a, k: star_hit(a, c, x - 4, y + 2, k, 1, 6), 5); me.bits.spray(x, y, GY, 10, 180, 100, 2.8, 1.2, .4); c.shake(4); Fall(c, z, [(-30, 0, -8)], 4, 2, 1.3, 999, -1); yield from me.keep(5); yield from me.play(Key(P['guard'], 5)); me.dir = 'right'; keys.stick(); goal['big'] = (165, 82); B.speed = .8; pins[0].end = 1; yield from me.play(Key(P['guard'], 5, 50 - me.x, 'both')); yield from me.settle(4)
        while abs(B.x - 165) > 5: yield
        keys.press('heavy', 3); keys.say('heavy held: a pane a stage'); feet[0].take(150, 66); up = P['raise_'].but(near=(5, -12), far=(9, -13), hands='palm'); yield from me.play(Key(P['crouch'].but(near=(6, -3), far=(8, -4), hands='palm'), 8, how='both')); three = []
        for n, (p_, u, v, bk) in enumerate(((Pane(134, 84, 30, 50, -.66, 3), 16, 26, True), (Pane(164, 64, 32, 50, .62, 5), 15, 28, True), (Pane(134, 88, 62, 46, .02, 7, [(0, 38), (9, 45), (16, 40), (30, 47), (41, 37), (52, 44), (62, 34)]), 33, 22, False))):
            keys.stage(n + 1); c.shake(3 + n); me.flare = .3 * (n + 1); me.gust = (-.9 - .5 * n, .5); three.append(Sheet(c, me, p_, u, v, 5 + n, ((1, 1, 0), (2, 0, 2), (0, 0, 0))[n], bk, rays_=((-100, 20, 140), (-80, 50, 170), (-70, 25, 155))[n])); me.bits.spray(*p_.at(p_.w / 2, 0), 90, 7, -90, 160, 2, 1.6, .3); yield from me.play(Key(up.but(sink=2 - n), 3, how='snap')); B.way = None; yield from me.keep(9)
        freeze(B); keys.say('it only sees itself'); yield from me.keep(11); keys.let('heavy'); keys.say('his fist shuts: they close in'); yield from me.play(Key(P['crouch'].but(near=(7, -7), far=(5, -6)), 2, how='snap')); me.flare = 1; me.gust = (1.8, .9); c.shake(9)
        for w in three: w.off(0, -2.6, 0, 26, 165, 62, .4)
        ring_(c, me); yield from me.keep(5); thaw(B); B.stunned = 9; Fall(c, B, [(-28, 0, -20), (24, 0, -10)], 6, 5, 1.5); c.shake(7); me.bits.spray(165, 62, 84, 22, -90, 300, 3.6, 1.8, .6); yield from me.keep(9); keys.say('three stumps round nothing'); me.flare = .3; yield from me.play(Key(P['guard'], 6, how='both')); me.flare = 0; yield from me.settle(8); yield from me.stand(80)
    return c.film(play(), n=N_)
def later(n, g): yield from wait(n); yield from g
def ring_(c, me):                                    # the feet of the three panes stay in the turf round the place
    P_ = [(Pane(134, 84, 30, 50, -.66, 3), ((0, 0), (0, 15), (5, 9), (9, 13), (13, 0))), (Pane(164, 64, 32, 50, .62, 5), ((14, 0), (17, 10), (23, 6), (30, 19), (32, 0))), (Pane(134, 88, 62, 46, .02, 7), ((6, 0), (9, 7), (15, 4), (20, 11), (24, 0))), (Pane(134, 88, 62, 46, .02, 7), ((44, 0), (49, 13), (54, 5), (62, 9), (62, 0)))]
    def g(which):
        def d(a, t):
            snap = a.copy()
            for i in which: p, q = P_[i]; slot(a, c, p); shard(a, c, [p.at(*e) for e in q], a, face=CLEAR, deep=2, band=None, see=far(snap, ((7, 5), (-8, 6), (6, -7), (-9, 5))[i], (SKY, SHADE, CLEAR, SKY)[i]))
        return d
    on(c, g((0, 1)), True); on(c, g((2, 3)), True)
N_ = 380
SCENES = dict(c_rule=rule, c_fight=fight)
