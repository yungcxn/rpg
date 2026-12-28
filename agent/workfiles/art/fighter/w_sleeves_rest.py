# w_sleeves_rest.py: the look, his three levels on one field. 1 one linen sleeve: it cracks at its very end | 2 two dark ones: one for the near foe, one for the far |
# 3 four cloths take him off the grass, one opens and the night falls on the big one. SCENES['look'], SHAPES look_1 to 3 (each alone, the frame of the hit)
from w_sleeves_silk import *
taper = lambda w0, w1: (lambda q: w0 + (w1 - w0) * q ** .8)
def flow(f, a0, a1, u0, u1, d0, d1, amp, per, o, sp=.13):      # a cloth in a slow wind of its own: a wave runs out through it and grows to the hem
    return lambda t: [(f * (a0 + (a1 - a0) * q - 2 * q * S(t * .07 + o)), d0 + (d1 - d0) * q, max(1, u0 + (u1 - u0) * q + amp * min(1, .25 + q) * S(q * per - t * sp + o))) for q in (.0, .14, .28, .42, .56, .7, .85, 1)]
fixed = lambda *q: (lambda t: list(q))
def one(c, x, y, wait=5, rest=200):
    me = Lad(c, x, y, 1, Sleeved(1)); me.p = me.rest = Pose(view='right'); live = flow(1, 9, 38, 7, 7, 3, 9, 6.5, 7.5, 0); A, = wear(c, me, [Silk(me, 1, live, taper(1.8, 5.6), 62, 1, True)]); f = crab(c, x + 64, y + 1, (x + 48, y + 1), 1.0); f.z = 900
    def go():
        keys.say('1: linen, its very end cracks'); yield from me.stand(wait); me.calm = False; A.to(fixed((-3, -3, 17), (-10, -5, 24), (-20, -5, 25), (-28, -4, 18), (-27, 0, 8), (-19, 2, 5)), 8, .4, over=False); me.gust = (.6, .3); yield from me.play(Key(P['wind'].but(far=(5, -14)), 8, -2, 'both')); f.way = None
        keys.tap('light'); A.to(lambda t: [(17, 0, 12), (24, 0, 17), (31, 0, 12), (39, 0, 9), (f.x - x - 9, 0, 9)], 5, .6, 15, nib=70, over=True, soft_=.16); me.gust = (-1.4, .4); p = P['jab'].but(far=(12, -11)); yield from me.play(Key(p, 2, 4, 'snap'), Key(p, 3))
        X, Y = A.screen(); crack(c, X + 6, Y - 1, 15, 0, 8, 4); spray(c, X, Y, 8, 1, 2.2, -.5, 2.4); struck(f, 1.1, 4.2, 26, 60); c.shake(3); c.stop = 2; grass_cut(c, X, me.y, 7); me.marks.append((X, 2, 15, 300, 60, 1.6)); yield from me.keep(5, p)
        A.to(fixed((15, 1, 7), (22, 2, 1.5), (29, 5, 5), (36, 7, 1), (43, 9, 1)), 9, .3, 5, nib=62); yield from me.keep(9, p.but(lean=.15)); A.to(live, 26, .5, 5); f.stunned = 12; f.way, f.speed = (x + 74, -30), 1.3; yield from me.settle(10); yield from me.stand(rest)
    return go()
def two(c, x, y, wait=38, rest=200):
    me = Lad(c, x, y, 2, Sleeved(2)); me.p = me.rest = Pose(view='down'); sw = lambda t, o: .5 + .5 * S(t * .05 + o); l = lambda t: flow(-1, 9, 31, 8, 6 + 22 * sw(t, 0), 2, 4, 6, 6.5, 0, .11)(t); r = lambda t: flow(1, 9, 30, 8, 6 + 24 * sw(t, 2.6), 3, 6, 6, 7, 2.6, .12)(t); A, B = wear(c, me, [Silk(me, 0, l, taper(1.8, 6.2), 292, 1, True), Silk(me, 1, r, taper(1.8, 6.2), 68, 2, True)])
    f, g = crab(c, x - 62, y + 3, (x - 30, y + 3), .7), crab(c, x + 64, y - 1, (x + 50, y - 1), .3); f.dir = 'right'; f.z = g.z = 900
    def go():
        yield from me.stand(wait); keys.say('2: one end near, one end far'); me.calm = False; A.to(fixed((3, 6, 12), (12, 9, 7), (19, 5, 10), (22, -2, 18), (15, -6, 27)), 10, .4, nib=112, over=False); B.to(fixed((-4, 7, 13), (-14, 8, 16), (-22, 3, 22), (-22, -4, 32), (-12, -7, 38)), 10, .4, over=False); w_ = P['clap'].but(view='down', sink=3, near=(3, -8), far=(-3, -11), hands='fist', feet=((-5, 0), (5, 0))); me.gust = (0, .6); yield from me.play(Key(w_, 10, how='both')); f.way = g.way = None
        keys.tap('light'); p = P['wide'].but(sink=0, near=(-11, -9), far=(11, -15), hands='fist', feet=((-6, 0), (7, 0)))
        A.to(lambda t: [(-15, 3, 5), (-20, 6, 2), (f.x - x + 4, 8, 2), (f.x - x - 8, 7, 5), (f.x - x - 13, 5, 12)], 4, .5, 8, nib=100, over=True, soft_=.16); B.to(lambda t: [(16, 0, 24), (25, 0, 33), (36, 0, 34), (45, 0, 26), (g.x - x - 1, 0, 13)], 6, .5, 8, nib=40, over=True, soft_=.16); me.gust = (0, 1.6); me.flare = .5; me.smear = 'nf'; yield from me.play(Key(p, 2, how='snap'), Key(p, 2)); me.smear = ''
        X, Y = f.x, f.y - 5; struck(f, .35, 5.0, -24, 70); crack(c, X - 6, Y + 1, 10, math.pi, 6, 6); grass_cut(c, X, y, 8, -1); me.marks.append((x, 0, 33, 120, 230, 2.4)); c.shake(3); yield from me.keep(2, p)
        X, Y = B.screen(); g.sq = .5; struck(g, 1.4, 0, 0, 70); crack(c, X, Y + 1, 17, .9, 9, 4); spray(c, X, Y, 12, 3, 3, -1.2, 2.8); grass_cut(c, X, y, 7); me.marks.append((X, 2, 17, 290, 80, 2.2)); c.shake(5); c.stop = 3; yield from me.keep(6, p); 
        f.wreck(1.5, 8, -1); g.wreck(1.6, 9, 1); me.flare = 0; A.to(l, 26, .5, 6, nib=292); B.to(r, 28, .5, 6, nib=68); yield from me.keep(6, p); yield from me.settle(12); yield from me.stand(rest)
    return go()
UP_ = Pose(view='down', sink=0, near=(-9, -13), far=(9, -8), feet=((-3, 0), (3, -2)))
def three(c, x, y, wait=70, rest=200):
    me = Lad(c, x, y, 3, Sleeved(3)); me.p = me.rest = Pose(view='down'); G = [flow(-1, 8, 27, 6, 4, 6, 15, 3, 7, 1, .11), flow(1, 8, 45, 15, 31, -3, -3, 6, 6.5, 2.2, .1), flow(1, 9, 36, 9, 15, -2, -2, 5, 6.5, .4, .1), flow(1, 9, 42, 5, 3, 5, 12, 3, 7, 4, .11)]; W0 = (6, 6.8, 5, 6.4); NB = (284, 64, 70, 76); HN = (0, 1, 0, 1)
    T = wear(c, me, [Silk(me, HN[i], G[i], taper(2, W0[i]), NB[i], i + 1, i in (0, 3), .07) for i in range(4)]); f = big(c, x - 66, y + 6, (x - 44, y + 5), .45); f.z = 1100; st = dict(out=0.0, fall=0.0, stand=1.0, back=0.0, kick=None, on=False, dusk=0.0, horn=None, hx=0)
    def dusk(a, t):
        if st['dusk'] > .05: under_night(a, f.x, f.y + 1, 46, 17, st['dusk'])
        if st['horn'] is not None and st['stand'] < .3: lay_cell(a, c.lit, horn(-62), f.x + 4, f.y + 3)
    def night_(a, t):
        if st['on']: hx, hy = me.hand(0); sheet(a, c.lit, y, (hx, y - hy), f.x, (f.y - y) / TILT, t, st['out'], st['fall'], st['stand'], st['back'], st['kick'])
    c.back.insert(0, dusk); c.front.append(night_)
    def to(n, **k):
        a = {q: st[q] for q in k}
        def g(_, i):
            for q, v in k.items(): st[q] = lerp(a[q], v, ease(min(1, (i + 1) / n)))
        c.lay(g, n)
    def rise(h, n, p, fn=None):
        l0, p0 = me.lift, me.p
        for i in range(n): q = ease((i + 1) / n); me.lift = lerp(l0, h, q); me.p = p0.mix(p, q); fn(i) if fn else None; yield
    def go():
        yield from me.stand(wait); keys.say('3: four cloths and a night'); keys.press('heavy', 3); me.calm = False; c.want = .5; keys.stage(1)
        T[1].to(lambda t: [(14, -2, me.lift + 18), (20, -3, me.lift + 27 + S(t * .12)), (28, -4, me.lift + 28 - 2 * S(t * .12)), (34, -4, me.lift + 20), (38, -4, me.lift + 10 + 3 * S(t * .12 - 1))], 14, .4, 4, taper(2, 6.4), 70, False); T[3].to(lambda t: [(14, 2, me.lift + 12), (24, 4, me.lift + 6), (27, 6, me.lift * .5 + 3), (22, 8, 3), (30, 9, 1)], 12, .4, 4, taper(3, 7.4), 30, True)
        T[2].to(lambda t: [(-10, 4, me.lift + 6), (-15, 8, me.lift * .8), (-9, 12, me.lift * .4 + 2), (-13, 16, 2), (-22, 17, 1)], 12, .4, 4, taper(3, 7), 330, True); yield from me.play(Key(P['crouch'].but(view='down', sink=3, near=(-7, -5), far=(8, -5)), 6, how='both')); c.turf(x + 25, y + 5, 5, 1.8); c.turf(x - 18, y + 9, 5, 1.8); me.marks += [(x, 2, 30, 20, 160, 2)]
        keys.stage(2); me.gust = (0, -1.2); T[0].off = True; st['on'] = True; st['out'] = .14; f.z = 900; to(19, out=1.0); to(20, dusk=.9); yield from rise(27, 13, UP_.but(near=(-8, -19))); keys.stage(3); f.way = None; c.want = .8; me.flare = .5; yield from me.keep(9, UP_.but(near=(-9, -20)), lambda i: setattr(me, 'gust', (.2, .6)))
        keys.let('heavy'); to(4, fall=1.0, dusk=1.12); me.gust = (.8, 1.4); me.flare = 1; d_ = UP_.but(near=(-11, -7), lean=-.15); yield from me.play(Key(d_, 3, how='snap', lift=27))
        f.hidden = True; f.stunned = 99; c.shake(8); c.stop = 3; spray(c, f.x, f.y - 14, 24, 5, 6); c.turf(f.x, f.y + 6, 9, 2.8); c.ringout(f.x, f.y, 66, 10, 'g'); me.marks += [(f.x, 5, 44, 20, 170, 3), (f.x, 5, 42, 190, 330, 2.4)]
        def kicks(i):
            b = i % 7; s = (-17, 15, -15)[i // 7 % 3]; st['kick'] = (s, 5, (24, 30, 23, 15)[b]) if b < 4 and i < 19 else None
            if b == 1 and i < 19: c.shake(2); c.dust(f.x + 2 * s, f.y + 6, 4, 1)
            if i == 18: to(6, stand=.04); st['horn'] = 1
            if i == 24: c.dust(f.x, f.y + 6, 7, 1); c.shake(3)
        yield from me.keep(25, d_, kicks); to(9, back=.86, dusk=.62); spray(c, f.x, f.y - 4, 16, 9, 3.4, -1.57, 2.6); c.want = .3; me.flare = 0; me.gust = (1.2, .8); yield from me.play(Key(UP_.but(near=(-6, -17)), 9, how='both')); T[0].off = False; T[0].p = None; st['on'] = False; T[0].goal = fixed((-10, 0, 40), (-20, 1, 36), (-27, 3, 27), (-25, 4, 18)); keys.say('3: only its horn is left'); yield
        [T[i].to(G[i], 24, .5, 5, taper(2, W0[i]), NB[i], i in (0, 3), .07) for i in range(4)]; c.want = 0; yield from rise(0, 12, Pose(view='down', sink=2, near=(-7, -7), far=(8, -7), feet=((-4, 0), (4, 0)))); c.dust(x, y, 4, 1); yield from me.settle(6); yield from me.stand(rest)
    return go()
def look_clip(): c = Air(seed=5); q = [one(c, 34, 40), two(c, 45, 98), three(c, 160, 80)]; keys.say('1: linen, its very end cracks'); return c.film(*q, n=170)
def look_still(lv): c = Air(seed=5); return c.film({1: one, 2: two, 3: three}[lv](c, (76, 104, 128)[lv - 1], 84), n=120)
