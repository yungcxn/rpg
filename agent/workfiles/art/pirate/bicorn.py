# bicorn.py: the skull bicorn, the gunner: a broadside, b load and ram, c powder trail (plans/form-pirate.txt 2)
import contextlib, io
from moves import *
LEVELS = {**{f'{s}_big': (2,) for s in 'abc'}, **{f'{s}_fight': (3,) for s in 'abc'}}
class Gunner(Him):                                   # seen from the front and the back too, for a real turn on the spot
    view = None
    def cell(s):
        if not s.view: return super().cell()
        p = s.live(); return cell(s.view, s.look, s.hat, Pose(sink=p.sink, near=p.near, far=p.far, feet=p.feet, guns=p.guns, i=p.i))
def litter(c, act, power=1.8, n=11, way=0, up=1.9, rest=22):     # broken: the shell flies apart, little of it stays
    if act.hidden: return
    act.stunned = 0; shatter(c, act, n, power, None, up, rest, 3, way); c.burst('steel', act.x, act.y, act.high, 5, 2, lift=2.2, shape='shard', rest=16, streak=0, life=22); c.burst('ember', act.x, act.y, act.high, 7, 2.2, lift=1.5, life=14)
class Mob(Foe):                                      # comes at him, keeps its room, carries what powder was shaken over it; its last blow kills it there and then
    powder = 0; life = 2; hurt = 0; dying = 0; last = False; burns = 0; gap = 17
    def wreck(s, power=1.8, n=12, way=0): litter(s.c, s, power, n, way)
    def come(s, me, far=22, speed=.4): s.speed = speed; s.way = lambda: (me.x + (far if s.x > me.x else -far), me.y + (s.y0 - me.y) * .35); return s
    def to(s, x, y, speed=1): s.speed = speed; s.way = (x, y); return s
    def hit(s, *a, hurt=1, **k):
        if s.hidden or s.dying: return
        super().hit(*a, **k); s.hurt += hurt
        if s.last or s.hurt >= s.life and not s.big: s.dying = 3; s.blown = (s.vx > 0) - (s.vx < 0)
    def tick(s):
        super().tick(); s.burns -= 1
        if s.dying:
            s.dying -= 1
            if not s.dying: s.flash = 0; s.wreck(2.6 if s.big else 2, 17 if s.big else 11, s.blown * .8)
        if s.hidden or s.grip or s.lift > 0: return
        me = s.c.me; g = s.gap + 6 * s.big; d = s.x - me.x
        if me.solid and me.lift < 4 and abs(s.y - me.y) < 10 and abs(d) < g: s.x += (1 if d >= 0 else -1) * min(2.5, g - abs(d))
        for o in s.c.foes:
            d = s.x - o.x; m = (s.w + o.w) * .95
            if o is not s and not o.hidden and o.lift <= 0 and abs(o.y - s.y) < 9 and abs(d) < m: s.x += (.7 if d > 0 or d == 0 and id(s) > id(o) else -.7) * (.3 if s.big else 1)
    def cell(s):
        q = super().cell()
        if s.powder: q = Cell({(x, y): 'k' if v not in 'kW' and noise2(x // 2 + 40, y, 3) < .16 * s.powder + .06 else v for (x, y), v in q.px.items()}, q.glow)
        if s.burns > 0:
            z = min(1, s.burns / 9); px = {}
            for i, a in enumerate((-5, 3)): px.update({(x + a, y - s.high + 1): v for (x, y), v in flame_px((9, 12)[i] * z * (.8 + .4 * soft(i * 9, s.c.t, 3)), 2.4 * z + .2, s.c.t, i * 5).items()})
            q = Cell({**q.px, **ink(px)}, True)
        return q
def cast(level, foes, x, y, seed, weapon=None, reach=0, rest=None, ang=0):
    c = Stage(seed=seed + level); me = Gunner(c, x, y, 'bicorn', level, None, weapon, reach); me.rest = me.p = rest or P(near=(5, -8), feet=((4, 0), (-4, 0))); me.ang = me.restang = ang; fs = [Mob(c, *f) for f in foes]
    for f in fs: f.y0 = f.y
    return c, me, fs
def film(c, g, most=420):                            # as long as his script is, so nothing is cut off; what still runs beside it is named
    over = []; c.scripts = []; X = []
    def main(): yield from g; over.append(1)
    said = io.StringIO()
    with contextlib.redirect_stdout(said):
        c.run(main(), n=1)
        while not over and len(c.sc.frames) < most: c.run(*c.scripts, n=1); X.append(c.me.x)
    c.sc._close(); left = len(c.scripts); print(f'warning: {left} left at {len(c.sc.frames)}') if left or not over else None; os.environ.get('CHECK') and print(f'[{len(c.sc.frames)} f, he x {min(X):.0f} to {max(X):.0f}]'); return c.sc.frames
def then(n, fn, *a, **k): yield from wait(n); fn(*a, **k); yield
def wisp(c, x, y, up, n=3, size=3.4, vx=0, spread=4, ramp='Wyb', life=15):   # powder smoke: few, grey, soon torn
    for i in range(n): c.puff(x + random.uniform(-spread, spread), y, up + random.uniform(-2, 2), size * random.uniform(.7, 1.1), ramp, round(life * random.uniform(.8, 1.3)), vx=vx * random.uniform(.5, 1.2) + random.uniform(-.3, .3), vu=random.uniform(.25, .7), wait=i, grow=1.15)
def ball_px(r=3, hot=False):
    T = 'Wsor' if hot else 'Wybn'; return ink({(a, b): T[0] if (a, b) in ((-1, -1), (-1, -2), (-2, -1)) and r > 2 or (a, b) == (-1, -1) else T[1] if a + b < -1 else T[2] if a + b < 2 else T[3] for a in range(-r, r + 1) for b in range(-r, r + 1) if math.hypot(a, b) < r + .2})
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
def blaze(c, x, y, J, n, die, cool=.03, z=3):        # fire that grows out of the ground: tongues from one wide foot, torn on top, each lets go from its foot up
    t0 = c.t; r = random.randrange(99)
    def d(sc, t):
        k = t - t0; heat = {}
        if k > n: return
        for i, (dx, H, w, tip, late) in enumerate(J):
            g = k - late
            if g < 0: continue
            h = H * (.42, .8, 1.02, 1.08, 1.03)[min(4, g)] * (.94 + .12 * soft(i * 9 + r, k * .9, 2)); f = max(0, k - die - (i * 5 % 4)) / (n - die - 3); foot = h * f ** 1.2; W_ = w * (1 - .45 * f)
            for b in range(round(foot), round(h) + 1):
                q = b / h; e = W_ * max(0, 1 - q) ** .7 * (1 + .28 * math.sin(b * .33 - k * .9 + i * 2 + r)) + (w * .7 * max(0, 1 - q / .14) if not f else 0)
                if f: e *= min(1, (b - foot + 1) / max(3, (h - foot) * .4))
                o = dx + tip * q ** 1.4 + math.sin(b * .21 - k * .7 + i * 1.9) * 2.4 * q
                for a in range(math.floor(o - e - 2), math.ceil(o + e + 2) + 1):
                    j = abs(a - o) / max(.5, e) + (soft(a + r + i * 7, b * .8 - k * 3, r) - .5) * (.3 + .7 * q)
                    if j > 1 or q > .55 and soft(a * 1.1 + 3, b * .7 - k * 3, i + 4) < (q - .5) * .55: continue
                    m = (1 - j) * .95 + (.55 - q) * .42 - k * cool
                    if m > heat.get((a, -b), -9): heat[a, -b] = m
        low = [p[0] for p in heat if p[1] == 0]
        if low:                                      # its foot is round and ragged on the grass, never ruled off
            u, v = min(low), max(low); R = max(1, (v - u) / 2); [heat.setdefault((x, y), heat.get((x, 0), 0) - y * .12) for x in range(u, v + 1) for y in range(1, 6) if y <= R ** .5 * 1.1 * (1 - ((x - (u + v) / 2) / R) ** 2) ** .5 + (soft(x + r, k * .7, 4) - .5) * 2.4 and (x, 0) in heat]
        if heat: sc.put(Cell(ink({p: 'W' if m > .84 else 's' if m > .42 else 'o' if m > .04 else 'r' for p, m in heat.items()}), True), x, y + 2, shadow=False, z=z)
    c.each.append(d)
def crown(c, x, y, size=1.0, hot=False):             # earth thrown up as a crown of torn jets, each on its own arc, turf on their tips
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
        if px: sc.put(Cell(ink(px), hot), x, y + 1, shadow=False, z=2)
    c.each.append(d)
def coals(c, x, y, n=34, h=11):                      # a hot ball in the ground: it burns on
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k > n: return
        z = min(1, (n - k) / 14) * min(1, (k + 2) / 5)
        for i, (a, b) in enumerate(((-5, 0), (4, 1), (0, -1))): sc.put(Cell(ink(flame_px((h, h * .7, h * 1.3)[i] * z * (.75 + .4 * soft(i * 9, t, 3)), 2.3 * z + .3, t, i * 7)), True), x + a, y + b, shadow=False, z=0)
        if t % 5 == 0: c.rise_('ember', x, y, 6, 1, 6, .9, 16)
    c.each.append(d)
# a. his ship lies along the view's edge; a ball that strikes opens and lights a port, the heavy fires what is lit
def linstock(level):                                 # the gunner's pole: a fork and one match; a blade and a coil; horns, a rag, two matches
    L = (18, 20, 21)[level - 1]
    def draw(at, ang):
        def fn(u, v):
            if -7 <= u <= L - 4 and abs(v) <= .9: return ('W' if level > 1 and 5 < u < 10 and int(u) % 2 else 's') if int(u) in (-6, 5, 7, 9) and (level > 1 or u < 0) else 'o' if v < 0 else 'u'
            if L - 5 < u <= L - 3 and abs(v) < (2.6, 3.4, 4.6)[level - 1]: return 's'
            if L - 3 < u <= L and (1.4, 2.4, 3.4)[level - 1] < abs(v) < (2.7, 3.6, 4.8)[level - 1]: return 's' if level < 3 else 'W'
            if level > 1 and L - 3 < u < L + 5 and abs(v) < 1.5 * (L + 5 - u) / 7 + .3: return 'W' if v < 0 else 'y'
        px = ink(shape(fn, ang, (L + 6, 6), at)); a = math.radians(ang); t = draw.c.t
        if level == 3:
            for i in range(8):
                for j in range(3 - i // 4): px[round(at[0] + math.cos(a) * (L - 6) - i), round(at[1] + math.sin(a) * (L - 6) + j + i * .6 + math.sin(t * .4 - i * .8))] = 'r' if j else 'w'
        for d in ((0,), (3,), (-4, 4))[level - 1]:
            x, y = round(at[0] + math.cos(a) * L - math.sin(a) * d), round(at[1] + math.sin(a) * L + math.cos(a) * d); px.update({(x + p, y + q): v for (p, q), v in flame_px(4 + (t // 2 + d) % 3, 1.5, t // 2, d).items()}); px[x, y] = 'W'
        return px
    return draw, L
SKULL = {(x, y): v for y, r in enumerate(('.WWWW..', 'WWWWWW.', 'WkWWkW.', 'WkWWkWW', '.WWWWW.', '..WkWk.', '..W.W..')) for x, v in enumerate(r) if v != '.'}
@functools.lru_cache(maxsize=None)
def hull(ports):                                     # the ship from the side, bow to the right: one dark shape, its rail and torn cloth caught by light
    n = 30 + ports * 14; px = {}; deck = lambda x: -16 - 7 * max(0, (x - n * .74) / (n * .26)) ** 2 - 7 * max(0, (n * .17 - x) / (n * .17)) ** .6; keel = lambda x: 0 if x < n * .86 else -round(((x - n * .86) / (n * .14)) ** 1.7 * 18)
    masts = {3: ((.5, 19),), 5: ((.3, 20), (.68, 17)), 7: ((.2, 16), (.49, 23), (.77, 18))}[ports]
    for m, w in masts:
        x0 = round(n * m)
        for y in range(-70, -14): px[x0, y] = 'u'; px[x0 + 1, y] = 'k'
        for yy, ww, hh in ((-34, w, 15), (-52, w * .8, 14)):
            for a in range(-round(ww), round(ww) + 1): px[x0 + a, yy] = 'u'
            for a in range(-round(ww) + 1, round(ww)):
                l_ = hh - 5 * (a / ww) ** 2 - 5 * soft(a * 1.3 + x0, yy, 3) - (6 if noise2(a // 3, yy, x0) < .22 else 0)
                for b in range(1, round(l_)):
                    if noise2((a + 40) // 2, b // 3, x0 + yy) < .06: continue
                    f = (a * 3 // round(ww) + b // 6) % 3; px[x0 + a + round(math.sin(b * .22) * 2), yy + b] = 'y' if b < 2 or a < -ww + 3 else 'n' if (a + b // 4) % 6 == 0 else 'b'
        for a in range(0, 17): px.setdefault((x0 - a, -36 + a * 5 // 4), 'k'); px.setdefault((x0 + a, -36 + a * 5 // 4), 'k')
    for x in range(n):
        for y in range(round(deck(x)), keel(x) + 1):
            q = round(y - deck(x)); px[x, y] = 'y' if q == 0 else 'b' if q == 1 else 'k' if q == 2 or q % 4 == 2 and (x + q * 5) % 13 else 'n' if (x * 5 + q * 3) % 23 else 'b'
    for i in range(24): y = round(deck(n - 1) - i * .42); px[n - 3 + i, y] = 'b'; px[n - 3 + i, y + 1] = 'n'
    for a, b in ((0, 0), (1, 0), (0, 1), (1, 1), (0, 2), (1, 2)): px[a - 2, round(deck(0)) - 3 + b] = 's' if b else 'o'
    if ports == 7: px.update({(n - 3 + x, -21 + y): v for (x, y), v in ink(SKULL).items()})
    P_ = [(round(n * .17 + i * 13), -9) for i in range(ports)]; return ink(px), P_, n
class Ship:                                          # near 0: only her side shows at the edge; 1: she has come in and all of her stands there
    def __init__(s, c, ports, x): s.c, s.ports, s.x0, s.x, s.near, s.lit, s.shot, s.opened = c, ports, x, x, 0, 0, {}, {}; s.vx = 0; s.n = hull(ports)[2]; c.each.append(s.draw)
    @property
    def y(s): return lerp(12, 43, s.near) + math.sin(s.c.t * .07) * .9
    def port(s, i): return s.x + hull(s.ports)[1][i][0] + 2, s.y - 7
    def light(s, *_):
        if s.lit < s.ports: s.opened[s.lit] = s.c.t; s.lit += 1; x, y = s.port(s.lit - 1); s.c.burst('ember', x, y + 2, 1, 4, 1.4, 90, 120, lift=.4, life=10)
    def come(s, to, n=20, how='both', dx=0):
        a, x = s.near, s.x
        for i in range(n): k = EASE[how]((i + 1) / n); s.near = lerp(a, to, k); s.x = x + dx * k; yield
    def leave(s, n=18):                              # back to the edge, only her side shows again
        a, x = s.near, s.x
        for i in range(n): k = EASE['both']((i + 1) / n); s.near = a * (1 - k); s.x = lerp(x, s.x0, k); yield
    def draw(s, sc, t):
        s.x += s.vx; px, P_, n = hull(s.ports); X, Y = round(s.x), round(s.y); out_ = dict(px) if s.near > .05 else {p: v for p, v in px.items() if p[1] > -22}
        for i, (a, b) in enumerate(P_):
            on = i < s.lit or t - s.shot.get(i, -99) < 7; new = t - s.opened.get(i, -99); hot = t - s.shot.get(i, -99) < 3
            out_.update({(a + q, b + r): 'k' for q in range(-1, 6) for r in range(-1, 5)})
            if on: out_.update({(a + q, b + r): 'W' if hot or new < 4 or (r == 1 and q in (1, 2)) else 's' if (t // 3 + i) % 4 and r < 3 else 'o' for q in range(5) for r in range(4)}); out_.update({(a + q, b - 2): 'y' for q in range(-1, 6)}); out_.update({(a + q, 1 + r): 'o' for q in range(5) for r in range(1) if (q + t // 4) % 2})
        sc.flat(Cell({(a, b): 'g' for a in range(2, n) for b in range(-1, 6) if a < n * .88 - b * 3 + 5 * soft(a, b * 2, 3) and kept(a, b, 1.1 - b * .16)}), X, Y); sc.put(Cell(out_, True), X, Y, shadow=False, z=-6)
        for i in range(n // 9):                       # her sea: low torn bands of mist along the water line
            w = 8 + 6 * noise2(i, 1, 4); cx = (i * 9.4 + math.sin(t * .03 + i * 1.9) * 7) ; y0 = -1 + i * 5 % 4; q = {}
            for a in range(-round(w), round(w) + 1):
                h = 2.6 * (1 - (a / w) ** 2) * (.6 + .7 * soft(a + i * 9, t * .12, 2))
                for b in range(round(h) + (h > .7)): q[a, -b] = 'W' if b == round(h) else 'y'
            sc.put(Cell(q, True), X + cx, Y + y0, shadow=False, z=-4)
    def fire(s, i, aim=0):                            # a tongue out of the port down at the field, the hull rocks
        s.shot[i] = s.c.t; x, y = s.port(i); t0 = s.c.t; s.c.jolt = max(s.c.jolt, 2); a = 90 - max(-35, min(35, aim))
        def d(sc, t):
            k = t - t0
            if k > 3: return
            L = (11, 15, 10, 5)[k]; sc.put(Cell(ink(shape(lambda u, v: None if u < 0 or u > L or abs(v) > (3.6 - k * .5) * math.sin(min(1, u / L * 1.6 + .25) * 2.2) + .4 else 'W' if abs(v) < 1.3 and u < L * .7 else 's' if u < L * .8 else 'o', a, (L, 5))), True), x, s.y + 2, lift=s.y + 2 - y, shadow=False, z=1)
        s.c.each.append(d); wisp(s.c, x, s.y + 3, 5, 3, 3.2, 0, 3, 'Wyb', 14); s.c.burst('ember', x, s.y + 3, 4, 4, 2.2, a, 50, lift=.4, life=10)
def shell(c, x, y, src, kind='ball', size=1.0, on=None, n=11, back=None):    # a dark spot grows where it will strike, the shot comes down out of the port on an arc
    t0 = c.t; sx, sy = src
    def d(sc, t):
        k = t - t0
        if k < 0 or k > n: return
        q = k / n; r = 4 + 6 * size * q; sc.flat(Cell({(a, b): 'n' if q > .5 else 'g' for a in range(-round(r), round(r) + 1) for b in range(-5, 6) if math.hypot(a / r, b / (r * .42)) <= 1}), x, y)
        at = lambda q: (lerp(sx, x, q), lerp(sy, y, q), 26 * 4 * q * (1 - q) * .5)
        for i in range(1, 8):
            w = q - i * .028
            if w > 0: X, Y, U = at(w); m = 2 - i // 3; [sc.put(Cell({(a, b): ('Wsoor' if kind == 'hot' else 'Wyyyb')[min(4, i // 2)] for a in range(m) for b in range(m)}, True), X - m // 2, y + 1, lift=y - Y + U, shadow=False, z=3)]
        X, Y, U = at(q); sc.put(Cell(chain_px(k) if kind == 'chain' else ball_px(3 + (size > 1.1), kind == 'hot'), kind == 'hot'), X, y + 2, lift=y - Y + U, shadow=False, z=4)
        if k == n:
            c.stop = max(c.stop, 1 + (size > 1.1)); crown(c, x, y, size * (.8 if kind == 'chain' else 1), kind == 'hot'); got = near(c, x, y, 13 * size + 4, 11 * size)
            for f in got: (on or thrown)(f, x, y, size)
            if got and back: back()
            if kind == 'hot': coals(c, x, y + 1)
            if kind == 'chain': mow(c, x, y, 1, got, None if got else back)
    c.each.append(d)
def thrown(f, x, y, size=1.0, dead=False):
    m = f.c.me; w = m.f if abs(f.x - x) < 9 or abs(f.x - m.x) < 34 else 1 if f.x > x else -1; f.hit(2.4 * w * size, 0, 3.8 * size, 34, 13 * w, None, 1.3)
    if f.big: f.vx = 3.2 * w if abs(f.x - x) > 3 else 2.8; f.lean = .12 * w; f.c.go(then(12, setattr, f, 'lean', 0))
def mow(c, x, y, f_, had, back=None, far=46):       # two balls on a chain, still turning: over the grass at knee height
    had = {id(f) for f in had}; t0 = c.t
    def d(sc, t):
        k = t - t0
        if k > 13: return
        X = x + f_ * far * EASE['out']((k + 1) / 14)
        if k % 2 == 0: c.floor(Cell({(a, b): 'g' if (a + b) % 3 else 'w' for a in range(-3, 4) for b in range(-1, 2)}), X, y + 1); c.burst('turf', X, y, 3, 4, 1.8, lift=1.8, shape='leaf', rest=24, glow=False, life=20)
        for i in (1, 2): sc.put(Cell({p: 'y' for p in chain_px(k - i * .5, 8) if (p[0] + p[1]) % 2}, True), X - f_ * i * 4, y + 1, lift=5, shadow=False, z=2)
        sc.put(Cell(chain_px(k, 8)), X, y + 2, lift=5, shadow=False, z=3)
        for f in near(c, X, y, 11, 12):
            if id(f) not in had: had.add(id(f)); f.hit(2.2 * f_, 0, 2.2, 32, 15 * f_, 0, 1.3); c.stop = 1; back() if back and len(had) == 1 else 0
    c.each.append(d)
KIND = ('ball', 'chain', 'hot')
def jab(me, on=None, far=9):                                # he drives the match at the spot: the pole a pike
    yield from me.play(Key(P(sink=2, lean=-.2, near=(-8, -10), far=(6, -10), feet=((2, 0), (-7, 0)), elbow=-1), 5, -12, -2), Key(P(sink=3, lean=.36, near=(10, -10), far=(-8, -9), feet=((11, 0), (-9, 0))), 2, 4, far - 2, 'line')); on and on(); yield from me.play(Key(P(sink=3, lean=.34, near=(10, -9), far=(-8, -9), feet=((11, 0), (-9, 0))), 3, 6, 1))
def fling(me, on=None):                              # drawn back low through the grass or over the shoulder, then up: the match throws its fire on
    me.ang += 360 if me.ang < -20 else 0
    yield from me.play(Key(P(sink=3, lean=.18, near=(-7, -4), far=(7, -7), feet=((6, 0), (-7, 0)), elbow=-1), 6, 150, 0, 'both', True), Key(P(sink=0, lean=.1, near=(9, -15), far=(-6, -5), feet=((8, 0), (-6, -2)), tail=4), 3, -28, 4, 'line', True)); on and on(); yield from me.play(Key(P(sink=0, lean=-.04, near=(6, -18), far=(-6, -6), feet=((8, 0), (-6, -1))), 4, -52, 1))
def plant(me, on=None):                              # both hands, off the ground, the pole's foot driven into the turf
    up = P(sink=-1, lean=-.12, near=(5, -20), far=(9, -17), feet=((3, -2), (-5, -3)), tail=3, plait=2); yield from me.play(Key(P(sink=4, lean=.1, near=(3, -8), far=(8, -11), feet=((6, 0), (-6, 0))), 4, -86), Key(up, 4, -96, 4, 'out', lift=9), Key(up, 1, -96, 1, lift=9), Key(P(sink=4, lean=.16, near=(8, -9), far=(10, -13), feet=((9, 0), (-8, 0))), 2, -90, 3, 'line', lift=0))
    on and on(); X = me.x + 9 * me.f; me.c.thud(X, me.y + 1, 1); me.c.gouge(X, me.y + 1, 0, 8); me.c.stop = 2; yield from me.play(Key(P(sink=4, lean=.18, near=(8, -8), far=(10, -12), feet=((9, 0), (-8, 0))), 5, -88))
def ship_stage(level, foes, x=30, y=80):
    w, L = linstock(level); c, me, fs = cast(level, foes, x, y, 40, w, L, P(near=(5, -8), feet=((4, 0), (-4, 0))), -72); w.c = c; me.tone = ('s', 'o', 'r'); me.base = L - 2; n = (3, 5, 7)[level - 1]; return c, me, fs, Ship(c, n, (66, 38, 14)[level - 1])
def call(c, me, s, dx, kind='ball', size=1.0, dy=0, **k): i = min(s.ports - 1, max(0, s.lit)); s.fire(i); shell(c, me.x + dx * me.f, me.y + dy, s.port(i), kind, size, back=s.light, **k)
def poke(c, me, far=30):                             # what stands in the pole's way takes the pole itself
    for f in ahead(c, far): f.hit(2.6 * me.f, 0, 0, 18, 0, 0, .8, hurt=.4)
def call(c, me, s, dx, kind='ball', size=1.0, dy=0, n=11, **k):      # a ball at the place he points at; what walks there meets it
    i = min(s.ports - 1, max(0, s.lit)); s.fire(i); x = me.x + dx * me.f; go = lambda f: f.x + ((f.speed * n * f.f if f.way is not None and f.stunned <= 0 else 0) + f.vx * 4); q = min((f for f in c.foes if not f.hidden and not f.dying and abs(go(f) - x) < 22 and abs(f.y - me.y) < 11), key=lambda f: abs(go(f) - x), default=None)
    shell(c, go(q) - 2 * me.f if q else x, me.y + dy, s.port(i), kind, size, n=n, back=s.light, **k)
def walk_fire(c, me, s, level, first=50, step=23, last=None):        # the three blows, each a ball farther out
    yield from jab(me, lambda: (poke(c, me), call(c, me, s, first - 7))); yield from fling(me, lambda: call(c, me, s, first + step - 12))
    yield from plant(me, lambda: call(c, me, s, first + 2 * step - 20, KIND[level - 1], 1.25)); yield from me.settle(7)
def glass(at, ang): return ink(shape(lambda u, v: None if u < -1 or u > 10 or abs(v) > (1 if u < 4 else 1.5 if u < 8 else 2.1) else 's' if int(u) in (3, 7, 10) else 'o' if v < 0 else 'u', ang, (12, 4), at))
def spy(c, me, s, level, to, n=20, y=None, end=None): # he looks, a spot of light goes over the grass; let go, and it is struck
    X = [me.x + 34 * me.f, me.y if y is None else y]; stop = [None]; x0 = X[0]; me.offhand = glass; me.ang2 = -30
    def eye(sc, t):
        if stop[0] and t > stop[0]: return
        r = 13; q = {(a, b): 's' for a in range(-r, r + 1) for b in range(-6, 7) if math.hypot(a / r, b / 5.4) <= 1 and (a * 2 + b + t // 3) % 5 < 2}
        for a, b in ((-1, -1), (1, -1), (-1, 1), (1, 1)): q.update({(a * (r - i), b * 6): 'w' for i in range(5)}); q.update({(a * r, b * (6 - i)): 'w' for i in range(3)})
        sc.flat(Cell(q, True), X[0], X[1])
    look = P(sink=2, near=(-6, -7), far=(8, -15), feet=((6, 0), (-6, 0)), lean=.06); yield from me.play(Key(look, 6, -116, ang2=-3)); c.each.append(eye)
    for i in range(n): X[0] = lerp(x0, to() if callable(to) else to, EASE['both']((i + 1) / n)); yield
    me.offhand = None; stop[0] = c.t + 14 + 6 * level; yield from fling(me)
    for i in range(level):
        k = min(s.ports - 1, s.lit); s.fire(k); s.lit += end is not None and s.lit == 0; shell(c, X[0] + ((0, -15, 9)[i] if end is None else (-5, 6, 0)[i]), X[1] + (0, 3, -2)[i], s.port(k), KIND[i], (1.1, 1, 1.35)[i], back=s.light)
        if end and i == level - 1: c.go(then(9, end))
        yield from wait(5)
def a_light(level):
    c, me, (A, B, C), s = ship_stage(level, ((86, 80), (112, 77), (146, 83)), 34); A.come(me); B.come(me, speed=.3); C.come(me, 60, speed=.3); D = Mob(c, 204, 80); D.y0 = 80
    def run():
        yield from me.stand(8); yield from walk_fire(c, me, s, level); c.go(then(10 if level == 2 else 0, D.to, 122, 80, 2.4 if level == 2 else 1.5)); yield from me.stand(3); yield from spy(c, me, s, level, 122, y=81); yield from me.settle(9); yield from wait(6); yield from me.go(34 - me.x, 1.5, hold=P(near=(5, -14))); me.dir = 'right'; yield from me.settle(5); s.lit = 0; yield from me.stand(16)
    return film(c, run())
def volley(c, me, s, level, x0=54, x1=164, y=None):    # the tap: she comes in, all that is lit speaks from stern to bow
    n = s.lit; y = me.y if y is None else y; x0 = max(x0, me.x + 36); yield from me.play(Key(P(sink=0, lean=-.18, near=(2, -21), far=(-7, -7), feet=((4, 0), (-6, 0)), tail=2), 7, -94)); c.go(s.come(1, 14, 'both', 10 if level < 3 else 6)); 
    for i in range(5): me.p.tail = 2 + i % 4; yield
    yield from me.play(Key(P(sink=1, lean=-.24, near=(-4, -19), far=(6, -8), feet=((4, -1), (-6, 0))), 3, -130), Key(P(sink=3, lean=.34, near=(10, -12), far=(-8, -8), feet=((10, 0), (-8, 0))), 3, -2, 5, 'line', True)); poke(c, me); s.vx = .35
    for i in range(n):
        x = lerp(x0, x1, i / max(1, n - 1)); k = 'ball' if level == 1 else ('ball', 'chain')[i % 2] if level == 2 else ('hot' if i == n - 1 else KIND[i % 2]); q = min((f for f in c.foes if not f.hidden and not f.dying and abs(f.x + f.vx * 3 - x) < 15 and abs(f.y - y) < 10 and f.x - me.x > 26), key=lambda f: abs(f.x - x), default=None)
        x = q.x + q.vx * 3 if q else x; s.fire(i, (x - s.port(i)[0]) * .5); shell(c, x, y + (-3, 4)[i % 2], s.port(i), k, 1.35 if i == n - 1 else 1, n=9); yield from wait((6, 5, 4)[level - 1])
    yield from wait(8); s.vx = 0; s.lit = 0; c.go(s.leave())
def rolling(c, me, s, level, steps):                 # held: he gives ground with the match up, she keeps his pace, a gun every few steps at what follows him
    hold = P(sink=0, lean=.02, near=(4, -20), far=(-6, -7)); yield from me.play(Key(P(sink=0, lean=-.1, near=(4, -20), far=(-6, -7), feet=((4, 0), (-5, 0))), 6, -92)); c.go(s.come(1, 12)); s.vx = -.4
    for i in range(steps):
        k = s.lit - 1; s.fire(k, 0); s.lit = max(0, k); kind = 'hot' if level == 3 and i == steps - 1 else 'chain' if level > 1 and i % 2 else 'ball'; x = me.x + 54; q = min((f for f in c.foes if not f.hidden and not f.dying and abs(f.x - 6 - x) < 38), key=lambda f: f.x, default=None); shell(c, q.x - q.speed * 7 * (q.stunned <= 0) if q else x, q.y if q else me.y, s.port(k), kind, 1 + .3 * (kind == 'hot'), n=8); yield from me.go(-11, .9, hold=hold, turn=False)
    s.vx = 0; c.go(s.leave()); yield
def a_heavy(level):                                  # all lit but one: a ball that strikes lights the last, then the whole side; three new ones earned, and spent walking
    c, me, fs, s = ship_stage(level, ((90, 78), (112, 84), (142, 78)), 44); n = s.ports; s.lit = n - 1; [f.come(me, 24 + 20 * i, .34) for i, f in enumerate(fs)]; more = [Mob(c, 200 + 18 * i, 78 + 4 * (i % 2)) for i in range(3)]
    for f in more: f.y0 = f.y
    def run():
        yield from me.stand(5); yield from jab(me, lambda: (poke(c, me), call(c, me, s, 38))); yield from me.settle(4); yield from until(lambda: s.lit == n)
        yield from volley(c, me, s, level, 58, 146); [f.come(me, 40 + 19 * i, 3.4) for i, f in enumerate(more)]; yield from me.settle(4); yield from until(lambda: min(f.x for f in more) < me.x + 92); m = 1 + level if level < 3 else 3
        yield from jab(me, lambda: (poke(c, me), call(c, me, s, 44)), 4); yield from fling(me, lambda: call(c, me, s, 54))
        if m > 2: yield from plant(me, lambda: call(c, me, s, 60, 'chain', 1.1))
        yield from me.play(Key(me.rest, 7, -72)); yield from wait(5); m = s.lit; E = [Mob(c, 188 + 20 * i, 80 - 3 * i) for i in range(2)]
        for i, f in enumerate(E): f.y0 = f.y; f.come(me, 40, 1.8)
        for f in more: f.come(me, 34, .9)
        yield from rolling(c, me, s, level, m); yield from me.settle(5); yield from me.go(44 - me.x, 1.8, hold=P(near=(5, -14))); me.dir = 'right'; yield from me.settle(4); yield from me.stand(10)
    return film(c, run())
def a_big(level):                                    # each ball stops it a step and lights a port: three struck, three fire
    c, me, (G,), s = ship_stage(level, ((116, 80, True),), 44); G.come(me, 34, .5)
    def on(f, x, y, z): f.hit(6, stun=20, size=1.8); f.lean = .16; c.go(then(12, setattr, f, 'lean', 0)); c.burst('steel', f.x - 5, f.y + 1, 16, 6, 2.4, 0, 200, lift=2.4, shape='shard', rest=30, streak=0, life=30)
    def at(kind='ball', size=1.0): i = s.lit; s.fire(i); shell(c, G.x - 7, 80, s.port(i), kind, size, on, 9, s.light)
    def run():
        yield from me.stand(8); yield from jab(me, at, 5); yield from fling(me, at); yield from plant(me, lambda: at('chain', 1.2)); yield from me.settle(6); yield from until(lambda: s.lit == 3 and G.stunned < 4); yield from volley(c, me, s, level, G.x - 8, G.x + 8); G.stunned = 52; G.lean = .26; yield from me.settle(9); yield from me.go(44 - me.x, 1.5, hold=P(near=(5, -14))); me.dir = 'right'; yield from me.settle(5); yield from wait(8); G.lean = .1; yield from me.stand(16)
    return film(c, run())
def struck(me, foe, way=-1):                         # a blow taken: the foe throws itself at him, he goes back a step
    foe.way = None; x = foe.x
    for i in range(5): foe.x = lerp(x, me.x - way * 14, EASE['into']((i + 1) / 5)); foe.lift = (2, 4, 4, 2, 0)[i]; yield
    me.flash = 2; me.c.stop = 2; me.c.jolt = 3; me.c.burst('blood', me.x, me.y + 1, 12, 9, 2.4, 0 if way > 0 else 180, 90, lift=1.4); back = way * me.f; foe.vx = -way * 1.5
    yield from me.play(Key(P(sink=2, lean=.4 * back, near=(-6, -10), far=(6, -13), feet=((7, -2), (-3, 0)), hat=(0, -2), plait=4), 3, me.ang + 20, 7 * back, 'out'), Key(P(sink=3, lean=.2 * back, near=(3, -6), far=(7, -6), feet=((8, 0), (-7, 0))), 6, me.restang, 4 * back))
def a_fight(level):                                  # fire walked onto them, a blow taken, a ball more for the big one; all that struck speaks at once; then the glass
    c, me, (A, B, C, G), s = ship_stage(level, ((94, 80), (118, 76), (146, 84), (206, 80, True)), 48); D = Mob(c, -16, 82, dir='right'); D.y0 = 82; A.come(me, 26, .5); B.come(me, 44, .4); C.come(me, 60, .4); G.come(me, 58, .8)
    def run():
        yield from me.stand(6); D.come(me, 14, 1.35); yield from walk_fire(c, me, s, level, 48, 22); yield from struck(me, D, 1); me.dir = 'left'
        yield from fling(me, lambda: [f.hit(-3.6, 0, 3, 40, -12, -40, 1.4, hurt=2) for f in ahead(c, 30)]); yield from me.play(Key(me.rest, 3, -72)); me.dir = 'right'; yield from me.dash(44 - me.x, 7); me.dir = 'right'
        yield from volley(c, me, s, level, 84, 146); yield from me.settle(7); G.come(me, 60, .5)
        def end(): G.last = True; c.jolt = 6
        yield from spy(c, me, s, level, lambda: G.x - 3, 10, 81, end); yield from me.settle(8); yield from me.go(48 - me.x, 1.8, hold=P(near=(5, -14))); me.dir = 'right'; yield from me.settle(5); s.lit = 0; yield from me.stand(12)
    return film(c, run())
# b. the deck gun under his arm: three bands on the barrel, one a load; what is rammed in comes out at once and throws him as far
BAND = {1: 'WWy', 2: 'yyb', 3: 'rrw'}                # ball snow, chain sky, grape blood red
class Gun:
    def __init__(s, me, level): s.me, s.level, s.load, s.new, s.glow, s.at_mouth, s.L = me, level, 0, -9, 0, None, (16, 18, 20)[level - 1]; me.weapon, me.reach_, me.base = s.draw, s.L, 10
    def draw(s, at, ang):
        L = s.L; t = s.me.c.t; lv = s.level
        def fn(u, v):
            if -8 < u <= -5: return ('s' if v < 0 else 'o') if abs(v) < (2.2 if u < -6 else 1.2) else None
            if u < -5 or u > L: return
            w = 4.2 - .06 * (u + 5) + (0 if u < L - 4 else (1, 2, 2.4)[lv - 1] * (u - L + 4) / 4); b = next((i for i in (1, 2, 3) if 5 * i - 3.4 <= u < 5 * i + .2), 0)
            if lv == 3 and u > L - 6 and abs(v) < 1.1: return 'k' if u > L - 4 else None
            if abs(v) > w + (.7 if b and b <= lv else 0): return
            if b and b <= lv: return ('W' if t - s.new < 4 and b == s.load or s.glow and (t // 2 + b) % 2 else BAND[b][0 if v < -1 else 1 if v < 1.3 else 2]) if b <= s.load else 'u' if v < 1 else 'w'
            return 'W' if v < -w + 1.2 and int(u) % 7 in (1, 2) else 's' if v < -w + 2.3 or u > L - 1.4 and v < 2 else 'o' if v < 1.5 else 'u'
        px = shape(fn, ang, (L + 4, 6), at); a = math.radians(ang); at_ = lambda u, v: (round(at[0] + math.cos(a) * u - math.sin(a) * v), round(at[1] + math.sin(a) * u + math.cos(a) * v))
        if lv > 1: px.update({at_(u, -5.8 if 1 < u < 5 else -4.9): 'u' for u in range(0, 7)})
        if lv == 3: px.update({at_(L - 5, -3.6): 'k', at_(L - 4, -3.6): 'k', at_(L, -1.6): 'W', at_(L, 1.6): 'W', at_(L - 2, -1.6): 'W', at_(L - 2, 1.6): 'W', at_(L - 4, 1.6): 'W', at_(L - 4, -1.6): 'W', at_(L - 7, -5.2): 's', at_(L - 8, -6): 's'})
        px = ink(px)
        if s.load: x, y = at_(-4, -4.8); px.update({(x + p, y + q): v for (p, q), v in flame_px(1 + s.load + s.glow * 2 + t // 2 % 2, 1.2, t // 2, 3).items()})
        if s.at_mouth: x, y = at_(L + s.at_mouth[1], 0); under = {(x + p, y + q): v for (p, q), v in s.at_mouth[0].items()}; px = {**under, **px} if s.at_mouth[1] < 1 else {**px, **under}
        return px
def grape_px(): return ink({p: 'sor'[(p[0] + p[1] + 9) % 3] for p in ((-2, 0), (0, 0), (2, 0), (-1, -2), (1, -2), (-1, 2), (1, 2), (-1, -1), (1, 1), (0, 1), (0, -1))})
LOAD = {1: ball_px(3), 2: chain_px(0, 4), 3: grape_px()}
CARRY = P(sink=1, lean=-.03, near=(5, -5), far=(11, -8), feet=((5, 0), (-5, 0)))
def gun_stage(level, foes, x=50): c, me, fs = cast(level, foes, x, 74, 60, None, 0, CARRY, -10); g = Gun(me, level); me.tone = ('W', 's', 'o'); return c, me, fs, g
def ram(c, me, g, quick=1):                          # the load out of his coat and up to the mouth, dropped in, one long push of the rod: its band lights
    k = g.load + 1; up = P(sink=2, lean=-.08, near=(8, -4), far=(-4, -6), feet=((6, 0), (-5, 0))); it = LOAD[k]; me.offhand = lambda at, a: {(x + at[0] + 2, y + at[1] - 2): v for (x, y), v in it.items()}
    yield from me.play(Key(up, 4 if quick == 1 else 2, -64), Key(P(sink=1, lean=-.02, near=(8, -4), far=(12, -19), feet=((6, 0), (-5, 0))), 4 if quick == 1 else 3, -64, how='both')); me.offhand = None
    for d in (5, 2, -2): g.at_mouth = (it, d); yield
    g.at_mouth = None; a = math.radians(-64); rod = lambda d: lambda m: ink({(round(m.hand()[0] + math.cos(a) * q), round(m.hand()[1] + math.sin(a) * q)): 'u' if q < g.L + d - 2 else 's' for q in range(g.L + 1, g.L + 1 + d)})
    for d in (10, 9, 5, 2): me.over = [rod(d)]; me.p = P(sink=2 + (d < 6) * 2, lean=.02 + (d < 6) * .1, near=(8, -4), far=(12, -10 - d), feet=((6, 0), (-5, 0)), hat=(0, -(d == 5))); yield
    me.over = []; g.load = k; g.new = c.t; c.jolt = 2; X, Y, U = me.world(me.tip(5 * k - 2)); c.burst('spark', X, Y + 1, U, 5, 1.5, lift=.8, life=9); c.dust(me.x - 5, me.y, 4, -1); yield; yield
class Fly:                                           # a ball goes through all, a chain mows on its turn, grape is a short fan
    def __init__(s, c, x, y, up, kind, f_, v, far, power, vy=0): s.c, s.x, s.y, s.up, s.kind, s.f, s.v, s.left, s.power, s.vy, s.t, s.had = c, x, y, up, kind, f_, v, far, power, vy, 0, set(); s.long = random.randrange(5, 10); c.each.append(s.draw)
    def draw(s, sc, t):
        if s.left <= 0: return
        s.t += 1; s.x += s.v * s.f; s.y += s.vy; s.left -= s.v
        if s.kind == 'grape': sc.put(Cell(ink({(round(-s.f * i), round(-i * s.vy / s.v)): 'Wsoor'[min(4, i * 5 // s.long)] for i in range(s.long)} | {(0, 1): 's', (-s.f, 1): 'o'}), True), s.x, s.y + 1, lift=s.up, shadow=False, z=3)
        else:
            if s.kind == 'ball': [sc.put(Cell({(0, b): 'WWyybb'[i] for b in range(-2 + i // 2, 3 - i // 2)}, True), s.x - (i + 1) * 3 * s.f, s.y + 1, lift=s.up, shadow=False, z=2) for i in range(6)]
            else: [sc.put(Cell({p: 'y' for p in chain_px(s.t - i * .5, 8) if (p[0] + p[1]) % 2}, True), s.x - i * 4 * s.f, s.y + 1, lift=s.up, shadow=False, z=2) for i in (1, 2)]
            sc.put(Cell(ball_px(3) if s.kind == 'ball' else chain_px(s.t, 8)), s.x, s.y + 1, lift=s.up, z=4)
            if s.t % 2: s.c.burst('turf', s.x, s.y, 1, 2, 1.4, lift=1.4, shape='leaf', rest=16, glow=False, life=16)
        for f in near(s.c, s.x, s.y, 8 if s.kind != 'chain' else 12, {'ball': 8, 'chain': 15, 'grape': 6}[s.kind]):
            if id(f) in s.had: continue
            s.had.add(id(f)); w = s.f
            if s.kind == 'grape': f.hit(1.4 * w, s.vy * .3, .9, 20, 0, None, .6, False, hurt=.5); s.left = 0 if f.big else s.left; continue
            f.hit(s.power * w, 0, 3 if s.kind == 'ball' else 2.2, 32, 14 * w, None, 1.4, hurt=1.2 if s.kind == 'ball' else 1); s.c.stop = max(s.c.stop, 1); s.c.jolt = 3
            if f.big: s.left = 0 if s.kind == 'ball' else s.left; f.lean = .1 * w; s.c.burst('steel', f.x - 5 * w, f.y + 1, 16, 8, 2.4, 0 if w < 0 else 180, 200, lift=2.4, shape='shard', rest=40, streak=0, life=30)
def blast(c, x, y, up, f_, size, ang=0):             # out of the mouth: a long torn tongue, two short ones aside, gone in five frames; little smoke
    t0 = c.t; r = random.randrange(99); c.lit(x + 14 * f_, y, 22 * size, 4)
    def d(sc, t):
        k = t - t0
        if k > 4: return
        L = (17, 25, 21, 14, 7)[k] * size; W = (4.5, 6, 5, 3.2, 1.6)[k] * size; px = {}
        def fl(u, v):
            u0 = (0, 0, 4, 9, 14)[k] * size * .8
            if not u0 <= u <= L + u0: return
            q = (u - u0) / L; j = abs(v) / max(.1, W * math.sin(min(1, q * 1.5 + .2) * math.pi * .66) * (1 - q * .5)) + (soft(int(u * 1.3) + r, int(v * 1.6) + k * 9, r) - .42) * 1.1 * q
            return None if j > 1 else 'W' if j < .5 and q < .7 and k < 3 else 's' if j < .75 else 'o' if k < 4 else 'r'
        for a, m in ((0, 1), (58, .42), (-58, .42)):
            if m == 1 or k < 3: px.update({p: v for p, v in shape(lambda u, v: fl(u / m, v / m), ang + a, (L * 1.8 * m, W)).items() if p not in px or m == 1})
        sc.put(Cell({(a * f_, b): v for (a, b), v in ink(px).items()}, True), x, y + 1, lift=up, shadow=False, z=5)
    c.each.append(d); c.burst('ember', x, y, up, round(8 * size), 3.6, ang if f_ > 0 else 180 - ang, 46, lift=.9, life=14)
    for i in range(round(4 * size)): c.puff(x + f_ * (6 + 7 * i), y, up + (-4, 5, 0)[i % 3], 3.6 * size ** .5, 'Wyb', 15, vx=f_ * 1.1, vu=(-.1, .6, .3)[i % 3], wait=3 + i, grow=1.1, z=0)
LOW = P(sink=4, lean=.08, near=(6, -5), far=(12, -7), feet=((10, 0), (-9, 0)))
def shoot(c, me, g, back=None, braced=False):        # all of it at once; braced it goes far and straight and he holds
    n = g.load; X, Y, U = me.world(me.tip()); size = (.6, .85, 1.15, 1.5)[n]; blast(c, X, Y, U, me.f, size * (.9 if braced else 1)); c.jolt = 2 + 2 * n; c.stop = 1 + (n > 1) + (n > 2); far = 170 if braced else 90
    if n: Fly(c, X, me.y, U, 'ball', me.f, 9 if braced else 7, far, 4.5)
    if n > 1: Fly(c, X - 3 * me.f, me.y + 2, max(4, U - 3), 'chain', me.f, 6, far * .8, 3)
    if n > 2: [Fly(c, X + me.f * (2 - abs(i) * 3), me.y, U, 'grape', me.f, 9 - abs(i) * .8 - (i % 2) * .7, (80 if not braced else 116) - abs(i) * 7, 1, i * (.62 if not braced else .3) + random.uniform(-.2, .2)) for i in (0, -1, 1, -2, 2, -3, 3)]
    g.load = 0; back = (0, 10, 24, 42)[n] if back is None else back; f0 = me.x
    if braced: yield from me.play(Key(P(sink=5, lean=-.08, near=(2, -6), far=(8, -9), feet=((9, 0), (-10, 0)), hat=(0, -1), plait=3), 2, -13, -2, 'line'), Key(LOW, 9, -8)); return
    air = P(sink=0, lean=-.42, near=(1, -10), far=(7, -15), feet=((10, -4), (2, -1)), hat=(1, -3), tail=0, plait=6)
    yield from me.play(Key(air if n > 1 else P(sink=2, lean=-.24, near=(1, -8), far=(8, -11), feet=((8, -1), (-6, 0)), plait=3), 2 + 2 * (n > 1), -38, -back * .45, 'line', lift=(0, 0, 4, 9)[n]), Key(P(sink=4, lean=.26, near=(5, -5), far=(11, -7), feet=((10, 0), (-7, 0)), hat=(0, -1)), 5 + n * 2, -2, -back * .55, 'out', lift=0))
    c.dust(me.x + 7 * me.f, me.y, 5 + n, me.f); [c.gouge(lerp(me.x, f0, .3) + (i * 7 - 3) * me.f, me.y + i * 2 - 1, 0, 8 + round(back * .4)) for i in range(2) if n > 1]
def club(c, me, power=2.8, cut=8, far=27, up=0): 
    got = ahead(c, far); [f.hit(power * me.f, 0, up, 24, 8 * me.f if up else 0, cut, 1, hurt=.7) for f in got]; me.c.stop = 2 if got else 0; me.c.jolt = 2 if got else 0; return got
def across(c, me, **k): yield from me.play(Key(P(sink=2, lean=-.24, near=(-7, -9), far=(-1, -13), feet=((2, 0), (-8, 0)), plait=-2), 6, -128, -2), Key(P(sink=3, lean=.3, near=(6, -7), far=(10, -8), feet=((10, 0), (-9, 0)), plait=4), 3, 12, 8, 'line', True)); club(c, me, **k); yield from me.play(Key(P(sink=3, lean=.26, near=(5, -6), far=(9, -6), feet=((10, 0), (-9, 0))), 4, 22, 1))
def heave(c, me, **k): yield from me.play(Key(P(sink=4, lean=.22, near=(-2, -3), far=(5, -4), feet=((8, 0), (-8, 0))), 5, 42, 0), Key(P(sink=0, lean=-.1, near=(6, -12), far=(9, -17), feet=((9, 0), (-6, -2)), plait=3), 3, -66, 5, 'line', True)); club(c, me, **{'cut': -50, 'up': 2.6, **k}); yield from me.play(Key(P(sink=0, lean=-.16, near=(5, -12), far=(7, -18), feet=((9, 0), (-6, 0))), 4, -84, 1))
def stamp(c, me, g, n):                              # the breech into the turf: the ground jumps, and what lay in his coat slides home
    yield from me.play(Key(P(sink=-1, lean=-.06, near=(6, -13), far=(8, -21), feet=((5, -3), (-5, -2)), hat=(0, 0)), 4, -90, 2, 'out', lift=7), Key(P(sink=5, lean=.14, near=(8, -6), far=(9, -14), feet=((10, 0), (-9, 0)), hat=(0, -3)), 2, -90, 3, 'into', lift=0)); X = me.x + 9 * me.f; c.thud(X, me.y + 1, 1.3); c.gouge(X, me.y + 1, 0, 10); c.stop = 2; g.load = n; g.new = c.t
    for f in ahead(c, 40): f.hit(1.4 * me.f, 0, 2.4, 28, 0, None, .8, hurt=.3)
    yield from me.play(Key(P(sink=5, lean=.16, near=(8, -5), far=(9, -13), feet=((10, 0), (-9, 0))), 6, -88))
def levelled(me, n=5): yield from me.play(Key(LOW, n, 2, how='both'), Key(P(sink=4, lean=.1, near=(6, -5), far=(12, -7), feet=((10, 0), (-9, 0))), 2, 0))
def b_light(level):                                  # empty: two blows and the stamp that seats a load; then all of it, then once more braced
    c, me, fs, g = gun_stage(level, ((84, 74), (122, 70), (152, 78)), 52); fs[0].come(me, 20, .5); [f.come(me, 30, .22) for f in fs[1:]]; more = Mob(c, 200, 74); more.y0 = 74
    def run():
        yield from me.stand(9); yield from across(c, me); yield from heave(c, me); yield from stamp(c, me, g, level); yield from levelled(me); yield from shoot(c, me, g); more.come(me, 50, .9); yield from me.settle(8); yield from me.stand(8)
        yield from stamp(c, me, g, level); yield from levelled(me, 6)
        for i in range(10): me.p.lean = .1 + .02 * (i % 4 < 2); yield
        yield from shoot(c, me, g, braced=True); yield from me.settle(9); yield from me.stand(20)
    return film(c, run())
def b_heavy(level):                                  # ram, ram, ram, fire; then the stamp fills it again and it is held on past full, the mouth in the turf
    c, me, fs, g = gun_stage(level, ((116, 71), (134, 79), (154, 73)), 74 + 6 * level); x0 = me.x; [f.come(me, 40, .16) for f in fs]; fs[1].life = 3; more = []
    def next_():
        for i, (x, y, d) in enumerate(((-14, 70, 'right'), (188, 71, 'left'), (206, 80, 'left'))): f = Mob(c, x, y, dir=d); f.y0 = y; f.come(me, 21 + 7 * i, (2, 2.6, 2.8)[i]); more.append(f)
    def run():
        yield from me.stand(5)
        for k in range(level): yield from ram(c, me, g, 1 if k == 0 else 2)
        yield from levelled(me, 4); yield from shoot(c, me, g); [f.to(230, f.y, 1.4) for f in fs]; yield from me.settle(4); next_(); yield from me.go(78 - me.x, 2.2, True, CARRY); me.dir = 'right'; yield from me.settle(3); yield from until(lambda: more[1].x - me.x < 74)
        yield from stamp(c, me, g, level); yield from burst(c, me, g, level); yield from me.settle(7); yield from me.go(x0 - me.x, 1.8, False, CARRY); me.dir = 'right'; yield from me.settle(3); yield from me.stand(15)
    return film(c, run())
def burst(c, me, g, level, fuse=None):
    down = P(sink=4, lean=.2, near=(4, -13), far=(8, -8), feet=((9, 0), (-8, 0))); yield from me.play(Key(P(sink=0, lean=-.1, near=(2, -16), far=(7, -14), feet=((5, 0), (-6, 0))), 5, -30), Key(down, 3, 84, how='into')); c.thud(me.x + 7 * me.f, me.y + 2, .6); me.tremble = 1; g.glow = 1
    for i in range(fuse or 10 + 2 * level): me.p.sink = 4 + (i // 3) % 2; X = me.x + 6 * me.f; c.burst('ember', X, me.y + 3, 1, 1 + level, 2 + i * .08, None, 360, lift=1.4, life=11) if i % 2 else None; yield
    me.tremble = 0; g.glow = 0; g.load = 0; H = (15, 26, 38)[level - 1]; R = (.8, 1.05, 1.3)[level - 1]; c.flash = 1 if level == 3 else 0; c.stop = 3; c.jolt = 6; under(c, me.x, me.y + 2, R, level); x0, y0 = me.x, me.y
    for f in list(c.foes):
        if not f.hidden and math.hypot(f.x - x0, (f.y - y0) * 1.6) < 44 * R + 6: w = 1 if f.x > x0 else -1; f.hit(3.6 * w, 0, 3.8, 34, 14 * w, None, 1.4, hurt=2 if abs(f.x - x0) < 27 * R else 1)
    tuck = P(sink=1, lean=.1, near=(5, -12), far=(8, -8), feet=((6, -5), (-4, -6)), hat=(0, -2), tail=4, plait=5); yield from me.play(Key(tuck, 5 + 2 * level, 70, 0, 'out', lift=H), Key(P(sink=0, lean=.05, near=(4, -15), far=(8, -14), feet=((5, -3), (-4, -2)), hat=(0, 3), plait=-3), 3 + 2 * level, 30, -2, 'into', lift=0))
    c.thud(me.x, me.y, .8 + .3 * level); yield from me.play(Key(P(sink=6, lean=.2, near=(5, -5), far=(9, -4), feet=((10, 0), (-8, 0)), hat=(0, -3)), 2, 16), Key(P(sink=5, lean=.2, near=(5, -5), far=(9, -4), feet=((10, 0), (-8, 0))), 9, 18))
def under(c, x, y, R, level):                        # it runs out under his boots, flat over the grass: torn tongues, then a rim of turf; chain and grape ride it
    t0 = c.t; c.scorch(x, y, 17 * R); c.lit(x, y, 56 * R, 6)
    def d(sc, t):
        k = t - t0
        if k > 10: return
        r1 = (12, 24, 33, 39, 43, 45, 46, 47, 47, 47, 47)[k] * R; r0 = r1 * (0, .12, .3, .48, .62, .72, .8, .85, .9, .93, .96)[k]; px = {}
        for a in range(-round(r1) - 8, round(r1) + 9):
            for b in range(-round(r1 * .5) - 5, round(r1 * .5) + 5):
                e = math.hypot(a, b * 2.1); th = math.atan2(b * 2.1, a); w = 1 + .2 * math.sin(th * 11 + 1) * math.sin(th * 5) + (soft(a, b, 4) - .5) * .25
                if r0 * w < e < r1 * w: q = (e - r0 * w) / max(1, (r1 - r0) * w); px[a, b] = 'W' if q > .3 and k < 2 or q > .7 and k < 4 else 's' if q > .45 and k < 7 else 'o' if q > .2 else 'r'
        sc.flat(Cell({p: v if k < 7 or kept(*p, 1.6 - k * .12) else 'g' for p, v in ink(px).items()}, True), x, y)
        for i in range(8 + 3 * level):                # tongues that stand on the rim, the near ones lower than his boots
            th = i / (8 + 3 * level) * math.tau + .2; h = (6, 13, 16, 15, 12, 9, 6, 4, 2, 0, 0)[k] * R ** .5 * (1 if math.sin(th) < .2 else .6)
            if h > 2: sc.put(Cell(ink(flame_px(h, 3.2 * R ** .5, t, i * 3)), True), x + math.cos(th) * r1 * .95, y + math.sin(th) * r1 * .46, shadow=False, z=0)
        if level > 1:
            for i in range(3): th = k * .33 + i * math.tau / 3; X, Y = x + math.cos(th) * (r1 + 5), y + math.sin(th) * (r1 + 5) * .47; sc.put(Cell(chain_px(k + i, 6)), X, Y, lift=5, z=1); c.burst('turf', X, Y, 2, 2, 1.4, lift=1.6, shape='leaf', rest=20, glow=False, life=18)
        if level > 2 and k == 1: [c.bit(x + math.cos(i * .33) * 20, y + math.sin(i * .33) * 9, 6, math.cos(i * .33) * 5.5, math.sin(i * .33) * 2.6, 1.4, .12, 20, 'Wsor', streak=7) for i in range(19)]
    c.each.append(d); c.burst('dirt', x, y, 3, round(16 * R), 3.4, lift=2.4, shape='chip', rest=40, glow=False, life=30); c.burst('turf', x, y, 3, round(14 * R), 3.8, lift=2.2, shape='leaf', rest=30, glow=False, life=30)
def b_big(level):                                    # a single load stops it a step, two loads break its stand; then the gun itself
    c, me, (G,), g = gun_stage(level, ((124, 74, True),), 70); G.come(me, 42, .5)
    def run():
        yield from me.stand(5); yield from ram(c, me, g); yield from levelled(me, 4); yield from shoot(c, me, g); yield from me.settle(4); yield from ram(c, me, g); yield from ram(c, me, g, 2); yield from levelled(me, 4); yield from shoot(c, me, g); G.lean = .22; G.stunned = 90; G.shake = 1
        yield from me.settle(4); yield from me.go(G.x - me.x - 34, 3.2, True, CARRY); G.shake = 0; yield from across(c, me, power=5); G.lean = .3; yield from heave(c, me, power=6); G.stunned = 60; G.lean = .36; yield from me.settle(7); G.way = None; yield from me.go(70 - me.x, 1.7, False, CARRY); me.dir = 'right'; G.lean = .1; yield from me.settle(4); yield from me.stand(15)
    return film(c, run())
def b_fight(level):                                  # a heave and the stamp, a shot; a blow taken, one given; a run, three loads, and the burst with all of them round him
    c, me, (A, B, C, G), g = gun_stage(level, ((96, 74), (130, 69), (148, 80), (206, 74, True)), 68); D = Mob(c, -22, 74, dir='right'); D.y0 = 74; A.come(me, 22, .4); B.come(me, 40, .25); C.come(me, 56, .25); G.come(me, 70, .5)
    def run():
        yield from me.stand(5); yield from heave(c, me); D.come(me, 14, 1.5); yield from stamp(c, me, g, 2); yield from levelled(me, 3); yield from shoot(c, me, g, 12); yield from struck(me, D, 1); me.dir = 'left'; D.last = True; yield from across(c, me); me.dir = 'right'; yield from me.dash(74 - me.x, 5); me.dir = 'right'
        E = [Mob(c, 196, 80), Mob(c, -14, 79, dir='right'), Mob(c, -34, 68, dir='right')]; G.come(me, 30, 1)
        for i, f in enumerate(E): f.y0 = f.y; f.come(me, (30, 24, 38)[i], 2)
        yield from stamp(c, me, g, 2); yield from ram(c, me, g, 2); yield from burst(c, me, g, 3, 8); G.lean = .3; G.stunned = 80; yield from me.go(max(4, G.x - me.x - 34), 3.2, True, CARRY); G.last = True; yield from across(c, me, power=8); c.jolt = 6; yield from me.settle(5); yield from me.go(68 - me.x, 2.8, True, CARRY); me.dir = 'right'; yield from me.settle(3); yield from me.stand(11)
    return film(c, run())
# c. a keg on its rope: what it strikes is black with powder, what he pours stays; one spark runs all of it
def barrel(w, h, tones='soouw', skull=False, spikes=False):      # standing: bulged staves, two bent hoops, the round lid seen from above
    px = {}; e = max(1, round(w * .36))
    for y in range(-h, 1):
        q = (y + h) / h; b = w * (.76 + .26 * math.sin(math.pi * q))
        for x in range(-round(b), round(b) + 1):
            bow = round((1 - (x / b) ** 2) * e); yy = y - e + bow; hoop = abs(q - .24) * h < 1 or abs(q - .8) * h < 1; k = min(len(tones) - 1, int((x / b + 1) / 2 * len(tones)))
            px[x, yy] = ('W' if x < -b * .2 else 'y' if x < b * .4 else 'b') if hoop else 'w' if (x + 40) % 4 == 3 and abs(x) < b - 1 and tones[k] != 'k' else tones[k]
            if hoop and spikes and abs(x) == round(b): px[x + (1 if x > 0 else -1), yy] = 'W'
    for x in range(-w, w + 1):
        for y in range(-e, e + 1):
            if (x / (w * .8)) ** 2 + (y / (e + .4)) ** 2 <= 1: px[x, y - h - e // 2] = 'u' if (x + 40) % 3 == 0 else 'o' if y < e else 's'
    px[0, -h - e // 2] = 'k'; px[1, -h - e // 2] = 'k'
    if skull: px.update({(x - 3, y - round(h * .52) - 4): v for (x, y), v in SKULL.items()})
    return ink(px)
KEG = {1: barrel(4, 8), 2: barrel(4, 9, spikes=True), 3: barrel(5, 9, 'bnnkk', True)}; GREAT = barrel(8, 17, 'bnnkk', True)
def flail(me, level):                                # the keg he fights with: under his hand at rest, out on its rope in a blow
    base = {(x, y): v for (x, y), v in KEG[level].items()}; top = min(y for _, y in base)
    def draw(at, ang):
        a = math.radians(ang); r = me.rope; turned = rot(Cell({(x, y - top): v for (x, y), v in base.items()}), ang - 90).px if abs(ang - 90) > 8 else {(x, y - top): v for (x, y), v in base.items()}
        rope = {(round(at[0] + math.cos(a) * i), round(at[1] + math.sin(a) * i)): 's' if i % 3 else 'u' for i in range(round(r) + 1)}; dx, dy = at[0] + math.cos(a) * r, at[1] + math.sin(a) * r
        return {**ink(rope), **{(round(x + dx), round(y + dy)): v for (x, y), v in turned.items()}}
    return draw
class Powder:                                        # grains on the grass; fire goes from grain to grain, so it takes every branch and runs both ways round a ring
    def __init__(s, c): s.c, s.pts, s.last, s.near, s.ring, s.shut, s.high = c, [], {}, 5, None, None, 1; c.each.append(s.draw)
    def pour(s, x, y, who=0):
        a = s.last.get(who)
        if a and math.hypot(x - a[0], y - a[1]) < 1.3: return
        n = 1 if not a or math.hypot(x - a[0], y - a[1]) > 20 else max(1, round(math.hypot(x - a[0], y - a[1]) / 1.5)); [s.pts.append([lerp(a[0], x, (i + 1) / n) if n > 1 else x, lerp(a[1], y, (i + 1) / n) if n > 1 else y, None]) for i in range(n)]; s.last[who] = (x, y)
    def flare(s, high):                               # the ring is shut: all of it goes up once more, together
        s.high = high; [p.__setitem__(2, s.c.t + 1) for p in s.ring]
        for f in s.c.foes: f.flash = min(f.flash, -10)
    def light(s, x, y): p = min((p for p in s.pts if p[2] is None), key=lambda p: math.hypot(p[0] - x, p[1] - y), default=None); p and p.__setitem__(2, s.c.t)
    def draw(s, sc, t):
        front = [p for p in s.pts if p[2] == t - 1]; c = s.c
        for p in s.pts:
            if p[2] is None and any(math.hypot(p[0] - q[0], (p[1] - q[1]) * 1.8) < s.near for q in front): p[2] = t
        new = [p for p in s.pts if p[2] == t]
        for i, p in enumerate(s.pts):
            x, y, l = p
            if l is None: sc.flat(Cell({(0, 0): 'k', (noise_i(i, 1), noise_i(i, 2)): 'k', (1, noise_i(i, 3)): 'n', (noise_i(i, 4), 1): 'k'}), x, y); continue
            k = t - l
            if k > 16:
                if k < 70 and i % 2: sc.flat(Cell({(0, 0): 'w', (1, 0): 'k' if i % 3 else 'g'}), x, y)
                continue
            if i % 3 == 0: h = (7, 12, 14, 13, 12, 11, 9, 8, 7, 6, 5, 4, 3, 3, 2, 2, 1)[k] * (.7 + .6 * noise2(i, 5, 2)) * (s.high if y < c.me.y + 6 else min(s.high, .9)); sc.put(Cell(ink(flame_px(h, (2.1 + .5 * (k < 6)) * s.high ** .5, t, i)), True), x, y + 1, shadow=False, z=0)
        for p in new[::4][:3]:
            c.burst('ember', p[0], p[1], 5, 2, 2.2, lift=1.7, life=14); c.lit(p[0], p[1], 15, 2)
            if t % 3 == 0: c.puff(p[0], p[1], 13, 2.6, 'Wyb', 13, vu=.6)
        for f in c.foes:
            if f.hidden or not any(math.hypot(p[0] - f.x, (p[1] - f.y) * 1.5) < 9 for p in new): continue
            if f.powder: go_off(c, f, f.powder)
            elif f.flash < -9: f.hit(1.2 if f.x > c.me.x else -1.2, 0, 2.6, 26, 0, None, .8, hurt=.7); f.burns = 34
        for k in c.kegs:
            if not k.gone and any(math.hypot(p[0] - k.x, (p[1] - k.y) * 1.5) < 9 for p in new): k.hot = True; c.go(then(2, k.blow))
        if s.ring and s.shut and all(p[2] is not None for p in s.ring): f, s.shut = s.shut, None; f(*max(s.ring, key=lambda p: p[2])[:2])
def noise_i(i, s): return int(noise2(i, s, 8) * 3) - 1
def go_off(c, f, n):                                 # the powder on it takes fire where it stands
    w = 1 if f.x >= c.me.x else -1; f.powder = 0; boom(c, f.x, f.y, .42 + .13 * n, False); f.hit(1.5 * w, 0, 3 + .6 * n, 34, 12 * w, None, .8, hurt=n)
    if f.big: f.lean = .16 * w; f.stunned = 44; c.go(then(40, setattr, f, 'lean', 0))
    elif not f.dying: f.burns = 26
def boom(c, x, y, size=1.0, earth=True):             # powder: a sheaf of fire out of one foot, the earth it stood on thrown aside
    c.lit(x, y, 38 * size, 5); c.jolt = max(c.jolt, round(2 + 3 * size)); earth and crown(c, x, y, size * .8)
    blaze(c, x, y, [(a * size, h * size, w * size, tip * size, late) for a, h, w, tip, late in ((0, 38, 9, 1, 0), (-7, 27, 7, -8, 0), (7, 29, 7, 9, 0), (-13, 14, 5, -9, 1), (13, 15, 5, 10, 1))], 15, 5, .045)
    c.burst('ember', x, y, 8, round(9 * size), 3 * size ** .5, lift=2.6, life=22); wisp(c, x, y, 34 * size, round(2 * size), 3.4, 0, 8 * size, 'ybn', 16)
class Keg(Act):
    def __init__(s, c, x, y, level, big=False, to=999, v=6): super().__init__(c, {}, x, y, 'right'); s.big, s.level, s.hot, s.gone, s.vx, s.vu, s.turn, s.to, s.v = big, level, False, False, 0, 0, 0, to, v; s.had = set(); c.acts.append(s); c.kegs.append(s)
    def cell(s):
        q = Cell(GREAT if s.big else KEG[s.level], True)
        if s.turn: h = 8 if s.big else 5; q = Cell({(x, y - h): v for (x, y), v in rot(Cell({(x, y + h): v for (x, y), v in q.px.items()}), s.turn).px.items()}, True)
        return q
    def tick(s):
        w = 1 if s.vx > 0 else -1; s.x += s.vx; s.lift = max(0, s.lift + s.vu)
        if s.lift > 0: s.vu -= .5
        elif s.vu < -1.6: s.vu *= -.4; s.c.thud(s.x, s.y, .5 + .4 * s.big)
        else: s.vu = 0
        if abs(s.vx) > .2:                           # it rolls out to where it was sent, slower and slower, and stands up there
            s.vx = w * min(s.v, max(0, (s.to - s.x) * w * .16)); s.turn += 26 * w * abs(s.vx) / s.v * (.6 if s.big else 1); s.c.powder.pour(s.x, s.y + 1, id(s))
            for f in s.c.foes:
                if not f.hidden and id(f) not in s.had and abs(f.x - s.x) < 11 + 4 * s.big and abs(f.y - s.y) < 10: s.had.add(id(f)); f.hit(2.6 * w, -1.1 if f.y <= s.y else 1.1, 2, 26, 9 * w, None, .7, hurt=.5); f.powder = min(3, f.powder + 1)
            if abs(s.vx) <= .2: s.vx = 0
        if s.vx == 0 and s.turn: a = (s.turn + 180) % 360 - 180; s.turn = 0 if abs(a) < 30 else a - 30 * (1 if a > 0 else -1); s.turn or s.c.dust(s.x, s.y, 4, w)
    def blow(s):
        if s.gone: return
        c = s.c; s.gone = s.hidden = True; z = 1.5 if s.big else .95; c.stop = 2 + s.big; c.burst('splinter', s.x, s.y, 8, 7, 3.2, lift=3, shape='shard', rest=30, streak=0, life=28)
        if s.big: c.flash = 1; c.jolt = 7; c.lit(s.x, s.y, 60, 8); crown(c, s.x, s.y, 1.5); tower(c, s.x, s.y); c.scorch(s.x, s.y, 20)
        else: boom(c, s.x, s.y, z)
        for f in near(c, s.x, s.y, 27 * z, 17 * z): w = 1 if f.x >= s.x else -1; f.hit(3.8 * w, 0, 4.2, 34, 14 * w, None, 1.3, hurt=1.5); f.powder = 0; f.burns = 30; f.big and (setattr(f, 'lean', .2 * w), setattr(f, 'stunned', 60))
        for k in c.kegs:
            if not k.gone and abs(k.x - s.x) < 44: k.hot = True; c.go(then(6, k.blow))
def embers(c, x, y):
    for i in range(14): c.rise_('ember', x, y, 16 + 3 * i, 1, 9, 1.3, 18); yield
def tower(c, x, y):                                  # the great one: a pyre as high as the view, wide where it stands, ragged where it ends
    blaze(c, x, y, ((0, 70, 11, 3, 0), (-8, 50, 8, -5, 1), (9, 54, 8, 7, 1), (-16, 29, 7, -7, 2), (17, 31, 7, 8, 2), (-24, 14, 5, -5, 3), (25, 13, 5, 6, 3)), 29, 15, .013, 4); coals(c, x, y + 1, 30, 12); c.go(embers(c, x, y))
def powder_stage(level, foes, x=36, y=76):
    c, me, fs = cast(level, foes, x, y, 80, None, 0, P(near=(8, -9), far=None, feet=((4, 0), (-4, 0))), 90); c.kegs = []; me.rope = 0; me.weapon = flail(me, level); me.base = 14; me.reach_ = 17; me.tone = ('b', 'n', 'k'); c.powder = Powder(c)
    def leak(sc, t):
        for f in c.foes:
            if f.powder and level > 1 and not f.hidden and f.lift <= 0: c.powder.pour(f.x - f.f * 5, f.y + 1, id(f))
        if me.rope > 2 and me.smear: X, Y, U = me.world(me.tip(15)); c.burst('coal', X, Y + 1, U, 4, 1.2, lift=.4, shape='chip', streak=0, rest=12, glow=False, life=16)
    RAMP['coal'] = 'nkk'; c.each.append(leak); return c, me, fs, c.powder
def rope(me, r, g):                                  # the rope runs out while a move plays
    a = me.rope; g = list(g) if isinstance(g, list) else g; i = 0
    for _ in g: i += 1; me.rope = lerp(a, r, min(1, i / 6)); yield
def dust_on(c, me, far, ang, power, up=0, spin=0):
    for f in ahead(c, far): f.hit(power * me.f, 0, up, 22, spin * me.f, None, .5, False, hurt=.5); f.powder = min(3, f.powder + 1); c.burst('coal', f.x, f.y + 1, 12, 8, 2, 0 if me.f > 0 else 180, 200, lift=1.4, shape='chip', streak=0, rest=14, glow=False, life=18); c.stop = 2; c.jolt = 3
def sweep(c, me): yield from rope(me, 6, me.play(Key(P(sink=2, lean=-.26, near=(-8, -12), far=(7, -9), feet=((3, 0), (-7, 0)), plait=-2), 6, 188), Key(P(sink=3, lean=.32, near=(9, -9), far=(-8, -9), feet=((11, 0), (-9, 0)), plait=4), 4, -4, 7, 'line', True))); dust_on(c, me, 36, 0, 2.6); yield from me.play(Key(P(sink=3, lean=.28, near=(8, -7), far=(-7, -8), feet=((11, 0), (-9, 0))), 4, 30, 1))
def slam(c, me):                                     # round behind him, over the hat and down on its shell
    yield from rope(me, 7, me.play(Key(P(sink=2, lean=-.1, near=(-6, -7), far=(6, -8), feet=((6, 0), (-6, 0))), 4, 170), Key(P(sink=-1, lean=-.24, near=(1, -21), far=(6, -12), feet=((5, -2), (-5, 0)), plait=-3), 4, 268), Key(P(sink=5, lean=.4, near=(10, -10), far=(-7, -9), feet=((12, 0), (-10, 0)), plait=5, hat=(0, -2)), 3, 392, 6, 'into', True))); me.ang -= 360; dust_on(c, me, 38, 0, 1.5, 3.4, 10); X = me.x + 26 * me.f; c.thud(X, me.y + 2, 1.1); yield from me.play(Key(P(sink=5, lean=.36, near=(9, -9), far=(-7, -9), feet=((12, 0), (-10, 0))), 5, 36))
def back(me, n=5): yield from rope(me, 0, me.play(Key(me.rest, n, 90, how='both')))
def kick(c, me, level, big=False, to=110, v=6.5):    # it is dropped before his boot, the boot sends it on, it spills as it rolls
    me.show = False; k = Keg(c, me.x + 12 * me.f, me.y + 1, level, big, to, v); c.thud(k.x, k.y, .5 + .6 * big); c.powder.pour(k.x - 3, k.y + 1, id(k))
    if big: yield from me.play(Key(P(sink=4, lean=.1, near=(4, -8), far=(8, -9), feet=((3, 0), (-9, 0))), 5), Key(P(sink=4, lean=.42, near=(9, -9), far=(13, -11), feet=((10, 0), (-11, 0)), plait=4), 4, None, 4, 'into')); k.vx = v * me.f; c.jolt = 3; c.dust(k.x - 6, k.y, 7, me.f); yield from me.play(Key(P(sink=4, lean=.4, near=(9, -9), far=(13, -11), feet=((10, 0), (-11, 0))), 5, None, 2))
    else: yield from me.play(Key(P(sink=2, lean=.12, near=(-7, -9), far=(7, -10), feet=((-8, -4), (0, 0))), 4), Key(P(sink=1, lean=-.34, near=(-8, -13), far=(5, -14), feet=((14, -6), (-1, 0)), plait=-4, tail=3), 2, None, 2, 'line')); k.vx = v * me.f; k.vu = 2.3; c.jolt = 2; c.stop = 1; c.burst('splinter', k.x, k.y, 6, 4, 2, 0, 90, lift=1, shape='shard', streak=0, rest=12, life=14); yield from me.play(Key(P(sink=1, lean=-.28, near=(-8, -12), far=(5, -13), feet=((13, -5), (-1, 0))), 3))
    yield from me.play(Key(P(sink=1, near=(-5, -7), far=(6, -8), feet=((5, 0), (-5, 0))), 3)); me.show = True; me.rope, me.ang = 0, 90; return k
def pour(c, me, way, speed=1.8, run=False):          # held: he walks where he likes, the bung out, a black line runs from the keg
    s0 = P(sink=1, near=(8, -10), far=(12, -7), lean=.05); n = 0
    for x, y in way:
        a, b = me.x, me.y; m = max(1, round(math.hypot(x - a, (y - b) * 1.3) / speed)); me.calm = False
        if abs(x - a) > 4: me.dir = 'right' if x > a else 'left'
        for i in range(m): n += 1; k = (i + 1) / m; me.x, me.y = lerp(a, x, k), lerp(b, y, k); u = (RUN if run else WALK)[int(n * speed / (3.2 if run else 2.2)) % 6]; me.ang = 78 + 9 * math.sin(n * .5); me.p = P(sink=1 + u[2], lean=.2 if run else .07, near=(8, -9), far=(12, -8), feet=u[:2], tail=u[3], plait=u[4] * .5); X = me.x + 5 * me.f; c.powder.pour(X, me.y + 3); c.bit(X, me.y + 3, 3, 0, 0, -.5, .1, 5, 'kk', shape='dot'); yield
    me.ang = 90
def spark(c, me, at=None):                           # down on a knee, flint and pan at the black line
    me.offhand = lambda at, a: pistol(at, a); me.ang2 = -40; yield from me.play(Key(P(sink=1, lean=-.12, near=(6, -9), far=(6, -17), feet=((6, 0), (-5, 0))), 5, 90, ang2=-60), Key(P(sink=6, lean=.24, near=(3, -8), far=(12, -5), feet=((9, 0), (-9, 0))), 3, 90, ang2=48, how='into')); X, Y, U = me.world(me.tip(9, 1)); blast(c, X, Y + 1, max(2, U), me.f, .42, 40); c.powder.light(*(at or (X, me.y + 2))); c.stop = 1
    yield from me.play(Key(P(sink=6, lean=.2, near=(3, -8), far=(11, -8), feet=((9, 0), (-9, 0))), 3, 90, ang2=30)); me.offhand = None; yield from me.play(Key(P(sink=2, lean=-.14, near=(6, -9), far=(8, -13), feet=((7, 0), (-6, 0)), tail=3), 6, 90, -4))
def c_light(level):                                  # swing, slam, the kegs kicked off; then he walks back, the line behind him, and the spark sends the fire down it
    c, me, (A, B, C), pw = powder_stage(level, ((74, 76), (130, 71), (152, 80)), 40); A.come(me, 26, .5); [f.to(x, y, .3) for f, x, y in ((B, 112, 70), (C, 132, 81))]
    def run():
        yield from me.stand(7); yield from sweep(c, me); yield from slam(c, me); yield from back(me, 4); x = me.x + 10; to = ((114,), (112, 88), (90, 108, 128))[level - 1]
        yield from kick(c, me, level, False, to[-1] if level < 3 else to[2])
        if level > 1: yield from kick(c, me, level, False, to[0])
        if level > 2: yield from kick(c, me, level, True, to[1], 5.4)
        pw.last[0] = (x, 77); yield from pour(c, me, ((me.x - 12, 77), (40, 76)), 1.7); me.dir = 'right'; yield from me.settle(3); yield from spark(c, me, (me.x + 9, 78)); yield from me.settle(8); yield from until(lambda: all(k.gone for k in c.kegs)); yield from wait((14, 14, 26)[level - 1]); yield from me.stand(16)
    return film(c, run())
def loop(cx, cy, rx, ry, a0, a1, n=18): return [(cx + rx * math.cos(math.radians(lerp(a0, a1, i / n))), cy + ry * math.sin(math.radians(lerp(a0, a1, i / n)))) for i in range(n + 1)]
def shut(c, x, y, level, mid, R):                    # where the two fires meet the ring is closed: it goes up; at the third level all the ground in it
    boom(c, x, y, .8); c.stop = 3; got = sorted((f for f in c.foes if not f.hidden and math.hypot(f.x - mid[0], (f.y - mid[1]) * 2) < R + 4), key=lambda f: math.hypot(f.x - x, f.y - y))
    if level > 2:
        c.flash = 1; t0 = c.t
        def d(sc, t):
            k = t - t0
            if k > 12: return
            up = (3, 9, 14, 17, 18, 18, 17, 14, 11, 7, 3, 0, 0)[k]; px = {}
            for a in range(-R, R + 1):
                for b in range(-R // 2, R // 2 + 1):
                    q = math.hypot(a, b * 2) / R + (soft(a, b, 5) - .5) * .2
                    if q > 1 or k > 4 and soft(a * .9, b * 1.4, 7) < (k - 4) * .12: continue
                    px[a, b] = 'l' if soft(a, b, 9) > .4 else 'g'; px.setdefault((a, b + 1), 'w'); px.setdefault((a, b + 2), 'u'); px.setdefault((a, b + 3), 's')
            sc.put(Cell(ink(px)), *mid, lift=up, shadow=False, z=-9)
            for i in range(12): a = i / 12 * math.tau; h = (12, 26, 34, 34, 30, 25, 20, 15, 10, 6, 3, 0, 0)[k] * (.7 + .5 * noise2(i, 3)); h > 2 and sc.put(Cell(ink(flame_px(h, 4, t, i * 5)), True), mid[0] + math.cos(a) * R, mid[1] + math.sin(a) * R * .5, shadow=False, z=0)
        c.each.append(d); c.scorch(*mid, R - 8)
    for i, f in enumerate(got): c.go(then(1 + 4 * i, go_off, c, f, 2))
def whirl(c, me, R, level, foes=()):                 # held: half a turn to get it going, then one turn on the whole rope: the ring lies shut; the keg comes back and lays the line to his feet
    me.show = False; me.calm = False; pw = c.powder; ry = R * .42; A, B = 11, 17; mark = len(pw.pts); S = [None]; path = lambda k: (180 + 180 * (k / A) ** 1.7, lerp(9, R, EASE['both'](k / A))) if k < A else (360 + 360 * (k - A) / B, R)
    def d(sc, t):
        k = S[0]
        if k is None: return
        n = 14; tail = [path(max(0, k - 1.5 * (1 - i / n))) for i in range(n)]; q = {}           # what it leaves in the air: torn, thin at its old end
        for i, (th, r) in enumerate(tail):
            X, Y = math.cos(math.radians(th)) * r, math.sin(math.radians(th)) * r * .42; w = 3.6 * (i / n) ** .8
            for b in range(-round(w), round(w) + 1):
                if soft(X * .4 + 9, b * 2.2, 5) > .75 - i / n * .5: q[round(X), round(Y + b)] = 'y' if b < -w * .3 else 'b' if b < w * .4 else 'n'
        if k > 3: sc.put(Cell(ink(q)), me.x, me.y, lift=10, shadow=False)
        th, r = path(k); X, Y = me.x + math.cos(math.radians(th)) * r, me.y + math.sin(math.radians(th)) * r * .42; m = round(r / 4)
        [sc.put(Cell({(0, 0): 's' if i % 3 else 'u', (0, 1): 'k'}, True), lerp(me.x, X, i / m), lerp(me.y, Y, i / m) + .5, lift=lerp(11, 14, i / m) + 2 * math.sin(i / m * math.pi), shadow=False) for i in range(1, m)]
        sc.flat(Cell({(a, b): 'g' for a in range(-6, 7) for b in range(-2, 3) if (a / 6) ** 2 + (b / 2.4) ** 2 <= 1}), X, Y + 1); sc.put(Cell(KEG[me.level], True), X, Y + 4, lift=8, shadow=False)
        for f in c.foes:
            if k >= A - 2 and not f.hidden and math.hypot(f.x - X, (f.y - Y) * 1.6) < 15 and f.flash < -8: f.hit(0, 0, 1.4, 90, 0, None, .5, False, hurt=.5); f.powder = min(3, f.powder + 1); f.way = None; c.jolt = 2; c.burst('coal', f.x, f.y + 1, 12, 7, 2, None, 360, lift=1.4, shape='chip', streak=0, rest=14, glow=False, life=18)
    c.each.append(d); done = 360
    for i in range(A + B + 1):
        S[0] = i; th = path(i)[0]; q = round(th / 90) % 4
        while i >= A and done <= th: pw.pour(me.x + math.cos(math.radians(done)) * R, me.y + math.sin(math.radians(done)) * ry + 1, 'ring'); done += 3
        me.view = (None, 'down', None, 'up')[q]; me.dir = 'left' if q == 2 else 'right'; me.p = P(sink=2 + (i % 4 < 2), lean=-.24 if not me.view else 0, near=(8, -12) if not me.view else None, far=(9, -9) if not me.view else None, feet=((7, 0), (-7, 0)) if not me.view else ((-1, 0), (1, -1)), tail=6, plait=-4); yield
    S[0] = None; pw.ring = pw.pts[mark:]; pw.shut = lambda x, y: closed(c, x, y, level); me.view = None; me.dir = 'right'; k = Keg(c, me.x + R, me.y + 1, level); c.kegs.remove(k); c.thud(k.x, k.y, 1.1); pw.last['in'] = pw.ring[0][:2]; x0 = k.x
    haul = P(sink=4, lean=-.4, near=(6, -11), far=(9, -10), feet=((9, 0), (-5, 0)), plait=3); me.p = P(sink=3, lean=.2, near=(10, -10), far=(12, -9), feet=((8, 0), (-7, 0)))
    c.each.append(lambda sc, t: k.gone or [sc.put(Cell({(0, 0): 's' if i % 3 else 'u', (0, 1): 'k'}, True), lerp(me.x + 9, k.x, i / 9), me.y + .5, lift=lerp(10, 9, i / 9) - 3 * math.sin(i / 9 * 3.1) * (k.x - me.x) / R, shadow=False) for i in range(1, 9)])
    for i in range(8): a = me.p; me.p = a.mix(haul, .4); k.x = lerp(x0, me.x + 10, EASE['both']((i + 1) / 8)); k.lift = (0, 2, 3, 2, 0, 1, 1, 0)[i]; pw.pour(k.x - 1, me.y + 2, 'in'); yield
    k.gone = k.hidden = True; me.show = True; me.rope = 0; me.ang = 90
def closed(c, x, y, level):                          # the fires meet at his back: the whole ring goes up round him
    c.stop = 2; boom(c, x, y, (.7, .85, 1)[level - 1]); c.powder.flare((1.25, 1.8, 2.5)[level - 1]); c.jolt = 6
    for p in c.powder.ring[::len(c.powder.ring) // (3 + 3 * level)]: c.burst('dirt', p[0], p[1], 2, 3, 2, 0 if p[0] > c.me.x else 180, 120, lift=2.6, shape='chip', rest=24, glow=False, life=26)
def round_him(x, y, R): return [(x + R * math.cos(math.radians(a)), y + R * .42 * math.sin(math.radians(a)) + 1) for a in (-18, 205, 142, 40)]
def ring_scene(c, me, level, foes, S, R):            # the held heavy whole: they are on him from all sides when he turns
    c.powder.near = 8; yield from until(lambda: all(f.hidden or math.hypot(f.x - q[0], f.y - q[1]) < 8 or f.stunned > 0 for f, q in zip(foes, S))); yield from whirl(c, me, R, level); yield from spark(c, me, (me.x + 9, me.y + 2)); yield from me.settle(6); yield from until(lambda: not c.powder.shut)
def walk_to(me, x, y, speed=2.6, run=True):          # he goes there, up or down the field too
    y0 = me.y; d = max(abs(x - me.x), abs(y - y0) * 1.4, 1); n = max(2, round(d / speed)); g = me.go(x - me.x, abs(x - me.x) / n + .01, run, P(near=(8, -9)))
    for i, _ in enumerate(g): me.y = lerp(y0, y, min(1, (i + 1) / n)); yield
    me.y = y; me.dir = 'right'
def c_heavy(level):                                  # the line they walk on burns under them; from level 2 a ring round three; then the held one round himself
    c, me, fs, pw = powder_stage(level, ((138, 74), (158, 73), (178, 75)) if level == 1 else ((94, 68), (110, 74), (124, 67)), 116 if level == 1 else 58, 74); mid, R = (109, 71), 36; x0 = me.x; X, Y, W = 88, 61, (34, 42, 47)[level - 1]
    S = round_him(X, Y, W); more = []
    def next_():
        for (a, b, d), q in zip(((186, 58, 'left'), (-12, 52, 'right'), (-14, 74, 'right'), (190, 78, 'left'))[:1 + level], S): f = Mob(c, a, b, dir=d); f.y0 = b; f.to(*q, 2.4); more.append(f)
    def run():
        yield from me.stand(3)
        if level == 1:
            [f.come(me, 25 + 18 * i, 1.7) for i, f in enumerate(fs)]; yield from pour(c, me, ((46, 74),), 2.2, True); me.dir = 'right'; yield from me.settle(3); [setattr(f, 'speed', .4) for f in fs]; pw.near = 6; yield from spark(c, me); yield from me.settle(6); yield from wait(8); [f.to(230, f.y, 2) for f in fs]; yield from wait(10); next_()
        else:
            [f.come(me, 30, .1) for f in fs]; n0 = len(pw.pts); yield from pour(c, me, loop(*mid, R + 4, 15, 160, -170, 24), 5.6, True); a, b = pw.pts[n0][:2]; q, w = pw.pts[-1][:2]; [pw.pour(lerp(q, a, i / 12), lerp(w, b, i / 12)) for i in range(1, 13)]; pw.ring = pw.pts[n0:]; pw.shut = lambda x, y: shut(c, x, y, level, mid, R); me.dir = 'left'; yield from pour(c, me, ((me.x - 12, 76),), 3, True); me.dir = 'right'; yield from me.settle(2); pw.near = 7; yield from spark(c, me); yield from me.settle(5); yield from until(lambda: not pw.shut); next_(); yield from wait(8)
        yield from walk_to(me, X, Y); yield from me.settle(3); yield from ring_scene(c, me, level, more, S, W); yield from wait(2 + 2 * level); yield from walk_to(me, x0, 74, 3); yield from me.settle(4); yield from me.stand(11)
    return film(c, run())
def c_big(level):                                    # both blows turn it black, it follows him to the keg: line, keg and the powder on it go off together
    c, me, (G,), pw = powder_stage(level, ((104, 76, True),), 50); G.come(me, 32, .45)
    def run():
        yield from me.stand(6); yield from sweep(c, me); yield from me.play(Key(me.rest, 3, 90)); yield from slam(c, me); yield from back(me, 4); yield from me.dash(-26, 6); me.dir = 'right'; yield from kick(c, me, level, False, me.x + 42); k = c.kegs[0]; G.come(me, 56, .9); yield from me.settle(3); yield from until(lambda: abs(G.x - k.x) < 23 or G.x < k.x); yield from spark(c, me, (me.x + 9, 78)); yield from until(lambda: k.gone); yield from me.settle(5); G.way = None; G.stunned = 70; G.lean = .3; yield from wait(4)
        yield from me.go(G.x - me.x - 40, 3, True, P(near=(8, -9))); G.lean = .3; yield from slam(c, me); G.lean = .42; G.stunned = 60; c.burst('steel', G.x - 4, G.y + 1, 14, 8, 2.4, 0, 200, lift=2.4, shape='shard', rest=30, streak=0, life=28); yield from back(me); yield from walk_to(me, 50, 76, 1.8, False); yield from me.settle(4); G.lean = .2; yield from me.stand(14)
    return film(c, run())
def c_fight(level):                                  # two black blows, one taken; they close in, he turns once, the ring goes up; the great keg for the big one
    c, me, (A, C, G), pw = powder_stage(level, ((90, 76), (154, 82), (190, 66, True)), 44); X, Y, W = 84, 61, 46; S = round_him(X, Y, W); A.come(me, 28, .5); C.to(136, 82, .5); G.to(146, 63, .5); D = Mob(c, -14, 76, dir='right'); D.y0 = 76
    def run():
        yield from me.stand(5); yield from me.go(12, 2, hold=P(near=(8, -9))); yield from sweep(c, me); D.come(me, 14, 1.9); E = Mob(c, -30, 50, dir='right'); E.life = 9; E.to(*S[1], 1.1); yield from slam(c, me); yield from back(me, 4); yield from struck(me, D, 1)
        team, spot = [G, D, E, C], [(X + W - 2, Y - 1), S[2], S[1], S[3]]; [f.to(*q, v) for f, q, v in zip(team, spot, (1.6, 1.4, 2.2, 1.6))]; A.to(X + 20, Y - 19, 1); me.dir = 'right'; yield from walk_to(me, X, Y, 2.6); yield from me.settle(2); yield from ring_scene(c, me, level, team, spot, W)
        G.way = None; G.stunned = 120; G.lean = .2; E.to(-60, 40, 2.6)
        for _ in me.dash(-30, 6): me.y = min(74, me.y + 1.2); yield
        me.dir = 'right'; me.y = 74; pw.high = 1; yield from kick(c, me, level, True, G.x - 19, 7); k = c.kegs[-1]; pw.near = 8; yield from spark(c, me, (me.x + 8, 76)); G.last = True; yield from until(lambda: k.gone); yield from me.settle(6); yield from walk_to(me, 44, 76, 1.3, False); yield from me.settle(4); yield from me.stand(13)
    return film(c, run())
SCENES = {k: v for k, v in dict(globals()).items() if re.fullmatch('[abc]_(light|heavy|big|fight)', k)}
