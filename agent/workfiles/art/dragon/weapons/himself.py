# himself.py: the change of form, there and back, and the change of the part that leads. himself_fx.py what they share, himself_parts.py the ways back, himself_change.py the parts
from himself_fx import *
def in_a(L):
    """the seams open: the fire is in the man already"""
    c = Stage(); X, Y = 98, 88; me = Him(c, X, Y, L); me.hidden = True; man = Man(c, X, Y, 'right'); w, h = ((33, 42), (43, 54), (52, 64))[L - 1]; S = (10, 16, 21)
    man.marks.append(split(None, list(zip(S, COAT['right'])))); D, HID, SPARK = 21, 34, 51; END = SPARK + (18, 22, 27)[L - 1]; line = [70.]; me.post.append(blackened(lambda: line[0])); R = rays(11, 54, 4)
    proud = dict(chest=(0, -1), head=(1, -3), wing=(.6, .9, 1)[L - 1], tail=.7, mane=.3, hot=2); me.calm = False; me.m = {**gait.REST, **proud}; B = Bank(X + 4, Y + 2, min(L, 2)); inner = Within(me)
    def under(sc, t):
        if L == 3 and t >= S[2]: turf(sc, R, F.snap(t, S[2], 44), 1.15 * F.ease(t, 28, 48) - 1.6 * F.ease(t, 66, 86) + .1 * math.sin(t * .8), X, Y + 1)
    def before(sc, t):
        if D <= t < SPARK + 16:                     # the dust that hides him, the dragon in it, then what the fire leaves
            k = F.snap(t, D - 1, HID); e = t - SPARK; o = B.px(t, 7 + (w - 7) * k, 15 + (h - 15) * k, .8, 3 + 22 * F.ease(t, HID - 6, SPARK + 6), -.12, 1.05)
            o = inner.dust(o, t - HID + 5, t, 1.) if e < 0 else o; o = {(x - X, y - Y): v for (x, y), v in o.items()}
            if e >= 0: o = fd.singe(o, (lambda x, up: -w - 10 + e * 6 - x) if L == 1 else (lambda x, up: e * (7.5 + 2 * L) - 4 - up + 22 * (red.grain(x / 10, 2, 5) - .5)), 6, 1.4)
            if e >= 0: o = {q: v for q, v in o.items() if q not in inner.body or v in 'os'}      # he stays seen: only the edge of the fire goes over him
            put(c, sc, o, X, Y, z=3)
    c.each += [under, before]
    def g():
        strip.say('the man'); yield from wait(S[0]); strip.say('his coat cracks. there is fire in it')
        for i, s in enumerate(S):
            yield from wait(s - c.t); man.live = False; man.act, man.i = 'hurt', i % 2; man.shake = 1; c.jolt = 2 + i; c.burst('ember', X + 1, Y + 1, 9, 5 + 2 * i, 2, 180 * (i % 2), 90, lift=1.2, life=14); jet(c, X + (2, -4, 1)[i], Y, (10, 7, 4)[i], (1, -1, 1)[i], L, 14 + 2 * i, .8 + .25 * i); yield from wait(3); man.shake = 0
        man.act = 'roll'; man.i = 0; man.shake = 1; yield from wait(HID - c.t); man.hidden = True; strip.say('dust pours out of him. in it opens an eye')
        yield from wait(SPARK - c.t); me.hidden = False; strip.say(('one spark. it burns off him like paper', 'one spark, and he stands in his own fire', 'one spark, and he stands in his own fire')[L - 1]); lit_(c, X + 12, Y + 3, 20 + 5 * L, 12)
        if L == 3: c.flash = 1
        if L > 1: pyre(c, X, Y - 1, (0, 40, 47)[L - 1], (0, 62, 76)[L - 1], L - 1, (0, 30, 24)[L - 1]); [fire_air.flames(c, X + a, Y + b, 7, q + 3 * L, END - SPARK + 4, L, z=6) for a, b, q in ((-33, 5, 5), (31, 4, 8), (23, 9, 3))]
        c.jolt = 3 + L; c.burst('ember', X + 16, Y + 2, 22, 10 + 4 * L, 3.2, lift=1.8, life=20)
        yield from me.play(Key(proud, 3, how='both'), Key((dict(chest=(0, -1), head=(1, -2), mane=.4, wing=.5, hot=2, tail=.6), dict(chest=(0, -2), head=(0, -3), wing=1, tail=.8, hot=2, grin=1), dict(chest=(-1, -3), head=(-2, -5), wing=1, fly=1, beat=.8, tail=1, mane=.4, hot=2, grin=1))[L - 1], 4, how='out'))
        while c.t < SPARK + (12, 15, 13)[L - 1]: c.rise_('ember', X, Y + 3, 8, L, w * .8, 1.7, 26); me.m['flap'] = 1.5 * math.sin(c.t * .8); yield
        if L == 3: strip.say('he draws the fire in'); drawn_in(c, me); yield from me.play(Key(dict(chest=(2, 0), head=(4, 0), wing=.8, fly=1, beat=-.2, tail=.6, mane=.7, hot=2, grin=1), 5, how='both'), Key(dict(chest=(2, 0), head=(5, 1), wing=.7, fly=1, beat=-.6, tail=.4, mane=.9, hot=2, grin=1), 10)); me.m['grin'] = 0; c.jolt = 3
        else: yield from wait(END - c.t)
        sear(c, X, Y + 2, w * .8, 7, 36); lit_(c, X + 8, Y + 3, 22, 8, 'u'); strip.say(('the light comes back. the dragon', 'the fire tears off. the dragon', 'and shuts his teeth on it. the dragon')[L - 1])
        P = dict(me.m); n = 13
        for i in range(n):
            q = EASE['both']((i + 1) / n); line[0] = lerp(44, -44, q); me.m = {k: tuple(lerp(a, b, q) for a, b in zip(v, gait.REST[k])) if isinstance(v, tuple) else lerp(v, gait.REST[k], q) for k, v in P.items()}; me.m['hot'] = 2; me.m['grin'] = float(q < .4 and L == 2); i % 3 == 0 and c.rise_('uuww', X, Y + 3, 20, 1, w * .6, .5, 24, glow=False); yield
        line[0] = -70; yield from lives(c, me, ('shake', 'fold', 'snort')[L - 1])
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
            line = W['line'] * red.K[0]; full = {**keep['body'], **px}; px.clear(); e = {k: k[0] - line - 6 * red.grain(k[1] / 3, k[0] / 6, 5) + 4 for k in full}; px.update({k: c for k, c in full.items() if e[k] < -2}); px.update(keep['wings']); px.update({k: 'o' if red.grain(k[0] / 2, k[1] / 2, 3) < .6 else 's' for k, c in full.items() if -2 <= e[k] < 0 and k not in keep['wings'] and c != 'k'})
    me.shapes.append(shape_); me.part('arm', bare); me.part('wing', wings_); me.part('head', whole)
def add(a, *v): return (a[0] + sum(q[0] for q in v), a[1] + sum(q[1] for q in v))
CLOTH = [(-4, 1), (-7, 5), (-6, 7), (-4, 8)], [(1, 1), (-1, 6), (-2, 8), (-1, 8)]                       # his cape as it hangs: wrist and three tips, both halves
OVER = {1: ([(-9, -17), (-23, -24), (-27, -13), (-21, -7)], [(4, -18), (12, -29), (19, -21), (16, -12)]), 2: ([(-12, -24), (-32, -38), (-39, -22), (-31, -11)], [(6, -27), (17, -44), (29, -33), (26, -18)]), 3: ([(-15, -29), (-42, -52), (-52, -32), (-42, -14)], [(10, -31), (30, -54), (45, -39), (38, -20)])}
SMALL = [(-3, -5), (-8, -8), (-9, -4), (-6, -1)], [(2, -6), (4, -11), (7, -8), (6, -3)]
def in_b(L):
    """the coat tears: his shadow is the dragon before he is"""
    c = Stage(); X, Y = 98, (76, 78, 80)[L - 1]; me = Him(c, X, Y, L); me.hidden = True; me.shadow_ = False; man = Man(c, X, Y, 'right'); man.wide = 0; man.z = 2; W = dict(on=1, root=(-3, -13), near=CLOTH[0], far=CLOTH[1], broad=.5, line=-60, cloth=1.); ghost = Ghost(me, (1.15, 1.25, 1.32)[L - 1], L); led(me, W); M = dict(four=0, bent=0., dark=0., torn=0., nod=0)
    man.marks += [lambda px, m: fours(M['bent'], M['dark'], M['torn'], M['nod']) if M['four'] else px, lambda px, m: {q: v for q, v in px.items() if q[0] >= W['line'] + 5 * red.grain(q[1] / 3, 2, 5) - 4}]
    FALL = (36, 28, 28)[L - 1]; BACK = (58, 56, 55)[L - 1]
    def shade_(sc, t):                              # it stands up behind him on the grass from the tail on; he grows into it and it sinks to his feet
        k = lin(t, 9, 30); gone = F.ease(t, BACK + 5, BACK + 21)
        if t < 9: sc.flat(Cell({(x, y): 'g' for x in range(-7, 8) for y in range(-2, 3) if (x / 7) ** 2 + (y / 2.4) ** 2 <= 1}), X, Y); return
        px = {(x, y): 'g' for x in range(-7, 8) for y in range(-2, 3) if (x / 7) ** 2 + (y / 2.4) ** 2 <= 1} if gone < .3 else {}; px.update(ghost.at(k, gone, t, L))
        if L == 3 and 30 < t < BACK + 6: px.update({(x + i, y): 'os'[t // 5 % 2] if i else 'o' for x, y in ghost.eyes for i in (0, 1, 2)})
        sc.flat(Cell(px, True), X, Y)
    c.each.append(shade_)
    def lead(n, near=None, far=None, broad=None, how='out', root=None):
        a, b, w, r = W['near'], W['far'], W['broad'], W['root']
        for i in range(n):
            q = EASE[how]((i + 1) / n)
            if near: W['near'] = [F.mix(u, v, q) for u, v in zip(a, near)]
            if far: W['far'] = [F.mix(u, v, q) for u, v in zip(b, far)]
            W['broad'] = lerp(w, broad or w, q); W['root'] = F.mix(r, root or r, q); yield
    big = lambda P, a=1.12, b=1.15: [(x * a, y * b) for x, y in P]
    def rip(x, n):                                  # cloth tears: shreds and sparks out of the split, up and to its side
        c.jolt = 2 + L; c.burst('ember', X + x, Y + 1, 14, 5 + 3 * L, 2.4, lift=1.6, life=18); [c.bit(X + x, Y + 1, 15, (1 if x > 0 else -1) * random.uniform(.2, 2.6), random.uniform(-.4, .6), random.uniform(1, 3), .16, 34, 'rrrw', shape='quill', rest=12, glow=False) for _ in range(n)]
    def down():
        man.live = False; man.act, man.i = 'hurt', 0; man.shake = 1; yield from wait(2); man.act, man.i = 'roll', 0; man.shake = 0; yield from wait(2); M['four'] = 1; c.jolt = 3; puffed(c, X + 9, Y + 1, 5 + L, 1, 1, 15); puffed(c, X - 12, Y + 1, 4 + L, -1, 1, 15); W['root'] = (0, -12); M['nod'] = 1
    def beat(up, far, dip, n=3):                    # both down at once, and up again
        yield from lead(n, [(x * 1.06, y * (1 - dip) + 14 * dip) for x, y in up], [(x * 1.06, y * (1 - dip) + 14 * dip) for x, y in far], how='into'); yield from lead(n + 1, up, far, how='out')
    def g():
        up, far = OVER[L]; strip.say('the man'); yield from wait(9); strip.say('his shadow grows a tail, then wings'); yield from wait(FALL - c.t - (9 if L == 1 else 0))
        me.calm = False; me.m = {**gait.REST, 'hot': 1}; me.hidden = False
        if L == 1:                                  # one side only: it pulls him over and he falls on it
            strip.say('his cape tears, on one side'); man.live = False; man.act, man.i = 'hurt', 0; rip(-3, 5); W['cloth'] = .9; yield from lead(3, big(up, 1.1, 1.2), None, 1.); man.shake = 1; yield from lead(6, [(x * .95 - 3, y * .8 + 2) for x, y in up], how='both'); man.shake = 0
            strip.say('it pulls him down'); M['four'] = 0; man.act, man.i = 'roll', 0; yield from lead(3, [(-10, -3), (-24, 4), (-27, 9), (-19, 11)], how='into', root=(-1, -11)); M['four'] = 1; M['nod'] = 1; c.jolt = 4; puffed(c, X - 24, Y + 1, 7, -1, 1, 17); puffed(c, X + 9, Y + 1, 5, 1, 1, 15); yield from lead(3, [(-9, -5), (-23, 1), (-27, 7), (-19, 10)]); yield from wait(3); M['nod'] = 0
            strip.say('the second comes late'); rip(3, 5); M['torn'] = 1; M['bent'] = .6; yield from lead(4, [(-8, -10), (-22, -10), (-26, -2), (-19, 4)], big(far, 1.15, 1.2), 1.1); yield from lead(4, up, far, how='both')
        else:
            strip.say('he falls on his hands'); yield from down(); yield from lead(4, *SMALL, .7, 'both'); strip.say('his cape splits into two wings'); M['bent'] = .5; rip(-5, 4 * L); yield from lead(4, big(up), None, 1.2); M['torn'] = 1; M['bent'] = 1; M['nod'] = 0; rip(5, 4 * L); yield from lead(4, up, big(far), 1.2); yield from lead(3, up, far, 1.1, 'both')
        while c.t < BACK: s = math.sin(c.t * .45); W['near'] = [(x - s * i * .5, y + s * i * .9) for i, (x, y) in enumerate(up)]; W['far'] = [(x + s * i * .5, y + s * i * .9) for i, (x, y) in enumerate(far)]; M['nod'] = int(s > .3); L == 3 and c.t % 2 == 0 and c.rise_('ember', X, Y, 40, 1, 44, -.9, 34); yield
        strip.say(('they beat once, weak. his back comes up', 'his back comes up, ridge by ridge', 'they lift him off the grass')[L - 1]); R = [-19, -11, -3, 5, 12]; W['line'] = -28; rest = red.SIDE[L]['rest']; base = rest['root']; U = {**rest, **red.SIDE[L]['up']}; to = [add(v, (-base[0], -base[1])) for v in [rest['wrist'], *rest['tips']]]; near0, far0 = W['near'], W['far']
        for j, x in enumerate(R):
            a = W['line']; h = (j + 1) / 5
            for i in range(3):
                q = EASE['out']((i + 1) / 3); u_ = (j * 3 + i + 1) / 15; W['line'] = lerp(a, x, q); W['cloth'] = 1 - (j + q) / 5; M['dark'] = min(1, (j + q) / 2.6); M['nod'] = min(3, j); fly = 15 * F.ease(u_, .12, .7) if L == 3 else 0; me.m['lift'] = man.lift = round(fly); me.m['chest'] = (0, 6 * (1 - h) - 2 * (i == 0)); me.m['head'] = (2, 13 - 2 * h); me.m['hip'] = (0, 2 - 2 * (i == 0)); me.m['tail'] = .5 * h; W['root'] = F.mix((0, -12), (base[0], base[1] - 1), h)
                dip = .16 * h; swing = (.62, .75, .85)[L - 1] * math.sin(math.pi * min(1, u_ * (1.5 if L < 3 else 2.2) % 1.1)) * (1 if L != 2 else .25); W['near'] = [(lerp(u[0], v[0], dip) * (1 + .06 * swing), lerp(lerp(u[1], v[1], dip), 9 - 3 * n, swing * (.45 + .12 * n))) for n, (u, v) in enumerate(zip(near0, to))]; W['far'] = [(u[0] * (1 - dip) * (1 + .06 * swing), lerp(u[1] * (1 - dip), 9 - 3 * n, swing * (.45 + .12 * n))) for n, u in enumerate(far0)]; yield
            c.jolt = 1 + (L == 3); top = X + x * red.AGE[L][0]; L < 3 and puffed(c, top, Y, 4 + L, -1, 1, 13); L == 3 and j in (1, 3) and [puffed(c, X + s * 22, Y + 2, 11, s, 1, 18) for s in (1, -1)]; c.burst('ember', top, Y + 1, 18 + 2 * j, 3 + 2 * L, 1.8, lift=2, life=14)
        a = W['line']
        for i in range(3): W['line'] = lerp(a, 41, (i + 1) / 3); yield
        man.hidden = True; W['line'] = 60; me.m['hot'] = 2
        n0, f0, r0 = W['near'], W['far'], W['root']
        def fold(k=[0]):
            n = 11; k[0] += 1; q = EASE['both'](min(1, max(0, k[0] - 4) / n)); W['near'] = [F.mix(u, v, q) for u, v in zip(n0, to)]; W['far'] = [F.mix(u, add(v, (4, -1)), q) for u, v in zip(f0, to)]; W['broad'] = lerp(1.1, 1, q); W['root'] = F.mix(r0, base, q)
            if q >= 1: W['on'] = 0
        if L == 3:
            strip.say('and he comes down a dragon')
            for v in me.play(Key(dict(chest=(0, 3), head=(3, 6), hot=2, tail=1, lift=17), 2), Key(dict(chest=(0, 4), head=(3, 8), hot=2, tail=.9, lift=0), 3, how='into')): fold(); yield
            c.jolt = 7; [puffed(c, X + a, Y + 2, 13, s, 2, 20, 1.2) for a, s in ((14, 1), (-18, -1))]; c.burst('dirt', X, Y + 2, 2, 14, 3, lift=2, shape='chip', rest=24, glow=False); shed(c, X, Y + 3, 34, 18, 2, 3)
        else: strip.say('and he lifts his head')
        for v in me.play(Key(dict(chest=(0, -2), head=(-1, -6), grin=1, hot=2, tail=.8, mane=.4), 5), Key(dict(chest=(1, 1), head=(4, 0), grin=1, hot=2, tail=.4, mane=.2), 3, how='into'), Key(dict(chest=(1, 1), head=(4, 1), grin=1, hot=2, tail=.3), 3), Key(gait.REST, 6, how='both')): fold(); yield
        while W['on']: fold(); yield
        yield from lives(c, me, ('snort', 'shake', 'fold')[L - 1], 6)
    return reel(c, g())
SCENES['in_b'] = in_b
JAWS = {1: (11, 12), 2: (11, 13), 3: (12, 14)}      # rows of the open face: down to where the upper jaw goes, from where on the lower
def in_c(L):
    """eaten: the dust of the field is a dragon's head, it shuts on him"""
    c = Stage(); X, Y = 100, 92; me = Him(c, X, Y - 2, L, 'down'); me.hidden = True; man = Man(c, X, Y - 4, 'down'); man.z = 3; line = [70.]; me.post.append(blackened(lambda: line[0])); k = (3, 4, 5)[L - 1]; HD = red.HEADS.get((L, False), (red.FACE, red.ROAR)); rows = HD[1].split(); shut = HD[0].split()
    g4 = lambda r: huge(r, 3 if L == 1 else 4); top, low, face = g4(rows[:JAWS[L][0]]), g4(rows[JAWS[L][1]:]), g4(shut); RISE, OPEN, SNAP = 20, 34, (48, 52, 56)[L - 1]; FALL = SNAP + 12; END = FALL + 22; wid = len(top[0]); lift = (22, 25, 26)[L - 1]; ROOT_, HEM, DOWN = Bank(X, Y - 1, min(L, 2), 4), Bank(X, Y + 7, min(L, 2), 6, 7), Bank(X, Y + 4, min(L, 2), 8, 12)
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
    GAPS = ((-12, 2), (-3, 2), (3, 3), (11, 3), (17, 2))
    def glow_(x, y, v, t):                          # the fire behind his shut teeth: uneven slits between single dark fangs, and in one nostril more than in the other
        hot = F.ease(t, SNAP + 2, FALL - 2); H_ = len(face)
        if v != 'k': return v
        if y > H_ * .92: return v
        if y > H_ * .78:
            for i, (a, w) in enumerate(GAPS):
                q = x - a - .25 * (y - H_ * .8) * (1 if a < 0 else -1) - 1.2 * math.sin(y * .5 + i)
                if 0 <= q < w and red.grain(y / 5, i * 3 + t * .12, 6) < .42 + .55 * hot: return 'o' if hot > .4 else 'r'
        elif H_ * .6 < y and 5 < abs(x) < 17 and red.grain(x / 4, y / 4 + t * .2, 7) < (.2 + .3 * (x > 0)) * hot + .12: return 'o' if hot > .5 else 'r'
        return v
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
                    v = (y - y0 - H1) / max(4, lo - y0 - H1); m = abs(x) / w; b = m + .22 * abs(v - .5); n = red.grain(x / 3.5, (y + t * 1.6) / 6, 9); f = math.hypot(x / (w * .62), (y + 11 + 5 * (L == 1)) / (15 + 3 * L + 3 * (L == 1))) + (n - .5) * .7 - .3 * (L == 1) - .35 * F.ease(t, OPEN, OPEN + 8)
                    if b < 1: mouth[x, y] = 'k' if b > .86 else 'w' if b > .74 else 'k' if f > 1 or t < OPEN - 4 else 'w' if f > .85 else 'r' if f > .62 else 'o' if f > .32 else 's'
            put(c, sc, {q: v for q, v in {**px, **mouth, **dusty(top, x0, y0, 3, eye)}.items() if q[1] < 9 - 3 * red.grain(q[0] / 4, t * .3, 6)}, X, Y - 6, z=-3); t < OPEN + 8 and laid(sc, ROOT_.px(t, wid * .7 * F.snap(t, RISE - 3, RISE + 6), 17 * (1 - .7 * F.ease(t, OPEN - 4, OPEN + 8)), .8, 9, 0, 1.05, F.ease(t, OPEN - 2, OPEN + 8)), Y - 1, -2); jaw = dusty(low, x0, lo - 2, 5, 's'); put(c, sc, {(x, y): v for (x, y), v in jaw.items() if y < 14 * up}, X, Y, z=9); laid(sc, HEM.px(t, wid * .52 * up, 5, .8, 6 + 5 * up, 0, .95), Y + 9, 10)
        else:
            jolt = (0, 3, 2, 1)[t - SNAP] if t - SNAP < 4 else 0; y0 = -len(face) + 6 + jolt; o = {}; horns(o, y0, 1); o.update(dusty(face, x0, y0, 3, eye)); hi = min(y for _, y in o)
            if L == 3 and t > SNAP + 4:             # it cannot hold him: the fire stands behind the teeth, then it burns from within
                f = (t - FALL) * 6.2 + 7 * max(0, t - FALL - 7); o = {(x, y): glow_(x, y - y0, v, t) for (x, y), v in o.items()}; o = fd.singe(o, lambda x, up: f - math.hypot(x * .8, (up - 24) * .7) + 26 * (red.grain(x / 11, up / 15, 8) - .5) + .35 * (up - 24), 5, 1.5) if f > 0 else o
            elif crumble: o = {(x, y + round(9 * crumble * F.noise(x // 3, 2))): v for (x, y), v in o.items() if red.grain(x / 5, y / 7, 4) * .55 + .6 * (y - hi) / -hi > crumble * 1.3 - .1 and y + 9 * crumble * F.noise(x // 3, 2) < 8}
            put(c, sc, o, X, Y, z=6)
            if t >= FALL - 2 + 7 * (L == 3): b = t - FALL + 2 - 7 * (L == 3); laid(sc, DOWN.px(t, wid * (.5 + .3 * F.ease(b, 0, 14)), (24, 24, 11)[L - 1] * F.snap(b, 0, 7) * (1 - .6 * F.ease(b, 8, 24)), .85 - .5 * F.ease(b, 6, 24), 4 + 26 * F.ease(b, 0, 24), 0, 1., F.ease(b, 8, 25)), Y + 5, 8)
    def stream(sc, t):                              # the dust of the field comes over the grass, low and torn, faster the nearer
        B = []
        for i in range(6 + 2 * L):
            a = t - 5 - i * 11 % (OPEN - 16)
            if not 0 <= a < 20: continue
            side = 1 if i % 2 else -1; y = Y - 11 + F.noise(i, 2) * 20
            for j in range(5): q = max(0, (a - 1.6 * j) / 19) ** 1.7; B.append(blob(lerp(X + side * 116, X + side * 13, q) + side * 5 * j, lerp(y, Y - 5, q) + 1.5 * math.sin(i + j * 2 + t * .2), 2.5 + 1.5 * math.sin(j + t * .3), (11 - 1.7 * j) * (.8 + .4 * F.noise(i, 5)), 3.4 - .4 * j, 1.02 - .13 * j - .7 * F.ease(a, 15, 20), .75))
        B and laid(sc, dust_air.mass(B, t, min(L, 2))[0], Y - 12, -1)
    c.each += [stream, d]
    def g():
        strip.say('the man'); yield from wait(8); strip.say('the dust of the field runs together behind him'); yield from wait(RISE - c.t); c.jolt = 2; yield from wait(OPEN - 4 - c.t); strip.say('it has a face'); c.jolt = 3 + L; man.shake = 0; lit_(c, X, Y + 7, 24 + 4 * L, SNAP - OPEN + 4, 'o', 0); yield from wait(6); man.live = False; man.act = 'hurt'
        while c.t < SNAP - 1: c.t % 3 == 0 and c.rise_('ember', X, Y - 6, 10, 1, wid * .3, 1.4, 16); yield
        yield; man.hidden = True; strip.say('and it shuts'); c.jolt = 5 + L; c.stop = 3; L == 3 and setattr(c, 'flash', 1); c.burst('dirt', X, Y + 2, 2, 14, 3, lift=2, shape='chip', rest=24, glow=False); [puffed(c, X + s * wid * .5, Y + 4, 8 + 2 * L, s, 1, 18) for s in (1, -1)]
        yield from wait(FALL - 4 - c.t); strip.say(('nothing moves. then it runs down as dust', 'nothing moves. then it runs down as dust', 'fire behind the teeth. it cannot hold him')[L - 1]); yield from wait(4); me.calm = False; me.m = {**gait.REST, 'hot': 2, 'head': (2, 4), 'chest': (0, 3), 'wing': -.5}; me.hidden = False; line[0] = 60; c.jolt = 3
        yield from me.play(Key(dict(hot=2, head=(2, 4), chest=(0, 3), wing=-.3), 8), Key(dict(hot=2, head=(0, -3), chest=(0, -1), wing=1, tail=.6, grin=1), 5, how='out')); strip.say('there he stands')
        P = dict(me.m); L == 3 and sear(c, X, Y, 40, 7, 36); c.rise_('ember', X, Y, 10, 5 * L, 30, 1.5, 24)
        for i in range(13):
            q = EASE['both'](max(0, i - 3) / 9); line[0] = lerp(40, -40, EASE['both'](i / 12)); me.m = {n: tuple(lerp(a, b, q) for a, b in zip(v, gait.REST[n])) if isinstance(v, tuple) else lerp(v, gait.REST[n], q) for n, v in P.items()}; me.m['hot'] = 2; yield
        line[0] = -70; yield from lives(c, me, ('shake', 'snort', 'fold')[L - 1])
    return reel(c, g())
SCENES['in_c'] = in_c
from himself_parts import BACKS
from himself_change import SWAPS
SCENES.update(BACKS); SCENES.update(SWAPS)
