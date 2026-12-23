# bicorn.py: the skull bicorn, the gunner, round 2: one gun at three levels, a load and ram, b ride the recoil, c gun crew of one
# (plans/form-pirate.txt 3). a point on the gun is (u, v): u along the barrel from his sword hand, v across it, up is negative
import contextlib, io
from moves import *
LEVELS = {**{f'{s}_big': (2,) for s in 'abc'}, **{f'{s}_fight': (3,) for s in 'abc'}}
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
def bronze(t, load, new, glow, jaw):                 # 2: long, wide rings, a rim, two leaping dolphins to lift it by
    run = t * .8 % 60 - 6
    def fn(u, v):
        if -11 < u < -7: return ('s' if v < -.3 else 'o') if math.hypot(u + 9, v) < 2.3 else None
        if u < -7 or u > 27: return
        for i, a in enumerate((4, 11.5)):            # a dolphin: thick head ahead, arched back, its tail turned up behind
            k = (u - a) / 6.5
            if 0 <= k <= 1: m = -5.2 - 3.4 * math.sin(k * math.pi) ** .8 - (1.6 if k < .16 else 0); h = .8 + k * .9
            if 0 <= k <= 1 and abs(v - m) < h: return 'W' if k > .78 and v < m and k < .9 else 'y' if v < m + .3 else 'b'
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
def gun_px(level, ang, at=(0, 0), q=1, t=0, load=0, new=-9, glow=0, jaw=0): return ink(turned(MAKE[level](t, load, new, glow, jaw), ang, q, (LONG[level] + 3, 12), at, math.cos(math.radians(ang)) < -.17))
class Gunner(Him):
    """gun: carried (his sword hand on it), set (x, y) with its own place before him, whirl round him, or away (c: it stands on its own)"""
    view = None; set = None; whirl = None; rear = False; away = False; load = 0; new = -9; glow = 0; jaw = 0; bite = 0; tang = False; ring = (); roll = 0; pole = False; live_ = True; hot = -9; grip = 8
    def gunpx(s, at, ang, q=1):
        g = gun_px(s.level, ang, at, q, s.c.t, s.load, s.new, s.glow, s.jaw)
        if s.level == 1:                             # the rope's loose end swings
            a = math.radians(ang); x, y = at[0] + math.cos(a) * 5 - math.sin(a) * 4, at[1] + math.sin(a) * 5 + math.cos(a) * 4; w = -s.pl * .5 + math.sin(s.c.t * .12) * 1.5; e = {(round(x + w * (i / 6) ** 1.5), round(y + i)): 'us'[i % 2] for i in range(7)}; g = {**ink({q: v for q, v in e.items() if q[1] < 3}), **g}
        if s.level == 3 and s.whirl is None and not s.set: u, v = math.cos(math.radians(ang)), math.sin(math.radians(ang)); g = {q: w for q, w in g.items() if (q[0] - at[0]) * u + (q[1] - at[1]) * v > -8}      # its tail would lie over his coat
        return {q: v for q, v in g.items() if q[1] <= s.lift + 2} if s.whirl is None else g      # nothing of it goes into the ground
    def live(s):
        p = super().live()
        if s.weapon and not s.set and not s.away and p.near and not s.pole: a = math.radians(s.ang); p.far = (p.near[0] + math.cos(a) * s.grip + math.sin(a) * -2, p.near[1] + math.sin(a) * s.grip + math.cos(a) * 2)
        elif s.pole and p.near and not p.far: a = math.radians(s.ang); p.far = (p.near[0] + math.cos(a) * 7, p.near[1] + math.sin(a) * 7)
        return p
    def cell(s):
        p = s.live(); f = s.view or 'right'; F = 1 if s.view else s.f
        if s.whirl is not None:
            th = s.whirl % 360; f = 'right' if th < 45 or th > 315 else 'down' if th < 135 else 'left' if th < 225 else 'up'; a = math.radians(th); c_, s_ = math.cos(a), math.sin(a); R = 13 if s.tang else 6; at = (round(c_ * R), round(-6 + s_ * R * .42))
            d = (s_, -c_ * .42) if s.tang else (c_, s_ * .42); q = math.hypot(*d); ang = math.degrees(math.atan2(d[1], d[0])); g = s.gunpx(at, ang, max(.5, q)); s.where = (at, ang, max(.5, q))
            h = lambda k: (at[0] * k + (1 if k > .9 else -1), at[1]); body_ = cell('right' if f == 'left' else f, s.look, s.hat, Pose(sink=2, near=(abs(at[0]) if f in ('left', 'right') else at[0], at[1]), far=(abs(at[0]) * .8 + 2 if f in ('left', 'right') else at[0] * .9 + 2, at[1] + 1), feet=p.feet, plait=p.plait, lean=-.12, tail=6)); body_ = body_.flip() if f == 'left' else body_
            return Cell({**g, **body_.px} if s_ < -.15 else {**body_.px, **g}, True)
        if s.set:
            C = dict(cell(f, s.look, s.hat, p).px); at, ang = s.set[0], s.set[1]; g = s.gunpx(at, ang); g = {q: v for q, v in g.items() if q[1] <= s.lift + 1} if ang == 90 else g; C = {**g, **C} if s.rear else {**C, **g}
            if not s.rear and p.near: sl, fist, _ = arm(f, s.look, p.near, 0, p); lay(C, sl); lay(C, fist)
            q = Cell(C, True)
        elif s.rear or 48 < abs(s.ang) < 132 and s.weapon and not s.away and not s.pole and p.near: w, s.weapon = s.weapon, None; q = cell(f, s.look, s.hat, p); s.weapon = w; h = arm(f, s.look, p.near, 0, p)[2]; q = Cell({**s.gunpx(h, s.ang), **q.px}, True)
        else: q = super().cell(); q = q.flip() if s.f < 0 else q
        for g in s.over if s.set or s.rear else (): q.px.update(g(s))
        if f == 'right': s.coat(q.px, p)
        if s.level == 3 and s.weapon and not s.pole and not s.away and not s.rear and not s.set: q.px.update(s.sling())
        q = turn_mid(q, s.roll) if s.roll else q
        return q.flip() if F < 0 else q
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
        if p.near and not s.pole and s.weapon:       # his fist on the metal, rimmed, so it is seen on bronze too
            hx, hy = s.hand(); fist = {(hx + x, hy + y): 'o' if y < 1 else 'u' for x in (-1, 0, 1) for y in (-1, 0, 1)}; px.update({q: v for q, v in ink(fist).items() if q[1] <= 1})
    def sling(s):                                    # the chain it hangs by, over his shoulder
        a, b = s.loc(15, -5), (-4 + round(12 * s.p.lean), -11 + round(s.p.sink)); px = {}
        for i in range(25): k = i / 24; x, y = lerp(b[0], a[0], k), lerp(b[1], a[1], k) + math.sin(k * math.pi) * (3 + s.pl * .3); px[round(x), round(y)] = 'yb'[i // 2 % 2]; px.setdefault((round(x), round(y) + 1), 'k')
        return px
    def loc(s, u, v=0):                              # a point of the gun in his own px
        at, a = (s.set[0], s.set[1]) if s.set else (s.hand(), s.ang); a = math.radians(a); v = -v if math.cos(a) < -.17 else v; return at[0] + math.cos(a) * u - math.sin(a) * v, at[1] + math.sin(a) * u + math.cos(a) * v
    def spot(s, u, v=0):                             # and on the stage: x, y, height
        if s.whirl is not None: s.cell(); at, a, q = s.where; a = math.radians(a); return s.x + at[0] + math.cos(a) * u * q, s.y, -(at[1] + math.sin(a) * u * q) + s.lift
        return s.world(s.loc(u, v))
    def mouth(s): return s.spot(LONG[s.level])
    def tick(s):
        super().tick(); t = s.c.t; s.jaw += (max(s.bite, .12 + .1 * math.sin(t * .13) if s.calm else .1) - s.jaw) * .55
        if s.live_ and s.weapon and not s.pole and not s.hidden and not s.away: breathe_out(s.c, s.level, lambda u, v: s.spot(u, v), s.f, s.load)
    def swept(s, n=4):                               # the gun's own way: 1 a torn grey rag, 2 a broad gold moon, 3 five burning claws
        T = s.trail[-n:]; o = {}
        if s.pole: return super().swept(n)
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
                    k = (i + 1) / N; r1 = LONG[s.level] + 6 if not s.tang else 20 + s.level; r0 = lerp(r1 - 1, r1 * (.55 if not s.tang else .5), k); r = r0
                    while r < r1:
                        w = (r - r0) / (r1 - r0); q = (round(math.cos(a) * r), round(-6 + math.sin(a) * r * .42)); r += .5
                        if soft(i * .2, r, 3) > .3 + k or s.level == 3 and r % 6 > 2 + 4 * k: continue
                        T = 'Wsor' if hot else ('yybb', 'Wsoo', 'soor')[s.level - 1]; px[q] = T[0 if k > .75 and w > .45 else 1 if k > .45 else 2 if k > .2 else 3]
                if px: sc.put(Cell(ink(px), True), s.x, s.y, lift=s.lift, shadow=False, z=-1 if back else 1.5)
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
    life = 2; hurt = 0; dying = 0; ripe = False; last = False; wall = 999; gap = 17; floor = None
    def wreck(s, power=1.8, n=6, way=0): litter(s.c, s, power, n, way)
    def come(s, me, far=22, speed=.4): s.speed = speed; s.way = lambda: (me.x + (far if s.x > me.x else -far), me.y + (s.y0 - me.y) * .35); return s
    def to(s, x, y, speed=1): s.speed = speed; s.way = (x, y); return s
    def hit(s, *a, hurt=1, **k):
        if s.hidden or s.dying: return
        k['scrap'] = False; super().hit(*a, **k); s.hurt += hurt
        if s.last or s.hurt >= s.life and not s.big: s.dying = 3; s.blown = (s.vx > 0) - (s.vx < 0)
    def tick(s):
        super().tick(); s.x = min(s.x, s.wall)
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
def grape_px(): return ink({p: 'sor'[(p[0] + p[1] + 9) % 3] for p in ((-2, 0), (0, 0), (2, 0), (-1, -2), (1, -2), (-1, 2), (1, 2), (-1, -1), (1, 1), (0, 1), (0, -1))})
LOAD = {1: ball_px(3), 2: chain_px(0, 5), 3: grape_px()}
def strike(c, f, level, way=1, size=1.0, z=6):            # where iron or shot lands: 1 a torn white star, 2 a sheaf of gold, 3 three burning rips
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
            px.update(shape(ray, a if way > 0 else 180 - a, (L, 5)))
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
def burstair(c, g, level, f):                        # shot out of the air: the blow is drawn where he hangs, he flies apart along the shot
    strike(c, g, level, f, 1.5); c.jolt = 4 + level; c.stop = 2; c.lit(g.x, g.y, 20 + 6 * level, 5, 'sso'[level - 1]); g.last = True; g.hit(4 * f, 0, 2.6, 30, 24 * f, hurt=9); g.dying = 2
    if level == 2: c.burst('spark', g.x, g.y, g.high + g.lift, 12, 4, 0, 150, lift=1.5, life=16)
    if level == 3: [burning(c, g.x + d, g.y + 2 + abs(d) % 3, 6, 24, 9 + i * 2) for i, d in enumerate((8, 22, 37))]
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
        for g in [g for g in near(c, s.x, s.y, {'ball': 8, 'chain': 13, 'grape': 6}[s.kind], {'ball': 9, 'chain': 15, 'grape': 6}[s.kind]) if not g.grip or g.ripe]:
            if id(g) in s.had: continue
            s.had.add(id(g)); strike(c, g, s.level if s.kind != 'chain' else 1, f, .55 if s.kind == 'grape' else 1); s.on and s.on(g, s.kind)
            if g.ripe: g.grip = None; g.ripe = False; s.left = min(s.left, 24) if s.kind != 'grape' else s.left; burstair(c, g, s.level, f); continue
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
    t0 = c.t; lv = me.level; f = me.f; x, y, u = me.mouth(); T = ('Wyb', 'Wso', 'Wyb' if me.pole else 'sor')[lv - 1]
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
def stand_up(me, n=5, pose=None): yield from me.play(Key(pose or P(sink=1, lean=-.08, near=(9, -9), far=(4, -9), feet=((6, 0), (-6, 0))), n, -80, how='both')); me.set = UP(me)
def lay_down(me, n=5): me.set = None; me.ang = -78; yield from me.play(Key(LOW, n, 0, how='both'))
def seat(c, me, k):                                  # the load is home: its band flares, a light runs down from the mouth
    me.load = k; me.new = c.t; x, y, u = me.spot(SPOT[me.level][k - 1] + 1.8, -4); c.burst('spark', x, y + 1, u, 4 + 2 * me.level, 1.7, lift=.9, life=9); c.jolt = max(c.jolt, 2); c.dust(me.x + 14 * me.f, me.y + 1, 4 + me.level, me.f)
def stamp(c, me, n):                                 # 3: up with it and the breech into the turf: the ground jumps, all that lay in his coat slides home
    yield from me.play(Key(P(sink=4, lean=.1, near=(8, -6), feet=((8, 0), (-7, 0))), 3, -30, 0)); yield from me.play(Key(P(sink=-1, lean=-.1, near=(9, -13), far=(5, -14), feet=((6, -3), (-4, -2)), hat=(0, -1)), 5, -82, 3, 'out', lift=8 + 2 * me.level))
    me.set = UP(me, 2); yield; yield from me.play(Key(P(sink=5, lean=.14, near=(9, -7), far=(5, -8), feet=((10, 0), (-9, 0)), hat=(0, -3)), 3, None, 3, 'into', lift=0)); me.set = UP(me, -1); X = me.x + 14 * me.f; crater(c, X, me.y + 1, .45 + .22 * me.level, me.level); c.stop = 2; me.bite = 1
    for f in near(c, X, me.y, 26 + 6 * me.level, 14): strike(c, f, me.level, 1 if f.x > me.x else -1, .7); f.hit(1.8 * (1 if f.x > me.x else -1), 0, 2.6, 30, 0, hurt=.4)
    for k in range(n): seat(c, me, k + 1); yield from wait(3 if k < n - 1 else 5)
    me.bite = 0
def ram(c, me, quick=False):                         # a load out of his coat, thrown up; the mouth takes it out of the air, the breech comes down on it
    k = me.load + 1; it = LOAD[k]; L = LONG[me.level]; new = me.set is None
    if new: yield from stand_up(me, 4)
    me.offhand = lambda at, a: {(x + at[0], y + at[1] - 3): v for (x, y), v in it.items()}; base = dict(near=(9, -9), feet=((6, 0), (-6, 0)))
    yield from me.play(Key(P(sink=3, lean=-.08, far=(-5, -5), **base), 2 if quick else 3), Key(P(sink=0, lean=-.02, far=(8, -20), **base), 2, how='line')); me.offhand = None; me.bite = 1; top = -9 - L; x0, y0 = 9, -23; n = 4 + me.level // 2
    for i in range(1, n + 1):
        q = i / n; at = (round(lerp(x0, 14 + L * .13, q)), round(lerp(y0, top - 3, q) - 26 * q * (1 - q))); me.over = [lambda m, at=at: {(x + at[0], y + at[1]): v for (x, y), v in it.items()}]; yield
    me.over = []; me.bite = 0; x, y, u = me.mouth(); c.burst('spark', x, y + 1, u, 5, 1.5, lift=.8, life=8); yield from me.play(Key(P(sink=0, lean=0, far=(6, -12), **{**base, 'near': (9, -12)}), 2)); me.set = UP(me, 3); yield
    me.set = UP(me); me.p = P(sink=4, lean=.08, near=(9, -7), far=(6, -7), feet=((8, 0), (-7, 0)), hat=(0, -1)); c.thud(me.x + 14 * me.f, me.y + 1, .4 + .15 * me.level); seat(c, me, k); yield; yield; yield
def shoot(c, me, braced=False, back=None, on=None):  # last in, first out: grape tears near, the chain mows, the ball goes through what is left and throws him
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
    if lv > 1: yield from me.play(Key(P(sink=1, lean=-.3, near=(4, -8), feet=((9, -3), (0, 0)), hat=(1, 0), plait=2), 1 + lv, -14, -back * .2, 'into', lift=0)); c.thud(me.x, me.y, .5 + .15 * lv)
    g0 = me.x; yield from me.play(Key(P(sink=6, lean=.22, near=(7, -5), feet=((11, 0), (-8, 0)), hat=(0, -1), plait=-3), 6 + 2 * lv, 4, -back * .3, 'out')); [plough(c, me.x + d * me.f, g0 + d * me.f + 4, me.y + i, lv) for i, d in enumerate((-6, 9)) if lv > 1]; c.dust(me.x + 8 * me.f, me.y, 5 + lv, me.f)
def a_light(level):                                  # empty: the shove, the turn, the stamp that seats what he carries; the shot; then the same shot braced
    c, me, fs = stage_(level, ((114, 74), (144, 66), (172, 80)), 52 + 4 * level); fs[0].come(me, 32 + 4 * level, .4); fs[1].come(me, 62, .3); fs[2].come(me, 92, .3)
    def run():
        yield from me.stand(5); yield from shove(c, me); yield from spin(c, me); yield from stamp(c, me, level); yield from lay_down(me, 4); yield from shoot(c, me)
        for i, x in enumerate((196, 220, 246)): add(c, x, (76, 67, 81)[i]).come(me, 54 + 27 * i, 1.3)
        yield from me.settle(5); yield from me.go(52 + 4 * level - me.x, 1.4 + .5 * level, level > 2, me.rest) if level > 1 else me.stand(2); yield from stamp(c, me, level); yield from lay_down(me, 5)
        for i in range(7): me.p = P(sink=4 + (i % 4 < 2) * .6, lean=.08 + i * .01, near=(7, -5), feet=((11, 0), (-10, 0))); me.glow = i / 9; yield
        me.glow = 0; yield from shoot(c, me, True); yield from me.settle(6); yield from me.stand(13)
    return film(c, run())
def burst(c, me, fuse=None):                          # up on to the gun, its mouth in the turf under him; held till it shakes; then it goes off below
    lv = me.level; L = LONG[lv]; deep = (2, 5, 12)[lv - 1]; top = L + 7 - deep; perch = P(sink=6, lean=.14, near=(6, -1), far=(8, -2), feet=((3, 0), (-4, 0)), hat=(0, -1)); at = (1, 7)
    yield from me.play(Key(P(sink=5, lean=.12, near=(7, -5), feet=((8, 0), (-7, 0))), 4, 10)); yield from me.play(Key(P(sink=0, lean=-.05, near=(5, -12), feet=((5, -4), (-3, -5)), hat=(0, 1)), 6, 60, 0, 'out', lift=top + 9)); me.set = (at, 90); me.rear = True; me.bite = 1.2
    me.p = P(sink=3, lean=.05, near=(6, -3), far=(8, -4), feet=((3, -1), (-4, -1)), hat=(0, 2)); yield from me.play(Key(perch, 3, None, 0, 'into', lift=top)); me.bite = 0; crater(c, me.x, me.y + 1, .5 + .15 * lv, lv); c.stop = 2
    for k in range(me.load, lv): seat(c, me, k + 1); yield from wait(2)
    yield; me.tremble = 1; t0 = c.t; n = fuse or 11 + 3 * lv; x0, y0 = me.x, me.y
    if lv == 3:                                      # the turf cracks under the bite, light in it
        J = [(i / 9 * math.tau + .3 * soft(i * 5, 1, 2), random.randrange(99)) for i in range(9)]
        def cracks(sc, t):
            k = t - t0; px = {}
            if k > n + 9: return
            for a, s_ in J:
                for i in range(round(min(1, k / n) * 44)): w = a + (soft(i * .5, s_, 4) - .5) * .7; q = (round(math.cos(w) * (6 + i)), round(math.sin(w) * (6 + i) * .45)); px[q] = ('W' if k > n - 5 else 's') if i < k * 1.2 and i < 26 else 'o' if i < 34 else 'r'; px.setdefault((q[0], q[1] + 1), 'k'); px.setdefault((q[0] + 1, q[1]), 'w')
            sc.flat(Cell(px, True), x0, y0 + 1)
        c.each.append(cracks)
    for i in range(n):
        me.glow = i / n * 1.4; me.p.sink = 6 + (i // 2) % 2
        if i % 2: c.burst('ember' if lv > 1 else 'spark', me.x, me.y + 3, 1, 1 + lv, 1.6 + i * .1, None, 360, lift=1.4, life=11)
        yield
    me.tremble = 0; me.glow = 0; me.load = 0; me.bite = 1.4; R = (.78, 1.02, 1.28)[lv - 1]; c.flash = 1 if lv == 3 else 0; c.stop = 3; under(c, me.x, me.y + 2, R, lv)
    for f in list(c.foes):
        if not f.hidden and math.hypot(f.x - x0, (f.y - y0) * 1.6) < 44 * R + 6: w = 1 if f.x > x0 else -1; strike(c, f, lv, w); f.hit(3.6 * w, 0, 3.8, 34, 14 * w, hurt=2 if abs(f.x - x0) < 30 * R else 1)
    me.set = None; me.rear = False; me.ang = 88; me.p = P(sink=2, lean=.05, near=(5, -5), feet=((4, -2), (-3, -3))); yield from me.play(Key(P(sink=0, lean=-.2, near=(3, -12), feet=((7, -6), (-2, -7)), hat=(0, -2), tail=5, plait=6), 6 + lv, 30, -6, 'out', lift=top + 13)); me.bite = 0
    yield from me.play(Key(P(sink=0, lean=-.05, near=(4, -13), feet=((5, -4), (-4, -3)), hat=(0, 1), plait=2), 3, 5, -2, 'both', lift=top + 12)); yield from me.play(Key(P(sink=0, lean=.05, near=(5, -13), feet=((5, -2), (-4, -1)), hat=(0, 4), plait=-4), 5, -10, -3, 'into', lift=0))
    c.thud(me.x, me.y, .7 + .25 * lv); c.jolt = 4; yield from me.play(Key(P(sink=7, lean=.24, near=(7, -4), feet=((11, 0), (-9, 0)), hat=(0, -3)), 2, 9), Key(P(sink=6, lean=.2, near=(7, -4), feet=((11, 0), (-9, 0))), 7, 7))
def under(c, x, y, R, level):                        # it runs out flat over the grass: 1 a low torn wreath and earth, 2 gold with the chain riding it, 3 the ground stands up in fire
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
        m = 6 + 3 * level
        for i in range(m):                           # tongues on the rim, the near ones lower than his boots; the third level's stand as high as he
            th = i / m * math.tau + .2; h = (6, 13, 17, 17, 14, 11, 8, 5, 3, 0, 0, 0)[k] * (.7, .9, 1.5)[level - 1] * (1 if math.sin(th) < .2 else .55)
            if h > 2: sc.put(Cell(ink(flame_px(h, (2.6, 3, 4.4)[level - 1], t, i * 3, T if level != 2 else 'WWso')), True), x + math.cos(th) * r1 * .95, y + math.sin(th) * r1 * .46, shadow=False, z=0)
        if level > 1:
            for i in range(2): th = k * .36 + i * math.pi; X, Y = x + math.cos(th) * (r1 + 5), y + math.sin(th) * (r1 + 5) * .47; sc.put(Cell(chain_px(k + i, 7)), X, Y, lift=5, z=1); c.burst('turf', X, Y, 2, 2, 1.4, lift=1.6, shape='leaf', rest=14, glow=False, life=18)
        if level > 2 and k == 1: [c.bit(x + math.cos(i * .33) * 20, y + math.sin(i * .33) * 9, 6, math.cos(i * .33) * 5.5, math.sin(i * .33) * 2.6, 1.4, .12, 20, 'Wsor', streak=7) for i in range(19)]
    c.each.append(d); c.burst('dirt', x, y, 3, round(16 * R), 3.4, lift=2.4, shape='chip', rest=20, glow=False, life=30); c.burst('turf', x, y, 3, round(14 * R), 3.8, lift=2.2, shape='leaf', rest=20, glow=False, life=30)
    if level == 3: [burning(c, x + math.cos(i * 1.1) * 50, y + math.sin(i * 1.1) * 21, 7, 26 + i * 2, 4 + i) for i in range(6)]
def a_heavy(level):                                  # one load after another out of the air into the mouth, all of it at a row; then the gun under him
    c, me, fs = stage_(level, ((134, 66), (156, 80), (176, 73)), 72 + 3 * level); [f.come(me, 46 + 24 * i, .2) for i, f in enumerate(fs)]; x0 = me.x
    def run():
        yield from me.stand(5)
        for k in range(level): yield from ram(c, me, k > 0)
        yield from lay_down(me, 3)
        for x, y, d in ((-30, 68, 24), (196, 70, 26), (-54, 80, 42), (222, 80, 44))[:2 + level // 2 + level // 3]: setattr(add(c, x, y).come(me, d, 3), 'life', 1)
        yield from shoot(c, me); yield from me.settle(2)
        yield from me.go(84 - me.x, 3, True, me.rest) if abs(84 - me.x) > 4 else wait(1); me.dir = 'right'; yield from me.settle(3); yield from until(lambda: min(abs(f.x - me.x) for f in c.foes[3:]) < 34); yield from burst(c, me); yield from me.settle(5); yield from me.go(x0 - me.x, 3, True, me.rest) if abs(x0 - me.x) > 3 else wait(1); me.dir = 'right'; yield from me.settle(4); yield from me.stand(10)
    return film(c, run())
def buckle(G, n=70): G.lean = .24; G.stunned = n; G.shake = 1
def a_big(level):                                    # one load stops it a step, two loads bend it over; then he is on it with the gun itself
    c, me, (G,) = stage_(level, ((116, 74, True),), 58); G.come(me, 60, .6); G.wall = 134
    def run():
        yield from me.stand(5); yield from ram(c, me); yield from lay_down(me, 4); yield from shoot(c, me, back=16); yield from ram(c, me); yield from ram(c, me, True); yield from lay_down(me, 4); yield from shoot(c, me, back=12); buckle(G)
        yield from me.settle(3); yield from me.go(G.x - me.x - 46, 3.4, True, me.rest); G.shake = 0; yield from shove(c, me, power=5, go=6); G.lean = .3; G.last = True; yield from spin(c, me, power=7); c.jolt = 6; yield from me.settle(6); yield from me.go(58 - me.x, 2, True, me.rest) if abs(58 - me.x) > 3 else wait(1); me.dir = 'right'; yield from me.settle(4); yield from me.stand(15)
    return film(c, run())
def struck(me, foe, way=-1):                         # a blow taken: the foe throws itself at him, he goes back a step
    foe.way = None; x = foe.x; foe.lift = .1; foe.vu = 2.2; foe.vx = (me.x - x) * .11
    yield from wait(7); foe.vx = -foe.vx * .5; me.flash = 2; me.c.jolt = 4; me.c.stop = 1; me.c.burst('blood', me.x, me.y + 1, 12, 7, 2.4, 0 if way > 0 else 180, 90, lift=1.4)
    yield from me.play(Key(P(sink=3, lean=-.3 * way * me.f, near=(4, -9), feet=((6, -1), (-7, 0)), hat=(0, -2), plait=4), 5, -24, 10 * way * me.f))
def a_fight(level):                                  # a turn, a stamp, all three loads; a blow taken and answered; a run, the burst with all of them round him; the big one
    c, me, (A, B, C, G) = stage_(level, ((118, 74), (146, 66), (166, 81), (214, 74, True)), 66); G.wall = 144; A.come(me, 34, .5); B.come(me, 62, .3); C.come(me, 86, .3); G.come(me, 100, .5)
    def run():
        yield from me.stand(4); yield from spin(c, me); D = add(c, -64, 75); D.come(me, 20, 1.5); yield from stamp(c, me, 3); yield from lay_down(me, 3); yield from shoot(c, me, back=24); D.come(me, 20, 2.6); yield from until(lambda: me.x - D.x < 42); yield from struck(me, D, 1); me.dir = 'left'; D.last = True; yield from shove(c, me); me.dir = 'right'; yield from me.dash(84 - me.x, 6); me.dir = 'right'
        for x, y, d in ((-14, 80, 26), (-32, 67, 40), (150, 81, 30)): f = add(c, x, y); f.come(me, d, 1.9); f.life = 1
        G.come(me, 44, .8); yield from wait(3); yield from burst(c, me, 9); buckle(G, 60); yield from me.go(max(5, G.x - me.x - 48), 4.2, True, me.rest); G.shake = 0; G.last = True; yield from shove(c, me, power=8, go=10); c.jolt = 6; yield from me.settle(4); yield from me.go(66 - me.x, 4.4, True, me.rest); me.dir = 'right'; yield from me.settle(4); yield from me.stand(10)
    return film(c, run())
def gain(c, me): me.load < me.level and seat(c, me, me.load + 1)     # what his iron strikes drives a load home: a band, a jump
def hammer(c, me, go=8):                             # 1: up over the shoulder, hung there, and down with all its weight
    yield from me.play(Key(P(sink=2, lean=-.12, near=(2, -8), feet=((4, 0), (-6, 0))), 3, -50, 0, 'into'), Key(P(sink=0, lean=-.3, near=(-3, -17), feet=((6, -2), (-6, 0)), plait=-2), 5, -128, -2, 'out')); yield
    yield from me.play(Key(P(sink=5, lean=.34, near=(8, -6), feet=((12, 0), (-9, 0)), plait=5, hat=(0, -1)), 3, 14, go, 'into', True)); x, y, u = me.mouth(); crater(c, x, me.y + 1, .3 + .1 * me.level, me.level); got = near(c, x - 6 * me.f, me.y, 22, 12); c.stop = 2 if got else 0
    for f in got: strike(c, f, me.level, me.f); f.hit((1 if not f.big else 2.6) * me.f, 0, .8, 40, 0, hurt=.7); gain(c, me)
    yield from me.play(Key(P(sink=6, lean=.3, near=(8, -6), feet=((12, 0), (-9, 0))), 5, 10, 0))
def below(c, me, size=1.0, hurt=1.2, way=None, tight=False):     # a shot straight down: the flame runs off flat behind him, who stands there is thrown the way he comes from
    x, y, u = me.mouth(); lv = me.level; way = way or -me.f; blast(c, x + 3 * way, y - 1, 4, way, lv, .46 * size, -8, False, z=-6); crater(c, x, me.y + 1, (.4 + .12 * lv) * size, lv); me.bite = 1.2
    for f in near(c, x, me.y, 15 if tight else 20 + 3 * lv, 14):
        strike(c, f, lv, way, .7, -6)
        if f.big: f.hit(4 * way, 0, 0, 30, hurt=hurt); f.lean = .14 * way
        else: f.hit(3.4 * way, 0, 2.2, 30, 14 * way, hurt=hurt)
def passing(c, me, n):                               # whoever he flies over is pressed flat by the wind of it, on that frame
    had = set()
    for _ in range(n):
        for f in near(c, me.x, me.y, 9, 13):
            if id(f) in had or f.lift > 0 or me.lift < 12: continue
            had.add(id(f)); f.stunned = max(f.stunned, 16); f.flash = 1; f.sq = .62; c.dust(f.x, f.y, 6, -me.f); c.burst('turf', f.x, f.y, 1, 6, 2, lift=1.5, shape='leaf', rest=8, glow=False, life=16)
        for f in c.foes: f.sq = min(1, f.sq + .05)
        yield
    for f in c.foes: f.sq = 1
CURL = P(sink=1, lean=.12, near=(4, -6), feet=((6, -6), (-3, -7)), hat=(0, 1), tail=5, plait=4)
LOWEST = {1: 40, 2: 19, 3: 13}
def vault(me):                                       # the mouth is set in the grass ahead, he runs up behind it till it stands under him
    L = LONG[me.level]; a0 = LOWEST[me.level]; yield from me.play(Key(P(sink=5, lean=-.05, near=(4, -9), feet=((8, 0), (-8, 0)), hat=(0, 1)), 5, a0, -2, 'both'))
    X, l0 = me.x + me.f * (me.hand()[0] + math.cos(math.radians(a0)) * L), me.lift; up = P(sink=1, lean=.2, near=(5, -8), feet=((3, -5), (-7, -4)), tail=6, plait=-3); p = me.p
    for i in range(5): q = ((i + 1) / 5) ** 1.3; me.p = p.mix(up, q); me.ang = lerp(a0, 80, q); a = math.radians(me.ang); h = me.hand(); me.lift = max(0, L * math.sin(a) + h[1]); me.x = X - me.f * (h[0] + math.cos(a) * L); yield
def hop(c, me, dx=40, sky=True, twice=False):        # 2: a shot at the grass hurls him over them. 3: a shot at the sky slams him down, the head of the gun first, he himself short of them
    lv = me.level; f_ = me.f; me.solid = False
    yield from vault(me); below(c, me, hurt=2); c.stop = 2; H = max(19 + 4 * lv, me.lift + 6); c.go(passing(c, me, 34)); yield
    yield from me.play(Key(CURL, 5, 98, dx * .34, 'out', lift=max(H * .72, me.lift + 4))); me.bite = 0
    yield from me.play(Key(P(sink=0, lean=.05, near=(3, -5), feet=((5, -4), (-5, -8)), tail=7, plait=2), 4, 122, dx * .24, 'out', lift=H))
    if twice:                                        # a load in the air, down behind him: it throws him higher still, and tears who follows him
        me.bite = 1.2; X, Y, U = me.mouth(); blast(c, X, Y, U, -me.f, lv, .5, 58, False, None, -4); c.jolt = 3
        for f in [f for f in c.foes if not f.hidden and -(34 if twice is True else twice) < (f.x - me.x) * me.f < -4 and abs(f.y - me.y) < 14][:2]: w = -me.f; strike(c, f, lv, w, .9); f.hit(3.6 * w, 0, 2.6, 30, 14 * w, hurt=2)
        yield from me.play(Key(CURL, 5, 104, dx * .16, 'out', lift=H + 3)); me.bite = 0; H += 3
    if not sky: yield from me.play(Key(P(sink=1, lean=.1, near=(5, -8), feet=((6, -3), (-4, -4)), hat=(0, 3), plait=-3), 6, LOWEST[lv], dx * .26, 'into', lift=0))
    else:                                            # it hangs: the gun goes up over him slowly, then drags him down
        yield from me.play(Key(P(sink=0, lean=-.16, near=(4, -15), feet=((5, -5), (-4, -6)), hat=(0, 1)), 6, -74, dx * .12, 'both', True, lift=H + 2)); me.bite = 1.2; blast(c, *me.mouth(), me.f, lv, .5, me.ang, False, me); c.jolt = 2; yield; yield
        yield from me.play(Key(P(sink=3, lean=.3, near=(8, -8), feet=((4, -6), (-6, -7)), hat=(-1, 4), plait=-6, tail=8), 4, LOWEST[lv], dx * .14, 'into', True, lift=0)); me.ang = LOWEST[lv]
    me.bite = 0; x, y, u = me.mouth(); s_ = (.55 + .17 * lv) if sky else .5; crater(c, x + 2 * f_, me.y + 1, s_, lv); c.stop = 2; c.jolt = 3 + lv if sky else 3
    for f in near(c, x + 6 * f_, me.y, (14 + 4 * lv) if sky else 16, 15): strike(c, f, lv, f_, .8 + .1 * lv); f.hit((3 + .5 * lv) * f_, 0, 3.2, 32, 14 * f_, hurt=2 if sky else 1.3); gain(c, me)
    if sky and lv == 3: burning(c, x + 12, me.y + 2, 9, 30); burning(c, x - 14, me.y + 3, 8, 26)
    yield from me.play(Key(P(sink=8, lean=.26, near=(9, -5), feet=((12, 0), (-10, 0)), hat=(0, -3)), 2, 16), Key(P(sink=6, lean=.22, near=(9, -5), feet=((12, 0), (-10, 0))), 6, 14)); me.solid = True; yield from me.play(Key(LOW, 6, 0, 0, 'both'))      # it has to be lugged out again
def hang(c, me, T):                                  # held: he stays up there as long as there is a load, one shot for each that comes: struck from above, flung behind him
    lv = me.level; me.solid = False; f_ = me.f; yield from vault(me); below(c, me, .8, 2, tight=True); me.load = max(0, me.load - 1); c.stop = 2; yield
    yield from me.play(Key(CURL, 7, 88, 8, 'out', lift=max(me.lift + 13, 34 + 3 * lv))); top = me.lift
    for i, f in enumerate(T[1:]):
        if not me.load: break
        k = ('ball', 'chain', 'grape')[me.load - 1]; go = max(-30, min(34, (f.x - me.mouth()[0]) * f_)); yield from me.play(Key(P(sink=1, lean=.06, near=(4, -5), feet=((5, -4), (-4, -5)), hat=(0, 2), plait=-2), 5, 86, go, 'into', lift=LONG[lv] - 3)); x, y, u = me.mouth(); me.load -= 1; below(c, me, {'ball': 1.15, 'chain': .8, 'grape': .7}[k], 2, tight=True); c.stop = 1
        if k == 'grape': [Fly(c, x, me.y + 1, 5, 'grape', -f_, 6 - abs(j), 34, 1, j * 1.3, lv) for j in (-1, 0, 1)]
        yield from me.play(Key(P(sink=0, lean=-.1, near=(3, -9), feet=((7, -7), (-1, -8)), hat=(0, -1), tail=4, plait=5), 6, 92, 4, 'out', lift=top + 2)); me.bite = 0
    yield from me.play(Key(P(sink=2, lean=.15, near=(5, -8), feet=((6, -2), (-5, -4)), hat=(0, 4), plait=-5), 7, 40, 6, 'into', lift=0)); me.solid = True; c.thud(me.x, me.y, 1); c.jolt = 4; yield from me.play(Key(P(sink=8, lean=.22, near=(8, -4), feet=((12, 0), (-9, 0)), hat=(0, -3)), 2, 12), Key(P(sink=6, lean=.2, near=(8, -4), feet=((12, 0), (-9, 0))), 6, 8))
BACKGUN = P(sink=3, lean=.12, near=(5, -8), feet=((8, 0), (-6, 0)))
def behind(me): yield from me.play(Key(P(sink=3, lean=.18, near=(7, -6), feet=((9, 0), (-7, 0))), 3, 16, 0, 'out'), Key(P(sink=0, lean=-.05, near=(3, -17), feet=((5, 0), (-6, 0))), 4, -96, 0, 'both', True), Key(BACKGUN, 3, -176, 2, 'out', True))
def about(c, me):                                    # half a turn, the gun swings round him, it lies behind him again
    me.whirl = 180; me.ring = ()
    for i in range(5): a = me.whirl; me.whirl = 180 + 36 * (i + 1); me.ring = tuple(list(me.ring) + [(lerp(a, me.whirl, j / 8), 0) for j in range(8)])[-26:]; yield
    me.whirl = None; me.ring = (); me.dir = 'left' if me.f > 0 else 'right'; me.ang = -176; me.p = BACKGUN
def hurl(c, me, dx=60, y1=None, power=4):            # one load: fired behind him, it throws him forward, the butt of the gun ahead
    lv = me.level; y0 = me.y; y1 = y0 if y1 is None else y1; me.solid = False; yield from me.play(Key(P(sink=5, lean=.3, near=(5, -8), feet=((9, 0), (-9, 0))), 3, -178, -2)); me.load = max(0, me.load - 1); me.bite = 1.3; blast(c, *me.mouth(), -me.f, lv, .7, me.ang + 180, lv < 2, None, -6); c.jolt = 3 + lv; [(strike(c, f, lv, -me.f, .8), f.hit(3.6 * -me.f, 0, 2.6, 30, -12 * me.f, hurt=2)) for f in c.foes if not f.hidden and 14 < (me.x - f.x) * me.f < LONG[lv] + 26 and abs(f.y - me.y) < 12]; x0 = me.x; had = set(); c.scorch(me.x - 22 * me.f, me.y, 6 + 2 * lv); yield
    fly = P(sink=2, lean=.62, near=(6, -9), feet=((-3, -4), (-12, -6)), tail=10, plait=-6, hat=(-1, 0)); a = me.p; n = 9
    for i in range(n + 6):
        q = min(1, (i + 1) / n); e = 1 - (1 - q) ** 2; me.x = x0 + dx * me.f * e; me.y = lerp(y0, y1, e); me.p = a.mix(fly, min(1, (i + 1) / 2)) if i < n else fly.mix(P(sink=6, lean=-.12, near=(4, -7), feet=((13, 0), (-3, 0)), plait=6, hat=(1, -1)), min(1, (i - n + 1) / 3)); me.lift = max(0, 7 * math.sin(min(1, q * 1.1) * math.pi)); me.ang = lerp(-178, -170, q)
        if i == 4: me.bite = 0
        if 1 < i < n and i % 2 == 0: sweepwind(c, me, lv)
        if i == n: c.thud(me.x, me.y, .5 + .1 * lv); plough(c, me.x - 16 * me.f, me.x + 8 * me.f, me.y, lv)
        for f in near(c, me.x + 13 * me.f, me.y, 13, 12):
            if id(f) in had or i > n: continue
            had.add(id(f)); strike(c, f, lv, me.f, 1, -3); c.stop = 2; c.jolt = 4
            if f.big: f.hit(8 * me.f, 0, 0, 40, hurt=1); f.lean = .24 * me.f; f.stunned = 60; x1 = f.x - 26 * me.f; dx = (x1 - x0) * me.f; me.x = x1
            else: side = -1 if f.y < me.y or f.y == me.y and len(had) % 2 else 1; f.hit(1.2 * me.f, 2.8 * side, 3.4, 34, 16 * me.f, hurt=2); f.blown = 0
        yield
    me.lift = 0; me.solid = True
def sweepwind(c, me, lv):                            # the way he came: rags of air, at the third level of fire
    x, y, u, f, t0, r = me.x - 12 * me.f, me.y, 10 + me.lift, me.f, c.t, random.randrange(99); T = ('Wyb', 'Wso', 'sor')[lv - 1]
    def d(sc, t):
        k = t - t0; px = {}
        if k > 4: return
        for j in (-1, 0, 1):
            L = (16 + 5 * lv - 5 * abs(j)) * (1 - k * .17)
            for i in range(round(L)):
                h = (1.2 + .5 * lv) * (1 - i / L) * (1 - k * .15)
                for b in range(-3, 4):
                    if abs(b) <= h and soft(i * .5 + r, j * 9, r) > k * .14: px[-f * i, round(j * 6 + b + i * j * .06)] = T[0 if k < 2 and i < L * .4 else 1 if k < 3 else 2]
        if px: sc.put(Cell(ink(px), True), x, y, lift=u, shadow=False, z=-2)
    c.each.append(d)
def wheel(c, me, drift=0, power=4.4):                # held: the gun goes round him at arm's length, every load kicks it faster; whoever is near is mown
    lv = me.level; n = max(1, me.load); me.ang = -150; me.solid = False; yield from me.play(Key(P(sink=4, lean=.1, near=(6, -6), feet=((9, 0), (-8, 0))), 4, -178)); me.tang = True; th = -20; me.whirl = th; me.ring = (); had = {}; v = 7; x = me.x; total = 11 * n + 12
    for i in range(total):
        if i % 11 == 3 and me.load: me.load -= 1; v += 17 if me.load or n == 1 else 21; X, Y, U = me.mouth(); me.bite = 1.3; blast(c, X, Y, U, 1, lv, .55, me.where[1], False, None, -8 if math.sin(math.radians(th)) < 0 else 5); c.jolt = 3; hot = 10
        else: hot = max(0, (hot if i > 3 else 0) - 1)
        if i % 11 == 8: me.bite = 0
        if i > 11 * n: v *= .86
        a = th; th += v; me.whirl = th; me.ring = tuple(list(me.ring) + [(lerp(a, th, j / 10), hot > 0) for j in range(10)])[-(20 + 14 * n):]; me.p = P(feet=((5, -(i % 4 < 2)), (-5, -(i % 4 > 1))), plait=5); me.x = x + drift * ease(i / total); me.lift = 2 * abs(math.sin(i * .5)) if v > 20 else 0
        if i % 3 == 0: c.burst('turf', me.x + math.cos(math.radians(th)) * 24, me.y + math.sin(math.radians(th)) * 11, 1, 2, 2, lift=1.6, shape='leaf', rest=12, glow=False, life=16)
        for f in near(c, me.x, me.y, LONG[lv] + 17, 16):
            if v < 7 or i - had.get(id(f), -99) < 12: continue
            had[id(f)] = i; w = 1 if f.x > me.x else -1; strike(c, f, lv, w); f.hit((2 if f.big else power) * w, 0, 3.2, 32, 16 * w, hurt=1.4 if f.big else 2); c.jolt = 3; f.lean = .12 * w if f.big else 0
        yield
    me.whirl = None; me.tang = False; me.ring = (); me.solid = True; me.lift = 0; me.bite = 0; me.ang = 4; me.p = P(sink=6, lean=-.2, near=(8, -6), feet=((12, 0), (-8, 0)), plait=7); c.thud(me.x + 8 * me.f, me.y, .5); yield from me.play(Key(P(sink=6, lean=.2, near=(8, -5), feet=((12, 0), (-8, 0)), plait=-3), 9, 8, 3))
def b_light(level):                                  # the hammer blow, the shot that lifts him over them, the shot that slams him down; then held, up there on his loads
    c, me, fs = stage_(level, ((40 + 8 + LONG[level] + 16, 74), (118 + 9 * level, 72)) + (((-12, 74),) if level > 2 else ()), 40, dy=14); fs[0].come(me, 30, .2); fs[1].way = None
    if level > 2: fs[2].come(me, 24, 1.3)
    def run():
        yield from me.stand(8); yield from hammer(c, me, 5); yield from hop(c, me, fs[1].x - LONG[level] - 15 - me.x - LONG[level] * .9 + 3 * level + 18 * (level < 2), level > 1, 66 * (level > 2)); me.load = level; me.new = c.t; T = []
        X = me.x
        for i in range(level): f = add(c, (-8, -30, 192)[i], 74); f.to((X - 46, X - 66, X + 40)[i], f.y, 2.4); T.append(f)
        yield from me.settle(4); me.dir = 'left'; yield from until(lambda: T[-1].way and abs(T[min(1, level - 1)].x - T[min(1, level - 1)].way[0]) < 6); level > 2 and T[2].to(X - 40, T[2].y, 2.2); yield from hang(c, me, T); yield from me.settle(5); yield from me.go(40 - me.x, 2.4, True, me.rest) if abs(me.x - 40) > 4 else wait(1); me.dir = 'right'; yield from me.settle(4); yield from me.stand(14)
    return film(c, run())
def b_heavy(level):                                  # full bands: a jump each, the way he holds; then full again and all of them at once, round and round
    c, me, fs = stage_(level, ((84, 74), (110, 74), (62, 53), (116, 41))[:1 + level], 40, dy=8); me.load = level
    def run():
        yield from me.stand(6); yield from behind(me); yield from hurl(c, me, 80)
        if level > 1: yield from about(c, me); yield from hurl(c, me, 66, 64)
        if level > 2: yield from about(c, me); yield from hurl(c, me, 64, 51)
        N = []; R = LONG[level] + 7
        for i, (x, y) in enumerate(((190, 74), (-14, 73), (214, 71))[:max(2, level)]): f = add(c, x, y); f.life = 1; f.come(me, R + (30 if i > 1 else 0), 2.1 - .3 * (i > 1)); N.append(f)
        me.ang = -170; yield from me.play(Key(P(sink=2, lean=-.05, near=(4, -15), feet=((6, 0), (-5, 0))), 3, -90), Key(LOW, 3, 0))
        x1 = 86; k = max(1, abs(x1 - me.x) / 3.2); vy = (82 - me.y) / k; me.dir = 'right' if x1 > me.x else 'left'; g = me.go(x1 - me.x, 3.2, True, me.rest)
        for _ in g: me.y = min(82, me.y + vy); yield
        me.y = 82; me.dir = 'right'; me.p = me.rest
        for i in range(level): gain(c, me); yield from wait(2)
        yield from until(lambda: max(abs(f.x - me.x) for f in N[:2]) < R + 8); level > 2 and N[2].come(me, R - 2, 1.5); yield from wheel(c, me, 4); yield from me.settle(4); yield from me.go(40 - me.x, 3.8, True, me.rest); me.dir = 'right'; yield from me.settle(4); yield from me.stand(12)
    return film(c, run())
def b_big(level):                                    # over it with one shot, down behind it; butt first into it, it reels; once more, it breaks
    c, me, (G,) = stage_(level, ((104, 74, True),), 46, dy=11); G.come(me, 50, .3)
    def run():
        yield from me.stand(6); yield from hammer(c, me, 8); G.stunned = 40; yield from hop(c, me, 84 - LONG[level] + 6, True); me.load = 2; me.new = c.t; me.dir = 'left'; me.ang = 0; G.way = None; G.stunned = 60; G.shake = 1; yield from me.settle(3); yield from behind(me); yield from hurl(c, me, 60); G.shake = 1; G.stunned = 80; yield from me.play(Key(BACKGUN, 5, -172, -10)); G.last = True; yield from hurl(c, me, 60); c.jolt = 6
        me.ang = -170; yield from me.play(Key(P(sink=2, lean=-.05, near=(4, -15), feet=((6, 0), (-5, 0))), 4, -90), Key(LOW, 4, 0)); yield from me.settle(4); yield from me.go(46 - me.x, 2, True, me.rest) if abs(me.x - 46) > 3 else wait(1); me.dir = 'right'; yield from me.settle(4); yield from me.stand(14)
    return film(c, run())
def b_fight(level):                                  # over them, down on them, through them, round among them; a blow taken; the big one last
    c, me, (A, B, G) = stage_(level, ((96, 74), (142, 73), (206, 74, True)), 40, dy=14); A.come(me, 38, .2); G.to(140, G.y, .4)
    def run():
        yield from me.stand(5); D = add(c, -66, 74); D.come(me, 22, 2.1); yield from hop(c, me, 26, True, True); me.load = 3; me.new = c.t; yield from until(lambda: me.x - D.x < 46); yield from struck(me, D, 1); E = add(c, 10, 73); E.life = D.life = 1; E.come(me, 60, 1); me.dir = 'left'; me.ang = 0; N = [add(c, 212, 73), add(c, -60, 74)]; [(setattr(f, 'life', 1), f.come(me, d, 2.4)) for f, d in zip(N, (42, 32))]; yield from behind(me); yield from hurl(c, me, 58)
        me.load = 2; me.new = c.t; yield from until(lambda: N[0].x - me.x < 64 or N[0].hidden); me.dir = 'right'; yield from wheel(c, me, 10); me.load = 1; G.last = True; yield from behind(me); G.way = None; yield from hurl(c, me, 90); c.jolt = 6; me.ang = -170; yield from me.settle(4); yield from me.go(40 - me.x, 4.2, True, me.rest); me.dir = 'right'; yield from me.settle(4); yield from me.stand(12)
    return film(c, run())
POLE = {1: 25, 2: 29, 3: 33}
def pole_px(level, ang, at, t=0, glow=0):             # what he rams with and fights with: 1 a wood block, 2 brass and wet fleece, 3 the beast's own claw on black iron
    L = POLE[level]
    def fn(u, v):
        if u < -9 or u > L: return
        h = L - (6, 7, 12)[level - 1]
        if u > h:
            if level == 1: return ('s' if v < -1 else 'o' if v < 1.4 else 'u') if abs(v) < 3 else None
            if level == 2: return ('W' if v < 1 + math.sin(u * 2) else 'y') if abs(v) < 3.4 + .7 * math.sin(u * 2.4) else None
            q = (u - h) / (L - h); hot = 'soo' if glow else 'Wyb'
            if q < .3 and abs(v) < 2.6: return 'b' if v < 0 else 'n'
            for i in (-1, 0, 1):                     # three talons, bowed out and closed in again
                m = i * (1.2 + 5.2 * math.sin(q * 2.45)); w = 1.5 * (1 - q) ** .5 + .3
                if abs(v - m) < w: return hot[0 if v < m and q > .3 or q > .8 else 1 if v < m + .5 else 2]
            return
        if abs(v) > .9: return
        return (('s', 'u') if level == 1 else ('s', 'o') if int(u + 9) % 9 < 2 and level == 2 else ('o', 'u') if level == 2 else ('W', 'y') if int(u + 9) % 11 < 2 else ('y', 'n'))[v > 0]
    return ink(turned(fn, ang, 1, (L, 9), at))
class Cannon(Act):                                   # the gun on its own: 1 forked on a stake, 2 on a truck with two wheels, 3 on four iron claws that walk
    def __init__(s, c, me, x, y):
        super().__init__(c, {}, x, y, 'right'); s.me, s.level, s.load, s.new, s.glow, s.jaw, s.bite, s.yaw, s.roll, s.kick, s.hop, s.home = me, me.level, 0, -9, 0, 0, 0, 0, 0, 0, 0, x; s.fuse = 0; s.tilt = 0; s.high = (9, 10, 12)[me.level - 1]; c.acts.append(s); me.away = True; c.gun = s
    def aim(s): a = math.radians(s.yaw); d = (math.cos(a), math.sin(a) * .5); return math.degrees(math.atan2(d[1], d[0])) - s.tilt, math.hypot(*d)
    def spot(s, u, v=0): a, q = s.aim(); a = math.radians(a); o = -(4, 7, 11)[s.level - 1]; return s.x + s.kick + math.cos(a) * (u + o) * q, s.y + (math.sin(a) * u if not s.tilt else 0), s.high - v + s.hop + (math.sin(-a) * u if s.tilt else 0)
    def tick(s):
        super().tick(); s.jaw += (max(s.bite, .15) - s.jaw) * .5; x = s.x + s.kick; s.roll += x - getattr(s, 'was', x); s.was = x
        if not s.hidden: breathe_out(s.c, s.level, s.spot, 1, s.load)
        if s.fuse > 0: s.fuse -= 1; x, y, u = s.spot(-6, -5); s.c.burst('spark', x, y + 1, u, 3, 1.6, 270, 200, lift=1.3, life=9)
    def draw(s, sc):
        lv = s.level; a, q = s.aim(); o = (4, 7, 11)[lv - 1]; ar = math.radians(a); H = s.high; at = (round(-math.cos(ar) * o * q), round(-H - math.sin(ar) * o)); g = gun_px(lv, a, at, q, s.c.t, s.load, s.new, s.glow, s.jaw); m = {}
        if lv == 1:
            for y in range(-H + 2, 1): m.update({(x, y): 'su'[x > 0] for x in (-1, 0, 1)})
            m.update({(x, y): 'u' for x, y in ((-3, -H + 3), (3, -H + 3), (-2, -H + 4), (2, -H + 4), (-2, 0), (2, 0), (-3, 1), (3, 1))})
        elif lv == 2:
            m.update({(x, y): 'o' if y < -6 else 'u' if y < -4 else 'w' for x in range(-11, 9) for y in range(-8, -2) if x > -11 + (y + 8) // 3})
            for X in (-7, 5):
                for x in range(-5, 6):
                    for y in range(-5, 6):
                        d = math.hypot(x, y); th = (math.degrees(math.atan2(y, x)) - s.roll * 13) % 90
                        if d < 4.9: m[X + x, y - 4] = 's' if d < 1.3 else ('o' if y < 0 else 'u') if d > 3.3 else 'w' if th < 34 else 'k'
        else:
            for i, X in enumerate((-8, 7, -12, 3)):  # two and two they step as it goes; at rest the claws knead
                st = s.roll * .45 + i * math.pi * (.5 if i < 2 else .5) + (i > 1) * math.pi; dx, up = round(math.cos(st) * 2.5), max(0, round(math.sin(st) * 3)) if abs(s.x + s.kick - getattr(s, 'last', 0)) > .05 else 0; T = 'yb' if i < 2 else 'bn'; L_ = {}
                line(L_, (X, -8), (X + dx - 1, -4 - up), 3, T); line(L_, (X + dx - 1, -4 - up), (X + dx + 1, -1 - up), 3, T); L_.update({(X + dx + j, -up + (j > 3)): ('W' if j > 2 else 'y') if i < 2 else 'b' for j in range(-1, 6)}); m = {**ink(L_), **m} if i > 1 else {**m, **ink(L_)}
            s.last = s.x + s.kick
        sc.flat(Cell({(x, y): 'g' for x in range(-20, 22) for y in range(-3, 4) if (x / (11 + 3 * lv)) ** 2 + (y / 3) ** 2 <= 1}), s.x + s.kick, s.y); sc.put(Cell({**ink(m), **g}, True), s.x + s.kick, s.y, lift=s.hop, shadow=False, z=0)
def fire(c, G, kind, on=None):                       # it goes off by itself, is thrown back and comes on again
    lv = G.level; X, Y, U = G.spot(LONG[lv]); a, q = G.aim(); G.bite = 1.3; G.load = max(0, G.load - 1); blast(c, X, Y, U, 1, lv, .95 if kind == 'ball' else .7, a, kind == 'ball' or lv < 3); c.jolt = 2 + lv; vy = math.sin(math.radians(a)); v = {'ball': 10, 'chain': 7, 'grape': 9}[kind]
    if kind == 'grape': [Fly(c, X - abs(j) * 2, G.y + vy * 40, U, 'grape', 1, v - abs(j) * .5, 78 - abs(j) * 5, 1.4, vy * v + j * .55, lv, on) for j in (0, -1, 1, -2, 2, -3, 3)]
    else: Fly(c, X, G.y + vy * 36, 7 if kind == 'ball' else 5, kind, 1, v, 190, 5.2, vy * v, lv, on)
    if abs(vy) < .1 and kind == 'ball': scar(c, X + 8, X + 70 + 18 * lv, G.y, lv)
    if G.hold_ if hasattr(G, 'hold_') else False: G.hop = 2; yield; yield; G.hop = 0; yield; G.bite = 0; return
    k = (5, 11, 9)[lv - 1]
    for i in range(3): G.kick = -k * (.5, .85, 1)[i]; G.hop = (2, 3, 1)[i]; yield
    G.hop = 0; G.bite = 0; c.dust(G.x - 18, G.y, 5, -1)
    for i in range(9): G.kick = -k * (1 - ease((i + 1) / 9)); yield
    G.kick = 0
def match(c, me, G):                                 # tapped: turned half round, the pole's head on its touch hole; from there it burns alone
    me.dir = 'left'; me.ang = 180 - me.ang; yield from me.play(Key(P(sink=0, lean=-.1, near=(1, -13), feet=((5, 0), (-6, 0))), 3, -50), Key(P(sink=3, lean=.24, near=(8, -9), feet=((10, 0), (-8, 0))), 3, -6, 2)); G.fuse = 40; G.glow = .5; c.dust(G.x, G.y, 3, 1); yield; yield
def lob(c, me, G, f, X, n, kind, top=40, snap=False):   # who hangs on the pole goes up and over in one high bow and comes down before the mouth; the shot leaves so that both are there on one frame
    lv = me.level; f.grip = True; f.ripe = False; f.way = None; x0, y0, l0 = f.x, f.y, f.lift; U = G.high - 7; w = 1
    if kind: gap = max(1, round((X - 8 - G.spot(LONG[lv])[0]) / {'ball': 10, 'chain': 7, 'grape': 9}[kind])); c.go(late(max(0, n - gap), fire(c, G, kind)))
    def g():
        for i in range(n):
            q = (i + 1) / n; f.x = lerp(x0, X, q); f.y = lerp(y0, G.y, ease(q)); f.lift = lerp(l0, U, q) + 4 * top * q * (1 - q); f.turn = 360 * q * w; f.stunned = 20; i % 4 == 0 and i < n * .6 and c.burst('dirt', f.x, f.y, f.lift + 4, 1, .6, lift=.5, shape='chip', rest=4, glow=False, life=12)
            f.ripe = q > .9 and not snap; yield
            if f.grip is None or f.hidden: return
        for _ in range(4):
            f.ripe = not snap; yield
            if f.grip is None or f.hidden: return
        f.grip = None; f.ripe = False
    c.go(g())
def late(n, g): yield from wait(n); yield from g
def aside(c, me, G, f, vx, up=2.4): vy = (G.y - f.y) * .16; f.hit(vx * me.f, 0 if f.big else vy, up, 34, 12 * me.f if up > 1 else 0, hurt=.3); f.y0 = G.y if not f.big else f.y0; f.way = (f.x + 60, G.y) if not f.big else f.way
def band(c, G):                                      # his blow on a foe drives a load home in the gun
    if G.load < G.level: G.load += 1; G.new = c.t; x, y, u = G.spot(SPOT[G.level][G.load - 1] + 2, -5); c.burst('spark', x, y + 1, u, 4 + G.level, 1.6, lift=1.1, life=10)
def poke(c, me, G, power=3.4, far=0):                # 1: the pole straight ahead, off the hind foot; the second level's goes through two
    yield from me.play(Key(P(sink=3, lean=-.2, near=(-6, -8), feet=((3, 0), (-9, 0)), plait=-2), 5, 3, -2), Key(P(sink=4, lean=.42, near=(9, -9), feet=((13, 0), (-12, 0)), tail=6, plait=4), 2, 0, 11, 'line', True)); me.hot = c.t + 5; got = ahead(c, POLE[me.level] + 14 + far, 11); c.stop = 2 if got else 0; rushp(c, me)
    for f in got: strike(c, f, me.level, me.f); f.hit((power if not f.big else 5) * me.f, 0, .5, 26, 0, hurt=.3); f.lean = .12 * me.f if f.big else 0
    if got: band(c, G)
    yield from me.play(Key(P(sink=4, lean=.36, near=(8, -9), feet=((13, 0), (-12, 0))), 4, 4, 0))
def rushp(c, me): L, LONG[me.level] = LONG[me.level], POLE[me.level]; a, me.away = me.away, False; rush(c, me); LONG[me.level] = L; me.away = a
def toss(c, me, G, f, X, n=26, kind=None, snap=False):     # 2: from low behind up over his head: who hangs on it is thrown over into the gun's way
    yield from me.play(Key(P(sink=5, lean=.1, near=(-3, -5), feet=((7, 0), (-8, 0)), plait=-3), 5, 24, max(-2, min(9, (f.x - me.x) * me.f - POLE[me.level] - 6)))); yield
    yield from me.play(Key(P(sink=0, lean=-.18, near=(5, -16), feet=((10, 0), (-6, -2)), plait=5, hat=(0, -1)), 3, -112, 6, 'line', True)); c.stop = 2; me.hot = c.t + 5; strike(c, f, me.level, me.f); f.flash = 2; band(c, G); lob(c, me, G, f, X, n, kind, snap=snap)
    yield from me.play(Key(P(sink=0, lean=-.24, near=(3, -17), feet=((10, 0), (-6, 0))), 4, -128, 0))
def slam(c, me, G, go=0):                            # 3: round and down on its back: it jumps under the blow
    me.dir = 'left' if G.x < me.x else 'right'; me.ang = 180 - me.ang if me.f < 0 else me.ang; yield from me.play(Key(P(sink=0, lean=-.26, near=(-2, -18), feet=((5, 0), (-6, 0))), 4, -120, go), Key(P(sink=4, lean=.3, near=(8, -10), feet=((11, 0), (-9, 0)), plait=4), 3, -8, 4, 'into', True)); x, y, u = G.spot(-2, -5); c.burst('spark', x, y + 2, u, 8, 2.4, 270, 160, lift=1.4, life=11); c.dust(G.x, G.y, 6, 1); c.stop = 1; c.jolt = 3
def snapup(c, me, G, f, n):                          # the third level: the beast rears on its hind claws and takes the thrown one out of the air
    lv = me.level
    for i in range(n - 3): q = ease(min(1, (i + 1) / 9)); G.tilt = 46 * q; G.bite = 1.4 * q; G.hop = 3 * q; yield
    yield from until(lambda: f.lift < 34 or f.hidden)
    X, Y, U = G.spot(HINGE + 9); f.grip = True; x0, y0, l0 = f.x, f.y, f.lift
    for i in range(2): q = (i + 1) / 2; f.x, f.y, f.lift = lerp(x0, X, q), lerp(y0, Y + 1, q), lerp(l0, U - 8, q); yield
    f.grip = None; f.x, f.y, f.lift = X, Y, U - 8; strike(c, f, 3, 1, 1.1); G.bite = 0; G.jaw = 0; c.stop = 2; c.jolt = 6; had = len(c.pieces); litter(c, f, 2.2, 5, .8); c.pieces[had:] = c.pieces[had:had + 3]; [(setattr(p, 'free', 1), setattr(p, 'vx', 1.6 + .9 * i), setattr(p, 'vu', 2.4 - .5 * i), setattr(p, 'vy', -.5), setattr(p, 'rest', 4)) for i, p in enumerate(c.pieces[had:])]; f.hidden = True; G.load = lv; G.new = c.t
    for i in range(14):                              # it chews, it swallows, all three bands stand red hot
        G.bite = (0, .6)[i // 3 % 2]; G.tilt = 46 * (1 - ease((i - 5) / 8)); G.hop = 3 * (1 - ease((i - 5) / 8)); G.glow = i / 14; x, y, u = G.spot(HINGE + 8, 4); i % 3 == 0 and c.burst('goo', x, y + 1, u, 3, 1.6, 40, 120, lift=1, life=12); yield
    G.tilt = 0; G.hop = 0; G.bite = 0
def load(c, G): G.load = min(G.level, G.load + 1); G.new = c.t; G.bite = .8; x, y, u = G.spot(SPOT[G.level][G.load - 1] + 2, -5); c.burst('spark', x, y + 1, u, 5 + 3 * G.level, 2, lift=1.2, life=11); c.jolt = 3; c.dust(G.x, G.y, 5, 1); c.go(then(5, setattr, G, 'bite', 0))
def behind_it(me, G, n=4): x, y = G.x - (24, 31, 35)[me.level - 1], G.y + 1; k = max(1, abs(x - me.x) / n); vy = (y - me.y) / k; yield from step_to(me, x, y, n); me.dir = 'right'
def step_to(me, x, y, v=3):
    k = max(1, math.ceil(max(abs(x - me.x), abs(y - me.y)) / v)); dy = (y - me.y) / k
    if abs(x - me.x) > v:
        for _ in me.go(x - me.x, v, True, me.rest): me.y += max(-abs(y - me.y), min(abs(y - me.y), dy)); yield
    while abs(me.y - y) > 1: me.y += 1.6 * (1 if y > me.y else -1); yield
    me.y = y
def push(c, me, G, dx=70):                           # held light: his shoulder to its tail, it starts hard and then runs, over all in its way
    lv = me.level; w, me.weapon = me.weapon, None; me.solid = False; hands = dict(near=(10, -10), far=(11, -8)); yield from me.play(Key(P(sink=4, lean=.3, feet=((8, 0), (-10, 0)), **hands), 5)); x0, g0 = me.x, G.x; n = 25; had = set(); me.calm = False
    for i in range(n):
        q = (i + 1) / n; e = q ** 1.9 if q < .6 else 1 - (1 - q) ** 1.5 * (1 - .6 ** 1.9) / .4 ** 1.5; me.x, G.x = x0 + dx * e, g0 + dx * e; a, b, s_, tail, pl = RUN[int(dx * e / 4) % 6]; me.p = P(sink=5 + s_, lean=.5, feet=(a, b), tail=6, plait=-5, **hands); G.hop = (i % 4 < 2) if i > 8 else 0
        if i % 3 == 0: c.dust(G.x - 8, G.y, 4 + lv, -1); c.burst('ember' if lv > 1 else 'turf', G.x - 4, G.y, 1, 1 + lv, 2, 180, 40, lift=1.2, life=12)
        for f in near(c, G.x + LONG[lv] - 6, G.y, 15, 12):
            if id(f) in had: continue
            had.add(id(f)); strike(c, f, lv, 1, 1.2); c.jolt = 4; f.hit(3 if f.big else 4.4, 0, 3.2, 34, 14, hurt=2)
            if f.big: f.lean = .22; f.x += 6
        yield
    G.hop = 0; plough(c, g0 - 4, G.x - 6, G.y + 1, lv); lv > 1 and plough(c, g0 - 6, G.x - 9, G.y - 2, 1); yield from me.play(Key(P(sink=5, lean=.2, feet=((12, 0), (-6, 0)), **hands), 5)); me.weapon = w; me.solid = True
def mow(c, me, G, T):                               # held heavy: by its tail he turns it from one to the next, a shot for each: the row falls from one end to the other
    lv = me.level; w, me.weapon = me.weapon, None; hands = dict(near=(10, -10), far=(11, -8)); yield from me.play(Key(P(sink=4, lean=.1, feet=((9, 0), (-8, 0)), **hands), 3)); G.hold_ = True; x, y = me.x, me.y; T = sorted(T, key=lambda f: f.y); G.glow = 1
    def at(yaw): G.yaw = yaw; a = math.radians(yaw); me.y = y - math.sin(a) * 15; me.x = x + (1 - math.cos(a)) * 8
    for n, f in enumerate(T):
        a0 = G.yaw
        for i in range(8 if n == 0 else 5): a1 = math.degrees(math.atan(2 * (f.y - G.y) / max(20, f.x - G.x))); at(lerp(a0, a1, ease((i + 1) / (8 if n == 0 else 5)))); me.p = P(sink=5, lean=.24, feet=((10, -(i % 4 < 2)), (-9, -(i % 4 > 1))), **hands); yield
        G.load = max(G.load, 1); f.life = min(f.life, .3 if n == len(T) - 1 and lv == 3 else 1); c.go(fire(c, G, 'ball' if lv == 1 or n % 2 == 0 else 'chain' if lv == 2 or n % 4 == 1 else 'grape')); G.load = len(T) - 1 - n if len(T) - 1 - n < lv else lv
        for i in range(4): me.p = P(sink=3, lean=-.14, feet=((10, 0), (-9, 0)), plait=4, hat=(0, -(i < 2)), **hands); yield
    G.glow = 0; G.load = 0; a0 = G.yaw; yield from wait(3)
    for i in range(7): at(a0 * (1 - ease((i + 1) / 7))); yield
    G.hold_ = False; me.weapon = w; me.y = y
def haul(c, me, G, x1, n):                           # and back with it to its place
    w, me.weapon = me.weapon, None; me.calm = False; e = (G.x - x1) / n
    for i in range(n): me.x -= e; G.x -= e; a, b, s_, _, _ = WALK[(i // 3) % 6]; me.p = P(sink=2 + s_, lean=-.3, near=(10, -9), far=(11, -8), feet=(b, a)); yield
    me.weapon = w
def crew(level, foes, x=94, y=86, gx=68, gy=62):
    c, me, fs = stage_(level, foes, x, y); L = POLE[level]; me.pole = True; me.live_ = False; me.weapon = lambda at, a: pole_px(level, a, at, c.t, me.hot > c.t); me.reach_ = L; me.base = 8; me.tone = (('W', 'y', 'b'), ('W', 's', 'o'), ('W', 'y', 'b'))[level - 1]; me.rest = me.p = P(sink=0, near=(7, -8), feet=((5, 0), (-4, 0))); me.ang = me.restang = -72; G = Cannon(c, me, gx, gy); return c, me, fs, G
def c_light(level):                                  # poke, toss, the blow on the gun: it shoots him out of the air; the second level throws two, the third's beast eats one first; then his shoulder to it
    c, me, fs, G = crew(level, ((134, 86), (154, 86))[:1 + (level > 1)]); fs[0].come(me, 32, .3); A = fs[0]
    if level > 1: fs[1].come(me, 50, .3)
    X = 140
    def run():
        yield from me.stand(6); yield from poke(c, me, G, 1.6, 20 if level == 2 else 0); yield from me.play(Key(P(sink=3, lean=.05, near=(4, -8), feet=((8, 0), (-7, 0))), 2, 10))
        if level == 3: c.go(snapup(c, me, G, A, 19)); yield from toss(c, me, G, A, 108, 22, None, True); yield from me.settle(4); yield from until(lambda: A.hidden)
        else: yield from toss(c, me, G, A, X, 24, 'ball' if level == 1 else 'chain'); yield from slam(c, me, G, 5); yield from wait(3)
        if level > 1:
            B = fs[1]; me.dir = 'right'; yield from me.settle(3); B.come(me, 32, 1.4); yield from step_to(me, max(92, min(104, B.x - 38)), 86, 2.4); me.dir = 'right'; B.come(me, 32, 2.2); yield from until(lambda: B.x - me.x < 48); yield from toss(c, me, G, B, X, 22, 'ball' if level == 2 else 'grape'); yield from slam(c, me, G, 5); yield from wait(2)
        T = [add(c, x, 62) for x in (214, 234, 254)[:1 + level // 2 + level // 3]]; [f.to((118, 139, 160)[i], 62, 2.6) for i, f in enumerate(T)]
        for f in T: f.life = 1
        yield from behind_it(me, G); yield from until(lambda: T[-1].x < 166 or T[-1].hidden); yield from push(c, me, G, 30 if level > 1 else 40)
        if level > 1: G.load = 1; yield from fire(c, G, 'ball' if level == 2 else 'grape')
        yield from me.settle(2); yield from haul(c, me, G, 68, 9); yield from step_to(me, 94, 86, 4.4); me.dir = 'right'; yield from me.settle(4); yield from me.stand(11)
    return film(c, run())
def c_heavy(level):                                  # the bands are full: the match, and it fires alone, load by load, while he throws them into its way; then he turns it himself
    c, me, fs, G = crew(level, ((130, 86), (158, 87), (182, 86))[:level]); [f.come(me, 34 + 22 * i, .6) for i, f in enumerate(fs)]; G.load = level
    def run():
        yield from me.stand(4); yield from match(c, me, G); me.dir = 'right'; me.ang = -128; yield from me.settle(3)
        N = []
        for i, f in enumerate(fs):
            for j, (x, y, x1) in enumerate((((212, 44, 142), (224, 82, 142)), ((212, 42, 142), (224, 62, 156), (224, 82, 142)), ((212, 40, 146), (224, 63, 150), (224, 86, 142)))[level - 1] if i == level - 1 else ()): g = add(c, x, y); g.to(x1, y, 3.2); N.append(g)
            [g.come(me, 34 + 22 * j, 2.8) for j, g in enumerate(fs[i:])]; yield from until(lambda: f.x - me.x < 52 and f.y - me.y < 6); yield from toss(c, me, G, f, (140, 132, 126)[i], 24 - 2 * level, ('ball', 'chain', 'grape')[G.load - 1 if G.load else 0]); yield from me.settle(2)
            if me.x > 104 and i < level - 1: yield from me.go(98 - me.x, 3, False, me.rest, False)
        G.glow = 0
        yield from behind_it(me, G); yield from until(lambda: max(f.x for f in N if not f.hidden) < 164); yield from mow(c, me, G, N); yield from me.settle(3); yield from step_to(me, 94, 86, 4); me.dir = 'right'; yield from me.settle(4); yield from me.stand(12)
    return film(c, run())
def c_big(level):                                    # too heavy to toss: a ball throws it back a step, the thrust stops it, then the gun itself into its breast and both loads
    c, me, (B,), G = crew(level, ((126, 64, True),), 92, 86, 60); B.come(me, 60, .2); B.y0 = 64; G.load = 1
    def run():
        yield from me.stand(6); yield from match(c, me, G); yield from fire(c, G, 'ball'); B.way = (108, 80); B.speed = 1.6; me.dir = 'right'; me.ang = -128; yield from me.settle(4); yield from until(lambda: B.x < 141); yield from poke(c, me, G, far=8); buckle(B, 90); B.vy = -3.6; B.way = (126, 63); B.speed = 0
        yield from me.settle(3); yield from slam(c, me, G); load(c, G); yield from wait(4); G.load = 2; yield from behind_it(me, G, 3.6); B.y = 63; B.shake = 0; yield from push(c, me, G, max(14, min(30, B.x - G.x - 38))); B.lean = .3; B.stunned = 60; yield from fire(c, G, 'chain'); B.x = min(B.x, 142); B.last = True; yield from fire(c, G, 'ball'); c.jolt = 6
        yield from me.settle(4); yield from haul(c, me, G, 60, 12); yield from step_to(me, 92, 86, 3.4); me.dir = 'right'; yield from me.settle(4); yield from me.stand(12)
    return film(c, run())
def c_fight(level):                                  # thrown to the beast, thrown before its mouth; a blow taken; the row mown; the big one run over and shot
    c, me, (A, D, K), G = crew(level, ((132, 86), (206, 87), (236, 63, True))); A.come(me, 32, .3); D.come(me, 60, 1)
    def run():
        yield from me.stand(5); c.go(snapup(c, me, G, A, 17)); yield from toss(c, me, G, A, 108, 22, None, True); yield from me.settle(4); D.come(me, 26, 2.6); yield from until(lambda: A.hidden); me.dir = 'right'; yield from until(lambda: D.x - me.x < 38); yield from struck(me, D); N = [add(c, x, y) for x, y in ((206, 42), (220, 84))]; [f.to(142, f.y, 2.2) for f in N]; K.to(172, 63, 1); D.way = None; yield from me.settle(3); yield from toss(c, me, G, D, 134, 22, 'ball'); yield from slam(c, me, G, 3)
        yield from behind_it(me, G, 3.8); K.to(146, 63, 1.3); yield from mow(c, me, G, N); K.y = 63; yield from until(lambda: K.x < 151); buckle(K, 60); yield from push(c, me, G, max(18, min(34, K.x - G.x - 38))); K.shake = 0; K.x = min(K.x, 146); K.last = True; G.load = 1; yield from fire(c, G, 'ball'); c.jolt = 6; yield from haul(c, me, G, 68, 13); yield from step_to(me, 94, 86, 3.8); me.dir = 'right'; yield from me.settle(4); yield from me.stand(12)
    return film(c, run())
SCENES = {k: looped(v) if k != 'arms' else v for k, v in dict(globals()).items() if re.fullmatch('arms|[abc]_(light|heavy|big|fight)', k)}
