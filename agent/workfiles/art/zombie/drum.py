# drum.py: the Drum. his heart does not beat, this does. No sound on the page: a stroke is seen on the skin, on him, on the grass and on the feet of all who keep step
from scene import *
from scene import _all
LOOK = {1: dict(rx=6.5, h=6, at=(8, -10), stick=8, r=54, smear='sou', w=2.2, tuft='gW', kind='splinter'),
        2: dict(rx=7.5, h=11, at=(10, -14), stick=9, r=66, smear='sor', w=3, tuft='gs', kind='dirt'),
        3: dict(rx=12.5, h=14, at=(16, -12), stick=11, r=84, smear='Wyb', w=4.4, tuft='yW', kind='stone')}
WARM = ({}, dict(W='e', y='u'), dict(W='s', y='o', e='s', b='u'), dict(W='o', y='r', e='o', u='r', b='w'), dict(W='s', y='r', e='r', u='r', b='r'))
@functools.lru_cache(maxsize=4000)
def drum(level, tilt, push, lit, warm, torn, tick):
    """round the middle of its skin. push: 3 .. -3 px the skin stands in (struck) or out; lit 0..3 light under it; warm 0..4 (set c); torn: its skin in rags"""
    L = LOOK[level]; rx, h = L['rx'], L['h']; ry = rx * (.42 if level < 3 else .33); a = math.radians(tilt); ax, ay = -math.sin(a), math.cos(a); skin, body = {}, {}; R = math.ceil(rx + h) + 4
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            u, v = x * ax + y * ay, x * ay - y * ax; q = v / rx
            if abs(q) > 1: continue
            e = q * q + (u / ry) ** 2; f = ry * math.sqrt(1 - q * q); up = max(0, -push) * (1 - q * q) ** .7; phi = math.asin(q)
            if e <= 1 or -f - up <= u < 0:
                rim = e > (.72 if level < 3 else .8) and u > -f - .01 and not (up and u < 0 and abs(q) < .8); m = math.hypot(q, u / ry)
                if rim: c = {1: 'suw', 2: 'sso', 3: 'yyb'}[level][0 if v < rx * .2 else 1 if v < rx * .7 else 2]
                elif torn: g = math.atan2(u / ry, q); c = 'k' if m < .55 + .35 * math.sin(g * 5 + tick * .8) else {1: 'W', 2: 'e', 3: 'W'}[level]; c = 'W' if c == 'k' and level == 3 and lit and m < .4 else c
                else:
                    c = {1: 'W', 2: 'e', 3: 'W'}[level]; sh = {1: 'e', 2: 'u', 3: 'y'}[level]
                    if push > 0: c = {1: 'u', 2: 'w', 3: 'b'}[level] if m < .22 * push ** .5 else sh if m < .3 * push ** .5 + .12 else c
                    elif push < 0: c = 'W' if u < -f * .2 - up * .3 else c if q < .4 else sh
                    elif q * .8 + u / ry * .6 > .55: c = sh
                    if level == 1 and push <= 0 and .25 < q < .62 and abs(u + (q - .25) * 3) < 1.0: c = 'k'      # the tear
                    if level == 2 and push <= 0 and abs(v - 2) < 2.6 and abs(u + .6) < 1.3: c = 'u' if abs(v - 2) < 1.8 else 'w'
                    if level == 3 and lit >= 2 and push <= 0: c = 'W'
                    c = WARM[warm].get(c, c)
                skin[x, y] = c; continue
            if u < 0: continue
            d = u - f                                   # px below the near rim
            if level < 3:
                if d > h: continue
                if d < 2 or d > h - 1.6: c = {1: 'ouw', 2: 'sso'}[level][0 if q < -.1 else 1 if q < .55 else 2]
                elif level == 1:
                    z = abs(((phi * 2.4 + 20) % 2) - 1); c = 'W' if abs(d - 2 - z * (h - 3.6)) < .8 else 'sou'[0 if q < -.35 else 1 if q < .45 else 2]
                else:
                    z = abs(((phi * 1.9 + 20) % 2) - 1); r = d - 2 - z * (h - 4); c = 's' if abs(r) < .9 else ('r' if q < .3 else 'w') if r > 0 else ('w' if q < .3 else 'k')
                    if warm > 2: c = {'k': 'w', 'w': 'r'}.get(c, c)
            else:
                if u > h or abs(v) > rx * math.sqrt(max(0, 1 - (u / h) ** 2.4)): continue
                if d < 2.2: c = ('y' if q < -.3 else 'b') if int(phi * 5 + 20) % 2 else 'n'
                elif d < 3.4 and lit: c = 'W' if lit > 1 else 'y'
                else:
                    k = q * .8 + u / h * .55; c = 'b' if k < -.38 else 'n' if k < .5 else 'k'
                    if abs(phi * 3.2 % 1.6 - .8) < .16 and lit > 1 or abs(d - 6) < .5 and int(phi * 6 + 30) % 3 == 0: c = 'W' if lit > 2 else 'y'
                    if warm > 2: c = {'n': 'w', 'b': 'r'}.get(c, c)
            body[x, y] = c
    return ink({**body, **skin})
def stick(level, ang):
    L = LOOK[level]; a = math.radians(ang); n = L['stick']; px = {}; p = lambda d: (math.cos(a) * d, math.sin(a) * d)
    line(px, p(-2), p(n), 1.6 if level < 3 else 2, {1: 'su', 2: 'ou', 3: 'eu'}[level]); m = p(n)
    if level > 1:
        r = 2.1 if level == 2 else 2.9
        for x in range(-4, 5):
            for y in range(-4, 5):
                if math.hypot(x, y) <= r: px[round(m[0]) + x, round(m[1]) + y] = ('WeW' if level == 2 else 'ybb')[0 if x + y < 0 else 2 if x + y < 2 else 1] if x + y < 2 else ('u' if level == 2 else 'n')
    return ink(px)
def cloth(a, b, c):                                  # strap, rope or chain from his neck to the hoop
    px = {}; line(px, a, b, 1, c); return px
class Him(Zombie):
    def __init__(s, c, x, y, level, dir='right', **k):
        s.L = LOOK[level]; s.since = 99; s.power = 1; s.bump = 0; s.arm = 0; s.warm = 0; s.torn = 0; s.sw = s.swv = 0; s.up_ = 0; s.heard = []; s.glow = 0; s.carry = False; s.last = -99
        super().__init__(c, x, y, level, dir, rest=ready(level), **k); s.p = s.rest; s.held = s.gear; s.restang = s.ang = 24; s.restang2 = s.ang2 = 24
        s.track('tip', lambda m: m.tip()); c.each.append(smear(s, 'tip', 4, s.L['w'], s.L['smear'])); c.each.append(s.live_)
        if level == 3: s.off = lambda at, ang, me: moved(stick(3, ang), *at)
    def anchor(s, q): a = super().anchor(q); return (a[0], s.y - 3, a[2]) if q == 'wrist' else a      # its links fall behind the drum
    def where(s):
        p = s.live(); x, y = s.L['at']; f = s.side_; lift = -2 if s.carry and s.level > 1 else 0
        return ((x + p.lean * 6, y + round(p.sink * .5) + lift) if f == 'right' else (0, y + 3 + lift + round(p.sink)))
    def tip(s): h = s.hand(); a = math.radians(s.ang); n = s.L['stick']; return h[0] + math.cos(a) * n, h[1] + math.sin(a) * n
    def press_(s): k = s.since; b = s.power; return round((3, 2, -3, -2, 1, -1, 0)[min(6, k)] * min(1, b + .2)) if k < 7 else (-1 if s.level == 3 and s.c.t % 46 in (0, 1, 2, 3, 9, 10) else 0)
    def gear(s, at, ang, me):
        x, y = s.where(); L = s.L; f = s.side_; t = round((s.sw + (8 if f == 'right' and s.level < 3 else 0)) / 4) * 4; lit = 0 if s.level < 3 else 3 if s.since < 4 else 2 if s.since < 9 or s.warm > 2 else 1; px = {}
        k = 2 if s.since < 2 else 0; j = 1 if s.since < 2 else -1 if s.since < 4 else 0
        n = (0, -11) if f == 'right' else (4, -10); tone = {1: 'u', 2: 's', 3: 'y'}[s.level]
        d = moved(drum(s.level, t, s.press_(), lit, s.warm, s.torn, s.c.t // 3 % 9 if s.torn else 0), x, y + j)
        for q in ((-L['rx'] + 1, 0), (L['rx'] - 1, 0)) if f == 'down' else ((-L['rx'] + 1, 0), (1, -L['rx'] * .4)): px.update(ink(cloth(n if q[0] < 2 else (-n[0] + 1, n[1]), (x + q[0], y + q[1] + 1), tone)))
        g = {**px, **d, **s.hung(x, y + j)}
        return {**g, **moved(stick(s.level, ang), *at)} if f != 'up' else g
    def hung(s, x, y):                               # what lives on it: a frayed end, claws on strings, links
        L = s.L; w = s.since; j = (0, -3, -4, -4, -3, -1, 0, 1, 0)[min(8, w)]; q = round(s.sw * .12 + math.sin(s.c.t * .11) * .7); ry = L['rx'] * .42; out = {}
        if s.level == 1: out = {(x + 4, y + 5): 'W', (x + 4 + (q > 0), y + 6 + min(0, j // 2)): 'W', (x + 5 + q, y + 7 + j // 2): 'e', (x + 5 + q, y + 8 + j // 2): 's'}; return {(round(a), round(b)): c for (a, b), c in out.items()}
        if s.level == 2:
            for i, dx in enumerate((8, 11)):
                X = x + dx + (q if j else round(q * .6)); Y = y + 5 - 2 * i + (j if i % 2 else round(j * .7)); g = {(0, -3): 'u', (0, -2): 'u', (0, -1): 'k', (0, 0): 'W', (1, 0): 'y', (0, 1): 'W', (1, 1): 'W', (0, 2): 'y', (1, 3): 'y'}
                out.update({(round(X) + a, round(Y) + b): c for (a, b), c in ink(g).items()})
        return out
    def live(s):
        p = super().live()
        if s.carry and s.side_ != 'up': r = s.rest; p.near, p.far = (r.near, r.far) if s.side_ == 'right' else ((-7, -9), (7, -9))
        elif p.near is None: p.near, p.far = (-7, -9), (7, -9)
        b = s.bump; p.sink = min(4, p.sink + 1.8 * b); p.head = (p.head[0], p.head[1] + 1.2 * b)
        if s.warm and s.calm: p.head = (p.head[0] + .3 * s.warm, p.head[1]); p.sink = max(-1, p.sink - .3 * s.warm)
        return p
    def cell(s):
        q = super().cell()
        if s.warm: q = Cell({k: ({'p': 'u', 'i': 'r'} if s.warm < 3 else {'p': 'o', 'e': 's' if s.since < 6 else 'e'}).get(v, v) if k[1] < -10 and abs(k[0]) < 9 else v for k, v in q.px.items()}, True)
        return q
    def tick(s):
        super().tick(); s.since += 1; s.bump *= .7; s.swv += -.16 * s.sw - 1.3 * s.vx * s.f * (1 if s.carry else 0); s.swv *= .82; s.sw = max(-14, min(14, s.sw + s.swv))
    def live_(s, sc, t):
        if s.hidden: return
        x, y = s.where(); L = s.L; wx = s.x + s.f * x; r = L['rx'] + 1; sc.flat(Cell({(a, b): 'g' for a in range(-round(r), round(r) + 1) for b in range(-3, 4) if (a / r) ** 2 + (b / 2.8) ** 2 <= 1}), wx, s.y + 1)
        if s.level == 3:
            if t % 7 == 0: s.c.bit(wx + random.uniform(-9, 9), s.y + 1, -y - 3, 0, 0, .35, 0, 18, 'Wyyb', shape='flake', sway=.3)
        if s.level == 2 and s.since == 1: s.c.burst('sso', wx, s.y + 1, -y, 7, 1.5, 270, 170, lift=1.5, shape='flake', life=16, rest=4)
        if s.level == 1 and s.since == 1: s.c.burst('Wss', wx, s.y + 1, -y, 4, 1.2, 270, 170, lift=1.3, shape='flake', life=14, rest=4)
        if s.level == 3 and s.since == 1: s.c.burst('Wyyb', wx, s.y + 1, -y, 10, 2, 270, 180, lift=1.9, shape='flake', life=20, rest=0)
    def go(s, dx, dy=0, **k): s.carry = True; yield from super().go(dx, dy, **k); s.carry = False; s.p = s.rest; s.calm = True
    # the stroke: as his arm goes up every leg that hears him goes up, as it falls they fall
    def beat(s, power=1.0, r=None):
        s.since = 0; s.power = power; s.bump = 1.1 * power; s.last = s.c.t; x = s.x + s.f * s.where()[0]; s.arm = 0; quake(s.c, x, s.y + 1, (r or s.L['r']) * (.75 + .25 * power), power, s.level); s.c.jolt = max(s.c.jolt, 2 if power > .8 else 0) if s.level > 1 else s.c.jolt
        for e in list(s.c.foes) + list(getattr(s.c, 'rank', [])):
            if isinstance(e, Ear) and not e.hidden: e.hear(s, power)
    def raise_(s, n=6, high=1.0, how='both'):
        up = lifted(s.level, high); g = s.play(Key(up, n, how=how, ang=-115, ang2=-80))
        for i in range(n): next(g, None); s.arm = high * EASE['both']((i + 1) / n); yield
        next(g, None)
    def fall_(s, power=1.0, both=False, hold=3):
        yield from s.play(Key(struck_(s.level, power, both), 2, how='line', ang=38, ang2=38 if both else 24, smear=True)); s.beat(power); yield from s.play(Key(struck_(s.level, power, both), hold))
    def stroke(s, n=6, power=1.0, back=4): keys.tap('light'); yield from s.raise_(n, .75 + .25 * power); yield from s.fall_(power); yield from s.play(Key(s.rest, back, how='both', ang=24, ang2=24))
    def roll(s, n, each=None, every=4, power=.45):    # the held one: small quick strokes, hand and hand
        for i in range(n):
            k = i % every / every; h = 1 if i // every % 2 else 0; q = struck_(s.level, .4, False); r = lifted(s.level, .35); z = q.mix(r, abs(math.sin(k * math.pi))); s.calm = False; s.p = z; s.ang = lerp(38, -30, abs(math.sin(k * math.pi))); s.ang2 = lerp(-30, 38, abs(math.sin(k * math.pi))); s.arm = .3 * math.sin(k * math.pi)
            if i % every == 0: s.beat(power)
            if each: each(i)
            yield
        s.arm = 0
def contact(level, power=1): x, y = LOOK[level]['at']; n = LOOK[level]['stick']; a = math.radians(38); return x + 1.5 - math.cos(a) * n, y + 1 - math.sin(a) * n + 1.2 * power
def ready(level): h = contact(level); return P(near=(h[0] - 1, h[1] + 1), far={1: (5, -8), 2: (4, -10), 3: (9, -12)}[level], feet=((-2, 0), (3, 0)) if level > 1 else None)
def lifted(level, k=1.0): return P(sink=.4 * k, lean=-.2 * k, tilt=-10 * k, near=(5 - 2 * k, -13 - 6.5 * k), far={1: (5, -9), 2: (4, -11), 3: (8, -15)}[level], feet=((-4, 0), (4, 0)))
def struck_(level, k=1.0, both=False): h = contact(level); return P(sink=1.2 + 1.6 * k, lean=.1 + .2 * k, tilt=6 + 12 * k, head=(0, k), near=(h[0], h[1] + k), far=(h[0] + 3, h[1] + 1) if both else {1: (6, -8), 2: (5, -10), 3: (9, -11)}[level], feet=((-4, 0), (5, 0)))
def quake(c, x, y, r, power, level):                  # the field jumps: every tuft in hearing stands up and bows away from the drum, clods leave the ground
    t0 = c.t; T = []; tones = LOOK[level]['tuft']
    for i in range(-9, 10):
        for j in range(-6, 7):
            X = round(x) // 12 * 12 + i * 12 + round(noise2(i + round(x) // 12, j, 3) * 9) - 4; Y = round(y) // 8 * 8 + j * 8 + round(noise2(j, i + round(x) // 12, 7) * 6) - 3; d = math.hypot(X - x, (Y - y) * 1.7) / r
            if .16 < d < 1 and noise2(X, Y, 2) < .85 - .5 * d: T.append((X, Y, d, noise2(X, Y, 5)))
    def d_(sc, t):
        k = t - t0
        if k > 7: return
        e = (.7, 1, .9, .7, .5, .32, .2, .1)[k] * (.45 + .55 * power)
        for X, Y, d, n in T:
            h = e * (12 - 8.5 * d) * (.7 + .6 * n); way = 1 if X > x else -1
            if h < 1: continue
            px = {}
            for b, (o, s_) in enumerate(((-2, .6), (0, 1), (1, .8), (3, .55))):
                H = max(1, round(h * s_))
                for z in range(H): px[o + round(way * (z / max(1, H)) ** 1.6 * h * .45), -z] = tones[1] if z >= H - 1 - (level == 3) and H > 3 else tones[0] if level < 3 or z > H * .4 else 'g'
            sc.put(Cell({**{(a + 1, b): 'n' if level < 3 else 'b' for (a, b) in px if (a + 1, b) not in px and a == 0 and b > -2}, **px}, level == 3), X, Y, shadow=False)
    c.each.append(d_); m = [q for q in T if q[2] < .55 and q[3] > .4][:round((3 + 2 * level) * power)]
    for X, Y, d, n in m: c.bit(X, Y, 1, (.3 if X > x else -.3), 0, (2.6 - 1.4 * d) * (.5 + .5 * power), .3, 16, {1: 'wwww', 2: 'uwww', 3: 'ybbn'}[level], shape='chip', rest=5, bounce=0, glow=False)
def mark(c, px, x, y, n=40):                          # lies on the grass and closes again
    t0 = c.t
    def d(sc, t):
        k = (t - t0) / n
        if k < 1: sc.flat(Cell({q: v if k < .5 else 'g' for q, v in px.items() if k < .5 or noise2(q[0] + round(x), q[1]) > (k - .5) * 2}), x, y)
    c.each.append(d)
class Ear(Foe):
    """a foe that hears: in step it moves on the stroke only. rear follows his arm, tread is the foot coming down"""
    def __init__(s, c, x, y, big=False, dir='left', way=None, speed=.55):
        super().__init__(c, x, y, big, dir); s.tuned = False; s.moves = []; s.steady = 0; s.gap = 20; s.stride = 8; s.goal = None; s.lost = 0; s.tip_ = 0; s.pit = 0; s.heard = 0; s.speed = speed; s.way = way; s.mode = 'come'; s.rear = 0; s.flat_ = False; s.ears = True
    def hear(s, me, power):
        if not s.ears or abs(s.x - me.x) > me.L['r'] + 14 or getattr(me, 'leading', False) and not s.tuned: return
        s.heard += 1
        if s.flat_: return
        if not s.tuned: s.tuned = True; s.way = None; s.dir = 'right' if me.x > s.x else 'left'; s.sq = .8; s.steady = 3; stamp(s.c, s, me.level, .6); return
        s.tread(me, power)
    def tread(s, me, power):
        n = s.stride * (1 if power > .6 else .42) * (.8 if s.big else 1); gap = (s.gap if power > .6 else s.gap - 7) + (6 if s.big else 0); gx, gy = s.goal() if s.goal else (me.x, me.y); d = math.hypot(gx - s.x, gy - s.y) or 1; stay = 0 if s.goal else ({1: 33, 2: 36, 3: 45}[me.level] if (s.x - me.x) * me.f > 0 else 30) + (7 if s.big else 0) - (0 if power > .6 else 3)
        dx, dy = (gx - s.x) / d * min(n, max(0, d - stay)), (gy - s.y) / d * min(n, max(0, d - stay)); s.dir = 'right' if gx > s.x else 'left' if gx < s.x else s.dir
        for e in s.c.foes:
            if e is not s and not e.hidden and getattr(e, 'tuned', False) and math.hypot(e.x - gx, e.y - gy) < d and math.hypot(e.x - s.x - dx, (e.y - s.y - dy) * 1.6) < gap: dx *= .15; dy *= .15
        s.moves = [(dx * .6, dy * .6), (dx * .4, dy * .4)]; s.steps += 4; s.steady = 3; s.sq = .84 if power > .6 else .94; stamp(s.c, s, me.level, power)
        if s.big and power > .6: s.c.thud(s.x - 6 * s.f, s.y, .5)
    def tick(s):
        if s.moves and not s.held_: a, b = s.moves.pop(0); s.x += a; s.y += b
        s.steady -= 1; s.sq = 1 if s.steady <= 0 else s.sq
        a = s.c.me.arm if s.tuned and not s.flat_ and s.ears and abs(s.x - s.c.me.x) < s.c.me.L['r'] + 14 else 0; s.rear = a if a > s.rear else s.rear * .3 if s.moves or s.steady > 0 else a; super().tick()
    def cell(s):
        q = super().cell(); k = s.rear * (.34 if s.big else .5)
        if k > .04 and not s.stunned > 0: q = Cell({(x - round(s.f * -y * k * .3), y - max(0, round((s.f * x + 5) * k))): v for (x, y), v in q.px.items()}, True); q = Cell(solid_(q.px), True)
        if s.tip_: q = ground_(rot(q, s.tip_))
        return q
    def wreck(s, power=1.6, n=8, way=0):
        if s.hidden: return
        s.stunned = 0; shatter(s.c, s, n + 3 * s.big, power, None, 1.7, 22, 3, way); s.c.burst('ember', s.x, s.y, s.high, 8, 2, lift=1.4, life=14); s.c.burst('steel', s.x, s.y, s.high, 4, 2, lift=2, shape='shard', rest=16, streak=0, life=20); s.c.puff(s.x, s.y, s.high, 6 + 3 * s.big, 'Wyb', 13)
    def draw(s, sc):
        super().draw(sc)
        if s.rear > .5 and not s.hidden: sc.flat(Cell({(a, b): 'n' for a in range(-2, 3) for b in (0, 1)}), s.x - 5 * s.f, s.y)
    def topple(s, way, onto=None, n=8, breaks=True):   # over, slow then fast
        s.ears = False; s.rear = 0; x = s.x; s.way = None
        for i in range(n): k = heavy((i + 1) / n); s.tip_ = way * (84 if s.big else 165) * k; s.x = x + way * (4 if s.big else 8) * k; yield
        s.c.thud(s.x + way * (14 if s.big else 7), s.y, 1.2 if s.big else .7)
        if onto and not onto.hidden: onto.hit(1.2 * way, up=0, stun=8)
        if breaks: s.flash = 2; yield; yield; s.wreck(1.0, 7, -way * 1.1)
        else: s.flat_ = True
def solid_(px):                                       # after a shear: holes closed
    out = dict(px)
    for (x, y) in list(px):
        if (x, y + 1) not in px and (x, y + 2) in px: out[x, y + 1] = px[x, y]
    return out
def stamp(c, e, level, power=1.0):                    # a foot comes down: its print, earth out to both sides
    w = 2 if e.big else 1; x = e.x + 5 * e.f; px = {}
    for i in (-1, 1):
        for a in range(-1 - w, 2 + w): px[i * (4 + w) + a, 1] = 'w' if level < 3 else 'n'; px[i * (4 + w) + a, 2 if abs(a) < 2 else 1] = 'n'
    mark(c, px, x, e.y, 46)
    if power > .5: c.burst({1: 'ssug', 2: 'souw', 3: 'Wyyb'}[level], x, e.y + 1, 0, 6 + 4 * w, 1.6 + .3 * w, 270, 340, lift=1.1, shape='flake', life=11, rest=3, glow=False)
def arms(level):
    c = Stage(); me = Him(c, 62, 62, level)
    def go():
        yield from me.stand(16); yield from me.raise_(7); yield from me.fall_(1); yield from me.settle(5); yield from me.stand(5); yield from me.go(34); yield from me.stand(8); me.dir = 'left'; yield from me.stand(4); yield from me.go(-34, speed=1.5); yield from me.stand(3); me.dir = 'down'; yield from me.stand(9); me.dir = 'right'; yield from me.stand(6)
    return c.film(go(), n=118)
def walkers(me): return lambda: (me.x + 20, me.y)
def crab(c, x, y, big=False, way=None, speed=.55, dir=None): me = c.me; return Ear(c, x, y, big, dir or ('left' if x > me.x else 'right'), way or (lambda: (me.x + (26 if x > me.x else -22), me.y + (y - me.y) * .5)), speed)
def live_foes(c, side=0): return [f for f in c.foes if not f.hidden and (not side or (f.x - c.me.x) * side > 0)]
def bite(f, me, wait_=0):                             # it strikes him, on the stroke as all it does
    yield from wait(wait_); f.held_ = True
    for i in range(3): f.lean = -.1 * f.f * (i + 1) / 3; yield
    f.lean = .3 * f.f; f.vx = 1.5 * f.f; me.struck(f.f); yield; yield; f.lean = 0; f.held_ = False
# a: in step
def missing(me, dur=15, order=None, falls=True):       # the stroke that does not come: all on one leg, then the farthest goes over and takes the next along
    c = me.c; keys.tap('heavy'); yield from me.raise_(9, 1.0, 'out'); me.arm = 1; T = [f for f in live_foes(c) if f.tuned and f.ears]
    for i in range(dur):
        me.arm = 1; me.tremble = i > dur - 6
        for f in T: f.shake = i > dur * .4
        yield
    me.tremble = 0
    for f in T: f.shake = 0
    def row(side):
        R = sorted([f for f in T if (f.x - me.x) * side > 0], key=lambda f: -abs(f.x - me.x))
        for n, f in enumerate(R):
            to = next((g for g in R[n + 1:] if abs(g.x - f.x) < (36 if f.big else 29)), None); yield from f.topple(-side, to, 11 if f.big else 6)
    me.arm = 0; c.go(row(1)); c.go(row(-1)); yield from me.play(Key(P(sink=2.4, lean=.3, tilt=18, head=(0, 2), near=(4, -4), far=(6, -6), feet=((-3, 0), (4, 0))), 9, how='into', ang=70, ang2=50))
def march(me, beats, every=8, stages=0, far=130, step=5):      # the stick points, the other hand beats: the column goes where it points and over what is there
    c = me.c; T = [f for f in live_foes(c) if f.tuned and f.ears]; me.leading = True; f0 = me.f
    for f in T: f.goal = lambda f=f: (me.x + f0 * far, me.y + (f.y - me.y) * .4); f.stride = 10; f.gap = 15
    lead = lambda k: P(sink=1 + 1.4 * k, lean=.16 + .12 * k, tilt=4 + 8 * k, near=(10, -15), far=(contact(me.level)[0] + 1, contact(me.level)[1] - 5 * (1 - k)) if me.level > 1 else (7, -12 + 3 * k), feet=((-4 + 4 * k, 0), (5 - 3 * k, 0)))
    yield from me.play(Key(lead(0), 6, ang=-20, ang2=0))
    for b in range(beats):
        n = every - 2
        for i in range(n): me.arm = EASE['both']((i + 1) / n); me.calm = False; me.p = lead(1).mix(lead(0), min(1, (i + 1) / n * 1.3)); me.ang2 = lerp(38, -40, (i + 1) / n); yield
        me.p = lead(1); me.ang2 = 38; me.beat(.8); me.x += f0 * step * .5; keys.stage(min(stages, b * stages // max(1, beats - 1) + 0)) if stages else None
        for f in T:
            if f.hidden: continue
            for g in live_foes(c):
                if g not in T and abs(g.x - f.x - f0 * 5) < 15 + 5 * f.big and abs(g.y - f.y) < 12: g.hit(2 * f0); g.wreck(1.6, 8, f0); break
        yield; me.x += f0 * step * .5; yield
    me.leading = False
def tuned_rank(me, times, **k):
    for _ in range(times): yield from me.stroke(**k)
def a(level):
    c = Stage(seed=4); me = Him(c, {1: 36, 2: 34, 3: 84}[level], 62, level)
    def one():
        F = [crab(c, 98, 62), crab(c, 124, 58), crab(c, 150, 66)]; keys.say('light: one stroke, one step. no more'); yield from me.stand(8); yield from tuned_rank(me, 3); yield from me.settle(3); yield from me.stand(4)
        keys.say('light held: a roll. they close up'); keys.press('light'); yield from me.roll(20); keys.let('light'); yield from me.settle(4); yield from me.stand(2)
        keys.say('heavy: the stroke is missing. they tip over'); yield from missing(me, 13); G = [crab(c, 176, 58), crab(c, 200, 65), crab(c, 252, 60), crab(c, 272, 66)]; [setattr(g, 'speed', 3.2) for g in G]; yield from me.play(Key(me.p, 7)); yield from me.settle(6); yield from me.stand(5); [setattr(g, 'speed', .5) for g in G]
        yield from me.stroke(5); keys.say('heavy held: the stick leads them, over others'); keys.press('heavy', 3); yield from march(me, 7, 7, 3); keys.let('heavy'); yield from me.settle(6); yield from me.go(36 - me.x, speed=2.4); me.dir = 'right'; yield from me.stand(8)
    def two():
        F = [crab(c, 82, 60), crab(c, 106, 65), crab(c, 136, 61, True)]; keys.say('the big one hears it too'); yield from me.stand(6); yield from tuned_rank(me, 3); yield from me.settle(3)
        keys.say('light held: it closes up behind them'); keys.press('light'); yield from me.roll(20); keys.let('light'); yield from me.settle(4)
        keys.say('heavy: it goes over, and they are under it'); yield from missing(me, 15); B = crab(c, 200, 60, True); B.speed = 3.2; yield from me.play(Key(me.p, 9)); yield from me.settle(5); yield from me.stand(2); B.speed = .5; H = [crab(c, 206, 58), crab(c, 226, 67)]; yield from me.stroke(5); yield from me.stroke(5, back=3)
        keys.say('heavy held: it goes first. no one stops it'); keys.press('heavy', 3); yield from march(me, 7, 7, 3); keys.let('heavy'); yield from me.settle(5); yield from me.go(34 - me.x, speed=2.4); me.dir = 'right'; yield from me.stand(6)
    def three():
        F = [crab(c, 132, 66), crab(c, 40, 64), crab(c, 150, 60, True), crab(c, 14, 60)]; keys.say('both sides come. one stroke stops them all'); yield from me.stand(6); yield from me.stroke(6, back=3); N = crab(c, 178, 62); N.ears = False; N.speed = 0; yield from me.stroke(5, back=3)
        keys.say('blows land. he does not lose the time'); c.go(bite(F[1], me, 6)); yield from me.stroke(5, back=3); N.ears = True; keys.press('light'); yield from me.roll(24, lambda i: me.struck(1) if i == 12 else None); keys.let('light'); yield from me.settle(4)
        keys.say('heavy: both rows go over toward him'); yield from missing(me, 16); G = [crab(c, 190, 58, True), crab(c, 212, 67), crab(c, 262, 60), crab(c, 282, 66)]; [setattr(g, 'speed', 2) for g in G]; yield from me.play(Key(me.p, 12)); yield from me.settle(5); keys.stick(-1); yield from me.go(-34, run=True); keys.stick(); me.dir = 'right'; [setattr(g, 'speed', .5) for g in G]
        keys.say('light: they are his again'); yield from me.stroke(5, back=3); yield from me.stroke(5, back=3)
        keys.say('heavy held: the march, over all that comes'); keys.press('heavy', 4); yield from march(me, 7, 7, 4, step=6); keys.let('heavy'); yield from me.settle(5); yield from me.go(84 - me.x, speed=2.2); me.dir = 'right'; yield from me.stand(6)
    def all_(): yield from {1: one, 2: two, 3: three}[level](); print('drum', level, 'over at', c.t, len(c.sc.frames), round(me.x))
    return c.film(all_(), n=240)
# b: called up
TINT = {1: dict(r='w', o='u', s='o', W='y', y='b'), 2: dict(o='r', u='w', b='w', n='k', W='s', y='u', s='o'), 3: dict(o='b', u='n', w='k', b='n', W='W', s='W', r='n', y='y')}
class Raised(Ear):
    """a broken one that hears: heard strokes bring its pieces together: lies, twitches, kneels, stands; then it keeps step on his side and strikes when he strikes"""
    def __init__(s, c, x, y, big=False, need=3, heard=0, dir='right'):
        super().__init__(c, x, y, big, dir); c.foes.remove(s); c.rank = getattr(c, 'rank', []) + [s]; s.need = need; s.n = heard; s.k = heard / need; s.to = s.k; s.slot = None; s.blow = 0; s.dx = s.dy = 0; s.order = 'stay'; s.at = None; s.P = parts(BANG('walk')[0] if big else CRAB('walk')[0], 9 if big else 7, 4); s.lvl = c.me.level; s.tint = TINT[s.lvl]; s.jump = 0; s.fell = 0
    @property
    def up(s): return s.n >= s.need
    def hear(s, me, power):
        if abs(s.x - me.x) > me.L['r'] + 60: return
        if not s.up:
            if power < .6: s.jump = 1.5; return
            s.n += 1; s.jump = 4 + s.n; s.to = (0, .3, .68, 1)[round(3 * s.n / s.need)] if s.n < s.need else 1; stamp(s.c, s, s.lvl, .8); s.c.burst({1: 'uoww', 2: 'srrw', 3: 'WWyb'}[s.lvl], s.x, s.y + 1, 3, 7, 1.6, 270, 200, lift=1.8, shape='flake', life=16, rest=4)
            if s.up: s.tuned = True; s.dir = me.dir
            return
        s.sq = .86; s.steady = 3; stamp(s.c, s, s.lvl, power)
        if s.order == 'walk': s.moves = [(3.2 * me.f, 0), (2.2 * me.f, 0)]; s.steps += 4; s.dir = me.dir
        elif s.at: d = s.at; k = math.hypot(d[0] - s.x, d[1] - s.y) or 1; n = min(12, k); s.moves = [((d[0] - s.x) / k * n * .5, (d[1] - s.y) / k * n * .5)] * 2; s.steps += 4
        if s.order != 'walk' or power > .6: s.strike_(me, power)
    def strike_(s, me, power):
        T = sorted([f for f in s.c.foes if not f.hidden and abs(f.y - s.y) < 16 and abs(f.x - s.x) < 27 + 6 * f.big + 8 * s.big], key=lambda f: abs(f.x - s.x))
        s.blow = 5
        if T: s.dir = 'right' if T[0].x > s.x else 'left'; hurt(T[0], s.f, s.x, 2 if s.big else 1)
    def tick(s):
        if s.fell: return
        s.k += (s.to - s.k) * .5; s.jump *= .7; s.blow -= 1; s.dx = s.f * (0, 2, 4, 9, 10, 0)[max(0, s.blow)] if s.blow > 0 else 0; super().tick()
    def cell(s):
        if s.up and s.k > .97: q = super().cell(); px = dict(q.px); lean_ = .22 * s.f if s.blow > 2 else 0; return bend(Cell(gaps(px, s.lvl), True), lean_)
        out, under = {}, {}
        for i, (px, mx, my) in enumerate(s.P):
            a = i * 2.4; X = lerp(mx * 1.35 + 3 * math.cos(a), mx, s.k); low = max(y for _, y in px); Y = lerp(-low, my, s.k) - (s.jump * (.5 + .5 * abs(math.sin(a))) if s.jump > .4 else 0); q = round((1 - s.k) * (1 if i % 2 else -1) * 1.4) % 4
            for (x, y), v in px.items(): x, y = ((x, y), (-y, x), (-x, -y), (y, -x))[q]; out[round(X) + x * s.f, min(0, round(Y) + y)] = v
        return Cell(out, True)
    def draw(s, sc):
        dx = s.x; s.x += s.dx; super().draw(sc); s.x = dx
    def down(s): s.n = 0; s.to = 0; s.k = .8; s.tuned = False; s.at = None; s.order = 'stay'; s.jump = 3; s.rear = 0; s.tip_ = 0; s.fell = 0; s.lift = 0; s.dx = 0
def gaps(px, level):                                   # what holds the pieces: rust, sand twine, cold light
    for (x, y), v in list(px.items()):
        if v != 'k' and noise2(math.floor((x + y * .6) / 5), math.floor((y - x * .3) / 6), 5) > .2 and (round(x + y * .6) % 5 == 0 or round(y - x * .3) % 6 == 0): px[x, y] = {1: 'k', 2: 's', 3: 'W'}[level]
    return px
def hurt(f, way, x, n=1):
    f.hp = getattr(f, 'hp', 9) - n; f.hit(1.3 * way, up=.8, stun=9, cut=20 * way)
    if f.hp <= 0: after_ = f.c.go(_break(f, way))
def _break(f, way): yield; yield; f.wreck(1.5, 8, way * .6)
def scrap(c, x, y, need=3, big=False, heard=0): return Raised(c, x, y, big, need, heard)
def felled(c, R, way):                                 # all of them forward at once, on who is there
    x = [r.x for r in R]
    for i in range(7):
        k = heavy((i + 1) / 7)
        for r, x0 in zip(R, x): r.fell = 1; r.dx = 0; r.tip_ = way * (80 if r.big else 60) * k; r.lift = 13 * math.sin(math.pi * k * .9) * (0 if r.big else 1); r.x = x0 + way * 17 * k
        yield
    for r in R:
        c.thud(r.x + 6 * way, r.y, .9 if not r.big else 1.5)
        for f in live_foes(c):
            if -8 < (f.x - r.x) * way < 24 + 14 * r.big and abs(f.y - r.y) < 15: hurt(f, way, r.x, 3)
    yield; yield
    for r in R: r.down()
def b(level):
    c = Stage(seed=6); x0 = {1: 30, 2: 34, 3: 62}[level]; me = Him(c, x0, 62, level); up = lambda: [r for r in c.rank if r.up]
    def foes(*T): out = [crab(c, x, y, len(q) and q[0], lambda x=x, y=y: None, dir='left' if x > me.x else 'right') for x, y, *q in T]; return out
    def deaf(F, hp=2, speed=.6, stop=22):
        for f in F:
            f.ears = False; f.hp = 6 if f.big else hp; f.speed = speed
            f.way = lambda f=f: (lambda T: (T.x + (stop if f.x > T.x else -stop), T.y + (f.y - T.y) * .7) if T else None)(min([r for r in c.rank if r.up] or [me], key=lambda r: abs(r.x - f.x)))
        return F
    def ring(F, n, every=6):                           # the rank closes round one and beats it in turn
        R = up(); keys.press('heavy', 3)
        for i, r in enumerate(R): a = math.tau * i / len(R) + .5; r.at = (F.x + math.cos(a) * (19 + 5 * F.big), F.y + math.sin(a) * 11); r.order = 'ring'
        def turn(i):
            if i % every == 0 and i:
                r = R[(i // every) % len(R)] if R else F; r.blow = 5; r.dir = 'right' if F.x > r.x else 'left'; keys.stage(min(3, i * 3 // n + 1)); (hurt(F, r.f, r.x, 1), setattr(F, 'vx', 0), setattr(F, 'vy', 0)) if not F.hidden and abs(r.x - F.x) < 34 else None
        for i in range(4): F.held_ = True
        for r in R: k = (r.at[0] - r.x, r.at[1] - r.y); r.moves = [(k[0] / 6, k[1] / 6)] * 6; r.steps += 4
        yield from me.roll(n, turn, 3, .4); keys.let('heavy')
        for r in R: r.order = 'stay'; r.at = None
    def slots(xy):
        for r, q in zip(up(), xy): r.at = q
    def one():
        W = [scrap(c, 62, 53), scrap(c, 66, 72)]; keys.say('two broken ones lie here. they hear him'); yield from me.stand(14); keys.say('light: they twitch, they kneel, they stand')
        for _ in range(3): yield from me.stroke(6)
        F = deaf(foes((160, 56), (172, 70)), 2, .8); yield from me.settle(3); yield from me.stand(6); keys.say('light held: they walk ahead, in step'); keys.press('light')
        for r in up(): r.order = 'walk'
        yield from me.roll(20); keys.let('light'); [setattr(r, 'order', 'stay') for r in up()]; yield from me.settle(3); keys.say('light: they strike when he strikes')
        yield from me.stroke(5); yield from me.stroke(5); keys.say('heavy: they all fall forward at once'); keys.tap('heavy'); G = deaf(foes((136, 55), (142, 70)), 3, .9) if not live_foes(c) else live_foes(c); yield from me.raise_(8, 1, 'out'); c.go(felled(c, up(), 1)); yield from me.fall_(1, True, 5); yield from me.settle(5); yield from me.stand(4)
        keys.say('they lie there, and can be called again')
        yield from me.stroke(4, back=2); yield from me.stroke(4, back=2); H = deaf(foes((176, 62)), 4, 1.7); yield from me.stroke(4, back=2); yield from me.stand(4); keys.say('heavy held: round one, and by turns'); yield from ring(H[0], 30, 6); yield from me.settle(5); yield from me.stand(12)
    def two():
        W = [scrap(c, 76, 53), scrap(c, 82, 72), scrap(c, 62, 80)]; keys.say('three broken ones, and a big one comes'); B, S = deaf(foes((168, 60, True), (150, 72)), 2, .45, 26); yield from me.stand(6)
        for _ in range(3): yield from me.stroke(5, back=3)
        yield from me.stroke(5, back=3); keys.say('it breaks one. he only has to beat on')
        R = up(); v = min(R, key=lambda r: abs(r.x - B.x) + abs(r.y - B.y)) 
        B.way = lambda: (v.x + 24, v.y); 
        for _ in range(16): yield
        for i in range(5): B.lean = .1 * i / 4; yield
        B.lean = -.3; B.vx = -1; v.down(); c.thud(v.x, v.y, 1.2); yield from wait(3); B.lean = 0; B.way = None; yield from me.stand(4)
        for _ in range(3): yield from me.stroke(4, back=2)
        keys.say('heavy held: round the big one, by turns'); B.hp = 5; yield from ring(B, 34, 5); yield from me.settle(4); yield from me.stand(5)
        keys.say('now it lies there. it takes four strokes'); D = scrap(c, B.x, B.y, 4, True); D.dir = 'right'
        for _ in range(4): yield from me.stroke(4, back=2)
        yield from me.settle(5); yield from me.stand(14)
    def three():
        W = [scrap(c, 92, 48), scrap(c, 96, 78), scrap(c, 26, 52), scrap(c, 116, 62, 3, True)]; W[2].dir = 'left'; keys.say('a field of broken ones'); F = deaf(foes((166, 52), (178, 74), (-24, 54)), 2, .7); yield from me.stand(6)
        for _ in range(3): yield from me.stroke(5, back=3)
        W[2].dir = 'left'; keys.say('they stand, and strike as he strikes')
        for _ in range(2): yield from me.stroke(5, back=3)
        me.struck(1); keys.say('light held: ahead, in step. a miss'); keys.press('light')
        for r in up(): r.order = 'walk' if r is not W[2] else 'stay'
        yield from me.roll(16); keys.let('light'); [setattr(r, 'order', 'stay') for r in up()]; G = deaf(foes((206, 60, True), (188, 78), (198, 48)), 2, 1.5); yield from me.stroke(4, back=2)
        yield from me.settle(3); yield from me.stand(4); me.struck(-1); keys.say('heavy: the whole rank falls on them'); keys.tap('heavy'); yield from me.raise_(9, 1, 'out'); c.go(felled(c, [r for r in up() if r is not W[2]], 1)); yield from me.fall_(1, True, 6); yield from me.settle(4)
        for _ in range(3): yield from me.stroke(4, back=2)
        slots(((110, 48), (112, 78), (34, 52), (120, 62))); keys.say('heavy held: round the big one, by turns'); B = next((f for f in c.foes if f.big and not f.hidden), None) or deaf(foes((160, 62, True)))[0]; B.hp = 6; yield from ring(B, 36, 5); yield from me.settle(5); yield from me.stand(12)
    def all_(): yield from {1: one, 2: two, 3: three}[level](); print('drum', level, 'over at', c.t, len(c.sc.frames), round(me.x))
    return c.film(all_(), n=240)
# c: a pulse
def heave(c, x, y, way, R, level, size, wide=.5, speed=7, on=None):      # the ground goes up in a wall and runs out from the drum: turf on top, earth under it, at 3 light in the cracks
    t0 = c.t; done = set(); n = max(7, round(R / 7 * wide / .34))
    def d(sc, t):
        k = t - t0; r = 16 + k * speed
        if r > R + 21: return
        for back in (0, 1, 2):
            q = r - back * 7; fade = (1, .62, .3)[back] * min(1, max(0, (R + 21 - r) / 21)) * min(1, (k + 1) / 2)
            if q > R or q < 12 or fade <= .05: continue
            for i in range(n):
                a = ((i + .5) / n - .5) * math.tau * wide + (0 if way > 0 else math.pi); X, Y = x + math.cos(a) * q, y + math.sin(a) * q * .55; m = noise2(i, 3, level + round(t0)); h = round((5 + 8 * size) * fade * (.6 + .7 * m)); w = 3 + round(1.5 * size)
                if h < 2: continue
                px = {}
                for u in range(-w, w + 1):
                    H = h * (1 - (abs(u) / (w + .6)) ** 1.8) + (noise2(u + i * 9, 1, 4) - .5) * 2
                    for z in range(max(0, round(H))): f = z / max(1, H); px[u + round(math.cos(a) * z * .35), -z] = ('l' if u < 1 else 'g') if f > .74 else ('W' if u % 3 == 0 and back < 2 else 'n' if u > 0 else 'b') if level == 3 else ('u' if u < 0 else 'w')
                sc.put(Cell(ink(px), level == 3), X, Y, shadow=False)
                if back == 0 and k % 2 == 0 and m > .5: c.bit(X, Y, h, math.cos(a) * 1.4, math.sin(a), 1.8, .25, 18, {1: 'uuww', 2: 'ouww', 3: 'Wybb'}[level], shape='chip', rest=8, bounce=0, glow=False)
        for f in [*c.foes]:
            if f.hidden or id(f) in done: continue
            dx, dy = f.x - x, (f.y - y) / .55
            if math.hypot(dx, dy) < min(R, r) + 5 and (wide > .8 or dx * way > -4) and abs(math.degrees(math.atan2(dy, abs(dx)))) < 180 * max(wide, .5): done.add(id(f)); on and on(f, 1 if dx > 0 else -1)
    c.each.append(d)
def c_(level):
    c = Stage(seed=8); x0 = {1: 40, 2: 40, 3: 80}[level]; me = Him(c, x0, 62, level); TOP = 4
    def pulse(n): me.warm = max(0, min(TOP, n)); n and me.f and c.puff(me.x + 5 * me.f, me.y + 1, 14, 1.6 + .5 * n, 'Wye', 9 + n, vx=.5 * me.f, vu=.15, z=4)
    def come(x, y, big=False, hp=3, speed=.6): f = crab(c, x, y, big, lambda: (me.x + {1: 30, 2: 33, 3: 42}[level] * (1 if x > me.x else -1) * (1 if x > me.x else .75), me.y + (y - me.y) * .4)); f.ears = False; f.hp = hp; f.speed = speed; return f
    def light(miss=False):                             # one swing: on the skin, and off it on into who stands there. The pulse makes it shorter and wider
        k = me.warm; keys.tap('light'); yield from me.raise_(max(3, 7 - k), .7); yield from me.fall_(.6 + .12 * k, hold=1); pulse(k + 1); L = LOOK[level]; go = 2 + 1.5 * k
        out_ = P(sink=1, lean=.42, tilt=8, near=(10, -13), far={1: (4, -7), 2: (3, -9), 3: (8, -12)}[level], feet=((-6, 0), (6, 0))); yield from me.play(Key(P(sink=0, lean=.1, near=(5, -18), far=out_.far, feet=((-3, 0), (4, 0))), 2, go * .4, 'line', ang=-70, smear=True), Key(out_, 2, go * .6, 'line', ang=22, smear=True))
        for f in ahead(c, 18 + L['at'][0] + L['rx'] * .4, 14): hurt(f, me.f, me.x, 1 + (k >= 3)); f.vx *= 1 + .25 * k
        yield from me.play(Key(out_, 3)); yield from me.play(Key(me.rest, max(4, 7 - k), -go * .3, how='both', ang=24))
    def walk(steps, hit=2):                              # a stroke, a step; the drum goes first
        for i in range(steps):
            h = contact(level); p = P(sink=2, lean=.24, tilt=10, near=(h[0], h[1] + 1), far=(h[0] + 2, h[1]) if level == 3 else ready(level).far, feet=((-7, 0), (6, 0))); q = lifted(level, .6); q.feet = ((3, 0), (-2, 0)); yield from me.play(Key(q, 5, 5, 'both', ang=-70, ang2=-40)); yield from me.play(Key(p, 2, 6, 'line', ang=38, ang2=20, smear=True)); me.beat(.7); pulse(max(me.warm, min(TOP, me.warm + (i % 2)))); yield
            for f in ahead(c, L_ := LOOK[level]['at'][0] + LOOK[level]['rx'] + 9, 12): hurt(f, me.f, me.x, hit); f.vx *= 1.6
    def heavy_():                                       # it skips one: nothing moves. then the big one
        k = me.warm; keys.tap('heavy'); keys.stick(); yield from me.raise_(8, 1, 'out'); top = lifted(level, 1.15); top.far = (6, -17); yield from me.play(Key(top, 4, ang=-130, ang2=-110))
        for f in live_foes(c): f.held_ = True
        for i in range(10): me.tremble = i > 5; yield
        me.tremble = 0; yield from me.play(Key(struck_(level, 1.3, True), 2, 3, 'line', ang=42, ang2=42, smear=True)); me.beat(1.25); c.jolt = 4 + k; R = (34, 44, 56, 70, 84)[k] + 8 * level
        heave(c, me.x + me.f * LOOK[level]['at'][0], me.y + 1, me.f, R, level, .45 + .28 * k, .34, 7, lambda f, w: (hurt(f, w, me.x, 1 + k), setattr(f, 'vu', 0 if f.big else 2.2 + .5 * k)))
        for f in live_foes(c): f.held_ = False
        yield from me.play(Key(struck_(level, 1.3, True), 6)); yield from me.play(Key(P(sink=3, lean=.3, tilt=20, head=(0, 2), near=(5, -4), far=(7, -5), feet=((-3, 0), (4, 0))), 8, how='both', ang=70, ang2=60)); pulse(0); yield from me.settle(8)
    def hammer(n):                                      # both fists till the skin tears
        keys.press('heavy', 3); T = 0; i = 0; h = contact(level); fist = lambda a: P(sink=1 + a, lean=.2 + .08 * a, tilt=8 + 8 * a, near=(h[0] + 2, h[1] + 3 if a > 0 else -18), far=(h[0] + 4, h[1] + 2 if a <= 0 else -16), feet=((-4, 0), (5, 0))); me.bare = True
        while T < n:
            w = max(2, 5 - T * 4 // n); yield from me.play(Key(fist(1 if i % 2 else 0), w, how='into', ang=60 if i % 2 else -80, ang2=-80 if i % 2 else 60, smear=True)); T += w + 1; i += 1; me.beat(.55 + .5 * T / n, r=30 + 40 * T / n); pulse(min(TOP, me.warm + (i % 2))); keys.stage(min(3, 1 + T * 3 // n)); yield
            for f in near(c, me.x, me.y, 26 + 26 * T / n, 20): f.vx += .5 * (1 if f.x > me.x else -1); f.stunned = 6; f.flash = 1; f.lift = max(f.lift, .1); f.vu = 0 if f.big else 1.2
        up = lifted(level, 1.2); up.far = (6, -17); yield from me.play(Key(up, 5, ang=-120, ang2=-100)); yield from me.play(Key(struck_(level, 1.5, True), 2, 2, 'line', ang=48, ang2=48, smear=True)); keys.let('heavy'); me.beat(1.4); me.torn = 1; c.jolt = 8; X = me.x + me.f * LOOK[level]['at'][0]; Y = -LOOK[level]['at'][1]
        if level == 3: c.flash = 1
        heave(c, X, me.y + 1, me.f, 40 + 14 * level, level, .8 + .15 * level, .96, 6, lambda f, w: (hurt(f, w, me.x, 9 if not f.big else 6), setattr(f, 'vu', 0 if f.big else 3.4)))
        for i in range(7): a = i / 7 * math.pi; c.pieces.append(Piece(ink({(0, 0): 'W', (1, 0): 'W', (2, 0): 'e', (0, 1): 'e', (1, 1): 'y'} if i % 2 else {(0, 0): 'W', (1, 0): 'e', (1, 1): 'W', (2, 1): 'y'}), X, me.y + 1, Y, math.cos(a) * 1.8, .1, 0, 2.2 + math.sin(a) * 1.6, spin=.2, rest=12, z=3))
        for j in range(4): c.puff(X + (j - 1.5) * 5, me.y + 1, Y + 5 + 5 * (j % 3), 2.5 + level * .8 + j % 2 * 1.5, 'WWyb' if level == 3 else 'Wyyb', 13 + 2 * j, vu=1.3 + .4 * (j % 2), vx=(j - 1.5) * .6, z=4)
        yield from me.play(Key(struck_(level, 1.5, True), 8)); pulse(0); yield from me.play(Key(P(sink=3.4, lean=.32, tilt=24, head=(0, 2), near=(5, -3), far=(7, -4), feet=((-3, 0), (4, 0))), 10, how='both', ang=80, ang2=70)); yield from me.play(Key(me.p, 6)); yield from me.settle(9); me.torn = 0; me.since = 4
    def one():
        A, B = come(104, 62, hp=5, speed=1), come(150, 58, hp=4); keys.say('light: on the skin, and on into him'); yield from me.stand(6); yield from light(); keys.say('in time he gets warm, quicker, upright'); yield from light(); yield from light(); yield from light()
        yield from me.settle(2); keys.say('light held: a stroke, a step. drum first'); keys.stick(1); keys.press('light'); B.hp = 3; yield from walk(2, 1); keys.let('light'); keys.stick(); yield from me.settle(3); D, E = come(178, 54, hp=3, speed=2.6), come(184, 70, hp=3, speed=2.2)
        keys.say('heavy: skips one. silence. then all of it'); yield from heavy_(); G = [come(184, 58, speed=2.4), come(-20, 62, speed=2.4)]; yield from me.stand(2); keys.say('heavy held: both fists, till the skin tears'); yield from hammer(18); yield from me.go(x0 - me.x, speed=2.6); me.dir = 'right'; yield from me.stand(5)
    def two():
        A, B = come(96, 60, hp=3, speed=1), come(140, 62, True, 9, .5); keys.say('strokes in time: quicker every time'); yield from me.stand(5); yield from light(); yield from light()
        keys.say('it is too thick for the stick'); B.speed = 1.2; yield from light(); me.struck(-1); yield from light(); keys.say('heavy: only the one he skips throws it back'); yield from heavy_(); G = come(184, 70, speed=2.4)
        keys.say('light held: a stroke, a step'); keys.stick(1); keys.press('light'); yield from walk(2, 1); keys.let('light'); keys.stick(); yield from me.settle(3); keys.say('heavy held: till the skin tears'); B.way = lambda: (me.x + 40, me.y); B.speed = 1.6; yield from hammer(22); yield from me.go(x0 - me.x, speed=2.6); me.dir = 'right'; yield from me.stand(5)
    def three():
        A, B, D = come(134, 60, hp=3, speed=1), come(34, 64, hp=4, speed=.7), come(176, 66, hp=3, speed=.8); keys.say('a miss, but a stroke is a stroke'); yield from me.stand(5); yield from light(); c.go(bite(B, me, 8)); yield from light(); keys.say('a blow does not break the time'); yield from light(); me.struck(-1); yield from light()
        me.dir = 'left'; keys.stick(-1); keys.say('light held: the drum goes first'); keys.press('light'); yield from walk(2, 2); keys.let('light'); G = [come(182, 60, True, 5, 2), come(196, 74, hp=3, speed=2.2), come(200, 48, hp=3, speed=2.2)]; me.dir = 'right'; keys.stick(); yield from me.settle(4); yield from light()
        keys.say('heavy: silence. then all of it'); yield from heavy_(); H = [come(-16, 58, speed=2.4), come(190, 72, speed=2.4)]; keys.say('heavy held: both fists, till the skin tears'); yield from hammer(20); yield from me.go(x0 - me.x, speed=2.6) if abs(x0 - me.x) > 2 else iter(()); me.dir = 'right'; yield from me.stand(5)
    def all_(): yield from {1: one, 2: two, 3: three}[level](); print('drum', level, 'over at', c.t, len(c.sc.frames), round(me.x))
    return c.film(all_(), n=240)
SCENES = dict(arms=arms, a=a, b=b, c=c_); LEVELS = {}
