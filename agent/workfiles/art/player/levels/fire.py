# fire.py: the fire his boots strike as he leaps (level 3, broader at 5), three ways: a furrow, b cracks, c grass. Strike(c, x, y, way, style, level) lives on the field c.
# every one: boots tear the ground (clods, sparks thrown back), fire surges past its size, settles, breathes, sinks to embers, smoke; the burnt ground stays a while.
import math, random
from him import *
def flames(T, t):                                       # tongues (x, y, high, wide, seed) grown into one fire, inked: white at the root, red at the tips, licks that tear off
    H = {}
    for x, y, h, w, s in T:
        if h < 1.5: continue
        for j in range(math.ceil(h) + 1):
            k = j / h
            if k > 1: break
            half = w * (1 - k) ** .75 * (.72 + .5 * math.sin(min(1, k * 2.6) * math.pi * .5 + .3)) * (.45 if j == 0 else .8 if j == 1 else 1); mid = x + math.sin(t * .75 + s * 2.1 - k * 3.4) * k * (1.2 + h * .13) - .9 * k * k
            for a in range(math.floor(mid - half), math.ceil(mid + half) + 1):
                d = abs(a - mid) / max(.5, half)
                if d <= 1: q = (a, round(y) + (w > 2) - j); H[q] = max(H.get(q, 0), (1 - d * .62) * (1 - k * .8))
        f = (t * .11 + s * .37) % 1                      # a lick torn off the tip
        if h > 7 and f < .55:
            a, b = round(x + math.sin(t * .75 + s * 2.1 - 3.4) * 2 - f * 3), round(y - h - 1 - f * 9)
            for q, v in (((a, b), .3), ((a, b - 1), .1)) if f < .3 else (((a, b), .1),): H.setdefault(q, v)
    return ink({q: 'W' if v > .74 else 's' if v > .5 else 'o' if v > .27 else 'r' for q, v in H.items()})
def glow(v): return 'W' if v > .92 else 's' if v > .68 else 'o' if v > .42 else 'r' if v > .2 else 'w' if v > .02 else 'k'
class Strike:
    LIFE = 45; COOL = 46
    def __init__(s, c, x, y, way, style, level=3):
        s.c, s.x, s.y, s.way, s.style, s.t, s.had, s.flare, s.big, s.rng = c, x, y, way, style, 0, set(), 0, 1.25 if level > 3 else 1.0, random.Random(3); s.life = s.LIFE; dx, dy = way; back_ = math.degrees(math.atan2(-dy, -dx))
        n = round(9 * s.big); c.burst('dirt', x, y, 1, n, 2.4, back_, 95, lift=2.1, shape='chip', rest=34, glow=False); c.burst('turf', x, y, 1, n - 2, 2.1, back_, 120, lift=1.8, shape='leaf', rest=26, glow=False)
        c.burst('spark', x, y, 1, round(12 * s.big), 3.3, back_, 70, lift=1.1, life=13); c.burst('ember', x, y, 2, round(9 * s.big), 1.5, None, 360, lift=2.4, g=.13, life=26); c.jolt = max(c.jolt, 2); c.dust(x, y, 6, -1 if dx > 0 else 1)
        getattr(s, 'make_' + style)(); c.each.append(s.draw)
    def meets(s, foe): return 3 < s.t < s.life and id(foe) not in s.had and abs(foe.x - s.x) < 11 and abs(foe.y - s.y) < 8
    def size(s, born=0):                                 # how high the fire stands now: past its size at once, then breathing, then sinking
        k = s.t - born
        if k < 0 or s.t >= s.life: return 0
        up = min(1, k / 3) * (1 + .75 * math.exp(-max(0, k - 3) / 3.2)); down = min(1, (s.life - s.t) / 13) ** .8; return (up * down * (1 + .1 * math.sin(k * .9 + born)) + s.flare * .5) * s.big
    def heat(s): return min(1, s.t / 3) if s.t < s.life - 8 else max(0, 1 - (s.t - s.life + 8) / s.COOL)
    # a: two furrows torn along his leap, the fire runs along them
    def make_a(s):
        dx, dy = s.way; s.cut, s.roots = {}, []; r = s.rng; L = round(17 * s.big)
        for side in (-1, 1):
            o = side * 3.2; wob = r.random() * 6
            for u in range(-L, 5 if side > 0 else 2):
                w = 1.5 * math.sin(math.pi * min(1, (u + L + 1.5) / (L + 5))) + .35; m = o + math.sin(u * .55 + wob) * .8
                for v in range(-4, 5):
                    e = abs(v - (m - o)); p = (round(dx * u + -dy * (o + v)), round(dy * u + dx * (o + v)))
                    if e <= w: s.cut[p] = ('in', u + r.random() * 2)
                    elif e <= w + 1 and r.random() < .75 and p not in s.cut: s.cut[p] = ('lip', u)
            for i, u in enumerate((0, -6, -11, -15) if side > 0 else (-3, -9, -14)): v = o * (1.5 if dx == 0 else 1); s.roots.append((dx * u - dy * v, dy * u + dx * v, ((12, 6, 8, 4) if side > 0 else (7, 9, 5))[i] * (.8 if dx == 0 else 1), (2.7, 1.8, 2.1, 1.4)[i], 2 + abs(u) * .35, i + side * 3))
    # b: his heel breaks the ground: cracks shoot out, fire stands in the middle and spits out of one crack after the other
    def make_b(s):
        r = s.rng; s.cut, s.roots, s.vents = {}, [(0, 1, 12, 3.6, 1, 0), (-4, 1, 7, 2.2, 2, 2), (4, 2, 8, 2.4, 2, 5)], []
        for i in range(7):
            a = math.radians(i * 51 + r.uniform(-13, 13)); L = r.uniform(12, 19) * s.big; x = y = 0
            for u in range(round(L)):
                a += r.uniform(-.33, .33); x += math.cos(a); y += math.sin(a) * .66; w = 2 if u < L * .3 else 1
                for j in range(w): s.cut[round(x), round(y) + j] = ('in', u)
                if u < L * .65 and r.random() < .5: s.cut.setdefault((round(x), round(y) - 1), ('lip', u))
                if u == round(L * .55):
                    b, X, Y = a + r.choice((-1, 1)) * 1.0, x, y
                    for q in range(round(L * .3)): X += math.cos(b); Y += math.sin(b) * .66; s.cut.setdefault((round(X), round(Y)), ('in', u + q))
            s.vents.append((x * .72, y * .72, i))
        for a in range(-4, 5):
            for b in range(-2, 4):
                if (a / 4.3) ** 2 + ((b - .5) / 2.6) ** 2 <= 1: s.cut[a, b] = ('in', 0)
        for k in range(6): a = math.radians(k * 60 + 20); s.c.bit(s.x, s.y, 2, math.cos(a) * 1.3, math.sin(a) * .8, r.uniform(2.2, 3.4), .24, 28, 'dirt', shape='shard', rest=30, streak=0, glow=False)
    # c: the grass itself catches: stalk by stalk outward, each flares, chars, bends and falls to ash
    def make_c(s):
        r = s.rng; s.cut, s.stalks, s.roots = {}, [], [(0, 0, 11, 3.2, 1, 0)]
        for i in range(round(26 * s.big)):
            a, d = i * 2.4, math.sqrt((i + .6) / (26 * s.big)); x, y = math.cos(a) * d * 15 * s.big ** .5, math.sin(a) * d * 8.5 * s.big ** .5; s.stalks.append((round(x + r.uniform(-1, 1)), round(y + r.uniform(-1, 1)), r.randrange(4, 8), 2 + d * 15 + r.uniform(-1.5, 3), i))
        for x in range(-17, 18):
            for y in range(-10, 11):
                d = math.hypot(x / 15, y / 8.5) / s.big ** .5 + (soft(x + 50, y + 50, 4) - .5) * .7
                if d < .9: s.cut[x, y] = ('ash', d * 17)
    def ground(s):
        h, k, q = s.heat(), s.t, {}
        for (x, y), (what, u) in s.cut.items():
            gone = (k - s.life - 16) / 34
            if gone > 0 and not kept(x + 40, y + 40, 1.05 - gone): continue
            if s.style == 'a':
                if k < 1 + abs(u) * .18: continue
                q[x, y] = 'u' if what == 'lip' else glow(h * (1 - abs(u) * .028) * (.72 + .4 * noise2(x, y, k // 3)))
            elif s.style == 'b':
                if k < u * .22: continue
                q[x, y] = 'u' if what == 'lip' else glow(h * (1.05 - u * .035) * (.75 + .35 * math.sin(k * .55 - u * .7)))
            else:
                if k < 2 + u: continue
                edge = k - 2 - u; v = noise2(x, y, 1); q[x, y] = ('s' if v > .5 else 'o') if edge < 2 else 'r' if edge < 5 and v > .3 else 'w' if v > .34 else 'k' if v > .16 else 'g'
                if h > 0 and v > .9 and (k + x) % 9 < 4 and k < s.life + 24: q[x, y] = 'o'
        return q
    def draw(s, sc, t):
        s.t += 1; k = s.t; s.flare *= .8
        if k > s.life + 52: return
        c = s.c; sc.flat(Cell(s.ground(), k < s.life + 20), s.x, s.y); T = [(x, y, h * s.size(b), w * min(1.25, .45 + .55 * s.size(b)), sd) for x, y, h, w, b, sd in s.roots]
        if s.style == 'b' and 5 < k < s.life - 6:
            for x, y, i in s.vents:
                f = (k - 5 - i * 3) % 21
                if 0 <= f < 8: T.append((x, y, 11 * math.sin((f + 1) / 9 * math.pi), 1.9, i))
                if f == 1: c.burst('spark', s.x + x, s.y + y, 2, 3, 1.4, math.degrees(math.atan2(y, x)), 50, lift=1.9, life=11)
        if s.style == 'c':
            for x, y, h, born, i in s.stalks:
                a = k - born
                if a < 0: q = {(0, -j): 'g' for j in range(h)}; q[1, 1 - h] = 'g'
                elif a < 13: T.append((x, y, (h + 4) * math.sin(min(1, (a + 1.5) / 14) * math.pi) * (s.life > k), 1.7, i)); q = {(0, -j): 'k' for j in range(h - 1)}
                elif a < 34 + i % 9: b = min(3, (a - 13) / 6); q = {(round(b * (j / h) ** 2 * (1 if i % 2 else -1)), -j): 'k' if j < h - 2 or a > 22 else 'r' for j in range(max(1, round(h - 1 - (a - 13) / 7)))}
                else: q = {}
                if q: sc.put(Cell(q, False), s.x + x, s.y + y, shadow=False, z=s.y + y)
        q = flames(T, k)
        if q: sc.put(Cell(q, True), s.x, s.y, shadow=False, z=s.y + 2)
        if k < s.life:
            if k % 3 == 0: x, y, *_ = random.choice(s.roots); c.rise_('ember', s.x + x, s.y + y, 9 * s.big, 1, 3, 1.1, 22)
            if k % 11 == 6: c.puff(s.x + random.uniform(-3, 3), s.y - 1, 15 * s.big, 2, 'uw', 18, vu=.7, vx=-.25)
        elif k < s.life + 26:
            if k == s.life: c.burst('ember', s.x, s.y, 2, 8, 1.1, None, 360, lift=1.7, g=.1, life=20)
            if k % 6 == 0: x, y, *_ = random.choice(s.roots); c.puff(s.x + x, s.y + y, 2, 2.2, 'uw', 20, vu=.6, vx=-.2)
        r = (30 + 3 * math.sin(k * .9)) * min(1.3, s.size()) if k < s.life else 12 * s.heat()
        if c.sc.night and r > 3: c.light(s.x, s.y - 2, r)
def catch(c, foe, src=None, way=None, life=90):          # it catches: the fire jumps over in a bow (or is dragged through it in his way), runs up the body, then burns on as the game's own burn: flame, sign, thin bar
    from page6 import FLAME, SIGN, lit
    t0 = c.t; h0 = getattr(foe, 'left', 1.0); foe.flash = 3; foe.shake = 1; c.stop = max(c.stop, 2)
    if way: c.burst('spark', foe.x, foe.y + 1, 7, 16, 3.8, math.degrees(math.atan2(way[1], way[0])), 80, lift=1.3, life=16); c.burst('ember', foe.x, foe.y + 1, 7, 14, 2.6, math.degrees(math.atan2(way[1], way[0])), 130, lift=1.9, g=.14, life=26); c.jolt = 3
    else: c.burst('ember', foe.x, foe.y + 1, 6, 14, 2.0, None, 360, lift=2.2, g=.14, life=24); c.burst('spark', foe.x, foe.y + 1, 5, 7, 2.6, None, 360, lift=1.4, life=12)
    def d(sc, t):
        k = t - t0
        if foe.hidden or k > life + 14: return
        z = foe.y + 4; out = max(0, min(1, (life - k) / 10)); up = min(1, k / 5); rush = 1 + 1.0 * math.exp(-max(0, k - 4) / 5)
        if k == 8: foe.shake = 0
        if src and k < 6:                                # the bow of fire from the ground to its back
            q = {}; X, Y = src.x - foe.x, src.y - foe.y; u1 = min(1, (k + 2) / 5); u0 = max(0, (k - 2) / 4)
            for j in range(41):
                u = u0 + (u1 - u0) * j / 40; x, y = lerp(X, 0, u), lerp(Y - 5, -9, u) - 11 * math.sin(u * math.pi); w = 2.4 * math.sin(math.pi * min(1, j / 40 + .12))
                for a in range(-3, 4):
                    for b in range(-3, 4):
                        v = math.hypot(a, b) / max(.6, w)
                        if v <= 1: p = (round(x + a), round(y + b)); q[p] = 'W' if v < .4 else q.get(p) if q.get(p) == 'W' else 's' if v < .75 else 'o'
            sc.put(Cell(ink(q), True), foe.x, foe.y, shadow=False, z=z + 2)
        if way and k < 9:                                # a sickle of fire the coat's hem drags through it
            q = {}; a0 = math.atan2(way[1], way[0]); R = 11 + k * 1.1
            for j in range(-60, 61):                     # its inner rim white hot, the outer torn into teeth that lag behind
                u = j / 60; a = a0 + u * 1.25 + .1 * k * (1 if j > 0 else -1); fat = 1 - abs(u) ** 1.7; tooth = (abs(math.sin(j * .17 + k * .5)) ** 1.5) * 5.5 * fat; w = 1.6 * fat * (1 - k / 11) + tooth * min(1, .4 + k * .2) * (1 - k / 13)
                if noise2(j // 3, k // 2, 2) < (k - 2) / 9 * .8: continue
                for e in range(math.ceil(w * 2) + 1):
                    v = e / 2 / max(.6, w); r = R - 3 + e / 2; p = (round(math.cos(a) * r + way[0] * k * 1.5), round(math.sin(a) * r * .85 + way[1] * k * 1.5) - 8)
                    if v <= 1: q[p] = 'W' if v < .2 and k < 5 else 's' if v < .45 else 'o' if v < .75 else 'r'
            sc.put(Cell(ink(q) if k < 6 else q, True), foe.x, foe.y, shadow=False, z=z + 3)
        T = [(x, -y * up, h * rush * out * (.8 + .2 * math.sin(k * .8 + sd)), w * out, sd) for x, y, h, w, sd in ((-6, 2, 6, 1.9, 1), (0, 5, 9, 2.6, 4), (6, 3, 7, 2.0, 7))]; q = flames(T, k)
        if q: sc.put(Cell(q, True), foe.x, foe.y, lift=foe.lift, shadow=False, z=z)
        if k % 3 == 0 and k < life: c.rise_('ember', foe.x, foe.y, 14, 1, 6, 1.0, 18)
        if k % 13 == 9: c.puff(foe.x + random.uniform(-4, 4), foe.y, 20, 2.2, 'uw', 20, vu=.7, vx=-.2)
        if k == life: [c.puff(foe.x + a, foe.y, 9, 2.6, 'uw', 20, vu=.6) for a in (-5, 1, 6)]
        if c.sc.night and out > .2: c.light(foe.x, foe.y - 4, 26 * out)
        if k >= life: foe.left = foe_hp(h0, life); return
        y0 = -25; hp = foe_hp(h0, k); bar = {(a - 7, y0): 'r' if a < 14 * hp else 'k' for a in range(14)}; sc.over(Cell({**{(a, b + e): 'k' for a, b in bar for e in (-1, 1)}, **bar}, True), foe.x, foe.y); sc.over(lit(SIGN), foe.x, foe.y + y0 - 3 - max(0, 3 - k))
    c.each.append(d)
def foe_hp(h0, k): return max(0, h0 - .0045 * k)
