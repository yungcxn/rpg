# reach_held.py: the Shepherd's Reach, The Flock, its held heavy made anew (the user 2026-12-26): four rounds bare, each higher and
# faster, the last blow lays the crook on a foe, and that hit alone brings the flock. all else is reach.py's, read only
import reach as R
from reach import *
rnd = R.rnd
FR = ((26, 29, 32, 35), (28, 32, 36, 39), (35, 38, 42, 45))      # px from fist to point, round by round
RISE = (-1, 4, 9, 14)                               # px the point rides over the fist
def ease_(t): t = max(0, min(1, t)); return t * t * (3 - 2 * t)
class Staff(Pole):                                  # the same pole; while he turns with it, it passes behind his head, never over his face
    def draw(s, h, at, ang, part=0):
        q = super().draw(h, at, ang, part)
        if h.yaw is None: return q
        head = {p for p in h.px() if p[1] < -7}; return {(x, y): v for (x, y), v in q.items() if (round(x), round(y)) not in head}
class Land(R.Land):                                 # what the herd tears up lies only a moment, or the meadow stays strewn
    herd = ()
    def grit(s, *a, **k): s.herd and k.__setitem__('rest', 3); super().grit(*a, **k)
class Shep(R.Shep):
    yaw = None
    def __init__(s, c, x, y, l, dir='right'): super().__init__(c, x, y, l, dir); w = Staff(l); w.front = w.want = s.weapon.front; s.weapon = w
# ---- the four rounds
class Coil:
    """the smear of the rounds: half a turn of the level's own stuff, tilted up with the pole, wider each round. torn: 2 ends in sparks of brass, 3 carries the ribbon"""
    def __init__(s, h, l): s.h, s.l, s.t, s.out, s.sd, s.on, s.y0 = h, l, 0, 0, rnd.randrange(99), True, h.yaw; h.c.fx.append(s.draw)
    def draw(s, sc):
        h, l = s.h, s.l
        if not s.on: s.out += 1
        else: s.yaw, s.R, s.x, s.y, s.up, s.rise, s.q = h.yaw, h.weapon.reach + 5, h.x, h.y, h.lift, h.rise, h.round_
        if s.out > 4: return False
        fr, bk = {}, {}; span = min(pick(l, 125, 150, 180) + 14 * s.q, max(12, s.yaw - s.y0 - 6)) * (1 - s.out * .22); w = pick(l, 5, 7.5, 10.5) + .8 * s.q; m_ = round(span * s.R / 36)
        for i in range(m_):
            q = 1 - i / m_; a = rad(s.yaw - (1 - q) * span); sn, cs = math.sin(a), math.cos(a)
            if s.out and soft(i * .4, s.out, s.sd) < s.out * .24: continue
            b = w * q ** 1.1 + .6; b += (noise2(i // 3, s.t // 2, s.sd) - .5) * 3 * q if l == 1 else 0; r0 = s.R - (1 - q) * 4; up = s.rise * (1 - (1 - q) * .3)
            for j in range(round(b * 1.5)):
                e = j / 1.5; r = r0 - e; m = e / b; x, y = round(cs * r), round(sn * r * .55 - up * r / s.R)
                (fr if sn > 0 else bk)[x, y] = ('W' if e < 1.2 else 's' if m < .55 else 'u' if i % 7 < 2 else 'o') if l == 1 else ('W' if e < 1.6 or i % 16 < 2 and m < .8 else 's' if m < .5 else 'o') if l == 2 else ('W' if e < 2.2 else 'y' if m < .42 else 'b' if m < .8 else 'n')
            if l == 3 and i % 14 < 11: r = r0 + 2 + math.sin(i * .16) * 1.6; x, y = round(cs * r), round(sn * r * .55 - up); [(fr if sn > 0 else bk).__setitem__((x, y - o), 'r') for o in (0, 1)]
        s.t += 1
        for px, z in ((fr, 9), (bk, -9)): px and sc.put(Cell({(x * h.f0, y): v for (x, y), v in ink(px).items()}, True), s.x, s.y, lift=7 + s.up, shadow=False, z=z)
        if s.on and s.t % 2 == 0:                   # low it tears turf, high it only lifts dust and dry grass
            a = rad(s.yaw); r = s.R - 3; X, Y = s.x + math.cos(a) * r * h.f0, s.y + math.sin(a) * r * .55; c = h.c
            if s.q < 2: c.turf(X, Y, 1, 1.8, 90, 70); c.mark(X, Y, {(i, (i // 3) % 2 + j): earth(c) if j == 0 else 'g' for i in range(-3, 4) for j in (0, 1) if noise2(i, j, s.t) > .25}, 30)
            else: c.grit(X, Y, 1, math.cos(a) * 1.1 * h.f0, 1.2 + .5 * s.q, earth(c) * 2 + pick(l, 's', 'o', 'n'), 22, vy=math.sin(a) * .5, g=.1, shape='leaf')
def yawed(h, front):                                # body, hands and pole in one turn round him
    a = rad(h.yaw); sn, cs = math.sin(a), math.cos(a); p = h.weapon; p.front = p.want = front; r = max(1, front); vy = .55 * sn - h.rise / r
    h.act, h.i = 'spin', round(h.yaw / 90) % 4; h.own = (6 * cs, -7 + 2.5 * sn - min(2, h.rise * .12)); h.ang = math.degrees(math.atan2(vy, cs)); p.k = math.hypot(vy, cs); h.reel = sn < -.15
def knock(h, f, r, to, n=4):                        # a round's knock: thrown one step out, it lands, shakes itself and comes at him again, till the next round finds it
    f.tok = tok = getattr(f, 'tok', 0) + 1; fx, fy = (f.x - h.x) * h.f0, (f.y - h.y) / .55; g, m = math.atan2(fy, fx), math.hypot(fx, fy); x, y = h.x, h.y; c = h.c; s_ = 1 if f.x > h.x else -1; f.grip = True; back = r < 3 or not to[2]; f.speed = min(f.speed, .9)
    def put(q, b): f.x, f.y = x + math.cos(b) * q * h.f0, y + math.sin(b) * q * .55
    def go():
        for i in range(n):
            if f.tok != tok: return
            t = EASE['out']((i + 1) / n); put(lerp(m, to[0], t), g + to[1] * t); f.lift = 7 * math.sin(math.pi * t); f.lean = (.42, .34, .2, .08)[min(i, 3)] * s_; f.stunned = 6; yield
        f.lift = 0; c.dust(f.x, f.y, 4, s_); c.turf(f.x, f.y + 1, 1, 1.4)
        for i in range(5 if back else 0):
            if f.tok != tok: return
            f.stunned = 0; f.steps += 3; f.dir = 'left' if s_ > 0 else 'right'; f.lean = -.12 * s_; put(to[0] - 1.6 * (i + 1), g + to[1]); yield
        if f.tok == tok: f.grip = None; f.lean = 0; r == 3 and setattr(f, 'way', lambda: creep(h, f))
    c.go(go())
def creep(h, f):                                    # after the last round they come at him again, a step at a time, and stop a pole's length off
    fx, fy = f.x - h.x, (f.y - h.y) / .55; m = math.hypot(fx, fy); return None if m < 40 else (f.x - fx / m * 9, f.y - fy / m * 5)
def sways(f, s_):                                   # a big one is not thrown, it reels
    f.tok = tok = getattr(f, 'tok', 0) + 1
    def go():
        for q in (.16, .24, .2, .1, -.02, -.08, -.04, 0):
            if f.tok != tok: return
            f.lean = q * s_; yield
    f.c.go(go())
def ahead_(h, slack=48):                            # who stands before him and will take the last blow
    b = h.b0; L = [(abs((math.degrees(math.atan2((f.y - h.y) / .55, (f.x - h.x) * h.f0)) - b + 180) % 360 - 180), f) for f in h.c.foes if not f.hidden and math.hypot(f.x - h.x, (f.y - h.y) / .55) < 62]; L = [q for q in L if q[0] < slack]
    return min(L, key=lambda q: q[0])[1] if L else None
def rounds(h, l, ns, last):
    """four whole turns from behind him to behind him, each higher and faster. who is met goes one step out. last: how far off the one before him ends up"""
    p = h.weapon; c = h.c; F = FR[l - 1]; h.carry = False; h.held = True; h.dir_ = h.dir; h.f0 = h.f if flat_(h) else 1; b0 = base(h) if flat_(h) else {'up': -90, 'down': 90}[h.dir]; h.dir = 'right' if h.f0 > 0 else 'left'; h.b0 = b0
    h.yaw = b0 - 180; h.rise = RISE[0]; h.round_ = 0; p.turn = -1; p.two = False; h.leaning = 0; h.coil = Coil(h, l); main = None; y0 = h.yaw
    for r, n in enumerate(ns):
        cue(c, f'round-{r + 1}'); h.round_ = r
        for i in range(n):
            was = h.yaw; t = (i + 1) / n; h.yaw = y0 + 360 * (r + (t if r or n < 8 else t ** 1.35)); h.rise = lerp(RISE[max(0, r - 1)], RISE[r], min(1, t * 1.6)); h.lift = max(0, r - 2 + t) * 2.5 if r > 1 else 0; yawed(h, lerp(F[max(0, r - 1)], F[r], min(1, t * 1.5)))
            for f in list(c.foes):
                if f.hidden or f.lift > 2: continue
                fx, fy = (f.x - h.x) * h.f0, (f.y - h.y) / .55; m = math.hypot(fx, fy)
                if m > p.reach + 13 + f.w * .3: continue
                lead = math.degrees(math.atan2(f.w * .5 + 4, m)); a_ = was + lead * (r + i > 0); g = math.degrees(math.atan2(fy, fx)); g += 360 * math.ceil((a_ - g) / 360)      # the crook's front edge, not its middle: it is hit on the frame it is touched
                if not a_ <= g < h.yaw + lead: continue
                main = main or (f if f is ahead_(h, 50) else None); d_ = 1 if f.x > h.x else -1; cue(c, 'round-hits-big' if f.big else 'round-hits'); f.hit(0, 0, 0, 40, scrap=False); cutmark(f, l, 20 - 12 * r); c.spray(f.x, f.y + 1, f.high * .5 + 2 * r, 5 + r, 2.2 + .2 * r, 0 if d_ > 0 else 180, 90, pick(l, 'Wsuw', 'Wsso', 'WWyb'), life=18)
                if f.big: f.x += d_ * 1.5; sways(f, d_); continue
                off = ((b0 - g + 180) % 360) - 180; lim = F[min(3, r + 1)] + 11 + f.w * .3; knock(h, f, r, (last, rad(off), True) if f is main and r == 3 else (max(m + 3, min(m + 9, lim)), rad(off / (4 - r)) if f is main else 0, f is main))
            yield
    return main
# ---- the last blow, and what comes out of the bell
def bow(c, x, y, way, l, size=1, far=26, life=13, wait=0):       # a torn bow of dust thrown out of the bell, open to him: a low bank with lumps on its crest, lit on top, that runs out, tears and falls
    st = [-wait]; sd = rnd.randrange(999); e = earth(c); T = (('euw' if c.place == 'heath' else 'Wsu' if e == 'u' else 'Wsu' if l == 2 else 'suw')) + 'w'; w_ = rad(way); H = pick(l, 6, 8.5, 12) * size; half = pick(l, 48, 54, 60); r0 = pick(l, 9, 11, 14) * size; tears = [(rnd.uniform(-.7, -.15), .25), (rnd.uniform(.15, .7), .35)]; tails = [(rnd.uniform(-.85, .85), rnd.uniform(.4, 1.1)) for _ in range(pick(l, 7, 10, 14))]
    def d(sc):
        k = st[0] / life; st[0] += 1
        if k < 0: return
        if k >= 1: return False
        px = {}; r = r0 + far * EASE['out'](k); hh = H * min(1, .5 + k * 3) * (1 - k ** 2 * .8); n = round(half * r / 12)
        for q, m in tails:                          # what it drags after it: torn streaks back to the bell
            a = w_ + rad(half * q); L = (4 + 9 * m * size) * min(1, k * 5) * (1.1 - k)
            for j in range(round(L)): R_ = r - 4 - j * 1.1; R_ > 5 and soft(j + sd, q * 9, 4) > k * .9 and px.__setitem__((round(math.cos(a) * R_), round(math.sin(a) * R_ * .55) - (j < 3)), T[1] if j < L * .4 else T[2])
        for deep in range(5):
            for i in range(n + 1):
                q = i / n * 2 - 1; a = w_ + rad(half * q); body = max(0, 1 - abs(q) ** 2.4)
                if any(abs(q - t) < (k - k0) * .55 * (1 + noise2(deep, i // 5, sd % 9)) for t, k0 in tears): continue
                r_ = r - 4 + deep + (soft(q * 6 + sd, 3, sd % 5) - .5) * 7 * size + (soft(q * 22 + sd, 9, 2) - .5) * 5 * size; X, Y = round(math.cos(a) * r_), round(math.sin(a) * r_ * .55); lump = abs(math.sin(q * 7 + sd + .6 * deep)) ** .7; top = hh * body * (.35 + .5 * lump + .3 * soft(q * 14 + sd, deep, sd % 7)) * (.6 + .1 * deep if deep < 4 else .55)
                for z in range(round(top) + 1):
                    if soft(X + sd, z * 1.7 + deep, 5) < k * 1.15 - .35: continue
                    px[X, Y - z] = T[0] if z > top - 1.2 and deep > 2 and lump > .3 and noise2(X, Y, sd % 8) > pick(l, 0, .35, .55) else T[1] if z > top * .55 and noise2(X, z, 6) > .18 else T[2] if noise2(X, z + deep, 3) > .3 else T[3]
        sc.put(Cell(px), x, y, shadow=False, z=2)
        if st[0] in (2, 4, 6):
            for q in (-.7, 0, .7): a = w_ + rad(half * q + rnd.uniform(-12, 12)); c.turf(x + math.cos(a) * r, y + math.sin(a) * r * .55, pick(l, 1, 1, 2), pick(l, 1.6, 1.9, 2.4), way if way % 180 == 0 else -way, 80)
    c.fx.append(d)
def heaps(c, x, y, way, far=58, life=17, wait=0, n=8):       # 3: the deepest bell throws the ground itself: single heaps of its own earth roll out in a fan, each at its own pace, a fleck of steel in some; they tear open from behind and sink
    st = [-wait]; w_ = rad(way); H = [((i + rnd.uniform(.2, .8)) / n * 2 - 1, rnd.uniform(.62, 1.05), rnd.uniform(4.5, 7.5), rnd.uniform(5, 9.5), rnd.randrange(99)) for i in range(n)]; T = 'eus' if c.place == 'heath' else 'suw' if earth(c) == 'w' else 'Wsu'
    def d(sc):
        k = st[0] / life; st[0] += 1
        if k < 0: return
        if k >= 1: return False
        for q, pace, w, h, sd in H:
            r = 5 + far * pace * EASE['out'](k); a = w_ + rad(46 * q); X, Y = x + math.cos(a) * r, y + math.sin(a) * r * .55; grow = min(1, .45 + k * 3) * (1 - .55 * k * k); px = {}; s_ = math.cos(w_) or .3 * q; W_ = w * (1 + .5 * k)
            for i in range(-round(W_) - 1, round(W_) + 1):
                m = i / W_ * (1 if s_ >= 0 else -1); top = h * grow * max(0, 1 - ((m - .25) / (.75 if m > .25 else 1.25)) ** 2) * (.6 + .8 * soft(i * 1.3 + sd, st[0] * .4, 4))
                for z in range(round(top)):
                    if soft(i + sd, z * 1.5, 6) < k * 1.25 - .35 + .25 * max(0, -m) * k: continue
                    px[i, -z] = 'y' if sd % 3 == 0 and noise2(i, z, sd) > .93 else T[0] if z > top - 2 and noise2(i, z, 3) > .35 else T[1] if z > top * .35 else T[2]
            px and sc.put(Cell(px), X, Y, shadow=False, z=1)
        if st[0] in (2, 4): [c.turf(x + math.cos(w_ + rad(46 * q)) * far * pace * k, y + math.sin(w_ + rad(46 * q)) * far * pace * k * .55, 1, 2.2, way if way % 180 == 0 else -way, 80) for q, pace, *_ in H[::2]]
    c.fx.append(d)
def shiver(h, l, x, y, n=9):                        # the tone goes back through the ground, past both his sides, to the edge behind him: tufts hop one after the other
    c = h.c; dx, dy = dirv(h); T = pick(l, 'ssug', 'Wsog', 'Wybn'); L = (x + 6 if dx > 0 else 182 - x) if dx else (106 - y if dy < 0 else y + 6)
    def go():
        for i in range(n):
            q = (i + .5) / n * L
            for s_ in (-1, 1):
                for j in range(pick(l, 1, 2, 3)):
                    o = s_ * (15 + 9 * j + rnd.uniform(-2, 2)); X, Y = (x - dx * q, y + o * .8) if dx else (x + o, y - dy * q)
                    c.grit(X, Y, 1, -dx * .5, rnd.uniform(1, 1.7), T, 14, g=.2, shape='leaf'); c.grit(X + 2, Y, 1, -dx * .3, rnd.uniform(.7, 1.3), 'gl' + earth(c), 14, g=.2, shape='leaf')
                    c.mark(X, Y, {(a, b): earth(c) if a % 3 else 'g' for a in range(-2, 3) for b in ((0,) if a % 2 else (0, 1))}, 20)
            yield
    c.go(go())
def last_blow(h, l, main, end=None, call=True):
    """behind him it hangs, he is off the ground; then the crook comes round flat in two frames and stops dead on the foe. nobody there: it drags him on"""
    p, c = h.weapon, h.c; f0 = h.f0; y0 = h.yaw; up0 = h.lift; side = h.dir_ in ('left', 'right'); dx, dy = {'right': (1, 0), 'left': (-1, 0), 'up': (0, -1), 'down': (0, 1)}[h.dir_]; home = p.home + pick(l, 1, 1, 2)
    for i in range(3): h.yaw = y0 + 14 * (i + 1) / 3; h.lift = up0 + 3 * (i + 1) / 3; h.rise = RISE[3] + 3 * (i + 1); yawed(h, lerp(FR[l - 1][3], home, (i + 1) / 3)); h.tremble = i % 2; yield
    h.tremble = 0; cue(c, 'last-swing'); hits = main is not None and not main.hidden; step = 0
    if hits: want = (pick(l, 34, 36, 39) + main.w * .5 - 4) if side else 25 + (main.w * .4 if main.big else 0); step = (along(type('q', (), dict(x=h.x, y=h.y, dir=h.dir_))(), main)[0] - want); step = max(-4, min(20, step))
    else: step = 10
    x, y = h.x, h.y; h.round_ = 4
    for i, (q, z) in enumerate(((.38, .8), (.76, .45))):
        was = h.yaw; h.yaw = y0 + 14 + 166 * q; h.rise = 23 * z; h.lift = (up0 + 3) * z; h.x, h.y = x + step * dx * (q + .1), y + step * dy * (q + .1); yawed(h, home)
        for f in c.foes:                            # whom it passes on its way it clips as well
            fx, fy = (f.x - h.x) * h.f0, (f.y - h.y) / .55; m = math.hypot(fx, fy); g = math.degrees(math.atan2(fy, fx)); g += 360 * math.ceil((was - g) / 360)
            if f is main or f.hidden or f.big or f.lift > 2 or m > home + 15 or not was <= g < h.yaw + 14 * i: continue
            cue(c, 'round-hits'); f.hit(0, 0, 0, 6, scrap=False); cutmark(f, l, 10); knock(h, f, 3, (m + 6, 0, False))
        yield
    h.yaw = y0 + 180 if hits else y0 + 214; h.coil.yaw = h.yaw; h.x, h.y = x + step * dx, y + step * dy; h.lift = 0; h.rise = 0; h.dir = h.dir_; T = p.home + 6
    if hits:
        yawed(h, home); h.coil.on = True; p.k = 1 if side else .72; p.turn = p.roll = 1; h.reel = None if h.dir != 'up' else True; h.act, h.i = 'reach_hook', 2; h.own = (11, -7) if side else None; h.ang = 7 if side else base(h); h.leaning = .22 if side else 0
        c.jolt = pick(l, 3, 4, 6); c.stop = pick(l, 1, 2, 2); cue(c, pick(l, 'last-dong-l1', 'last-dong-l2', 'last-dong-l3')); p.kick -= .7 * h.f; c.thud(h.x, h.y, pick(l, .5, .7, 1)); X, Y = (h.x + (T + 2) * dx, h.y + 1) if side else (h.x, h.y + 25 * dy)
        ding(h, main, l, 0, 0, 1.2, ring=False, first=False, stun=60); cutmark(main, l, 70, 6); main.tok = getattr(main, 'tok', 0) + 1; main.lean = .34 * (dx or 0); main.lift = 0; main.grip = True
        yield
        h.coil.on = False; h.yaw = None; out = 0 if dx > 0 else 180 if dx < 0 else 90 * dy; l == 3 and (heaps(c, X - 4 * dx, Y, out), heaps(c, X - 4 * dx, Y, out, 26, 13, 5, 5)); l < 3 and bow(c, X, Y, out, l, 1 if side else .8, pick(l, 22, 32, 44) * (1 if side else .9)); l == 2 and bow(c, X, Y, 0 if dx > 0 else 180 if dx < 0 else 90 * dy, l, .7, pick(l, 0, 22, 32), 11, 5)
        combed(c, X - 4 * dx, Y + 1, (dx, dy), pick(l, 24, 36, 52), l, 40); m = main; sh = pick(l, 13, 15, 17) if not m.big else 9
        for k in range(5): t = (.36, .26, .18, .12, .08)[k]; m.x += sh * t * dx; m.y += sh * t * dy * .7; m.lean = .34 * dx * (1 - k / 6); m.stunned = 60; k < 3 and c.dust(m.x - 5 * dx, m.y, 3, -dx or 1); h.act, h.i = 'reach_hook', 2; h.tremble = k % 2 if k < 3 else 0; k == 1 and call and (shiver(h, l, X, Y), cue(c, 'tone-goes-back')); yield
        m.grip = None; m.lean = .1 * dx; h.tremble = 0
        if call: later(c, 3, lambda: charge_flock(h, l, m, end))
        call and (lifts(m) if m.big else dazed(h, m)); yield from move(h, 'reach_hook', 3, 5, 9, (9, -8), 0, .16, how='both')
    else:                                           # it goes through the air and takes him along: half a turn more, a stumble, the bell only rattles
        cue(c, 'last-air'); h.coil.on = False; a = h.f0; h.dir = h.dir_; p.k = 1; p.turn = 1; h.reel = None; h.act, h.i = 'spin', 1; h.own = (8, -4); h.ang = 12; p.v += .5; p.front = p.want = p.home; c.dust(h.x - 6 * a, h.y, 6, -a); yield; h.yaw = None
        for k in range(4): h.x += (3, 2, 1, 1)[k] * a; h.act, h.i = 'cleave', 2; h.own = (10, -4); h.ang = 12 + (4, 7, 9, 9)[k]; h.leaning = .16 + .05 * min(k, 2); c.turf(h.x + 4 * a, h.y, 1, 1.3); yield
        cue(c, 'bell-rattles'); yield from move(h, 'reach_hook', 3, 6, 14, (8, -8), -2, .06, how='both')
    h.coil.on = False; h.yaw = None; h.leaning = 0 if not side else h.leaning; p.two = True
def dazed(h, f):                                    # rung, it sways, comes a few steps at him once more; then it hears them, stops, shakes and backs away
    c = h.c; dx, dy = dirv(h); f.tok = tok = getattr(f, 'tok', 0) + 1; f.dir = 'left' if dx > 0 else 'right' if dx else f.dir; f.grip = True; c.edge = False
    def go():
        k = b = 0
        while f.tok == tok and not f.hidden and k < 70:
            k += 1; f.lift = 0
            if k < 7: f.stunned = 6; f.lean = .22 * math.sin(k * 1.1)
            elif not c.edge: f.stunned = 0; f.steps += 2; f.lean = -.1 * dx + .06 * math.sin(k * .9); f.x -= .8 * dx; f.y -= .6 * dy
            else: b += 1; f.stunned = 0; f.shake = b < 5; f.steps += 2 * (b > 4); f.lean = .14 * dx; f.x += .9 * dx * (4 < b < 14); f.y += .7 * dy * (4 < b < 14)
            yield
        f.shake = 0
    c.go(go())
# ---- the flock that is called by a hit: a herd. three sizes, rams and hornless ewes, heads up and down, one leaps, one goes down on its knees
def wool(sd, k): return lambda x, y: 'n' if noise2(x // 2, (y + x // 3) // 3, 3 + sd) > .42 + .1 * (sd % 3) else 'k' if y > -8 * k else 'b' if noise2(x, y // 2, 8 + sd) > .62 and y < -13 * k else 'w'
def tilted(px, m): return {(x, y + round(m * x)): v for (x, y), v in px.items()} if m else px
@functools.lru_cache(maxsize=None)
def beast(i, head=1, k=1, horns=True, pose='run', sd=0):       # from the side, 27 long at size 1. head: 1 let down to butt, 0 level, -1 thrown up; pose: run, leap (stretched), fold (under the leap), knees
    ph = i / 6 * math.tau; bob = round(math.sin(ph) * 1.4) if pose == 'run' else 0; px = {}; coat = wool(sd, k); hx, hy = {1: (1.5, 3), 0: (0, 0), -1: (-1.5, -4)}[head]; hx, hy = hx * k, hy * k; B = lambda x0, y0, x1, y1, w, c: bar(px, x0 * k, y0 * k, x1 * k, y1 * k, max(1, round(w * k)), c)
    tilt = {'leap': -.22, 'land': .24, 'knees': .3}.get(pose, 0)
    for n, (x0, p0) in enumerate(((-9, 0), (-6, .7), (4, math.pi), (7, math.pi + .7))):
        c = 'n' if n % 2 == 0 else 'k'
        if pose == 'leap': a, b = ((-14, -3 + n), (-19 + n, 1 + n)) if n < 2 else ((9 + n, -8 + n), (9 + n, -4 + n)); B(x0, -7, *a, 2, 'k'); B(*a, *b, 2, c)
        elif pose == 'land': a, b = ((-13, -9 - n), (-19, -8 - n)) if n < 2 else ((10 + n, -4), (13 + n, -1)); B(x0, -7, *a, 2, 'k'); B(*a, *b, 2, c)
        elif pose == 'knees': a, b = ((x0 - 2, -3 + 2 * math.sin(ph + n)), (x0 - 6, 0 + 2 * math.sin(ph + n))) if n < 2 else ((x0 + 3, -4), (x0 - 1, -3)); B(x0, -7, *a, 2, 'k'); B(*a, *b, 2, c)
        else: s_, c_ = math.sin(ph + p0), math.cos(ph + p0); u = min(0, c_); bar(px, x0 * k, -7 * k + bob, (x0 + s_ * 4) * k, (-4 + u * 1.5) * k + bob, max(1, round(2 * k)), 'k'); bar(px, (x0 + s_ * 4) * k, (-4 + u * 1.5) * k + bob, (x0 + s_ * 6.5 - 1) * k, min(0, (-1 + u * 3) * k), max(1, round(2 * k)), c)
    E = lambda cx, cy, rx, ry, fn=coat: ell(px, cx * k, cy * k + bob, rx * k, ry * k, fn)
    E(-7, -10, 6.5, 5); E(-1, -10, 7, 4.6); E(4, -12, 6.5, 6.4); head < 0 and E(7, -15, 4, 5)
    for x in range(round(-13 * k), round(10 * k), 2): L = (2 + 2.6 * noise2(x, 1 + sd, 4)) * k; bar(px, x, -7 * k + bob, x - 1.2 - math.sin(ph + x * .4) * 1.2, -7 * k + L + bob, 1 if x % 4 else 2, 'w' if x % 3 else 'n')
    for j in range(round(8 * k)): q = j / k; bar(px, (8 + q * .9) * k + hx, (-14 + q * .95) * k + bob + hy, (11.5 + q * .5) * k + hx, (-14.5 + q * 1.05) * k + bob + hy, max(1, round(2 * k)), 'k')
    ell(px, 14.5 * k + hx, -7 * k + bob + hy, 2.3 * k, 2 * k, lambda x, y: 'k'); bar(px, 11 * k + hx, -15 * k + bob + hy, 15 * k + hx, -10 * k + bob + hy, 1, 'n'); px = ink(tilted(px, tilt)); t = lambda x, y: (round(x * k + hx), round(y * k + bob + hy) + round(tilt * (x * k + hx)))
    X, Y = t(8, -11)
    if horns: horn(px, X, Y, 4.4 * k, -30, -285, 1.9 * k if k >= 1 else 1.7 * k)
    else: q = {}; bar(q, X + 1, Y - 3, X - 5, Y - 1, 2, 'w'); bar(q, X, Y - 3, X - 3, Y - 2, 1, 'u'); px.update(ink(q))
    X, Y = t(13, -11); px[X, Y] = px[X + 1, Y + 1] = 's'; px[X, Y + 1] = 'o'; return px
@functools.lru_cache(maxsize=None)
def going(i, k=1, horns=True, sd=0):                # from behind, away up the picture: the rump low and broad, its tail, two hind hooves thrown back, the back runs up to the neck, over it the two curls
    ph = i / 6 * math.tau; go = math.sin(ph); px = {}; coat = wool(sd, k); L = 1.6 * go; E = lambda cx, cy, rx, ry, fn=coat: ell(px, cx * k, cy * k, rx * k, ry * k, fn)
    for s_ in (-1, 1): y = 2 - 4 * max(0, math.sin(ph + s_ * .5)); bar(px, s_ * 4.5 * k - 1, -6 * k, (s_ * 5.5) * k - 1, y - 2, 2, 'n'); bar(px, s_ * 5.5 * k - 1, y - 1, s_ * 5.5 * k - 1, y, 2, 's' if y < 0 else 'u')
    q = {}; top = -22 - L
    ell(q, 0, (top + 1) * k, 3 * k, 3.2 * k, lambda x, y: 'k')
    px.update(q); E(0, -17 - L * .7, 5.4, 4.6); E(0, -13, 6.4, 5.4)
    E(0, -9.5 + L * .3, 7.6, 5.8, lambda x, y: 'b' if noise2(x, y // 2, sd) > .6 and y < -9 * k else 'n' if noise2(x // 2, y // 2, 5 + sd) > .45 else 'w')
    for x in range(round(-6 * k), round(7 * k), 2): bar(px, x, -5 * k, x + go * .8, -5 * k + (1 + 3 * noise2(x, 2 + sd, 4)) * k, 1, 'w' if x % 3 else 'n')
    px = ink(px); t = {}; y = round((-11 + L * .3) * k); [t.__setitem__((round(go * 2 * j / 4) + a, y + j), 'y' if a < 0 and j in (1, 2) else 'b' if a < 1 else 'n') for j, w in enumerate((0, 1, 2, 2, 1)) for a in range(-w, w + 1)]; px.update(ink(t))
    if horns:
        for s_ in (-1, 1): h = {}; horn(h, 6.6 * k, (top + 1.5) * k, 3 * k, -200, 60, 1.2 * k); px.update({((x if s_ > 0 else -x), y): v for (x, y), v in h.items() if y < (top + 5) * k or abs(x) > 5 * k})
    else: [px.update(ink({(s_ * (4 + j), round((top + 1) * k) + j // 2): 'w' for j in range(3)})) for s_ in (-1, 1)]
    return px
@functools.lru_cache(maxsize=None)
def coming(i, k=1, horns=True, sd=0):               # towards us, down the picture: the long face hangs in front of the fleece, eyes lit, pale muzzle, a horn out on each side, the forelegs reach in turn
    ph = i / 6 * math.tau; go = math.sin(ph); px = {}; coat = wool(sd, k); nod = round(1.4 * go); E = lambda cx, cy, rx, ry, fn=coat: ell(px, cx * k, cy * k, rx * k, ry * k, fn)
    E(0, -18 + go * .7, 7, 5.6)
    for s_ in (-1, 1): y = 2 - 5 * max(0, math.sin(ph + s_ * 1.4)); bar(px, s_ * 4.5 * k - 1, -7 * k, s_ * 4 * k - 1, y - 2, 2, 'n'); bar(px, s_ * 4 * k - 1, y - 1, s_ * 4 * k - 1, y, 2, 'u')
    E(0, -13, 8.2, 6.4)
    for x in range(round(-6 * k), round(7 * k), 2): bar(px, x, -9 * k, x + go * .8, (-8 + 3 * noise2(x, 2 + sd, 4)) * k, 1, 'w' if x % 3 else 'n')
    px = ink(px); f = {}
    for y in range(round(-14 * k), round(-2 * k) + 1):
        q = (y / k + 14) / 12; w = (2.6 if q < .12 else 4 if q < .5 else 4 - (q - .5) * 4.2) * k
        for x in range(-5, 6):
            if abs(x) <= w: f[x, y + nod] = ('u' if x < 1 else 'w') if q > .8 else 'n' if abs(x) < 1.2 and q > .2 else 'k'
    px.update(ink(f)); Y = round(-9.5 * k) + nod
    for s_ in (-1, 1):
        if horns: h = {}; horn(h, 8.4 * k, -11 * k + nod, 3.3 * k, -165, 100, 1.3 * k); px.update({((x if s_ > 0 else -x), y): v for (x, y), v in h.items()})
        else: px.update(ink({(s_ * (5 + j), round(-13 * k) + nod + j // 2): 'u' if j == 1 else 'w' for j in range(4)}))
        px[s_ * 2, Y] = 's'; px[s_ * 3, Y - 1] = 's'; px[s_ * 2, Y - 1] = 'W'
    return px
# what the herd does to a foe. air: thrown up it goes over their backs, comes down behind them and lies; push: it goes along on the horns
def lies(f, turn): return 0 if abs(turn) % 360 == 180 else 5 - f.high      # how low its middle comes when it lies on its side
def tossed(f, h, l, s, v=(1.5, 0), hops=1, high=24, back=12):
    c = h.c; f.tok = tok = getattr(f, 'tok', 0) + 1; f.fate = 'air'; f.grip = True; f.shake = 0; f.lean = 0; f.z = 60; way = (s.dx or (1 if f.x > h.x else -1)); full = (540 if getattr(f, 'kind', '') == 'crab' else 450 if hops else 270 if f.kind != 'crab' else 180) * way
    arcs = [(0, high, back if hops else 0, 9 if hops else 11)] + [(back, back + pick(l, 7, 8, 9), back, 7)] * (hops - 1) + ([(back, back + 6, 0, 8)] if hops else []); N = sum(a[3] for a in arcs); f.lift = max(0, f.lift)
    def go():
        k = 0
        for j, (a, top, b, n) in enumerate(arcs):
            for i in range(n):
                if f.tok != tok or f.hidden: return
                k += 1; t = (i + 1) / n; f.lift = a + (b - a) * t + 4 * (top - (a + b) / 2) * t * (1 - t) + (lies(f, full) * max(0, t - .6) / .4 if j == len(arcs) - 1 else 0); f.turn = full * min(1, k / N * 1.04); f.stunned = 9; f.x += v[0]; f.y += v[1]; yield
            if j < len(arcs) - 1: cue(c, 'over-the-backs'); c.spray(f.x, f.y + 1, f.lift + 3, 4, 1.7, 0 if way > 0 else 180, 150, 'nnbk', shape='quill', life=20, g=.09); f.flash = 1
        f.z = 0; f.fate = 'down'; f.turn = full % 360; f.lift = lies(f, full); cue(c, 'foe-lands'); c.thud(f.x, f.y, .7); c.dust(f.x - 5, f.y, 3, -1); c.dust(f.x + 5, f.y, 3, 1); c.turf(f.x, f.y + 1, 2, 1.8)
        for i in range(11): f.stunned = 9; f.shake = 0; f.lift = lies(f, full) + (0, 2, 3, 2, 0)[i] if i < 5 else lies(f, full); yield
        f.vx = .01 if f.x > h.x else -.01; s.end and s.end(f)
    c.go(go())
def pushed(f, h, l, s, n, then):                    # the ram has it on its horns and shoves it along in front of all of them; it slides, hops and is thrown up
    c = h.c; f.tok = tok = getattr(f, 'tok', 0) + 1; f.fate = 'push'; f.grip = True; f.shake = 0; s.load = n
    def go():
        for i in range(n):
            if f.tok != tok or f.hidden: return
            if n == 99 and (f.x - h.x) * s.dx > 46: s.load = 0; break
            t = min(1, (i + 1) / 3); f.x, f.y = (lerp(f.x, s.x + (16 * s.k + f.w * .35) * s.dx, t), lerp(f.y, s.y, .3)) if s.dx else (lerp(f.x, s.x, .3), lerp(f.y, s.y + (9 if s.dy > 0 else 19) * s.dy, t)); f.lift = 3 * abs(math.sin(i * 1.1)); f.lean = (.3 + .12 * math.sin(i * 1.4)) * s.dx; f.stunned = 6 if i % 6 < 3 else 0; f.steps += 3; c.turf(f.x + 3 * s.dx, f.y + 1, 1, 1.9); i % 2 == 0 and c.dust(f.x - 4 * s.dx, f.y + 1, 2, -s.dx or 1)
            c.mark(f.x, f.y + 1, {(a, b): earth(c) if noise2(a, b, i) > .3 else 'g' for a in range(-4, 5) for b in (0, 1)}, 34); yield
        cue(c, 'thrown-up'); then()
    c.go(go())
class Beast:
    """one of the herd at full charge out of the edge: it bends round him, closes again behind his back, butts who was struck and runs on out of the view, or breaks on a big one.
    off: its own row beside his; row: the row it wants once it is past him; k size; leap, knees: px past him where it does that"""
    def __init__(s, h, l, back, off, v, row=None, k=1, horns=True, end=None, leap=None, knees=None, carry=5): c = h.c; dx, dy = dirv(h); s.__dict__.update(h=h, c=c, l=l, dx=dx, dy=dy, off=off, row=off if row is None else row, v=v, k=k, horns=horns, end=end, leapat=leap, kneesat=knees, carry=carry, t=0, broke=0, hit=set(), ph=rnd.randrange(6), sd=rnd.randrange(9), up=0, tl=0, tk=0, load=0, x=0, y=0); s.d = back; c.fx.append(s.draw); c.herd = getattr(c, 'herd', []) + [s]
    def jump(s):
        if not s.tl and not s.tk: s.tl = 1; cue(s.c, 'ram-leaps')
    def draw(s, sc):
        c, h = s.c, s.h; s.t += 1; f = s.dx or 1; slow = .3 if s.tk else .55 + .25 * (s.l == 2) if s.load > 0 else .3 if s.broke else 1; s.load -= 1; s.d += s.v * slow; d = s.d; low, high = (20 + 3 * (s.k > 1.05), 13) if s.dx else (21, 21)
        for n in ('leapat', 'kneesat'):
            at = getattr(s, n)
            if at is not None and d >= at: setattr(s, n, None); s.jump() if n == 'leapat' else (setattr(s, 'tk', 1), cue(c, 'ram-stumbles'), c.turf(h.x + d, h.y + s.off, 4, 2.4))
        o = lerp(s.off, s.row, ease_((d - 12) / 34)); need = low if s.off >= 0 else high; near_ = ease_(1.45 - abs(d + 1) / 34)
        if abs(o) < need: o = lerp(o, need * (1 if s.off >= 0 else -1), near_)
        s.x, s.y = x, y = (h.x + d * s.dx, h.y + o) if s.dx else (h.x + o, h.y + d * s.dy)
        if not -60 < x < 205 and d > 0 or s.dy and not -6 < y < 132 and d > 0: return False
        if s.broke: s.broke += 1
        if s.broke > 9: return False
        pose = 'run'
        if s.tl: q = s.tl / 11; s.up = 17 * math.sin(math.pi * q); pose = 'leap' if q < .45 else 'land' if q > .7 else 'fold'; s.tl = 0 if s.tl >= 11 else s.tl + 1
        else: s.up = 0
        if s.tk: pose = 'knees'; s.tk = 0 if s.tk >= 10 else s.tk + 1; c.dust(x + 12 * f, y + 1, 2, -f); s.tk % 3 == 0 and c.turf(x + 12 * f, y + 1, 2, 2)
        beat = (s.t + s.ph * 5) // (6 + s.sd % 4) % 3 - 1; head = 1 if s.l == 1 or s.row != s.off and d > -10 or s.load > 0 else beat if s.l == 3 else max(0, beat); i = (s.t + s.ph) % 6
        q = beast(1 if pose == 'fold' else i, 1 if pose == 'knees' else 0 if pose != 'run' else head, s.k, s.horns, 'run' if pose == 'fold' else pose, s.sd) if s.dx else (coming if s.dy > 0 else going)(i, s.k, s.horns, s.sd); q = {(-a, b): v for (a, b), v in q.items()} if s.dx < 0 else q; b_ = s.broke / 9
        if b_: q = {p: v for p, v in q.items() if soft(p[0] + s.sd, p[1], s.sd) > b_ * 1.1 - .1}
        w = (13 if s.dx else 9) * s.k - s.up * .2; sc.flat(Cell({(a, b): 'g' for a in range(-16, 17) for b in range(-2, 4) if (a / w) ** 2 + ((b - .5) / 2.4) ** 2 <= 1}), x, y); sc.put(Cell(q, False), x, y, lift=s.up, shadow=False)
        if s.up < 3 and not s.broke:
            if s.t % 3 == s.ph % 3: c.mark(x - 5 * f, y, {(0, 0): earth(c), (1, 0): earth(c), (3, 1): earth(c), (4, 1): earth(c), (1, 1): 'g'}, 36)
            if (s.t + s.ph) % pick(s.l, 3, 4, 6) == 0: drift(c, x - 13 * f * abs(s.dx), y + 1 - 6 * s.dy, -f, pick(s.l, 14, 14, 12), pick(s.l, .9, 1, 1.1))
            if s.t % pick(s.l, 4, 5, 9) == s.ph % 4: c.turf(x - 6 * f, y + 1, 1, 2.1)
        if s.broke and s.broke < 8: c.spray(x + rnd.uniform(-8, 8), y + 1, rnd.uniform(4, 14), 2, 1.6, 0 if f > 0 else 180, 120, 'nnkk', shape='quill', life=22, g=.09)
        if s.broke or s.up > 9: return
        for g in c.foes:
            fate = getattr(g, 'fate', None); ahead = (g.x - x) * s.dx + (g.y - y) * s.dy; aside = abs(g.y - y) if s.dx else abs(g.x - x)
            if fate in ('down', 'falls') and not g.hidden and 6 < ahead < 34 and aside < 9 + 9 * g.big and s.l > 1: s.jump()      # who lies there is leapt over
            if g in s.hit or g.hidden or fate or not -2 < ahead - (7 if s.dx else 2) < 9 + g.w * .5 + s.v or aside > (10 + 4 * g.big if s.dx else 12): continue
            s.butts(g)
    def butts(s, g):
        c, h, l = s.c, s.h, s.l; s.hit.add(g); g.butts = n = getattr(g, 'butts', 0) + 1; past = (g.x - h.x) * s.dx + (g.y - h.y) * s.dy > 14; cue(c, 'butt'); g.flash = 2; g.hits += 1; cutmark(g, l, 75, 4); c.jolt = max(c.jolt, 3)
        c.spray(g.x, g.y + 1, g.high + max(0, g.lift), 7, 2.7, 0 if s.dx > 0 else 180 if s.dx else -90 * s.dy, 110, 'Wsuw', life=20, shape='chip', lift=1.3); g.way = None
        if g.big: reels(g, n, s.dx or 1, s.dy); s.broke = 1; return
        v = (lambda q: (q * s.dx, 0) if s.dx else (0, q * s.dy)); go = lambda q, hops, high: tossed(g, h, l, s, v(q), hops, high)
        if l == 1 and past and n < 3:              # one after the other: it is driven back twice, the third throws it
            g.tok = tok = getattr(g, 'tok', 0) + 1; g.grip = True; g.shake = 0
            def back():
                for i in range(9):
                    if g.tok != tok: return
                    q = (2.4, 2, 1.4, .8, .3, 0, 0, -.3, -.3)[i]; g.x += q * s.dx; g.y += q * s.dy * .8; g.lift = (3, 5, 4, 1, 0, 0, 0, 0, 0)[i]; g.lean = (.42, .4, .3, .2, .1, 0, -.1, -.08, 0)[i] * (s.dx or 1); g.stunned = 6 if i < 6 else 0; g.steps += 2; yield
            c.go(back()); s.load = 2; return
        lane = (g.y - h.y if s.dx else g.x - h.x); aside = 1 if lane > 0 else -1
        if l == 1: tossed(g, h, l, s, v(.9), 0, 26) if past else tossed(g, h, l, s, (.5 * s.dx, 1.4 * aside) if s.dx else (1.6 * aside, 0), 0, 9); return
        if past and g is c.struck: pushed(g, h, l, s, pick(l, 3, 4, 5), lambda: go(.3 if s.dx else .4, pick(l, 1, 1, 3), 27))
        elif lane > 8 and s.dx and not past: pushed(g, h, l, s, 99, lambda: tossed(g, h, l, s, (.5 * s.dx, .3), l - 1, 24))      # never over him: on the horns till it is past him
        elif past: go(.7 if s.dx else .4, l - 1, 25)
        else: tossed(g, h, l, s, (-.15 * s.dx, -.25) if s.dx else (1.3 * aside, .1 * s.dy), l - 1, 23)      # straight up, and the backs go by under it
def reels(f, n, dx, dy=0):                          # each head that breaks on it drives it back and bends it further
    f.tok = tok = getattr(f, 'tok', 0) + 1; f.show = None; f.held_ = True; f.shake = 0; rest = min(.4, .07 * n)
    def go():
        for i in range(8):
            if f.tok != tok: return
            f.x += (1.7, 1.1, .6, .2, 0, 0, 0, 0)[i] * dx * (dy == 0); f.lean = (rest + (.22, .26, .16, .06, -.04, -.06, -.02, 0)[i]) * dx; f.stunned = 8; f.steps += 1; i < 3 and f.c.turf(f.x - 5 * dx, f.y + 1, 1, 1.8); yield
    f.c.go(go())
def breaks(h, l, n=5):                              # the edge behind him bursts: earth and dust stand up there, then they are through
    c = h.c; dx, dy = dirv(h); cue(c, 'edge-breaks'); c.edge = True
    for f in c.foes:                                # who stands there turns round to the noise
        if not f.hidden and not f.big: f.way = None; f.dir = 'left' if dx > 0 or not dx and f.x > h.x else 'right'; f.restless = True
    for i in range(n):
        o = (i - (n - 1) / 2) * pick(l, 9, 12, 13); X, Y = ((-2 if dx > 0 else 178) + rnd.uniform(-1, 3) * dx, h.y + o + pick(l, 14, 0, 0)) if dx else (h.x + o * 1.5, 99 if dy < 0 else 3)
        drift(c, X, Y + 1, dx or 1, 20, pick(l, 1.3, 1.6, 1.8)); c.turf(X, Y, 3, 2.6, 0 if dx > 0 else 180 if dx else -90, 70)
HERD = ((0, 31, 1.2, 1, 6), (17, -23, 1, 1, None, None, -3), (31, -41, .85, 0), (35, 22, 1, 1), (54, -14, 1, 1, None, None, 0), (53, 43, 1.2, 1), (62, -32, .9, 1, -30), (73, 26, 1.1, 1), (77, -47, .8, 1), (84, -20, 1, 1, None, None, -6), (88, 37, 1.2, 1), (99, -37, .85, 0), (102, 21, 1, 1, 20),
    (110, -13, 1, 1, None, None, 5), (116, 45, 1.2, 1), (121, -28, 1, 1), (126, 30, 1.1, 1), (146, -43, .8, 1), (153, 23, 1, 0), (170, -18, .9, 1, -40), (190, 34, 1.2, 1, None, -34))      # px behind the first, row beside him, size, horns, where it leaps, where it goes down on its knees, whom it wants
def charge_flock(h, l, main, end=None):             # 1 three in one file past his hip, butt, butt, butt; 2 a wedge that splits round him and shuts on the foe; 3 the whole view, a herd: a thin front, a dense middle, stragglers, a lane for him
    c = h.c; dx, dy = dirv(h); edge = (h.x if dx > 0 else 176 - h.x) if dx else (100 - h.y if dy < 0 else h.y); breaks(h, l, pick(l, 3, 4, 7)); s0 = -(edge + (17 if dx or dy > 0 else 30)); row = (main.y - h.y if dx else main.x - h.x) if main else 0; c.herd = []; c.struck = main
    later(c, 2, lambda: cue(c, 'hooves'))
    if l == 1:
        for i in range(3): Beast(h, 1, s0 - (0, 38, 72)[i], 17 + (0, 2, -1)[i] if dx else 15, 8, row + (1, 3, 0)[i], (1, .92, 1.12)[i], end=end)
    elif l == 2:
        big = main and main.big
        for i, (b, o, r, k, leap) in enumerate(((0, 3, 2, 1.12, None), (21, -9, -8, 1, None), (29, 13, 11, .95, None), (49, -17, -15, .92, None), (55, 23, 19, 1.08, None), (80, -26, -23, 1, 30), (86, 32, 28, .92, None))): Beast(h, 2, s0 - b, o if dx else o * (1.1 if abs(o) < 20 else 1.5), 6.8, row + r * (.42 if big else 1), k, i != 3, end=end, leap=leap if not big else None)
    else:
        for b, o, k, horns, *m in HERD: m += [None] * (3 - len(m)); Beast(h, 3, s0 - b, (o if dx else o * 1.5) + rnd.uniform(-1, 1), 8.4 + rnd.uniform(-.25, .25), None if m[2] is None else row + m[2], k, bool(horns), end, m[0], m[1])
def braces(h, n):                                   # they run past him: low behind the pole he stands against it, every one that passes shakes him; when the last is through he comes up
    c = h.c; w = h.weapon; dx, dy = dirv(h); side = flat_(h); a0, f0, l0 = h.ang, w.front, h.leaning; h.carry = False; h.held = True; x = h.x; hush = 0
    for k in range(n):
        t = EASE['both'](min(1, (k + 1) / 6)); near_ = any(abs(s.d) < 15 and not s.broke for s in getattr(c, 'herd', ())); hush = 0 if near_ else hush + 1; h.act, h.i = 'reach_hook', 3 if not near_ else 2 + k // 2 % 2
        if side: h.own = (9, -8 + (near_ and k % 2)); h.ang = lerp(a0, 17, t) + 2 * math.sin(k * .6); h.leaning = lerp(l0, .2, t) + (.05 * math.sin(k * 1.3) if near_ else .02 * math.sin(k * .4)); h.x = x - 2 * t; w.front = w.want = lerp(f0, w.home - 6, t)
        h.tremble = near_ and k % 2
        if near_ and k % 3 == 0: w.kick += .25 * (-1) ** k; c.turf(h.x - 3 * (dx or 1), h.y + 1, 1, 1.2); c.dust(h.x - 5 * (dx or 1), h.y, 2, -(dx or 1))
        yield
        if k > 26 and hush > 4: break
    h.tremble = 0
# ---- the held heavy, whole
def charge_(h, l, n):                               # he winds himself up against the pole; looking up or down as well
    if flat_(h): yield from charge(h, l, n); return
    p = h.weapon; p.turn = -1; keys.press('heavy', 2); cue(h.c, 'charge'); h.carry = False; h.own = None; p.two = True; a = h.ang; to = 96 if h.dir == 'up' else -84; p.k = .6
    for i in range(n + 6):
        h.act, h.i, h.held = 'reach_rake', 0, True; h.ang = lerp(a, to, EASE['both'](min(1, (i + 1) / (n * .7)))); p.k = .6; h.reel = h.dir == 'down'; h.tremble = i > n // 2 and i % 2
        if i in (n // 2 - 1, n - 1): keys.stage(1 + (i == n - 1)); cue(h.c, f'stage-{1 + (i == n - 1)}'); X, Y, U = h.tip(); h.c.fx.append(glint(X, h.y + 2, U, 10, 'Ws'))
        yield
    h.tremble = 0; keys.let('heavy')
def held(h, l, end=None, n=20, ns=(10, 8, 7, 6), words=None):
    yield from charge_(h, l, n); words and keys.say(words[0]); main = yield from rounds(h, l, ns, pick(l, 44, 46, 49) if flat_(h) else 46)
    words and main and later(h.c, 6, lambda: keys.say(words[1])); yield from last_blow(h, l, main, end)
def near_(h, f, g, r=27, speed=1.8):                # it walks up to him from its own side; there it never stands still
    f.speed = speed; f.way = lambda: (h.x + math.cos(rad(g)) * r, h.y + math.sin(rad(g)) * r * .62); f.restless = True; ph = rnd.randrange(20)
    def alive(sc, t):
        if f.restless and not f.hidden and not f.grip and f.stunned <= 0 and not f.held_: f.steps += 1; f.lean = .11 * math.sin((t + ph) * .5)
    h.c.each.append(alive)
# ---- the clips
def held_heavy(level):
    l = level; c = Land(); h = Shep(c, pick(l, 68, 82, 82), 60, l); a = Mob(c, pick(l, 119, 138, 140), 60, 'crab'); a.way = None; b, d, e = Mob(c, 420, 62, 'crab'), Mob(c, -90, 84, 'imp', dir='right'), Mob(c, 440, 24, 'skeleton') if l > 1 else None; g = Mob(c, -99, 30, 'wolf', dir='right') if l > 2 else None
    for f in (b, d, e, g):
        if f: f.way = None; f.hidden = f.shy = True
    c.each.append(lambda sc, t: [f.__dict__.update(hidden=False, shy=False) for f in (b, d, e, g) if f and f.shy and -10 < f.x < 180])
    def go():
        keys.say('TAPPED: THE BELL STRIKES THE GROUND'); yield from h.stand(4); keys.tap('heavy'); yield from heavy_c(h, l, end=ends); yield from h.away()
        if l == 1:
            yield from h.stand(1); keys.say('HELD, FOUR ROUNDS, THE LAST HITS NOBODY'); b.x, d.x = 190, -12; b.speed = 1.4; b.way = lambda: (138, 61); yield from charge_(h, l, 9); m = yield from rounds(h, l, (8, 7, 6, 5), 44); yield from last_blow(h, l, None); keys.say('SO NOBODY COMES')
            near_(h, b, -10, 27, 3); near_(h, d, 112, 36, 2.4); yield from h.away(); keys.say('HELD, AND NOW IT HITS'); yield from held(h, l, ends, 9, words=('FOUR ROUNDS, A STEP OUT EACH', 'IT HITS, AND THEY COME')); yield from braces(h, 38); yield from h.away(); yield from h.stand(29)
        else:
            yield from h.stand(pick(l, 0, 8, 14)); b.x, d.x, e.x = pick(l, 0, 186, 216), -12, pick(l, 0, 196, 206); near_(h, b, 8, 28, pick(l, 0, 3.4, 4.4)); near_(h, d, 112, 36, 2.4); near_(h, e, -58, 29, 3.4); g and (setattr(g, 'x', -12), near_(h, g, 232, 34, 2.4)); keys.say('HELD, FOUR ROUNDS'); yield from held(h, l, ends, 22, words=('EACH ONE KNOCKS THEM A STEP OUT', 'THE LAST ONE HITS, AND THEY COME')); yield from braces(h, pick(l, 0, 40, 54)); yield from h.away(); yield from h.stand(pick(l, 0, 16, 6)); keys.say(); yield from h.stand(pick(l, 0, 16, 18))
    return reel(c, go(), 226)
def topples(f, n, lie=18):                               # a big one stands till enough heads have broken on it; then it goes over, slowly, then all at once, lies there while the rest leap over it, and falls to bits
    c = f.c; s_ = 1 if f.x > c.me.x else -1
    def g():
        while getattr(f, 'butts', 0) < n: yield
        for _ in range(3): yield
        f.tok = getattr(f, 'tok', 0) + 1; f.grip = True; f.fate = 'falls'; cue(c, 'big-falls'); x, y, k0 = f.x, f.y, f.lean
        for i in range(11): t = ((i + 1) / 11) ** 2.2; f.stunned = 9; f.turn = 86 * t * s_; f.lean = k0 * (1 - t); f.x = x + f.high * .9 * math.sin(rad(86 * t)) * s_ + 2 * t; f.lift = -(f.high - 9) * t; i % 3 == 0 and c.dust(x - 4, y, 2, -1); yield
        f.fate = 'down'; cue(c, 'big-lies'); c.jolt = 5; c.thud(f.x, f.y, 1.2); [drift(c, f.x + 12 * q, f.y + 2, q, 20, 1.6) for q in (-1, 1)]; c.turf(f.x, f.y + 2, 6, 2.4); low = f.lift
        for i in range(lie): f.stunned = 9; f.lift = low + ((1, 3, 3, 2, 0)[i] if i < 5 else 1 if i in (11, 12) else 0); yield
        cell = f.cell(); f.crumb = 0; cue(c, 'foe-breaks')
        def crumbs(): return Cell({p: v for p, v in cell.px.items() if soft(p[0], p[1] * 1.4, 7) * .75 + (p[1] - f.high * -1) / 60 > f.crumb / 13 - .15}, cell.glow)
        f.cell = crumbs
        for i in range(14): f.crumb = i; i < 11 and c.spray(f.x + rnd.uniform(-14, 14), f.y + 1, rnd.uniform(2, 12), 2, 1.1, 90, 160, 'uwnk', life=20, shape='chip', g=.12); yield
        f.hidden = True
    c.go(g())
def lifts(f):                                       # rung as it is, it still draws back for its own blow; the flock is there first
    def g():
        for _ in range(6): yield
        f.stunned = 0; f.held_ = True; f.show = 'wind'; i = 0
        while not getattr(f, 'butts', 0) and i < 40: i += 1; f.lean = max(-.28, f.lean - .05); f.shake = i % 2; f.stunned = 0; yield
        if not getattr(f, 'butts', 0): f.shake = 0; f.held_ = False; f.show = None
    f.c.go(g())
def held_big(level):
    l = level; c = Land(ground='heath'); h = Shep(c, 70, 62, l); a = Mob(c, 124, 62, 'ogre'); a.way = lambda: (h.x + 52, 62); a.speed = .8
    def go():
        keys.say('TAPPED, THEY BREAK ON IT'); yield from h.stand(8); keys.tap('heavy'); yield from heavy_c(h, l); yield from h.away(); a.butts = 0; a.speed = 1.5; a.way = lambda: (h.x + 33, 63); keys.say('HELD, FOUR ROUNDS, IT ONLY SWAYS'); yield from h.stand(10); yield from charge_(h, l, 20)
        main = yield from rounds(h, l, (10, 8, 7, 6), 46); a.butts = 0; topples(a, 4); later(c, 5, lambda: keys.say('IT IS HIT, IT LIFTS ITS CLUB, THEY COME')); yield from last_blow(h, l, a); yield from braces(h, 46); yield from h.away(); yield from h.stand(18); keys.say(); yield from h.stand(26)
    return reel(c, go())
def held_fight(level):
    l = level; c = Land(ground='lawn'); h = Shep(c, 30, 60, l); a = Mob(c, 104, 60, 'crab'); b = Mob(c, 132, 52, 'imp'); seek(h, a, gap=46, speed=.6); b.way = lambda: (h.x + 62, 53); b.speed = .5; g, x, y_, z = Mob(c, 420, 62, 'banger'), Mob(c, 440, 40, 'skeleton'), Mob(c, -90, 80, 'imp', dir='right'), Mob(c, -99, 42, 'wolf', dir='right'); e = Mob(c, 460, 60, 'skeleton')
    for f in (g, x, y_, z, e): f.way = None
    def go():
        yield from h.stand(3); keys.stick(1); yield from h.go(24, run=True); keys.stick(); keys.tap('light'); yield from c1(h, l, wind=5); keys.say('KNOCK, KNOCK, AND SIX COME'); keys.tap('light'); yield from c2(h, l, wind=5); keys.tap('light'); yield from c3(h, l, ends); yield from h.away(); yield from h.stand(2)
        g.x = 206; g.way = lambda: (h.x + 50, 61); g.speed = 2.6; keys.say('THE BELL ON THE GROUND, ELEVEN COME'); keys.tap('heavy'); yield from heavy_c(h, l, end=lambda f: f.big or ends(f)); keys.say('ROLL, INTO THE MIDDLE OF THEM'); x.x, y_.x, z.x = 196, -12, -14; near_(h, x, -52, 30, 3); near_(h, y_, 112, 36, 3); near_(h, z, 232, 34, 3); g.speed = 1.6; near_(h, g, 4, 34, 2); keys.stick(1); yield from h.roll(34, 12); keys.stick(); yield from h.away()
        yield from charge_(h, l, 10); g.butts = 0; topples(g, 3, 9); keys.say('FOUR ROUNDS, BARE'); m = yield from rounds(h, l, (9, 8, 7, 6), 49); later(c, 6, lambda: keys.say('AND THE HIT CALLS THE WHOLE FLOCK')); yield from last_blow(h, l, g if not g.hidden else m, ends); yield from braces(h, 50); yield from h.away(); yield from h.stand(4); keys.say(); yield from h.stand(12)
    return reel(c, go(), 246)
def held_updown(level):
    l = level; c = Land(); h = Shep(c, 88, 62, l, dir='up'); h.own = None; a = Mob(c, 90, 44, 'crab'); s_ = Mob(c, 59, 68, 'imp', dir='right'); near_(h, s_, 159, 31, 1); d = Mob(c, 90, 330, 'crab'); e = Mob(c, 330, 40, 'imp')
    for f in (a, d, e): f.way = None
    def go():
        keys.say('LOOKING UP, THEY COME FROM BELOW'); yield from h.stand(3); yield from held(h, l, ends, 6, (7, 6, 5, 5)); yield from braces(h, 28); yield from h.away(); h.own = None; yield from h.stand(5)
        d.y, e.x = 112, 184; near_(h, d, 88, 28, 2.8); near_(h, e, -24, 31, 4.4); keys.stick(0, 1); h.dir = 'down'; h.own = None; yield from h.stand(3); keys.say('LOOKING DOWN, THEY COME FROM ABOVE'); keys.stick(); yield from held(h, l, ends, 6, (7, 6, 5, 5)); yield from braces(h, 28); yield from h.away(); h.own = None; yield from h.stand(12); keys.say(); yield from h.stand(16)
    return reel(c, go(), 210)
SCENES = dict(held_heavy=held_heavy, held_big=held_big, held_fight=held_fight, held_updown=held_updown)
LEVELS = dict(held_big=(2,), held_fight=(3,), held_updown=(2,))
