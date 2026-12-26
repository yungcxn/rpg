# reach.py: the Shepherd's Reach, three sets: a Where It Rings, b Through the Hand, c The Flock. first the pole, its bell and its
# stuff, then how he strikes, then the moves of each set, then the clips. scene names a_ b_ c_; tables are indexed level - 1
from arms import *
import keys
rnd = random.Random(7)
def pick(l, *v): return v[l - 1]
def rad(a): return math.radians(a)
CUES = []                                           # what is heard, for the sound maker: (frame, word)
def cue(c, word): CUES.append((len(c.sc.frames), word))
# ---- the stage: the field, and what is born and ends in it
class Land(Field2):
    def __init__(s, *a, **k): super().__init__(*a, **k); s.fx, s.low = [], []; s.each.insert(0, s._low); s.each.append(s._fx); rnd.seed(11); CUES.clear()
    def _low(s, sc, t): s.low = [q for q in s.low if q(sc) is not False]
    def _fx(s, sc, t): s.fx = [q for q in s.fx if q(sc) is not False]
    def grit(s, x, y, up, vx, vu, ramp='osu', n=24, vy=0, g=.14, shape='flake', rest=18, streak=0): s.bit(x, y, max(0, up), vx, vy, vu, g, n, ramp, shape=shape, rest=rest, streak=streak, bounce=0)
    def spray(s, x, y, up, n, power, way, wide, ramp, g=.16, life=24, shape='flake', lift=1, streak=0):
        for i in range(n): a = rad(way + rnd.uniform(-.5, .5) * wide); p = power * rnd.uniform(.35, 1.1); s.grit(x, y + rnd.uniform(-1, 1), up, math.cos(a) * p, math.sin(-a) * p * lift, ramp, life, vy=rnd.uniform(-.3, .3), g=g, shape=shape, streak=streak)
    def turf(s, x, y, n, power=2, way=-90, wide=140, up=1): e = earth(s); s.spray(x, y, up, n, power, way, wide, e + e + 'w', shape='chip', life=26, lift=1.2); s.spray(x, y, up, n, power * 1.15, way, wide, 'lgg' if e == 'w' else 'sou', shape='leaf', life=28, lift=1.3)
    def mark(s, x, y, px, life=42):                 # a mark in the ground that closes from its rim
        far = max([math.hypot(a, b * 2) for a, b in px] or [1]); st = [0]; sd = rnd.randrange(99)
        def d(sc):
            st[0] += 1; k = st[0] / life
            if k >= 1: return False
            e = 1.3 - max(0, k - .45) / .55 * 1.5; sc.flat(Cell({q: v for q, v in px.items() if math.hypot(q[0], q[1] * 2) / far + (soft(q[0], q[1], sd) - .5) * .5 < e}), x, y)
        s.low.append(d)
def earth(c): return 'u' if c.place in ('beach', 'sand', 'wheat', 'heath') else 'w'
def later(c, n, fn):
    def g():
        for _ in range(n): yield
        fn()
    c.go(g())
def reel(c, g, most=210, *more):                    # films till the script is through
    end = [most]
    def w(): yield from g; end[0] = len(c.sc.frames)
    xs = []; c.each.append(lambda sc, t: xs.append(c.me.x)); fr = c.film(w(), *more, n=most); print('x', round(min(xs)), round(max(xs)), end=' '); end[0] == most and print('CUT OFF', c.place); return fr[:end[0]]
# ---- the pole: 1 pale ash, an iron crook drawn out to a spike, a tin sheep bell; 2 dark wood bound in brass, a great ball bell in the
# crook; 3 black iron, a long blue leaf, the deepest bell, a red ribbon. front: px from the fist to the point, it slides through the hand
class Pole:
    fronts, lengths = (28, 31, 35), (43, 47, 53)
    def __init__(s, l):
        s.l, s.len, s.home = l, s.lengths[l - 1], s.fronts[l - 1]; s.front = s.want = s.home; s.roll = s.turn = 1; s.k = 1; s.th = s.v = 0; s.last = s.va = None; s.t = 0; s.kick = 0; s.slide = 0; s.rib = [(0, 0)] * 12; s.glint = 0; s.two = True; s.hushed = 0
    @property
    def reach(s): return s.front
    LOOP = ((14, 4.6, 4.4), (15.5, 6.6, 6.2), (22, 7.4, 6.8))      # the crook's middle: px behind the point, px off the shaft, its radius
    def spot(s, at, ang, d, v, f=1): a = rad(ang); u = (s.front - d) * s.k; v = v * s.roll * f; return at[0] + math.cos(a) * u - math.sin(a) * v, at[1] + math.sin(a) * u + math.cos(a) * v
    def live(s, h):
        s.t += 1; s.front += (s.want - s.front) * .34; s.roll += max(-.45, min(.45, s.turn - s.roll)); s.glint = max(0, s.glint - 1)
        if not h.held: s.last = None; return
        d, v, _ = s.LOOP[s.l - 1]; x, y = s.spot(h.hand(), h.turned(h.ang), d + s.slide, v, h.f); p = (x + h.x, y + h.y - h.lift)
        if s.last: w = (p[0] - s.last[0], p[1] - s.last[1]); a = (w[0] - s.va[0], w[1] - s.va[1]) if s.va else (0, 0); s.va = w
        else: a = (0, 0); s.va = (0, 0)
        s.last = p; ln = pick(s.l, 5, 8, 12); a = [max(-6, min(6, q)) for q in a]
        s.v += (-.55 * math.sin(s.th) - (a[0] * math.cos(s.th) - a[1] * math.sin(s.th)) * .55) / ln * 1.5 + s.kick; s.kick = 0; s.v *= .93; s.th = max(-1.9, min(1.9, s.th + s.v))
        q = s.spot(h.hand(), h.turned(h.ang), pick(s.l, 13, 12, 18), 0, h.f); s.rib[0] = (q[0] + h.x, q[1] + h.y - h.lift)
        for i in range(1, len(s.rib)):
            (ax, ay), (bx, by) = s.rib[i - 1], s.rib[i]; bx += -.35 * h.f + math.sin(s.t * .35 - i * .8) * .5; by += .5 + math.cos(s.t * .3 - i * .7) * .35; g = math.hypot(bx - ax, by - ay) or 1; m = min(g, 2.1); s.rib[i] = (ax + (bx - ax) / g * m, ay + (by - ay) / g * m)
        c = h.c
        if s.l == 1 and s.t % 9 == 0: X, Y, U = h.tip(s.front - rnd.uniform(6, 16)); c.grit(X, Y, U, rnd.uniform(-.2, .1), .1, 'sso', n=22, g=.03, shape='dot')
        if s.l == 2 and s.t % 7 == 0: c.fx.append(glint(p[0] + rnd.uniform(-4, 4), h.y + 1, h.y - p[1] + rnd.uniform(-3, 4), 9, 'Ws'))
        if s.l == 3 and s.t % 6 == 0: c.grit(p[0] + rnd.uniform(-4, 4), h.y + 1, h.y - p[1] - 5, rnd.uniform(-.25, .05), 0, 'ybnk', n=30, g=.035)
    def body(s, d, v):                              # d behind the point, v off the shaft (minus: the lit side)
        l, n = s.l, s.len
        if d < 0 or d > n: return
        if l == 1:
            if d < 10: w = min(1.7, .35 + d * .3); return None if abs(v) > w else 'W' if v < -.2 else 'y' if v < .7 else 'b'
            if d < 12.5: return 'n' if abs(v) < 1.9 else None
            if d > n - 2: return 'n' if abs(v) < 1.6 else None
            return None if abs(v) > 1.05 else ('u' if int(d) in (22, 33) else 's') if v < 0 else 'u'
        if l == 2:
            if d < 10: w = min(2.7, .3 + d * .62) if d < 6 else 2.7 - (d - 6) * .3; return None if abs(v) > w else 'W' if v < -.9 else 's' if v < .7 else 'o'
            if d < 13 or n - 3 < d or 24 < d < 26 or 33 < d < 35: return None if abs(v) > 1.9 else 's' if v < .2 else 'o'
            return None if abs(v) > 1.1 else 'u' if v < 0 else 'w'
        if d < 17: w = 3.7 * math.sin(min(1, d / 11) * math.pi / 2) if d < 11 else 3.7 - (d - 11) * .3; return None if abs(v) > w else 'W' if v < -w + 1.5 else 'n' if abs(v) < .5 and 5 < d < 15 else 'y' if v < .6 else 'b'
        if d < 20: return None if abs(v) > 2.4 else 'y' if v < -1 else 'n'
        if n - 4 < d: w = 1.2 + (n - d) * .35; return None if abs(v) > w else 'y' if v < -.4 else 'n'
        return None if abs(v) > 1.2 else ('y' if int(d) % 6 == 0 else 'b') if v < 0 else 'n'
    def crook(s, at, ang, f):                       # the iron bow of the crook, thin when it is turned edge on
        d0, v0, r = s.LOOP[s.l - 1]; px = {}; lo, hi = pick(s.l, (-95, 135), (-95, 200), (-95, 150)); w = pick(s.l, 1, 1.25, 1.5); ton = pick(s.l, 'Wyb', 'Wso', 'ybn')
        for i in range(0, 121):
            a = rad(lerp(lo, hi, i / 120)); ww = w * (1.15 - .5 * i / 120)
            for j in (-ww, -ww / 2, 0, ww / 2, ww):
                x, y = s.spot(at, ang, d0 - math.cos(a) * (r + j), v0 + math.sin(a) * (r + j), f); px[round(x), round(y)] = ton[0 if j < -ww * .3 and s.l != 3 or j > ww * .6 and i < 60 else 1 if j < ww * .7 else 2]
        return px
    def bell(s, x, y):                              # it hangs by its own weight, whichever way the pole goes
        l = s.l; th = s.th; m = pick(l, 1.6, 2, 3); clap = max(-m, min(m, s.v * 9))
        def f(u, v):                                # u down, v aside
            if l == 1:
                if -1 <= u < 0: return 'k' if abs(v) < 1 else None
                w = 1.9 + u * .24
                if 0 <= u < 6.4 and abs(v) < w: return 'W' if u < 1 and v < 0 else 'o' if v < w - 1.6 and u < 5 else 'u' if u < 5.2 else 's'
                return 'n' if 6.4 <= u < 7.8 and abs(v + clap) < .9 else None
            if l == 2:
                q = math.hypot(u - 4.6, v)
                if -.6 <= u < .4 and abs(v) < 1.2: return 'o'
                if q > 4.7: return
                if u > 5 and abs(v) < .6 or math.hypot(u - 5, v) < 1.2: return 'k'
                m = (v * .8 + (4.6 - u) * -1) ; return 'W' if math.hypot(u - 2.6, v + 1.6) < 1.2 else 's' if m < .6 else 'o' if m < 3.4 else 'u'
            if -1.5 <= u < 0: return 'b' if abs(v) < 1.3 else None
            w = 2.6 + .28 * u + max(0, u - 6.6) ** 1.6 * .33
            if 0 <= u < 11.2 and abs(v) < w: return 'k' if abs(v - 1.6 + (u - 7) * .3) < .5 and u > 6 else 's' if u > 10 else ('o' if v < 1.5 else 'u') if u > 8.9 else 'W' if -w + .7 < v < -w + 1.9 else 'y' if v < -w + 3 else 'b' if v < w - 1.8 else 'n'
            return 'y' if 11.2 <= u < 13.6 and abs(v + clap) < 1.4 else None
        return ink(shape(f, 90 - math.degrees(th), (15, 8), (x, y)))
    def draw(s, h, at, ang, part=0):
        f = h.f; q = {}; way = h.dir
        if s.l == 3:
            for i, (x, y) in enumerate(s.rib[1:], 1):
                a, b = s.rib[i - 1]
                for j in range(3): X, Y = round(lerp(a, x, j / 3) - h.x), round(lerp(b, y, j / 3) - h.y + h.lift); q[X, Y] = 'r'; q[X, Y + 1] = 'w' if i % 4 == 0 or i > 9 else 'r'
            q = ink(q)
        stop = s.front + 1.5 if way == 'down' else 99     # looking down its rear end goes behind him, not over his face
        cr = ink(s.crook(at, ang, f)); d, v, r = s.LOOP[s.l - 1]
        sh = blob(lambda u, w: (lambda dd: None if dd > stop else s.body(dd, w * f * (1 if s.roll > 0 else -1)))(s.front - u / s.k), ang, (max(s.front, s.len - s.front) * 1 + 2, 6), at)
        up = 0 if way in ('up', 'down') and not h.carry else 1 if s.l > 1 else .5; x, y = s.spot(at, ang, d + s.slide, v if s.slide < 3 else 0, f); bl = s.bell(x, y - r * up + (r * up if s.slide >= 3 else 0)); q.update(cr); q.update(sh) if s.slide < 3 else None; q.update(bl); s.slide >= 3 and q.update(sh); q.update({p: c for p, c in sh.items() if c != 'k'})
        a = rad(ang)
        for u in ((0,) if not s.two or h.carry or way in ('up', 'down') else (0, -7)):
            if way == 'up': break
            x, y = round(at[0] + math.cos(a) * u), round(at[1] + math.sin(a) * u); q.update(ink({(x, y): 'o', (x + 1, y): 'e', (x, y + 1): 'u', (x + 1, y + 1): 'o'}))
        return q
    def under(s, h, at, ang): return blob(lambda u, w: s.body(s.front - u / s.k, w) if s.front - u / s.k > s.front + 1 else None, ang, (s.len, 5), (at[0] - 8, at[1])) if h.dir == 'down' else {}
    def light(s, h, at, ang):                       # a star on the point: a foe stands exactly there
        if not s.glint: return {}
        x, y = (round(q) for q in s.spot(at, ang, 1, 0)); r = 3 if 3 < s.glint < 9 else 2; return {(x, y): 'W', **{(x + a * i, y + b * i): 'W' if i < r else 's' for i in range(1, r + 1) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))}}
def glint(x, y, up, life, tone):                    # brass catches the sun: a small star that opens and shuts
    st = [0]
    def d(sc):
        st[0] += 1; k = st[0] / life
        if k >= 1: return False
        r = 2 if .3 < k < .7 else 1; sc.put(Cell({(0, 0): tone[0], **{(a * i, b * i): tone[1] for i in range(1, r + 1) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))}}, True), x, y, lift=up, shadow=False, z=3)
    return d
class Shep(Hero):
    """he carries it always: as a staff beside him where he stands and walks, over his shoulder where he runs. leaning: he goes into the thrust with his whole back"""
    def __init__(s, c, x, y, l, dir='right'): super().__init__(c, x, y, l, dir); s.weapon = Pole(l); s.carry = True; s.leaning = 0; s.held = True; s.ang = -90; s.own = (7, -8); s.weapon.front = s.weapon.want = s.weapon.len - 9; s.rolls = False; s.grow = None
    def px(s):
        q = super().px(); k = s.leaning * s.f
        if not k or s.dir in ('up', 'down'): return q
        return {(x + round(-y * k), y): v for (x, y), v in q.items()}
    def hand(s, off=False): x, y = super().hand(off); return (x + round(-y * s.leaning * s.f), y) if s.dir in ('left', 'right') else (x, y)
    def tick(s):
        w = s.weapon; w.k = 1 if s.dir in ('left', 'right') or s.carry else .72
        if s.carry and not s.rolls:
            s.held = True; run = s.act == 'run'; go = s.act == 'walk'; o = s.own or (7, -8); st = s.i % 6
            to, at, w.want, w.turn = (-152 + (st % 3 == 1) * 4, (5, -9 - (st % 3 == 1)), w.len * .7, -1) if run else (-90 + (6 if st < 3 else -5) * go, (7 + (go and st in (0, 1, 5)), -8 - (go and st in (2, 3))), w.len - 9, 1)
            s.own = (o[0] + max(-3, min(3, at[0] - o[0])), o[1] + max(-3, min(3, at[1] - o[1]))); s.ang += max(-24, min(24, to - s.ang)); s.reel = True if s.ang < -112 or s.dir == 'up' else None; s.leaning *= .5
        super().tick()
        if s.carry and s.act == 'walk' and s.i in (0, 3) and s.c.t % 3 == 0: s.c.grit(s.x + 8 * s.f, s.y + 1, 0, 0, .5, earth(s.c) * 2, n=10)
    def play(s, *beats):
        if s.carry: s.carry = False; s.reel = None
        yield from super().play(*beats)
    def away(s, n=1): s.carry = True; s.own = s.own or tuple(q * (s.f if i == 0 else 1) for i, q in enumerate(s.hand())); s.weapon.two = True; s.act, s.i, s.lift, s.shift = 'idle', 0, 0, (0, 0); yield
    def stand(s, n, dir=None): yield from super().stand(n, dir)
    def roll(s, dx=60, n=14): s.rolls = True; s.held = False; yield from super().roll(dx, n); s.rolls = False; s.ang = -90; s.own = (7, -8)
# ---- how he strikes
def dirv(h): return {'right': (1, 0), 'left': (-1, 0), 'up': (0, -1), 'down': (0, 1)}[h.dir]
def flat_(h): return h.dir in ('left', 'right')
def base(h): return {'up': -90, 'down': 90}.get(h.dir, 0)
def along(h, f): dx, dy = dirv(h); return (f.x - h.x) * dx + (f.y - h.y) * dy, abs((f.x - h.x) * dy) + abs((f.y - h.y) * dx)
def move(h, clip, i, n, ang=None, at=None, go=0, lean=None, front=None, how='out', lift=None, each=None, side=0):       # one stretch: body, hand, pole, his back and his step go together
    w = h.weapon; h.act, h.i, h.held, h.reel, h.smearing = clip, i, True, h.reel if not h.carry else None, False; h.carry = False
    a0, l0, b0, u0, x, y = h.ang, h.lift, h.leaning, w.front, h.x, h.y; dx, dy = dirv(h); o = h.own or (h.hand()[0] * h.f, h.hand()[1]) if flat_(h) else None
    for k in range(n):
        t = EASE[how]((k + 1) / n); h.x = x + go * t * dx; h.y = y + go * t * dy * .75 + side * t
        if ang is not None: h.ang = lerp(a0, base(h) + (ang if flat_(h) else ang * .25), t)
        if flat_(h) and at: h.own = (lerp(o[0], at[0], t), lerp(o[1], at[1], t))
        elif not flat_(h) or not at: h.own = None
        if lean is not None: h.leaning = lerp(b0, lean, t)
        if front is not None: w.front = w.want = lerp(u0, front, t)
        if lift is not None: h.lift = lerp(l0, lift, t)
        each and each(k); yield
class Needle:
    """the thrust's smear: thin where it leaves the hand, broad at the point, of the level's own stuff: splinters of ash; brass with the
    ring's ripples in it; blue steel with the red ribbon wound round. eaten from the hand's end"""
    def __init__(s, c, x, y, up, ang, L, w, l, grow=2, hold=2, end=4, k=1, pale=0, z=.7): s.__dict__.update(c=c, x=x, y=y, up=up, ang=ang, L=L, w=w, l=l, g=grow, h=hold, e=end, p=k, pale=pale, z=z, k=0, sd=rnd.randrange(99)); c.fx.append(s.draw)
    def tone(s, u, v):
        q = u / s.L; go = min(1, (s.k + 1) / s.g); die = max(0, s.k - s.g - s.h + 1) / (s.e + 1); l, sd, w = s.l, s.sd, s.w
        if q < 0 or q > go or q < die * 1.05 + (soft(u, v * 2, sd) - .5) * .5 * (die > 0): return
        head = q / go; b = w * (head ** 1.1 * 1.5 if head < .62 else .9 * (1 - (head - .62) / .38) ** .8) * (1 - die * .5) + .45
        if l == 1 and v > 0: b += (noise2(int(u * .5), 1, sd) - .45) * 2.6 * head
        if l == 2: b += math.sin(u * .55 - s.k) * .9 * head * (abs(v) > b * .4)
        if abs(v) > b: return
        m = v / max(.6, b)
        if s.pale: return None if q < .5 + s.k * .04 + (soft(u * .5, v, sd) - .5) * .5 else ('s', 's', 'y')[l - 1] if head > .8 else ('u', 'u', 'b')[l - 1]
        if .25 < head < .9 and abs(v) < .5 and b > 1.8: return ('u', 'w', 'n')[l - 1]
        if l == 1: return 'W' if m < -.1 and head > .35 else 'u' if noise2(int(u * .3), int(v), sd) > .72 else 's' if m < .6 else 'u'
        if l == 2: return 'W' if m < -.3 and head > .4 else 's' if m < .35 else 'o' if m < .7 else 'u'
        return 'W' if m < .15 and head > .15 else 'y' if m < .5 else 'b' if m < .85 else 'n'
    def draw(s, sc):
        if s.k >= s.g + s.h + s.e: return False
        q = shape(lambda u, v: s.tone(u / s.p, v), s.ang, (s.L * s.p + 2, s.w + 5)); go = min(1, (s.k + 1) / s.g); die = max(0, s.k - s.g - s.h + 1) / (s.e + 1); q = ink(q) if s.k < s.g + s.h + 1 else q; a = rad(s.ang)
        if s.l == 3 and not s.pale:
            rb = {}
            for i in range(round(s.L * max(.12, die) * 2), round(s.L * go * 1.85)):
                u = i / 2; v = (s.w + 1.6) * math.sin(u * .24 + s.k * .5) * min(1, u / s.L * 1.5); up = math.cos(u * .24 + s.k * .5) > -.25
                for j in (0, 1): p = round(math.cos(a) * u * s.p - math.sin(a) * (v + j)), round(math.sin(a) * u * s.p + math.cos(a) * (v + j)); up and rb.__setitem__(p, 'r' if j == 0 or i % 9 else 'w')
            q = {**q, **ink(rb)}
        sc.put(Cell(q, True), s.x, s.y, lift=s.up, shadow=False, z=s.z)
        if die:                                     # it goes to pieces from the hand's end
            for _ in range(pick(s.l, 2, 1, 2)): u = s.L * min(1, die + rnd.uniform(0, .3)); s.c.grit(s.x + math.cos(a) * u * s.p, s.y + 1, s.up - math.sin(a) * u * s.p + rnd.uniform(-2, 2), math.cos(a) * rnd.uniform(.2, 1), rnd.uniform(.1, .9), pick(s.l, 'ssou', 'Wsso', 'Wybn'), 24, shape=pick(s.l, 'quill', 'flake', 'shard'))
        s.k += 1
def lips(c, x, y, up, ang, l, size, far=20, life=7, flat=1):     # the ring: a bell's mouth seen from its side, its round lip closed from birth, short walls behind it; then the lip goes on in three torn bits, bowed the way it goes
    st = [0]; T = pick(l, 'Wsuw', 'Wsou', 'Wybn'); a = rad(ang); B = size * .5; A = size * .15
    def d(sc):
        k = st[0]; st[0] += 1
        if k >= life: return False
        g = (.6, .9, 1)[min(2, k)]; run = max(0, k - 2) / (life - 3); off = far * EASE['out'](run); px = {}; W = pick(l, 1.2, 1.7, 2.3)
        def put(u, v, t): u *= flat; px[round(math.cos(a) * u - math.sin(a) * v), round(math.sin(a) * u + math.cos(a) * v)] = t
        u0 = size * .36 * g + off
        if k < 3 and flat == 1:                     # (seen from before or behind it would be a hat: there only the bits go)
            for i in range(120):                    # the lip, far side thin and dark, the side that goes ahead thick and lit
                p = i / 120 * math.tau; cs, sn = math.cos(p), math.sin(p); w = W * (.45 + .55 * max(0, cs) + .3 * abs(sn))
                for j in (-1, -.5, 0, .5, 1): put(u0 + cs * (A * g + j * w), sn * (B * g + j * w * .6), T[0] if cs > .1 and j > 0 else T[1] if cs > -.3 or j > .4 else T[2])
            for i in range(24):                     # short walls that run out thin before they meet
                q = i / 23
                for s_ in (-1, 1):
                    for j in range(round((W * 1.7) * (1 - q)) + 1): put(u0 - q * size * .3, s_ * (B * g * (.52 + .48 * (1 - q) ** 2.2) - j), T[1] if j == 0 else T[2] if j == 1 else T[3])
        else:
            for n, m in enumerate((-58, 2, 61) if flat == 1 else (3,)):
                h = (30, 24, 27)[n] if flat == 1 else 66 * (1 - run * .55); w = W * (1.15 - run * .7)
                for i in range(41):
                    t = i / 20 - 1; p = rad(m + t * h); ww = w * (1 - abs(t) ** 2)
                    for j in (-1, 0, 1): put(u0 + math.cos(p) * (A * 1.25 + j * ww) + (0, 3, -2)[n] * run, math.sin(p) * B * (1 + .3 * run), T[0] if j > 0 and run < .5 else T[1] if j >= 0 else T[2])
        sc.put(Cell(ink(px) if k < life - 2 else px, True), x, y, lift=up, shadow=False, z=6 if ang != -90 else -4)
    c.fx.append(d)
def combed(c, x, y, way, w, l, life=44):            # the grass lies combed out of the bell's mouth, here and there torn to the soil
    px = {}; e = earth(c); vx, vy = way
    for i in range(round(w * pick(l, .7, .9, 1.1))):
        q = rnd.random() ** .7; t = rnd.uniform(-1, 1); h = w * .34 * (.35 + .65 * q ** 2); u, v = q * w, t * h; a = math.atan2(t * (1 + q), 1.6); n = rnd.randint(3, 3 + 2 * l)
        for j in range(n):
            U, V = u + math.cos(a) * j, v + math.sin(a) * j; X, Y = (U * vx, V * .8) if vx else (V, U * vy * .62); px[round(X), round(Y)] = ('k' if l == 3 and j < 2 else e) if j < n - 1 else 'g' if e == 'w' else 'w'
            if j < n // 2: px.setdefault((round(X), round(Y) + 1), e)
    c.mark(x, y, px, life)
def cutmark(f, l, ang, n=5):                        # the point's own wound: a narrow leaf, snow, then the level's tone
    slashmark(f.c, f, ang, pick(l, 6, 8, 10), n)
def tock(h, f, l):                                  # too near: only wood meets it. in three frames it is shoved along the shaft to where the point is, a big one shoves him
    c = h.c; dx, dy = dirv(h); u, _ = along(h, f); T = h.weapon.reach + 11; need = max(8, T - u); cue(c, 'tock'); h.weapon.hushed = 10; X, U = f.x - dx * f.w * .6, f.high * .7
    c.spray(X, f.y + 1, U, 7, 2, 90, 150, 'ssuw' if l == 1 else 'uww' if l == 2 else 'ybn', shape='quill', life=20); f.hit(0, 0, 0, 20, scrap=False)
    if f.big: h.shoved = need + 8; return
    def shove():
        f.grip = True; f.lean = -.3 * dx
        for q in (.42, .33, .25):
            f.x += dx * need * q; f.y += dy * need * q; c.dust(f.x - 5 * dx, f.y, 4, -dx or 1); c.turf(f.x - 4 * dx, f.y + 1, 2, 1.7)
            c.mark(f.x, f.y + 1, {(i, j): earth(c) if noise2(i, j, 4) > .3 else 'g' for i in range(-5, 6) for j in ((0, 1) if dx else (0,))}, 40); yield
        f.grip = None; f.lean = 0; f.vx, f.vy = dx * .8, dy * .8
    c.go(shove())
def ding(h, f, l, vx=1.6, up=0, size=1, ring=True, spin=0, stun=18, first=True):     # the very point: it goes in and the bell strikes
    c = h.c; dx, dy = dirv(h); w = h.weapon; w.kick += .5 * h.f; f.hit(vx * dx, vx * dy * .7, up, stun, spin=spin, size=.8 * size, scrap=False); cutmark(f, l, 60 if dx else 5)
    way = 0 if dx > 0 else 180 if dx < 0 else -90 if dy < 0 else 90; c.spray(f.x, f.y + 1, f.high + f.lift, pick(l, 6, 9, 13), 2.7, way, 80, pick(l, 'Wsou', 'Wsso', 'WWybn'), shape=pick(l, 'quill', 'flake', 'shard'), streak=pick(l, 0, 4, 5), life=20)
    if ring and (dx or size > 1.1): lips(c, f.x - dx * 4, f.y + 2, f.high + f.lift - dy * -2, base(h) + (180 if h.dir == 'left' else 0), l, pick(l, 18, 28, 42) * size, pick(l, 12, 24, 34), flat=1 if dx else .6)
    first and cue(c, pick(l, 'ding-l1', 'ding-l2', 'ding-l3'))
def lined(h, wide=9): return sorted([f for f in h.c.foes if not f.hidden and along(h, f)[0] > 0 and along(h, f)[1] <= (wide if flat_(h) else 12)], key=lambda f: along(h, f)[0])
def judge(h, l, size=1, vx=1.0, up=0, end=None, ring=True):    # a thrust's own verdict: at the point it rings, nearer in it only knocks. 2 rings who stands behind as well, 3 goes through him and on
    T = (h.weapon.reach + (h.hand()[0] * h.f if flat_(h) else 4)) * (1 if flat_(h) else .78); L = lined(h); L = [f for f in L if along(h, f)[0] <= T + f.w * .8 + 2]
    if not L: cue(h.c, 'air'); return []
    f = L[0]
    if along(h, f)[0] < T - 9 - f.w * .3: tock(h, f, l); return []
    ding(h, f, l, vx, up, size, ring=ring); u = along(h, f)[0]; hit = [f]; end and end(f)
    if l > 1:
        for g in lined(h):
            if g is not f and u < along(h, g)[0] < u + pick(l, 0, 34, 46): hit.append(g); later(h.c, pick(l, 0, 3, 1), lambda g=g: (cue(h.c, 'second'), ding(h, g, l, vx, up, size * .8, first=False, ring=ring and (l < 3 or size < 1.2)), end and end(g)))
    return hit
def thrust(h, l, clip, ang, at0, at1, wind=6, go=10, L=40, w=2.4, lean=.24, front=None, hold=3, rec=5, creep=-4, hit=None, back=-.12, home=0, pale=0, draw=6, z=.7, stay=False, choke=None):
    """the whole man behind the point: drawn back past his hip and leaning off, two frames forward with his step, he stands in it, eases out"""
    p = h.weapon; f1 = front or p.home; p.turn = 1; p.two = front is None; dx, dy = dirv(h); c = h.c; drawn = choke or p.home - draw; h.carry = False; h.reel = True      # crook and bell hang under the shaft, clear of his face; drawn back it lies on his far side, behind the coat
    yield from move(h, clip, 0, wind - 2, ang * .55, at0, creep * .75, back, drawn, 'both'); yield from move(h, clip, 0, 2, ang, at0, creep * .25, back * 1.3, drawn - 1)
    cue(c, 'swing'); h.reel = None; p.kick -= .25 * h.f; g = move(h, clip, 1, 2, ang, at1, go, lean, f1, 'line'); next(g); X, Y = h.hand(); a = rad(h.turned(h.ang)); q = 6 if flat_(h) else 9
    s_ = Needle(c, h.x + X + math.cos(a) * q, h.y, h.lift - Y - math.sin(a) * q, h.turned(h.ang), L, w, l, k=1 if dx else .72, z=z if dy >= 0 else -4, pale=pale); yield
    next(g); X, Y = h.hand(); s_.x, s_.up = h.x + X + math.cos(a) * q, h.lift - Y - math.sin(a) * q; s_.y = h.y; c.dust(h.x - 6 * dx, h.y, pick(l, 4, 6, 8), h.f); (hit or (lambda: judge(h, l)))(); yield
    next(g, None); h.tremble = 1; yield from move(h, clip, 2, hold, ang, at1, 1, lean); h.tremble = 0; back_ = getattr(h, 'shoved', 0); h.shoved = 0
    if back_: yield from move(h, clip, 2, 5, ang * .7, at1, -back_, .1, each=lambda k: [c.grit(h.x + 5 * dx, h.y + 1, 0, dx * .9, .9, earth(c) * 2 + 'g', n=14) for _ in (0, 1)])      # its weight shoves him out along his own pole, heels ploughing
    yield from move(h, clip, 3, rec, ang * .4, (8, -9), home, .2 if stay else 0, f1 if stay else p.home, 'both'); p.two = True
class Fan:                                          # the crook's way: a band that swells to its end, of the level's stuff; the ribbon rides on 3
    def __init__(s, h, a0, a1, R, w, l, grow=2, hold=2, end=4, rx=1, ry=1, z=.45): x, y = h.hand(); s.__dict__.update(c=h.c, x=h.x + x, y=h.y, up=h.lift - y, f=h.f, a0=a0, a1=a1, R=R, w=w, l=l, g=grow, h=hold, e=end, rx=rx, ry=ry, z=z, k=0, sd=rnd.randrange(99)); h.c.fx.append(s.draw)
    def draw(s, sc):
        k = s.k; s.k += 1; g, l, R = s.g, s.l, s.R
        if k >= g + s.h + s.e: return False
        go = min(1, (k + 1) / g); die = max(0, k - g - s.h + 1) / (s.e + 1); px = {}; span = abs(s.a1 - s.a0); way = 1 if s.a1 > s.a0 else -1; X_, Y_ = math.ceil(R * s.rx) + 3, math.ceil(R * s.ry) + 3; rib = {}
        for x in range(-X_, X_ + 1):
            for y in range(-Y_, Y_ + 1):
                X, Y = x / s.rx, y / s.ry; r = math.hypot(X, Y)
                if r > R + 2.6 or r < R - s.w - 3 or y - s.up > 3: continue
                u = ((math.degrees(math.atan2(Y, X)) - s.a0) * way) % 360
                if u > span * go: continue
                hd = u / span / go; q = u / span; b = s.w * hd ** 1.2 + .5; n_ = soft(x + s.sd, y, s.sd); e = R - r
                if q < die * 1.1 + (n_ - .5) * .45 * (die > 0): continue
                if l == 3 and abs(e + 1.2 - math.sin(u * .16 + k * .6) * 1.7) < .9 and hd > .12: rib[x, y] = 'r'; continue
                if l == 1: b += (noise2(int(u / 4), 2, s.sd) - .5) * 3 * hd
                if e < 0 or e > b: continue
                m = e / b
                px[x, y] = ('W' if e < 1.4 else 's' if m < .5 else 'u' if n_ > .55 else 'o') if l == 1 else ('W' if e < 1.8 or abs(u % 22 - 11) < 1.6 and m < .8 else 's' if m < .5 else 'o') if l == 2 else ('W' if e < 2.4 else 'y' if m < .42 else 'b' if m < .8 else 'n')
        px = {**(ink(px) if k < g + s.h + 1 else px), **(ink(rib) if rib else {})}; sc.put(Cell({(a * s.f, b): v for (a, b), v in px.items()}, True), s.x, s.y, lift=s.up, shadow=False, z=s.z)
        if die:
            for _ in range(pick(l, 2, 2, 3)): a = rad(lerp(s.a0, s.a1, min(1, die + rnd.uniform(0, .35)))); r = R - rnd.uniform(0, s.w); s.c.grit(s.x + math.cos(a) * r * s.rx * s.f, s.y + 1, max(0, s.up - math.sin(a) * r * s.ry), math.cos(a) * .5 * s.f, .3, pick(l, 'ssou', 'Wsso', 'Wybn'), 26, shape=pick(l, 'quill', 'flake', 'shard'))
def crookblow(h, l, hit, front=None, wind=8, hang=3, R=None, w=None, hop=28, a0=-142, a1=20, rec=2):     # the loved heavy: high behind him, it hangs, falls its whole length, and he hops back
    p = h.weapon; F = front or p.home; p.turn = 1; p.two = True; c = h.c; side = flat_(h); up = h.dir == 'up'
    if side: yield from move(h, 'cleave', 0, wind, a0, (-4, -12), -3, -.12, min(F, 36), 'both', lift=0); yield from move(h, 'cleave', 0, hang, a0 - 12, (-4, -13), 0, -.16, min(F, 36), 'out', lift=5, each=lambda k: setattr(h, 'tremble', k % 2))
    else:                                           # up: it swings up from below his feet over him, away; down: from over his head to before his feet
        p.k = .8; h.act, h.i, h.carry, h.own, h.held = 'cleave', 0, False, None, True; a = h.ang; to = -78 if h.dir == 'down' else 100
        for i in range(wind + hang): h.ang = lerp(a, to, EASE['both'](min(1, (i + 1) / wind))); h.reel = h.dir == 'down'; h.tremble = i > wind and i % 2; yield
    h.tremble = 0; cue(c, 'heavy-swing'); R = R or F + 5
    if side:
        g = move(h, 'reach_hook', 1, 2, a1, (8, -6), 9, .2, F, 'line', lift=0); next(g); Fan(h, a0 - 10, a1, R, w or pick(l, 5, 8, 11), l, ry=1 if R < 46 else .8); yield
        next(g); hit(); yield
        next(g, None); yield from move(h, 'reach_hook', 2, 3, a1 + 2, (8, -5), 0, .24, how='out')
        x = h.x; h.c.dust(h.x, h.y, 6, -h.f); g = move(h, 'reach_hook', 3, 10, -34, (7, -9), -hop, -.05, p.home, 'line'); i = 0
        for _ in g: i += 1; h.lift = 10 * math.sin(math.pi * i / 10); p.turn = 1; yield
        h.lift = 0; c.thud(h.x, h.y, .35); cue(c, 'hop-land'); yield from move(h, 'reach_hook', 4, 4 + rec, -8, (8, -9), 0, 0, how='both')
    else:
        sg = 1 if h.dir == 'down' else -1; h.act, h.i, h.reel = 'reach_hook', 1, None if h.dir == 'down' else True
        Fan(h, -100 if sg > 0 else 95, 88 if sg > 0 else -88, R * .92, w or pick(l, 5, 8, 11), l, rx=.5, ry=.95, z=8 if sg > 0 else -6); h.ang = 30 if sg > 0 else -10; h.y += 3 * sg; yield
        h.ang = 90 * sg; h.y += 2 * sg; hit(); yield
        for _ in range(4): yield
        for i in range(10): h.lift = 9 * math.sin(math.pi * (i + 1) / 10); h.y -= hop * .055 * sg; h.i = 3; yield
        h.lift = 0; h.reel = None; yield
def greatbell(c, x, y, H, l=3, life=24, way=1, foe=None):   # 3: where the point struck the ground jumps up in the shape of a bell's two sides, torn open, nothing in it but the foe: it is the tongue and is thrown from wall to wall
    st = [0]; sd = rnd.randrange(99); W = H * .5; e_ = earth(c); T = 'swk' if e_ == 'w' else 'Wuw'; G = 'g' if e_ == 'w' else 's'; blades = [(rnd.uniform(.05, .97), s_, rnd.uniform(3, 7), rnd.random()) for s_ in (-1, 1) for _ in range(17)]
    half = lambda q: W * (.56 * min(1, q * 5) ** .5 + .1 * q + .34 * q ** 4); swing = lambda k: 9 * way * math.sin(max(0, min(1, (k - 3) / 13)) * math.tau) * (1 - k / life * .4)
    def d(sc):
        k = st[0]; st[0] += 1
        if k >= life: return False
        rise = EASE['out'](min(1, (k + 1) / 4)); fall = max(0, k - life + 9) / 9; sw = swing(k); wall, back, front = {}, {}, {}; pt = lambda q, s_, o=0: (s_ * (half(q) + o) + sw * q, -H * (1 - q) * rise * (1 - fall * fall * .55))
        for s_ in (-1, 1):
            for i in range(round(H * 3)):          # thrown earth: streaks run up the wall, its outside frays, its inside is clean and lit
                q = i / (H * 3); dome = q < .2; w = (4.5 + 10 * q ** 1.5) * (1 - fall * .35); X, Y = pt(q, s_)
                if abs(X - sw * q) < W * .16: continue
                for j in range(round(w * 1.5)):
                    o = j / 1.5; m = o / w; n_ = soft(q * H * .16 + k * .5, o * .55 + s_ * 7, sd)
                    if n_ < .06 + .36 * m ** 2 + fall * (1.05 - q * .4): continue
                    n2 = noise2(int(q * H / 5 + k * .7), int(o / 1.6), sd + 2); wall[round(X + s_ * o * (.35 if dome else 1)), round(Y - (o * .9 if dome else 0) + (0 if dome else o * .2))] = T[0] if o < 1.1 and q > .1 and n2 > .4 or n2 > .87 else G if n2 < .1 else T[1] if n2 > .3 else T[2]
            for q, z_, n, ph in blades:
                if z_ != s_ or fall > ph * .8 + .1: continue
                q = (q - k * .016) % 1; X, Y = pt(q, s_, 3 + 8 * q ** 1.6); lean = .5 + .5 * q
                for j in range(round(n * rise)): wall[round(X + s_ * j * lean), round(Y - j * .75)] = G if ph > .45 else T[1] if ph > .2 else 'k'
        for i in range(150):                        # the mouth on the ground: heaped at both sides, thin behind, open in front
            a = i / 150 * math.tau; cs, sn = math.cos(a), math.sin(a); n_ = soft(i * .42, 3, sd)
            if n_ < .3 + .28 * max(0, sn) + fall * .7: continue
            hh = (1 + 4.5 * abs(cs) ** 3 + 2 * n_) * rise * (1 - fall * .8); X, Y = cs * W * 1.02 + sw, sn * W * .25
            for j in range(round(hh) + 1): (front if sn > 0 else back)[round(X), round(Y) - j] = T[0] if j >= hh - 1 else T[1] if j > hh * .4 else T[2]
        for q, o in ((back, -7), (wall, -1), (front, 5)): q and sc.put(Cell(q), x, y + o, lift=o, shadow=False)
        if k < 4: [c.spray(x + s_ * W, y + 1, 2, 4, 2.6, 90 - s_ * 25, 40, 'www' + G + 'sk' if e_ == 'w' else 'uuwsW', shape=rnd.choice(('leaf', 'chip')), life=30, lift=1.5) for s_ in (-1, 1)]
        if fall:
            for s_ in (-1, 1): q = rnd.random(); X, Y = pt(q, s_); c.grit(x + X, y + rnd.uniform(-1, 3), -Y, s_ * .5, 0, 'wwk' + G if e_ == 'w' else 'uws', 30, g=.16, shape=rnd.choice(('leaf', 'chip', 'chip'))); k % 3 == 0 and c.dust(x + s_ * W, y + 2, 5, -s_)
    c.fx.append(d)
    def tongue():
        f = foe
        if not f or f.hidden or f.big: yield; cue(c, 'great-dong'); return
        f.grip = True; f.turn = 0; f.spin = 0; f.stunned = 40; x0 = f.x; A = W * .8 - f.w * .6; stops = (x0, x + A * way, x - A * way, x + A * .25 * way)
        for n, m in enumerate((4, 7, 6)):
            for i in range(m):
                t = (i + 1) / m; f.x = lerp(stops[n], stops[n + 1], t if n < 2 else EASE['out'](t)); u = (f.x - x) / A; f.lift = 3 + 9 * u * u if n < 2 else (3 + 9 * u * u) * (1 - t) ; f.lean = -.45 * u; f.y += (y - f.y) * .2; yield
            if n < 2:
                s_ = way * (1, -1)[n]; f.flash = 2; f.hits += 1; c.jolt = 4 - n; cue(c, ('great-dong', 'dong-back')[n]); c.spray(f.x + s_ * 7, y + 1, 14, 9, 2.6, 0 if s_ > 0 else 180, 110, 'wwk' + G + 's' if e_ == 'w' else 'uwsW', shape='chip', life=26, lift=1.3); f.stunned = 40
                yield
        f.grip = None; f.lean = 0; f.lift = 0; f.stunned = 12; c.dust(f.x, f.y, 5, way)
    c.go(tongue())
def seek(h, *foes, gap=17, speed=.5):               # they walk at him and stop a blow's length away
    for f in foes: f.speed = speed; f.way = lambda f=f: (h.x + (gap if f.x > h.x else -gap), h.y)
def gone(f, way=1, n=7):                            # a foe breaks, a few parts thrown on, gone within the second
    if f.hidden: return
    c = f.c; f.lean = 0; f.grip = None; m = len(c.pieces); shatter(c, f, n, 1.2, None, 1.5, 8, 3, way); [q.__dict__.update(g=.42, bounce=0) for q in c.pieces[m:]]; c.burst('ember', f.x, f.y, f.high, 8, 2, lift=1.4, life=16); cue(c, 'foe-breaks')
def h_hurt(h, f): h.flash = 2; h.c.burst('blood', h.x, h.y, 9, 8, 2, 0 if h.x > f.x else 180, 90); h.c.jolt = 3; cue(h.c, 'he-is-hit')
def swings(f, h, wait=0, slow=1, hit=False):        # a big one's blow: it leans back, shakes, comes down
    def g():
        for _ in range(wait): yield
        f.held_ = True; n = round(16 * slow)
        for i in range(n): f.lean = -.22 * (i + 1) / n * f.f; f.shake = i > n - 7; yield
        f.shake = 0; cue(f.c, 'big-swing')
        for i in range(3): f.lean = .5 * f.f * (i + 1) / 3; f.x += 3 * f.f; yield
        f.c.thud(f.x + 14 * f.f, f.y, 1); hit and h_hurt(h, f)
        for i in range(12): f.lean = .5 * f.f * (1 - (i + 1) / 12); yield
        f.lean = 0; f.held_ = False
    f.c.go(g())
# ---- a: where it rings
def star(h):                                        # the point shows it: a foe stands exactly right
    T = h.weapon.home + 9
    if any(abs(along(h, f)[0] - T - 8) < 9 for f in lined(h)): h.weapon.glint = 11
def a1(h, l, **k): star(h); yield from thrust(h, l, 'long_lunge', 9, (-2, -7), (10, -8), k.pop('wind', 7), k.pop('go', 9), pick(l, 28, 38, 48), pick(l, 2, 2.8, 3.6), .2, **{'home': -3, **k})      # low, from the lean
def a2(h, l, **k): star(h); yield from thrust(h, l, 'reach_jab', -17, (0, -5), (10, -7), k.pop('wind', 6), 8, pick(l, 30, 42, 54), pick(l, 2, 3, 4), .16, **{'home': -3, **k})        # rising, at the face
def a3(h, l, end=None, **k):                        # the long one: his whole body behind the shaft
    def hit():
        H = judge(h, l, 1.25, 3, 1.6, end=end); h.c.jolt = pick(l, 1, 2, 3)
        if not H: return
        f = H[0]; dx, dy = dirv(h); x, y = f.x, f.y; cue(h.c, 'let-ring'); combed(h.c, x + 4 * dx, y + 1 + 3 * dy, (dx, dy), pick(l, 24, 42, 62), l); h.c.stop = pick(l, 0, 2, 2)
        if l == 3: later(h.c, 1, lambda: greatbell(h.c, x + 6 * dx, y + 1, 50 if dx else 40, way=h.f, foe=f))
    yield from thrust(h, l, 'reach_thrust', 0, (-4, -7), (12, -8), 9, 17, pick(l, 40, 58, 80), pick(l, 2.6, 4, 5.4), .32, creep=-6, hold=5, rec=7, hit=hit, draw=9, **k)
def run_(h, l, n=26, hit=None):                     # held: the run, the bell going all the way, the grass parts on both sides
    p = h.weapon; p.turn = 1; c = h.c; yield from move(h, 'reach_thrust', 0, 7, 0, (-2, -7), -4, -.14, p.home - 4, 'both'); h.own = (9, -8); h.leaning = .22; p.front = p.want = p.home
    for k in range(n):
        h.act, h.i = 'run', k * 5 // 12 % 6; h.held = True; h.ang = base(h) + math.sin(k * .9) * 1.5; h.x += 3.6 * h.f * min(1, .4 + k * .15); p.kick += (.22 if k % 6 < 3 else -.22) * 1.4; k % 6 == 0 and cue(c, 'run-bell'); T = h.x + (p.reach + 9) * h.f
        if k % 2 == 0:
            for s_ in (-1, 1): c.grit(T - rnd.uniform(0, 14) * h.f, h.y + s_ * 3, 1, -.5 * h.f, rnd.uniform(.7, 1.4), earth(c) + 'gg', n=20, vy=s_ * rnd.uniform(.5, .9), shape='leaf')
        if k % 6 == 1: lips(c, T - 4 * h.f, h.y + 1, 7, h.turned(0), l, pick(l, 11, 16, 20), -pick(l, 8, 12, 16), 5)
        if k % 5 == 0: px = {(-i, s_ * (3 + round(i * .3)) + j): earth(c) if j == 0 else 'g' for s_ in (-1, 1) for i in range(10) for j in (0, 1) if soft(i, s_, k) > .3}; c.mark(T - 4 * h.f, h.y + 1, {(x * h.f, y): v for (x, y), v in px.items()}, 34)
        if k % 7 == 0: c.dust(h.x - 6 * h.f, h.y, 5, h.f)
        got = [f for f in lined(h) if along(h, f)[0] <= p.reach + 10 + f.w * .5]
        if got: hit and hit(got); break
        yield
    yield
    h.tremble = 1; yield from move(h, 'reach_thrust', 2, 5, 0, (12, -8), 4, .3); h.tremble = 0; yield from move(h, 'reach_thrust', 3, 7, 0, (8, -9), -3, 0, how='both')
def a_blow(h, l, size=1, end=None):                 # the crook comes down at its whole length, and where the bell strikes the ground it rings
    c = h.c; dx, dy = dirv(h); T = h.weapon.reach + 6; x, y = h.x + T * dx, h.y + T * dy * .8; c.jolt = pick(l, 2, 3, 5); c.stop = pick(l, 1, 2, 3); cue(c, pick(l, 'heavy-dong-l1', 'heavy-dong-l2', 'heavy-dong-l3')); c.thud(x, y, pick(l, .5, .7, 1)); combed(c, x - 6 * dx, y + 2, (dx, dy), pick(l, 30, 46, 70) * size, l); h.weapon.kick -= .6 * h.f
    hit = [f for f in lined(h, 12) if along(h, f)[0] < T + pick(l, 14, 48, 56) * size]
    for f in hit: far = along(h, f)[0] > T + 12; later(c, 2 if far else 0, lambda f=f: (ding(h, f, l, 3.2, 2.4, 1.2 * size, ring=False, spin=18, first=False), far and (cue(c, 'second'), lips(c, f.x, f.y + 2, 9, base(h) + (180 if h.dir == 'left' else 0), l, pick(l, 16, 24, 30), 14)), end and end(f)))
    lips(c, x - 4 * dx, y + 2, 9, base(h) + (180 if h.dir == 'left' else 0), l, pick(l, 24, 36, 52) * size, pick(l, 16, 28, 40), 10, flat=1 if dx else .6)
    if l == 3: later(c, 1, lambda: greatbell(c, (hit[0].x if hit else x) + 6 * dx, y + 1, 54 if dx else 42, way=h.f, foe=hit[0] if hit else None))
def heavy_a(h, l, end=None): yield from crookblow(h, l, lambda: a_blow(h, l, 1, end))
class Whirl:                                        # the rake's smear: only its last half turn, flat round his hips, tapered, behind him and before him
    def __init__(s, h, l): s.h, s.l, s.t, s.out, s.sd = h, l, 0, 0, rnd.randrange(99); h.c.fx.append(s.draw)
    def draw(s, sc):
        h, l = s.h, s.l
        if h.yaw is None: s.out += 1
        else: s.yaw, s.R, s.x, s.y = h.yaw, h.weapon.reach + 5, h.x, h.y
        if s.out > 3: return False
        fr, bk = {}, {}; span = pick(l, 120, 150, 185) * (1 - s.out * .28); w = pick(l, 5, 8, 11)
        for i in range(round(span * s.R / 40)):
            q = 1 - i / (span * s.R / 40); a = rad(s.yaw - (1 - q) * span)
            if s.out and soft(i * .4, s.out, s.sd) < s.out * .28: continue
            b = w * q ** 1.1 + .6; b += (noise2(i // 3, s.t // 2, s.sd) - .5) * 3 * q if l == 1 else 0
            for j in range(round(b * 1.5)):
                e = j / 1.5; r = s.R - e - (1 - q) * 4; m = e / b; x, y = round(math.cos(a) * r), round(math.sin(a) * r * .55); T = ('W' if e < 1.2 else 's' if m < .55 else 'u' if i % 7 < 2 else 'o') if l == 1 else ('W' if e < 1.6 or i % 16 < 2 and m < .8 else 's' if m < .5 else 'o') if l == 2 else ('W' if e < 2.2 else 'y' if m < .42 else 'b' if m < .8 else 'n'); (fr if math.sin(a) > 0 else bk)[x, y] = T
            if l == 3 and i % 14 < 11: r = s.R + 2 + math.sin(i * .16) * 1.6; x, y = round(math.cos(a) * r), round(math.sin(a) * r * .55); [(fr if math.sin(a) > 0 else bk).__setitem__((x, y - o), 'r') for o in (0, 1)]
        s.t += 1; fr and sc.put(Cell(ink(fr), True), s.x, s.y, lift=7, shadow=False, z=9); bk and sc.put(Cell(ink(bk), True), s.x, s.y, lift=7, shadow=False, z=-9)
        a = rad(s.yaw); h.yaw is not None and s.t % 2 == 0 and s.c_(a)
    def c_(s, a): c = s.h.c; r = s.R - 3; X, Y = s.x + math.cos(a) * r, s.y + math.sin(a) * r * .55; c.turf(X, Y, 1, 1.8, 90, 70); c.mark(X, Y, {(i, (i // 3) % 2 + j): earth(c) if j == 0 else 'g' for i in range(-3, 4) for j in (0, 1) if noise2(i, j, s.t) > .25}, 34)
def rake(h, l, rounds=(11, 9, 8, 8), fronts=None, fling=None, round_=None, slots=None, last=True, loose=None):      # four rounds, each lower and quicker. slots: each round knocks a light foe one step further round, to its own place before him, where the last blow finds it
    p = h.weapon; c = h.c; F = fronts or [p.home] * 4; h.carry = False; h.held = True; h.dir_ = h.dir; f0 = h.f; hop = {}; struck = {}; place = {}; h.yaw = -60; Whirl(h, l); p.turn = -1; h.leaning = 0; p.two = False
    for r, n in enumerate(rounds):
        cue(c, f'rake-{r + 1}'); round_ and round_(r)
        for i in range(n):
            h.yaw = 360 * r + (i + 1) / n * 360 - (60 if r == 0 else 0) * (1 - (i + 1) / n); a = rad(h.yaw); sn, cs = math.sin(a), math.cos(a); p.front = p.want = lerp(F[max(0, r - 1)], F[r], (i + 1) / n)
            h.act, h.i = 'spin', round(h.yaw / 90) % 4; h.own = (6 * cs, -7 + 2.5 * sn); h.ang = math.degrees(math.atan2(.55 * sn, cs)); p.k = math.hypot(.55 * sn, cs); h.reel = sn < -.15; h.x += .2 * f0
            R = p.reach + 6
            for f in list(c.foes):
                if f.hidden or f in hop: continue
                fx, fy = (f.x - h.x) * f0, (f.y - h.y) / .55; g = math.degrees(math.atan2(fy, fx)); w = (h.yaw - g) % 360
                if math.hypot(fx, fy) < R + f.w * .7 + 12 * (f in place) and w < 360 / n + 8:
                    if f.big and struck.get(f) != r: struck[f] = r; ding(h, f, l, .9, 0, .9, ring=False, first=False); f.vx = abs(f.vx) * (1 if f.x > h.x else -1); cue(c, 'rake-hits-big')
                    elif f.big: pass
                    elif struck.get(f) != r:
                        struck[f] = r; d_ = 1 if f.x > h.x else -1; cue(c, 'rake-hits'); cutmark(f, l, 20); c.spray(f.x, f.y + 1, f.high, 7, 2.4, 0 if d_ > 0 else 180, 90, pick(l, 'Wsuw', 'Wsso', 'WWyb'), life=18)
                        if not slots or f not in place and len(place) == len(slots):
                            f.hit(d_ * 1.9, (f.y - h.y) * .04, 1.6, 20, scrap=False); loose and later(c, 7, lambda f=f: loose(f)); continue
                        if f not in place: place[f] = min([q for q in slots if q not in place.values()], key=lambda q: abs((math.degrees(math.atan2(q[1] / .55, q[0])) - g) % 360))
                        X, Y = place[f]; g1 = math.degrees(math.atan2(Y / .55, X)); rem = (g1 - g) % 360; rem = rem - 360 if rem > 310 else rem; n_ = 4 - r; f.hit(0, 0, 0, 40, scrap=False); f.grip = True; hop[f] = [0, g, math.hypot(fx, fy), g + rem / n_, math.hypot(X, Y / .55) if n_ == 1 else max(math.hypot(fx, fy), R + 2)]
            for f, q in list(hop.items()):
                q[0] += 1; t = EASE['out'](q[0] / 5); b = rad(lerp(q[1], q[3], t)); m = lerp(q[2], q[4], t); f.x, f.y = h.x + math.cos(b) * m * f0, h.y + math.sin(b) * m * .55; f.lift = 6 * math.sin(math.pi * q[0] / 5); f.lean = .3 * math.sin(math.pi * q[0] / 5); f.stunned = 40
                if q[0] == 5: f.grip = None; f.lift = f.lean = 0; c.dust(f.x, f.y, 3, f0); hop.pop(f)
            yield
    if not last:
        h.yaw = None; h.reel = None; p.k = 1; p.turn = 1; h.ang = 0
        for f in hop: f.grip = None; f.lift = f.lean = 0
        return
    h.yaw = None; h.reel = None; p.k = 1; p.two = True; h.act = 'reach_thrust'; h.i = 1; h.own = (11, -7); h.ang = 4; h.leaning = .28; h.x += 5 * f0
    p.turn = p.roll = 1; p.front = p.want = max(p.front, p.home)
    for f in hop: f.grip = None; f.lift = 0; f.lean = 0
    fling and fling([f for f in place if not f.hidden]); yield
    h.tremble = 1; yield from move(h, 'reach_thrust', 2, 6, 2, (11, -7), 1, .28); h.tremble = 0; yield from move(h, 'reach_thrust', 3, 8, -4, (8, -9), -5, 0, how='both')
def charge(h, l, n=26, stages=2, each=None):        # held: he winds himself up against the pole, it creeps round behind him, trembles, a star on the point when it is full
    p = h.weapon; p.turn = -1; keys.press('heavy', stages); cue(h.c, 'charge'); p.two = True; m = n // stages
    for i in range(stages):
        yield from move(h, 'reach_rake', 0, m, 158 + i * 14, (-1 - i, -7), -1, -.1 - .05 * i, p.home - 2, 'both', each=lambda k, i=i: (setattr(h, 'tremble', i and k % 2), each and each(i, k))); keys.stage(i + 1); cue(h.c, f'stage-{i + 1}'); X, Y, U = h.tip(); h.c.fx.append(glint(X, h.y + 2, U, 10, 'Ws')); h.c.turf(h.x - 4 * h.f, h.y, 4 + 3 * i, 1.5)
    yield from move(h, 'reach_rake', 0, 8, 176, (-2, -7), 0, -.16, how='both', each=lambda k: setattr(h, 'tremble', k % 2)); h.tremble = 0; keys.let('heavy')
def charged_a(h, l, end=None, n=26):
    yield from charge(h, l, n)
    R = h.weapon.home + 10
    def fling(L):
        c = h.c; T = h.x + (h.weapon.reach + 9) * h.f; L += [f for f in lined(h, 14) if f not in L and along(h, f)[0] < h.weapon.reach + 16 + f.w]; c.jolt = pick(l, 3, 4, 6); c.stop = pick(l, 2, 3, 4); l == 3 and c.place == 'grass' and setattr(c, 'flash', 2); cue(c, pick(l, 'heavy-dong-l1', 'heavy-dong-l2', 'heavy-dong-l3')); combed(c, T - 8 * h.f, h.y + 2, (h.f, 0), pick(l, 44, 66, 92), l, 48); lips(c, T - 6 * h.f, h.y + 2, 9, h.turned(0), l, pick(l, 30, 46, 60), pick(l, 22, 34, 40), 11); c.thud(T, h.y, pick(l, .6, .9, 1.3))
        L.sort(key=lambda f: abs(f.y - h.y))
        for i, f in enumerate(L): ding(h, f, l, 3.4 + i * .7, 2.2 + i * .5, 1.3, ring=False, spin=20 if i % 2 else -20, first=False, stun=30); f.vy = (f.y - h.y) * .06; end and later(c, 8 + 3 * i + (16 if l == 3 and not i else 0), lambda f=f: end(f))
        if l == 3: later(c, 1, lambda: greatbell(c, (L[0].x if L else T) + 4 * h.f, h.y + 3, 54, way=h.f, foe=L[0] if L else None))
    yield from rake(h, l, fling=fling, slots=((R, 1), (R - 9, -15), (R - 7, 17), (R + 16, -8)))
def arms(level):
    c = Land(); h = Shep(c, 34, 64, level)
    def go():
        keys.say(pick(level, 'ASH AND IRON, A TIN SHEEP BELL', 'BOUND IN BRASS, A GREAT BALL BELL', 'BLACK IRON, THE DEEPEST BELL')); yield from h.stand(12); keys.stick(1, 0); yield from h.go(40); yield from h.go(38, run=True); keys.stick(); yield from h.stand(9)
        w = h.weapon; w.want = w.home; w.turn = -1; yield from h.play(Beat('reach_jab', 0, 6, ang=-8, how='both', at=(6, -9)), Beat('reach_jab', 3, 7, ang=2, how='both', at=(8, -9)), Beat('reach_jab', 3, 5, ang=-3, how='both', at=(8, -9))); w.v += .3; yield from h.away(); yield from h.stand(16)
    return reel(c, go(), 100)
# ---- b: through the hand
def bF(l): return pick(l, (20, 30, 41), (22, 34, 45), (23, 33, 43))
def bC(l): return pick(l, 8, 9, 14)                  # drawn back he holds it close under the point, the whole rear end stands out behind him
def smoke(h, l, n=5):                               # the shaft runs through the fist: wood smokes, brass spits, iron strikes blue
    c = h.c
    def g():
        for i in range(n):
            X, Y = h.hand(); Y += 5 * (h.dir == 'down'); h.dir != 'down' and c.fog(h.x + X - 2 * h.f, h.y + 1, h.lift - Y + 1, pick(l, 3.5, 3, 3.5) * (1 if flat_(h) else .7), pick(l, 'Wys', 'Wss', 'Wyb'), 12, z=3 if h.dir != 'up' else -3); c.spray(h.x + X, h.y + 1, h.lift - Y, pick(l, 1, 2, 2), 1.6, 180 if h.f > 0 else 0, 70, pick(l, 'sou', 'Wso', 'Wyb'), life=12, shape='dot'); yield
    c.go(g())
def ball(h, then=None):                             # 2: the ball is loose on the shaft. it stays behind, runs after the point and strikes its stop
    p = h.weapon; far = max(6, p.front - 22)
    def g():
        for i in range(6): p.slide = far * (1 - (i / 5) ** 2); i in (2, 3, 4) and h.c.grit(*h.tip(p.front - 15 - p.slide), 0, .4, 'Wso', n=9, shape='dot'); yield
        p.slide = 0; p.kick += .9 * h.f; cue(h.c, 'ball-stop'); then and then()
    h.c.go(g())
def b_hit(h, l, all_=False, vx=1.2, up=0, size=1, end=None):
    T = (h.weapon.reach + (h.hand()[0] * h.f if flat_(h) else 4)) * (1 if flat_(h) else .78); L = [f for f in lined(h) if along(h, f)[0] <= T + f.w * .9 + 2]
    for f in L if all_ else L[:1]: ding(h, f, l, vx, up, size, ring=False, first=False); cue(h.c, 'stab'); end and end(f)
    L or cue(h.c, 'air'); return L
def b_pale(h, l, ks):                               # the shorter pushes still hang there, paler
    F = bF(l); a = rad(h.turned(0)) if flat_(h) else rad(base(h))
    for i, k in enumerate(ks): Needle(h.c, h.x + (16 * math.cos(a) if flat_(h) else 0), h.y, 10 + 5 * (1 if k else -1) if flat_(h) else 6, math.degrees(a), F[k] + 4, 1.1, l, 1, 4, 5, k=1 if flat_(h) else .72, pale=1, z=.3 if h.dir != 'up' else -4)
def b_grip(h, l): h.weapon.home = bF(l)[0]
def b1(h, l, **k): b_grip(h, l); yield from thrust(h, l, 'stab', 3, (-1, -7), (10, -8), **{**dict(wind=5, go=6, L=pick(l, 26, 32, 40), w=pick(l, 2.2, 2.8, 3.6), lean=.14, front=bF(l)[0], hold=2, rec=4, home=-2, choke=bC(l), hit=lambda: (smoke(h, l, 3), b_hit(h, l, vx=1.4))), **k})
def b2(h, l, **k): b_grip(h, l); yield from thrust(h, l, 'reach_jab', -5, (-2, -6), (11, -8), **{**dict(wind=6, go=9, L=pick(l, 38, 46, 58), w=pick(l, 2.2, 3, 4), lean=.2, front=bF(l)[1], hold=3, rec=5, home=-2, choke=bC(l), hit=lambda: (smoke(h, l, 5), b_pale(h, l, (0,)), b_hit(h, l, vx=1.6))), **k})
def b3(h, l, end=None, last=True, **k):             # the whole length, one handed, through all who stand in the line; then he is bare till it is home again
    b_grip(h, l); p = h.weapon; c = h.c; F = bF(l)[2]
    def hit():
        smoke(h, l, 7); b_pale(h, l, (0, 1)); L = b_hit(h, l, True, 1.4, 1, 1.1, end if last else None); c.jolt = pick(l, 1, 2, 3); dx, dy = dirv(h); T = F + 10; furrow(h, l, 14, T)
        if l == 2: ball(h, lambda: (lips(c, h.x + (T - 4) * dx, h.y + 2 + T * dy * .7, 9, base(h) + (180 if h.dir == 'left' else 0), 2, 30, 18, flat=1 if dx else .6), [ding(h, f, 2, 2.6, 2, 1, ring=False, first=False) for f in L]))
    yield from thrust(h, l, 'reach_thrust', 0, (-4, -7), (13, -8), wind=8, go=15, L=pick(l, 50, 58, 60), w=pick(l, 2.6, 3.8, 4.6), lean=.33, front=F, creep=-6, hold=5, rec=1, hit=hit, choke=bC(l), stay=True, **{**dict(home=0), **k})
    p.two = False; p.front = p.want = F; h.leaning = .2
    if last: yield from move(h, 'reach_thrust', 2, pick(l, 5, 4, 0), 5, (14, -6), 1, .36, how='both'); yield from homing(h, l, 9)
def homing(h, l, n):                                # hand over hand the shaft comes back
    p = h.weapon; cue(h.c, 'shaft-home'); p.two = True; yield from move(h, 'reach_jab', 2, 2, 7, (12, -8), 0, .16); yield from move(h, 'reach_jab', 3, n - 2, 2, (8, -9), -4, 0, p.home, 'both')
def shot(h, l, hit, go=20, L=None, w=None, hold=8, home=True, long_='swing-long'):     # the whole pole through his fist till only the butt is left in it, he goes after it and lies stretched out behind it, bare
    p = h.weapon; c = h.c; F = p.len - 3; f = h.f; L = L or pick(l, 66, 80, 98); p.turn = 1; cue(c, long_); h.reel = None; g = move(h, 'long_lunge', 1, 2, 0, (14, -7), go, .38, F, 'line'); next(g); X, Y = h.hand(); N = Needle(c, h.x + X, h.y, -Y, h.turned(0), L, w or pick(l, 3, 4, 5.4), l, 2, 3, 5)
    for i in range(pick(l, 5, 7, 10)): c.grit(h.x - rnd.uniform(4, 26) * f, h.y + 1, 9 + rnd.uniform(-1.5, 1.5), f * rnd.uniform(1, 2.4), .2, pick(l, 'suw', 'Wso', 'Wyb'), n=10, shape='quill')
    yield
    next(g); N.x = h.x + h.hand()[0]; smoke(h, l, 6); furrow(h, l, 16, F + pick(l, 14, 24, 40)); hit(); c.dust(h.x - 8 * f, h.y, 9, f); yield
    next(g, None); p.two = False; h.tremble = 1; yield from move(h, 'long_lunge', 2, 3, 0, (14, -7), 1, .38); h.tremble = 0; yield from move(h, 'long_lunge', 2, hold, 5, (14, -6), 1, .4, how='both')
    if home: yield from homing(h, l, 11)
def b4(h, l, end=None):                             # 3: a fourth
    def hit(): b_hit(h, l, True, 3, 2.4, 1.4, end); h.c.jolt = 4; h.c.stop = 2
    h.reel = True; yield from move(h, 'long_lunge', 0, 5, 3, (-3, -8), -5, -.16, bC(l), 'both'); yield from move(h, 'long_lunge', 0, 2, 3, (-4, -8), 0, -.2, bC(l) - 2, each=lambda k: setattr(h, 'tremble', k % 2)); h.tremble = 0; yield from shot(h, l, hit, go=22, long_='swing-fourth')
def furrow(h, l, a, b):                             # the push has torn a line in the turf under it: not ruled, it frays to both sides
    c = h.c; dx, dy = dirv(h); px = {}; e = earth(c); sd = rnd.randrange(99); d = 'k' if l == 3 else e
    a, b = round(a), round(b)
    for i in range(a, b):
        w = pick(l, 1, 1.6, 2.6) * math.sin(math.pi * min(1, (i - a) / (b - a) * .95 + .05)); o = round((soft(i * .5, 2, sd) - .5) * 5)
        if soft(i * .8, 7, sd) < .28: continue
        for j in range(-round(w), round(w) + 1): X, Y = (i * dx, j * .8 + o) if dx else (j + o, i * dy * .75); px[round(X), round(Y)] = d if abs(j) < w * .6 else e
        if i % 4 == 0: s_ = 1 if noise2(i, 3, sd) > .5 else -1; [px.__setitem__((round(i * dx + q * dx) if dx else round(s_ * (w + q) + o), round(s_ * (w + q) * .8 + o) if dx else round((i + q) * dy * .75)), 'g' if e == 'w' else 'w') for q in range(1, 4)]
    c.mark(h.x, h.y + 3 + (0 if dx else 3 * dy), px, 44)
def b_run(h, l, n=20, end=None):                    # held: out at its whole length he runs, who meets the point stays on it; he stops, the shaft goes on through his fist and they fly off
    p = h.weapon; c = h.c; b_grip(h, l); F = bF(l)[2] - 6; p.turn = 1; p.two = True; strung = []; yield from move(h, 'reach_thrust', 0, 7, 0, (-2, -7), -4, -.14, F - 8, 'both'); h.own = (9, -8); h.leaning = .22; p.front = p.want = F
    for k in range(n):
        h.act, h.i = 'run', k * 5 // 12 % 6; h.held = True; h.ang = base(h) + math.sin(k * .9); h.x += (3.4 - .5 * len(strung)) * h.f * min(1, .4 + k * .15); T = p.reach + 9
        for f in lined(h, 11):
            if f not in strung and along(h, f)[0] <= T + 2: strung.append(f); f.grip = not f.big; ding(h, f, l, .5, 0, .9, ring=False, first=False); cue(c, 'strung')
        for i, f in enumerate(strung):
            if not f.big: f.x += (h.x + (T - 7 - i * 13) * h.f - f.x) * .6; f.y += (h.y + 1 - f.y) * .5; f.lift = 2 + 1.5 * abs(math.sin(k * .8 + i)); f.stunned = 40; f.lean = -.25 * h.f; f.flash -= 1
            k % 2 == 0 and c.turf(f.x, f.y + 1, 1, 1.4)
        k % 4 == 0 and c.dust(h.x - 6 * h.f, h.y, 5, h.f); k % 6 == 0 and cue(c, 'run-step'); yield
    cue(c, 'brake'); furrow(h, l, 10, 20 + F); smoke(h, l, 6); X, Y = h.hand(); Needle(c, h.x + X + 6 * h.f, h.y, -Y, h.turned(0), pick(l, 48, 62, 84), pick(l, 2.4, 3.4, 4.8), l); g = move(h, 'reach_thrust', 1, 2, 0, (13, -8), 6, .32, p.len - 3, 'line'); next(g)
    for i, f in enumerate(strung): f.grip = None; f.lift = 0; f.lean = 0; f.stunned = 0; ding(h, f, l, 3.6 - i * .8, 2.6, 1.2, ring=False, spin=18, first=False); end and later(c, 8 + 2 * i, lambda f=f: end(f))
    if l == 2: ball(h, lambda: lips(c, h.x + (F + 8) * h.f, h.y + 2, 9, h.turned(0), 2, 30, 18))
    c.jolt = pick(l, 1, 2, 3); p.two = False; yield
    next(g, None); h.tremble = 1; yield from move(h, 'reach_thrust', 2, 5, 1, (13, -8), 0, .3); h.tremble = 0; yield from homing(h, l, 9)
def b_blow(h, l, end=None):                         # the whole pole comes down flat: all along it the ground splits
    c = h.c; dx, dy = dirv(h); T = h.weapon.reach + 9; c.jolt = pick(l, 2, 3, 5); c.stop = pick(l, 1, 2, 3); cue(c, pick(l, 'heavy-dong-l1', 'heavy-dong-l2', 'heavy-dong-l3')); furrow(h, l, 14, T + pick(l, 4, 14, 36)); furrow(h, l, 20, T + pick(l, 0, 8, 20))
    for i in range(pick(l, 3, 5, 8)): u = 18 + i * (T - 14) / pick(l, 3, 5, 8); c.turf(h.x + u * dx, h.y + 2 + u * dy * .7, pick(l, 2, 3, 3), pick(l, 1.7, 2.1, 2.6)); drift(c, h.x + u * dx, h.y + 4 + u * dy * .7 + rnd.uniform(-3, 4), 1 if i % 2 else -1, 20, pick(l, .7, .9, 1.1))
    if l == 3: slabs(c, h.x + 22 * dx, h.y + 2, dx, 5, 46)
    for f in [f for f in lined(h, 13) if along(h, f)[0] < T + pick(l, 10, 16, 34)]: ding(h, f, l, 2.6, 2.4 if l != 2 else 0, 1.2, ring=False, spin=16, first=False); end and end(f)
    if l == 2: ball(h, lambda: [ding(h, f, 2, 3, 3, 1.3, ring=False, spin=18, first=False) for f in lined(h, 13) if along(h, f)[0] < T + 40] and lips(c, h.x + (T - 4) * dx, h.y + 3, 8, h.turned(0), 2, 34, 20))
def slabs(c, x, y, dx, n, L):                       # 3: what the pole has split stands up on both sides of it, black earth with a pale edge, and slumps
    for i in range(n):
        for s_ in (-1, 1):
            H = rnd.choice((6, 9, 13, 19)) * rnd.uniform(.85, 1.1) * (1 - .3 * abs(i / n - .6)); w = rnd.uniform(4, 8); lean = s_ * .1 + dx * rnd.uniform(.15, .6); st = [-i // 2]; X = x + i * L / n * dx * 1.25 + rnd.uniform(-2, 2); sd = rnd.randrange(99); e = earth(c)
            def d(sc, H=H, w=w, lean=lean, st=st, X=X, s_=s_, sd=sd):
                k = st[0]; st[0] += 1
                if k < 0: return
                g = EASE['out'](min(1, (k + 1) / 3)) if k < 16 else 1 - (k - 15) / 7
                if g <= 0: return False
                hh = H * g; px = {}
                for b in range(round(hh)):
                    q = b / H; ww = w * (1 - q ** 1.8) * .5 + .4 + (soft(b, 2, sd) - .5) * 1.4
                    for a in range(-4, 5):
                        if abs(a) <= ww: px[round(a + b * lean), -b] = 'y' if a < -ww + 1 else 'W' if b > hh - 2.2 else 'b' if a < 0 and noise2(a, b, sd) > .5 else 'n'
                sc.put(Cell(ink(px)), X, y + s_ * 6, shadow=False)
                k in (0, 17) and c.turf(X, y + s_ * 6, 3, 1.8)
            c.fx.append(d)
def heavy_b(h, l, end=None): b_grip(h, l); yield from crookblow(h, l, lambda: b_blow(h, l, end), front=bF(l)[2], R=bF(l)[2] + 7, w=pick(l, 5, 8, 11), hang=4)
def charged_b(h, l, end=None, n=26):                      # the rake: round by round the shaft runs further out through his hand
    b_grip(h, l); F = bF(l); cap = F[2] - 5; yield from charge(h, l, n); ends_ = cap + 8
    yield from rake(h, l, (8, 8, 9, 10), [F[0], lerp(F[0], cap, .4), lerp(F[0], cap, .75), cap], round_=lambda r: smoke(h, l, 2), slots=((ends_ - 8, -5), (ends_ + 11, 5)), last=False, loose=end)
    h.reel = True; yield from move(h, 'long_lunge', 0, 5, 2, (-4, -8), -4, -.18, bC(l), 'out'); h.reel = None
    def hit():                                      # and the last is no round: the pole goes out through all of them, and through the one who only looked on
        c = h.c; c.jolt = pick(l, 2, 3, 5); c.stop = pick(l, 2, 2, 3); cue(c, pick(l, 'heavy-dong-l1', 'heavy-dong-l2', 'heavy-dong-l3')); T = along_reach(h) + 12
        for i, f in enumerate([f for f in lined(h, 14) if along(h, f)[0] < T + f.w]): ding(h, f, l, 3 + i * .5, 2 + i * .4, 1.3, ring=False, spin=18 if i % 2 else -18, first=False, stun=30); f.vy = (-1) ** i * .8; end and later(c, 9 + 3 * i, lambda f=f: end(f))
        if l == 2: ball(h, lambda: (lips(c, h.x + (T - 8) * h.f, h.y + 2, 9, h.turned(0), 2, 34, 20), [ding(h, f, 2, 2.6, 1.6, 1, ring=False, first=False) for f in c.foes if not f.hidden and 0 < along(h, f)[0] < T + 40]))
    yield from shot(h, l, hit, go=11, w=pick(l, 3.4, 4.8, 6.4), L=pick(l, 72, 86, 104))
def along_reach(h): return h.weapon.reach + h.hand()[0] * h.f
# ---- c: the flock. rams, black in the face, eyes lit, their coats hang in dirty ropes
def ell(px, cx, cy, rx, ry, fn):
    for x in range(math.floor(cx - rx), math.ceil(cx + rx) + 1):
        for y in range(math.floor(cy - ry), math.ceil(cy + ry) + 1):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1: v = fn(x, y); v and px.__setitem__((x, y), v)
def bar(px, x0, y0, x1, y1, w, col):
    n = round(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
    for i in range(n + 1): X, Y = lerp(x0, x1, i / n), lerp(y0, y1, i / n); [px.__setitem__((round(X + a), round(Y)), col) for a in range(w)]
def horn(px, cx, cy, r, a0, a1, w):                 # ridged, pale, it curls back and comes forward again under the eye
    q = {}
    for i in range(81):
        t = i / 80; a = rad(lerp(a0, a1, t)); R = r * (1 - .3 * t); ww = w * (1 - .75 * t)
        for j in (-1, -.5, 0, .5, 1): q[round(cx + math.cos(a) * (R + j * ww)), round(cy + math.sin(a) * (R + j * ww))] = 'u' if i % 13 < 3 else 'W' if j > .4 else 's' if j > -.6 else 'o'
    px.update(ink(q))
@functools.lru_cache(maxsize=None)
def ram(i, view='side'):                            # gallop, six frames; 27 long, 19 high
    ph = i / 6 * math.tau; bob = round(math.sin(ph) * 1.4); px = {}; coat = lambda x, y: 'p' if False else 'n' if noise2(x // 2, (y + x // 3) // 3, 3) > .42 else 'k' if y > -8 else 'b' if noise2(x, y // 2, 8) > .62 and y < -13 else 'w'
    if view == 'side':
        for x0, p0 in ((-9, 0), (-6, .7), (4, math.pi), (7, math.pi + .7)): s_ = math.sin(ph + p0); c_ = math.cos(ph + p0); bar(px, x0, -7 + bob, x0 + s_ * 4, -4 + min(0, c_) * 1.5 + bob, 2, 'k'); bar(px, x0 + s_ * 4, -4 + min(0, c_) * 1.5 + bob, x0 + s_ * 6.5 - 1, min(0, -1 + min(0, c_) * 3), 2, 'n' if p0 in (0, math.pi) else 'k')
        ell(px, -7, -10 + bob, 6.5, 5, coat); ell(px, -1, -10 + bob, 7, 4.6, coat); ell(px, 4, -12 + bob, 6.5, 6.4, coat)
        for x in range(-13, 10, 2): L = 2 + round(2.6 * noise2(x, 1, 4)); bar(px, x, -7 + bob, x - 1.2 - math.sin(ph + x * .4) * 1.2, -7 + L + bob, 1 if x % 4 else 2, 'w' if x % 3 else 'n')      # the ropes of its coat
        for j in range(8): bar(px, 8 + j * .9, -14 + j * .95 + bob, 11.5 + j * .5, -14.5 + j * 1.05 + bob, 2, 'k')      # the face, a black wedge held low
        ell(px, 14.5, -7 + bob, 2.3, 2, lambda x, y: 'k'); bar(px, 11, -15 + bob, 15, -10 + bob, 1, 'n'); px = ink(px); horn(px, 8, -11 + bob, 4.4, -30, -285, 1.9); px[13, -11 + bob] = px[14, -10 + bob] = 's'; px[13, -10 + bob] = 'o'
    else:
        dn = view == 'down'
        for x0, p0 in ((-4, 0), (3, math.pi)): bar(px, x0, -7, x0, min(0, round(-1.5 + math.sin(ph + p0) * 2.5)), 2, 'k')
        ell(px, 0, -10 + bob, 7, 6.6, coat); [bar(px, x, -6 + bob, x + math.sin(ph + x) * .8, -6 + 2 + 3 * noise2(x, 2, 4) + bob, 1, 'w' if x % 3 else 'n') for x in range(-6, 7, 2)]
        if dn:
            for y in range(-14, -2): w = 3.4 - max(0, y + 10) * .25; [px.__setitem__((x, y + bob + 1), 'k' if abs(x) < w - .8 else 'n') for x in range(-4, 5) if abs(x) <= w]
        px = ink(px)
        for s_ in (-1, 1): q = {}; horn(q, 7, -11 + bob, 3.4, -190, 70, 1.25); px.update({((x if s_ > 0 else -x), y): v for (x, y), v in q.items()})
        if dn: px.update({(-3, -9 + bob): 's', (-2, -9 + bob): 'o', (3, -9 + bob): 's', (2, -9 + bob): 'o'})
    return px
def drift(c, x, y, way, life=18, size=1):            # dust kicked up by hooves: a low torn bank, long to the side it blows, lit on its back
    st = [0]; sd = rnd.randrange(999); e = earth(c); L, H = rnd.uniform(11, 16) * size, rnd.uniform(4.5, 7) * size; T = 'euw' if c.place == 'heath' else 'Wsu' if e == 'u' else 'suw'
    def d(sc):
        k = st[0] / life; st[0] += 1
        if k >= 1: return False
        px = {}; g = min(1, .5 + k * 2); LL, HH = L * (.7 + .6 * k), H * g * (1 + .3 * k)
        for a in range(-round(LL), round(LL * .5) + 1):
            q = max(0, min(1, (a + LL) / (LL * 1.5))); top = HH * (q ** .7) * (1 - q ** 5) * (.55 + .9 * soft(a * .8 + sd, st[0] * .3, 3))
            for b in range(round(top) + 1):
                if soft(a + sd, b * 1.6, 5) < k * 1.15 - .12: continue
                px[a * -way, -b] = T[0] if b > top - 1.6 else T[1] if b > top * .4 else T[2]
        sc.put(Cell(px), x + way * k * 5, y, shadow=False, z=-1)
    c.fx.append(d)
class Ram:
    """one of the flock: it comes out of dust, horns and eyes first, runs over whom the bell has rung, tears to black wool and dust at the end of its way.
    round: a function t -> x, y while it runs round him"""
    def __init__(s, h, l, x, y, way=(1, 0), v=5, far=130, wait=0, lift=0, end=None, size=1, vx=2.6, orbit=None, wide=0):
        s.__dict__.update(h=h, c=h.c, l=l, x=x, y=y, way=way, v=v, far=far, wait=wait, lift=lift, end=end, vx=vx, orbit=orbit, wide=wide, gone=0, t=0, hit=set(), sd=rnd.randrange(99), ph=rnd.randrange(6), y0=y, x0=x, hx=h.x); h.c.fx.append(s.draw)
    def draw(s, sc):
        if s.wait > 0: s.wait -= 1; return
        s.t += 1; c, h = s.c, s.h; ox, oy = s.x, s.y
        if s.orbit and h.yaw is None: s.orbit = None; s.x0, s.y0 = s.x, s.y; s.far += 40
        if s.orbit: s.x, s.y = s.orbit(s.t); dx, dy = s.x - ox, s.y - oy
        else:
            m = .35 if s.gone else 1; s.x += s.v * s.way[0] * m; s.y += s.v * s.way[1] * .7 * m; dx, dy = s.way
            G = 11 if s.wide == 0 else 15
            if s.way[0] and abs(s.y0 - h.y) < G: near_ = min(1, max(0, 1.5 - abs(s.x - h.x) / 24)); s.y = s.y0 + near_ * ((12 if not s.wide else 17) - abs(s.y0 - h.y)) * (1 if s.y0 >= h.y else -1)     # they part for him
            aim = getattr(c, 'aim', None)
            if aim and (s.x - h.x) * s.way[0] > 6: s.y0 += (aim.y - s.y0) * .16
            if s.wide and s.way[0] and (s.x - h.x) * s.way[0] > 26: s.y0 += (h.y - s.y0) * .035     # past him the ranks draw together
            if s.way[1] and abs(s.x0 - h.x) < 14: near_ = max(0, 1 - abs(s.y - h.y) / 24); s.x = s.x0 + near_ * (15 - abs(s.x0 - h.x)) * (1 if s.x0 >= h.x else -1)
            if not s.gone and abs(s.x - s.x0) + abs(s.y - s.y0) * 1.3 > s.far: s.gone = 1
        view = 'side' if abs(dx) >= abs(dy) * .9 else 'down' if dy > 0 else 'up'; q = ram((s.t * 2 // 3 + s.ph) % 6, view); q = {(-x, y): v for (x, y), v in q.items()} if view == 'side' and dx < 0 else q
        born = min(1, s.t / 7)
        if s.gone: s.gone += 1
        if s.gone > 9: return False
        k = s.gone / 9; f = 1 if dx >= 0 else -1
        if born < 1: q = {p: v for p, v in q.items() if soft(p[0] + s.sd, p[1], s.sd) < born * 1.3 and born > .3 or view == 'side' and born > .2 and p[0] * f > 15 - born * 34}
        if k: q = {p: v for p, v in q.items() if soft(p[0] + s.sd, p[1], s.sd) > k * 1.1 - .1}
        up = s.lift * abs(math.sin(s.t * .19 + s.ph)) if s.lift and (abs(s.x - h.x) > 22 or abs(s.y - h.y) > 14) else 0; sc.flat(Cell({(x, y): 'g' for x in range(-12, 13) for y in range(-1, 3) if (x / 11) ** 2 + (y / 2.2) ** 2 <= 1}), s.x, s.y); sc.put(Cell(q, False), s.x, s.y, lift=up, shadow=False)
        if s.t % 3 == s.ph % 3 and up < 3: c.mark(s.x - 5 * f, s.y, {(0, 0): earth(c), (1, 0): earth(c), (3, 1): earth(c), (4, 1): earth(c), (1, 1): 'g'}, 40)
        if s.t % 6 == s.ph % 6 and up < 3: drift(c, s.x - 11 * f * (view == 'side'), s.y + 1, -f)
        if s.t % 4 == 0 and up < 3: c.turf(s.x - 4 * f, s.y + 1, 1, 1.8)
        if s.gone and s.gone < 8: c.spray(s.x + rnd.uniform(-8, 8), s.y + 1, rnd.uniform(4, 14), 2, 1.6, 0 if f > 0 else 180, 120, 'nnkk', shape='quill', life=26, g=.07); s.gone == 2 and drift(c, s.x + 4 * f, s.y + 1, f, 24, 1.5)
        if born >= .5 and not s.gone:
            for g in c.foes:
                if g in s.hit or g.hidden or abs(g.x - s.x - 10 * s.way[0] * (view == 'side')) > 9 + g.w * .5 or abs(g.y - s.y) > (8 if view == 'side' else 11): continue
                s.hit.add(g); wx = s.vx * (f if view == 'side' or s.orbit else (g.x - s.x) * .06); first = g.stunned < 14; g.hit(wx, (s.y0 - h.y) * .02 + (s.way[1] * 2 if not s.orbit else 0), 2.6 if first else .8, 24, spin=18 * f if first else 0, scrap=False); cutmark(g, s.l, 75); cue(c, 'butt'); c.spray(g.x, g.y + 1, g.high, 8, 2.4, 0 if f > 0 else 180, 100, 'Wsuw', life=20, shape='chip'); c.jolt = max(c.jolt, 2)
                if g.big: s.gone = 1
                if s.end and first: later(c, 9, lambda g=g: s.end(g))
def eyes(h, l, n, life=40):                         # behind him, where the dust stands: they wait, only horns and lit eyes
    c = h.c; dx, dy = dirv(h); st = [0]; P = [(h.x - dx * rnd.uniform(34, 50) + (i - n / 2) * 13 * (dx == 0), h.y + (0 if dx == 0 else (i - (n - 1) / 2) * 13) - dy * 34, i) for i in range(n)]
    def d(sc):
        k = st[0]; st[0] += 1
        if k > life: return False
        for x, y, i in P:
            if k < i * 3: continue
            q = ram(2, 'side' if dx else 'down' if dy > 0 else 'up'); m = min(1, (k - i * 3) / 14); q = {(a * (1 if dx >= 0 else -1), b): v for (a, b), v in q.items() if v in 'sWo' or dx and a > 14 - m * 13 and soft(a, b, i) < .25 + m * .5 or not dx and soft(a, b, i) < m * .7}; sc.put(Cell(q), x + min(8, k * .25) * dx, y + min(8, k * .25) * dy, lift=1 if k % 9 < 3 else 0, shadow=False)
            if k % 8 == i % 8: drift(c, x - 4 * (dx or 0), y + 2, -dx or 1, 20)
    c.fx.append(d)
def flock(h, l, n, end=None, v=5.2, far=None, back=34, wave=False, vx=2.6):      # 1 a few, 2 a wedge, 3 a front; wave: all of them, climbing on each other
    c = h.c; dx, dy = dirv(h); cue(c, 'hooves')
    for i in range(n):
        if wave: across, behind, up = ((-15, 0), (17, 9), (-29, 19), (31, 27), (-14, 41), (16, 50), (-30, 60), (30, 68), (-15, 82), (17, 92), (-1, 122))[i] + (0,); across += rnd.uniform(-1.5, 1.5)      # ranks, a lane for him, gaps to see the foes through
        else: m = (i + 1) // 2; s_ = 1 if i % 2 else -1; across, behind, up = m * s_ * 9 + (9 if n == 1 else 0) + (4 if i == 0 and n > 1 else 0), m * 12, 0
        x, y = (h.x - dx * (back + behind), h.y + across) if dx else (h.x + across * 1.5, h.y - dy * (back * .8 + behind)); Ram(h, l, x, y, (dx, dy), v + rnd.uniform(-.2, .3), (far or 130) + behind, wait=0, lift=up, end=end, vx=vx, wide=int(wave))
def c1(h, l, **k): eyes(h, l, pick(l, 1, 2, 3), 40); star(h); yield from thrust(h, l, 'long_lunge', 9, (-2, -7), (10, -8), k.pop('wind', 7), 6, pick(l, 26, 36, 46), pick(l, 1.8, 2.6, 3.4), .2, **{'home': -3, 'hit': lambda: judge(h, l, ring=False), **k})
def c2(h, l, **k): star(h); yield from thrust(h, l, 'reach_jab', -17, (0, -5), (10, -7), k.pop('wind', 6), 6, pick(l, 28, 40, 52), pick(l, 1.8, 2.8, 3.8), .16, **{'home': -3, 'hit': lambda: judge(h, l, ring=False), **k})
def c3(h, l, end=None, n=None, far=None, **k):      # the long one with the ring, and past his hip they come
    def hit(): judge(h, l, 1, 1); cue(h.c, 'call')
    n = n or pick(l, 1, 3, 6); g = thrust(h, l, 'reach_thrust', 0, (-4, -7), (12, -8), 9, 12, pick(l, 38, 52, 70), pick(l, 2.4, 3.6, 4.8), .32, creep=-5, hold=6, rec=7, hit=hit, draw=9, **k); i = 0
    for _ in g:
        i += 1
        if i == 8: flock(h, l, n, end, far=far or pick(l, 96, 112, 130))
        yield
def c_run(h, l, n=26, end=None):                    # held: he runs in the middle of them
    c = h.c; cue(c, 'hooves')
    for i in range(pick(l, 2, 4, 7)): s_ = 1 if i % 2 else -1; Ram(h, l, h.x - (22 + 11 * (i // 2) + 6 * (i % 2)) * h.f, h.y + s_ * (12 + 3 * (i // 2 % 2)), (h.f, 0), 4.7, 100 + 10 * i, wait=i // 2, end=end)
    yield from run_(h, l, n, hit=lambda G: [ding(h, f, l, 2.6, 2, 1.1, spin=16) for f in G])
def c_blow(h, l, end=None, n=None, wave=None):
    c = h.c; dx, dy = dirv(h); T = h.weapon.reach + 6; x, y = h.x + T * dx, h.y + T * dy * .8; c.jolt = pick(l, 2, 3, 5); c.stop = pick(l, 1, 2, 3); cue(c, pick(l, 'heavy-dong-l1', 'heavy-dong-l2', 'heavy-dong-l3')); c.thud(x, y, pick(l, .5, .7, 1)); combed(c, x - 6 * dx, y + 2, (dx, dy), pick(l, 26, 38, 50), l)
    lips(c, x - 4 * dx, y + 2, 9, base(h) + (180 if h.dir == 'left' else 0), l, pick(l, 20, 30, 42), 16, 7, flat=1 if dx else .6)
    for f in [f for f in lined(h, 12) if along(h, f)[0] < T + 12]: ding(h, f, l, 1, .8, 1, ring=False, first=False)
    flock(h, l, n or pick(l, 3, 7, 11), end, 5.6, pick(l, 110, 126, 150), 30, l == 3 if wave is None else wave, 3.2)
def heavy_c(h, l, end=None): eyes(h, l, pick(l, 1, 2, 3), 14); yield from crookblow(h, l, lambda: c_blow(h, l, end))
def charged_c(h, l, end=None, n=26):                      # they run round him with the rake, and with the last round they go out over the field
    N = pick(l, 3, 5, 6)
    def each(i, k):
        if i == 0 and k == 2: eyes(h, l, pick(l, 1, 2, 3), 32)
    yield from charge(h, l, n, each=each)
    def start(r):
        cue(h.c, 'hooves')
        if r == 0:
            for i in range(N):
                o = i * 330 / N + 20 if l < 3 else (15, 52, 128, 160, 238, 285)[i]
                def orb(t, o=o, R=h.weapon.home + pick(l, 0, 2, 4) + (i % 2) * 5): a = rad((h.yaw or 0) - o); q = R * min(1, .5 + t * .08); return h.x + math.cos(a) * q * h.f0, h.y + math.sin(a) * q * .55
                x, y = h.x - 40, h.y; Ram(h, l, x, y, (h.f0, 0), 5.6, 96 + i * 4, wait=i // 2, orbit=orb, end=end, vx=2.6)
    h.f0 = h.f
    def fling(L): c_blow(h, l, end, pick(l, 1, 3, 9), l == 3)
    yield from rake(h, l, (12, 11, 10, 10), fling=fling, round_=start)
# ---- the clips of a
def ends(f): gone(f, 1 if f.vx >= 0 else -1)
def a_light(level):
    l = level; c = Land(); h = Shep(c, 62, 60, l); a = Mob(c, pick(l, 110, 114, 114), 60, 'crab'); b = Mob(c, pick(l, 0, 146, 148), 61, 'imp') if l > 1 else None; d = Mob(c, -26, 61, 'wolf', dir='right'); e = Mob(c, 214, 59, 'skeleton'); a.way = d.way = e.way = None; a.held_ = True; a.speed = .3
    if b: b.way = None
    def go():
        keys.say('THE VERY POINT, AND THE BELL RINGS'); yield from h.stand(8); a.held_ = False; a.way = lambda: (h.x + h.weapon.home + 15, h.y); keys.tap('light'); yield from a1(h, l); keys.tap('light'); yield from a2(h, l); keys.say(pick(l, 'THREE HEIGHTS, THE THIRD RINGS OUT', 'IT RINGS WHO STANDS BEHIND AS WELL', 'IT GOES THROUGH, AND A BELL STANDS UP')); keys.tap('light'); yield from a3(h, l, end=lambda f: later(c, 12 if l < 3 else 16, lambda: ends(f))); yield from h.away()
        d.x = -14; d.way = lambda: (h.x - pick(l, 22, 24, 26), h.y + 5); d.speed = (h.x - 21 + 14) / 13; yield from h.stand(pick(l, 12, 12, 14)); h.dir = 'left'; h.own = (7, -8); yield from h.stand(4); keys.say('TOO NEAR, ONLY WOOD. IT IS PUSHED OUT'); d.way = None; keys.tap('light'); yield from a1(h, l, home=0, go=1); keys.say('NOW IT STANDS RIGHT'); keys.tap('light'); yield from a2(h, l, home=0, hit=lambda: judge(h, l, 1.1, 1.6, 0, end=lambda f: later(c, 9, lambda: ends(f)))); yield from h.away(); yield from h.stand(9); h.dir = 'right'; h.own = (7, -8)
        e.speed = 1.4; e.x = 178; e.way = lambda: (h.x, h.y); keys.say('HELD, HE RUNS WITH IT'); yield from h.stand(3); keys.press('light', 1); keys.stick(1); yield from run_(h, l, 24, hit=lambda G: [ding(h, f, l, 2.4, 2, 1.2, spin=16) or later(c, 7, lambda f=f: ends(f)) for f in G]); keys.let('light'); keys.stick(); yield from h.away(); keys.say(); yield from h.stand(17)
    return reel(c, go())
def a_heavy(level):
    l = level; c = Land(); h = Shep(c, 54, 60, l); a = Mob(c, 112, 60, 'crab'); a2_ = Mob(c, 136, 57, 'imp') if l > 1 else a; b = Mob(c, 214, 50, 'imp'); d = Mob(c, 232, 66, 'crab'); e = Mob(c, -40, 58, 'wolf', dir='right'); seek(h, a, gap=pick(l, 42, 46, 50), speed=.5)
    for f in (b, d, e): f.way = None
    if l > 1: a2_.way = lambda: (a.x + 21, 57); a2_.speed = .5
    def go():
        keys.say('HIGH, LONG, AND HE HOPS BACK'); yield from h.stand(9); keys.tap('heavy'); yield from heavy_a(h, l, end=lambda f: later(c, 9, lambda: ends(f))); yield from h.away(); keys.say('THEY COME FROM BOTH SIDES'); b.way = lambda: (h.x + 2, h.y + 20); d.way = lambda: (h.x + 35, h.y + 3); e.way = lambda: (h.x - 30, h.y - 1); b.speed = 3.3; d.speed = 2.6; e.speed = 1.6; b.y = 78; b.x = 178; keys.stick(1); yield from h.go(16); keys.stick(); yield from charge_then(h, l)
        yield from h.away(); keys.say(); yield from h.stand(20)
    def charge_then(h, l): keys.say('HELD, FOUR ROUNDS, THE LAST ONE RINGS'); yield from charged_a(h, l, end=ends)
    return reel(c, go())
def big_swing_dodge(h, a): swings(a, h, 0, .8); yield from h.stand(5); keys.stick(-1); yield from h.roll(-20, 12); keys.stick(); h.dir = 'right'; yield from h.stand(8)
def a_big(level):
    l = level; c = Land(ground='heath'); h = Shep(c, 94, 60, l); a = Mob(c, 124, 64, 'banger'); a.way = lambda: (h.x + 21, h.y + 4); a.speed = .6
    def go():
        keys.say('TOO NEAR, IT DOES NOT MOVE. HE DOES'); yield from h.stand(10); keys.tap('light'); yield from a1(h, l, home=0, go=1); a.way = None; keys.say('FROM THERE EVERY THRUST RINGS'); keys.tap('light'); yield from a2(h, l, home=-3); keys.tap('light'); yield from a3(h, l, home=-4); yield from h.away(); a.way = lambda: (h.x + 30, h.y); a.speed = 1; yield from h.stand(12); a.way = None
        keys.say('UNDER ITS BLOW AND AWAY'); yield from big_swing_dodge(h, a); a.way = lambda: (h.x + 46, h.y); keys.say('THE CROOK, THE HOP, OUT OF ITS REACH'); keys.tap('heavy'); yield from heavy_a(h, l, end=lambda f: later(c, 14, lambda: ends(f))); yield from h.away(); keys.say(); yield from h.stand(18)
    return reel(c, go())
def a_fight(level):
    l = level; c = Land(ground='wheat'); h = Shep(c, 18, 62, l); a = Mob(c, 96, 61, 'imp'); b = Mob(c, 128, 64, 'crab'); g = Mob(c, 236, 61, 'banger'); d = Mob(c, -40, 62, 'wolf', dir='right'); seek(h, a, b, gap=46, speed=.4); d.way = g.way = None; e2 = lambda f: later(c, 14, lambda: ends(f))
    def go():
        yield from h.stand(5); keys.stick(1); yield from h.go(24, run=True); keys.stick(); keys.tap('light'); yield from a1(h, l); a.way = b.way = None; keys.say('AT THE POINT'); keys.tap('light'); yield from a2(h, l); keys.say('THROUGH BOTH'); keys.tap('light'); yield from a3(h, l, end=e2); yield from h.away(); d.x = -14; d.way = lambda: (h.x - 21, h.y + 5); d.speed = (h.x - 7) / 11; yield from h.stand(12); keys.say('BITTEN FROM BEHIND'); h_hurt(h, d); yield from move(h, 'hurt', 0, 7, -20, (6, -8), 17, .1); d.way = None; h.dir = 'left'
        keys.say('TOO NEAR, SO IT IS PUSHED OUT'); keys.tap('light'); yield from a1(h, l, home=0, wind=4, go=1); keys.tap('light'); yield from a2(h, l, home=0, hit=lambda: judge(h, l, 1, 1.4, 0, end=e2)); yield from h.away(); h.dir = 'right'; h.own = (7, -8); g.x = 206; g.way = lambda: (h.x + 44, h.y); g.speed = 2; x = [Mob(c, 220, 50, 'imp'), Mob(c, 232, 74, 'crab'), Mob(c, -30, 58, 'skeleton', dir='right')]; seek(h, *x[:2], gap=34, speed=2.4); x[0].way = lambda: (h.x + 30, h.y - 9); x[1].way = lambda: (h.x + 33, h.y + 9); x[2].way = lambda: (h.x - 30, h.y - 3); x[2].speed = 1.9
        keys.say('NOW ALL OF THEM'); yield from h.stand(6); yield from charged_a(h, l, end=lambda f: later(c, 6, lambda: ends(f)), n=12); yield from h.away(); keys.say(); yield from h.stand(20)
    return reel(c, go(), 232)
def updown(S, foe='crab', y=74, far=25, words=('LOOKING UP', 'LOOKING DOWN')):
    def film(level):
        l = level; c = Land(); h = Shep(c, 84, y, l, dir='up'); h.own = None; a = Mob(c, 84, y - far - 5, foe); d = Mob(c, 88, 122, foe); a.way = d.way = None; a.stunned = 0
        def go():
            keys.say(words[0]); yield from h.stand(4)
            for f in S: keys.tap('light'); yield from f(h, l)
            yield from h.away(); a.hidden or ends(a); d.way = lambda: (h.x, h.y + far); d.speed = 3; yield from h.stand(2); keys.stick(1); h.dir = 'right'; h.own = (7, -8); yield from h.go(6); keys.stick(0, -1); h.dir = 'up'; yield from h.go(0, -24, run=True); h.dir = 'down'; keys.say(words[1]); keys.stick(); yield from h.stand(3); d.speed = 1
            for f in S: keys.tap('light'); yield from f(h, l)
            yield from h.away(); later(c, 3, lambda: d.hidden or ends(d)); keys.say(); yield from h.stand(13)
        return reel(c, go(), 170)
    return film
# ---- the clips of b
def b_chain(h, l, end=None, last=None):
    keys.tap('light'); yield from b1(h, l); keys.tap('light'); yield from b2(h, l); keys.tap('light'); yield from b3(h, l, end if l < 3 else None, l < 3)
    if l == 3: keys.say('THE FOURTH, BY THE VERY BUTT'); keys.tap('light'); yield from b4(h, l, end)
def b_light(level):
    l = level; c = Land(); h = Shep(c, 42, 60, l); a = Mob(c, pick(l, 80, 83, 84), 60, 'crab'); b = Mob(c, pick(l, 113, 118, 142), 61, 'imp', dir='right'); e = Mob(c, 214, 60, 'skeleton'); g = Mob(c, 236, 61, 'crab'); a.way = b.way = e.way = g.way = None; d = Mob(c, -40, 60, 'wolf', dir='right'); d.way = None; late = lambda f: later(c, 11, lambda: ends(f))
    def go():
        keys.say('EVERY PUSH IS LONGER THAN THE LAST'); yield from h.stand(9); yield from b_chain(h, l, late); yield from h.away(); keys.say('ONE FROM BEHIND, THE SHORT ONE'); d.x = -14; d.way = lambda: (h.x - 34, h.y); d.speed = max(1, (h.x - 20) / 13); yield from h.stand(pick(l, 14, 14, 12)); h.dir = 'left'; h.own = (7, -8); yield from h.stand(3); d.way = None; keys.tap('light'); yield from b1(h, l, home=0, hit=lambda: (smoke(h, l, 3), b_hit(h, l, end=late))); yield from h.away(); h.dir = 'right'; h.own = (7, -8); yield from h.stand(4)
        keys.say('HELD, THEY STAY ON THE POINT'); keys.press('light', 1); e.x, g.x = h.x + 76, h.x + 92; e.way = g.way = lambda: (h.x, h.y); e.speed = g.speed = 1; yield from b_run(h, l, pick(l, 17, 18, 15), late); keys.let('light'); yield from h.away(); keys.say(); yield from h.stand(17)
    return reel(c, go())
def b_heavy(level):
    l = level; c = Land(); h = Shep(c, 56, 60, l); F = bF(l)[2] + 12; a = Mob(c, 56 + F, 60, 'crab'); b = Mob(c, 210, 50, 'imp'); d = Mob(c, 226, 68, 'crab'); e = Mob(c, -36, 58, 'wolf', dir='right'); z = Mob(c, 232, 57, 'skeleton', dir='right')
    for f in (a, b, d, e, z): f.way = None
    def go():
        keys.say('THE WHOLE POLE COMES DOWN'); yield from h.stand(9); keys.tap('heavy'); yield from heavy_b(h, l, end=lambda f: later(c, 10, lambda: ends(f))); yield from h.away(); b.way = lambda: (h.x + 26, h.y - 9); d.way = lambda: (h.x + 30, h.y + 9); e.way = lambda: (h.x - 25, h.y - 2); b.speed = d.speed = 2.6; e.speed = 1.6; z.x = 196; z.speed = 2; z.way = lambda: (h.x + pick(l, 80, 84, 90), h.y - 1); keys.stick(1); yield from h.go(20); keys.stick()
        keys.say('ROUND BY ROUND FURTHER, THEN ALL OF IT'); later(c, 34, lambda: (setattr(z, 'way', None), setattr(z, 'dir', 'right'))); yield from charged_b(h, l, end=ends); yield from h.away(); keys.say(); yield from h.stand(20)
    return reel(c, go())
def b_big(level):
    l = level; c = Land(ground='sand'); h = Shep(c, 44, 60, l); a = Mob(c, 88, 60, 'banger'); a.way = None
    def go():
        keys.say('IT BACKS AWAY'); yield from h.stand(9); keys.tap('light'); yield from b1(h, l); a.way = lambda: (h.x + 72, h.y); a.speed = 1.5; keys.say('AND IS REACHED ALL THE SAME'); keys.tap('light'); yield from b2(h, l); keys.tap('light'); yield from b3(h, l); a.way = None; yield from h.away(); a.way = lambda: (h.x + 30, h.y); a.speed = 1.3; yield from h.stand(12); a.way = None; keys.say(); yield from big_swing_dodge(h, a); a.way = lambda: (h.x + 48, h.y); yield from h.stand(3)
        keys.say('THE WHOLE LENGTH OF IT'); keys.tap('heavy'); yield from heavy_b(h, l, end=lambda f: later(c, 14, lambda: ends(f))); yield from h.away(); keys.say(); yield from h.stand(18)
    return reel(c, go())
def b_fight(level):
    l = level; c = Land(ground='sand'); h = Shep(c, 18, 62, l); a = Mob(c, 92, 61, 'crab'); b = Mob(c, 128, 63, 'imp'); g = Mob(c, 240, 62, 'banger'); d = Mob(c, -60, 62, 'wolf', dir='right'); a.way = lambda: (h.x + 60, 61); a.speed = 1.2; b.way = d.way = g.way = None; late = lambda f: later(c, 9, lambda: ends(f))
    def go():
        yield from h.stand(5); keys.stick(1); yield from h.go(14, run=True); keys.stick(); keys.say('IT RUNS, THE SHAFT RUNS FASTER'); yield from b_chain(h, l, late); yield from h.away(); d.x = -14; d.way = lambda: (h.x - 18, h.y); d.speed = (h.x - 4) / 7; yield from h.stand(7); keys.say('BARE BEHIND THE LONG ONE'); h_hurt(h, d); yield from move(h, 'hurt', 0, 6, -20, (6, -8), 4, .1); d.way = lambda: (h.x + 34, h.y); keys.stick(-1); yield from h.roll(-34, 12); keys.stick()
        h.dir = 'left' if d.x < h.x else 'right'; d.way = None; keys.tap('light'); yield from b1(h, l, home=0, wind=4, hit=lambda: (smoke(h, l, 3), b_hit(h, l, end=late))); yield from h.away(); h.dir = 'right'; h.own = (7, -8); x = [Mob(c, 200, 52, 'imp'), Mob(c, 214, 74, 'crab')]; g.x = 210; g.way = lambda: (h.x + 72, h.y - 3); g.speed = 1.6; x[0].way = lambda: (h.x + 27, h.y - 9); x[1].way = lambda: (h.x + 30, h.y + 10); x[0].speed = x[1].speed = 2.2; yield from h.stand(3)
        keys.say('ROUND BY ROUND FURTHER OUT'); yield from charged_b(h, l, end=late, n=8); yield from h.away(); keys.say(); yield from h.stand(17)
    return reel(c, go(), 250)
# ---- the clips of c
def c_light(level):
    l = level; c = Land(); h = Shep(c, 62, 60, l); a = Mob(c, pick(l, 106, 107, 110), 60, 'crab'); b = Mob(c, 136, pick(l, 60, 68, 70), 'imp') if l > 1 else None; e = Mob(c, 214, 60, 'skeleton'); g = Mob(c, 232, 71, 'crab'); a.way = e.way = g.way = None
    if b: b.way = None
    def go():
        keys.say('HE KNOCKS, AND BEHIND HIM THEY WAIT'); yield from h.stand(9); keys.tap('light'); yield from c1(h, l); keys.tap('light'); yield from c2(h, l); keys.say(pick(l, 'THE THIRD CALLS ONE PAST HIS HIP', 'THE THIRD CALLS THREE', 'THE THIRD CALLS A WHOLE ROW')); keys.tap('light'); yield from c3(h, l, ends); yield from h.away(); yield from h.stand(18); keys.stick(-1); h.dir = 'left'; h.own = (7, -8); yield from h.go(-34); h.dir = 'right'; h.own = (7, -8); keys.stick(); yield from h.stand(3)
        keys.say('HELD, HE RUNS IN THE MIDDLE OF THEM'); e.x, g.x = 170, 186; e.way = g.way = lambda: (h.x + 10, 60); e.speed = g.speed = .6; keys.press('light', 1); keys.stick(1); yield from c_run(h, l, 24, ends); keys.let('light'); keys.stick(); yield from h.away(); keys.say(); yield from h.stand(20)
    return reel(c, go())
def c_heavy(level):
    l = level; c = Land(); h = Shep(c, 66, 60, l); a = Mob(c, 122, 60, 'crab'); a.way = None; b, d, e = Mob(c, 330, 48, 'imp'), Mob(c, 350, 70, 'crab'), Mob(c, -36, 58, 'wolf', dir='right'); z = Mob(c, 146, 74, 'skeleton') if l > 1 else None
    for f in (b, d, e, z):
        if f: f.way = None
    def go():
        keys.say('THE BELL STRIKES THE GROUND'); yield from h.stand(9); keys.tap('heavy'); yield from heavy_c(h, l, end=ends); keys.say(pick(l, 'THREE OF THEM', 'A WEDGE OF SEVEN', 'THE WHOLE FLOCK')); yield from h.away(); yield from h.stand(pick(l, 8, 10, 14)); b.x, d.x, b.hidden, d.hidden = 206, 224, False, False; b.way = lambda: (h.x + 62, h.y - 8); d.way = lambda: (h.x + 72, h.y + 9); e.way = lambda: (h.x - 28, h.y - 2); b.speed = d.speed = 1.6; e.speed = 1.8; yield from h.stand(8)
        keys.say('HELD, THEY RUN ROUND HIM FIRST'); yield from charged_c(h, l, end=ends); yield from h.away(); keys.say(); yield from h.stand(22)
    return reel(c, go())
def c_big(level):
    l = level; c = Land(ground='heath'); h = Shep(c, 56, 60, l); a = Mob(c, 104, 60, 'banger'); a.way = lambda: (h.x + 46, h.y)
    c.aim = None
    def falls():
        n = a.hits + 8
        for _ in range(60):
            if a.hits >= n: break
            yield
        for _ in range(3): yield
        a.hidden or ends(a)
    def go():
        keys.say('KNOCK, KNOCK'); yield from h.stand(9); keys.tap('light'); yield from c1(h, l); keys.tap('light'); yield from c2(h, l); keys.say('IT STRIKES AT THE RAMS'); c.aim = a; a.way = None; swings(a, h, 6, .8); keys.tap('light'); yield from c3(h, l); yield from h.away(); yield from h.stand(14); a.way = lambda: (h.x + 46, h.y); a.speed = 1.2; yield from h.stand(8)
        keys.say('SEVEN OF THEM MOVE IT'); keys.tap('heavy'); c.go(falls()); yield from heavy_c(h, l); yield from h.away(); yield from h.stand(8); a.hidden or ends(a); keys.say(); yield from h.stand(20)
    return reel(c, go())
def c_fight(level):
    l = level; c = Land(ground='heath'); h = Shep(c, 24, 60, l); a = Mob(c, 112, 60, 'crab'); b = Mob(c, 146, 50, 'imp'); g = Mob(c, 240, 60, 'banger'); d = Mob(c, -60, 60, 'wolf', dir='right'); seek(h, a, gap=46, speed=.6); b.way = lambda: (h.x + 62, 51); b.speed = .5; d.way = g.way = None
    def go():
        yield from h.stand(5); keys.stick(1); yield from h.go(35, run=True); keys.stick(); keys.tap('light'); yield from c1(h, l); keys.say('THEY ARE COMING'); keys.tap('light'); yield from c2(h, l); keys.tap('light'); yield from c3(h, l, ends); yield from h.away(); d.x = -14; d.way = lambda: (h.x - 18, h.y); d.speed = (h.x - 4) / 11; yield from h.stand(12); keys.say('STRUCK FROM BEHIND'); h_hurt(h, d); yield from move(h, 'hurt', 0, 6, -20, (6, -8), 4, .1); d.way = None
        h.dir = 'left'; keys.tap('light'); yield from c2(h, l, home=0, wind=5, hit=lambda: judge(h, l, 1, 2, 1, end=ends) or [ends(f) for f in lined(h)[:1] if along(h, f)[0] < 40]); yield from h.away(); h.dir = 'right'; h.own = (7, -8); x = [Mob(c, 204, 48, 'imp'), Mob(c, 222, 74, 'crab'), Mob(c, 236, 56, 'skeleton')]; g.x = 214; g.way = lambda: (h.x + 71, h.y - 2); g.speed = 2; [setattr(q, 'speed', 2.2) for q in x]; x[0].way = lambda: (h.x + 44, h.y - 11); x[1].way = lambda: (h.x + 66, h.y + 13); x[2].way = lambda: (h.x + 88, h.y + 3); yield from h.stand(6)
        keys.say('THE WHOLE FLOCK, ROUND AND OUT'); yield from charged_c(h, l, end=ends, n=12); yield from h.away(); keys.say(); yield from h.stand(22)
    return reel(c, go(), 232)
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, a_updown=updown((a1, a2, a3)), b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, b_updown=updown((b1, b2, b3), far=20), c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight, c_updown=updown((c1, c2, lambda h, l: c3(h, l, ends))))
LEVELS = {**{f'{s}_big': (2,) for s in 'abc'}, **{f'{s}_fight': (3,) for s in 'abc'}, **{f'{s}_updown': (2,) for s in 'abc'}}
