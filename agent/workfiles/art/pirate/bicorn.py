# bicorn.py: the skull bicorn, the gunner, round 3: one gun at three levels. light the picked chain; heavy tapped one leap on the recoil;
# heavy held the burst under him, a load a stage. a point on the gun is (u, v): u along the barrel from his sword hand, v across it, up is negative
import contextlib, io
from moves import *
from keys import say
LEVELS = dict(a_big=(2,), a_fight=(3,))
LONG = {1: 15, 2: 27, 3: 35}; BAND = {1: 'WWy', 2: 'yyb', 3: 'srr'}      # ball snow, chain sky, grape red
SPOT = {1: (8.5,), 2: (8, 14), 3: (3, 8.5, 14)}; HINGE = 21
def turned(fn, a, q, box, at, flip=False):           # fn(u, v) laid along a, its length seen q short (q 1 from the side, .4 toward the eye)
    a = math.radians(a); u, v = math.cos(a), math.sin(a); px = {}; R = math.ceil(max(box)) + 2
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            c = fn((x * u + y * v) / q, (-x * v + y * u) * (-1 if flip else 1))
            if c: px[x + at[0], y + at[1]] = c
    return px
def iron(t, load, new, glow, jaw):                   # 1: a swivel gun, its tiller, rope round it
    def fn(u, v):
        if -14 < u < -6: o = v - .02 * (u + 6) ** 2; return ('y' if o < 0 else 'n') if abs(o) < (2 if u < -12 else 1) else None
        if not -6 <= u <= 15: return
        w = 3.1 if u < 12 else 4.3
        if u < -3: w = 3.1 - (-3 - u) * .5
        if .5 <= u < 7: return ('s', 's', 'u')[int(u * 1.1 + v * .8 + 20) % 3] if abs(v) < 4.2 else None
        if 8 <= u < 11.5 and load and abs(v) < 4: return 'W' if t - new < 4 or v < 1 else 'y'
        if 8 <= u < 11.5 and abs(v) < 3.6: return 'k' if 9 < u < 10.5 else 'n'
        if abs(v) <= w: return 'W' if v < -w + 1.1 and int(u) % 6 == 1 else 'y' if v < -w + 1.6 else 'b' if v < 1 else 'n'
    return fn
def bronze(t, load, new, glow, jaw, over=1):         # 2: long, wide rings, a rim, two leaping dolphins to lift it by; over -1: they hang below
    run = t * .8 % 60 - 6
    def fn(u, v):
        if -11 < u < -7: return ('s' if v < -.3 else 'o') if math.hypot(u + 9, v) < 2.3 else None
        if u < -7 or u > 27: return
        for i, a in enumerate((4, 11.5)):            # a dolphin: thick head ahead, arched back, its tail turned up behind
            k = (u - a) / 6.5
            if 0 <= k <= 1: m = -5.2 - 3.4 * math.sin(k * math.pi) ** .8 - (1.6 if k < .16 else 0); h = .8 + k * .9
            if 0 <= k <= 1 and abs(v * over - m) < h: return 'W' if k > .78 and v < m * over and k < .9 else 'y' if v < m * over + .3 else 'b'
        w = 4.7 - .05 * (u + 7) + (0 if u < 22 else (u - 22) * .42)
        for i, b in enumerate(SPOT[2]):
            if b <= u < b + 4 and abs(v) < w + .9: return ('W' if t - new < 4 and i == load - 1 else BAND[i + 1][0 if v < -1 else 1 if v < 1.6 else 2]) if i < load else 'w' if v > 1 else 'u'
        ring = -6 <= u < -4 or u > 25.4
        if abs(v) > w + (.8 if ring else 0): return
        if abs(u + 2.5) < 1.1 and v < -w + 1.4: return 'W' if (t // 4) % 3 == 0 or glow else 'r'
        if abs(u - run) < 1.4 and v < 2: return 'W'
        return 's' if v < -w + 2.4 or ring and v < 1 else 'o' if v < 1.4 else 'u'
    return fn
def beast(t, load, new, glow, jaw):                  # 3: black iron, hot seams that breathe, a sea beast's skull of pale steel for a mouth
    ja, jb = math.radians(-24 * jaw), math.radians(30 * jaw); breath = .5 + .5 * math.sin(t * .13)
    hot = lambda u: (lambda m: 'W' if m > 1.25 else 's' if m > .8 else 'o' if m > .35 else 'r')(math.sin(u * .35 - t * .2) * .5 + breath * .5 + glow * .8 + .1 * load)
    def fn(u, v):
        if -15 < u < -7:                             # its tail, curled up behind, a barb at the end
            m = -.06 * (u + 7) ** 2; h = 1.2 if u > -12.5 else 2.4 - (-12.5 - u) * 1
            if abs(v - m) < h: return 'b' if v < m else 'n'
        a, b = u - HINGE, v
        if a > -7:
            x, y = a * math.cos(ja) + b * math.sin(ja), -a * math.sin(ja) + b * math.cos(ja)
            if -9 < x < 3:                           # the horns, swept back
                m = -8.2 - .05 * (3 - x) ** 2 + (.5 * max(0, -x - 5)); h = .5 + (x + 9) * .13
                if abs(y - m) < h: return 'W' if y < m else 'y'
            if -2 < x < 15:
                top = -8.4 + (0 if x < 4 else (x - 4) * .42 if x < 10 else 2.5 - (x - 10) * .35) + (1.8 * (x - 13) if x > 13 else 0)
                if top <= y < 0:
                    if 3 <= x < 6.4 and -5.6 < y < -3.2: return 'W' if glow or load else 's' if x > 4.4 else 'r'
                    if 2 <= x < 7.4 and -6.6 < y < -2.4: return 'k'
                    if 11.4 < x < 13 and y < top + 2.2 and y > top + .7: return 'k'
                    return 'W' if y < top + 2.6 else 'y' if y < -1.4 else 'b'
                if x > 2 and 0 <= y < 2.7 and (x % 3.4) < 2.1 - y * .7: return 'W'
            x, y = a * math.cos(jb) + (b - 1.6) * math.sin(jb), -a * math.sin(jb) + (b - 1.6) * math.cos(jb)
            if -3 < x < 13:
                low = 4.6 - max(0, x) * .16
                if 0 <= y < low: return 'y' if y < 1.5 else 'b' if y < low - 1.2 else 'n'
                if x > 3 and -2.4 < y < 0 and ((x + 1.7) % 3.4) < 1.9 + y * .7: return 'W'
            if 0 <= a < 9 and jaw > .15 and abs(b - .6) < a * .5 * jaw + .6: return 'W' if a < 3 else 's' if a < 6 else 'o'
        if not -7 <= u <= HINGE + 1: return
        w = 4.5 + .04 * (u + 7) - (1.4 if u < -5.5 else 0)
        for i, s in enumerate(SPOT[3]):
            if s <= u < s + 3.6 and abs(v) < w + 1: return ('W' if t - new < 4 and i == load - 1 else BAND[i + 1][0 if v < -1.5 else 1 if v < 2 else 2]) if i < load else 'b' if v < -w + 1.4 else 'k' if s + 1 < u < s + 2.6 else 'n'
        if abs(v) > w: return
        m = 1.7 * math.sin(u * .75 + 1) + .6
        if abs(v - m) < .7: return hot(u)
        if abs(v - m) < 1.5 or abs(v + 2.6 - m * .4) < .6 and int(u) % 7 < 3: return 'r'
        return 'y' if v < -w + 1 and int(u) % 5 < 2 else 'b' if v < -w + 1.9 else 'n'
    return fn
MAKE = {1: iron, 2: bronze, 3: beast}
def gun_px(level, ang, at=(0, 0), q=1, t=0, load=0, new=-9, glow=0, jaw=0, over=1): return ink(turned(MAKE[level](t, load, new, glow, jaw, *((over,) if level == 2 else ())), ang, q, (LONG[level] + 3, 12), at, math.cos(math.radians(ang)) < -.17))
class Gunner(Him):
    """gun: carried (his sword hand on it), set (x, y) with its own place before him, whirl round him, or flat along the field (axis: he leaps up or down it)"""
    view = None; set = None; whirl = None; rear = False; axis = None; tilt = None; prone = 0; flame = 0; low = False; ram = False; stage = 0; riding = False; top = 0; load = 0; new = -9; glow = 0; jaw = 0; bite = 0; ring = (); roll = 0; grip = 8
    def gunpx(s, at, ang, q=1):
        g = gun_px(s.level, ang, at, q, s.c.t, s.load, s.new, s.glow, s.jaw, -1 if s.ram else 1)
        if s.level == 1:                             # the rope's loose end swings
            a = math.radians(ang); x, y = at[0] + math.cos(a) * 5 - math.sin(a) * 4, at[1] + math.sin(a) * 5 + math.cos(a) * 4; w = -s.pl * .5 + math.sin(s.c.t * .12) * 1.5; e = {(round(x + w * (i / 6) ** 1.5), round(y + i)): 'us'[i % 2] for i in range(7)}; g = {**ink({q: v for q, v in e.items() if q[1] < 3}), **g}
        if s.level == 3 and s.whirl is None and not s.set and not s.axis and not s.ram: u, v = math.cos(math.radians(ang)), math.sin(math.radians(ang)); g = {q: w for q, w in g.items() if (q[0] - at[0]) * u + (q[1] - at[1]) * v > -8}      # its tail would lie over his coat
        return {q: v for q, v in g.items() if q[1] <= s.lift + 2} if s.whirl is None and not s.axis and not s.low else g      # nothing of it goes into the ground
    def live(s):
        p = super().live()
        if s.weapon and not s.set and not s.axis and p.near: a = math.radians(s.ang); p.far = (p.near[0] + math.cos(a) * s.grip + math.sin(a) * -2, p.near[1] + math.sin(a) * s.grip + math.cos(a) * 2)
        return p
    def cell(s):
        p = s.live(); f = s.view or 'right'; F = 1 if s.view else s.f
        if s.axis: return s.flat(p) if s.prone else s.along(p)
        if s.whirl is not None:
            th = s.whirl % 360; f = 'right' if th < 45 or th > 315 else 'down' if th < 135 else 'left' if th < 225 else 'up'; a = math.radians(th); c_, s_ = math.cos(a), math.sin(a); R = 6; at = (round(c_ * R), round(-6 + s_ * R * .42))
            d = (c_, s_ * .42); q = math.hypot(*d); ang = math.degrees(math.atan2(d[1], d[0])); g = s.gunpx(at, ang, max(.5, q)); s.where = (at, ang, max(.5, q))
            h = lambda k: (at[0] * k + (1 if k > .9 else -1), at[1]); body_ = cell('right' if f == 'left' else f, s.look, s.hat, Pose(sink=2, near=(abs(at[0]) if f in ('left', 'right') else at[0], at[1]), far=(abs(at[0]) * .8 + 2 if f in ('left', 'right') else at[0] * .9 + 2, at[1] + 1), feet=p.feet, plait=p.plait, lean=-.12, tail=6)); body_ = body_.flip() if f == 'left' else body_
            return Cell({**g, **body_.px} if s_ < -.15 else {**body_.px, **g}, True)
        if s.set:
            C = dict(cell(f, s.look, s.hat, p).px); at, ang = s.set[0], s.set[1]; g = s.gunpx(at, ang); g = {q: v for q, v in g.items() if q[1] <= s.lift + 1} if ang == 90 else g; C = {**g, **C} if s.rear else {**C, **g}
            if not s.rear and p.near: sl, fist, _ = arm(f, s.look, p.near, 0, p); lay(C, sl); lay(C, fist)
            if s.riding: C.update(s.collars(at))
            q = Cell(C, True)
        elif s.rear or 48 < abs(s.ang) < 132 and s.weapon and p.near: w, s.weapon = s.weapon, None; q = cell(f, s.look, s.hat, p); s.weapon = w; h = arm(f, s.look, p.near, 0, p)[2]; q = Cell({**s.gunpx(h, s.ang), **q.px}, True)
        else: q = super().cell(); q = q.flip() if s.f < 0 else q
        for g in s.over if s.set or s.rear else (): q.px.update(g(s))
        if f == 'right': s.coat(q.px, p)
        if s.ram and s.lift > 1:                     # the coat torn back over the barrel, so a man flies there and no cannon
            n = min(17, round(6 + s.lift * 2)); rag = {}; x0 = round(9 * p.lean); y0 = -11 + round(p.sink)
            for i in range(n):
                k = i / n; m = y0 - 1.5 * k + 1.4 * math.sin(i * .5 - s.c.t * .9) * k; h = 2.6 * (1 - k * .75)
                for y in range(round(m - h), round(m + h) + 1): rag[x0 - i, y] = 's' if s.level > 1 and y >= m + h - .8 else 'w' if y > m + h * .35 or i % 5 == 4 else 'r'
            rag = ink(rag); q.px.update({k: v for k, v in rag.items() if k not in q.px or k[0] < x0 - 1 and k[1] > y0 - 6 and k[1] < y0 + 5})
        if s.level == 3 and s.weapon and not s.rear and not s.set: q.px.update(s.sling())
        q = turn_mid(q, s.roll) if s.roll else q
        return q.flip() if F < 0 else q
    def collars(s, at):                              # the loads under him: each a ring round the barrel, the last one alight
        o = {}; W = (5.2, 6.4, 7)[s.level - 1]
        for i in range(s.load):
            y0 = round(at[1] + SPOT[s.level][i]); hot = i == s.load - 1 and (s.c.t - s.new < 4 or s.c.t // 3 % 3 == 0); px = {}
            for x in range(-round(W), round(W) + 1):
                for y in range(4): px[at[0] + x, y0 + y + (abs(x) < W * .6)] = 'W' if s.c.t - s.new < 4 or i == 0 and y < 2 and x < 4 or hot and y == 0 and x < 2 else ('WWy', 'ybn', 'rrw')[i][0 if x < 0 else 1 if x < W * .6 else 2]
            o.update(ink(px))
        return o
    def lies(s):                                     # flat over it, up or down the field: where his hand is on it, its angle, its length as seen
        return ((0, (-20, -26, -25)[s.level - 1]), 90, (1.1, .86, .7)[s.level - 1]) if s.axis == 'up' else ((0, (-10, -5, -6)[s.level - 1]), -90, (1.08, .84, .7)[s.level - 1])
    def flat(s, p):                                  # up or down the field he lies on the gun, its butt ahead, the coat torn wide, one flame out of the mouth between his boots
        up = s.axis == 'up'; at, ang, q = s.lies(); lv = s.level; t = s.c.t; g = s.gunpx(at, ang, q); m = at[1] + LONG[lv] * q * (1 if up else -1); w = 1 if up else -1; body_ = cell(s.axis, s.look, s.hat, P()).px
        L = (15, 25, 34)[lv - 1] * s.flame; W = (3.6, 4.6, 5.4)[lv - 1] * (.55 + .45 * s.flame); T = ('Wsoo', 'WWso', 'Wsor')[lv - 1]
        def lick(u, v):
            k = u / max(1, L)
            if not 0 <= k <= 1: return
            v += 2.2 * math.sin(u * .32 - t * 1.3) * k; j = abs(v) / max(.1, W * min(1, k * 3 + .5) * (1 - k) ** .6) + (soft(u * .6 - t * 2.4, v * .8, 5) - .45) * 1.1 * k
            return None if j > 1 else T[0] if j < .42 and k < .7 else T[1] if j < .7 and k < .85 else T[2] if j < .9 else T[3]
        fire = ink({(x, y + math.floor(m) - w): v for (x, y), v in shape(lick, ang, (L, W + 3)).items()}) if s.flame > .12 else {}
        wing, legs, arms_ = {}, {}, {}; y0, l = (-13, 12) if up else (-9, 17)
        for side in (-1, 1):                         # one tail of the coat to each side, open between them so the barrel is seen
            for i in range(l + 1):
                k = i / l; a = min(5, max(0, (k - .12) * 14)) if up else 0; b = 6 + 8 * k ** .8 + 1.1 * math.sin(i * .8 - t * .9 + side); b -= max(0, k - .75) * 16 * soft(i * .9, side * 5 + t * .4, 4)
                for x in range(round(a), round(b) + 1): X = side * x - (side < 0 and 0); wing[X, y0 + w * i] = 's' if lv > 1 and (x >= b - 1 or i == l) else 'w' if x >= b - 2.2 or (x + i // 3) % 5 == 0 and k > .3 else 'r'
            foot = (side * 6, (1 if up else -28) + round(math.sin(t * .8 + side))); hip = (side * 3, -4 if up else -14); line(legs, hip, foot, 3, 'nnn')
            for x in range(-2, 3):
                for y in range(5): legs[foot[0] + x, foot[1] + (y - 1) * w] = 'w' if y < 4 else 'u' if abs(x) < 2 else 'k'
            hand = (side * (5 + (lv > 1)), at[1] + (-1 if up else 2)); sh = (side * 7, -13 if up else -8); el = (side * 12, -20 if up else -3); a = {}; line(a, sh, el, 3, 'rrw'); line(a, el, hand, 3, 'rrw'); line(a, (lerp(el[0], hand[0], .6), lerp(el[1], hand[1], .6) - 1), (lerp(el[0], hand[0], .6), lerp(el[1], hand[1], .6) + 1), 2, 's' if lv > 1 else 'w'); a = ink(a)
            a.update(ink({(hand[0] + x, hand[1] + y): 'o' if y < 1 else 'u' for x in (-1, 0, 1) for y in (-1, 0, 1)})); arms_.update(a)
        if up:                                       # from behind: the back in the coat, shoulders, hat; the butt out ahead of it
            back = {(x, y): 'w' if x == 0 and y > -10 else 'r' for x in range(-6, 7) for y in range(-14, -9)}; head = {k_: v for k_, v in body_.items() if k_[1] < -13 and abs(k_[0]) < 10}; o = {**fire, **ink(legs), **g, **ink({**wing, **back}), **arms_, **move(head, 0, 1 + round(p.head[1]))}
        else:                                        # from before: chin on the breech, the coat stands behind him
            chest = {(x, y): 'w' if abs(x) > 5 else 'r' for x in range(-8, 9) for y in range(-10, -4)}; head = {k_: v for k_, v in body_.items() if k_[1] < -8 and abs(k_[0]) < (10 if k_[1] < -15 else 6)}; o = {**fire, **ink(legs), **{k_: v for k_, v in g.items() if k_[1] < at[1] - 2}, **ink(wing), **{k_: v for k_, v in g.items() if k_[1] < -22}, **ink(chest), **{k_: v for k_, v in g.items() if k_[1] >= -10}, **arms_, **move(head, 0, -2 + round(p.head[1]))}
        return Cell(tidy(o), True)
    def along(s, p):                                 # up or down the field: the gun lies away from the eye beside him, its butt ahead; the coat streams back over it
        f, lv = s.axis, s.level; up = f == 'up'; q = cell(f, s.look, s.hat, p).px; at = (round(p.near[0]), round(p.near[1])); ang, len_ = s.tilt or ((90, .62) if up else (-90, .62)); g = s.gunpx(at, ang, len_); sl, fist, _ = arm(f, s.look, p.near, 0, p)
        t = s.c.t; n = round(p.tail); rag = {}; sink = round(p.sink)
        if up:
            for x in range(-8, 8):
                l = n * (.7 + .3 * math.sin(x * 1.3 + t * .9)) * (1 - abs(x + .5) / 12)
                for i in range(round(l)): rag[x + round(math.sin(i * .5 + t * .6) * .8), -2 + i] = 's' if lv > 1 and i >= l - 1.5 else 'w' if x % 4 == 0 or i < 2 else 'r'
        else:                                        # its two tails stand out behind him like torn wings
            for w in (-1, 1):
                for i in range(n):
                    m = -7 + sink - i * .8 + 1.2 * math.sin(i * .6 + t * .8 + w); h = 4.4 * (1 - i / n) ** .7
                    for y in range(round(m - h), round(m + h) + 1): rag[(8 + i) * w - (w > 0), y] = 's' if lv > 1 and y >= m + h - 1 else 'w' if y > m + h * .3 or i % 4 == 3 else 'r'
        if up: o = {**ink(rag), **q, **g}; lay(o, sl); lay(o, fist)
        else: o = {**ink(rag), **g, **q}; o.update({k: v for k, v in g.items() if k[1] > at[1] + 1}); lay(o, sl); lay(o, fist)
        return Cell(tidy(o), True)
    def coat(s, px, p):                              # the coat: red from the shoulder to the calf, one fold in it, its back falls straight behind him
        k = round(p.sink); sway = -s.pl * .35; calm = abs(p.lean) < .2 and p.tail < 2 and s.lift <= 0
        for (x, y), v in list(px.items()):
            if v == 'w' and -9 <= x <= -2 and -9 + k <= y <= -4: px[x, y] = 'r' if (x + 9) % 4 else 'w'
        if not calm: return
        back = {}
        for y in range(-9 + k, -1):
            q = (y + 9 - k) / 8; a = round(-8 - 3 * q + sway * q * q)
            for x in range(a, -4): back[x, y] = ('s' if s.level > 1 else 'w') if y == -2 else 'w' if x == a + 3 else 'r'
        for q, v in ink(back).items(): px.setdefault(q, v) if q not in back or px.get(q) != 'k' else px.__setitem__(q, v) if q[0] < -6 else None
        if p.near and s.weapon:       # his fist on the metal, rimmed, so it is seen on bronze too
            hx, hy = s.hand(); fist = {(hx + x, hy + y): 'o' if y < 1 else 'u' for x in (-1, 0, 1) for y in (-1, 0, 1)}; px.update({q: v for q, v in ink(fist).items() if q[1] <= 1})
    def sling(s):                                    # the chain it hangs by, over his shoulder
        a, b = s.loc(15, -5), (-4 + round(12 * s.p.lean), -11 + round(s.p.sink)); px = {}
        for i in range(25): k = i / 24; x, y = lerp(b[0], a[0], k), lerp(b[1], a[1], k) + math.sin(k * math.pi) * (3 + s.pl * .3); px[round(x), round(y)] = 'yb'[i // 2 % 2]; px.setdefault((round(x), round(y) + 1), 'k')
        return px
    def loc(s, u, v=0):                              # a point of the gun in his own px
        at, a = (s.set[0], s.set[1]) if s.set else (s.hand(), s.ang); a = math.radians(a); v = -v if math.cos(a) < -.17 else v; return at[0] + math.cos(a) * u - math.sin(a) * v, at[1] + math.sin(a) * u + math.cos(a) * v
    def spot(s, u, v=0):                             # and on the stage: x, y, height
        if s.whirl is not None: s.cell(); at, a, q = s.where; a = math.radians(a); return s.x + at[0] + math.cos(a) * u * q, s.y, -(at[1] + math.sin(a) * u * q) + s.lift
        if s.prone: at, a, q = s.lies(); return s.x, s.y + at[1] + u * q * (1 if a > 0 else -1) + 8, s.lift + 8
        if s.axis: w = 1 if s.axis == 'up' else -1; h = s.p.near; return s.x + h[0] - v * w, s.y + u * .62 * w, max(1, s.lift - h[1])
        return s.world(s.loc(u, v))
    def mouth(s): return s.spot(LONG[s.level])
    def tick(s):
        super().tick(); t = s.c.t; s.jaw += (max(s.bite, .12 + .1 * math.sin(t * .13) if s.calm else .1) - s.jaw) * .55
        if s.weapon and not s.hidden: breathe_out(s.c, s.level, lambda u, v: s.spot(u, v), s.f, s.load)
    def swept(s, n=4):                               # the gun's own way: 1 a torn grey rag, 2 a broad gold moon, 3 five burning claws
        T = s.trail[-n:]; o = {}
        if len(T) < 2 or not (T[-1][5] or T[-2][5]): return o
        R = LONG[s.level]; segs = []
        for a, b in zip(T, T[1:]):
            if a[5] or b[5]: m = max(8, int(abs(b[4] - a[4]) * R / 30)); segs += [(lerp(a[0], b[0], j / m) - s.x, lerp(a[2], b[2], j / m), lerp(a[3][0], b[3][0], j / m), lerp(a[3][1], b[3][1], j / m), lerp(a[4], b[4], j / m)) for j in range(m)]
        N = len(segs)
        for i, (dx, up, hx, hy, ang) in enumerate(segs):
            k = (i + 1) / N; a = math.radians(ang); r1 = R + (0, 0, 1, 2)[s.level]; r0 = lerp(r1 - 1, (0, R * .55, R * .35, R * .3)[s.level], k ** 1.3); r = r0
            while r <= r1:
                w = (r - r0) / max(1, r1 - r0); q = (round(dx * s.f + hx + math.cos(a) * r), round(hy + math.sin(a) * r - up)); r += .5; torn = soft(i * .25, r * .9, 3)
                if q[1] > 4 or torn > .35 + k * 1.1: continue
                if s.level == 3 and r % 5.5 > 1.6 + 3.6 * k: continue
                o[q] = ('y' if k > .55 and w > .4 else 'b') if s.level == 1 else ('W' if k > .5 and w > .62 else 's' if k > .3 and w > .2 else 'o') if s.level == 2 else ('W' if k > .8 and w > .5 else 's' if k > .6 else 'o' if k > .32 else 'r')
        return o
    def draw(s, sc):
        if s.whirl is not None and s.ring:           # the turn leaves its way as a flat band, behind him where it passed behind
            for back in (True, False):
                px = {}; N = len(s.ring)
                for i, (th, hot) in enumerate(s.ring):
                    a = math.radians(th)
                    if (math.sin(a) < 0) != back: continue
                    k = (i + 1) / N; r1 = LONG[s.level] + 6; r0 = lerp(r1 - 1, r1 * .55, k); r = r0
                    while r < r1:
                        w = (r - r0) / (r1 - r0); q = (round(math.cos(a) * r), round(-6 + math.sin(a) * r * .42)); r += .5
                        if soft(i * .2, r, 3) > .3 + k or s.level == 3 and r % 6 > 2 + 4 * k: continue
                        T = 'Wsor' if hot else ('yybb', 'Wsoo', 'soor')[s.level - 1]; px[q] = T[0 if k > .75 and w > .45 else 1 if k > .45 else 2 if k > .2 else 3]
                if px: sc.put(Cell(ink(px), True), s.x, s.y, lift=s.lift, shadow=False, z=-1 if back else 1.5)
        if s.prone:                                  # flat over the grass: his whole shape lies under him
            c = s.cell(); at, a, q = s.lies(); m = at[1] + LONG[s.level] * q * (1 if a > 0 else -1); sc.flat(Cell({(x, y): 'g' for x, y in c.px if (y - m) * a < 0}), s.x, s.y + 4); sc.put(c, s.x, s.y, lift=s.lift, shadow=False, z=s.z + .5); return
        if s.axis == 'up' or s.low:                  # the gun's own shadow, where it hangs out past him
            n = LONG[s.level] * (.62 if s.axis else .9); px = shape(lambda u, v: 'g' if 0 <= u <= n and abs(v) < 3 * math.sin(math.pi * min(1, .25 + u / n * .75)) ** .5 else None, 90 if s.axis else s.ang, (n, 4)); sc.flat(Cell({(x * (1 if s.axis else s.f), y): 'g' for x, y in px}), s.x + (6 if s.axis else 0), s.y)
        super().draw(sc)
def turn_mid(q, deg, mid=-11): c = rot(Cell({(x, y - mid): v for (x, y), v in q.px.items()}), deg); return Cell(tidy({(x, y + mid): v for (x, y), v in c.px.items()}), True)
def breathe_out(c, level, spot, f, load=0):          # what it gives off while it is only carried
    t = c.t
    if level == 1 and t % 11 == 0: x, y, u = spot(4.5, -4); c.puff(x, y, u, 1.8, 'Wyb', 22, vx=.16 * f, vu=.5, grow=1.7, z=1)
    if level == 2 and t % 31 in (0, 2):              # the touch hole spits: a short sheaf of sparks, bent over by their own weight
        x, y, u = spot(-2.5, -6)
        for i in range(3): c.bit(x + i * f, y + 1, u + 1, (.35 + .45 * i + random.uniform(-.1, .1)) * f, 0, 2.3 - .35 * i, .19, 15, 'WWsso', streak=5)
    if level == 3:
        if t % 34 < 8 and t % 2 == 0: x, y, u = spot(HINGE + 12, -7); c.puff(x, y + 1, u, 2.1 + (t % 34) * .14, 'WWyb', 16, vx=.9 * f, vu=.5, grow=1.6, z=5)
        if t % 9 == 0: x, y, u = spot(HINGE + random.uniform(3, 10), 5); c.bit(x, y + 1, max(1, u), 0, 0, 0, .12, 15, 'ssor', streak=3)
class Scrap(Piece):                                  # a lump of shell: it falls clear of him, passes behind him, lies flat, and shrinks away
    last = 9999                                      # the stage's time at which the clip loops: all is gone by then
    def __init__(s, c, p): s.__dict__.update(p.__dict__); s.c = c; s.end = 0; s.room = random.uniform(26, 40); s.side = 1 if s.x >= c.me.x else -1
    def step(s):
        s.end = s.end or s.c.t > s.last - 9 - (s.room - 26) / 2
        if s.end: s.end += 1; return
        super().step(); d = s.x - s.c.me.x; close = not getattr(s, 'free', 0) and -34 < s.y - s.c.me.y < 14
        if s.down: s.end = s.lie >= s.rest or close and abs(d) < 22; return
        if close and s.t > s.wait:                   # it is turned aside while it flies, so it lands clear
            if abs(d) > 6: s.side = 1 if d > 0 else -1
            left = (s.vu + math.sqrt(max(0, s.vu * s.vu + 2 * s.g * max(0, s.up)))) / s.g
            if (d + s.vx * left) * s.side < s.room: s.vx += s.side * min(.9, (s.room - (d + s.vx * left) * s.side) / max(2, left))
    def draw(s, sc):
        size = 1 - s.end / 8
        if size <= .2: return
        k = int(max(0, s.t - s.lie - s.wait) * s.spin) % 4; turn = lambda k: {((x, y), (-y, x), (-x, -y), (y, -x))[k]: v for (x, y), v in s.px.items()}; px = turn(k); span = lambda i: max(q[i] for q in px) - min(q[i] for q in px)
        if s.down: px = turn((k + 1) % 4) if span(1) > span(0) else px; low = max(y for _, y in px); px = {(x, y - low): v for (x, y), v in px.items()}
        q = Cell(px, s.glow); q = squash(q, size, size) if size < 1 else q
        sc.put(q, s.x, s.y, lift=s.up, shadow=not s.down and s.up < 40, z=min(s.z, s.c.me.y - s.y - .2) if abs(s.x - s.c.me.x) < 26 else s.z)
def litter(c, act, power=1.8, n=6, way=0, up=1.9, rest=9):       # broken: the shell flies apart, little of it stays
    if act.hidden: return
    act.stunned = 0; had = len(c.pieces); shatter(c, act, n, power, None, up, rest, 3, way); c.pieces[had:] = [Scrap(c, p) for p in c.pieces[had:]]; c.burst('ember', act.x, act.y, act.high, 5, 2.2, lift=1.5, life=12)
class Mob(Foe):                                      # comes at him, keeps its room; its last blow kills it there and then
    falls = False; ablaze = False; air = 0; life = 2; hurt = 0; dying = 0; last = False; wall = 999; gap = 17; floor = None
    bits = 6
    def wreck(s, power=1.8, n=6, way=0): litter(s.c, s, power, min(n, s.bits) if not s.big else n, way)
    def come(s, me, far=22, speed=.4): s.speed = speed; s.way = lambda: (me.x + (far if s.x > me.x else -far), me.y + (s.y0 - me.y) * .35); return s
    def to(s, x, y, speed=1): s.speed = speed; s.way = (x, y); return s
    def hit(s, *a, hurt=1, **k):
        if s.hidden or s.dying: return
        k['scrap'] = False; super().hit(*a, **k); s.hurt += hurt
        if s.falls and not s.big: s.air = 1; return
        if s.last or s.hurt >= s.life and not s.big: s.dying = 3; s.blown = (s.vx > 0) - (s.vx < 0)
    def tick(s):
        super().tick(); s.x = min(s.x, s.wall)
        if s.air:                                    # thrown: it breaks where it comes down, if it burns it goes up there
            s.air += 1; s.ablaze and s.air % 2 and s.c.burst('ember', s.x, s.y, s.high + s.lift, 2, .8, lift=1, life=14, streak=3)
            if s.lift <= 0 and s.air > 3 or s.air > 40: s.flash = s.air = 0; s.wreck(1.5, 6, 0); s.ablaze and [burning(s.c, s.x + d, s.y + 1 + abs(d) % 3, 8 - abs(d) * .4, 18 + 2 * abs(d), i) for i, d in enumerate((0, -7, 8))]
            return
        if s.dying:
            s.dying -= 1
            if not s.dying: s.flash = 0; s.wreck(2.6 if s.big else 2, 13 if s.big else 6, s.blown * .8)
        if s.hidden or s.grip or s.lift > 0: return
        me = s.c.me; g = s.gap + 6 * s.big; d = s.x - me.x
        if me.solid and me.lift < 4 and abs(s.y - me.y) < 10 and abs(d) < g: s.x += (1 if d >= 0 else -1) * min(2.5, g - abs(d))
        for o in s.c.foes:
            d = s.x - o.x; m = (s.w + o.w) * .95
            if o is not s and not o.hidden and o.lift <= 0 and abs(o.y - s.y) < 9 and abs(d) < m: s.x += (.7 if d > 0 or d == 0 and id(s) > id(o) else -.7) * (.3 if s.big else 1)
def add(c, x, y, big=False): y += c.dy; f = Mob(c, x, y, big, 'left' if x > c.me.x else 'right'); f.y0 = y; return f
def film(c, g, most=420):                            # as long as his script is, so nothing is cut off; what still runs beside it is named
    over = []; c.scripts = []; X = []
    def main(): yield from g; over.append(1)
    said = io.StringIO()
    with contextlib.redirect_stdout(said):
        c.run(main(), n=1)
        while not over and len(c.sc.frames) < most: c.run(*c.scripts, n=1); X.append(c.me.x)
    film.end = c.t; c.sc._close(); left = len(c.scripts); print(f'warning: {left} left at {len(c.sc.frames)}') if left or not over else None; os.environ.get('CHECK') and print(f'[{len(c.sc.frames)} f, he x {min(X):.0f} to {max(X):.0f}]'); return c.sc.frames
def then(n, fn, *a, **k): yield from wait(n); fn(*a, **k); yield
def looped(fn):                                      # drawn twice: the first run tells when the clip ends, so no lump of shell is cut off by the loop
    def g(level):
        Scrap.last = 9999; fn(level); Scrap.last = film.end; return fn(level)
    return g
REST = {1: (P(sink=0, lean=-.03, near=(8, -5), feet=((4, 0), (-4, 0))), -16), 2: (P(sink=0, lean=-.04, near=(10, -4), feet=((5, 0), (-5, 0))), -2), 3: (P(sink=0, lean=-.06, near=(10, -4), feet=((6, 0), (-6, 0))), -5)}
def mark(c, cell, x, y, n=40):                       # what lies in the grass: whole at first, then torn open bit by bit, gone in 40 frames
    t0 = c.t; r = random.randrange(99); n = max(12, min(n, Scrap.last - t0 - 4))
    def d(sc, t):
        k = (t - t0) / n
        if k < 1: sc.flat(Cell({q: v for q, v in cell.px.items() if k < .3 or soft(q[0] * .7 + r, q[1] * 1.4, r) > (k - .3) * 1.45}, cell.glow), x, y)
    c.each.append(d)
def stage_(level, foes, x=50, y=74, seed=60, dy=0):
    c = Stage(seed=seed + level); c.dy = dy; c.floor = lambda cell, x, y: mark(c, cell, x, y); foes = [(f[0], f[1] + dy, *f[2:]) for f in foes]; me = Gunner(c, x, y + dy, 'bicorn', level, None, None, 0); me.weapon = me.gunpx; me.reach_ = LONG[level]; me.rest, me.restang = REST[level]; me.p = me.rest; me.ang = me.restang; fs = [Mob(c, *f) for f in foes]
    for f in fs: f.y0 = f.y
    return c, me, fs
def arms(level):                                     # it lives in his hands: he stands, walks, looks back, runs, stands
    c, me, _ = stage_(level, (), 56)
    def run():
        yield from me.stand(36); yield from me.go(40, 1.4 - .1 * level, False, me.rest); yield from me.settle(4); yield from me.stand(6); yield from me.go(-40, 2.6 - .2 * level, True, me.rest); me.dir = 'right'; yield from me.settle(6); yield from me.stand(18)
    return film(c, run())
def ball_px(r=3, hot=False):
    T = 'Wsor' if hot else 'Wybn'; return ink({(a, b): T[0] if (a, b) in ((-1, -1), (-1, -2), (-2, -1)) and r > 2 or (a, b) == (-1, -1) else T[1] if a + b < -1 else T[2] if a + b < 2 else T[3] for a in range(-5, 6) for b in range(-5, 6) if math.hypot(a, b) < r + .2})
def chain_px(k, l=6):
    a = k * .8; u, v = math.cos(a), math.sin(a); px = {(round(u * i), round(v * i)): 'y' if i % 2 else 'b' for i in range(-l, l + 1)}
    for d in (-1, 1): px.update({(x + round(u * l * d), y + round(v * l * d)): q for (x, y), q in ball_px(2).items()})
    return ink(px)
def flame_px(h, w, t, seed=0, tones='Wsor'):         # one tongue: broad low, bent by the wind, its tip torn off
    px = {}
    for b in range(round(h) + 1):
        q = b / max(1, h); e = w * max(0, 1 - q) ** .7 * (.8 + .35 * soft(seed, b - t * 2, 2)); o = math.sin(b * .45 - t * .7 + seed) * 1.6 * q
        for a in range(-math.ceil(e) - 2, math.ceil(e) + 3):
            j = abs(a - o) / max(.3, e)
            if j <= 1.1 and not (q > .72 and soft(seed + 9, b - t * 3, 4) < .3): px[a, -b] = tones[0] if j < .4 and q < .45 else tones[1] if j < .65 and q < .7 else tones[2] if q < .85 else tones[3]
    return px
def crown(c, x, y, size=1.0, hot=False, z=2):             # earth thrown up as a crown of torn jets, each on its own arc, turf on their tips
    t0 = c.t; r = random.Random(c.t * 7 + int(x)); m = 7; J = [(-90 + (i - 3) * 15 + r.uniform(-6, 6), (6.7 - abs(i - 3) * .75) * r.uniform(.78, 1.1) * size ** .5, r.uniform(1, 1.5)) for i in range(m)]
    c.jolt = max(c.jolt, round(2 + 2 * size)); c.dust(x - 7 * size, y, 6, -1); c.dust(x + 7 * size, y, 6, 1)
    R = round(8 * size); s_ = r.randrange(99); c.floor(Cell({(a, b): 'k' if q < .5 else 'w' if q < .75 else 'u' if b < 0 or q < .85 else 'g' for a in range(-R - 3, R + 4) for b in range(-R // 2 - 1, R // 2 + 2) for q in (math.hypot(a, b * 2.3) / R + (soft(a, b, s_) - .5) * .5,) if q < 1.05}), x, y)
    c.burst('ember' if hot else 'dirt', x, y, 8, round(6 * size), 1.7, lift=4.2 * size ** .5, shape='chip', rest=40, glow=hot, life=30); c.burst('turf', x, y, 6, round(4 * size), 2.1, lift=3.4, shape='leaf', rest=34, glow=False, life=34)
    def d(sc, t):
        k = t - t0 + 1
        if k > 17: return
        px = {}
        for a, v, w in J:
            a = math.radians(a); s0 = max(0, (k - 5) * .115); n = 26
            for i in range(n + 1):
                s = s0 + (1 - s0) * i / n
                if s0 >= 1: break
                px_, py_ = math.cos(a) * v * s * k * 1.05, math.sin(a) * v * s * k + .31 * k * k * s; h = (3.1 * (1 - s) ** .8 + 1 + 1.3 * (soft(i * 1.7, a * 9 + k * .6, s_) - .4)) * w * size ** .5 * (1 - max(0, k - 9) * .09)
                if py_ > 1 or py_ > -2 and abs(px_) > 9 * size: continue
                for e in range(-3, 4):
                    if abs(e) <= h: q = round(px_ + e), round(py_); tone = ('W' if k < 3 and abs(e) < h * .5 else 's' if e < 0 or k < 4 else 'o' if e < h * .5 else 'r') if hot or k < 2 else 'g' if s > .86 and e < 1 else 'u' if e < -h * .15 or soft(e, i, s_) > .72 else 'w'; px[q] = tone
        if px: sc.put(Cell(ink(px), hot), x, y + 1, shadow=False, z=z)
    c.each.append(d)
def strike(c, f, level, way=1, size=1.0, z=6, turn=0):            # where iron or shot lands: 1 a torn white star, 2 a sheaf of gold, 3 three burning rips
    t0 = c.t; r = random.randrange(99); X, Y, U = f.x - 4 * way, f.y + 2, f.high + f.lift + 1
    J = {1: [(a, l) for a, l in ((-20, 9), (70, 7), (160, 6), (250, 8))], 2: [(-70 + 28 * i + (i % 2) * 6, 15 - abs(i - 3) * 1.5) for i in range(6)], 3: [(-38, 17), (0, 21), (36, 17)]}[level]
    def d(sc, t):
        k = t - t0
        if k > 4: return
        px = {}
        for i, (a, l) in enumerate(J):
            L = l * size * (.7, 1, 1.1, 1.1, 1)[k]; s0 = (0, 0, .25, .5, .75)[k]
            def ray(u, v):
                q = u / L; v += (2.6 * math.sin(q * 3) * (i - 1) if level == 3 else 0)
                if not s0 <= q <= 1 or abs(v) > (1.5 + .5 * level) * size ** .5 * (1 - q) ** .6 * (1.25 - .2 * k): return
                return 'W' if k < 2 and q < .7 else ('y', 's', 'o')[level - 1] if k < 3 else ('b', 'o', 'r')[level - 1]
            px.update(shape(ray, turn + (a if way > 0 else 180 - a), (L, 5)))
        sc.put(Cell(ink(px) if k < 4 else px, True), X, Y, lift=U, shadow=False, z=z)
    c.each.append(d); a = 0 if way > 0 else 180; c.burst(('steel', 'spark', 'ember')[level - 1], X, Y, U, round((3, 6, 8)[level - 1] * size), 2.6, a, 100, lift=1.5, life=13, streak=(0, 4, 5)[level - 1], shape='shard')
def blast(c, x, y, up, f_, level, size=1.0, ang=0, smoke=1, on=None, z=5):     # out of the mouth: 1 a ragged burst, 2 a gold lance and a ring of smoke, 3 the beast's breath
    t0 = c.t; r = random.randrange(99); w = ang if f_ > 0 else 180 - ang; ca, sa = math.cos(math.radians(ang)) * f_, math.sin(math.radians(ang)); c.lit(x + 14 * f_ * abs(ca), y, (18, 26, 34)[level - 1] * size, 3 + level, 'sso'[level - 1])
    at = [x, y, up, ang]                             # it hangs on the mouth while the gun is thrown up, then it is left in the air
    def d(sc, t):
        k = t - t0; px = {}
        if k > (3, 5, 7)[level - 1]: return
        if on and k < 3: at[0], at[1], at[2] = on.mouth()
        x, y, up, ang_ = at; return draw_(sc, k, px, x, y, up, ang_)
    def draw_(sc, k, px, x, y, up, ang):
        if level == 1:
            for i in range(7):
                a = ang - 75 + 25 * i + (i * 37 + r) % 13; L = ((9, 15, 12, 7)[k] * (1 - abs(i - 3) * .13)) * size
                px.update(shape(lambda u, v: None if not (k - 1) * 3 <= u <= L or abs(v) > 2.6 * size * (1 - u / L) ** .5 else 'W' if k < 2 and u < L * .55 else 's' if u < L * .75 and k < 3 else 'o', a, (L, 4)))
        elif level == 2:
            L = (22, 38, 34, 24, 14, 8)[k] * size; u0 = (0, 0, 6, 16, 25, 32)[k] * size; W = (4, 5.6, 4.6, 3.4, 2.2, 1.2)[k] * size
            def lance(u, v):
                q = (u - u0) / L
                if not 0 <= q <= 1: return
                j = abs(v) / max(.1, W * min(1, q * 4 + .35) * (1 - q) ** .6) + (soft(u * .7 + r, v + k * 9, r) - .45) * .9 * q
                return None if j > 1 else 'W' if j < .5 and k < 4 else 's' if j < .85 else 'o'
            px = shape(lance, ang, (L + u0, W + 3))
            if k < 3:
                for a in (-64, 64, -118, 118): px.update({p: v for p, v in shape(lambda u, v: None if not 0 <= u <= 11 * size or abs(v) > 2.1 * (1 - u / 11 / size) ** .7 else 'W' if u < 5 else 's', ang + a, (12 * size, 3)).items() if p not in px})
        else:
            for i in range(5):                       # five tongues that wind round each other and curl at the end
                a = ang + (i - 2) * 11; L = (20, 34, 42, 44, 42, 38, 32, 24)[k] * size * (1 - abs(i - 2) * .14); u0 = (0, 0, 0, 5, 13, 21, 28, 34)[k] * size * .8
                def tongue(u, v):
                    q = u / L; m = math.sin(q * 5 - k * .8 + i * 1.7) * 3.4 * q + (i - 2) * 3 * q * q; h = (4.2 * size) * (1 - max(0, q)) ** .55 * (.5 + .7 * q) * (1.1 - k * .08)
                    if u < u0 or q > 1 or abs(v - m) > h or soft(u * .6 + r, v * .8 + i * 7 - k, i) < (k - 3) * .13: return
                    j = abs(v - m) / h; return 'W' if j < .5 and q < .5 and k < 4 else 's' if j < .6 and q < .75 and k < 6 else 'o' if j < .85 or k < 2 else 'r'
                new = shape(tongue, a, (L, 12)); px.update({p: v for p, v in new.items() if 'rosW'.find(v) > 'rosW'.find(px.get(p, 'r')) or p not in px})
        sc.put(Cell({(a * f_, b): v for (a, b), v in ink(px).items()}, True), x, y + 1, lift=up, shadow=False, z=z)
    c.each.append(d); c.burst('ember', x, y, up, round((4, 9, 15)[level - 1] * size), (2.6, 4, 3.6)[level - 1], w, (90, 30, 70)[level - 1], lift=(.9, .8, 1.6)[level - 1], life=(11, 14, 22)[level - 1])
    if not smoke: return
    if level == 1: [c.puff(x + ca * (5 + 5 * i), y, up - sa * 6 + (0, 4, -2)[i], 3.6 - i * .5, 'yybn', 17, vx=ca * .9, vu=(.3, .7, .1)[i], wait=3 + i, grow=1.3, z=2) for i in range(3)]
    if level == 2: [c.puff(x + ca * (9 + 8 * i), y, up - sa * (8 + 7 * i) + (0, 3, -1, 2, 0)[i], (4.4, 5, 4, 3, 2.2)[i] * size, 'WWWyb', 19, vx=ca * (.9 + .35 * i), vu=.25 + .12 * (i % 2), wait=4 + i // 2, grow=1.25, z=2) for i in range(5)]
    if level == 3: [c.puff(x + ca * (12 + 7 * i), y, up - sa * (9 + 6 * i) + (2, 7, 3, 9)[i], 3.6 + (i % 2), 'uwnk', 20, vx=ca * (1.3 - .2 * i), vu=.9 + .2 * (i % 2), wait=5 + i, grow=1.2, z=1) for i in range(4)]
def burning(c, x, y, h=7, n=30, wait_=0):            # a tuft that burns down, then ash
    t0 = c.t + wait_; s_ = random.randrange(99)
    def d(sc, t):
        k = t - t0
        if 0 <= k < n: z = min(1, (k + 1) / 4) * (1 - (k / n) ** 2); sc.put(Cell(ink(flame_px(h * z + 1, 2.2 * z + .3, k, s_, 'soor')), True), x, y, shadow=False, z=0); k % 5 == 0 and c.rise_('ash', x, y, h, 1, 2, .5, 14)
    c.each.append(d)
def scar(c, x0, x1, y, level):                       # what a shot tears out of the grass: a few ragged blots, no two alike; the third level's smoulder
    a, b = sorted((x0, x1)); r = random.randrange(99); px = {}; x = 0; n = 0
    while x < b - a - 3:
        l, h, o = random.uniform(3, 6.5) + .5 * level, random.uniform(1.1, 1.9) + .3 * level, random.uniform(-2.6, 2.6); x += l
        for i in range(-9, 10):
            for j in range(-5, 6):
                q = math.hypot(i / l, j / h) + (soft(x + i, j * 1.6 + r, r) - .5) * 1.1
                if q < 1: px[round(x + i), round(o + i * .12 * math.sin(r + n) + j)] = ('g', 'w' if j < 1 else 'g', 'k' if q < .45 else 'w')[level - 1] if q < .62 else ('w' if level == 1 and q > .9 and j > 0 else 'g') if level < 3 else 'w' if j > 0 else 'g'
        level == 3 and n % 2 == 0 and burning(c, a + x, y + 2 + o, 3 + n % 3, 18 + 5 * n, n); n += 1; x += l + random.uniform(3, 11)
    c.floor(Cell(px), a, y + 1)
class Fly:
    """1 the ball: iron, straight, throws what it meets. 2 the chain: it whirls low, wide, takes their legs. 3 grape: a fan of red shards, short"""
    def __init__(s, c, x, y, up, kind, f_, v, far, power, vy=0, level=1, on=None): s.c, s.x, s.y, s.up, s.kind, s.f, s.v, s.left, s.power, s.vy, s.level, s.on = c, x, y, up, kind, f_, v, far, power, vy, level, on; s.t = 0; s.had = set(); s.x0 = x; s.long = random.randrange(6, 11); c.each.append(s.draw)
    def end(s):
        if s.kind == 'grape': s.c.burst('dirt', s.x, s.y, 1, 2, 1, lift=1.6, shape='chip', rest=8, glow=False, life=14); s.level == 3 and random.random() < .5 and burning(s.c, s.x, s.y + 1, 4, 16)
        s.left = 0
    def draw(s, sc, t):
        if s.left <= 0: return
        s.t += 1; f = s.f; s.x += s.v * f; s.y += s.vy; s.left -= s.v; c = s.c
        if s.kind == 'grape': sc.put(Cell(ink({(round(-f * i), round(-i * s.vy / s.v) + j): 'Wsorr'[min(4, i * 5 // s.long)] for i in range(s.long) for j in ((0, 1) if i < s.long * .6 else (0,))}), True), s.x, s.y + 1, lift=s.up, shadow=False, z=3)
        elif s.kind == 'ball':
            R = 2.6 + .5 * s.level; L = min(s.t * s.v, 13 + 7 * s.level); tail = {}
            for i in range(round(L)):
                q = i / L; h = R * (1 - q) ** .8 * (.7 + .6 * soft(i * .6, s.t * 1.5, 4))
                for b in range(-4, 5):
                    if abs(b) <= h and soft(i * .5 + s.t, b, 7) > q * .75: tail[-f * i, b] = ('WWyb', 'Wssy', 'Wsor')[s.level - 1][min(3, int(q * 3 + abs(b) / max(1, h)))]
            sc.put(Cell(ink(tail), True), s.x, s.y + 1, lift=s.up, shadow=False, z=2); sc.put(Cell(ball_px(R)), s.x, s.y + 1, lift=s.up, z=4)
        else:
            R = 8 + s.level; px = {}; now = s.t * 1.15
            for d in (0, math.pi):                   # its whirl is seen: two torn arcs behind the balls
                for i in range(15): a = now + d - i * .13; k = 1 - i / 15; px.update({(round(math.cos(a) * (R - j)), round(math.sin(a) * (R - j) * .5)): 'WWyyb'[min(4, int((1 - k) * 4 + j * .5))] for j in range(round(3 * k) + 1)})
            sc.put(Cell(ink(px), True), s.x, s.y + 1, lift=s.up, shadow=False, z=2); e = [(math.cos(now + d) * R, math.sin(now + d) * R * .5) for d in (0, math.pi)]; link = {(round(lerp(e[0][0], e[1][0], i / 14)), round(lerp(e[0][1], e[1][1], i / 14))): 'yb'[i // 2 % 2] for i in range(15)}
            for u, v in e: link.update({(x + round(u), y + round(v)): w for (x, y), w in ball_px(2).items()})
            sc.put(Cell(ink(link)), s.x, s.y + 1, lift=s.up, z=4); c.burst('turf', s.x, s.y, 1, 2, 1.8, lift=1.6, shape='leaf', rest=14, glow=False, life=16)
        for g in [g for g in near(c, s.x, s.y, {'ball': 8, 'chain': 13, 'grape': 6}[s.kind], {'ball': 9, 'chain': 15, 'grape': 6}[s.kind])]:
            if id(g) in s.had: continue
            s.had.add(id(g)); strike(c, g, s.level if s.kind != 'chain' else 1, f, .55 if s.kind == 'grape' else 1); s.on and s.on(g, s.kind)
            if s.kind == 'grape': g.hit(1.2 * f, s.vy * .3, .8, 20, hurt=.35); s.left = 0 if g.big else s.left; continue
            if s.kind == 'chain': g.hit(s.power * .5 * f, 0, 2.6, 34, 30 * f, hurt=1.1); c.jolt = 2
            else: g.hit(s.power * f, 0, 2.8, 32, 12 * f, hurt=1.3); c.jolt = 3 + s.level
            if g.big: s.left = 0 if s.kind == 'ball' else s.left; g.lean = .1 * f; g.x += (4 + 2 * s.level) * f
        if s.left <= 0 or not -30 < s.x < 210: s.end()
def crater(c, x, y, size, level, z=-5):                    # iron or shot into the ground: earth thrown up; at the third level fire comes with it
    crown(c, x, y, size, level == 3, z); c.jolt = max(c.jolt, 2 + level)
    if level == 2: c.burst('spark', x, y, 2, 10, 3.2, lift=2, life=14)
    if level == 3: [burning(c, x + d * size, y + 1 + (i % 2) * 2, 5 + 2 * (i % 2), 22 + i * 3, 3 + i) for i, d in enumerate((-14, 13, -7, 8))]
def plough(c, x0, x1, y, level): scar(c, x0, x1, y, min(2, level + 1) if level < 3 else 2)       # what his boots tear up
LOW = P(sink=4, lean=.08, near=(7, -5), feet=((10, 0), (-9, 0)))
AIRBACK = P(sink=0, lean=-.42, near=(2, -10), feet=((10, -4), (2, -1)), hat=(1, -2), plait=6)
def reach_of(me): return LONG[me.level] + 10
def rush(c, me, n=4):                                # a thrust: the air torn open ahead of the mouth, a wedge that splits
    t0 = c.t; lv = me.level; f = me.f; x, y, u = me.mouth(); T = ('Wyb', 'Wso', 'sor')[lv - 1]
    def d(sc, t):
        k = t - t0; px = {}
        if k >= n: return
        for s_ in (-1, 0, 1):
            L = (10, 13, 11, 8)[k] + 3 * lv - 4 * abs(s_); u0 = -8 + k * 5
            for i in range(round(u0), round(u0 + L)):
                q = (i - u0) / L; h = (1.6 + .5 * lv) * (1 - abs(2 * q - 1)) * (1 - k * .15)
                for b in range(-3, 4):
                    if abs(b) <= h: px[i, round(s_ * (5 + lv + i * .22) + b)] = T[0 if k < 2 and abs(b) < h * .5 else 1 if k < 3 else 2]
        sc.put(Cell({(a * f, b): v for (a, b), v in ink(px).items()}, True), x, y + 1, lift=u, shadow=False, z=5)
    c.each.append(d)
def shove(c, me, on=None, power=3.4, go=13):         # 1: his whole weight behind the gun, straight ahead, mouth first
    yield from me.play(Key(P(sink=3, lean=-.2, near=(-5, -6), feet=((2, 0), (-9, 0)), plait=-2), 6, 2, -3), Key(P(sink=3, lean=.36, near=(9, -7), feet=((12, 0), (-11, 0)), tail=5, plait=4), 2, -1, go, 'line', True)); rush(c, me)
    got = ahead(c, reach_of(me) + 2); [(strike(c, f, me.level, me.f), f.hit(power * me.f, 0, .6, 24, 0, hurt=.7), setattr(f, 'lean', .12 * me.f if f.big else 0)) for f in got]; c.stop = 2 if got else 0; c.jolt = 2 if got else 0; on and on(got)
    c.dust(me.x - 9 * me.f, me.y, 6, -me.f); yield from me.play(Key(P(sink=3, lean=.32, near=(8, -6), feet=((12, 0), (-11, 0))), 5, 3, 1))
def spin(c, me, turns=1, n=11, power=3.6, on=None, wind=6):      # 2: the gun goes round him once, he hangs against it
    x = me.x; me.calm = False; yield from me.play(Key(P(sink=3, lean=-.16, near=(3, -5), feet=((7, 0), (-7, 0))), wind - 3, 8, -1))
    me.whirl = 0; me.ring = (); had = set(); c.dust(me.x, me.y, 6, -me.f)
    for i in range(3): me.whirl = (-25, -44, -52)[i] % 360; yield
    a0, a1 = -52, 360 * turns + 14; last = a0
    for i in range(n * turns):
        k = (i + 1) / (n * turns); th = lerp(a0, a1, k ** 1.5 if k < .55 else 1 - (1 - k) ** 2 * 1.28 * .97 if k < 1 else 1); th = max(th, last); me.whirl = th; me.p = P(sink=2 + (i // 2) % 2, plait=5, feet=((6, -(i % 4 < 2)), (-6, -(i % 4 > 1)))); me.ring = tuple(list(me.ring) + [(lerp(last, th, j / 12), 0) for j in range(12)])[-40:]
        for f in list(c.foes):
            if f.hidden or id(f) in had: continue
            dx, dy = f.x - me.x, (f.y - me.y) / .42; a = math.degrees(math.atan2(dy, dx * me.f)) % 360
            if math.hypot(dx, dy) < LONG[me.level] + 20 and any(last <= a + 360 * q <= th for q in range(turns + 1)): had.add(id(f)); w = 1 if dx > 0 else -1; strike(c, f, me.level, w); f.hit(power * w, dy * .01, 2, 28, 14 * w, hurt=.7); c.stop = 1; c.jolt = 3; on and on([f])
        if i % 3 == 0: c.burst('turf', me.x + math.cos(math.radians(th)) * LONG[me.level] * me.f, me.y + math.sin(math.radians(th)) * 10, 1, 2, 1.6, lift=1.4, shape='leaf', rest=12, glow=False, life=14)
        last = th; yield
    for i in range(4): me.whirl = a1 + (4, 6, 4, 0)[i]; me.ring = me.ring[12:]; yield
    me.whirl = None; me.ring = (); me.ang = 6; me.p = P(sink=4, lean=.16, near=(8, -5), feet=((10, 0), (-8, 0))); c.dust(me.x + 8 * me.f, me.y, 5, me.f)
UP = lambda me, d=0, a=-82: ((14, -9 - d), a)        # breech on the ground before him, the mouth up
def lay_down(me, n=5): me.set = None; me.ang = -78; yield from me.play(Key(LOW, n, 0, how='both'))
def seat(c, me, k):                                  # the load is home: its band flares, a light runs down from the mouth
    me.load = k; me.new = c.t; x, y, u = me.spot(SPOT[me.level][k - 1] + 1.8, -4); c.burst('spark', x, y + 1, u, 4 + 2 * me.level, 1.7, lift=.9, life=9); c.jolt = max(c.jolt, 2); c.dust(me.x + 14 * me.f, me.y + 1, 4 + me.level, me.f)
def stamp(c, me, n):                                 # 3: up with it and the breech into the turf: the ground jumps, all that lay in his coat slides home
    yield from me.play(Key(P(sink=4, lean=.1, near=(8, -6), feet=((8, 0), (-7, 0))), 3, -30, 0)); yield from me.play(Key(P(sink=-1, lean=-.1, near=(9, -13), far=(5, -14), feet=((6, -3), (-4, -2)), hat=(0, -1)), 5, -82, 3, 'out', lift=8 + 2 * me.level))
    me.set = UP(me, 2); yield; yield from me.play(Key(P(sink=5, lean=.14, near=(9, -7), far=(5, -8), feet=((10, 0), (-9, 0)), hat=(0, -3)), 3, None, 3, 'into', lift=0)); me.set = UP(me, -1); X = me.x + 14 * me.f; crater(c, X, me.y + 1, .45 + .22 * me.level, me.level); c.stop = 2; me.bite = 1
    for f in near(c, X, me.y, 26 + 6 * me.level, 14): strike(c, f, me.level, 1 if f.x > me.x else -1, .7); f.hit(1.8 * (1 if f.x > me.x else -1), 0, 2.6, 30, 0, hurt=.4)
    for k in range(n): seat(c, me, k + 1); yield from wait(3 if k < n - 1 else 5)
    me.bite = 0
def shoot(c, me, braced=False, back=None, on=None, air=False):  # last in, first out: grape tears near, the chain mows, the ball goes through what is left and throws him
    lv = me.level; n = me.load; far = 190 if braced else 100; f0 = me.x; me.bite = 1.3
    for i, kind in enumerate(('grape', 'chain', 'ball')[-n:] if n else ()):
        X, Y, U = me.mouth(); y = me.y; me.load -= 1; v = {'ball': 10, 'chain': 6.5, 'grape': 9}[kind]; blast(c, X, Y, U, me.f, lv, {'grape': .6, 'chain': .62, 'ball': (.9, .95, 1.05)[lv - 1]}[kind] * (1.1 if braced else 1), me.ang, kind == 'ball', me); c.jolt = (2, 3, 5)[lv - 1] if kind == 'ball' else 2
        if kind == 'grape': [Fly(c, X + me.f * (2 - abs(j) * 2), y, U, 'grape', me.f, v - abs(j) * .5, (52 if not braced else 74) - abs(j) * 4 + random.randrange(8), 1, j * (.75 if not braced else .5), lv, on) for j in (0, -1, 1, -2, 2, -3, 3)]
        else: Fly(c, X, y, max(5, U - 2) if kind == 'ball' else 5, kind, me.f, v, far if kind == 'ball' else far * .75, 5 if kind == 'ball' else 3.6, 0, lv, on)
        if kind == 'ball': scar(c, X + 10 * me.f, X + (36 + 10 * lv) * me.f, y, lv)
        else: yield from me.play(Key(P(sink=3, lean=-.14, near=(3, -7), feet=((9, 0), (-8, 0)), hat=(0, -1), plait=2), 2, -12, -5, 'line'), Key(P(sink=4, lean=.04, near=(6, -5), feet=((10, 0), (-9, 0))), 4, -1, -1))
    if braced: yield from me.play(Key(P(sink=6, lean=.02, near=(2, -7), feet=((11, 0), (-10, 0)), hat=(0, -1), plait=5), 2, -9, -3, 'line')); me.bite = 0; g0 = me.x; yield from me.play(Key(LOW, 11, -2, -(8 + 4 * lv))); [plough(c, me.x + d * me.f, g0 + d * me.f + 5, me.y + i - 1, lv) for i, d in enumerate((-9, 10))]; c.dust(me.x - 9 * me.f, me.y, 6, -me.f); return
    back = (13, 26, 42)[lv - 1] if back is None else back; lift = (2, 6, 12)[lv - 1]; me.ang = 0; a = me.p
    for i in range(3): me.p = a.mix(P(sink=4, lean=-.1, near=(4, -6), feet=((10, 0), (-9, 0)), plait=2), (i + 1) / 3); me.x -= me.f; yield
    yield from me.play(Key(P(**{**AIRBACK.__dict__, 'near': (3, -9)}) if lv > 1 else P(sink=2, lean=-.28, near=(2, -8), feet=((9, -2), (-6, 0)), plait=3), 3 + lv, -26 - 6 * lv, -back * .5, 'out', lift=lift)); me.bite = 0
    if air: return
    if lv > 1: yield from me.play(Key(P(sink=1, lean=-.3, near=(4, -8), feet=((9, -3), (0, 0)), hat=(1, 0), plait=2), 1 + lv, -14, -back * .2, 'into', lift=0)); c.thud(me.x, me.y, .5 + .15 * lv)
    g0 = me.x; yield from me.play(Key(P(sink=6, lean=.22, near=(7, -5), feet=((11, 0), (-8, 0)), hat=(0, -1), plait=-3), 6 + 2 * lv, 4, -back * .3, 'out')); [plough(c, me.x + d * me.f, g0 + d * me.f + 4, me.y + i, lv) for i, d in enumerate((-6, 9)) if lv > 1]; c.dust(me.x + 8 * me.f, me.y, 5 + lv, me.f)
def a_light(level):                                  # empty: the shove, the turn, the stamp that seats what he carries; the shot; then the same shot braced
    c, me, fs = stage_(level, ((114, 74), (144, 66), (172, 80)), 52 + 4 * level); fs[0].come(me, 32 + 4 * level, .4); fs[1].come(me, 62, .3); fs[2].come(me, 92, .3)
    def run():
        yield from me.stand(5); say('Light, light: he shoves, then he turns'); keys.stick(1, 0); keys.tap('light'); yield from shove(c, me); keys.stick(); keys.tap('light'); yield from spin(c, me)
        say('Light: the stamp loads it. Light: it fires'); keys.tap('light'); yield from stamp(c, me, level); yield from lay_down(me, 4); keys.tap('light'); yield from shoot(c, me)
        for i, x in enumerate((196, 220, 246)): add(c, x, (76, 67, 81)[i]).come(me, 54 + 27 * i, 1.3)
        yield from me.settle(5); yield from me.go(52 + 4 * level - me.x, 1.4 + .5 * level, level > 2, me.rest) if level > 1 else me.stand(2); say('Hold light: he loads it and digs in' if level > 2 else 'Hold light: he digs in, the shot goes farther'); keys.press('light'); yield from stamp(c, me, level); yield from lay_down(me, 5)
        for i in range(7): me.p = P(sink=4 + (i % 4 < 2) * .6, lean=.08 + i * .01, near=(7, -5), feet=((11, 0), (-10, 0))); me.glow = i / 9; yield
        me.glow = 0; keys.let('light'); level < 3 or say('Let go: a longer shot, and he keeps his place'); yield from shoot(c, me, True); yield from me.settle(6); yield from me.stand(13)
    return film(c, run())
def under(c, x, y, R, stage, level):                        # it runs out flat over the grass: 1 a low torn wreath and earth, 2 gold with the chain riding it, 3 the ground stands up in fire
    t0 = c.t; c.scorch(x, y, 17 * R); c.lit(x, y, 56 * R, 6); T = ('Wsou', 'WWso', 'Wsor')[level - 1]
    def d(sc, t):
        k = t - t0
        if k > 11: return
        r1 = (12, 24, 33, 39, 43, 45, 46, 47, 47, 47, 47, 47)[k] * R; r0 = r1 * (0, .12, .3, .48, .62, .72, .8, .85, .9, .93, .96, .98)[k]; px = {}
        for a in range(-round(r1) - 8, round(r1) + 9):
            for b in range(-round(r1 * .5) - 5, round(r1 * .5) + 5):
                e = math.hypot(a, b * 2.1); th = math.atan2(b * 2.1, a); w = 1 + .2 * math.sin(th * 11 + 1) * math.sin(th * 5) + (soft(a, b, 4) - .5) * .3
                if r0 * w < e < r1 * w and soft(a * .8, b, 9) > (k - 4) * .12: q = (e - r0 * w) / max(1, (r1 - r0) * w); px[a, b] = T[0] if q > .3 and k < 2 or q > .7 and k < 4 else T[1] if q > .45 and k < 7 else T[2] if q > .2 else T[3]
        sc.flat(Cell(ink(px), True), x, y)
        m = 6 + 3 * stage
        for i in range(m):                           # tongues on the rim, the near ones lower than his boots; the third level's stand as high as he
            th = i / m * math.tau + .2; h = (6, 13, 17, 17, 14, 11, 8, 5, 3, 0, 0, 0)[k] * (.7, .9, 1.5)[stage - 1] * (1 if math.sin(th) < .2 else .55)
            if h > 2: sc.put(Cell(ink(flame_px(h, (2.6, 3, 4.4)[stage - 1], t, i * 3, T if level != 2 else 'WWso')), True), x + math.cos(th) * r1 * .95, y + math.sin(th) * r1 * .46, shadow=False, z=0)
        if stage > 1:
            for i in range(2): th = k * .36 + i * math.pi; X, Y = x + math.cos(th) * (r1 + 5), y + math.sin(th) * (r1 + 5) * .47; sc.put(Cell(chain_px(k + i, 7)), X, Y, lift=5, z=1); c.burst('turf', X, Y, 2, 2, 1.4, lift=1.6, shape='leaf', rest=14, glow=False, life=18)
        if stage > 2 and k == 1: [c.bit(x + math.cos(i * .33) * 20, y + math.sin(i * .33) * 9, 6, math.cos(i * .33) * 5.5, math.sin(i * .33) * 2.6, 1.4, .12, 20, 'Wsor', streak=7) for i in range(19)]
    c.each.append(d); c.burst('dirt', x, y, 3, round(16 * R), 3.4, lift=2.4, shape='chip', rest=20, glow=False, life=30); c.burst('turf', x, y, 3, round(14 * R), 3.8, lift=2.2, shape='leaf', rest=20, glow=False, life=30)
    if stage == 3: [burning(c, x + math.cos(i * 1.1) * 50, y + math.sin(i * 1.1) * 21, 7, 26 + i * 2, 4 + i) for i in range(6)]
def buckle(G, n=70): G.lean = .24; G.stunned = n; G.shake = 1
def struck(me, foe, way=-1):                         # a blow taken: the foe throws itself at him, he goes back a step
    foe.way = None; x = foe.x; foe.lift = .1; foe.vu = 2.2; foe.vx = (me.x - x) * .11
    yield from wait(7); foe.vx = -foe.vx * .5; me.flash = 2; me.c.jolt = 4; me.c.stop = 1; me.c.burst('blood', me.x, me.y + 1, 12, 7, 2.4, 0 if way > 0 else 180, 90, lift=1.4)
    yield from me.play(Key(P(sink=3, lean=-.3 * way * me.f, near=(4, -9), feet=((6, -1), (-7, 0)), hat=(0, -2), plait=4), 5, -24, 10 * way * me.f))
READY = P(sink=5, lean=.12, near=(7, -5), feet=((8, 0), (-7, 0)))        # tap and hold begin alike: he drops on to his knees over the gun
FAR = {1: 46, 2: 58, 3: 84}; BUTT = {1: 25, 2: 23, 3: 28}
BACKGUN = P(sink=3, lean=.2, near=(10, -4), feet=((8, 0), (-7, 0)))
BRACED = P(sink=5, lean=.34, near=(9, -3), feet=((9, 0), (-9, 0)))
FLY = P(sink=0, lean=.5, near=(12, -3), feet=((-4, -3), (-12, -6)), tail=10, plait=-6, hat=(-1, 0))
SKID = P(sink=5, lean=-.12, near=(8, -4), feet=((13, 0), (-3, 0)), plait=6, hat=(1, -1))
VREADY = dict(up=P(sink=5, near=(10, -9), far=(-8, -8), feet=((1, 0), (-1, 0)), tail=2), down=P(sink=5, near=(-10, -4), far=(6, -5), feet=((-1, 0), (1, 0))))
VSKID = dict(up=P(sink=6, near=(10, -10), far=(-9, -6), feet=((2, -1), (-2, 0)), hat=(0, -2), tail=2), down=P(sink=7, near=(-10, -4), far=(8, -4), feet=((-2, 1), (2, 0)), hat=(0, 1), tail=2))
def wake(c, me, ux, uy, k0):                         # the way he came: rags of air, at the third level of fire; laid along the leap
    lv = me.level; x, y, u, t0, r = me.x - 12 * ux, me.y - (10 if uy > 0 else 17) * uy * (1 if not ux else .7), 10 + me.lift, c.t, random.randrange(99); T = ('Wyb', 'Wso', 'sor')[lv - 1]; w = math.degrees(math.atan2(-uy, -ux)); f = -1 if ux < 0 else 1
    def d(sc, t):
        k = t - t0; px = {}
        if k > 4: return
        for j in (-1, 0, 1) if ux else (-1.3, 1.3):
            L = (16 + 5 * lv - 5 * abs(j)) * (1 - k * .17) * k0
            def rag(a, b):
                b -= j * 6 + a * j * .06
                if 0 <= a < L and abs(b) <= (1.2 + .5 * lv) * (1 - a / L) * (1 - k * .15) and soft(a * .5 + r, j * 9, r) > k * .14: return T[0 if k < 2 and a < L * .4 else 1 if k < 3 else 2]
            px.update(shape(rag, w, (L, 10)))
        if px: sc.put(Cell(ink(px), True), x, y, lift=u, shadow=False, z=-2 - 12 * (uy > 0))
    c.each.append(d)
def furrow(c, x0, y0, x1, y1, level):                # what the leap leaves: 1 two scuffs of his heels, 2 a torn furrow with sparks in it, 3 the way burns behind him
    a = math.degrees(math.atan2(y1 - y0, x1 - x0)); ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); r = random.randrange(99); N = (4, 7, 9)[level - 1]
    for i in range(N):
        k = min(1, (.72 + .26 * i / N) if level == 1 else (i + .5 + random.uniform(-.3, .3)) / N); o = (3.5 + level * .5) * (1 if i % 2 else -1) + random.uniform(-1, 1); x, y = lerp(x0, x1, k) - sa * o, lerp(y0, y1, k) + ca * o * .7; l, h = random.uniform(3.4, 5.6) + level * .6, random.uniform(1.3, 1.9) + .25 * level; px = {}
        for u in range(-11, 12):
            for v in range(-11, 12):
                q = math.hypot((u * ca + v * sa) / l, (-u * sa + v * ca) / h) + (soft(u + r + i * 7, v * 1.3, r) - .5) * 1.2
                if q < 1: px[u, v] = ('k' if level == 3 or q < .28 else 'w') if q < .6 else 'g' if v < 0 or level < 3 else 'w'
        c.go(then(round(k * 7), c.floor, Cell(px), x, y + 1))
        if level == 2 and i % 2: c.go(then(round(k * 7) + 1, c.burst, 'spark', x, y, 1, 3, 1.4, lift=1.7, life=12))
        if level == 3 and i % 3 != 1: burning(c, x, y + 1, 6 + 2 * (i % 2), 26 + i * 2, round(k * 7) + 2)
def about(c, me, up, back=False):                    # up or down the field: he turns to it, the gun goes up over his shoulder and lies behind him; back: before him again
    far, near = (.62 if me.level < 3 else .5), 90 if up else -90; T = ((-near, .8), (-90, 1 if me.level < 2 else .84), (near, .8), (near, far)); me.axis = 'up' if up else 'down'; p = VREADY[me.axis] if not back else VSKID[me.axis]; me.solid = back
    for i, (a, q) in enumerate(T[::-1][1:] if back else T): me.tilt = (a, q); me.p = P(**{**p.__dict__, 'sink': (2, 0, 4, 7)[i] if not back else (3, 0, 2)[i], 'near': (p.near[0], (-9, -12, -9, p.near[1])[i] if not back else (-9, -12, -9)[i])}); yield from wait((1, 2, 1)[i] if back else (1, 2, 1, 2)[i])
    if back: me.tilt = me.axis = None; me.whirl = 270 if up else 90; me.p = P(sink=3, feet=((3, 0), (-3, 0)))
def leap(c, me, ux, uy):        # heavy tapped: the gun swung behind him, one shot, one leap straight the way he holds; its butt takes the row; then the gun before him again
    lv = me.level; m = math.hypot(ux, uy); keys.stick(ux, uy); keys.tap('heavy'); ux, uy = ux / m, uy / m; dx = FAR[lv]; me.calm = False; turn = 38 * uy if ux else 0; back = -178 + turn; up = uy < 0
    yield from me.play(Key(READY, 4, 8))
    if not ux:
        a0 = 0 if me.f > 0 else 180; a1 = 90 if not up else 270 if a0 else -90
        for i in range(3): me.whirl = lerp(a0, a1, ease((i + 1) / 3)); me.p = P(sink=3, feet=((3, 0), (-3, 0))); yield
        me.whirl = None; yield from about(c, me, up)
    elif ux * me.f > 0: yield from me.play(Key(P(sink=0, lean=-.05, near=(3, -17), feet=((5, 0), (-6, 0))), 4, -96, -1, 'both', True)); me.ram = me.low = True; yield from me.play(Key(BACKGUN, 3, back, 1, 'out', True), Key(BRACED, 2, back, -2))
    else:                                            # it lies the right way already: he turns about under it, his face to the eye half way
        for i in range(2): me.view = 'down'; me.rear = True; me.ang = 0 if me.f > 0 else 180; me.p = P(sink=3 + i, near=(-3 * me.f, -7), far=(6 * me.f, -6), feet=((0, 0), (0, 0))); yield
        me.view = None; me.rear = False; me.dir = 'left' if ux < 0 else 'right'; me.ang = -180; me.p = P(sink=4, lean=.1, near=(5, -5), feet=((7, 0), (-8, 0))); me.ram = me.low = True; yield from me.play(Key(BACKGUN, 3, back, 1, 'both'), Key(BRACED, 3, back, -2))
    me.solid = False; me.bite = 1.3; w = math.degrees(math.atan2(-uy, -ux)); f_ = -1 if ux > 0 else 1; c.jolt = 3 + lv; c.scorch(me.x - 22 * ux, me.y - 16 * uy, 6 + 2 * lv)
    if ux: X, Y, U = me.mouth(); blast(c, X, Y, U, f_, lv, .7, w if f_ > 0 else 180 - w, lv < 2, None, -6 if uy >= 0 else 3)
    else: me.prone = 1; me.flame = 1.15; me.lift = 3; X, Y, U = me.mouth(); c.lit(X, Y, 20 + 6 * lv, 4); c.burst('ember', X, Y, U, 5 + 4 * lv, 3, w, 60, lift=1, life=13); [c.puff(X + (-7, 6, 0, 9, -9)[i], Y - uy * (3 + 2 * i), 3, (4.6, 4, 5, 3.2, 3)[i], ('yybn', 'WWyb', 'uwnk')[lv - 1], 14, vx=(-.6, .6, .1, .8, -.9)[i], vy=-uy * .5, vu=.1, wait=2 + i // 2, z=-3) for i in range(5)]
    for f in c.foes:                                 # the shot itself hits who stands behind
        a, b = (f.x - me.x) * -ux + (f.y - me.y) * -uy, (f.x - me.x) * uy - (f.y - me.y) * ux
        if not f.hidden and 14 < a < LONG[lv] + 26 and abs(b) < 12: strike(c, f, lv, 1, .8, turn=w); f.hit(-3.6 * ux, -3 * uy, 2.6, 30, -12 * me.f, hurt=2)
    x0, y0 = me.x, me.y; had = set(); n = (8, 9, 11)[lv - 1]; reach = BUTT[lv] if ux else 26 if up else 12; a = me.p; furrow(c, x0 + 14 * ux, y0 + 14 * uy, x0 + dx * ux, y0 + dx * uy, lv); yield
    for i in range(n + 5):
        q = min(1, (i + 1) / n); e = 1 - (1 - q) ** 1.8; me.x = x0 + dx * ux * e; me.y = y0 + dx * uy * e; me.lift = max(0, ((6, 8, 10)[lv - 1] if ux else 4 + lv * .5) * math.sin(min(1, q * 1.08) * math.pi)); me.ang = lerp(back, back + 6, q)
        if ux: me.p = a.mix(FLY, min(1, (i + 1) / 2)) if i < n else FLY.mix(SKID, min(1, (i - n + 1) / 3))
        else: me.flame = max(0, 1.15 - .9 * q ** 1.5); me.prone = i <= n; me.p = P(head=(0, -(i > n - 3))) if me.prone else VSKID[me.axis]; me.tilt = (90 if up else -90, .7)
        if i == 4: me.bite = 0
        if ux and 0 < i < n and i % 2: wake(c, me, ux, uy, min(1, math.hypot(me.x - x0, me.y - y0) / 40))
        if i == n: c.thud(me.x, me.y, .5 + .1 * lv); [c.dust(me.x + d, me.y, 4, d) for d in (-8, 8)] if not ux else None
        for f in c.foes:
            a_, b = (f.x - me.x) * ux + (f.y - me.y) * uy, (f.y - me.y) * ux - (f.x - me.x) * uy
            if f.hidden or id(f) in had or i > n or not -6 < a_ < reach + 3 or abs(b) > 12: continue
            had.add(id(f)); strike(c, f, lv, 1, 1, 6, math.degrees(math.atan2(uy, ux))); c.stop = 2 if len(had) == 1 else 1; c.jolt = 4
            if f.big: f.hit(8 * ux, 5 * uy, 0, 40, hurt=1); f.lean = .24 * me.f; f.stunned = 60; dx = max(0, (f.x - 30 * ux - x0) * ux + (f.y - 24 * uy - y0) * uy); me.x, me.y = min(me.x * me.f, (x0 + dx * ux) * me.f) * me.f, y0 + dx * uy if uy else me.y; continue
            odd = len(had) % 2; f.falls = True; f.ablaze = lv == 3; f.life = 0; p = (.72, .9, 1)[lv - 1]          # by turns: up and over to the far side, or far on ahead of him
            if ux: v = ((6 * ux * me.f, -3.8, 5) if odd else (10 * ux * me.f, -1.6 + 3 * uy, 4.2)); f.hit(v[0] * p * me.f, v[1] * p, v[2] * p, 34, 16 * me.f, hurt=2)
            else: k = 1 if b < -2 else -1 if b > 2 else 1 if odd else -1; f.hit(8 * p * k, 1.5 * uy, 3.6 * p, 34, 16 * k, hurt=2)
            f.blown = 0
        yield
    me.lift = 0; me.flame = 0; me.solid = True
    if ux: yield from bring(me)
    else: yield from about(c, me, up, True)
    keys.stick()
def bring(me):                               # after a leap to the side: the gun over his shoulder, before him again
    yield from me.play(Key(P(sink=3, lean=.02, near=(3, -16), feet=((9, 0), (-6, 0))), 3, -96, 0, 'into', True)); me.ram = me.low = False; yield from me.play(Key(LOW, 3, 2, 1, 'out', True))
def tread(me, x, y, speed=1.6, run=False):           # on foot to a place, slantwise if it lies so
    n = max(1, abs(x - me.x) / speed); vy = (y - me.y) / n; y1 = y
    for _ in me.go(x - me.x, speed, run, me.rest): me.y = min(me.y + vy, y1) if vy > 0 else max(me.y + vy, y1); yield
    me.y = y1
PERCH = P(sink=5, lean=.14, near=(6, -1), far=(8, -2), feet=((6, 1), (-5, 1)), hat=(0, -1))          # astride of it, its butt in his lap
def rider(c, me):                                    # what the charge does down at the mouth, a load a stage: 1 earth and sparks spit out, 2 the chain whirls round the barrel's foot, 3 the ground cracks open, light in it
    x0, y0 = me.x, me.y; lv = me.level; t1 = {}; J = [(i / 9 * math.tau + .3 * soft(i * 5, 1, 2), random.randrange(99)) for i in range(9)]; end = [0]
    foot = Cell(ink({(a, b): 'u' if b < 0 and q > .6 else 'w' if q > .55 else 'k' for a in range(-13, 14) for b in range(-6, 7) for q in (math.hypot(a, b * 2.2) / (8 + lv) + (soft(a, b, 7) - .5) * .5,) if q < 1}))
    def d(sc, t):
        for q in range(1, me.stage + 1): not end[0] and t1.setdefault(q, t)
        if not me.riding or end[0]: end[0] += 1
        if end[0] > 34: return
        if not end[0]: sc.flat(foot, x0, y0 + 1)
        if 3 in t1:                                  # the cracks run out, white where they are hot; after the burst they cool and close from their ends
            k = t - t1[3]; px = {}; cold = end[0]; far = min(1, k / 8) * 58
            for a, s_ in J:
                for i in range(round(far)):
                    if cold and soft(i * .4, s_ + 5, 9) < (cold - 6) / 26 + i / 130: continue
                    w = a + (soft(i * .5, s_, 4) - .5) * .7; q = (round(math.cos(w) * (6 + i)), round(math.sin(w) * (6 + i) * .45)); heat = (0 if (k + i) % 9 < 3 and i < 44 else 1 if i < 34 else 2 if i < 46 else 3) + cold // 7
                    px[q] = 'Wsorwgg'[min(6, heat)]; px.setdefault((q[0], q[1] + 1), 'k' if cold < 22 else 'g'); px.setdefault((q[0] + 1, q[1]), 'w' if cold < 22 else 'g'); i < 26 and px.setdefault((q[0], q[1] - 1), 'o' if cold < 8 else 'w')
            sc.flat(Cell(px, True), x0, y0 + 1)
        if 2 in t1 and not end[0] and (3 not in t1 or t - t1[3] < 7):                   # links and two balls, flat round the foot, faster and wider the longer it is held
            k = t - t1[2]; R = min(1, (k + 2) / 6) * (18 + min(7, k * .3)); N = 24 if 3 not in t1 else 24 - 3 * (t - t1[3]); th = .5 * k + min(k, 40) ** 2 * .006
            for w in (0, math.pi):
                for back in (True, False):
                    px = {}
                    for i in range(N):
                        a = th + w - i * .1; q = 1 - i / N
                        if (math.sin(a) < 0) != back: continue
                        for j in range(round(3 * q) + 1): px[round(math.cos(a) * (R - j)), round(math.sin(a) * (R - j) * .45)] = ('WWyyb', 'WWsso', 'WWyyb')[lv - 1][min(4, int((1 - q) * 5))]
                    if px: sc.put(Cell(ink(px), True), x0, y0 + 1, lift=4, shadow=False, z=-3 if back else 3)
                a = th + w; sc.put(Cell(ball_px(3)), x0 + math.cos(a) * R, y0 + 1 + math.sin(a) * R * .45, lift=4, z=1)
            if k % 3 == 0: a = random.random() * 6.3; c.burst('turf', x0 + math.cos(a) * R, y0 + math.sin(a) * R * .45, 1, 2, 1.8, lift=1.8, shape='leaf', rest=10, glow=False, life=16)
    c.each.append(d)
def mount(c, me, air=False):                         # up on to the gun, its mouth into the turf under him; out of the light's kick he is up there already
    lv = me.level; L = LONG[lv]; me.top = L + 1 - (1, 2, 5)[lv - 1]; at = (1, 1); me.solid = False
    if not air: yield from me.play(Key(READY, 4, 10))
    yield from me.play(Key(P(sink=0, lean=-.05, near=(5, -12), feet=((5, -4), (-3, -5)), hat=(0, 1)), 6, 60, 0, 'out', lift=me.top + 3)); me.set = (at, 90); me.rear = True; me.bite = 1.2
    me.p = P(sink=3, lean=.05, near=(6, -3), far=(8, -4), feet=((3, -1), (-4, -1)), hat=(0, 2)); yield from me.play(Key(PERCH, 3, None, 0, 'into', lift=me.top)); me.bite = 0; me.load = 0; me.stage = 0; me.riding = True; crater(c, me.x, me.y + 1, .4 + .08 * lv, lv); rider(c, me); c.stop = 1
def shake(c, me, k, calm=False):                     # calm: the band is on and nothing covers it
    t = c.t; me.glow = k / 3 * 1.5; me.tremble = 1 if k > 1 else t % 4 == 0; me.p = P(sink=5 + (t // 2) % 2, lean=.14, near=(6, -1), far=(8, -2), feet=((6, 1), (-5, 1)), hat=(0, -((t // 3) % 2) * (k > 1.5)), plait=math.sin(t * .9) * k); me.lift = me.top
    if not calm and t % (3 - min(1, int(k))) == 0: w = random.choice((0, 180)); c.burst('ember' if me.level > 1 else 'spark', me.x + (6 if w == 0 else -6), me.y + 2, 1, 1 + int(k), 1.8 + .4 * k, w, 40, lift=1.1, life=9)
def fill(c, me, n, more=None):                       # held: a load a stage, each seen on the barrel for a while before the next; the last one stands clear till he lets go
    lv = me.level
    for k in range(1, n + 1):
        for i in range(m := (5, 8, 8)[k - 1]): shake(c, me, k - 1 + i / m, 0 < i < m - 3); yield
        me.stage = k; me.load = k; me.new = c.t; keys.stage(k); c.jolt = 1 + k; me.top -= (1, 1, 2)[lv - 1]; me.lift = me.top; me.p.hat = (0, -3); [c.dust(me.x + d, me.y + 2, 4 + k, d) for d in (-9, 9)]
    for i in range(more or (11, 12, 16)[n - 1]): shake(c, me, n + .5, True); yield
def burst(c, me):                                    # let go: it goes off below him by the stage it had, and throws him up as high
    lv, n = me.level, max(1, me.stage); keys.let('heavy'); x0, y0 = me.x, me.y; me.tremble = 0; me.glow = 0; me.load = 0; me.bite = 1.4; me.riding = False; R = (.72, 1.0, 1.28)[n - 1] * (1.08, 1.02, 1)[lv - 1]; c.flash = 1 if n == 3 else 0; c.stop = n; c.jolt = 3 + 2 * n; under(c, me.x, me.y + 2, R, n, lv); hot = lv == 3 and n > 1
    c.go(then(1, crown, c, x0, y0 + 1, (.5, .62, .8)[n - 1], hot, -8))
    if n > 1: [c.go(then(2 + i % 3, sod, c, x0, y0 + 1, i, n)) for i in range(4 * n - 4)]
    for f in list(c.foes):
        if not f.hidden and math.hypot(f.x - x0, (f.y - y0) * 1.8) < 47 * R + 6:
            w = 1 if f.x > x0 else -1; strike(c, f, lv, w, .7 + .15 * n); f.falls = True; f.ablaze = hot; f.life = 0; f.hit((2, 2.8, 3.6)[n - 1] * w, (f.y - y0) * .05, (3, 3.6, 3.8)[n - 1], 34, 14 * w, hurt=2)
            if f.big: buckle(f, 40 + 20 * n); f.lean = .2 * w
    up = me.top + ((18,), (15, 25), (12, 19, 27))[lv - 1][n - 1]; me.set = None; me.rear = False; me.ang = 88; me.p = P(sink=2, lean=.05, near=(5, -5), feet=((4, -2), (-3, -3))); yield from me.play(Key(P(sink=0, lean=-.2, near=(3, -12), feet=((7, -6), (-2, -7)), hat=(0, -2), tail=5, plait=6), 4 + 2 * n, 30, -3, 'out', lift=up)); me.bite = 0
    yield from me.play(Key(P(sink=0, lean=-.05, near=(4, -13), feet=((5, -4), (-4, -3)), hat=(0, 1), plait=2), 3, 5, -1, 'both', lift=up - 1)); yield from me.play(Key(P(sink=0, lean=.05, near=(5, -13), feet=((5, -2), (-4, -1)), hat=(0, 4), plait=-4), 6, -10, -2, 'into', lift=0))
    me.solid = True; me.stage = 0; keys.stage(0); c.thud(me.x, me.y, .7 + .25 * lv); c.jolt = 4; yield from me.play(Key(P(sink=7, lean=.24, near=(7, -4), feet=((11, 0), (-9, 0)), hat=(0, -3)), 2, 9), Key(P(sink=6, lean=.2, near=(7, -4), feet=((11, 0), (-9, 0))), 4, 7))
def sod(c, x, y, i, n):                              # a slab of the field torn up: grass on it, ragged earth under it, it turns over and falls outside the ring
    a = i * 2.399 + .4; l = random.randint(3, 3 + n); g = [random.randint(1, 3) for _ in range(2 * l + 1)]; px = {(u, -1): 'l' if u % 3 else 'g' for u in range(-l, l + 1)}; px.update({(u, -2): 'g' for u in range(-l, l, 3)})
    for u in range(-l, l + 1): px.update({(u, v): 'u' if v < g[u + l] and v < 2 and (u + v) % 5 else 'w' for v in range(0, g[u + l] + (abs(u) < l))})
    c.pieces.append(Scrap(c, Piece(ink(px), x + math.cos(a) * 16, y + math.sin(a) * 7, 4, math.cos(a) * 2.2, math.sin(a) * .9, random.uniform(3, 3.4 + .4 * n), .27, .12, 4)))
def hold(c, me, n, air=False, more=None):            # air: out of the light's kick, or straight out of the crouch he landed in               # heavy held: up, a load a stage, let go
    keys.press('heavy', me.level); yield from mount(c, me, air); yield from fill(c, me, n, more); yield from burst(c, me)
def on_foot(me, y, speed=1.7):                       # up or down the field with the gun before him
    a0 = me.whirl or 0; a0 -= 360 * (a0 > 180); a1 = 90 if y > me.y else -60; n = max(1, round(abs(y - me.y) / speed)); y0 = me.y; me.calm = False
    for i in range(6): me.whirl = lerp(a0, a1, ease((i + 1) / 6)); me.p = P(sink=3, feet=((3 * (i % 2), 0), (0, 0))); yield
    for i in range(n): me.y = lerp(y0, y, (i + 1) / n); k = i // 3 % 4; me.p = P(sink=2 + k % 2, feet=((0, -2 * (k == 0)), (0, -2 * (k == 2)))); yield
def round_to(me, n=5):                       # from there on his heel to the side again
    a0 = me.whirl; a1 = 0 if a0 < 180 else 360
    for i in range(n): me.whirl = lerp(a0, a1, ease((i + 1) / n)); me.p = P(sink=3, feet=((3, 0), (-3, 0))); yield
    me.whirl = None; me.dir = 'right'; me.ang = 4; me.p = LOW
def a_tap(level):                                    # one press, one leap: at one foe, through a row, then another way of the eight
    X, Y = ((44, 45), (60, 95), (44, 90))[level - 1]; far = FAR[level]; c, me, fs = stage_(level, {1: ((95, 45),), 2: ((114, 95),), 3: ((114, 90),)}[level], X, Y)
    for f in fs: f.way = None; f.life = 1
    def come(x, y, x1, v=2.4): f = add(c, x, y); f.to(x1, y, v); f.life = 1
    def row(*xs): [come(x - far - 40, Y + (2, -2, 2, 0)[i], x) for i, x in enumerate(xs)]
    def run():
        yield from me.stand(8); say(('Tap heavy: the shot behind hurls him ahead', 'Tap heavy: a longer leap, the butt goes first', 'Tap heavy: a long leap, through a whole row')[level - 1])
        c.go(then((14, 12, 18)[level - 1], row, *((38, 21), (72, 55, 39, 17), (74, 57, 40))[level - 1])); yield from leap(c, me, 1, 0); yield from me.settle(4); yield from me.stand((11, 10, 12)[level - 1])
        c.go(then(1, come, *((-16, 86, 46), (-16, 44, 47), (190, 53, 84))[level - 1])); level == 3 and c.go(then(1, come, 206, 36, 101))
        say(('Hold left and tap: one leap, through a row', 'Through a row, and light strikes at once', 'The row flies off burning, his way burns too')[level - 1]); yield from leap(c, me, -1, 0)
        if level == 2: [setattr(f, 'life', .5) for f in c.foes]; keys.stick(-1, 0); keys.tap('light'); yield from shove(c, me); keys.stick()
        yield from me.settle(4); yield from me.stand((6, 5, 9)[level - 1]); say(('Down the field: his face to you, the butt first', 'Up works the same: he goes as the stick goes', 'Slantwise too: he goes where the stick points')[level - 1])
        if level == 1: yield from leap(c, me, 0, 1); come(-16, 37, 46, 3); yield from round_to(me); yield from me.settle(3); yield from me.stand(11); say('And up again: he goes as the stick goes'); yield from leap(c, me, 0, -1); yield from wait(3); yield from round_to(me); me.x = X
        elif level == 2: yield from leap(c, me, 0, -1); yield from wait(5); yield from on_foot(me, Y, 3.6); yield from round_to(me, 4); yield from tread(me, X, Y, 1.8); me.dir = 'right'
        else: yield from leap(c, me, 1, -1); yield from me.settle(4); yield from me.stand(6); yield from tread(me, X, Y, 3, True); me.dir = 'right'
        yield from me.settle(4); yield from me.stand((8, 12, 12)[level - 1])
    return film(c, run())
def a_hold(level):                                   # every stage the level has, let go at each, those farther out fall to the later ones; level 1 ends with a ring of foes about him
    c, me, fs = stage_(level, {1: ((117, 90), (60, 79)), 2: ((114, 93), (61, 78), (130, 72), (38, 88)), 3: ((119, 95), (68, 75), (139, 72), (30, 88))}[level], X0 := (88, 88, 94)[level - 1], 84)
    for f in fs: f.way = None; f.life = 1; f.bits = 5 - (level > 2) * 2
    def more(*at):
        for x, y, x1 in at: f = add(c, x, y); f.to(x1, y, 2.2); f.life = 1; f.bits = 5 - (level > 2) * 2
    def run():
        yield from me.stand((12, 10, 4)[level - 1]); say(('Hold heavy till the band is white, let go', 'Hold heavy, let go at white: a small burst', 'Hold heavy, let go at white: a small burst')[level - 1])
        yield from hold(c, me, 1)
        if level == 1:
            yield from me.settle(4); yield from me.stand(8); more((-14, 74, 62), (190, 76, 114), (-34, 96, 59), (212, 97, 117)); say('They come from all sides'); yield from me.stand(36); say('One burst clears them all round him'); yield from hold(c, me, 1)
            yield from me.settle(4); yield from me.stand(6); yield from tread(me, X0, 84, 1.5); me.dir = 'right'; yield from me.settle(4); yield from me.stand(18); return
        if level == 2: yield from me.settle(4)
        more((-14, 78, 62), (190, 93, 114)) if level == 2 else more((-8, 77, 66), (196, 95, 120)); yield from me.stand(20 if level == 2 else 0)
        say('Hold on to blue: the chain mows a wider ring'); yield from hold(c, me, 2, level > 2)
        if level > 2: more((-4, 75, 64), (200, 95, 116)); say('Red band: grape. The ground itself goes up'); yield from hold(c, me, 3, True)
        yield from me.settle(4); yield from tread(me, X0, 84, 2.6) if abs(me.x - X0) > 2 else wait(1); me.dir = 'right'; yield from me.settle(4); yield from me.stand((20, 24, 4)[level - 1])
    return film(c, run())
def a_big(level):                                    # too heavy to throw: the butt makes it reel, the burst under it brings it to its knees, the next leap breaks it
    c, me, (G,) = stage_(level, ((100, 84, True),), 36, 84); G.way = None; G.wall = 124
    def run():
        yield from me.stand(9); say('Too heavy to throw: the butt makes it reel'); yield from leap(c, me, 1, 0); G.shake = 1; c.go(then(16, setattr, G, 'shake', 0)); keys.stick(1, 0); keys.tap('light'); yield from shove(c, me, go=5); keys.stick(); G.come(me, 25, .8); G.stunned = 12; yield from me.settle(4)
        yield from me.stand(1); say('Heavy held: the burst makes it stagger'); yield from hold(c, me, 2); G.way = None; yield from me.settle(4); yield from me.stand(4)
        say('One more leap breaks it'); G.shake = 0; G.last = True; yield from leap(c, me, 1 if G.x > me.x else -1, 0); yield from me.settle(4); yield from me.stand(2); yield from me.go(36 - me.x, 2.8, True, me.rest) if abs(36 - me.x) > 3 else wait(1); me.dir = 'right'; yield from me.settle(4); yield from me.stand(12)
    return film(c, run())
def a_fight(level):                                  # the light chain, a blow taken in it; its shot throws him up, heavy held in the kick, all three stages; one leap through the last of them
    c, me, (A, B, C) = stage_(level, ((146, 80), (120, 61), (120, 97)), X0 := 84, 80); A.come(me, 56, .3); B.way = C.way = None; B.life = C.life = .5
    def run():
        yield from me.stand(3); say('Light four times, the last one throws him up'); keys.stick(1, 0); keys.tap('light'); yield from shove(c, me); keys.stick(); keys.tap('light'); D = add(c, 0, 81); D.come(me, 20, 2.3); D.gap = 14; A.last = True; yield from spin(c, me); yield from until(lambda: me.x - D.x < 44); yield from struck(me, D, 1); me.dir = 'left'; D.last = True
        N = [add(c, x, y) for x, y in ((2, 76), (-20, 85))]; G = add(c, -44, 80, True); [f.come(me, d, 2) for f, d in zip(N, (50, 70))]; G.come(me, 84, 1.8); keys.tap('light'); yield from stamp(c, me, 3); yield from lay_down(me, 2)
        keys.stick(-1, 0); keys.tap('light'); yield from shoot(c, me, back=24, air=True); keys.stick(); R = [add(c, x, y) for x, y in ((190, 84), (212, 74), (-14, 88))]; [f.come(me, d, 2) for f, d in zip(R, (26, 46, 32))]; G.to(36, 80, 1.7)
        say('Hold heavy in the air: white, blue, red'); yield from hold(c, me, 3, True); G.way = None; G.last = True; say('Tap: one leap, the butt breaks the big one'); yield from leap(c, me, -1, 0); yield from me.go(X0 - me.x, 3.6, True, me.rest) if abs(X0 - me.x) > 3 else wait(1); me.dir = 'right'; yield from me.settle(4); yield from me.stand(4)
    return film(c, run())
SCENES = {k: looped(v) if k != 'arms' else v for k, v in dict(globals()).items() if re.fullmatch('arms|a_(light|tap|hold|big|fight)', k)}
