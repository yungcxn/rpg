# w_sleeves_c.py: In Here, Out There, moving. Mouth: a sleeve that opens, takes, closes with a bulge that runs up to him, or gives. c_rule: in at one,
# out of the other, empty it gives only stars. c_fight: two swallowed, he is slow and bitten, one thrown, the big one's own horn, all out, wrapped
from w_sleeves_move import *
DARK = {NUM[a]: NUM[b] for a, b in dict(p='n', n='k', i='b', y='r', b='w', W='r').items()}
def bell_(a, lit, lv, *q, **k):                      # the open sleeve in the cloth of his level
    if lv == 3: return bell(a, lit, *q, **k)
    o = a.copy(); i, m = bell(o, lit, *q, **k); d = (o != a) | m; u = o.copy()
    for x, y in DARK.items(): u[o == x] = y
    a[d] = np.where(i, o, u)[d]; return i, m
class Mouth:
    def __init__(s, c, me, rib, seed, away=False): s.c, s.me, s.r, s.seed, s.away, s.on, s.food, s.after, s.bow = c, me, rib, seed, away, False, [], [], (0, 4); s.v = s.a = s.b = np.zeros(5); s.k = s.T = 1; c.front.append(s.draw)
    def open(s, x, y, rx, ry, ang, n=6, bow=(0, 4)):  # out of the hem as it stands
        X, Y = s.r.screen(); s.a = np.array([X, Y, 3, 5, ang], float); s.b = np.array([x, y, rx, ry, ang], float); s.k, s.T, s.on, s.bow = 0, n, True, bow; s.r.off = True
    def move(s, n, **k): s.a = s.v.copy(); s.b = s.v.copy(); s.k, s.T = 0, n; [s.b.__setitem__('x y rx ry ang'.split().index(q), v) for q, v in k.items()]
    def shut(s, n=5): s.move(n, rx=4, ry=4); s.end = True
    end = False
    def draw(s, a, t):
        if not s.on: return
        s.k += 1; q = 1 - (1 - min(1, s.k / s.T)) ** 2; s.v = s.a + (s.b - s.a) * q; x, y, rx, ry, ang = s.v; [g(a) for g in s.after]
        i, m = bell_(a, s.c.lit, s.me.level, s.me.hand(s.r.n), (x, y + .8 * S(t * .2)), rx, ry, ang, t, s.seed, s.away, bow=s.bow); [g(a, i, m) for g in list(s.food)]
        if s.end and s.k >= s.T:
            s.on = s.end = False; h = s.me.hand(s.r.n); r = s.r; r.off = False; r.p = even([(h[0], 0, GY - h[1]), ((h[0] + x) / 2, 0, GY - (h[1] + y) / 2 - 3), (x, 0, max(.5, GY - y))]); r.k = r.T; home(r, 18, .4)
    def draws_in(s, f, n=26, r=58): s.c.lay(lambda a, k: suck(a, s.c.lit, (s.v[0], s.v[1] + 3), 12, max(12, r - k % 9 * 5), f, 5 + k // 9) if s.on else None, n)
    def eat(s, foe, n=10):                            # it holds on, slides, is lifted, goes in head first
        x0, y0, f = foe.x, foe.y, 1 if foe.x > s.me.x else -1; foe.hidden = True; K = CRAB('walk')[1].flip() if f < 0 else CRAB('walk')[1]; K = K.flip(); st = [0]; s.c.lay(lambda a, k: [trace(a, [(x0 + (i * 5 - 6) * f, y0 + 1 + i * 2), (x0 + (i * 6 - 3) * f, y0 - 1 + i * 2), (x0 + (i * 6 + (5, 9, 4)[i]) * f, y0 + i * 2)], 'wn'[i % 2], 1) for i in range(3)], 90, back=True)
        def g(a, i, m):
            st[0] += 1; q = min(1, st[0] / n); e = q ** 1.8; ax, ay = s.v[0], s.v[1]
            if st[0] > n + 5: s.food.remove(g); return
            u = min(1, max(0, (st[0] - n) / 5)); x = lerp(x0, ax + 6 * f, e) - 5 * f * u; y = lerp(y0, ay + 13, e) + 2 * S(st[0] * 1.9) * (1 - u) - 9 * u; q_ = rot(K, round(28 * f * e + 50 * u)); lay_cell(a, s.c.lit, q_, round(x), round(y), ghost(q_) if u > .5 else None, keep=i if u > 0 else None)
        s.food.append(g)
kick = kick_
def swell(c, r, q1=.3, n=16, size=6.5, seat=None):   # what went in runs up the cloth to him and stays there, round and heavy, kicking
    slot = [1.0, size]; r.kept.append(slot); c.lay(lambda a, k: slot.__setitem__(0, lerp(.95, q1, ease(min(1, (k + 1) / n)))), n); return slot
def pass_on(c, slot, a_, b_, n=9, size=None):          # up his arm, over his shoulders behind his neck, down into the other sleeve
    me = c.me; a_.kept.remove(slot); new = [.0, 0]; b_.kept.append(new)
    def over(a, k):
        q = (k + 1) / 8; (x0, y0), (x1, y1) = me.hand(a_.n), me.hand(b_.n); x, y = lerp(x0, x1, q), lerp(y0, y1, q) - 9 * S(q * math.pi); lump(a, c.lit, x, y, 6.5 + 1.5 * kick(k, .1), me.level, k)
    c.lay(over, 8, back=True)
    def on(a, k): new[1] = (size or slot[1]) * min(1, max(0, k - 5) / 3); new[0] = lerp(.05, .68, ease(clip((k - 6) / n)))
    c.lay(on, n + 8); return new
def wander(c, slot, a_, b_):                          # seen: out of one sleeve onto his shoulder, there it kicks, behind his neck, on the other shoulder it kicks again, down into the other sleeve. 20 frames
    me = c.me; a_.kept.remove(slot); new = [.0, 0]; b_.kept.append(new); f = 1 if me.hand(a_.n)[0] > me.hand(b_.n)[0] else -1; way = ((8, 9), (12, 13), (13, 15), (13, 15), (13, 15), (13, 15), (11, 18), (5, 20), (-4, 20), (-10, 18), (-13, 15), (-13, 15), (-13, 15), (-13, 15), (-13, 14), (-12, 12), (-10, 9))
    def over(a, k):
        h0, h1 = me.hand(a_.n), me.hand(b_.n); u = GY - me.y; pts = [(h0[0], -3, GY - h0[1]), (me.x + f * 12, -4, 12), (me.x + f * 8, -5, 17), (me.x, -5, 18), (me.x - f * 8, -5, 17), (me.x - f * 12, -4, 12), (h1[0], -3, GY - h1[1])]; g = min(1, (k + 1) / 3, (19 - k) / 3)
        cloth(a, c.lit, pts, 2.4 * g, 86, 2, k, seed=3, fold=(8, 40), wave=.2, tip='none', look=LOOK[2])
        if k < len(way): x, y = way[k]; hit_ = {3: 3.4, 4: 2, 11: 3.4, 12: 2}.get(k, 0); lump(a, c.lit, me.x + f * x, GY - y, (4.5, 6)[k] if k < 2 else 7 if k < 15 else 5.5, 2, k, (hit_ * f * (1 if k < 8 else -1), -hit_ * .5))
        if k in (3, 11): me.gust = (f * (1 if k == 3 else -1) * .9, .5); c.shake(2); grass_cut(c, me.x + f * x, GY - y - 5, 2)
    c.lay(over, 19, back=True)
    def on(a, k): new[1] = 6.5 * min(1, max(0, k - 15) / 3); new[0] = lerp(.05, .62, ease(clip((k - 16) / 8)))
    c.lay(on, 26); return new
def give(c, M, foe, f=1, v=5.2, up=1.2, jet_=True):   # out: whole, in its own colours with frost on it, two torn streaks of night after it
    x, y = M.v[0] + 10 * f, M.v[1]; foe.hidden = False; foe.grip = None; foe.x, foe.y, foe.lift = x, GY + .5, max(2, GY - y - 6); foe.vx, foe.vu, foe.vy, foe.stunned, foe.spin, foe.turn, foe.sq = v * f, up, 0, 80, 5 * f, 0, 1; foe.z = 1600; foe.dir = 'left' if f > 0 else 'right'; foe.way = None; foe.flash = 0; foe.tint = {'r': 'y', 'w': 'b'}
    if jet_: jet(c, M, f, foe)
    c.shake(3); c.stop = 1
def jet(c, M, f=1, foe=None, n=17):                  # two thin torn streaks behind it, sand in them; between it and them a hand's breadth of grass
    way = []; sd = c.t
    def g(a, k):
        if foe is not None and not foe.hidden and len(way) == k: way.append((foe.x - 11 * f, foe.y - foe.lift - 6))
        if len(way) < 3: return
        q = way[max(0, k - 7):] if k < len(way) + 9 else []
        for j, (o, w) in enumerate(((-4, 1.9), (3.5, 1.3))):
            if len(q) < 3: break
            X, Y = [p[0] - 3 * j * f for p in q], [p[1] for p in q]; lo, hi = min(X), max(X); m = (XX >= lo) & (XX <= hi); order = np.argsort(X); yc = np.interp(XX, np.array(X)[order], np.array(Y)[order]) + o + 1.2 * np.sin(XX / 5 + j * 2); u = (XX - lo) / max(1, hi - lo); u = np.clip(u if f > 0 else 1 - u, 0, 1); h = w * u ** .7 * (1 - max(0, k - 9) / 9) * (.5 + noise(XX / 4, YY * 0 + j, sd)); m &= (np.abs(YY - yc) < h) & (noise(XX / 3.5, YY * 0 + 3 * j, sd + 1) > .22)
            a[m] = NUM['n']; a[m & (YY < yc)] = NUM['p']; hh = hash_(XX.astype(np.int64), YY.astype(np.int64), sd); a[m & (hh < .14)] = NUM['s']; c.lit |= m
        if k < 12 and k % 3 == 0 and q: x, y = q[-1]; spray(c, x, y, 2, k, 1.4, math.pi if f > 0 else 0, 1.4)
    c.lay(g, n)
TAKE = lambda f: P['wide'].but(view='right', near=(3, -8), far=(11, -14), lean=.1, sink=0, feet=((-5, 0), (5, 0)))
def aside(me, f, rs, n=8): [q.to(trail(me, f, i), n, .4, w=2.8) for i, q in enumerate(rs)]
def take(c, me, M, foe, f, rest_=()):                # the light: a sleeve over the foe
    turn_to(me, f); aside(me, f, rest_); M.r.to(lambda t: [None] + [(me.x + f * a, 0, u) for a, u in ((18, 13), (30, 18), (42, 24), (52, 30))], 7, .5, 6); me.gust = (.8, .2); yield from me.play(Key(TAKE(f), 7, 0, 'both'))
    M.open(me.x + f * clip(abs(foe.x - me.x) - 3, 46, 68), GY - 24, 24, 14, -10 * f, 6, (0, 2)); M.draws_in(f, 24); me.gust = (1.2, .3); foe.way = None; foe.vx = .4 * f; yield from me.play(Key(TAKE(f), 5)); foe.dir = 'left' if f > 0 else 'right'; M.eat(foe); yield from me.play(Key(TAKE(f), 15)); M.shut(5); c.marks.append((M.v[0], 2, 40, 300 if f > 0 else 130, 70 if f > 0 else 230, 2)); yield from me.play(Key(TAKE(f), 6)); M.r.p[1:, 1] = 2; return swell(c, M.r)
def spit(c, me, M, f, rest_=(), y=-14, wind=8):      # the heavy: the other sleeve points, swells, gives
    turn_to(me, f); aside(me, f, rest_); M.r.to(behind(me, f), wind, .3); yield from me.play(Key(P['wind'], wind, -3, 'both')); M.r.to(out_(me, f, me.x + 36 * f, 14), 3, .4, 6); p = P['wide'].but(view='right', near=(-6, -9), far=(12, -9), lean=.25, sink=1, feet=((-6, 0), (6, 0))); yield from me.play(Key(p, 3, 5, 'snap')); M.r.kept.clear(); M.open(me.x + 40 * f, GY + y, 9, 14, -8 * f, 3, (0, 2)); yield from me.play(Key(p, 3))
def c_rule():
    c, me, (A, B) = start(2, 60, .08); f = crab(c, 178, GY, (134, GY), 1.3); MA, MB = Mouth(c, me, A, 2), Mouth(c, me, B, 5, True)
    def go():
        keys.say('light: a sleeve opens over it'); yield from dance(me, 4, .1); keys.stick(1); keys.tap('light'); slot = yield from take(c, me, MA, f, 1, (B,)); keys.stick(); keys.say('it is in there, and it is heavy')
        free(me); home(B, 12); A.to(trail(me, -1, 0), 13, .4, w=2.8); me.spin = 0; me.ph = math.pi / 2; heavy_ = lambda f, k: Pose(view='down', sink=k, lean=.1 * f, near=(-7, -7), far=(8, -7), feet=((-4, 0), (4, 0)))
        yield from me.play(Key(heavy_(1, 2), 9, how='both')); wander(c, slot, A, B); yield from me.play(Key(heavy_(1, 2), 7), Key(heavy_(-1, 2), 5, how='both'), Key(heavy_(-1, 2), 8)); keys.stick(1); keys.tap('heavy'); keys.say('heavy: out of the other sleeve'); yield from spit(c, me, MB, 1, (A,)); give(c, MB, f, 1, 4.6); yield from me.keep(10); MB.shut(5); yield from me.keep(3)
        keys.tap('heavy'); yield from spit(c, me, MB, 1, (A,), wind=6); keys.say('empty: it gives only stars'); spray(c, MB.v[0] + 12, MB.v[1], 5, 4, 1.4, 0, .9); yield from me.keep(4); MB.shut(5); yield from me.keep(3); keys.stick(); free(me); home(A); yield from end_calm(c, me, 40)
    return c.film(go(), n=138)
def c_fight():
    c, me, R = start(3, 100, .09); A, B, A2, B2 = R; MA, MB = Mouth(c, me, A, 2), Mouth(c, me, B, 1); OA, OB = Mouth(c, me, A, 5, True), Mouth(c, me, B, 7, True); f1, f2, f3, f4, f5 = [crab(c, x, GY + y) for x, y in ((14, 0), (214, 0), (252, 2), (-30, 2), (-50, -2))]; G = Horned(c, 250, GY + 2, True)
    f1.way, f1.speed = (30, GY), .8; f2.way, f2.speed = (174, GY), .8; bigs = dict(on=False)
    def go():
        keys.say('one from each side'); yield from dance(me, 6, .12); keys.stick(-1); keys.tap('light'); keys.say('light: in at the left'); s1 = yield from take(c, me, MB, f1, -1, (A, A2, B2)); f3.way, f3.speed = (me.x + 27, GY), 2.5
        keys.stick(1); keys.tap('light'); keys.say('and at the right'); s2 = yield from take(c, me, MA, f2, 1, (B, A2, B2)); keys.stick(); [home(r) for r in (B, A2, B2)]; free(me); keys.say('two inside: he is slow'); f3.speed = abs(f3.x - me.x - 27) / 13; pass_on(c, s2, A, A2, 9, 5.5); yield from dance(me, 13, .04)
        f3.x = max(min(f3.x, me.x + 30), me.x + 24); f3.way = None; turn_to(me, 1); f3.dir = 'left'; f3.sq = .8; yield from me.keep(3, P['guard'].but(lean=-.2)); f3.sq = 1; f3.lift, f3.vu = .1, 1.3; x3 = f3.x
        for k in range(5): f3.x = lerp(x3, me.x + 13, (k + 1) / 5); yield
        crack(c, me.x + 6, GY - 8, 7, 0, 5); c.stop = 3; c.shake(5); me.flare = .9; me.gust = (-2.2, .5); yield from me.play(Key(P['hurt'], 5, -15, 'out')); f3.vx = .9; c.dust(me.x, GY, 6, -1); yield from me.play(Key(P['hurt'], 3)); me.flare = 0; f3.way, f3.speed = (152, GY), 2.3; yield from me.slip(-26, 6); f3.stunned = 0; keys.stick(1); G.x = 226; G.way, G.speed = (186, GY + 2), 2.4; keys.tap('heavy'); keys.say('heavy: one out at the other'); [q.kept.clear() for q in (A, A2)]
        yield from spit(c, me, OA, 1, (B, A2, B2)); f3.way = None; f3.dir = 'left'; give(c, OA, f2, 1, 5.0, .6); f2.hidden = False; hit_ = [0]
        for i in range(17):
            if not f3.hidden and f2.x > f3.x - 12: crack(c, f3.x + 3, GY - 9, 8, 0, 5); f3.wreck(1.8, 12, 1); c.shake(4); f2.vx = 5
            if not hit_[0] and f2.x > G.x - 14: hit_[0] = 1; G.way = None; G.hit(3.4, 0, 0, 30, scrap=False); f2.wreck(1.8, 12, 1); crack(c, G.x - 9, GY - 12, 9, 0); c.shake(6); c.stop = 3; keys.say('and into the big one')
            yield from me.keep(1)
        G.way, G.speed, G.stunned = (104, GY + 2), 3.2, 0
        OA.shut(4); yield from me.keep(4); keys.stick(); [home(r) for r in (B, A2, B2)]; free(me); x0 = me.x; keys.say('the big one goes for him'); g = dance(me, 60, .1)
        for i in range(16): me.x = lerp(x0, 40, ease((i + 1) / 16)); next(g); yield
        while G.x > 111: next(g); yield
        G.x = 110; G.way = None; G.dir = 'left'; turn_to(me, 1); aside(me, 1, (A2, B2)); keys.stick(1); keys.tap('light'); keys.say('its horn goes in here'); pose = P['wide'].but(view='right', near=(10, -18), far=(11, -8), lean=0, sink=0, feet=((-5, 0), (5, 0)))
        B.silk = 1.25; B.over = True; B.roll = (.5,); B.to(lambda t: [None] + [(59, 0, 40), (70, 0, 57), (88, 0, 70), (110, 0, 73), (130, 0, 65), (143, 0, 47)], 10, .5, 6, w=lambda q: 2.4 + 3.2 * q, nib=lambda q: 104 - 180 * ease(clip((q - .5) / .2)), look=dict(outer='npn')); B.bar = False; A.to(out_(me, 1, 74, 24), 7, .4); yield from me.play(Key(pose, 10, how='both')); MA.open(84, 59, 14, 18, -4, 5, (0, 2)); D = dict(k=-99); FF = BANG('hurt')[0]; F_ = FF.flip()
        H_ = Cell({(u, v + 23): q for (u, v), q in F_.px.items() if (v <= -21 or v <= -16 and u < -3) and u < 3})
        def stage_out(k): return round(17 * ease(clip((k + 6) / 6)) * (1 - ease(clip((k - 14) / 6))))      # how deep it is in here is how far it is out there
        def thrust(a, t):
            D['k'] += 1; k = D['k']; D['o'] = min(1, D['o'] + .16) if k < 21 else max(0, D['o'] - .2); o = D['o']; n = stage_out(k); at_ = (128, 50); ea = a.copy(); i2, m2 = bell(a, c.lit, (143, 34), at_, 3 + 5 * o, 3 + 6 * o, 6, t, 5, neck=(14, -14))
            if n > 1: tip_ = at_[0] - 3 - n; k_ = np.ones((H, W), bool); k_[:, at_[0] + 3:] = False; lay_cell(a, c.lit, H_, tip_ + 5, 50, keep=k_); [a.__setitem__((slice(49 + j, 50 + j), slice(tip_ + 9, at_[0] + 2)), NUM[v]) for j, v in enumerate('kyWbk')] if n > 12 else None; c.lit[47:55, tip_:at_[0] + 2] = True
            if 0 <= k < 9: crack_star(a, c.lit, 106, 52, 10 * (1.0, 1.2, 1.2, 1.1, 1, .9, .8, .65, .45)[k], 4)
        def head_in(a, i, m):
            k = D['k']; dx = -stage_out(k); st_ = -round(5 * ease(clip(k / 3)) * (1 - ease(clip((k - 10) / 7)))); swallow(a, c.lit, F_, 111 + dx + st_, GY + 3 - (1 if 0 <= k < 3 else 0), i, m, 84)
        D['o'] = 0.0; D['k'] = -14; G.hidden = True; MA.food.append(head_in); c.front.append(thrust); yield from me.play(Key(pose, 10)); keys.say('and comes out behind it'); yield from me.keep(6); c.stop = 4; c.shake(7); me.flare = .4; me.gust = (-1, .4); spray(c, 106, 56, 8, 4, 3.0, 0, 2.0); c.marks.append((108, 8, 56, 20, 160, 2.4)); yield from me.keep(12); yield from me.keep(5)
        MA.food.clear(); MA.shut(5); G.hidden = False; G.x = 105; G.dir = 'left'; G.vx = -.8; me.flare = 0; yield from me.keep(3); G.vx = 0; G.sq = .82; yield from me.keep(2); G.sq = .92; G.dir = 'right'; yield from me.keep(2); G.sq = 1; c.front.remove(thrust); B.silk = 0; B.bar, B.over, B.roll = True, False, (.36, .7); G.way, G.speed = (190, GY + 4), 4.0; G.stunned = 0
        for q, x, y in ((f4, -14, 4), (f5, -44, -4)): q.x, q.y = x, GY + y; q.way, q.speed = (24, GY + y), 1.5
        keys.stick(); [home(r) for r in R]; free(me); keys.say('it turns to see who did it'); g = dance(me, 60, .16)
        for i in range(17): me.x = lerp(40, 80, ease((i + 1) / 17)); next(g); yield
        G.way = None; G.dir = 'left'; me.dir = 'right'; me.spin = 0; aside(me, 1, (A2, B2)); keys.press('heavy', 3); keys.say('heavy held: both sleeves open'); c.want = .5; both = P['wide'].but(near=(-8, -18), far=(10, -8), sink=0)
        B.to(lambda t: [None] + [(me.x - 18, 0, 24), (me.x - 32, 0, 32), (me.x - 44, 0, 38)], 8, .4, 5); A.to(lambda t: [None] + [(me.x + 14, 0, 9), (me.x + 24, 0, 9), (me.x + 36, 0, 8)], 8, .4, 4); me.gust = (.6, 1.2); yield from me.play(Key(both, 8, how='both')); MB.open(me.x - 49, 51, 23, 16, 10, 7, (0, 2)); OA.open(me.x + 37, 68, 9, 13, -8, 7, (0, 2)); MB.draws_in(-1, 60, 50); f4.way = None; B.kept.clear()
        for i, (inn, out) in enumerate(((f4, f1), (f5, f4), (None, f5))):
            keys.stage(i + 1); me.flare = .3 + .2 * i; MB.eat(inn, 10) if inn else None; me.gust = (.6, 1.2); yield from me.keep(3, both); give(c, OA, out, 1, 4.6, 1.1)
            for k in range(12):
                if out.x > G.x - 14 and not out.hidden: X = out.x; out.wreck(1.9, 12, 1); crack(c, X + 3, GY - 14, 7 + i, 0, 5); G.hit(1.6, 0, 0, 60, scrap=False); G.flash = 0; G.x = min(G.x, 191); c.shake(5); c.stop = 2
                yield from me.keep(1, both)
        keys.let('heavy'); keys.stick(1); keys.say('and the cloth goes after them'); MB.shut(5); OA.shut(4); c.want = .25; yield from me.keep(5, both); G.vx = 0; X0, Y0 = round(G.x) - 3, GY + 9; C_ = BANG('hurt')[0].flip(); E_ = dict(k=0)
        TIE, FALL, FLAT = 22, 30, 37; EMPTY = np.full((H, W), -1)
        turn_to(me, 1); A.kept.clear(); reach_ = lambda t: [None] + [(me.x + 20, 3, 12), (me.x + 40, 6, 5), (me.x + 58, 8, 4), (X0 + (-8 if E_['k'] < FALL - 3 else 4), 9, 3.5)]; A.roll = (.5,); A.bar = False; A.silk = 1.2; A.to(reach_, 6, .5, 8, tip='none', w=lambda q: 3.6 - 1.2 * q); me.gust = (-1.2, .4); let_go = P['guard'].but(sink=0, near=(4, -8), far=(12, -10), hands='palm'); yield from me.play(Key(let_go, 6, 4, 'snap'))
        def turns(a, lit, k, front):                  # three bands across it from its feet to its horn; what lies behind it is drawn first
            from w_sleeves_silk import silk
            p = 3.0 * min(1, k / TIE) ** .85; r_ = 13.5 - 4.5 * ease(clip((k - TIE) / 4)); up_ = lambda v: 1.5 + 4.6 * v
            for n in range(3):                       # laced, not stacked: each goes up on the slant, the next one back across it, the foe is seen between
                v = clip(p - n); f = (-1) ** n; u0 = 3 + 6.5 * n
                if v > .12 and front: silk(a, lit, [(X0 + f * r_ * (2 * w - 1), 0, GY - Y0 + u0 + 10 * w - 3 * math.sin(math.pi * w)) for w in np.linspace(0, v, 6)], lambda q: 3.1, const((84, 276, 84)[n]), GY, 0, 3, n + 1, z=1 + n, sway=5)
                if v > .95 and not front: silk(a, lit, [(X0 + f * (r_ + q) + 0, 0, GY - Y0 + u0 + 10 + h) for q, h in ((-4, -2), (1, 0), (3, 2), (0, 4), (-5, 4))], lambda q: 2.2, const(60), GY, 0, 3, 5, sway=0)
        def wound(a, t):
            E_['k'] += 1; k = E_['k']
            if k > FLAT + 2: return
            b = EMPTY.copy(); lit = np.zeros((H, W), bool); sh = (k % 2 if k < TIE + 4 else 0); turns(b, lit, k, False); lay_cell(b, None, C_, X0 + sh, Y0); turns(b, lit, k, True); lay_cell(b, None, Cell({q: v for q, v in C_.px.items() if is_horn(-q[0], q[1])}, True), X0 + sh, Y0)
            ys, xs = np.nonzero(b >= 0); cell = Cell({(int(x) - X0, int(y) - Y0): LET[b[y, x]] for y, x in zip(ys, xs)}, True); g = ease(clip((k - FALL + 7) / 7)) ** 1.6; dy = 0
            if g > 0: cell = rot(cell, round(86 * g)); low_ = max(y for _, y in cell.px); dy = -low_ + round(low_ * (1 - g))
            if k > FALL: h = 1 - .86 * ease((k - FALL) / (FLAT + 2 - FALL)); px = {}; low_ = max(y for _, y in cell.px); [px.__setitem__((x, low_ + round((y - low_) * h)), ('n' if v in 'ourw' else v)) for (x, y), v in sorted(cell.px.items(), key=lambda e: e[1]) if h > .75 or v not in 'ourw']; cell = Cell(px, True)
            lay_cell(a, c.lit, cell, X0, Y0 + dy)
        G.hidden = True; c.front.insert(0, wound); keys.say('it winds round it, feet to horn'); c.marks += [(X0, 10, 44, 10, 170, 3), (X0, 10, 36, 190, 300, 2)]; c.want = 0; pull = P['wind'].but(near=(-7, -9), far=(5, -10), lean=-.35)
        yield from me.play(Key(let_go, TIE - 1)); me.gust = (.8, .3); c.shake(3); yield from me.play(Key(pull, FALL - TIE - 1, -3, 'out')); c.shake(7); c.turf(X0 + 10, GY + 9, 7, 2); c.dust(X0 + 8, GY + 8, 7, 1); yield from me.play(Key(pull, 3)); me.flare = 0; keys.say('the cloth goes flat: it is gone'); keys.stick()
        for k in range(3): spray(c, X0 + 6 + 8 * k, GY + 4, 5, k, 2.0, -math.pi / 2, 1.6); yield from me.keep(2)
        A.silk = 0; A.bar, A.tip, A.roll = True, None, (.36, .7); A.p = even([(X0 + 26, 14, .5), (X0 + 12, 10, .5), (X0 - 4, 13, .5), (X0 - 20, 10, .5), (me.x + 14, 2, 4)][::-1]); A.k = A.T
        [home(r, 20) for r in R]; free(me); yield from dance(me, 3, .07); yield from end_calm(c, me, 80)
    return c.film(go(), n=380)
