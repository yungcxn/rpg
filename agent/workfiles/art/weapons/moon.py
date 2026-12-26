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
        k = math.hypot(math.cos(math.radians(ang)), .74 * math.sin(math.radians(ang))) if h and h.dir in ('up', 'down') else 1      # looking up or down it is foreshortened
        q = blob(lambda u, v: s.body(u / k, v), ang, (s.reach + 1, 8), at)
        if s.l == 3:                                # its own small moon, turning, hung in the bite
            a = math.radians(ang); bob = math.sin(s.t * .16) * .8; bu, bv = 13.5 * k, (-6.4 - bob) * s.side; cx, cy = at[0] + bu * math.cos(a) - bv * math.sin(a), at[1] + bu * math.sin(a) + bv * math.cos(a); q.update(ink({**{p: 'b' for p in disc(3, 1, cx, cy)}, **disc(3, .3 + .7 * abs(math.sin(s.t * .05)), cx, cy)}))
        return q
SEAS = ((-.3, -.32, .3), (-.08, -.12, .26), (-.42, -.02, .2), (.02, -.44, .17)); CRATERS = ((.55, .28, .11), (.18, .62, .08), (.62, -.3, .06), (-.3, .52, .07))
def disc(r, phase=1, cx=0, cy=0, tones='WybnpK', cut=None):      # a moon: phase 0 new, .25 sickle, .5 half, 1 full, wanes to 2; lit from the right; ONE sea off its middle, small craters
    W, y_, b, n, p, _ = tones; px = {}
    for x in range(math.floor(cx - r), math.ceil(cx + r) + 1):
        for y in range(math.floor(cy - r), math.ceil(cy + r) + 1):
            a, o = (x - cx) / r, (y - cy) / r; d = math.hypot(a, o)
            if d > 1 + .32 / r or cut and not cut(x, y): continue
            half = math.sqrt(max(0, 1 - o * o)); lit = a >= half * (1 - 2 * phase) if phase <= 1 else a <= half * (3 - 2 * phase)
            if phase != 1 and not lit: continue
            c = y_ if r > 4 else W
            if r > 4:
                e = (soft(x + 50, y + 50, 3) - .5) * .13; m = min(math.hypot(a - u, (o - v) * 1.1) - q for u, v, q in SEAS) + e; rim = d - 1 + 2.4 / r; shade = math.hypot(a - .2, o + .14) + e * .5
                if m < 0: c = n if m < -.13 and r > 14 else b
                elif m < 1.3 / r and a > -.2: c = W
                for u, v, q in CRATERS:
                    k = math.hypot(a - u, o - v)
                    if r > 11 and k < q: c = b if a < u + q * .3 else W
                if shade > 1.02: c = n if c == n or shade > 1.13 else b
                if rim > 0: c = W if a - o * .4 > -.35 else y_ if shade < 1.1 else b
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
                if soft(i * 2, b * 3, sd) > .2: px[i, j + b] = pick(l, 'u' if b > 0 else earth(s), 'b' if b < 0 else 'n', 'k' if abs(b) < h else 'n')
            if l > 1 and i % 7 < 4: px[i, j - h - 1] = 'y' if l == 2 else 'W'
        s.mark(x, y, px, life)
class Arc:
    """the smear: a band of night with a snow limb on the blade's way round his hand. a0 to a1 degrees, R its rim, wide its belly,
    ry how flat, rx how narrow it is seen; moon: its belly swells to a tapered crescent, thickest before him; it grows as the blade goes,
    holds, then is eaten from its old end and breaks into the level's stuff"""
    def __init__(s, h, a0, a1, R, wide, ry=1, grow=2, hold=3, end=4, l=None, stuff=True, z=.45, rx=1, moon=False):
        x, y = h.hand(); s.x, s.y, s.up, s.f = h.x + x, h.y, h.lift - y, h.f; s.l = l or h.blade; s.a0, s.a1, s.R, s.w, s.ry, s.rx, s.moon, s.g, s.h, s.e, s.z, s.k = a0, a1, R, wide, ry, rx, moon, grow, hold, end, z, 0; s.h_, s.c, s.stuff = h, h.c, stuff; s.sd = rnd.randrange(99); s.lift0 = h.lift; h.c.fx.append(s.draw)
    def px(s, k=None):
        k = s.k if k is None else k; go = min(1, (k + 1) / s.g); die = max(0, k - s.g - s.h + 1) / (s.e + 1); a0, a1, R, l, sd = s.a0, s.a1, s.R, s.l, s.sd; way = 1 if a1 > a0 else -1; span = abs(a1 - a0); out = {}
        for x in range(-math.ceil(R * s.rx) - 1, math.ceil(R * s.rx) + 2):
            for y in range(-math.ceil(R * s.ry) - 1, math.ceil(R * s.ry) + 2):
                X, Y = x / s.rx, y / s.ry; r = math.hypot(X, Y)
                if r > R + .3 or r < R - s.w - 1: continue
                a = math.degrees(math.atan2(Y, X)); u = ((a - a0) * way) % 360
                if u > span * go: continue
                q = u / span; head = q / go                                 # 0 the old end, 1 where the blade is
                if q < die * 1.15 + (soft(x, y, sd) - .5) * .5 * (die > 0): continue
                belly = s.w * (max(0, math.sin(math.pi * min(1, head ** 1.25))) ** .8 if s.moon else min(1, (head * 1.35) ** .8) * (1 if head < .93 else .85)); e = R - r
                if e > belly: continue
                m = e / max(1, belly); grain = soft(x + sd, y, sd)
                if l == 1: c = 'W' if e < 1.6 else 'e' if m < .3 else ('n' if grain > .35 else 'b') if m < .72 else ('n' if s.moon else 'u' if grain > .45 else None)
                elif l == 2: c = 'W' if e < 2.4 else 'y' if m < .38 + grain * .15 else 'b' if m < .8 else ('p' if grain > .6 else 'y' if grain < .3 else 'b')
                else:
                    c = 'W' if e < 3 else 'y' if m < .3 + grain * .1 else 'b' if m < .45 + grain * .1 else 'n' if m < .9 else 'p'
                    if .45 < m < .86 and noise2(x, y, sd) > .955: c = 'W'
                if c: out[x, y] = c
        return out
    def draw(s, sc):
        k = s.k
        if k >= s.g + s.h + s.e: return False
        if k < s.g and s.h_ : x, y = s.h_.hand(); s.x, s.y, s.up = s.h_.x + x, s.h_.y, s.h_.lift - y
        q = {p: v for p, v in s.px().items() if p[1] - s.up <= 3 or s.ry < .7 or s.rx < 1}; q = ink(q) if k < s.g + s.h + 1 else q; sc.put(Cell({(a * s.f, b): v for (a, b), v in q.items()}, True), s.x, s.y, lift=s.up, shadow=False, z=s.z)
        if s.stuff and s.g <= k < s.g + s.h + s.e:   # the old end goes to dust, to mist, to stars and mist
            die = max(0, k - s.g - s.h + 1) / (s.e + 1)
            for _ in range(pick(s.l, 2, 1, 2)):
                q = rnd.uniform(die, min(1, die + .5)); a = math.radians(s.a0 + (s.a1 - s.a0) * q); r = s.R - rnd.uniform(0, s.w * .6); X, U = s.x + math.cos(a) * r * s.rx * s.f, -(math.sin(a) * r * s.ry) + s.up; Y = s.y
                if U < 0 and s.rx == 1 and s.ry > .7: continue
                if U < 0: Y, U = Y - U, 0
                if s.l == 1: s.c.grit(X, Y + 1, U, math.cos(a) * .5 * s.f, .3, 'Wesu', 26)
                else: s.c.wisp(X, Y + 2, U, rnd.uniform(3, 4.5), 26, vx=math.cos(a) * .4 * s.f, vu=-.25)
                if s.l == 3: s.c.star(X, Y, U + 2, 14)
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
COOL = {'o': 'y', 'e': 'W', 'i': 'y'}
def flooded(f, l, n=84):                            # the flood slows whom it hits: level 2 one stack, a quarter off, a cold rim and little mist; level 3 two, half off, cold all over, mist runs down off it
    k0 = l - 1; c = f.c
    if not k0 or f.hidden: return
    f.cold = c.t + n; f.speed0 = getattr(f, 'speed0', f.speed); f.speed = f.speed0 * (1 - .25 * k0); f.stacks = k0
    if getattr(f, 'cold_', False): return
    f.cold_ = True
    def d(sc):
        k = f.cold - c.t
        if k <= 0 or f.hidden: f.tint = None; f.speed = f.speed0; f.cold_ = False; return False
        f.tint = (COOL if f.stacks == 1 else COLD) if k > 12 or k % 4 < 2 else None
        if k % (9 if f.stacks == 1 else 4) == 0: c.wisp(f.x + rnd.uniform(-8, 8), f.y + 2, f.lift + rnd.uniform(0, 5) * (f.stacks - 1), rnd.uniform(2.5, 3.5) + f.stacks - 1, 22, vu=.05)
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
    h.weapon.side = 1; yield from h.play(Beat('cleave', 0, wind, ang=-132, how='both', **steps(h, -2)), Beat('cleave', 0, 4, ang=-158, how='out', lift=up, **steps(h, 2))); behind and behind()
    yield from hangs(h, hang, -170); g = h.play(Beat('cleave', 1, 2, ang=a1, how='line', smear=True, lift=0, **steps(h, go)))
    next(g); cue(h.c, 'heavy-swing'); Arc(h, -170, a1, R, w, 1, 2, 3, 5); h.c.dust(h.x, h.y, 6, h.f); yield
    next(g); cue(h.c, 'slam'); hit(); yield
    next(g, None); yield from h.play(Beat('cleave', 1, 5, ang=a1 + 4), Beat('cleave', 2, max(2, rest - 6), ang=a1 + 2), Beat('cleave', 3, 5, ang=74, how='both', go=1))
def reachable(h, r, back=0, dy=11):
    k = .8 if dirv(h)[1] else 1; out = []
    for f in h.c.foes:
        u, v = along(h, f)
        if not f.hidden and -back <= u <= r * k + f.w * .6 and v <= (dy if k == 1 else 15): out.append(f)
    return out
def lands(c, f, l, ang=40, vx=1.4, up=0, stun=16, size=1, cold=False, spin=0):       # the stone meets a body: a snow cut, chips of the level's stuff
    if c.me.dir in ('up', 'down'): p = shove(c.me, f, abs(vx) if vx > 0 else vx); ang = {'up': 160, 'down': 20}[c.me.dir] if abs(ang) < 50 else 95
    else: p = dict(vx=-vx if vx * c.me.f > 0 and along(c.me, f)[0] < -4 else vx, vy=0)
    f.hit(p['vx'], p['vy'], up, stun, spin=spin, size=size, scrap=False); slit(c, f, ang, (7 + 3 * size) * pick(l, .8, 1, 1.25), l); way = 0 if p['vx'] > 0 else 180 if p['vx'] < 0 else 90
    c.spray(f.x, f.y + 1, f.high + f.lift, round(pick(l, 6, 7, 9) * size), 2.6, way, 110, pick(l, 'Wesu', 'WWyb', 'WWyb'), shape=pick(l, 'chip', 'shard', 'shard'), streak=pick(l, 0, 4, 5), life=20)
    if cold: chill(f)
def blow(h, clip, wind, a0, a1, R, wide, ry=1, strike=2, hold=3, rec=4, go=6, side=1, hit=None, l=None, creep=-3, rest=None, arc=True, lift=None, still=0, end=4, stuff=True, z=.45, hand=(0, 0), plane='flat', to=None, moon=False, behind=False):
    """creep back alive, strike on one arc, stand on it, ease out. hit(): on the last frame of the strike, the blade is there then.
    to: where the smear ends if not with the blade; behind: the blade ends at his back, drawn behind him"""
    turned = h.dir in ('up', 'down'); b0, b1, ry, rx, zz = seen(h, plane, a0, a1, ry); a0, a1, z = b0, b1, z if zz is None else zz; w = 1 if a1 > a0 else -1; h.weapon.side = side; h.tremble = 0; to = a1 if to is None or turned else to; rest = None if turned else rest
    yield from h.play(Beat(clip, 0, max(1, wind - 2), ang=a0 + 14 * w, how='both', **steps(h, creep * .6)), Beat(clip, 0, 2, ang=a0, how='out', **steps(h, creep * .4)))
    if still:
        for i in range(still): h.tremble = 1; h.ang = a0 - 2 * w * (i % 2); yield
    h.tremble = 0; g = h.play(Beat(clip, 1, strike, ang=a1, how='line', smear=True, lift=lift, hand=hand, **steps(h, go)))
    for i in range(strike):
        if i == strike - 1 and behind and not turned: h.reel = True
        next(g)
        if i == 0: cue(h.c, 'swing')
        if i == 0 and arc: Arc(h, a0, to, R, wide, ry, strike, hold, end, stuff=stuff, z=z, rx=rx, moon=moon and not turned)
        if i == strike - 1 and hit: cue(h.c, 'contact'); hit()
        yield
    next(g, None); yield from h.play(Beat(clip, 2, hold, ang=a1 + 6 * w, how='out', hand=hand, **steps(h, 1)))
    yield from h.play(Beat(clip, 3, rec, ang=a1 - 22 * w if rest is None else rest, how='both', **steps(h, -creep * .5))); h.reel = None
def dirv(h): return {'right': (1, 0), 'left': (-1, 0), 'up': (0, -1), 'down': (0, 1)}[h.dir]
def along(h, f): dx, dy = dirv(h); return (f.x - h.x) * dx + (f.y - h.y) * dy, abs((f.x - h.x) * dy) + abs((f.y - h.y) * dx)       # how far ahead of him, how far aside
def shove(h, f, v):                                 # a push of v ahead of him, for the one at his back the other way
    dx, dy = dirv(h); v = -v if along(h, f)[0] < 0 and v > 0 else v; return dict(vx=v * dx, vy=v * dy * .8)
def seen(h, plane, a0, a1, ry):                     # looking up or down the same blow as the camera sees it: flat: round his feet, foreshortened; tall: over his head and down before him, narrow
    w = a1 > a0
    if h.dir not in ('up', 'down'): return a0, a1, ry, 1, None
    if plane == 'flat': q = ((205, -25) if w else (-25, 205)) if h.dir == 'down' else ((385, 155) if w else (155, 385)); return *q, .56, 1, 7 if h.dir == 'down' else -7
    return (-136, -264, .92, .5, 7) if h.dir == 'down' else (70, -92, .95, .5, -3)
def steps(h, v): dy = dirv(h)[1]; return dict(side=v * dy * .7) if dy else dict(go=v)
def lunge(f, h, n=9, hit=True):                     # a small one strikes: it cowers, jumps at him, falls back
    def g():
        f.held_ = True
        for i in range(n): f.lean = -.3 * (i + 1) / n * f.f; f.shake = i > n - 4; yield
        f.shake = 0
        for i in range(4): f.lean = .4 * f.f; f.x += 2.5 * f.f; f.lift = (3, 5, 4, 0)[i]; yield
        hit and h_hurt(h, f)
        for i in range(8): f.lean = .4 * f.f * (1 - (i + 1) / 8); f.x -= .8 * f.f; yield
        f.held_ = False
    f.c.go(g())
def staggers(h, n=8): h.reel = None; yield from h.play(Beat('hurt', 0, n, go=-6, show=False))
EARTH = dict(beach='u', sand='u', wheat='u')        # the ground's own dark tone
def earth(c): return EARTH.get(c.place, 'g')
def held_up(c, p, f, n=40):                         # level 3: the water that strikes from below stands as ice and holds it there, till a blow breaks it
    if f.hidden: return
    f.hit(0, 0, 0, 14, scrap=False); st = crown(c, f.x, f.y + 3, 17, 25, 7, 3, ice=n); p.ring(f.x); p.hurt = 3; f.ice = st; f.cold_ = False; chill(f, n + 10); hits = f.hits
    def g():
        for i in range(n + 3):
            if f.hits != hits or f.hidden: break
            f.vx = f.vy = f.vu = 0; f.stunned = 6; f.lift = 15 * EASE['out'](min(1, (i + 1) / 5)) + math.sin(i * .5) * .6 + .42; f.turn = -16 * min(1, i / 5); yield
        f.turn = 0; st['end'] = min(st['end'], st['k']); f.ice = None
    c.go(g())
def proj(h, u, w): dx, dy = dirv(h); return (u * dx, w) if not dy else (w, u * dy * .8)      # u ahead of him, w aside, to px on the ground
BONE = {'y': 'W', 'b': 'y', 'n': 'b', 'p': 'b', 'W': 'W'}
def b_step(h, n=12):                                # level 3: one step, and the moon he has struck goes with him
    m = h.moon; m.life = 400; x = h.x; g = m.x
    for _ in h.go(n): m.x = g + h.x - x; h.x and h.c.t % 3 == 0 and h.c.wisp(m.x - 8 * h.f, m.y + 3, 0, 4, 24, vx=-.3 * h.f); yield
    m.x = g + h.x - x
# ---- a: the moon in the pond
DEEP = {'W': 'y', 'y': 'b', 'b': 'b', 'n': 'b', 'k': 'k', 'r': 'u', 'w': 'w', 'u': 'w', 'o': 'u', 's': 'u', 'e': 'u', 'i': 'p', 'p': 'p', 'l': 'b', 'g': 'n'}
class Pond:
    """water of night on the grass, lying as the camera sees the ground: an uneven shore that catches light, slow ripples, stars that glint,
    a moon where the water is free, and all who stand in it upside down"""
    def __init__(s, c, x, y, w, l, life=150):
        s.c, s.x, s.y, s.l, s.w, s.to, s.life, s.t, s.moon, s.rings, s.hurt = c, x, y, l, 6, w, life, 0, 1, [], 0; s.sd = 21; s.swings = []; s.mr = pick(l, 5, 7, 10); s.mx = None; s.lying = []; c.low.append(s.draw)
    def flood(s, w, life=150): s.to = max(s.to, w); s.life = s.t + life
    def tall(s): return max(3, min(22, s.w * .185 + 2))
    def inside(s, x, y, m=1): a = math.atan2(y * 2.6, x); return math.hypot(x / (s.w / 2), y / s.tall()) + math.sin(a * 2 + 1.2) * .05 + math.sin(a * 3 + 4) * .06 + math.sin(a * 5 + 2) * .035 < m
    def ring(s, x): s.rings.append([x - s.x, 0])
    def free(s):                                    # the widest free water: there the moon lies
        at = [(a.x - s.x) for a in s.c.acts if not a.hidden]; return max((q * s.w * .055 for q in range(-6, 7)), key=lambda x: min([abs(x - a) for a in at] + [24]) - abs(x) * .1)
    def draw(s, sc):
        s.t += 1; c = s.c; s.w += (s.to - s.w) * .22
        if s.t > s.life: s.to = 0; s.w *= .94
        if s.w < 7 and s.t > 20: s.to = -1; return False
        t = s.t; px = {}; X = math.ceil(s.w * .58) + 3; Y = math.ceil(s.tall() * 1.2) + 3; inn = set(); e_ = earth(c)
        for x in range(-X, X + 1):
            for y in range(-Y, Y + 1):
                if not s.inside(x, y):
                    if s.inside(x, y - 1) or s.inside(x, y + 1) or s.inside(x - 1, y) or s.inside(x + 1, y) or s.inside(x, y - 2) and soft(x, 1, 4) > .45: px[x, y] = e_
                    continue
                inn.add((x, y)); near_ = not s.inside(x, y + 1); far = not s.inside(x, y - 1); shoal = not s.inside(x, y, .9 - .1 * soft(x, y, 6))
                px[x, y] = ('W' if soft(x + t // 7, 3, 8) > .5 else 'y') if near_ else ('y' if soft(x - t // 9, 5, 2) > .55 else 'b') if far or shoal and soft(x, y * 3 + t // 10, 4) > .62 else 'b' if shoal else 'n'
                if px[x, y] == 'n' and y % 4 == (x // 13) % 4 and soft(x * .35 + t * .05, y * 5, 13) > .66: px[x, y] = 'b'
        wob = lambda y: round(math.sin(y * 1.1 + t * .22) * (.6 + s.hurt * .5)); s.hurt = max(0, s.hurt - .4)
        for i in range(pick(s.l, 3, 7, 14)):         # stars: a fixed few, each with its own beat
            x, y = round((noise2(i, 1, 9) - .5) * s.w * .8), round((noise2(i, 2, 5) - .5) * s.tall() * 1.5); b = (t // 5 + i * 5) % 17
            if (x, y) in inn and px[x, y] in 'nb': px[x, y] = 'W'; [px.__setitem__((x + a, y + o), 'y') for a, o in ((1, 0), (-1, 0), (0, 1), (0, -1)) if b < 3 and px.get((x + a, y + o)) == 'n']
        s.mx = s.free() if s.mx is None else s.mx + max(-1.2, min(1.2, s.free() - s.mx)); r = s.mr * min(1, s.w / max(1, s.to if s.to > 0 else 40)); my = s.tall() * .3
        if s.moon > 0 and not s.swings and not s.lying:
            for (x, y), v in disc(r, 1).items():
                q = round(s.mx + x + wob(y) + (0 if s.hurt < 1 else round((noise2(0, y, 3) - .5) * s.hurt * 6))), round(my + y * .55)
                if q in inn and px[q] in 'nbW' and (s.hurt < 2 or (q[1] + t // 2) % 3): px[q] = v
        for m in s.lying: m[0] += 1; s._lie(px, inn, *m)
        s.lying = [m for m in s.lying if m[0] < m[4]]
        for a in sorted(c.acts, key=lambda a: a.y):  # all who stand in it, head down, dim, with their ink, cut by the water's lines
            if a.hidden: continue
            body = dict(a.px()) if a is c.me else dict(a.cell().px); dx, dy = round(a.x - s.x), round(a.y - s.y)
            for (x, y), v in body.items():
                Y_ = dy + 1 - round(y * .62) + round(a.lift * .62); q = x + dx + wob(Y_), Y_
                if y <= 0 and q in inn and px[q] != 'W' and (Y_ + t // 6) % 5: px[q] = DEEP[v]
        live = []                                   # the blow mirrored: it goes the other way under their feet, flat, cut by water lines
        for A, st in s.swings:
            st[0] += 1; k = st[0]
            if k < 0: live.append((A, st)); continue
            if k < A.g + A.h + A.e:
                live.append((A, st))
                for (x, y), v in A.px(k).items():
                    if s.l == 1 and v not in 'We': continue
                    q = round(A.x - s.x) + x * A.f + (wob(y) if k > 1 else 0), math.floor(A.y - s.y + 1 + (A.up - y) * A.sink + .5)
                    if q in inn and (q[1] + t // 3) % 5: px[q] = v
        s.swings = live
        for o in s.rings:
            o[1] += 1
            for i in range(160):
                a = i / 160 * math.tau; q = round(o[0] + math.cos(a) * o[1] * 2.2), round(2 + math.sin(a) * o[1] * .7)
                if q in inn and soft(i / 3, o[1] // 3, 5) > .5: px[q] = 'y' if o[1] < 8 else 'b'
        s.rings = [o for o in s.rings if o[1] < 16]; sc.flat(Cell(px, True), s.x, s.y)
    def _lie(s, px, inn, k, x0, y0, R, life, whole):  # the under half of the closed moon: it lies in the water, flat, dim, pulled apart by its lines
        go = min(1, k / 3); die = max(0, k - life * .55) / (life * .45); T = pick(s.l, {'W': 'W', 'y': 'b', 'b': 'b', 'n': 'n', 'p': 'n'}, {'W': 'y', 'y': 'y', 'b': 'b', 'n': 'b', 'p': 'b'}, {'W': 'W', 'y': 'y', 'b': 'b', 'n': 'n', 'p': 'b'})
        for (x, y), v in disc(R, 1).items():
            if y < 0 and not whole or x < R - 2 * R * go - 1: continue
            limb = math.hypot(x, y) > R - 2.6; Y_ = round(y * .5); row = (Y_ + s.t // 4) % 3; q = round(x0 - s.x) + x * s.c.me.f + round(math.sin(Y_ * 1.3 + s.t * .3) * (.6 + 3 * die)), round(y0 - s.y) + Y_
            if row == 0 and soft(x * .4 + s.t * .2, Y_, 8) > .22 - die or soft(x, Y_ * 3, 5) < die * 1.1: continue
            if q in inn or s.inside(*q, 1.3): px[q] = ('W' if soft(x * .5, Y_, 3) > .35 else 'y') if limb else T[v]
    def lie(s, h, R, life=18): dy = dirv(h)[1]; s.lying.append([0, h.x + (h.hand()[0] if not dy else 0), s.y if dy else h.y + 3, R, life, dy != 0])
    def mirror(s, h, a0, a1, R, wide, ry=1, wait=0, hold=4, grow=3, sink=.5):
        A = Arc(h, a1, a0, R, wide, ry, grow, hold, 4); h.c.fx.pop(); A.sink = sink; s.swings.append((A, [-wait])); return A
def tongue(H, w, lean, ice, l):                     # one spike of thrown water, or a shard of it stood still
    px = {}
    for y in range(0, round(H) + 1):
        k = min(1, y / max(1, H)); b = w * (1 - k) ** (.8 if ice else .6) * (1 if ice else .8 + .3 * math.sin(k * 5)); m = lean * k ** (1 if ice else 1.8) * H
        for x in range(math.floor(m - b), math.ceil(m + b) + 1):
            if abs(x - m) > b: continue
            q = (x - m) / max(.6, b); px[x, -y] = ('W' if q < -.25 else 'y' if q < .3 else 'b' if k < .8 else 'y') if ice else ('W' if k > .72 or q < -.5 else 'y' if q < .35 else 'b')
    return px
def crown(c, x, y, w, H, n, l, ice=0, up=3, stand=4, z=0):          # water stands up out of the pond in a crown; ice: it stands there frozen, then breaks; gives back its state, st['end'] breaks it early
    r = random.Random(n + w); T = []; st = dict(k=0, end=up + (ice or stand))
    for i in range(n):
        a = i / n * math.tau + r.uniform(-.2, .2); T.append((math.cos(a) * w / 2, math.sin(a) * w * .13, r.uniform(.55, 1.05) * (1.1 if math.sin(a) < 0 else .8), math.cos(a) * r.uniform(.25, .5), r.uniform(1.8, 3.2) * pick(l, .8, 1, 1.25), i))
    def d(sc):
        k = st['k']; st['k'] += 1; end = st['end']
        if k >= end + 7: return False
        if k == end and ice:
            cue(c, 'ice-breaks')
            for X, Y, h_, le, b, i in T: c.spray(x + X, y + Y, H * h_ * .5, 4, 2, 90, 200, 'WWyyb', life=26, shape='shard'); c.wisp(x + X, y + Y + 1, 2, 4.5, 30, vx=le)
        for X, Y, h_, le, b, i in T:
            g = min(1, (k + 1) / up) if k < end else 1 - (k - end + 1) / 7
            if ice and k >= end: g = max(0, .55 - (k - end) * .13)
            hh = H * h_ * (1 - (1 - g) ** 2); ox = x + X * (.75 + .25 * g)
            if hh < 2: continue
            q = tongue(hh, b * (1.3 if ice else 1), le * (1 if ice else 1.2), ice and k > up, l); m = c.me
            if m and y + Y > m.y - 2:                # before him: never over his face, the spike stays lower or away
                while q and any(-9 <= ox + a - m.x <= 9 and y + Y + b_ < m.y - m.lift - 3 for a, b_ in q): hh *= .75; q = tongue(hh, b, le, ice and k > up, l) if hh > 4 else None
                if not q: continue
            sc.put(Cell(ink(q), True), ox, y + Y, shadow=False, z=z + (.3 if Y > 0 else -.6))
        if k == up:
            for e in (-1, 1): c.spray(x + e * w * .35, y, H * .7, round(1.5 * n), 2.4, 90 - e * 30, 90, 'WWyb', life=24, shape='flake')
    cue(c, 'water-stands-up'); c.fx.append(d); return st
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
def pond_at(h, l, w): dx, dy = dirv(h); x = h.x + 14 * dx; y = h.y + (5 if not dy else 24 if dy > 0 else -17); c = h.c; p = getattr(c, 'pond', None); p = p if p and p.to >= 0 and abs(p.x - x) < 26 and abs(p.y - y) < 12 else None; q = p or Pond(c, x, y, w, l); old = getattr(c, 'pond', None); old and old is not q and setattr(old, 'life', old.t); q.flood(w); c.pond = q; return q
def below(c, p, f, l, up=2.6, n=1, crownw=0):       # the mirrored blow: water stands up under it, it goes up
    if f.hidden: return
    p.ring(f.x); p.hurt = max(p.hurt, 1.5); crown(c, f.x, f.y + 3, crownw or pick(l, 9, 13, 18), pick(l, 9, 15, 23), pick(l, 3, 4, 6), l)
    if l > 1 or n > 1: lands(c, f, l, -70, vx=.8 * c.me.f, up=up, stun=22, size=.8, cold=True)
    else: f.hit(.5 * dirv(c.me)[0], 0, up * .7, 16, scrap=False); chill(f, 34)
def later(c, n, fn):
    def g():
        for _ in range(n): yield
        fn()
    c.go(g())
def a1(h, l):
    c = h.c; dx, dy = dirv(h); R, w = pick(l, 19, 27, 36), pick(l, 5, 9, 13)
    def hit():
        p = pond_at(h, l, pick(l, 34, 50, 76)); [lands(c, f, l, -20, vx=1.1 * h.f, cold=l > 1) for f in reachable(h, R, R * .8)]; p.ring(h.x + 20 * dx); c.bank(h.x + 22 * dx, h.y + 6 + 22 * dy, R, pick(l, 2, 3, 4), 4, 30)
    yield from blow(h, 'swing', 6, -188, 34, R, w, .62, strike=2, hold=3, rec=3, go=6, hit=hit)
def a2(h, l):
    c = h.c; R, w = pick(l, 19, 27, 36), pick(l, 5, 9, 13)
    def hit():
        F = reachable(h, R, R * .6); [lands(c, f, l, 30, vx=.7 * h.f) for f in F]; p = pond_at(h, l, pick(l, 40, 58, 86)); p.mirror(h, 62, -168, R + 2, w + 2, .8, wait=2) if not dirv(h)[1] else None; G = [f for f in F if along(h, f)[0] > 0 and not f.big] if l == 3 else []
        later(c, 4, lambda: [held_up(c, p, f) if f in G else below(c, p, f, l, 2.2) for f in F])
    yield from blow(h, 'back', 6, 62, -192, R, w, .7, strike=2, hold=3, rec=6, go=3, side=-1, hit=hit, to=-172, behind=True, hand=(-4, 0))
def a3(h, l, held=0):
    c = h.c; dx, dy = dirv(h); R, w = pick(l, 22, 30, 38) + (3 if held else 0), pick(l, 11, 17, 23); p = pond_at(h, l, pick(l, 48, 68, 94))
    if held:
        yield from h.play(Beat('chop', 0, 6, ang=-128, how='both', go=-2)); keys.stage(1); mr = p.mr
        for i in range(held): h.tremble = i > held - 8; h.ang = -128 - 14 * i / held + math.sin(i * .7) * 2; p.flood(p.to); p.mr = mr * (1 + .8 * i / held); i % 5 == 0 and c.wisp(h.x + rnd.uniform(-8, 26) * h.f, h.y + 5, 0, 4, 30, vu=.3); yield
        keys.let('light'); p.mr = mr
    def hit():
        F = reachable(h, R, back=R * .5); p.lie(h, R if not dy else round(R * .8), 20 + (6 if held else 0)); p.hurt = 3; [lands(c, f, l, 70, vx=1.2 * h.f, size=1.3, cold=True) for f in F]; c.jolt = pick(l, 2, 3, 4); c.stop = pick(l, 0, 2, 2)
        later(c, 3, lambda: [below(c, p, f, l, pick(l, 3, 3.8, 4.6) + (.8 if held else 0), 2, pick(l, 12, 17, 24)) for f in F] or crown(c, h.x + 24 * dx, h.y + 4 + 24 * dy, 14, 12, 4, l))
    yield from blow(h, 'chop', 3 if held else pick(l, 8, 8, 9), -205, 58, R, w, 1, strike=3, hold=6, rec=8, go=4, hit=hit, end=5, plane='tall', to=6, moon=True, z=-3, still=5 if l == 3 and not held else 0)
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
        [lands(c, f, l, 70, vx=1.2 * h.f, size=1.4) for f in reachable(h, 40, 20)]; later(c, 2, lambda: [(p.ring(f.x), lands(c, f, l, -80, vx=(.9 if f.x > h.x else -.9), up=pick(l, 3.4, 4.4, 5) + (.9 if charged else 0), stun=34, size=1.2, cold=True)) for f in F])
        for i in range(pick(l, 3, 6, 10)): c.wisp(p.x + rnd.uniform(-.5, .5) * W, h.y + rnd.uniform(2, 12), 0, rnd.uniform(4, 7), 50, wait=8 + i, vu=.12)
        if l == 3: Crescent(h, 18, 5, 26, 3, low=True)
    return hit
def a_heavy_(h, l, charge=0):
    p = getattr(h.c, 'pond', None); R, w = pick(l, 24, 33, 42), pick(l, 8, 13, 19)
    if charge:
        yield from h.play(Beat('cleave', 0, 7, ang=-120, how='both')); w0 = p.to; w1 = pick(l, 60, 88, 122)
        def grow(i):
            if i == charge * 2 // 5: keys.stage(1)
            if i == charge - 8: keys.stage(2); h.c.star(*h.tip()[:2], h.tip()[2], 9)
            p.flood(w0 + (w1 - w0) * min(1, i / (charge - 9)), 100); p.mr += .16 * l / 3; i % 9 == 0 and p.ring(h.x)
        yield from hangs(h, charge, -140, grow); keys.let('heavy')
    yield from cleave(h, l, R + (4 if charge else 0), w + (3 if charge else 0), a_down(h, l, charge), wind=2 if charge else 7, hang=5 if charge else 3, rest=pick(l, 10, 12, 18), up=14 if charge else 11)
def a_light(level):
    l = level; c = Sky(); h = Hero(c, 52, 56, l); h.weapon = Moon(l); a = Mob(c, 112, 56, 'crab'); d = Mob(c, -14, 56, 'crab', dir='right'); seek(h, a, speed=.6); d.way = None
    def go():
        keys.say('THE FIRST BLOW LAYS A POND'); yield from h.stand(18); keys.tap('light'); yield from a1(h, l); keys.say(pick(l, 'OVER IT A BLOW LANDS TWICE', 'OVER IT A BLOW LANDS TWICE', 'THE ONE FROM BELOW HOLDS IT ON ICE')); keys.tap('light'); yield from a2(h, l); keys.tap('light'); yield from a3(h, l); a.wreck(1.4, 10, 1); yield from h.away()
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
    l = level; c = Sky(ground='beach'); h = Hero(c, 24, 58, l); h.weapon = Moon(l); a = Mob(c, 112, 56, 'crab'); b = Mob(c, 132, 62, 'imp'); g_ = wades(Mob(c, 206, 58, 'banger')); d = Mob(c, -30, 60, 'crab', dir='right'); seek(h, a, b, speed=.35)
    def go():
        yield from h.stand(6); keys.stick(1); yield from h.go(30, run=True); keys.stick(); keys.say('A MISS, BUT THE POND IS LAID'); keys.tap('light'); yield from a1(h, l); yield from h.away(); seek(h, a, b, gap=19, speed=1.6); yield from h.stand(12); keys.say('THEY WADE IN'); keys.tap('light'); yield from a2(h, l); keys.tap('light'); yield from a3(h, l); [f.wreck(1.4, 10, 1) for f in (a, b)]; yield from h.away(); seek(h, g_, gap=30, speed=2.3); seek(h, d, gap=19, speed=2)
        yield from h.stand(5); h.dir = 'left'; keys.say('HELD, THE MOON WAITS FOR ONE BEHIND'); keys.press('light', 1); yield from a3(h, l, 9); d.wreck(1.5, 10, -1); yield from h.away(); h.dir = 'right'
        keys.say('THE HEAVY HELD TO THE FULL'); keys.press('heavy', 2); yield from a_heavy_(h, l, 20); yield from h.away(); g_.wreck(1.6, 14, .6); keys.say(); yield from h.stand(20)
    return reel(c, go(), 232)
# ---- b: waxing. h.wax: the phase he has struck, 0 to 3; a step and it is new moon again
class Full:
    """the moon that comes up where he strikes: stands behind the bodies (looking down it lies in the grass before his feet), then goes the level's way: 1 bursts to dust, 2 runs down as mist, 3 waits for him"""
    def __init__(s, c, x, y, r, phase, l, life=8, up=None, grow=2, flat=False): s.c, s.x, s.y, s.r, s.p, s.l, s.life, s.g, s.k, s.gone, s.flat = c, x, y, r, phase, l, life, grow, 0, 0, flat; s.up = r * .8 if up is None else up; s.to = phase; s.sd = 5; cue(c, 'sickle-stands' if phase < .3 else 'half-stands' if phase < .7 else 'full-stands'); c.fx.append(s.draw)
    def end(s): s.life = min(s.life, s.k)
    def draw(s, sc):
        s.k += 1; s.p += (s.to - s.p) * .3; r = s.r * min(1, .55 + .45 * s.k / s.g); d = max(0, s.k - s.life) / (5 if s.l == 1 else 14 if s.phase_full() else 8); c = s.c
        if d >= 1 or s.gone: return False
        px = {(x, y): v for (x, y), v in disc(r, min(1, s.p)).items() if s.flat or s.up - y >= -2}
        if s.l == 1: px = {q: BONE.get(v, v) for q, v in px.items()}
        if d:
            if s.l == 1: px = {(round(x * (1 + d * .5)), round(y * (1 + d * .4))): v for (x, y), v in px.items() if soft(x, y, 5) > d * 1.1}
            else: px = {(x + round((soft(0, y, 7) - .5) * 9 * d), y + round(d * d * r * (.7 + soft(x, 0, 3)))): v for (x, y), v in px.items() if soft(x, y + s.k // 2, 5) > d and y < r * (1.5 - d * 1.8) + soft(x, 9, 2) * 6}; px = {q: v for q, v in px.items() if s.flat or s.up - q[1] >= -2}
            for _ in range(1 if s.flat or dirv(c.me)[1] else 3 if r > 14 else 1):
                a = rnd.uniform(-1, 1)
                if s.l == 1: c.grit(s.x + a * r, s.y, s.up + rnd.uniform(-r, r) * .6, a * 1.2, rnd.uniform(-.3, .8), 'Wyub', 24)
                else: c.wisp(s.x + a * r, s.y + rnd.uniform(0, 5), max(0, (1 - d) * r * .5), rnd.uniform(4, 6), 36, vx=a * .7, vu=-.5)
        elif s.l > 1 and s.k % 3 == 0 and s.phase_full(): c.wisp(s.x + rnd.uniform(-.8, .8) * r, s.y + 2, 0 if s.flat else rnd.uniform(0, r * .5), rnd.uniform(3.5, 5), 26, vu=-.5)
        if s.flat: sc.flat(Cell(ink({(x, round(y * .52)): v for (x, y), v in px.items()}), True), s.x, s.y); return
        sc.put(Cell({q: v for q, v in ink(px).items() if q in px or math.hypot(*q) > r - 1.5 or not d} if d < .35 else px, True), s.x, s.y, lift=s.up, shadow=False, z=-3)
        if s.phase_full() and not d: sc.flat(Cell({(x, y): 'y' for x in range(-round(r), round(r) + 1) for y in range(-2, 5) if math.hypot(x / r, (y - 1) / 3.5) < 1 and (x + y * 3) % 5 < 2}, True), s.x, s.y + 2)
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
        if l == 1: px = {q: BONE.get(v, v) for q, v in px.items()}
        sc.put(Cell(ink(px), True), st['x'], y, lift=cy, shadow=False, z=-30); half = math.sqrt(max(0, r * r - cy * cy)); band = {}
        for x in range(-round(half) - 5, round(half) + 6):          # the horizon: turf stands before it, mist lies along it
            t = round(1 + soft(x + 40, 3, 6) * 4); band.update({(x, 1 - q): 'g' if q < t else 'l' for q in range(t + 1)})
        sc.put(Cell(band, True), st['x'], y + 1, shadow=False, z=-29)
        if k % 2 == 0: c.wisp(st['x'] + rnd.uniform(-1, 1) * half, y + 2, 0, rnd.uniform(3, 5.5), 30, vx=rnd.uniform(-.2, .2)) if l > 1 else c.grit(st['x'] + rnd.uniform(-1, 1) * half, y + 2, 1, 0, .8, 'Wesu', 20)
    c.fx.append(d); return st
def b_r(l): return pick(l, 13, 21, 30)
def b_spot(h, l): return h.x + (0 if getattr(h, 'base', 0) else pick(l, 23, 29, 34) * h.f)
def b_moon(h, l, phase, life):
    old = getattr(h, 'moon', None); dx, dy = dirv(h); up = b_r(l) * .85
    if old and not old.gone and old.k < old.life + 3: old.gone = 1
    h.moon = Full(h.c, b_spot(h, l) if dx else h.x, h.y if dx else h.y + 25 if dy > 0 else h.y - 27, round(b_r(l) * (1.25 if dy > 0 else 1)), phase, l, life, up=up if dx else 8, flat=dy > 0); return h.moon
def b_wane(h):                                      # a step: the snow leaves the edge
    h.wax = 0; h.weapon.full = 0; m = getattr(h, 'moon', None); m and m.end()
def b_hit(h, l, ang, size, cold, up=0, vx=1.2):
    F = reachable(h, pick(l, 26, 36, 46), pick(l, 14, 22, 30)); [lands(h.c, f, l, ang, vx=vx * h.f, up=up, size=size, cold=cold) for f in F]; return F
def b1(h, l):
    def hit(): h.wax = 1; h.weapon.full = 0; b_moon(h, l, .2, 9); b_hit(h, l, -20, .8, False)
    yield from blow(h, 'swing', 6, -186, 30, pick(l, 20, 29, 38), pick(l, 3, 5, 8), .62, hold=3, rec=3, go=0, creep=0, hit=hit)
def b2(h, l):
    def hit(): h.wax = 2; h.weapon.full = 1; b_moon(h, l, .5, 10); b_hit(h, l, 80, 1, l > 1)
    yield from blow(h, 'back', 7, 64, -192, pick(l, 20, 29, 38), pick(l, 6, 9, 13), .75, hold=3, rec=5, go=0, creep=0, side=-1, hit=hit, to=-168, behind=True, hand=(-4, 0))
def b3(h, l, held=0):
    c = h.c
    if held:
        yield from h.play(Beat('chop', 0, 6, ang=-128, how='both', at=(-1, -11))); m = b_moon(h, l, .08, 999); m.g = 1
        for i in range(held): h.own = (-1, -11); m.to = m.p = .08 + .84 * i / held; h.ang = -128 + math.sin(i * .5) * 2; h.weapon.full = 2 * i // held; c.wisp(h.x + rnd.uniform(-9, 9), h.y + 3, 0, 4, 24, vu=.1) if i % 4 == 0 and l > 1 else None; yield
        h.own = None; keys.stage(1); keys.let('light')
    def hit():
        h.wax = 3; h.weapon.full = 2; b_moon(h, l, 1, pick(l, 7, 24, 400)); c.jolt = pick(l, 2, 3, 4); c.stop = pick(l, 0, 2, 2); [setattr(f, 'vy', 1.2 * (-1 if i % 2 else 1)) for i, f in enumerate(b_hit(h, l, 70, 1.3, True, up=pick(l, 1.5, 2.2, 2.8), vx=2))]; dirv(h)[1] or c.crack(b_spot(h, l), h.y + 4, pick(l, 16, 26, 40), l)
    yield from blow(h, 'chop', 3 if held else 9, -205, 58, pick(l, 23, 32, 42), pick(l, 7, 10, 14), 1, strike=3, hold=5, rec=6, go=0, creep=0, hit=hit, end=5, still=0 if held else 1, plane='tall')
def b_heavy_(h, l, charge=0):
    c = h.c; wax = getattr(h, 'wax', 0); m = getattr(h, 'moon', None); drive = l == 3 and wax == 3 and m and not m.gone and m.k < m.life and not charge
    R, w = pick(l, 24, 33, 42), pick(l, 8, 13, 18); r = pick(l, 17, 30, 40) if charge else pick(l, 15, 26, 36) if wax == 3 else pick(l, 11, 18, 26); phase = 1 if charge or wax == 3 else (.22, .3, .5)[min(2, wax)]; st = {}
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
            if i == charge * 2 // 5: keys.stage(1)
            if i == charge - 8: keys.stage(2); c.star(*h.tip()[:2], h.tip()[2], 9)
            h.weapon.full = min(2, 3 * i // charge)
        yield from hangs(h, charge, -140, grow); keys.let('heavy')
    yield from cleave(h, l, R, w, hit, wind=2 if charge else 7, hang=5, rest=pick(l, 8, 9, 9), up=14 if charge else 11, go=2, behind=None if charge or drive else up)
def b_light(level):
    l = level; c = Sky(ground='grass'); h = Hero(c, 44, 60, l); h.weapon = Moon(l); a = Mob(c, 98, 60, 'crab'); d = Mob(c, -14, 60, 'imp', dir='right'); seek(h, a, gap=22)
    def go():
        keys.say('HIS FEET STAY, THE MOON COMES UP'); yield from h.stand(16); keys.tap('light'); yield from b1(h, l); keys.tap('light'); yield from b2(h, l)
        if l == 3: keys.say('ONE STEP, AND THE MOON GOES WITH HIM'); keys.stick(1); yield from b_step(h, 14); keys.stick()
        keys.tap('light'); yield from b3(h, l); a.wreck(1.4, 10, 1); yield from h.away(); yield from h.stand(12); keys.say('A SECOND STEP, AND IT IS NEW AGAIN' if l == 3 else 'A STEP, AND IT IS NEW AGAIN'); keys.stick(1); b_wane(h); yield from h.go(12); keys.stick(); d.x = max(d.x, h.x - 88); seek(h, d, gap=22, speed=1.4)
        if l < 3: keys.tap('light'); yield from b1(h, l); yield from h.away(); yield from h.stand(3)
        else: yield from h.stand(14)
        h.dir = 'left'; keys.say('HELD, IT WAXES ALONE'); keys.press('light', 1); yield from b3(h, l, 24); d.wreck(1.4, 10, -1); yield from h.away(); keys.say(); yield from h.stand(4); b_wane(h); yield from h.stand(18)
    return reel(c, go())
def b_heavy(level):
    l = level; c = Sky(); h = Hero(c, 44, 66, l); h.weapon = Moon(l); a = Mob(c, 88, 66, 'crab'); b = Mob(c, 150, 62, 'imp'); e = Mob(c, 172, 70, 'crab'); seek(h, a, gap=24)
    def go():
        keys.say('NOTHING WAXED, A SICKLE SETS'); yield from h.stand(3); keys.tap('heavy'); yield from b_heavy_(h, l); yield from h.away(); seek(h, a, b, e, gap=24, speed=.9)
        keys.say('THREE BLOWS, AND IT IS FULL'); [keys.tap('light')]; yield from b1(h, l); keys.tap('light'); yield from b2(h, l); keys.tap('light'); yield from b3(h, l); keys.say(pick(l, 'THE FULL ONE GOES DOWN WITH IT', 'THE FULL ONE GOES DOWN WITH IT', 'INTO THE STANDING MOON, IT DRIVES ON')); keys.tap('heavy'); yield from b_heavy_(h, l); a.wreck(1.4, 10, 1) if not a.hidden else None; yield from h.away()
        keys.say('HELD, IT RISES FULL'); keys.press('heavy', 2); yield from b_heavy_(h, l, 22); [f.wreck(1.4, 10, 1) for f in (b, e)]; yield from h.away(); keys.say(); yield from h.stand(16)
    return reel(c, go())
def b_big(level):
    l = level; c = Sky(ground='heath'); h = Hero(c, 46, 62, l); h.weapon = Moon(l); a = Mob(c, 108, 62, 'banger'); seek(h, a, gap=27, speed=.7)
    def go():
        keys.say('HE STAYS, THE BIG ONE COMES'); yield from h.stand(18); keys.tap('light'); yield from b1(h, l); keys.tap('light'); yield from b2(h, l); keys.say('THE COLD MAKES ITS BLOW LATE'); swings(a, h, 2, 2.2); keys.tap('light'); yield from b3(h, l); yield from h.away(); b_wane(h); keys.stick(-1); yield from h.roll(-34, 12); keys.stick(); h.dir = 'right'; yield from h.stand(8)
        seek(h, a, gap=27, speed=.9); keys.say('HELD, IT RISES FULL BEHIND IT'); keys.press('heavy', 2); yield from b_heavy_(h, l, 30); a.wreck(1.6, 14, .8); yield from h.away(); keys.say(); yield from h.stand(34)
    return reel(c, go())
def b_fight(level):
    l = level; c = Sky(ground='wheat'); h = Hero(c, 20, 64, l); h.weapon = Moon(l); a = Mob(c, 100, 64, 'crab'); b = Mob(c, 122, 60, 'imp'); g_ = Mob(c, 214, 64, 'banger'); d = Mob(c, -36, 66, 'wolf', dir='right'); seek(h, a, b, gap=22, speed=.5)
    def go():
        yield from h.stand(2); keys.stick(1); yield from h.go(28, run=True); keys.stick(); keys.say('SICKLE, HALF, FULL'); keys.tap('light'); yield from b1(h, l); keys.tap('light'); yield from b2(h, l); keys.tap('light'); yield from b3(h, l)
        keys.say('HE DRIVES THE MOON THROUGH THEM'); keys.tap('heavy'); yield from b_heavy_(h, l); [f.wreck(1.5, 10, 1) for f in (a, b)]; yield from h.away(); seek(h, d, gap=17, speed=3.8); yield from h.stand(1); keys.say('A SICKLE, THEN HE IS STRUCK FROM BEHIND'); keys.tap('light'); yield from b1(h, l); lunge(d, h, 3); yield from h.away(); yield from h.stand(2); b_wane(h); keys.say('MOVED OFF HIS PLACE, THE MOON IS GONE'); h.dir = 'left'; yield from staggers(h, 5); h.x = min(h.x, 82)
        seek(h, g_, gap=27, speed=2.2); keys.press('light', 1); yield from b3(h, l, 6); d.wreck(1.5, 10, -1); yield from h.away(); b_wane(h); h.dir = 'right'; keys.say('HELD TO THE FULL, IT GOES DOWN ON IT'); keys.press('heavy', 2); yield from b_heavy_(h, l, 16); g_.wreck(1.6, 13, .8); yield from h.away(); keys.say(); yield from h.stand(15)
    return reel(c, go(), 232)
# ---- c: ebb and flood. one picture for all of it: a bank of mist across his way, seen from above, low for the tide, high for the breaker
def heads(D, r0, r1, sd):                           # heads of foam side by side, no two alike: middle, radius, when it falls (0 to 1), how far ahead it hangs
    r = random.Random(sd); out = []; m = -D + r0 * .6
    while m < D - r0 * .4: q = r.uniform(r0, r1) * (1.15 - .75 * abs(m / D) ** 1.6); out.append((m, q, r.random(), r.uniform(-1, 1))); m += q * r.uniform(1, 1.35)
    return out
def lump(out, x, y, gy, r, flat, ramp, sd, t=0):    # one head: round, torn, lit from above, it boils
    R = math.ceil(r) + 1
    for i in range(-R, R + 1):
        for j in range(-R, R + 1):
            if math.hypot(i, j / flat) / r + (soft(i + sd * 7, j * 1.4 + t * .4, sd) - .5) * .6 > 1: continue
            q = (j / flat * .85 + i * .3) / r + (soft(i * .9 + sd, j * .9 + t * .5, 5) - .5) * .45; out.append((gy, round(x) + i, round(y) + j, ramp[0] if q < .1 else ramp[1] if q < .55 else ramp[2]))
def sickle(r, d):                                   # the crescent of level 3 as it rides on the crest, tilted, its back the way it rolls
    dx, dy = d; px = {}
    for x in range(-r, r + 1):
        for y in range(-r, r + 1):
            u, w = (x * dx, y) if dx else (y * dy / .8, x); u, w = u * .94 - w * .34, w * .94 + u * .34; e = math.hypot(u, w); g = math.hypot(u + r * .46, w) - r * .95
            if e <= r and g > 0: px[x, y] = 'W' if e > r - 2.6 else 'y' if e > r - 4.6 else 'b' if g > 2 else 'n'
    return px
def surf(d, D, H, l, ph, t=0, rider=False, sd=3):
    """the tide from above: a bank of mist across the way, D to each side, H high; d the way it rolls. ph 0 to 1 it rises, to 2 its crest falls over head
    by head, each at its own time, to 3 it lies down. gives {(x, y): (letter, y on the ground)}, all facings from the one bank"""
    dx, dy = d; out = []; up = min(1, ph) ** .7; lie = min(1, max(0, ph - 2)); sink = 1 - .3 * min(1, max(0, ph - 1.3) / .7) - .62 * lie; r0, r1 = 2.2 + H * .1, 3 + H * .16; H = H * up * sink; back, face, deep = pick(l, 'Wyy', 'yyb', 'ybn'), pick(l, 'b', 'b', 'n'), pick(l, 'b', 'n', 'n')
    def spot(w): n = w / D; end = max(0, 1 - abs(n) ** (2 if dx else 3.5)) ** .75; return H * end * (.86 + .14 * math.sin(n * 5 + 1 + t * .35)), -D * (.5 if dx else .16) * n * n + (2.2 if dx else 3) * math.sin(w * .16 + sd + t * .06), (5 + H * .5) * (.55 + .45 * end), (2 + H * .5) * end + .5
    def pt(u, w, z): gy = w if dx else u * dy * .8; return (u * dx if dx else w), gy - z, gy
    for w2 in range(-2 * D, 2 * D + 1):
        w = w2 / 2; h, c0, B, F = spot(w)
        def at(u, z, c, near=0, hard=True): x, y, gy = pt(u, w, z); out.append((gy + near, round(x), round(y), c, hard))
        for i in range(math.ceil(B * 4)):
            s = i / 4 / B; u = c0 - B + i / 4; g = soft(w * .5 + 2 * math.sin(u * .5), u * 1.2 - t * .3, sd + 2) if dy >= 0 else soft(w * .9 + math.sin(u * .4), u * .35 - t * .4, sd + 2) * (1.25 - .5 * s)
            if s < .5 and soft(w * .9, u * .25 - t * .2, sd + 6) > .22 + s * 1.7: continue
            at(u, h * (s * s * (3 - 2 * s)), back[0] if g > .78 or s > .93 else back[1] if g > .52 else back[2], 0, s > .55)
        for i in range(math.ceil(F * 4) + 1): s = i / 4 / F; at(c0 + i / 4, h * max(0, 1 - s) ** 1.3, face if s < .35 else deep if s < .85 or l < 3 else 'p', .2)
    for i, (m, r, k, o) in enumerate(heads(D, r0 * .72, r1 * .72, sd + 5)):           # foam at its foot
        h, c0, B, F = spot(m); x, y, gy = pt(c0 + F + o + math.sin(t * .5 + i * 2), m, 0); lump(out, x, y, gy + 1, r * (.5 + .5 * up) * (1 - .4 * lie), .75, 'Wyb', i + 3, t)
    for i, (m, r, k, o) in enumerate(heads(D, r0, r1, sd)):                           # its crest leans, tips, falls and tears a veil down with it
        h, c0, B, F = spot(m); q = EASE['into'](min(1, max(0, (ph - 1 - k * .5) / .5))); r = r * (.45 + .55 * up) * (1 - .3 * lie); lean = o * 1.4 + 1
        for j in range(4 if q > .1 else 0): p = q * j / 4; X, Y, G = pt(c0 + lean * p + (F + 2) * p, m + (soft(j * 3, i, 7) - .5) * 4, h * (1 - p * p)); lump(out, X, Y, G + 1, r * (.45 + .1 * j) * (1 - lie * .5), .9, 'Wyy' if j else 'Wyb', i + 20 + j, t)
        x, y, gy = pt(c0 + lean + (F + 2) * q, m, h * (1 - q * q)); lump(out, x, y, gy + 1.5, r * (1 + .2 * q), 1 - .3 * q, 'Wyb', i + 11, t)
    if rider and .4 < ph < 2.5: h, c0, B, F = spot(0); q = EASE['into'](min(1, max(0, ph - 1.2) / .8)); x, y, gy = pt(c0 + 3 + (F + 4) * q, 0, h * (1 - .85 * q) + 2); out += [(gy + D, round(x) + a, round(y) + b, v) for (a, b), v in ink(sickle(round(D * .62 * min(1, up + .1)), d)).items()]
    px = {}
    for gy, x, y, c, *hard in sorted(out, key=lambda q: q[0]): px[x, y] = (c, gy, *hard)
    for p, (c, gy, *hard) in list(px.items()):
        if l > 1 and c == 'n' and noise2(*p, sd) > .965: px[p] = ('W', gy, *hard)
        for a, b in ((1, 0), (0, 1)):               # rounding leaves holes
            q = p[0] + a, p[1] + b
            if q not in px and sum((q[0] + i, q[1] + j) in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 2: px[q] = (c, gy)
    return px
def wash(d, D, H, l, ph, t=0, sd=3, S=None):                # the low tide: a torn sheet that slides over the grass, its lip a scalloped line of foam that stands up a little
    dx, dy = d; out = []; up = min(1, ph); lie = min(1, max(0, ph - 2)); S = (S or pick(l, 15, 21, 28)) * (.3 + .7 * up) * (1 - .35 * lie); A = heads(D, 3.5, 6.5, sd)
    for w2 in range(-2 * D, 2 * D + 1):
        w = w2 / 2; n = w / D; m, r, _, o = min(A, key=lambda q: abs(w - q[0]) / q[1]); e = max(0, 1 - ((w - m) / r) ** 2) ** .5; end = max(0, 1 - abs(n) ** 3) ** .5; c0 = -D * (.5 if dx else .25) * n * n + e * 2.6 + o; L = S * end * (.55 + .7 * soft(w * .6, 3, sd)); z0 = H * end * (.35 + .65 * e) * up * (1 - lie)
        for i in range(math.ceil(L * 2)):
            v = i / 2; q = v / max(1, L); u = c0 - v; g = soft(w * .8, u * .9 + t * .3, sd + 1)
            if g < q * .8 - .1 + lie * .55: continue
            z = z0 * max(0, 1 - v / 5); gy = w if dx else u * dy * .8; c = 'W' if v < 1.6 + 1.6 * e or g > .82 else 'y' if v < 5 or g > .55 or l == 1 and g > .35 else 'b'; out.append((gy, round(u * dx if dx else w), round(gy - z), c))
            if z > 1 and v < 2: [out.append((gy - .5, round(u * dx if dx else w), round(gy - z + j), 'b' if l < 3 else 'n')) for j in range(1, math.ceil(z) + 1)]
    px = {}
    for gy, x, y, c in sorted(out, key=lambda q: q[0]): px[x, y] = (c, gy)
    return px
def bank_(sc, q, x, y, edge=True):                  # laid in bands by the ground it stands on, so who wades in it stands in it
    for (a, b), (c, gy, *hard) in list(q.items()) if edge else ():
        for n in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)) if hard != [False] else (): q.setdefault(n, ('k', gy))
    B = {}
    for (a, b), (c, gy, *_) in q.items(): g = math.floor(gy / 4) * 4; B.setdefault(g, {})[a, b - g] = c
    for g, px in B.items(): sc.put(Cell(px, True), x, y + g, shadow=False, z=1)
class Tide:
    """a bank that runs from u0 to u1 ahead of him in n frames, way -1 in, 1 out; before it stands thin streaks are combed towards where it goes, behind it
    the mist is dragged along. what it meets rides on it: a small one all the way, a big one hardly. fall: frames its crest takes to fall over, 0: a low one"""
    def __init__(s, h, u0, u1, n, D, H, l, way, fall=0, rise=4, long=40, rider=False, carry=999, hit=None, end=None, life=9, sd=3, S=None):
        D = D if dirv(h)[0] else round(D * 1.28); s.__dict__.update(h=h, c=h.c, u0=u0, u1=u1, n=n, D=D, H=H, l=l, way=way, fall=fall, rise=rise, L=long, rider=rider, carry=carry, hit=hit, end=end, life=life, sd=sd, S_=S, k=0, x=h.x, y=h.y + 2 * (not dirv(h)[1]), dir=h.dir, f=h.f, U=u0, on={}, done=set()); r = rnd
        s.S = [(w + r.uniform(-1, 1), r.uniform(-3, 2.5), r.uniform(.4, 1) * long * (1 - .45 * abs(w) / (D + 1)), r.random() * 6, r.choice((0, 1, 1, 2))) for w in range(-D, D + 1, 3)]; cue(s.c, 'wave-rises' if fall else 'mist-runs-in' if way < 0 else 'mist-runs-out'); s.c.low.append(s.flat); s.c.fx.append(s.draw); s.rank()
    def rank(s):                                    # drawn in they come to lie one behind the other, a blow's length from him, never on him
        q = sorted((along(s, f)[0], i, f) for i, f in enumerate(s.c.foes) if not f.hidden and along(s, f)[0] > 0); s.stop = {f: 21 + 18 * i for i, (_, _, f) in enumerate(q)}
    def head(s, w): return s.U + s.way * -s.D * (.5 if dirv(s)[0] else .2) * (w / s.D) ** 2
    def flat(s, sc):                                # the combed streaks: they lie on the ground, the first thing seen and the last
        k = s.k; die = max(0, k - s.n) / (s.life + 8); px = {}; q_ = 1 if dirv(s)[0] else .7
        if die >= 1: return False
        for w, off, L, sd, fat in s.S:
            a0 = s.head(w); L = min(L * q_, abs(s.U - s.u0) + 4 + k) * (1 - .6 * die)
            for i in range(round(L)):
                q = i / max(1, L); a = a0 - (i + 2 + 26 * die * (sd / 6)) * s.way * (1 if k > 1 else .4)
                if a < 7 or soft(a * .35 + sd * 9, w, 9) < q * .7 + die * .9 - .1: continue
                b = w * (1 + .05 * q) + math.sin(a * .12 + sd) * 1.5
                for o in range(fat + (q < .3)): X, Y = proj(s, a, b + o); px[round(X), round(Y)] = 'W' if o == 0 and q < .45 + .2 * (sd > 4) else 'y' if q < .75 or s.l == 1 else 'b'
        sc.flat(Cell(px, True), s.x, s.y)
        if k == s.n:                                # the grass keeps its comb: short torn strokes in the ground's own dark tone
            px = {}; e = earth(s.c)
            for w, _, L, sd, fat in s.S[::2]:
                for i in range(round(L * .3)): X, Y = proj(s, s.U - i * s.way, w + math.sin(i * .2 + sd)); soft(i, w, 4) > .35 and px.__setitem__((round(X), round(Y)), e)
            s.c.mark(s.x, s.y, px, 40)
    def draw(s, sc):
        s.k += 1; k = s.k; dx, dy = dirv(s); T = s.rise + (s.n - s.rise - s.fall); U = lerp(s.u0, s.u1, EASE['both' if not s.fall else 'line'](min(1, k / s.n)) if not s.fall else 1 - (1 - min(1, k / s.n)) ** 1.35); v = U - s.U; s.U = U
        if s.fall: ph = k / s.rise if k < s.rise else 1 if k < T else 1 + (k - T) / s.fall if k < s.n else 2 + (k - s.n) / s.life
        else: ph = k / s.rise if k < s.rise else 1.0 if k < s.n else 2.0 + (k - s.n) / s.life
        if s.fall and k == T + s.fall // 2: s.breaks(U)
        if ph >= 3: return False
        X, Y = proj(s, U, 0); dd = dx * s.way, dy * s.way
        if not s.fall: bank_(sc, wash(dd, s.D, s.H, s.l, ph, k, s.sd, s.S_), s.x + X, s.y + Y, False)
        else:                                       # the high one drags a sheet behind it, and that is what is left of it: foam that runs on and tears
            f = max(0, k - T) / s.fall; V, W = proj(s, U - 6 + 12 * min(1.3, f), 0); sc.flat(Cell({p: v[0] for p, v in wash(dd, s.D + round(2 * min(1, f)), 0, s.l, ph, k, s.sd, 14 + s.H * (.5 + .7 * min(1, f))).items()}, True), s.x + V, s.y + W)
            if ph < 2.25: bank_(sc, surf(dd, s.D, s.H, s.l, ph, k, s.rider), s.x + X, s.y + Y)
        if k == s.n and s.end: s.end()
        for q in getattr(s.c, 'loose', []) + s.c.foes:              # what lies in its way goes with it
            u, w = along(s, q); foe = q in s.c.foes; big = getattr(q, 'big', False)
            if q.hidden or getattr(q, 'grip', None) or k > s.n or w > s.D * .95 + 2: continue
            if q not in s.on:
                if (u - s.head(w)) * s.way > 5 + abs(v) or (s.head(w) - u) * s.way > (20 if s.fall else 12): continue
                s.on[q] = 0
                if foe and s.way > 0: flooded(q, s.l)
                if s.fall and foe: lands(s.c, q, s.l, 80, vx=0, stun=30, size=1); k > T + s.fall // 2 and s.hit and s.hit(q)
            g = v * (.22 if big else 1)
            if s.way < 0 and foe and u + g < (s.stop.get(q, 21) if not big else 30): g = min(0, (s.stop.get(q, 21) if not big else 30) - u) if u > (s.stop.get(q, 21) if not big else 30) else 0
            if s.way > 0 and not s.fall and u + g > s.u1 + 1 + (s.stop.get(q, 21) - 21) * .4: g = 0
            if s.way < 0 and not foe and u + g < 15 or s.on[q] >= s.carry: g = 0
            s.on[q] += abs(g); q.vx = 0; q.x += g * dx; q.y += g * dy * .8 if hasattr(q, 'stunned') else 0
            if not foe: q.t += abs(g) * .25; q.up = min(4, abs(g))
            if foe:
                q.stunned = max(q.stunned, 9); q.vy = 0
                if not big: q.lean = .25 * s.way * -(dx or 1) * q.f * min(1, abs(g) / 3)
        for q in s.on:
            if k == s.n and hasattr(q, 'lean'): q.lean = 0
    def breaks(s, U):                               # the crest comes down: deep, then white
        c = s.c; dx, dy = dirv(s); cue(c, 'wave-breaks'); c.jolt = pick(s.l, 2, 4, 6)
        for w in range(-s.D + 4, s.D - 3, pick(s.l, 9, 7, 6)): X, Y = proj(s, U + 6 + rnd.uniform(0, 6), w); c.spray(s.x + X, s.y + Y, 3, pick(s.l, 1, 2, 2), 2.1, 0 if dx > 0 else 180 if dx < 0 else 90, 110, 'WWyb', life=20, shape='flake')
        [s.hit(f) for f in s.on if s.hit and hasattr(f, 'stunned') and not f.hidden]
class Pot:                                          # what lies about and goes with the tide; it breaks on whom it meets
    def __init__(s, c, x, y, what='pot'): s.c, s.x, s.y, s.vx, s.hidden, s.px, s.t, s.up, s.big = c, x, y, 0, False, prop(what), 0, 0, False; c.loose = getattr(c, 'loose', []) + [s]; c.low.append(s.draw)
    def draw(s, sc):
        if s.hidden: return False
        sc.put(Cell(rot(s.px, math.sin(s.t) * min(26, s.up * 9)).px), s.x, s.y, lift=min(3, s.up)); s.up *= .7
    def smash(s):
        s.hidden = True
        for q, mx, my in parts(s.px, 6): s.c.pieces.append(Piece(q, s.x + mx, s.y + rnd.uniform(-2, 3), -my, mx * .15 + .5, 0, rnd.uniform(1, 2), spin=.15, rest=12))
def gone(f, way=1, n=7):                            # a foe breaks: a few parts thrown on with the water, gone within the second
    if not f.hidden: c = f.c; f.lean = 0; m = len(c.pieces); shatter(c, f, n, .9, None, 1.5, 8, 3, way); [q.__dict__.update(g=.42, bounce=0) for q in c.pieces[m:]]; c.burst('ember', f.x, f.y, f.high, 8, 2, lift=1.4, life=16); c.spray(f.x, f.y + 1, f.high, 8, 2.2, 90, 160, 'WWyb', life=18)
def c_d(l): return pick(l, 13, 19, 25)              # how wide it lies across his way, to each side
def c_h(l): return pick(l, 3, 5, 8)
def c_far(h, l): return pick(l, 56, 66, 74) * (1 if dirv(h)[0] else .54)
def c1(h, l):                                       # ebb: a long low draw back to him, and all comes along
    def hit(): Tide(h, c_far(h, l), 13, 13, c_d(l), c_h(l), l, -1, long=pick(l, 26, 40, 52))
    yield from blow(h, 'reap', 6, -24, 168, pick(l, 21, 30, 40), pick(l, 6, 9, 13), .5, strike=3, hold=3, rec=8 if dirv(h)[0] else 5, go=-2, creep=4, hit=hit, rest=150, end=2)
def c2(h, l, end=None):                             # flood: out, and all goes with it
    def hit(): Tide(h, 14, c_far(h, l) - 4, 12, c_d(l), c_h(l) + 1, l, 1, rise=2, long=pick(l, 26, 40, 52), end=end); [(lands(h.c, f, l, -10, vx=.5 * h.f, size=1), flooded(f, l)) for f in reachable(h, pick(l, 26, 34, 44))]
    yield from blow(h, 'back', 6, 172, -40, pick(l, 21, 30, 40), pick(l, 6, 9, 13), .55, strike=2, hold=3, rec=7 if dirv(h)[0] else 5, go=5, side=-1, hit=hit, end=2)
def breaker(h, u, run, D, H, l, n=22, fall=9, rise=4, hit=None, rider=False, home=False):       # the third blow and the heavy: the bank stands up, runs, falls over. home: level 3, it comes back
    k = 1 if dirv(h)[0] else .58; u = u if k == 1 else u * .9
    def back(): later(h.c, 6, lambda: Tide(h, u + run * k + 6, 15, 19, D + 3, 9, l, -1, rise=6, long=60, life=14, sd=8, S=44))
    if k < 1: run, n, fall, H = run * .56, round(n * .7), round(fall * .8), H * (1 if dirv(h)[1] > 0 else .8)
    Tide(h, u, u + run * k, n, D, H, l, 1, fall=fall, rise=rise, long=pick(l, 24, 36, 50), rider=rider, hit=hit, end=back if home else None, life=12)
def c3(h, l, held=0, hit=None, home=False):
    c = h.c
    if held:
        yield from h.play(Beat('reap', 0, 6, ang=150, how='both', go=-2)); h.weapon.side = 1
        for i in range(held):
            if i % 11 == 0 and i < held - 6: Tide(h, c_far(h, l) - 14 * (i // 11), 13, 13, c_d(l), c_h(l), l, -1, long=pick(l, 26, 40, 52), carry=9, sd=3 + i)
            h.ang = 150 + 14 * i / held + math.sin(i * .8) * 2; h.tremble = i > held - 7; h.x -= .1 * h.f; yield
        h.tremble = 0; keys.stage(1); keys.let('light')
    def blow_(): breaker(h, pick(l, 20, 22, 24), (pick(l, 46, 52, 54) if not held else pick(l, 34, 36, 38)), pick(l, 18, 25, 29), pick(l, 10, 17, 22) + (3 if held else 0), l, n=pick(l, 20, 22, 24), hit=hit, home=home); c.jolt = 2
    yield from blow(h, 'back_cut', 3 if held else 7, 150, -30, pick(l, 21, 28, 34), pick(l, 5, 7, 9), .6, strike=3, hold=6, rec=7, go=5, side=-1, hit=blow_, hand=(8, 2), end=1)
def c_heavy_(h, l, charge=0, hit=None):
    c = h.c
    if charge:
        yield from h.play(Beat('cleave', 0, 7, ang=-120, how='both')); keys.say('A LONG EBB DRAGS THEM IN')
        def grow(i):
            if i % 10 == 0 and i < charge - 12: Tide(h, 116 - i * .9, 13 + i * .3, 15, c_d(l) + 2, c_h(l) + 1, l, -1, long=pick(l, 34, 50, 64), carry=23, sd=3 + i)
            if i == charge * 2 // 5: keys.stage(1)
            if i == charge - 8: keys.stage(2); keys.say('IT HOLDS ITS BREATH')
        yield from hangs(h, charge, -140, grow); keys.let('heavy'); keys.say('AND THE TIDE COMES')
    def slam():
        c.jolt = pick(l, 3, 5, 6); c.stop = pick(l, 2, 3, 3); q = bool(charge); breaker(h, pick(l, 20, 23, 26), pick(l, 44, 54, 62) + 14 * q, pick(l, 21, 28, 33) + 2 * q, pick(l, 12, 20, 27) + pick(l, 2, 4, 5) * q, l, n=pick(l, 22, 25, 28) + 4 * q, fall=10, rise=5, hit=hit, rider=l == 3); c.crack(h.x + 24 * h.f, h.y + 4, pick(l, 18, 28, 42), l)
    yield from cleave(h, l, pick(l, 24, 33, 42), pick(l, 8, 12, 17), slam, wind=2 if charge else 7, hang=5 if charge else 4, rest=pick(l, 14, 18, 22), up=14 if charge else 11, go=4)
def c_light(level):
    l = level; c = Sky(); h = Hero(c, 70, 58, l); h.weapon = Moon(l); a = Mob(c, 138, 57, 'crab'); d = Mob(c, -16, 59, 'imp', dir='right'); seek(h, a, speed=.3); d.way = None; l > 1 and Pot(c, 126, 70)
    def go():
        keys.say('EBB, IT ALL COMES TO HIM'); yield from h.stand(12); keys.tap('light'); yield from c1(h, l); keys.say('FLOOD, IT ALL GOES OUT'); keys.tap('light'); yield from c2(h, l); a.way = None; keys.say('AND THE WAVE BREAKS'); keys.tap('light'); yield from c3(h, l, hit=None if l == 3 else gone, home=l == 3); yield from h.away()
        if l == 3: keys.say('IT COMES HOME AND BRINGS IT ALONG'); yield from h.stand(29); keys.say('OUT AGAIN'); keys.tap('light'); yield from c2(h, l, end=lambda: gone(a)); yield from h.away()
        else: yield from h.stand(16)
        d.x = -10; d.speed = 2; d.way = lambda: (h.x - 50, 59); yield from h.stand(4); h.dir = 'left'; yield from h.stand(3)
        keys.say('HELD, THE MIST KEEPS RUNNING IN'); keys.press('light', 1); yield from c3(h, l, 28, hit=lambda f: gone(f, -1)); yield from h.away(); keys.say(); yield from h.stand(22)
    return reel(c, go())
def c_heavy(level):
    l = level; c = Sky(); h = Hero(c, 36, 58, l); h.weapon = Moon(l); a = Mob(c, 92, 57, 'crab'); b = Mob(c, 186, 50, 'imp'); e = Mob(c, 204, 67, 'crab'); seek(h, a, speed=.3); b.way = e.way = None; l > 1 and Pot(c, 104, 70)
    def go():
        keys.say('EBB BRINGS IT IN'); yield from h.stand(10); keys.tap('light'); yield from c1(h, l); keys.say('THE CLEAVE STARTS THE WAVE'); keys.tap('heavy'); yield from c_heavy_(h, l, hit=gone); yield from h.away(); b.speed = e.speed = 2.6; b.way = lambda: (116, 50); e.way = lambda: (142, 67); yield from h.stand(12)
        keys.press('heavy', 2); yield from c_heavy_(h, l, 38, hit=gone); yield from h.away(); keys.say(); yield from h.stand(20)
    return reel(c, go())
def c_slow(level):                                  # one foe, in and out, then he only walks backwards: how fast it comes after him
    l = level; c = Sky(); h = Hero(c, 74, 58, l); h.weapon = Moon(l); a = Mob(c, 122, 57, 'wolf'); a.speed = .5; a.way = lambda: (h.x + 24, 57)
    def go():
        keys.say('OUT WITH THE FLOOD'); yield from h.stand(6); keys.tap('light'); yield from c1(h, l); keys.tap('light'); yield from c2(h, l); yield from h.away()
        full = getattr(a, 'speed0', a.speed); a.speed0 = 1.7; a.speed = 1.7 * (1 - .25 * (l - 1)); a.way = lambda: (h.x + 23, 57)
        keys.say(pick(l, 'NOT SLOWED: IT HAS HIM', 'SLOWED ONCE', 'SLOWED TWICE')); keys.stick(-1); yield from h.go(-34); keys.stick(); h.dir = 'right'; yield from h.stand(50)
        keys.say(); a.way = None; yield from h.stand(16)
    return reel(c, go(), 150)
def c_big(level):
    l = level; c = Sky(ground='sand'); h = Hero(c, 46, 58, l); h.weapon = Moon(l); a = Mob(c, 112, 58, 'banger'); seek(h, a, gap=30, speed=.5); Pot(c, 92, 72); Pot(c, 104, 46)
    def go():
        keys.say('THE MIST PARTS ROUND A BIG ONE'); yield from h.stand(14); keys.tap('light'); yield from c1(h, l); keys.say('BUT POTS DO NOT STAND'); keys.tap('light'); yield from c2(h, l); keys.tap('light'); yield from c3(h, l); yield from h.away(); swings(a, h, 6, 1.8); keys.say('SLOWED, ITS BLOW COMES LATE'); yield from h.stand(4); keys.stick(-1); yield from h.roll(-22, 12); keys.stick(); h.dir = 'right'; yield from h.stand(8)
        keys.press('heavy', 2); yield from c_heavy_(h, l, 30, hit=lambda f: later(c, 5, lambda: gone(f, 1, 12))); yield from h.away(); keys.say(); yield from h.stand(18)
    return reel(c, go())
def c_fight(level):
    l = level; c = Sky(ground='beach'); h = Hero(c, 20, 58, l); h.weapon = Moon(l); a = Mob(c, 112, 52, 'crab'); b = Mob(c, 134, 64, 'imp'); g_ = Mob(c, 214, 58, 'banger'); e = Mob(c, 236, 66, 'crab'); d = Mob(c, -40, 60, 'crab', dir='right'); seek(h, a, b, speed=.4); d.way = e.way = g_.way = None; Pot(c, 104, 71); Pot(c, 122, 44)
    def go():
        yield from h.stand(6); keys.stick(1); yield from h.go(28, run=True); keys.stick(); keys.say('IN'); keys.tap('light'); yield from c1(h, l); keys.say('OUT'); keys.tap('light'); yield from c2(h, l); a.way = b.way = None; seek(h, d, gap=20, speed=3); keys.say('AND OVER THEM'); keys.tap('light'); yield from c3(h, l, hit=gone); yield from h.away(); yield from h.stand(5); lunge(d, h, 5); yield from h.stand(8); keys.say('STRUCK FROM BEHIND'); h.dir = 'left'; yield from staggers(h, 7)
        keys.say('SO THAT ONE GOES OUT TOO'); keys.tap('light'); yield from c2(h, l, end=lambda: gone(d, -1)); yield from h.away(); h.dir = 'right'; g_.speed = e.speed = 2; g_.way = lambda: (128, 57); e.way = lambda: (152, 68); yield from h.stand(5)
        keys.press('heavy', 2); yield from c_heavy_(h, l, 34, hit=lambda f: gone(f, 1, 12 if f.big else 7)); yield from h.away(); keys.say(); yield from h.stand(18)
    return reel(c, go(), 232)
def updown(S, foe='crab', words=('LOOKING UP', 'LOOKING DOWN'), y=60):         # the light chain of a set looking up, a step, the same looking down
    def film(level):
        l = level; c = Sky(); h = Hero(c, 84, y, l, dir='up'); h.weapon = Moon(l); a = Mob(c, 84, y - 27, foe); d = Mob(c, 90, 116, foe); a.way = lambda: (h.x, h.y - 25); d.way = None; a.speed = d.speed = .5
        def go():
            keys.say(words[0]); yield from h.stand(6)
            for f in S: keys.tap('light'); yield from f(h, l)
            a.wreck(1.4, 10, 0); yield from h.away(); getattr(h, 'moon', None) and b_wane(h); d.way = lambda: (h.x, h.y + 25); d.speed = 1.3; yield from h.stand(3); keys.stick(1); h.dir = 'right'; yield from h.go(6); keys.stick(0, 1); h.dir = 'down'; keys.say(words[1]); yield from h.stand(3); keys.stick()
            for f in S: keys.tap('light'); yield from f(h, l)
            d.wreck(1.4, 10, 0); yield from h.away(); keys.say(); yield from h.stand(14)
        return reel(c, go(), 150)
    return film
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_slow=c_slow, c_big=c_big, c_fight=c_fight, a_updown=updown((a1, a2, a3)), b_updown=updown((b1, b2, b3)), c_updown=updown((c1, c2, lambda h, l: c3(h, l, hit=lambda f: gone(f, 0))))); LEVELS = dict(a_updown=(2,), b_updown=(2,), c_updown=(2,), a_big=(2,), a_fight=(3,), b_big=(2,), b_fight=(3,), c_big=(2,), c_fight=(3,))
