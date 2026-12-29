# w_held_c.py: In the Palm in motion. the ball never leaves his hand till it is inside a foe: Palm a small wheel that stands on his open hand, wound a
# turn by every blow that lands; Wheel the great one in a foe; Drill the way the foe is sent, a spiral ploughed into the field; Whirl the turn in the ground.
from w_held_play import *
READY = CARRY.but(lean=.12, sink=1, near=(8, -9), far=(-3, -7), feet=((-5, 0), (5, 0))); BACK = READY.but(lean=-.12, near=(5, -8), far=(5, -9), feet=((-6, 0), (4, 0))); HIT = READY.but(lean=.42, near=(12, -11), far=(-5, -8), feet=((-8, 0), (6, 0)))
BOTH = READY.but(sink=1, lean=.2, near=(-7, -17), far=(10, -9), hands=('palm', 'bear'), feet=((-7, 0), (6, 0)))
class Palm:                                          # n turns wound: bigger, more arms of light, the grass turns under it; hands: which of his carry one
    def __init__(s, c, me): s.c, s.me, s.n, s.k, s.a, s.hands, s.out, s.hot = c, me, 0, 0.0, 0.0, (0,), 0, 0; c.back.append(s.grass); c.front.append(s.draw); c.lamp['palm'] = lambda: (*s.at(s.hands[0]), 26 + 9 * s.k)
    def at(s, h=0):
        x, y = s.me.hand(h); two = len(s.hands) > 1; d = s.me.f * (-1 if two and h == 0 else 1); return x + d * (5 + 1.1 * s.k + (1.5 * s.k if two and h else 0)), y - (3 + .6 * s.k if two and h == 0 else .5)
    def wind(s, n):
        s.n = n; s.hot = 5; x, y = s.at(s.hands[-1]); flare_(s.c, x, y, 7 + 2 * n, s.me.f, 5, n, 1.0, True); s.c.burst('soul', x, s.me.y, s.me.y - y, 4 + 2 * n, 1.8, life=16)
    def grass(s, a, t):
        s.k += (s.n - s.k) * .3; s.a += .16 + .07 * s.n; s.hot -= 1
        if s.k > .4: [whorl(a, s.at(h)[0], s.me.y + 3, 8, 12 + 9 * s.k, round(26 * s.k), .42, 3 + h) for h in s.hands]
    def draw(s, a, t):
        if s.k < .15: return
        for h in s.hands:
            x, y = s.at(h); r = (2.2 + 1.1 * s.k + (1.5 if s.hot > 2 else 0)) * (.62 if h == 0 and len(s.hands) > 1 else 1); way = 1 if h == 0 else -1
            if s.k > .8: vanes(a, s.c.lit, x, y, (5 + 4.4 * s.k) * (1 if len(s.hands) == 1 else .95 if h else .56), s.a * way, min(5, 2 + round(s.k * .7)), .85, 6 + h, turn_=1.9)
            ball(a, s.c.lit, x, y, r, t * 2 * way, 4, .5)
def wheel(c, at, R, n, back=.5):                     # the great wheel inside a foe: opens in n frames; s.R how far, s.end lets it tear off
    s = type('W', (), {})(); s.k = 0; s.end = None; s.R = R; s.t0 = c.t; lens = (1, .5, .86, .62, .74)
    def part(a, t, b):
        j = t - s.t0; o = 0 if s.end is None else (t - s.end) / 12
        if o >= 1: return
        X, Y = at(); q = EASE['out'](min(1, (j + 1) / n)); faded(a, c.lit, o, 9, lambda v: vanes(v, c.lit, X, Y, s.R * q * (1 + .25 * o), .5 + j * .16, lens=lens, back=b))
    c.back.append(lambda a, t: part(a, t, True)); c.front.append(lambda a, t: part(a, t, False)); c.lamp[f'wheel{c.t}'] = lambda: (*at(), s.R * 1.15 if s.end is None else max(1, s.R * (1 - (c.t - s.end) / 14))); return s
def clods(c, at, r0, r1, n=13, life=None):           # clods that fly along the turn, each on its own way out, its tail behind it
    s = type('C', (), {})(); s.on = True; s.k = 0.0
    def g(a, t):
        s.k += ((1 if s.on else 0) - s.k) * (.14 if s.on else .1); X, Y = at()
        if s.k < .05 and not s.on: return
        for i in range(n):
            big_ = min(1, (s.k * n * 1.06 - i) / 3)
            if big_ <= .15: continue
            A = i * 2.4 + t * .11; R = r0 + (r1 - r0) * ((i * .37 + t * .025) % 1) * (.4 + .6 * s.k); w = (5, 8, 11, 6)[i % 4] * big_; px, py = X + math.cos(A) * R, Y + 2 + math.sin(A) * R * .52
            for e in range(1, 5): B = A - e * .07; trace(a, [(X + math.cos(B) * (R - e), Y + 2 + math.sin(B) * (R - e) * .52)] * 2, 'b' if e < 3 else 'n', max(1, 4 - e), c.lit)
            block(a, c.lit, px, py, w, w * .9, math.degrees(A) + 90 + i * 31, i, (X, Y), 'g', 2)
    c.front.append(g); return s
def turn_in(c, f):                                   # the foe with it inside: glows, turns, off the ground
    f.grip = True; f.z = 2000; f.stunned = 99; f.over.append(core); f.shake = True; f.flash = 1
def turn_out(f): f.tint = None; f.over.clear(); f.shake = False; f.grip = None; f.z = 0
def drilled(c, f, pts, n, plough, on=None, spin=24, lift=8, how='into'):      # f is sent along pts, turning, the ground opens under it
    for i in range(n):
        q = EASE[how]((i + 1) / n); x, y, *_ = pts[min(len(pts) - 1, int(q * (len(pts) - 1)))]; f.x, f.y = x, y + 4; f.lift = lift * (1 - q) + 5; f.turn += spin; plough.k = max(plough.k, q); c.burst('stone', x, y + 3, 2, 2, 2.2, lift=2, shape='chip', rest=16, streak=0, life=24); on(x, y, q) if on else None; yield
class Bored:                                         # the big one with the ball inside: never off its feet. wind 0 loose to 1 tight, how the light lies round its body; yaw how it is turned on its own axis; droop its horn, kneel 0 to 1
    def __init__(s, c, f):
        s.c, s.f, s.wind, s.yaw, s.droop, s.kneel, s.light, s.a = c, f, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0; f.grip = True; f.stunned = 99; f.shake = True; f.flash = 1; f.lift = 0; f.turn = 0; f.tint = None; f.z = 1; f.cell = s.cell; s.side = f.f
    def cell(s):
        f = s.f; q = BANG('walk')[0 if s.kneel < .1 and s.f.shake else 1].px; horn = {(x, y): c for (x, y), c in q.items() if y < -22 or x > 5}; d = round(3 * s.kneel); px = {}
        body = {(x, y + d): c for (x, y), c in q.items() if (x, y) not in horn and y < -5}; px.update(body)
        if s.kneel < .3: px.update({(x, y): c for (x, y), c in q.items() if y >= -6})
        else: px.update({(x - 10, y - 4): c for y, r in enumerate(('..kkkk....kkkk...', '.knnbnkkkknnbnk..', 'knnnnnnnknnnnnnk.', 'kkkkkkkkkkkkkkkk.')) for x, c in enumerate(r) if c != '.'})
        co = math.cos(math.radians(s.yaw)); wide = max(.3, abs(co)) * (1 if co >= 0 else -1); a = math.radians(s.droop); H_ = {}
        for x in range(-24, 25):                     # the horn swings round the neck and sinks
            for y in range(-34, -4):
                u, v = (x + 1) / wide, y + 23 - d - .0; U, V = u * math.cos(a) + v * math.sin(a), -u * math.sin(a) + v * math.cos(a); e = horn.get((round(U) - 1, round(V) - 23))
                if e: H_[x, y] = e
        px.update(H_); px.update(s.coil(d)) if s.light > .05 else None; px = px if s.side > 0 else {(-x, y): c for (x, y), c in px.items()}; q = Cell(px); return bend(q, f.lean) if f.lean else q
    def coil(s, d):                                  # a torn rope of light round it: far off and slow, then close and steep; before it and behind it
        px = {}; n = 150; R = lerp(17, 6.6, s.wind); T = lerp(1.6, 3.6, s.wind); s.a += .22 + .3 * s.wind
        for i in range(n):
            k = i / n; A = k * T * math.tau - s.a; x, y = -1 + math.cos(A) * R * (.75 + .5 * math.sin(k * 3.1)), -19 + d + 13 * k + math.sin(A) * lerp(4, 1.6, s.wind); before = math.sin(A) > -.1
            if soft(i * .16, 5 + s.a, 3) > .32 + .4 * s.light or (not before and abs(x + 1) < 6): continue
            c = 'W' if before and k % .33 < .2 else 'y' if before else 'b'; X, Y = round(x), round(y); px[X, Y] = c; px.setdefault((X, Y + 1), 'b' if before else 'n')
        return px
class Groove:                                        # what one foot that will not lift tears open: earth in a broken line, sods folded out on both lips, a small bank where it stopped. k 0 to 1
    def __init__(s, c, x0, x1, y, seed): s.x0, s.x1, s.y, s.seed, s.k, s.c = x0, x1, y, seed, 0.0, c; c.back.insert(0, s.draw)
    def draw(s, a, t):
        n = round((s.x1 - s.x0) * s.k); f = 1 if n > 0 else -1; put = lambda x, y, c: a.__setitem__((y, x), N[c]) if 0 <= x < W and 0 <= y < H else None
        for i in range(abs(n) + 1):
            x = round(s.x0 + i * f); y = round(s.y + 4.5 * (soft(i * .16, 3, s.seed) - .5) - i * .03); gap = soft(i * .3, 20, s.seed) < .3; w = min(i / 5, .3 + .9 * soft(i * .5, 9, s.seed)); h = hash_(i, 1, s.seed)
            for q in range(-round(w), round(w) + 1): put(x, y + q, 'g' if h < .2 or gap else 'n')
            if hash_(i // 3, 2, s.seed) > .35:       # a sod every few px, laid out and back
                for e in (-1, 1):
                    l = round(.6 + 2.2 * hash_(i // 3, 3 + e, s.seed)); j = i % 3
                    for q in range(max(0, l - j)): put(x - f * q // 2, y + e * (round(w) + 1 + q), 'g' if q < l - j - 1 else 'n' if e > 0 else 'g')
        if abs(n) > 8:
            for j, (dx, dy, z) in enumerate(((6, -1, 4), (9, 1, 5))[:s.seed % 3]): block(a, np.zeros((H, W), bool), s.x0 + n + f * (dx + 5), s.y + dy, z * s.k, z * .8 * s.k, 20 * j - 25, s.seed + j, None, 'g', 1)
def grooves(c, x0, x1, y): return [Groove(c, x0 + e, x1 + e, y + o, 5 + o) for e, o in ((-4, -2), (3, 5))]
def shoved(c, me, b, w, px, n, G, r1=16):            # he leans in, it slides back on its feet, the wheel winds itself round it
    f = b.f; x0, m0, R0 = f.x, me.x, w.R
    for i in range(n):
        q = EASE['out']((i + 1) / n); f.x = x0 + px * me.f * q; me.x = m0 + px * me.f * q; b.wind = q; w.R = lerp(R0, r1, max(0, (i - 3) / (n - 4)) ** .8); f.lean = -.22 * math.sin(min(1, (i + 1) / 5) * math.pi / 2) * (1 - .5 * q); me.p = GIVE.but(sink=2 + i % 4 // 2, lean=.62, feet=((-11 + i % 4, 0), (5 - i % 4 // 2, 0))); me.gust = (-1.2, .7); me.flare = 1; me.tremble = i % 2
        for g in G: g.k = max(g.k, q)
        if i % 2 == 0 and i < n * .8: c.burst('turf', f.x + 6 * me.f, f.y, 1, 3, 2, 0 if me.f > 0 else 180, 60, lift=2, shape='leaf', life=26, glow=False); c.burst('stone', f.x + 6 * me.f, f.y, 1, 1, 1.8, lift=1.6, shape='chip', rest=30, streak=0, life=34)
        yield
    me.tremble = 0
def kneels(c, b, slow=1):                            # horn first, then the knees; the light runs out of it
    f = b.f
    for i in range(6 * slow): q = (i + 1) / (6 * slow); b.droop = 48 * EASE['both'](q); f.lean = lerp(f.lean, .12, .3); yield
    f.shake = False
    for i in range(5): b.kneel = (i + 1) / 5; f.lean = lerp(f.lean, 0, .4); b.light = 1 - .12 * i; yield
    f.lean = 0; c.shake(5); c.turf(f.x, f.y, 7, 2); c.dust(f.x - 7, f.y, 6, -1); c.dust(f.x + 7, f.y, 6, 1); c.burst('soul', f.x, f.y, 11, 12, 1.8, life=24)
    for i in range(10): b.light = max(0, .45 - .05 * i); b.droop = 48 + 5 * math.sin(i * .9) * (1 - i / 10); yield
    b.light = 0
def give(c, me, pose=GIVE, go=6):                    # drawn back, then the palm goes in: two frames
    yield from me.play(Key(BACK, 4, -2, 'out')); a = me.p; me.calm = False; me.smear = 'nf'; me.gust = (-1.4, .2); me.p = a.mix(pose, .6).but(hands=pose.hands, front=pose.front); me.x += go * .6 * me.f; yield
    me.p = pose; me.x += go * .4 * me.f; me.gust = (-2.2, .6); me.flare = 1
def c_rule():
    c = Air(seed=81); me = Holder(c, 36, 82, 2); y = 82; bg = big(c, 116, 82); pm = Palm(c, me); 
    def go():
        keys.say('hold light: it stays in hand'); yield from me.stand(6); keys.press('light', 3); me.ball = 1; yield from me.play(Key(READY, 5, how='both'))
        for n in (1, 2, 3): pm.wind(n); keys.stage(n); c.want = .22 * n; yield from me.keep(7, fn=lambda i: setattr(me, 'gust', (-.2, .3)))
        yield from me.go(38, 2.7, True, CARRY); keys.let('light'); keys.tap('light'); keys.say('the next palm puts it in him'); yield from give(c, me); me.x = 86; bg.dir = 'left'; B_ = Bored(c, bg); pm.n = 0; pm.k = 0; swoosh(c, me, 4); c.shake(4); w = wheel(c, lambda: (bg.x - 1, bg.y - 13), 46, 4); star(c, bg.x - 9, bg.y, 13, .8, 0); yield
        me.smear = ''; yield from me.keep(3); G = grooves(c, 114, 146, y); c.back.append(lambda a, t: whorl(a, bg.x, y, 9, 10 + 24 * B_.wind, round(80 * B_.wind), .42)); keys.say('it turns in him, shoves him off'); yield from shoved(c, me, B_, w, 32, 20, G); w.end = c.t; c.want = 0; c.go(kneels(c, B_)); keys.say('and brings him to his knees')
        yield from me.play(Key(P['low'].but(near=(9, -9), hands=('bear', 'fist')), 7, -10, 'both')); yield from me.keep(8)
        keys.say('empty, it is only a palm'); yield from me.go(bg.x - 25 - me.x, 1.6) if bg.x - 25 - me.x > 2 else wait_(1); keys.tap('light'); yield from me.play(Key(BACK, 4)); me.smear = 'n'; me.p = HIT; me.x += 2; me.gust = (-1, 0); star(c, bg.x - 9, bg.y, 10, .4, 0); bg.lean = -.06; B_.droop = 40; yield; me.smear = ''; yield from me.keep(3); bg.lean = 0; B_.droop = 48; yield from me.keep(2); yield from me.settle(7); yield from me.stand(40)
    return c.film(go(), n=130)
def c_fight():
    c = Air(seed=84); me = Holder(c, 16, 80, 3); y = 80; A, B, C_, D, E_, F_, G = (crab(c, *q) for q in ((62, 80), (138, 78), (158, 92), (182, 72), (232, 82), (240, 98), (-14, 84))); bg = big(c, 236, 74); pm = Palm(c, me); st = NS(big=False, spun=[], whirl=0.0, at=(104, 82), sp=0.0, old=None, down=False)
    for f in (B, C_, D): f.way = lambda f=f: (f.x - 2, f.y) if f.x > {B: 110, C_: 129, D: 146}[f] else None; f.speed = .3
    def strike(f, n, last):                          # an open palm: what lands winds the ball
        keys.tap('light'); yield from me.play(Key(BACK, 3, 0, 'out')); me.smear = 'n'; me.p = HIT; me.x = f.x - 25; me.gust = (-1.3, .2); struck(f, 2.6 if not last else 3.4, 0, 0 if not last else 4, 20, 0 if not last else 15, .8); pm.wind(n); c.want = .15 * n; swoosh(c, me, 2); yield
        me.smear = ''; yield from me.keep(4)
        if last: c.go(at_(7, lambda: gone(f, 2.6, 12, 1.4)))
    def grass_(a, t):                                # the turn he struck into the ground: it goes on, and draws in who is near
        if st.old: whorl(a, *st.old, 56, 100, 150, .45, 3)
        if st.whirl <= .02: return
        X, Y = st.at; st.old = st.at; k = min(1, st.whirl); st.sp += .22; torn_(a, X, Y, k, st.sp)
    ARC = ((.2, 26, .9, 3.2), (2.5, 31, .7, 2.6), (4.3, 38, .8, 3.4), (1.3, 47, .62, 3.0), (3.4, 55, .55, 3.6), (5.6, 52, .5, 2.8), (.4, 66, .42, 3.4), (2.2, 73, .36, 3.0), (4.7, 74, .4, 3.4), (3.0, 86, .26, 2.6))
    def torn_(a, X, Y, k, sp):                       # broken arcs of turf, none closed, each its own way out; at the head of each a sod stands up
        dx, dy = XX - X, (YY - Y) / .45; r = np.hypot(dx, dy) + 1e-6; th = np.arctan2(dy, dx); S = []; whorl(a, X, Y, 16, 24 + 66 * k, round(90 * k), .45, 7)
        for i, (A, R, L, w) in enumerate(ARC):
            g = min(1, max(0, k * 1.5 - R / 150))
            if g <= .05: continue
            head = A + sp * 26 / R * .5; o = (head - th) % math.tau; u = o / (L * g); Rk = R * (.86 + .14 * g) + 9 * o; h = w * 2.3 * g * np.sin(np.pi * np.clip(1 - u * .96, 0, 1) ** .5) * (.6 + .8 * noise(o * R / 6, np.full_like(r, i * 3.0), 5)); m = (u < 1) & (np.abs(r - Rk) < h); lip = (u < 1) & (r - Rk > h - 3.4) & (r - Rk < h + 2.6) & (h > .8); a[lip] = N['g']; a[m & ~lip] = N['n']; a[m & (r - Rk < -h * .35)] = N['k']; a[np.roll(lip, -1, 0) & ~lip & ~m & (hash_(XX.astype(int) // 2, 3, i) > .4)] = N['n']; S.append((Y + math.sin(head) * R * .45, X + math.cos(head) * R, (9, 7, 11)[i % 3] * g, head, i))
        for y_, x_, z, h_, i in sorted(S):
            if z > 3 and i % 5 not in (1, 3) and math.hypot(x_ - me.x, (y_ - me.y) * 2) > 20: block(a, c.lit, x_, y_ - z * .45, z * .85, z * 1.15, 16 * math.cos(h_) + 7 * (i % 3 - 1), i * 5 + 2, None, True, 2)
    c.back.append(grass_)
    def go():
        keys.say('close in: palms wind the ball'); me.ball = 1; pm.wind(1); yield from walk_to(me, 37, y, 2.7, READY)
        for n in (2, 3, 4): yield from strike(A, n, n == 4)
        keys.say('hold light: he runs with it'); keys.press('light', 5); keys.stage(4); yield from me.play(Key(READY, 4, how='both')); yield from walk_to(me, 78, B.y, 2.2, CARRY); keys.let('light'); keys.tap('light'); keys.say('given: through all of them'); B.way = None; yield from give(c, me); me.x = B.x - 27
        n = pm.n; pm.n = 0; pm.k = 0; turn_in(c, B); B.turn = -20; pop(c, B.x - 6, 66, 15, 4); c.stop = 4; c.shake(4); w = wheel(c, lambda: (B.x, B.y - 10 - B.lift), 44, 4); yield
        for i in range(7): me.x += .6; B.x += .6; B.lift = min(6, i * 2); B.turn += 13; me.gust = (-1.3, .6); yield
        w.end = c.t; pts = [(B.x + 54 * k, B.y - 3 + 13 * math.sin(k * math.tau * 1.15) * (.5 + .5 * k), k, 26 * math.cos(k * math.tau * 1.15)) for k in (i / 119 for i in range(120))]; pl = Plough(c, pts, 2, 5, 9, .4, None, .7, .45); done = set()
        def on(px, py, q):
            for f, v in ((C_, 2.0), (D, -1.6)):
                if f not in done and px > f.x - 9: done.add(f); struck(f, 2.4, v * .5, 4.6, 60, 17); pop(c, f.x, f.y - 9, 12, 6); c.stop = 2; c.go(at_(12, lambda f=f: gone(f, 2.6, 12, 1)))
        c.want = .1; c.go(me.play(Key(P['low'].but(near=(9, -9), hands=('bear', 'fist')), 8, -4, 'both'))); yield from drilled(c, B, pts, 15, pl, on, 38, 5, 'line'); turn_out(B); gone(B, 3, 14, 1); c.shake(5); yield from me.keep(5)
        bg.x, bg.y = 226, 78; bg.way = lambda: (me.x + 74, 78); bg.speed = 2.3; E_.x = 220; E_.way = lambda: (me.x + 36, 84); E_.speed = 2.6; keys.say('it loads again'); keys.press('light', 5); yield from me.play(Key(READY, 4, how='both'))
        for n in (1, 2, 3): pm.wind(n); keys.stage(n); c.want = .15 * n; yield from me.keep(6)
        bg.way = None; c.go(hop()); keys.let('light'); keys.tap('light'); keys.say('a miss puts it out'); yield from give(c, me, go=8); x, y_ = pm.at(); pm.n = 0; yield; me.smear = ''; yield from fizz(x, y_)
        bg.grip = True; x0 = bg.x; x1 = me.x + 21
        for i in range(6): bg.lean = .25 * (i + 1) / 6; yield
        for i in range(3): bg.x = lerp(x0, x1, (i + 1) / 3); bg.lean = -.45 * (i + 1) / 3; yield
        st.g = [Groove(c, x1 + 17 + e, x1 + 4 + e, bg.y + o, s_) for e, o, s_ in ((-4, -1, 6), (7, 4, 9))]; [setattr(g, 'k', 1) for g in st.g]; c.dust(x1 + 8, bg.y, 8, 1); c.burst('turf', x1 + 4, bg.y, 1, 6, 2.2, 180, 60, lift=2, shape='leaf', rest=20, life=26, glow=False)
        keys.say('and he pays for it'); star(c, me.x + 7, me.y, 12, 1.1, 180); c.stop = 4; c.shake(6); me.smear = 'n'; me.p = P['hurt']; me.gust = (-2, .8); me.flare = 1; yield from me.play(Key(P['hurt'].but(lean=-.7, sink=0), 5, -20, 'out', lift=9), Key(P['hurt'].but(sink=3), 5, -12, 'line', lift=0)); bg.grip = None; c.dust(me.x, me.y, 9, -1); c.go(bg_home()); yield from me.keep(6)
        G.way = lambda: (me.x - 30, 84); G.speed = 2.2; F_.x, F_.y = 222, 44; F_.way = lambda: (me.x + 40, 46); F_.speed = 2.9; bg.way = lambda: (152, 77); bg.speed = 1.6
        keys.tap('heavy'); keys.say('heavy: a palm in the ground'); up = P['raise_'].but(near=(4, -21), far=(-4, -8), hands=('bear', 'fist')); pm.wind(3); yield from me.play(Key(READY, 3, how='both'), Key(up, 6, how='out', lift=5)); me.smear = 'n'; me.p = P['crouch'].but(near=(8, -3), hands=('palm', 'fist')); me.lift = 0; me.gust = (0, -2); yield
        me.smear = ''; pm.n = 0; st.at = (me.x + 6, me.y + 2); st.whirl = .25; c.stop = 4; c.shake(5); c.turf(me.x + 8, me.y, 10, 3); flare_(c, me.x + 8, me.y - 3, 20, 1, 6, 4, 1.0, True); c.go(whirl()); c.lamp['whirl'] = lambda: (*st.at, 110 * min(1, st.whirl) + 1); yield; yield; yield
        keys.say('the turn throws him up'); SPIN = P['guard'].but(sink=-1, lean=0, near=(4, -9), far=(6, -10), feet=((-2, -1), (3, -2)), hands='palm')
        for i in range(24):                          # upright, round his own axis, and down palm first
            q = (i + 1) / 24; me.lift = 36 * math.sin(math.pi * q ** .75) if i < 23 else 0; me.calm = False; me.gust = (math.cos(i * 1.5) * 1.3, .8 if i < 14 else 1.6); me.flare = 1
            if i < 18: v = i // 2 % 4; me.dir = 'left' if v == 2 else 'right'; me.p = SPIN.but(view=('right', 'down', 'right', 'up')[v], near=(4, -9) if v % 2 == 0 else (-5, -9), far=(6, -10) if v % 2 == 0 else (5, -9))
            else: me.dir = 'right'; me.p = SPIN.but(lean=.5, near=(8, -3), far=(-5, -13), hands=('palm', 'fist'), feet=((-6, -4), (2, -3))); me.smear = 'n'
            yield
        me.smear = ''; me.lift = 0; me.p = P['crouch'].but(sink=2, near=(9, -1), far=(-7, -13), hands=('fist', 'fist'), feet=((-7, 0), (4, 0))); st.down = True; c.stop = 4; c.shake(8); c.white(2, 4); flare_(c, me.x + 9, me.y - 3, 23, 1, 7, 8, 1.3, True); c.turf(me.x + 8, me.y, 12, 3.2); c.dust(me.x, me.y, 9, 1); c.dust(me.x, me.y, 9, -1); yield from me.keep(9)
        keys.press('heavy', 5); keys.say('heavy held: one in each hand'); pm.hands = (0, 1); yield from me.play(Key(BOTH, 7, -22, how='both')); bg.way = lambda: (152 + 9 * math.sin(c.t * .13), 77); bg.speed = .7
        for n in (1, 2, 3, 4, 5): pm.wind(n); keys.stage(n); c.want = .24 * n; yield from me.keep(6, fn=lambda i: (setattr(me, 'gust', (.6 * math.sin(c.t * .8), .9)), setattr(me, 'flare', 1)), tremble=n > 3)
        me.dir = 'right'; bg.way = None; bg.stunned = 0; yield from walk_to(me, bg.x - 58, bg.y + 1, 3, BOTH.but(lean=.4)); keys.let('heavy'); keys.say('both together, inside him'); yield from me.play(Key(BOTH.but(lean=-.1, sink=2, near=(-9, -15), far=(5, -10)), 4, -2, 'out')); me.calm = False; me.smear = 'nf'; me.p = BOTH.but(lean=.6, near=(2, -12), far=(9, -9), feet=((-10, -2), (6, 0))); me.x += 12; yield
        me.p = GIVE; me.x = bg.x - 33; me.gust = (-2.2, .6); me.flare = 1; pm.n = 0; pm.k = 0; bg.dir = 'left'; B_ = Bored(c, bg); c.want = 1.2; c.stop = 5; c.shake(8); star(c, bg.x - 9, bg.y, 14, 1.3, 0); w = wheel(c, lambda: (bg.x - 3, 65), 84, 5); cl = clods(c, lambda: (bg.x - 3, 65), 44, 94, 9); st.at = (bg.x - 3, 74); yield
        me.smear = ''
        for i in range(32):                          # it turns upright on its own feet, he holds it there
            me.x += .3; bg.x += .3; B_.wind = min(.55, i / 40); B_.yaw += 12 + 34 * min(1, i / 8); bg.lean = .08 * math.sin(i * 1.3); me.p = GIVE.but(sink=2 + (i % 4 > 1), feet=((-10 + i % 5, 0), (5 - i % 5 * .6, 0))); me.gust = (-1.6 - .4 * math.sin(i), .8); me.flare = 1; me.tremble = i % 2; yield
        me.tremble = 0; cl.on = False; keys.say('it winds itself round him'); cx, cy = bg.x - 4, 70; pts = arcs(cx, cy, 14, 100, 1.5, .2); pl = Plough(c, pts, 2, 6, 6, .3, lambda a, k: whorl(a, cx, cy, 14, 20 + 92 * k, round(230 * k)), .6, .28); c.go(me.play(Key(P['low'].but(near=(9, -9), hands=('bear', 'fist')), 9, -6, 'both'))); y0 = B_.yaw
        for i in range(22): q = (i + 1) / 22; w.R = lerp(84, 16, q ** .8); B_.wind = lerp(.55, 1, q); B_.yaw = y0 + (math.ceil(y0 / 360) * 360 + 360 - y0) * EASE['out'](q); pl.k = q; c.shake(2) if i % 5 == 0 else None; yield
        w.end = c.t; c.want = 0; keys.say('and it kneels'); yield from kneels(c, B_); keys.say('the field keeps the turn'); yield from me.keep(4); yield from me.settle(10); yield from me.stand(80)
    def hop():                                       # it sees the palm come and steps aside, a strip of grass between them
        E_.way = None; E_.grip = True; x0, y0 = E_.x, E_.y; yield
        for i in range(6): q = EASE['out']((i + 1) / 6); E_.x, E_.y, E_.lift = x0 + 15 * q, y0 + 19 * q, 22 * q * (1 - q); E_.sq = 1.1 if i < 3 else 1; yield
        E_.lift = 0; E_.sq = .85; c.dust(E_.x, E_.y, 5, 1); yield; yield; E_.sq = 1; E_.grip = None
    def fizz(x, y_):                                 # nothing there: the ball sputters on his palm and falls apart in drops
        c.want = 0; D_ = [[x + random.uniform(-5, 7), y_ + random.uniform(-6, 5), random.uniform(-1.1, 1.7), random.uniform(-1.6, .2), random.choice((2.4, 1.8, 1.2)), i % 4] for i in range(11)]
        def g(a, k):
            for q in D_:
                if k < q[5]: continue
                q[3] += .34; q[0] += q[2]; q[1] += q[3]; q[4] *= .95 if q[1] < me.y else .6
                if q[1] > me.y + 1: q[1] = me.y + 1; q[2] = 0
                m = np.hypot((XX - q[0]) / q[4], (YY - q[1]) / (q[4] * (1.5 if q[1] < me.y else .6))) < 1; lay_(a, c.lit, m, np.where(XX + YY < q[0] + q[1], N['W'], N['b']), 'n')
        c.lay(g, 18)
        for i in range(12): c.puff(x + i * .5, me.y, me.y - y_ + 2 + i, 2.6, 'yyb', 12, vu=.4) if i in (4, 8) else None; me.p = GIVE.but(lean=.55 - .02 * i, sink=2); yield
    def bg_home():
        for i in range(8): bg.lean *= .7; yield
        bg.lean = 0
    def whirl():                                     # it opens, holds, draws them round and in, runs down
        prey = [(f, math.hypot(f.x - st.at[0], (f.y - st.at[1]) / .45), math.atan2((f.y - st.at[1]) / .45, f.x - st.at[0])) for f in (E_, F_, G)]
        cl = clods(c, lambda: (st.at[0], st.at[1] - 8), 52, 96, 11)
        for f, *_ in prey: f.way = None; f.grip = True; f.stunned = 99; f.shake = True
        i = 0; end = 0
        while end < 16:
            end += st.down; st.whirl = min(1, .25 + i * .12) if not end else max(0, 1 - (end - 1) / 15); q = min(1, i / 26); cl.on = i < 22
            for f, r, a_ in prey:
                if f.hidden: continue
                R = lerp(r, 44, q ** 1.6); B_ = a_ + q ** 1.3 * 6; f.x, f.y = st.at[0] + math.cos(B_) * R, st.at[1] + math.sin(B_) * R * .45; f.lift = 12 * math.sin(min(1, q * 1.1) * math.pi) + 2; f.turn = 640 * q * q
                if end == 1: f.flash = 2; f.sq = .7
                if end == 3: f.grip = None; gone(f, 2.8, 12, 0)
            if not end: bg.lean = -.12 * math.sin(i * .5); bg.stunned = 8
            if i % 3 == 0 and not end: c.burst('turf', st.at[0], st.at[1], 1, 3, 3, i * 40, 60, lift=2, shape='leaf', life=30, glow=False)
            i += 1; yield
        bg.lean = 0
    return c.film(go(), n=380)
from types import SimpleNamespace as NS
