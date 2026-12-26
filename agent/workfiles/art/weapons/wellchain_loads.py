# wellchain_loads.py: the Well Chain's set b, What Lies in the Well, with many loads: six big ones a level for the charge, four small ones for the light's third dip.
# the matter, the smears, the well and the man are wellchain.py's (S); here: the things (THINGS), how he heaves them (heave, fish), how each breaks (the b_ functions)
import wellchain as S
from wellchain import *
WOOD, CLAY, IRON_, RUST, DARK, CREAM = ('s', 'o', 'u'), ('o', 'u', 'w'), ('W', 'y', 'b'), ('o', 'u', 'w'), ('y', 'b', 'n'), ('W', 's', 'o')
class Pen:                                              # a thing put together of parts, each with its own dark edge over the one before
    def __init__(s): s.q = {}
    def lay(s, p, edge=True):
        if edge: s.q.update({k: 'k' for k in ink(p) if k not in p})
        s.q.update(p); return s
    def box(s, x, y, w, h, t, edge=True): return s.lay({(a, b): t[0] if a == x or b == y else t[2] if a == x + w - 1 or b == y + h - 1 else t[1] for a in range(x, x + w) for b in range(y, y + h)}, edge)
    def bar(s, x0, y0, x1, y1, w, t, edge=True):        # a pole: light on its upper left side
        p = {}; n = max(abs(x1 - x0), abs(y1 - y0), 1); flat = abs(x1 - x0) > abs(y1 - y0)
        for i in range(n * 2 + 1):
            for j in range(w): p[round(lerp(x0, x1, i / n / 2)) + (0 if flat else j), round(lerp(y0, y1, i / n / 2)) + (j if flat else 0)] = t[0] if j == 0 else t[2] if j == w - 1 and w > 1 else t[1]
        return s.lay(p, edge)
    def ball(s, cx, cy, rx, ry, t, edge=True): return s.lay({(x, y): t[0] if (x - cx) / rx + (y - cy) / ry < -.55 else t[2] if (x - cx) / rx + (y - cy) / ry > .6 else t[1] for x in range(math.floor(cx - rx), math.ceil(cx + rx) + 1) for y in range(math.floor(cy - ry), math.ceil(cy + ry) + 1) if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1}, edge)
    def art(s, x, y, t, edge=True): return s.lay({(a + x, b + y): c for b, r in enumerate(t.split()) for a, c in enumerate(r) if c != '.'}, edge)
    def dots(s, d): s.q.update({k: v for k, v in d.items() if k in s.q}); return s
    def done(s): xs = [x for x, _ in s.q]; m = (min(xs) + max(xs)) // 2; t = min(y for _, y in s.q); return {(x - m, y - t): c for (x, y), c in s.q.items()}
def cartwheel(R=13, a0=0):
    q = {}
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            r = math.hypot(x, y); a = (math.degrees(math.atan2(y, x)) - a0) % 360; g = r * abs(math.sin(math.radians((a + 22.5) % 45 - 22.5)))
            if r <= R + .3 and r > R - 3.4: q[x, y] = 'k' if r > R - 3 and abs((a + 30) % 60 - 30) * r < 55 else 's' if x + y < -5 and r > R - 1.4 else 'o' if x + y < 5 else 'u'
            elif r < 3.4: q[x, y] = 'k' if r < 1.2 else 's' if x + y < -1 else 'u'
            elif r < R - 3 and g < 1.1: q[x, y] = 's' if g < .6 and x + y < 3 else 'o' if x + y < 6 else 'u'
    return ink(q)
def up_from(q): t = min(y for _, y in q); return {(x, y - t): v for (x, y), v in q.items()}
def _jug():
    p = Pen(); p.bar(-10, 6, -5, 3, 2, CLAY).bar(-11, 7, -10, 13, 2, CLAY).bar(6, 3, 10, 6, 2, CLAY).bar(10, 7, 9, 13, 2, CLAY); p.ball(0, 17, 10.6, 10.5, CLAY); p.box(-4, 2, 9, 7, CLAY, False); p.box(-6, 0, 13, 3, CLAY); p.box(-5, 26, 11, 3, CLAY)
    p.dots({(x, 15 + (x % 4 in (1, 2))): 's' for x in range(-9, 10)}); p.dots({(x, y): 's' for x in range(-10, 10) for y in (12, 19)}); return p.done()
def _chair():
    p = Pen(); p.bar(-3, 17, -5, 30, 3, WOOD).bar(9, 15, 11, 26, 3, WOOD); p.box(-9, 0, 3, 19, WOOD).box(5, -2, 3, 18, WOOD); p.bar(-6, 2, 4, 0, 4, WOOD).bar(-6, 9, 4, 7, 3, WOOD); p.lay({(x, y): 's' if y - (16 - (x + 9) * .15) < 1 else 'o' if y < 19 - (x + 9) * .05 else 'u' for x in range(-11, 13) for y in range(12, 22) if 16 - (x + 9) * .12 <= y <= 20 - (x - 12) * .02 - (x > 7) * (x - 7) * .3 }); p.bar(-10, 21, -11, 33, 3, WOOD).bar(6, 20, 7, 32, 3, WOOD); return p.done()
def _door():                                            # a narrow plank door: a barred hole to look out of, two long hinges, a ring to pull
    p = Pen(); p.lay({(x, y): 'k' if (x + 8) % 4 == 3 else 's' if (x + 8) % 4 == 0 and noise2(x, y // 5, 3) > .3 else 'u' if noise2(x, y // 6, 2) > .85 or y > 32 else 'o' for x in range(-8, 8) for y in range(0, 35) if y >= max(0, abs(x + .5) - 4) ** 1.5 * .5})
    p.box(-4, 5, 8, 7, ('k', 'k', 'k'), False); [p.lay({(x, y): 'y' if y % 3 else 'W' for y in range(5, 12)}, False) for x in (-2, 1)]; p.lay({(x, y): 'u' for x in range(-5, 5) for y in (4, 12)}, False)
    for y in (15, 27): p.lay({(x, y + j): 'W' if j == 0 and x < -3 else 'y' if x < 0 else 'b' for x in range(-10, 5) for j in (0, 1) if j == 0 or x < 3}).lay({(x, y): 'k' for x in (-7, -2)}, False)
    p.lay({(x, y): 'W' if x + y < 24 else 'y' for x in range(1, 8) for y in range(18, 26) if 1.6 < math.hypot(x - 4, y - 21.5) < 3.2}, False); p.lay({(4, 18): 'k', (4, 19): 'k'}, False); return p.done()
def _ladder():
    p = Pen(); [p.bar(-5, y, 5, y, 2, WOOD) for y in range(3, 33, 6)]; p.box(-8, 0, 3, 35, WOOD).box(6, 0, 3, 35, WOOD); p.dots({(x, y): 'u' for x in (-7, 7) for y in (4, 10, 16, 22, 28)}); return p.done()
def up_tint(q, t): return {k: t.get(v, v) for k, v in q.items()}
def ring(cx, cy, R, w, t, n=6, a0=0):                   # a small spoked wheel
    q = {}
    for x in range(cx - R - 1, cx + R + 2):
        for y in range(cy - R - 1, cy + R + 2):
            r = math.hypot(x - cx, y - cy); s = 360 / n; d = (math.degrees(math.atan2(y - cy, x - cx)) - a0) % s; e = x - cx + y - cy
            if r <= R + .3 and (r > R - w or r < 1.6 or r * math.sin(math.radians(min(d, s - d))) < .7): q[x, y] = t[0] if e < -2 else t[1] if e < 4 else t[2]
    return q
def _plough():                                          # two handles behind, the share, the beam, a small wheel in front
    p = Pen(); p.bar(-19, 3, -5, 14, 3, WOOD).bar(-22, 0, -17, 2, 3, WOOD); p.bar(-13, -2, 0, 14, 3, WOOD).bar(-17, -4, -11, -2, 3, WOOD); p.bar(-4, 13, 22, 6, 3, WOOD); p.lay(ring(18, 17, 7, 1.7, IRON_, 4, 45)); p.lay({(18, 17): 'k'}, False); p.bar(18, 8, 18, 11, 2, DARK)
    p.lay({(x, y): 'W' if y > 22 or x - (y - 12) * .95 > 0 else 'y' if x > (y - 12) * .5 - 2 else 'b' for x in range(-9, 13) for y in range(12, 26) if (y - 12) * .35 - 7 <= x <= 1.5 + (y - 12) * .75}); return p.done()
def _stump():                                           # a thick short trunk hung by its cut top, four stout roots, black earth still packed between them
    p = Pen(); q = {(x, y): 'k' if noise2(x // 2, y // 2, 4) > .8 else 'w' for x in range(-13, 14) for y in range(15, 28) if (x / 13.5) ** 2 + ((y - 16) / (9.5 + 2 * noise2(x // 3, 2))) ** 2 < 1}; p.lay(q)
    for x0, x1, y1, w in ((-6, -16, 25, 9), (6, 16, 24, 9), (-2, -6, 29, 8), (4, 7, 28, 8)):
        r = {}
        for i in range(31):
            k = i / 30; a = lerp(x0, x1, k ** .8); b = lerp(13, y1, k ** 1.3); v = w * .5 * (1 - k * .55)
            for x in range(math.floor(a - v), math.ceil(a + v) + 1):
                for y in range(math.floor(b - v), math.ceil(b + v) + 1):
                    if math.hypot(x - a, y - b) <= v: r[x, y] = 'o' if (x - a) + (y - b) < -v * .7 else 'w' if (x - a) + (y - b) > v * .6 else 'u'
        p.lay(r)
    p.lay({(x, y): 'k' if x in (-5, 1, 6) and y % 8 < 6 else 'o' if x < -4 else 'w' if x > 7 else 'u' for x in range(-13, 14) for y in range(3, 19) if abs(x) < 10 + max(0, y - 12) * .4 and y < 19 - abs(x) * .2}, False); p.lay({(x, y): 'k' for x in (-11, 11) for y in range(4, 14)}, False)
    p.lay({(x, y): 'u' if .5 < math.hypot(x / 10.5, (y - 3) / 4.4) < .64 or math.hypot(x / 10.5, (y - 3) / 4.4) < .2 else 'o' if x > 5 else 's' for x in range(-11, 12) for y in range(-2, 9) if math.hypot(x / 10.5, (y - 3) / 4.4) <= 1}); p.lay({(3 + i, 3 + i // 2): 'k' for i in range(6)}, False); return p.done()
def _anvil():
    p = Pen(); p.lay({(x, y): 'W' if y < 2 else 'y' if y < 5 and x < 6 else 'b' if y < 8 else 'n' for x in range(-20, 14) for y in range(0, 9) if x >= -9 or y < 7 - (-9 - x) * .5 and y >= (-9 - x) * .08}); p.lay({(x, y): 'y' if x < -3 else 'b' if x < 4 else 'n' for x in range(-9, 13) for y in range(9, 21) if abs(x - 1.5) < 4.5 + abs(y - 13.5) ** 1.5 * .28}, False); p.box(-9, 19, 22, 5, DARK, False)
    q = p.q; p.q = {}; p.lay({k: v for k, v in q.items() if v != 'k'}); p.lay({(-6 + i, 3): 'k' for i in (13, 14)}, False); return p.done()
def _churn():
    p = Pen(); p.bar(-11, 9, -11, 16, 2, IRON_).bar(10, 9, 10, 16, 2, IRON_); p.lay({(x, y): 'W' if x in (-6, -5) else 'y' if x < 3 else 'b' if x < 7 else 'n' for x in range(-10, 11) for y in range(4, 32) if abs(x) < (5.5 if y < 8 else 5.5 + (y - 7) * .9 if y < 12 else 9.7)}); p.box(-9, 13, 19, 2, ('s', 'o', 'u'), False).box(-9, 27, 19, 3, ('o', 'o', 'u'), False); p.box(-7, 0, 15, 5, IRON_); p.box(-3, -3, 7, 3, DARK); p.dots({(x, 15): 'n' for x in range(-9, 10)}); return p.done()
def _gate():                                            # a garden gate: five pointed pales on two rails, a slanted brace between them, two hinges
    p = Pen(); [p.box(-19, y, 38, 3, WOOD) for y in (8, 21)]; p.bar(-15, 20, 13, 10, 2, WOOD); [p.lay(PALE_(x, int(i in (0, 4)))) for i, x in enumerate((-19, -11, -2, 7, 15))]; [p.box(-22, y, 9, 2, IRON_) for y in (9, 22)]; return p.done()
def PALE_(x, tall=0): return {(x + a, y): 's' if a == 0 else 'o' if a < 3 else 'u' for a in range(4) for y in range(-2 * tall, 29) if y + 2 * tall >= (1, 0, 1, 2)[a]}
def _car():                                             # an old saloon, its nose to the right: rust, one window left
    p = Pen(); B = ('y', 'b', 'n'); p.lay({(x, y): B[0] if y <= 1 else B[1] for x in range(-13, 11) for y in range(0, 9) if x >= -9 - y * .5 and x <= 4 + y * .75}); p.lay({(x, y): 'y' if x + y < 0 else 'W' if x - y > -2 and x < 2 else 'n' for x in range(-9, 0) for y in range(3, 8) if x > -7 - (y - 3) * .5 and x < -1}, False); p.lay({(x, y): 'k' if (x + y) % 5 else 'y' for x in range(1, 10) for y in range(3, 8) if x < 4 + (y - 2) * .75}, False)
    p.lay({(x, y): 'y' if y == 8 else 'n' if y > 14 else 'o' if noise2(x // 3, y // 2, 8) > .74 else 'u' if noise2(x // 3, y // 2, 8) > .62 else 'b' for x in range(-20, 22) for y in range(8, 17) if not (x < -18 and y < 10) and not (x > 19 and y < 11)}); p.box(-21, 13, 5, 2, IRON_).box(17, 13, 6, 2, IRON_); p.box(18, 9, 3, 3, ('W', 's', 's')); p.lay({(0, y): 'k' for y in range(9, 15)}, False); p.lay({(-3, 10): 'W', (-4, 10): 'W'}, False)
    [p.ball(x, 16, 4.6, 4.6, ('n', 'k', 'k')).ball(x, 16, 1.8, 1.8, IRON_, False) for x in (-12, 12)]; return p.done()
def _drum(a=0, R=9):                                    # the drum of the washing machine as it is seen through its round door, turned by a
    q = {}
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            r = math.hypot(x, y); d = (math.degrees(math.atan2(y, x)) - a) % 120
            if r <= R + .3: q[x, y] = ('W' if x + y < -3 else 'y' if x + y < 6 else 'b') if r > R - 2.2 else 'k' if r > R - 3.2 else 'y' if d < 26 and r > 2 else 'n' if (x + 20) % 3 or (y + 20) % 3 else 'k'
    return q
def _washer():
    p = Pen(); p.box(-13, 0, 27, 29, IRON_); p.lay({(x, y): 'W' for x in range(-12, 13) for y in range(1, 27) if x < -6 or y < 2}, False); p.lay({(x, 7): 'b' for x in range(-13, 14)}, False); p.box(-10, 2, 8, 3, DARK, False); p.ball(8, 4, 2, 2, ('s', 'o', 'u')); p.lay({(x, y + 18): v for (x, y), v in _drum(20, 8).items()}); p.lay({(x, 28): 'o' if noise2(x, 1) > .5 else 'b' for x in range(-12, 13)}, False); p.lay({(-12 + i // 3, 24 + i % 3): 'o' for i in range(9)}, False); return p.done()
def _fridge(door=True):
    p = Pen(); F = ('W', 's', 'o'); p.lay({(x, y): 'W' if x < -8 or y == 0 else 'o' if x > 8 or y > 30 else 's' for x in range(-10, 11) for y in range(0, 33) if not (abs(x) == 10 and y in (0, 32))})
    if door: p.lay({(x, 10): 'k' for x in range(-10, 11)}, False); p.box(-7, 4, 2, 5, DARK).box(-7, 13, 2, 9, DARK); p.lay({(x, y): 'u' for x in range(3, 10) for y in range(25, 32) if noise2(x // 2, y // 2, 9) > 1 - (x + y - 27) * .06}, False)
    else: p.lay({(x, y): 'b' if y in (11, 18, 25) else 'y' if x == -7 else 'n' for x in range(-7, 9) for y in range(3, 31)}); p.lay({(x, y): 'y' for x in range(-6, 9) for y in range(4, 11) if noise2(x, y // 3, 4) > .55 - (11 - y) * .02}, False)
    p.box(-8, 33, 3, 2, DARK).box(6, 33, 3, 2, DARK); return p.done()
def _lights(on=0):                                      # the street's three lamps on a bent pole; on: which one is lit
    p = Pen(); p.box(-1, 26, 3, 11, DARK); p.box(-7, 1, 15, 27, ('b', 'n', 'n')); p.bar(-10, 1, 10, 1, 2, DARK)
    for i, t in enumerate((('e', 'r', 'r'), ('W', 's', 'o'), ('W', 'l', 'g'))): p.ball(0, 6 + 8 * i, 3.4, 3.4, t if on in (0, i + 1) else (t[2], 'w' if i < 2 else 'n', 'k')); p.bar(-4, 2 + 8 * i, 4, 2 + 8 * i, 1, ('y', 'y', 'y'), False)
    return p.done()
def _engine():                                          # out of a car: a red lid on the block, four rusty pipes that bend into one, a fan and its belt in front, a pan below
    p = Pen(); p.box(-16, 9, 27, 13, ('y', 'b', 'n')); p.lay({(x, y): 'b' if x < -4 else 'n' for x in range(-14, 10) for y in range(22, 28) if x > -14 + (y - 22) * .8 and x < 9 - (y - 22) * .8}); p.box(-15, 3, 25, 6, ('e', 'r', 'w')); p.dots({(x, 6): 'w' for x in range(-13, 8) if x % 4}); p.box(-8, -2, 12, 4, IRON_).box(-5, 0, 6, 3, DARK, False)
    for i in range(4): p.bar(-13 + 6 * i, 11, -13 + 6 * i, 15, 3, RUST)
    p.bar(-13, 16, 9, 19, 4, RUST); p.lay({(x, y): 'W' if (x + y) % 7 == 0 else 'k' for x in range(8, 23) for y in range(1, 28) if abs(math.hypot(x - 15, (y - 13) * .62) - 6.6) < 1}, False)
    p.lay({(x, y): 'k' if r < 1.3 else 'W' if (a + r * 6) % 90 < 26 else 'y' if (a + r * 6) % 90 < 48 else 'n' for x in range(6, 25) for y in range(0, 20) for r, a in ((math.hypot(x - 15, y - 9), math.degrees(math.atan2(y - 9, x - 15)) + 360),) if r <= 8.4}); p.ball(15, 23, 4, 4, IRON_); p.lay({(15, 23): 'k'}, False); return p.done()
def _boot(): return Pen().art(0, 0, 'ooooouu ouuuuuw kkkkkkk .ouuuw. .ouuuw. .ouuuw. .osuuw. .ouuuw. .osuuww.. .ouuuuuuuw. .ouuuuuuuuw. .ouuuuuuuuww .kkkkkkkkkkk .www..wwwww.').done()
def _mug(): return Pen().art(9, 3, 'ouu. ..ou ...u ...u ..ou .uw.').box(0, 0, 11, 13, CLAY).lay({(x, 1): 'k' for x in range(1, 10)}, False).dots({(x, 6): 's' for x in range(1, 10)}).dots({(x, 8): 's' for x in range(1, 10, 2)}).done()
def _broom(): return Pen().bar(0, 0, 0, 15, 2, WOOD).lay({(x, y): 's' if (x + y // 5) % 3 == 0 else 'o' if (x + y // 4) % 3 == 1 else 'u' for x in range(-6, 8) for y in range(16, 28) if abs(x - .5) < 2.5 + (y - 16) * .42 and (y < 25 or noise2(x, 3) > (y - 25) * .3)}).lay({(x, y): 'r' for x in range(-3, 5) for y in (18, 19) if abs(x - .5) < 3.6}, False).done()
def _basket(): 
    p = Pen(); p.lay({(x, y): 's' if x < 0 else 'o' for x in range(-9, 10) for y in range(0, 10) if abs(math.hypot(x / 8, (y - 9) / 8.5) - 1) < .13}); [p.ball(x, y, 3, 3, ('e', 'r', 'w')) for x, y in ((-4, 9), (4, 9), (0, 8))]; p.lay({(x, y): 'k' if (y + (x // 3) % 2) % 3 == 2 else 's' if x < -4 + y * .2 else 'u' if x > 5 else 'o' for x in range(-10, 11) for y in range(11, 20) if abs(x) < 10.5 - (y - 11) * .35}); p.box(-11, 10, 23, 2, WOOD); return p.done()
def _shoe(): return Pen().lay({(x, y): 'k' if abs(math.hypot(x / 7, y / 8.4) - .82) < .055 and int(math.degrees(math.atan2(y, x)) + 720) % 36 < 16 else 'W' if x < -3 else 'y' if x < 4 else 'b' for x in range(-9, 10) for y in range(-9, 9) if .62 < math.hypot(x / 8.4, y / 9) <= 1 and (y < 5 or abs(x) > 2)}).done()
def _spade(): return Pen().bar(0, 3, 0, 14, 2, WOOD).box(-3, 0, 8, 3, WOOD).lay({(x, y): 'W' if x < -2 else 'y' if x < 2 else 'b' for x in range(-5, 7) for y in range(15, 27) if abs(x - .5) < 5.6 - max(0, y - 20) ** 1.6 * .22}).lay({(0, y): 'b' for y in range(16, 20)}, False).done()
def _lock(): return Pen().lay({(x, y): 'W' if x < -3 else 'b' if x > 3 else 'y' for x in range(-6, 7) for y in range(0, 9) if 3.2 < math.hypot(x, max(0, 6 - y)) < 6.2}).box(-8, 8, 17, 12, ('s', 'o', 'u')).lay({(x, y): 'k' for x, y in ((-1, 11), (0, 11), (1, 11), (-1, 12), (0, 12), (1, 12), (0, 13), (0, 14), (0, 15), (0, 16))}, False).done()
def _turnip(): return Pen().bar(0, 9, -7, 0, 3, ('l', 'g', 'g')).bar(0, 9, 7, 1, 3, ('l', 'g', 'g')).bar(0, 9, 0, -2, 3, ('l', 'g', 'g')).lay({(x, y): ('i' if x < -2 else 'p') if y < 14 + noise2(x, 2) * 2 else 'W' if x < 3 else 'y' for x in range(-8, 9) for y in range(8, 24) if math.hypot(x / 7.6, (y - 14) / 6.2) <= 1 or y > 17 and abs(x) < (24 - y) * .5}).bar(0, 23, 2, 27, 1, ('y', 'y', 'y')).done()
def _tv(): return Pen().bar(0, 5, -6, -3, 1, IRON_).bar(1, 5, 7, -3, 1, IRON_).box(-9, 5, 20, 14, ('o', 'u', 'w')).lay({(x, y): 'W' if x + y in (3, 4) else 'y' if x + y < 9 else 'b' for x in range(-6, 5) for y in range(8, 16) if not (x in (-6, 4) and y in (8, 15))}).box(7, 8, 2, 2, CREAM, False).box(7, 12, 2, 2, CREAM, False).box(-7, 19, 3, 2, RUST).box(6, 19, 3, 2, RUST).done()
def _sign():                                            # no way in: a round red plate, its white bar, one dent in the rim, a stub of its post
    p = Pen(); p.box(-1, 17, 3, 13, IRON_); p.lay({(x, y): 'W' if abs(y - 9) < 2.3 and abs(x) < 6.6 else 'e' if x + y < 1 else 'w' if x + y > 19 else 'r' for x in range(-10, 11) for y in range(-1, 20) if math.hypot(x, y - 9) <= 9.6 and not math.hypot(x - 9.5, y - 3) < 3}); p.lay({(x, y): 'y' for x, y in ((5, 8), (5, 9), (4, 10), (-5, 10), (5, 10))}, False); p.lay({(x, y): 'u' for x, y in ((3, 14), (4, 14), (3, 15), (-6, 4), (-7, 5))}, False); return p.done()
def _tyre(R=9):                                         # rubber: one sees through it, the grooves of its tread run round its far side
    q = {}
    for x in range(-R - 1, R + 6):
        for y in range(-R - 1, R + 2):
            r, r2 = math.hypot(x, y), math.hypot(x - 4, y); a = math.degrees(math.atan2(y, x - 4)) + 360
            if R * .46 < r <= R + .3: q[x, y] = 'y' if abs(r - R * .76) < .6 and x + y < -R * .3 else 'b' if abs(r - R * .76) < .6 or r > R - 1 and x + y < -R * .7 else 'n'
            elif r > R and r2 <= R + .3: q[x, y] = 'b' if a % 24 < 9 else 'k'
            elif r <= R * .46 and r2 > R * .5: q[x, y] = 'k'
    return Pen().lay(q).done()
def _phone(): return Pen().lay({(x, y): 'y' if x < -3 and y < 9 else 'n' if y > 14 or x > 7 else 'b' for x in range(-10, 11) for y in range(6, 18) if abs(x) < 5 + (y - 5) * .5}).ball(0, 12, 3.8, 3.4, ('W', 'W', 'y')).lay({(0, 12): 'k', (0, 9): 'n', (3, 12): 'n', (-3, 12): 'n', (0, 15): 'n'}, False).lay({(x, y): 'W' if y < 2 and x < 4 else 'y' if y < 5 else 'b' for x in range(-11, 12) for y in range(0, 8) if (abs(x) <= 11 and y < 4 and not (y == 0 and abs(x) == 11)) or abs(x) > 6 and y < 7}).done()
def _barrel():                                          # a cask on its foot: bellied staves, three hoops, water stands in its open top
    p = Pen(); wd = lambda y: 9.6 - ((y - 15) / 13) ** 2 * 2.6; q = {}
    for y in range(2, 29):
        for x in range(-10, 11):
            if y == 28: q.update({(x, 28): 'u' if x > 2 else 'o'} if abs(x) < 7 else {}); continue
            if abs(x) <= wd(y): i = math.floor((x / wd(y) + 1) * 3.5); g = (x / wd(y) + 1) * 3.5 - i; q[x, y] = 'k' if g < .16 and i else 's' if i < 2 else 'o' if i < 5 else 'u' if i < 6 else 'w'
    p.lay(q)
    for y in (6, 14, 22): p.lay({(x, y + j + (abs(x) < 6)): 'W' if x < -5 else 'y' if x < 3 else 'b' if x < 7 else 'n' for x in range(-10, 11) for j in (0, 1) if abs(x) <= wd(y)}, False).lay({(x, y + 2 + (abs(x) < 6)): 'k' for x in range(-10, 11) if abs(x) <= wd(y + 2)}, False)
    p.lay({(x, y): 's' if math.hypot(x / 7.4, (y - 2) / 3) > .74 else 'W' if y < 1 and x < 1 else 'y' if y < 3 else 'b' for x in range(-8, 9) for y in range(-1, 6) if math.hypot(x / 7.4, (y - 2) / 3) <= 1}); return p.done()
def _spool(a=0, crank=True):                            # the windlass drum stood on its two wheels: a plank wheel in front with its crank, one behind, the wet chain wound between
    q = {}; R = 11
    for x in range(-R - 1, R + 12):
        for y in range(-R - 3, R + 2):
            f, m, b = math.hypot(x, y), math.hypot(max(0, min(1, x / 9)) * -9 + x, y + 1.5 * max(0, min(1, x / 9))), math.hypot(x - 9, y + 2)
            if f <= R + .3: g = ((x * math.cos(math.radians(a)) + y * math.sin(math.radians(a))) + 40) % 5; q[x, y] = 'u' if f > R - 1.2 and x + y > 4 else 's' if f > R - 1.2 else 'k' if g < 1 else 's' if g < 2 and x + y < 2 else 'o' if x + y < 7 else 'u'
            elif m <= R - 3: q[x, y] = ('W', 'y', 'b', 'k')[(x + y // 3) % 4] if y < 3 else ('b', 'n', 'n', 'k')[(x + y // 3) % 4]
            elif b <= R + .3: q[x, y] = 'o' if b > R - 1.4 and y < 0 else 'w' if b < R - 1.4 else 'u'
    p = Pen().lay(q); p.lay({(x, y): 'k' for x, y in q if R < math.hypot(x, y) <= R + 1.2}, False); c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a))
    if crank: p.bar(0, 0, round(7 * c), round(7 * s_), 2, IRON_); p.ball(0, 0, 2.2, 2.2, IRON_); p.ball(7 * c, 7 * s_, 1.6, 1.6, ('W', 'y', 'b'))
    return p.q
@functools.lru_cache(300)
def cover(R, tilt, spin, thick=4):                      # the iron cover of a drain: plain rim, a waffle of raised squares, a lifting hole at its rim; tilt 0 flat .. 90 on its edge
    a, b = math.radians(tilt), math.radians(spin); px = {}; H = max(2.2, R * (.55 * math.cos(a) + .95 * math.sin(a)))
    for x in range(-R, R + 1):
        for y in range(-round(H) - 1, round(H) + thick + 2):
            for lo in (0, 1):
                v = (y - lo * thick) / H; r = math.hypot(x / R, v)
                if r > 1: continue
                if lo: px.setdefault((x, y), 'n' if x < R * .3 else 'k'); break
                X, Y = (x / R * math.cos(b) + v * math.sin(b)) * R, (-x / R * math.sin(b) + v * math.cos(b)) * R; gx, gy = (X + 60) % 6, (Y + 60) % 6
                px[x, y] = 'k' if math.hypot(X, Y + R * .66) < 2.9 else ('W' if x + y < -R * .7 else 'y' if x + y < R * .5 else 'b') if r > .86 else 'k' if r > .79 else ('y' if gx < 1.6 and gy < 4.2 or gy < 1.6 and gx < 4.2 else 'u' if noise2(int(X + 60) // 6, int(Y + 60) // 6, 3) > .72 else 'b') if gx < 4.2 and gy < 4.2 else 'n'; break
    return px
# a thing on the hook. w: how heavy, 1 2 3; way: how it comes down (whip: light, over and into their side; drop: heavy, hangs over them and falls; turn: long, over its own end; lean: the ladder, over its foot);
# top: it lands on them, else beside them; many: its own end hits them several times, so the first touch does not end them
class Thing:
    def __init__(s, name, say, px, w, brk, way='drop', top=True, D=None, many=False): s.name, s.say, s.px, s.w, s.brk, s.way, s.top, s.D, s.many = name, say, px, w, brk, way, top, D, many; s.on = brk in (b_wheel, b_spool, b_plough, s_sign, s_boot, s_tyre); s.H = max(y for _, y in px) + 1; s.W = max(x for x, _ in px)
CUE = []
def cue(c, word, d=0): CUE.append((len(c.sc.frames) + d, word))         # for the sound maker: on this frame
class Load:                                             # what headpx draws under the hook; clip: the screen line of the well's rim, below it nothing is seen
    def __init__(s, r, T): s.r, s.T, s.clip = r, T, None
_old = S.headpx
def headpx(L, ang, load=0, jaw=1.0, t=0, thing=None):
    if not isinstance(thing, Load): return _old(L, ang, load, jaw, t, thing)
    T = thing.T; D = T.D or (9, 8, 15)[L - 1]; e = ink({**turn({(x, y + D): v for (x, y), v in T.px.items()}, ang, snap=4), **turn(HEADS[L - 1], ang, jaw if L == 2 else 1)})
    if thing.clip is not None: Y, Z = thing.r.at[1:]; e = {(x, y): v for (x, y), v in e.items() if y + Y - Z <= thing.clip}
    return e
S.headpx = headpx
def run(c, n, f):                                       # f(sc, q) for q 0 .. n-1 from now
    t0 = c.t; c.each.append(lambda sc, t: f(sc, t - t0) if 0 <= t - t0 < n else None)
def lay(sc, px, x, y, lift=0, z=.1): px and sc.put(Cell(px), x, y, lift=lift, shadow=False, z=z)
def base(px): m = max(y for _, y in px); return {(x, y - m): v for (x, y), v in px.items()}              # standing on 0
def under(c, f): c.low.append(f)                        # drawn below all others; a list of its own: what is put in front of c.each while it runs is run twice
def field(**k): c = Field2(**k); c.low = []; c.each.insert(0, lambda sc, t: [f(sc, t) for f in c.low]); return c
def sink(px, k): d = round(k * 22); return {(x, y + d): v for (x, y), v in px.items() if y + d <= 1 and noise2(x, y, 6) > k - .5} if k > 0 else px       # black earth takes it, from its foot up
def printed(c, px, X, Y, life=44, tones=('k', 'w')):    # the ground keeps the shape of what lay on it
    P = {(x, round(y * .62)): tones[1] if noise2(int(x) // 2, int(y) // 2, 4) > .45 else tones[0] for (x, y), v in px.items()}; t0 = c.t; under(c, lambda sc, t: sc.flat(Cell({p: v for p, v in P.items() if noise2(*p, 5) > ((t - t0) / life - .55) / .45}), round(X), round(Y)) if t0 <= t < t0 + life else None)
class Fell:                                             # a small foe after its last blow: it is thrown aside, comes down on its back, lies there, and the ground takes it
    def __init__(s, r, g, vx, vu=2.6, vy=None, lie=10):
        g.stunned = 30; g.sq = 1; g.lean = 0; g.turn = 0; s.px = mid(g.cell().px); g.hidden = True; g.grip = None; s.r, s.c, s.x, s.y, s.up, s.vx, s.vu, s.vy, s.lie = r, r.c, g.x, g.y, 6 + g.lift, vx, vu, (.35 if g.y >= r.h.y else -.3) if vy is None else vy, lie; s.a = 0; s.end = 180 * (1 if vx >= 0 else -1); s.t = 0; s.j = 0; r.c.each.append(s)
    def __call__(s, sc, t):
        s.t += 1
        if s.up > 0 or s.vu > 0:
            s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= .4; s.a += (s.end - s.a) * .16; e = ink(turn(s.px, s.a, snap=6)); e = {q: 'W' if v != 'k' else v for q, v in e.items()} if s.t < 3 else e
            if s.up <= 0: s.up = 0; s.vu = 0; s.c.burst('uuw', s.x, s.y, 1, 5, 1.2, lift=1.3, shape='chip', rest=10, glow=False); cue(s.c, 'foe-falls', -1)
            sc.flat(Cell({(a, b): 'g' for a in range(-7, 8) for b in (0, 1) if abs(a) + b * 2 < 8}), s.x, s.y); lay(sc, e, s.x, s.y, s.up + 4, .3 if s.vy > 0 else -4); return
        s.j += 1; k = (s.j - s.lie) / 8
        if k < 1: lay(sc, sink(base(ink(turn(s.px, s.end, snap=6))), k), s.x, s.y, 2 if s.j == 2 else 0, .2 if s.vy > 0 else -1)
def felled(r, o, f):                                    # a big one: it reels back, stands a moment too long, goes over like a wall and lies
    c = r.c; o.way = None; o.stunned = 60; x0 = o.x
    def go():
        for k in range(8): o.x = x0 + f * 14 * EASE['out']((k + 1) / 8); o.vx = 0; o.lean = -.3 * f * math.sin((k + 1) / 8 * 4.4); yield
        o.lean = 0; P = dict(o.cell().px); o.hidden = True; cue(c, 'big-foe-goes-over'); tip(r, P, o.x, o.y, f, (), 1, 8, 9, 0, 90, crush=.85, mark=False, then=lambda: cue(c, 'big-foe-lies'))
    c.go(go())
def pin(g, top, f, flash=True):                         # held under the thing or against it while that is still whole
    flash and g.hit(0, 0, 0, 40, 0, size=.8); g.way = None; g.grip = True; g.lift = 0; g.stunned = 40; g.z = 1.2
    if top: g.sq = .85 if g.big else .6
    else: g.lean = .18 * f if g.big else .45 * f
def let_go(g): g.z = 0; g.grip = None; g.sq = 1; g.lean = 0
def smite(r, foes, X, Y, rx, vx=1.6, up=2.6, size=1.3, cut=80, ry=17, once=None, kill=True, aside=False):      # who it touches now; aside: out of the way of a thing that goes on
    f = r.h.f; some = False
    for g in foes:
        if not g.hidden and not g.grip and abs(g.x - X) < rx + g.w * .4 and abs(g.y - Y) < ry and (once is None or g not in once):
            once is not None and once.add(g); v = vx * (f if abs(g.x - X) < 5 else 1 if g.x > X else -1); v = abs(v) * (1 if g.x > r.h.x else -1) if abs(g.x + v * 16 - r.h.x) < 16 else v; some = True; g.hit(v, 0, 0 if g.big else up, 28, 12, cut=None, size=size); r.c.jolt = max(r.c.jolt, 2)
            if kill and not g.big: Fell(r, g, v * (.35 if aside else 1.25), max(1.8, up), (1.1 if g.y > Y else -1.0) if aside else None)
    some and cue(r.c, 'hits')
def drops(c, x, y, z, n, tone='Wyyb', v=1.2): c.burst(tone, x, y, max(1, z), n, v, lift=.6, shape='flake', rest=8)
class Trail:                                            # a short torn trail: scraps of the thing itself, darker, along the way it has just come; never a band
    DIM = dict(W='y', y='b', b='n', n='n', s='o', o='u', u='w', w='w', e='r', r='w', p='w', i='p', l='g', g='w')
    def __init__(s, r, T): s.r, s.q = r, []; H = T.H / 2; D = T.D or (9, 8, 15)[r.L - 1]; s.px = {(x, y + D): s.DIM.get(v, v) for (x, y), v in T.px.items() if v != 'k' and soft(x * .6 + 40, y * .6 + 40, 5) > .52 + .3 * (y < T.H * .45)}; r.c.each.append(s)
    def add(s): r = s.r; s.q.append((r.at[0], r.at[1], r.at[2], r.ang, r.c.t))
    def __call__(s, sc, t):
        out = {}; h = s.r.h
        for A, B in zip(s.q, s.q[1:]):
            if t - B[4] > 1: continue
            n = max(2, round((math.dist(A[:3], B[:3]) + abs(A[3] - B[3]) * .5) / 5))
            for j in range(n):
                u = j / n; age = (t - lerp(A[4], B[4], u)) / 3
                for (x, y), v in turn(s.px, lerp(A[3], B[3], u), snap=2).items():
                    if noise2(x // 4, y // 4, j // 3) > .38 + age * .6: X, Z = round(lerp(A[0], B[0], u)) + x, y + round(lerp(A[1] - A[2], B[1] - B[2], u)); abs(X - h.x) < 9 and h.y - 26 < Z < h.y + 2 or out.__setitem__((X, Z), v)
        y = round(s.q[-1][1]) if s.q else 0; out and sc.put(Cell({(a, b - y): v for (a, b), v in out.items()}, True), 0, y, shadow=False, z=-3)
class Chunk:                                            # a part with its own turn: flies, lands, bounces, lies at end degrees, is taken by the ground; foes: whom its landing hits
    def __init__(s, r, px, x, y, up=8, vx=0, vy=0, vu=3, g=.36, spin=9, rest=14, end=None, foes=(), wait=0, bounce=.32): s.r, s.c, s.px, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.g, s.spin, s.rest, s.end, s.foes, s.wait, s.bounce = r, r.c, mid(px), x, y, up, vx, vy, vu, g, spin, rest, end, foes, wait, bounce; s.a = 0; s.lie = 0; s.down = False; s.first = True; s.c.each.append(s)
    def __call__(s, sc, t):
        if s.wait > 0: s.wait -= 1; return
        if not s.down:
            s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= s.g; s.a += s.spin
            if s.up <= 0:
                s.up = 0
                if s.first: s.first = False; smite(s.r, s.foes, s.x, s.y, 9, 1, 1.6, 1, 20); s.c.burst('uuw', s.x, s.y, 1, 3, 1.1, lift=1.2, shape='chip', rest=10, glow=False)
                if abs(s.vu) > 1.6: s.vu *= -s.bounce; s.vx *= .5; s.vy *= .5; s.spin *= .5
                else: s.down = True; s.end = min((0, 90), key=lambda a: max(v for _, v in turn(s.px, a)) - min(v for _, v in turn(s.px, a))) if s.end is None else s.end; s.a = s.end
        else: s.lie += 1
        k = (s.lie - s.rest) / 8
        if k >= 1: return
        e = ink(turn(s.px, s.a))
        if s.down: lay(sc, sink(base(e), k), s.x, s.y, 0, 0)
        else: sc.flat(Cell({(a, b): 'g' for a in range(-5, 6) for b in (0, 1) if abs(a) + b * 2 < 6}), s.x, s.y); lay(sc, e, s.x, s.y, s.up + 3, .2)
def shards(px, n, seed=3):                              # a thing broken along its own lines
    R = random.Random(seed); P = [p for p, v in px.items()]; M = R.sample(P, n); G = [{} for _ in M]
    for p in P: G[min(range(n), key=lambda i: (p[0] - M[i][0]) ** 2 + (p[1] - M[i][1]) ** 2)][p] = px[p]
    return [(g, sum(x for x, _ in g) / len(g), sum(y for _, y in g) / len(g)) for g in G if len(g) > 5]
def smash(r, px, X, Y, n, power=1.5, up=2.8, seed=3, rest=12, foes=()):          # all of it flies apart, the right side to the right
    H = max(y for _, y in px)
    for i, (g, mx, my) in enumerate(shards(px, n, seed)): v = mx / 9 * power + (noise2(i, seed) - .5); v = v * (.45 if (r.h.x - X) * v > 0 else 1); Chunk(r, g, X + mx, Y + (-6, 5, -2, 8, 1, -8, 3)[i % 7], H - my, v, 0, up * (.5 + .7 * noise2(i, 7, seed)), spin=(1 if v > 0 else -1) * (6 + 12 * noise2(i, 3)), rest=rest + i % 5, foes=foes if i % 2 == 0 else ())
class Stake:                                            # flies to its place, stands stuck in the ground at a slant, trembles, sinks
    def __init__(s, r, px, x, y, to, ang, n=8, stay=16, foes=(), up=10, turns=1): s.r, s.px, s.a, s.to, s.ang, s.n, s.stay, s.foes, s.up, s.turns = r, base(mid(px)), (x, y), to, ang, n, stay, foes, up, turns; s.t0 = r.c.t; r.c.each.append(s)
    def __call__(s, sc, t):
        q = t - s.t0; c = s.r.c; k = min(1, (q + 1) / s.n); x, y = lerp(s.a[0], s.to[0], k), lerp(s.a[1], s.to[1], k); H = -min(b for _, b in s.px)
        if k < 1: lay(sc, ink(turn({(a, b + H // 2): v for (a, b), v in s.px.items()}, s.ang - 360 * s.turns * (1 - k))), x, y, lerp(s.up, H / 2, k) + 40 * k * (1 - k), .2); return
        j = q - s.n + 1
        if j == 0: c.burst('uuw', x, y, 1, 6, 1.4, lift=1.8, shape='chip', rest=12, glow=False); smite(s.r, s.foes, x, y, 8, 1.2, 1.8, 1.1, 60)
        if j > s.stay + 8: return
        w = ink({(a, b + 3): v for (a, b), v in turn(s.px, s.ang + 9 * math.cos(j * 2.4) * math.exp(-j / 5), snap=2).items() if b <= -2}); sc.flat(Cell({(a, b): 'w' if abs(a) < 4 else 'g' for a in range(-7, 8) for b in range(-1, 3) if (a / 7) ** 2 + (b / 2.4) ** 2 < 1}), x, y + 1); lay(sc, sink(w, (j - s.stay) / 8), x, y)
def tip(r, px, X, Y, f, foes, wait=3, fall=6, stay=16, a0=0, a1=90, hit=None, crush=1.0, then=None, mark=True):       # it stands on its foot, leans, goes over and lies: slow, then fast
    c = r.c; P = base(px); H = -min(b for _, b in P); e0 = {}
    def d(sc, q):
        k = 0 if q < wait else min(1, (q - wait + 1) / fall); a = lerp(a0, a1, k ** 2.6) + (4 * math.sin(q * 1.9) * math.exp(-q / 4) if k == 0 else 0); j = q - wait - fall
        if j in (1, 2, 3): a += (-7, -9, -4)[j - 1]
        px_ = turn(P, a * f, snap=2); m = max(y for _, y in px_); px_ = {(x, round((y - m) * (crush if j >= 0 else 1))): v for (x, y), v in px_.items()}
        if j == 0: W = H * .6; c.jolt = max(c.jolt, 4); dust(c, r.L, X + f * H * .5, Y, H * 1.2, 7, 14, me=r.h); cue(c, 'falls-over'); smite(r, foes, X + f * H * .5, Y, H * .5, 1.5, 2.6, 1.4, 80); mark and printed(c, px_, X, Y + 2, 40); then and then()
        lay(sc, sink(ink(px_), (j - stay) / 8), X, Y, 2 * (j in (2,)), .15)
    run(c, wait + fall + stay + 8, d)
TURF = [mid(rows(q)) for q in ('.lgglg... gglggglg. uugugguug .uuouuuww .uuuwuww. ..uwuww.. ...w.w...', 'glgg.. ggglgg uuguug uouuww .uuww. ..w.w.', 'lgg.. gglgg uuugu .uuww ..ww.')]
TURF = [mid(rows(q)) for q in ('.lgglg... gglggglg. uugugguug .uuouuuww .uuuwuww. ..uwuww.. ...w.w...', 'glgg.. ggglgg uuguug uouuww .uuww. ..w.w.', 'lgg.. gglgg uuugu .uuww ..ww.')]
def turves(r, X, Y, n, power=2.0, up=3.0, rest=8, foes=()):     # torn slabs of the ground, their grass still on
    for i in range(n): s = 1 if i % 2 else -1; v = s * power * (.4 + .7 * (i + 1) / n) * (.4 if (r.h.x - X) * s > 0 else 1); Chunk(r, land(r.c, TURF[i % 3]), X + 4 * s, Y + (-7, 5, 1, 8, -4)[i % 5], 5, v, .1 * (-1) ** (i // 2), up * (.7 + .5 * noise2(i, 5)), spin=5 * s, rest=rest + i % 4, end=0, foes=foes if i % 2 else ())
# how each breaks: b_(r, T, X, Y, foes), called when it has stood on them, or against them, whole, for three frames
def wide(r): return (44, 62, 92)[r.L - 1]
def dust(c, L, x, y, W, H, n, me=None): wave(c, L, x, y - 7, W, H, n, me=me)       # behind it, and low: the thing is the picture
def ground(r, X, Y, k=1.0, wet=1.0, tones=None, power=1.0):      # the ground's answer: a hole, dust behind, its own water behind
    c, L = r.c, r.L; W = wide(r); c.jolt = max(c.jolt, 2 + 2 * L); pit(c, L, X, Y + 1, W * (.8, .62, .45)[L - 1] * k, 42); power and dust(c, L, X, Y, W * (1.1, 1.0, .85)[L - 1] * power, 6 + L, 16, me=r.h)
    if wet: crown(c, X, Y - 5, W * .7 * wet, (17, 15, 16)[L - 1] * wet, 14, tones=tones or POND[L - 1], z=-2)
def b_barrel(r, T, X, Y, foes):                         # the hoops give: its water runs out, the staves lie down like a flower, a hoop rolls off by itself
    c, f = r.c, r.h.f; ground(r, X, Y, 1.0, 1.35, power=.7); stave = Pen().lay({(x, y): 's' if x == 0 else 'o' if x < 3 else 'u' for x in range(4) for y in range(22) if 0 < x < 3 or 2 < y < 19}).q; cue(c, 'staves-fall')
    for i, (s, vy, vx) in enumerate(((-1, 0, 1.1), (1, .15, 1.5), (-1, .55, .7), (1, .75, .8), (1, -.55, 1.0), (-1, -.5, .8))): Chunk(r, stave, X + 6 * s, Y + 2 * vy, 9, vx * s, vy, 1.5 + .2 * (i % 3), g=.42, spin=11 * s, rest=16 + i, end=90 * s, foes=foes, bounce=.2)
    lay_ = {(x, y): 'u' if math.hypot(x / 8, y / 3.6) > .8 else 's' if y < 0 else 'o' for x in range(-8, 9) for y in range(-4, 5) if math.hypot(x / 8, y / 3.6) <= 1}; run(c, 34, lambda sc, q: lay(sc, sink(ink(lay_), (q - 24) / 8), X, Y + 2, 0, -.5))
    def hoop(sc, q): k = EASE['out'](min(1, (q + 1) / 20)); h = 1 if q < 18 else max(.35, 1 - (q - 17) / 6); lay(sc, sink(ink({(x, round(y * h)): 'W' if x + y < -4 else 'y' if x + y < 5 else 'b' for x in range(-9, 10) for y in range(-9, 10) if 7.2 < math.hypot(x, y) < 9.2}), (q - 28) / 8), X + f * 44 * k, Y + 5, 9 * h + 1, .3)
    run(c, 36, hoop); later(c, 23, lambda: cue(c, 'hoop-falls', -1))
def b_spool(r, T, X, Y, foes):                          # whole as it is it rolls on over the next, chain, crank and all, and rocks to a stand
    c, f = r.c, r.h.f; ground(r, X, Y, .5, .4, power=.6); sc_ = Scar(c, 1, 34); far = 46; hit = set(); cue(c, 'rolls')
    def d(sc, q):
        k = EASE['out'](min(1, (q + 1) / 18)); s = 7 * math.sin((q - 18) * .8) * math.exp(-(q - 18) / 5) if q >= 18 else 0; x = X + f * (far * k + s * .3); a = f * far * k / 11 * 57.3 + s * 3 * f; hop = abs(math.sin(q * .5)) * 4 * (1 - k)
        if q < 15: sc_.stamp(x, Y + 1, 2.2); smite(r, foes, x + 3 * f, Y, 11, 1.8, 2.6, 1.3, once=hit, aside=True); q % 2 == 0 and c.burst('uow', x - f * 8, Y, 1, 3, 1.3, 180 if f > 0 else 0, 80, lift=1.4, shape='chip', rest=10, glow=False)
        lay(sc, sink(base(_spool(round(a / 5) * 5)), (q - 26) / 8), x, Y, hop, .2)
    run(c, 34, d)
def b_lid(r, T, X, Y, foes):                            # it stands on its edge, goes over, and drums itself flat like a coin: three beats, each a blow
    c, f = r.c, r.h.f; R = 21; ground(r, X, Y, .8, .4, power=.6); B = {8: 1.0, 14: .7, 18: .45}
    def d(sc, q):
        ti = 68 if q < 2 else 68 * (1 - ((q - 1) / 7) ** 2.4) if q < 8 else 0
        for b, h, n in ((8, 17, 6), (14, 10, 4), (18, 6, 3)):
            if b <= q < b + n: ti = h * math.sin((q - b + .5) / n * 3.14)
        if q in B: k = B[q]; c.jolt = round(5 * k); dust(c, 3, X, Y, 84 * k + 16, 8 * k + 2, 14, me=r.h); cue(c, 'beat'); smite(r, foes, X, Y, 40 * k + 6, 1.5, 2.6 * k + .6, 1 + k * .5, ry=18); k == 1 and printed(c, {(x, y): 'k' for x in range(-R, R + 1) for y in range(-R, R + 1) if math.hypot(x, y) < R}, X + 2, Y + 2, 44)
        P = cover(R, round(ti), 200 + 12 * min(q, 21)); m = max(y for _, y in P); lay(sc, sink(ink({(x, y - m + 3 + round(8 * (1 - ti / 68))): v for (x, y), v in P.items()}), (q - 30) / 8) if q < 30 else {(x, y): v for (x, y), v in ink({(x, y - m + 11): v for (x, y), v in P.items()}).items() if noise2(x // 2, y // 2, 6) > (q - 30) / 8}, X, Y, 0, -1.5 if ti < 10 else .1)
    run(c, 38, d)
def b_wheel(r, T, X, Y, foes):                          # it lands on its rim and rolls on, over the next; then it reels, falls flat and rings itself out
    f = r.h.f; c = r.c; ground(r, X, Y, .5, .3, power=.5); sc_ = Scar(c, 1, 34); hit = set(); far = 50; cue(c, 'rolls')
    def d(sc, q):
        if q < 20:
            k = EASE['out']((q + 1) / 20); x = X + f * far * k; hop = abs(math.sin(q * .6)) * 4 * (1 - k); a = round(f * far * k / 13 * 57 / 5) * 5; w = max(.35, 1 - max(0, q - 13) * .02); P = cartwheel(13, a); sc_.stamp(x, Y + 1, 1.6); q % 2 == 0 and q < 14 and c.burst('uow', x - f * 8, Y, 1, 3, 1.3, 180 if f > 0 else 0, 80, lift=1.4, shape='chip', rest=10, glow=False); smite(r, foes, x, Y, 10, 1.7, 2.6, 1.3, 20, once=hit, aside=True); lay(sc, {(int(u * w), v): z for (u, v), z in P.items()}, x, Y, 13 + hop, .2)
        else:
            j = q - 20; x = X + f * far; tilt = max(0, 1 - ((j + 1) / 6) ** 2) if j < 6 else .22 * abs(math.sin(j * 1.1)) * max(0, 1 - (j - 6) / 9); h = .5 + .5 * tilt; P = {}
            for (u, v), z in cartwheel(13, 150 + 9 * min(j, 14)).items(): P[u, round(v * h)] = z
            if j == 6: cue(c, 'wheel-lies'); c.burst('uuw', x, Y + 3, 1, 14, 2.2, lift=1.3, shape='chip', rest=12, glow=False); printed(c, P, x, Y, 40)
            m = max(v for _, v in P); lay(sc, sink({(u, v - m + 4): z for (u, v), z in {**{(u, v + 2): 'w' for u, v in P}, **P}.items()}, (j - 18) / 8), x, Y + 4, 0, -.8)
    run(c, 46, d)
def b_jug(r, T, X, Y, foes):                            # shards; the foot of it stays, rocks, and its water runs out
    ground(r, X, Y, 1.0, .9, power=.6); smash(r, {q: v for q, v in T.px.items() if q[1] < 19}, X, Y, 9, 1.7, 3, 5, 16, foes); foot = {(x, y): v for (x, y), v in T.px.items() if y > 16 + 3 * noise2(x // 3, 5) and y <= 28}
    run(r.c, 34, lambda sc, q: lay(sc, sink(ink(base(turn(foot, 16 * math.sin(q * .8) * math.exp(-q / 9), snap=1))), (q - 24) / 8), X, Y + 1))
def b_chair(r, T, X, Y, foes):                          # its legs go out from under it; the back flies on, a leg stands in the ground
    c, f = r.c, r.h.f; ground(r, X, Y, .6, .25, power=.6); W_ = WOOD; leg = Pen().bar(0, 0, 0, 12, 3, W_).q; back_ = {(x, y): v for (x, y), v in T.px.items() if y < 15}; seat = {(x, y): v for (x, y), v in T.px.items() if 14 <= y < 24}
    Chunk(r, back_, X, Y + 2, 16, 1.9 * f, 0, 3.3, spin=15 * f, rest=9, foes=foes); Chunk(r, seat, X, Y - 3, 10, -.35 * f, 0, 2.6, spin=-8 * f, rest=9, end=0); [Chunk(r, leg, X + 5 * i, Y + 4 * i, 6, (.9, -.5, 1.5)[i + 1] * f, .3 * i, 3.4 - .5 * i, spin=19 * f, rest=8 + 3 * i) for i in (-1, 0, 1)]; Stake(r, leg, X, Y, (X + 17 * f, Y + 7), 24 * f, 6, 18)
def b_door(r, T, X, Y, foes):                           # it stands on its edge, tips toward us and slaps flat on them; the ring jumps
    c = r.c; ground(r, X, Y - 6, .4, .3, power=.5); P = base(T.px); H = 34
    def d(sc, q):
        a = 0 if q < 3 else 90 * ((q - 2) / 5) ** 2.2 if q < 8 else 90; b = math.sin((q - 7) / 4 * 3.14) * 12 if 8 <= q < 11 else 0; a = math.radians(a - b); e = {}; y0 = -9
        for v in range(-26, 40):
            y = v / (.62 * math.sin(a) - math.cos(a) if abs(.62 * math.sin(a) - math.cos(a)) > .06 else .06)
            if 0 <= y <= H + 1: e.update({(x, v): z for x in range(-11, 11) if (z := P.get((x, -round(y))))})
        flat = q > 6; e = {**{(x, v + 3): 'w' for x, v in e if flat}, **e}; e = ink(e)
        if q == 7: c.jolt = 4; c.stop = 1; cue(c, 'slaps-flat'); dust(c, 2, X, Y, 70, 7, 16); smite(r, foes, X, Y, 24, 1.6, 2.8, 1.4, 80); printed(c, {(x, round(v / .62)): z for (x, v), z in e.items()}, X, Y - 8, 44); c.burst(POND[0][0] + POND[0][1] * 2, X, Y, 2, 10, 2.4, lift=1.4, shape='flake', rest=8)
        lay(sc, sink({(x, v - 14): z for (x, v), z in e.items()}, (q - 26) / 8) if q > 26 else {(x, v - 14): z for (x, v), z in e.items()}, X, Y + 5, 0, -.9 if flat else .2)
    run(c, 35, d)
def b_ladder(r, T, X, Y, foes):                         # it slaps down as long as it is, on all that stand there; then its rungs spring out one after the other
    c, f = r.c, r.h.f; ground(r, X, Y, .6, .3); L_ = {(-y * f - 17 * f, round(x * .75)): v for (x, y), v in {(x, -y): v for (x, y), v in T.px.items()}.items()}; printed(c, {(x, y / .62): v for (x, y), v in L_.items()}, X, Y + 1, 48); smite(r, foes, X, Y, 20, 1.2, 2.6, 1.3); rail = {(x, y): v for (x, y), v in L_.items() if y < -3}; rail2 = {(x, y): v for (x, y), v in L_.items() if y > 2}; rung = Pen().bar(0, 0, 0, 9, 2, WOOD).q
    run(c, 26, lambda sc, q: (lay(sc, sink({(x, y - round(q ** .7) if q < 12 else y - 5): v for (x, y), v in ink(rail).items()}, (q - 17) / 8), X, Y, 2, -.5), lay(sc, sink({(x, y + min(4, q // 2) - 4): v for (x, y), v in ink(rail2).items()}, (q - 17) / 8), X, Y + 5, 0, .2)))
    [Chunk(r, rung, X + f * (-13 + 6 * i), Y, 2, .5 * f + .12 * i * f, .15 * (-1) ** i, 3 + .3 * i, spin=(17 + 3 * i) * f, rest=8, foes=foes if i > 2 else (), wait=2 + 2 * i) for i in range(5)]
def b_plough(r, T, X, Y, foes):                         # the share bites and it ploughs on through them, turf folds to both sides; at the end it stands and trembles
    c, f = r.c, r.h.f; cue(c, 'ploughs'); ground(r, X, Y, .5, .25, power=.5); sc_ = Scar(c, 1, 60); far = 48; P = base(T.px); P = {(x * f, y): v for (x, y), v in P.items()}; hit = set()
    def d(sc, q):
        k = EASE['out'](min(1, (q + 1) / 15)); x = X + f * far * k; a = 9 if q < 14 else 9 + 11 * math.sin((q - 14) * 1.5) * math.exp(-(q - 14) / 5)
        if q < 15:
            sc_.stamp(x, Y + 1, 4.5); smite(r, foes, x + 8 * f, Y, 10, 2.0, 2.0, 1.3, 20, once=hit, aside=True)
            if q % 5 == 0: turves(r, x - 4 * f, Y, 2, 1.0, 2.0, 4)
            q % 2 == 0 and c.burst('uuw', x, Y, 3, 5, 2, -90, 200, lift=2, shape='chip', rest=12, glow=False); c.jolt = max(c.jolt, 2)
        lay(sc, sink({(u, v + 3): z for (u, v), z in ink(turn(P, a * f, snap=2)).items() if v + 3 <= 1}, (q - 27) / 8), x, Y, 0, .2)
    run(c, 36, d)
def b_stump(r, T, X, Y, foes):                          # a crack runs down it, the trunk goes apart in two pale billets, the roots stay sitting in the ground
    c, f = r.c, r.h.f; ground(r, X, Y, 1.0, .35, power=.8); turves(r, X, Y, 4, 2.2, 2.8); P = base(T.px); H = -min(y for _, y in P); foot = {(x, y + 3): v for (x, y), v in P.items() if y > -15 + abs(x) * .4 and y + 3 <= 1}; foot.update({(x, y): 's' if (x + y) % 3 else 'o' for x in range(-8, 9) for y in range(-13, -9) if abs(x) + abs(y + 11) * 2 < 10 and (x, y) in foot})
    whole_ = {(x, y + 3): v for (x, y), v in P.items() if y + 3 <= 1}; run(c, 4, lambda sc, q: lay(sc, {**whole_, **{(round(1.6 * math.sin(y * .9)) + e, y): 'k' for y in range(3 - H, 3 - H + 7 * (q + 1)) for e in (0, 1) if (0, y) in whole_}}, X, Y, 0, .1))
    billet = Pen().lay({(x, y): 'w' if x > 6 else 'u' if x > 4 else 's' if noise2(x, y // 6, 3) > .3 else 'o' for x in range(0, 9) for y in range(0, 21) if x < 9 - (y < 2) * 2 and y < 19 + noise2(x, 2) * 3}).q; cue(c, 'cracks')
    later(c, 4, lambda: (setattr(c, 'jolt', 4), run(c, 34, lambda sc, q: lay(sc, sink(ink(foot), (q - 26) / 8), X, Y, 0, .1)), [tip(r, {(x * s, y): v for (x, y), v in billet.items()}, X + 5 * s, Y + (4 if s == f else -3), s, foes if s == f else (), 0, 6, 15, 8 , 88) for s in (-1, 1)]))
def b_anvil(r, T, X, Y, foes):                          # it breaks nothing of itself: it goes in to the waist, the ground jumps, clods come down round it
    c = r.c; pit(c, 2, X, Y + 1, 70, 54, 1); c.jolt = 8; c.stop = 1; dust(c, 2, X, Y, 96, 10, 20, me=r.h); turves(r, X, Y, 9, 3.0, 4.6, 12, foes); P = ink(base(T.px)); smite(r, foes, X, Y, 32, 1.4, 4, 1.4)
    def d(sc, q): dn = (3, 8, 11)[min(q, 2)]; lay(sc, sink({(x, y + dn): v for (x, y), v in P.items() if y + dn <= 1 + round(noise2(x, 3))}, (q - 26) / 8), X, Y + 1, 0, .1)
    run(c, 35, d)
def b_churn(r, T, X, Y, foes):                          # the lid shoots up, white milk stands and falls, the can goes over and pours the rest after them
    c, f = r.c, r.h.f; ground(r, X, Y, .7, .8, tones=('W', 'W', 'y', 'b'), power=.6); Chunk(r, {(x, y): v for (x, y), v in T.px.items() if y < 6}, X, Y, 24, .9 * f, 0, 3.2, spin=13, rest=12); body = {(x, y): v for (x, y), v in T.px.items() if y >= 6}
    def pour(): cue(c, 'pours'); crown(c, X + 38 * f, Y - 1, 24, 9, 12, tones=('W', 'W', 'y', 'b'), lean=.5 * f, z=-1); smite(r, foes, X + 40 * f, Y, 14, 1.2, 2.2, 1)
    tip(r, body, X, Y, f, foes, 3, 6, 18, 0, 90, then=pour); t1 = 8
    def milk(sc, q):
        k = min(1, max(0, (q - t1) / 9)); g = max(0, (q - 34) / 14)
        if q >= t1: sc.flat(Cell({(round(x) * f, y): 'W' if e < .72 else 'y' for x in range(0, 46) for y in range(-7, 9) for e in (math.hypot((x - 22 * k) / (24 * k + .1), y / (6.4 * k + .1)) + .5 * (soft(x + 9, y * 1.5 + 9, 3) - .5),) if e < .95 and noise2(x // 2, y, 5) > g}), X + 20 * f, Y + 3)
    under(c, functools.partial(lambda t0, sc, t: milk(sc, t - t0) if 0 <= t - t0 < 48 else None, c.t))
def b_gate(r, T, X, Y, foes):                           # it bursts, and its bars stand in the ground as a crooked fence
    c, f = r.c, r.h.f; ground(r, X, Y, .7, .25, power=.6); bar = Pen().lay(PALE_(0)).q; post = Pen().lay(PALE_(0, 1)).box(-2, 6, 7, 2, IRON_).q; cue(c, 'pales-go-in')
    for i, (x, y, a) in enumerate(((-17, 5, -26), (9, -7, 12), (20, 5, -9), (31, -4, 27), (41, 4, 14), (-6, -9, -14))): Stake(r, post if i in (2, 0) else bar, X, Y, (X + x * f, Y + y), a * f, 4 + abs(x) // 8, 12 + i, foes, 12, 1)
    [Chunk(r, Pen().box(0, 0, 32, 3, WOOD).q, X + 6 * s, Y - 6 * s, 16, .5 * s, -.3 * s, 2.8 + s * .4, spin=7 * s, rest=12, end=0) for s in (-1, 1)]
def b_car(r, T, X, Y, foes):                            # it stands on its tail, goes over forward onto its wheels and onto the next one, the roof gives, a wheel runs away
    c, f = r.c, r.h.f; ground(r, X, Y, .9, .3, power=.7); c.burst('WyW', X, Y, 12, 14, 3, lift=2, shape='shard', rest=16); P = {(x * f, y): v for (x, y), v in T.px.items()}
    def over():
        c.jolt = 8; c.stop = 1; cue(c, 'comes-down-on-its-wheels'); c.burst('WyW', X + 22 * f, Y, 14, 18, 3.4, lift=1.6, shape='shard', rest=18); w = _tyre(6); hit = set()
        def go_(sc, q): k = EASE['out']((q + 1) / 26); x = X + f * (30 + 60 * k); lay(sc, turn(ink(mid(w)), round(f * 60 * k / 6 * 57 / 15) * 15), x, Y + 7, 6 + abs(math.sin(q * .42)) * 12 * (1 - k), .3); smite(r, foes, x, Y + 4, 8, 1.6, 2, 1, 20, once=hit)
        run(c, 24, go_); Chunk(r, w, X + 8 * f, Y + 2, 8, -.6 * f, 0, 1.4, spin=-9, rest=0, end=0)
    tip(r, P, X - 4 * f, Y, f, foes, 3, 7, 20, 0, 90, then=over, crush=.85)
def b_washer(r, T, X, Y, foes):                         # the box bursts, the drum goes on spinning where it fell and throws its water at all of them
    c, f = r.c, r.h.f; ground(r, X, Y, .8, .5, tones=('W', 'y', 'b', 'n'), power=.6); smash(r, T.px, X, Y, 7, 2.1, 3.2, 8, 9, ())
    def d(sc, q):
        v = min(1, max(0, 1 - (q - 18) / 12)); x = X + f * 14 * min(1, q / 24) + (q % 2) * 2 * v; a = 47 * q if v == 1 else 47 * 18 + 260 * (1 - v); P = _drum(round(a) % 120, 11); P = {**{(u + 5 * f, w_ - 1): 'n' if (u + w_) % 4 else 'b' for u, w_ in P}, **ink(P)}
        if q in (6, 13, 20): cue(c, 'throws-water'); crown(c, x, Y - 4, 84 - 6 * (q // 7), 12, 11, seed=q, tones=('W', 'W', 'y', 'b'), z=-2); smite(r, foes, x, Y, 42, .2, 1.8, 1.1, kill=q == 20); c.jolt = 3
        if v > .2 and q % 2: c.burst('WyWb', x, Y, 11, 5, 3.6, lift=1.5, shape='flake', rest=8)
        lay(sc, sink({(u, w_ - 11): z for (u, w_), z in P.items()}, (q - 34) / 8), x, Y, 1 if v > .3 and q % 3 == 0 else 0, .25)
    run(c, 42, d)
def b_fridge(r, T, X, Y, foes):                         # it lands on its feet and stands; its door goes and slaps down on the next; the cold rolls out
    c, f = r.c, r.h.f; ground(r, X, Y, .7, .2, power=.6); body = ink(base(_fridge(False))); body = {(x * f, y): v for (x, y), v in body.items()}; door = base({q: v for q, v in T.px.items() if q[1] < 33 and q[0] > -9})
    def slam(): cue(c, 'door-slaps'); [c.puff(X + f * (6 + 8 * i), Y + (3, -4, 6, 0, 4, -3)[i], 5, 9 - i * .6, 'WWyb', 26 + 2 * i, vx=f * .5, vu=.05) for i in range(6)]; c.jolt = 5
    tip(r, door, X + 9 * f, Y + 2, f, foes, 4, 5, 20, 0, 90, then=slam, crush=.8)
    def d(sc, q): a = 5 * math.sin(q * 1.4) * math.exp(-q / 5); q in (2, 5, 8) and c.puff(X, Y + 2, 10, 7, 'WWyb', 22, vx=f * .6); lay(sc, sink(turn(body, a, snap=1), (q - 26) / 8), X, Y)
    run(c, 35, d)
def b_lights(r, T, X, Y, foes):                         # its post is in the ground; red, yellow, green: each lamp bursts in their faces, then it goes over on them
    c, f = r.c, r.h.f; ground(r, X, Y, .6, .3, power=.6); lit = lambda i: {(x, y + 5): v for (x, y), v in ink(base(_lights(i))).items() if y + 5 <= 1}; COL = ('re', 'sW', 'lg'); Q = [lit(i + 1) for i in range(3)]
    def d(sc, q):
        i = min(2, q // 6); a = 8 * math.sin(q * 1.6) * math.exp(-(q % 6) / 3)
        if q % 6 == 0: c.jolt = 3 + i; cue(c, ('red', 'yellow', 'green')[i]); smite(r, foes, X, Y, 30 + 4 * i, .15, 1.6, 1.1, kill=False); c.burst(COL[i] * 2, X + 4 * f, Y, 27 - 8 * i, 16, 3, 0 if f > 0 else 180, 150, lift=1.2, shape='shard', rest=10)
        lay(sc, turn(Q[i], a, snap=1), X, Y)
    run(c, 18, d); later(c, 18, lambda: tip(r, Q[2], X, Y, f, foes, 1, 6, 14, 0, 90, crush=.9, then=lambda: smite(r, foes, X + 26 * f, Y, 26, 1.4, 2.4)))
def b_engine(r, T, X, Y, foes):                         # black oil stands up; its four pots go off one after the other and come down on them
    c, f = r.c, r.h.f; ground(r, X, Y, .9, .8, tones=('b', 'n', 'k', 'k'), power=.5); P = {(x * f, y): v for (x, y), v in ink(base({q: v for q, v in T.px.items() if q[1] > 10 or q[0] > 8})).items()}; cue(c, 'lid-blows-off'); Chunk(r, {q: v for q, v in T.px.items() if q[1] < 11 and q[0] < 8}, X - 3 * f, Y - 2, 22, -.3 * f, -.8, 3.2, spin=-7 * f, rest=7, end=0); pot = Pen().box(0, 0, 7, 7, IRON_).lay({(x, 3): 'n' for x in range(0, 7)}, False).box(2, 7, 3, 10, RUST).q
    def oil(sc, q): k = min(1, q / 10); g = max(0, (q - 40) / 14); sc.flat(Cell({(x, y): 'k' if e < .8 or (x + y) % 7 else 'b' for x in range(-34, 35) for y in range(-9, 10) for e in (math.hypot(x / (33 * k + .1), y / (8 * k + .1)) + .6 * (soft(x * .7 + 40, y + 40, 6) - .5),) if e < .96 and noise2(x // 2, y, 5) > g}), X, Y + 3)
    under(c, functools.partial(lambda t0, sc, t: oil(sc, t - t0) if 0 <= t - t0 < 54 else None, c.t))
    def d(sc, q):
        if q in (4, 8, 12, 16): i = q // 4 - 1; c.jolt = 4; cue(c, 'piston-pops'); Chunk(r, pot, X + (-10 + 7 * i) * f, Y - 1, 24, (-.5, .7, 1.5, 2.3)[i] * f, .1, 3.1, spin=(9, 13, 17, 21)[i] * f, rest=5, end=90, foes=foes); c.puff(X + (-10 + 7 * i) * f, Y, 26, 6, 'bnkk', 20, vu=.4); c.burst('Wss', X + (-10 + 7 * i) * f, Y, 24, 6, 2, lift=2.5, life=10)
        lay(sc, sink({(x, y - (q % 4 == 0 and q < 18)): v for (x, y), v in P.items()}, (q - 30) / 8), X, Y)
    run(c, 39, d)
# the small ones: s_(r, T, X, Y, foes), called when the thing has sat on them, or against them, for three frames
def plop(r, X, Y, k=.5): c = r.c; c.jolt = max(c.jolt, 2 + r.L // 2); pit(c, r.L, X, Y + 1, 20 + 3 * r.L, 34); c.burst('uuw', X, Y, 2, 8, 1.7, lift=1.8, shape='chip', rest=12, glow=False); k and crown(c, X, Y - 5, 30 * k, 18 * k, 11, tones=POND[r.L - 1], z=-2)
def s_boot(r, T, X, Y, foes):                           # it lands on its sole, spits its water out of the top, takes two steps on and falls over
    c, f = r.c, r.h.f; plop(r, X, Y, 0); crown(c, X, Y - 6, 18, 11, 11, z=-2, lean=.35 * f); P = {(x * f, y): v for (x, y), v in base(T.px).items()}; sole = {(x, y): 'k' for x in range(-4, 5) for y in range(0, 4)}; printed(c, sole, X, Y, 40)
    def d(sc, q):
        i = min(2, q // 6); k = min(1, (q % 6 + 1) / 5) if q < 12 else 1; x = X + f * 11 * min(2, i + (k if q < 12 else 0)); up = 5 * math.sin(k * 3.14) if q < 12 else 0
        if q in (5, 11): printed(c, sole, x, Y + (3 if q == 5 else 0), 40); smite(r, foes, x, Y, 10, 1.4, 2, 1); c.jolt = 2; cue(c, 'steps')
        lay(sc, sink(ink(base(turn(P, (14 * math.sin(k * 3.14) if q < 12 else min(90, (q - 11) ** 2 * 6)) * f, snap=2))), (q - 24) / 8), x, Y, up)
    run(c, 33, d)
def s_mug(r, T, X, Y, foes): plop(r, X, Y, .9); smash(r, T.px, X, Y, 6, 1.6, 2.6, 4, 14, foes)
def s_broom(r, T, X, Y, foes):                          # it snaps: the stick stands in the ground, the straw goes everywhere
    c, f = r.c, r.h.f; plop(r, X, Y, .3); cue(c, 'snaps'); Stake(r, {(x, y): v for (x, y), v in T.px.items() if y < 15}, X, Y, (X + 15 * f, Y + 4), 22 * f, 6, 18, foes); Chunk(r, {(x, y): v for (x, y), v in T.px.items() if y > 14}, X, Y, 8, 1.7 * f, -.4, 2.6, spin=14 * f, rest=8, foes=foes); c.burst('sosu', X, Y, 8, 26, 3, lift=2.2, shape='shard', rest=22, glow=False)
def s_basket(r, T, X, Y, foes):                         # it tips, and the apples run off, each its own way, under their feet
    c, f = r.c, r.h.f; plop(r, X, Y, .35); ap = Pen().ball(0, 0, 3, 3, ('e', 'r', 'w')).lay({(0, -3): 'u'}, False).q; hit = set(); tip(r, {q: v for q, v in T.px.items()}, X, Y, f, (), 1, 4, 9, 0, 100, crush=.9)
    for i in range(7):
        V = ((1.0, .12), (1.5, -.25), (2.0, .3), (2.6, 0), (.6, .5), (3.1, -.1), (-.5, .35))[i]
        def d(sc, q, V=V, i=i): k = 1 - .93 ** (q + 1); x, y = X + f * V[0] * 14 * k, Y + V[1] * 14 * k; smite(r, foes, x, y, 6, 1, 1.4, .8, 20, once=hit); lay(sc, sink({(a, b - 3): v for (a, b), v in turn(ap, round(x * 14 / 30) * 30, snap=2).items()}, (q - 18 - i) / 6), x, y, abs(math.sin(q * .5 + i)) * 7 * (1 - k) ** 1.5, .1)
        run(c, 32 + i, d)
def s_shoe(r, T, X, Y, foes):                           # it rings and jumps on, foe after foe, and leaves its print each time
    c, f = r.c, r.h.f; hit = set(); P = T.px; plop(r, X, Y, 0); hops = ((27, 9), (18, 7), (9, 5))
    def d(sc, q):
        x, n0 = X, 0
        for i, (dx, n) in enumerate(hops):
            if q < n0 + n: k = (q - n0 + 1) / n; X1 = x + f * dx * k; k == 1 and (cue(c, 'rings'), printed(c, {(a, b): 'k' for a, b in P}, X1, Y, 40), c.burst('Wys', X1, Y, 3, 7, 2.4, lift=1.6, life=9), setattr(c, 'jolt', 2), smite(r, foes, X1, Y, 9, 1.3, 1.9, 1.1, 60, once=hit)); lay(sc, ink(turn({(a, b - 9): v for (a, b), v in P.items()}, 40 * q * f)), X1, Y, 8 + dx * 3.6 * k * (1 - k), 5.5); return
            x += f * dx; n0 += n
        lay(sc, sink(ink({(a, round(b * .55)): v for (a, b), v in base(P).items()}), (q - 33) / 8), x, Y + 2)
    run(c, 42, d); printed(c, P, X, Y, 40); c.burst('Wys', X, Y, 4, 8, 2.4, lift=1.6, life=9)
def s_spade(r, T, X, Y, foes):                          # it stands in the ground and throws one spadeful over it, on the next
    c, f = r.c, r.h.f; plop(r, X, Y, .25); Stake(r, T.px, X, Y, (X, Y), 16 * f, 1, 22, (), 4, 0); G = [g for g in foes if not g.hidden and (g.x - X) * f > 9]; cue(c, 'throws-its-spadeful'); S.Fall(c, land(c, TURF[0]), X, Y, ((G[0].x if G else X + 26 * f), Y), 11, foes, 9)
def s_lock(r, T, X, Y, foes):                           # it bursts open: the bow flies up, the two halves fall apart, a hole as deep as it was heavy
    c, f = r.c, r.h.f; plop(r, X, Y, .3); c.burst('Wys', X, Y, 6, 14, 3, lift=1.8, life=11); Chunk(r, {q: v for q, v in T.px.items() if q[1] < 9}, X, Y, 12, 1.5 * f, 0, 3.6, spin=17 * f, rest=4, foes=foes); [Chunk(r, {q: v for q, v in T.px.items() if q[1] >= 8 and q[0] * s >= (s < 0)}, X + 4 * s, Y + s * 3, 5, s * (.9 if s == f else .5), 0, 2.4, spin=12 * s, rest=9) for s in (-1, 1)]
    c.stop = 1
def s_turnip(r, T, X, Y, foes):                         # it splats: white flesh to all sides, two halves, the leaves come down last
    c, f = r.c, r.h.f; plop(r, X, Y, 0); cue(c, 'splits'); crown(c, X, Y - 5, 30, 10, 11, tones=('W', 'W', 'e', 'i'), z=-2); c.burst('WWep', X, Y, 6, 18, 2.6, lift=2, shape='chip', rest=20); P = T.px; [Chunk(r, {q: v for q, v in P.items() if q[1] > 8 and q[0] * s >= (s < 0)}, X, Y + 2 * s, 7, s * (1.5 if s == f else .7), 0, 2.6, spin=13 * s, rest=7, foes=foes if s == f else ()) for s in (-1, 1)]; Chunk(r, {q: v for q, v in P.items() if q[1] <= 9}, X, Y, 14, .4 * f, 0, 2.8, g=.3, spin=5, rest=2, end=0)
def s_tv(r, T, X, Y, foes):                             # the glass goes inward, blue light jumps out of it from foe to foe; an open box is left
    c, f = r.c, r.h.f; plop(r, X, Y, .3); c.burst('WyWb', X, Y, 9, 18, 3.2, lift=1.4, shape='shard', rest=8); P = {(x, y): 'k' if v in 'Wyb' and 7 < y < 16 and -7 < x < 5 else v for (x, y), v in base(T.px).items()}; P = base({(x, y): 'k' if v in 'Wyb' and 7 < y < 16 and -7 < x < 5 else v for (x, y), v in T.px.items()})
    def d(sc, q):
        if q < 13 and q % 4 < 3:
            G = [g for g in foes if not g.hidden and abs(g.x - X) < 58]
            for g in G: S.spark(sc, X, Y + 5, 14, g.x, g.lift + 11, q // 2)
            for i in range(2): S.spark(sc, X, Y + 5, 14, X + (-15, 18)[i], 7 + 12 * noise2(q // 2, i), q // 2 + i)
        if q in (4, 9): cue(c, 'sparks'); smite(r, foes, X, Y, 52, .7, 1.8, 1, kill=q == 9)
        lay(sc, sink(ink(turn(P, 12 * f, snap=2)), (q - 18) / 8), X, Y + 1, 0, 4)
    run(c, 33, d)
def s_sign(r, T, X, Y, foes):                           # it does not stop: it skims on low through all of them like a saw blade, and stays in the ground at a slant
    c, f = r.c, r.h.f; hit = set(); sc_ = Scar(c, 1, 34); plop(r, X, Y, 0); n = 13; P = mid(T.px); cue(c, 'cuts-on')
    def d(sc, q):
        k = 1 - (1 - (q + 1) / n) ** 1.6; x = X + f * 52 * k; h = 5 + 7 * math.sin(k * 3.14); e = {}
        for j in (3, 2, 1, 0): e.update({(u - j * 5 * f, round(v * .42)): (z if j == 0 else ('r', 'e', 'w')[j - 1]) for (u, v), z in turn(P, 67 * q * f).items() if j == 0 or noise2(u // 3, v, q) > .35 + .15 * j})
        smite(r, foes, x, Y, 9, 1.8, 1.6, 1.2, 10, once=hit, aside=True); q % 2 == 0 and c.burst('Wrs', x, Y, h, 3, 1.6, 180 if f > 0 else 0, 60, life=8); lay(sc, ink(e), x, Y, h, 5.5)
    run(c, n, d); later(c, n, lambda: cue(c, 'sticks') or Stake(r, T.px, X + 52 * f, Y, (X + 54 * f, Y), -28 * f, 1, 16, (), 6, 0))
def s_tyre(r, T, X, Y, foes):                           # it jumps: from one to the next, each time a little lower, then rolls round and lies
    c, f = r.c, r.h.f; hit = set(); plop(r, X, Y, .3); hops = ((24, 10, 22), (20, 8, 13), (14, 7, 6)); P = mid(T.px)
    def d(sc, q):
        x, n0 = X, 0
        for dx, n, up in hops:
            if q < n0 + n: k = (q - n0 + 1) / n; x1 = x + f * dx * k; k == 1 and (cue(c, 'bounces'), dust(c, 3, x1, Y, 26 + up, 4, 10), setattr(c, 'jolt', 2), smite(r, foes, x1, Y, 10, 1.5, 2.3, 1.1, 80, once=hit, aside=True)); w = .82 if k > .92 or k < .1 else 1; sc.flat(Cell({(a, b): 'g' for a in range(-7, 8) for b in (0, 1) if abs(a) + b * 2 < 8}), x1, Y); lay(sc, ink({(a, round(b * w)): v for (a, b), v in turn(P, round(26 * q / 15) * 15 * f).items()}), x1, Y, 9 + up * 4 * k * (1 - k), 5.5); return
            x += f * dx; n0 += n
        j = q - n0; h = .5 + .28 * abs(math.sin(j * .9)) * math.exp(-j / 5); e = {(a, round(b * h)): v for (a, b), v in P.items()}; lay(sc, sink(base({**{(a, b + 2): 'k' for a, b in e}, **ink(e)}), (j - 12) / 8), x, Y + 4)
    run(c, 45, d)
def s_phone(r, T, X, Y, foes):                          # the box stays, the receiver flies out on its cord as far as that goes, and falls
    c, f = r.c, r.h.f; plop(r, X, Y, .25); h1 = set(); B = base({q: v for q, v in T.px.items() if q[1] > 8}); R = mid({q: v for q, v in T.px.items() if q[1] < 8}); far = 40; cue(c, 'cord-runs-out')
    def d(sc, q):
        k = EASE['out'](min(1, (q + 1) / 8)); x = X + f * (6 + far * k) - f * (4 * min(1, max(0, q - 8) / 5)); z = 9 + 9 * math.sin(k * 2.2) if q < 8 else max(0, 16 - 1.1 * (q - 7) ** 1.7); cord = {}
        for i in range(161): u = i / 160; cord[round(lerp(X + 5 * f, x - 4 * f, u)) - round(X), round(lerp(-5, -z - 2, u) + math.sin(u * 3.14) * (2 if q < 9 else 4) + 1.3 * math.sin(u * 40 * (1.3 - .6 * k)))] = 'b' if i % 4 else 'y'
        cord = {p: v for p, v in cord.items() if p[1] <= 1}; g = (q - 20) / 8; lay(sc, sink(ink(cord), g), X, Y, 0, 5.4); q < 10 and smite(r, foes, x, Y, 9, 1.6, 2.0, 1.1, once=h1)
        if q == 8: c.burst('Wys', x, Y, z, 8, 2, life=9); c.jolt = 2; cue(c, 'cord-ends-ding')
        lay(sc, sink(ink(B), g), X, Y); lay(sc, sink(ink({(a, b - 3 * (z < 1)): v for (a, b), v in turn(R, (30 * q if z > 0 else 0) * f).items()}), g), x, Y + (z < 1) * 2, z, 5.5 if z > 0 else .3)
    run(c, 30, d)
old = lambda q: up_from(q); ON_TAIL = up_from(mid(turn(_car(), -90, snap=90)))
BIGS = [[Thing('barrel', 'A BARREL, ITS HOOPS GIVE', _barrel(), 2, b_barrel), Thing('cartwheel', 'A CARTWHEEL, IT ROLLS ON', old(cartwheel()), 1, b_wheel, 'whip', False), Thing('jug', 'A CLAY JUG, IT BREAKS', _jug(), 2, b_jug), Thing('chair', 'A CHAIR, IT FALLS TO PIECES', _chair(), 1, b_chair, 'whip', False), Thing('door', 'A DOOR, IT SLAPS FLAT', _door(), 2, b_door, 'turn'), Thing('ladder', 'A LADDER, IT FALLS FULL LENGTH', _ladder(), 1, b_ladder, 'lean')],
        [Thing('chain-drum', 'THE OLD CHAIN DRUM, IT ROLLS ON', old(_spool()), 2, b_spool, 'whip', False), Thing('plough', 'A PLOUGH, IT PLOUGHS ON', _plough(), 2, b_plough, 'turn', False), Thing('stump', 'A STUMP, IT SPLITS', _stump(), 3, b_stump), Thing('anvil', 'AN ANVIL, IT GOES IN', _anvil(), 3, b_anvil), Thing('milk-can', 'A MILK CAN, IT POURS OUT', _churn(), 1, b_churn, 'whip', False), Thing('gate', 'A GARDEN GATE, ITS PALES STAND', _gate(), 1, b_gate, 'turn')],
        [Thing('iron-cover', 'THE IRON COVER, THREE BEATS', old(cover(21, 68, 200)), 2, b_lid, 'whip', False, D=8), Thing('car', 'A CAR, TAIL FIRST', ON_TAIL, 3, b_car, D=9), Thing('washing-machine', 'A WASHING MACHINE, STILL TURNING', _washer(), 2, b_washer, D=12), Thing('icebox', 'AN ICEBOX, ITS DOOR SLAPS', _fridge(), 2, b_fridge, 'turn', D=11), Thing('traffic-light', 'A TRAFFIC LIGHT, THREE BLOWS', _lights(), 1, b_lights, 'turn', False, D=9), Thing('engine', 'AN ENGINE, IT BLOWS ITS LID', _engine(), 3, b_engine)]]
SMALLS = [[Thing('boot', 'A BOOT, IT TAKES TWO STEPS', _boot(), 1, s_boot), Thing('mug', 'A MUG', _mug(), 1, s_mug), Thing('broom', 'A BROOM, IT SNAPS', _broom(), 1, s_broom, top=False), Thing('basket', 'A BASKET OF APPLES', _basket(), 1, s_basket)],
          [Thing('horseshoe', 'A HORSESHOE, IT JUMPS ON', _shoe(), 1, s_shoe), Thing('spade', 'A SPADE AND ITS SPADEFUL', _spade(), 1, s_spade, top=False), Thing('lock', 'A LOCK, IT BURSTS', _lock(), 1, s_lock), Thing('turnip', 'A TURNIP, IT SPLITS', _turnip(), 1, s_turnip)],
          [Thing('old-screen', 'AN OLD SCREEN, IT SPARKS', _tv(), 1, s_tv, many=True), Thing('road-sign', 'A ROAD SIGN, IT CUTS ON', _sign(), 1, s_sign, top=False), Thing('tyre', 'A TYRE, IT JUMPS ON', _tyre(), 1, s_tyre), Thing('telephone', 'A TELEPHONE ON ITS CORD', _phone(), 1, s_phone)]]
# he heaves it: while the finger is down the thing comes up out of the water by its own weight; let go, it is on them within 12, 14, 16 frames
def path(r, clip, i, n, pos, ang, lean=0, at=None, go=0, tr=None, land=False):     # the hook goes pos(u) with the thing at ang(u), u 0..1 over n frames
    h = r.h; h.act, h.i, h.held = clip, i, False; r.mode = 'out'; r.slack = 1.0; x0, y0 = h.x, h.y
    for k in range(n):
        u = (k + 1) / n; h.x = x0 + go * u * r.F[0]; h.y = y0 + go * u * r.F[1] * .7; r.at = list(pos(u)); r.ang = r.look_ = ang(u); tr and tr.add(); r.pull(lean); r.aim(at); drops(r.c, r.at[0] + random.uniform(-6, 6), r.at[1], max(4, r.at[2] - 22), 1, POND[r.L - 1][0] + POND[r.L - 1][1] * 2, .5)
        if not land or k < n - 1: yield                # land: the last step is the frame of the blow itself, the caller draws it
def line(A, B, how='both', bow=0): A, B = list(A), list(B); return lambda u: [lerp(a, b, EASE[how](u)) + (bow * math.sin(u * 3.14) if j == 2 else 0) for j, (a, b) in enumerate(zip(A, B))]
def heave(r, foes, x, T, per=4, y=None):
    c, L = r.c, r.L; f = r.h.f; fx, fy = r.F; Q = T.w; D = T.D or (9, 8, 15)[L - 1]; H = T.H; Y = r.h.y if y is None else y; keys.press('heavy', 3); cue(c, 'well-opens'); w = Well(c, L, r.h.x + (19 + 3 * L) * fx, r.h.y + 1 + fy * (26 if fy < 0 else 27)); yield from dip(r, w, 1); q = 0; x0, y0 = r.h.x, r.h.y; lean = (4, 6, 8)[Q - 1] * fx; top, way = (True, 'drop') if fy else (T.top, T.way)
    for i in range(3):
        keys.stage(i + 1); cue(c, f'mark-{i + 1}'); w.to = i + 1; c.jolt = 1 + i; crown(c, w.x, w.y, 10 + 4 * i, 6 + 2 * i, 9, tones=POND[L - 1], z=9); n = per if i < 2 else per + 2 + 3 * (Q - 1)
        if i == 2: r.sunk = False; r.wet = True; r.thing = ld = Load(r, T); r.mode = 'out'; keys.say(T.say); cue(c, 'comes-out-of-the-water:' + T.name); r.h.tremble = 1
        for k in range(n):
            q += 1; r.h.act, r.h.i = ('back', 'hook', 'drag')[i], (0, 1)[q // 3 % 2]; r.slack = 1.0
            if i < 2: r.at[2] = w.top
            else:
                e = (k + 1) / n; up = lerp(.08, .5, EASE['out'](e)) if Q < 3 else lerp(.08, .42, e * 2.6) if e < .4 else lerp(.42, .2, (e - .4) * 5) if e < .6 else lerp(.2, .5, (e - .6) * 2.5); ld.clip = w.y - w.top + 5; r.at = [w.x, w.y, w.top + D + H * up]; r.ang = r.look_ = 2 * math.sin(q * 1.9)
                if Q == 3 and k == round(n * .4): c.jolt = 3; cue(c, 'slips-back'); c.burst('ybn' if L != 2 else 'ouw', w.x, w.y, w.top + 2, 7, 1.6, lift=1.6, shape='chip', rest=12, glow=False)
                r.h.x -= .35 * fx; q % 2 and drops(c, w.x + random.uniform(-7, 7), w.y, w.top + 8, 2, POND[L - 1][0] + POND[L - 1][1] * 2, .5)
            r.pull((3 * f, 0, 0)[i] if i == 0 else -lean * (.5 if i == 1 else 1)); r.aim((9 - q % 3, (-14, -11, -9)[q % 3])); yield
    keys.let('heavy'); cue(c, 'let-go'); r.h.tremble = 0; c.jolt = 3; w.end = c.t + 7; crown(c, w.x, w.y + 1, 22 + 5 * L + 3 * Q, 13 + 3 * L + 2 * Q, 12, tones=POND[L - 1], z=9); g0 = next((g for g in foes if not g.hidden), None); X = g0.x if g0 else x
    if g0: g0.way = None; Y = g0.y if fy else Y; g0.x = min(max(g0.x, x - 6), x + 6); X = g0.x; top = top and not g0.big
    lift = 7 if top and g0 else 0; Xc = X if top or not g0 else X - f * (T.W + (7 if g0.big else 3)); Zc = D + H - 1 + lift; free = lambda k=0: setattr(ld, 'clip', None); tr = Trail(r, T); A = r.at[:]
    if way == 'whip':                                 # out, back over his shoulder, and round into their side
        B = [r.h.x + 15 * f, r.h.y, 46]; yield from path(r, 'rip_back', 0, 2, line(A, [w.x - 5 * f, w.y, w.top + D + H * .85]), lambda u: 12 * f * u, -lean, (8, -18)); free(); yield from path(r, 'wellchain_slam', 0, 3, line([w.x - 5 * f, w.y, w.top + D + H * .85], B, 'out'), lambda u: lerp(12, 88, u) * f, -lean, (5, -19), tr=tr); yield from path(r, 'wellchain_slam', 0, L, line(B, [B[0] - 2 * f, B[1], 47], 'out'), lambda u: lerp(88, 98, u) * f, -lean, (4, -19), tr=tr)
        yield from path(r, 'wellchain_slam', 1, 3, line([B[0] - 2 * f, B[1], 47], [Xc, Y - 1, Zc], 'both', min(-13, Y - 4 - D - H - (47 + Zc) / 2)), lambda u: lerp(98, 368, u ** 1.15) * f, 4 * f, go=3, tr=tr, land=True); a1 = 368 * f
    elif way == 'drop':                               # up, over them, it hangs a breath, and falls straight
        Zt = min(Zc + 26, Y - 3) if not fy else min(Zc + 16, Y); n = (3, 4, 4)[L - 1]; C = [w.x, w.y, min(max(w.top + D + H + 3, Zc), w.y - 2)]; yield from path(r, 'rip_back', 0, n, line(A, C, 'both'), lambda u: 0, -lean, (8, -18)); free(); yield from path(r, 'rip_back', 1, n, line(C, [Xc, Y, Zt], 'both', 3), lambda u: 13 * f * math.sin(u * 3.14) * abs(fx), -lean, (7, -19), tr=None)
        yield from path(r, 'wellchain_slam', 0, L, lambda u: [Xc + (-1) ** round(u * 5), Y, Zt], lambda u: -3 * f + 6 * u * f, -lean * .6, (6, -19)); tr = Trail(r, T); tr.add(); yield from path(r, 'wellchain_slam', 1, 2, line([Xc, Y, Zt], [Xc, Y, Zc], 'into'), lambda u: 0, 3 * f, (9, -13), go=2, tr=tr, land=True); a1 = 0
    elif way == 'turn':                               # flung up, and over its own end
        C = [w.x, w.y, w.top + D + H * .95]; yield from path(r, 'rip_back', 0, 2, line(A, C), lambda u: 0, -lean, (8, -18)); free(); yield from path(r, 'rip_back', 1, 1, line(C, [C[0], C[1], C[2] - 1]), lambda u: 14 * f, -lean, (7, -19)); tr.add(); bow = min(-14, Y - 4 - D - H - (C[2] + Zc) / 2)
        n = 5 + L; yield from path(r, 'wellchain_slam', 0, n - 3, lambda u: line(C, [Xc, Y, Zc], 'line', bow)(.55 * u), lambda u: lerp(14, 205, u ** 1.2) * f, -lean * .6, (7, -19), tr=tr); yield from path(r, 'wellchain_slam', 1, 3, lambda u: line(C, [Xc, Y, Zc], 'line', bow)(.55 + .45 * u), lambda u: lerp(205, 360, u) * f, 4 * f, go=3, tr=tr, land=True); a1 = 360 * f
    else:                                               # the ladder: its foot on the well's rim, over it goes as long as it is
        P = [w.x + 3 * f, Y]; l = D + H; C = [P[0], Y, l + 2]; yield from path(r, 'rip_back', 0, 3, line(A, C), lambda u: 0, -lean, (8, -18)); free(); el = lambda u: 90 - 82 * u ** 2.3; pos = lambda u: [P[0] + f * math.cos(math.radians(el(u))) * l, Y, math.sin(math.radians(el(u))) * l + 2]; yield from path(r, 'wellchain_slam', 0, 5, lambda u: pos(u * .62), lambda u: (90 - el(u * .62)) * f, -lean, (8, -17)); tr.add(); yield from path(r, 'wellchain_slam', 1, 3, lambda u: pos(.62 + .38 * u), lambda u: (90 - el(.62 + .38 * u)) * f, 4 * f, go=2, tr=tr, land=True); Xc = P[0] + f * H * .5; a1 = 82 * f
    c.stop = 1; c.jolt = 3 + L; at = r.at[:]; cue(c, 'lands-whole:' + T.name); P_ = [g for g in foes if not g.hidden and abs(g.x - X) < (T.W + g.w * .4 if g is not g0 else 99) and abs(g.y - Y) < 12]; [pin(g, top, f) for g in P_]; P_ and cue(c, 'hits')
    for k in range(3): r.at = [at[0], at[1], at[2] + (0, -1, 0)[k]]; r.h.act, r.h.i = 'wellchain_slam', 2; r.look_ = r.ang = a1; k == 1 and dust(c, L, Xc, Y, wide(r) * .8, 5 + L, 14, me=r.h); r.pull(4 * f); r.aim(); yield
    r.thing = None
    for g in P_:
        let_go(g)
        if g.big: g.vx = 3.4 * f; g.lean = .2 * f; g.stunned = 40
        elif T.many: g.hit(1.0 * f, 0, 2.0, 40, size=.6)
        elif fy: Fell(r, g, -1.4, 2.8, .4 * fy)
        elif T.on: Fell(r, g, .5 * f, 3.0, -1.1)
        else: Fell(r, g, (.9 if top else 2.3) * f, 2.8, -.9 if top else -.6)
    cue(c, 'breaks:' + T.name); T.brk(r, T, Xc, Y, foes); r.look_ = None; r.rope = Rope(); yield from r.b('wellchain_slam', 2, 4, world=[r.h.x + 30 * fx, r.h.y + 5 + 24 * fy, 0], how='out', slack=1.05, lean=3 * fx); r.lie(); r.wet = False; yield from r.b('wellchain_slam', 3, 4, go=round((x0 - r.h.x) * fx) if fx else 0, slack=1.2)
def fish(r, foes, x, y, T, tap=True):                   # the light's third: in and out, and what hung on the hook flies off it onto them; then the waves stand up behind it
    c, L = r.c, r.L; tap and keys.tap('light'); f = r.h.f; cue(c, 'well-opens'); w = Well(c, L, r.h.x + (21 + 2 * L) * f, r.h.y + 1); w.end = c.t + 13; yield from dip(r, w, 1); keys.say(T.say); cue(c, 'comes-out-of-the-water:' + T.name); r.sunk = False; r.wet = True; r.thing = ld = Load(r, T); ld.clip = w.y - w.top + 5; r.at = [w.x, w.y, w.top]; D = T.D or (9, 8, 15)[L - 1]; crown(c, w.x, w.y, 16 + 2 * L, 13, 9, tones=POND[L - 1], z=9); g0 = next((g for g in foes if not g.hidden), None)
    if g0: g0.way = None; x = g0.x; y = g0.y
    top = T.top and not (g0 and g0.big); zm = max(12, r.h.y - 6 - D - T.H); B = [r.h.x + 17 * f, r.h.y, min(42, zm + 12)]; yield from path(r, 'rip_back', 0, 2, line(r.at, [w.x - 6 * f, w.y, w.top + D + T.H + 2]), lambda u: 14 * f * u, -5 * f, (8, -17)); ld.clip = None; tr = Trail(r, T); yield from path(r, 'wellchain_slam', 0, 2, line([w.x - 6 * f, w.y, w.top + D + T.H + 2], B, 'out'), lambda u: lerp(14, 105, u) * f, -4 * f, (5, -19), tr=tr); yield from path(r, 'wellchain_slam', 1, 1, line(B, [B[0] + 9 * f, y, min(40, zm)]), lambda u: 190 * f, 3 * f, tr=tr)
    a = math.radians(r.ang); X0, Z0 = r.at[0] - math.sin(a) * (D + T.H / 2), r.at[2] - math.cos(a) * (D + T.H / 2); r.thing = None; r.look_ = None; P = mid(T.px); n = 5; lift = 6 if top else 0; Xc = x if top else x - f * (T.W + (8 if g0 and g0.big else 3)); cut_ = {p: Trail.DIM.get(v, v) for p, v in P.items() if v != 'k' and soft(p[0] + 40, p[1] + 40, 5) > .6}; cue(c, 'thrown'); done = []
    def fly(sc, q):
        spot = lambda k: (lerp(X0, Xc, k), min(y - 3 - T.H / 2, lerp(Z0, T.H / 2 + lift, k) + 12 * math.sin(k * 3.14)), f * lerp(-170, 0, k ** .8))
        for j in (5, 4, 3, 2, 1): u = (q + 1 - j * .3) / (n + 1); u > 0 and j < 6 and lay(sc, {p: v for p, v in turn(cut_, spot(u)[2], snap=2).items() if noise2(p[0] // 3, p[1] // 2, j) > .25 + j * .1}, spot(u)[0], y, spot(u)[1], -3)
        X, Z, a_ = spot((q + 1) / (n + 1)); sc.flat(Cell({(u, v): 'g' for u in range(-7, 8) for v in (0, 1) if abs(u) + v * 2 < 8}), X, y); lay(sc, ink(turn(P, a_, snap=2)), X, y, Z, 2)
    run(c, n, fly); yield from r.b('wellchain_slam', 1, 1, (70, 28), 'line', lean=2 * f); yield from r.b('wellchain_slam', 2, n - 1, (24, 30), 'out', lean=3 * f)
    c.stop = 1; c.jolt = 2 + L; cue(c, 'lands-whole:' + T.name); P_ = [g for g in foes if not g.hidden and (g is g0 or abs(g.x - x) < 8 and abs(g.y - y) < 8)]; [pin(g, top, f) for g in P_]; P_ and cue(c, 'hits'); run(c, 3, lambda sc, q: lay(sc, ink(turn(P, (0 if top else 10) * f, snap=2)), Xc, y - (not top), T.H / 2 + lift - (q == 1), .4)); yield from r.b('wellchain_slam', 2, 3, (10, 30), 'out', lean=3 * f)
    for g in P_:
        let_go(g)
        if g.big: g.vx = 1.0 * f; g.stunned = 26
        elif T.many: g.hit(.9 * f, 0, 2.0, 40, size=.6)
        elif T.on: Fell(r, g, .4 * f, 3.0, -1.1)
        else: Fell(r, g, (1.7 if top else 2.4) * f, 2.6)
    cue(c, 'breaks:' + T.name); T.brk(r, T, Xc, y, foes); gap = (0, 26, 23)[L - 1]; W = (34, 38, 42)[L - 1]
    def rise(i): A = Xc + (6 + gap * i) * f; crown(c, A, y - 8, W * (.8 + .1 * i), (14, 15, 17)[L - 1] * (1 + .15 * i), 15, seed=4 + i, tones=POND[L - 1], lean=.18 * f, z=-2); c.jolt = 2; cue(c, 'wave'); smite(r, foes, A, y, W * .5, .6, 2.2, 1, kill=not T.many)
    [later(c, 2 + 4 * i, functools.partial(rise, i)) for i in range(L)]; yield from r.b('wellchain_slam', 3, 4, world=[r.h.x + 28 * f, r.h.y + 4, 0], how='out', lean=2 * f, slack=1.05); r.lie(); r.wet = False
def lash(r, foes, second=False):                        # the two wet lashes, as they were
    c = r.c; n = len(c.sc.frames); n0 = [g.hits for g in foes]; g = wet(r, foes, second, go=0); t = 0; s_ = False
    for _ in g:
        if not s_ and r.h.i == 1: s_ = True; cue(c, 'swing')
        if any(a.hits > b for a, b in zip(foes, n0)) and n0: cue(c, 'hits'); n0 = [99] * len(foes)
        yield
# the scenes
KIND = (('crab', 'imp'), ('imp', 'crab'), ('crab', 'collie')); SIDE = (10, -9, 9)
def pair(c, r, i, X, gap=24, x0=196, speed=2.4):        # the next two, from two sides, they walk up while he works
    e = SIDE[i % 3]; a = Mob(c, x0, r.h.y, KIND[i % 3][0]); b = Mob(c, x0 + 14, r.h.y + e * 3, KIND[i % 3][1]); comes(a, r, X, r.h.y, speed); comes(b, r, X + gap, r.h.y + e, speed * 1.1); return a, b
def left(c, F, n=46):                                   # nobody may be left over
    later(c, n, lambda: [print('left standing', len(c.sc.frames), g.kind, round(g.x), round(g.y)) for g in F if not g.hidden and not g.big])
def charges(name, order, none=None):
    def film(level):
        c = field(ground=(('lawn', 'grass', 'sand') if name == 'loads_heavy' else ('lawn', 'lawn', 'grass'))[level - 1]); r = Rig(c, 38, (72, 73, 75)[level - 1], level); X = (98, 104, 108)[level - 1]
        def go():
            keys.say('HELD: WHAT WILL IT BE'); yield from r.stand(6)
            for i, j in enumerate(order):
                T = BIGS[level - 1][j]; nobody = (level, i) == none; F = () if nobody else pair(c, r, i, X, x0=178 if i == 0 else 200, speed=2.8 if i == 0 else 2.6); i and keys.say('NOBODY THERE THIS TIME' if nobody else 'AND NOW'); yield from heave(r, F, X, T, (5, 4, 4)[level - 1]); left(c, F); yield from r.b('wellchain_slam', 3, 5 - level if i < 2 else 12); yield from r.carry(7); r.load = 0
                if i < 2 and level < 3: yield from r.stand(3)
            yield from r.stand((16 if name == 'loads_heavy' else 8, 12, 18)[level - 1]); yield from r.stand(210)
        return S.whole(c, go())
    film.__name__ = name; return film
def loads_light(level):
    c = field(ground=('grass', 'lawn', 'grass')[level - 1]); r = Rig(c, 40, 66, level); X = 88
    def go():
        keys.say('THE THIRD DIPS SOMETHING UP'); yield from r.stand(4); F = pair(c, r, 0, X, 30, 130, 2.6); yield from r.stand(3); O = ((0, 2, 3), (0, 1, 3), (1, 0, 3))[level - 1]
        for i, j in enumerate(O):
            yield from until(lambda: F[0].x < X + 34, 24); i and keys.say(''); yield from lash(r, F); yield from lash(r, F, True); F[0].way = None; N = []; i < 2 and later(c, 6, lambda: N.append(pair(c, r, i + 1, X, 28, 190, 3.4))); G = F; yield from fish(r, G, X, r.h.y, SMALLS[level - 1][j]); left(c, G, 34); F = N[0] if N else F
            yield from r.b('wellchain_slam', 3, 1 if i < 2 else 10); yield from r.carry(4 if i < 2 else 7)
        yield from r.stand(5); yield from r.stand(210)
    return S.whole(c, go())
def loads_updown(level):                                # up: over them and straight down; down: over its own end
    c = field(ground='lawn'); r = Rig(c, 88, 91, level, 'up'); B = BIGS[level - 1]
    def go():
        keys.say('LOOKING UP'); m = Mob(c, 118, 40, 'crab'); comes(m, r, 88, 47, 1.6); n = Mob(c, 40, 30, 'imp'); comes(n, r, 66, 44, 1.6); yield from r.stand(3, 'up'); yield from heave(r, (m, n), 88, B[3], 3, y=47); left(c, (m, n)); yield from r.b('wellchain_slam', 3, 2); yield from r.carry(5); r.load = 0; keys.stick(0, -1); yield from r.go(0, -51, run=True)
        m = Mob(c, 150, 84, 'imp'); comes(m, r, 88, 86, 2.6); n = Mob(c, 176, 80, 'crab'); comes(n, r, 118, 83, 2.2); keys.stick(0, 1); keys.say('AND DOWN'); yield from r.stand(2, 'down'); keys.stick(); yield from heave(r, (m, n), 88, B[0], 3, y=86); left(c, (m, n)); yield from r.b('wellchain_slam', 3, 5); yield from r.carry(6); yield from r.stand(1); yield from r.stand(210)
    return S.whole(c, go())
def loads_big(level):
    c = field(ground='sand'); r = Rig(c, 46, 74, level); o = Mob(c, 164, 74, 'butcher'); X = 104
    def go():
        keys.say('THE BIG ONE COMES'); yield from r.stand(3); comes(o, r, X, 74, 1.6); yield from heave(r, [o], X, BIGS[level - 1][3], 3); yield from r.b('wellchain_slam', 3, 1); yield from r.carry(5); o.lean = 0; o.stunned = 0; comes(o, r, r.h.x + 32, 74, 2.0); keys.say('IT STRIKES, HE STEPS BACK'); yield from until(lambda: o.x < r.h.x + 34, 18); o.way = None; o.show = 'wind'; yield from r.stand(5); keys.stick(-1); cue(c, 'big-foe-strikes'); later(c, 3, lambda: setattr(o, 'show', 'hit')); yield from r.go(-14, run=True, keep=True); keys.stick(); yield from r.stand(1); o.show = None
        keys.say('TWO LASHES, AND A SMALL ONE'); yield from lash(r, [o]); yield from lash(r, [o], True); o.way = None; yield from fish(r, [o], o.x, 74, SMALLS[level - 1][2]); yield from r.carry(4); o.lean = 0; keys.say(''); comes(o, r, r.h.x + 60, 74, 1.4); yield from heave(r, [o], r.h.x + 60, BIGS[level - 1][4], 3); felled(r, o, 1); yield from r.b('wellchain_slam', 3, 8); yield from r.carry(7); yield from r.stand(9); yield from r.stand(210)
    return S.whole(c, go())
def loads_fight(level):
    c = field(ground='beach'); r = Rig(c, 28, 75, level); X = 98; B, M = BIGS[level - 1], SMALLS[level - 1]; o = Mob(c, 270, 75, 'ogre')
    def go():
        keys.say(''); yield from r.stand(3); F = pair(c, r, 0, X, 26, 150, 1.7); keys.stick(1); yield from r.go(10, run=True); keys.stick(); yield from heave(r, F, X, B[3], 3); left(c, F); F = pair(c, r, 1, r.h.x + 48, 30, 190, 3.4); yield from r.carry(6)
        yield from until(lambda: F[0].x < r.h.x + 62, 24); keys.say('AND WHAT NOW'); yield from lash(r, F); yield from lash(r, F, True); F[0].way = None; yield from fish(r, F, r.h.x + 48, 75, M[2]); left(c, F, 34); comes(o, r, X, 75, 3.4); yield from r.carry(5); keys.say('')
        yield from heave(r, [o], X, B[1], 3); felled(r, o, 1); yield from r.b('wellchain_slam', 3, 8); yield from r.carry(8); yield from r.stand(10); yield from r.stand(230)
    return S.whole(c, go())
SCENES = dict(loads_heavy=charges('loads_heavy', (4, 1, 2)), loads_more=charges('loads_more', (5, 3, 0), (1, 2)), loads_light=loads_light, loads_updown=loads_updown, loads_big=loads_big, loads_fight=loads_fight); LEVELS = dict(loads_updown=(2,), loads_big=(2,), loads_fight=(3,))
if __name__ == '__main__':                              # the sheet of all things, 1x and 6x, unlabelled
    o = Image.new('RGB', (350, 3 * 48), (136, 196, 77)); P = {c: q[:3] for q, c in BACK.items()}
    for l in range(3):
        x = 4
        for T in BIGS[l] + SMALLS[l]:
            q = ink(_car() if T.name == 'car' else T.px); a, b = min(x_ for x_, _ in q), max(x_ for x_, _ in q); B = max(y for _, y in q)
            [o.putpixel((x + u - a, l * 48 + 44 - B + v), P[c]) for (u, v), c in q.items() if 0 <= l * 48 + 44 - B + v]; x += b - a + 4
    D = os.path.join(HERE, *['..'] * 4, 'agent/scratch/weapons/wellchain_loads'); s = Image.new('RGB', (350 * 6, 144 * 6 + 150), (20, 20, 24)); s.paste(o, (0, 2)); s.paste(o.resize((o.width * 6, o.height * 6), 0), (0, 150)); s.save(D + '/loads.png')
