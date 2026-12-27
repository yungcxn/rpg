# w_sleeves_rest.py: the look. his body is the pick; 1 turns and one sleeve winds round him, the other drags | 2 two double cloths swing low, cut the tips
# of the grass and turn over red | 3 a wide cuff at each fist, two strips out of each that stand in a slow current. SCENES['look'], SHAPES look_1 to 3
from w_sleeves_move import *
REST_ = {1: 'right', 2: 'down', 3: 'down'}
def still_pose(v): return Pose(view=v)
def flip(t, T=54, n=22): k = (t % T) / n; return lambda q: 180 * ease(clip(k * 1.6 - q * .6)) if k < 1.7 else 180.0      # it turns over from the fist to the hem
def wear1(c, me):
    me.spin = .055; A = Turn(me, 1, spiral(me, -math.pi / 2, 24, lambda q, t: 7 - 1.5 * q + 1.6 * S(q * 7 - t * .16) * q, 4.3, 8, 7), lambda q: 2.4 + 1.2 * q, 88, 1, wave=.4)
    B = Turn(me, 0, spiral(me, math.pi / 2, 30, lambda q, t: max(.5, 5 - 18 * q), 1.0, 22, 6), lambda q: 2.6 + .8 * q, lambda q: 86 - 60 * min(1, q * 2), 2, wave=.4); return [A, B]
def wear2(c, me):
    T = lambda t: t * math.tau / 58
    def swing(f, o):
        def g(t): s = lambda late: S(T(t) - late + o); cs = lambda late: math.cos(T(t) - late + o); return [None] + [(me.x + f * a, d, u) for a, d, u in ((9, 1, 6), (15 + s(.2), 3 + 2 * cs(.2), 3.5), (22 + 3 * s(.5), 4 + 6 * cs(.5), 2 + 1.5 * s(.5) ** 2), (28 + 6 * s(.8), 3 + 12 * cs(.8), 2 + 5 * s(.8) ** 2), (31 + 9 * s(1.1), 2 + 18 * cs(1.1), 3 + 9 * s(1.1) ** 2))]
        return g
    A, B = Turn(me, 1, swing(1, 0), lambda q: 3 + 1.4 * q, 80, 1), Turn(me, 0, swing(-1, 2.2), lambda q: 3 + 1.4 * q, 100, 2); A.turns, B.turns = 0, 27
    for s in (A, B): n0 = 80 if s is A else 100; s.each = lambda t, s=s, n0=n0: setattr(s, 'nib', lambda q, a=((t + s.turns) // 54) % 2 * 180, g=flip(t + s.turns): n0 + a + g(q)) if s.k >= s.T else None
    return [A, B]
def wear3(c, me):
    def weed(f, L, o, h, d0):                        # a strip in the current: it leans with it, the tip last
        def g(t):
            out = [None]; hx = me.x + f * 5.5; x, u, d = hx, 5, d0
            for j in range(1, 9): q = j / 8; way = S((t - 14 * q + o * .35) * math.tau / 96); a = math.radians(90 - h * f * (1 - q * .5)) - way * .95 * q - .22 * S(t * .13 - q * 5 + o); x += math.cos(a) * L / 8; u += S(a) * L / 8; d += d0 * .25; out.append((x, d, max(1, u)))
            return out
        return g
    return [Turn(me, 1, weed(1, 46, 0, 52, -1), lambda q: 2.6 + 1.6 * q, 20, 1), Turn(me, 1, weed(1, 33, 9, 82, 1), lambda q: 2.4 + 1.2 * q, 60, 2), Turn(me, 0, weed(-1, 40, 26, 66, -1), lambda q: 2.6 + 1.4 * q, 150, 3), Turn(me, 0, weed(-1, 24, 40, 96, 1), lambda q: 2.4 + 1.0 * q, 120, 4)]
WEAR = {1: wear1, 2: wear2, 3: wear3}
def cuffs(c, me):                                    # the wide cuff the strips come out of
    def g(a, t):
        for n in (0, 1):
            x, y = me.hand(n); f = 1 if x >= me.x else -1; px = {(i, j): 'pni'[0 if j < 0 else 1] for i in range(0, 5) for j in range(-1 - i // 2, 2 + i // 2)}; px.update({(4, j): 'i' for j in range(-3, 4)}); lay_cell(a, c.lit, Cell({(f * u, v): q for (u, v), q in ink_(px).items()}, True), x + f * 2, y)
    c.front.append(g)
def ink_(px): return {**{(x + a, y + b): 'k' for x, y in px for a, b in N4 if (x + a, y + b) not in px}, **px}
def lives(c, me, ribs):                              # what the hem does to the field while he only stands
    lv = me.level; me.p = me.rest = still_pose(REST_[lv]); me.calm = True; me.turning = lv == 1
    def g(a, t):
        for s in ribs:
            if hasattr(s, 'each'): s.each(t)
        if me.turning and me.calm: me.p = me.rest = still_pose(facing(me))
        if lv == 2 and t:
            for s in ribs:
                (x, d, u) = s.end()
                if u < 5 and (t + s.seed * 7) % 9 == 0 and s.k >= s.T: X, Y = s.screen(); grass_cut(c, X, Y + 2, 3, 1 if s.seed == 1 else -1); c.marks.append((me.x, 0, 28 + (t % 3), math.degrees(math.atan2(d, x - me.x)) - 14, math.degrees(math.atan2(d, x - me.x)) + 14, 1.2)); c.marks[:] = c.marks[-12:]
    c.back.append(g)
def look_clip():
    c = Air(seed=5); N = 168; m = []
    for lv, x in ((1, 38), (2, 100), (3, 168)):
        me = Lad(c, x, GY, lv, Sleeved(lv)); r = WEAR[lv](c, me); lives(c, me, r); marks = getattr(c, 'marks', None); dress(c, me, r, marks); m.append((me, r))
        if lv == 3: cuffs(c, me)
    idle = lambda me, n: me.keep(n, None, lambda i: (setattr(me, 'calm', True), setattr(me, 'p', me.rest)))
    def back_(me, r, was, n=22):
        for s, (g, w, nb) in zip(r, was): s.to(g, n, .5, 0, w, nb)
        me.turning = me.level == 1; yield from me.play(Key(still_pose(facing(me) if me.level == 1 else 'down').but(near=(-4.5, -5), far=(5.5, -5), feet=REST_FEET), 9, how='both')); me.p = me.rest; me.calm = True
    def one():
        me, r = m[0]; keys.say('1: linen, one hem at a time'); yield from idle(me, 28); was = [(s.goal, s.w, s.nib) for s in r]; me.turning = False; A = r[0]; hold = lambda q: [(me.x + a, d, u) for a, d, u in q]
        A.to(lambda t: [None] + hold([(-6, -2, 11), (-15, -4, 14), (-18, -2, 8), (-10, 6, 3), (4, 10, 2), (17, 8, 2)]), 7); yield from me.play(Key(P['wind'], 7, how='both'))
        keys.tap('light'); A.to(lambda t: [None] + hold([(16, 0, 11), (20, 0, 18), (25, 0, 28), (28, 0, 39), (30, 0, 50)]), 5, .6, 7, nib=lambda q: 88 - 80 * q); me.gust = (-1.3, .4); yield from me.play(Key(P['jab'].but(far=(10, -13)), 2, how='snap'), Key(P['jab'].but(far=(10, -13)), 3)); X, Y = A.screen(); crack(c, X, Y - 2, 9, -1.2); grass_cut(c, X, Y, 6); yield from me.keep(9); yield from back_(me, r, was); yield from idle(me, N)
    def two():
        me, r = m[1]; yield from idle(me, 66); was = [(s.goal, s.w, s.nib) for s in r]; hold = lambda f, q: [None] + [(me.x + f * a, d, u) for a, d, u in q]
        for s, f in zip(r, (1, -1)): s.to(lambda t, f=f: hold(f, [(10, 2, 16), (7, 2, 28), (-2, 0, 34), (-9, -4, 28), (-14, -6, 18)]), 8)
        yield from me.play(Key(Pose(view='down', sink=1, near=(-6, -17), far=(7, -17), feet=((-3, 0), (4, 0))), 8, how='both')); keys.tap('light'); keys.say('2: doubled, both ends strike')
        for s, f in zip(r, (1, -1)): s.to(lambda t, f=f: hold(f, [(13, 1, 7), (19, 2, 6), (25, 2, 6), (30, 2, 5), (35, 2, 5)]), 5, .6, 8, nib=lambda q, f=f: 90 + f * 90 * q)
        me.gust = (0, 1.4); yield from me.play(Key(Pose(view='down', sink=2, near=(-10, -8), far=(10, -8), feet=((-5, 0), (6, 0))), 2, how='snap'), Key(Pose(view='down', sink=2, near=(-10, -8), far=(10, -8), feet=((-5, 0), (6, 0))), 3))
        for s, f in zip(r, (1, -1)): X, Y = s.screen(); crack(c, X, Y - 1, 9, 0); [grass_cut(c, me.x + f * q, GY + 2, 4, f, q) for q in (18, 26, 35)]; c.marks.append((me.x, 2, 36, 0 if f > 0 else 140, 40 if f > 0 else 180, 2))
        yield from me.keep(9); yield from back_(me, r, was); yield from idle(me, N)
    def three():
        me, r = m[2]; yield from idle(me, 106); was = [(s.goal, s.w, s.nib) for s in r]; me.ph = math.pi / 2; keys.tap('light'); keys.say('3: four strips, he turns once'); c.want = .6
        for i, s in enumerate(r): s.to(spiral(me, (-1.57, -.9, 1.57, 2.3)[i], (34, 27, 32, 24)[i], lambda q, t, i=i: 8 + (14, 3, 8, 1)[i] * q, 1.5, 7), 9, .4, 0, nib=88)
        yield from dance(me, 26, .26); c.marks += [(me.x, 1.5 * i - 2, 27 + 3 * i, 20 + i * 97, 74 + i * 99, 2.2) for i in range(4)]; me.flare = .4; [spray(c, *s.screen(), 5, i) for i, s in enumerate(r)]; c.want = 0; me.spin = 0; yield from me.keep(3); me.flare = 0; yield from back_(me, r, was, 20); keys.say('3: they move like in water'); yield from idle(me, N)
    return c.film(one(), two(), three(), n=N)
def look_still(lv):
    c = Air(seed=5); me = Lad(c, 104, GY, lv, Sleeved(lv)); r = WEAR[lv](c, me); lives(c, me, r); dress(c, me, r)
    if lv == 3: cuffs(c, me)
    return c.film(me.keep(48, None, lambda i: setattr(me, 'calm', True)), n=48)
