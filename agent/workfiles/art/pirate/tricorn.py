# tricorn.py: the skull tricorn, the captain: The Colours, the black flag on its pole; its heavy, the skull and the crew (scratch/pirate/brief4.txt)
from moves import *
import skins as dye
SK = lambda: dye.FLAG
tinted = lambda px, m: {q: m.get(v, v) for q, v in px.items()} if m else px
def kin(kind, l):                                    # what this skin sheds in its place
    i = {'thread': 0, 'cinder': 0, 'tongue': 0, 'scrap': 1, 'rag': 1 if l != 2 else None}.get(kind); return kind if i is None else SK().kinds[l - 1][i]
def film(c, g):                                      # as long as its script runs, to the frame
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), *getattr(c, 'first', ()), n=330); c.sc._close(); return c.sc.frames[:end[0] if end else 330]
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
        s.stunned = 0; s.sq = 1; s.lean = 0; n0 = len(s.c.pieces); shatter(s.c, s, n, power, None, 1.9, 26, 3, way)
        if hasattr(s.c, 'crew'):
            for p in s.c.pieces[n0:]: p.rest = 5     # where the crew fights nothing of it stays lying under the next one
        s.c.burst(ember(), s.x, s.y, s.high, 9, 2.4, lift=1.5, life=16, streak=5); s.c.puff(s.x, s.y, s.high, 5, 'Wyyb', 13, vu=.5)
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
F_ = lambda a, b: ((a, 0), (b, 0))
RAG = (('.kkkk', 'kkkkk', 'kkkk.', '.k.kk'), ('kkkkk.', 'kkkkkk', '.kkkkk', 'kk.kk.', 'k...k.'))
def shred(c, kind, x, y, up, vx=0, vu=0, life=34, vy=0, wait=0, z=-2.5, red=False, way=None):       # one drawn thing on its way: birth, flight, end
    kind = kin(kind, c.me.level) if c.me else kind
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
        px = tinted(LOOK[b['kind']](b, q), SK().tint.get(b['kind']))
        if px: sc.put(Cell(px, True), b['x'], b['y'], lift=max(0, b['up']), shadow=False, z=b['z'])
    c.shreds = left
def fly(b):
    if b['t'] < 0: return
    k, a = b['kind'], b['t'] * .21 + b['s']
    if b['way']: x, y, u = b['x'], b['y'], b['up']; b['x'], b['y'], b['up'] = b['way'](b['t']); b['vx'], b['vu'] = (b['x'] - x, b['up'] - u - b['y'] + y) if b['t'] > 1 else (b['vx'], b['vu']); return
    if b['up'] <= 0 and (k in ('thread', 'rag', 'blade', 'leaf', 'bone')) and b['t'] > 2: b['up'] = 0; b['lie'] += 1; b['vx'] = b['vy'] = 0; b['life'] = min(b['life'], b['t'] - b['lie'] + 16); return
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
def ash_(b, q):                                      # a flake of burnt bone, long along its flight
    a = wing(b); n = 5 - b['n'] % 3; px = {}
    for i in range(n): px[round(-math.cos(a) * i), round(-math.sin(a) * i)] = 'b' if i < 2 else 'n'; px.setdefault((round(-math.cos(a) * i + math.sin(a)), round(-math.sin(a) * i - math.cos(a))), 'k')
    return px
LOOK = dict(ash=ash_, thread=thread_, rag=rag_, cinder=cinder_, scrap=scrap_, tongue=tongue_, blade=blade_, leaf=leaf_, bone=bone_)
ember = lambda: SK().ember or 'ember'
SK1 = ('.WWWWW.', 'WWWWWWW', 'WkkWkkW', 'WkkWkkW', 'WWWkWWW', '.WWWWW.', '.WkWkW.')
SK2 = ('WW.................WW', 'yWW...............WWy', '.yWW..WWWWWWWWW..WWy.', '..yWW.WWWWWWWWW.WWy..', '...yW.WkkWWWkkW.Wy...', '......WkkkWkkkW......', '......WkkkWkkkW......', '......WWkkWkkWW......',
    '.......WWWkWWW.......', '.......WWWWWWW.......', '...yW..WkWkWkW..Wy...', '..yWW..WkWkWkW..WWy..', '.uWW....WWWWW....WWu.', 'ruu...............uur', 'rr.................rr')
SK3 = ('....WWWWWWW....', '..WWWWWWWWWWW..', '.WWWWWWWWWWWWW.', 'WWWWWWWWWWWWWWW', 'WWkkkkWWWkkkkWW', 'WkkeekkWkkeekkW', 'WkkeekkWkkeekkW', 'WWkkkkWkWkkkkWW', '.WWWWWkkkWWWWW.', '..WWWWWWWWWWW..', '...WkWkWkWkW...', '...kkkkkkkkk...', '...WkWkWkWkW...', '..WWWkWkWkWWW..', '...WWWWWWWWW...', '....WWWWWWW....')
wrap = lambda q: (q + 180) % 360 - 180
@functools.lru_cache(maxsize=None)
def MOTIF(name, l): return dye.on_skull(SK().motif, l)
@functools.lru_cache(maxsize=None)
class Flag:
    """the cloth is a rope of ten knots hung on the pole, dragged by the pole's own way in small steps, blown by the air; a cross at every
    knot carries its height. so its waves run from the pole to the tip, it trails a sweep along the sweep, folds over at a turn.
    full 0..1 the lit part of the skull; red 0..1 how far the red side has run out from the pole; burn 0..1 what is burnt off its end;
    belly 0..1 how round the wind fills it; hot frames it flares"""
    N = 10; deep = 3
    def __init__(s, c, level):
        s.c, s.level = c, level; i = level - 1; s.L, s.W, s.H, s.back = (35, 41, 45)[i], (30, 33, 44)[i], (13, 21, 24)[i], (9, 12, 14)[i]
        s.full, s.red, s.burn, s.belly, s.grow, s.hot, s.jaw, s.torn = 1, 0, 0, 0, 1, 0, 0, 0; s.air = (0, 0); s.P = None; s.last = None; s.stretch = 0; s.side = 1; s.cloth = {}; s.tips = []; s.chain = 0; s.chv = 0; s.live = True; s.speed = 0; s.door = None; s.wrong = 0; s.lit = 0; s.gone = s.bare = False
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
        if s.gone or not s.live or s.P[-1][1] > G - 2 or s.burn > .5: return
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
        l = s.level; q = SK(); K, N_ = q.field[l - 1]; S = (SK1, SK2, SK3)[l - 1]; w = len(S[0]); sx = math.floor(i - (3.5, 4, 6)[l - 1] - s.belly * 3); sy = math.floor(j + len(S) / 2 - (l == 3) * .5); e = h / 2 - abs(j); hem = lambda c: q.hem[l - 1].get(c, c); lit = lambda c: q.bone.get(c, c)
        if q.motif and not s.bare and (sx, sy) in MOTIF(q.name, l):
            c = MOTIF(q.name, l)[sx, sy]; return c if s.full > .97 or (sx + sy) % 2 == 0 or c in 'kw' else N_
        if l == 3 and sy >= 12: sy -= s.jaw; sy = 11 if sy < 12 else sy
        if 0 <= sx < w and 0 <= sy < len(S) and S[sy][sx] != '.' and not (s.bare and (l != 2 or 5 < sx < 15)):
            v = S[sy][sx]
            if v == 'k': return 'k'
            if v == 'e': return 'k' if s.full < .97 else (lit('W') if q.eyes[2] == 'W' else 'W') if s.c.t // 5 % 4 else 'y' if q.eyes[2] == 'W' else q.eyes[2]
            on = (len(S) - sy) / len(S) <= s.full + .02 or s.full > .97
            if l == 2 and (sx < 6 or sx > 14): return v if v in 'ur' else 'y' if dip > .8 else v    # the blades are steel, never part of the count
            return lit('W' if dip < .9 else 'y') if on else q.dark[l - 1]
        if l == 1 and .52 < k < .68 and -2.5 < j < 1.5: return q.patch[0] if int(i * 1.01) % 2 and (k < .55 or k > .65 or j > .6 or j < -1.6) else q.patch[1]      # a patch, sewn on
        if l == 2 and e < 1.6: return hem('r')
        if l == 3 and e < 2.4: return hem('b') if e < 1.2 else hem('n')
        return N_ if dip > (.62 if l < 3 else .5) else K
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
                if l > 1 and s.burn <= .02 and s.belly < .5 and k > .74 and noise2(z[0], z[1] + t // 4, 3) < (.18 if l == 2 else .08) and (k > .7 + .26 * rag): c = SK().fire[1][t // 3 % 2 == 0] if l == 2 or lit else SK().fire[2][1]
                if s.burn > .02 and k > end - .14: c = 'W' if k > end - .05 else 's' if k > end - .09 else 'o'
                cloth[z] = c
                if l == 3 and (b == wide or (b == 0 and k > .25)) and a % 2 == 0: edge_.append((x + X * (j + o), y + Y * (j + o), k, b == 0))
                elif l > 1 and s.burn > .02 and k > end - .12: edge_.append((x + X * (j + o), y + Y * (j + o), 1, True))
        for x, y in {(x + a, y + b) for x, y in cloth for a, b in N4} - cloth.keys():      # no thread of grass shows through a stretched or turning cloth
            q = [cloth[v] for v in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)) if v in cloth]
            if len(q) > 2: cloth[x, y] = q[0]
        if s.door: edge_ = []
        A, B, C = SK().fire[l - 1][:3]
        for x, y, k, top in edge_:                   # cold fire lies along the hem and licks up and back
            m = noise2(int(k * W * .45), t // 3, 6 + top); m = max(0, m - .42) * 1.7; far = (1 + 7.5 * m * (1.5 if s.hot > 0 else 1) * (.35 + .8 * k)) * (1 if top else .6); vx, vy = s.V[-1]; d = math.hypot(-s.f * 2 + vx * -.3, -3 if top else 1.2) or 1; ux, uy = (-s.f * 1.6 - vx * .3 + math.sin(t * .4 + k * 9)) / d, (-2.8 if top else 1.1) / d
            for r in range(round(far) + 1): fire.setdefault((round(x + ux * r), round(y + uy * r + (r * r * -.1 if not top else 0))), A if r < far * .35 else B if r < far * .8 else C)
        if l == 1 and s.burn < .02 and s.belly < .5:       # three threads hang on at its end, each on its own way
            for a, (j, n) in enumerate(((-.4, 7), (.1, 10), (.45, 6))):
                x, y = s.at(.97, j); e = math.radians(s.A[-1])
                for i in range(n): o = math.sin(i * .7 - t * .55 + a * 2) * min(1.6, i * .3); cloth.setdefault((round(x + math.cos(e) * i - math.sin(e) * o), round(y + math.sin(e) * i + math.cos(e) * o + i * i * .02)), SK().field[0][i % 5 > 2])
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
        return ink(tinted(shape(fn, ang, (L + 14, 6), at), SK().pole[l - 1]))
    def arcs(s):                                     # the pole head's own way through the air: thin, level by level broader
        out_ = {}; l = s.level; T = [q for q in s.tips if q[2]]
        if not T or not s.tips[-1][2] and len(T) < 1: return out_
        seg = []
        for a, b, _, m in T: turn = wrap(b[2] - a[2]); M = max(4, round(abs(turn) * .8)); seg += [(lerp(a[0], b[0], i / M), lerp(a[1], b[1], i / M), a[2] + turn * i / M, lerp(a[3], b[3], i / M)) for i in range(M)]
        n = len(seg); tone = SK().arc[l - 1]; W = (3, 5, 8)[l - 1]
        for i, (x, y, a, sh) in enumerate(seg):
            k = (i + 1) / n; w = W * k ** 1.3; e = math.radians(a)
            for r2 in range(round(w * 2) + 1):
                r = s.L + (6, 9, 11)[l - 1] - r2 / 2; q = r2 / 2 / max(1, W)
                if l > 1 and k < .5 and noise2(i // 5, r2 // 2, 2) > k * 2: continue
                out_[round(x + math.cos(e) * r * sh), round(y + math.sin(e) * r * sh)] = tone[0] if q < .3 and k > .45 else tone[1] if q < .7 and k > .25 else tone[2]
        return out_
    def draw(s, sc, y, z=-3):
        if not s.P: return
        cloth, fire = s.px() if not s.gone else ({}, {}); arc = s.arcs(); Y = round(y); f = {q: v for q, v in fire.items() if q not in cloth}; rim = {}
        for (a, b) in f:
            for d, e in N4: rim.setdefault((a + d, b + e), SK().fire[s.level - 1][3] if s.level > 2 else 'n')
        out_ = {**rim, **f, **ink(cloth)} if f else ink(cloth)
        sc.put(Cell({(a, b - Y): v for (a, b), v in out_.items() if b <= Y + s.deep + 5}, True), 0, Y, shadow=False, z=z)
        if arc: sc.put(Cell({(a, b - Y): v for (a, b), v in ink(arc).items() if b <= Y + s.deep}, True), 0, Y, shadow=False, z=z + .1)
        if s.level == 3 and s.live and not s.gone:                  # a chain hangs under the cloth and swings
            x, y0, a, sh = s.q; e = math.radians(a); r = (s.L - s.H * s.grow - 2) * sh; X0, Y0 = x + math.cos(e) * r, y0 + math.sin(e) * r; ch = {}; w = math.radians(90 + s.chain * 9)
            for i in range(13): g = w + s.chain * .02 * i; ch[round(X0 + s.f * 3 + math.cos(g) * i), round(Y0 + math.sin(g) * i)] = ('y', 'y', 'W', 'b')[i % 4]; ch.setdefault((round(X0 + s.f * 3 + math.cos(g) * i) + 1, round(Y0 + math.sin(g) * i)), 'b') if i % 4 > 1 else None
            sc.put(Cell({(a, b - Y): v for (a, b), v in ink(tinted(ch, SK().metal)).items() if b <= Y}, True), 0, Y, shadow=False, z=.6)
REST = (P(near=(9, -5), far=(11, -9), feet=F_(4, -4)), P(near=(9, -5), far=(11, -9), feet=F_(5, -4)), P(near=(9, -5), far=(11, -10), feet=F_(5, -5)))      # both fists low before him: his face is free
RANG = (-66, -78, -86)
def bear(me, fl): me.flag = fl; me.weapon = lambda at, ang: fl.poled(at, *me.scr(ang)); me.reach_, me.base = fl.L, 13; me.rest = REST[fl.level - 1]; me.restang = RANG[fl.level - 1]; me.trail = []; fl.last = None; fl.air = (0, 0)
def warm(c, me, fl):                                 # the picture opens in the middle of its life: the cloth settled, a few pieces already on their way
    for i in range(44):
        c.t = i; me.tick_flag(False); [(b.update(t=b['t'] + 1), fly(b)) for b in getattr(c, 'shreds', [])]
    c.t = 0; c.bits = []; fl._xt = None; c.shreds = [b for b in getattr(c, 'shreds', []) if b['t'] < b['life']]
def flag_stage(level, foes=(), x=46, low=0):
    c = Stage(seed=20 + level); Y0 = (72, 76, 78)[level - 1] + low; me = Cap(c, x, Y0, 'tricorn', level); fl = Flag(c, level); bear(me, fl); me.p = me.rest; me.ang = me.restang; warm(c, me, fl); return c, me, fl, [Mob(c, f[0], f[1] + Y0 - 68, *f[2:]) for f in foes]
def arms(level):
    c, me, fl, _ = flag_stage(level, (), 48)
    def run():
        yield from me.stand(24)
        for i in range(14): fl.air = (-2.2 * math.sin(i / 14 * math.pi), -.9); fl.hot = 2 if level == 3 else 0; fl.jaw = (0, 1, 2, 2, 1, 1, 2, 3, 3, 2, 1, 1, 0, 0)[i]; yield
        fl.air = (0, 0); yield from me.stand(8); yield from me.go(26, 1.1); yield from me.stand(6); yield from me.go(44, 2.7, True, P(sink=1, near=(7, -13), far=(9, -18), lean=.2)); yield from me.settle(8); yield from me.stand(16)
    return film(c, run())
def jab(c, me, l=26, y=0, tone='Wyb', w=2.6):        # a thrust's own smear: a long thorn that thins from behind
    t0 = c.t; X, Y, U = me.world(me.tip()); f = me.f
    def d(sc, t):
        k = t - t0
        if k > 3: return
        a0 = k * l * .26; sc.put(Cell(ink({((-l + i) * f, j): tone[0] if abs(j) < 1 and i > l * .5 else tone[1] if i > l * .35 else tone[2] for i in range(round(a0), l) for j in range(-3, 4) if abs(j) <= w * (i / l) ** 1.3 * (1 - k * .22) and i < l - abs(j) * 2}), True), X, Y + 1, lift=U + y, shadow=False, z=2)
    c.each.append(d)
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
RED = lambda fl: fl.red > .5
def flames(c, x, y, l, life=22, tones='Wyb', n=None, high=5, wide=6):       # small fires that stand in the grass, lick, and go out one by one
    tones, dark = (SK().fire[2][:3], SK().fire[2][3]) if tones == 'Wyb' else (tones, 'w')
    t0 = c.t; R = random.Random(round(x * 7) + t0); S_ = [(R.uniform(-l, l), R.uniform(-wide, wide) * .5, R.uniform(.35, 1) * life, R.uniform(.5, 1) * high, R.randint(0, 9)) for _ in range(n or round(l * .5))]
    def d(sc, t):
        k = t - t0
        for a, b, end, h, w in S_:
            if k >= end: continue
            q = k / end; H = max(1, h * min(1, .4 + k / 3) * (1 - q * q)); px = {}
            for r in range(round(H) + 1):
                o = math.sin((t + w) * .8 + r * .7) * r * .3; m = r / max(1, H)
                for i in ((-1, 0, 1) if m < .45 and H > 2 else (0,)): px[round(o) + i, -r] = tones[0] if m < .35 and i == 0 else tones[1] if m < .7 else tones[2]
            sc.put(Cell({**{(u + i, v + j): dark for u, v in px for i, j in N4}, **px}, True), x + a, y + b, shadow=False, z=-1)
    c.each.append(d)
def mark(c, me, fl, r, back=False):                  # where the hem went over the grass: laid flat; scorched; a row of cold fire
    f = me.f; l = fl.level; warm = RED(fl) or l < 3
    for i in range(5):
        a = math.radians((-60 + 30 * i) + 0); x, y = me.x + f * math.cos(a) * r * .8 * (-1 if back else 1), me.y + math.sin(a) * r * .2 + 3
        torn(c, x, y, 6, f, 26)
        if l == 2 or (l == 1 and RED(fl)): c.burst(ember(), x, y, 1, 2, 1, lift=.8, life=16, rest=16, streak=0)
        if l == 3 and i in (1, 2, 3): flames(c, x, y, 6, 24, 'Wso' if warm else 'Wyb', 4)
def smart(c, fl, f, way=1, size=1.0, wind=False):    # what a hit of this flag tears loose: threads and rags; cinders and burning scraps; tongues of cold fire
    l = fl.level; red = RED(fl); kinds = (('thread', 'rag', 'thread'), ('cinder', 'cinder', 'scrap'), ('tongue', 'tongue', 'rag'))[l - 1]
    for i in range((6, 6, 8)[l - 1] if not wind else 2 + l): a = math.radians(-20 - 130 * (i + .5) / (4 + l * 2)); v = random.uniform(1.2, 2.8) * size ** .4; shred(c, kinds[i % 3], f.x + math.cos(a) * 5 * way, f.y + 1, f.high + f.lift - math.sin(a) * 5, math.cos(a) * v * way + way * 1.4, -math.sin(a) * v * (.5 if kinds[i % 3] in ('cinder', 'tongue') else .9), random.randint(18, 28), red=red, z=1)
    if wind: return
    if l == 3: crown(c, f, 11 * size ** .5, SK().crown[2])
    else: crown(c, f, (7, 9)[l - 1] * size ** .5, SK().crown[l - 1])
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
            for y in range(0, 11 - abs(x) // 3 + (x * 5 + foe.c.t // 5) % 3): px[x, top + y] = SK().field[level - 1][(x + y // 3 + foe.c.t // 6) % 6 == 0]
        for y, r in enumerate(SK1):
            for x, q in enumerate(r):
                if q in 'Wk': px[x - 3 - foe.f, top + 2 + y] = SK().bone.get(q, q)
        if level > 1: px.update({(x, max(y for u, y in px if u == x)): SK().hem[1].get('r', 'r') for x in range(-7, 8)})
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
def hop(me, dx=24, n=7):                             # back out of reach, his face to them, the flag before him
    c = me.c; me.solid = False; c.dust(me.x + 4 * me.f, me.y, 6, me.f); torn(c, me.x, me.y + 1, 8, me.f)
    yield from me.play(Key(P(sink=4, lean=.1, near=(8, -7), far=(10, -9), feet=F_(6, -4)), 2, -72), Key(P(sink=0, lean=-.24, near=(8, -9), far=(10, -12), feet=((9, -3), (1, -4)), plait=5, tail=2, hat=(1, -1)), n, -84, -dx * .85, 'out', lift=4), Key(P(sink=5, lean=.08, near=(8, -7), far=(10, -9), feet=F_(6, -7)), 3, -80, -dx * .15, lift=0)); me.solid = True; c.dust(me.x - 5 * me.f, me.y, 7, -me.f)
def wide(c, me, fl, n=(7, 3, 4), on=None, go=7):     # level across, both hands, the cloth after it like a wing
    a = me.ang; yield from me.play(Key(P(sink=0, lean=-.04, near=(1, -20), far=(5, -18), feet=F_(4, -5)), 3, max(-126, a - 60)))
    for i, _ in enumerate(me.play(Key(P(sink=2, lean=-.14, near=(-8, -12), far=(-3, -14), feet=F_(3, -8), tail=2), max(4, n[0] - 3), -190, -2))): me.to = .55 * (i > 0); yield
    yield from me.play(Key(P(sink=3, lean=.28, near=(9, -12), far=(4, -12), feet=F_(11, -8), tail=5), n[1], 4, go, 'line', True)); on and on(); mark(c, me, fl, fl.L); yield from me.play(Key(P(sink=3, lean=.2, near=(8, -13), far=(3, -13), feet=F_(11, -8), tail=3), n[2], -24, 1, 'out')); me.to = 0
def over(c, me, fl, n=(4, 3, 5), on=None):           # out of the low end up over his shoulder: the cloth goes over the foe's head
    yield from me.play(Key(P(sink=4, lean=.22, near=(6, -8), far=(-1, -9), feet=F_(9, -8)), n[0], 10, 2), Key(P(sink=1, lean=.02, near=(6, -17), far=(0, -14), feet=((9, -1), (-7, 0))), 1, -24, 2, 'line', True)); on and on(); yield from me.play(Key(P(sink=0, lean=-.12, near=(4, -20), far=(-1, -15), feet=((8, -1), (-7, 0)), tail=3), n[1] - 1, -96, 1, 'line', True), Key(P(sink=0, lean=-.18, near=(0, -20), far=(-5, -14), feet=((8, -1), (-7, 0))), n[2], -122, 0, 'out'))
def point(c, me, fl, n=(6, 2, 6), go=13, on=None, tone=None):       # the whole man behind the point
    yield from me.play(Key(P(sink=2, lean=-.17, near=(-7, -10), far=(4, -12), feet=F_(3, -8), elbow=-1), n[0], -5, -4), Key(P(sink=4, lean=.42, near=(10, -11), far=(3, -11), feet=F_(14, -10), tail=7), n[1], 0, go, 'line', True)); jab(c, me, fl.L + 8, 0, tone or SK().jab[fl.level - 1], 1.6 + fl.level * .7); on and on(); yield from me.play(Key(P(sink=4, lean=.36, near=(9, -11), far=(3, -11), feet=F_(14, -10)), n[2], -2, 2))
def round_(c, me, fl, turns=1, on=None, lead=4, first=None, go=1, spent=None):       # over his head and round, the whole cloth open, the coat turning with it
    me.to = 1; fl.deep = 15; fl.air = (0, -.9); a0 = me.ang; yield from me.play(Key(P(sink=3, lean=0, near=(5, -14), far=(-1, -14), feet=F_(6, -7)), lead, 16, 0, 'both')); a = me.ang; n = 8
    for k in range(turns):
        for i in range(n):
            if i == 1 and k == turns - 1 and spent: spent()
            q = i / n; cs = math.cos(q * math.tau); yield from me.play(Key(P(sink=1 + 2 * (i % 4 > 1), lean=.08 * cs, near=(5 * cs, -13), far=(-1 * cs, -14), feet=F_(7 * cs + 1, -7 * cs), tail=8), 1, a - 360 * (k + (i + 1) / n), go, 'line', True))
            if i == n - 2: (on if k == turns - 1 else first or (lambda: None))(); gust(c, me.x, me.y, fl.L + 8, 10); mark(c, me, fl, fl.L, k % 2)
    me.ang = a; fl.last = (*fl.last[:2], fl.last[2] + 360 * turns * me.f, fl.last[3]); yield from me.play(Key(P(sink=3, lean=.12, near=(7, -13), far=(1, -13), feet=F_(9, -8)), 5, a - 34, 1, 'out')); me.to = 0; fl.deep = 3; fl.air = (0, 0)
def clods(c, x, y): c.burst('dirt', x, y, 1, 14, 2.2, lift=3, shape='chip', rest=30, glow=False); c.burst('turf', x, y, 1, 9, 2.4, lift=2.4, shape='leaf', rest=24, glow=False); torn(c, x, y, 7, 1); c.jolt = 5
def charge(c, me, fl, far):                          # light held: he runs with the colours up, the point before him
    level = fl.level; arms_ = P(sink=2, near=(3, -10), far=(8, -12), lean=.34); yield from me.play(Key(P(sink=3, lean=.05, near=(-3, -11), far=(5, -13), feet=F_(5, -7)), 7, -24, -3), Key(P(sink=2, lean=.24, near=(3, -10), far=(8, -12), feet=F_(7, -7)), 3, -9)); had = set()
    for i, _ in enumerate(me.go(far, 2.8 + .5 * level, True, arms_, False)):
        if i % 4 == 0: torn(c, me.x - 5, me.y + 1, 7); c.burst('turf', me.x - 6, me.y, 1, 4, 2, 180, 60, lift=1.6, shape='leaf', rest=14, glow=False)
        if level == 2 and i % 3 == 0: c.burst(ember(), me.x - 8, me.y + 1, 1, 3, 1.2, 180, 90, lift=1, rest=14, streak=0, life=18)
        if level == 3 and i % 3 == 0: flames(c, me.x - 9, me.y + 1, 5, 26, 'Wyb', 3, 6)
        for f in ahead(c, fl.L + 8, 16):
            if id(f) in had: continue
            had.add(id(f)); f.over = []; f.hit(5.4, (f.y - me.y) * .14, 2.4, 28, 12, 4, 1.8); smart(c, fl, f, 1, 1.2); c.stop = 1; c.jolt = 4; wake(c, me, fl, 1); n0 = len(c.pieces); f.wreck(2.1, 11, 1.7) if level > 1 and len(had) == 1 and not f.big else None
            for q in c.pieces[n0:]: q.z = -14
        yield
    yield from me.play(Key(P(sink=4, lean=-.2, near=(1, -11), far=(6, -14), feet=((10, -1), (-6, 0)), hat=(1, 0)), 8, -34, 8)); c.dust(me.x + 8, me.y, 9, 1); torn(c, me.x + 7, me.y + 1, 9, 1)
def eased(fl, name, to, n=8):
    a = getattr(fl, name)
    for i in range(n): setattr(fl, name, lerp(a, to, ease((i + 1) / n))); yield
def a_light(level):
    c, me, fl, fs = flag_stage(level, ((104, 66), (150, 60), (162, 76)), 50); fl.full = fl.sum = 0; fs[0].nears(me, 40); fs[1].nears(me, 60, .3, -6); fs[2].nears(me, 66, .3, 7); k = (.5, .34, .26)[level - 1]
    def rag(f):
        if not f.over and not f.big: hood(f, level); blind(c, f)
    def run():
        keys.say('light: the flag strikes, a hit whitens it' if level == 1 else ('light: each hit turns the skull whiter', 'light: a new blow with every tap')[level - 2]); level > 2 and c.go(after(44, one(lambda: keys.say('each hit turns the skull whiter')))); yield from me.stand(8); keys.tap('light'); yield from wide(c, me, fl, on=lambda: hits(c, me, fl, 1.6, ang=6, fill=k))
        if level > 1: keys.tap('light'); yield from over(c, me, fl, on=lambda: hits(c, me, fl, .8, ang=-70, fill=k, do=rag))
        if level > 2: keys.tap('light'); yield from round_(c, me, fl, on=lambda: hits(c, me, fl, 2, ang=5, back=fl.L + 8, fill=k))
        keys.tap('light'); yield from point(c, me, fl, on=lambda: hits(c, me, fl, 3.4, fl.L + 18, up=1.4, size=1.4, stop=2, fill=1, do=rag if level == 1 else None)); yield from me.settle(9); yield from me.stand(8); keys.press('light'); keys.stick(1); keys.say('light held: he runs them down'); yield from charge(c, me, fl, max(20, 112 - me.x)); keys.let('light'); keys.stick(); yield from me.settle(9); yield from me.stand(12)
    return film(c, run())
STEP = (.5, .34, .26)                                # what one hit, a tap or a stage is worth of the white
# the skull off the cloth, a man's head big at level 1, half as big again at 3: plain bone; two crossed blades, embers; burning eyes, cold fire
SKULLS = [[r.split() for r in q] for q in ((
'..WWWWW.. .WWWWWWW. yWWWWWWWW yWWWWWWWW yWkkWWkkW yykkWWkkW .yyWWkWW. ..yWWWWW. ..ykWkWk.', '..bWkWkW. ..bbyyb..'), (
'...WWWWWW.. ..WWWWWWWW. .yWWWWWWWWW yWWWWWWWWWW yWWkkkWWkkk yyWkkkWWkkk byWWkkWWkkW .byWWWkWWW. ..yyWWWWWW. ...ykWkWkW.', '...bWkWkWk. ...bbyyyb..'), (
'....WWWWWW... ..WWWWWWWWW.. .WWWWWWWWkWW. yWWWWWWWkWWWW yWWWWWWWWkWWW yWWkkkWWWkkkW yykkkkkWkkkkk bykkkkkWkkkkk byyWkkWWWkkkW .byyWWWkkWWW. ..bbyWWWWWWy. ...ykWkWkWky.', '...bykWkWkWk. ...bbyyyyyb.. ....bbbbbb...'))]
class Bite(Act):
    """the skull off the cloth: x y its middle on the ground, lift its jaw's height; jaw 0..3 px open, nod px its brow leans ahead"""
    def __init__(s, c, fl, x, y, lift, lit=True): super().__init__(c, {}, x, y, 'right'); s.fl, s.lift, s.lit, s.jaw, s.nod, s.g, s.t, s.vx, s.dead = fl, lift, lit, 0, 0, 1, 0, 0, 0; s.back = []; c.acts.append(s)
    def tick(s): s.t += 1; s.back = (s.back + [(s.x, s.lift)])[-4:]
    def px(s):
        l = s.fl.level if s.lit else 1; top, jaw = SKULLS[l - 1]; h = len(top); j = round(s.jaw); w = len(top[0]) // 2; q = {}
        for y, r in enumerate(jaw): q.update({(x - w - (j > 1), y + j - 2): v for x, v in enumerate(r) if v != '.'})
        if j: q.update({(x - w, y - 2): 'k' for y in range(j) for x in range(4, len(top[0]) - 2)})
        for y, r in enumerate(top): q.update({(x - w + round(s.nod * (h - y) / h), y - h - 2): v for x, v in enumerate(r) if v != '.'})
        z = SK(); q = tinted(q, z.bone); dx, dy = ((-w - 1 + 2, -h - 2), (-w - 5, -h - 3), (-w - 1, -h - 2))[l - 1]
        if z.motif and s.lit: q.update({(x + dx + round(s.nod * (.5 - (y + dy) / 30)), y + dy): v for (x, y), v in MOTIF(z.name, l).items()})
        if not s.lit: q = {k: {'W': 'b', 'y': 'n', 'b': 'n'}.get(v, v) for k, v in q.items()}
        elif l > 1:                                  # what burns in its eyes
            for a, b in (((-2, -7), (3, -7)) if l == 2 else ((-3, -6), (-2, -7), (3, -6), (4, -7))): q[a + round(s.nod * .6), b] = z.eyeglow[l - 2][s.t // 3 % 2 == 0 if l == 2 else (s.t + a) % 4 == 0]
        return q
    def draw(s, sc):
        if s.hidden: return
        l = s.fl.level if s.lit else 1; q = s.px(); w = (5, 6, 7)[l - 1]; b = {}; t = s.t
        sc.flat(Cell({(x, y): 'g' for x in range(-w, w + 1) for y in range(-1, 2) if (x / w) ** 2 + (y / 1.8) ** 2 <= 1}), s.x, s.y)
        if l == 2 and not s.dead:                    # the flag's two blades, small, crossed behind it
            for g in (-1, 1):
                for i in range(-9, 11): b[g * i + s.nod // 2, round(-6 - i * .72)] = 'W' if i > -4 else SK().steel[1][3]; b[g * i, round(-5 - i * .72)] = SK().steel[1][1] if i > -4 else 'o'
            b = ink(b)
        if l == 3 and not s.dead:                    # cold fire off its crown and out of its eyes, blown back by its own way
            v = min(2.2, abs(s.vx) * .45) + .15
            for i, (a, y0, n) in enumerate(((-6, -7, 6), (-5, -10, 8), (-3, -12, 9), (0, -13, 8), (3, -13, 6), (5, -11, 5))):
                n = n + round(2 * math.sin(t * .8 + i * 2)); x, y = a, y0
                for k in range(n):
                    r = 1.7 * (1 - k / n) ** .7; x -= v * .55; y -= 1.05 - v * .3; x += math.sin(k * .8 - t * .6 + i) * .4
                    for u in range(-round(r), round(r) + 1): b[round(x), round(y) + u] = SK().skullfire[0 if k < n * .25 else 1 if k < n * .6 else 2]
            b = {**{(x + i, y + j): SK().skullfire[3] for x, y in b for i, j in N4}, **b}
        if s.dead:                                   # burnt out: it caves in from the crown
            H = len(SKULLS[l - 1][0]) + 3; q = {(x, y + round(s.dead * 4 * (-y / H))): {'W': 'b', 'y': 'n', 'b': 'n', 's': 'n', 'o': 'n'}.get(v, v) if s.dead < .6 else 'n' if v == 'W' else 'k' for (x, y), v in q.items() if -y / H + (soft(x, y, 11) - .5) * .7 < 1.15 - s.dead}; b = {}
        out_ = {**b, **ink(q)}; sc.put(Cell({(x * s.g, y): v for (x, y), v in out_.items()}, True), s.x, s.y, lift=s.lift, shadow=False, z=7)
# his old crew, a look a level: 1 a drowned sailor, ribs and rags, a rusty chipped blade; 2 boarders in coats, a sash, a pennant on the pike; 3 officers:
# gold, a torn cape, fire on what they carry. each man his own weapon and hat; the colours are the skin's
BONEFACE = ('.WWWWW.', 'WWWWWWW', 'WWkkWkk', 'yWkkWkk', '.yWWkWW', '..WkWkW', '..yWyW.')
RIBS = ('.WWyWW.', 'yWkkkkW', '.yWWWWk', 'yWkkkW.', '.yWWWk.', '..Wk...', '.yWWWy.')
def sabre(l, z):                                     # 1 short, rusty, bitten; 2 a clean cutlass; 3 broad, its back on fire
    a, b, d, g = z.steel[l - 1]; L = (15, 18, 20)[l - 1]
    def fn(u, v):
        if -3.5 <= u < 0 and abs(v) <= .9: return 'u'
        if 0 <= u < 1.6: return (g if l > 1 else 'u') if abs(v) <= (2, 3, 3.6)[l - 1] else None
        if l > 1 and -3 <= u < 0 and 1.6 < v <= 3: return g
        if not 1.6 <= u <= L: return
        k = u / L; v += (2.2, 3.2, 3.6)[l - 1] * k * k; w = (1.2, 1.5, 1.8)[l - 1] + (.8, 1.1, 1.7)[l - 1] * math.sin(min(1, k * 1.15) * math.pi * .62) if k < .8 else (2, 2.6, 3.4)[l - 1] * (1 - k) / .2
        if l == 1 and v > 0 and int(u) in (6, 7, 11): w -= 1.3
        if abs(v) > w: return
        return a if v > w - 1.25 else g if l == 3 and abs(v) < .7 and 3 < u < L * .7 else b if v > -w + 1.1 else d
    return lambda at, ang: ink(shape(fn, ang, (L + 2, 5), at))
def pike(l, z):                                      # 2 a boarding pike with a pennant; 3 a halberd
    a, b, d, g = z.steel[l - 1]; wood = 'uw' if l < 3 else 'wk'
    def fn(u, v):
        if -12 < u < 20 and abs(v) <= .6: return (g if l == 3 and int(u + 20) % 8 == 0 else wood[int(u) % 6 == 0])
        if 19 <= u < 21 and abs(v) <= 1.8: return g
        if 21 <= u < 29 and abs(v) <= 2.4 * (29 - u) / 8: return a if v < 0 else b
        if l == 3 and 14 < u < 20.5 and .6 < v < 6.4 - abs(u - 17.5) * .7: return a if v > 4.6 - abs(u - 17.5) * .7 else b if v > 2 else d
        if l == 3 and 15.5 < u < 19 and -4.6 + abs(u - 17.2) * 1.8 < v < -.6: return b
    return lambda at, ang: ink(shape(fn, ang, (30, 8), at))
def axe(l, z):                                       # 3 a great axe with two edges, the fore one the bigger
    a, b, d, g = z.steel[l - 1]
    def fn(u, v):
        if 13 < u < 24 and 0 < v < 8 - abs(u - 18.5) * .5 and abs(u - 18.5) < 1.6 + v * .56: return a if v > 5.8 - abs(u - 18.5) * .4 else b if v > 3.2 else d
        if 14 < u < 23 and -5.6 < v <= 0 and abs(u - 18.5) < 1.4 - v * .6: return a if v < -4.2 else b if v < -2 else d
        if 17.4 < u < 19.6 and abs(v) < 1.2: return g
        if 24 <= u < 27 and abs(v) < (27 - u) * .6: return g
        if -8 < u < 24 and abs(v) <= .9: return g if int(u + 20) % 9 == 0 else 'w' if v > 0 else 'u'
    return lambda at, ang: ink(shape(fn, ang, (28, 10), at))
DIM = {1: {}, 2: {'W': 'y', 'y': 'b'}, 3: {'W': 'b', 'y': 'n'}, 4: {'W': 'n', 'y': 'n', 'b': 'n'}}
BONED = {q: 'y' for q in 'rwnsub'}
class Dead(Him):
    """one of his old crew. up 0..1 how far out of the ground, dim 0..4 how far the light in his skull has sunk, gaze -1 1 which way his
    face is turned, gone 0..1 how much of him is torn off as rags, top first"""
    def __init__(s, c, x, y, kind, f=1, level=1):
        me = c.me; super().__init__(c, x, y, ('scarf', 'bicorn', None)[kind], 1); c.me = me; s.kind = kind; s.dir = 'right' if f > 0 else 'left'; s.up = 1.0; s.lv = level; s.solid = False; s.guns = 0; s.dim = 0; s.gaze = 1; s.gone = 0; s.seed = random.randrange(99); s.n = 0
        z = SK(); fire = z.fire[level - 1]; s.reach_, s.base = (17, 27, 22)[kind], (10, 15, 17)[kind]; s.tone = ('Wyb', z.arc[1], z.arc[2])[level - 1]; s.weapon = (sabre, pike, axe)[kind](level, z); s.rest = P(near=((8, -7), (10, -8), (5, -8))[kind], far=(None, None, (8, -6))[kind], feet=F_(4, -4), lean=.06); s.p = s.rest; s.restang = (-32, -86, -128)[kind]; s.ang = s.restang
    def cell(s):
        z = SK(); l = s.lv; p = s.live(); t = s.c.t; cm = z.men[l - 1]; sk = round(p.sink); br = BREATH[p.i % 8]; dx, dy = round(p.head[0] + 12 * p.lean), sk + round(p.head[1]) + br; bones = getattr(z, 'bones', {})
        lean = lambda px: {(x + round(-(y + 5) * p.lean) if y < -5 else x, y + sk + (br if y < -5 else 0)): c for (x, y), c in px.items()}
        bone = lambda px: tinted(tinted(px, DIM[max(1, round(s.dim))]) if s.dim else px, bones)
        q = cell('right', l, s.hat, p, None); body_ = tinted(q.px, cm); wave = lambda i: math.sin(t * .35 + s.seed - i * .7)
        if l == 1:                                   # what the sea left of him: hat, ribs, a rag from the shoulder, bare legs
            px = {(x, y): c for (x, y), c in body_.items() if y < -13 + dy or (x < -5 and y < -10 + dy)}; tr = {}; f_ = p.feet or F_(4, -4)
            for (fx, fy), hip, w in ((f_[1], (2, -5 + sk), 'yb'), (f_[0], (-2, -5 + sk), 'Wy')):
                ankle = (fx - 1, fy - 2); knee = joint(hip, ankle, 3.2, 3.2, -1); g = {}; line(g, hip, ankle, 2, w); [g.update({(round(fx) + i, round(fy)): w[0]}) for i in range(-1, 3)]; g = bone(g); line(g, hip, knee, 3, cm['r'] + cm['n'] + cm['r']); tr = {**tr, **ink(g)}
            rib = ink(bone({(x - 4, y - 11): v for y, r in enumerate(RIBS) for x, v in enumerate(r) if v != '.'})); rib = {k: v for k, v in rib.items()}; rag = {}
            for i in range(4): rag.update({(-5 - i // 2 - (y > -8) * (i > 1) + round(.6 * wave(i) * (y + 12) / 6), y): cm['n'] if i % 2 else cm['r'] for y in range(-12, -5 + (3, 1, 2, 0)[i])})
            rag.update({(x, y): cm['r'] if y < -10 else cm['n'] for x in range(-5, 3 - 1) for y in range(-13, -10 + (x * 7) % 3)}); px = {**lean(ink(rag)), **tr, **lean(rib), **{k: v for k, v in lean(rag).items() if k[1] < -8 + sk}, **px}
        else:
            px = {k: v for k, v in body_.items()}
            a, b = z.sash[l - 1]; sash = {(x, -5 + (x > 1)): a for x in range(-5, 5)}; sash.update({(x, -4 + (x > 1)): b for x in range(-5, 5)})
            for i in range(5 + round(p.tail * .6)): w = round(wave(i) * min(1.6, i * .5)); sash.update({(-6 - i, -4 + w + i // 3): a, (-6 - i, -3 + w + i // 3): b, (-6 - i + 1, -1 + w + i // 2): a} if i < 7 else {(-6 - i, -4 + w): a})
            if l == 2: px = {**lean(ink({k: v for k, v in sash.items() if k[0] < -5})), **px, **{k: v for k, v in lean({k: v for k, v in sash.items() if k[0] >= -5}).items() if k in px and (k[0] - 1, k[1]) in px and (k[0] + 1, k[1]) in px}}
            if l == 3:                               # a torn cape hangs off his shoulders and trails
                cape = {}; n = 9 + round(p.tail * .7)
                for i in range(n):
                    k = i / n; top = -13 + 6 * k ** 1.7; low = -1 - (0, 3, 1, 4, 0, 2, 4)[i % 7] * (.4 + k) - 3 * k * k + wave(i) * k * 1.6 - p.tail * k * .7
                    for y in range(round(top), round(low) + 1): cape[-6 - i, y] = z.cape[(i + y // 4) % 4 != 0]
                    cape[-6 - i, round(low)] = a
                px = {**lean(ink(cape)), **px}
        face = {(x - 1 if s.gaze > 0 else 1 - x, y - 16): v for y, r in enumerate(BONEFACE) for x, v in enumerate(r) if v != '.'}; face = bone({(x + dx, y + dy): v for (x, y), v in face.items()})
        if s.dim < 1.5:
            for x in (1, 4): X = (x if s.gaze > 0 else -x) + dx; face[X, -14 + dy] = z.eyes[l - 1]; face.update({(X, -13 + dy): z.eyes[l - 1], (X + (1 if s.gaze > 0 else -1), -14 + dy): SK().fire[1][1]}) if l == 2 else face.update({(X, -13 + dy): z.fire[2][1], (X + (1 if s.gaze > 0 else -1), -14 + dy): z.fire[2][1]}) if l == 3 else None
        if l > 1: px = {k: ('k' if v in 'Wyoue' and -16 + dy < k[1] < -8 + dy and -4 < k[0] < 11 else v) for k, v in px.items()}
        px.update(face); [px.setdefault((x + a, y + b), 'k') for x, y in face for a, b in N4]
        if s.hat is None:                            # the axe man goes bare headed: the whole skull, and it burns
            top = bone({(x + dx - (s.gaze < 0), y + dy): 'b' if x < -3 else 'y' if x < -1 else 'W' for y, (a, e) in {-21: (-1, 3), -20: (-3, 5), -19: (-4, 6), -18: (-4, 6), -17: (-4, 6), -16: (-4, -2), -15: (-3, -2)}.items() for x in range(a, e)})
            px = {k: v for k, v in px.items() if not (k[1] < -16 + dy and k[0] > -8)}; fl_ = {}
            if l == 3 and s.dim < 2:
                for i, (x0, n) in enumerate(((-4, 7), (-2, 9), (1, 10), (3, 7), (5, 5))):
                    x, y = x0 + dx, -20.0 + dy; n += round(2 * math.sin(t * .8 + i * 2))
                    for k in range(n): x += math.sin(k * .8 - t * .6 + i) * .45 - .25; y -= .95; w = 1 if k < n * .5 else 0; fl_.update({(round(x) + u, round(y)): z.fire[2][0 if k < n * .25 else 1 if k < n * .65 else 2] for u in range(-w, w + 1)})
                fl_ = dye.rimmed(fl_, z.fire[2][3])
            px.update({**fl_, **px, **top}); [px.setdefault((x + a, y + b), 'k') for x, y in top for a, b in N4]
        h = lambda at: s.held_px(at, z)
        for which, hand, held in ((1, p.far, None), (0, p.near, h)):
            if hand is None: continue
            sleeve, fist, at = arm('right', 1, hand, which, p); g = tinted(sleeve, {q: 'y' if q == 'w' else 'W' for q in 'rwn'}) if l == 1 else tinted(sleeve, {'r': cm['r'], 'w': cm['w'], 's': cm['s']}); g = bone(g) if l == 1 else g; g.update(held(at)) if held else None; g.update({k: 'k' if v == 'k' else bones.get('W', 'W') for k, v in fist.items()}); px.update(g)
        cut = round((1 - s.up) * 26); px = {(x, y + cut): v for (x, y), v in px.items() if y + cut <= 0 or (cut == 0)}
        if s.gone: px = {(x, y): v for (x, y), v in px.items() if (y + 34) / 34 + (soft(x, y, s.seed) - .5) * .5 > s.gone * 1.3 - .2}
        q = Cell(px, True); return q.flip() if s.f < 0 else q
    def held_px(s, at, z):                           # the weapon, and what lives on it: a pennant (2), a lantern under the halberd, fire along the blade (3)
        l = s.lv; w = dict(s.weapon(at, s.ang)); t = s.c.t; a = math.radians(s.ang); ux, uy = math.cos(a), math.sin(a); add = {}; F = z.fire[l - 1]
        if s.kind == 1 and l == 2:
            x0, y0 = at[0] + ux * 18, at[1] + uy * 18; c1, c2 = z.sash[1]
            for i in range(9): o = math.sin(i * .8 - t * .5) * min(1.5, i * .4); add.update({(round(x0 - 1 - i), round(y0 + o + j + i * .15)): c1 if j < 2 else c2 for j in range(3 - i // 4)})
        if s.kind == 1 and l == 3:
            x0, y0 = at[0] + ux * 13, at[1] + uy * 13; g = 1.2 * math.sin(t * .2 + s.seed); add.update({(round(x0 + 4 + g * i / 6), round(y0 + i)): z.steel[2][3] for i in range(3)}); X, Y = round(x0 + 4 + g), round(y0 + 3); add.update({(X + i, Y + j): z.steel[2][3] if j in (0, 5) or abs(i) == 2 else F[0 if (i == 0 and j in (2, 3)) or t // 4 % 3 == 0 else 1] for i in range(-2, 3) for j in range(6) if not (j in (0, 5) and abs(i) == 2)})
        if add: add = ink(add)
        fire = {}
        if l == 3 and s.kind != 1 and s.dim < 2:
            for i in range(7 if s.kind == 0 else 5):
                r = (6 + i * 2.2) if s.kind == 0 else 14 + i * 2; x, y = at[0] + ux * r, at[1] + uy * r - (3.5 if s.kind == 0 else 7); n = 4 + round(3 * abs(math.sin(t * .45 + i * 1.9)))
                for k in range(-2, n):
                    for u in ((0, 1) if k < 2 else (0,)): fire[round(x + u + math.sin(k - t * .5 + i) * .5 * (k > 0)), round(y - k)] = F[0 if k < 1 else 1 if k < n - 2 else 2]
            fire = {**dye.rimmed(fire, F[3])}
        return {**fire, **add, **w}
    def swept(s, n=4): return super().swept(n if s.kind < 2 else 2)
FX = (('thread', 'rag', 'rag'), ('cinder', 'scrap', 'cinder'), ('tongue', 'tongue', 'rag'))
def rags(c, x, y, up, l, n=8, v=2.0, spread=6, life=24, z=1):        # what this flag sheds, thrown from one place
    for i in range(n): a = math.radians(-15 - 150 * (i + random.random()) / n); w = v * random.uniform(.5, 1.2); shred(c, FX[l - 1][i % 3], x + random.uniform(-1, 1) * spread, y + random.uniform(-2, 2), max(1, up + random.uniform(-4, 4)), math.cos(a) * w, -math.sin(a) * w * .7, random.randint(life * 2 // 3, life), z=z)
def sods(c, x, y, r, n=9): [c.bit(x + math.cos(a) * r * .5, y + math.sin(a) * r * .2, 1, math.cos(a) * r * .07, math.sin(a) * r * .03, random.uniform(1.6, 3.4), .22, 26, 'uuuw' if i % 2 else 'lggg', shape='chip' if i % 2 else 'leaf', rest=16, glow=False) for i, a in enumerate(j * math.tau / n + random.uniform(-.2, .2) for j in range(n))]
def homeward(c, me, fl, kind, x, y, up, L, bow=9):   # one thing on its way back into the cloth
    a = random.uniform(-bow, bow)
    def way(t): k = min(1, t / L); e = k ** 1.7; p = fl.at(.3, 0) if fl.P else fl.tip; return lerp(x, p[0], e), lerp(y, me.y, e), lerp(up, me.y - p[1], e) + 9 * math.sin(k * 3.1) + a * math.sin(k * 3.1)
    shred(c, kind, x, y, up, 1 if me.x > x else -1, .5, L, z=1.5, way=way)
def seam(c, x, y, l, wait_=0, n=1):                  # the turf cracks where a dead man will come: jagged seams run out, cold light in them; he breaks it open; it closes
    R = random.Random(round(x) * 7 + round(y)); t0 = c.t + wait_; s = dict(open=0); arms_ = []
    for i in range(5):
        a = i * math.tau / 5 + R.uniform(-.3, .3); q = [(0, 0)]
        for j in range(R.randint(6, 9)): a += R.uniform(-.7, .7); q.append((q[-1][0] + math.cos(a) * 1.7, q[-1][1] + math.sin(a) * .8))
        arms_.append(q)
    def d(sc, t):
        k = t - t0
        if k < 0: return
        o = t - s['open'] if s['open'] else 0; px = {}
        if o > 34: return
        g = min(1, k / 9) * (1 if o < 20 else 1 - (o - 20) / 14)
        for q in arms_:
            m = round(len(q) * g)
            for j, (u, v) in enumerate(q[:m]): px[round(u), round(v)] = 'k' if j < 3 or o else SK().seam[l - 1] if (j + k // 3) % 4 == 0 else 'k'; px.setdefault((round(u), round(v) + 1), 'w'); px.setdefault((round(u), round(v) - 1), 'l')
        if o:
            for a in range(-10, 11):
                for b in range(-4, 5):
                    q = math.hypot(a / 9, b / 3.4) + (soft(a + round(x), b, 3) - .5) * .5
                    if q < g: px[a, b] = 'k' if q < g * .6 else 'w'
        sc.flat(Cell(px, True), x, y)
    c.each.append(d); return s
def nibble(c, fl, b, f, n=15):                       # its teeth in the foe: it hangs on, grinds, the foe rocks
    way = b.g; f.hit(2.2 * way, stun=n + 2, size=1.0); f.mood = ''; f.held_ = True; smart(c, fl, f, way, .8); c.stop = 2; c.jolt = 4; f.hp -= 1; f.prey = None
    for i in range(n):
        if f.hidden: break
        g = math.sin(i * .95); f.lean = .15 * g + .05 * way; f.stunned = max(f.stunned, 4); b.x = f.x - way * (f.w * .5 + 3) + g * 1.4; b.y = f.y + 1; b.lift = f.high * .55 + f.lift + abs(g); b.vx = 0; b.jaw = 0 if i % 4 < 2 else 2; b.nod = way * (2 if i % 4 < 2 else 1); f.vx = .35 * way * (i % 4 == 0)
        if i % 4 == 1: c.burst('steel', b.x + way * 5, f.y + 2, f.high * .7, 3, 1.6, 180 if way > 0 else 0, 120, lift=1.6, shape='shard', rest=14, streak=0, life=16); c.jolt = 1
        if i % 5 == 2: rags(c, b.x, b.y, 8, fl.level, 1, 1.2, 3, 14)
        yield
    f.held_ = False
def ash(c, me, fl, b):                               # it goes dark and falls to ash where it bit; the ash goes home in one high arc over all heads, nothing of it white
    b.vx = 0; l0 = b.lift
    for i in range(6): b.dead = (i + 1) / 6; b.lift = l0 * (1 - b.dead ** 2); yield
    b.hidden = True; x0, y0 = b.x, b.y
    if not b.lit: c.dust(b.x, b.y, 6, -me.f); fl.bare = False; return      # a dark one stays lying as ash
    for i in range(12):
        dx, w, L = random.uniform(-6, 6), random.uniform(-3, 3), 11 + i % 3
        def way(t, dx=dx, w=w, L=L): k = min(1, max(0, t) / L); e = k ** 1.25; p = fl.at(.3, 0) if fl.P else fl.tip; return lerp(x0 + dx, p[0], e), lerp(y0, me.y, e), lerp(2, me.y - p[1], e) + (40 + w) * math.sin(k * math.pi)
        shred(c, 'ash', x0 + dx, y0, 2, -me.f, .5, L, wait=i // 3, z=8, way=way)
    yield from wait(13); fl.bare = False; fl.hot = 6; c.go(eased(fl, 'full', fl.sum, 5))
class Crew:
    """whom they go for, who of them is up. the skull's bite names the foe; his own blow on another one renames it"""
    def __init__(s, c, me, fl): s.c, s.me, s.fl, s.men, s.T, s.turned, s.reels = c, me, fl, [], None, -99, 0; s.lane = s.axe = s.bit = s.fell = False; s.blows = 0; s.more = 0; c.crew = s
    def mark(s):
        if s.T is None or s.T.hidden: s.T = min((f for f in s.c.foes if not f.hidden and f.x < 170 and abs(f.x - s.me.x) < 112), key=lambda f: abs(f.x - s.me.x) + abs(f.y - s.me.y), default=None) if s.T else None
        return s.T
    def shift(s, n):
        for d in s.men: d.until[0] += n; d.late += n
    def leave(s, n, gap):
        for i, d in enumerate(d for d in s.men if not d.hidden and d.dim == 0): d.until[0] = s.c.t + n + gap * i; d.late = 0
    def struck(s, f):
        if f is not s.T and any(not d.hidden for d in s.men):
            s.T = f; s.turned = s.c.t; s.reels = 0; s.shift(0 if s.more else 34); s.more = 1      # a foe he names gives them a breath more, once
def bitten(c, me, fl, b, lit, crew):                 # its way: out of the cloth, down to knee height, straight ahead as he looks, into the first that stands there
    x0 = b.x; y0, l0 = b.y, b.lift; v = 1.6; far = 104 if lit else 14; n = 0
    while (b.x - x0) * me.f < far:
        n += 1; v = min(5.4, v * 1.28); b.vx = v; b.x += v * me.f; k = ease(min(1, n / 9)); b.lift = lerp(l0, 7 if lit else 5, k) + math.sin(n * .7) * k; b.y = lerp(y0, me.y + 1, k); b.jaw = min(3, n * .4) if n < 8 else 3; b.nod = round(2 * k) * me.f
        if n > 5 and n % 2 == 0: torn(c, b.x - 6 * me.f, b.y + 1, 5, -me.f, 16)
        if n % 2 == 0: rags(c, b.x - 6 * me.f, b.y, b.lift + 6, fl.level, 1, .7, 2, 13)
        f = next((f for f in sorted(c.foes, key=lambda f: abs(f.x - b.x)) if not f.hidden and abs(f.y - b.y) < 12 and -6 < (f.x - b.x) * me.f < 9 + f.w * .5), None) if n > 4 else None
        if f:
            if not lit: b.jaw = 0; f.hit(.8 * me.f, stun=8, scrap=False); f.hp -= .5; yield from ash(c, me, fl, b); return
            crew.T = f; crew.bit = True; yield from nibble(c, fl, b, f, (13, 17, 19)[fl.level - 1]); break
        yield
    crew.bit = True
    if not lit:
        eye = min((f for f in c.foes if not f.hidden), key=lambda f: abs(f.x - b.x), default=None); c.go(peers(eye, me)) if eye else None
        for i in range(4): b.lift = max(0, b.lift - 2); b.x += (2 - i * .5) * me.f; b.nod = 2; b.jaw = 0; yield
        c.dust(b.x, b.y, 5, me.f); yield from wait(3)
    yield from ash(c, me, fl, b)
def peers(f, me):                                    # it bends down to the dark thing in the grass, then straightens: nothing comes
    for i in range(22): f.lean = .22 * -me.f * math.sin(min(1, i / 7) * math.pi / 2) * (1 if i < 15 else (22 - i) / 7); f.lv = 0; f.x -= me.f * (1 if i < 6 else 0); yield
# how each of them fights. steps: on his own feet to a place, clear of him, of the foes and of each other
def tread(d, dx, dy, hold=None, lean=.06):           # one frame on his feet: the legs go with the way he makes, back or sideways too
    d.x += dx; d.y += dy; d.n += math.hypot(dx, dy * 1.4) * (1 if dx * d.f >= 0 else -1); a, b, sink, tail, pl = WALK[int(d.n / 2.2) % 6]; h = hold or d.rest; d.calm = False
    d.p = Pose(sink=sink + h.sink * .5, lean=h.lean * .6 + lean, tail=tail, plait=pl * .5, near=h.near and (h.near[0], h.near[1] + sink), far=h.far, feet=(a, b), head=h.head, guns=0)
def steps(c, d, goal, face, stop, speed=1.7, hold=None, ang=None, most=80, near=1.6, clear=None):
    for i in range(most):
        gx, gy = goal(); dx, dy = gx - d.x, gy - d.y; L = math.hypot(dx, dy)
        if L < near or stop(): break
        sp = min(speed, .5 + i * .3, .5 + L * .3); ux, uy = dx / L, dy / L
        for o, r in [(c.me, 30 - 7 * (d.kind == 2))] + [(f, 22 + 5 * f.big) for f in c.foes if not f.hidden and f is not clear] + [(m, 20) for m in c.crew.men if m is not d and not m.hidden]:
            ex, ey = d.x - o.x, (d.y - o.y) * 1.6; q = math.hypot(ex, ey) or 1
            if q < r: k = (r - q) / r * 2.4; ux += ex / q * k; uy += (ey / q or .3) * k * .8
        q = max(1, math.hypot(ux, uy)); f = face(); d.dir = 'right' if f > 0 else 'left'; tread(d, ux / q * sp, uy / q * sp * .85, hold, .1 * (dx * d.f > 0)); d.y = max(46, min(95, d.y)); d.x = max(12, min(163, d.x)); d.ang += max(-14, min(14, (d.restang if ang is None else ang) - d.ang)); yield
    d.p = hold or d.rest
def looks_at(T, d): return (d.x - T.x) * T.f > 0
def blow(c, d, T, power, stun, cut, size, hp=1):     # it lands only where the weapon is drawn
    if T.hidden or abs(T.y - d.y) > 13 + 4 * (d.kind == 2) or not -2 < (T.x - d.x) * d.f < d.reach_ + 14: return False
    firm = T.big and T.mood in ('wind', 'lunge') and d.kind < 2; T.hit(power * d.f * (not firm), 0, 0, 0 if firm else stun // (1 + T.big), 0, cut, size, scrap=size > .9); T.hp -= hp; T.mood = T.mood if firm else ''; T.lv += .07 * d.f; rags(c, T.x, T.y, T.high, d.lv, 3, 1.6, 4, 18); c.jolt = max(c.jolt, 2 if d.kind < 2 else 5); c.crew.reels += 1; c.crew.blows += d.kind < 2     # a big one is not stopped in its blow by a small one
    if T.hp <= 0: T.wreck(1.9, 9, 1.2 * d.f)
    return True
SW = dict(under=P(sink=4, lean=-.08, near=(-5, -5), feet=((6, 0), (-6, 0)), elbow=-1), rise=P(sink=0, lean=.18, near=(9, -14), feet=F_(9, -7), tail=4), up=P(sink=0, lean=-.12, near=(-1, -14), feet=((5, 0), (-5, 0))), cut=P(sink=3, lean=.32, near=(10, -8), feet=F_(10, -8), tail=4), low=P(sink=2, lean=.2, near=(7, -5), feet=F_(8, -7)), back=P(sink=2, lean=-.22, near=(4, -11), feet=((8, -2), (-4, 0)), tail=2))
PK = dict(set=P(sink=2, lean=.12, near=(-2, -8), far=(7, -9), feet=F_(6, -6)), back=P(sink=2, lean=-.12, near=(-8, -8), far=(2, -9), feet=F_(4, -7)), out=P(sink=4, lean=.4, near=(9, -9), far=(11, -9), feet=F_(13, -10), tail=5))
AX = dict(up=P(sink=0, lean=-.26, near=(-3, -21), far=(1, -20), feet=((8, -3), (-6, 0))), down=P(sink=5, lean=.42, near=(10, -8), far=(6, -7), feet=F_(12, -9), tail=6))
def onto(d, T, g):                                   # a blow brings him onto the foe's row, so it lands where it is drawn
    for _ in g: e = T.y + (6 if d.y > T.y else -6) - d.y; d.y += max(-2.2, min(2.2, e * .35)) if (d.y - T.y) * e < 0 else 0; yield
def trade(c, y): return y if c.crew.blows // 2 % 2 == 0 else -y     # when both have struck they trade sides, half a step each, while it turns
def fencer(c, d, T, stop):                           # before it, just out of reach: a feint, a step back from its strike, the cut into the opening
    s = lambda: -1 if c.me.x < T.x else 1; slot = lambda: (T.x + s() * 39, T.y - 24) if c.crew.axe else (T.x + s() * (35 + 2 * math.sin(c.t * .13)), T.y + trade(c, -8 if any(m.kind == 2 and not m.hidden for m in c.crew.men) else 7) + 2 * math.sin(c.t * .09)); at = lambda: 1 if T.x > d.x else -1; yield from steps(c, d, slot, at, lambda: stop() or T.mood == 'wind' and abs(T.x - d.x) < 46, 2.5, clear=T); n = 4
    while not stop():
        d.dir = 'right' if at() > 0 else 'left'
        if not c.crew.axe and (n > 3 and T.stunned <= 0 and T.mood == '' and looks_at(T, d) and c.t < d.late and c.t - c.crew.turned > 60 or T.mood == 'wind' and looks_at(T, d)):
            if T.mood == '':                         # a feint: in with the blade up, half a cut, out; it draws the strike
                yield from d.play(Key(SW['up'], 5, -112, 6, 'out'), Key(SW['cut'], 2, -14, 4, 'line')); T.prey, T.cool = d, 0; yield from d.play(Key(d.rest, 5, d.restang, -8, 'out')); yield from meet(lambda: T.mood == 'wind', 3)
                if c.crew.T is not T: return
            d.dodge = True; yield from d.play(Key(SW['back'], 5, -70, -12, 'out', lift=3), Key(SW['back'], 2, -76, -2, 'line', lift=0)); c.dust(d.x, d.y, 4, d.f); yield from meet(lambda: T.mood in ('open', '') or T.hidden, 12); d.dodge = False
            if c.crew.T is not T or T.hidden: return
            g = max(4, abs(T.x - d.x) - 25 + (6 + 3 * T.big) * (T.mood == 'open')); yield from onto(d, T, d.play(Key(SW['up'], 3, -112, g * .4, 'line'), Key(SW['cut'], 3, 30, g * .6, 'line', True))); blow(c, d, T, 2, 15, 38, .8); yield from d.play(Key(SW['low'], 3, 44, 0)); n = -4
            if d.held and len(c.crew.men) < 3 and sum(not m.hidden for m in c.crew.men) == 1 and not T.big and not T.hidden:       # alone, but held: he steps back and cuts again, from below
                yield from d.play(Key(SW['under'], 6, 128, -9, 'out')); T.stunned = max(T.stunned, 9); g = max(4, abs(T.x - d.x) - 24); yield from d.play(Key(SW['under'], 2, 140, 0), Key(SW['rise'], 3, -46, g, 'line', True)); blow(c, d, T, 2.4, 18, -38, 1); yield from d.play(Key(SW['rise'], 4, -58, 0))
            if not c.crew.axe and not stop(): yield from d.play(Key(SW['back'], 5, d.restang, -9))
        elif not c.crew.axe and c.t < d.late + 4 and (n > 3 and not looks_at(T, d) and T.stunned <= 0 or n > 0 and T.stunned > 3 and c.t - c.crew.turned < 60):      # it has turned from him: that is an opening too
            g = max(2, abs(T.x - d.x) - 25); yield from onto(d, T, d.play(Key(SW['up'], 5, -112, g * .5, 'out'), Key(SW['cut'], 3, 30, g * .5, 'line', True))); blow(c, d, T, 1.6, 15, 38, .8); yield from d.play(Key(SW['low'], 3, 44, 0)); n = -8
            if not c.crew.axe: yield from d.play(Key(d.rest, 5, d.restang, -7))
        else:
            n += 1; gx, gy = slot(); dx, dy = gx - d.x, gy - d.y; L = math.hypot(dx, dy) or 1; v = min(2.6 if c.crew.axe else 1.5, L * .25); tread(d, dx / L * v, dy / L * v) if L > 1 else setattr(d, 'p', d.rest); d.ang += (d.restang - d.ang) * .3; yield
def piker(c, d, T, stop):                            # wide round it, to its back; he thrusts only while it looks at another
    side = lambda: -1 if looks_at(T, d) else 1; at = lambda: 1 if T.x > d.x else -1; way = 1 if d.y < T.y else -1; back = lambda: 0 if T.x > c.me.x else math.pi; n = 3
    def round_way(R=41):
        a = math.atan2((d.y - T.y) * 1.75, d.x - T.x); left = wrap(math.degrees(back() - a)); q = a + math.radians(max(-34, min(34, left if abs(left) < 60 else way * 34))); return min(161, T.x + math.cos(q) * R), T.y + 4 * (abs(left) < 60) + math.sin(q) * R / 1.75
    there = lambda: abs(d.x - min(161, T.x + math.cos(back()) * 41)) < 5 and abs(d.y - T.y) < 9
    yield from steps(c, d, round_way, at, lambda: stop() or there(), 3.4, clear=T, most=70)
    while not stop():
        d.dir = 'right' if at() > 0 else 'left'; n += 1; gap = abs(T.x - d.x)
        if n > 3 and not looks_at(T, d) and T.stunned < 7 and c.t < d.late + 6:
            d.dodge = False; yield from onto(d, T, d.play(Key(PK['back'], 6, 0, -3, 'out'))); g = max(4, min(22, abs(T.x - d.x) - 34)); yield from d.play(Key(PK['out'], 2, 0, g, 'line')); jab_(c, d); blow(c, d, T, 1.9, 17, 4, .9); T.prey, T.cool = (d, 0) if T.big else (T.prey, T.cool); yield from d.play(Key(PK['out'], 4, 0, 0), Key(PK['set'], 6, -8, -9, 'out')); n = -9
        elif looks_at(T, d) and gap < 50 and T.stunned <= 0: d.dodge = T.mood in ('wind', 'lunge'); f = d.f; tread(d, -1.6 * f if 12 < d.x - 1.6 * f < 164 else 0, .3 if d.y < T.y + 6 else 0, PK['set']); d.ang += (-12 - d.ang) * .4; yield
        else: d.dodge = False; gx, gy = min(160, T.x + math.cos(back()) * 40), T.y + trade(c, -6) + 2 * math.sin(c.t * .08); dx, dy = gx - d.x, gy - d.y; L = math.hypot(dx, dy) or 1; v = min(1.5, L * .2); tread(d, dx / L * v, dy / L * v, PK['set']) if L > 1 else setattr(d, 'p', PK['set']); d.ang += (-6 - d.ang) * .3; yield
def jab_(c, d):                                      # the pike's own smear, a thin thorn along the thrust
    t0 = c.t; x, y, f = d.x, d.y, d.f; h = d.hand()
    def g(sc, t):
        k = t - t0
        if k < 4: sc.put(Cell({(round((h[0] + 30 - i) * f), h[1] + j): 'W' if i < 9 and j == 0 else 'y' if i < 17 else 'b' for i in range(k * 5, 26) for j in ((0, 1) if i < 12 - k * 3 else (0,))}, True), x, y, shadow=False, z=.6)
    c.each.append(g)
def headsman(c, d, T, stop):                         # the third side: he waits below it, the axe on his shoulder, till it reels; the cutlass makes room; then one blow
    s = lambda: -1 if c.me.x < T.x else 1; at = lambda: -s(); slot = lambda: (T.x + s() * (13 + 2 * math.sin(c.t * .07)), min(94, T.y + 25)); ready = lambda: c.crew.reels >= 2 and T.stunned > 2 and not c.crew.lane; yield from steps(c, d, slot, at, lambda: stop() or ready() and abs(T.x - d.x) < 40, 2.6, clear=T)
    while not stop():
        d.dir = 'right' if at() > 0 else 'left'
        if ready() and c.t < d.late + 6:
            c.crew.reels = 0; c.crew.axe = True; T.stunned = max(T.stunned, 28); yield from until_(lambda: all(m is d or m.hidden or math.hypot(m.x - d.x, (m.y - d.y) * 1.3) > 36 for m in c.crew.men), 8); x0, y0 = d.x, d.y
            for i, _ in enumerate(d.play(Key(AX['up'], 8, -112, 0, 'out'), Key(AX['up'], 2, -122, 0, 'line'), Key(AX['down'], 3, 30, 0, 'into', True))): k = ease(max(0, min(1, (i - 4) / 8))); d.x, d.y = lerp(x0, T.x + s() * 21, k), lerp(y0, T.y + 14, k); d.lift = 4 * math.sin(max(0, min(1, (i - 4) / 8)) * math.pi); yield
            d.lift = 0
            if blow(c, d, T, 2.2, 26, 74, 1.1, 3): c.crew.fell = True; T.sq = .8; sods(c, T.x - 6 * d.f, T.y + 4, 18, 6); torn(c, T.x - 6 * d.f, T.y + 4, 10, d.f); c.thud(T.x - 9 * d.f, T.y + 4, .4)
            yield from d.play(Key(AX['down'], 7, 30, 0)); c.crew.axe = False; yield from d.play(Key(P(sink=3, lean=-.05, near=(4, -10), far=(8, -8), feet=F_(5, -6)), 7, -60, -4, 'both')); yield from steps(c, d, slot, at, stop, 1.8, clear=T)
        else: gx, gy = slot(); dx, dy = gx - d.x, gy - d.y; L = math.hypot(dx, dy) or 1; v = min(.9, L * .2); tread(d, dx / L * v, dy / L * v) if L > 1 else setattr(d, 'p', d.rest); d.ang += (d.restang - d.ang) * .3; yield
def in_lane(c, d):                                   # between him and the end of his point, or a head that would stick into it
    me = c.me; T = c.crew.T; far = (T.x - me.x) * me.f if T else 70; return -12 < (d.x - me.x) * me.f < far + 4
def aside(c, d):                                     # he comes: out of his lane, up or down, their faces turned to him, till the pole is back
    me = c.me; T = c.crew.T; up = d.kind == 0; y = me.y - 22 if up else min(95, me.y + 26); x1 = T.x - (12 if up else 16) * me.f if T and c.crew.lane == 1 else d.x + 3; d.lift = 0; c.dust(d.x, d.y, 4, 1); hold = P(sink=1, lean=-.1, near=d.rest.near, far=d.rest.far, feet=F_(5, -5)); d.dodge = True
    while c.crew.lane:
        d.dir = 'right' if (T.x if T else me.x + 60) > d.x else 'left'; d.gaze = 1 if (me.x - d.x) * d.f > 0 else -1; dx, dy = x1 - d.x, y - d.y; L = math.hypot(dx, dy)
        if L > 1: v = min(4.2, L * .45); tread(d, dx / L * v, dy / L * v, hold)
        else: d.p = hold
        d.ang += (d.restang - d.ang) * .4; yield
    d.gaze = 1; d.dodge = False
def guard(c, d, stop):                               # nobody left: back to his side, their faces outward
    i = d.kind; me = c.me; g = lambda: (me.x + (29, -26, 14)[i], me.y + (7, 9, 18)[i]); at = lambda: 1 if g()[0] > d.x else -1; yield from steps(c, d, g, at, stop, 2.6); d.dir = ('right', 'left', 'right')[i]; d.p = d.rest; d.calm = True; n = 0
    while not stop(): n += 1; d.gaze = -1 if n % 30 in range(3, 8) else 1; d.ang += (d.restang - d.ang) * .3; yield
    d.gaze = 1
UPR = P(sink=0, lean=-.05, near=(8, -7), feet=F_(4, -4)); HANDS = P(sink=1, lean=.1, near=(6, -8), far=(9, -7), head=(1, 2), feet=F_(4, -4))
def rise_out(c, d, l):                               # weapon first, one knee, up; the turf falls off him; 12 frames
    kneel = P(sink=3, lean=.3, near=(8, -12), far=(9, -4), feet=F_(5, -5)); d.hidden = False; d.p = kneel; d.ang = -80; d.calm = False; sods(c, d.x, d.y + 1, 12, 7); c.dust(d.x, d.y, 5, d.f)
    for i in range(12):
        k = (i + 1) / 12; d.up = min(1, .1 + (k * 1.5 if k < .3 else .45 + (k - .3) * .3 if k < .55 else .525 + (k - .55) * 1.06)); d.p = kneel.mix(d.rest, ease((k - .4) / .6)); d.ang = lerp(-80, d.restang, k)
        if i in (3, 7): c.burst('dirt', d.x, d.y, d.up * 14, 4, 1.4, lift=.8, shape='chip', rest=12, life=16, glow=False)
        if l == 3 and i in (1, 6): flames(c, d.x, d.y + 2, 6, 14, 'Wyb', 3, 4)
        yield
    d.up = 1; d.p = d.rest
def fades(c, me, fl, d, slow=True):                             # the light sinks in his skull, he looks down at his hands, he comes apart into rags that blow back to the cloth
    a = d.ang; d.gaze = 1
    n = (10, 14)[d.held] * slow
    for i in range(n): k = (i + 1) / n; d.dim = .8 + 2.4 * k; d.p = d.rest.mix(HANDS, ease(k * 1.4)); d.ang = lerp(a, (40, -78, 48)[d.kind], ease(k * 1.4)); d.calm = False; yield
    for i in range(10):
        d.dim = 4; d.gone = (i + 1) / 10; y = 32 * (1 - d.gone) + 2
        for j in range(2): homeward(c, me, fl, ('rag', FX[d.lv - 1][0])[(i + j) % 3 == 2], d.x + random.uniform(-7, 7), d.y, y, 15 + i // 2, 5)
        yield
    d.hidden = True
def falls(c, d):                                     # one blow and he is only bones and cloth
    q = Dead.cell(d); d.hidden = True; me = c.me
    for px, mx, my in parts(q, 8, 5): c.pieces.append(Piece(px, d.x + mx, d.y + 1, -my, mx * .05 + random.uniform(-.3, .3) - .5 * (d.x > 130), random.uniform(-.2, .4), random.uniform(.2, 1.2), g=.32, spin=random.choice((-.1, .1)), rest=14))
    rags(c, d.x, d.y, 14, d.lv, 5, 1.4, 5, 20); c.puff(d.x, d.y, 9, 5, 'bnnk', 10, vu=.4)
WAYS = (fencer, piker, headsman)
def soul(c, me, fl, d, crew, wait_, until, s):       # one of them from the turf to the rags
    yield from until_(lambda: crew.bit, 30); yield from wait(wait_); s['open'] = c.t; yield from rise_out(c, d, fl.level); d.late = until[0] - 8
    def mind(new=True):
        for g in ((-1, 5), (1, 2)) * new: d.gaze = g[0]; yield from wait(g[1])     # where is he, who is there
        seen = crew.turned; over_ = lambda: c.t >= until[0]
        while not over_():
            T = crew.mark()
            if crew.turned != seen: seen = crew.turned; d.dir = 'right' if crew.T.x > d.x else 'left'; d.gaze = 1 if (me.x - d.x) * d.f > 0 else -1; yield from d.play(Key(UPR, 5, d.restang)); d.gaze = 1; yield from wait(2 + 2 * d.kind); continue
            if T is None: yield from (guard(c, d, lambda: over_() or crew.T is not None)); continue
            yield from WAYS[d.kind](c, d, T, lambda: over_() or T.hidden or crew.T is not T)
        yield from fades(c, me, fl, d)
    go = mind()
    while next(go, 1) is None:
        if d.broken: falls(c, d); return
        if d.recall: yield from fades(c, me, fl, d, False); return
        if crew.lane and d.dim == 0 and in_lane(c, d): crew.axe = crew.axe and d.kind != 2; yield from aside(c, d); go = mind(False); continue
        yield
def brain(c, G, wild=1.0):                           # a foe: turns to who plagues it, draws back, throws itself at him, hangs open a moment
    G.way = lambda: None; me = c.me
    while not G.hidden:
        men = [d for d in c.crew.men if not d.hidden and d.up == 1]
        if G.stunned > 0 or G.held_ or G.asleep: G.mood = ''; yield; continue
        if G.prey is None or G.prey.hidden: G.prey = min((d for d in men if abs(d.x - G.x) < 60), key=lambda d: abs(d.x - G.x) + abs(d.y - G.y) + 40 * d.kind, default=me)      # the cutlass comes to its face
        p = G.prey; f = 1 if p.x > G.x else -1; G.dir = 'right' if f > 0 else 'left'; gap = abs(p.x - G.x); G.cool -= 1; G.mood = ''
        if G.cool <= 0 and gap < 54 and abs(p.y - G.y) < 16 and p is not me:
            G.mood = 'wind'
            for i in range(9 if not G.big else 11):
                if G.stunned > 0 or G.hidden: break
                G.lean = -.026 * i * f; G.lv = 0; G.sq = 1 - .012 * i; G.x -= .3 * f; yield
            if G.stunned > 0 or G.hidden: continue
            G.mood = 'lunge'; far = min(26, max(10, gap - 14)) if not G.big else min(34, max(16, gap - 12)); dy = max(-3, min(3, p.y - G.y)); c.dust(G.x - 6 * f, G.y, 6, -f)
            for i in range(4):
                if G.hidden: break
                G.x += far / 4 * f; G.y += dy / 4; G.lean = .24 * f; G.steps += 4
                for d in men:
                    if not d.hidden and (not d.dodge or G.horn) and 0 < (d.x - G.x) * f < (22 if G.big else 11) + G.w * .5 and abs(d.y - G.y) < 9: d.broken = True; G.horn = False; c.jolt = 3; c.stop = 2
                yield
            G.mood = 'open'; c.dust(G.x + 6 * f, G.y, 5, f)
            for i in range(13):
                if G.stunned > 0: break
                G.lean = .2 * f * (1 - i / 13); G.x -= far * .125 * f * (i > 4); yield
            G.cool = round(44 / wild); G.mood = ''; continue
        dx, dy = (G.home[0] - G.x, G.home[1] - G.y) if G.home else (gap * f if gap > G.gap else 0, me.y - G.y if gap > G.gap else 0); L = abs(dx) + abs(dy)
        if L > 3: G.x += max(-G.pace, min(G.pace, dx * .1)); G.y += max(-.5 * G.pace, min(.5 * G.pace, dy * .06)); G.steps += 1
        yield
Dead.dodge = Dead.broken = Dead.recall = Dead.held = False; Dead.late = 0; Mob.prey = None; Mob.mood = ''; Mob.cool = 30; Mob.asleep = False; Mob.gap = 74; Mob.home = None; Mob.pace = .6; Mob.horn = False
SPOT = ((46, 15), (62, -20), (70, 23))               # where they climb out: before him low, before him high, low by the foe; never on his column, never in his lane
LIFE = (52, 66, 98, 107)                            # frames from the first man's feet to the last rag: tapped, stage 1 2 3
def spent(fl, n):                                    # n steps of white leave the skull; how many it had
    had = min(n, math.floor((getattr(fl, 'sum', fl.full) + .06) / STEP[fl.level - 1])); fl.sum = max(0, getattr(fl, 'sum', fl.full) - had * STEP[fl.level - 1]); fl.sum = 0 if fl.sum < .1 else fl.sum; return had
def ground(c, me, fl, i):                            # the turf cracks for the next man; not where a foe stands
    x, y = me.x + SPOT[i][0] * me.f, me.y + SPOT[i][1]
    if any(not f.hidden and abs(f.x - x) < 24 and abs(f.y - y) < 12 for f in c.foes): x -= 16 * me.f
    return seam(c, x, y, fl.level), x, y
def loose(c, me, fl, b, lit, n, seams=None, held=False):          # the skull goes; n men come while it flies and bites
    crew = c.crew; c.go(bitten(c, me, fl, b, lit, crew)); crew.reels = crew.blows = crew.more = 0; crew.bit = crew.axe = False
    for d in crew.men: d.recall = not d.hidden and d.dim == 0     # a new call takes the old man back: never more than three
    for i in range(n):
        s, x, y = seams[i] if seams else ground(c, me, fl, i); d = Dead(c, x, y, i, me.f, fl.level); d.hidden = True; d.up = 0; crew.men.append(d); w = 6 * i; d.held = held
        d.until = ends = [c.t + 21 + LIFE[n if held else 0] - 24 - 8 * (n - 1 - i)]; c.go(soul(c, me, fl, d, crew, w, ends, s))
def bulge(c, me, fl, l):                             # the drawing pushes out of the cloth: first only a black swelling, then its brow and eyes, then all of it, straining at the last threads
    b = Bite(c, fl, 0, me.y, 0); b.hold = 0; b.k = 0.0; b.held = True; draw = b.draw
    def shown(sc):
        if not b.held: draw(sc); return
        q = b.px(); k = b.k; p = fl.at(.27, 0); push = 1.5 + 2.5 * k; X, Y = p[0] + push * me.f, p[1] + 6; w = (5, 6, 8)[l - 1]; b.x, b.y, b.lift = X, me.y - 1, me.y - Y
        hide = lambda x, y: (y + 14) / 16 + (1 if x < 0 else 0) * .25 > (k - .5) * .8     # how far down the cloth has slid off its brow
        q = {(x, y): {'W': 'b', 'y': 'n', 'b': 'n'}.get(v, 'k') if hide(x, y) else v for (x, y), v in q.items()}; rim = {(x + i, y + j): SK().field[l - 1][1] for x, y in q for i in (-1, 0, 1) for j in (-1, 0, 1)}; q = {**rim, **q}
        if k > 1.6: q.update({(-w - i, -4 + g * (3 + i // 2)): 'n' for i in range(1, 7) for g in (-1, 0, 1)})      # threads that still hold it
        sc.put(Cell({(x * me.f, y): v for (x, y), v in ink(q).items()}, True), b.x, b.y, lift=b.lift, shadow=False, z=3)
    b.draw = shown; return b
CASTW = P(sink=1, lean=-.22, near=(-4, -18), far=(2, -17), feet=((6, -1), (-6, 0))); CASTS = P(sink=4, lean=.38, near=(10, -13), far=(5, -10), feet=F_(13, -9), tail=6)
def back_(me, n): yield from me.play(Key(me.rest, n, me.restang, -7, 'both')); me.calm = True      # his weight comes back off the front foot: he stands where he stood
def called(c, me, fl, out=8):                        # tapped: the flag is thrown forward, the skull tears itself off it; one man comes
    keys.tap('heavy'); lit = spent(fl, 1); yield from me.play(Key(CASTW, 7, -132))
    for i, _ in enumerate(me.play(Key(CASTS, 3, -14, 6, 'line', True))):
        if i == 1: fl.bare = True; b = Bite(c, fl, me.x + 16 * me.f, me.y + 1, 21, lit > 0); b.g = me.f; loose(c, me, fl, b, lit > 0, lit)
        yield
    c.jolt = 2; rags(c, me.x + 18 * me.f, me.y, 20, fl.level, 5, 1.8); yield from me.play(Key(CASTS, 4, -8, 1)); yield from back_(me, out)
def raised(c, me, fl, n, out=8, each=10):            # held: the skull works itself out of the cloth, for every stage the turf cracks where one more will come
    l = fl.level; keys.press('heavy', l); had = spent(fl, n); up = P(sink=0, lean=-.08, near=(5, -19 if l < 3 else -15), far=(7, -14 if l < 3 else -9), feet=F_(5, -6)); yield from me.play(Key(up, 8, -88)); b = bulge(c, me, fl, l); b.g = me.f; fl.bare = True; seams = []; me.calm = False
    for k in range(1, n + 1):
        keys.stage(k); fl.hot = 9; c.jolt = max(c.jolt, k); c.dust(me.x - 6, me.y, 4 + k, -1); c.dust(me.x + 8, me.y, 4 + k, 1); torn(c, me.x, me.y + 1, 6 + 2 * k, (1, -1)[k % 2], 20)
        if k <= had: seams.append(ground(c, me, fl, k - 1)); _, x, y = seams[-1]; c.burst('dirt', x, y, 1, 5, 1.2, lift=1.2, shape='chip', rest=12, life=16, glow=False)
        rags(c, me.x - 8 * me.f, me.y, 30, l, 2, 1.2)
        for i in range(each):
            q = copy.copy(up); d = 1.5 * k * math.exp(-i * .35); q.sink = up.sink + d + .5 * math.sin(i * .8); q.tail = 2 + 2 * k + math.sin(i * .7); q.plait = math.sin(i * .5) * k; me.p = q; me.tremble = int(k == 3 and i % 3 == 0); b.k = k - 1 + ease(min(1, (i + 1) / 6)); b.jaw = (0, 1, 3)[k - 1] * (.6 + .4 * math.sin(i * 1.1)); b.nod = me.f * (i % 4 > 1); yield
    me.tremble = 0; keys.let('heavy'); yield from me.play(Key(P(sink=0, lean=-.24, near=(-2, -20), far=(3, -18), feet=((7, -2), (-6, 0))), 4, -126))
    for i, _ in enumerate(me.play(Key(CASTS, 3, -14, 5, 'line', True))):
        if i == 1: b.held = False; b.x, b.y, b.lift = me.x + 16 * me.f, me.y + 1, 21; loose(c, me, fl, b, had > 0, had, seams, True)
        yield
    c.jolt = 3 + n; rags(c, me.x + 18 * me.f, me.y, 20, l, 6 + n, 2); yield from me.play(Key(CASTS, 5, -8, 1)); yield from back_(me, out)
def lash(c, me, fl, push=2, hp=2, **k):              # his own blow: it names the foe they go for
    got = hits(c, me, fl, push, **k)
    for f in got: f.hp -= hp; f.mood = ''; f.held_ = False
    if got: g = min(got, key=lambda f: abs(f.x - me.x)); g.prey = me if g.prey is None else g.prey; c.crew.struck(g)
    for f in got:
        if f.hp <= 0: f.wreck(2.0, 10, 1.4 * me.f)
    return got
def field(level, foes, x=44, full=1.0, low=0):       # foes: x, y past his row, big, hp, how wild
    c, me, fl, _ = flag_stage(level, (), x, low); Crew(c, me, fl); fl.full = fl.sum = full; fs = []
    for q in foes: fs.append(foe_(c, *q))
    return c, me, fl, fs
def foe_(c, x, dy, big=False, hp=6, wild=1.0, dir='left'): f = Mob(c, x, c.me.y + dy, big, dir); f.hp = hp; f.home = (x, c.me.y + dy) if x < 150 else None; g = brain(c, f, wild); c.go(g) if hasattr(c, 'scripts') else c.__dict__.setdefault('first', []).append(g); return f
def one(fn): fn(); yield
def later(c, n, text): c.go(after(n, one(lambda: keys.say(text))))
def until_(test, most=60):
    for _ in range(most):
        if test(): return
        yield
def gone_all(c, me, n=5, most=130): yield from until_(lambda: all(d.hidden for d in c.crew.men), most); yield from me.stand(n)
def a_heavy(level):
    c, me, fl, fs = field(level, ((112, 0, False, 30),), 27); F = fs[0]
    def run():
        F.cool = 2; keys.say('tapped: the skull bites, a dead man goes'); yield from me.stand((2, 3, 3)[level - 1]); yield from called(c, me, fl)
        if level > 1:
            yield from me.stand((0, 14, 9)[level - 1]); keys.say(('', 'held to 2: a second man, a pike', 'held to 3: a third man, an axe')[level - 1]); later(c, (45, 46, 56)[level - 1], ('', 'the pike goes round to its back', 'the axe waits till it reels')[level - 1]); yield from raised(c, me, fl, level, 8, (10, 9, 8)[level - 1]); yield from gone_all(c, me, 2); return
        yield from until_(lambda: c.crew.blows > 0, 70); yield from me.stand(4); keys.say('held: he stays longer and cuts twice'); yield from raised(c, me, fl, 1, 8, 7); M = c.crew.men[-1]; F.cool = 99; yield from until_(lambda: M.up == 1 and abs(F.x - M.x) < 47 and abs(F.y - M.y) < 14, 50); F.cool = 0; yield from until_(lambda: c.crew.men[-1].hidden and c.crew.men[-1].up == 1, 110)
        keys.say('no white left: it falls short, nobody comes'); yield from called(c, me, fl); yield from me.stand(8)
    return film(c, run())
def heads_for(me, G, gap, speed, run=False, dy=0):   # he goes, and his men make way for his point
    me.c.crew.lane = True; keys.stick(1, (dy > 0) - (dy < 0)); n = max(2, (min(G.x, G.home[0]) if G.home else G.x) - me.x - gap); q = me.go(n, speed, run, me.rest, False); L = max(1, n / speed)
    for _ in q: me.y += dy / L; yield
    keys.stick()
def a_rule(level):                                   # the lesson: held to stage 2 at the far one, one goes behind; a second comes at him, he strikes it, they change over
    c, me, fl, fs = field(level, ((120, -7, False, 30),), 29); F = fs[0]; crew = c.crew; y0 = me.y
    def run():
        keys.say('held to 2: the skull goes first'); yield from me.stand(6); later(c, 48, 'for the one it bit his men go'); yield from raised(c, me, fl, 2, 8, 11)
        P_ = crew.men[1]; later(c, 32, 'the pike goes behind it on purpose'); yield from until_(lambda: P_.up == 1, 40); crew.shift(18); yield from me.stand(6); N = c.near_ = foe_(c, 60, 48, False, 3); N.home = (63, y0 + 17); N.pace = 1.6; N.cool = 400; N.prey = me; yield from until_(lambda: crew.blows >= 2 and N.y < y0 + 21, 60)
        yield from me.stand(4); go = me.go(4, 1, False, me.rest, False); keys.say('he strikes another: they change over'); keys.stick(1, 1); F.asleep = True; crew.lane = 2
        for _ in go: me.y += 1.6; yield
        keys.stick(); keys.tap('light')
        yield from wide(c, me, fl, (6, 3, 4), lambda: (lash(c, me, fl, 3.4, 1, reach=fl.L + 16, dy=21, ang=6, fill=STEP[level - 1], stun=26), setattr(N, 'vx', 8.5), setattr(N, 'home', (104, N.y)), c.go(after(4, one(lambda: setattr(crew, 'lane', False))))), 3); N.vy = 0; c.go(until_(lambda: N.hidden and not crew.leave(9, 6), 70)); yield from hop(me, 12, 5); yield from me.settle(6); yield from gone_all(c, me, 12, 160)
    return film(c, run())
def a_big(level):                                    # the big one: from both sides, it turns from one to the other, its back is his; one is left and walks back to his side
    c, me, fl, fs = field(level, ((110, 0, True, 8),), 28); G = fs[0]; crew = c.crew
    def run():
        keys.say('held to 2: the skull stops the big one'); yield from me.stand(4); yield from raised(c, me, fl, 2, 8); later(c, 14, 'one before it, one behind: it turns about'); C, P_ = crew.men; yield from until_(lambda: G.prey is P_ and G.mood == 'wind', 90); G.horn = True; keys.say('its horn breaks one, its back is open'); yield from until_(lambda: P_.hidden, 20)
        yield from heads_for(me, G, fl.L + 24, 3.4, True); keys.tap('light'); G.hp = 2; C.until[0] += 40
        yield from point(c, me, fl, (5, 2, 6), 13, lambda: lash(c, me, fl, 4, 2, reach=fl.L + 20, size=1.8, stop=3, fill=STEP[1])); crew.leave(25, 0); c.go(after(1, one(lambda: setattr(crew, 'lane', False)))); keys.say('it is down: the last man guards his side'); yield from hop(me, 28); yield from me.settle(6); yield from gone_all(c, me, 3)
    return film(c, run())
def a_fight(level):
    c, me, fl, fs = field(level, ((84, -3, False, 3), (100, 8, False, 4)), 34, 1 - 2 * STEP[2]); A, B = fs; crew = c.crew; A.cool = 200; B.cool = 45
    def run():
        keys.say('lights: each hit whitens the skull'); yield from me.stand(1); keys.tap('light'); yield from wide(c, me, fl, (5, 3, 3), lambda: lash(c, me, fl, 1, 1, ang=6, fill=STEP[2])); keys.tap('light'); yield from point(c, me, fl, (4, 2, 3), 6, lambda: lash(c, me, fl, 2.6, 2, reach=fl.L + 16, size=1.3, stop=2, fill=STEP[2])); yield from hop(me, 16, 4)
        B.home = (104, me.y + 2); B.hp = 2; B.cool = 2; keys.say('tapped: it bites, one man comes'); G = foe_(c, 208, -1, True, 99); G.home = (110, me.y); G.pace = 1.5; G.cool = 90; yield from called(c, me, fl, 5); yield from me.stand(4); later(c, 11, 'held to 3: it bites the big one, three come'); yield from raised(c, me, fl, 3, 6, 8); later(c, 20, 'before it, behind it, and one who waits'); 
        yield from until_(lambda: crew.axe, 90); crew.shift(40); yield from until_(lambda: crew.fell, 40); yield from me.stand(3); keys.say('it reels: they make way for his point'); G.hp = 2; yield from heads_for(me, G, fl.L + 19, 4, True); keys.tap('light')
        yield from point(c, me, fl, (5, 2, 5), 10, lambda: lash(c, me, fl, 4, 2, reach=fl.L + 18, size=1.8, stop=3, fill=STEP[2])); crew.leave(4, 5); c.go(after(5, one(lambda: setattr(crew, 'lane', False)))); yield from hop(me, 30); yield from me.settle(5); yield from gone_all(c, me, 0)
    return film(c, run())
SCENES = dict(arms=arms, a_light=a_light, a_rule=a_rule, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight); LEVELS = dict(a_rule=(2,), a_big=(2,), a_fight=(3,))
