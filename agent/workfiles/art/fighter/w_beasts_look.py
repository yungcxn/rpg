# w_beasts_look.py: SCENES['look'], the three of The Ink Beasts on one field, each strikes once in turn. lift(): how any beast comes and goes, a stroke
# runs over the grass, rises column after column and is the beast. Grown: a beast of numbers that never leaves his fist (w_beasts_born.py draws the three)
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
class Grown:                                         # a beast that never leaves his fist: fn(I, x, y, q, t, g), g how far it has come out. to(): eased to other numbers in n frames, me plays pose meanwhile
    def __init__(s, c, me, fn, q, n=1, g=0.0): s.c, s.me, s.fn, s.q, s.n, s.g = c, me, fn, np.array(q, float), n, g; c.front.append(s.draw)
    def draw(s, a, t):
        if s.g <= 0: return
        I = Ink(); x, y = s.me.hand(s.n); r = s.fn(I, x, y, s.q, t, s.g); I.rim(); I.stamp(a, s.c.lit); r and s.g > .95 and seal(a, *r, 1, s.c.lit)
    def to(s, n, q=None, how='both', g=None, pose=None, go=0, fn=None):
        a, g0 = s.q, s.g; b = a if q is None else np.array(q, float); m = s.me.play(Key(pose, n, go)) if pose else s.me.keep(n)
        for i in range(n): u = (i + 1) / n; s.q = a + (b - a) * EASE[how](u); s.g = g0 if g is None else g0 + (g - g0) * EASE[how](u); next(m, None); fn(i) if fn else None; yield
def look():
    from w_beasts_touch import prick, rake, fling, slit; import w_beasts_born as N
    c = Air(seed=27); lad = lambda x, y, l, g=None: Lad(c, x, y, l, g or B.Inked(l)); one, two, six = lad(14, 50, 1, N.Wound(B.Inked(1))), lad(12, 103, 2), lad(110, 91, 3); G = P['guard'].but(sink=0)
    for m in (one, two, six): m.p = G; m.calm = False
    f1, f2, big_ = foe(c, 90, 50), foe(c, 79, 103), foe(c, 187, 94, True); w1 = B.wary(c, 160, 110, 'left', 1)
    for f in (f1, f2, big_): f.stunned = 0; f.dir = 'left'; f.over = []
    spots = []; c.back.append(lambda a, t: [blot(a, x, y, r * min(1, (t - t0 + 1) / 4), z, max(0, min(.62, (t - t0 - 26) / 60))) for x, y, r, z, t0 in spots]); spot = lambda x, y, r, z: spots.append((x, y, r, z, c.t))
    L1 = Grown(c, one, lambda I, x, y, q, t, g: N.out_snake(I, x, y, q, t), N.ON_ARM, 1, 1.0); L2 = Grown(c, two, lambda I, x, y, q, t, g: (N.mantid(I.pen(x, y), q, g, .7 * math.sin(t * .22)), None)[1], N.PRAY, 1); L3 = Grown(c, six, lambda I, x, y, q, t, g: N.out_tiger(I, half, x, y, q, g), N.T0, 1)
    def rest(a, t):                                  # his ink drips while no beast is out
        if L2.g <= 0: x, y = two.hand(1); u = t % 14; drops(a, c.lit, ((x + 1, min(two.y, y + 2 + u * u * .16), 1.8, 90),)) if u < 10 else None
    c.back.append(rest)
    def grip(f, x, y, turn): f.x, f.lift, f.turn = x, max(0, f.y - 8 - y), turn
    def stay(L, n, fn=None):
        for i in range(n): fn(i) if fn else None; yield from L.to(1)
    def rests(m):
        yield from m.keep(1, G); m.calm = True
        while True: yield
    def act1():
        yield from L1.to(6); keys.say('1: thin ink, it bites once'); keys.tap('light'); yield from L1.to(6, N.S_UP, 'both', pose=G.but(lean=-.2, near=(-2, -11))); yield from L1.to(3, N.S_UP + np.array([0] * 12 + [-2, 0, 0] * 5 + [-8, .3])); one.gust = (.9, .5)
        x, y = 14 + 2 + 11, 50 - 9; yield from L1.to(2, N.reach_(N.S_IN, f1.x - x, f1.y - 9 - y), 'into', pose=P['jab'].but(lean=.3, sink=0), go=2); f1.hit(0, stun=99, scrap=False); f1.stunned = 999; f1.grip = True; spot(f1.x + 5, f1.y + 5, 5, 4); prick(c, f1.x + 3, f1.y - 9, 10); c.shake(2); yield from L1.to(3); x0, y0 = f1.x, f1.y
        tip = lambda: (one.hand(1)[0] + N.fang_(L1.q)[0], one.hand(1)[1] + N.fang_(L1.q)[1])
        yield from L1.to(6, N.S_AT, fn=lambda i: grip(f1, tip()[0], tip()[1] + 1, 3 * i))
        def shook(i): L1.q[27] = 24 + 9 * math.sin(i * 1.5); L1.q[25] = -17 + 1.5 * math.sin(i * 1.5); grip(f1, tip()[0], tip()[1] + 1, 15 + 10 * math.sin(i * 1.5)); i % 4 == 1 and fling(c, f1.x, f1.y - f1.lift - 9, 1 if i % 8 == 1 else -1, i, 6)
        yield from stay(L1, 13, shook); f1.grip = None; f1.vx = .9; f1.vu = .4; yield from L1.to(4, N.S_UP, 'out'); f1.turn = 0; yield from L1.to(10, N.ON_ARM, 'both', pose=G); yield from rests(one)
    def act2():
        yield from two.keep(24, G); keys.say('2: a mantis, it holds and eats'); keys.tap('light'); two.gust = (.2, .9); yield from two.play(Key(P['wind'].but(sink=2), 3, how='both')); yield from L2.to(9, g=1, how='out', pose=P['jab'].but(sink=0, lean=.15, far=(9, -11))); two.flare = .4; yield from L2.to(7); yield from L2.to(5, N.COCK_); two.gust = (.8, .8)
        yield from L2.to(2, N.REACH, 'into', pose=P['jab'].but(lean=.3, sink=0), go=2); f2.hit(0, stun=99, scrap=False); f2.stunned = 999; f2.grip = True; x0 = f2.x; spot(x0 + 4, f2.y + 3, 8, 3); c.shake(4); slit(c, x0 - 11, f2.y - 18, x0 + 10, f2.y - 2); c.turf(x0, f2.y, 5, 2); yield from L2.to(3)
        def lifted(i): u = EASE['both']((i + 1) / 8); x, y = two.hand(1); grip(f2, x0 + (x + N.GRIP[0] - x0) * u, f2.y - 8 + (y + N.GRIP[1] - f2.y + 8) * u, 20 * u)
        yield from L2.to(8, N.HOLDS, 'both', fn=lifted); two.flare = 0
        def eats(i): u = .5 + .5 * math.sin(i * .75); L2.q = N.HOLDS + (N.EATS_ - N.HOLDS) * u; x, y = two.hand(1); grip(f2, x + N.GRIP[0] + (i % 2) * (u > .8), y + N.GRIP[1], 20 + 3 * u); i % 9 == 2 and drops_(f2.x - 2, f2.y - f2.lift + 1)
        def drops_(x, y): c.lay(lambda a, k: drops(a, c.lit, ((x, min(103, y + k * k * .35), 1.8, 90), (x + 5, min(103, y - 2 + k * k * .3), 1.2, 90))), 14)
        yield from stay(L2, 66, eats); f2.grip = None; f2.vx = -.1; f2.vu = 0; yield from L2.to(6, N.PRAY, 'both'); f2.turn = 0; yield from L2.to(9, g=0, how='into', pose=G); yield from rests(two)
    def act3():
        def looks(i): k = i % 40; L3.g = .3 * math.sin(math.pi * k / 26) if 3 < k < 26 else 0; L3.q = N.T0.copy(); L3.q[9] = .1 + .7 * (12 < k < 20)      # at rest it puts its nose out of his fist
        yield from six.keep(78, G, looks); L3.g = 0; L3.q = N.T0.copy(); keys.say('3: out of his fist, a tiger'); keys.press('light', 3); six.gust = (-.6, 1); six.flare = .5; yield from six.play(Key(P['wind'].but(sink=2), 4, how='both')); yield from L3.to(4, (N.T0 + N.T_LOW) / 2, 'out', g=.42, pose=P['jab'].but(sink=1)); keys.stage(1); c.shake(2); yield from L3.to(2); yield from L3.to(4, N.T_LOW, 'out', g=.75); keys.stage(2); c.shake(2); yield from L3.to(2)
        yield from L3.to(4, N.T_ROAR, 'out', g=1, pose=P['jab'].but(sink=2, lean=.1)); keys.stage(3); yield from stay(L3, 5, lambda i: (L3.q.__setitem__(12, -4 + 2 * (i % 2)), setattr(six, 'gust', (-.5, 1.2)))); keys.let('light'); six.flare = 1; six.gust = (.3, 1.4); c.dust(six.x + 30, six.y, 6, -1); c.turf(six.x + 34, six.y, 6, 2.6); yield from L3.to(5, N.T_UP, 'out', pose=P['jab'].but(lean=.1, sink=-1, far=(10, -14))); yield from L3.to(1)
        x, y = six.x + 3 + 11, six.y - 9; L_ = N.paws_(N.T_LAND, big_.x - 6 - x, big_.y - 17 - y); yield from L3.to(2, L_, 'into', pose=P['jab'].but(lean=.45, sink=0), go=3); own = big_.cell; big_.down = 0.0; big_.cell = lambda: kneel(own(), big_.down, -.25) if big_.down else own(); big_.hit(.4, stun=99, scrap=False); big_.stunned = 999; spot(big_.x - 4, big_.y + 5, 14, 6); c.shake(10); c.turf(big_.x - 8, big_.y, 14, 3.6); c.stop = max(c.stop, 3)
        rake(c, big_.x - 3, big_.y - 17, 1, 1.5); c.lay(lambda a, k: splat(a, c.lit, big_.x, big_.y - 20, (12, 20, 24, 18, 10)[k], 4, -40, 80, 11), 5, back=True); [c.dust(six.x + 60 + 12 * i, six.y + 4, 6, 1) for i in range(3)]
        E_ = N.T_EAT.copy(); E_[:2] = L_[:2] + (0, 5); yield from L3.to(4, (L_ + E_) / 2, 'out', fn=lambda i: setattr(big_, 'down', (i + 1) / 4)); yield from L3.to(5, E_, 'both')
        def worry(i): L3.q[12] = 28 + 7 * math.sin(i * .9); L3.q[10] = 10 + 2 * math.sin(i * .9); big_.lean = .1 * math.sin(i * .9 - .4); i % 5 == 2 and fling(c, big_.x, big_.y - 14, 1 if i % 2 else -1, i, 11); six.gust = (.3 * math.sin(i * .8), .8 - i * .02); six.flare = max(.3, 1 - i * .04)
        yield from stay(L3, 17, worry); big_.lean = 0; six.flare = .2; B_ = N.T_LOW.copy(); B_[:2] = E_[:2] - (6, 0); yield from L3.to(4, B_); yield from L3.to(8, N.T0, 'into', g=0, pose=G); six.flare = 0; yield from rests(six)
    def off():                                       # who stands where it will land runs
        for _ in range(72): yield
        for _ in range(14): w1.y += 2.2; w1.x -= .6; yield
        w1.hidden = True; yield
    keys.say('ink on his arms, and it is awake'); return c.film(act1(), act2(), act3(), off(), n=170)
foe, splat = B.foe, B.splat
if __name__ == '__main__':                           # one beast is born, a frame a cell: 9 frames out, 5 back
    ks = [.12, .23, .34, .45, .56, .67, .78, .89, 1, 1, .8, .55, .34, .15]; I0 = Ink(); tiger(I0.pen(112, 58, .8)); I0.rim(); g0 = nums(Air(3).sc.ground); o = Image.new('RGB', (5 * W, 3 * H))
    for i, k in enumerate(ks): a = g0.copy(); I = Ink(); I.p = lift(I0.p.copy(), k, 86, 40, 170, 6); I.stamp(a); o.paste(Image.fromarray(PAL[a]), (i % 5 * W, i // 5 * H))
    o.save(f'{OUT}/beasts/lift.png')
