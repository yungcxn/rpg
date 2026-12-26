# ebur.py: the ivory bow at three levels (ivory, the ember vein, the bow of light) and three things its LIGHT can gain: a room to fly, b split, c high and low.
# the bow, the draw, the fan, the volley, the star and the piercing shot are the game's own (kb/design/weapons.txt Ebur) and stay as they are
from arms import *
import keys
from stage import cut as cell_of
SPEED, FANSPEED = 6, 4                                  # px a frame, the game's own
MAN = (1, 3, 5); FAN = {1: (3, 30), 2: (5, 60), 3: (7, 90)}; VOLLEY = {1: (5, 90), 2: (7, 135), 3: (9, 180)}
def fx(c, n, fn): t0 = c.t; c.each.append(lambda sc, t: fn(sc, t - t0) if 0 <= t - t0 < n else None)
def later(c, n, fn):
    def g():
        for _ in range(n): yield
        fn()
    c.go(g())
CUES = []
def cue(c, w): CUES.append((len(c.sc.frames), w))
# ---- him with the bow
@functools.lru_cache(maxsize=None)
def bowed(clip, dir, i, l):                             # his px with the bow in hand, and which of them are the bow
    px = oc.wear(clip, dir, i, MAN[l - 1], l - 1); b = [oc.bare(clip, dir, i, k) for k in (0, 1, 2)]
    return px, {p for p in px if len({q.get(p) for q in b}) > 1 and px[p] in 'Wsore'}
def near4(p): x, y = p; return ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
def highbow(l, ang, drawn):                             # the same bow tipped up for the high shot: limbs, string, the arrow on it
    def f(u, v):
        r = 3.5 - (v / 11) ** 2 * (7 if drawn else 5); tip = r - .5
        if abs(v) <= 11.5 and abs(u - r) < 1.15: return ('s' if abs(v) < 2 else 'W' if u > r else 's') if l == 1 else ('s' if abs(v) < 2 else 'o' if u > r else 'r') if l == 2 else ('s' if abs(v) < 2 else 'W')
        back = -7 if drawn else -2.5; k = 1 - abs(v) / 11.5
        if k > 0 and abs(u - lerp(-3.4 if drawn else -1.5, back, k)) < .6: return 'W' if l == 3 else 'n'
        if drawn and abs(v) < .7 and -7 < u < 11: return 'W' if l == 3 else ('o' if u > 8 else 'u') if l == 2 else 'y' if u > 8 else 'u'
    return ink(shape(f, ang, (13, 13)))
class Archer(Hero):
    """him and the bow, always in the hand. tilt: px his head hangs back or forward, sunk: px he kneels, high: None or (angle, drawn) the bow tipped up"""
    def __init__(s, c, x, y, l, dir='right'):
        super().__init__(c, x, y, l, dir); s.l = l; s.tilt = 0; s.sunk = 0; s.high = None; s.act = 'bow_idle'; s.star = None; s.shy = 0
    def dirv(s): return {'up': (0, -1), 'down': (0, 1)}.get(s.dir, (s.f, 0))
    def way(s): return {'up': -90, 'down': 90}.get(s.dir, 0 if s.f > 0 else 180)
    def nose(s):                                        # where the arrow's head is when it leaves: ground x, y, height
        return {'up': (s.x, s.y - 14, 12 - s.sunk), 'down': (s.x, s.y + 6, 9 - s.sunk)}.get(s.dir, (s.x + 13 * s.f, s.y + 1, 10 - s.sunk + s.lift))
    def tick(s):
        super().tick()
        if s.act == 'idle': s.act = 'bow_idle'
        if s.act == 'bow_idle': s.i = s.t // 20 % 2
        if s.act not in ('roll', 'hurt') and s.star is None and not s.high: s.life_()
    def life_(s):                                       # the bow lives by itself: chalk off the ivory, an ember that drips off the limb, light that rises
        c = s.c; px, B = bowed(s.act if s.act.startswith('bow') else 'bow_idle', s.dir, s.i, s.l)
        if not B: return
        lo = max(B, key=lambda p: (p[1], abs(p[0]))); x, y = s.x + lo[0], -lo[1] + s.lift
        if s.l == 1 and s.t % 26 == 3: c.bit(x, s.y + 1, y, -.25 * s.f, 0, .15, .035, 34, 'We', shape='flake', sway=.45, rest=14, glow=False)
        if s.l == 2 and s.t % 13 == 0: c.bit(x, s.y + 1, max(1, y), 0, 0, .3, .12, 18, 'sor', shape='flake', rest=16)
        if s.l == 2 and s.t % 17 == 4: c.rise_('wn', x, s.y + 1, y, 1, 1, .5, 20, glow=False)
        if s.l == 3 and s.t % 7 == 0: p = random.choice(sorted(B)); c.bit(s.x + p[0], s.y + 1, -p[1] + 1, .1 - s.vx * .1, 0, .45, 0, 20, 'Wsse', sway=.3, streak=2)
    def body(s):
        n = s.act
        if n in ('roll', 'hurt', 'idle', 'walk', 'run'):
            m = {'idle': 'bow_idle', 'walk': 'bow_move', 'run': 'bow_run', 'hurt': 'bow_hurt'}.get(n)
            if m is None: return dict(oc.wear('roll', s.dir, s.i % 9, s.level)), set()
            n = m
        px, B = bowed(n, s.dir, s.i % CLIPS[n][s.dir][2], s.l); return dict(px), B
    def draw(s, sc):
        if s.hidden: return
        px, B = s.body(); sy = lambda y: y if y > -5 or not s.sunk else min(-5, y + s.sunk)
        sc.flat(Cell({(x, y): 'g' for x in range(-12, 13) for y in range(-2, 4) if (x / (9 - min(4, s.lift * .12))) ** 2 + ((y - .5) / 2.4) ** 2 <= 1}), s.x, s.y)
        def seat(p): return (p[0] + round(s.tilt * s.f * min(1.2, max(0, -p[1] - 3) / 14)), sy(p[1]))
        glow = {}
        if s.high:                                      # the bow comes off the side picture and is held up before him, his arm to it
            ang, drawn = s.high; px = {p: v for p, v in px.items() if p[0] * s.f < 6 - (p[1] > -13) * 1 or p[1] < -23}; px = {seat(p): v for p, v in px.items() if sy(p[1]) != -5 or p[1] >= -5 or True}
            g = (9, -18 + s.sunk); hb = {(x + g[0], y + g[1]): v for (x, y), v in highbow(s.l, ang, drawn).items()}; a = (3, -9); arm = {}
            for i in range(31): t = i / 30; x, y = lerp(a[0], g[0], t), lerp(a[1], g[1], t) + 2 * math.sin(t * math.pi); arm[round(x), round(y)] = 'o' if t > .78 else 'r' if s.l > 1 else 'k'; arm[round(x), round(y) + 1] = 's' if t > .78 else 'w'
            hb = {**hb, **ink(arm)}
            if s.f < 0: hb = {(-x, y): v for (x, y), v in hb.items()}
            px = {**hb, **px} if s.f > 0 else {**hb, **px}
        else:
            if s.l > 1:                                 # the warm shimmer beside the light
                for p in B:
                    for q in near4(p):
                        for r in near4(q):
                            if r not in px and q in px and px[q] == 'k' and (r[0] * 3 + r[1] * 5 + s.t // 6) % 3 < s.l - 1: glow[seat(r)] = 's' if s.l == 3 or (r[1] + s.t // 5) % 3 else 'o'
            if s.l == 2:                                # a hotter spot runs along the vein, grip to tips and back
                m = [p[1] for p in B] or [0]; mid = (min(m) + max(m)) / 2; R = (max(m) - min(m)) / 2 * abs(math.sin(s.t * .11))
                for p in B:
                    z = abs(abs(p[1] - mid) - R)
                    if z < 2.4: glow[seat(p)] = 'W' if z < 1 else 's'
            if s.l == 3: glow.update({seat(p): px[p] for p in B if px[p] in 'Ws'})
            px = {seat(p): v for p, v in px.items()}
        if s.flash > 0: px = {p: 'W' if v != 'k' else 'k' for p, v in px.items()}; glow = {}
        x = s.x + s.shy * (s.c.t % 2)
        sc.put(Cell(px), x, s.y, lift=s.lift, shadow=False, z=s.z + .5); glow and sc.put(Cell(glow, True), x, s.y, lift=s.lift, shadow=False, z=s.z + .52)
        if s.star: s.star(sc)
        for g in s.over: g(sc, s)
    # -- moves of the body
    def ease(s, n, clip, i, go=0, tilt=None, sunk=None, how='out', side=0):
        x, y, a, k = s.x, s.y, s.tilt, s.sunk; s.act, s.i = clip, i; dx, dy = s.dirv()
        for q in range(n):
            t = EASE[how]((q + 1) / n); s.x, s.y = x + go * dx * t, y + go * dy * t * .75
            if tilt is not None: s.tilt = lerp(a, tilt, t)
            if sunk is not None: s.sunk = round(lerp(k, sunk, t))
            yield
    def rest(s, n=4): s.high = None; s.lift = 0; yield from s.ease(n, 'bow_loose', 5, 0, 0, 0)
    def stand(s, n, dir=None):
        s.dir = dir or s.dir; s.act = 'bow_idle'; s.tilt = s.sunk = 0; s.high = None
        for _ in range(n): yield
    def go(s, dx=0, dy=0, run=False):
        v = 3.5 if run else 2; s.toward(s.x + dx, s.y + dy); d = math.hypot(dx, dy); n = max(1, round(d / v)); s.tilt = s.sunk = 0
        keys.stick((dx > 0) - (dx < 0) if abs(dx) * 2 > abs(dy) else 0, (dy > 0) - (dy < 0) if abs(dy) * 2 > abs(dx) else 0)
        for k in range(n):
            s.act = 'bow_run' if run else 'bow_move'; s.x += dx / n; s.y += dy / n; s.i = k * (5 if run else 4) // 12 % 6
            if run and k % 7 == 0: s.c.dust(s.x - 5 * s.f, s.y, 4, s.f)
            yield
        s.act = 'bow_idle'; keys.stick()
    def roll(s, dx=60, n=14): cue(s.c, 'roll'); keys.stick(1 if dx > 0 else -1); yield from Man.roll(s, dx, n); s.act = 'bow_idle'; keys.stick()
    def drawn(s, n, go=0, i0=0):                        # the held light as today: the draw kept, a slow walk, his facing locked
        dx, dy = s.dirv()
        for k in range(n):
            s.act = 'bow_walk'; s.i = (i0 + k // 4) % 7 if go else 0; s.x += go * dx; s.y += go * dy * .75; s.tilt = -1; s.shy = 0; yield
    def hurt(s, dx=-10):
        s.flash = 2; s.tilt = -2; s.c.stop = 2; s.c.jolt = 3; cue(s.c, 'he-is-hit'); s.c.burst('blood', s.x, s.y + 1, 10, 7, 1.8, 0 if dx > 0 else 180, 90, lift=1.2, life=16)
        for k in range(9): s.act, s.i = 'bow_hurt', 0; s.x += dx * (.3, .22, .16, .12, .08, .06, .03, .02, .01)[k]; yield
        s.tilt = 0; s.act = 'bow_idle'
# ---- the arrow: its head runs dead straight, only the tail of the stiff shaft flutters, 2 px at most, and calms
SHAFT = 15
def limb(px, pts, w, tone):                             # a line of points as px, w(k) wide, tone(k, side -1..1)
    m = len(pts) - 1
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; nx, ny = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
        for j in range(max(1, math.ceil(d * 1.4))):
            t = j / max(1, math.ceil(d * 1.4)); k = (i + t) / m; W = w(k); x, y = lerp(a[0], b[0], t), lerp(a[1], b[1], t)
            for e in range(round(W * 2) + 1):
                o = e / 2 - W / 2; c = tone(k, o / max(.5, W / 2)) if W > 0 else None
                if c: px[round(x + nx * o), round(y + ny * o)] = c
    return px
def shaft_px(l, pts, near=0, ink_=True):                # tail to head along pts; near: 1 its tail is nearer the eye (he looks up), -1 its head
    px = {}; n = len(pts)
    if l == 3:
        limb(px, pts, lambda k: 1.2, lambda k, o: 'W'); (x, y), (a, b) = pts[-1], pts[-3]; d = math.hypot(x - a, y - b) or 1; ux, uy = (x - a) / d, (y - b) / d
        for q in (1, 2, 3): px[round(x - ux * q - uy * q), round(y - uy * q + ux * q)] = 'W' if q < 3 else 's'; px[round(x - ux * q + uy * q), round(y - uy * q - ux * q)] = 'W' if q < 3 else 's'
        px[round(x + ux), round(y + uy)] = 's'; return ink(px) if ink_ else px
    wood, back = ('u', 'w') if l == 1 else ('w', 'k')
    limb(px, pts, lambda k: 1.6 + max(0, near) if k < .3 else 1, lambda k, o: ('r' if o < 0 else 'e' if l == 1 else 'o') if .06 < k < .3 else 'W' if k <= .06 else wood if k < .8 or l == 1 and k < .82 else ('y' if o < 0 else 'b') if l == 1 else 's')
    (x, y), (a, b) = pts[-1], pts[-4]; d = math.hypot(x - a, y - b) or 1; ux, uy = (x - a) / d, (y - b) / d
    for q in (2, 3): px[round(x - ux * q - uy * (q - 1)), round(y - uy * q + ux * (q - 1))] = 'b' if l == 1 else 'o'; px[round(x - ux * q + uy * (q - 1)), round(y - uy * q - ux * (q - 1))] = 'y' if l == 1 else 's'
    if near < -.7: px[round(x - ux - uy), round(y - uy + ux)] = 's'; px[round(x - ux + uy), round(y - uy - ux)] = 's'
    for q in (1, 2): u, v = pts[q]; px[round(u - uy * 1.6), round(v + ux * 1.6)] = 'r'; px[round(u + uy * 1.6), round(v - ux * 1.6)] = 'r'
    return ink(px) if ink_ else px
TRACE = {1: 'WWe', 2: 'orw', 3: 'WysoE'}
class Arrow:
    """one loosed arrow. true_at: px off his feet where it stops trembling (None: it never trembles, today's flight); on(arrow, foe) what it does to a body: True lets it go on"""
    def __init__(s, c, l, x, y, up, way, speed=SPEED, true_at=None, on=None, reach=150, done=(), steady=None, mark=True):
        s.c, s.l, s.x0, s.y0, s.up, s.way, s.v, s.true_at, s.on, s.reach, s.steady = c, l, x, y, up, way, speed, true_at, on, reach, steady; s.d = 0; s.t = 0; s.dead = False; s.true = true_at is None; s.done = set(done); s.ph = random.choice((0, 1)); s.fade = 0; s.from_ = None; s.lit = False; s.mark = mark
        a = math.radians(way); s.u = math.cos(a), math.sin(a); s.long = round(SHAFT * math.hypot(s.u[0], s.u[1] * .75)); c.shots.append(s)
    def flutter(s, t): return 0 if s.true or t < 1 else (1 if (t + s.ph) % 2 else -1) * (2.3 - 1.5 * min(1, max(0, s.d) / s.true_at))
    def pt(s, d): return s.x0 + s.u[0] * d, s.y0 + s.u[1] * d
    def shaft(s, w): return [(x - s.u[1] * w * (1 - i / 15) ** 1.7, y + s.u[0] * w * (1 - i / 15) ** 1.7) for i, (x, y) in enumerate(s.pts(max(-6, s.d - s.long), s.d, 15))]
    def pts(s, a, b, n=16): return [s.pt(lerp(a, b, i / n)) for i in range(n + 1)]
    @property
    def at(s): return s.pt(s.d)
    def tick(s):
        if s.dead: s.fade += 1; return
        s.t += 1; s.d += s.v; x, y = s.at
        if not s.true and s.t % 2: s.c.bit(x - s.u[0] * s.long, y - s.u[1] * s.long + 1, s.up, -s.u[0] * .3 - s.u[1] * .5 * (1 if s.t % 4 == 1 else -1), .3 * (1 if s.t % 4 == 1 else -1), .5, .05, 20, ('We', 'or', 'Ws')[s.l - 1], shape='flake', sway=.4, rest=8, glow=s.l > 1)
        if not s.true and s.d >= s.true_at:
            s.true = True; s.from_ = s.true_at; cue(s.c, 'steadies'); s.steady and s.steady(s)
        for f in sorted(s.c.foes, key=lambda f: (f.x - s.x0) * s.u[0] + (f.y - s.y0) * s.u[1]):
            if f.hidden or f in s.done: continue
            a = (f.x - s.x0) * s.u[0] + (f.y - s.y0) * s.u[1]; b = abs(-(f.x - s.x0) * s.u[1] + (f.y - s.y0) * s.u[0]); w = f.w * (.62 if abs(s.u[0]) > .5 else .4)
            if s.d - s.v - 3 - w <= a <= s.d + w and b <= (8 if abs(s.u[0]) > .5 else 10):
                s.done.add(f); s.d = max(4, min(s.d, a - w * .3))
                if not (s.on and s.on(s, f)): s.dead = True; break
        x, y = s.at
        if not s.dead and (s.d > s.reach or not -14 < x < 190 or not 2 < y < 112):
            s.dead = True; s.done.add('miss')
            if s.d > s.reach and s.mark: ground_arrow(s.c, s.l, x, y, s.way)
    def draw(s, sc):
        l, c = s.l, s.c; X, Y = s.x0, s.y0; rel = lambda P: [(x - X, y - Y) for x, y in P]
        if s.fade > (9 if l == 3 else 6): return
        px = {}
        if s.from_ is not None and l == 3:              # it has become a line of light: from where it steadied to its head, one joined stroke
            a = max(s.from_, s.d - 96); a = lerp(a, s.d, min(1, s.fade / 9) ** 1.4); L = s.d - a
            if L > 2:
                limb(px, rel(s.pts(a, s.d, 24)), lambda k: 3 * min(1, k * 1.5 + .2), lambda k, o: None if k < .3 and kept(int(k * L) // 2, 1, .75 - k * 2.4) else ('s' if o > .5 else 'W') if k > .22 else 's' if o < .3 else 'o')
                far_ = a + L * .35; px.update({q: 'n' for p in list(px) for q in near4(p) if q not in px and q[0] * s.u[0] + q[1] * s.u[1] > far_})
                sc.put(Cell(px, True), X, Y, lift=s.up, shadow=False, z=.7)
            if not s.dead: head(sc, s.at, s.up, s.way)
            return
        n = 14 if not s.true else 9 if l < 3 else 16; back = s.pts(max(-4, s.d - s.long - n * 2.4), max(-4, s.d - s.long * .7), 26)
        if s.true and s.lit:                            # the ember arrow: a torn flame of its own behind the coal
            L = min(52, 12 + (s.d - s.from_) * 1.6) if s.from_ is not None else 26; q = {}; t = s.t
            limb(q, rel(s.pts(max(0, s.d - L), s.d - 1, 18)), lambda k: 4.6 * k ** .6 * (.62 + .6 * soft(int(k * L) + t * 5, 3, 7)), lambda k, o: None if k < .7 and soft(int(k * L) + t * 4, int(o * 3) + 9, 4) > .25 + k else 's' if abs(o) < .42 and k > .35 else 'o' if abs(o) < .8 and k > .15 else 'r'); s.dead or sc.put(Cell({**{m: 'w' for p in q for m in near4(p) if q[p] != 'r' and m not in q}, **q}, True), X, Y, lift=s.up, shadow=False, z=.6)
        elif s.true and s.d > (6 if s.v > FANSPEED else 40):
            T = TRACE[l]; limb(px, rel(back), lambda k: (.9 + 1.7 * k) if l == 3 else 1.2, lambda k, o: None if k < .5 and kept(int(k * 40), int(o * 2) + s.t, .9 - k * 1.8) else ('W' if k > .5 else 'y' if k > .25 else 'o') if l == 3 else T[0] if k > .55 else T[1] if k > .25 else T[2]); sc.put(Cell(px, l > 1), X, Y, lift=s.up, shadow=False, z=.55)
        if not s.dead:
            if not s.true:                              # where its tail was a frame ago, a pale ghost: the flutter is seen in one frame
                g = {}; limb(g, rel(s.shaft(s.flutter(s.t - 1)))[:9], lambda k: 1.8 - k, lambda k, o: ('W' if k < .5 else 'y', 'o' if k < .5 else 'r', 'W' if k < .5 else 's')[l - 1]); sc.put(Cell(g, l > 1), X, Y, lift=s.up, shadow=False, z=.7)
            sc.put(Cell(shaft_px(l, rel(s.shaft(s.flutter(s.t))), near=-s.u[1]), l == 3), X, Y, lift=s.up, shadow=False, z=.75)
            sc.flat(Cell({(round(x - X), round(y - Y)): 'g' for x, y in s.pts(s.d - 12, s.d, 12)}), X, Y + 1)
def head(sc, at, up, way): sc.put(Cell(shaft_px(3, [(math.cos(math.radians(way)) * (i - 12), math.sin(math.radians(way)) * (i - 12)) for i in range(13)]), True), *at, lift=up, shadow=False, z=.8)
def straight(l, way, L=SHAFT, bend=0, n=12): a = math.radians(way); u, v = math.cos(a), math.sin(a); return [(u * (i / n - 1) * L - v * bend * math.sin(i / n * math.pi), v * (i / n - 1) * L + u * bend * math.sin(i / n * math.pi)) for i in range(n + 1)]
def sliver(l, L, ang, tip=False):                       # a broken end of the shaft: a long thin splinter, no vanes, one still has its head
    def f(u, v):
        if abs(u) > L / 2 or abs(v) > (1.1 if u < L * .2 else .7): return
        return {1: 'y' if tip and u > L / 2 - 2 else 'u' if v < 0 else 'w', 2: 'o' if u > L / 2 - 2 else 'w' if v < 0 else 'n', 3: 'W' if v < .3 else 's'}[l]
    return ink(shape(f, ang, (L, 3)))
def ground_arrow(c, l, x, y, way, n=26, steep=None):    # a spent arrow stands in the grass a while, shakes, goes
    a = math.radians(way); lean = steep if steep is not None else math.cos(a) * 9; H = 9
    def d(sc, k):
        j = math.sin(k * 2.2) * max(0, 1.6 - k * .2); q = {p: v for p, v in shaft_px(l, [(-lean * (1 - i / 10) + j * (1 - i / 10), -H * (1 - i / 10) - (0 if steep is None else 3 * (1 - i / 10))) for i in range(11)]).items() if p[1] < 1}
        if k > n - 7: q = {p: v for p, v in q.items() if kept(p[0], p[1], (n - k) / 7)}
        sc.put(Cell(q, l == 3), x, y, shadow=False); sc.flat(Cell({(i - 1, 1): 'w' for i in range(4)}), x, y)
    fx(c, n, d); cue(c, 'arrow-stands'); c.burst('lg', x, y, 1, 4, 1, lift=1.2, shape='leaf', rest=14, glow=False)
def stuck(f, l, way, deep=False, n=26, shake=True, up=0):  # it stays in the body and shakes: only the vanes are left out where it went deep
    c = f.c; t0 = c.t; a = math.radians(way); L = 8 if deep else 13; up_ = math.sin(a) < -.5; L = min(L, 9) if up_ else L; r = f.w * .42
    def g(s):
        k = c.t - t0
        if k >= n: s.over.remove(g) if False else None; return {}
        b = math.sin(k * 2.4) * max(0, 2.4 - k * .22) if shake else 0; P = straight(l, way, L); H = -s.high * .75 - up - tall(f)
        q = shaft_px(l, [(x - math.cos(a) * r * .5 - math.sin(a) * b * (1 - i / 12), y + math.cos(a) * b * (1 - i / 12) + H - (0 if abs(math.sin(a)) < .5 else 5 if up_ else 2)) for i, (x, y) in enumerate(P)])
        return q if k < n - 6 or c.t % 2 else {}
    f.over.append(g); f.peg = (c.t + n, way, l, g); return g
def tall(f): return dict(skeleton=8, ogre=8, banger=6).get(getattr(f, 'kind', ''), 0)      # these stand upright: the shaft sits in the chest
def has_arrow(f): return getattr(f, 'peg', None) and f.peg[0] > f.c.t
# ---- what stays in the ground, by level
def mark(c, x, y, way, l, L=22, n=44, pace=5):            # 1 a torn furrow with a lip of sod, 2 a scorched dash still red at its core, 3 a seared scar torn in pieces; it runs out under the arrow, pace px a frame
    a = math.radians(way); u, v = math.cos(a), math.sin(a); r = random.Random(round(x * 3 + y)); r0 = r.randrange(99); px = {}; hot = set(); far_ = {}
    for i in range(round(L)):
        k = i / L; w = (3.4, 4.6, 3.6 if soft(i, r0, 9) > .42 else 0)[l - 1] * math.sin(min(1, k * 1.6 + .08) * math.pi * .5) * (1 - k ** 4) + r.uniform(-.7, .5)
        for j in range(-3, 4):
            if abs(j) > w / 2 + .3 or w <= 0: continue
            q = (round(u * i - v * j), round((v * i + u * j))); far_[q] = i
            px[q] = ('w' if abs(j) < w / 2 - .6 else 'u' if j > 0 else 'g') if l == 1 else ('w' if abs(j) < w / 2 - .5 else 'n' if (i + j) % 3 else 'g') if l == 2 else ('w' if j < 1 else 's')
            if l == 2 and abs(j) < 1 and r.random() < .5: hot.add(q)
    def d(sc, k):
        g = max(0, k - n + 16) / 16; q = {p: ('o' if p in hot and k < 10 else 'r' if p in hot and k < 20 else ('W' if k < 7 and l == 3 else t)) for p, t in px.items() if far_[p] <= k * pace and kept(p[0] + 9, p[1] + 9, 1.05 - g)}; sc.flat(Cell(q, l > 1 and k < 20), x, y)
    fx(c, n, d)
def star(c, x, y, up, size=2):                          # his own white star at the strike, as built
    def d(sc, k):
        f = ((10, 11, 11, 10, 9, 8) if size > 1 else (9, 10, 10, 9, 8))
        if k // 2 < len(f): sc.over(STAR(f[k // 2]), x, y - up)
    fx(c, 12, d); c.burst('sseo', x, y + 1, up, 7, 2.2, None, 360, lift=1, life=16, streak=4)
@functools.lru_cache(maxsize=None)
def STAR(f): q = cell_of(f * 32, 63 * 16, 32, 32, 16, 16); return Cell(q.px, True)
def chalk(c, x, y, up, way, size=1.):                   # level 1: it snaps straight and the chalk is shaken off it, two slivers swept back off the shaft and flakes that float down
    a = math.radians(way); u, v = math.cos(a), math.sin(a)
    def d(sc, k):
        q = {}; o = (1.5, 3.5, 5.5, 7, 8)[k] * size; L = (6, 10, 11, 8, 4)[k] * size
        for j, m, dg, z_ in ((-1, 0, 17, 1.25), (1, 0, 40, .6), (-1, 1.2, 44, .5))[:2 + (size > 1)]:
            e = math.radians(way + 180 + j * dg); g = 7 * m; p0 = (-u * (g + k * 1.5) - v * j * o, -v * (g + k * 1.5) + u * j * o); limb(q, [p0, (p0[0] + math.cos(e) * L * z_, p0[1] + math.sin(e) * L * z_)], lambda t: 2.4 * (1 - t) + .5, lambda t, z: 'W' if t < .7 else 'y')
        sc.put(Cell(ink(q) if k < 3 else q, True), x, y, lift=up, shadow=False, z=.9)
    fx(c, 5, d)
    for i in range(round(5 * size)): c.bit(x, y + 1, up, -u * random.uniform(.2, .9) + random.uniform(-.6, .6), random.uniform(-.5, .5), random.uniform(.5, 1.2), .05, 30, 'We', shape='flake', sway=.5, rest=18, glow=False)
def flare(c, x, y, up, way, size=1.):                   # level 2: the coal takes the wind and catches: a torn bloom of flame, its tongues blown back along the shaft
    seed = random.randrange(99)
    def d(sc, k):
        L = (8, 15, 17, 14, 9)[k] * size; W = (5, 7.5, 7, 5.4, 3)[k] * size
        def f(u, v):
            w = -(u - 5 * size); z = w / (L + 5 * size)
            if not 0 <= z <= 1: return
            h = W * math.sin(min(1, z * 2.6 + .12) * math.pi * .5) * (1 - z ** 1.6) * (.6 + .8 * soft(int(w) - k * 3 + seed, int(v * .8), 5)); j = abs(v) / max(.2, h)
            return None if j > 1 else 's' if j < .5 and z < .6 else 'o' if j < .8 else 'r'
        q = shape(f, way, (24 * size, 12 * size)); q and sc.put(Cell(ink(q), True), x, y, lift=up, shadow=False, z=.9)
    fx(c, 5, d); c.burst('ember', x, y + 1, up, round(6 * size), 1.8, way + 180, 120, lift=1.2, life=18); c.lit(x, y + 3, 14 * size, 4, 's')
def chips(c, l, x, y, up, way, n=5, power=2.):          # what flies when an arrow bites
    back = way + 180
    if l == 1: c.burst('Wee', x, y + 1, up, n, power, back, 130, lift=1.4, streak=3, life=14, glow=False); c.burst('rrw', x, y + 1, up, max(2, n // 2), power * .6, back, 120, lift=1.6, shape='quill', rest=26, sway=.3, glow=False, g=.12)
    if l == 2: c.burst('sorw', x, y + 1, up, n + 3, power * 1.1, back, 140, lift=1.6, streak=4, life=20); c.burst('orw', x, y + 1, up, n // 2, power * .5, back, 120, lift=1.8, shape='flake', rest=24, g=.14)
    if l == 3: c.burst('Wsse', x, y + 1, up, n + 2, power * 1.5, back, 100, lift=.9, streak=6, life=15, g=.08)
def drive(f, h_way, v, stun=22, big_ok=True, **k): a = math.radians(h_way); f.hit(math.cos(a) * v, math.sin(a) * v, stun=stun, scrap=False, **k)
# ---- today's blows, as near as they can be drawn: only the arrow is handed in
def loose(h, way=None, true_at=None, on=None, steady=None, v=SPEED, done=(), reach=150):
    c = h.c; x, y, up = h.nose(); way = h.way() if way is None else way; return Arrow(c, h.l, x, y, up, way, v, true_at and true_at - (13 if h.dir in ('left', 'right') else 10), on, reach, done, steady)
def snap(h, size=1):                                    # the string goes: air pushed off the bow, by level
    c, l = h.c, h.l; x, y, up = h.nose(); a = h.way(); cue(c, 'loose'); c.burst(('We', 'or', 'Ws')[l - 1], x, y + 1, up, 3 + 2 * size, 1.6, a, 70, lift=.4, g=.03, life=8, streak=3)
def quick(h, fn, back=2, wind=(2, 2, 2)):               # light 1: from the hip, his heel slips back
    keys.tap('light'); cue(h.c, 'draw'); yield from h.ease(wind[0], 'bow_loose', 0, 1, 1); yield from h.ease(wind[1], 'bow_loose', 1, 0, 0); yield from h.ease(wind[2], 'bow_loose', 2, 0, -1.4)
    fn(); snap(h); yield from h.ease(2, 'bow_loose', 3, -back, -2.6); h.c.dust(h.x - 4 * h.f, h.y, 2, -h.f); yield from h.ease(3, 'bow_loose', 4, 0, -.6)
def kneel(h, fn, go=3):                                 # light 2: he goes down into it
    keys.tap('light'); cue(h.c, 'draw'); yield from h.ease(2, 'bow_loose', 0, go, 2, 2); yield from h.ease(2, 'bow_loose', 1, 0, 1, 3); yield from h.ease(3, 'bow_loose', 2, 0, -1, 4)
    fn(); snap(h); yield from h.ease(2, 'bow_loose', 3, -1, -2, 4); yield from h.ease(3, 'bow_loose', 4, 0, -1, 3)
def fan_ways(h, table=FAN): n, deg = table[h.l]; return [h.way() + (i / (n - 1) - .5) * deg for i in range(n)]
def fan(h, one, table=FAN, key='light', back=4):        # light 3 as he loves it: 3, 5, 7 arrows on one arc; he braces, the cape flies, his feet slide
    c = h.c; keys.tap(key); cue(c, 'draw-wide'); yield from h.ease(2, 'bow_loose', 0, -1, 1.5, 0); yield from h.ease(2, 'bow_loose', 1, 0, 0); yield from h.ease(3, 'bow_loose', 2, 0, -1.6)
    for w in fan_ways(h, table): one(w)
    snap(h, 3); cue(c, 'fan-looses' if key == 'light' else 'volley-looses'); x0 = h.x; yield from h.ease(3, 'bow_loose', 3, -back, -3.4); c.dust(h.x - 2 * h.f, h.y, 5, -h.f); slide(c, x0, h, back); yield from h.ease(4, 'bow_loose', 4, 0, -1); yield from h.ease(3, 'bow_loose', 5, 0, 0)
def slide(c, x0, h, back):                              # his heels in the turf
    if h.dir in ('left', 'right'): X, Y, f = h.x, h.y, h.f; fx(c, 34, lambda sc, k: sc.flat(Cell({(i * f, j): 'w' if j != 1 else 'g' for i in range(-3, back + 2) for j in (0, 3) if k < 22 or kept(i, j, (34 - k) / 12)}), X, Y))
def bite(level_done=False):                             # what today's arrow does to a body
    def on(a, f):
        l, c = a.l, a.c; drive(f, a.way, .9); x, y = a.at; chips(c, l, x, y, a.up, a.way); stuck(f, l, a.way, n=18); cue(c, 'hit-' + f.kind); l == 3 and star(c, x, y, a.up, 1); dying(f, 1)
    return on
def broken(f):                                          # it breaks; the kit's ball of blue smoke is left out, thin dust in its place
    c = f.c; cue(c, 'breaks-' + f.kind); n = len(c.puffs); m = len(c.pieces); f.wreck(1.7, 6 if getattr(c, 'tidy', False) else 9, .9 if f.vx > .02 else -.9 if f.vx < -.02 else 0)   # the pieces go the way of the blow
    for p in c.pieces[m:]: p.rest = 24 if getattr(c, 'tidy', False) else 34
    c.puffs = c.puffs[:n]; f.hidden = True
    for i in range(4): c.puff(f.x + random.uniform(-8, 8), f.y, random.uniform(2, 9), 3.6, 'Wybn', 16, vx=random.uniform(-.7, .7), vu=.3, wait=i % 2)
def dying(f, n):                                        # so many hits and it breaks
    f.hp -= n
    if f.hp <= 0 and not getattr(f, 'gone', False): f.gone = True; f.stunned = 99; later(f.c, 5, lambda: broken(f))
def volley(h, on=None):                                 # the heavy, today's: the half circle
    yield from fan(h, lambda w: loose(h, w, None, on or bite(), v=FANSPEED, reach=76), VOLLEY, 'heavy', 3)
def charged(h, n=30, hold=8, on=None, walk=0):          # the held heavy, today's: motes drawn in, the star, one long arrow through all on its line
    c, l = h.c, h.l; keys.press('heavy', 1); t0 = c.t; M = (4, 6, 8)[l - 1]; col = ('se', 'or', 'Ws')[l - 1]; full = n; cue(c, 'draw-held')
    def st(sc):
        k = c.t - t0; x, y, up = h.nose(); x -= h.dirv()[0]
        if k < full:
            for m in range(M):
                g = (k * 2 + m * 16 / M) % 16; r = 14 * (1 - g / 16) + 1; a = m * math.tau / M + g * .15
                if r >= 2: sc.put(Cell({(round(math.cos(a) * r), round(math.sin(a) * r)): col[0], (round(math.cos(a) * r - math.cos(a - .4)), round(math.sin(a) * r - math.sin(a - .4))): col[1]}, True), x, y, lift=up, shadow=False, z=3)
        f = (None if k < 7 else 0 if k < 15 else 1 if k < full else 2 + (k // 2) % 2 if k < full + 6 else 1) if l < 3 else (None if k < 7 else 0 if k < 15 else 1 if k < 20 else 2 if k < full else 3 + min(3, k - full) if k < full + 5 else 2 + 5 * ((k // 2) % 2))
        if f is not None: sc.over(STAR(f + (0, 4, 8)[l - 1]), x, y - up)
        if k == full: keys.stage(1); cue(c, 'star-full')
    h.star = st; h.tilt = 0
    for k in range(full + hold): h.act = 'bow_walk'; h.i = 0; h.tilt = -1.2 * min(1, k / 12); h.shy = .6 if k > full else 0; yield
    h.star = None; h.shy = 0; keys.let('heavy'); cue(c, 'pierce-looses'); c.stop = 2; c.jolt = 3; a = pierce(h, on); yield from h.ease(2, 'bow_loose', 3, -5, -3.5); c.dust(h.x, h.y, 5, -h.f); slide(c, 0, h, 5); yield from h.ease(6, 'bow_loose', 4, 0, -1); yield from h.rest(4)
def pierce(h, on=None):
    def through(a, f): drive(f, a.way, 2.2, 26); x, y = a.at; chips(h.c, h.l, x, y, a.up, a.way, 7, 2.6); cue(h.c, 'pierced-' + f.kind); star(h.c, f.x, f.y, a.up, 2) if h.l == 3 else None; dying(f, 4); on and on(a, f); return True
    a = loose(h, None, None, through, v=12, reach=210); a.long = 26; a.from_ = 0; a.lit = False; return a
def close(c, go, most):                                 # as long as his own script; the last action stands 15 frames before the loop
    end = [None]
    def g(): yield from go(); end[0] = len(c.sc.frames)
    fr = c.film(g(), n=480); n = end[0] or 480; print(f'TOO LONG {n} of {most}' if n > most else n); fr = fr[:n]; return fr
def filmed(name, most):
    def deco(fn):
        @functools.wraps(fn)
        def run(level):
            CUES.clear(); c, go = fn(level); fr = close(c, go, most); d = os.path.join(HERE, *['..'] * 4, 'agent/scratch/weapons/ebur/cues'); os.makedirs(d, exist_ok=True)
            open(f'{d}/{name}_{level}.txt', 'w').write(f'{name}_{level} {len(fr)} ' + ' '.join(f'{a}:{b}' for a, b in dict.fromkeys(CUES) if a < len(fr)) + '\n'); return fr
        return run
    return deco
@filmed('arms', 90)
def arms(level):
    c = Field2(); h = Archer(c, 24, 64, level)
    def go():
        keys.say(('IVORY: CHALK FLAKES OFF IT', 'THE EMBER VEIN: A HOT SPOT RUNS IN IT, IT DRIPS', 'THE BOW OF LIGHT: SPARKS RISE OFF IT')[level - 1])
        yield from h.stand(18); yield from h.go(46, 0); yield from h.go(70, 0, True); h.x = round(h.x); yield from h.stand(24)
    return c, go
SCENES = dict(arms=arms); LEVELS = {}
# ---- a, room to fly
def slap(a, f):                                         # too near: the shaft still swings, its side cracks across the body: that makes the room
    c, l = a.c, a.l; x, y = a.at; big = f.big; cue(c, 'slap-' + f.kind); f.over_ = 0; u = a.u; seed = c.t
    if big: drive(f, a.way, 1, 10)
    else: f.hit(u[0] * 3.5, u[1] * 3.2, 2.2, 22, scrap=False)
    c.stop = 2; c.jolt = 2; f.flash = 1 if l == 3 else 2
    def d(sc, k):                                       # it swings round its head from behind to broadside and wraps
        th = (55, 90, 100, 104)[k]; L = 18; n = 14; bend = (.6, 1.6, 2.4, 1.2)[k]; P = []
        for i in range(n + 1): q = (i / n - .5); w = a.way + th; e = math.radians(w); P.append((math.cos(e) * q * L - u[0] * bend * (4 * q * q), math.sin(e) * q * L - u[1] * bend * 4 * q * q))
        s = {}
        if k < 3:                                       # the air it cuts: a short torn sheet behind the swung end
            for g in range(18): t = g / 17; e = math.radians(a.way + 180 + lerp(0, th - 90 + 60, t)); limb(s, [(math.cos(e) * r, math.sin(e) * r) for r in (7 + 3 * (1 - t), 14)], lambda z: 1.4, lambda z, o: None if soft(g, int(z * 5) + seed, 3) > .3 + t * .8 else ('W' if z > .5 else 'e') if l == 1 else ('o' if z > .5 else 'r') if l == 2 else ('W' if z > .4 else 'y'))
        sc.put(Cell({**(ink(s) if s else {}), **shaft_px(l, P)}, l == 3), x + u[0] * 2, y + u[1] * 2 + 1, lift=a.up, shadow=False, z=4)
    fx(c, 4, d); chips(c, l, x, y, a.up, a.way, 6, 2.2)
    def broke():
        cue(c, 'shaft-breaks')
        for s in (-1, 1): c.pieces.append(Piece(sliver(l, 9 if s > 0 else 7, 70 * s, s > 0), x - u[0] * 4 + s * 3, y + 5, max(2, a.up - 5), -u[0] * .35 + s * .45, .5 + .25 * (s > 0), 1.3, .24, .34, rest=22, glow=l == 3))
        if l == 3: c.burst('WWs', x, y + 1, a.up, 8, 2, None, 360, lift=1.4, shape='shard', rest=12, streak=0, life=18)
    later(c, 4, broke); dying(f, 1)
def room(h):                                            # what a true arrow does: deep, the foe dragged a tile back on its line
    def on(a, f):
        if not a.true: slap(a, f); return False
        c, l = a.c, a.l; x, y = a.at; cue(c, 'deep-' + f.kind); v = 3.1 if abs(a.u[0]) > .5 else 1.2; drive(f, a.way, v if not f.big else 3.4, 26); stuck(f, l, a.way, True, 40); chips(c, l, x, y, a.up, a.way, 8, 2.6); c.jolt = max(c.jolt, 1); c.stop = max(c.stop, 1)
        mark(c, f.x + a.u[0] * 2, f.y + 1, a.way, l, 20 if not f.big else 9); f.c.dust(f.x, f.y, 3, -1 if a.u[0] > 0 else 1)
        if l == 2: flare(c, x, y, a.up, a.way, 1.1)
        if l == 3: star(c, x, y, a.up)
        dying(f, 3); return l == 3 and len(a.done) < 3
    return on
def steadies(a):                                        # the moment it stops trembling, by level
    c, l = a.c, a.l; x, y = a.at
    if l == 1: chalk(c, x - a.u[0] * 8, y - a.u[1] * 8, a.up, a.way, .8 if a.v == FANSPEED else 1.1)
    if l == 2: a.lit = True; flare(c, x, y, a.up, a.way, .8 if a.v == FANSPEED else 1.1)
    if l == 3: star(c, x, y, a.up, 1); a.v == SPEED and mark(c, x, y + 2, a.way, 3, 44, 40, SPEED)
def A(h, w=None, at=48, v=SPEED): return loose(h, w, at, room(h), steadies, v)
def shot_true(h):                                       # out of the held draw it never trembles
    def f(): a = loose(h, None, None, room(h)); a.from_ = 0; a.lit = h.l == 2; x, y, up = h.nose(); chalk(h.c, x, y, up, a.way, .8) if h.l == 1 else flare(h.c, x, y, up, a.way, .8) if h.l == 2 else star(h.c, x, y, up, 1); return a
    return f
def held(h, n, go, fn):
    keys.press('light'); cue(h.c, 'draw-held'); yield from h.ease(3, 'bow_loose', 1, 0, 0); yield from h.drawn(n, go); keys.let('light'); fn(); snap(h, 2); yield from h.ease(2, 'bow_loose', 3, -3, -3); yield from h.ease(4, 'bow_loose', 4, 0, -1); yield from h.rest(3)
@filmed('a_light', 210)
def a_light(level):
    c = Field2(); h = Archer(c, 42, 62, level); a = Mob(c, 72, 62, 'crab', hp=7); b = Mob(c, 158, 60, 'skeleton', hp=5 if level > 2 else 3); d = Mob(c, 196, 42, 'wolf', hp=3); e = Mob(c, -40, 62, 'crab', hp=4)
    def go():
        keys.say('TOO NEAR: THE SHAFT STILL SWINGS, IT SLAPS'); yield from h.stand(12); yield from quick(h, lambda: A(h), 5); yield from h.rest(3); yield from h.stand(8)
        yield from h.go(-14, 0); h.dir = 'right'; keys.say('THREE TILES OF ROOM: IT FLIES TRUE'); yield from h.stand(4); yield from quick(h, lambda: A(h), 3); yield from h.rest(3); yield from h.stand(12)
        keys.say('LIGHT 2, KNEELING: TRUE AFTER TWO TILES'); yield from kneel(h, lambda: A(h, None, 32)); b.way = lambda: (104, 62); d.way = lambda: (106, 38); d.speed = 2.4
        keys.say('LIGHT 3, THE FAN: ALL STEADY ON ONE ARC'); yield from h.ease(5, 'bow_loose', 5, 0, 0, 0); yield from fan(h, lambda w: A(h, w, 48, FANSPEED)); b.way = d.way = None; e.way = lambda: (h.x - 27, 62); e.x = max(e.x, -12); e.speed = 2.4; yield from h.stand(3); yield from h.go(35, 0, True); yield from h.stand(9)
        h.dir = 'left'; keys.say('ONE FROM BEHIND: SLAPPED OFF'); yield from quick(h, lambda: A(h), 4); yield from h.rest(2); e.way = lambda: (h.x - 56, 62)
        keys.say('HELD: TRUE FROM THE STRING ON'); keys.stick(1); h_go = -1.2; yield from held(h, 20, h_go, shot_true(h)); keys.stick(); yield from h.stand(24)
    return c, go
SCENES['a_light'] = a_light
@filmed('a_big', 210)
def a_big(level):
    c = Field2(ground='heath'); h = Archer(c, 58, 62, level); a = Mob(c, 92, 62, 'banger', hp=15); b = Mob(c, 168, 46, 'crab', hp=5)
    def go():
        keys.say('TOO BIG TO SHOVE'); yield from h.stand(14); yield from quick(h, lambda: A(h), 3); keys.say('SO THE SLAP THROWS HIM BACK: ROOM'); yield from h.ease(7, 'bow_loose', 4, -26, -4); c.dust(h.x, h.y, 6, -1); yield from h.rest(4); a.way = lambda: (h.x, h.y); a.speed = .5; yield from h.stand(6)
        yield from quick(h, lambda: A(h), 3); yield from h.rest(3); yield from h.stand(5); keys.say('TRUE, THEY SINK IN AND STAY IN ITS HIDE'); b.way = lambda: (118, 48); yield from kneel(h, lambda: A(h, None, 32)); yield from h.ease(4, 'bow_loose', 5, 0, 0, 0); yield from fan(h, lambda w: A(h, w, 48, FANSPEED)); yield from h.stand(6)
        keys.say('HELD, WALKING BACK: TRUE FROM THE STRING'); keys.stick(-1); yield from held(h, 16, -.6, shot_true(h)); keys.stick(); yield from h.stand(6); keys.say(); yield from quick(h, lambda: A(h, None, 32), 2); yield from h.stand(36)
    return c, go
@filmed('a_fight', 232)
def a_fight(level):
    c = Field2(night=True); c.tidy = True; h = Archer(c, 36, 60, level); w = Mob(c, 108, 60, 'wolf', hp=7); s = Mob(c, 176, 60, 'skeleton', hp=4); i = Mob(c, 186, 34, 'imp', hp=2); o = Mob(c, 215, 62, 'ogre', hp=40); k = Mob(c, 190, 84, 'crab', hp=3)
    def go():
        keys.say('NIGHT. THE WOLF IS TOO NEAR'); w.way = lambda: (h.x + 22, h.y); w.speed = 1.8; yield from h.stand(5); yield from h.go(22, 0); yield from quick(h, lambda: A(h), 4); w.way = None; keys.say('SLAPPED OFF: ROOM')
        s.way = lambda: (142, 60); s.speed = 1.6; yield from h.go(-22, 0); h.dir = 'right'; yield from quick(h, lambda: A(h), 3); yield from h.rest(2); w.hp = min(w.hp, 3); yield from kneel(h, lambda: A(h, None, 32)); i.way = lambda: (118, 34); k.way = lambda: (120, 84); i.speed = k.speed = 2.6; o.way = lambda: (138, 60); o.speed = 1.6; yield from h.ease(4, 'bow_loose', 5, 0, 0, 0); yield from h.stand(5)
        keys.say('THE FAN: SEVEN LINES OF LIGHT'); yield from fan(h, lambda q: A(h, q, 48, FANSPEED)); i.way = k.way = None; yield from h.stand(3); keys.say('THE HEAVY, AS IT IS'); yield from volley(h); yield from finish(h, o); yield from h.stand(21)
    return c, go
def finish(h, o):                                       # the end of each fight: the ogre is on him, one blow taken, a roll past it, the charge from three tiles off
    c = h.c; o.stunned = 0; o.vx = 0; o.dir = 'left'; o.way = lambda: (h.x + 41, h.y - 2); o.speed = max(1.5, min(5.5, (o.x - h.x - 41) / 7)); n = 0
    while o.x - h.x > 44 and n < 18: n += 1; o.stunned = 0; yield
    o.way = None; o.dir = 'left'; o.stunned = 0; o.show = 'wind'; cue(c, 'club-goes-up')
    for _ in range(5): o.stunned = 0; yield
    o.show = 'hit'; c.thud(o.x - 36, o.y + 2, .8); h.flash = 2; yield; yield
    o.show = 'wind'; yield from h.hurt(-6); o.show = None; keys.say('ROLL: MAKE ROOM'); yield from h.roll(min(138, o.x + 60) - h.x, 13); h.dir = 'left'; o.dir = 'right'; o.hp = 4; keys.say('THE CHARGE, AS IT IS'); yield from charged(h, 20, 8)
def turned(name, first, hp=8, foes=('crab', 'crab')):         # the chain on one foe looking up, a step, the same looking down
    @filmed(name, 150)
    def scene(level):
        c = Field2(); c.tidy = True; h = Archer(c, 88, 92, level, 'up'); a = Mob(c, 88, 36, foes[0], hp=hp); b = Mob(c, 88, 78, foes[1], hp=hp); b.hidden = True
        def go():
            keys.say('LOOKING UP'); yield from h.stand(5, 'up'); yield from first(h, a); yield from h.stand(3); yield from h.go(0, 24 - h.y, True); keys.say('LOOKING DOWN'); b.hidden = False; b.y = 78; yield from h.stand(4, 'down'); yield from first(h, b); yield from h.stand(16 if first is c_chain else 22)
        return c, go
    return scene
def a_chain(h, f):
    yield from quick(h, lambda: A(h), 2); yield from h.rest(2); yield from kneel(h, lambda: A(h, None, 32)); yield from h.ease(2, 'bow_loose', 5, 0, 0, 0); yield from fan(h, lambda w: A(h, w, 44, FANSPEED), back=3)
SCENES.update(a_big=a_big, a_fight=a_fight, a_updown=turned('a_updown', a_chain))
# ---- b, split
class Splinter(Arrow):                                  # a third of the shaft that goes on behind him
    def draw(s, sc):
        if s.fade > 3: return
        x, y = s.at; q = {}; limb(q, [(-s.u[0] * (30 - 7 * s.fade), -s.u[1] * (30 - 7 * s.fade)), (0, 0)], lambda k: .6 + 2.6 * k * (1.25 - k) * 2, lambda k, o: None if k < .3 and kept(int(k * 30), 1, .7 - k) else ('W' if o < 0 else 's') if k > .75 else 's' if o < .2 else 'u' if k > .4 else 'w'); sc.put(Cell(ink(q)), x, y, lift=s.up, shadow=False, z=.7)
def peel(c, l, x, y, up, way):                          # the shaft in him opens lengthwise, nock first, its halves curl away from each other
    tone = {1: ('u', 's', 'W'), 2: ('w', 'r', 'o'), 3: ('y', 'W', 'W')}[l]; a = math.radians(way); S_ = (1, .7)[abs(math.sin(a)) > .7]
    def half(j, th, L=21, w=3 if l != 2 else 1.9):
        L *= S_; P = [(math.cos(a) * 2, math.sin(a) * 2)]; n = 14
        for i in range(n): e = math.radians(way + 180 - j * th * ((i + 2) / n) ** .8); P.append((P[-1][0] + math.cos(e) * L / n, P[-1][1] + math.sin(e) * L / n))
        return limb({}, P, lambda k: w * (1 - .57 * k), lambda k, o: tone[0] if o * j < -.15 else tone[2] if k < .3 else tone[1])
    def d(sc, k):
        th = (10, 34, 56, 70, 78, 84, 86)[k]; q = ink({**half(1, th), **half(-1, th)}); sc.put(Cell(q, l > 1), x, y + 1, lift=up, shadow=False, z=5)
        if k < 3 and (l != 2 or abs(math.cos(a)) > .5): # the crack itself: a jagged white slit running down between them
            z = {}; limb(z, [(-math.cos(a) * (3 + i * 3.4) - math.sin(a) * (1.6 if i % 2 else -1.6), -math.sin(a) * (3 + i * 3.4) + math.cos(a) * (1.6 if i % 2 else -1.6)) for i in range(7 - k)], lambda t: 1.8 * (1 - t) + .8 if l != 2 else .8, lambda t, o: 's' if l == 2 else 'W'); sc.put(Cell(z, True), x, y + 1, lift=up, shadow=False, z=5.1)
    fx(c, 7, d)
    def fall():
        for j in (1, -1): c.pieces.append(Piece(ink({p: v for p, v in half(j, 34, 12, 1.7).items()}), x - math.cos(a) * 8, y + 1 - math.sin(a) * 8, up + j * 4 * abs(math.cos(a)), -math.cos(a) * .6 - math.sin(a) * j, -math.sin(a) * .6 + .5 * j, 1.6, .2, .3, rest=16 if l < 3 else 1, glow=l == 3))
    later(c, 7, fall)
def pop(c, x, y, up, size=1.):                          # level 2: burned down to its point it bursts: torn tongues out of one place, hollow from within, then smoke
    seed = random.randrange(99); rr = random.Random(seed); T = [(-90 + rr.uniform(-16, 16), 1.35), (-140 + rr.uniform(-12, 12), 1.05), (-42 + rr.uniform(-12, 12), 1.1), (178, .8), (8, .95), (-112, .7), (-64, .75), (60, .45), (130, .4)]
    def d(sc, k):
        R = (9, 16, 20, 21, 20, 18)[k] * size; H = (0, 0, .2, .45, .66, .8)[k]; q = {}
        for a in range(-24, 25):
            for b in range(-30, 18):
                g = math.atan2(b, a); r = math.hypot(a, b * 1.12); e = R * max([.46] + [n_ * max(0, 1 - abs((math.degrees(g) - w_ + 180) % 360 - 180) / 26) ** .8 for w_, n_ in T]) * (.78 + .44 * soft(a + seed, b - k * 2, 3))
                if r > e or r < e * H - (soft(a + seed, b, 3) - .5) * 5: continue
                z = r / e + k * .1; q[a, b] = 'W' if z < .4 else 's' if z < .68 else 'o' if z < .92 else 'r' if k < 4 else 'w'
        sc.put(Cell(ink(q) if k < 4 else q, True), x, y + 3, lift=up, shadow=False, z=6)
    fx(c, 6, d); c.lit(x, y, 30 * size, 4); c.burst('ember', x, y + 1, up, round(14 * size), 3.2, None, 360, lift=2, life=24); c.jolt = max(c.jolt, 4); cue(c, 'pops')
    for i in range(6): c.puff(x + random.uniform(-9, 9), y - 1, up + random.uniform(0, 8), 5, 'ybnw', 22, vx=random.uniform(-.8, .8), vu=.6, wait=4 + i % 3)
    r = random.Random(seed); px = {(a, b): 'n' if math.hypot(a, b * 2.3) < 7 + r.uniform(-2, 2) else 'w' if (a + b) % 2 else 'g' for a in range(-13, 14) for b in range(-6, 7) if math.hypot(a, b * 2.3) < 11 + r.uniform(-3, 2)}
    fx(c, 48, lambda sc, k: sc.flat(Cell({p: ('r' if v == 'n' and k < 16 and (p[0] * 3 + p[1] * 5) % 7 == 0 else v) for p, v in px.items() if k < 32 or kept(p[0] + 20, p[1] + 20, (48 - k) / 16)}), x, y))
def rift(h, f, way, x, y, done, L=78, n=46):            # level 3: the split does not stop at the shaft: a seam tears open in the ground from under it, like a log along its grain; who stands on it is thrown to its two sides
    c = h.c; cue(c, 'seam-tears'); a = math.radians(way); u, v = math.cos(a), math.sin(a) * .8; r = random.Random(round(x)); knots = [0]
    while len(knots) < 12: knots.append(max(-3, min(3, -knots[-1] * .6 + r.uniform(-2.4, 2.4))))
    seed = r.randrange(99); fib = [(r.uniform(.1, .8), r.choice((-1, 1)), r.uniform(4, 9)) for _ in range(9)]; side = .62 if abs(u) > .7 else 1.
    def mid(i): q = i / 12; m = int(q); return lerp(knots[min(11, m)], knots[min(11, m + 1)], q - m)
    def d(sc, k):
        run = min(L, 12 + 15 * k); W = (4, 8, 12, 15, 16, 16)[min(5, k)] * (1 if k < 20 else max(.06, 1 - (k - 20) / 12)); flat, glow = {}, {}
        for i in range(round(run)):
            z = i / L; tip = min(1, (run - i) / 14); w = W * min(1, .35 + z * 3.2) * (1 - z ** 2.2) ** .8 * tip * (.75 + .5 * soft(i, seed, 4)); o = mid(i)
            for j in range(-12, 13):
                if w < 1.1: continue
                g = (j / side - o * 1.) / max(.4, w / 2); p = (round(u * i - v * j), round(v * i + u * j))
                if abs(g) <= 1:
                    if k < 5: glow[p] = 'W' if abs(g) < .75 - .1 * k else 's' if g < 0 else 'o'
                    elif k < 11: (glow if abs(g) < .5 else flat)[p] = 's' if abs(g) < .22 else 'o' if abs(g) < .5 else 'k'
                    else: flat[p] = 'k' if g < .35 or k > 28 else 'n'
                elif abs(j / side - o) <= w / 2 + 2.2 and w > 1.4: flat.setdefault(p, ('W' if k < 14 else 'y' if k < 24 else 'u') if j < 0 else 'w')
        if 2 <= k < 26:                                 # the fibres that still hold it, one by one they snap
            for z, s_, long in fib:
                if z * L < run - 8 and k < 9 + z * 20: i = z * L; w = W * .5 * side; o = mid(i) * side; P = [(u * i - v * (o - w), v * i + u * (o - w)), (u * (i + s_ * long) - v * (o + w), v * (i + s_ * long) + u * (o + w))]; limb(glow if k < 9 else flat, P, lambda t: 1, lambda t, q: 'W' if k < 14 else 'y')
        if k > n - 12: flat = {p: q for p, q in flat.items() if kept(p[0] + 20, p[1] + 20, (n - k) / 12)}
        sc.flat(Cell(flat), x, y); glow and sc.flat(Cell(glow, True), x, y)
        if k < 6: i = run - 6; c.burst('Wso', x + u * i, y + v * i + 1, 2, 2, 1.8, -90, 120, lift=1.8, streak=3, life=16); c.burst('dirt', x + u * i, y + v * i + 1, 1, 2, 1.3, None, 360, lift=1.7, shape='chip', rest=22, glow=False)
    fx(c, n, d)
    def hits():
        for k in range(6):
            for q in list(c.foes):
                if q in done or q.hidden or q is f: continue
                i = (q.x - x) * u + (q.y - y) * v; j = -(q.x - x) * v + (q.y - y) * u
                if 0 < i < min(L, 12 + 15 * k) + 4 and abs(j) < 18: done.add(q); s_ = 1 if j > 0 else -1; q.hit((u * .6 - v * s_ * 1.6) * 1.4, (v * .6 + u * s_ * 1.0) * 1.4, 1.8, 26, scrap=False); cue(c, 'thrown-' + q.kind); dying(q, 2)
            yield
    c.go(hits())
def cleft(f, way):                                      # split too: its upper half slides off on the seam of light, tips, lies beside the lower; both go to light from the cut on
    c = f.c; cue(c, 'falls-in-two-' + f.kind); f.stunned = 0; f.over = []; q = f.cell().px; ys = [p[1] for p in q]; cut_ = round(min(ys) + (max(ys) - min(ys)) * .6) - 1; seed = random.randrange(99); edge = lambda x: cut_ + round(2.6 * (soft(x, 3, seed) - .5) * 2); X, Y, G = f.x, f.y, f.lift; f.hidden = True; s_ = 1 if math.cos(math.radians(way)) >= 0 else -1
    top = {p: 'W' if p[1] >= edge(p[0]) - 1 else v for p, v in q.items() if p[1] <= edge(p[0])}; bot = {p: 'W' if p[1] <= edge(p[0]) + 1 else v for p, v in q.items() if p[1] > edge(p[0])}; my = sum(p[1] for p in top) / max(1, len(top)); T0 = {(p[0], round(p[1] - my)): v for p, v in top.items()}; seam_ = {(p[0], round(p[1] - my)) for p in top if p[1] >= edge(p[0]) - 1}
    turn_ = 78 if max(ys) - min(ys) > max(p[0] for p in q) - min(p[0] for p in q) + 2 else 172       # a tall one lies down, a wide one lands on its back
    def going(px, k, up=1): return px if k < 24 else {p: v if soft(p[0] + 40, p[1] + 40, seed) + .12 < 1 - (k - 24) / 14 else 's' for p, v in px.items() if soft(p[0] + 40, p[1] + 40, seed) < 1 - (k - 24) / 14}
    def d(sc, k):
        hot = 'W' if k < 5 else 's' if k < 11 else 'o' if k < 18 else 'w'; t = min(1, k / 9); ang = s_ * turn_ * t * t; T1 = {p: hot if p in seam_ else v for p, v in T0.items()}; R = rot(Cell(T1), ang).px if ang else T1; low = max(p[1] for p in R); air = lerp(-my, 0, t * t) + (5 if turn_ < 90 else 11) * math.sin(t * math.pi); x = X + s_ * (3 + 19 * t)
        b_ = {p: hot if p[1] <= edge(p[0]) + 1 else v for p, v in bot.items()}; sag = 1 - .3 * min(1, max(0, k - 5) / 7) ** 2; b_ = {(p[0], round(p[1] * sag)): v for p, v in b_.items()}
        sc.put(Cell(going(b_, k)), X - s_ * 2 * t, Y, shadow=False, z=0); sc.put(Cell(going({(p[0], p[1] - (low if t >= 1 else round(low * t))): v for p, v in R.items()}, k)), x, Y + 1 - 9 * t, lift=max(0, air) if t < 1 else 0, shadow=False, z=.2)
        if k == 9: cue(c, 'half-lands'); c.dust(x, Y - 8, 5, s_); c.jolt = max(c.jolt, 1)
        if 22 < k < 36 and k % 2: c.rise_('Wse', X + random.uniform(-8, 22) * s_, Y + 2, 3, 1, 3, .6, 16)
    fx(c, 39, d)
def split(h, a, f):
    c, l = h.c, h.l; x, y = a.at; way, g = f.peg[1], f.peg[3]; g in f.over and f.over.remove(g); f.peg = None; cue(c, 'splits'); c.stop = 2; c.jolt = 3; peel(c, l, x, y, a.up + tall(f) * .5, a.way); chips(c, l, x, y, a.up, a.way, 8, 2.8); u, v = a.u
    if l == 1:
        drive(f, a.way, 2.2, 28)
        def on(s, q): drive(q, s.way, 1.8, 20); chips(c, 1, *s.at, s.up, s.way); cue(c, 'splinter-' + q.kind); dying(q, 2)
        for w in (-24, 0, 24): Splinter(c, 1, f.x + u * f.w * .5, f.y + 1 + v * 4, a.up, a.way + w, 7, None, on, 54, {f}); 
        mark(c, f.x + u * 6, f.y + 2 + v * 5, a.way, 1, 18); dying(f, 3)
    if l == 2:
        f.shake = True; f.stunned = 30
        def fuse(sc, k):                                # fire runs down the split shaft to the point
            t = min(1, k / 8); r = (18 - 6 * abs(v)) * (1 - t); q = {}; limb(q, [(-u * r, -v * r), (-u * (r + 3) + (k % 3 - 1) * 2, -v * (r + 3) - 5)], lambda z: 3.2 * (1 - z) + .6, lambda z, o: 's' if z < .35 and abs(o) < .6 and not v else 'o' if z < .4 + .3 * abs(u) else 'r'); sc.put(Cell(q, True), f.x - u * f.w * .5, f.y + 2 - v * 3, lift=a.up + f.lift, shadow=False, z=6)
        fx(c, 9, fuse); cue(c, 'fuse-burns')
        def bang():
            f.shake = False; pop(c, f.x - u * 4, f.y + 1, f.high * .8, 1.15 if f.big else 1); drive(f, a.way, 2.4 if abs(u) > .5 else .7, 26, up=1.6); dying(f, 3)
            for q in near(c, f.x, f.y, 34, 24):
                if q is not f and q.hp > 0: drive(q, math.degrees(math.atan2(q.y - f.y, q.x - f.x)), 2.6, 22); cue(c, 'hit-' + q.kind); dying(q, 2)
        later(c, 9, bang)
    if l == 3:
        f.flash = 0; f.hp -= 3; star(c, x, y, a.up, 1); rift(h, f, a.way, f.x - u * 14, f.y + 2 - v * 6, set())
        if f.hp <= 0 and not getattr(f, 'gone', False): f.gone = True; f.vx = f.vy = 0; f.stunned = 99; later(c, 2, lambda: cleft(f, a.way))
        else: drive(f, a.way, 1.6, 28)
def planter(h, on_through=False):
    def on(a, f):
        c, l = a.c, a.l
        if has_arrow(f): split(h, a, f); return on_through
        x, y = a.at; drive(f, a.way, .9, 16); stuck(f, l, a.way, False, 90); chips(c, l, x, y, a.up, a.way); cue(c, 'sticks-' + f.kind); dying(f, 1); return on_through
    return on
def S(h, w=None, v=SPEED, through=False): a = loose(h, w, None, planter(h, through), v=v); a.lit = h.l == 2; return a
@filmed('b_light', 210)
def b_light(level):
    c = Field2(); c.tidy = True; h = Archer(c, 36, 62, level); a = Mob(c, 96, 62, 'crab', hp=4); b = Mob(c, 126, 47, 'skeleton', hp=6); d = Mob(c, 129, 78, 'imp', hp=6); e = Mob(c, -40, 62, 'wolf', hp=4)
    def go():
        keys.say('THE FIRST ONE STICKS, AND SHAKES'); yield from h.stand(12); yield from quick(h, lambda: S(h), 2); yield from h.rest(3); yield from h.stand(9)
        keys.say('THE SECOND GOES INTO ITS BACK: IT SPLITS'); yield from kneel(h, lambda: S(h)); yield from h.rest(4); yield from h.stand(18)
        keys.say('LIGHT 3, THE FAN: ONE IN EACH'); b.way = lambda: (114, 45); d.way = lambda: (110, 79); b.speed = d.speed = 1.6; yield from h.stand(2); yield from fan(h, lambda w: S(h, w, FANSPEED)); b.way = d.way = None; yield from h.stand(6)
        keys.say('HELD: IT SPLITS EVERY SHAFT ON ITS LINE'); b.way = lambda: (128, 62); d.way = lambda: (102, 63); d.speed = b.speed = 2; keys.stick(1); yield from held(h, 24, .5, lambda: S(h, None, 7, True)); keys.stick(); e.way = lambda: (h.x - 30, 62); e.x = max(e.x, -8); e.speed = 3; yield from h.stand(16)
        h.dir = 'left'; keys.say('ONE FROM BEHIND'); yield from quick(h, lambda: S(h), 1, (1, 1, 2)); yield from quick(h, lambda: S(h), 2, (1, 2, 2)); yield from h.rest(3); yield from h.stand(26)
    return c, go
@filmed('b_big', 210)
def b_big(level):
    c = Field2(ground='sand'); h = Archer(c, 30, 62, level); a = Mob(c, 104, 62, 'banger', hp=16); b = Mob(c, 128, 44, 'crab', hp=4); d = Mob(c, 126, 82, 'crab', hp=4)
    def go():
        keys.say('THE BIG ONE CARRIES THE SHAFT ON'); a.way = lambda: (h.x, h.y); a.speed = .35; yield from h.stand(12); yield from quick(h, lambda: S(h), 2); yield from h.rest(3); yield from h.stand(8)
        keys.say('SPLIT, IT BURNS DOWN AND POPS IN HIS CROWD'); yield from kneel(h, lambda: S(h)); b.way = lambda: (a.x + 22, a.y - 14); d.way = lambda: (a.x + 20, a.y + 16); yield from h.rest(4); yield from h.stand(16)
        keys.say('THE FAN PLANTS THREE MORE'); yield from fan(h, lambda w: S(h, w, FANSPEED)); yield from h.stand(12); keys.say('HELD, WALKING BACK'); keys.stick(-1); yield from held(h, 14, -.6, lambda: S(h, None, 7, True)); keys.stick(); yield from h.stand(12); keys.say(); a.hp = min(a.hp, 4); yield from quick(h, lambda: S(h), 1, (1, 1, 2)); yield from quick(h, lambda: S(h), 2, (1, 2, 2)); yield from h.stand(44)
    return c, go
@filmed('b_fight', 232)
def b_fight(level):
    c = Field2(ground='beach'); c.tidy = True; h = Archer(c, 18, 58, level); s = Mob(c, 118, 60, 'skeleton', hp=4); w = Mob(c, 152, 60, 'wolf', hp=3); i = Mob(c, 184, 40, 'imp', hp=4); k = Mob(c, 190, 90, 'crab', hp=4); o = Mob(c, 220, 60, 'ogre', hp=40)
    def go():
        yield from h.stand(3); yield from h.go(16, 2); keys.say('ONE IN IT'); yield from quick(h, lambda: S(h), 2); yield from h.rest(2); keys.say('AND ONE IN THE ONE: THE SPLIT GOES ON'); yield from kneel(h, lambda: S(h)); i.way = lambda: (112, 39); k.way = lambda: (116, 83); i.speed = k.speed = 2.6; yield from h.rest(3); yield from h.go(24, 0, True); o.way = lambda: (120, 60); o.speed = 1.8
        keys.say('THE FAN: TWO IN ONE SPLIT IT TOO'); yield from fan(h, lambda q: S(h, q, FANSPEED)); i.way = lambda: (108, 60); k.way = lambda: (90, 62); yield from h.stand(6); keys.say('HELD: EVERY SHAFT ON THE LINE'); keys.stick(-1); yield from held(h, 16, -.8, lambda: S(h, None, 8, True)); keys.stick(); i.way = k.way = None; o.way = lambda: (h.x + 44, h.y); o.speed = 1.8; yield from h.stand(1)
        keys.say('THE HEAVY, AS IT IS'); yield from volley(h); yield from finish(h, o); yield from h.stand(20)
    return c, go
def b_chain(h, f):
    yield from quick(h, lambda: S(h), 1); yield from h.rest(3); yield from kneel(h, lambda: S(h)); yield from h.ease(2, 'bow_loose', 5, 0, 0, 0); yield from fan(h, lambda w: S(h, w, FANSPEED), back=3)
SCENES.update(b_light=b_light, b_big=b_big, b_fight=b_fight, b_updown=turned('b_updown', b_chain, 5))
# ---- c, high and low
SPOTS = {1: ((0, 0),), 2: ((-9, -5), (9, 6)), 3: ((-16, 3), (0, -7), (16, 6))}; FAR = 62
def pinned(f, n=24):                                    # nailed from above: pressed flat, then it comes up again
    f.stunned = max(f.stunned, n); f.vx = f.vy = 0; f.flash = 2; q = (.62, .6, .66, .74, .82, .9, .96, 1)
    def g():
        for z in q: f.sq = z if not f.big else 1 - (1 - z) * .55; yield
        f.sq = 1
    f.c.go(g())
DROP = {1: (66, 50, 34, 18, 2), 2: (66, 50, 34, 18, 2), 3: (92, 76, 54, 28, 0)}
def spear(L, ang, cut_=0):                              # level 3's high arrow: his own arrow as big as he is, a shaft of light, a broad head, long warm vanes; its head is at 0, 0
    def f(u, v):
        w = -u
        if not -1 <= w <= L or w > L - cut_: return
        if w < 7: return ('W' if v < .5 else 's') if abs(v) < .6 + w * .5 else None
        z = w - abs(v) * 1.6
        if L - 15 < z < L - 3 and .6 <= abs(v) < 3.6 and abs(v) < (z - L + 15) * .7: return ('s' if v < 0 else 'o') if round(z) % 3 else 'k'
        return 'W' if abs(v) < .6 else None
    return ink(shape(f, ang, (L, 6)))
def falls(c, l, x, y, done, wait=0, lean=0):            # one arrow comes down a little aslant (lean: px to the side for each px up), and what it leaves
    way = math.degrees(math.atan2(1, -lean)); n0 = len(DROP[l]) - 1; at = lambda q: (lean * q, -q)
    def d(sc, k):
        k -= wait
        if k < 0: return
        up = DROP[l][min(k, n0)]; px = {}; H = (40, 52, 34)[l - 1]; n = k - n0
        if l == 3:
            if n < 3:                                   # a tail no longer than itself, thin at its end
                a, b = up + 24, up + 30 + H * (1 if n < 0 else (.6, .35, .15)[n]); limb(px, [at(a), at(b)], lambda z: 4.6 * (1 - z) + .5, lambda z, o: None if z > .5 and kept(int(z * 34), int(o * 2) + 2, z - .3) else ('W' if o < .3 else 's') if z < .4 else 's' if z < .75 else 'o'); sc.put(Cell(px, True), x, y, shadow=False, z=3)
            if n < 0: sc.put(Cell({(a + round(at(up)[0]), b - up): v for (a, b), v in spear(32, way).items()}, True), x, y, shadow=False, z=3.1)
        elif n < 5:
            a, b = up + (13 if n < 0 else 6), up + H; b = b if n < 0 else b * (1 - (n + 1) / 6)
            if b > a: limb(px, [at(a), at(b)], lambda z: (2.4 if l == 1 else 5.4 * (.6 + .7 * soft(int(z * 20) - k * 4, 2, 5))) * (1 - z) + .5, lambda z, o: None if z > .45 and kept(int(z * 40), int(o * 2) + 2, z - .25) else (('W' if z < .6 else 'e') if l == 1 else 's' if abs(o) < .45 and z < .6 else 'o' if abs(o) < .8 and z < .8 else 'r')); px = {**{q: 'w' for p in px for q in near4(p) if q not in px}, **px} if l == 2 else px
            px and sc.put(Cell(px, l > 1), x, y, shadow=False, z=3)
            if n < 0: sc.put(Cell({(a + round(at(up)[0]), b - up): v for (a, b), v in shaft_px(l, straight(l, way), near=-1).items()}), x, y, shadow=False, z=3.1)
    fx(c, wait + 10, d)
    def land():
        cue(c, 'comes-down'); c.jolt = max(c.jolt, 2 + (l == 3)); foes = [f for f in near(c, x, y, 13, 11) if f not in done and f.hp > 0]
        for f in foes: done.append(f); f.hits += 1; pinned(f, 30); cue(c, 'pinned-' + f.kind); dying(f, 3); l < 3 and f.over.append(top_arrow(f, l, 26, lean))
        if l == 3: stands(c, x, y, way); clods(c, x, y); c.stop = max(c.stop, 1); c.burst('Wss', x, y, 3, 7, 2.4, None, 360, lift=1.8, life=16, streak=4)
        elif not foes: ground_arrow(c, l, x, y, 90, 40, -lean * 10)
        torn(c, x, y, l)
        if l == 1: c.burst('We', x, y, 6, 6, 1.3, None, 360, lift=1.3, shape='flake', rest=20, glow=False, g=.1); c.burst('rrW', x, y, 10, 3, .8, None, 360, lift=1.6, shape='quill', rest=30, sway=.5, g=.06, glow=False)
        if l == 2: flare(c, x, y, 5, 90, 1.2); c.burst('ember', x, y, 3, 9, 2.4, None, 360, lift=2.2, life=24)
        c.burst('dirt', x, y, 1, 5 + 4 * (l == 3), 1.6, None, 360, lift=1.9, shape='chip', rest=26, glow=False)
    later(c, wait + n0 - 1, land)
def stands(c, x, y, way, n=36):                         # it stands deep in the turf, shakes, then goes to light from the vanes down
    cue(c, 'arrow-stands')
    def d(sc, k):
        j = math.sin(k * 2.3) * max(0, 5 - k * .55); L = 32; go_ = max(0, k - n + 16) / 14 * 28; q = {(a, b + 6): v for (a, b), v in spear(L, way + j, go_).items() if b + 6 < 1}; sc.put(Cell(q, True), x, y, shadow=False, z=2.4)
        sh = {(i, r): 'g' if c.place == 'grass' else 'w' for i in range(1, round(16 - go_ * .6)) for r in (0, 1)}; sc.flat(Cell(sh), x, y + 1)
        if k > n - 16 and go_ < 25: e = math.radians(way + 180); r = L - go_ - 7; c.bit(x + math.cos(e) * r, y + 1, -math.sin(e) * r, random.uniform(-.5, .5), 0, random.uniform(.2, .7), .02, 16, 'Wso', sway=.4, streak=2)
    fx(c, n, d)
def clods(c, x, y):                                     # the weight of it: turf thrown up in a jagged crown, open to him, gone in four frames
    r = random.Random(round(x * 7)); W_ = [(-158, 8), (-122, 11), (-60, 12), (-22, 9)]; W_ = [(w + r.uniform(-10, 10), L * r.uniform(.8, 1.2)) for w, L in W_]
    def d(sc, k):
        q = {}; g = (.4, 1, .7, .45)[k]; h0 = (1, 4, 9, 13)[k]
        for w, L in W_: e = math.radians(w); u, v = math.cos(e), math.sin(e); limb(q, [(u * h0, v * h0), (u * (h0 + L * g), v * (h0 + L * g))], lambda z: 6.4 * (1 - z) ** .6 * (1, 1, .8, .6)[k] + .6, lambda z, o: 'W' if k == 0 else 'u' if o < 0 else 'w')
        sc.put(Cell(ink(q)), x, y + 1, shadow=False, z=2.2)
    fx(c, 4, d)
def top_arrow(f, l, n=26, lean=0):
    t0 = f.c.t
    def g(s):
        k = f.c.t - t0
        if k >= n: return {}
        j = math.sin(k * 2.2) * max(0, 2 - k * .2); return shaft_px(l, [((lean * 9 + j) * (1 - i / 10), -f.high * 1.1 - 9 * (1 - i / 10)) for i in range(11)])
    return g
def torn(c, x, y, l, n=46):                             # the ground where it fell: 1 a tuft thrown open, 2 a scorched splash, 3 a deep gouge with a lip of sod pushed up on one side
    r = random.Random(round(x)); px = {}
    if l == 3:
        for i in range(-9, 13):
            w = 4.4 * (1 - ((i - 2) / 11) ** 2) ** .5 * r.uniform(.7, 1.1) if abs(i - 2) < 11 else 0
            for j in range(-4, 5):
                if abs(j) <= w * .75: px[i, j] = 'k' if j < 1 and i < 7 else 'w'
                elif 0 < j <= w * .75 + 2 or i > 8 and abs(j) <= w + 1: px[i, j] = 'u'
    for m in range((5, 7, 0)[l - 1]):
        a = m * math.tau / (5, 7)[l - 1] + r.uniform(-.3, .3); L = r.uniform(5, 9) + l * 1.5
        for i in range(round(L)):
            for j in range(2 if i < L * .5 else 1): px[round(math.cos(a) * i), round(math.sin(a) * i * .45) + j] = ('w' if i < L * .6 else 'g') if l == 1 else ('n' if i < L * .5 else 'w')
    fx(c, n, lambda sc, k: sc.flat(Cell({p: 's' if l == 3 and k < 9 and v == 'k' else 'o' if l == 2 and k < 14 and (p[0] + p[1]) % 3 == 0 else v for p, v in px.items() if k < n - 14 or kept(p[0] + 20, p[1] + 20, (n - k) / 14)}, l > 1 and k < 14), x, y))
def climb(h, T):                                        # out of the bow and gone up; its shadow runs over the grass to where it will fall
    c, l = h.c, h.l; f = h.f if h.dir in ('left', 'right') else 0; dx, dy = h.dirv(); X, Y = h.x + dx * FAR, h.y + dy * 48; SP = SPOTS[l] if f or l != 2 else ((-7, -3), (7, 3)); N = len(SP); x0, y0 = h.x, h.y; b0 = (h.x + 14 * f, h.y + dy * 4, 30 - h.sunk) if f else (h.x, h.y - 62, -36) if dy < 0 else (h.x, h.y - 3, 19)
    def up_(sc, k):
        for m in range(N):
            j = m - (N - 1) / 2; way = -72 * 1 if f else -90; g = math.radians(way + j * (9 if f else 34)); p = (math.cos(g) * f if f else math.cos(g), math.sin(g)); r = 6 + 13 * k; P = [(p[0] * (r - q), p[1] * (r - q)) for q in range(SHAFT, -1, -1)]; q = {}
            limb(q, [(p[0] * max(0, r - 14 - 22), p[1] * max(0, r - 14 - 22)), (p[0] * max(0, r - 12), p[1] * max(0, r - 12))], lambda z: .6 + 2 * z, lambda z, o: ('W' if z > .4 else 'e') if l == 1 else ('s' if z > .7 else 'o' if z > .4 else 'r') if l == 2 else ('W' if z > .3 else 's')) if r > 16 else None
            sc.put(Cell({**q, **shaft_px(l, P)}, l > 1), b0[0], b0[1], lift=b0[2], shadow=False, z=.9)
    fx(c, 9, up_)
    for m, (sx, sy) in enumerate(SP):
        def shade(sc, k, sx=sx, sy=sy):
            t = min(1, k / (T - 1)); x, y = lerp(x0 + dx * 10, X + sx, t), lerp(y0 + dy * 8, Y + sy, t); L = lerp(12, 5, t ** 2) + 2 * (l == 3); q = {}
            for a in range(-round(L), round(L) + 1):
                for b in range(-2, 3):
                    w = 2.4 * (1 - abs(a) / (L + 1)) + (1 if -L <= a < -L + 3 else 0)
                    if abs(b) <= w: q[(a if f >= 0 else -a, b) if dx else (b, a if dy > 0 else -a)] = 'n' if t > .5 or c.place != 'grass' else 'g'
            if l == 3: q.update({p: 's' for p in list(q) if (p[0] + p[1] + k) % 9 == 0})
            sc.flat(Cell(q), x, y)
        fx(c, T, shade)
    done = []; [later(c, max(0, T - 5), lambda sx=sx, sy=sy, m=m: falls(c, l, X + sx, Y + sy, done, m * 2, -.3 * f if f else .42 * (1 if sx > 0 else -1 if sx < 0 or dy > 0 else 0))) for m, (sx, sy) in enumerate(SP)]; cue(c, 'goes-up')
def lofted(h, T=24, tap=True):                          # light 2: he leans back and the bow goes up
    c = h.c; side = h.dir in ('left', 'right'); keys.tap('light') if tap else None; cue(c, 'draw'); U = lambda a, d: setattr(h, 'high', (a, d) if side else None)
    U(-18, False); yield from h.ease(1, 'bow_loose', 1, 0, -1); U(-38, False); yield from h.ease(2, 'bow_loose', 1, -1, -2.4); U(-58, True); yield from h.ease(2, 'bow_loose', 2, 0, -3.6, 1); U(-66, True); yield from h.ease(2, 'bow_loose', 2, 0, -4.4, 1)
    climb(h, T); cue(c, 'loose'); U(-66, False); yield from h.ease(3, 'bow_loose', 3, -1, -3.4, 0); U(-34, False); yield from h.ease(2, 'bow_loose', 3, 0, -1); h.high = None
def low(h, w=None, v=SPEED): a = loose(h, w, None, bite(), v=v); a.lit = h.l == 2; return a
def pinning(h):                                         # the held low one nails it where the high ones fall
    def on(a, f): bite()(a, f); f.vx = f.vy = 0; f.stunned = 34
    a = loose(h, None, None, on, v=7); a.lit = h.l == 2
def three(h, back=3): yield from quick(h, lambda: low(h), 1); yield from lofted(h); yield from fan(h, lambda w: low(h, w, FANSPEED), back=back)
def both(h, n, go):                                     # the light held, let go: low and high leave as one
    keys.press('light'); cue(h.c, 'draw-held'); yield from h.ease(3, 'bow_loose', 1, 0, 0); yield from h.drawn(n, go); keys.let('light'); pinning(h); snap(h, 2); climb(h, 15); yield from h.ease(2, 'bow_loose', 3, -3, -3.6); yield from h.ease(5, 'bow_loose', 4, 0, -1); yield from h.rest(3)
@filmed('c_light', 210)
def c_light(level):
    c = Field2(); c.tidy = True; h = Archer(c, 38, 62, level); a = Mob(c, 104, 62, 'crab', hp=7); b = Mob(c, 152, 58, 'skeleton', hp=1); d = Mob(c, 160, 72, 'imp', hp=3); e = Mob(c, -40, 62, 'wolf', hp=3)
    def go():
        keys.say('THE SECOND ONE GOES UP. WATCH ITS SHADOW'); yield from h.stand(12); yield from lofted(h); yield from h.rest(3); yield from h.stand(26); keys.say('LOW, HIGH, FAN: ALL COME IN TOGETHER'); a.x = lerp(a.x, 104, .5); b.way = lambda: (112, 48); d.way = lambda: (110, 78); b.speed = d.speed = 1.4
        yield from three(h); yield from h.stand(11); b.way = d.way = None; h.dir = 'left'; e.way = lambda: (h.x - 40, 62); e.x = max(e.x, -12); keys.say('ONE FROM BEHIND'); yield from h.stand(2); yield from quick(h, lambda: low(h), 1); yield from h.rest(3); yield from h.stand(6); e.way = None
        h.dir = 'right'; n = Mob(c, 172, 62, 'crab', hp=4); n.way = lambda: (h.x + FAR, 62); n.speed = 3; keys.say('HELD: LOW AND HIGH LEAVE AS ONE'); keys.stick(-1); yield from both(h, 20, -.5); keys.stick(); n.way = None; yield from h.stand(38 if level > 1 else 32)
    return c, go
@filmed('c_big', 210)
def c_big(level):
    c = Field2(ground='wheat'); h = Archer(c, 56, 62, level); a = Mob(c, 118, 62, 'banger', hp=17); b = Mob(c, 164, 48, 'crab', hp=4)
    def go():
        keys.say('IT IS SLOW: IT STANDS WHERE THEY FALL'); yield from h.stand(12); yield from three(h); yield from h.stand(12); keys.say('HIT FROM ABOVE IT IS PRESSED INTO THE GROUND'); a.way = lambda: (h.x + 50, 62); a.speed = .4; b.way = lambda: (128, 50); yield from h.go(-8, 0); h.dir = 'right'; yield from h.stand(4); keys.stick(-1); yield from both(h, 16, -.3); keys.stick(); a.way = b.way = None; yield from h.stand(16); keys.say(); a.hp = min(a.hp, 5); a.x = min(a.x, h.x + FAR + 5); yield from three(h); yield from h.stand(38)
    return c, go
@filmed('c_fight', 232)
def c_fight(level):
    c = Field2(ground='heath'); c.tidy = True; h = Archer(c, 28, 60, level); w = Mob(c, 124, 60, 'wolf', hp=5); s = Mob(c, 170, 48, 'skeleton', hp=4); k = Mob(c, 176, 76, 'crab', hp=4); o = Mob(c, 225, 60, 'ogre', hp=40); i = Mob(c, 200, 60, 'imp', hp=3)
    def go():
        yield from h.stand(6); yield from h.go(24, 0); keys.say('LOW, HIGH, FAN'); w.way = lambda: (114, 60); s.way = lambda: (122, 45); k.way = lambda: (120, 76); s.speed = k.speed = 1.8; yield from three(h); yield from h.stand(8); s.way = k.way = w.way = None; i.way = lambda: (h.x + 60, 60); i.speed = 3.4; o.way = lambda: (118, 60); o.speed = 1.5
        keys.say('HELD: LOW AND HIGH AS ONE'); keys.stick(-1); yield from both(h, 14, -.6); keys.stick(); yield from h.stand(2); o.way = lambda: (h.x + 44, h.y); o.speed = 1.7; keys.say('THE HEAVY, AS IT IS'); yield from volley(h); yield from finish(h, o); yield from h.stand(21)
    return c, go
def c_chain(h, f):
    f.y = h.y + h.dirv()[1] * 50; yield from three(h, 2); yield from h.stand(9)
SCENES.update(c_light=c_light, c_big=c_big, c_fight=c_fight, c_updown=turned('c_updown', c_chain, 5)); LEVELS.update({f'{q}_{k}': (3,) if k == 'fight' else (2,) for q in 'abc' for k in ('big', 'fight', 'updown')})
