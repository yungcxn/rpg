# tricorn.py: the skull tricorn, the captain: the black flag on its pole. a the colours, b no quarter, c full sail (plans/form-pirate.txt 2)
from moves import *
LEVELS = {f'{s}_{k}': (n,) for s in 'abc' for k, n in (('big', 2), ('fight', 3))}
def film(c, g):                                      # as long as its script runs, to the frame
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=330); c.sc._close(); return c.sc.frames[:end[0] if end else 330]
# what the three sets share: a blade that also swings flat round him, foes that rock when struck, thin smoke
class Cap(Him):
    """flat 0..1: how far the blade's round lies down onto the ground's plane, so a level cut shortens as it comes past him"""
    flat = to = 0
    def scr(s, ang, flat=None): a = math.radians(ang); x, y = math.cos(a), math.sin(a) * (1 - .66 * (s.flat if flat is None else flat)); return math.degrees(math.atan2(y, x)), math.hypot(x, y)
    def tip(s, r=None, which=0):
        h = s.hand(which); a, k = s.scr(s.ang if which == 0 else s.ang2, None if which == 0 else 0); a = math.radians(a); r = (s.reach_ if r is None else r) * k; return h[0] + math.cos(a) * r, h[1] + math.sin(a) * r
    def tick(s):
        s.flat += (s.to - s.flat) * .55; n = len(s.trail); super().tick()
        if s.weapon and s.reach_: s.trail[-1] += (s.flat,)
        s.clear(); s.tick_flag(s.smear) if s.flag else None
    def clear(s):                                    # scrap flies clear of him, comes down a step off, passes behind him; what he steps on is gone
        for p in s.c.pieces:
            d = p.x - s.x; w = 1 if d >= 0 else -1
            if p.t == 0:
                T = (p.vu + math.sqrt(p.vu ** 2 + 2 * p.g * max(0, p.up))) / p.g; far = 24 + (p.x * 7 + p.up * 5) % 22
                if w * (d + p.vx * T * 1.25) < far: p.vx = w * (far - abs(d)) / T / 1.25
            if abs(d) > 16 or abs(p.y - s.y) > 26: continue
            p.z = min(p.z, s.y - p.y - 2)
            if not p.down: p.vx += .35 * w
            elif abs(d) < 12 and abs(p.y - s.y) < 9: p.lie = max(p.lie, p.rest - 4)
    def swept_(s, n=4):
        out_, T, segs = {}, s.trail[-n:], []
        if len(T) < 2 or not (T[-1][5] or T[-2][5]): return out_
        for a, b in zip(T, T[1:]):
            if not (b[5] or a[5]) or a[6] != b[6]: continue
            m = max(6, int(abs(b[4] - a[4]) * s.reach_ / 34))
            for j in range(m): k = j / m; segs.append((lerp(a[0], b[0], k) - s.x, lerp(a[2], b[2], k), (lerp(a[3][0], b[3][0], k), lerp(a[3][1], b[3][1], k)), *s.scr(lerp(a[4], b[4], k), lerp(a[7], b[7], k))))
        for i, (dx, up, h, ang, sh) in enumerate(segs):
            k = (i + 1) / len(segs); a = math.radians(ang); r1 = s.reach_ + .5; r0 = lerp(r1 - 1, s.base, k ** 1.6); r = r0
            while r <= r1:
                w = (r - r0) / max(1, r1 - r0); y = round(h[1] + math.sin(a) * r * sh - up); r += .5
                if y <= 3: out_[round(dx * s.f + h[0] + math.cos(a) * r * sh), y] = s.tone[0] if k > .5 and w > .62 else s.tone[1] if k > .3 and w > .25 else s.tone[2]
        return out_
    def cell(s):                                     # the coat's back is a red fall, not a brown block
        q = super().cell(); k = round(s.live().sink)
        if s.tint: return q
        q = q.flip() if s.f < 0 else q; new = [(x, y) for y in range(-7 + k, -1) for x in range(-9, -3) if q.px.get((x, y)) == 'w' and x != -6 and q.px.get((x - 1, y)) in ('r', 'k', 'w')]; q.px.update({v: 'r' for v in new}); return q.flip() if s.f < 0 else q
    flag = None                                      # with the colours in his fists the pole turns 23 degrees a frame at most, but in a smear; the cloth goes behind him
    def play(s, *keys):
        if not s.flag: yield from super().play(*keys); return
        for k in keys:
            if k.smear or k.ang is None: yield from super().play(k); continue
            a, q = s.ang, copy.copy(k); q.ang = None
            for i, _ in enumerate(super().play(q)): e = (i + 1) / k.n; s.ang += max(-23, min(23, lerp(a, k.ang, .5 * e + .5 * EASE['both'](e)) - s.ang)); yield
    def tick_flag(s, sm):
        fl = s.flag; h = s.hand(); a, sh = s.scr(s.ang); fl.drive(s.x + s.f * h[0], s.y - s.lift + h[1], a if s.f > 0 else 180 - a, sh, s.f, sm)
    def swept(s, n=4): return {} if s.flag else s.swept_(n)
    def draw(s, sc):
        if s.flag and not s.hidden: s.flag.draw(sc, s.y, -3)
        super().draw(sc)
class Mob(Foe):                                      # the shared foe, but a blow rocks it and it swings back; a big one most of all
    lv = 0
    def hit(s, vx=1.5, *a, **k):
        super().hit(vx, *a, **k)
        if s.big: s.vx = vx * .5; s.lv += max(-.15, min(.15, vx * .04)); s.sq = .9
        elif not s.vu: s.lv += max(-.2, min(.2, vx * .07))
    cow = 0                                          # it cowers: low, shaking, creeping back from the flag; its eyes shut now and then
    def cower(s, n=150): s.cow = 0 if s.big else max(s.cow, n); s.c.dust(s.x, s.y, 5, 1) if not s.big else None
    def tick(s):
        super().tick(); s.lean += s.lv
        if s.lift <= 0 and not s.grip and not s.hidden and (not s.held_ or s.cow > 0):      # 17 px of their own each
            for o in s.c.foes:
                d = s.x - o.x; m = 17 + 6 * (s.big or o.big)
                if o is not s and not o.hidden and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 9: s.x += (1 if d > 0 or (d == 0 and id(s) > id(o)) else -1) * min(1.1, (m - abs(d)) * .3) * (.3 if s.big else 1)
        if s.cow > 0:
            s.cow -= 1; s.held_ = s.stunned <= 0
            if s.lift <= 0: s.sq += (.6 + .05 * (s.c.t // 3 % 2) - s.sq) * .5; s.x += (.55 if s.c.t % 4 < 2 else -.55); w = 1 if s.x > s.c.me.x else -1; s.x += (1.3 if abs(s.x - s.c.me.x) < 38 else .12) * w; s.dir = 'left' if w > 0 else 'right'
            if s.cow == 0: s.held_ = False
            if s.c.t % 11 == int(s.x) % 11: s.c.bit(s.x + random.uniform(-7, 7), s.y + 1, s.high * .7, random.uniform(-.4, .4), 0, .8, .1, 14, 'Wy', shape='dot')
        else: s.sq += (1 - s.sq) * .3 if not s.held_ else 0
        s.tint = {'o': 'u', 's': 'o', 'W': 'y'} if s.cow > 0 else None if s.tint and s.cow == 0 and not s.held_ else s.tint; s.lv = (s.lv - s.lean * .22) * .74
    def cell(s): k = s.lean; s.lean = k if abs(k) > .02 else 0; q = super().cell(); s.lean = k; return q
    def wreck(s, power=1.8, n=11, way=0):            # into few lumps that lie a moment, a wisp, no cloud
        if s.hidden: return
        s.stunned = 0; s.sq = 1; s.lean = 0; shatter(s.c, s, n, power, None, 1.9, 26, 3, way); s.c.burst('ember', s.x, s.y, s.high, 9, 2.4, lift=1.5, life=16); s.c.puff(s.x, s.y, s.high, 5, 'Wyyb', 13, vu=.5)
    def nears(s, me, gap=20, speed=.45, dy=0): s.way = lambda: (me.x + (gap if s.x > me.x else -gap), me.y + dy); s.speed = speed; return s
def meet(test, most=16):                              # till they are near, never longer than a breath
    for _ in range(most):
        if test(): return
        yield
def close(c, me, gap=27, speed=1.7, most=44, run=False, hold=None, lo=36, hi=132):     # he goes to the nearest before him till the blow will land
    d = lambda: min(((f.x - me.x) * me.f for f in c.foes if not f.hidden and (f.x - me.x) * me.f > 0 and abs(f.y - me.y) < 14), default=99); g = me.go(120 * me.f, speed, run, hold)
    for i in range(most):
        if d() <= gap: return
        if lo < me.x + 2 * me.f < hi and next(g, 1) is None: yield
        else: me.p = hold or me.rest; me.calm = not hold; yield
def butt(G, me, far=0):                             # a big one rams: draws back, throws its head at him; a blow taken
    G.way = None; G.held_ = True
    for i in range(9): G.lean = -.02 * i * G.f; G.lv = 0; yield
    x = G.x; far = max(8, abs(me.x - G.x) - 20)
    for i in range(4): G.x += far / 4 * G.f; G.lean = .3 * G.f; yield
    G.c.dust(x, G.y, 7, -G.f); G.held_ = False
    if abs(me.x - G.x) < 30 and me.solid: me.struck = G.f
HURT = P(sink=1, lean=-.42, near=(-3, -14), far=(6, -15), head=(-1, 0), hat=(-2, -4), feet=((8, -3), (-3, 0)), plait=4)
def taken(c, me, far=16, n=8):
    me.dir = 'right' if me.struck < 0 else 'left'; me.flash = 2; me.to = 0; c.stop = 3; c.jolt = 5; X, Y, U = me.world((5, -10)); c.hit(X, Y, U, 180 if me.f > 0 else 0, False, 7, 3)
    yield from me.play(Key(HURT, 2, -110, -far * .5, 'line'), Key(P(sink=4, lean=.12, near=(4, -4), far=(-6, -5), feet=((8, 0), (-8, 0)), hat=(0, -1)), n, me.restang, -far * .5)); c.dust(me.x + 7 * me.f, me.y, 8, me.f)
F_ = lambda a, b: ((a, 0), (b, 0))
RAG = (('.kkkk', 'kkkkk', 'kkkk.', '.k.kk'), ('kkkkk.', 'kkkkkk', '.kkkkk', 'kk.kk.', 'k...k.'))
def shred(c, kind, x, y, up, vx=0, vu=0, life=34, vy=0, wait=0, z=-2.5, red=False, way=None):       # one drawn thing on its way: birth, flight, end
    if not hasattr(c, 'shreds'):
        c.shreds = []; c.each.append(lambda sc, t: shreds_(c, sc, t))
    c.shreds.append(dict(kind=kind, x=x, y=y, up=up, vx=vx, vu=vu, vy=vy, life=life, t=-wait, z=z, s=random.random() * 6.28, n=random.randrange(97), red=red, way=way, lie=0))
def shreds_(c, sc, t):
    on = getattr(c, 'shred_t', None) != t; c.shred_t = t; left = []
    for b in c.shreds:
        if on: b['t'] += 1; fly(b)
        q = b['t'] / b['life']
        if q >= 1: continue
        left.append(b)
        if b['t'] < 0: continue
        px = LOOK[b['kind']](b, q)
        if px: sc.put(Cell(px, True), b['x'], b['y'], lift=max(0, b['up']), shadow=False, z=b['z'])
    c.shreds = left
def fly(b):
    if b['t'] < 0: return
    k, a = b['kind'], b['t'] * .21 + b['s']
    if b['way']: x, y, u = b['x'], b['y'], b['up']; b['x'], b['y'], b['up'] = b['way'](b['t']); b['vx'], b['vu'] = (b['x'] - x, b['up'] - u - b['y'] + y) if b['t'] > 1 else (b['vx'], b['vu']); return
    if b['up'] <= 0 and k in ('thread', 'rag', 'blade', 'leaf', 'bone') and b['t'] > 2: b['up'] = 0; b['lie'] += 1; b['vx'] = b['vy'] = 0; b['life'] = min(b['life'], b['t'] - b['lie'] + 16); return
    b['x'] += b['vx'] + (math.cos(a) * .5 if k in ('thread', 'rag', 'cinder', 'tongue') else 0); b['y'] += b['vy']; b['up'] = b['up'] + b['vu']; b['vx'] *= .93; b['vy'] *= .93
    b['vu'] = {'thread': lambda v: max(-.34, v - .03), 'rag': lambda v: max(-.55, v - .05), 'cinder': lambda v: v * .95 + .03 if b['t'] < b['life'] * .6 else v - .04, 'scrap': lambda v: max(-.3, v - .03), 'tongue': lambda v: v * .96 + .035, 'blade': lambda v: v - .16, 'leaf': lambda v: max(-.6, v - .07), 'bone': lambda v: v - .2}[k](b['vu'])
def rimmed(px, e='k'): return {**{(x + a, y + b): e for x, y in px for a, b in N4}, **px}
def thread_(b, q):                                   # it curls as it sinks, lies, is gone from its end
    n = 9 if q < .75 else round(9 * (1 - q) * 4); a = b['s'] + b['t'] * .05; cu = (.12 + .55 * q) * (1 if b['n'] % 2 else -1); x = y = 0; px = {}
    for i in range(max(2, n)): px[round(x), round(y * (.3 if b['lie'] else 1))] = ('w' if i > 5 else 'r') if b['red'] else ('u' if i > 6 else 'w' if i > 3 else 'k'); a += cu; x += math.cos(a); y += math.sin(a)
    return px
def rag_(b, q):                                      # it turns over as it falls: broad, edge on, its other side
    m = RAG[b['n'] % 2]; h = len(m); w = len(m[0]); co = math.cos(b['t'] * .3 + b['s']); f = 'r' if b['red'] else 'k'; g = 'w' if b['red'] else 'n'; px = {}; sh = .35 if b['lie'] else 1; wd = 1 if b['lie'] else max(.3, abs(co))
    W_, H_ = max(1, round(w * wd)), max(2, round(h * sh)); sl = co * .35 * (not b['lie'])
    for u in range(W_):
        for v in range(H_):
            x, y = min(w - 1, int((u + .5) * w / W_)), min(h - 1, int((v + .5) * h / H_))
            if m[y][x] == 'k' and not (q > .8 and (x * 7 + y * 5 + b['n']) % 10 < (q - .8) * 60): px[u - W_ // 2, v - H_ // 2 + round((u - W_ / 2) * sl)] = (g if (x + y) % 4 == 1 else f) if co > 0 or b['lie'] else (f if x % 3 == 1 else g)
    return px
def cinder_(b, q):                                   # a glowing flake with a short tail behind its flight; it shrinks, dies to a bit of ash
    v = b['vx'], b['vu']; d = math.hypot(*v) or 1; ux, uy = (v[0] / d, -v[1] / d) if d > .25 else (0, -1); k = b['n'] % 3; n = (3 + k + min(3, round(d))) * (1 - q * .5); px = {}
    if q > .72: return {(0, 0): 'w' if q < .82 else 'k', (1, 0): 'k', (k % 2, 1): 'n'}
    for i in range(round(n) + 1): m = i / max(1, n); w = math.sin(b['t'] * .8 + b['s'] + i) * m * 1.2; px[round(-ux * i - uy * w), round(-uy * i + ux * w)] = ('W' if q < .2 else 's') if i == 0 else 's' if m < .4 and q < .45 else 'o' if m < .75 and q < .55 else 'r'
    if q < .5: px.setdefault((round(uy), round(-ux)), 'o'); px.setdefault((round(-ux + uy), round(-uy - ux)), 'o')
    return {**{(x, y + 1): 'w' for x, y in px}, **px}
def scrap_(b, q):                                    # a burning piece of the red hem, eaten from its edge
    co = math.cos(b['t'] * .25 + b['s']); px = {}; r = 3.2 * (1 - .75 * q)
    for x in range(-3, 4):
        for y in range(-3, 4):
            d = math.hypot(x / max(.45, abs(co)), y * 1.3) + (noise2(x, y, b['n']) - .5) * 1.6
            if d <= r: px[x, y] = ('s' if q < .5 else 'o') if d > r - 1 and q < .75 else ('r' if q < .3 else 'w' if q < .5 else 'k')
    return rimmed(px, 'w' if q < .75 else 'n') if q < .85 else px
def tongue_(b, q):                                   # a lick of cold fire that let go of the hem: a drop with a bent tail, thins, tears in two
    H = (4 + b['n'] % 4) * (min(1, .5 + q * 4) if q < .5 else 1.5 - q); px = {}; red = b['red']; t = b['t']
    for r in range(round(H) + 1):
        m = r / max(1, H); w = 1.7 * math.sin(min(1, .25 + m * 1.1) * math.pi) ** .8 * (1 - q * .6) if m < .68 else .3; o = math.sin(t * .5 + b['s'] - r * .6) * m * 1.6
        if q > .55 and abs(m - .5) < (q - .5) * .5: continue
        for i in range(-2, 3):
            if abs(i) <= w: px[round(o) + i, -r] = (('W', 's', 'r') if red else ('W', 'y', 'b'))[0 if m < .35 and i == 0 and q < .5 else 1 if m < .62 and q < .7 else 2]
    return rimmed(px, 'w' if red else 'n') if q < .8 else px
def wing(b, sp=1): v = b['vx'], b['vu']; return math.atan2(-v[1], v[0]) if abs(v[0]) + abs(v[1]) > .2 else b['s']
def blade_(b, q):                                    # torn grass: a bent blade along its flight, dark under its lit edge; in a strong wind whole tufts of it
    big = bool(b['way']); n = (7 if big else 5) + b['n'] % 3; a = wing(b) + math.sin(b['t'] * .7 + b['s']) * (.2 if big else .5); px = {}; x = y = 0
    if b['lie']: a = b['s'] % .5; n = min(n, 16 - b['lie'])
    n = round(n * min(1, (1 - q) * 5 + .3)); a -= .07 * n
    for i in range(max(2, n)):
        px[round(x), round(y)] = 'g'
        if big and 1 < i < n - 2: px[round(x), round(y) + 1] = 'g'; px.setdefault((round(x), round(y) + 2), 'n')
        else: px.setdefault((round(x), round(y) + 1), 'n')
        a += .14; x += math.cos(a); y += math.sin(a) * (.4 if b['lie'] else 1)
    return px
def leaf_(b, q):
    co = math.cos(b['t'] * .45 + b['s']); px = {(0, 0): 'o', (1, 0): 'u', (-1, 0): 'o', (2, -1): 'w'} if abs(co) < .4 else {(0, 0): 's' if co > 0 else 'u', (1, 0): 'o', (-1, 0): 'o', (0, -1): 'o', (1, -1): 'u', (-1, 1): 'u', (0, 1): 'w', (2, -2): 'w'}; return px
def bone_(b, q):                                     # the skull's white running off the cloth
    co = b['t'] * .5 + b['s']; n = 3 if q < .7 else 2; px = {}
    for i in range(-n, n + 1): px[round(math.cos(co) * i * .8), round(math.sin(co) * i * .8)] = 'W'; px.setdefault((round(math.cos(co) * i * .8), round(math.sin(co) * i * .8) + 1), 'y')
    return rimmed(px, 'n')
LOAD = (('blade', 'blade', 'leaf', 'blade', 'thread'), ('blade', 'leaf', 'cinder', 'blade', 'scrap'), ('blade', 'tongue', 'blade', 'rag', 'tongue'))
def blown(c, x, y, up, f, far, level, n=3, spread=5, life=15, rise=2, z=-2.5):       # a handful the wind has picked up: close together, the same way, bobbing, slower to its end
    a = random.random() * 6
    for i in range(n):
        dx, dy, du, l = random.uniform(-6, 6), random.uniform(-1, 1) * spread, random.uniform(-4, 4), life + random.randint(-2, 4); g = random.uniform(.75, 1.1) * far
        shred(c, LOAD[level - 1][(i + int(a)) % 5], x + dx, y, up + du, f * 3, 0, l, wait=i // 2, z=z, way=lambda t, dx=dx, dy=dy, du=du, l=l, g=g: (x + dx + f * g * (1 - (1 - max(0, t) / l) ** 1.8), y + dy * min(1, t / 6), max(1, up + du + rise * t / 5 + 2.5 * math.sin(t * .6 + a))))
LOOK = dict(thread=thread_, rag=rag_, cinder=cinder_, scrap=scrap_, tongue=tongue_, blade=blade_, leaf=leaf_, bone=bone_)
SK1 = ('.WWWWW.', 'WWWWWWW', 'WkkWkkW', 'WkkWkkW', 'WWWkWWW', '.WWWWW.', '.WkWkW.')
SK2 = ('WW.................WW', 'yWW...............WWy', '.yWW..WWWWWWWWW..WWy.', '..yWW.WWWWWWWWW.WWy..', '...yW.WkkWWWkkW.Wy...', '......WkkkWkkkW......', '......WkkkWkkkW......', '......WWkkWkkWW......',
    '.......WWWkWWW.......', '.......WWWWWWW.......', '...yW..WkWkWkW..Wy...', '..yWW..WkWkWkW..WWy..', '.uWW....WWWWW....WWu.', 'ruu...............uur', 'rr.................rr')
SK3 = ('....WWWWWWW....', '..WWWWWWWWWWW..', '.WWWWWWWWWWWWW.', 'WWWWWWWWWWWWWWW', 'WWkkkkWWWkkkkWW', 'WkkeekkWkkeekkW', 'WkkeekkWkkeekkW', 'WWkkkkWkWkkkkWW', '.WWWWWkkkWWWWW.', '..WWWWWWWWWWW..', '...WkWkWkWkW...', '...kkkkkkkkk...', '...WkWkWkWkW...', '..WWWkWkWkWWW..', '...WWWWWWWWW...', '....WWWWWWW....')
wrap = lambda q: (q + 180) % 360 - 180
class Flag:
    """the cloth is a rope of ten knots hung on the pole, dragged by the pole's own way in small steps, blown by the air; a cross at every
    knot carries its height. so its waves run from the pole to the tip, it trails a sweep along the sweep, folds over at a turn.
    full 0..1 the lit part of the skull; red 0..1 how far the red side has run out from the pole; burn 0..1 what is burnt off its end;
    belly 0..1 how round the wind fills it; hot frames it flares"""
    N = 10; deep = 3
    def __init__(s, c, level):
        s.c, s.level = c, level; i = level - 1; s.L, s.W, s.H, s.back = (35, 41, 45)[i], (30, 33, 44)[i], (13, 21, 24)[i], (9, 12, 14)[i]
        s.full, s.red, s.burn, s.belly, s.grow, s.hot, s.jaw, s.torn = 1, 0, 0, 0, 1, 0, 0, 0; s.air = (0, 0); s.P = None; s.last = None; s.stretch = 0; s.side = 1; s.cloth = {}; s.tips = []; s.chain = 0; s.chv = 0; s.live = True; s.speed = 0; s.door = None; s.wrong = 0; s.lit = 0
    def root(s, q): x, y, a, sh = q; a = math.radians(a); r = (s.L - .5 - s.H * s.grow / 2) * sh; return x + math.cos(a) * r, y + math.sin(a) * r
    def drive(s, x, y, ang, sh, f, smear=False):     # one frame: the pole stands here now
        c = s.c; q = (x, y, ang, sh); s.hot -= 1; n = s.N
        if s.P is None or (s.last and abs(s.last[0] - x) > 60): X, Y = s.root(q); b = -1 if s.air[0] - f * 3.5 < 0 else 1; s.P = [(X + b * i * s.W / n * .95, Y + i * s.W / n * .3) for i in range(n + 1)]; s.V = [(0, 0)] * (n + 1); s.last = None; s.A = [180 if b < 0 else 0] * n
        if s.swing_over(q, f, smear): return
        l = s.last or q; turn = wrap(ang - l[2]); m = max(2, min(16, round(abs(turn) / 7 + math.hypot(x - l[0], y - l[1]) / 4))); X0, Y0 = s.root(l); X1, Y1 = s.root(q); far = 0; calm = math.hypot(X1 - X0, Y1 - Y0) < 15
        t = c.t; blow = 1 + .45 * math.sin(t * .11) * math.sin(t * .043 + 1); wx, wy = -f * 3.5 * blow + s.air[0], .45 + .55 * math.sin(t * .17) + s.air[1]; start = list(s.P); low = (c.me.y if c.me else 68) + (3 - s.H * s.grow * .45 if s.deep < 9 else 15)
        for j in range(1, m + 1):
            k = j / m; g = (lerp(l[0], x, k), lerp(l[1], y, k), l[2] + turn * k, lerp(l[3], sh, k)); r = s.root(g); far += math.hypot(r[0] - s.P[0][0], r[1] - s.P[0][1]); seg = s.W * s.grow / n * (1 + s.stretch) * lerp(1, .8, s.belly); P_ = [r]; prev = None
            for i in range(1, n + 1):
                u, v = s.V[i]; w = .55 + .45 * i / n; a = (s.P[i][0] + (wx * w + u * .45) / m, s.P[i][1] + (wy * (1 + i / n * .5) + v * .45) / m); b = P_[-1]; th = math.degrees(math.atan2(a[1] - b[1], a[0] - b[0]))
                if prev is None:
                    rel = wrap(th - g[2]); lo = 24 if s.belly < .5 else 55
                    if abs(rel) < lo: th = g[2] + lo * (1 if rel > 0 else -1)
                    if abs(rel) > 158: th = g[2] + 158 * (1 if rel > 0 else -1)
                else: th = prev + max(-34, min(34, wrap(th - prev)))
                if calm and j == m: th = s.A[i - 1] + max(-28, min(28, wrap(th - s.A[i - 1])))
                prev = th; e = math.radians(th); P_.append((b[0] + math.cos(e) * seg, min(b[1] + math.sin(e) * seg, low)))
                if j == m: s.A[i - 1] = th
            s.P = P_
        s.V = [(max(-7, min(7, a[0] - b[0])), max(-7, min(7, a[1] - b[1]))) for a, b in zip(s.P, start)]; s.speed = far; s.stretch = max(s.stretch * .55, min((.45, .6, .8)[s.level - 1], max(0, far - 9) / 30) if smear or far > 16 else 0)
        rel = wrap(s.A[0] - ang)
        if abs(rel) > 30 and abs(rel) < 150: s.side = 1 if rel > 0 else -1
        a = math.radians(ang); tip = (x + math.cos(a) * (s.L + 4) * sh, y + math.sin(a) * (s.L + 4) * sh); s.tips = (s.tips + [(l, q, smear, m)])[-3:]; s.last = q; s.q = q; s.f = f; s.tip = tip
        s.chv = (s.chv + (-(x - l[0]) * .1 - turn * .02 - s.chain * .25)) * .8; s.chain += s.chv; s.shed()
    def swing_over(s, q, f, smear):                  # after a blow the cloth hangs on the wrong side of its pole: it swings over like a door, the tip last, 8 frames
        l = s.last or q; X, Y = s.root(q); a = math.radians(q[2]); ux, uy = math.cos(a), math.sin(a); want = 1 if s.air[0] - f * 3.5 > 0 else -1; px_, py_ = (-uy, ux) if -uy * want > 0 else (uy, -ux); still = not smear and abs(wrap(q[2] - l[2])) < 9 and uy < -.55 and s.live
        if s.door is None:
            s.wrong = s.wrong + 1 if still and min((p[0] - X) * px_ + (p[1] - Y) * py_ for p in s.P[1:5]) < -1.5 else 0
            if s.wrong < 2: return False
            g = copy.copy(s); g.live = False; g.P = None; g.door = None; g.tips = []; [g.drive(*q, f) for _ in range(12)]; rel = lambda fl, r: [((p[0] - r[0]) * ux + (p[1] - r[1]) * uy, (p[0] - r[0]) * px_ + (p[1] - r[1]) * py_) for p in fl.P]
            s.door = [0, rel(s, s.P[0]), rel(g, g.P[0]), list(s.X), list(g.X), g]; s.stretch = 0
        if smear or not still: s.door = None; s.wrong = 0; return False
        s.door[0] += 1; n = s.N; k = s.door[0] / 8; A, B, XA, XB, g = s.door[1:]; e = [ease(max(0, min(1, k * 1.55 - .55 * i / n))) for i in range(n + 1)]; P_ = [(lerp(u[0], v[0], h) + 3 * math.sin(h * math.pi) * i / n, lerp(u[1], v[1], h)) for i, (u, v, h) in enumerate(zip(A, B, e))]
        s.P = [(X + u * ux + v * px_, Y + u * uy + v * py_) for u, v in P_]; s.V = [(px_ * 4 * (1 - k),) * 1 + (0,)] * (n + 1); s._x = [q[2] + 180] + [XA[i] + wrap(XB[i] - XA[i]) * e[i] if e[i] > .75 or e[i] < .15 else q[2] + 180 for i in range(1, n)]; s._xt = (s.c.t, s.P[1])
        a = math.radians(q[2]); s.tip = (q[0] + ux * (s.L + 4), q[1] + uy * (s.L + 4)); s.tips = (s.tips + [(l, q, False, 2)])[-3:]; s.last = s.q = q; s.f = f; s.speed = 12; s.chain *= .8; s.shed()
        if s.door[0] >= 8: s.A, s.side, s.P, s.V, s.door, s.wrong = list(g.A), g.side, [(p[0] - g.P[0][0] + X, p[1] - g.P[0][1] + Y) for p in g.P], [(0, 0)] * (n + 1), None, 0
        return True
    def shed(s):                                     # what comes off it: a kind a level, a little at rest, a cloud of them in a sweep
        c = s.c; R = random; v = max(0, min(1, (s.speed - 5) / 26)); t = c.t; l = s.level; red = s.red > .5; G = c.me.y if c.me else 68
        if not s.live or s.P[-1][1] > G - 2 or s.burn > .5: return
        def off(kind, k, j, life, **q): i = min(s.N, int(k * s.N)); x, y = s.at(k, j); vx, vy = s.V[i]; shred(c, kind, x, G, G - y, vx * .32 - s.f * .35 + s.air[0] * .06, R.uniform(.1, .5) - vy * .12, life, red=red, **q)
        end = 1 - s.burn - .04
        if l == 1:
            if t % 11 == 0: off('thread', end, R.uniform(-.4, .4), 46)
            if t % 37 == 9: off('rag', end, .2, 50)
            if R.random() < v * 1.3: off('thread', R.uniform(.6, 1) * end, R.choice((-.4, .4)), 40)
            if R.random() < v * .5: off('rag', end, R.uniform(-.3, .3), 44)
        elif l == 2:
            if t % 5 == 0: off('cinder', R.uniform(.72, 1) * end, R.uniform(-.5, .5), R.randint(24, 36))
            if t % 19 == 3: off('scrap', end, R.uniform(-.4, .4), 38)
            for _ in range(round(v * 1.8)): off('cinder', R.uniform(.5, 1) * end, R.choice((-.5, .5, R.uniform(-.5, .5))), R.randint(18, 30))
            if R.random() < v * .6: off('scrap', end, R.uniform(-.5, .5), 32)
        else:
            if t % 7 == 0: off('tongue', R.uniform(.45, .95) * end, -.5, R.randint(20, 28))
            if t % 31 == 5: off('rag', end, R.uniform(-.4, .4), 54)
            for _ in range(round(v * 2.4)): off('tongue', R.uniform(.35, 1) * end, R.choice((-.5, -.5, .5)), R.randint(14, 24))
            if R.random() < v * .5: off('rag', end, R.uniform(-.5, .5), 44)
    def at(s, k, j):                                 # a place on the cloth: k from the pole to the tip, j -.5 the upper hem, .5 the lower
        n = s.N; i = min(n - 1, int(k * n)); u = k * n - i; p, q = s.P[i], s.P[i + 1]; x, y = lerp(p[0], q[0], u), lerp(p[1], q[1], u); a = s.cross(i, u); h = s.high(k) * j; return x + a[0] * h, y + a[1] * h
    def cross(s, i, u):
        if i == s.N - 1: u = 0
        a, b = s.X[i], s.X[min(s.N - 1, i + 1)]; w = a + wrap(b - a) * u; return math.cos(math.radians(w)), math.sin(math.radians(w))
    def high(s, k):
        h = s.H * s.grow; sh = max(.6, s.q[3]); flat = lerp(sh, 1, min(1, k * 3)); p = (1 - .72 * k, 1 - .06 * k, 1 + .08 * k)[s.level - 1]
        return h * flat * lerp(p, 1.28 * math.sqrt(max(0, 1 - (max(0, k - .2) / .8) ** 2.3)) * (.82 + k * .5), s.belly)
    @property
    def X(s):                                        # the way down across the cloth at every knot, turned from the pole's own to square on the rope
        if getattr(s, '_xt', None) == (s.c.t, s.P[1]): return s._x
        w = s.q[2] + 180; out_ = [w]
        for i in range(1, s.N): to = s.A[i - 1] + 90 * s.side; w += max(-38, min(38, wrap(to - w))); out_.append(w)
        s._xt = (s.c.t, s.P[1]); s._x = out_; return out_
    def pic(s, k, i, j, h, dip):                     # the drawing on it: i px from the pole, j px from its middle, h its height there
        l = s.level; red = k < s.red * 1.04; K, N_ = ('r', 'w') if red else ('k', 'w' if l == 1 else 'n'); S = (SK1, SK2, SK3)[l - 1]; w = len(S[0]); sx = math.floor(i - (3.5, 4, 6)[l - 1] - s.belly * 3); sy = math.floor(j + len(S) / 2 - (l == 3) * .5); e = h / 2 - abs(j)
        if l == 3 and sy >= 12: sy -= s.jaw; sy = 11 if sy < 12 else sy
        if 0 <= sx < w and 0 <= sy < len(S) and S[sy][sx] != '.':
            q = S[sy][sx]
            if q == 'k': return 'k'
            if q == 'e': return 'k' if s.full < .97 else ('W' if s.c.t // 4 % 3 else 's') if red else 'W' if s.c.t // 5 % 4 else 'y'
            on = (len(S) - sy) / len(S) <= s.full + .02 or s.full > .97
            if l == 2 and (sx < 6 or sx > 14): return q if q in 'ur' else 'y' if dip > .8 else q    # the blades are steel, never part of the count
            if not on: return ('b', 'b', 'b')[l - 1] if not red else 'k'
            return q if q == 's' else ('W' if dip < .9 else 'y') if not (red and dip > .9) else 'e'
        if l == 1 and .52 < k < .68 and -2.5 < j < 1.5: return 's' if int(i * 1.01) % 2 and (k < .55 or k > .65 or j > .6 or j < -1.6) else 'u'      # a patch, sewn on
        if l == 2 and e < 1.6: return 'k' if red else 'r'
        if l == 3 and e < 2.4: return ('k' if e < 1.2 else 'o') if red else ('b' if e < 1.2 else 'n')
        if l == 1 and red and e < 1: return 'w'
        return N_ if dip > (.62 if l < 3 else .5) else ('o' if red and dip < -.93 and l > 1 else K)
    def px(s):                                       # the cloth and its fire, world px
        l, t = s.level, s.c.t; W = s.W * s.grow; L = W * (1 + s.stretch); cloth, fire, edge_ = {}, {}, []; end = 1 - s.burn; amp = (1.5, 2.1, 2.8)[l - 1] * (1 - .7 * s.belly); ph = t * .5; st = s.stretch; lit = s.red > .5; nI = round(L * (2.4 if not s.door else 4.5))
        for a in range(nI + 1):
            k = a / nI
            if k > end: break
            i = k * W; n = s.N; g = min(n - 1, int(k * n)); u = k * n - g; p, q = s.P[g], s.P[g + 1]; x, y = lerp(p[0], q[0], u), lerp(p[1], q[1], u); X, Y = s.cross(g, u); h = s.high(k); wide = max(2, round(h * 2.2)); wa = amp * min(1, k * 1.5) * (1 + .4 * k)
            for b in range(wide + 1):
                j = (b / wide - .5) * h; v = b / wide; f = i * (.42 if l == 1 else .34 if l == 2 else .27) - ph - v * 1.1; o = math.sin(f) * wa; dip = math.cos(f) * min(1, .35 + k * 2) if s.belly < .6 else (abs(v - .5) * 2.1 + k * .5 - .2) * .7 * (1 if int(abs(math.degrees(math.atan2(j, i + 6))) / 14) % 2 else .4)
                rag = noise2(int((v * h) // (2 if l == 1 else 3)), 7, l); cut = False
                if s.burn > .02: cut = k > end - .09 * noise2(int(v * h // 2), t // 3, 2)
                elif s.belly < .5:
                    if l == 1: cut = k > .8 and int(v * h) % 3 == 1 and rag * .2 + .8 < k
                    elif l == 2: cut = k > .74 + .26 * rag or (abs(k - .8) < .035 and abs(v - .3) < .07) or (abs(k - .66) < .03 and abs(v - .84) < .05)
                    else: cut = abs(v - .5 + .04 * math.sin(k * 9)) < max(0, k - .6) * .62 or k > .86 + .14 * rag or (abs(k - .73) < .02 and abs(v - .12) < .05)
                if st > .2 and k > .62 and noise2(int(v * h * .5), 3, 9) < (k - .62) * 1.8 * min(1, st * 1.6): cut = True
                if cut: continue
                c = s.pic(k, i, j, h, dip) if st < .5 or k < .5 else s.pic(k, i, j, h, math.sin(v * 17)); zy = y + Y * (j + o); G = (s.c.me.y if s.c.me else 68) + max(1, s.deep - 2); zy = zy if zy < G else G + (zy - G) * .22 + .9 * math.sin(k * 17); z = (round(x + X * (j + o)), round(zy))
                if l > 1 and s.burn <= .02 and s.belly < .5 and k > .74 and noise2(z[0], z[1] + t // 4, 3) < (.18 if l == 2 else .08) and (k > .7 + .26 * rag): c = ('s' if t // 3 % 2 else 'o') if l == 2 or lit else 'y'
                if s.burn > .02 and k > end - .14: c = 'W' if k > end - .05 else 's' if k > end - .09 else 'o'
                cloth[z] = c
                if l == 3 and (b == wide or (b == 0 and k > .25)) and a % 2 == 0: edge_.append((x + X * (j + o), y + Y * (j + o), k, b == 0))
                elif l > 1 and s.burn > .02 and k > end - .12: edge_.append((x + X * (j + o), y + Y * (j + o), 1, True))
        for x, y in {(x + a, y + b) for x, y in cloth for a, b in N4} - cloth.keys():      # no thread of grass shows through a stretched or turning cloth
            q = [cloth[v] for v in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)) if v in cloth]
            if len(q) > 2: cloth[x, y] = q[0]
        if s.door: edge_ = []
        A, B, C = ('s', 'o', 'r') if lit or l < 3 else ('W', 'y', 'b')
        for x, y, k, top in edge_:                   # cold fire lies along the hem and licks up and back
            m = noise2(int(k * W * .45), t // 3, 6 + top); m = max(0, m - .42) * 1.7; far = (1 + 7.5 * m * (1.5 if s.hot > 0 else 1) * (.35 + .8 * k)) * (1 if top else .6); vx, vy = s.V[-1]; d = math.hypot(-s.f * 2 + vx * -.3, -3 if top else 1.2) or 1; ux, uy = (-s.f * 1.6 - vx * .3 + math.sin(t * .4 + k * 9)) / d, (-2.8 if top else 1.1) / d
            for r in range(round(far) + 1): fire.setdefault((round(x + ux * r), round(y + uy * r + (r * r * -.1 if not top else 0))), A if r < far * .35 else B if r < far * .8 else C)
        if l == 1 and s.burn < .02 and s.belly < .5:       # three threads hang on at its end, each on its own way
            for a, (j, n) in enumerate(((-.4, 7), (.1, 10), (.45, 6))):
                x, y = s.at(.97, j); e = math.radians(s.A[-1])
                for i in range(n): o = math.sin(i * .7 - t * .55 + a * 2) * min(1.6, i * .3); cloth.setdefault((round(x + math.cos(e) * i - math.sin(e) * o), round(y + math.sin(e) * i + math.cos(e) * o + i * i * .02)), 'w' if i % 5 > 2 else 'k')
        s.cloth = cloth; return cloth, fire
    def poled(s, at, ang, sh):                       # the pole in his fist, px round his own feet
        l, L, back = s.level, s.L * sh, s.back; red = s.red > .5; dn = -math.sin(math.radians(ang)); back = min(back, max(2.5, (.6 - at[1] - s.c.me.lift * 0) / dn)) if dn > .2 else back
        def fn(u, v):
            if u < -back * (1 if l < 3 else 1) or u > L + 13: return
            if l == 1:
                if u <= L: return ('o' if int(u + 40) % 9 == 0 else 'u') if abs(v) <= .5 else 'n' if L - 3 < u and abs(v) < 1.2 else None
                q = (u - L) / 7; w = 2.1 * math.sin(min(1, q * 1.5 + .12) * math.pi * .5) * (1 - q) ** .6 if q < 1 else 0; return ('W' if v < 0 else 'y') if w > .3 and abs(v) <= w else None
            if l == 2:
                if u <= L: return ('r' if 1.5 < (u + 40) % 11 < 3.6 else 'o' if v < 0 else 'u') if -1 < v <= .6 else None
                q = u - L
                if q < 2 and abs(v) < 2: return 's'
                if abs(abs(v) - 3 - (q - 2) * -.7) < .95 and 0 <= q < 4.5 and abs(v) < 4.4: return 'y'
                w = 1.9 * (1 - q / 11) if q < 11 else 0; return ('W' if v < 0 else 'y') if abs(v) <= w and w > .25 else None
            if u <= L: return ('s' if (u + 40) % 13 < 2 else 'u' if v < 0 else 'w') if -1.1 < v <= 1 else None
            q = u - L
            if q < 2.6: return ('W' if v < -1 else 's' if v < 1 else 'o') if abs(v) <= 2.6 else None
            for g in (-1, 1):                        # two horns, the blade between them
                if abs(v * g - (1.4 + 3.6 * math.sin(min(1, (q - 2) / 7) * 2.4))) < 1.05 and 2 <= q < 9: return 's' if g < 0 else 'o'
            w = 1.7 * math.sin(min(1, (q - 1.5) / 6) * 1.6) * min(1, (12.6 - q) / 5) if 2 < q < 12.6 else 0; return ('W' if v < 0 else 's') if w > .3 and abs(v) <= w else None
        return ink(shape(fn, ang, (L + 14, 6), at))
    def arcs(s):                                     # the pole head's own way through the air: thin, level by level broader
        out_ = {}; l = s.level; T = [q for q in s.tips if q[2]]
        if not T or not s.tips[-1][2] and len(T) < 1: return out_
        seg = []
        for a, b, _, m in T: turn = wrap(b[2] - a[2]); M = max(4, round(abs(turn) * .8)); seg += [(lerp(a[0], b[0], i / M), lerp(a[1], b[1], i / M), a[2] + turn * i / M, lerp(a[3], b[3], i / M)) for i in range(M)]
        n = len(seg); tone = (('W', 'y', 'n'), ('s', 'o', 'r'), ('W', 'y', 'b') if s.red < .5 else ('W', 's', 'r'))[l - 1]; W = (3, 5, 8)[l - 1]
        for i, (x, y, a, sh) in enumerate(seg):
            k = (i + 1) / n; w = W * k ** 1.3; e = math.radians(a)
            for r2 in range(round(w * 2) + 1):
                r = s.L + (6, 9, 11)[l - 1] - r2 / 2; q = r2 / 2 / max(1, W)
                if l > 1 and k < .5 and noise2(i // 5, r2 // 2, 2) > k * 2: continue
                out_[round(x + math.cos(e) * r * sh), round(y + math.sin(e) * r * sh)] = tone[0] if q < .3 and k > .45 else tone[1] if q < .7 and k > .25 else tone[2]
        return out_
    def draw(s, sc, y, z=-3):
        if not s.P: return
        cloth, fire = s.px(); arc = s.arcs(); Y = round(y); f = {q: v for q, v in fire.items() if q not in cloth}; rim = {}
        for (a, b) in f:
            for d, e in N4: rim.setdefault((a + d, b + e), 'n' if s.red < .5 else 'w')
        out_ = {**rim, **f, **ink(cloth)} if f else ink(cloth)
        sc.put(Cell({(a, b - Y): v for (a, b), v in out_.items() if b <= Y + s.deep + 5}, True), 0, Y, shadow=False, z=z)
        if arc: sc.put(Cell({(a, b - Y): v for (a, b), v in ink(arc).items() if b <= Y + s.deep}, True), 0, Y, shadow=False, z=z + .1)
        if s.level == 3 and s.live:                  # a chain hangs under the cloth and swings
            x, y0, a, sh = s.q; e = math.radians(a); r = (s.L - s.H * s.grow - 2) * sh; X0, Y0 = x + math.cos(e) * r, y0 + math.sin(e) * r; ch = {}; w = math.radians(90 + s.chain * 9)
            for i in range(13): g = w + s.chain * .02 * i; ch[round(X0 + s.f * 3 + math.cos(g) * i), round(Y0 + math.sin(g) * i)] = ('y', 'y', 'W', 'b')[i % 4]; ch.setdefault((round(X0 + s.f * 3 + math.cos(g) * i) + 1, round(Y0 + math.sin(g) * i)), 'b') if i % 4 > 1 else None
            sc.put(Cell({(a, b - Y): v for (a, b), v in ink(ch).items() if b <= Y}, True), 0, Y, shadow=False, z=.6)
class Planted(Act):                                  # the pole stands in the turf by itself
    def __init__(s, c, fl, x, y): super().__init__(c, {}, x, y, 'right'); s.fl, s.lean = fl, 0; c.acts.append(s); fl.last = None
    def tick(s):
        if not s.hidden: s.lean *= -.82; s.fl.drive(s.x, s.y - 8, -90 + s.lean * 9, 1, 1)
    def draw(s, sc):
        if s.hidden: return
        sc.flat(Cell({(x, y): 'w' if abs(x) + abs(y) * 2 < 4 else 'g' for x in range(-6, 7) for y in range(-2, 3) if abs(x) + abs(y) * 2 < 7}), s.x, s.y); s.fl.draw(sc, s.y, -5); sc.put(Cell({q: v for q, v in s.fl.poled((0, -8), -90 + s.lean * 9, 1).items() if q[1] <= 1}, True), s.x, s.y, shadow=False, z=-4.5)
REST = (P(near=(9, -5), far=(11, -9), feet=F_(4, -4)), P(near=(9, -5), far=(11, -9), feet=F_(5, -4)), P(near=(9, -5), far=(11, -10), feet=F_(5, -5)))      # both fists low before him: his face is free
RANG = (-66, -78, -86)
def bear(me, fl): me.flag = fl; me.weapon = lambda at, ang: fl.poled(at, *me.scr(ang)); me.reach_, me.base = fl.L, 13; me.rest = REST[fl.level - 1]; me.restang = RANG[fl.level - 1]; me.trail = []; fl.last = None; fl.air = (0, 0)
def warm(c, me, fl):                                 # the picture opens in the middle of its life: the cloth settled, a few pieces already on their way
    for i in range(44):
        c.t = i; me.tick_flag(False); [(b.update(t=b['t'] + 1), fly(b)) for b in getattr(c, 'shreds', [])]
    c.t = 0; c.bits = []; fl._xt = None; c.shreds = [b for b in getattr(c, 'shreds', []) if b['t'] < b['life']]
def flag_stage(level, foes=(), x=46):
    c = Stage(seed=20 + level); Y0 = (72, 76, 78)[level - 1]; me = Cap(c, x, Y0, 'tricorn', level); fl = Flag(c, level); bear(me, fl); me.p = me.rest; me.ang = me.restang; warm(c, me, fl); return c, me, fl, [Mob(c, f[0], f[1] + Y0 - 68, *f[2:]) for f in foes]
def arms(level):
    c, me, fl, _ = flag_stage(level, (), 48)
    def run():
        yield from me.stand(24)
        for i in range(14): fl.air = (-2.2 * math.sin(i / 14 * math.pi), -.9); fl.hot = 2 if level == 3 else 0; fl.jaw = (0, 1, 2, 2, 1, 1, 2, 3, 3, 2, 1, 1, 0, 0)[i]; yield
        fl.air = (0, 0); yield from me.stand(8); yield from me.go(26, 1.1); yield from me.stand(6); yield from me.go(44, 2.7, True, P(sink=1, near=(7, -13), far=(9, -18), lean=.2)); yield from me.settle(8); yield from me.stand(16)
    return film(c, run())
def pick(level, kind):                               # a: short, broad, a saw back at 2, a clipped gold point at 3; b: long, slim, bent like a wave
    L = {'hanger': (15, 17, 18), 'sabre': (19, 21, 23)}[kind][level - 1]; hang = kind == 'hanger'
    def fn(u, v):
        if -3.5 <= u < 0 and abs(v) <= .9: return 'u' if hang else 'n'
        if 0 <= u < 1.6: return 's' if abs(v) <= 3 - (not hang) * .6 else None
        if -3 <= u < 0 and 1.6 < v <= 3: return 's' if u > -2.4 else 'o'
        if not 1.6 <= u <= L: return
        k = u / L
        if hang:
            v += 1.6 * k * k; w = 1.7 + 1.3 * k if k < .74 else 3.2 * (1 - k) / .26; lo = -w if k < .74 else -w * .4
            if level > 1 and k < .72 and int(u) % 4 == 0 and v < -w + 1.2: return
            return None if v > w or v < lo else 'W' if v > w - 1.3 else 's' if level == 3 and abs(v + .5) < .7 and .12 < k < .8 else 'y' if v > lo + 1.1 else 'b'
        v += 7.5 * k * k - 2.4 * k; w = 1.35 * min(1, (1 - k) * 6 + .3) + (.9 if level > 1 and .62 < k < .8 else 0)
        if level == 3 and .8 < k < .9 and -3.4 < v < -w: return 'y'
        return None if abs(v) > w else 'W' if v > -.1 else 'y' if level < 3 or int(u) % 3 else 'g'
    return (lambda at, ang, sh=1: ink(shape(lambda u, v: fn(u / max(.3, sh), v), ang, (L + 2, 6), at))), L
def jab(c, me, l=26, y=0, tone='Wyb', w=2.6):        # a thrust's own smear: a long thorn that thins from behind
    t0 = c.t; X, Y, U = me.world(me.tip()); f = me.f
    def d(sc, t):
        k = t - t0
        if k > 3: return
        a0 = k * l * .26; sc.put(Cell(ink({((-l + i) * f, j): tone[0] if abs(j) < 1 and i > l * .5 else tone[1] if i > l * .35 else tone[2] for i in range(round(a0), l) for j in range(-3, 4) if abs(j) <= w * (i / l) ** 1.3 * (1 - k * .22) and i < l - abs(j) * 2}), True), X, Y + 1, lift=U + y, shadow=False, z=2)
    c.each.append(d)
def struck(c, me, reach, dy, fn, back=0):            # everybody the blow meets
    got = ahead(c, reach, dy, back); [fn(f) for f in got]; c.jolt = max(c.jolt, 2 if got else 0); c.stop = max(c.stop, 2 if got else 0); return got
def blind(c, foe):                                   # walks into the others
    r = random.Random(foe.x); goal = [(foe.x + 20, foe.y + 6)]
    def way():
        if c.t % 26 == 0: goal[0] = (foe.x + r.choice((-26, 24, 20)), 66 + r.uniform(-12, 12))
        return goal[0]
    foe.way = way; foe.speed = .9
def gust(c, x, y, r, n=14):                          # one breath of wind along the ground: the grass lies down in a wave that runs out from the pole
    t0 = c.t; R = random.Random(c.t); S_ = [(i * math.tau / 26 + R.uniform(-.1, .1), R.uniform(-13, 4), R.randint(3, 7)) for i in range(26) if R.random() < .6]
    def d(sc, t):
        k = (t - t0) / n
        if k > 1: return
        px = {}; q0 = 9 + (r - 9) * (1 - (1 - k) ** 1.7)
        for a, o, l in S_:
            q = q0 + o; bx, by = math.cos(a) * q, math.sin(a) * q * .42; f = 1 if bx > 0 else -1
            if k > .7 and int(a * 9) % 3 < (k - .7) * 10: continue
            for i in range(round(l * (1 - k * .3))): px[round(bx + i * f), round(by - max(0, 1.6 - i * .7))] = 'g'; px.setdefault((round(bx + i * f), round(by - max(0, 1.6 - i * .7)) + 1), 'g' if i < 2 else 'l')
        sc.flat(Cell(px, True), x, y)
    c.each.append(d)
def shadow_skull(c, x, y, t0, n=46):                 # the flag's own skull as a shadow on the field, 68 px wide, before his feet; it opens from the brow down, its eyes stay grass
    def d(sc, t):
        k = t - t0
        if k > n: return
        g = EASE['out'](min(1, k / 9)); px = {}; gone = max(0, k - n + 12) / 12; jaw = 1 if k % 8 < 4 else 0
        for a in range(-34, 35):
            for b in range(-9, 25):
                head = math.hypot(a / 33, (b - 4) / 12) < 1; bite = abs(a) < 19 and 12 < b < 23 + jaw - abs(a) // 9 and not (b > 17 and (a + 40) % 8 < 2) and b != 17 + jaw
                eye = math.hypot((abs(a) - 14) / 7.5, (b - 6 + (abs(a) - 14) * .15) / 4.4) < 1; nose = 9 < b < 14 and abs(a) < (b - 8) * .8
                if (head or bite) and not eye and not nose and (b + 9) / 33 < g and kept(a + round(x), b + round(y), 1.4 - gone * 1.5): px[a, b] = 'n'
                elif eye and g > .7 and math.hypot((abs(a) - 14) / 3, (b - 7) / 2) < 1 and gone < .4: px[a, b] = 'y' if (k // 3 + a) % 5 else 'W'
        sc.flat(Cell(px), x, y)
    return d
def torn(c, x, y, l=10, way=-1, life=30):            # what his run or the pole does to the turf: grass laid flat, a few clods, uneven, soon up again
    t0 = c.t; R = random.Random(round(x * 13) + t0); S_ = [(R.uniform(-l, l) * R.uniform(.3, 1), R.randint(-3, 3), R.randint(2, 4), R.random(), R.uniform(.35, 1) * life) for _ in range(round(l * .9))]
    def d(sc, t):
        px = {}
        for a, b, n, q, end in S_:
            k = (t - t0) / end
            if k >= 1: continue
            n = n if k < .6 else n - 1; a = round(a)
            for i in range(n): px[a + i * way, b - (i > 1)] = 'g'
            if q < .3 and k < .7: px[a, b] = 'w'; px[a - way, b] = 'w' if q < .15 else 'g'; px[a, b + 1] = 'g'
        sc.flat(Cell(px), x, y) if px else None
    c.each.append(d)
def driven(f, x, level, far=38):                     # its wind: the first gust throws them back to where it ends; there they lean into it and slide on the spot
    r = random.randrange(16); w = 1 if f.x > x else -1
    def way():
        d = abs(f.x - x); f.dir = 'left' if w > 0 else 'right'; f.steps += 1; n = f.c.t + r; f.vx = w * max(-.9, min(2.2, (far + 1.5 * math.sin(n * .4) - d) * .3))
        if d < far - 3: f.lv += .022 * w; f.c.dust(f.x, f.y, 4, w) if n % 5 == 0 else None
        else: f.lv -= .012 * w; f.c.dust(f.x + 4 * w, f.y, 3, w) if n % 16 == 2 else None
    f.way = way; f.speed = .5
RED = lambda fl: fl.red > .5
def flames(c, x, y, l, life=22, tones='Wyb', n=None, high=5, wide=6):       # small fires that stand in the grass, lick, and go out one by one
    t0 = c.t; R = random.Random(round(x * 7) + t0); S_ = [(R.uniform(-l, l), R.uniform(-wide, wide) * .5, R.uniform(.35, 1) * life, R.uniform(.5, 1) * high, R.randint(0, 9)) for _ in range(n or round(l * .5))]
    def d(sc, t):
        k = t - t0
        for a, b, end, h, w in S_:
            if k >= end: continue
            q = k / end; H = max(1, h * min(1, .4 + k / 3) * (1 - q * q)); px = {}
            for r in range(round(H) + 1):
                o = math.sin((t + w) * .8 + r * .7) * r * .3; m = r / max(1, H)
                for i in ((-1, 0, 1) if m < .45 and H > 2 else (0,)): px[round(o) + i, -r] = tones[0] if m < .35 and i == 0 else tones[1] if m < .7 else tones[2]
            sc.put(Cell({**{(u + i, v + j): 'n' if tones[0] == 'W' and tones[1] == 'y' else 'w' for u, v in px for i, j in N4}, **px}, True), x + a, y + b, shadow=False, z=-1)
    c.each.append(d)
def mark(c, me, fl, r, back=False):                  # where the hem went over the grass: laid flat; scorched; a row of cold fire
    f = me.f; l = fl.level; warm = RED(fl) or l < 3
    for i in range(5):
        a = math.radians((-60 + 30 * i) + 0); x, y = me.x + f * math.cos(a) * r * .8 * (-1 if back else 1), me.y + math.sin(a) * r * .2 + 3
        torn(c, x, y, 6, f, 26)
        if l == 2 or (l == 1 and RED(fl)): c.burst('ember', x, y, 1, 2, 1, lift=.8, life=16, rest=16, streak=0)
        if l == 3 and i in (1, 2, 3): flames(c, x, y, 6, 24, 'Wso' if warm else 'Wyb', 4)
def smart(c, fl, f, way=1, size=1.0, wind=False):    # what a hit of this flag tears loose: threads and rags; cinders and burning scraps; tongues of cold fire
    l = fl.level; red = RED(fl); kinds = (('thread', 'rag', 'thread'), ('cinder', 'cinder', 'scrap'), ('tongue', 'tongue', 'rag'))[l - 1]
    for i in range((6, 6, 8)[l - 1] if not wind else 2 + l): a = math.radians(-20 - 130 * (i + .5) / (4 + l * 2)); v = random.uniform(1.2, 2.8) * size ** .4; shred(c, kinds[i % 3], f.x + math.cos(a) * 5 * way, f.y + 1, f.high + f.lift - math.sin(a) * 5, math.cos(a) * v * way + way * 1.4, -math.sin(a) * v * (.5 if kinds[i % 3] in ('cinder', 'tongue') else .9), random.randint(18, 28), red=red, z=1)
    if wind: return
    if l == 3: crown(c, f, 11 * size ** .5, 'Wsor' if red else 'Wyyb')
    elif red or l == 2: crown(c, f, 9 * size ** .5, 'Wsor')
def crown(c, f, r, tones, n=4):                      # tongues of fire that burst off the body to all sides, thin out from the middle
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = t - t0
        if k >= n: return
        px = {}; g = (.6, 1, 1.12, 1.15, 1.1)[k]; hole = (0, .15, .5, .66)[k]
        for a in range(-26, 27):
            for b in range(-22, 23):
                q = math.hypot(a, b); an = math.atan2(b, a); R = r * g * (.4 + .95 * noise2(int((an + 4) * 2.4 + k * .3), seed)) * (1.15 if b < 0 else .8)
                if q > R or q < R * hole: continue
                m = q / R; px[a, b] = tones[0] if m < .5 else tones[1] if m < .7 else tones[2] if m < .88 else tones[3]
        sc.put(Cell(ink(px) if k < 4 else px, True), f.x, f.y + 2, lift=f.high + f.lift, shadow=False, z=-.4)
    c.each.append(d)
def hood(foe, level):                                # the cloth stays on its head, skull and all
    t0 = foe.c.t; top = -15 if not foe.big else -25
    def d(f):
        px = {}
        for x in range(-7, 8):
            for y in range(0, 11 - abs(x) // 3 + (x * 5 + foe.c.t // 5) % 3): px[x, top + y] = 'n' if (x + y // 3 + foe.c.t // 6) % 6 == 0 else 'k'
        for y, r in enumerate(SK1):
            for x, q in enumerate(r):
                if q in 'Wk': px[x - 3 - foe.f, top + 2 + y] = q if q == 'W' else 'k'
        if level > 1: px.update({(x, max(y for u, y in px if u == x)): 'r' for x in range(-7, 8)})
        return px
    foe.over.append(d)
def hits(c, me, fl, push=2, reach=None, dy=15, up=0, back=0, ang=1, size=1, stop=1, fill=0, do=None, spin=0, stun=16):       # everybody the blow meets
    got = ahead(c, reach or fl.L + 13, dy, back)
    for i, f in enumerate(sorted(got, key=lambda f: -abs(f.x - me.x))): w = 1 if f.x > me.x else -1; f.hit(push * w * (1 - .25 * i), 0, up and up * (1 - .2 * i), stun, spin * w, ang, size, scrap=not f.big or size > 1.2); smart(c, fl, f, w, size); do(f) if do else None
    c.stop = max(c.stop, stop if got else 0); c.jolt = max(c.jolt, 2 if got else 0)
    if got: fl.hot = 5
    if got and fill: wake(c, me, fl, fill)
    return got
def wake(c, me, fl, k):                              # a hit fills the skull a step, from the jaw up, and it stays; full, its eyes light and the hem flares
    was = getattr(fl, 'sum', fl.full); fl.sum = min(1, was + k)
    if fl.sum > was: c.go(eased(fl, 'full', fl.sum, 4))
    if was < .97 <= fl.sum: fl.hot = 14; c.go(flare_(c, fl))
def flare_(c, fl, n=8):
    for i in range(n):
        fl.jaw = (1, 2, 3, 3, 2, 2, 1, 0)[i]; fl.grow = max(fl.grow, 1) if fl.grow > 1.1 else 1 + .1 * math.sin((i + 1) / n * math.pi)
        if fl.P and i % 2 == 0: p = fl.at((.3, .8, .5, .95)[i // 2], -.5); shred(c, ('thread', 'cinder', 'tongue')[fl.level - 1], p[0], c.me.y, c.me.y - p[1], random.uniform(-.8, .8), 1.2, 22, red=RED(fl))
        yield
def spend(c, me, fl, n=6):                           # the white runs off the cloth into the blow
    a = fl.full; fl.sum = 0; fl.lit = a
    for i in range(n):
        fl.full = a * (1 - (i + 1) / n) if a else 0
        for _ in range(round(3 * a)): p = fl.at(random.uniform(.08, .5), random.uniform(-.4, .4)); q = fl.tip; d = math.hypot(q[0] - p[0], q[1] - p[1]) or 1; shred(c, 'bone', p[0], me.y, me.y - p[1], (q[0] - p[0]) / d * 4.5, -(q[1] - p[1]) / d * 2 + .6, random.randint(12, 20), z=1)
        yield
def struck_white(c, f, w, k):                        # and bursts out of the foe
    for i in range(round(9 * k)): a = math.radians(random.uniform(-80, 30)); v = random.uniform(2, 4.4); shred(c, 'bone', f.x, f.y + 1, f.high + f.lift, math.cos(a) * v * w, -math.sin(a) * v * .8 + .5, random.randint(16, 26), z=1.2)
def hop(me, dx=24, n=7):                             # back out of reach, his face to them, the flag before him
    c = me.c; me.solid = False; c.dust(me.x + 4 * me.f, me.y, 6, me.f); torn(c, me.x, me.y + 1, 8, me.f)
    yield from me.play(Key(P(sink=4, lean=.1, near=(8, -7), far=(10, -9), feet=F_(6, -4)), 2, -72), Key(P(sink=0, lean=-.24, near=(8, -9), far=(10, -12), feet=((9, -3), (1, -4)), plait=5, tail=2, hat=(1, -1)), n, -84, -dx * .85, 'out', lift=4), Key(P(sink=5, lean=.08, near=(8, -7), far=(10, -9), feet=F_(6, -7)), 3, -80, -dx * .15, lift=0)); me.solid = True; c.dust(me.x - 5 * me.f, me.y, 7, -me.f)
def low(c, me, fl, on=None, n=6):                    # knee high past his boots: the hem mows the grass and their legs; they go down
    a0 = me.ang; yield from me.play(Key(P(sink=1, lean=-.16, near=(-7, -11), far=(0, -12), feet=F_(3, -8), tail=2), n, -196, -2)); fl.deep = 13
    for i, _ in enumerate(me.play(Key(P(sink=6, lean=.3, near=(9, -8), far=(4, -8), feet=F_(13, -9), tail=7, plait=3), 4, -352, 8, 'line', True))):
        me.to = .75; (i == 2) and on and on(); a = math.radians(me.ang); x = me.x + math.cos(a) * fl.L * .8 * me.f; y = me.y + 4 - math.sin(a) * 7; torn(c, x, y, 8, me.f, 34); blown(c, x, y, 2, me.f, 26, 1, 3, 3, 13, 4); yield
    me.ang += 360; fl.last = (*fl.last[:2], fl.last[2] + 360 * me.f, fl.last[3]); fl.tips = []; yield from me.play(Key(P(sink=6, lean=.24, near=(8, -9), far=(3, -9), feet=F_(13, -9), tail=3), 4, -6, 1, 'out')); me.to = 0; fl.deep = 3
def scoop(c, me, fl, on=None, n=6):                  # the pole's head goes into the turf before him, then up: the cloth comes up under the wind like a net
    yield from me.play(Key(P(sink=5, lean=.3, near=(7, -8), far=(-1, -10), feet=F_(10, -8)), n, 24, 3)); x, y, _ = me.world(me.tip()); torn(c, x - 6 * me.f, me.y + 3, 10, me.f, 36); c.thud(x - 6 * me.f, me.y + 2, .5); fl.air = (me.f * 13, -3)
    for i, _ in enumerate(me.play(Key(P(sink=0, lean=-.16, near=(6, -14 if fl.level > 2 else -18), far=(1, -12), feet=((10, -2), (-7, 0)), tail=3), 4, -84, 4, 'line', True))): (i == 1) and on and on(); blown(c, x - me.f * 5 * i, me.y + 2, 3 + 7 * i, me.f, 12, 1, 3, 3, 15, 7); yield
    yield from me.play(Key(P(sink=1, lean=-.26, near=(3, -14 if fl.level > 2 else -18), far=(-2, -12), feet=((9, -2), (-7, 0))), 5, -96, 0, 'out')); fl.air = (0, 0)
def sailfall(c, me, fl, on):                         # the filled sail takes him off his feet; he comes down with all of it
    fl.air = (me.f * 12, -5); yield from me.play(Key(P(sink=4, lean=.1, near=(6, -11), far=(5, -8), feet=F_(7, -7)), 4, -72, 2), Key(P(sink=0, lean=-.2, near=(8, -13), far=(6, -9), feet=((8, -5), (2, -3)), tail=8, plait=-3, hat=(0, -1)), 6, -80, 15, 'out', lift=9)); torn(c, me.x - 12, me.y + 1, 8, -1); yield from me.play(Key(P(sink=0, lean=-.24, near=(4, -17), far=(3, -13), feet=((7, -4), (1, -3)), tail=9, hat=(0, -2)), 4, -112, 5, 'out', lift=8))
    fl.air = (0, 0); yield from me.play(Key(P(sink=6, lean=.42, near=(10, -9), far=(5, -8), feet=F_(13, -9), tail=7), 3, 4, 9, 'into', True, lift=0)); on(); X, Y, U = me.world(me.tip()); c.jolt = 6; c.stop = 3; c.thud(X - 6 * me.f, me.y + 1, 1); torn(c, X - 9 * me.f, me.y + 2, 16, me.f); [blown(c, X - 12 * me.f, me.y + d, 3, g, 34, fl.level, 4, 5, 16, 5) for g, d in ((1, -4), (1, 5), (-1, 3))]; yield from me.play(Key(P(sink=6, lean=.36, near=(9, -8), far=(4, -7), feet=F_(13, -9)), 6, 1))
def wide(c, me, fl, n=(7, 3, 4), on=None, go=7):     # level across, both hands, the cloth after it like a wing
    a = me.ang; yield from me.play(Key(P(sink=0, lean=-.04, near=(1, -20), far=(5, -18), feet=F_(4, -5)), 3, max(-126, a - 60)))
    for i, _ in enumerate(me.play(Key(P(sink=2, lean=-.14, near=(-8, -12), far=(-3, -14), feet=F_(3, -8), tail=2), max(4, n[0] - 3), -190, -2))): me.to = .55 * (i > 0); yield
    yield from me.play(Key(P(sink=3, lean=.28, near=(9, -12), far=(4, -12), feet=F_(11, -8), tail=5), n[1], 4, go, 'line', True)); on and on(); mark(c, me, fl, fl.L); yield from me.play(Key(P(sink=3, lean=.2, near=(8, -13), far=(3, -13), feet=F_(11, -8), tail=3), n[2], -24, 1, 'out')); me.to = 0
def over(c, me, fl, n=(4, 3, 5), on=None):           # out of the low end up over his shoulder: the cloth goes over the foe's head
    yield from me.play(Key(P(sink=4, lean=.22, near=(6, -8), far=(-1, -9), feet=F_(9, -8)), n[0], 10, 2), Key(P(sink=1, lean=.02, near=(6, -17), far=(0, -14), feet=((9, -1), (-7, 0))), 1, -24, 2, 'line', True)); on and on(); yield from me.play(Key(P(sink=0, lean=-.12, near=(4, -20), far=(-1, -15), feet=((8, -1), (-7, 0)), tail=3), n[1] - 1, -96, 1, 'line', True), Key(P(sink=0, lean=-.18, near=(0, -20), far=(-5, -14), feet=((8, -1), (-7, 0))), n[2], -122, 0, 'out'))
def point(c, me, fl, n=(6, 2, 6), go=13, on=None, tone=None):       # the whole man behind the point
    yield from me.play(Key(P(sink=2, lean=-.17, near=(-7, -10), far=(4, -12), feet=F_(3, -8), elbow=-1), n[0], -5, -4), Key(P(sink=4, lean=.42, near=(10, -11), far=(3, -11), feet=F_(14, -10), tail=7), n[1], 0, go, 'line', True)); jab(c, me, fl.L + 8, 0, tone or ('Wyn', 'Wso', 'Wyb' if not RED(fl) else 'Wso')[fl.level - 1], 1.6 + fl.level * .7); on and on(); yield from me.play(Key(P(sink=4, lean=.36, near=(9, -11), far=(3, -11), feet=F_(14, -10)), n[2], -2, 2))
def slam(c, me, fl, n=(7, 3, 7), on=None, go=9, during=None):      # up behind him, hung, then all of it over his head into the turf before him
    yield from me.play(Key(P(sink=0, lean=-.26, near=(-2, -21), far=(3, -20), feet=((8, -3), (-6, 0)), hat=(0, -1)), n[0], -138, 0, 'out'))
    for _ in me.play(Key(P(sink=5, lean=.42, near=(10, -10), far=(5, -9), feet=F_(13, -9), tail=7), n[1], 3, go, 'into', True)): during and during(); yield
    on and on(); c.jolt = 6; c.stop = 3; X, Y, U = me.world(me.tip()); c.thud(X - 4 * me.f, me.y + 1, 1); torn(c, X - 8 * me.f, me.y + 2, 15, me.f); mark(c, me, fl, fl.L); yield from me.play(Key(P(sink=5, lean=.37, near=(9, -9), far=(4, -8), feet=F_(13, -9)), n[2], 1))
def round_(c, me, fl, turns=1, on=None, lead=4, first=None, go=1, spent=None):       # over his head and round, the whole cloth open, the coat turning with it
    me.to = 1; fl.deep = 15; fl.air = (0, -.9); a0 = me.ang; yield from me.play(Key(P(sink=3, lean=0, near=(5, -14), far=(-1, -14), feet=F_(6, -7)), lead, 16, 0, 'both')); a = me.ang; n = 8
    for k in range(turns):
        for i in range(n):
            if i == 1 and k == turns - 1 and spent: spent()
            q = i / n; cs = math.cos(q * math.tau); yield from me.play(Key(P(sink=1 + 2 * (i % 4 > 1), lean=.08 * cs, near=(5 * cs, -13), far=(-1 * cs, -14), feet=F_(7 * cs + 1, -7 * cs), tail=8), 1, a - 360 * (k + (i + 1) / n), go, 'line', True))
            if i == n - 2: (on if k == turns - 1 else first or (lambda: None))(); gust(c, me.x, me.y, fl.L + 8, 10); mark(c, me, fl, fl.L, k % 2)
    me.ang = a; fl.last = (*fl.last[:2], fl.last[2] + 360 * turns * me.f, fl.last[3]); yield from me.play(Key(P(sink=3, lean=.12, near=(7, -13), far=(1, -13), feet=F_(9, -8)), 5, a - 34, 1, 'out')); me.to = 0; fl.deep = 3; fl.air = (0, 0)
def clods(c, x, y): c.burst('dirt', x, y, 1, 14, 2.2, lift=3, shape='chip', rest=30, glow=False); c.burst('turf', x, y, 1, 9, 2.4, lift=2.4, shape='leaf', rest=24, glow=False); torn(c, x, y, 7, 1); c.jolt = 5
# a. the colours: a hit fills the skull; heavy plants it, its wind holds them off and his cutlass is quick; heavy again tears it out through them; held, the turn
def gale(c, s, fl, wide=1.0):                        # while the flag stands: ribbons off the cloth to both sides, waves in the grass, then what the level burns
    R = random.Random(4); n = 0; level = fl.level; reach_ = (40, 50, 58)[level - 1] * wide
    while not s.hidden:
        if n % 9 == 0: gust(c, s.x, s.y, reach_, 15)
        if n % (4, 3, 2)[level - 1] == 0: f = (1, -1)[n // 2 % 2]; blown(c, s.x + f * 8, s.y + R.choice((-9, -4, 3, 7)), R.randint(2, 18), f, reach_, level, 3, 4, 14)
        if level == 3 and n % 4 == 0: f = R.choice((-1, 1)); q = min(1, (n + 4) / 14); [flames(c, s.x + g * reach_ * q * R.uniform(.35, .8), s.y + R.randint(-7, 8), 5, 20, 'Wyb', 3, 5) for g in (-1, 1)]
        n += 1; yield
def plant(c, me, fl):                                # heavy: into the ground, both hands, his weight on it
    yield from me.play(Key(P(sink=0, lean=-.1, near=(4, -21), far=(6, -17), feet=F_(5, -5)), 7, -90), Key(P(sink=5, lean=.24, near=(8, -9), far=(6, -6), feet=F_(9, -6)), 3, -90, 3, 'into')); me.weapon = None; me.reach_ = 0; me.flag = None; s = Planted(c, fl, me.x + 9 * me.f, me.y + 1); s.lean = 1; c.thud(s.x, s.y, 1.1); c.stop = 2; c.jolt = 5; crack(c, s.x, s.y + 1, fl); c.go(gale(c, s, fl)); return s
def crack(c, x, y, fl):                              # the turf bursts open round the foot of the pole: a ragged hole, sods thrown up at its edge; closes again
    t0 = c.t; R = random.Random(round(x) + t0); l = fl.level; warm = fl.red > 0; S_ = [(a + R.uniform(-.3, .3), R.uniform(.8, 1.15), R.randint(3, 5), R.uniform(.6, 1) * 38) for a in (.2, 1.0, 1.9, 2.9, 3.7, 4.6, 5.5)[:4 + l]]; r = 6 + 2 * l; se = R.randrange(99)
    def d(sc, t):
        k = t - t0
        if k > 38: return
        g = min(1, .4 + k / 3) * (1 if k < 26 else 1 - (k - 26) / 13); px = {}; hot = ('o' if k < 16 else 'w') if warm or l == 2 else ('y' if k < 18 else 'b') if l == 3 else 'n'
        for a in range(-r - 3, r + 4):
            for b in range(-r // 2 - 1, r // 2 + 2):
                q = math.hypot(a / r, b * 2.3 / r) + (soft(a, b, se) - .5) * .9
                if q < .95 * g: px[a, b] = hot if q < .3 * g else 'n' if q < .6 * g else 'w'
        for a, q, n, end in S_:
            if k > end: continue
            u, v = math.cos(a) * r * q * 1.25, math.sin(a) * r * q * .55
            for i in range(n): px[round(u) + i - n // 2, round(v)] = 'g'; px[round(u) + i - n // 2, round(v) + 1] = 'u' if i % 3 else 'w'
        sc.flat(Cell(px, True), x, y)
    c.each.append(d)
def tear(c, me, fl, s, on):                          # out again with the turf on it, and down on them
    me.weapon = None; me.reach_ = 0; me.dir = 'right'; yield from me.play(Key(P(sink=5, lean=.14, near=(s.x - me.x, -8), far=(s.x - me.x - 2, -5), feet=F_(8, -5)), 6)); s.hidden = True; bear(me, fl); me.ang = -90; clods(c, s.x, s.y); st = []
    def down(): st or (st.append(1), c.go(spend(c, me, fl, 7)))
    yield from slam(c, me, fl, (6, 3, 7), on, 9, down)
def blade_on(me, level): me.flag = None; w, L = pick(level, 'hanger'); me.weapon = lambda at, ang: w(at, *me.scr(ang)); me.reach_, me.base, me.tone = L, 4, ('W', 'y', 'b'); me.rest = P(near=(5, -7), far=(-5, -6), feet=F_(4, -4), lean=.03); me.restang = -50; me.ang = -100; me.trail = []
def quick(c, me, fl, k):                             # his own steel, short and fast while the flag stands
    yield from (me.play(Key(P(sink=2, lean=.05, near=(1, -17), far=(-6, -7), feet=F_(6, -6)), 2, -110), Key(P(sink=3, lean=.3, near=(10, -9), far=(-8, -8), feet=F_(10, -8)), 2, 16, 4, 'line', True)) if k % 2 == 0 else me.play(Key(P(sink=3, lean=.2, near=(3, -6), far=(-6, -7), feet=F_(7, -7), elbow=-1), 2, 40), Key(P(sink=2, lean=.2, near=(10, -14), far=(-8, -8), feet=F_(10, -8)), 2, -50, 3, 'line', True)))
    for f in ahead(c, 25, 12)[:2]: f.hit(1.1 * me.f, 0, 0, 12, 0, 50 if k % 2 == 0 else -40); wake(c, me, fl, .2); fl.hot = 3; c.jolt = 1
    yield from wait(2)
def charge(c, me, fl, far):                          # light held: he runs with the colours up, the point before him
    level = fl.level; arms_ = P(sink=2, near=(3, -10), far=(8, -12), lean=.34); yield from me.play(Key(P(sink=3, lean=.05, near=(-3, -11), far=(5, -13), feet=F_(5, -7)), 7, -24, -3), Key(P(sink=2, lean=.24, near=(3, -10), far=(8, -12), feet=F_(7, -7)), 3, -9)); had = set()
    for i, _ in enumerate(me.go(far, 2.8 + .5 * level, True, arms_, False)):
        if i % 4 == 0: torn(c, me.x - 5, me.y + 1, 7); c.burst('turf', me.x - 6, me.y, 1, 4, 2, 180, 60, lift=1.6, shape='leaf', rest=14, glow=False)
        if level == 2 and i % 3 == 0: c.burst('ember', me.x - 8, me.y + 1, 1, 3, 1.2, 180, 90, lift=1, rest=14, streak=0, life=18)
        if level == 3 and i % 3 == 0: flames(c, me.x - 9, me.y + 1, 5, 26, 'Wyb', 3, 6)
        for f in ahead(c, fl.L + 8, 16):
            if id(f) in had: continue
            had.add(id(f)); f.over = []; f.hit(5.4, (f.y - me.y) * .14, 2.4, 28, 12, 4, 1.8); smart(c, fl, f, 1, 1.2); c.stop = 1; c.jolt = 4; wake(c, me, fl, 1); n0 = len(c.pieces); f.wreck(2.1, 11, 1.7) if level > 1 and len(had) == 1 and not f.big else None
            for q in c.pieces[n0:]: q.z = -14
        yield
    yield from me.play(Key(P(sink=4, lean=-.2, near=(1, -11), far=(6, -14), feet=((10, -1), (-6, 0)), hat=(1, 0)), 8, -34, 8)); c.dust(me.x + 8, me.y, 9, 1); torn(c, me.x + 7, me.y + 1, 9, 1)
def held_back(fs, x, level): [(setattr(f, 'stunned', 0), driven(f, x, level, min(52, max((40, 44, 46)[level - 1], abs(f.x - x) + 8)))) for f in fs if not f.hidden]
def hoisted(c, me, fl, s, fs, n=22, doomed=None):    # heavy held: his fist on the pole, the cloth climbs and opens, nothing comes near; let go: round
    level = fl.level; me.dir = 'right'; me.weapon = None; me.reach_ = 0; held_back(fs, s.x, level); yield from me.play(Key(P(sink=2, lean=.02, near=(s.x - me.x, -17), far=(s.x - me.x - 1, -12), feet=F_(7, -5), tail=3), 6)); live = [f for f in fs if not f.hidden]
    if level == 3: c.each.append(shadow_skull(c, s.x - 3, me.y - 2, c.t, n + 12)); c.jolt = 4
    for i in range(n):
        if i % 3 == 1: wake(c, me, fl, .25)          # whom its wind holds, he takes from
        fl.grow = 1 + (.12, .18, .26)[level - 1] * ease(i / 9); fl.hot = 2; fl.air = (-1.5 + 1.2 * math.sin(i * .9), -1.1 * ease(i / 6)); me.p.tail = 5 + 3 * math.sin(i * .6); fl.jaw = round(1.5 + 1.5 * math.sin(i * .8)) if level == 3 else 0
        if level > 1 and i % 2 == 0: k = random.random(); p = fl.at(k, -.5); c.rise_('ember' if level == 2 else 'WWyyb', p[0], me.y, me.y - p[1], 2, 5, 1.3, 20)
        for f in live:
            f.stunned = 0
            if level == 3 and not f.big: f.vx *= .3; f.held_ = True; f.sq = lerp(1, .7, min(1, i / 5)); f.tint = {'o': 'u', 'y': 'b', 'W': 'y', 's': 'o'}
            else: f.lean = max(-.26, min(.26, f.lean))
        yield
    fl.jaw = 0; s.hidden = True; bear(me, fl); me.ang = -90; clods(c, s.x, s.y); R_ = fl.L + 33
    def last():
        doomed and not doomed.hidden and abs(doomed.x - me.x) < 66 and doomed.wreck(2.4, 13, 1.6); k = 0
        for f in sorted(live, key=lambda f: abs(f.x - me.x)):
            if f.hidden or abs(f.x - me.x) > R_: continue
            w = 1 if f.x > me.x else -1; f.held_ = False; f.tint = None; f.over = []; f.sq = 1; f.way = None; f.hit((3, 4, 5)[level - 1] * w, 0, 3.4, 32, 13 * w, 8, 2); smart(c, fl, f, w, 1.4); struck_white(c, f, w, .8); k += 1
            if k < level and not f.big: f.wreck(2.3, 10, 1.5 * w)
        c.stop = 3; c.jolt = 6
    def first():                                     # the first turn beats them flat where they kneel, the second lifts them
        for f in live:
            if not f.hidden and abs(f.x - me.x) < R_: f.hit(.8 if f.x > me.x else -.8, stun=8, size=.8); f.tint = None; f.held_ = not f.big; f.sq = .5
        c.stop = 1; c.jolt = 3
    yield from round_(c, me, fl, 1 + (level == 3), last, 4, first, spent=lambda: c.go(spend(c, me, fl, 9)))
    c.go(eased(fl, 'grow', 1, 8))
def eased(fl, name, to, n=8):
    a = getattr(fl, name)
    for i in range(n): setattr(fl, name, lerp(a, to, ease((i + 1) / n))); yield
def a_light(level):
    c, me, fl, fs = flag_stage(level, ((104, 66), (150, 60), (162, 76)), 50); fl.full = fl.sum = 0; fs[0].nears(me, 40); fs[1].nears(me, 60, .3, -6); fs[2].nears(me, 66, .3, 7); k = (.5, .34, .26)[level - 1]
    def rag(f):
        if not f.over and not f.big: hood(f, level); blind(c, f)
    def run():
        yield from me.stand(8); yield from wide(c, me, fl, on=lambda: hits(c, me, fl, 1.6, ang=6, fill=k))
        if level > 1: yield from over(c, me, fl, on=lambda: hits(c, me, fl, .8, ang=-70, fill=k, do=rag))
        if level > 2: yield from round_(c, me, fl, on=lambda: hits(c, me, fl, 2, ang=5, back=fl.L + 8, fill=k))
        yield from point(c, me, fl, on=lambda: hits(c, me, fl, 3.4, fl.L + 18, up=1.4, size=1.4, stop=2, fill=1, do=rag if level == 1 else None)); yield from me.settle(9); yield from me.stand(8); yield from charge(c, me, fl, max(20, 112 - me.x)); yield from me.settle(9); yield from me.stand(12)
    return film(c, run())
def a_heavy(level):
    c, me, fl, fs = flag_stage(level, ((112, 61), (126, 75), (-8, 68, False, 'right')), 58); fs[0].nears(me, 42, .4, -6); fs[1].nears(me, 48, .4, 7)
    def run():
        fl.full = fl.sum = .3; yield from me.stand(6); yield from wide(c, me, fl, (5, 3, 3), lambda: hits(c, me, fl, 1.4, ang=6, fill=.2)); s = yield from plant(c, me, fl); held_back(fs, s.x, level); blade_on(me, level); yield from me.play(Key(me.rest, 4, -60)); yield from me.go(max(4, min(f.x for f in fs[:2]) - 22 - me.x), 2.6, True, me.rest, False)
        for k in range((3, 4, 4)[level - 1]): yield from quick(c, me, fl, k)
        yield from me.settle(3); yield from me.go(s.x - 9 - me.x, 3, True, me.rest, True); yield from tear(c, me, fl, s, lambda: hits(c, me, fl, 2.4 + 2.2 * fl.lit, fl.L + 16, 16, 1.6 + 1.4 * fl.lit, ang=60, size=1.7, stop=3, spin=11, stun=26, do=lambda f: struck_white(c, f, me.f, fl.lit))); yield from me.settle(6)
        fs.append(Mob(c, 184, 66)); fs[2].nears(me, 40, 1.8); [f.nears(me, 38 + 9 * i, 2.4, (-7, 8)[i]) for i, f in enumerate(fs[:2])]; fs[3].nears(me, 42, 2.4); yield from me.go(88 - me.x, 2.2) if me.x > 92 else meet(lambda: all(f.hidden or abs(f.x - me.x) < 58 for f in fs), 9); me.dir = 'right'; s = yield from plant(c, me, fl); yield from hoisted(c, me, fl, s, fs, 14)
        if level == 2: yield from point(c, me, fl, (4, 2, 4), 12, lambda: hits(c, me, fl, 3.4, fl.L + 22, up=1.4, size=1.4, stop=2))
        yield from me.settle(8); yield from me.stand(13 if level != 2 else 10)
    return film(c, run())
def groping(G):                                      # blind: it turns, runs its horn at nothing
    for k in range(3):
        G.dir = 'right' if k % 2 == 0 else 'left'; G.lv += .06 * G.f; yield from wait(4); x = G.x
        for i in range(5): G.x += (1.6 if k < 2 else .4) * G.f; G.steps += 2; yield
        G.c.dust(G.x, G.y, 6, -G.f)
    G.dir = 'left'
BOOT = P(sink=1, lean=-.3, near=(-4, -13), far=(2, -15), feet=((14, -9), (-3, 0)))
def boot(c, me, G, push=5):
    yield from me.play(Key(P(sink=3, lean=-.05, near=(-4, -11), far=(1, -14), feet=((4, -4), (-5, 0))), 6, -100), Key(BOOT, 2, -108, 5, 'line')); G.hit(6 * me.f, stun=28, size=2); G.lv += .14 * me.f; G.vx = push * me.f; c.stop = 4; c.jolt = 6; c.dust(G.x + 8 * me.f, G.y, 8, me.f); yield from me.play(Key(BOOT, 6, -110))
def a_big(level):
    c, me, fl, (G,) = flag_stage(level, ((118, 67, True),), 40); G.nears(me, 46, .4); fl.full = fl.sum = .3
    def blinded(f): hood(f, level); f.way = None; c.go(groping(f))
    def run():
        yield from me.stand(8); yield from me.go(14, 1.8); yield from wide(c, me, fl, on=lambda: hits(c, me, fl, 2, ang=6, fill=.34)); yield from over(c, me, fl, on=lambda: hits(c, me, fl, 1, ang=-70, fill=.34, do=blinded)); yield from me.settle(5); yield from wait(4); yield from me.go(max(3, G.x - me.x - 50), 2.4, True, me.rest); yield from point(c, me, fl, (6, 2, 5), 10, lambda: hits(c, me, fl, 5, fl.L + 18, size=1.4, stop=3, fill=.4)); G.lv += .1
        yield from me.go(max(2, G.x - me.x - 28), 2.6, True, me.rest); yield from boot(c, me, G); G.over = []; yield from me.settle(8); yield from me.stand(14)
    return film(c, run())
def a_fight(level):
    c, me, fl, fs = flag_stage(level, ((108, 64), (138, 71), (182, 67, True), (-26, 72, False, 'right'), (-44, 61, False, 'right')), 40); A, B, G, D, E = fs; A.nears(me, 42, .6, -4); B.nears(me, 40, .3, 4); G.nears(me, 80, .6); fl.full = fl.sum = 0
    def rag(f):
        if not f.over and not f.big: hood(f, level); blind(c, f)
    def run():
        yield from me.stand(5); yield from charge(c, me, fl, 26); A.nears(me, 62, 1, -6); yield from me.settle(3); B.speed = .9; yield from close(c, me, 48, 1.6, 24, hi=90); fl.full = fl.sum = .3; yield from wide(c, me, fl, (6, 3, 3), lambda: hits(c, me, fl, 1.5, ang=6, fill=.26)); yield from over(c, me, fl, (3, 3, 3), lambda: hits(c, me, fl, .8, ang=-70, fill=.26, do=rag)); G.nears(me, 38, 2.6)
        yield from meet(lambda: G.x - me.x < 58, 24); yield from butt(G, me); yield from taken(c, me, 24); D.nears(me, 40, 1.7, 3)
        yield from point(c, me, fl, (4, 2, 3), 8, lambda: hits(c, me, fl, 3.4, fl.L + 18, up=1.2, size=1.4, stop=2, fill=1)); s = yield from plant(c, me, fl); held_back((A, B), s.x, 3); G.nears(me, 26, .3); D.nears(me, 42, 1.9, 5); E.nears(me, 48, 2, -6); blade_on(me, 3); yield from me.play(Key(me.rest, 3, -60)); yield from me.go(max(4, G.x - me.x - 24), 2.8, True, me.rest, False)
        for k in range(3): yield from quick(c, me, fl, k)
        yield from me.dash(s.x - 9 - me.x, 5) if me.x - s.x > 8 else me.go(min(-1.5, s.x - 9 - me.x), 2.8); me.dir = 'right'; [f.nears(me, 40, 1.4, d) for f, d in ((A, -6), (B, 9))]; D.nears(me, 34, 2, 5); E.nears(me, 42, 2, -7); yield from hoisted(c, me, fl, s, fs, 18, G); yield from me.settle(7); yield from me.stand(13)
    return film(c, run())
# b. no quarter: black out, whoever is hit cowers; heavy turns the cloth to its red side in one great blow: red out, short hard thrusts, and who cowers breaks;
# the red burns down from its end with every thrust, then it is black again; held: hoisted red, a beat of the pole for each who cowers
STEP = (.34, .25, .25)
def breaks(c, me, fl, f, w=1, power=2.2):            # who cowers breaks under red
    f.sq = 1; f.held_ = False; f.tint = None; n0 = len(c.pieces); smart(c, fl, f, w, 1.4); f.wreck(power, 7, 1.4 * w); torn(c, f.x, f.y + 1, 9, w)
    if fl.level > 1: flames(c, f.x, f.y, 7, 24, 'Wso', 3 + fl.level, 6)
def awe(c, me, fl): return lambda f: f.cower() if not f.big else setattr(f, 'awed', True)
def bleed(c, me, fl, n=4):                           # the red runs out over the cloth from the pole
    for i in range(n): fl.red = min(1, (i + 1) / n); fl.hot = 3; yield
def turned(c, me, fl, on, n=(8, 3, 6)):              # heavy: black behind him, red before it lands
    st = {'n': 0}
    def during(): st['n'] += 1; fl.red = min(1, st['n'] / n[1]); fl.hot = 6; fl.burn = 0
    yield from slam(c, me, fl, n, on, 11, during)
def thrust(c, me, fl, k, on, last=False):            # red: short, hard, the fist further up the pole; high, low, high
    y = (-13, -8)[k % 2]; L0 = fl.L; go = 9 if last else 2
    yield from me.play(Key(P(sink=2, lean=-.12, near=(-8, y - 1), far=(3, y - 2), feet=F_(4, -7), elbow=-1), 3, (-6, 5)[k % 2], -2), Key(P(sink=4, lean=.44, near=(11, y), far=(4, y - 1), feet=F_(14, -10), tail=6), 2, (3, -5)[k % 2], go + 2, 'line', True)); jab(c, me, fl.L + (14 if last else 2), 0, 'Wso', 2 + fl.level * .5); on(); c.go(burnt(c, me, fl, STEP[fl.level - 1])); yield from me.play(Key(P(sink=4, lean=.38, near=(9, y), far=(3, y - 1), feet=F_(13, -10)), 3 if not last else 7, 0, 1))
def burnt(c, me, fl, k, n=4):                        # a thrust's worth of red burns off the end; all gone: char falls, black runs out again
    a = fl.burn; to = min(1, a + k)
    for i in range(n):
        fl.burn = lerp(a, to if to < .95 else .86, (i + 1) / n)
        for _ in range(1 + (i % 2)): p = fl.at(max(.02, min(.98, 1 - fl.burn)), random.uniform(-.5, .5)); shred(c, ('rag', 'scrap', 'tongue')[fl.level - 1] if i % 2 else 'cinder', p[0], me.y, me.y - p[1], -random.uniform(.2, 1.2) * me.f, .7, 26, red=True)
        yield
    if to >= .95: yield from black_again(c, me, fl)
def black_again(c, me, fl, n=9):
    p = fl.at(.2, 0); [shred(c, 'rag', p[0], me.y, me.y - p[1], random.uniform(-1.4, 1), .6, 34) for _ in range(5)]; fl.red = 0; fl.burn = 0
    for i in range(n): fl.grow = lerp(.35, 1, EASE['out']((i + 1) / n)); yield
def stalk(c, me, fl, far):                           # light held: the flag high and wide before him, slowly; who sees it come goes down
    arms_ = P(sink=0, lean=.02, near=(8, -19), far=(6, -14)); yield from me.play(Key(P(sink=0, lean=-.05, near=(8, -19), far=(6, -14), feet=F_(5, -4)), 7, -82)); beat = 0
    for i, _ in enumerate(me.go(far, 1.25, False, arms_, False)):
        fl.air = (1.5 * math.sin(i * .3), -.7); fl.grow = 1 + min(.16, i * .02); fl.jaw = round(1.5 + 1.5 * math.sin(i * .5)) if fl.level > 2 else 0
        if i % 12 == 5: torn(c, me.x + 6, me.y + 1, 8, 1); gust(c, me.x + 14, me.y, (30, 38, 46)[fl.level - 1], 14); c.jolt = max(c.jolt, 1)
        for f in ahead(c, (44, 54, 64)[fl.level - 1], 16):
            if not f.big and f.cow <= 0 and f.stunned <= 0: f.cower(); f.vx = 1.6 * me.f; dread(c, f)
        yield
    fl.air = (0, 0); fl.jaw = 0; c.go(eased(fl, 'grow', 1))
def stamp(c, me, fl, fs):                            # the walk ends: the pole's foot comes down on the turf before them. 1 throws them, 2 they run and fall burning, 3 a line of cold fire
    l = fl.level; f = me.f; yield from me.play(Key(P(sink=0, lean=-.16, near=(8, -17), far=(6, -11), feet=((7, -7), (-5, 0)), hat=(0, -1)), 7, -82))
    if l == 2:                                       # they see it come
        for g in fs:
            if not g.hidden and g.cow > 0: g.cow = 0; g.held_ = False; g.sq = 1; g.stunned = 0; g.way = lambda g=g: (g.x + 60, g.y); g.speed = 1.9 + .02 * (g.x - me.x)
    yield from wait(3); yield from me.play(Key(P(sink=7, lean=.2, near=(9, -9), far=(8, -5), feet=F_(10, -8), tail=6, plait=4, hat=(0, 1)), 2, -88, 3, 'into')); x = me.x + 11 * f; c.thud(x, me.y + 1, 1.1); c.jolt = 6; c.stop = 2; crack(c, x, me.y + 2, fl); fl.air = (f * 12, 0); live = sorted((g for g in fs if not g.hidden and 0 < (g.x - me.x) * f < 100), key=lambda g: abs(g.x - me.x))
    if l < 3:
        [blown(c, x, me.y + d, 3, f, 44, l, 4, 4, 15, 4) for d in (-6, 0, 6)]
        for i, g in enumerate(live): (shudder(c, fl, x, me.y, g) if l == 2 else None); yield from wait(2 if l == 2 else 1); g.over = []; g.hit((2.2 + 1.5 * i) * f, (g.y - me.y) * .07, 1.8 + .5 * i, 34, 9 * f, 4, 1.2); smart(c, fl, g, f); (flames(c, g.x + 6, g.y, 7, 26, 'Wso', 5, 6), g.wreck(2, 8, 1.6 * f)) if l == 2 and i == 0 else None
    else:
        X = me.x + 34; firewall(c, X, me.y, 44); yield from wait(3)
        for i, g in enumerate(live):
            g.cow = 0; g.held_ = False; g.way = None
            if g.x < X + 20 and not g.big: g.hit(3.6 * f, 0, 2, 34, 11 * f, 4, 1.4); smart(c, fl, g, f)
            else: g.x = max(g.x, X + 16 + 15 * i)
            yield from wait(2)
        live and not live[0].hidden and live[0].wreck(2, 8, 1.6 * f)
        for g in live[1:]: g.stunned = 0; g.way = lambda g=g: (me.x, g.y); g.speed = 1.8                 # they come again and it burns them
        for i in range(26):
            for g in live[1:]:
                if not g.hidden and g.x < X + 14 and g.stunned <= 0 and g.lift <= 0: g.hit(4.2, 0, 1.6, 40, 8, 4, 1.2); smart(c, fl, g, 1); g.way = None
            fl.air = (f * 6 + 3 * math.sin(i * .5), -1); yield
    fl.air = (0, 0)
def firewall(c, x, y, life):                         # cold fire across the field: tongues side by side, tall and low, it opens from the middle, sinks in patches
    t0 = c.t; R = random.Random(7); T = [(d, R.uniform(8, 15), R.uniform(0, 6), R.uniform(-3, 3), R.uniform(.6, 1) * life) for d in range(-19, 21, 3)]
    def d(sc, t):
        for o, h, w, sx, end in T:
            k = t - t0 - abs(o) * .35
            if k < 0 or k > end: continue
            q = k / end; H = h * min(1, .35 + k / 4) * (1 - max(0, q - .55) * 1.9) * (.85 + .15 * math.sin(t * .7 + w)); px = {}
            for r in range(round(H) + 1):
                m = min(1, r / max(1, H)); wd = 2.5 * (1 - m) ** .7 * (.75 + .25 * math.sin(m * 5 + 1)); b = math.sin(t * .45 + w - r * .4) * m * 2.4
                for i in range(-3, 4):
                    if abs(i) <= wd: px[round(b) + i, -r] = 'W' if m < .4 and abs(i) < 1.2 else 'y' if m < .68 else 'b'
            sc.put(Cell(rimmed(px, 'n'), True), x + sx + o * .25, y + o, shadow=False, z=0)
            if k == 1: torn(c, x + sx, y + o, 5, 1, life)
            if t % 9 == int(w) and q < .8: shred(c, 'tongue', x + sx, y + o, H * .8, .2, .8, 18, z=0)
    c.each.append(d)
def dread(c, f):                                     # what goes down before it: a dark wave over its back, a hop of dust
    f.lv += .16; c.puff(f.x, f.y, 5, 6, 'bnn', 9, vu=.4, z=-2); c.burst('turf', f.x, f.y, 1, 5, 1.8, lift=1.4, shape='leaf', rest=12, glow=False)
def noquarter(c, me, fl, fs, beat=9):                # heavy held: red over all; the pole's foot beats the ground, at each beat one goes, the nearest first
    l = fl.level; me.dir = 'right'; fl.burn = 0; c.go(bleed(c, me, fl, 7)); fl.hot = 9; HI = P(sink=0, lean=-.06, near=(6, -22), far=(4, -18), feet=F_(5, -5), hat=(0, -1)); LO = P(sink=7, lean=.2, near=(9, -10), far=(7, -6), feet=F_(9, -8), hat=(0, 1), tail=5, plait=4); up = (0, -1.4)
    yield from me.play(Key(P(sink=3, lean=.04, near=(5, -12), far=(3, -8), feet=F_(6, -6)), 3, -86), Key(HI, 5, -90, 0, 'out')); c.go(eased(fl, 'grow', 1 + (.12, .2, .28)[l - 1], 6)); live = sorted((f for f in fs if not f.hidden and (f.cow > 0 or f.big)), key=lambda f: abs(f.x - me.x)); n = len(live)
    for i, f in enumerate(live):
        fl.air = up; fl.hot = 4; yield from me.play(Key(LO, 2, -90, 0, 'into')); c.jolt = 5; x = me.x + 6; c.thud(x, me.y + 1, .8); crack(c, x, me.y + 2, fl) if i == 0 else None; fl.jaw = 3 if l > 2 else 0; w = 1 if f.x > me.x else -1; fl.air = (w * 5, 0)
        shudder(c, fl, x, me.y, f)
        if f.big: f.hit(4 * w, stun=22, size=1.6); f.lv += .1 * w; smart(c, fl, f, w)
        else: breaks(c, me, fl, f, w)
        c.stop = 2 if i < n - 1 else 3; yield from wait(1); fl.jaw = 0; yield from me.play(Key(LO, 1, -90)); yield from me.play(Key(HI, max(3, beat - 6 - i), -90, 0, 'out')) if i < n - 1 else wait(3)
    fl.air = (0, 0); c.go(eased(fl, 'grow', 1)); yield from me.play(Key(P(sink=1, lean=0, near=(7, -14), far=(6, -10), feet=F_(6, -6)), 6, -84)); yield from burnt(c, me, fl, 1, 6)
def shudder(c, fl, x, y, f):                         # the beat goes through the grass to the one it is meant for: blades thrown up one after another
    n = max(3, round(abs(f.x - x) / 9)); w = 1 if f.x > x else -1
    def g():
        for i in range(n): q = (i + .5) / n; a, b = lerp(x, f.x, q), lerp(y, f.y, q); c.burst('Wsoo' if fl.level > 1 else 'turf', a, b, 1, 4, 1.1, lift=2, life=12, shape='leaf', streak=0, g=.3); torn(c, a, b + 1, 5, w, 16); (yield) if i % 3 == 2 else None
    c.go(g())
def b_stage(level, foes, x): c, me, fl, fs = flag_stage(level, foes, x); fl.full = 1; return c, me, fl, fs
def b_light(level):
    c, me, fl, fs = b_stage(level, ((104, 66), (126, 74), (164, 60), (182, 74)), 50); [f.nears(me, 44 + 10 * i, .35, d) for i, (f, d) in enumerate(zip(fs, (-3, 7, -7, 6)))]; A = awe(c, me, fl); fs[2].speed = fs[3].speed = .15
    def run():
        yield from me.stand(8); yield from low(c, me, fl, on=lambda: hits(c, me, fl, 1.2, fl.L + 18, up=1, ang=170, do=A)); yield from close(c, me, 44, 1.7, 20 if level < 2 else 6)
        if level > 1: yield from over(c, me, fl, on=lambda: hits(c, me, fl, .7, fl.L + 18, ang=-70, do=A))
        if level > 2: yield from round_(c, me, fl, on=lambda: hits(c, me, fl, .8, fl.L + 22, ang=5, back=fl.L + 8, do=A))
        yield from me.settle(6); [f.nears(me, 54 + 18 * i, 1, d) for i, (f, d) in enumerate(zip(fs[2:], (-6, 7)))]; yield from me.stand(8); yield from stalk(c, me, fl, (30, 24, 12)[level - 1]); yield from stamp(c, me, fl, fs); yield from me.settle(9); yield from me.stand(13)
    return film(c, run())
def b_heavy(level):
    c, me, fl, fs = b_stage(level, ((100, 63), (114, 74), (-22, 71, False, 'right')), 54); fs[0].nears(me, 42, .4, -5); fs[1].nears(me, 52, .4, 6); fs[2].nears(me, 64, .1); A = awe(c, me, fl)
    def crush(): st = {'n': 0}; hits(c, me, fl, 2.6, fl.L + 12, 16, 2, ang=60, size=1.6, stop=3, do=lambda f: st.update(n=st['n'] + 1) or (breaks(c, me, fl, f, me.f) if st['n'] <= 1 and f.cow > 0 else None))
    def stab_(f): breaks(c, me, fl, f, me.f) if f.cow > 0 else None
    def run():
        yield from me.stand(5); yield from low(c, me, fl, on=lambda: hits(c, me, fl, 1, fl.L + 18, ang=6, do=A)); yield from turned(c, me, fl, crush); n = (3, 4, 4)[level - 1]; fs.append(Mob(c, 180, 68)); fs[3].nears(me, 44, 2.6, 0)
        for k in range(n): yield from close(c, me, fl.L + 10, 2.6, 3, hi=84); yield from thrust(c, me, fl, k, lambda: hits(c, me, fl, 2.2, fl.L + 14, up=1 if k == n - 1 else 0, ang=0, size=1.1, do=stab_), k == n - 1)
        yield from me.settle(7); fs[2].nears(me, 40, 2.4, 3); new = [Mob(c, 180, 62), Mob(c, 188, 75)] if level > 1 else [Mob(c, 184, 64)]; fs.extend(new); [f.nears(me, 42 + 10 * i, 3.2, (-6, 8)[i]) for i, f in enumerate(new)]; yield from meet(lambda: all(f.hidden or abs(f.x - me.x) < 62 for f in fs), 9); yield from round_(c, me, fl, on=lambda: hits(c, me, fl, .8, fl.L + 30, back=fl.L + 32, ang=5, do=A), lead=3, go=-1); yield from noquarter(c, me, fl, fs); yield from me.settle(7); yield from me.stand(11)
    return film(c, run())
def b_big(level):
    c, me, fl, (G, S) = b_stage(level, ((112, 67, True), (150, 74)), 52); G.nears(me, 46, .4); S.nears(me, 78, .4, 7); A = awe(c, me, fl)
    def misses():                                    # what he has shown the black side strikes short: its horn goes into the turf before him
        G.way = None; G.held_ = True
        for i in range(8): G.lean = .03 * i; G.x += .3; yield
        for i in range(3): G.x -= 4; G.lean = -.34; yield
        G.held_ = False; c.thud(G.x - 14, G.y + 1, .9); c.jolt = 4; torn(c, G.x - 14, G.y + 2, 9, -1); G.stunned = 40
    def run():
        yield from me.stand(8); yield from me.go(10, 1.7); yield from low(c, me, fl, on=lambda: hits(c, me, fl, 1.2, ang=6, do=A)); yield from me.settle(4); c.go(misses()); yield from wait(3); yield from me.play(Key(P(sink=3, lean=-.3, near=(3, -14), far=(6, -17), feet=((6, 0), (-9, 0)), tail=4, hat=(1, -1)), 6, -92, -11)); yield from wait(4)
        yield from turned(c, me, fl, lambda: hits(c, me, fl, 5, fl.L + 18, size=1.8, stop=3, stun=40), (6, 3, 4));
        for k in range(4): yield from close(c, me, fl.L + 10, 2.8, 8, hi=120); yield from thrust(c, me, fl, k, lambda: hits(c, me, fl, 4, fl.L + 14, 9, size=1.2, stun=20, do=lambda f: setattr(f, 'lv', f.lv + .05)), k == 3)
        yield from me.settle(8); yield from me.stand(14)
    return film(c, run())
def b_fight(level):
    c, me, fl, fs = b_stage(level, ((104, 62), (120, 74), (190, 67, True), (-30, 72, False, 'right'), (-48, 61, False, 'right')), 40); A_, B, G, D, E = fs; A_.nears(me, 50, .5, -5); B.nears(me, 58, .5, 7); G.nears(me, 84, .8); A = awe(c, me, fl)
    def stab_(f): breaks(c, me, fl, f, me.f) if f.cow > 0 else None
    def run():
        yield from me.stand(5); yield from stalk(c, me, fl, 7); yield from low(c, me, fl, on=lambda: hits(c, me, fl, .9, fl.L + 20, ang=6, do=A)); G.nears(me, 42, 1.6)
        yield from turned(c, me, fl, lambda: hits(c, me, fl, 2.4, fl.L + 14, 16, 1, ang=60, size=1.6, stop=3, do=stab_), (6, 3, 4))
        for k in range(3): yield from close(c, me, fl.L + 10, 2.6, 2, hi=88); yield from thrust(c, me, fl, k, lambda: hits(c, me, fl, 2.4, fl.L + 14, 14, size=1.2, do=stab_), False)
        yield from wait(2); c.go(burnt(c, me, fl, 1)); yield from me.settle(4); yield from meet(lambda: G.x - me.x < 56, 3); yield from butt(G, me); yield from taken(c, me, 16); G.nears(me, 52, .5); D.nears(me, 46, 3, 5); E.nears(me, 58, 3, -6); new = [Mob(c, 180, 60)]; fs.extend(new); [f.nears(me, 44 + 16 * i, 3, (-7, 9)[i]) for i, f in enumerate(new)]
        yield from hop(me, 22, 5); yield from meet(lambda: all(f.hidden or abs(f.x - me.x) < 66 for f in fs), 3); yield from round_(c, me, fl, on=lambda: hits(c, me, fl, .8, fl.L + 30, 18, back=fl.L + 32, ang=5, do=A), lead=3); yield from noquarter(c, me, fl, fs, 8); yield from me.settle(7); yield from me.stand(10)
    return film(c, run())
# c. full sail: the cloth is a sail. a sweep fills it with wind, rounder each time (1, 2, 3); light held, it pulls him over the grass as fast as it is full;
# heavy: turned and let out, a gust that throws them, farther the fuller; held: the storm goes round him, then breaks out one way
def sail(fl): return round(fl.belly * 3)
def fill_(c, me, fl, k=1):                           # one more breath in the cloth: ribbons of wind run into it, it swells and tugs at him
    to = min(3, sail(fl) + k) / 3; a = fl.belly
    def g():
        for i in range(6): fl.belly = lerp(a, to, EASE['out']((i + 1) / 6)); fl.grow = 1 + (.06 + .03 * fl.level) * fl.belly * 1.5 + .06 * math.sin((i + 1) / 6 * math.pi); yield
    c.go(g()); [inhale(c, fl, i) for i in range(2 + fl.level)]; fl.hot = 4
def inhale(c, fl, i):                                # what the wind carries is sucked into the cloth's mouth
    R = random.Random(i + c.t); a0 = R.uniform(1.2, 4.6) if c.me.f < 0 else R.uniform(-1.9, 1.5); r0 = R.uniform(24, 40); G = c.me.y; X, Y = fl.at(.45, 0)
    def way(t):
        q = min(1, max(0, t) / 11); X_, Y_ = fl.at(.5, 0) if fl.P else (X, Y); r = r0 * (1 - q ** 1.8); return X_ + math.cos(a0 + q) * r, G, max(1, G - Y_ - math.sin(a0 + q) * r * .7)
    for j in range(2): shred(c, LOAD[fl.level - 1][(i + j) % 5], *way(0), 0, 0, 11, wait=i + j * 2, way=way, z=-2.4)
def tug(c, me, fl):                                  # a full sail does not let him stand still: it pulls, he digs his heels in
    def f(sc, t):
        if fl.belly > .3 and me.calm: k = fl.belly; me.p.head = (0, 0); me.p.lean = -.05 - .1 * k * (.5 + .5 * math.sin(t * .35))
    c.each.append(f)
def spill(c, me, fl, k=3, cone=None):                # heavy: turned, and all of it let out: a cone of torn grass and wind, farther the fuller
    n = max(1, sail(fl)); l = fl.level; far = 34 + 18 * n + 6 * l; f = me.f; yield from me.play(Key(P(sink=3, lean=-.24, near=(-5, -15), far=(1, -17), feet=F_(3, -9), tail=2), 7, -118, -3)); fl.air = (f * 16, .5)
    yield from me.play(Key(P(sink=4, lean=.3, near=(9, -14), far=(4, -11), feet=F_(12, -10), tail=10, plait=5), 3, -58, 5, 'line', True)); out_ = lambda q: (fl.L * .5 + 12) + q; c.jolt = 3 + n; c.stop = 2; fl.hot = 8; x0, y0 = me.x + f * 14, me.y
    for i in range(3 + 2 * n + l): r = random.uniform(-1, 1); blown(c, x0 + f * 4, y0 + r * 6, 12 - r * 8, f, far * random.uniform(.6, 1.1), l, 3 + (n > 1), 4 + n, 16 + 2 * n, 1 + r); shred(c, LOAD[l - 1][i % 5], x0 + f * 12, y0 + r * 5, 14 - 8 * r, f * random.uniform(4, 7), random.uniform(.6, 2), 26, vy=r * .7)
    c.go(cone_(c, x0, y0, f, far, n, l)); hit_ = set()
    for i in range(7):
        q = far * min(1, (i + 1) / 5)
        for g in ahead(c, 14 + q, 17):
            if id(g) in hit_: continue
            hit_.add(id(g)); w = f * (2 + 1.5 * n); g.sq = 1; g.hit(w * (1.7 if g.big else 1 - .22 * (len(hit_) - 1)), max(-.4, min(.4, (g.y - me.y) * .06)), 1.2 + .8 * n - .5 * (len(hit_) - 1), 26 + 4 * n, 9 * f, 4, 1.2, scrap=False); smart(c, fl, g, f, 1.2, True); torn(c, g.x, g.y + 1, 10, f)
            if n == 3 and l > 1 and len(hit_) <= l - 1 and not g.big: g.wreck(2.3, 8, 2.6 * f)
        fl.belly = lerp(fl.belly, 0, .5); fl.grow = lerp(fl.grow, 1, .4); me.x -= f * (.4 + .3 * n) * (1 - i / 7); (i % 2 == 0) and c.dust(me.x - 6 * f, me.y, 5, f); yield
    fl.belly = 0; fl.grow = 1; yield from me.play(Key(P(sink=3, lean=.12, near=(8, -14), far=(3, -12), feet=F_(9, -8), tail=5), 5, -66)); fl.air = (0, 0)
def cone_(c, x, y, f, far, n, l):                    # its front runs over the grass and tears it up, row after row, wider the farther
    for i in range(9):
        q = (i + 1) / 9; d = far * q; w = 3 + d * .2
        for j in range(2 + n):
            b = random.uniform(-1, 1) * w; X = x + f * (d + random.uniform(-6, 6)); torn(c, X, y + b, 5 + n, f, 30); j < 2 and shred(c, 'blade', X, y + b, 2, f * random.uniform(2, 4.5), random.uniform(1, 2.2), 20)
            if j == 0: c.burst('dirt', X, y + b, 1, 2, 2, 0 if f > 0 else 180, 40, lift=2, shape='chip', rest=20, glow=False); c.dust(X, y + b, 5 + n, -f) if i % 3 == 0 else None
            if l == 2 and j < 2: shred(c, 'cinder', X, y + b, 4, f * 3, 1, 22)
            if l == 3 and j == 0: flames(c, X, y + b, 6, 24, 'Wyb', 3, 6 + n)
        c.jolt = max(c.jolt, 2 if n > 1 else 1); yield
def ride_(c, me, fl, far, ys=0, end=True):           # light held: the sail before him, he hangs back on it, heels in the turf; he steers it
    n = max(1, sail(fl)); l = fl.level; v = (2.2, 3, 3.9)[n - 1]; lean = P(sink=4, lean=-.34, near=(9, -14), far=(6, -10), feet=((9, 0), (4, 0)), tail=0, hat=(0, 0)); fl.air = (me.f * 15, -.6); y0 = me.y; had = set()
    yield from me.play(Key(P(sink=3, lean=-.1, near=(5, -17), far=(3, -13), feet=F_(7, -5)), 5, -88, -1), Key(lean, 4, -58, 3)); x0 = me.x
    while (me.x - x0) * me.f < far:
        q = (me.x - x0) * me.f / far; i = c.t; me.x += v * me.f * min(1, .4 + q * 6); me.y = y0 + ys * math.sin(q * math.pi * 1.5); me.p = P(sink=4 + (i % 4 < 2), lean=-.34 - .05 * math.sin(i * .5), near=(9, -14), far=(6, -10), feet=((9, -(i % 6 < 2)), (4, -(i % 6 > 3))), plait=-5, tail=9); fl.air = (me.f * (15 + 2 * math.sin(i * .6)), -.8 + math.sin(i * .4)); me.ang = -58 + 4 * math.sin(i * .5)
        if i % 2 == 0: torn(c, me.x - 2 * me.f, me.y + 1, 6, -me.f, 34); c.burst('dirt', me.x + 6 * me.f, me.y, 1, 3, 2, 180 if me.f > 0 else 0, 60, lift=1.9, shape='chip', rest=16, glow=False, life=20)
        if i % 3 == 0: blown(c, me.x - 26 * me.f, me.y + random.uniform(-8, 6), random.uniform(6, 30), me.f, 62 + 8 * n, l, 2 + n // 2, 4, 14, 1)
        if i % 5 == 0: c.dust(me.x - 6 * me.f, me.y, 5 + n, me.f)
        if l == 2 and i % 2: c.burst('ember', me.x + 5 * me.f, me.y + 1, 1, 2, 2, 180 if me.f > 0 else 0, 50, lift=1.2, life=16)
        if l == 3 and i % 3 == 0: flames(c, me.x - 5 * me.f, me.y + 1, 5, 28, 'Wyb', 3, 7)
        for g in ahead(c, 34, 15):
            if id(g) in had: continue
            if g.big: g.vx = 0; me.big = g; break
            had.add(id(g)); g.f and setattr(g, 'over', []); g.hit((3 + n) * me.f, (g.y - me.y) * .2, 2.2 + .5 * n, 28, 12 * me.f, 4, 1.5); smart(c, fl, g, me.f, 1.2); c.stop = 1; c.jolt = 4; g.wreck(2.2, 8, 2 * me.f) if n == 3 and l > 1 and len(had) == 1 else None
        if any(g.big for g in ahead(c, 30, 15)): break
        yield
    if end: fl.air = (0, 0); yield from me.play(Key(P(sink=5, lean=-.4, near=(6, -16), far=(3, -12), feet=((12, 0), (6, 0)), tail=2), 7, -84, 7)); c.dust(me.x + 10 * me.f, me.y, 9, me.f); torn(c, me.x + 8 * me.f, me.y + 1, 10, me.f); c.go(eased(fl, 'belly', max(0, fl.belly - 1 / 3) if fl.belly < .9 else 0, 10)); c.go(eased(fl, 'grow', 1, 10))
def lean_(k, up): return up * .28 * math.sin(k * .09)
def storm(c, me, fl, fs, n=34, way=1):               # heavy held: braced on the pole; what the wind carries goes round him and drags them along, 2 off their feet, 3 him too; then it breaks out one way
    l = fl.level; me.dir = 'right' if way > 0 else 'left'; yield from me.play(Key(P(sink=5, lean=.1, near=(8, -13), far=(7, -8), feet=F_(10, -9), tail=6), 6, -86)); t0 = c.t; R = (40, 46, 52)[l - 1]; live = [f for f in fs if not f.hidden and abs(f.x - me.x) < R + 44]; X0, Y0 = me.x, me.y
    live.sort(key=lambda f: math.atan2((f.y - Y0) / .34, f.x - X0)); ph = {id(f): math.atan2((f.y - Y0) / .34, f.x - X0) for f in live}; rad = {id(f): max(30, math.hypot(f.x - X0, (f.y - Y0) / .34)) for f in live}; small = [f for f in live if not f.big]; T = random.Random(6)
    turn = lambda k: .12 * k + .0036 * k * k
    for a in range(8 + 2 * l):                       # arms of the storm: a handful on one way, one after another, low and wide to high and close
        hi = (a * .618) % 1; r = R * (1.05 - .5 * hi); a0 = a * 2.4; H = 3 + hi * (16 + 8 * l)
        for j in range(7):
            da, dr, dh = -j * T.uniform(.11, .15), T.uniform(-2, 2), T.uniform(-2, 2)
            def path(t, a0=a0 + da, r=r + dr, H=H + dh):
                p = ease(max(0, min(1, t / 14))); an = a0 + turn(max(0, t)); u = max(1, H * p * (1 if math.sin(an) < .25 else .4) + 1.5 * math.sin(t * .7 + a0)); return X0 + math.cos(an) * r * (1.25 - .25 * p) + lean_(t, H), Y0 + math.sin(an) * r * .36, u
            shred(c, LOAD[l - 1][(a + j) % 5] if j in (2, 5) else 'blade', *path(0), 0, 0, n + 4 + a % 4, wait=(a * 5) % 9 + j // 2, way=path, z=0)
    G_ = [(T.uniform(0, 6.28), T.uniform(.3, 1.08) * R, T.randint(3, 5), T.random()) for _ in range(46)]
    def swirl(sc, t):                                # the grass lies down in the way of the wind, patch by patch, and gets up again
        k = t - t0; px = {}
        for a, r, m, q in G_:
            if k < q * 10 + r * .1 or k > n + 6 + q * 22: continue
            for i in range(m):
                e = a + i * 1.1 / r * 1.2; x, y = math.cos(e) * r, math.sin(e) * r * .36; px[round(x), round(y)] = 'g'
                if q < .4: px[round(x), round(y) + 1] = 'w' if q < .12 else 'g'
        sc.flat(Cell(px, True), X0, Y0) if px and k < n + 30 else None
    c.each.append(swirl)
    for i in range(n):
        k = i / n; w_ = turn(i); fl.belly = min(1, fl.belly + .05); fl.grow = 1 + (.12, .14, .06)[l - 1] * k; fl.air = (-5 + 3 * math.sin(w_), -2.4 * k + 1.5 * math.sin(i * .6)); fl.hot = 2; c.jolt = max(c.jolt, 1 if i % 6 == 0 else 0)
        me.p.lean = .1 + .12 * math.cos(w_); me.p.tail = 7 + 4 * math.sin(w_ + 1); me.p.plait = 6 * math.cos(w_); me.p.hat = (round(math.cos(w_)), -(i % 7 < 3))
        if l == 3: e = ease(max(0, min(1, (k - .3) / .35))); me.lift = 6 * e + 1.5 * math.sin(i * .5) * e; me.p.feet = ((lerp(10, -6 + 2 * math.cos(w_), e), lerp(0, -3, e)), (lerp(-9, -13 + 2 * math.sin(w_), e), lerp(0, -5, e))); me.p.sink = lerp(5, 1, e); me.p.lean = lerp(me.p.lean, .34, e); me.p.near = (8, lerp(-13, -8, e)); me.p.far = (7, lerp(-8, -4, e))      # his boots leave the ground, he hangs on the pole
        if i % 6 == 0: a = w_ + 1; c.dust(X0 + math.cos(a) * R * .9, Y0 + math.sin(a) * R * .32, 5, -1 if math.sin(a) > 0 else 1)
        if l == 3 and i % 5 == 0: flames(c, X0 + math.cos(w_) * R * .7, Y0 + math.sin(w_) * R * .25, 6, 22, 'Wyb', 3, 6)
        for f in live:
            if f.hidden: continue
            if f.big: f.lean = -.14 * way * math.sin(i * .5); f.stunned = 0; f.steps += 1; f.x += .25 * (1 if f.x > X0 else -1); continue
            whirl(f, i, k, ph, rad, X0, Y0, R, small, l)
        yield
    fl.air = (way * 14, 0); order = sorted(small, key=lambda f: -(f.x - X0) * way); c.jolt = 4             # out: one after the other, the first the farthest
    if l == 3: c.go(drop_(c, me))
    for i, f in enumerate(order):
        f.held_ = False; f.lean = 0; f.stunned = 0; f.lift = max(f.lift, 3); f.hit(way * (6.2 - 1.5 * i), (Y0 - 2 + (-7, 8, 0, -9, 6)[i % 5] - f.y) * .04, 2.6 - .3 * i, 36, 14 * way, 4, 1, scrap=False); smart(c, fl, f, way, 1, True); blown(c, f.x, f.y, 10, way, 50, l, 3, 5, 15, 1)
        for j in range(3):
            [whirl(g, n + i * 3 + j, 1, ph, rad, X0, Y0, R, small, l) for g in order[i + 1:]]; yield
        if l > 1 and i < l - 1: f.wreck(2.2, 8, 1.8 * way)
    yield from spill(c, me, fl)
def drop_(c, me):
    a = me.lift
    for i in range(5): me.lift = a * (1 - ((i + 1) / 5) ** 2); yield
    c.thud(me.x, me.y + 1, .8); torn(c, me.x, me.y + 1, 9, -1)
def whirl(f, i, k, ph, rad, X0, Y0, R, small, l):    # one foe in it: it leans into its way, each on its own part of the round
    n = len(small); j = small.index(f); want = ph[id(small[0])] + j * math.tau / n if j else ph[id(f)]; f.stunned = 2; f.held_ = True; v = .03 + .1 * k
    ph[id(f)] += v + max(-.05, min(.05, (((want - ph[id(f)]) + math.pi) % math.tau - math.pi) * .1)) * (j > 0); a = ph[id(f)]; r = rad[id(f)] = lerp(rad[id(f)], max(46, R), .12); f.x, f.y = X0 + math.cos(a) * r, Y0 + math.sin(a) * r * ((.58 if l == 1 else .48) if math.sin(a) > 0 else .36)
    f.lift = (.35 if math.sin(a) > .5 else 1) * max(0, (k - .25) * (0, 13, 17)[l - 1] + 2 * math.sin(i * .6 + r)) if k > .25 and l > 1 else 0; f.vu = f.vx = f.vy = 0; f.lean = .34 * (1 if math.sin(a) < 0 else -1); f.lv = 0; f.dir = 'left' if math.sin(a) < 0 else 'right'
    if l == 1 and i % 4 == j % 4: f.c.dust(f.x, f.y, 5, -1 if math.sin(a) < 0 else 1)
def c_stage(level, foes, x): c, me, fl, fs = flag_stage(level, foes, x); fl.full = 1; tug(c, me, fl); return c, me, fl, fs
def c_light(level):
    c, me, fl, fs = c_stage(level, ((106, 66), (152, 61), (166, 74)), 52); fs[0].nears(me, 42); fs[1].nears(me, 78, .25, -6); fs[2].nears(me, 82, .25, 6)
    def puff_(**k): return lambda: (hits(c, me, fl, **k), fill_(c, me, fl))
    def run():
        yield from me.stand(8); yield from scoop(c, me, fl, puff_(push=.7, up=2.3, ang=-70)); yield from close(c, me, fl.L + 10, 1.8, 6); yield from wide(c, me, fl, (5, 3, 4), puff_(push=1.6, ang=6))
        if level > 1: yield from me.settle(3); yield from close(c, me, fl.L + 12, 2, 6); yield from (sailfall(c, me, fl, puff_(push=2.8, up=2, ang=60, spin=10, size=1.6)) if level > 2 else over(c, me, fl, (4, 3, 4), puff_(push=1.4, up=2.4, ang=-70)))
        yield from me.settle(8); yield from me.stand(10); yield from ride_(c, me, fl, 118 - me.x, 7); yield from me.settle(8); yield from me.stand(13)
    return film(c, run())
def c_heavy(level):
    c, me, fl, fs = c_stage(level, ((112, 62), (124, 74), (156, 68)), 50); [f.nears(me, 46 + 10 * i, .4, d) for i, (f, d) in enumerate(zip(fs, (-5, 7, 0)))]
    def puff_(**k): return lambda: (hits(c, me, fl, **k), fill_(c, me, fl))
    def run():
        yield from me.stand(5); yield from scoop(c, me, fl, puff_(push=.5, up=2, ang=-70), 5); yield from wide(c, me, fl, (4, 3, 3), puff_(push=.8, ang=6))
        if level > 1: yield from me.settle(3); yield from wide(c, me, fl, (5, 3, 3), puff_(push=.8, ang=5))
        yield from me.settle(4); yield from me.stand(4); yield from spill(c, me, fl); yield from me.settle(5)
        new = [Mob(c, 182, 62), Mob(c, -10, 74, False, 'right'), Mob(c, 192, 75)][:level]; fs.extend(new); live = [f for f in fs if not f.hidden]; [f.nears(me, 38 + 6 * (i % 3), 2.8, (-7, 8, 5, -4)[i % 4]) for i, f in enumerate(live)]; yield from meet(lambda: all(abs(f.x - me.x) < 62 for f in live), 20); yield from storm(c, me, fl, fs, (26, 30, 32)[level - 1]); yield from me.settle(8); yield from me.stand(13)
    return film(c, run())
def c_big(level):
    c, me, fl, (G,) = c_stage(level, ((112, 67, True),), 40); G.nears(me, 46, .35)
    def puff_(**k): return lambda: (hits(c, me, fl, **k), fill_(c, me, fl))
    def run():
        yield from me.stand(8); yield from me.go(8, 1.6); yield from scoop(c, me, fl, puff_(push=1.4, ang=-70)); yield from wide(c, me, fl, on=puff_(push=2, ang=6)); G.way = None; yield from me.settle(4); yield from spill(c, me, fl); yield from me.settle(4)
        yield from wide(c, me, fl, (5, 3, 3), puff_(push=1.5)); fill_(c, me, fl, 2); yield from me.settle(4); G.way = None; yield from ride_(c, me, fl, max(20, G.x - me.x - 34), 0, False); fl.air = (12, -2)
        BB = P(sink=-1, lean=-.5, near=(3, -16), far=(0, -13), feet=((13, -9), (12, -4)), tail=6, hat=(-1, -2)); yield from me.play(Key(P(sink=2, lean=-.2, near=(6, -15), far=(3, -12), feet=((8, -4), (5, -2))), 3, -84, 8, 'line', lift=5), Key(BB, 2, -100, max(4, G.x - me.x - 32), 'line', lift=8)); G.hit(6, stun=34, size=2.2); G.lv += .16; G.vx = 6; c.stop = 4; c.jolt = 6; c.dust(G.x + 8, G.y, 9, 1); fl.belly = .3; fl.grow = 1; fl.air = (0, 0)
        yield from me.play(Key(BB, 3, -104, -2, lift=7), Key(P(sink=4, lean=.1, near=(5, -12), far=(3, -10), feet=F_(8, -7)), 5, -80, -6, 'into', lift=0)); c.dust(me.x, me.y, 7, 1); c.go(eased(fl, 'belly', 0)); yield from me.settle(8); yield from me.stand(14)
    return film(c, run())
def c_fight(level):
    c, me, fl, fs = c_stage(level, ((112, 63), (132, 73), (196, 67, True), (-40, 73, False, 'right'), (-58, 61, False, 'right')), 50); A, B, G, D, E = fs; A.nears(me, 46, .5, -5); B.nears(me, 54, .5, 6); G.nears(me, 88, .5)
    def puff_(**k): return lambda: (hits(c, me, fl, **k), fill_(c, me, fl))
    def run():
        yield from me.stand(4); yield from scoop(c, me, fl, puff_(push=.5, up=2, ang=-70), 5); yield from wide(c, me, fl, (4, 3, 3), puff_(push=.7, ang=6)); yield from me.settle(2); yield from wide(c, me, fl, (5, 3, 3), puff_(push=1, ang=6)); yield from me.settle(2); yield from spill(c, me, fl); G.nears(me, 38, 3); yield from me.settle(2); yield from meet(lambda: G.x - me.x < 58, 3); yield from butt(G, me); yield from taken(c, me, 14)
        D.nears(me, 60, 1.8, 5); E.nears(me, 66, 1.8, -6); G.way = None; G.vx = 4; yield from hop(me, 26, 6); fill_(c, me, fl, 3); yield from wait(3); G.way = None; yield from ride_(c, me, fl, max(16, G.x - me.x - 32), 5, False); G.hit(6, stun=26, size=2); G.lv += .14; G.vx = 5; smart(c, fl, G, 1, 1.5); c.stop = 3; c.jolt = 6; fl.air = (0, 0); yield from me.play(Key(P(sink=1, lean=-.4, near=(4, -15), far=(1, -13), feet=((12, -6), (8, -1))), 3, -92, -3), Key(P(sink=3, lean=.05, near=(6, -13), far=(4, -11), feet=F_(7, -7)), 5, -84, -8))
        live = [f for f in fs if not f.hidden]; [f.nears(me, 40 + 4 * i, 3, (-6, 7, 5, -7)[i % 4]) for i, f in enumerate(live) if not f.big]; G.nears(me, 44, .8); yield from storm(c, me, fl, fs, 22); yield from me.settle(7); yield from me.stand(10)
    return film(c, run())
SCENES = {n: f for n, f in ((n, globals().get(n)) for n in ('arms', *(f'{s}_{k}' for s in 'abc' for k in ('light', 'heavy', 'big', 'fight')))) if f}
