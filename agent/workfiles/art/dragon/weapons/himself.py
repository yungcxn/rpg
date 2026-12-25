# himself.py: the change of form, there and back, and the change of the part that leads. himself_fx.py, himself_parts.py
from himself_fx import *
def in_a(L):
    """the seams open: the fire is in the man already"""
    c = Stage(); X, Y = 100, 88; me = Him(c, X, Y, L); me.hidden = True; man = Man(c, X, Y, 'right'); w, h = ((25, 30), (40, 46), (52, 66))[L - 1]; S = (14, 21, 27)
    ways = list(zip(S, COAT['right'])); man.marks.append(split(None, ways)); D, HID, SPARK = 29, 41, 50; line = [70.]; me.post.append(blackened(lambda: line[0])); R = rays(11, 78, 4)
    A = [p for _, q in ways for p in q]; END = SPARK + (20, 26, 30)[L - 1]
    def under(sc, t):                               # behind him
        a = t - D
        if L == 3 and t >= S[2]: turf(sc, R, F.snap(t, S[2], 47), 1.15 * F.ease(t, 30, 50) - 1.6 * F.ease(t, 62, 88) + .1 * math.sin(t * .8), X, Y + 1)
        if L == 1 and SPARK <= t < END + 6: put(c, sc, pall(a, w * 1.1, h * .9, 4, .3, .9 * F.ease(t, SPARK + 2, END + 6), -.5, -4 - .5 * (t - SPARK)), X, Y - 2, z=-1)
        if L > 1 and SPARK <= t < END:
            k = F.heavy(t, SPARK - 1, SPARK + 6); off = F.ease(t, SPARK + 14, END); sway = lambda x: .72 + .5 * red.grain(x / 7, t // 2 * .16, 5)
            put(c, sc, blaze(w, lambda x: (h + 14) * k * sway(x), t, 60, 1.5 * off, lambda x: 46 * off * (.5 + red.grain(x / 5, 1, 7))) if L == 2 else blaze(max(6, round(w * (1 - .8 * off))), lambda x: (h + 14) * k * sway(x) * (1 - .55 * off), t, 60, .5 * off), X, Y - 3, z=-2)
    def before(sc, t):
        a = t - D
        if 0 <= a and t < SPARK + 12:               # the dust that hides him, then what the fire leaves of it
            k = F.snap(t, D - 2, HID); o = pall(a, 6 + (w - 6) * k, 14 + (h - 14) * k, 4 + L, 0, 0, -.15 - .3 * k, -5 * (1 - k) - 2 * (L == 1))
            if t >= SPARK: o = fd.singe(o, (lambda x, up: -w - 10 + (t - SPARK) * 5.4 - x) if L == 1 else (lambda x, up: (t - SPARK) * (7.5 + 2 * L) - 4 - up), 6, 1.4)
            put(c, sc, o, X, Y + 2, z=3)
        if HID - 7 <= t < SPARK + 1: spots and flown(sc, A, spots, lin(t, HID - 7, SPARK - 6), X, Y, 6, 0, F.ease(t, SPARK - 8, SPARK - 4))
        if L > 1 and SPARK + 3 <= t < END: put(c, sc, blaze(round(w * .9), lambda x: (7 + 3 * L) * F.snap(t, SPARK + 3, SPARK + 6) * (1 - F.ease(t, SPARK + 13, END)) * (.4 + 1.1 * red.grain(x / 5, 3, 9)), t, 71, .8 * F.ease(t, SPARK + 13, END), None, 0, (3, 8)), X, Y + 6, z=6)
    spots = []; c.each += [under, before]
    def g():
        strip.say('the man'); yield from wait(S[0]); strip.say('his coat cracks. there is fire in it')
        for i, s in enumerate(S):
            yield from wait(s - c.t); man.live = False; man.act, man.i = 'hurt', i % 2; man.shake = 1; c.jolt = 2 + i; c.burst('ember', X + 1, Y + 1, 9, 5 + 2 * i, 2, 180 * (i % 2), 90, lift=1.2, life=14); c.puff_dust(X - 5 + 8 * (i % 2), Y, 6 + 2 * i, (-1, 1, -1)[i], 1, 16, up=6 - 2 * i); yield from wait(3); man.shake = 0
        man.act = 'roll'; man.i = 0; man.shake = 1; me.calm = False; me.m = {**gait.REST, 'chest': (-2, 3), 'head': (-3, 3), 'wing': -.2, 'hot': 2}; spots[:] = drawn_in_embers(me); yield from wait(HID - c.t); man.hidden = True; strip.say('the dust hides him. the seams move on')
        yield from wait(SPARK - c.t); me.hidden = False; strip.say(('one spark. it burns off him like paper', 'one spark, and he stands in his own fire', 'one spark, and he stands in his own fire')[L - 1]); c.lit(X, Y, 50 + 14 * L, 14)
        if L == 3: c.flash = 1
        c.jolt = 3 + L; c.burst('ember', X + 16, Y + 2, 22, 10 + 4 * L, 3.2, lift=1.8, life=20)
        yield from me.play(Key(dict(chest=(-2, 3), head=(-3, 3), wing=-.2, hot=2), 3, how='both'), Key((dict(chest=(0, -1), head=(1, -2), mane=.4, wing=.5, hot=2, tail=.6), dict(chest=(0, -2), head=(0, -3), wing=1, tail=.8, hot=2, grin=1), dict(chest=(-1, -3), head=(-2, -5), wing=1, fly=1, beat=.8, tail=1, mane=.4, hot=2, grin=1))[L - 1], 4, how='out'))
        for i in range((5, 11, 14)[L - 1]): c.rise_('ember', X, Y + 3, 8, L, w * .8, 1.7, 26); me.m['head'] = (me.m['head'][0] + .1, me.m['head'][1]); me.m['flap'] = 1.5 * math.sin(i * .8); yield
        sear(c, X, Y + 2, w * .85, 8, 70); c.lit(X, Y, 40, 8, 'u'); strip.say(('the light comes back. the dragon', 'the fire tears off. the dragon', 'he draws the fire in. the dragon')[L - 1])
        P = dict(me.m); n = 16
        for i in range(n):
            q = EASE['both']((i + 1) / n); line[0] = lerp(44, -44, q); me.m = {k: tuple(lerp(a, b, q) for a, b in zip(v, gait.REST[k])) if isinstance(v, tuple) else lerp(v, gait.REST[k], q) for k, v in P.items()}; me.m['hot'] = 2; me.m['grin'] = float(q < .4 and L > 1); i % 3 == 0 and c.rise_('uuww', X, Y + 3, 20, 1, w * .6, .5, 30, glow=False); yield
        line[0] = -70; me.settle; me.m = dict(gait.REST); me.calm = True
        if L == 1:                                  # the whelp shakes the soot off
            yield from me.stand(5); me.calm = False
            for i in range(9): j = math.sin(i * 2.1) * (1 - i / 9); me.m = {**gait.REST, 'head': (0, 1 + 2 * j), 'chest': (0, 1), 'mane': .5 * abs(j), 'flap': 3 * j}; i % 2 == 0 and c.rise_('uuww', X + 8, Y + 2, 24, 2, 8, .5, 18, glow=False); yield
            yield from me.settle(5)
        yield from me.stand(24)
    return reel(c, g())
SCENES = dict(in_a=in_a); LEVELS = {n: (2,) for n in ('back_a', 'back_b', 'back_c', 'swap_a', 'swap_b', 'swap_c')}
def led(me, W):
    """W: on 0 or 1, wrist, tips (three), of his left and of his right half; line: how far he is there from the tail on; else only the wings are drawn"""
    keep = {}
    def shape_(o, m, me):
        if W['on']: root = W['root']; o['root'] = root; o['wrist'], *o['tips'] = [add(root, v) for v in W['near']]; o['off_wing'] = [add(root, v, (3, -1)) for v in W['far']]; o['broad'] = W['broad']
    def bare(px, q, p):
        if W['on'] and W['line'] < 40: keep['body'] = dict(px); px.clear(); cloth(px, p.root, p.off_wing[0], p.off_wing[1:], 'wk'); cloth(px, p.root, p.wrist, p.tips, 'rw'); red.wing(px, q, (p.root[0] + 1, p.root[1] - 1), p.off_wing[0], p.off_wing[1:], 5.5 * p.broad, 1, s=1)
    def cloth(px, root, wrist, tips, tone):         # the cape between the blades, hollow at its hem, streaked, holes torn in it
        if W['cloth'] <= .05: return
        k = [(a * red.K[0], b * red.K[1]) for a, b in (root, wrist, *tips)]; r, w, *T = k; low = add((lerp(r[0], T[-1][0], .3), lerp(r[1], T[-1][1], .3)), (0, 3)); P = [r, w, T[0]]; h = .42 + .5 * (1 - W['cloth'])
        for a, b in zip(T, T[1:] + [low]): m = F.mix(a, b, .5); P += [F.mix(a, m, .45 * (1 - h) + .1) if h > .9 else F.mix(m, w, h * .55), F.mix(m, w, h), F.mix(F.mix(b, m, .5), w, h * .5), b]
        o = red.poly(P, tone[0]); ax, ay = w; o = {(x, y): tone[1] if red.grain(math.atan2(y - ay, x - ax) * 7, math.hypot(x - ax, y - ay) / 16, 3) > .55 else c for (x, y), c in o.items() if red.grain(x / 3, y / 3, 8) < .87}; red.lay(px, o)
    def wings_(px, q, p):
        if W['on'] and W['line'] < 40: keep['wings'] = dict(px)
    def whole(px, q, p):
        if W['on'] and W['line'] < 40:
            line = W['line'] * red.K[0]; full = {**keep['body'], **px}; px.clear(); px.update({k: c for k, c in full.items() if k[0] < line - 2}); px.update(keep['wings']); px.update({k: 'o' if (k[0] + k[1]) % 2 else 's' for k, c in full.items() if line - 2 <= k[0] < line and k not in keep['wings'] and c != 'k'})
    me.shapes.append(shape_); me.part('arm', bare); me.part('wing', wings_); me.part('head', whole)
def add(a, *v): return (a[0] + sum(q[0] for q in v), a[1] + sum(q[1] for q in v))
CLOTH = [(-4, 1), (-7, 5), (-6, 7), (-4, 8)], [(1, 1), (-1, 6), (-2, 8), (-1, 8)]                       # his cape as it hangs: wrist and three tips, both halves
OVER = {1: ([(-9, -15), (-22, -20), (-23, -10), (-17, -2)], [(9, -15), (20, -21), (23, -11), (17, -3)]), 2: ([(-12, -23), (-32, -36), (-36, -20), (-29, -6)], [(12, -23), (30, -37), (36, -21), (30, -7)]), 3: ([(-15, -29), (-42, -52), (-50, -31), (-41, -11)], [(15, -29), (40, -53), (50, -32), (42, -12)])}
def in_b(L):
    """the coat tears: his shadow is the dragon before he is"""
    c = Stage(); X, Y = 98, (72, 72, 74)[L - 1]; me = Him(c, X, Y, L); me.hidden = True; me.shadow_ = False; man = Man(c, X, Y, 'right'); man.wide = 0; man.z = 2; W = dict(on=1, root=(-3, -13), near=CLOTH[0], far=CLOTH[1], broad=.5, line=-60, cloth=1.); led(me, W); FALL = 32; RIP = 40; HOLD = 48; BACK = (56, 60, 64)[L - 1]
    ghost = Him(c, X, Y, L); c.acts.remove(ghost); c.me = me; ghost.calm = False; ghost.m = {**gait.REST, 'wing': 1, 'tail': .7, 'head': (0, -2)}; G = ghost.cell().px; ghost.m = dict(gait.REST); G1 = ghost.cell().px; eyes = [p for p, q in G.items() if p[0] > 8 * red.AGE[L][0] and q == ('o', 's', 'W')[L - 1] and p[1] < -22 * red.AGE[L][1]]
    big = 1.22 if L < 3 else 1.3; X1 = max(p[0] for p in G)
    def shade_(sc, t):                              # it stands up behind him on the grass, twice his height, from the tail on; he then grows into it and it sinks to his feet
        k = F.ease(t, 12, 30); gone = F.ease(t, BACK + 6, BACK + 24); r = (13, 16, 19)[L - 1]; tall = lerp(.95 + .03 * math.sin(t * .4), .02, gone); s = set()
        if 0 < k and gone < 1:
            lo = -60 * F.ease(t, 12, 20) - 5; hi = lerp(-6, X1 + 2, F.ease(t, 18, 30)); up = 60 * F.ease(t, 14, 30)
            for x in range(-64, 72):
                for y in range(-66, 1):
                    a, b = math.floor(x / lerp(big, 1, gone) + y * .06 + .5), math.floor(y / big / max(.02, tall) + .5)
                    if lo <= a <= hi and -b <= up and (a, b) in G: s.add((x, y))
        px = {q: 'g' for q in s}; q = max(gone, .45 * (1 - k)); px.update({(x, y): 'g' for x in range(-r, r + 1) for y in range(-3, 5) if (x / r) ** 2 + (y / 3.6) ** 2 <= q})
        if L == 3 and 26 < t < BACK + 8: px.update({(math.floor((x - y * .06) * big) + i, math.floor(y * big * tall) + j): 'os'[t // 5 % 2] if i else 'o' for x, y in eyes for i in (0, 1, 2) for j in (0, 1) if j or i})
        sc.flat(Cell(px, True), X, Y)
    c.each.append(shade_)
    def lead(n, near, far, broad, how='out', root=None):
        a, b, w, r = W['near'], W['far'], W['broad'], W['root']
        for i in range(n): q = EASE[how]((i + 1) / n); W['near'] = [F.mix(u, v, q) for u, v in zip(a, near)]; W['far'] = [F.mix(u, v, q) for u, v in zip(b, far)]; W['broad'] = lerp(w, broad, q); W['root'] = F.mix(r, root or r, q); yield
    def g():
        up, far = OVER[L]; strip.say('the man'); yield from wait(13); strip.say('his shadow stands up behind him, with a tail'); yield from wait(FALL - 3 - c.t)
        man.live = False; man.act, man.i = 'hurt', 0; man.shake = 1; yield from wait(3); man.act, man.i = 'roll', 0; man.shake = 0; strip.say('he falls on his hands'); c.jolt = 3; c.puff_dust(X + 6, Y, 8 + L, 1, 1, 16); c.burst('dirt', X + 6, Y + 1, 1, 6, 1.6, lift=1.6, shape='chip', rest=20, glow=False); man.lift = 1; yield; man.lift = 0
        me.calm = False; me.m = {**gait.REST, 'hot': 1}; me.hidden = False; yield from lead(5, [(-5, -3), (-10, 1), (-9, 4), (-6, 6)], [(2, -3), (-3, 2), (-3, 5), (-2, 7)], .7, 'both')
        strip.say('the cape splits in two' if L > 1 else 'the cape tears to rags'); c.jolt = 3 + L; c.burst('ember', X - 2, Y + 1, 16, 8 + 5 * L, 2.6, lift=1.6, life=18); red_ = [c.bit(X - 2, Y + 1, 18, random.uniform(-2.4, 2.4), random.uniform(-.4, .6), random.uniform(1, 3), .16, 40, 'rrrw', shape='quill', rest=12, glow=False) for _ in range(5 * L)]
        yield from lead(4, [(x * 1.12, y * 1.15) for x, y in up], [(x * 1.12, y * 1.15) for x, y in far], 1.25, 'out'); c.jolt = 2; yield from lead(5, up, far, 1.1, 'both')
        strip.say(('his shadow is bigger than he is', 'the wings fill the shadow', 'the wings fill the shadow')[L - 1]); man.shake = L == 3
        while c.t < BACK: s = math.sin(c.t * .5); W['near'] = [(x - s * i * .5, y + s * i * .9) for i, (x, y) in enumerate(up)]; W['far'] = [(x + s * i * .5, y + s * i * .9) for i, (x, y) in enumerate(far)]; L == 3 and c.t % 2 == 0 and c.rise_('ember', X, Y, 40, 1, 44, -.9, 34); yield
        strip.say('the back comes up, ridge by ridge, into it'); R = [-19, -11, -3, 5, 13]; W['line'] = -28; rest = red.SIDE[L]['rest']; base = rest['root']; U = {**rest, **red.SIDE[L]['up']}; to = [add(v, (-base[0], -base[1])) for v in [rest['wrist'], *rest['tips']]]; near0, far0 = W['near'], W['far']
        for j, x in enumerate(R):
            a = W['line']; h = (j + 1) / 5
            for i in range(3):
                q = EASE['out']((i + 1) / 3); W['line'] = lerp(a, x, q); W['cloth'] = 1 - (j + q) / 5; man.lift = 3 * (j + q) / 2; me.m['chest'] = (0, 6 * (1 - h) - 2 * (i == 0)); me.m['head'] = (-2, 5 * (1 - h)); me.m['hip'] = (0, 2 - 2 * (i == 0)); W['root'] = F.mix((-3, -13), (base[0], base[1] - 2), h); dip = .16 * h; W['near'] = [(lerp(u[0], v[0], dip), lerp(u[1], v[1], dip) + 2.5 * (i == 0) * n) for n, (u, v) in enumerate(zip(near0, to))]; W['far'] = [(u[0] * (1 - dip), u[1] * (1 - dip) + 2.5 * (i == 0) * n) for n, u in enumerate(far0)]; yield
            c.jolt = 2 + (L == 3); top = X + x * red.AGE[L][0]; c.puff_dust(top, Y, 5 + L, -1, 1, 13); c.burst('ember', top, Y + 1, 18 + 2 * j, 3 + 2 * L, 1.8, lift=2, life=14)
        a = W['line']
        for i in range(3): W['line'] = lerp(a, 41, (i + 1) / 3); yield
        man.hidden = True; me.shadow_ = False; strip.say('and he lifts his head'); W['line'] = 60; me.m['hot'] = 2
        n0, f0, r0 = W['near'], W['far'], W['root']
        def fold(k=[0]):
            n = 12; k[0] += 1; q = EASE['both'](min(1, max(0, k[0] - 5) / n)); W['near'] = [F.mix(u, v, q) for u, v in zip(n0, to)]; W['far'] = [F.mix(u, add(v, (4, -1)), q) for u, v in zip(f0, to)]; W['broad'] = lerp(1.1, 1, q); W['root'] = F.mix(r0, base, q)
            if q >= 1: W['on'] = 0
        c.jolt = 2 + L; c.puff_dust(X + 14, Y + 2, 5 + 2 * L, 1, L, 18, 1.); c.puff_dust(X - 16, Y + 2, 5 + 2 * L, -1, L, 18, 1.)
        for v in me.play(Key(dict(chest=(0, -2), head=(-1, -6), grin=1, hot=2, tail=.8, mane=.4), 4), Key(dict(chest=(1, 1), head=(4, 0), grin=1, hot=2, tail=.4, mane=.2), 3, how='into'), Key(dict(chest=(1, 1), head=(4, 1), grin=1, hot=2, tail=.3), (3, 5, 7)[L - 1]), Key(gait.REST, 9, how='both')): fold(); yield
        while W['on']: fold(); yield
        me.shadow_ = False; me.calm = True; yield from me.stand(22)
    return reel(c, g())
SCENES['in_b'] = in_b
JAWS = {1: (11, 12), 2: (11, 13), 3: (12, 14)}      # rows of the open face: down to where the upper jaw goes, from where on the lower
def in_c(L):
    """eaten: the dust of the field is a dragon's head, it shuts on him"""
    c = Stage(); X, Y = 100, 92; me = Him(c, X, Y - 2, L, 'down'); me.hidden = True; man = Man(c, X, Y - 4, 'down'); man.z = 3; line = [70.]; me.post.append(blackened(lambda: line[0])); k = (3, 4, 5)[L - 1]; HD = red.HEADS.get((L, False), (red.FACE, red.ROAR)); rows = HD[1].split(); shut = HD[0].split()
    g4 = lambda r: huge(r, 3 if L == 1 else 4); top, low, face = g4(rows[:JAWS[L][0]]), g4(rows[JAWS[L][1]:]), g4(shut); RISE, OPEN, SNAP = 20, 34, (48, 52, 56)[L - 1]; FALL = SNAP + 12; END = FALL + 22; wid = len(top[0]); lift = (22, 25, 26)[L - 1]
    def dusty(G, x0, y0, seed, eye):                # his own px as dust: streaked downward, frayed at the rim, the eyes stay fire
        o = {}; H_ = len(G)
        for y, r in enumerate(G):
            for x, q in enumerate(r):
                if q == '.': continue
                n = red.grain((x + 3 * math.sin(y * .2)) / 4, y / 11 - c.t * .12, seed)
                rim = G is not low and any(not (0 <= x + a < wid and 0 <= y + b < H_) or G[y + b][x + a] == '.' for a, b in ((2, 0), (-2, 0), (0, -2), (3, 0), (-3, 0)))
                if rim and n > (.62 if q == 'k' else .74): continue
                if rim and q == 'k': q = 'w' if n > .4 else 'k'
                if q in 'sWeo' and y < H_ * .5 and x not in range(round(wid * .44), round(wid * .56)): q = eye
                o[x0 + x, y0 + y] = {'r': 'w' if n > .66 else 'r', 'm': 'w' if n > .35 else 'r', 'w': 'k' if n > .62 else 'w', 'u': 'w', 'j': 'u' if n > .5 else 'w', 'e': eye, 'E': eye}.get(q, q)
        return o
    def horns(px, y0, grow):                        # horns and the mane behind the brow, of dust too
        S = k * .98; H_ = red.FRONT[L]['rest']['horn']
        old = red.K[:]; red.K[:] = 1, 1, 1; torn_ = lambda o, seed: {q: v for q, v in o.items() if red.grain(q[0] / 3, q[1] / 10 + c.t * .05, seed) < .76}
        for s in (1, -1):                           # his frill: blades from the cheeks up to the brow, streaming off as dust
            for i, (a, b, x, y) in enumerate(((3, 9, 9.5, 12), (3.5, 7, 11, 6.5), (3.5, 5, 10.5, 1), (3, 3, 7.5, -4.5), (1, 2, 2.6, -7.5))): sw = .3 * math.sin(c.t * .35 + i); red.lay(px, torn_(red.leaf((s * a * S, y0 + b * S), (s * (a + (x - a) * grow + sw) * S, y0 + (b + (y - b) * grow) * S), 5.4 * S, s * -3, 'rwk', (-.02 if s < 0 else .3, -.8)), 5 + i))
        for s in (1, -1): C = [(s * x * S * (1 if i == 0 else .5 + .42 * grow), y0 + (y if i == 0 else (y - i * 1.6) * (.3 + .9 * grow)) * S, r * S * (.95, .72, .8, .8)[i]) for i, (x, y, r) in enumerate(H_)]; o = red.mass(C, 'rwk' if L < 3 else 'uwk', (-.35 if s < 0 else -.1, -.9)); red.lay(px, {q: ('w' if v in 'ru' and red.grain(q[0] / 5, q[1] / 5, 2) > .6 else v) for q, v in o.items()})
        red.K[:] = old
    def d(sc, t):
        if not RISE <= t < END: return
        up = F.ease(t, RISE, OPEN + 2); biting = F.heavy(t, SNAP - 3, SNAP); wide = up * (1 - biting) * (1 + .06 * math.sin(t * .5)); crumble = F.ease(t, FALL, END - 4); px = {}; x0 = -wid // 2; H1 = len(top)
        eye = 'o' if t < OPEN else 's' if t < SNAP + 4 else 'o' if t < FALL else 'w' if L < 3 else 'W'
        if t < SNAP:
            y0 = round(lerp(26, -H1 - lift * wide + 4, up)); lo = round(lerp(8, -2, up) - 6 * biting); horns(px, y0, up); mouth = {}
            w = wid * .40
            for y in range(y0 + H1 - 10, lo + 9):
                for x in range(-round(w), round(w) + 1):
                    v = (y - y0 - H1) / max(4, lo - y0 - H1); m = abs(x) / w; b = m + .22 * abs(v - .5); n = red.grain(x / 3.5, (y + t * 1.6) / 6, 9); f = math.hypot(x / (w * .62), (y + 11) / (15 + 3 * L)) + (n - .5) * .7 - .35 * F.ease(t, OPEN, OPEN + 8)
                    if b < 1: mouth[x, y] = 'k' if b > .86 else 'w' if b > .74 else 'k' if f > 1 or t < OPEN - 4 else 'w' if f > .85 else 'r' if f > .62 else 'o' if f > .32 else 's'
            put(c, sc, {q: v for q, v in {**px, **mouth, **dusty(top, x0, y0, 3, eye)}.items() if q[1] < 9 - 3 * red.grain(q[0] / 4, t * .3, 6)}, X, Y - 6, z=-3); t < OPEN + 6 and put(c, sc, pall(t - RISE, wid * .8 * F.snap(t, RISE - 2, RISE + 6), 13 * (1 - F.ease(t, OPEN - 4, OPEN + 6)), 6), X, Y - 1, z=-2); jaw = dusty(low, x0, lo - 2, 5, 's'); hem = {q: v for q, v in pall(t, wid * .7 * up, 7, 3, 0, 0, -.2).items()}; put(c, sc, {(x, y): v for (x, y), v in jaw.items() if y < 14 * up}, X, Y, z=9); put(c, sc, hem, X, Y + 9, z=10)
        else:
            jolt = (0, 3, 2, 1)[t - SNAP] if t - SNAP < 4 else 0; y0 = -len(face) + 6 + jolt; o = {}; horns(o, y0, 1); o.update(dusty(face, x0, y0, 3, eye)); hi = min(y for _, y in o)
            if L == 3 and t > SNAP + 4:             # it cannot hold him: the fire stands behind the teeth, then it burns from within
                f = (t - FALL) * 6.2; o = {(x, y): ('s' if v == 'k' and red.grain(x / 3, y / 5 + t * .2, 2) < .3 + .05 * (t - SNAP) and abs(x) < wid * .27 and y > y0 + len(face) * .7 else v) for (x, y), v in o.items()}; o = fd.singe(o, lambda x, up: f - math.hypot(x * .8, (up - 24) * .7) + 26 * (red.grain(x / 11, up / 15, 8) - .5) + .35 * (up - 24), 5, 1.5) if f > 0 else o
            elif crumble: o = {(x, y + round(9 * crumble * F.noise(x // 3, 2))): v for (x, y), v in o.items() if red.grain(x / 5, y / 7, 4) * .55 + .6 * (y - hi) / -hi > crumble * 1.3 - .1 and y + 9 * crumble * F.noise(x // 3, 2) < 8}
            put(c, sc, o, X, Y, z=6)
            if t >= FALL - 2: b = t - FALL + 2; put(c, sc, pall(b, wid * (.6 + .5 * F.ease(b, 0, 14)), 20 * F.snap(b, 0, 7) * (1 - .55 * F.ease(b, 8, 24)), 8, F.ease(b, 6, 20), .9 * F.ease(b, 10, 24), -.4), X, Y + 5, z=8)
    def stream(sc, t):                              # the dust of the field comes over the grass, long torn streaks, faster the nearer
        for i in range(5 + 3 * L):
            t0 = 6 + i * 11 % (OPEN - 16); a = t - t0
            if not 0 <= a < 18: continue
            s = 1 if i % 2 else -1; q = (a / 17) ** 1.7; x = lerp(X + s * 112, X + s * 12, q); y = Y - 10 + F.noise(i, 2) * 18; y = lerp(y, Y - 6, q); ln = 15 + 8 * F.noise(i, 5); put(c, sc, red.torn((-round(ln), round(ln), 9), lambda u, up: 1.35 - (abs(u) / ln) ** 2 - (up / (6 - 2.6 * s * u / ln * -1)) ** 2, 0, (3, 9), -s * a * 3, i, 0) if ln else {}, x, y, z=-1)
    c.each += [stream, d]
    def g():
        strip.say('the man'); yield from wait(8); strip.say('the dust of the field runs together behind him'); yield from wait(RISE - c.t); c.jolt = 2; yield from wait(OPEN - 4 - c.t); strip.say('it has a face'); c.jolt = 3 + L; man.shake = 0; c.lit(X, Y, 40, SNAP - OPEN + 2, 'o'); yield from wait(6); man.live = False; man.act = 'hurt'
        while c.t < SNAP - 1: c.t % 3 == 0 and c.rise_('ember', X, Y - 6, 10, 1, wid * .3, 1.4, 16); yield
        yield; man.hidden = True; strip.say('and it shuts'); c.jolt = 5 + L; c.stop = 3; L == 3 and setattr(c, 'flash', 1); c.burst('dirt', X, Y + 2, 2, 14, 3, lift=2, shape='chip', rest=24, glow=False); [c.puff_dust(X + s * wid * .5, Y + 4, 8 + 2 * L, s, 1, 18) for s in (1, -1)]
        yield from wait(FALL - 4 - c.t); strip.say(('nothing moves. then it runs down as dust', 'nothing moves. then it runs down as dust', 'fire behind the teeth. it cannot hold him')[L - 1]); yield from wait(4); me.calm = False; me.m = {**gait.REST, 'hot': 2, 'head': (2, 4), 'chest': (0, 3), 'wing': -.5}; me.hidden = False; line[0] = 60; c.jolt = 3
        yield from me.play(Key(dict(hot=2, head=(2, 4), chest=(0, 3), wing=-.3), 8), Key(dict(hot=2, head=(0, -3), chest=(0, -1), wing=1, tail=.6, grin=1), 5, how='out')); strip.say('there he stands')
        P = dict(me.m); L == 3 and sear(c, X, Y, 44, 8, 56); c.rise_('ember', X, Y, 10, 5 * L, 30, 1.5, 24)
        for i in range(18):
            q = EASE['both'](max(0, i - 4) / 13); line[0] = lerp(40, -40, EASE['both'](i / 17)); me.m = {n: tuple(lerp(a, b, q) for a, b in zip(v, gait.REST[n])) if isinstance(v, tuple) else lerp(v, gait.REST[n], q) for n, v in P.items()}; me.m['hot'] = 2; yield
        line[0] = -70; me.calm = True; yield from me.stand(22)
    return reel(c, g())
SCENES['in_c'] = in_c
from himself_parts import SWAPS, BACKS
SCENES.update(BACKS); SCENES.update(SWAPS)
