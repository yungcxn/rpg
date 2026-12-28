# w_sleeves_rest.py: the look. his body is the pick; 1 turns and one sleeve winds round him, the other drags | 2 one cloth low through the grass tips, one
# round his shoulders, they change places and show their red | 3 four ribbons flow out behind him in a slow current. SCENES['look'], SHAPES look_1 to 3
from w_sleeves_move import *
REST_ = {1: 'right', 2: 'down', 3: 'left'}
def still_pose(v): return Pose(view=v)
def wear1(c, me):
    me.spin = .055; A = Turn(me, 1, spiral(me, -math.pi / 2, 24, lambda q, t: 7 - 1.5 * q + 1.6 * S(q * 7 - t * .16) * q, 4.3, 8, 7), lambda q: 2.4 + 1.2 * q, 88, 1, wave=.4)
    B = Turn(me, 0, spiral(me, math.pi / 2, 30, lambda q, t: max(.5, 5 - 18 * q), 1.0, 22, 6), lambda q: 2.6 + .8 * q, lambda q: 86 - 60 * min(1, q * 2), 2, wave=.4); return [A, B]
SWAP, CHANGE, CALM = 78, 46, 26                      # level 2: how often the two change places, how long a change takes, when the first begins
def role(t, o):                                      # 0 low in the grass, 1 round his shoulders; who rises goes first, who falls waits for it
    n, k = divmod(t - CALM, SWAP); up = (n + o) % 2 == 0; q = clip((k - (0 if up else 12)) / (CHANGE - 12)); return q if up else 1 - q
def polar(q): return [(math.degrees(math.atan2(y, x)), math.hypot(x, y), u) for x, y, u in q]
def wear2(c, me):
    LOW = polar(((9, 3, 6), (17, 7, 3), (15, 15, 2.5), (3, 20, 2), (-11, 18, 2), (-22, 11, 2.5), (-28, 3, 4))); HIGH = polar(((10, -1, 8), (15, -4, 13), (11, -7, 19), (-1, -8, 21), (-12, -7, 17), (-17, -5, 10), (-23, -3, 7)))
    def way(f, o):
        def g(t):                                    # the end leads: along the grass to the side of its fist, up, and round behind him
            r = role(t, o); out = [None]
            for j, (l, h) in enumerate(zip(LOW, HIGH)): q = (j + 1) / 7; e = ease(clip(r * 1.5 - (1 - q) * .5)); w = S(t * .085 - q * 3.2 + o * 2); A = math.radians(lerp(l[0], h[0], e) + 7 * w * q); R = lerp(l[1], h[1], e); out.append((me.x + f * math.cos(A) * R, math.sin(A) * R, max(1, lerp(l[2], h[2], ease(clip(e * 1.6 - .6))) + 1.6 * q * S(t * .11 - q * 5 + o * 2))))
            return out
        return g
    rs = [Turn(me, 0, way(-1, 1), lambda q: 2.0 + 1.3 * q, 84, 1), Turn(me, 1, way(1, 0), lambda q: 2.0 + 1.3 * q, 264, 2)]
    def lining(s, o): s.roll = (lambda p: (p, p + .34))(-.7 + 2.0 * (lambda r: r if o == 0 else 1 - r)(role(s.me.c.t, o)))      # red runs down it once from fist to hem while it changes, else it is navy
    for s, o in zip(rs, (1, 0)): s.each = lambda s=s, o=o: lining(s, o)
    return rs
def wear3(c, me):                                    # four thin ribbons in one slow current, at four heights: two leave him behind his shoulders, one at his hip, one goes round before him; a long wave runs out through each
    def way(L, u0, u1, d, amp, per, o, front=()):
        def g(t):
            out = [None, *((me.x + x, y, u) for x, y, u in front)]; x0 = 8 if front else 5
            for j in range(1, 11): q = j / 10; x = x0 + (L - x0) * q; out.append((me.x + x, d * min(1, q * 3) if not front else d + (6 - d) * q, max(1, u0 + (u1 - u0) * q + amp * min(1, q * 2.5) * S(t * .085 - x * math.tau / per + o))))
            return out
        return g
    return [Turn(me, h, w_, lambda q, w=w: w * (.6 + .5 * math.sin(math.pi * min(1, q + .1)) ** .8) , 84, i + 1, bar=False, tip='long', look=NIGHT, fold=(20, 34)) for i, h, w, w_ in
        ((0, 0, 2.7, way(54, 13, 19, -5, 4.6, 36, 0)), (1, 1, 2.2, way(40, 7, 9, 3, 3.2, 30, 2.0)), (2, 1, 2.1, way(50, 2.5, 4, 16, 1.6, 30, 4.4, ((-8, 4, 4), (-13, 9, 2.5), (-6, 15, 2)))), (3, 0, 2.3, way(37, 17, 25, -6, 3.0, 34, 1.4)))]
NIGHT = dict(outer='pnn', lining='bnn', rim='i', much=2.4)
WEAR = {1: wear1, 2: wear2, 3: wear3}
def lives(c, me, ribs):                              # what the hem does to the field while he only stands
    lv = me.level; me.p = me.rest = still_pose(REST_[lv]); me.calm = True; me.turning = lv == 1; me.ph = math.pi if lv == 3 else getattr(me, 'ph', 0.0)
    def g(a, t):
        if lv == 2:
            for s in ribs: s.each()
        if me.turning and me.calm: me.p = me.rest = still_pose(facing(me))
        if lv == 2 and t:
            for s in ribs:
                (x, d, u) = s.end()
                if u < 6 and (t + s.seed * 7) % 9 == 0 and s.k >= s.T: X, Y = s.screen(); grass_cut(c, X, Y + 2, 3, 1 if s.seed == 1 else -1); c.marks.append((me.x, 0, 28 + (t % 3), math.degrees(math.atan2(d, x - me.x)) - 14, math.degrees(math.atan2(d, x - me.x)) + 14, 1.2)); c.marks[:] = c.marks[-12:]
    c.back.append(g)
def look_clip():
    c = Air(seed=5); N = 168; m = []
    for lv, x in ((1, 32), (2, 92), (3, 151)):
        me = Lad(c, x, GY, lv, Sleeved(lv)); r = WEAR[lv](c, me); lives(c, me, r); marks = getattr(c, 'marks', None); dress(c, me, r, marks); m.append((me, r))
    idle = lambda me, n: me.keep(n, None, lambda i: (setattr(me, 'calm', True), setattr(me, 'p', me.rest)))
    def back_(me, r, was, n=22):
        for s, (g, w, nb) in zip(r, was): s.to(g, n, .5, 0, w, nb, tip=s.tip)
        me.turning = me.level == 1; yield from me.play(Key(still_pose(facing(me) if me.level == 1 else REST_[me.level]).but(near=(-4.5, -5), far=(5.5, -5), feet=REST_FEET), 9, how='both')); me.p = me.rest; me.calm = True
    def one():
        me, r = m[0]; keys.say('1: linen, one hem at a time'); yield from idle(me, 14); was = [(s.goal, s.w, s.nib) for s in r]; me.turning = False; A = r[0]; hold = lambda q: [(me.x + a, d, u) for a, d, u in q]
        A.to(lambda t: [None] + hold([(-6, -2, 11), (-15, -4, 14), (-18, -2, 8), (-10, 6, 3), (4, 10, 2), (17, 8, 2)]), 7); yield from me.play(Key(P['wind'], 7, how='both'))
        keys.tap('light'); A.to(lambda t: [None] + hold([(16, 0, 11), (20, 0, 18), (25, 0, 28), (28, 0, 39), (30, 0, 50)]), 5, .6, 7, nib=lambda q: 88 - 80 * q); me.gust = (-1.3, .4); yield from me.play(Key(P['jab'].but(far=(10, -13)), 2, how='snap'), Key(P['jab'].but(far=(10, -13)), 3)); X, Y = A.screen(); crack(c, X, Y - 2, 9, -1.2); grass_cut(c, X, Y, 6); yield from me.keep(9); yield from back_(me, r, was); yield from idle(me, N)
    def two():                                       # from low behind him both ends run up over his head and forward, wound round each other, one crack of two
        me, r = m[1]; yield from idle(me, 66); was = [(s.goal, s.w, s.nib) for s in r]; hold = lambda q: [None] + [(me.x + a, d, u) for a, d, u in q]; keys.say('2: doubled, both ends as one')
        for s, k in zip(r, (0, 1)): s.to(lambda t, k=k: hold([(-9, 3 - 6 * k, 8), (-17, 7 - 12 * k, 9), (-24, 9 - 12 * k, 5), (-27, 13 - 8 * k, 2), (-20, 17 - 8 * k, 2)]), 7)
        me.dir = 'right'; low_ = Pose(sink=3, lean=.35, near=(-8, -4), far=(-6, -7), feet=((-6, 0), (4, 0))); yield from me.play(Key(low_, 8, how='both')); keys.tap('light'); keys.stick(1, -1)
        for s, k in zip(r, (1, -1)): s.to(lambda t, k=k: hold([(9 + 3 * q * k + 24 * q ** 1.3 + 5 * k * S(q * 7.2 - .5) * (1 - q * .3), 4 * k * math.cos(q * 7.2), 14 + 39 * q ** .85 - 3 * k * S(q * 7.2 - .5)) for q in (0, .15, .3, .45, .6, .75, .9, 1)]), 6, .6, 8, w=lambda q: 2.4 + 1.6 * q, nib=lambda q, k=k: 170 - 120 * q)
        me.gust = (-1, 1.2); up_ = P['upper'].but(near=(8, -20), far=(6, -17), sink=-2); yield from me.play(Key(up_, 2, 3, 'snap'), Key(up_, 4)); (x0, y0), (x1, y1) = (s.screen() for s in r); X, Y = (x0 + x1) / 2, min(y0, y1); crack(c, X, Y - 1, 13, -.9, 7); spray(c, X, Y, 9, 1, 2.2, -.9, 2.4); c.stop = 1
        [grass_cut(c, me.x + q, GY + 1, 5, 1, q) for q in (6, 15)]; c.marks.append((me.x, 2, 26, 300, 60, 2)); yield from me.keep(7); keys.stick(); yield from back_(me, r, was, 26); keys.say('2: they change places'); yield from idle(me, N)
    def three():                                     # he turns once, the four stand round him, higher and higher, and burst open at the top
        me, r = m[2]; yield from idle(me, 100); was = [(s.goal, s.w, s.nib) for s in r]; keys.tap('light'); keys.say('3: four strips, he turns once'); c.want = .6; me.dir = 'right'
        for i, s in enumerate(r): s.to(spiral(me, (-1.57, -.9, 1.57, 2.3)[i], (32, 27, 30, 24)[i], lambda q, t, i=i: 8 + (14, 3, 8, 1)[i] * q, 1.5, 7), 9, .4, 0, w=lambda q: 2.4 + 1.2 * q, nib=88, tip='long')
        yield from dance(me, 17, .3)
        for i, s in enumerate(r): s.to(spiral(me, (-1.57, -.9, 1.57, 2.3)[i], (34, 30, 34, 28)[i], lambda q, t, i=i: 9 + (40, 10, 27, 2)[i] * q ** 1.3, 2.0, 8), 8, .4, 6, w=lambda q: 2.6 + 1.9 * q, nib=88, tip='long')
        me.flare = .6; yield from dance(me, 9, .34); c.stop = 2; c.shake(3); c.marks += [(me.x, 1.5 * i - 2, 27 + 3 * i, 20 + i * 97, 74 + i * 99, 2.2) for i in range(4)]
        for i in (0, 2): X, Y = r[i].screen(); crack(c, X, Y, 13, .4 * i, 7, i + 3); spray(c, X, Y, 9, i, 2.8)
        [spray(c, *r[i].screen(), 5, i) for i in (1, 3)]; yield from dance(me, 9, .1); c.want = 0; me.flare = 0; me.spin = 0; me.ph = math.pi; yield from back_(me, r, was, 26); keys.say('3: they flow after him'); yield from idle(me, N)
    return c.film(one(), two(), three(), n=N)
def look_still(lv):
    c = Air(seed=5); me = Lad(c, 104, GY, lv, Sleeved(lv)); r = WEAR[lv](c, me); lives(c, me, r); dress(c, me, r)
    return c.film(me.keep(48, None, lambda i: setattr(me, 'calm', True)), n=48)
