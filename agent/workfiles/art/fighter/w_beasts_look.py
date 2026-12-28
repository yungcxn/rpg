# w_beasts_look.py: SCENES['look'], the three of The Ink Beasts on one field, each strikes once in turn. lift(): how any beast comes and goes, a stroke
# runs over the grass, rises column after column and is the beast. Live: a beast as numbers that are eased from stand to stand: its body bends, not a still
# python3 w_beasts_look.py -> lift.png: the birth of one beast, frame by frame
from w_beasts_two import *
import man, w_beasts as B
EASE = scene.EASE
def lift(P, k, gy, x0, x1, seed=1, part=None):                  # P a beast's own sheet, k 0 nothing, .34 a stroke on the grass from x0 (his side) to x1, 1 the beast; the same back. part 'ground' the stroke alone, 'body' the beast alone
    if k >= 1: return P
    I = Ink(); run = min(1, k / .34); u = np.clip((XX - x0) / (x1 - x0), 0, 1); q = np.clip((k - .3) / .7, 0, 1); h = np.clip(q * 1.75 - .75 * u, 0, 1); h = h * h * (3 - 2 * h) * (1 + .09 * np.sin(np.pi * np.clip(h * 1.4 - .4, 0, 1)))
    L = x1 - x0; e = x0 + L * run; thick = (4 + 8 * run) * (1 - .55 * q); I.brush([(x0, gy - 1, 2.5), (x0 + (e - x0) * .3, gy + 1, thick * .8), (x0 + (e - x0) * .7, gy - 1, thick), (e, gy, thick * .7)], dry=.45, split=.45, seed=seed, hair=1.4)
    if part == 'body': I.p[:] = 0
    if k > .3 and part != 'ground':
        hh = np.maximum(h, .02); sy = np.round(gy - (gy - YY) / hh).astype(int); sx = np.clip(np.round(XX + (1 - h) * 7 * np.sign(L)).astype(int), 0, W - 1); ok = (sy >= 0) & (sy < H) & (h > .06); Q = np.where(ok, P[np.clip(sy, 0, H - 1), sx], 0)
        Q[(Q > 0) & (h < .62)] = NUM['k']; w = (Q == NUM['W']) & (h < .9) & (noise(XX / 3, YY / 3, seed) > h); Q[w] = NUM['k']; Q[(noise(XX / 1.6 + 5, YY / 10, seed + 3) < (1 - h) * .62)] = 0; I.p = np.where(Q > 0, Q, I.p)
    return I.p
class Live:
    """fn(I, q, t) draws the beast from the numbers q; k: how far it is painted; to(): eased to other numbers in n frames, me plays pose meanwhile"""
    def __init__(s, c, me, fn, q, gy, x0, x1, seed=1): s.c, s.me, s.fn, s.q, s.gy, s.x0, s.x1, s.seed = c, me, fn, np.array(q, float), gy, x0, x1, seed; s.k = 0.0; s.seal = None; c.front.append(s.draw); c.back.append(s.stroke)
    def stroke(s, a, t):
        if 0 < s.k < 1: I = Ink(); I.p = lift(I.p, s.k, s.gy, s.x0, s.x1, s.seed, 'ground'); I.stamp(a, s.c.lit)
    def draw(s, a, t):
        if s.k <= 0: return
        I = Ink(); s.fn(I, s.q, t); I.rim(); I.p = lift(I.p, s.k, s.gy, s.x0, s.x1, s.seed, 'body'); I.stamp(a, s.c.lit)
        if s.seal and s.k >= 1: seal(a, *I.at(0, 0), 1, s.c.lit) if s.seal is True else seal(a, *s.seal(), 1, s.c.lit)
    def to(s, n, q=None, how='both', k=None, pose=None, go=0, fn=None):
        a, k0 = s.q, s.k; b = a if q is None else np.array(q, float); m = s.me.play(Key(pose, n, go)) if pose else s.me.keep(n)
        for i in range(n): u = (i + 1) / n; s.q = a + (b - a) * EASE[how](u); s.k = k0 if k is None else k0 + (k - k0) * u; next(m, None); fn(i) if fn else None; yield
def half(I, near=(40, 21, 6), far=(50, -6, -14), gape=1.0, head=(0, 0, 0)):      # the fore half of the tiger as look_3 has it, its paws and head where they are asked for
    way = lambda P, d, w: [(u + d[0] * k, v + d[1] * k, z) for (u, v, z), k in zip(P, w)]; dn, df = (near[0] - 40, near[1] - 21), (far[0] - 50, far[1] + 6); W_ = (0, .3, .72, .92); I.fill([(-34, -18), (-50, -20), (-62, -12), (-63, 2), (-52, 12), (-36, 8)])
    I.brush(way([(12, -6, 16), (24, 4, 12), (38, -1, 9), (46, -5, 10)], df, W_), dry=1, split=0); paw(I, *far[:2], 12, ang=far[2]); I.fill([(16, -24), (2, -24), (-14, -18), (-30, -20), (-46, -17), (-54, -7), (-51, 3), (-38, 5), (-24, 7), (-8, 13), (8, 17), (20, 10), (24, -8)])
    [I.line(*q, dry=.85) for q in STRIPES + [((-52, -14, 3), (-46, -7, 3.4), (-42, 3, 1)), ((-60, -8, 2.6), (-55, -1, 3), (-50, 8, 1))]]; hu, hv, ht = head; I.fill([(-4, -24), (10 + hu * .4, -36 + hv * .4), (26 + hu, -40 + hv), (36 + hu, -20 + hv), (30 + hu * .6, hv * .6), (14, 8)], seam=None); tiger_head(I.sub(26 + hu, -22 + hv, 1.05, -6 + ht), gape)
    I.brush(way([(2, -4, 23), (10, 13, 16), (24, 22, 11), (36, 21, 10)], dn, W_), dry=1, split=0); paw(I, *near[:2], 14, ang=near[2]); [I.line(*way(q, dn, (k,) * 3), dry=.9) for k, q in ((0, ((-8, -6, 3), (0, -1, 3.6), (9, -5, 1))), (.1, ((-4, 5, 3), (5, 8, 3.4), (14, 3, 1))), (.3, ((6, 18, 2.6), (12, 15, 3), (17, 9, 1))), (.65, ((20, 27, 2), (22, 21, 2.6), (21, 15, 1))))]
def alive_(a, me, t, lit):                          # level 3 at rest: ink runs down over his arm and off, now an ear, now a paw lifts out of the hide's lower edge
    I = Ink(); x, y = me.x - 6 * me.f, me.y - 7 - me.lift; u = t % 52; h = math.sin(math.pi * min(1, u / 22)) if u < 22 else 0; X, Y = me.hand(0)
    if h > .1 and t // 52 % 2 == 0: I.pen(x, y, .42, -me.f); I.brush([(-4, -4, 13), (6 + 6 * h, 3, 12), (8 + 16 * h, 6 + 3 * math.sin(t * .8), 10)], dry=1, split=0); paw(I, 14 + 16 * h, 7 + 3 * math.sin(t * .8), 14, True, 20)
    elif h > .1: I.pen(x + 1, y - 3, .4, -me.f); I.fill([(-6, 8), (0, -10 * h), (8, -22 * h), (18, -14 * h), (16, 4), (8, 12)]); I.line((6, 0, 1), (10, -13 * h, 4), (12, 0, 1), dry=1)
    I.stamp(a, lit); v = t % 18; drops(a, lit, ((X - 2 * me.f, min(me.y, Y + 3 + v * v * .12), 1.6, 90), (X - 5 * me.f, min(me.y, Y - 4 + max(0, v - 5) ** 2 * .1), 1.1, 90))) if v < 14 else None
def tail(I, x, y, t, k=1.0):                         # level 3 at rest: a tiger's tail out of his hide, it swings slowly and its tip flicks
    b = 5 * math.sin(t * .11); c = 9 * math.sin(t * .11 - 1.1) + (4 * math.sin(t * 1.1) if t % 46 < 12 else 0); q = [(x, y, 3), (x - 7 * k, y - 4 * k, 4), (x - (13 + b * .4) * k, y - 13 * k, 4.4), (x - (12 + b) * k, y - 24 * k, 4.2), (x - (7 + c) * k, y - 32 * k, 3.4)]
    I.pen(0, 0); I.brush(q, dry=.75, split=.3, seed=5); P = smooth([p[:2] for p in q], step=2)
    for i in range(4, len(P) - 3, 5): (u, v), (u1, v1) = P[i], P[i + 1]; l = math.hypot(u1 - u, v1 - v) or 1; I.line((u - (v1 - v) / l * 3, v + (u1 - u) / l * 3, 1.5), (u + (v1 - v) / l * 1, v - (u1 - u) / l * 1, 1.2), dry=1, split=0)
FLAT = [(0, 0, 1.4), (9, 13, 3), (22, 16, 4.4), (34, 14, 5), (44, 17, 5), (53, 14, 5), (62, 16, 5), (70, 14, 5), (79, 14, 5), 0, .1]       # all from his fist: the snake (u, v, width) .., the turn of its head, its gape
COCK = [(0, 0, 1.4), (7, 13, 3), (22, 17, 5), (33, 14, 6.4), (33, 2, 7), (22, -8, 7), (20, -22, 6.6), (30, -31, 6.2), (40, -27, 5.8), 20, .15]
BITE = [(0, 0, 1.4), (9, 13, 3), (25, 16, 5), (38, 10, 6.4), (38, -2, 7), (33, -13, 7), (39, -23, 6.6), (52, -22, 6.2), (62, -10, 5.8), 34, 1]
HOLD = [(0, 0, 1.4), (9, 13, 3), (24, 17, 5), (37, 13, 6.4), (39, 1, 7), (32, -10, 7), (35, -23, 6.6), (47, -26, 6.2), (57, -16, 5.8), 26, .5]
flatten = lambda B_: [z for p in B_[:9] for z in p] + B_[9:]
def look():
    c = Air(seed=27); lad = lambda x, y, l: Lad(c, x, y, l, B.Inked(l)); one, two, six = lad(14, 50, 1), lad(15, 103, 2), lad(108, 91, 3); G = P['guard'].but(sink=0)
    for m in (one, two, six): m.p = m.rest
    f1, f2, big_ = foe(c, 90, 50), foe(c, 72, 103), foe(c, 187, 94, True); w1 = B.wary(c, 146, 109, 'left', 1)
    for f in (f1, f2, big_): f.stunned = 0; f.dir = 'left'; f.over = []
    spots = []; c.back.append(lambda a, t: [blot(a, x, y, r * min(1, (t - t0 + 1) / 4), z, max(0, min(.62, (t - t0 - 26) / 60))) for x, y, r, z, t0 in spots]); spot = lambda x, y, r, z: spots.append((x, y, r, z, c.t))
    def snake_(I, q, t):
        x, y = one.hand(0); B_ = [(x - 2 + q[i * 3] + (1.6 * math.sin(t * .5 - i) if 4 < i < 8 else 0), y + q[i * 3 + 1] + (1.4 * math.sin(t * .9 + i * 1.6) if i < 4 else 0), q[i * 3 + 2]) for i in range(9)]; thin_snake(I.pen(0, 0), B_, q[27], q[28], 1.1)
    def rest(a, t):                                  # what lives on each while he waits
        if one.look and L1.k <= 0: I = Ink(); x, y = one.x + 8, one.y + 4; thin_snake(I, [(x + i * 4.4, y + 2.6 * math.sin(t * .28 - i * .95), (1.4, 2, 3, 3.4, 3.4, 3)[i]) for i in range(6)], 0, .1, .62); I.stamp(a, c.lit)
        if L2.k <= 0: x, y = two.hand(0); u = t % 14; drops(a, c.lit, ((x + 1, min(two.y, y + 2 + u * u * .16), 1.8, 90),)) if u < 10 else None; blot(a, x + 3, two.y + 2, 5, 3)
        if L3.k <= 0: alive_(a, six, t, c.lit)
    L1 = Live(c, one, snake_, flatten(FLAT), 57, 22, 96, 2); L1.fn = snake_
    def arm_(I, q, t): x, y = two.x + 8, two.y - 14; o = 1.3 * math.sin(t * .22) * q[5]; grasp(I.pen(0, 0), (x - 8, y + 1), (x + q[0], y + q[1]), (x + q[2] + o, y + q[3] + o * .5), q[4], 12)
    PRAY, OPEN_, SHUT, HOIST = (7, -5, 30, -42, 1.1, 1), (9, -2, 40, -30, -.35, 0), (11, 0, 43, -20, .78, 0), (8, -4, 44, -38, .84, 0); L2 = Live(c, two, arm_, PRAY, two.y + 1, two.x + 8, two.x + 60, 4); keep = {}
    def tiger_(I, q, t):
        X, Y = six.x + q[0], six.y + q[1]; Q = I.pen(X, Y, .76, 1, q[2]); half(Q, tuple(q[3:6]), tuple(q[6:9]), q[9], tuple(q[10:13])); keep['seal'] = I.at(-10, -3); e, m = I.at(-40, -5), I.at(-58, -6); I.sweep(m[0] + 10, m[0] - 26, 3, 1.1, -8); hx, hy = six.x - 4, six.y - 12; hairs(I.pen(0, 0), [(hx, hy + 2), (hx - 6, hy - 9), (hx + 1, (hy + m[1]) / 2 - 11), (m[0], m[1]), e], ((-7, .2, 1, 1.6), (-4, .05, 1, 2.2), (-1, 0, 1, 2.4), (2, .06, 1, 1.6), (6, .24, 1, 2.4), (10, .4, 1, 1.6)), 3, .8, cut=.2)
    #      shoulder  turn near paw      far paw      gape head
    LOW, WIND, UP, LAND, SUNK, EAT = (25, -23, 2, 30, 27, 4, 41, 23, 4, .1, -3, 12, 12), (23, -21, 7, 28, 20, 8, 46, 17, 6, .25, -3, 11, 4), (45, -45, -17, 46, 6, -22, 58, -12, -30, 1, 0, -2, 4), (44, -39, 10, 36, 27, 20, 45, 8, 30, 1, 6, -4, 16), (43, -36, 11, 33, 25, 12, 42, 10, 34, .75, 9, 2, 24), (43, -34, 10, 34, 25, 12, 41, 11, 34, .6, 10, 6, 28)
    L3 = Live(c, six, tiger_, LOW, six.y + 2, six.x + 12, six.x + 80, 6); L3.seal = lambda: keep['seal']; c.back.append(rest)
    def crab_at(f, x, y, turn, up): f.x, f.lift, f.turn = x, max(0, up), turn
    def act1():
        yield from one.keep(7, G); keys.say('1: thin ink, it bites once'); keys.tap('light'); yield from L1.to(5, k=.5, pose=P['jab'].but(sink=0)); L1.k = 1; yield from L1.to(6, flatten(COCK), 'both', pose=G.but(lean=-.2, near=(-2, -11))); yield from L1.to(3, flatten([(u - (3 if i > 4 else 0), v - (2 if i > 5 else 0), w) for i, (u, v, w) in enumerate(COCK[:9])] + [8, .5])); one.gust = (.9, .5)
        yield from L1.to(2, flatten(BITE), 'into', pose=P['cross'].but(lean=.4, sink=0), go=2); f1.hit(.6, stun=99, scrap=False); f1.stunned = 999; spot(f1.x + 5, f1.y + 5, 5, 4); x0 = f1.x; c.lay(lambda a, k: splat(a, c.lit, f1.x + 4, f1.y - 16, (7, 10, 12)[k], 3, -30, 60, 6), 3); c.shake(2); yield from L1.to(3)
        def shook(i): L1.q[27] = 26 + 9 * math.sin(i * 1.5); crab_at(f1, x0 - 3 + 2 * math.sin(i * 1.5), 0, 12 * math.sin(i * 1.5), min(6, i * 1.5))
        yield from L1.to(5, flatten(HOLD), fn=lambda i: crab_at(f1, x0 - i * .7, 0, 3 * i, i * 1.4)); yield from L1.to(13, fn=shook); f1.grip = None; f1.vx = .3; f1.vu = .4; yield from L1.to(8, flatten(FLAT), 'both'); f1.turn = 0; L1.k = .5; yield from L1.to(6, k=0, pose=G); yield from one.settle(6); yield from one.stand(200)
    def act2():
        yield from two.keep(28, G); keys.say('2: an arm that shuts and holds'); keys.tap('light'); two.gust = (.2, .9); yield from L2.to(3, k=.34, pose=P['crouch'].but(sink=2)); yield from L2.to(5, k=1, pose=G.but(near=(3, -15), lean=-.2)); two.flare = .4; yield from L2.to(6); yield from L2.to(4, (5, -7, 25, -45, .95, 0)); two.gust = (.8, .8)
        yield from L2.to(2, OPEN_, 'out', pose=P['cross'].but(near=(9, -14), lean=.3, sink=0), go=2); yield from L2.to(1, SHUT, 'line'); f2.hit(.1, stun=99, scrap=False); f2.stunned = 999; spot(f2.x + 4, f2.y + 4, 8, 3); x0 = f2.x; c.shake(4); c.lay(lambda a, k: splat(a, c.lit, x0 + 6, f2.y - 12, (8, 13, 15, 10)[k], 5, -40, 70, 8), 4); c.turf(x0, f2.y, 5, 2); yield from L2.to(3)
        yield from L2.to(7, HOIST, 'both', fn=lambda i: crab_at(f2, x0 - 8 * EASE['both']((i + 1) / 7), 0, -24 * (i + 1) / 7, 18 * EASE['both']((i + 1) / 7))); two.flare = 0
        def squeeze(i): L2.q[4] = .84 + .1 * max(0, math.sin(i * .7)); crab_at(f2, x0 - 8 + (i % 2) * (math.sin(i * .7) > 0), 0, -24 + 16 * math.sin(i * 1.7), 18 + i % 2)
        yield from L2.to(11, fn=squeeze); yield from L2.to(4, (9, -2, 45, -33, -.1, 0)); f2.grip = None; f2.vx = .7; f2.vu = -.2; yield from L2.to(4, PRAY); yield from L2.to(8, k=0, pose=G); f2.turn = 0; yield from two.settle(6); yield from two.stand(200)
    def act3():
        yield from six.keep(86, six.rest, lambda i: setattr(six, 'gust', (.12 * math.sin(i * .2), .2 * abs(math.sin(i * .1))))); keys.say('3: out of his skin, a tiger'); keys.press('light', 3); six.gust = (-.6, 1); six.flare = .5; yield from L3.to(3, k=.34, pose=P['crouch'].but(sink=2)); keys.stage(1); c.shake(2); yield from L3.to(6, k=1, pose=G.but(lean=-.1)); keys.stage(2)
        yield from L3.to(6, WIND, 'out', pose=P['wind'].but(sink=2)); keys.stage(3); yield from L3.to(2); keys.let('light'); six.flare = 1; six.gust = (.3, 1.4); c.dust(six.x + 30, six.y, 6, -1); c.turf(six.x + 34, six.y, 6, 2.6); yield from L3.to(5, UP, 'out', pose=P['cross'].but(lean=.2, sink=-1, near=(9, -16))); yield from L3.to(2)
        yield from L3.to(2, LAND, 'into', pose=P['cross'].but(lean=.45, sink=0), go=3); own = big_.cell; big_.down = 0.0; big_.cell = lambda: kneel(own(), big_.down, -.25) if big_.down else own(); big_.hit(1.0, stun=99, scrap=False); big_.stunned = 999; big_.z = 2000; spot(big_.x + 2, big_.y + 5, 14, 6); c.shake(10); c.turf(big_.x - 8, big_.y, 14, 3.6); c.stop = max(c.stop, 3)
        c.lay(lambda a, k: splat(a, c.lit, big_.x, big_.y - 24, (12, 20, 24, 18, 10)[k], 4, -40, 80, 11), 5); [c.dust(six.x + 60 + 12 * i, six.y + 4, 6, 1) for i in range(3)]
        yield from L3.to(4, SUNK, 'out', fn=lambda i: (setattr(big_, 'down', (i + 1) / 4), setattr(big_, 'x', big_.x + 1))); yield from L3.to(6, EAT, 'both')
        def worry(i): L3.q[12] = 28 + 7 * math.sin(i * .9); L3.q[10] = 10 + 2 * math.sin(i * .9); big_.lean = .1 * math.sin(i * .9 - .4); six.gust = (.3 * math.sin(i * .8), .8 - i * .02); six.flare = max(.3, 1 - i * .04)
        yield from L3.to(17, fn=worry); big_.lean = 0; yield from L3.to(4, (46, -25, 4, 36, 24, 4, 50, 20, 4, .1, 4, 8, 8)); six.flare = .2; yield from L3.to(8, k=0, pose=G); six.flare = 0; yield from six.settle(6); yield from six.stand(200)
    def off():                                       # who stands where it will land runs
        for _ in range(82): yield
        for _ in range(14): w1.y += 2.2; w1.x -= .6; yield
        w1.hidden = True; yield
    keys.say('ink on his arms, and it is awake'); return c.film(act1(), act2(), act3(), off(), n=170)
foe, splat = B.foe, B.splat
if __name__ == '__main__':                           # one beast is born, a frame a cell: 9 frames out, 5 back
    ks = [.12, .23, .34, .45, .56, .67, .78, .89, 1, 1, .8, .55, .34, .15]; I0 = Ink(); tiger(I0.pen(112, 58, .8)); I0.rim(); g0 = nums(Air(3).sc.ground); o = Image.new('RGB', (5 * W, 3 * H))
    for i, k in enumerate(ks): a = g0.copy(); I = Ink(); I.p = lift(I0.p.copy(), k, 86, 40, 170, 6); I.stamp(a); o.paste(Image.fromarray(PAL[a]), (i % 5 * W, i // 5 * H))
    o.save(f'{OUT}/beasts/lift.png')
