# w_held.py: The Held Ball on The Mane: the twelve key pictures (SHAPES) and the look clip (SCENES). a: At the Hip, b: Raised, c: In the Palm.
# w_held_him.py: him, the cupped hands and the ball in five stages | w_held_show.py: the look clip | w_held_look.py: the small light | w_held_art.py: the elements
from w_held_play import *
from w_held_show import look, look_all
from w_held_a import a_rule, a_fight
from w_held_b import b_rule, b_fight
from w_held_c import c_rule, c_fight
# ---- a, At the Hip
def scrap(c, foes, way=1, wait=22):                  # they are broken already when the picture is taken: their parts lie where they fell
    for f, p in foes: f.wreck(p, 11, way)
    c.dark = c.want
def a_birth():
    c = Air(seed=31); me = Holder(c, 96, 84, 3); x, y = 96, 84; me.ball = 5; cr = crab(c, 150, 90); bg = big(c, 180, 82); c.dark = c.want = 1.35; c.lamp['b'] = lambda: (*me.ballat(), 54)
    def back(a, t): inrush(a, c.lit, *me.ballat(), t, 13, 50, 15)
    def front(a, t): [stone(a, c.lit, n, x + dx, y - up) for dx, up, n in ((-40, 8, 1), (-27, 30, 2), (22, 26, 3), (-4, 43, 0), (31, 4, 4), (-46, 24, 4), (36, 38, 2))]
    c.back.append(back); c.front.append(front)
    def go(): yield from me.play(Key(HIP, 6)); yield from me.keep(20, fn=lambda i: setattr(me, 'gust', (.5, .25)))
    return c.film(go(), n=24)
def a_peak():
    c = Air(seed=32); me = Holder(c, 24, 91, 3); y = 91; f = [crab(c, 122, 90), big(c, 168, 95)]; c.dark = c.want = 1.15; hx, hy = 112, 58; c.lamp['h'] = (hx + 14, hy, 112); c.lamp['p'] = (34, 83, 30)
    def back(a, t):
        px, py = me.palms(); laid(a, 60, 200, y + 1, 18, 5); strands(a, c.lit, px + 6, hx - 16, py, 13, t, 1, lambda q: (hy - py) * q ** 1.6); shell(a, c.lit, hx, hy, 34, 1, t, part='heart')
    c.back.append(back); c.front.append(lambda a, t: shell(a, c.lit, hx, hy, 34, 1, t, part='plates'))
    def go():
        f[0].turn = 38; f[0].lift = 24; f[0].grip = f[1].grip = True; f[1].lean = .35; [setattr(q, 'z', 2000) or setattr(q, 'stunned', 99) for q in f]; yield from me.play(Key(LUNGE, 3)); yield from me.keep(20, fn=lambda i: setattr(me, 'gust', (-1.4, .5)))
    return c.film(go(), n=16)
def a_end():
    c = Air(seed=33); me = Holder(c, 26, 82, 3); y = 82; me.p = LUNGE; c.want = .4; c.lamp['h'] = (128, 74, 90); f = [(crab(c, 124, 100), 1.0), (big(c, 166, 62), 1.0)]
    def back(a, t): laid(a, 56, 196, y + 1, 26, 5, BOW); turned(a, c.lit, line_(62, 190, y + 2, BOW), 3, 10, 4, .3)
    def front(a, t): [shell(a, c.lit, x, y_, r, 0, t, 4, 1, 'plates', (i,), True) for x, y_, r, i in ((114, 66, 26, 0), (156, 112, 24, 2), (176, 60, 24, 5), (84, 98, 20, 7), (192, 100, 20, 10))]
    c.back.append(back); c.back.append(front)
    def go(): scrap(c, f); yield from me.keep(40)
    return c.film(go(), n=34)
# ---- b, Raised
def b_birth():
    c = Air(seed=41); me = Holder(c, 104, 100, 3); x, y = 104, 100; bg = big(c, 180, 99); c.dark = c.want = .8; c.lamp['b'] = (x, 52, 60); H_ = ((38, 97, 24, 9), (64, 107, 17, 7), (148, 105, 20, 8), (24, 76, 16, 6), (170, 72, 15, 6))
    def back(a, t): pits(a, c.lit, H_)
    def front(a, t):
        for i, (px, py, w, h) in enumerate(H_):       # out of its hole, up, in
            for e in range(3): k = min(.84, (.14 + .3 * e + .07 * i) % 1); X, Y = lerp(px, x, k ** 1.5), lerp(py - 5, 54, k ** .75) - 10 * math.sin(k * math.pi); block(a, c.lit, X, Y, 15 - 5 * k, 14 - 4 * k, (-1 if px < x else 1) * (12 + 60 * k) + i * 9, i * 7 + e, (x, 54), e != 1, 2)
        clump(a, c.lit, x, 52, 24, 16, t, 1, 5, size=12); slate(a, c, me, 27)
    c.back.append(back); c.front.append(front)
    def go(): yield from me.play(Key(BEAR, 5)); yield from me.keep(20, fn=lambda i: setattr(me, 'gust', (0, .9)))
    return c.film(go(), n=16)
def b_peak():
    c = Air(seed=42); me = Holder(c, 84, 109, 3); x, y = 84, 109; bg = big(c, 178, 107); cr = crab(c, 152, 110); c.dark = c.want = 1.0; c.lamp['b'] = (x, 78, 70)
    def back(a, t): d = np.hypot((XX - x) / 70, (YY - y - 1) / 9) + (noise(XX / 6, YY / 3, 3) - .5) * .4; m = d < 1; a[m] = DIM[a[m]]; a[m & (np.hypot((XX - x) / 22, (YY - y - 1) / 5) < 1)] = N['l']
    def front(a, t): clump(a, c.lit, x, 42, 66, 37, t, 1, 3, WRECKS, round_=True); slate(a, c, me, 30); [stone(a, c.lit, n, x + dx, y - up) for dx, up, n in ((-40, 14, 1), (34, 12, 3), (-24, 8, 2), (50, 20, 4), (-54, 22, 3))]
    c.back.append(back); c.front.append(front)
    def go(): yield from me.play(Key(BEAR.but(sink=0), 5)); yield from me.keep(20, fn=lambda i: setattr(me, 'gust', (0, .8)))
    return c.film(go(), n=16)
def b_end():
    c = Air(seed=43); me = Holder(c, 30, 84, 3); x, y = 30, 84; c.dark = c.want = .55; c.lamp['b'] = (148, 74, 74)
    def back(a, t): pits(a, c.lit, ((50, 58, 24, 9), (78, 104, 22, 8), (18, 106, 18, 7), (62, 80, 14, 5), (94, 72, 16, 6)))
    def front(a, t): heap(a, c.lit, 142, 78, t); clump(a, c.lit, 142, 72, 36, 22, t, 1, 8, ((False, .55, .2, 170), (False, -.5, -.5, 70)), .42, 14, True); print_(a, c.lit, wreck_px(True, 250), 96, 86)
    c.back.append(back); c.front.append(front)
    def go(): yield from me.play(Key(HURL, 4)); yield from me.keep(20)
    return c.film(go(), n=14)
# ---- c, In the Palm
def c_birth():
    c = Air(seed=51); me = Holder(c, 74, 84, 3); x, y = 74, 84; me.p = CARRY; cr = crab(c, 148, 88); c.dark = c.want = 1.1; at = lambda: (me.hand(0)[0] + 10, me.hand(0)[1]); c.lamp['b'] = lambda: (*at(), 52)
    def back(a, t): bx, by = at(); whorl(a, bx + 2, y + 5, 10, 34, 130, .42); laid(a, bx + 6, bx + 34, y + 4, 12, 6)
    def front(a, t): bx, by = at(); vanes(a, c.lit, bx, by, 24, t * .35, 5, .8, 6, turn_=1.9); ball(a, c.lit, bx, by, 7.5, t * 2, 4, .5); [block(a, c.lit, bx + dx, by + dy, w, w, g + t * 4, w, (bx, by), 'g', 2) for dx, dy, w, g in ((24, -20, 7, -30), (-12, -27, 6, 40), (31, 9, 5, -60))]
    c.back.append(back); c.front.append(front)
    def go(): yield from me.play(Key(CARRY, 4)); yield from me.keep(20, fn=lambda i: setattr(me, 'gust', (-.8, .4)))
    return c.film(go(), n=14)
def c_peak():
    c = Air(seed=52); me = Holder(c, 78, 82, 3); bg = big(c, 118, 84); c.dark = c.want = 1.2; c.lamp['b'] = (104, 70, 96); X, Y = 112, 70
    def back(a, t): whorl(a, X, Y + 6, 34, 112, 190); vanes(a, c.lit, X, Y, 84, .5, lens=(1, .5, .86, .62, .74), back=True)
    def front(a, t):
        vanes(a, c.lit, X, Y, 84, .5, lens=(1, .5, .86, .62, .74), back=False)
        for i in range(13):                          # clods that fly along the turn, each on its own way out, its tail behind it
            A = i * 2.4 + t * .09; R = 40 + 50 * ((i * .37 + t * .03) % 1); w = (5, 8, 12, 6)[i % 4]; px, py = X + math.cos(A) * R, Y + 2 + math.sin(A) * R * .52
            for e in range(1, 5): B = A - e * .07; trace(a, [(X + math.cos(B) * (R - e), Y + 2 + math.sin(B) * (R - e) * .52)] * 2, 'b' if e < 3 else 'n', max(1, 4 - e), c.lit)
            block(a, c.lit, px, py, w, w * .9, math.degrees(A) + 90 + i * 31, i, (X, Y), 'g', 2)
    c.back.append(back); c.front.append(front)
    def go():
        bg.tint = GLOW; bg.dir = 'left'; bg.lean = -.5; bg.lift = 9; bg.turn = -24; bg.grip = True; bg.z = 2000; bg.stunned = 99; bg.over.append(core); yield from me.play(Key(GIVE, 3)); yield from me.keep(20, fn=lambda i: setattr(me, 'gust', (-1.2, .8)))
    return c.film(go(), n=12)
def c_end():
    c = Air(seed=53); me = Holder(c, 72, 62, 3); c.want = .4; c.lamp['b'] = (104, 64, 80); f = [(big(c, 160, 34), 1.0), (crab(c, 176, 74), .8)]
    def back(a, t): whorl(a, 104, 64, 16, 112, 230); turned(a, c.lit, arcs(104, 64, 7, 118, 1.75, .2), 2, 9, 6, .42, hot=.5)
    c.back.append(back)
    def go(): scrap(c, f); yield from me.keep(40, P['low'].but(sink=1, near=(9, -9), hands=('bear', 'fist')))
    return c.film(go(), n=34)
SHAPES = dict(look_1=(functools.partial(look, 1), 17), look_2=(functools.partial(look, 2), 40), look_3=(functools.partial(look, 3), 52), a_birth=(a_birth, 22), a_peak=(a_peak, 12), a_end=(a_end, 30), b_birth=(b_birth, 14), b_peak=(b_peak, 14), b_end=(b_end, 12), c_birth=(c_birth, 12), c_peak=(c_peak, 10), c_end=(c_end, 30))
SCENES = dict(look=look_all, a_rule=a_rule, a_fight=a_fight, b_rule=b_rule, b_fight=b_fight, c_rule=c_rule, c_fight=c_fight)
