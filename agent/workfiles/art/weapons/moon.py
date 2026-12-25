# moon.py: the Moon Sword, three sets: a The Moon in the Pond, b Waxing, c Ebb and Flood. first the stone and its stuff, then the
# moves of each set, then the clips. scene names a_ b_ c_; a level opens a deed (tables indexed level - 1)
from arms import *
import keys
rnd = random.Random(7)
def pick(l, *v): return v[l - 1]
# ---- the stone: 1 a broken column of basalt that sheds dust, 2 the loved leaf polished and frosted, 3 a black night with a bite, its moon hangs in it
class Moon:
    reaches = (16, 24, 28)
    def __init__(s, l): s.l, s.reach, s.t, s.side, s.full, s.tickle = l, s.reaches[l - 1], 0, 1, 0, True
    def live(s, h):                                 # it lives: dust falls off the broken end, cold runs off the edge, stars and a moon that turns
        s.t += 1
        if not (h.held and s.tickle): return
        c = h.c; q = rnd.uniform(.45, 1); x, y, up = h.tip(s.reach * q)
        if s.l == 1 and s.t % 4 == 0: c.grit(x, y, up, rnd.uniform(-.15, .15), 0, 'Wesu', n=22)
        if s.l == 2 and s.t % 5 == 0: c.wisp(x, y + 1, up - 2, rnd.uniform(3, 4), 16, vu=-.35, vx=-.1)
        if s.l == 3 and s.t % 5 == 0: c.star(x + rnd.uniform(-3, 3), y, up + rnd.uniform(-2, 3), 12)
        if s.l == 3 and s.t % 9 == 0: c.wisp(x, y + 1, up - 2, 4, 18, vu=-.3, vx=-.15, ramp='ybn')
    def body(s, u, v):
        l, R, v = s.l, s.reach, v * s.side; t = s.t
        if -5 <= u < 0: return ('u' if int(u) % 2 else 'w') if abs(v) < 1.1 else None
        if 0 <= u < 1.6: return 'y' if abs(v) < pick(l, 2.2, 2.6, 3.2) else None
        if not 1.6 <= u <= R: return
        k = u / R
        if l == 1:
            w = 3.7; end = R if v > .8 else R - 2.5 if v > -1.6 else R - 6      # snapped off in steps, as basalt breaks
            if abs(v) > w or u > end or 6 < u < 7.6 and v < -2.2: return
            run = (t * .45) % 26
            if v > w - 1.3: return 'W' if abs(u - run) < 4 else 'y'
            if v < -1.4: return 'u' if noise2(int(u), int(v), 4) > .3 else 'w'
            if int(u) % 5 == 4: return 'k'
            return 'b' if int(u) % 5 < 2 else 'n'
        if l == 2:
            w = 3.9 * math.sin(min(1, k * 1.7 + .2) * math.pi * .5) if k < .45 else 3.9 * (1 - ((k - .45) / .55) ** 1.5)
            if abs(v) > w: return
            thick = 1.3 + .9 * (math.sin(t * .13 - u * .22) > .2) + s.full
            if v > w - thick: return 'W'
            return 'y' if v < -w + 1.1 or abs(v + .4) < .5 and int(u + t * .1) % 7 < 3 else 'b' if v > -1 else 'n'
        w = 6.6 * math.sin(min(1, k * 1.3 + .2) * math.pi * .5) if k < .6 else 6.6 * (1 - ((k - .6) / .4) ** 1.9)
        bu, bv = 13.5, -6.2; d = math.hypot(u - bu, v - bv)
        if abs(v) > w or d < 5.2: return
        if v > w - 1.9 - s.full: return 'W'
        if v > w - 3: return 'y'
        if d < 6.3: return 'p'
        if v < -w + 1: return 'b'
        return 'W' if (int(u) * 7 + int(v) * 13) % 31 == 0 and (t // 8 + int(u)) % 5 else 'n' if (int(u) + int(v) * 2) % 9 else 'k'
    def draw(s, h, at, ang):
        q = blob(s.body, ang, (s.reach + 1, 8), at)
        if s.l == 3:                                # its own small moon, turning, hung in the bite
            a = math.radians(ang); bob = math.sin(s.t * .16) * .8; bu, bv = 13.5, (-6.4 - bob) * s.side; cx, cy = at[0] + bu * math.cos(a) - bv * math.sin(a), at[1] + bu * math.sin(a) + bv * math.cos(a); q.update(ink({**{p: 'b' for p in disc(3, 1, cx, cy)}, **disc(3, .3 + .7 * abs(math.sin(s.t * .05)), cx, cy)}))
        return q
SEAS = ((-.35, -.3, .34), (.25, -.42, .2), (.3, .22, .3), (-.2, .38, .22), (-.62, .12, .16), (.02, -.02, .14)); CRATERS = ((.55, -.12, .1), (-.08, .68, .1), (-.5, -.62, .08))
def disc(r, phase=1, cx=0, cy=0, tones='WybnpK', cut=None):      # a moon: phase 0 new, .25 sickle, .5 half, 1 full, wanes to 2; lit from the right; seas with dark shores
    W, y_, b, n, p, _ = tones; px = {}
    for x in range(math.floor(cx - r), math.ceil(cx + r) + 1):
        for y in range(math.floor(cy - r), math.ceil(cy + r) + 1):
            a, o = (x - cx) / r, (y - cy) / r; d = math.hypot(a, o)
            if d > 1 or cut and not cut(x, y): continue
            half = math.sqrt(max(0, 1 - o * o)); lit = a >= half * (1 - 2 * phase) if phase <= 1 else a <= half * (3 - 2 * phase)
            if phase != 1 and not lit: continue
            c = y_ if r > 4 else W
            if r > 4:
                e = (soft(x + 50, y + 50, 3) - .5) * .16
                for i, (u, v, q) in enumerate(SEAS):
                    m = math.hypot(a - u, (o - v) * 1.15) + e
                    if m < q: c = n if m < q * .5 and r > 14 else b
                    elif m < q + 1.2 / r and a > u: c = W
                for u, v, q in CRATERS:
                    m = math.hypot(a - u, o - v)
                    if r > 11 and m < q: c = b if a < u + q * .3 else W
                if d > 1 - 2.2 / r: c = W if a - o * .4 > -.35 else b
                elif a < -.45 and d > .78: c = b if c != n else n
                if a - half * (1 - 2 * phase) < 1.4 / r and phase < 1 and r > 9: c = p if soft(x, y, 9) > .55 else b
            px[x, y] = c
    return px
# ---- its stuff: grit, wisps of cold mist, stars, marks that close again
class Wisp:                                         # a lobe of mist with a flat foot, torn from behind; W top, sky, a blue foot
    def __init__(s, x, y, up, r, life, vx=0, vy=0, vu=0, ramp='Wyb', flat=.75, drag=.93, wait=0, z=1): s.__dict__.update(x=x, y=y, up=up, r=r, life=life, vx=vx, vy=vy, vu=vu, ramp=ramp, flat=flat, drag=drag, wait=wait, z=z, t=0, seed=rnd.randrange(999))
    def draw(s, sc):
        if s.wait > 0: s.wait -= 1; return True
        s.t += 1; s.x += s.vx; s.y += s.vy; s.up = max(0, s.up + s.vu); s.vx *= s.drag; s.vy *= s.drag; s.vu *= s.drag; k = s.t / s.life
        if k >= 1: return False
        r = s.r * min(1, .5 + s.t * .2) * (1 + k * .35); px = {}; R = math.ceil(r * 1.5); sd = s.seed; tear = max(0, k - .4) * 1.5
        for x in range(-R, R + 1):
            for y in range(-math.ceil(r), math.ceil(r * .4)):
                lobe = min(math.hypot(x / (r * 1.25), y / (r * (s.flat if y < 0 else .42))), math.hypot((x - r * .5) / (r * .7), (y + r * .22) / (r * .75)), math.hypot((x + r * .45) / (r * .6), (y + r * .1) / (r * .55)))
                m = lobe + (soft(x + sd, y + sd, sd) - .5) * .45
                if m > 1 or soft(x + sd + s.t // 4, y * 2, 7) < tear: continue
                q = -y / r + (soft(x + sd, y, 5) - .5) * .7; px[x, y] = s.ramp[0] if q > .45 - k * .1 + k * .5 else s.ramp[1] if q > .05 + k * .2 else s.ramp[2]
        sc.put(Cell(px, True), s.x, s.y, lift=s.up, shadow=False, z=s.z); return True
class Sky(Field2):                                  # the stage with the moon's own particles; blows live in fx (fn(sc) -> False when over)
    def __init__(s, *a, **k):
        super().__init__(*a, **k); s.fx, s.low = [], []; s.sc.sky = 0; s.each.insert(0, s._low); s.each.append(s._fx); rnd.seed(11)
    def _low(s, sc, t): s.low = [q for q in s.low if q(sc) is not False]
    def _fx(s, sc, t): s.fx = [q for q in s.fx if q(sc) is not False]
    def wisp(s, *a, **k): s.fx.append(Wisp(*a, **k).draw)
    def bank(s, x, y, w, n, r=6, life=40, up=0, vx=0, spread=4, **k):    # mist that lies: lobes side by side, the big ones in the middle
        for i in range(n): q = (i + .5) / n - .5; s.wisp(x + q * w + rnd.uniform(-2, 2), y + rnd.uniform(-spread, spread), up, r * (1.15 - abs(q)) * rnd.uniform(.75, 1.1), round(life * rnd.uniform(.75, 1.2)), vx=vx + q * .5, **k)
    def grit(s, x, y, up, vx, vu, ramp='esu', n=24, vy=0, g=.12, shape='flake', rest=18, streak=0): s.bit(x, y, max(0, up), vx, vy, vu, g, n, ramp, shape=shape, rest=rest, streak=streak, bounce=0)
    def spray(s, x, y, up, n, power, way, wide, ramp, g=.16, life=24, shape='flake', lift=1, streak=0):
        for i in range(n): a = math.radians(way + rnd.uniform(-.5, .5) * wide); p = power * rnd.uniform(.35, 1.1); s.grit(x, y + rnd.uniform(-1, 1), up, math.cos(a) * p, math.sin(-a) * p * lift, ramp, life, vy=rnd.uniform(-.3, .3), g=g, shape=shape, streak=streak)
    def star(s, x, y, up, life):
        st = [0]
        def d(sc):
            st[0] += 1; k = st[0] / life
            if k >= 1: return False
            r = 2 if .25 < k < .6 else 1; px = {(0, 0): 'W'}; [px.update({(a, 0): 'y', (0, a): 'y'}) for q in range(1, r + 1) for a in (q, -q)]; sc.put(Cell(px, True), x, y, lift=up, shadow=False, z=3)
        s.fx.append(d)
    def mark(s, x, y, px, life=42):                 # a mark in the ground that closes from its rim
        far = max([math.hypot(a, b * 2) for a, b in px] or [1]); st = [0]; sd = rnd.randrange(99)
        def d(sc):
            st[0] += 1; k = st[0] / life
            if k >= 1: return False
            e = 1.25 - max(0, k - .45) / .55 * 1.4; sc.flat(Cell({q: v for q, v in px.items() if math.hypot(q[0], q[1] * 2) / far + (soft(q[0], q[1], sd) - .5) * .5 < e}), x, y)
        s.low.append(d)
    def crack(s, x, y, w, l, life=42):              # torn turf: 1 a scrape of dust, 2 a frosted split, 3 a black split with a snow lip
        px = {}; sd = rnd.randrange(99)
        for i in range(-w // 2, w // 2 + 1):
            q = 1 - abs(i) / (w / 2 + 1); j = round((soft(i * 1.3, 4, sd) - .5) * pick(l, 3, 5, 7)); h = round(q * pick(l, 1.4, 2.2, 3.2) + soft(i * 2, 9, sd) * .8)
            for b in range(-h, h + 1):
                if soft(i * 2, b * 3, sd) > .2: px[i, j + b] = pick(l, 'u' if b > 0 else 'g', 'b' if b < 0 else 'n', 'k' if abs(b) < h else 'n')
            if l > 1 and i % 7 < 4: px[i, j - h - 1] = 'y' if l == 2 else 'W'
        s.mark(x, y, px, life)
class Arc:
    """the smear: a band of night with a snow limb on the blade's way round his hand. a0 to a1 degrees, R its rim, wide its belly,
    ry how flat it lies; it grows as the blade goes, holds, then is eaten from its old end and breaks into the level's stuff"""
    def __init__(s, h, a0, a1, R, wide, ry=1, grow=2, hold=3, end=4, l=None, stuff=True, z=.45, base=None, phase=None, squint=0):
        x, y = h.hand(); s.x, s.y, s.up, s.f = h.x + x, h.y, h.lift - y, h.f; s.l = l or h.blade; s.a0, s.a1, s.R, s.w, s.ry, s.g, s.h, s.e, s.z, s.k = a0, a1, R, wide, ry, grow, hold, end, z, 0; s.h_, s.c, s.stuff = h, h.c, stuff; s.sd = rnd.randrange(99); s.lift0 = h.lift; h.c.fx.append(s.draw)
    def px(s, k=None):
        k = s.k if k is None else k; go = min(1, (k + 1) / s.g); die = max(0, k - s.g - s.h + 1) / (s.e + 1); a0, a1, R, l, sd = s.a0, s.a1, s.R, s.l, s.sd; way = 1 if a1 > a0 else -1; span = abs(a1 - a0); out = {}; Q = math.ceil(R) + 1
        for x in range(-Q, Q + 1):
            for y in range(-math.ceil(R * s.ry) - 1, math.ceil(R * s.ry) + 2):
                X, Y = x, y / s.ry; r = math.hypot(X, Y)
                if r > R or r < R - s.w - 1: continue
                a = math.degrees(math.atan2(Y, X)); u = ((a - a0) * way) % 360
                if u > span * go: continue
                q = u / span; head = q / go                                 # 0 the old end, 1 where the blade is
                if q < die * 1.15 + (soft(x, y, sd) - .5) * .5 * (die > 0): continue
                belly = s.w * min(1, (head * 1.35) ** .8) * (1 if head < .93 else .85); e = R - r
                if e > belly: continue
                m = e / max(1, belly); grain = soft(x + sd, y, sd)
                if l == 1: c = 'W' if e < 1.6 else 'e' if m < .3 else ('n' if grain > .35 else 'b') if m < .72 else ('u' if grain > .45 else None)
                elif l == 2: c = 'W' if e < 2.4 else 'y' if m < .38 + grain * .15 else 'b' if m < .8 else ('p' if grain > .6 else 'y' if grain < .3 else 'b')
                else:
                    c = 'W' if e < 3 else 'y' if m < .3 + grain * .1 else 'b' if m < .45 + grain * .1 else 'n' if m < .86 else 'p'
                    if .45 < m < .86 and noise2(x, y, sd) > .955: c = 'W'
                if c: out[x, y] = c
        return out
    def draw(s, sc):
        k = s.k
        if k >= s.g + s.h + s.e: return False
        if k < s.g and s.h_ : x, y = s.h_.hand(); s.x, s.y, s.up = s.h_.x + x, s.h_.y, s.h_.lift - y
        q = {p: v for p, v in s.px().items() if p[1] - s.up <= 3 or s.ry < .7}; q = ink(q) if k < s.g + s.h + 1 else q; sc.put(Cell({(a * s.f, b): v for (a, b), v in q.items()}, True), s.x, s.y, lift=s.up, shadow=False, z=s.z)
        if s.stuff and s.g <= k < s.g + s.h + s.e:   # the old end goes to dust, to mist, to stars and mist
            die = max(0, k - s.g - s.h + 1) / (s.e + 1)
            for _ in range(pick(s.l, 2, 1, 2)):
                q = rnd.uniform(die, min(1, die + .5)); a = math.radians(s.a0 + (s.a1 - s.a0) * q); r = s.R - rnd.uniform(0, s.w * .6); X, Y = s.x + math.cos(a) * r * s.f, -(math.sin(a) * r * s.ry); X, U = X, Y + s.up
                if U < 0 and s.ry > .7: continue
                if s.l == 1: s.c.grit(X, s.y + 1, U, math.cos(a) * .5 * s.f, .3, 'Wesu', 26)
                else: s.c.wisp(X, s.y + 2, max(0, U), rnd.uniform(3, 4.5), 26, vx=math.cos(a) * .4 * s.f, vu=-.25)
                if s.l == 3: s.c.star(X, s.y, U + 2, 14)
        s.k += 1
# ---- the arms: carried on the shoulder, taken down, looked at
def arms(level):
    c = Sky(); h = Hero(c, 34, 62, level); h.weapon = Moon(level); on = [True]
    def carry():
        while on[0] is not None:
            if not on[0]: yield; continue
            h.held = True; h.own = (-1, -11); h.reel = True; h.ang = -128 + (3 if h.act in ('walk', 'run') and h.i % 3 == 0 else 0); yield
    def go():
        keys.say(pick(level, 'A STUMP OF BASALT, IT SHEDS PALE DUST', 'POLISHED, THE COLD RUNS DOWN ITS EDGE', 'A NIGHT WITH A BITE, ITS MOON HANGS IN IT')); yield from h.stand(16); keys.stick(1, 0); yield from h.go(44); yield from h.go(36, run=True); keys.stick(); on[0] = False
        h.reel = None; h.held = True; h.act, h.i = 'swing', 3
        yield from h.play(Beat('chop', 0, 5, ang=-100, how='both', at=(2, -9)), Beat('swing', 3, 6, ang=-28, how='both'), Beat('swing', 3, 8, ang=-34, how='both'), Beat('chop', 0, 6, ang=-128, how='both', at=(-1, -11))); on[0] = True; yield from h.stand(16); on[0] = None
    return reel(c, go(), 100, carry())
# ---- how he strikes, and what a blow does
def seek(h, *foes, gap=17, speed=.5):               # they walk at him and stop a blow's length away
    for f in foes: f.speed = speed; f.way = lambda f=f: (h.x + (gap if f.x > h.x else -gap), h.y)
COLD = {'o': 'y', 'u': 'b', 'e': 'W', 'i': 'y', 's': 'W', 'r': 'b', 'w': 'n'}
def chill(f, n=46, slow=.35):                       # moonlit and slowed: the cold lies on it, mist hangs at its feet, then it thaws
    c = f.c; f.cold = c.t + n; f.speed0 = getattr(f, 'speed0', f.speed); f.speed = f.speed0 * slow
    if getattr(f, 'cold_', False): return
    f.cold_ = True
    def d(sc):
        k = f.cold - c.t
        if k <= 0 or f.hidden: f.tint = None; f.speed = f.speed0; f.cold_ = False; return False
        f.tint = COLD if k > 12 or k % 4 < 2 else None
        if k % 8 == 0: c.wisp(f.x + rnd.uniform(-7, 7), f.y + 2, f.lift, rnd.uniform(3, 4), 22, vu=.05)
    c.low.append(d)
def slit(c, f, ang, L, l, n=5):                     # the cut on the body: a bowed sliver of snow that cools
    st = [0]; a = math.radians(ang)
    def d(sc):
        k = st[0]; st[0] += 1
        if k >= n: return False
        w = (2.6, 3.2, 2.2, 1.2, .7)[k] * pick(l, .8, 1, 1.3); px = {}
        for i in range(-round(L * 2), round(L * 2) + 1):
            t = i / 2 / L; h = w * (1 - t * t); o = -3 * (1 - t * t)
            for j in range(-3, 4):
                if abs(j) <= h / 2 + .2: px[round(math.cos(a) * i / 2 - math.sin(a) * (j + o)), round(math.sin(a) * i / 2 + math.cos(a) * (j + o))] = 'W' if k < 3 else 'y' if k == 3 else 'b'
        sc.put(Cell(ink(px) if k < 3 else px, True), f.x, f.y + 2, lift=f.high + f.lift + 2, shadow=False, z=6)
    c.fx.append(d)
CUES = []                                           # what is heard, for the sound maker: (frame, word)
def cue(c, word): CUES.append((len(c.sc.frames), word))
def reel(c, g, most=210, *more):                           # films till the script is through
    end = [most]
    def w(): yield from g; end[0] = len(c.sc.frames)
    fr = c.film(w(), *more, n=most); end[0] == most and print('CUT OFF', c.place); return fr[:end[0]]
def hangs(h, n, ang, fn=None, sway=2):              # the stone held up: it creeps and shivers, never still
    a = h.ang
    for i in range(n): h.ang = lerp(a, ang, min(1, (i + 1) / n)) + math.sin(i * .9) * sway * .5; h.tremble = i > n * .55; fn(i) if fn else None; yield
    h.tremble = 0
def cleave(h, l, R, w, hit, up=11, hang=4, rest=10, wind=7, base=0, go=8, a1=62, behind=None):     # he rises with it, it hangs, it falls: slow to fast
    h.weapon.side = 1; yield from h.play(Beat('cleave', 0, wind, ang=base - 132, how='both', go=-2), Beat('cleave', 0, 4, ang=base - 158, how='out', lift=up, go=2)); behind and behind()
    yield from hangs(h, hang, base - 170); g = h.play(Beat('cleave', 1, 2, ang=base + a1, how='line', go=go, smear=True, lift=0))
    next(g); cue(h.c, 'heavy-swing'); Arc(h, base - 170, base + a1, R, w, 1, 2, 3, 5); h.c.dust(h.x, h.y, 6, h.f); yield
    next(g); cue(h.c, 'slam'); hit(); yield
    next(g, None); yield from h.play(Beat('cleave', 1, 5, ang=base + a1 + 4), Beat('cleave', 2, max(2, rest - 6), ang=base + a1 + 2), Beat('cleave', 3, 5, ang=base + 74, how='both', go=1))
def reachable(h, r, back=0, dy=11): return [f for f in h.c.foes if not f.hidden and -back <= (f.x - h.x) * h.f <= r + f.w * .6 and abs(f.y - h.y) <= dy]
def lands(c, f, l, ang=40, vx=1.4, up=0, stun=16, size=1, cold=False, spin=0):       # the stone meets a body: a snow cut, chips of the level's stuff
    f.hit(vx, 0, up, stun, spin=spin, size=size, scrap=False); slit(c, f, ang, (7 + 3 * size) * pick(l, .8, 1, 1.25), l); way = 0 if vx > 0 else 180
    c.spray(f.x, f.y + 1, f.high + f.lift, round(pick(l, 6, 7, 9) * size), 2.6, way, 110, pick(l, 'Wesu', 'WWyb', 'WWyb'), shape=pick(l, 'chip', 'shard', 'shard'), streak=pick(l, 0, 4, 5), life=20)
    if cold: chill(f)
def blow(h, clip, wind, a0, a1, R, wide, ry=1, strike=2, hold=3, rec=4, go=6, side=1, hit=None, base=0, l=None, creep=-3, rest=None, arc=True, lift=None, still=0, end=4, stuff=True, z=.45, hand=(0, 0)):
    """creep back alive, strike on one arc, stand on it, ease out. hit(): on the last frame of the strike, the blade is there then"""
    w = 1 if a1 > a0 else -1; h.weapon.side = side; h.tremble = 0
    yield from h.play(Beat(clip, 0, max(1, wind - 2), ang=base + a0 + 14 * w, how='both', go=creep * .6), Beat(clip, 0, 2, ang=base + a0, how='out', go=creep * .4))
    if still:
        for i in range(still): h.tremble = 1; h.ang = base + a0 - 2 * w * (i % 2); yield
    h.tremble = 0; g = h.play(Beat(clip, 1, strike, ang=base + a1, how='line', go=go, smear=True, lift=lift, hand=hand)); A = None
    for i in range(strike):
        next(g)
        if i == 0: cue(h.c, 'swing')
        if i == 0 and arc: A = Arc(h, base + a0, base + a1, R, wide, ry, strike, hold, end, stuff=stuff, z=z)
        if i == strike - 1 and hit: cue(h.c, 'contact'); hit()
        yield
    next(g, None); yield from h.play(Beat(clip, 2, hold, ang=base + a1 + 6 * w, how='out', go=1, hand=hand))
    yield from h.play(Beat(clip, 3, rec, ang=base + (a1 - 22 * w if rest is None else rest), how='both', go=-creep * .5))
# ---- a: the moon in the pond
DEEP = {'W': 'y', 'y': 'b', 'b': 'b', 'n': 'n', 'k': 'k', 'r': 'p', 'w': 'n', 'u': 'p', 'o': 'b', 's': 'y', 'e': 'y', 'i': 'p', 'p': 'p', 'l': 'b', 'g': 'n'}
class Pond:
    """a pool of night on the grass: a bank on its far side, a snow line on the near one, stars, a moon, and all who stand there upside down"""
    def __init__(s, c, x, y, w, l, life=150):
        s.c, s.x, s.y, s.l, s.w, s.to, s.life, s.t, s.moon, s.rings, s.hurt = c, x, y, l, 6, w, life, 0, 1, [], 0; s.sd = 21; s.swings = []; s.mr = pick(l, 4, 7, 10); s.k0 = 0; c.low.append(s.draw)
    def flood(s, w, life=150): s.to = max(s.to, w); s.life = s.t + life
    def tall(s): return max(4, min(23, s.w * .27))
    def inside(s, x, y, m=1): return math.hypot(x / (s.w / 2), y / s.tall()) + math.sin(math.atan2(y * 2, x) * 3 + 1) * .05 + math.sin(math.atan2(y * 2, x) * 7 + s.sd) * .035 < m
    def ring(s, x): s.rings.append([x - s.x, 0])
    def draw(s, sc):
        s.t += 1; c = s.c; s.w += (s.to - s.w) * .22
        if s.t > s.life: s.to = 0; s.w *= .94
        if s.w < 7 and s.t > 20: s.to = -1; return False
        t = s.t; px = {}; X = math.ceil(s.w / 2) + 6; Y = math.ceil(s.tall()) + 4; mx, my = s.w * .12 * s.c.me.f, 2; inn = set()
        for x in range(-X, X + 1):
            for y in range(-Y, Y + 1):
                if not s.inside(x, y): 
                    if s.inside(x, y - 1) and y < 0: px[x, y] = 'g'
                    continue
                inn.add((x, y)); near_ = not s.inside(x, y + 1) ; far = not s.inside(x, y - 1) or not s.inside(x, y - 2)
                px[x, y] = ('W' if soft(x, 3, 8) > .42 else 'y') if near_ else 'k' if far else 'k' if s.inside(x, y, .55) else 'n'
                if not near_ and not far and noise2(x, y, 77) > .982: px[x, y] = 'W' if (t // 9 + x) % 4 else 'y'
        r = s.mr * min(1, s.w / max(1, s.to if s.to > 0 else 40)); wob = lambda y: round(math.sin(y * .9 + t * .25) * (.7 + s.hurt * .5)); s.hurt = max(0, s.hurt - .4)
        if s.moon > 0:
            for (x, y), v in disc(r, 1).items():
                q = round(mx + x + wob(y) + (0 if s.hurt < 1 else round((noise2(0, y, 3) - .5) * s.hurt * 6))), round(my + y * .8)
                if q in inn and px[q] in 'nk': px[q] = v
        for a in c.acts:                            # all who stand in it, head down, their rows pulled by the water
            if a.hidden: continue
            body = dict(a.px()) if a is c.me else dict(a.cell().px); dx, dy = round(a.x - s.x), round(a.y - s.y)
            if a is c.me and a.held and a.weapon: body.update(a.weapon.draw(a, a.hand(), a.turned(a.ang)))
            for (x, y), v in body.items():
                q = x + dx + wob(y + dy), dy + 1 - round(y * .72) + round(a.lift * .72)
                if q in inn and px[q] not in 'Wy' or q in inn and v == 'k' and px[q] != 'W': px[q] = DEEP[v]
        live = []                                   # the blow mirrored: it goes the other way under their feet, cut by water lines
        for A, st in s.swings:
            st[0] += 1; k = st[0]
            if k < 0: live.append((A, st)); continue
            if k < A.g + A.h + A.e:
                live.append((A, st))
                for (x, y), v in A.px(k).items():
                    if s.l == 1 and v != 'W': continue
                    q = round(A.x - s.x) + x * A.f + (wob(y) if k > 1 else 0), math.floor(A.y - s.y - 2 + (A.up - y) * A.sink + .5)
                    if (q in inn or A.out) and q[1] > -4 and ((q[1] + t // 3) % 6 or v == 'W' and A.out): px[q] = v
        s.swings = live
        for o in s.rings:
            o[1] += 1
            for i in range(160):
                a = i / 160 * math.tau; q = round(o[0] + math.cos(a) * o[1] * 2.2), round(2 + math.sin(a) * o[1] * .8)
                if q in inn and soft(i / 3, o[1] // 3, 5) > .42: px[q] = 'y' if o[1] < 8 else 'b'
        s.rings = [o for o in s.rings if o[1] < 18]; sc.flat(Cell(px, True), s.x, s.y)
    def mirror(s, h, a0, a1, R, wide, ry=1, wait=0, hold=4, grow=3, out=False, sink=.72):
        A = Arc(h, a1, a0, R, wide, ry, grow, hold, 4); h.c.fx.pop(); A.out, A.sink = out, sink; s.swings.append((A, [-wait])); return A
def tongue(H, w, lean, ice, l):                     # one spike of thrown water, or a shard of it stood still
    px = {}
    for y in range(0, round(H) + 1):
        k = min(1, y / max(1, H)); b = w * (1 - k) ** (.8 if ice else .6) * (1 if ice else .8 + .3 * math.sin(k * 5)); m = lean * k ** (1 if ice else 1.8) * H
        for x in range(math.floor(m - b), math.ceil(m + b) + 1):
            if abs(x - m) > b: continue
            q = (x - m) / max(.6, b); px[x, -y] = ('W' if q < -.25 else 'y' if q < .3 else 'b' if k < .8 else 'y') if ice else ('W' if k > .72 or q < -.5 else 'y' if q < .35 else 'b')
    return px
def crown(c, x, y, w, H, n, l, ice=0, up=3, stand=4, z=0):          # water stands up out of the pond in a crown; ice: it stands there frozen, then breaks
    r = random.Random(n + w); T = []; st = [0]
    for i in range(n):
        a = i / n * math.tau + r.uniform(-.2, .2); T.append((math.cos(a) * w / 2, math.sin(a) * w * .13, r.uniform(.55, 1.05) * (1.1 if math.sin(a) < 0 else .8), math.cos(a) * r.uniform(.25, .5), r.uniform(1.8, 3.2) * pick(l, .8, 1, 1.25), i))
    def d(sc):
        k = st[0]; st[0] += 1; end = up + (ice or stand)
        if k >= end + 7: return False
        if k == end and ice:
            for X, Y, h_, le, b, i in T: c.spray(x + X, y + Y, H * h_ * .5, 4, 2, 90, 200, 'WWyyb', life=26, shape='shard'); c.wisp(x + X, y + Y + 1, 2, 4.5, 30, vx=le)
        for X, Y, h_, le, b, i in T:
            if c.me and Y > -2 and abs(x + X - c.me.x) < 12: continue
            g = min(1, (k + 1) / up) if k < end else 1 - (k - end + 1) / 7
            if ice and k >= end: g = max(0, .55 - (k - end) * .13)
            hh = H * h_ * (1 - (1 - g) ** 2)
            if hh < 2: continue
            q = tongue(hh, b * (1.3 if ice else 1), le * (1 if ice else 1.2), ice and k > up, l); sc.put(Cell(ink(q), True), x + X * (.75 + .25 * g), y + Y, shadow=False, z=z + (.3 if Y > 0 else -.6))
        if k == up: c.spray(x, y, H * .7, 3 * n, 2.6, 90, 150, 'WWyb', life=24, shape='flake')
    cue(c, 'water-stands-up'); ice and c.me and CUES.append((len(c.sc.frames) + up + ice, 'ice-breaks')); c.fx.append(d)
class Crescent:                                     # the loved one: out of the swing's middle, a trail of mist; under it, in a pond, its twin
    def __init__(s, h, r=17, speed=5, n=20, l=3, low=False, full=False, hit=None, up=None): s.h, s.c, s.f, s.x, s.y, s.r, s.v, s.n, s.k, s.l, s.done, s.low, s.full, s.hit = h, h.c, h.f, h.x + 16 * h.f, h.y, r, speed, n, 0, l, set(), low, full, hit; s.up = r - 3 if up is None else up; cue(s.c, 'moon-drives-on' if full else 'crescent-flies'); s.c.fx.append(s.draw)
    def draw(s, sc):
        s.k += 1; s.x += s.v * s.f; die = max(0, s.k - s.n) / 6
        if die >= 1: return False
        px = {}; r = s.r
        if s.full: px = disc(r, 1)
        else:
            for x in range(-r, r + 1):
                for y in range(-r, r + 1):
                    d = math.hypot(x, y); e = math.hypot(x + r * .52, y) - r * .92
                    if d <= r and e > 0: px[x, y] = 'W' if d > r - 2.4 else 'y' if d > r - 4.5 else 'b' if e > 2.5 else 'p' if e > 1 else 'n'
        px = {(x * s.f, y): v for (x, y), v in px.items() if soft(x + s.k, y, 3) >= die * .9}; sc.put(Cell(ink(px) if die < .3 else px, True), s.x, s.y, lift=s.up, shadow=False, z=1.5)
        sc.flat(Cell({(x, y): 'g' for x in range(-r // 2, r // 2 + 1) for y in range(-1, 2)}), s.x, s.y + 1) if not s.low else None
        if s.low: sc.flat(Cell({(x, 3 - round(y * .6) + round(s.up * .6)): 'y' if v == 'W' else 'b' if v == 'y' else 'n' for (x, y), v in px.items() if (y + s.k) % 4}, True), s.x, s.y)
        if s.k % 2: s.c.wisp(s.x - 10 * s.f, s.y + 2, rnd.uniform(0, r), rnd.uniform(3.5, 5.5), 34, vx=s.f * .6, vu=-.12)
        for f in s.c.foes:
            if f not in s.done and not f.hidden and abs(f.x - s.x) < 9 and abs(f.y - s.y) < 14: s.done.add(f); (s.hit or (lambda f: lands(s.c, f, s.l, 80, vx=2 * s.f, stun=20, cold=True)))(f)
def pond_at(h, l, w): x = h.x + 14 * h.f; c = h.c; p = getattr(c, 'pond', None); p = p if p and p.to >= 0 and abs(p.x - x) < 26 else None; q = p or Pond(c, x, h.y + 5, w, l); q.flood(w); c.pond = q; return q
def below(c, p, f, l, up=2.6, n=1, crownw=0):       # the mirrored blow: water stands up under it, it goes up
    if f.hidden: return
    p.ring(f.x); p.hurt = max(p.hurt, 1.5); crown(c, f.x, f.y + 3, crownw or pick(l, 9, 13, 18), pick(l, 9, 15, 23), pick(l, 3, 4, 6), l)
    if l > 1 or n > 1: lands(c, f, l, -70, vx=.8 * (1 if f.x > c.me.x else -1), up=up, stun=22, size=.8, cold=True)
    else: f.hit(.5, 0, up * .7, 16, scrap=False); chill(f, 34)
def later(c, n, fn):
    def g():
        for _ in range(n): yield
        fn()
    c.go(g())
def a1(h, l):
    c = h.c; b = getattr(h, 'base', 0); R, w = pick(l, 19, 27, 36), pick(l, 5, 9, 13)
    def hit():
        p = pond_at(h, l, pick(l, 30, 46, 72)); [lands(c, f, l, -20, vx=1.1 * h.f, cold=l > 1) for f in reachable(h, R)]; p.ring(h.x + 20 * h.f); c.bank(h.x + 20 * h.f, h.y + 6, R, pick(l, 2, 3, 4), 4, 30)
    yield from blow(h, 'swing', 6, -188, 34, R, w, .62, strike=2, hold=3, rec=3, go=6, hit=hit, base=b)
def a2(h, l):
    c = h.c; b = getattr(h, 'base', 0); R, w = pick(l, 19, 27, 36), pick(l, 5, 9, 13)
    def hit():
        F = reachable(h, R); [lands(c, f, l, 30, vx=.7 * h.f) for f in F]; p = pond_at(h, l, pick(l, 34, 52, 80)); p.mirror(h, b + 62, b - 168, R + 2, w + 2, .8, wait=2); later(c, 4, lambda: [below(c, p, f, l, 2.2) for f in F])
    yield from blow(h, 'back', 6, 62, -168, R, w, .7, strike=2, hold=3, rec=6, go=3, side=-1, hit=hit, base=b)
def a3(h, l, held=0):
    c = h.c; b = getattr(h, 'base', 0); R, w = pick(l, 22, 30, 38) + (4 if held else 0), pick(l, 7, 11, 16) + (2 if held else 0); p = pond_at(h, l, pick(l, 38, 58, 88))
    if held:
        yield from h.play(Beat('chop', 0, 6, ang=b - 128, how='both', go=-2)); keys.stage(1); mr = p.mr
        for i in range(held): h.tremble = i > held - 8; h.ang = b - 128 - 14 * i / held + math.sin(i * .7) * 2; p.flood(p.to); p.mr = mr * (1 + .7 * i / held); i % 5 == 0 and c.wisp(h.x + rnd.uniform(-8, 26) * h.f, h.y + 5, 0, 4, 30, vu=.3); yield
        keys.let('light'); p.mr = mr
    def hit():
        F = reachable(h, R, back=4); p.mirror(h, b - 208, b + 32, R, w, 1, hold=5, grow=2, wait=0, out=True, sink=.8); p.hurt = 3; p.ring(h.x + 22 * h.f); [lands(c, f, l, 70, vx=1.2 * h.f, size=1.3, cold=True) for f in F]; c.jolt = pick(l, 2, 3, 4); c.stop = pick(l, 0, 2, 2)
        later(c, 3, lambda: [below(c, p, f, l, pick(l, 3, 3.8, 4.6) + (.8 if held else 0), 2, pick(l, 12, 17, 24)) for f in F] or crown(c, h.x + 22 * h.f, h.y + 4, 14, 12, 4, l))
    yield from blow(h, 'chop', 3 if held else 8, -215, 58, R, w, 1, strike=3, hold=5, rec=8, go=5, hit=hit, base=b, end=5)
def in_pond(c, p, m=1.25): return [f for f in c.foes if not f.hidden and p.inside(f.x - p.x, f.y - p.y, m)]
def wades(f):                                       # a big one stands to the knee in the pond
    real = f.cell
    def cell():
        q = real(); p = getattr(f.c, 'pond', None); f.deep_ = getattr(f, 'deep_', 0) + ((5 if p and p.to > 0 and p.inside(f.x - p.x, f.y - p.y, .95) else 0) - getattr(f, 'deep_', 0)) * .3; k = round(f.deep_)
        if k < 1: return q
        px = {(x, y + k): v for (x, y), v in q.px.items() if y + k <= 0}; lo = [x for (x, y) in px if y > -3] or [0]; px.update({(x, 0): 'W' if (x + f.c.t // 4) % 5 < 3 else 'y' for x in range(min(lo) - 2, max(lo) + 3)}); return Cell(px, q.glow)
    f.cell = cell; return f
def a_down(h, l, charged=0):                        # what the cleave does to a pond: its moon breaks and stands up out of it
    def hit():
        c = h.c; p = getattr(c, 'pond', None); wet = p and p.to > 0 and p.inside(h.x + 14 * h.f - p.x, h.y - p.y, 1.1); x = h.x + 26 * h.f; c.jolt = pick(l, 3, 5, 6); c.stop = pick(l, 2, 3, 3)
        if not wet: [lands(c, f, l, 70, vx=1.6 * h.f, size=1.2) for f in reachable(h, pick(l, 24, 32, 40))]; c.crack(x - 4 * h.f, h.y + 3, pick(l, 20, 30, 44), l); c.spray(x, h.y, 2, pick(l, 8, 12, 16), 2.2, 90, 150, 'lggg', life=22, shape='leaf'); c.bank(x, h.y + 3, 30, 3, 5, 30); return
        F = in_pond(c, p) + [f for f in reachable(h, 40) if f not in in_pond(c, p)]; p.hurt = 14; p.ring(x); p.ring(h.x); W = min(p.w * .8, pick(l, 24, 48, 92)) if not charged else p.w * .86; H = pick(l, 15, 26, 36) + (pick(l, 5, 9, 7) if charged else 0)
        crown(c, p.x + (6 if l > 1 else 10) * h.f, h.y + 6, round(W), H, pick(l, 7, 11, 15) + (3 if charged else 0), l, ice=24 if l == 3 else 0, stand=pick(l, 3, 6, 6)); crown(c, x, h.y + 5, round(W * .4), H * 1.12, pick(l, 3, 5, 7), l, ice=22 if l == 3 else 0, stand=pick(l, 3, 7, 6))
        [lands(c, f, l, 70, vx=1.2 * h.f, size=1.4) for f in reachable(h, 40)]; later(c, 2, lambda: [(p.ring(f.x), lands(c, f, l, -80, vx=(.9 if f.x > h.x else -.9), up=pick(l, 3.4, 4.4, 5) + (.9 if charged else 0), stun=34, size=1.2, cold=True)) for f in F])
        for i in range(pick(l, 3, 6, 10)): c.wisp(p.x + rnd.uniform(-.5, .5) * W, h.y + rnd.uniform(2, 12), 0, rnd.uniform(4, 7), 50, wait=8 + i, vu=.12)
        if l == 3: Crescent(h, 18, 5, 26, 3, low=True)
    return hit
def a_heavy_(h, l, charge=0):
    p = getattr(h.c, 'pond', None); R, w = pick(l, 24, 33, 42), pick(l, 8, 13, 19)
    if charge:
        yield from h.play(Beat('cleave', 0, 7, ang=-120, how='both')); w0 = p.to; w1 = pick(l, 60, 88, 122)
        def grow(i):
            if i == charge // 2: keys.stage(1)
            if i == charge - 9: keys.stage(2); h.c.star(*h.tip()[:2], h.tip()[2], 9)
            p.flood(w0 + (w1 - w0) * min(1, i / (charge - 9)), 100); p.mr += .16 * l / 3; i % 9 == 0 and p.ring(h.x)
        yield from hangs(h, charge, -140, grow); keys.let('heavy')
    yield from cleave(h, l, R + (4 if charge else 0), w + (3 if charge else 0), a_down(h, l, charge), wind=2 if charge else 7, hang=5 if charge else 3, rest=pick(l, 10, 12, 18), up=14 if charge else 11)
def a_light(level):
    l = level; c = Sky(); h = Hero(c, 52, 56, l); h.weapon = Moon(l); a = Mob(c, 112, 56, 'crab'); d = Mob(c, -14, 56, 'crab', dir='right'); seek(h, a, speed=.6); d.way = None
    def go():
        keys.say('THE FIRST BLOW LAYS A POND'); yield from h.stand(26); keys.tap('light'); yield from a1(h, l); keys.say('OVER IT A BLOW LANDS TWICE'); keys.tap('light'); yield from a2(h, l); keys.tap('light'); yield from a3(h, l); a.wreck(1.4, 10, 1); yield from h.away()
        seek(h, d, speed=1.3); yield from h.stand(20); h.dir = 'left'; keys.say('ONE FROM BEHIND'); yield from h.stand(6); keys.tap('light'); yield from a1(h, l); keys.say('HELD, THE FULL MOON WAITS'); keys.press('light', 1); yield from a3(h, l, 22); d.wreck(1.4, 10, -1); yield from h.away(); keys.say(); yield from h.stand(26)
    return reel(c, go())
def a_heavy(level):
    l = level; c = Sky(); h = Hero(c, 40, 56, l); h.weapon = Moon(l); a = Mob(c, 84, 56, 'crab'); b = Mob(c, 150, 50, 'imp'); e = Mob(c, 170, 62, 'crab'); seek(h, a, gap=20)
    def go():
        keys.say('THE HEAVY ON DRY GRASS'); yield from h.stand(8); keys.tap('heavy'); yield from a_heavy_(h, l); yield from h.away(); seek(h, b, e, gap=20, speed=1.1)
        keys.say('A LIGHT LAYS THE POND'); keys.tap('light'); yield from a1(h, l); keys.say('INTO THE POND, ITS MOON BREAKS'); keys.tap('heavy'); yield from a_heavy_(h, l); yield from h.away()
        keys.say('HELD, THE POND SPREADS FIRST'); keys.press('heavy', 2); yield from a_heavy_(h, l, 26); [f.wreck(1.4, 10, 1) for f in (a, b, e)]; yield from h.away(); keys.say(); yield from h.stand(20)
    return reel(c, go())
def swings(f, h, wait=0, slow=1, hit=False):        # a big one's blow: it leans back, shakes, comes down
    def g():
        for _ in range(wait): yield
        f.held_ = True; n = round(16 * slow)
        for i in range(n): f.lean = -.22 * (i + 1) / n * f.f * (-1 if f.f > 0 else -1) * -1; f.shake = i > n - 7; yield
        f.shake = 0
        for i in range(3): f.lean = .5 * f.f * (i + 1) / 3; f.x += 4 * f.f; yield
        f.c.thud(f.x + 14 * f.f, f.y, 1); hit and h_hurt(h, f)
        for i in range(12): f.lean = .5 * f.f * (1 - (i + 1) / 12); yield
        f.lean = 0; f.held_ = False
    f.c.go(g())
def h_hurt(h, f): h.flash = 2; h.c.burst('blood', h.x, h.y, 9, 8, 2, 0 if h.x > f.x else 180, 90); h.c.jolt = 3
def a_big(level):
    l = level; c = Sky(ground='lawn'); h = Hero(c, 46, 56, l); h.weapon = Moon(l); a = wades(Mob(c, 124, 56, 'banger')); seek(h, a, gap=24, speed=.8)
    def go():
        keys.say('A BIG ONE WADES IN IT TO THE KNEE'); yield from h.stand(20); keys.stick(1); yield from h.go(8); keys.stick(); keys.tap('light'); yield from a1(h, l); keys.tap('light'); yield from a2(h, l); keys.say('ITS OWN BLOW COMES LATE'); swings(a, h, 0, 1.7); yield from h.away(); yield from h.stand(8); keys.stick(-1); yield from h.roll(-30, 12); keys.stick(); h.dir = 'right'; yield from h.stand(12)
        keys.stick(1); yield from h.go(24); keys.stick(); keys.say('BOTH BLOWS COUNT, IT NEVER FLIES'); keys.tap('light'); yield from a3(h, l); keys.tap('heavy'); yield from a_heavy_(h, l); a.wreck(1.6, 14, .6); yield from h.away(); keys.say(); yield from h.stand(34)
    return reel(c, go())
def a_fight(level):
    l = level; c = Sky(ground='beach'); h = Hero(c, 24, 58, l); h.weapon = Moon(l); a = Mob(c, 104, 56, 'crab'); b = Mob(c, 128, 62, 'imp'); g_ = wades(Mob(c, 206, 58, 'banger')); d = Mob(c, -20, 60, 'crab', dir='right'); seek(h, a, b, speed=.5)
    def go():
        yield from h.stand(6); keys.stick(1); yield from h.go(38, run=True); keys.stick(); keys.say('HE LAYS IT WHERE THEY COME'); keys.tap('light'); yield from a1(h, l); keys.tap('light'); yield from a2(h, l); keys.tap('light'); yield from a3(h, l); yield from h.away(); seek(h, g_, gap=30, speed=2); seek(h, d, speed=1.2)
        keys.say('HE ROLLS BACK, THEY WADE AFTER HIM'); swings(g_, h, 0, 1); keys.stick(-1); yield from h.roll(-26, 12); keys.stick(); h.dir = 'right'; seek(h, a, b, d, g_, gap=22, speed=1.3); yield from h.stand(5)
        keys.say('HELD, THE MOON WAITS FOR THEM'); keys.press('light', 1); yield from a3(h, l, 10); keys.say('THE HEAVY HELD TO THE FULL'); keys.press('heavy', 2); yield from a_heavy_(h, l, 18); [f.wreck(1.5, 10) for f in (a, b, d) if not f.hidden]; yield from h.away(); g_.wreck(1.6, 14, .6); keys.say(); yield from h.stand(20)
    return reel(c, go(), 232)
# ---- b: waxing. h.wax: the phase he has struck, 0 to 3; a step and it is new moon again
class Full:
    """the moon that comes up where he strikes: stands behind the bodies, holds, then goes the level's way: 1 bursts to dust, 2 runs down as mist, 3 waits for him"""
    def __init__(s, c, x, y, r, phase, l, life=8, up=None, grow=2): s.c, s.x, s.y, s.r, s.p, s.l, s.life, s.g, s.k, s.gone = c, x, y, r, phase, l, life, grow, 0, 0; s.up = r * .8 if up is None else up; s.to = phase; s.sd = 5; cue(c, 'sickle-stands' if phase < .3 else 'half-stands' if phase < .7 else 'full-stands'); c.fx.append(s.draw)
    def end(s): s.life = min(s.life, s.k)
    def draw(s, sc):
        s.k += 1; s.p += (s.to - s.p) * .3; r = s.r * min(1, .55 + .45 * s.k / s.g); d = max(0, s.k - s.life) / (5 if s.l == 1 else 14 if s.phase_full() else 8); c = s.c
        if d >= 1 or s.gone: return False
        px = {(x, y): v for (x, y), v in disc(r, min(1, s.p)).items() if s.up - y >= -2}
        if s.l == 1: px = {q: {'b': 'e', 'n': 'u', 'p': 'u'}.get(v, v) for q, v in px.items()}
        if d:
            if s.l == 1: px = {(round(x * (1 + d * .5)), round(y * (1 + d * .4))): v for (x, y), v in px.items() if soft(x, y, 5) > d * 1.1}
            else: px = {(x + round((soft(0, y, 7) - .5) * 9 * d), y + round(d * d * r * (.7 + soft(x, 0, 3)))): v for (x, y), v in px.items() if soft(x, y + s.k // 2, 5) > d and y < r * (1.5 - d * 1.8) + soft(x, 9, 2) * 6}; px = {q: v for q, v in px.items() if s.up - q[1] >= -2}
            for _ in range(3 if r > 14 else 1):
                a = rnd.uniform(-1, 1)
                if s.l == 1: c.grit(s.x + a * r, s.y, s.up + rnd.uniform(-r, r) * .6, a * 1.2, rnd.uniform(-.3, .8), 'Wesu', 24)
                else: c.wisp(s.x + a * r, s.y + rnd.uniform(0, 5), max(0, (1 - d) * r * .5), rnd.uniform(4, 6), 36, vx=a * .7, vu=-.5)
        elif s.l > 1 and s.k % 3 == 0 and s.phase_full(): c.wisp(s.x + rnd.uniform(-.8, .8) * r, s.y + 2, rnd.uniform(0, r * .5), rnd.uniform(3.5, 5), 26, vu=-.5)
        sc.put(Cell({q: v for q, v in ink(px).items() if q in px or math.hypot(*q) > r - 1.5 or not d} if d < .35 else px, True), s.x, s.y, lift=s.up, shadow=False, z=-3)
        if s.phase_full() and not d: sc.flat(Cell({(x, y): 'W' if s.l > 1 and abs(x) < r * .5 and y in (0, 1) and (x + s.k // 3) % 7 < 4 else 's' if False else 'y' for x in range(-round(r), round(r) + 1) for y in range(-2, 5) if math.hypot(x / r, (y - 1) / 3.5) < 1 and (x + y * 3) % 5 < 2}, True), s.x, s.y + 2)
    def phase_full(s): return s.p > .9
def dawn(c, h, r, phase, l, n, stand=99):           # the great moon behind the grass: it comes up while the stone hangs, and sets with it
    st = dict(k=0, set=None, x=h.x + pick(l, 14, 18, 22) * h.f); y = h.y - 9
    def d(sc):
        st['k'] += 1; k = st['k']; up = EASE['out'](min(1, k / n)); e = 0
        if k == 1: cue(c, 'moon-rises')
        if st['set'] == k - 1: cue(c, 'moon-sets')
        if st['set'] is not None: e = (k - st['set']) / 6; up *= 1 - max(0, e) ** 2.2
        if e >= 1: return False
        cy = -r * 1.02 + up * r * 1.35; px = {(x, q): v for (x, q), v in disc(r, phase).items() if cy - q >= 0}
        if not px: return
        if l == 1: px = {q: {'b': 'e', 'n': 'u', 'p': 'u'}.get(v, v) for q, v in px.items()}
        sc.put(Cell(ink(px), True), st['x'], y, lift=cy, shadow=False, z=-30); half = math.sqrt(max(0, r * r - cy * cy)); band = {}
        for x in range(-round(half) - 5, round(half) + 6):          # the horizon: turf stands before it, mist lies along it
            t = round(1 + soft(x + 40, 3, 6) * 4); band.update({(x, 1 - q): 'g' if q < t else 'l' for q in range(t + 1)})
        sc.put(Cell(band, True), st['x'], y + 1, shadow=False, z=-29)
        if k % 2 == 0: c.wisp(st['x'] + rnd.uniform(-1, 1) * half, y + 2, 0, rnd.uniform(3, 5.5), 30, vx=rnd.uniform(-.2, .2)) if l > 1 else c.grit(st['x'] + rnd.uniform(-1, 1) * half, y + 2, 1, 0, .8, 'Wesu', 20)
    c.fx.append(d); return st
def b_r(l): return pick(l, 13, 21, 30)
def b_spot(h, l): return h.x + (0 if getattr(h, 'base', 0) else pick(l, 23, 29, 34) * h.f)
def b_moon(h, l, phase, life):
    old = getattr(h, 'moon', None); up = b_r(l) * .85
    if old and not old.gone and old.k < old.life + 3: old.gone = 1
    h.moon = Full(h.c, b_spot(h, l), h.y + getattr(h, 'base', 0) * .3, b_r(l), phase, l, life, up=up); return h.moon
def b_wane(h):                                      # a step: the snow leaves the edge
    h.wax = 0; h.weapon.full = 0; m = getattr(h, 'moon', None); m and m.end()
def b_hit(h, l, ang, size, cold, up=0, vx=1.2):
    F = reachable(h, pick(l, 26, 36, 46)); [lands(h.c, f, l, ang, vx=vx * h.f, up=up, size=size, cold=cold) for f in F]; return F
def b1(h, l):
    def hit(): h.wax = 1; h.weapon.full = 0; b_moon(h, l, .2, 9); b_hit(h, l, -20, .8, False)
    yield from blow(h, 'swing', 6, -186, 30, pick(l, 20, 29, 38), pick(l, 3, 5, 8), .62, hold=3, rec=3, go=0, creep=0, hit=hit, base=getattr(h, 'base', 0))
def b2(h, l):
    def hit(): h.wax = 2; h.weapon.full = 1; b_moon(h, l, .5, 10); b_hit(h, l, 80, 1, l > 1)
    yield from blow(h, 'back', 7, 64, -160, pick(l, 20, 29, 38), pick(l, 6, 9, 13), .75, hold=3, rec=5, go=0, creep=0, side=-1, hit=hit, base=getattr(h, 'base', 0))
def b3(h, l, held=0):
    c = h.c
    if held:
        yield from h.play(Beat('chop', 0, 6, ang=-128, how='both', at=(-1, -11))); m = b_moon(h, l, .08, 999); m.g = 1
        for i in range(held): h.own = (-1, -11); m.to = m.p = .08 + .84 * i / held; h.ang = -128 + math.sin(i * .5) * 2; h.weapon.full = 2 * i // held; c.wisp(h.x + rnd.uniform(-9, 9), h.y + 3, 0, 4, 24, vu=.1) if i % 4 == 0 and l > 1 else None; yield
        h.own = None; keys.stage(1); keys.let('light')
    def hit():
        h.wax = 3; h.weapon.full = 2; b_moon(h, l, 1, pick(l, 7, 24, 400)); c.jolt = pick(l, 2, 3, 4); c.stop = pick(l, 0, 2, 2); [setattr(f, 'vy', 1.2 * (-1 if i % 2 else 1)) for i, f in enumerate(b_hit(h, l, 70, 1.3, True, up=pick(l, 1.5, 2.2, 2.8), vx=2))]; c.crack(b_spot(h, l), h.y + 4, pick(l, 16, 26, 40), l)
    yield from blow(h, 'chop', 3 if held else 9, -205, 58, pick(l, 23, 32, 42), pick(l, 7, 10, 14), 1, strike=3, hold=5, rec=6, go=0, creep=0, hit=hit, end=5, still=0 if held else 1, base=getattr(h, 'base', 0))
def b_heavy_(h, l, charge=0):
    c = h.c; wax = getattr(h, 'wax', 0); m = getattr(h, 'moon', None); drive = l == 3 and wax == 3 and m and not m.gone and m.k < m.life and not charge
    R, w = pick(l, 24, 33, 42), pick(l, 8, 13, 18); r = pick(l, 17, 31, 47) if charge else pick(l, 15, 28, 42) if wax == 3 else pick(l, 11, 18, 26); phase = 1 if charge or wax == 3 else (.22, .3, .5)[min(2, wax)]; st = {}
    def up(n=8): st.update(o=dawn(c, h, r, phase, l, n))
    def hit():
        c.jolt = pick(l, 3, 5, 6); c.stop = pick(l, 2, 3, 3); x = h.x + 26 * h.f; W = 0 if drive else r
        if 'o' in st: st['o']['set'] = st['o']['k']
        near_ = reachable(h, 40); [lands(c, f, l, 70, vx=2 * h.f, up=pick(l, 1.5, 2.5, 3), size=1.4, cold=True, stun=26) for f in near_]
        if W and phase == 1: later(c, 3, lambda: [lands(c, f, l, 10, vx=1.2 * h.f, up=pick(l, 2, 3, 4), size=1.2 if charge else .9, cold=True, stun=30) for f in c.foes if not f.hidden and abs(f.x - h.x - 18 * h.f) < W + 8]); c.bank(h.x + 20 * h.f, h.y + 2, W * 2, pick(l, 4, 7, 11), pick(l, 4, 6, 7), 60, spread=7, wait=3)
        c.crack(x - 2 * h.f, h.y + 4, pick(l, 22, 36, 60) + (12 if charge else 0), l, 50); c.spray(x, h.y, 2, pick(l, 10, 16, 24), 2.6, 90, 150, pick(l, 'Wesu', 'WWyb', 'WWyb'), life=26, shape='shard'); h.weapon.full = 0; h.wax = 0
        if drive: m.gone = 1; Crescent(h, m.r, 5, 26, 3, full=True, up=m.r + 1).x = m.x
        elif l == 3 and phase < 1: Crescent(h, 17, 5, 24, 3)
    if charge:
        yield from h.play(Beat('cleave', 0, 7, ang=-120, how='both')); up(charge); m and m.end()
        def grow(i):
            if i == charge // 2: keys.stage(1)
            if i == charge - 9: keys.stage(2); c.star(*h.tip()[:2], h.tip()[2], 9)
            h.weapon.full = min(2, 3 * i // charge)
        yield from hangs(h, charge, -140, grow); keys.let('heavy')
    yield from cleave(h, l, R, w, hit, wind=2 if charge else 7, hang=5, rest=pick(l, 8, 9, 9), up=14 if charge else 11, go=2, behind=None if charge or drive else up)
def b_light(level):
    l = level; c = Sky(ground='grass'); h = Hero(c, 48, 60, l); h.weapon = Moon(l); a = Mob(c, 100, 60, 'crab'); d = Mob(c, -14, 60, 'imp', dir='right'); seek(h, a, gap=22)
    def go():
        keys.say('HIS FEET STAY, THE MOON COMES UP'); yield from h.stand(18); keys.tap('light'); yield from b1(h, l); keys.tap('light'); yield from b2(h, l); keys.tap('light'); yield from b3(h, l); a.wreck(1.4, 10, 1); yield from h.away()
        yield from h.stand(12); keys.say('A STEP, AND IT IS NEW AGAIN'); keys.stick(1); b_wane(h); yield from h.go(14); keys.stick(); seek(h, d, gap=22, speed=1.4); keys.tap('light'); yield from b1(h, l); yield from h.away(); yield from h.stand(3); h.dir = 'left'
        keys.say('HELD, IT WAXES ALONE'); keys.press('light', 1); yield from b3(h, l, 24); d.wreck(1.4, 10, -1); yield from h.away(); keys.say(); yield from h.stand(4); b_wane(h); yield from h.stand(18)
    return reel(c, go())
def b_heavy(level):
    l = level; c = Sky(); h = Hero(c, 44, 66, l); h.weapon = Moon(l); a = Mob(c, 88, 66, 'crab'); b = Mob(c, 150, 62, 'imp'); e = Mob(c, 172, 70, 'crab'); seek(h, a, gap=24)
    def go():
        keys.say('NOTHING WAXED, A SICKLE SETS'); yield from h.stand(3); keys.tap('heavy'); yield from b_heavy_(h, l); yield from h.away(); seek(h, a, b, e, gap=24, speed=.9)
        keys.say('THREE BLOWS, AND IT IS FULL'); [keys.tap('light')]; yield from b1(h, l); keys.tap('light'); yield from b2(h, l); keys.tap('light'); yield from b3(h, l); keys.say(pick(l, 'THE FULL ONE GOES DOWN WITH IT', 'THE FULL ONE GOES DOWN WITH IT', 'INTO THE STANDING MOON, IT DRIVES ON')); keys.tap('heavy'); yield from b_heavy_(h, l); a.wreck(1.4, 10, 1) if not a.hidden else None; yield from h.away()
        keys.say('HELD, IT RISES FULL'); keys.press('heavy', 2); yield from b_heavy_(h, l, 16); [f.wreck(1.4, 10, 1) for f in (b, e)]; yield from h.away(); keys.say(); yield from h.stand(16)
    return reel(c, go())
def b_big(level):
    l = level; c = Sky(ground='heath'); h = Hero(c, 46, 62, l); h.weapon = Moon(l); a = Mob(c, 108, 62, 'banger'); seek(h, a, gap=27, speed=.7)
    def go():
        keys.say('HE STAYS, THE BIG ONE COMES'); yield from h.stand(18); keys.tap('light'); yield from b1(h, l); keys.tap('light'); yield from b2(h, l); keys.say('THE COLD MAKES ITS BLOW LATE'); swings(a, h, 2, 2.2); keys.tap('light'); yield from b3(h, l); yield from h.away(); b_wane(h); keys.stick(-1); yield from h.roll(-34, 12); keys.stick(); h.dir = 'right'; yield from h.stand(8)
        seek(h, a, gap=27, speed=.9); keys.say('HELD, IT RISES FULL BEHIND IT'); keys.press('heavy', 2); yield from b_heavy_(h, l, 30); a.wreck(1.6, 14, .8); yield from h.away(); keys.say(); yield from h.stand(34)
    return reel(c, go())
def b_fight(level):
    l = level; c = Sky(ground='wheat'); h = Hero(c, 20, 64, l); h.weapon = Moon(l); a = Mob(c, 104, 64, 'crab'); b = Mob(c, 126, 60, 'imp'); g_ = Mob(c, 210, 64, 'banger'); d = Mob(c, -30, 66, 'wolf', dir='right'); seek(h, a, b, gap=22, speed=.5)
    def go():
        yield from h.stand(5); keys.stick(1); yield from h.go(35, run=True); keys.stick(); keys.say('SICKLE, HALF, FULL'); keys.tap('light'); yield from b1(h, l); keys.tap('light'); yield from b2(h, l); keys.tap('light'); yield from b3(h, l); seek(h, g_, gap=26, speed=1.3)
        keys.say('HE DRIVES THE MOON THROUGH THEM'); keys.tap('heavy'); yield from b_heavy_(h, l); [f.wreck(1.5, 10, 1) for f in (a, b) if abs(f.x - h.x) < 150]; yield from h.away(); swings(g_, h, 0, 1.2); keys.say('IT COSTS HIM THE MOON TO MOVE'); keys.stick(-1); yield from h.roll(-34, 12); keys.stick(); h.dir = 'right'; seek(h, d, gap=20, speed=1.3); b_wane(h)
        keys.press('light', 1); keys.say('HELD, IT WAXES ALONE'); yield from b3(h, l, 9); keys.say('HELD TO THE FULL'); keys.press('heavy', 2); yield from b_heavy_(h, l, 16); [f.wreck(1.6, 13, .8) for f in (g_, d) if not f.hidden]; yield from h.away(); keys.say(); yield from h.stand(20)
    return reel(c, go(), 232)
# ---- c: ebb and flood
class Tide:
    """mist on the grass that runs: x its lip, long behind it, way 1 out or -1 in (in his facing); scalloped foam before, combed lines after"""
    def __init__(s, h, x0, x1, n, deep, long, l, way, life=14): s.h, s.c, s.x0, s.x1, s.n, s.d, s.L, s.l, s.way, s.life, s.k, s.f, s.y = h, h.c, h.x + x0 * h.f, h.x + x1 * h.f, n, deep, long, l, way, life, 0, h.f, h.y + 3; s.sd = rnd.randrange(50); s.x = s.x0; cue(h.c, 'mist-runs-in' if way < 0 else 'mist-runs-out'); h.c.low.append(s.draw)
    def draw(s, sc):
        s.k += 1; go = EASE['both'](min(1, s.k / s.n)); s.x = lerp(s.x0, s.x1, go); die = max(0, s.k - s.n) / s.life; w = s.way * s.f
        if die >= 1: return False
        px = {}; L = s.L * min(1, .3 + s.k / s.n)
        for y in range(-s.d, s.d + 1):
            e = 1 - (y / (s.d + .5)) ** 2; front = -(1 - e ** .5) * s.d * .8 + abs(math.sin(y * .42 + s.sd)) * 3 - 3; big = [abs(f.x - s.x) for f in s.c.foes if f.big and not f.hidden and abs(f.y - s.y - y) < 5]
            for i in range(round(L * (.5 + .5 * e))):
                k = i / L; q = round((front - i) * w), y
                if big and any(abs(f.x - s.x - q[0]) < 9 for f in s.c.foes if f.big): continue
                g = soft(i * .5 + s.k * .4, y * 2.2, s.sd)
                if i > 3 and (k * .8 + die * .9 > g + .2): continue
                if soft(q[0], y, 9) < die: continue
                px[q] = 'W' if i < pick(s.l, 2, 3, 3) else 'b' if i < pick(s.l, 3, 5, 6) else pick(s.l, 'y', 'y' if (y + s.sd) % 4 else 'b', ('y', 'b', 'n', 'b')[(y + s.sd) % 4]) if (y + i // 9) % 3 else 'W' if g > .75 else 'y'
        sc.flat(Cell(px, True), s.x, s.y)
        if s.k <= s.n and s.k % 2: j = rnd.uniform(-.8, .8) * s.d; s.c.wisp(s.x - w * 3, s.y + j, 1, pick(s.l, 4, 5, 6.5), 22, vx=w * 1.2)
        for q in getattr(s.c, 'loose', []) + s.c.foes:              # what lies in it goes with it
            if not q.hidden and s.k <= s.n and abs(q.y - s.y) < s.d + 5 and 0 <= (s.x - q.x) * w + 6 < s.L * .9:
                if s.way < 0 and (q.x - s.h.x) * s.f < 24: q.vx = 0; q.x = max(q.x * s.f, s.h.x * s.f + 17) * s.f; continue
                q.vx = (s.x1 - s.x0) / s.n * (.3 if getattr(q, 'big', False) else 1.05); 
                if hasattr(q, 'stunned'): q.stunned = max(q.stunned, 6)
        if s.k == s.n:
            px = {}
            for j in range(3):
                for y in range(-s.d, s.d + 1): x = round((-(y / s.d) ** 2 * s.d * .6 - j * 7 + abs(math.sin(y * .42 + s.sd)) * 3) * w); px[x, y] = 'g'; px[x - round(w), y] = 'W' if j == 0 and s.l == 3 else 'y' if j == 0 else 'g'
            s.c.mark(s.x, s.y, px, 60)
def breaker(H, W, k, l, sd=3):                      # a wave of mist from the side: 0 rises, 1 stands curled, 2 falls over
    px = {}; h = H * (min(1, k) ** .7 if k <= 1 else 1 - (k - 1) * .55); curl = min(1, max(0, k - .3) / .6); drop = max(0, k - 1); lip = max(3, H * .8 * (curl + drop * .5))
    for x in range(-W, round(lip) + 8):
        scal = abs(math.sin(x * .5 + sd)) * 2; u = x / lip
        top = h * max(0, min(1, (x + W) / (W * .95))) ** 1.9 if x <= 0 else h * (1 - .2 * u * u) if u <= 1 else 0; top += scal
        for y in range(0, round(max(top, 5 if x < lip * .6 else 0)) + 1):
            t = y / max(1, h); front = lip * (.42 * max(0, 1 - t / .42) ** 2 + (.95 * ((t - .42) / .4) ** 1.5 if t > .42 else 0) - .12); front = min(front, lip) if t < .82 else lip
            tip = u > .68 and t > .84 - (u - .68) / .32 * (.42 + drop * .5)              # the lip hangs over and drips
            foam = y < 3 + scal and x < front + 7 and soft(x, y * 2, sd) > .3
            if x > front and not tip and not foam: continue
            if x < -W * .5 and soft(x, y, sd) < (-x / W - .5) * 1.4: continue
            d = top - y; e = front - x; bend = int((d + max(0, x) * .15) / (2.6 if l > 1 else 3.4)) % 3; g = soft(x * .35, d, sd)
            if foam and (y < 3 or x > front): c = 'W' if soft(x, y, 6) > .38 else 'y'
            elif tip or d < 2.6 + 2 * curl * (x > -5): c = 'W' if d < 3.4 or u > .86 else 'y'
            elif x > -H * .25 and .06 < t < .84 and e < (3 + H * .16) * curl: c = ('p' if e < 1.5 and l > 1 else 'n') if e < (3 + H * .16) * curl * .6 else 'b'      # night under the curl
            else: c = 'W' if bend == 0 and g > .74 else 'b' if bend == 2 and g < .56 else 'n' if l == 3 and bend == 1 and g < .2 else 'y'
            px[x, -y] = c
    return px
def rimmed(q):                                      # ink round it, but none under its foot
    o = ink(q); return {p: v for p, v in o.items() if p in q or p[1] < -2}
def wave(h, x, H, W, run, l, stand=4, rise=4, hit=None, rider=False, fall=5):          # it rises, runs with its curl standing, falls over and runs out as foam
    c = h.c; f = h.f; st = dict(k=0, x=x); done = set(); y = h.y; T = rise + stand
    def d(sc):
        st['k'] += 1; k = st['k']; ph = k / rise if k <= rise else 1 if k <= T else 1 + (k - T) / fall; st['x'] += run / (T + fall) * f
        if k == 1: cue(c, 'wave-rises')
        if k == T + 1: cue(c, 'wave-breaks')
        if ph > 2: Tide(h, (st['x'] - h.x) * f, (st['x'] - h.x) * f + 16, 6, 12, 26, l, 1, 18); c.bank(st['x'] + 6 * f, y + 4, W * .7, pick(l, 3, 6, 10), pick(l, 4, 6, 7), 54, spread=8); c.jolt = pick(l, 2, 4, 5); c.spray(st['x'] + H * .5 * f, y + 2, 3, pick(l, 8, 14, 22), 2.6, 90, 160, 'WWyb', life=24, shape='flake'); return False
        px = breaker(H, W, ph, l, 3 + k // 3)
        for dy, z, t in ((-9, -9, .8), (0, .2, 1), (9, 9, .72)) if l > 1 else ((-4, -4, .8), (3, .2, 1)):          # three combs deep, the middle one the highest
            q = {(round(a * f), b): v for (a, b), v in (breaker(round(H * t), round(W * .8), ph, l, 5 + dy + k // 3) if t != 1 else px).items()}; sc.put(Cell(rimmed(q), True), st['x'] - (5 * f if t != 1 else 0), y + dy, shadow=False, z=z - dy)
        if rider and k >= rise - 1 and ph <= 1.5:
            m = 12; cp = {(a * f, b): 'W' if math.hypot(a, b) > m - 2.6 else 'y' if math.hypot(a, b) > m - 4.6 else 'b' for a in range(-m, m + 1) for b in range(-m, m + 1) if math.hypot(a, b) <= m < math.hypot(a + m * .5, b) + m * .12}; sc.put(Cell(ink(cp), True), st['x'] + 2 * f, y, lift=H + 5 - max(0, ph - 1) * 24, shadow=False, z=.5)
        if k % 2: c.wisp(st['x'] - W * .6 * f, y + rnd.uniform(-6, 9), 0, pick(l, 4, 5, 6), 34, vx=f * .3)
        for q in getattr(c, 'loose', []) + c.foes:
            if q.hidden or abs(q.y - y) > 16: continue
            u = (q.x - st['x']) * f
            if -W * .5 < u < H * .75:
                q.vx = run / (T + fall) * f * (.35 if getattr(q, 'big', False) else 1)
                if q not in done and hasattr(q, 'stunned') and u < H * .6: done.add(q); lands(c, q, l, 80, vx=2.4 * f, up=pick(l, 1.4, 2.4, 3.2) if ph <= 1 else 0, stun=28, size=1.1, cold=True); hit and hit(q)
    c.fx.append(d)
class Pot:                                          # what lies about and goes with the tide; it breaks on whom it meets
    def __init__(s, c, x, y, what='pot'): s.c, s.x, s.y, s.vx, s.hidden, s.px, s.t, s.big = c, x, y, 0, False, prop(what), 0, False; c.loose = getattr(c, 'loose', []) + [s]; c.low.append(s.draw)
    def draw(s, sc):
        if s.hidden: return False
        s.t += 1; v = abs(s.vx); s.x += s.vx; s.vx *= .84; sc.put(Cell(rot(s.px, math.sin(s.t * .8) * min(24, v * 9)).px), s.x, s.y, lift=min(3, v))
        for f in s.c.foes:
            if v > 1.4 and not f.hidden and abs(f.x - s.x) < 11 and abs(f.y - s.y) < 11 and s.t > 20 and s.vx > 0:
                f.hit(2, 0, 1.5, 18, scrap=False); s.hidden = True
                for q, mx, my in parts(s.px, 7): s.c.pieces.append(Piece(q, s.x + mx, s.y + rnd.uniform(-2, 3), -my, mx * .2 + 1, 0, rnd.uniform(1, 2.4), spin=.15, rest=20))
                return False
def c_w(l): return pick(l, 40, 50, 60)
def c1(h, l):                                       # ebb: a long low draw back to him, and all comes along
    def hit(): Tide(h, c_w(l), 9, 8, pick(l, 7, 10, 13), pick(l, 24, 36, 50), l, -1); [lands(h.c, f, l, 10, vx=-.6 * h.f, size=.8) for f in reachable(h, pick(l, 24, 32, 40))]
    yield from blow(h, 'reap', 6, -24, 168, pick(l, 21, 30, 40), pick(l, 6, 9, 13), .5, strike=3, hold=3, rec=5, go=-2, creep=4, hit=hit, base=getattr(h, 'base', 0), rest=150)
def c2(h, l):                                       # flood: out, and all goes with it
    def hit(): Tide(h, 12, c_w(l) + 4, 9, pick(l, 7, 11, 14), pick(l, 26, 40, 56), l, 1); [lands(h.c, f, l, -10, vx=2.6 * h.f, size=1, cold=l > 1) for f in reachable(h, pick(l, 26, 34, 44))]
    yield from blow(h, 'back', 6, 172, -40, pick(l, 21, 30, 40), pick(l, 6, 9, 13), .55, strike=2, hold=3, rec=5, go=5, side=-1, hit=hit, base=getattr(h, 'base', 0))
def c3(h, l, held=0):                               # the breaker
    c = h.c
    if held:
        yield from h.play(Beat('reap', 0, 6, ang=150, how='both', go=-2)); h.weapon.side = 1
        for i in range(held):
            if i % 7 == 0: Tide(h, c_w(l) + 8 + i, 8, 9, pick(l, 7, 10, 13), pick(l, 24, 36, 50), l, -1, 8)
            h.ang = 150 + 14 * i / held + math.sin(i * .8) * 2; h.tremble = i > held - 7; h.x -= .15 * h.f; yield
        h.tremble = 0; keys.stage(1); keys.let('light')
    def hit(): wave(h, h.x + 12 * h.f, pick(l, 15, 25, 35) + (3 if held else 0), pick(l, 26, 42, 66), pick(l, 40, 50, 60) + (10 if held else 0), l, stand=pick(l, 3, 5, 7)); [lands(c, f, l, 60, vx=1.4 * h.f, size=1.2, cold=True) for f in reachable(h, pick(l, 24, 32, 40))]; c.jolt = 2
    yield from blow(h, 'back_cut', 3 if held else 7, 150, -56, pick(l, 23, 32, 42), pick(l, 6, 10, 14), .9, strike=3, hold=6, rec=7, go=5, side=-1, hit=hit, base=getattr(h, 'base', 0), hand=(10, 2))
def c_heavy_(h, l, charge=0):
    c = h.c
    if charge:
        yield from h.play(Beat('cleave', 0, 7, ang=-120, how='both')); keys.say('A LONG EBB, THE GROUND LIES BARE')
        def grow(i):
            if i % 8 == 0 and i < charge - 12: Tide(h, 46 + 54 * i / charge, 12, 12, pick(l, 8, 12, 15), pick(l, 28, 42, 60), l, -1, 6)
            if i == charge // 2: keys.stage(1)
            if i == charge - 9: keys.stage(2); keys.say('IT HOLDS ITS BREATH')
        yield from hangs(h, charge, -140, grow); keys.let('heavy'); keys.say('AND THE TIDE COMES')
    def hit():
        c.jolt = pick(l, 3, 5, 6); c.stop = pick(l, 2, 3, 3); H = pick(l, 19, 28, 34) + (pick(l, 4, 6, 5) if charge else 0); wave(h, h.x + 20 * h.f, H, pick(l, 34, 56, 86) + (pick(l, 6, 10, 24) if charge else 0), pick(l, 44, 62, 84) + (20 if charge else 0), l, stand=pick(l, 5, 8, 10) + (3 if charge else 0), rider=l == 3); [lands(c, f, l, 70, vx=2 * h.f, size=1.3, cold=True) for f in reachable(h, 36)]; c.crack(h.x + 24 * h.f, h.y + 4, pick(l, 18, 28, 42), l)
    yield from cleave(h, l, pick(l, 24, 33, 42), pick(l, 8, 12, 17), hit, wind=2 if charge else 7, hang=5 if charge else 4, rest=pick(l, 12, 14, 18), up=14 if charge else 11, go=4)
def c_light(level):
    l = level; c = Sky(); h = Hero(c, 44, 56, l); h.weapon = Moon(l); a = Mob(c, 98, 56, 'crab'); d = Mob(c, -14, 56, 'crab', dir='right'); seek(h, a, speed=.3); l > 1 and Pot(c, 82, 68)
    def go():
        keys.say('EBB, IT ALL COMES TO HIM'); yield from h.stand(18); keys.tap('light'); yield from c1(h, l); keys.say('FLOOD, IT ALL GOES OUT'); keys.tap('light'); yield from c2(h, l); keys.say('AND THE WAVE BREAKS'); keys.tap('light'); yield from c3(h, l); yield from h.away(); seek(h, a, d, speed=1.2)
        yield from h.stand(22); h.dir = 'left'; keys.say('ONE FROM BEHIND, OUT WITH IT'); keys.tap('light'); yield from c2(h, l); h.dir = 'right'; keys.say('HELD, IT EBBS WITHOUT END'); keys.press('light', 1); yield from c3(h, l, 24); a.wreck(1.4, 10, 1); yield from h.away(); keys.say(); yield from h.stand(30)
    return reel(c, go())
def c_heavy(level):
    l = level; c = Sky(); h = Hero(c, 36, 58, l); h.weapon = Moon(l); a = Mob(c, 80, 58, 'crab'); b = Mob(c, 132, 54, 'imp'); e = Mob(c, 160, 62, 'crab'); seek(h, a, speed=.3); l > 1 and Pot(c, 104, 68)
    def go():
        keys.say('EBB BRINGS THEM IN'); yield from h.stand(12); keys.tap('light'); yield from c1(h, l); keys.say('THE CLEAVE STARTS THE WAVE'); keys.tap('heavy'); yield from c_heavy_(h, l); yield from h.away(); seek(h, a, b, e, speed=.7); yield from h.stand(20)
        keys.press('heavy', 2); yield from c_heavy_(h, l, 30); [f.wreck(1.4, 10, 1) for f in (a, b, e)]; yield from h.away(); keys.say(); yield from h.stand(34)
    return reel(c, go())
def c_big(level):
    l = level; c = Sky(ground='sand'); h = Hero(c, 46, 58, l); h.weapon = Moon(l); a = Mob(c, 112, 58, 'banger'); seek(h, a, gap=25, speed=.5); Pot(c, 88, 70); Pot(c, 96, 47)
    def go():
        keys.say('THE MIST PARTS ROUND A BIG ONE'); yield from h.stand(16); keys.tap('light'); yield from c1(h, l); keys.say('BUT POTS DO NOT'); keys.tap('light'); yield from c2(h, l); keys.tap('light'); yield from c3(h, l); yield from h.away(); swings(a, h, 6, 1.8); keys.say('SLOWED, ITS BLOW COMES LATE'); yield from h.stand(4); keys.stick(-1); yield from h.roll(-26, 12); keys.stick(); h.dir = 'right'; yield from h.stand(12)
        keys.press('heavy', 2); yield from c_heavy_(h, l, 28); a.wreck(1.6, 14, 1); yield from h.away(); keys.say(); yield from h.stand(26)
    return reel(c, go())
def c_fight(level):
    l = level; c = Sky(ground='beach'); h = Hero(c, 22, 58, l); h.weapon = Moon(l); a = Mob(c, 98, 56, 'crab'); b = Mob(c, 118, 62, 'imp'); g_ = Mob(c, 204, 58, 'banger'); d = Mob(c, -30, 60, 'crab', dir='right'); seek(h, a, b, speed=.4); Pot(c, 88, 70); Pot(c, 126, 48)
    def go():
        yield from h.stand(10); keys.stick(1); yield from h.go(28, run=True); keys.stick(); keys.say('IN'); keys.tap('light'); yield from c1(h, l); keys.say('OUT'); keys.tap('light'); yield from c2(h, l); keys.say('AND OVER THEM'); keys.tap('light'); yield from c3(h, l); yield from h.away(); seek(h, g_, gap=25, speed=1.4); seek(h, d, speed=1.5)
        yield from h.stand(8); h.dir = 'left'; keys.say('HE TURNS, THE ONE BEHIND GOES OUT'); keys.tap('light'); yield from c2(h, l); yield from h.away(); h.dir = 'right'; swings(g_, h, 0, 1.1); keys.stick(-1); yield from h.roll(-28, 13); keys.stick(); h.dir = 'right'; yield from h.stand(5)
        keys.press('heavy', 2); yield from c_heavy_(h, l, 26); [f.wreck(1.6, 13, 1) for f in (a, b, g_) if not f.hidden]; yield from h.away(); keys.say(); yield from h.stand(26)
    return reel(c, go(), 232)
def facing(level):                                  # for myself: the light chains looking up and down; run by scratch/weapons/moon/facing.py
    c = Sky(); h = Hero(c, 88, 52, 2, dir='up' if level % 2 else 'down'); h.weapon = Moon(2); h.base = -90 if level % 2 else 90; Mob(c, 88, 24 if level % 2 else 84, 'crab'); S = ((a1, a2, a3), (b1, b2, b3), (c1, c2, c3))[level // 2]
    def go():
        yield from h.stand(4)
        for f in S: yield from f(h, 2)
        yield from h.away()
    return reel(c, go(), 90)
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight); LEVELS = dict(a_big=(2,), a_fight=(3,), b_big=(2,), b_fight=(3,), c_big=(2,), c_fight=(3,))
