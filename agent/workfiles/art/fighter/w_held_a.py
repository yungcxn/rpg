# w_held_a.py: At the Hip in motion. the ball in five stages at his side, let go it flies; the heavy closes both palms and the shell bursts on the foe;
# held, the same load is a stream that he bends, and it pushes him back over the field.
from w_held_play import *
from w_held_show import sent, smash, gone_
from w_held_c import Groove
from types import SimpleNamespace as NS
def stream_(c, me, end, w=13, n=50, seed=1, bend=None, grow=7):      # out of his palms: end() where it goes (x, y); it runs there in grow frames, tears off at its root when he shuts his hands
    s = NS(off=None, ball=True); f = me.f
    def g(a, k):
        px, py = me.palms(); px += 6 * f; x1, y1 = end(); q = EASE['out'](min(1, (k + 1) / grow)); X = lerp(px, x1, q); b = bend() if bend else 0; dy = y1 - py; bow = lambda v: dy * (v * q) ** 1.6 + b * np.sin(np.pi * np.clip(v * q, 0, 1)); out = 0 if s.off is None else (c.t - s.off + 1) / 10
        if out >= 1: c.back.remove(s.d); return
        x0 = lerp(px, X, max(0, out) ** 1.3 * .9); v0 = (x0 - px) / ((X - px) or 1); b2 = (lambda v: bow(v0 + (1 - v0) * v)) if out else bow
        faded(a, c.lit, out * .6, seed, lambda b_: strands(b_, c.lit, x0, X, py, w * (1 + .12 * math.sin(c.t * .9)) * (1 - .4 * max(0, out)), c.t * 1.3, f, b2, seed))
        if s.off is None and s.ball: fray(a, c.lit, X, py + float(bow(np.float64(1.0))), w, c.t, f, seed)
    s.d = c.lay(g, back=True); s.stop = lambda: setattr(s, 'off', c.t); return s
def fray(a, lit, x, y, w, t, f, seed):               # its head: it breaks open on what it meets, bent splinters thrown back round a small white middle, never a ball
    for i in range(9):
        k = (t * .17 + i * .618) % 1; A = (-1 if i % 2 else 1) * (.35 + 1.9 * hash_(i, int(t * .17 + i * .618), seed)); r0, r1 = w * (.2 + .7 * k), w * (.65 + 1.05 * k); q = [(x + f * math.cos(A + e * .12) * lerp(r0, r1, e / 4) + f * 3, y + math.sin(A + e * .12) * lerp(r0, r1, e / 4)) for e in range(5)]
        trace(a, [(u, v + 1) for u, v in q], 'n', 2 if k < .5 else 1, lit); trace(a, q, 'y' if k > .4 else 'W', 2 if k < .5 else 1, lit); trace(a, q[3:], 'b', 1, lit)
    d = np.hypot((XX - x) / 1.2, YY - y) / (w * .55) + .7 * (noise(XX / 3 - t * f, YY / 3, seed) - .5); lay_(a, lit, d < 1, steps(1 - d, 'yW', (.22,)), 'b')
def a_rule():
    c = Air(seed=61); me = Holder(c, 42, 86, 2); y = 86; bg = big(c, 122, 86); ld = Load(c, me, most=3); c.front.append(lambda a, t: None); pl = Plough(c, line_(62, 150, y + 1, lambda q: 0 * q), 2, 7, 4, .35, lambda a, k: laid(a, 58, 60 + 94 * k, y + 1, 13, 5))
    def go():
        keys.say('hold light: the ball loads'); yield from me.stand(6); keys.press('light', 3); yield from me.play(Key(HIP, 5, how='both')); yield from ld.fill((12, 13, 13))
        keys.say('let go: it flies'); keys.let('light'); yield from let_go(c, me, size=17); me.ball = 0; ld.off(1); swoosh(c, me, 2); px, py = me.palms()
        c.go(ball_()); yield from recoil(c, me, 5, 12); yield from me.keep(4); yield from walk_to(me, 46, 64, 1.9); me.dir = 'right'; yield from me.settle(5)
        keys.say('only a tap: a chip'); keys.tap('light'); yield from me.play(Key(P['wind'].but(near=(-5, -9), hands=('palm', 'palm')), 5, how='both')); me.smear = 'n'; me.p = PALM1; me.gust = (-1.2, 0); yield from chip_()
        me.smear = ''; yield from me.keep(6); yield from me.settle(9); yield from me.stand(60)
    def chip_(): chip(c, me, 3, bg.x - 9 - me.hand(0)[0] - 6, 10, lambda x, y_: (pop(c, x, y_, 7, 2), struck(bg, 1.6, size=.6, stun=8), setattr(bg, 'lean', -.12), c.go(at_(6, lambda: setattr(bg, 'lean', 0)))), 2); yield
    def ball_():
        px, py = me.palms(); px += 8
        def push(x, y_, q):
            if x > bg.x - 16: bg.x = min(158, x + 16); bg.grip = True; bg.stunned = 20; bg.lean = .3; bg.shake = True; c.burst('turf', bg.x, y, 1, 2, 1.6, 180, 60, lift=1.6, shape='leaf', life=24, glow=False)
            pl.k = max(pl.k, (x - 62) / 88)
        yield from flown(c, px, 136, py, 70, 9.5, 19, lambda t: t ** 1.9 if t < .8 else .654 + (1 - (1 - (t - .8) / .2) ** 1.6) * .346, on=push)
        b = Burst(c, 141, 68, y, 21, lie=(2, 7, 10), hold=7); bg.z = 2000; swoosh(c, me, 3); yield from wait_(9); bg.shake = False; bg.grip = None; bg.lean = .14; bg.stunned = 6; bg.z = 0; yield from wait_(6); bg.lean = 0; bg.way = lambda: (132, 64); bg.speed = 1.9
    return c.film(go(), n=128)
CHIP = (PALM1.but(lean=.32, near=(11, -10), far=(-4, -8)), PALM1.but(lean=.4, near=(-3, -8), far=(11, -11), hands=('palm', 'bear')))
def a_fight():
    c = Air(seed=64); me = Holder(c, 50, 86, 3); y = 86; ld = Load(c, me, 3); A, B, C_, D, E_, F_ = (crab(c, x, y_) for x, y_ in ((122, 86), (222, 78), (-12, 88), (246, 94), (232, 58), (246, 107))); bg = big(c, 262, 86); crabs_to(c, me, A, 26, .75)
    n1, n2 = [], []; hit_ = {}
    def chips():
        for i in range(3):
            keys.tap('light'); yield from me.play(Key(CHIP[1 - i % 2].but(lean=.05), 3, how='both')); me.smear = 'f' if i % 2 else 'n'; me.p = CHIP[i % 2]; me.x += 2; me.gust = (-1.4, .2); me.flare = .4; x0, y0 = me.hand(i % 2); last = i == 2
            flare_(c, x0 + 5, y0, 8, 1, 3, i + 2, 1.8, True); c.go(palm_(x0 + 6, y0, i)); yield; me.smear = ''; yield from me.keep(5, fn=lambda j: setattr(me, 'flare', max(0, .3 - .1 * j)))
    def rocked(k):                                   # it goes back on its legs, higher with every palm
        for q in (1, .8, .5, .2, 0): A.lean = .5 * q if k < 2 else 0; A.sq = 1 - .25 * q; yield
    def palm_(x0, y0, i):
        yield from sent(c, x0, A.x - 12, y0, A.y - 9, 3.7, 5, tail=30, seed=i + 2); A.z = 2000; smash(c, A.x - 8, A.y - 9, (17, 20, 27)[i], i + 3); struck(A, (2.2, 2.6, 2.4)[i], up=(1.6, 2.2, 3.6)[i], spin=0 if i < 2 else 14, stun=20 if i < 2 else 60); c.shake(1 + i); c.stop = max(c.stop, i); c.turf(A.x - 5, A.y, 3 + 2 * i, 1.8); c.go(rocked(i)) if i < 2 else c.go(at_(9, lambda: gone_(A, 2.2, 10)))
    def hurt(): me.p = P['hurt'].but(lean=.35, near=HIP.near, far=HIP.far, hands=HIP.hands, front=HIP.front); me.x += 4; me.flare = 1; ld.lose(); c.shake(5); c.stop = 3; star(c, me.x - 8, me.y, 12, .8, 180); hit_['now'] = True; keys.say('a blow costs him a stage')
    def go():
        keys.say('chips, palm after palm'); yield from me.stand(2); yield from chips(); yield from me.keep(2); yield from me.settle(6)
        crabs_to(c, me, C_, 30, 1.1); keys.say('hold: it loads as he walks'); keys.press('light', 5); yield from me.play(Key(HIP, 5, how='both')); yield from ld.fill((9, 9, 9), .4); ld.up(4); c.go(bite(c, me, C_, hurt)); hit_.clear()
        i = 0
        while 'now' not in hit_: yield from ld.stay(1, .45 if i > 4 else 0); i += 1
        p = me.p; yield from me.keep(4); yield from me.play(Key(HIP, 5, how='both')); yield from ld.stay(3)
        me.dir = 'left'; keys.let('light'); keys.tap('heavy'); keys.say('heavy: it bursts on the foe'); me.x -= 2; C_.grip = True; yield from let_go(c, me, LUNGE, 7, 11, 4, 3); me.ball = 0; ld.off(-1); C_.stunned = 99; C_.x = me.x - 27; C_.lift = 7; C_.lean = 0; C_.turn = -30; C_.z = 2000; Burst(c, me.x - 29, 70, 87, 17, -1, 5, 6, (2, 7)); swoosh(c, me, 3); yield
        for i in range(6): C_.x -= 1; C_.turn -= 5; me.gust = (-1.2, .3); yield
        gone(C_, 2.8, 12, -2); yield from me.keep(4); crabs_to(c, me, B, 52, 2.4); crabs_to(c, me, D, 70, 2.4); crabs_to(c, me, bg, 92, 2.1); yield from me.play(Key(P['guard'], 4))
        me.dir = 'right'; keys.press('light', 5); keys.say('again, faster, and let go'); yield from me.play(Key(HIP, 5, how='both')); yield from ld.fill((7, 8, 8, 10)); keys.let('light'); yield from let_go(c, me, size=20); me.ball = 0; ld.off(1); swoosh(c, me, 2); c.go(through()); yield from recoil(c, me, 9, 14); yield from me.play(Key(P['low'], 6, how='both')); yield from me.keep(8)
        crabs_to(c, me, E_, 60, 2.1); crabs_to(c, me, F_, 98, 1.9); keys.press('heavy', 5); keys.say('heavy held: all five stages'); yield from me.play(Key(HIP, 6, how='both')); yield from ld.fill((8, 8, 9, 9)); keys.say('it is as dark as it gets'); ld.up(5); yield from ld.stay(15)
        keys.let('heavy'); keys.say('the stream, the stick bends it'); yield from let_go(c, me, size=26, antic=6, shake=7); me.ball = 0; ld.off(1); c.white(2, 3); yield from beam()
        yield from me.play(Key(P['low'].but(near=(8, -8), far=(7, -7), hands='palm'), 8, how='both')); keys.say('what is left of it'); yield from me.keep(6); yield from me.settle(10); yield from me.stand(40)
    def through():
        px, py = me.palms(); px += 10; pl = Plough(c, line_(px + 8, 166, y + 1, lambda q: 0 * q), 2, 6, 6, .45, lambda a, k: laid(a, px + 6, px + 8 + (162 - px) * k, y + 1, 13, 8)); done = set()
        def on(x, y_, q):
            pl.k = max(pl.k, (x - px - 8) / (158 - px))
            for f in (B, D):
                if f not in done and x > f.x - 10: done.add(f); struck(f, 3.2, -1.6 if f is B else 1.4, 4.4, 60, 14); c.stop = 2; pop(c, f.x, y_, 13, 5); f.z = 2000
            if x > bg.x - 18: bg.grip = True; bg.x = x + 18; bg.lean = .3; bg.shake = True; bg.stunned = 60
        n1.append(pl); yield from flown(c, px, bg.x + 2, py, 68, 12, 17, lambda t: t ** 1.8, on=on, tail=80)
        [gone(f, 2.6, 12, 1) for f in (B, D)]; bg.z = 2000; Burst(c, bg.x - 14, 66, y, 24, 1, 3, 7, (0, 5, 10)); swoosh(c, me, 3); yield from wait_(12); bg.shake = False; bg.lean = .12; bg.z = 0; bg.x = min(bg.x, 168)
        for i in range(16): bg.x += .25; bg.lean = .12 * (1 - i / 16); yield
        bg.lean = 0
    st = NS(on=None, g=())
    def ward(m): q = stroke([(2, -13), (9, -13), (10, -22)], 4, 3, 'sou'); q.update({(8, -23): 's', (9, -24): 's', (10, -24): 's', (11, -23): 'o', (12, -22): 'o'}); return {**{e: 'k' for e in ink(q)}, **q}
    def beam():
        x0 = me.x; tgt = [150.0, 70.0]; bow = [-6.0]; s = stream_(c, me, lambda: tuple(tgt), 13, bend=lambda: bow[0]); pl = Plough(c, line_(62, 190, y + 2, BOW), 3, 9, 4, .3, lambda a, k: laid(a, 56, 58 + 138 * k, y + 1, 24, 5, BOW), 1); c.lamp['beam'] = lambda: ((me.x + tgt[0]) / 2 + 20, 66, 90); bg.grip = True; bg.shake = True; bg.z = 2000; bg.stunned = 99
        def way(i):                                  # up at the one, down at the other, then all of it into the big one
            if i < 9: keys.stick(0, -1) if i == 1 else None; w = (E_.x + 4, 52)
            elif i < 20: keys.stick(0, 1) if i == 9 else None; w = (F_.x + 4, 97)
            else: keys.stick(0, 0) if i == 20 else None; w = (bg.x - 13, 64)
            tgt[0] += (w[0] - tgt[0]) * .34; tgt[1] += (w[1] - tgt[1]) * .34; bow[0] += ((-13 if i < 9 else 13 if i < 20 else -7) - bow[0]) * .25; pl.k = max(pl.k, min(.78, i / 26))
            hx = lerp(me.palms()[0] + 6, tgt[0], EASE['out'](min(1, (i + 1) / 7)))
            for f, v in ((E_, -1.6), (F_, 1.4)):         # on the very frame it touches one
                k = hit_.get(f)
                if k is None and hx > f.x - 19 and abs(tgt[1] - f.y + 9) < 15: hit_[f] = k = i; f.way = None; f.grip = None; struck(f, 3.4, v * .4, 4.6, 80, 16); f.flash = 2; f.z = 2000; pop(c, f.x - 6, f.y - 9, 11, 7); c.stop = 2
                if k is not None and i == k + 9: gone(f, 2.8, 12, 1.4)
            if i >= 20 and tgt[0] > bg.x - 34:       # it takes the stream: thrown back in the body, an arm before its face, its feet tear two grooves
                if not st.on: st.on = [c.t, bg.x]; bg.over.append(ward); c.shake(4); c.dust(bg.x + 8, y, 7, 1); st.g = [Groove(c, bg.x + e, 178 + e, y + o, s_) for e, o, s_ in ((-5, -1, 6), (4, 4, 9))]
                k = c.t - st.on[0]; bg.lean = .46 * EASE['out'](min(1, (k + 1) / 4)) + .03 * (k % 2); v = EASE['out'](min(1, (k + 1) / 15)); bg.x = lerp(st.on[1], 170, v)
                for g_ in st.g: g_.k = (bg.x - st.on[1]) / (178 - st.on[1])
                if k % 2 == 0: c.burst('turf', bg.x + 7, y, 1, 3, 2.2, 0, 70, lift=2, shape='leaf', life=26, glow=False); c.burst('stone', bg.x + 7, y, 1, 1, 2, 0, 60, lift=1.6, shape='chip', rest=30, streak=0, life=30)
        for i in range(54):
            way(i) if i < 34 else None; me.x = x0 - 32 * EASE['out'](min(1, (i + 1) / 46)); me.p = LUNGE.but(sink=2 + (i % 3 == 0), lean=.35 + .05 * math.sin(i * 1.3), feet=((-10 - i % 2, 0), (7, 0))); me.flare = 1; me.gust = (-1.3 - .5 * math.sin(i * .8), .5 + .3 * math.sin(i * 1.1)); me.tremble = i % 2
            if i % 2 == 0 and i < 38: c.burst('turf', me.x - 9, me.y, 1, 3, 2.2, 180, 50, lift=1.8, shape='leaf', rest=20, life=28, glow=False)
            if i == 33: b = Burst(c, bg.x - 14, 60, y + 2, 34, 1, 2, 13, (0, 2, 5, 7, 10)); c.stop = 4; s.ball = False; bg.turn = 14; pl.k = 1
            if i == 33: bg.over.clear()
            if i == 47: gone(bg, 3, 16, 2)
            if i == 44: s.stop()
            yield
        me.tremble = 0; me.flare = 0; c.lamp.pop('beam')
    return c.film(go(), n=380)
