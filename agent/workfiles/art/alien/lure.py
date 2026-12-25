# lure.py: the Lure of the lamp fish (weapon 7, body lampb): his lamps leave his crest, foes walk to them, and under them the beast of the deep comes up out of
# the land. a b c are one weapon; his coat of light: a lamps called home, b what the beast swallowed (given back it is more beasts), c his leap
from scene import *
import mob, body_lamp
KIND = 'lampb'
INKS = {1: 'Wybn', 2: 'Wsob', 3: 'Wsbk'}            # a level's light: core, body, edge, shade. 1 clear water 2 gold 3 the dark of the deep with a gold edge
FLY = {1: 'WWyyb', 2: 'Wssob', 3: 'Wsbnk'}; EDGE = {1: 'n', 2: 'n', 3: 'k'}
def both(*gs):                                      # side by side till the longest is done
    gs = list(gs)
    while gs:
        for g in list(gs):
            try: next(g)
            except StopIteration: gs.remove(g)
        if gs: yield
def rim(px, e='k'): return {**{(x + a, y + b): e for x, y in px for a, b in N4}, **px}
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
def low(px, floor=2): return {q: v for q, v in px.items() if q[1] <= floor}
class Lamp:
    def __init__(s, i): s.i = i; s.x = s.y = s.up = 0; s.out = False; s.lit = 1; s.hist = []; s.hide = False; s.new = True; s.want = None
class Lure:
    """his lamps: parts of his crest till one goes out; an empty place is left there, the same lamp flies"""
    def __init__(s, c, me):
        s.c, s.me, s.l = c, me, me.level; s.lamps = [Lamp(i) for i in range(me.level)]; s.motes = []; s.beat = 0; s.quiet = False; c.lu = s; live = me.live
        def gone(): p = live(); p.hide = (*p.hide, *(f'lamp{L.i + 1}' for L in s.lamps if L.out)); return p
        me.live = gone; c.each.append(s.draw)
    @property
    def main(s): return s.lamps[0]
    def home(s, i):                                  # x, height of a lamp's place on him right now, with its lag
        me = s.me
        if me.loose: x, y = body_lamp.place(me, i)
        else: x, y = body_lamp.AT[me.kind, me.level, me.side_][i]
        return me.x + me.f * x, me.lift + me.hover - y
    def orb(s, L):
        P, _, B = alien.picked(s.me.kind, s.me.level, 'right'); r = P[f'lamp{L.i + 1}']['rows']; h, w = len(r), len(r[0]); n = s.c.t // 4 % 8; q = {(x - w // 2, y - h // 2): B[v][n] if v in B else v for y, row in enumerate(r) for x, v in enumerate(row) if v != '.'}
        return q if L.lit > .5 else {a: {'W': 'b', 'y': 'b', 'b': 'n'}.get(v, v) for a, v in q.items()}
    def step(s):
        s.me.rest.hide = tuple(f'lamp{L.i + 1}' for L in s.lamps if L.out); t = s.c.t; s.beat = max(0, math.sin(t * .17)) ** 4
        for L in s.lamps:
            if not L.out: L.x, L.up = s.home(L.i); L.y = s.me.y
            L.hist.append((L.x, -L.up, L.y, t, L.out)); del L.hist[:-12]
        if not s.quiet: s.alive()
    def alive(s):                                    # what lives round them: 1 it drips, 2 small lights fly in and die, 3 dark fry swim out of them
        t, l = s.c.t, s.l
        for L in s.lamps:
            if L.hide or L.lit < .5: continue
            if l == 1 and t % 30 == 24: s.mote('drip', L.x, L.y, max(3, L.up - 5), life=30)
            if l == 2 and t % 17 == 5 + 6 * L.i: s.mote('moth', L.x, L.y, L.up - 7, life=44, on=L, r=15, a=(t * 2.4) % 6.28)
            if l == 3 and t % 46 == 6 + L.i * 14 and (L.out or s.me.calm): s.mote('fry', L.x, L.y, L.up - 5, life=40, r=4, a=t * 1.7, on=L, z=4 if L.out else -2)
    def mote(s, kind, x, y, up, vx=0, vu=0, vy=0, life=30, on=None, r=0, a=0, z=4): s.motes.append(dict(kind=kind, x=x, y=y, up=up, vx=vx, vu=vu, vy=vy, life=life, t=0, on=on, r=r, a=a, z=z, down=0, way=[]))
    def shed(s, L, n=2, power=1.6):                  # thrown off a sweep
        for _ in range(n):
            a = random.uniform(0, 6.28); k = {1: 'drip', 2: 'moth', 3: 'fry'}[s.l]; vx = (L.x - L.hist[-2][0]) * .22 if len(L.hist) > 1 else 0; s.mote(k, L.x + math.cos(a) * 3, L.y, L.up - 5, vx + math.cos(a) * power * .5, 1 + math.sin(a) * power * .5, life=random.randint(16, 28))
    def moving(s):
        c = s.c; left = []
        for m in s.motes:
            m['t'] += 1; q = m['t'] / m['life']; k = m['kind']; on = m['on']
            if q >= 1: continue
            if on and not on.out and abs(s.me.vx) + abs(s.me.vy) > .4: on = m['on'] = None; m['vx'] = m['vu'] = 0     # it does not trail from his crest as he goes
            if k == 'drip':
                if m['down']: m['down'] += 1
                else:
                    m['x'] += m['vx']; m['vu'] -= .16; m['up'] += m['vu']
                    if m['up'] <= 0: m['up'] = 0; m['down'] = 1; m['life'] = m['t'] + 13
            elif on and not on.hide: m['a'] += .2 if k == 'moth' else .16; r = m['r'] * (1 - q) ** .7 if k == 'moth' else m['r'] + 13 * q; X, U = on.x + math.cos(m['a']) * r, on.up - 6 + math.sin(m['a'] * (1 if k == 'moth' else 1.3)) * r * .7; m['vx'], m['vu'] = X - m['x'], U - m['up']; m['x'], m['up'], m['y'] = X, max(2, U), on.y + math.sin(m['a']) * 2
            else: m['x'] += m['vx']; m['up'] = max(1, m['up'] + m['vu']); m['vx'] *= .92; m['vu'] = m['vu'] * .92 + (math.sin(m['t'] * .6 + m['a']) * .12)
            m['way'].append((m['x'], m['up'])); del m['way'][:-8]; left.append(m); px = {}
            if k == 'drip':
                d = m['down']
                if d: px = {(0, 0): 'y', (-1, 0): 'b', (1, 0): 'b'} if d > 8 else {(-2, -1): 'W', (2, -1): 'W', (0, 0): 'y', (-1, 0): 'W', (1, 0): 'y'} if d < 4 else {(-3, -1): 'y', (3, -1): 'y', (-1, 0): 'y', (0, 0): 'W', (1, 0): 'y', (-2, 0): 'b', (2, 0): 'b'}
                else: px = rim({(0, 0): 'W', (0, -1): 'W', (0, -2): 'y', (1, 0): 'y'}, 'b')
            elif k == 'moth':
                o = (m['t'] // 2) % 3; w = ((-1, -2), (1, -2), (-1, -1), (1, -1)) if o == 0 else ((-2, 0), (2, 0), (-1, 0), (1, 0)) if o == 1 else ((-1, 1), (1, 1)); px = {**{a: 's' for a in w}, (0, 0): 'o'}
                if q >= .92: px = {(0, 0): 'W', (1, 0): 's', (0, 1): 's'}
            else:
                W = m['way'][::-1]; n = max(2, round(len(W) * min(1, (1 - q) * 2.2, q * 8)))
                W = [(lerp(a[0], b[0], v), lerp(a[1], b[1], v)) for a, b in zip(W[:n], W[1:n]) for v in (0, .34, .67)] or W[:1]
                if on and math.hypot(m['x'] - on.x, m['up'] - on.up) < 7: continue
                W = [w for i, w in enumerate(W) if sum(math.dist(u, v) for u, v in zip(W[:i], W[1:i + 1])) < 7]
                for i, (a, b) in enumerate(W):
                    X, Y = round(a - m['x']), round(m['up'] - b); px[X, Y] = 'k'
                    if 1 < i < 8: px[X, Y + 1] = 'k'; px[X, Y - 1] = 'b'
                px[0, 0] = 's'
                if len(W) > 12: px[X, Y - 1] = px[X, Y + 1] = 'k'
            c.sc.put(Cell(low(px, 1), True), m['x'], m['y'], lift=m['up'], shadow=False, z=m['z'])
        s.motes = left
    def blades(s, sc, x, y, r, t, k=1):              # the grass that catches the light, or leans to it
        l = s.l; A, B, C, D = INKS[l]; px = {}; X, Y = round(x), round(y); G = 7
        for gx in range((X - r) // G, (X + r) // G + 1):
            for gy in range((Y - r // 3) // 4, (Y + r // 3) // 4 + 1):
                if noise2(gx, gy, 3) > .62 * k: continue
                a, b = gx * G + round(noise2(gx, gy, 1) * 4) - X, gy * 4 + round(noise2(gx, gy, 2) * 2) - Y; d = math.hypot(a, b * 2.8) / r
                if d > 1: continue
                w = -1 if a > 3 else 1 if a < -3 else 0; hot = d < .55 + .3 * s.beat
                if l == 3: T = (((0, 0), 'n'), ((w, -1), 'n'), ((2 * w, -2), 'b' if hot else 'n'), ((3 * w, -2), 's' if hot else 'b'), ((2, 0), 'n'), ((2 + w, -1), 'n'), ((2 + 2 * w, -1), 'b'))       # lies toward it
                else: T = (((0, 0), D if l == 2 else C), ((0, -1), C if l == 2 else B), ((0, -2), B), ((2, 0), D if l == 2 else C), ((2, -1), B), ((2, -2), A if hot else B), ((2 + w, -3), A if hot else B), ((4, 0), 'g'), ((4, -1), B))
                px.update({(a + u, b + v): q for (u, v), q in T})
        sc.flat(Cell(px, True), X, Y)
    def draw(s, sc, t):
        s.step(); me, l = s.me, s.l
        for i, L in enumerate(s.lamps):
            if L.hide or me.hidden: continue
            if L.lit > .5 and (L.out or i == 0): s.blades(sc, L.x, L.y + 2, (12, 15, 18)[l - 1] if L.out else (9, 11, 14)[l - 1], t)
            if not L.out: continue
            if L.want is None and len(L.hist) > 3 and math.dist(L.hist[-1][:2], L.hist[-3][:2]) > 5: s.trail(sc, L, t)
            sc.flat(Cell({(x, y): 'g' for x in range(-3, 4) for y in (0, 1) if abs(x) + y < 4}), L.x, L.y); sc.put(Cell(s.orb(L), True), L.x, L.y, lift=L.up, shadow=False, z=7)
        s.moving()
    def trail(s, sc, L, t, n=6):                     # what it sheds on its way: loose shreds, clear of his crest and of each other. 1 drops 2 sparks 3 black slivers, a gold edge
        T = [q for q in L.hist if t - q[3] <= n and (q[4] or L.out)]
        if len(T) < 2: return
        me, l = s.me, s.l; way = curve([(a - me.x, b) for a, b, *_ in T])[::-1]; px = {}; far = 0; j = 0; turn_ = L.x - L.hist[-2][0]
        for (x, y), (x2, y2) in zip(way, way[1:]):
            far += math.dist((x, y), (x2, y2))
            if far > 21 or j > 2: break
            if far < (8, 14, 20)[j]: continue
            m = math.dist((x, y), (x2, y2)) or 1; ux, uy = (x2 - x) / m, (y2 - y) / m; o = ((-2, 2, 0), (2, -2, 1), (0, 2, -2))[l - 1][j]; x, y = x - uy * o, y + ux * o; j += 1
            if math.hypot(x, y + 22 + me.lift) < 17: continue
            for i in range(((5, 4, 2), (4, 3, 2), (6, 4, 3))[l - 1][j - 1]):
                X, Y = round(x + ux * i), round(y + uy * i); px[X, Y] = ('W' if i < 2 else 'y') if l == 1 else ('W' if i == 0 else 's' if i < 3 else 'o') if l == 2 else 's' if i == 0 else 'k'
                if i < 2 and j < 3: px[X, Y + 1] = 'yok'[l - 1] if l != 2 else 'o'
        sc.put(Cell(low(px, 3), True), me.x, me.y, shadow=False, z=2.6)
def hook(n, ang, bow=1, w=4.4, T='kknso'):         # a hooked tooth: its tip at (0, 0), its root n px off along ang; tones body, back, light, root, gum
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); px = {}
    for i in range(round(n * 3) + 1):
        q = i / 3 / n; h = .35 + w / 2 * min(1, q * 1.25) ** .8; o = bow * n * .42 * q * q; j = -h
        while j <= h: X, Y = i / 3, o + j; px[round(X * u - Y * v), round(X * v + Y * u)] = T[4] if q > .92 else T[3] if q > .74 else T[2] if j * bow < -h * .45 and q > .2 else T[1] if j * bow > h * .5 else T[0]; j += .4
    return px
def aside(c, x, y, z=6): return min(z, c.me.y - y - .8) if abs(x - c.me.x) < 27 and not c.me.hidden else z     # no light of a hit before him
def hooked(c, foe, f, size):                        # level 3: black teeth out of nowhere stick in its edge, go with it, and stay behind torn out as it is thrown on
    t0 = c.t; A = ((-162, -98, -34) if f > 0 else (-18, -82, -146)) + (((152,) if f > 0 else (28,)) if size > 1.15 else ()); n = 13 if size > 1.15 else 11; at = [0, 0, 0]
    def d(sc, t):
        k = t - t0
        if k > 13: return
        if k < 6: at[:] = foe.x, foe.y, foe.high * .62 + foe.lift
        rx, ry = (13, 9) if foe.big else (8, 6)
        for j, a in enumerate(A):
            ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); m = max(0, k - 5); o = (10, 4, 0, -1, -1, 0)[k] if k < 6 else 1 + m * 1.6; x = at[0] + ca * (rx + o) - f * m * .5; up = at[2] - sa * (ry + o) - m * m * .16; px = hook(n, a + (f * m * (7 + 3 * j) if m else 0), 1 if ca > 0 else -1, 3.4)
            if k > 9: px = {q: v for q, v in px.items() if soft(q[0] + j * 9, q[1], 5) > (k - 9) * .24}
            if 1 < k < 6: px = {q: v for q, v in px.items() if math.hypot(*q) > 2.2}
            if 6 <= k < 9:                          # a thread of pink between the tooth and the hole it leaves
                X, Y = foe.x - x + ca * rx * .7, up - (foe.high * .62 + foe.lift - sa * ry * .7); L_ = math.hypot(X, Y)
                if L_ < 26: px = {**{(round(X * i / 14), round(Y * i / 14 + 2.5 * math.sin(i / 14 * math.pi))): 's' for i in range(14) if k < 8 or i % 5 < 3}, **px}
            if up > -4: sc.put(Cell(rim(px), True), x, at[1] + 1, lift=max(1, up), shadow=False, z=aside(c, x, at[1] + 1))
            if k == 2: sc.put(Cell(rim({(0, 0): 'W', (1, 0): 'W', (-1, 0): 's', (0, -1): 's', (0, 1): 'W'}, 'n'), True), foe.x + ca * rx, foe.y + 2, lift=foe.high * .62 + foe.lift - sa * ry, shadow=False, z=7)
    c.each.append(d)
def tongues(q, R, n, f, seed, wide):                # gold tongues torn upward from one place, bent the way it blows, gone from the foot first
    px = {}
    for j in sorted(range(n), key=lambda j: -abs(j - (n - 1) / 2)):
        u = (j - (n - 1) / 2) / max(1, (n - 1) / 2); h = R * (1 - .42 * abs(u)) * (.75 + .5 * noise2(j, seed)) * math.sin(min(1, q * 2.4 + .35) * 1.57); W = wide / n * 1.15 + 1.4
        for i in range(round(h) + 1):
            m = min(1, i / max(1, h))
            if m < q * 1.7 - .7: continue
            w = W * min(1, .55 + m * 2.4) * (1 - m) ** .75 * (.85 + .25 * math.sin(i * .55 + j * 2 - q * 14)); x = u * wide + f * m * m * R * .34 + u * m * m * R * .25 + math.sin(i * .32 - q * 9 + j * 2) * 1.8 * m
            for a in range(-math.ceil(w), math.ceil(w) + 1):
                if abs(a) > w + .2 or (q > .45 and soft(a + j * 7, i - q * 20, 5) < (q - .4) * 1.3): continue
                v = abs(a) / max(.6, w); px[round(x + a), -i] = 'W' if v < .4 and m < .3 and q < .5 else 's' if v < .62 and m < .72 else 'o' if v < .95 and m < .9 else 'r'
    return px
def sting(c, foe, vx=1.6, up=0, size=1.0, stun=16, plain=False, **k):   # the light's own hit. 1 a crown of water 2 petals of fire 3 hooked teeth
    l = c.lu.l; foe.hit(vx, up=up, stun=stun, scrap=False, **k); t0 = c.t; f = 1 if vx >= 0 else -1; A, B, C, D = INKS[l]; c.burst(FLY[l], foe.x, foe.y + 1, foe.high + foe.lift, round((7, 9, 6)[l - 1] * size), 2.6, 0 if f > 0 else 180, 130, lift=1.6, life=15, streak=(3, 5, 6)[l - 1])
    c.burst('steel', foe.x, foe.y + 1, foe.high, 2, 1.6, 0 if f > 0 else 180, 90, lift=2, shape='shard', rest=20, streak=0, life=20)
    def d(sc, t):
        k = t - t0; n = (6, 7, 8)[l - 1]
        if k >= n: return
        px = {}; q = k / n; R = (9, 12, 13)[l - 1] * size
        if l == 1:                                   # five tongues of water thrown up and out, bent over at their ends
            for j, a in enumerate((-160, -125, -90, -58, -22)):
                L_ = R * (1, .8, 1.15, .85, 1)[j] * min(1, .55 + q * 1.4); r0 = R * max(0, q * 1.5 - .5)
                for i in range(round(L_ * 2)):
                    r = i / 2
                    if r < r0: continue
                    m = r / L_; x, y = math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r + 7 * m * m * q; px[round(x), round(y)] = A if m < .6 else B
                    if m < .75: px[round(x) + 1, round(y)] = B
            px = rim(px, 'b')
        elif l == 2: px = {(a, b + 6): v for (a, b), v in tongues(q, R * 1.5, 3, f, s0, R * .55).items()}; px = rim(px, 'n')
        sc.put(Cell(px, True), foe.x, foe.y + 3, lift=foe.high * .8 + foe.lift, shadow=False, z=aside(c, foe.x, foe.y + 3))
    s0 = random.randrange(99)
    if not plain: c.each.append(d) if l < 3 else hooked(c, foe, f, size)
def mark(c, x, y, r, l, life=40):                   # what the light leaves on the ground: 1 wet, bent grass 2 singed 3 grass gone dark, bitten at its edge
    t0 = c.t; s0 = random.randrange(99); T = {1: 'nbg', 2: 'uog', 3: 'knb'}[l]
    def d(sc, t):
        k = (t - t0) / life
        if k >= 1: return
        px = {}
        for a in range(-round(r) - 2, round(r) + 3):
            for b in range(-round(r / 2.4) - 1, round(r / 2.4) + 2):
                q = math.hypot(a, b * 2.5) / r + (soft(a + s0, b * 2, s0) - .5) * .9
                if q > 1 - k * .9 or soft(a * 1.5, b * 3 + s0, 2) < .25 + k * .5: continue
                px[a, b] = T[0] if q < .4 else T[1] if q < .7 else T[2]
        sc.flat(Cell(px, True), x, y)
    c.each.append(d)
def dark(c, o, n=7):                                 # a foe before the fire: its own frame, all in the shade
    o.flash = 0; o.tint = {v: 'w' if v in 'Wsyoi' else 'k' for v in 'Wsyoirubnkgwftdpma'}; c.go(after(n, once(lambda: setattr(o, 'tint', None))))
def arms_of_light(k, r, seed):                       # level 3: the light of the deep opens as an anemone does: nine thick arms out of one foot, lit from inside, their ends curl over; torn from the foot out
    px, far = {}, {}; A = (-84, -62, -42, -21, 3, 24, 44, 64, 83); grow = min(1, .5 + k * 2.1); thin = 1 - max(0, k - .55) * 1.5
    for j in sorted(range(9), key=lambda j: j % 2 == 0):
        g = math.radians(A[j] + 7 * (noise2(j, seed) - .5)); n = r * (1.3, 1.62)[j % 2 == 0] * (.86 + .28 * noise2(j, seed, 2)) * (1 - .24 * abs(A[j]) / 90) * grow; s_ = 1 if A[j] > 0 else -1; x, y = A[j] / 90 * r * .34, 2.5 - 4 * abs(A[j]) / 90; q = 0; W = r * .15
        one = {}
        while q < n:
            m = q / n; a = g + s_ * (1.25 * m ** 2.6 + .2 * k) + .22 * math.sin(m * 5 - k * 6 + j); x += math.sin(a) * .5; y -= math.cos(a) * .5 * (1 if abs(A[j]) < 80 else .9); q += .5
            if m < k * 1.7 - .72: continue
            w = W * (1 - m) ** .55 * (.8 + .32 * min(1, m * 4)) * thin * (.8 + .4 * soft(q * .7, j * 9, seed)) * min(1, .15 + (m - k * 1.7 + .72) * 4) + .5
            for u in range(-math.ceil(w), math.ceil(w) + 1):
                for v in range(-math.ceil(w), math.ceil(w) + 1):
                    h = math.hypot(u, v) / w
                    if h > 1: continue
                    p = round(x + u), round(y + v); t_ = h + .5 * m
                    if p[1] <= 5 - 9 * abs(p[0] / r) ** 1.5 and t_ < one.get(p, (9, 0))[0]: one[p] = t_, 'W' if t_ < .5 and k < .75 else 's' if h < .7 else 'b' if m < .74 else 'o', m
        for p, (t_, v, m) in one.items():
            if m > .22 or t_ < far.get(p, 9): px[p] = v if m > .22 or v != 'W' or t_ < .2 + m else 's'; far[p] = t_ if m <= .22 else -1
    return px
def inside(c, o, vx):                               # thrown no further than the view, where a scene asks for it
    if not getattr(c, 'keep', False): return vx
    return math.copysign(min(abs(vx), max(.5, ((164 - o.x) if vx > 0 else (o.x - 12)) / 15)), vx)
def burstlight(c, L, r, keep=False):                             # the lamp beats once so hard that all round it are thrown: its own drawn flower or eye, by level
    l = c.lu.l; t0 = c.t; x, y, u = L.x, L.y, L.up; A, B, C, D = INKS[l]; mark(c, x, y, r * .8, l); c.jolt = max(c.jolt, 4); s0 = random.randrange(99)
    for o in c.foes:
        if not o.hidden and abs(o.x - x) < r + 10 and abs(o.y - y) < 18: w_ = 1 if o.x >= c.me.x else -1; sting(c, o, inside(c, o, (3.2 if l != 2 else 2.3) * w_), up=2.8, stun=30, plain=l > 1); o.doom = 0 if o.big or keep else 15; dark(c, o) if l > 1 else 0
    for i in range(3 * l if l < 3 else 0): a = i * 2.4; c.lu.mote({1: 'drip', 2: 'moth', 3: 'fry'}[l], x, y, u, math.cos(a) * 2.4, 1.5 + math.sin(a) * 2, life=26)
    def d(sc, t):
        k = (t - t0) / 11
        if k >= 1: return
        if l == 2: sc.put(Cell(rim(tongues(k, r * 1.75, 7, 0, s0, r * .85), 'n'), True), x, y + 1, shadow=False, z=min(-13, c.me.y - y - 1 if abs(c.me.x - x) < r + 16 else 0)); return
        if l == 3: sc.put(Cell(rim(arms_of_light(k, r, s0), 'k'), True), x, y + 1, shadow=False, z=min(-13, c.me.y - y - 1 if abs(c.me.x - x) < r + 16 else 0)); return
        px = {}; R = r * (1 - (1 - min(1, k * 1.7)) ** 2.4); hole = r * max(0, k * 1.5 - .45); m = {1: 7, 2: 6, 3: 13}[l]
        for a in range(-round(r) - 5, round(r) + 6):
            for b in range(-round(r), round(r * .7)):
                h = math.hypot(a, b * 1.35); g = math.atan2(b * 1.35, a) + (.5 * k + h * .075 if l == 2 else h * .03 if l == 3 else 0); e = R * (1 if l == 1 else .72 + .5 * soft(math.cos(g) * 9 + 20, math.sin(g) * 9, 6)) * ({1: .62 + .38 * abs(math.cos(g * m / 2)) ** 3, 2: .5 + .5 * abs(math.cos(g * m / 2)) ** .6, 3: .42 + .58 * abs(math.cos(g * m / 2)) ** 2.2}[l])
                if h > e or h < hole * (.8 + soft(a, b, 2) * .5) or (k > .35 and soft(a * .8, b * .8, 5) < (k - .3) * 1.1): continue
                q = h / max(1, e); px[a, b] = (A if q < .45 else B if q < .8 else C) if l < 3 else ('W' if q < .26 else 's' if q < .4 else 'b' if q < .47 else 'k' if q < .84 else 'n' if q < .9 else 's')
        sc.put(Cell(low(rim(px, EDGE[l]), round(u) + 2), True), x, y, lift=u, shadow=False, z=min(5, c.me.y - y - .7) if abs(c.me.x - x) < r + 16 else 5)
    c.each.append(d)
# the beast of the deep, upright, its mouth to the sky: 1 a lean needle jaw 2 a whole golden head with gills 3 the huge one, ridged, with lamps of its own
# length of its jaws, half its neck (back, throat), height of its hinge over the ground, its hole
BEAST = {1: (29, 10, 7, 11, 16), 2: (31, 15, 11, 15, 25), 3: (42, 21, 16, 21, 36)}
def _dir(a, side): a = math.radians(a); return (math.sin(a), -math.cos(a)), (side * math.cos(a), side * math.sin(a))      # along a jaw, out of the mouth
def front(x, rx): return math.sqrt(max(0, 1 - (x / rx) ** 2)) * rx * .36 - 1 if abs(x) < rx else -99
@functools.lru_cache(maxsize=2000)
def fish(l, op, up, t=0, gill=0, look=0, lit=3, size=1.0):
    """back (what lies behind those in its mouth) and front px round the middle of its hole; op: degrees its back jaw stands off the upright, up 0 to 1: how far out"""
    L, WL, WR, H, R = (v * size for v in BEAST[l]); hy = lerp(L * .84 + 3, -H, up); dl, ol = _dir(-op, -1); dr, or_ = _dir(op * .8, 1); back, fr, tl, tr, far = {}, {}, {}, {}, {}
    st, ln = ((7, 6.5 if op > 4 else 4.4), (6, 8), (7, 12))[l - 1]; wave = math.sin(t * .3)
    def T(u, W): q = max(0, u / L); return W * (1 - q ** (1.5, 2.6, 2.2)[l - 1]) ** (.8, .62, .6)[l - 1] + .6
    def tooth(u, v, k, n):                           # thin, hooked, no two alike: height of the one at u, or none
        i = int(u // st); w = u % st; m = n * (.55 + .7 * noise2(i, k, l)) * (1.25 if u > L * .8 else 1) * min(1, 1.35 - u / L * .5); q = v / max(.1, m); return 0 <= v <= m and abs(w - st * .45 - q * q * 1.6) < st * .3 * (1 - q) ** .8 + .25
    for x in range(-round(L + WL) - 2, round(L + WR) + 3):
        for y in range(round(hy - L * 1.02) - 2, round(R * .4) + 3):
            X, Y = x, y - hy; u, v = X * dl[0] + Y * dl[1], X * ol[0] + Y * ol[1]; q, w = X * dr[0] + Y * dr[1], X * or_[0] + Y * or_[1]; c = None; a, b = T(u, WL), T(q, WR); h = math.hypot(X, Y); bow = (1.6, 2.4, 3.2)[l - 1]; v += bow * math.sin(min(1, max(0, u / L)) * 3.14); w -= bow * math.sin(min(1, max(0, q / L)) * 3.14)
            if q >= 0 and q <= L * .93 and -max(0, q / L - .86) * 9 <= w <= b:            # the lower jaw, away from the light
                m = w / b; e = soft(q, w * 1.5, 3)
                if l == 1: c = 'i' if w < 1 else 'y' if m < .45 else 'b' if m < .8 else 'n'
                elif l == 2: c = 'r' if w < 1.2 else 'o' if m < .42 else 'u' if m < .82 else 'w'; c = 'w' if c == 'u' and int(q + w * .6) % 5 == 0 else c
                else: c = 'r' if w < 1.4 else 'n' if m < .5 else 'k'; c = 'b' if c == 'n' and int(q * .9 - w * .5) % 6 == 0 else c
            if u >= 0 and u <= L and -max(0, u / L - .84) * 12 <= v <= a:                # the back jaw with the skull
                m = v / a; e = soft(u * .8, v, 7)
                if l == 1: c = 'i' if v < 1 else 'W' if m > .62 else 'y' if m > .25 else 'b'; c = 'b' if e > .72 and m > .3 else c
                elif l == 2: c = 'r' if v < 1.2 else 's' if m > .5 else 'o' if m > .2 else 'u'; c = 'n' if m > .8 and e > .42 else 'b' if m > .62 and e > .6 else 'o' if c == 's' and (int(u + (int(v // 3) % 2) * 2) % 5 == 0 and int(v) % 3 == 1) else c
                else: c = 'r' if v < 1.4 else 'b' if m > .72 else 'n' if m > .3 else 'k'; c = 's' if m > .84 and u % 6 < 3 else 'k' if e > .72 and m > .25 else 'y' if e < .2 and m > .5 else c
            if c is None and (Y > 0 and -WL * (1 + .1 * min(1, Y / 12)) <= X <= WR * (1 + .1 * min(1, Y / 12)) or h < (WL if X < 0 else WR) + .6 and not (u > 0 and v < 0 and q > 0 and w < 0)):      # neck and throat
                m = (X + WL) / (WL + WR); e = soft(X, Y, 9)
                if l == 1: c = 'W' if m < .16 else 'y' if m < .5 else 'b' if m < .8 else 'n'
                elif l == 2: c = 'n' if m < .1 and e > .4 else 's' if m < .34 else 'o' if m < .62 else 'u' if m < .85 else 'w'; c = 'o' if c == 's' and int(Y + X * .4) % 5 == 0 else 'w' if c == 'u' and int(Y) % 4 == 0 else c
                else: c = 's' if m < .07 and int(Y) % 6 < 3 else 'b' if m < .22 else 'n' if m < .6 else 'k'; c = 'b' if c == 'k' and int(Y - X * .3) % 5 == 0 else 'k' if e > .75 else c
                for j in range((1, 3, 4)[l - 1]):    # gills: slits that open red
                    gx = WL * ((-.1, -.42, -.5)[l - 1]) + j * (3 + l * .6) + 1.6 * math.sin((Y + 2) / (H + 4) * 3); gy = 3 + j
                    if gy < Y < H * (.95 - .06 * j) + 3 and abs(X - gx) < .55 + gill * 1.1: c = 'r' if gill > .3 and abs(X - gx) < gill else 'w' if l != 3 else 'k' if gill < .3 else 'w'
            if c: fr[x, y] = c
            elif u > 0 and v < 0 and q > 0 and w < 0 and h < L * .66 * (1 + .1 * math.sin(math.atan2(X, -Y) * 9)): back[x, y] = 'r' if h > L * .58 else 'w' if h > L * .4 or (int(math.degrees(math.atan2(X, -Y)) + 90) % 14 < 4 and h > L * .16) else 'k'
            if u > 3 and v < 0 and tooth(u, -v, 1, ln): tl[x, y] = 'W' if -v > ln * .22 else 'e' if l < 3 else 's'
            if q > 2 and q < L * .9 and w < 0 and tooth(q + st * .5, -w, 2, ln * .85): tr[x, y] = 'W' if -w > ln * .2 else 'e' if l < 3 else 's'
            if op > 7 and ((u > 3 and v < 1 and tooth(u + st * .5, 1 - v, 5, ln * .7)) or (q > 3 and q < L * .85 and w < 1 and tooth(q, 1 - w, 6, ln * .6))): far[x, y] = 'u' if l == 1 else 'o'
    at = lambda d, o, u, v: (d[0] * u + o[0] * v, hy + d[1] * u + o[1] * v)
    out = {}
    def fin(p, o, n, T3):                            # a spine and its skin
        for i in range(round(n * 2)): r = i / 2; out[round(p[0] + o[0] * r), round(p[1] + o[1] * r + r * r * .04)] = T3[0] if r > n * .6 else T3[1]
    if l > 1:
        k_ = (9, 12)[l - 2]; N = []
        for j in range(k_):
            y = hy + H * .9 - j * (H * .9 + L * .62) / k_; u = hy - y
            if u > 2: p = at(dl, ol, u, T(u, WL) - .5); o = ol
            else: p = (-WL * 1.05, y); o = (-1, .1)
            n = (6, 9)[l - 2] * math.sin((j + 1.2) / (k_ + 1) * math.pi) ** .6 * (1 if j % 2 == 0 else .72) + wave * .6; N.append((p, o, n))
        if l == 2:
            for (p, o, n), (p2, o2, n2) in zip(N, N[1:]):
                for i in range(9): z = i / 8; fin((lerp(p[0], p2[0], z), lerp(p[1], p2[1], z)), (lerp(o[0], o2[0], z), lerp(o[1], o2[1], z)), lerp(n, n2, z) - 1.6 * math.sin(z * math.pi) - 1, 'nb')
            for p, o, n in N[::2]: fin(p, o, n, 'so')
        else:
            for p, o, n in N: fin(p, o, n, 'so'); fin((p[0], p[1] + 1), o, n * .55, 'ou')
    body = rim({**{q: v for q, v in out.items() if q not in fr}, **fr}, 'k'); teeth_ = rim({**tl, **tr}, 'k')
    if l == 3:                                       # barbels under its chin
        for j, u in enumerate((L * .5, L * .72, L * .9)): p = at(dr, or_, u, T(u, WR) - .5); s_ = math.sin(t * .22 + j * 1.7); body = {**tentacle([p, (p[0] + 5 + s_, p[1] + 3), (p[0] + 7 + 2 * s_, p[1] + 11 - j)], 2, 1, 'nk', 's'), **body}
    px = {**body, **teeth_}; r = (2.6, 3.2, 3.4)[l - 1]; ex, ey = at(dl, ol, L * (.2, .16, .14)[l - 1], WL * (.5, .5, .52)[l - 1]); ex, ey = round(ex), round(ey)
    for x in range(-5, 6):
        for y in range(-5, 6):
            h = math.hypot(x, y)
            if h <= r + 1: px[ex + x, ey + y] = 'k' if h > r else ('k' if abs(x - look) < .9 and abs(y) < r - .4 else 'W' if y < 0 or x < 0 else 'y') if l == 2 else ('k' if math.hypot(x - look, y) < 1.5 else 's' if l == 1 else 'r' if h > r - 1.1 else 'o')
    if l == 3:                                       # its own lamps, the same eyes as his: along the throat
        for j, (d, o, u, v) in enumerate(((dr, or_, L * .46, WR * .52), (None, None, WR * .5, 5), (None, None, -WL * .02, 12))[:lit]):
            a, b = at(d, o, u, v) if d else (u, hy + v); a, b = round(a), round(b); shut = (t + j * 13) % 41 < 3
            for x in range(-3, 4):
                for y in range(-3, 4):
                    h = math.hypot(x, y)
                    if h < 3.3: px[a + x, b + y] = 'k' if h > 2.5 else 'n' if shut else 'k' if x == 0 and abs(y) < 2 else 'W' if x < 0 and y < 1 else 'y'
    cut = lambda p: {q: v for q, v in p.items() if q[1] <= max(front(q[0], R) + 1, -1 if abs(q[0]) >= R else -99)}
    return cut({**rim(back, 'k'), **far}), cut(px)
def turf(l, R, k, t, seed=0):
    """the land before it breaks: a swelling of grass, k 0 to 1 high, cracks running out from its middle; px, its height at x"""
    H = (5, 8, 13)[l - 1] * EASE['out'](k); rx, ry = R * (.5 + .5 * k), R * .4 * (.5 + .5 * k); top = lambda x: H * max(0, 1 - (x / rx) ** 2) ** .8; px = {}
    for x in range(-round(rx), round(rx) + 1):
        e = math.sqrt(max(0, 1 - (x / rx) ** 2)); a, b = -ry * e - top(x), ry * e
        for y in range(round(a), round(b) + 1):
            m = (y - a) / max(1, b - a); n = soft(x + seed, y * 1.4, 4); px[x, y] = 'g' if m > .8 - .1 * (x / rx) and n > .25 or m > .93 else 'g' if (x + y * 3) % 7 == 0 and n > .5 else 'l'
        px[x, round(a)] = 'g' if x > -rx * .1 else 's' if x % 3 else 'l'
    for j in range(5 + 2 * l):                       # the cracks: dark, forked, open widest in the middle
        g = j / (5 + 2 * l) * 6.28 + .3 * noise2(j, seed); n = rx * (.35 + .6 * k) * (.7 + .4 * noise2(j, 3, seed)); q = 0
        while q < n: b_ = g + .5 * (soft(q, j * 5, seed) - .5); x, y = math.cos(b_) * q, math.sin(b_) * q * .42 - top(math.cos(b_) * q) * .9; X, Y = round(x), round(y); q += .5; [px.__setitem__((X + i, Y + h), 'k' if q < n * .5 * k else 'w') for i, h in (((0, 0), (1, 0), (0, 1)) if q < n * .4 * k else ((0, 0),)) if (X + i, Y + h) in px]
    return rim({q: v for q, v in px.items()}, 'g') if k > .3 else px, top
def pit(l, R, k, t, seed=0):
    """the hole, seen from above: dark floor, the wall of earth on its north side only, a torn rim, waves of turf running out from it as from a stone in water; flat px, and the lip before what stands in it"""
    rx, ry = R * k, R * .36 * k; px, lip = {}, {}; wall = (4, 6, 9)[l - 1] * k; edge = lambda a, b: math.hypot(a / max(1, rx), b / max(1, ry)) + (soft(a * .9 + seed, b * 1.3, 6) - .5) * .22
    for x in range(-round(rx) - 6, round(rx) + 7):
        for y in range(-round(ry) - 4, round(ry) + 5):
            h = edge(x, y)
            if h < 1: n = edge(x, y - wall); px[x, y] = 'k' if n < 1 else 'u' if edge(x, y - 2) >= 1 and soft(x, y, 2) > .35 else 'w' if (x * 2 + y) % 7 > 1 else 'n'
            elif h < 1 + 3.4 / max(4, ry) * (.5 + soft(x, y, 8)): px[x, y] = ('w' if soft(x * 1.3, y, 5) > .55 else 'u') if h < 1 + 1.3 / max(4, ry) else 'g'
    for j in range(7 + 3 * l):                       # torn sods stand up round it, their roots to the hole
        g = j / (7 + 3 * l) * 6.28 + noise2(j, 1, seed) * .3; x, y = math.cos(g) * (rx + 1.5), math.sin(g) * (ry + 1); n = 3 + round(3 * noise2(j, 2, seed)); out = lip if math.sin(g) > .15 else px; s_ = 1 if x > 0 else -1
        for i in range(n):
            for h in range(round((n - i) * .55 * k) + 1): out[round(x) + s_ * i, round(y) - h + (0 if math.sin(g) > 0 else 1)] = 'g' if h or i > n - 2 else 'u'
        out[round(x), round(y) - round(n * .55 * k)] = 'w'
    return px, lip
def ripple(c, x, y, r0, r1, n=16, high=3):           # a wave of turf runs out over the land, torn, sinking
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = (t - t0) / n
        if k >= 1: return
        r = lerp(r0, r1, EASE['out'](k)); h = high * (1 - k) ** .7; px = {}
        for i in range(round(r * 5)):
            g = i / round(r * 5) * 6.28; m = soft(math.cos(g) * 14 + 30, math.sin(g) * 14 + 30, seed)
            if m < .3 + k * .45: continue
            a, b = round(math.cos(g) * r), round(math.sin(g) * r * .4)
            for j in range(round(h * m * 1.4) + 1): px[a, b - j] = 'l' if j else 'g'
            px[a, b + 1] = 'g'; px[a, b - round(h * m * 1.4) - 1] = 'u' if m > .62 and h > 1 else 'g'
        sc.flat(Cell(px), x, y)
    c.each.append(d)
def scar(c, x, y, l, R, life=46):                    # the grass closes over it, torn: a seam of earth, lying sods
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = (t - t0) / life
        if k >= 1: return
        px = {}
        for a in range(-round(R), round(R) + 1):
            for b in range(-round(R * .36), round(R * .36) + 1):
                h = math.hypot(a / R, b / R / .36)
                if h > 1: continue
                n = soft(a + seed, b * 1.6, 3); seam = abs(b - math.sin(a * .35 + seed) * R * .07) / (R * .11) + (n - .5)
                if seam < .8 - k * .9: px[a, b] = 'w' if seam < .35 - k * .4 else 'u'
                elif n > .56 + k * .4: px[a, b] = 'g'
        sc.flat(Cell(px), x, y)
    c.each.append(d)
class Beast:
    """it comes up under a lamp, shuts on all who came, sinks back. f: the way its back looks; st: up op gill hole swell shown each frame"""
    def __init__(s, c, x, y, f=1, size=1.0): s.c, s.x, s.y, s.f, s.l, s.size = c, x, y, f, c.lu.l, size; s.up = s.op = s.gill = s.hole = s.swell = 0; s.look = 0; s.seed = random.randrange(99); s.on = True; s.dx = 0; s.R = BEAST[s.l][4] * size; s.top = lambda x: 0; s.lit = 3; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on: return
        l = s.l; m = lambda p: {(a * s.f, b): v for (a, b), v in p.items()}
        if s.swell > 0: px, s.top = turf(l, s.R, s.swell, t, s.seed); sc.flat(Cell(px), s.x, s.y)
        if s.hole > 0: px, lip = pit(l, s.R, s.hole, t, s.seed); sc.flat(Cell(px), s.x, s.y); sc.put(Cell(lip), s.x, s.y, shadow=False, z=s.R * .36 + 1.2)
        if s.up > 0:
            b, fr = fish(l, round(s.op), round(s.up, 2), t // 2 * 2 % 126, round(s.gill, 1), s.look, s.lit, s.size); sc.put(Cell(m(b), True), s.x + s.dx, s.y, shadow=False, z=-s.R * .36 - 1); sc.put(Cell(m(fr), True), s.x + s.dx, s.y, shadow=False, z=s.R * .36 + .6)
    def high(s): return BEAST[s.l][3] * s.size       # its hinge over the land
def spill(c, x, y, l, n, power=1.0):                 # earth and sods thrown up as water is
    R = BEAST[l][4]
    for i in range(n): g = i * 2.4; c.bit(x + math.cos(g) * R * .8, y + math.sin(g) * R * .3, 2, math.cos(g) * 1.1 * power, math.sin(g) * .4 * power, random.uniform(1.4, 3.2) * power, .2, 34, ('turf', 'dirt', 'dirt')[i % 3], shape=('leaf', 'chip', 'chip')[i % 3], rest=16, glow=False)
def tossed(b, mine, big, Ls, op):                    # level 3: the teeth throw them up over its rim, whole; they hang, fall into the open mouth, and it shuts on them
    x, y, z = b.x, b.y, b.size; J = BEAST[3][0] * z; hi = b.high(); top = hi + J * .8; U = (.34, .66, .88, .98, 1, 1, .98, .88, .76, .68, .62); fore = b.R * .36 + 1.4
    for j, o in enumerate(sorted(mine, key=lambda o: o.x)): o.to = j - (len(mine) - 1) / 2 if len(mine) > 1 or not big else 1 if o.x >= x else -1
    for i in range(11):
        k = EASE['out'](min(1, (i + 1) / 6)); b.up = lerp(.12, 1, k); b.op = op + (12 if z > .8 else 4) * min(1, i / 3) if i < 9 else op * .8 if i == 9 else op * .42; b.hole = min(1, .55 + i * .15); h = lerp(-J * .8, hi, k)
        for j, o in enumerate(mine):
            x0, y0, u = o.at0; m = min(1, (i + 1) / 4); w = o.to * (17 if not big else 24 if len(mine) == 1 else 48) * z ** .5; up = max(u, top + (6 if abs(o.to) < .6 and len(mine) > 2 else 0)) * U[i]; into = fore * (6 < i < 10)     # into: before the teeth, it is seen whole between the jaws
            o.x = lerp(x0, x + w, m) if i < 7 else x + w * (.9, .7, .5, .35)[i - 7]; o.y = lerp(y0, y, m) + into; o.lift = up + into; o.flash = i > 8
        for o in big: x0, y0, u = o.at0; o.x, o.y, o.lift = lerp(x0, x, k), lerp(y0, y, k), lerp(u, hi + J * .5, k)
        for q in Ls: q.want = max(6, h + 21); q.x = lerp(q.x, x, .25); q.y = lerp(q.y, y, .25)
        yield
def rise(c, L, f=1, kill=99, size=1.0, hold=30, wide=1.0, stay=False, eaten=None, crush=False, b=None, spare=False, spit=None):
    """the bite: the land swells under the lamp L, a ring of teeth breaks it, all on it go down its throat, it shuts once, looks about, sinks. hold: frames it holds one too big for it"""
    l = c.lu.l; x, y = L.x, L.y; b = b or Beast(c, x, y, f, size); s0 = b.swell; c.beast = b; R = b.R; u0 = L.up if L.out else 20; on = []; Ls = [q for q in c.lu.lamps if q.out and abs(q.x - x) < R and abs(q.y - y) < 16]
    def catch():
        for o in c.foes:
            if o not in on and not o.hidden and not o.grip and abs(o.x - x) < R * wide + 7 and abs(o.y - y) < max(14, R * .6): on.append(o)
    catch()
    for i in range(9):                               # it swells
        b.swell = max(s0, (i + 1) / 9); catch()
        for o in on: o.grip = b; o.shake = i > 3; o.lift = b.top(o.x - x) * (1 - .3 * abs(o.y - y) / R)
        if i % 2: c.burst('dirt', x + random.uniform(-R, R) * .7, y, 3, 2, 1, lift=1.4, shape='chip', rest=10, glow=False)
        c.jolt = max(c.jolt, 1 if i > 4 else 0); yield
    small = sorted((o for o in on if not o.big), key=lambda o: abs(o.x - x)); mine = small[:kill]; big = [o for o in on if o.big]
    b.swell = 0; spill(c, x, y, l, (9, 14, 22)[l - 1], (1, 1.15, 1.3)[l - 1]); ripple(c, x, y, R * .9, R * 1.75, 15, 2 + l); c.jolt = max(c.jolt, 2 + l)
    for o in on: o.shake = False; o.grip = None; o.vu = 0
    for o in small[kill:]: w_ = 1 if o.x >= x else -1; sting(c, o, 3.2 * w_ * (.8 if spare else 1), up=3, stun=26); o.doom = 0 if spare else 17; o.call = o.way = None
    for j, o in enumerate(mine + big): o.grip = b; o.stunned = 99; o.at0 = (o.x, o.y, o.lift); o.to = ((j - (len(mine) - 1) / 2) * 7 if not o.big else 0)
    n = 6; op = (40, 42, 40)[l - 1]
    if l == 3 and mine: yield from tossed(b, mine, big, Ls, op); n = 0
    for i in range(n):                               # up through the grass, wide open, they are carried up in it
        k = EASE['out']((i + 1) / n); b.up = lerp(.12, 1, k); b.op = op; b.hole = min(1, .55 + i * .15); h = lerp(-(BEAST[l][0]) * size * .8, b.high(), k)
        for o in mine: x0, y0, u = o.at0; o.x, o.y, o.lift = lerp(x0, x + o.to, k), lerp(y0, y, k), max(0, lerp(u, h + BEAST[l][0] * size * .46, k)) if i > 1 else u + 2
        for o in big: x0, y0, u = o.at0; o.x, o.y, o.lift = lerp(x0, x, k), lerp(y0, y, k), lerp(u, b.high() + BEAST[l][0] * size * .5, k)
        for q in Ls: q.want = max(6, h + 12 + 3 * l); q.x = lerp(q.x, x, .25); q.y = lerp(q.y, y, .25)
        yield
    if n:
        for o in mine: o.flash = 1
        b.op = op * .55; [setattr(o, 'lift', o.lift - 2) for o in mine]; yield
    b.op = 0 if not big else 30; [setattr(q, 'hide', True) for q in Ls]; [setattr(o, 'hidden', True) for o in mine]; c.stop = max(c.stop, 2 + (l > 1)); c.jolt = max(c.jolt, 3 + l); h = b.high() + BEAST[l][0] * size * .5
    c.burst(FLY[l], x, y + 2, h, 8 + 4 * l, 2.6, lift=1.6, life=16, streak=4); c.burst('dirt', x, y + 2, h * .6, 6, 2, lift=1.5, shape='chip', rest=14, glow=False)
    for o in big: sting(c, o, 0, size=1.4, stun=99); o.flash = 3
    if eaten is not None: eaten.extend((o.x, h) for o in mine)
    yield
    if big:                                          # too big: it hangs in the teeth, shaken
        for i in range(hold):
            b.op = 29 + 3 * (i // 3 % 2); s_ = math.sin(i * .9) * 2.4 * (i % 16 < 9); b.dx = s_; b.gill = .5 + .5 * math.sin(i * .4)
            for o in big: o.x = x + s_; o.stunned = 99; o.lift = b.high() + BEAST[l][0] * size * .5; o.shake = i % 16 < 9
            if i % 16 == 4: c.burst('steel', x, y + 4, h, 4, 2, lift=2, shape='shard', rest=14, streak=0, life=20)
            yield
        if crush:
            b.op = 34; yield
            b.op = 0; c.stop = 3; c.jolt = 7; [o.wreck(1.9, 11, .9 if x >= c.me.x else -.9) for o in big]; big = []; c.burst(FLY[l], x, y + 2, h, 16, 3, lift=1.8, life=18, streak=4); yield
        for o in big: w_ = 1 if x >= c.me.x else -1; o.grip = None; o.shake = False; o.stunned = 24; o.flash = 2; o.x, o.y, o.vx, o.vu = x + 12 * w_, y + 2, 2.4 * w_, 1.2; o.call = o.way = None
        if spit is not None: [setattr(o, 'x', x + spit * .5) or setattr(o, 'vx', spit * .11) or c.dust(o.x, y, 6, 1) for o in on if o.big and not o.hidden]
    for i in range(12 if small else 7):              # one swallow, it looks about; the gills let the water out
        b.op = (0, 7, 0, 0, 5, 0, 0, 0, 0, 0, 0, 0)[i] if not big else 0; b.look = (0, 0, 0, 1, 1, 1, 1, 0, -1, -1, -1, 0)[i]; b.gill = max(0, math.sin((i - 1) / 9 * math.pi)); b.up = 1 - .02 * (i in (1, 2, 5))
        if i in (3, 4, 5) and l > 1:
            for w_ in ((-1, 1) if l == 3 else (-f,)): c.burst('Wyb', x + w_ * BEAST[l][1] * .8, y + 2, 8, 4, 2.6, 0 if w_ > 0 else 180, 40, lift=.9, life=14, streak=4, glow=False)
        yield
    for i in range(10):
        k = EASE['into']((i + 1) / 10); b.up = max(.01, 1 - k); b.gill = 0; b.hole = 1 if i < 7 else 1 - .25 * (i - 6)
        if i == 7: ripple(c, x, y, R * 1.1, R * .3, 12, 3); c.thud(x, y, .7)
        yield
    b.up = 0
    for q in Ls: q.hide = False; q.up = 1; q.want = None; q.hist = []
    if stay: return
    scar(c, x, y, l, R)
    for i in range(3): b.hole = .3 - .1 * i; yield
    b.on = False
# the foes: the game's own frames, moved, lifted, mirrored, flashed; never bent or turned
def flames(s):                                       # burn: a tongue of fire a stack, licking up its back
    px = {}
    for j in range(min(3, s.burn)):
        x0 = (-1, 5, -6)[j]; n = (9, 7, 7)[j] + round(2 * math.sin(s.c.t * .7 + j * 2)); y0 = -s.high * .7
        for i in range(n):
            q = i / n; w = (2.6, 2, 2)[j] * math.sin(min(1, q * .8 + .28) * math.pi) ** .8; m = x0 + math.sin(s.c.t * .5 + q * 4 + j) * 1.6 * q
            for a in range(-3, 4):
                if abs(a) <= w: px[round(m + a), round(y0 - i + 2)] = 's' if abs(a) < w * .45 and q < .6 else 'o' if q < .7 and abs(a) < w * .8 else 'r'
    return rim(px, 'w')
def crumbs(p, sc):                                   # what is left of it lies and crumbles, it does not blink
    if p.lie > p.rest: return
    k = 0 if p.down else int(max(0, p.t - p.lie - p.wait) * p.spin) % 4; p.k_ = k if not p.down else getattr(p, 'k_', 0); px = {((x, y), (-y, x), (-x, -y), (y, -x))[p.k_]: v for (x, y), v in p.px.items() if noise2(x, y, 4) >= p.lie / p.rest}
    if not px: return
    if p.down: b = max(y for _, y in px); px = {(x, y - b): v for (x, y), v in px.items()}
    sc.put(Cell(px), p.x, p.y, lift=p.up, shadow=not p.down and p.up < 40, z=p.z)
def brawl(c, a, b):                                  # two at one light: the one goes for the other, with its own blow
    if a.hidden or b.hidden: return
    w = 1 if b.x > a.x else -1; a.dir = 'right' if w > 0 else 'left'; a.held_ = True; a.show = 'wind' if a.kind == 'crab' else None; a.stare = 0
    for i in range(5): a.x -= .8 * w; yield
    a.show = 'hit' if a.kind == 'crab' else None; n = max(2, min(5, round((abs(b.x - a.x) - 13) / 4)))
    for i in range(n): a.x += 4 * w; a.y += (b.y + 1 - a.y) * .4; yield
    b.hit(2.4 * w, up=1.5, stun=18); c.stop = max(c.stop, 1); yield from wait(4); a.show = None; a.held_ = False
def strike(c, o, push=6):                            # a foe gets to him and hits him
    me = c.me; o.call = None; side = 1 if o.x > me.x else -1; o.way = lambda: (me.x + 19 * side, me.y + 1); yield from until(lambda: abs(o.x - me.x) < 22 and abs(o.y - me.y) < 5, 90)
    o.held_ = True; o.show = 'wind' if o.kind == 'crab' else None; o.dir = 'left' if side > 0 else 'right'
    for i in range(5): o.x += .5 * side; yield
    o.show = 'hit' if o.kind == 'crab' else None; o.x -= 5 * side; c.burst('spark', me.x + 8 * side, me.y + 1, 12, 9, 2.6, 180 if side > 0 else 0, 100, lift=1.4, life=14); c.stop = max(c.stop, 2); c.jolt = 4
    def own(): yield from wait(7); o.show = None; o.held_ = False
    c.go(own()); yield from me.struck(-side * me.f * push / 5, 8)
def until(fn, n=80):
    for _ in range(n):
        if fn(): return
        yield
class Prey(Foe):
    call = None; doom = 0; burn = 0; stare = 0; seat = None
    def __init__(s, c, x, y, kind='crab', dir=None):
        big = kind in mob.HEAVY; super().__init__(c, x, y, big, dir or ('left' if x > 80 else 'right')); s.kind, s.show = kind, None
        if kind not in ('crab', 'banger'): s.high = mob.ON_SHEET[kind][4] if kind in mob.ON_SHEET else mob.PACKED[kind][7]
        s.over.append(lambda o: flames(o) if o.burn else {})
    def cell(s):
        if s.kind == 'crab' and s.show and s.stunned <= 0: J = CRAB('jab'); q = J[1 if s.show == 'wind' else len(J) // 2]; return q.flip() if s.f < 0 else q
        return (Foe if s.kind in ('crab', 'banger') else mob.Mob).cell(s)
    def hit(s, vx=1.5, *a, **k): k['spin'] = 0; super().hit(vx, *a, **k)
    def draw(s, sc): s.stunned = max(s.stunned, 1) if s.lift > 1 and not s.grip and s.hits else s.stunned; super().draw(sc)
    def lured(s, L, ring=19):                        # it stops, its head goes round to the light, it walks there and takes a place of its own round it
        s.call = L; s.speed = 1.3 if s.big else 2.3; s.stare = 7; r = ring + 7 * s.big; free = [q for q in ((1, .1), (-1, .1), (.2, 1), (-.25, -1)) if not any(o is not s and not o.hidden and o.call is L and o.seat == q for o in s.c.foes)] or [(1, .8)]
        s.seat = min(free, key=lambda q: math.hypot(L.x + q[0] * r - s.x, 1.5 * (L.y + q[1] * 12 - s.y))); s.dir = 'right' if L.x > s.x else 'left'; s.way = lambda: (L.x + s.seat[0] * r, L.y + s.seat[1] * 12) if s.call is L else None; return s
    def tick(s):
        if s.stare: s.stare -= 1; s.held_ = s.stare > 0
        super().tick(); me = s.c.me; s.turn = 0
        if s.burn and s.c.t % 6 == 0: s.c.rise_('ember', s.x, s.y, s.high + s.lift, 1, 5, .8, 14)
        if s.doom: s.doom -= 1; s.wreck(1.2, 5, .5 * (1 if s.x > me.x else -1)) if s.doom == 0 else None
        if s.grip or s.hidden: return
        if s.way and s.lift <= 0 and s.stunned <= 0 and not s.held_ and not me.hidden and abs(s.x - me.x) < 32 and me.y - 24 < s.y < me.y + 18:     # past him, before his feet, never through him
            d = s.way() if callable(s.way) else s.way
            if d and (d[0] - me.x) * (s.x - me.x) < 0: s.y += 1.9
        if s.lift <= 0:
            for o in s.c.foes:
                d = s.x - o.x; m = 22 + 6 * (s.big or o.big)
                if o is not s and not o.hidden and not o.grip and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 8: s.x += (1 if d > 0 or (d == 0 and id(s) > id(o)) else -1) * min(1, (m - abs(d)) * .3) * (.3 if s.big else 1)
        if s.call and s.stunned <= 0 and abs(s.call.x - s.x) > 3: s.dir = 'right' if s.call.x > s.x else 'left'
    def nears(s, gap=20, speed=.6): me = s.c.me; s.speed = speed; s.call = None; s.way = lambda: (me.x + (gap if s.x > me.x else -gap), me.y); return s
    def wreck(s, power=1.8, n=6, way=0):
        if s.hidden: return
        s.stunned = 0; s.call = None; s.burn = 0; shatter(s.c, s, n, power, None, 1.9, 11, 3, way); [setattr(p, 'draw', (lambda p: lambda sc: crumbs(p, sc))(p)) for p in s.c.pieces[-n:]]; s.c.burst(FLY[s.c.lu.l], s.x, s.y, s.high, 10, 2.4, lift=1.5, life=16, streak=4); s.c.puff(s.x, s.y, s.high, 5, 'Wyyb', 12, vu=.5)
# he
REST_ = P()
CALL = P(sink=1, lean=.16, head=(1, 0), near=(12, -17), far=(3, -7), feet=((-4, 0), (4, 0))); BACK = P(sink=2, lean=-.2, head=(-2, 1), tilt=-8, near=(-6, -9), far=(9, -19), feet=((-5, 0), (4, 0)))
OPEN = P(sink=4, lean=.1, head=(1, 2), tilt=6, near=(9, -3), far=(12, -6), feet=((-6, 0), (5, 0))); LIFT = P(sink=-1, lean=-.12, head=(-1, -1), tilt=-9, near=(8, -25), far=(12, -22), feet=((-5, 0), (5, 0))); SHUT = P(sink=2, lean=.12, head=(1, 0), tilt=3, near=(12, -13), far=(13, -17), feet=((-6, 0), (5, 0)))
GATHER = P(sink=3, lean=-.05, head=(0, 1), near=(6, -14), far=(9, -11), feet=((-5, 0), (5, 0)))
def once(fn): fn(); yield
def send(c, L, x, n=8, up=19, y=None, vx=2.0, high=8, hit=True):      # a lamp goes on its own way and stings what it touches
    x0, u0, y0 = L.x, L.up, L.y; L.out = True; done = set(); f = 1 if x >= x0 else -1
    for i in range(n):
        k = EASE['out' if c.lu.l != 2 else 'both']((i + 1) / n); L.x = lerp(x0, x, k); L.up = lerp(u0, up, k) + high * math.sin(k * math.pi); L.y = lerp(y0, y if y is not None else c.me.y + 1, k)
        if i % 2 == 0: c.lu.shed(L, 1, 1)
        for o in c.foes:
            if hit and o not in done and not o.hidden and abs(o.x - L.x) < 11 and abs(o.y - L.y) < 12: done.add(o); sting(c, o, vx * f, up=0 if o.big else 1.2)
        yield
def bob(c, L, up=19):                                # a lamp left out hangs, breathes, till it comes home
    t = 0
    while L.out:
        t += 1
        if not getattr(L, 'home_', False): L.up += ((L.want or up) + math.sin(t * .13) * 2 - L.up) * (.45 if L.want else .2)
        yield
def back(c, L, n=9, low_=False):                     # home into its empty place
    x0, u0, y0 = L.x, L.up, L.y; L.want = None; L.home_ = True
    for i in range(n): k = EASE['into']((i + 1) / n); X, U = c.lu.home(L.i); L.x, L.up, L.y = lerp(x0, X, k), lerp(u0, U, k) + (-9 if low_ else 7) * math.sin(k * math.pi), lerp(y0, c.me.y, k); yield
    L.out = False; L.home_ = False; L.lit = 1
def rest(c, n=7):                                    # what his strokes carried him he drifts back
    me = c.me; d = (c.home_[0] - me.x) * me.f; yield from me.play(Key(me.rest, n, d if abs(d) < 11 else 0, 'both', lift=0)); me.p = me.rest; me.calm = True
def call(c, L, x, line=None, key='light', y=None, n=8): # he draws back, his hand opens, the light goes
    keys.tap(key) if key else 0; keys.say(line) if line else 0; yield from c.me.play(Key(BACK, 5, how='both')); yield from both(c.me.play(Key(CALL, 3, 2, 'snap'), Key(CALL, 5)), send(c, L, x, n, y=y)); c.go(bob(c, L))
def spread(c, spots, line=None, gap=3):              # one light each, one after another
    keys.tap('light'); keys.say(line) if line else 0; yield from c.me.play(Key(BACK, 5, how='both')); Q = c.lu.lamps[::-1][:len(spots)]
    for i in range(1, len(spots)): c.go(after(i * gap + 1, once(lambda: keys.tap('light'))))
    yield from both(c.me.play(Key(CALL, 3, 2, 'snap'), Key(CALL, 7 + gap * len(spots))), *(after(i * gap, send(c, L, x, 9, y=y)) for i, (L, (x, y)) in enumerate(zip(Q, spots)))); [c.go(bob(c, L)) for L in Q]; return Q
def lead(c, L, way):                                 # the stick moves the light, not him: way is a list of (x, y, frames)
    for x, y, m in way:
        x0, y0 = L.x, L.y; keys.stick((x > x0 + 4) - (x < x0 - 4), (y > y0 + 4) - (y < y0 - 4))
        for i in range(m):
            k = EASE['both']((i + 1) / m) * .5 + (i + 1) / m * .5; L.x, L.y = lerp(x0, x, k), lerp(y0, y, k); w = math.sin(c.t * .16); a = max(-1, min(1, (L.x - c.me.x) * c.me.f / 40)); c.me.calm = False; c.me.p = P(sink=1 + .8 * w, lean=.1 * a, head=(a, .5 * w), near=(5 + 8 * a, -13 + 2 * w), far=(6 + 4 * a, -19 - 2 * w), feet=((-4, 0), (4, 0)))
            yield
    keys.stick()
def bitten(c, L, line=None, press=None, **k):        # heavy: his hands go to the ground, lift, and out there the land lifts; they shut and it shuts
    (keys.press('heavy', press) if press else keys.tap('heavy')) if press != 0 else 0; keys.say(line) if line else 0
    yield from both(rise(c, L, **k), c.me.play(Key(OPEN, 7, how='both'), Key(OPEN, 2), Key(LIFT, 5, how='out'), Key(LIFT, 5 if c.lu.l == 3 else 1), Key(SHUT, 1, 1), Key(SHUT, 11), Key(REST_, 9, -1, 'both')))
def hands(c, n, go=0):                               # he only looks on, his hands turning slowly as if in water
    for i in range(n): w = math.sin(i * .17); c.me.calm = False; c.me.x += go; c.me.p = P(sink=1 + w, lean=.06 + .1 * (go != 0), near=(10 + 2 * w, -14 - 3 * w), far=(10 - 2 * w, -20 + 3 * w), feet=((-4 + 3 * math.sin(i * .4) * (go != 0), 0), (4 - 3 * math.sin(i * .4) * (go != 0), 0))); yield
# the coat: his own light shut round him, a skin a layer
def coat(c):
    l = c.lu.l; A, B, C, D = INKS[l]; on = c.on = dict(n=0, hit=-9, show=0.)
    def d(sc, t):
        on['show'] += max(-.34, min(.2, on['n'] - on['show'])); n = on['show']
        if n < .2 or c.me.hidden: return
        q = c.me.cell().px; m = min(6.2, 1.9 + n * 1.25); hot = t - on['hit'] < 5; xs = {}; px = {}; I = math.ceil(m); near_ = sorted((math.hypot(a, b * .9), a, b) for a in range(-I, I + 1) for b in range(-I - 1, I + 1) if (a or b) and math.hypot(a, b * .9) < m * 1.2)
        for (x, y) in q:
            if y > -1 or all((x + a, y + b) in q for a, b in N4): continue
            for h, a, b in near_:
                p = x + a, y + b
                if p not in q and h < xs.get(p, 99): xs[p] = h
        for (x, y), h in xs.items():
            e = m * (.45 + .75 * soft(x * .9, y * .7 + t * .7, 4))
            if h >= e or y >= 2: continue
            v = e - h
            if l == 1: px[x, y] = A if v < 1.1 or hot and h < 2 else C if int(h / 1.6) % 2 else B
            elif l == 2: px[x, y] = A if h < 1.5 or hot and h < 3 else B if v > 1.2 or int(h / 1.7) % 2 == 0 else 'o'
            else: px[x, y] = ('W' if hot or soft(x, y + t, 2) > .62 else B) if v < 1.3 else 'b' if n > 1.5 and 2.4 < h < 3.5 else 'W' if hot and h < 2 else 'k' if h < 2 else 'n'
        sc.put(Cell(low(rim(px, EDGE[l] if l < 3 else 'n'), 2), True), c.me.x, c.me.y, lift=c.me.lift, shadow=False, z=-1)
        if n > .6: c.lu.blades(sc, c.me.x, c.me.y + 1, 14 + round(4 * n), t)
        if t % 5 == 0: c.rise_('Wyb' if l == 1 else 'Wso' if l == 2 else 'ssb', c.me.x, c.me.y, 14, 1, 11, .6, 16)
    c.each.insert(0, d); return on
def crest(c, x, y, r, n, f):                         # the coat throws: surf that rises off him, curls the way it runs, tears from its foot
    l = c.lu.l; A, B, C, D = INKS[l]; t0 = c.t; s0 = random.randrange(97); H0 = 14 + 3 * l; mark(c, x, y, r, l, 30)
    def d(sc, t):
        k = t - t0
        if k > 13: return
        q = k / 13; R = r * 1.35; H = H0 * (1 + .25 * n) * math.sin(min(1, q * 1.9 + .2) * math.pi * .62); px, foot = {}, {}
        if k in (2, 4): c.burst(FLY[l], x + f * R * .5, y + 1, H * .9, 4, 2, 0 if f > 0 else 180, 70, lift=1.4, life=13, streak=3)
        for a in range(-round(R) - 14, round(R) + 15):
            for b in range(-round(H) - 3, 1):
                m = -b / max(1, H); X = a * f - m * m * 11 * (.7 + q); u = X / R
                if abs(u) >= 1: continue
                u -= .18 * (1 - u * u); env = (1 - u * u) ** 1.25 * (.84 + .16 * math.sin(X * .62 + s0)) - (0 if l < 3 else .22 * abs(((X + 40) % 9) / 4.5 - 1) * (1 - u * u))
                if m > env or env < .07 or m < q * 1.3 - .6 or (abs(u) > .6 and soft(a, b, s0) < (abs(u) - .6) * 1.6) or (q > .3 and soft(a, b + k, s0) < (q - .25) * .95): continue
                v = m / max(.05, env); hollow = ((u - .52) / .3) ** 2 + ((m - .26) / .24) ** 2 < 1; px[a, b] = (D if hollow else A if v > .74 else B if v > .4 else C) if l < 3 else ('b' if hollow else 'W' if v > .86 and m > .3 else 's' if v > .7 else 'k' if v > .3 else 'n')
        for a in range(-round(R), round(R) + 1):
            for b in range(1, 5):
                e = (1 - (a / R) ** 2) * (5.5 * soft(a * .8 + s0, 1, 7) + 1) * (1 - q)
                if b <= e: foot[a, b] = (C if b < e - 1.4 else D) if l < 3 else ('k' if b < e - 1.4 else 'b')
        sc.put(Cell(foot, True), x, y + 1, shadow=False, z=-6); sc.put(Cell(low(rim(px, EDGE[l]), 0), True), x, y + 2, shadow=False, z=aside(c, x, y + 2, 4))
    c.each.append(d)
def throw(c, o):                                     # who touches the coat: a layer goes into it, off it flies, burning
    on, me = c.on, c.me; on['n'] -= 1; on['hit'] = c.t; keys.stage(on['n']); f = 1 if o.x >= me.x else -1; sting(c, o, inside(c, o, 3.9 * f), up=3, size=1.2, stun=36); o.call = None; o.way = None; crest(c, me.x + 16 * f, me.y, 12, c.lu.l, f); c.jolt = max(c.jolt, 3)
    if o.big: o.vx = 3.4 * f; o.flash = 3; c.stop = 2
    if o.kind != 'banger': o.burn = c.lu.l; o.doom = 0 if o.big else 24
def touch(c):                                        # as long as he wears it, on every frame
    if c.on['n'] >= 1 and c.me.solid and not c.me.hidden:
        for o in c.foes:
            if not o.hidden and not o.grip and o.stunned <= 0 and abs(o.x - c.me.x) < 22 + 6 * o.big and abs(o.y - c.me.y) < 13: throw(c, o); break
guard = lambda c, n: wait(n)
def stream(c, x0, y0, n=16, side=1, size=1.0, out=False, burns=False):       # light runs over the grass to him, as water finds its way, and is a skin of the coat
    l = c.lu.l; A, B, C, D = INKS[l]; t0 = c.t; s_ = {'k': 0.}; me = c.me; hx, hy = me.x, me.y; lit = set(); at = lambda q: (lerp(hx, x0, q) if out else lerp(x0, me.x, q), (lerp(hy + 1, y0, q) if out else lerp(y0, me.y + 1, q)) + side * math.sin(q * math.pi) * 7 + math.sin(q * 11) * 2.2 * (1 - q))
    def d(sc, t):
        k = s_['k']
        if k <= 0 or k >= 1.45: return
        px = {}; far = math.hypot(x0 - me.x, y0 - me.y) or 1; N = round(far * 1.5); X0, Y0 = round(me.x), round(me.y)
        for i in range(N):
            q = i / N
            if q > k or q < k * 1.6 - .8: continue
            x, y = at(q); m = min(1, (k - q) * 7) * min(1, (q - k * 1.6 + .8) * 2.4 + .1); w = (4.6 + .5 * l) * size * m * (.8 + .35 * math.sin(i * .5 - t * .8)); X, Y = x - X0, y - Y0
            for a in range(-6, 7):
                for b in range(-3, 4):
                    h = math.hypot(a, b * 1.6) / max(.4, w)
                    if h <= 1 and soft(X + a, (Y + b) * 1.5, 3) > .18 + .3 * (q < k * .5): c_ = (A if h < .45 else B if h < .8 else C) if l < 3 else ('W' if h < .42 else 's' if h < .78 else 'k'); P0 = (round(X + a), round(Y + b)); px[P0] = c_ if px.get(P0) != A else A
        sc.flat(Cell(rim(px, EDGE[l]), True), X0, Y0)
        if k < 1 and t % 2 == 0: x, y = at(k); c.burst(FLY[l], x, y, 2, 2, 1.2, 90, 200, lift=1.3, life=12, streak=2)
    c.each.append(d)
    for i in range(n):
        s_['k'] = EASE['into']((i + 1) / n) * .6 + (i + 1) / n * .4; x, y = at(s_['k'])
        for o in c.foes:
            if burns and o not in lit and not o.hidden and not o.grip and abs(o.x - x) < 17 and abs(o.y - y) < 17: lit.add(o); w_ = 1 if me.x > o.x else -1; sting(c, o, .7 * w_, up=1.2, stun=26, plain=True); o.flash = 3; o.burn = l if not o.big else 0; o.call = None; o.way = None; c.jolt = 2
        yield
    if out: c.go(_out(s_)); return
    c.on['n'] += 1; c.on['hit'] = c.t; c.burst(FLY[l], me.x, me.y, 12, 8 + 2 * l, 2, lift=1.6, life=15, streak=3)
    c.go(_out(s_))
def _out(s_):
    while s_['k'] < 1.45: s_['k'] += .05; yield
def loose_(c, reach=44):                             # let go: what is left of the coat bursts off him to both sides
    n = c.on['n']; c.on['n'] = 0; me = c.me
    if n <= 0: return
    for f in (1, -1): crest(c, me.x + 20 * f, me.y, 13, max(1, n), f)
    c.jolt = 4
    for o in c.foes:
        if not o.hidden and not o.grip and abs(o.x - me.x) < reach and abs(o.y - me.y) < 18: sting(c, o, inside(c, o, 3.4 * (1 if o.x > me.x else -1)), up=2.6, stun=30); o.burn = c.lu.l if o.kind != 'banger' else 0; o.doom = 0 if o.big else 22
def figure(c, line=None, rams=()):                   # his light stays where he stood: his own outline, filled; who strikes it sets it off
    l = c.lu.l; me = c.me; x, y, f = me.x, me.y, me.f; q = {(a * (f if me.dir == 'left' else 1), b): v for (a, b), v in me.cell().px.items()}; t0 = c.t; A, B, C, D = INKS[l]; g = dict(gone=None, sway=0, x=x, y=y, t0=t0)
    edge = {p: sum((p[0] + a, p[1] + b) in q for a, b in N4) for p in q}
    eyes = [(round((X - x)), -round(U), c.lu.orb(L)) for L in c.lu.lamps for X, U in [c.lu.home(L.i)]] if l > 1 else []
    inner = {p for p in q if edge[p] == 4 and any(edge.get((p[0] + a, p[1] + b), 4) < 4 for a, b in N4)}
    def d(sc, t):
        if g['gone'] is not None and t >= g['gone']: return
        k = t - t0; px = {}; a_ = math.sin(t * .2) * 1; g['sway'] *= .8
        for (a, b), v in q.items() if l > 1 else ():     # crest and shoulders are one whole rim, torn and open below
            h = soft(a, b * 1.2 - t * .35, 6)
            if (edge[a, b] < 4 or (a, b) in inner and (b < -15 or h > .5)) and (k < 3 or b < -15 or h > .2 + (b + 15) * .06): X = a + round((g['sway'] + a_ * .6) * (-b / 26)); px[X, b] = ('s' if edge[a, b] < 4 else 'o' if l == 2 else 'b') if b < -15 else 's' if h > .4 else 'o' if l == 2 else 'b'
        for (a, b), v in q.items() if l == 1 else ():
            if k > 3 and soft(a, b * 1.2 - t * .35, 6) < .2 + .16 * (b > -7): continue
            h = soft(a * .8, b + t * .4, 9); X = a + round((g['sway'] + a_ * .6) * (-b / 26)); px[X, b] = (('W' if v in 'W' else A if edge[a, b] < 4 else B if h > .35 else C) if l < 3 else ('W' if v == 'W' else 's' if edge[a, b] < 4 else 'b' if h > .62 else 'k'))
        px = rim(px, EDGE[l])
        for X, Y, o in eyes: px.update({(X + a, Y + b): v for (a, b), v in o.items()})
        sc.put(Cell(px, True), x, y, shadow=False, z=0); c.lu.blades(sc, x, y + 1, 15, t)
        if t % 6 == 0: c.rise_('Wyb' if l == 1 else 'Wso' if l == 2 else 'ssb', x, y, 12, 1, 8, .6, 16)
    c.each.append(d); return g
def lights_go(c, g): g['gone'] = c.t; b = Lamp(0); b.x, b.y, b.up = g['x'], g['y'], 14; burstlight(c, b, 22 + 2 * c.lu.l)
def strikes(c, o, g, wait_=0):                       # a foe goes for the light he left, and it goes off in its face
    if wait_: yield from wait(wait_)
    side = 1 if o.x > g['x'] else -1; o.call = None; o.speed = 2.2; o.way = lambda: (g['x'] + 17 * side, g['y'] + 1)
    for i in range(70):
        if abs(o.x - g['x']) < 20 and abs(o.y - g['y']) < 6 or g['gone'] is not None: break
        yield
    if g['gone'] is None and not o.hidden:
        o.held_ = True; o.show = 'wind' if o.kind in mob.PACKED else None
        for i in range(3): o.x += side * 1.2; yield
        for i in range(2): o.x -= side * 4; yield
        o.held_ = False; o.show = None; lights_go(c, g)
def leap(c, dx, L, line=None, rams=(), n=11, own=None, early=None):        # c: he throws himself off, his light stays, the lamp breaks over him: he lands in the coat
    me = c.me; keys.say(line) if line else 0; keys.stick(1 if dx > 0 else -1); g = c.left = figure(c); [c.go(strikes(c, o, g, w)) for o, w in rams]; own(g) if own else 0; c.go(after(15, once(early))) if early else 0
    def home_(): yield from back(c, L, n); c.on['n'] += 1; c.on['hit'] = c.t; c.burst(FLY[c.lu.l], me.x, me.y, 14, 10, 2, lift=1.6, life=15, streak=3)
    yield from both(me.dash(dx), after(3, home_())); keys.stick(); return g
def whole(c, g):                                     # as long as its script runs, to the frame
    end = []; me = c.me; x0, y0 = me.x, me.y; c.home_ = (x0, y0, me.dir)
    def run():
        yield from g
        if math.hypot(me.x - x0, me.y - y0) > 3: keys.stick(1 if x0 > me.x else -1); yield from me.go(x0 - me.x, y0 - me.y, run=True, speed=3.4); keys.stick(); me.dir = c.home_[2]; yield from me.stand(12)
        me.x, me.y, me.dir = x0, y0, c.home_[2]; end.append(len(c.sc.frames))
    c.run(run(), n=330); c.sc._close(); return c.sc.frames[:end[0] if end else 330]
def start(level, x=40, y=74, seed=5, dir='right'):
    c = Stage(seed=seed); me = Alien(c, x, y, KIND, level, dir); lu = Lure(c, me); coat(c); c.each.append(lambda sc, t: touch(c)); return c, me, lu
def gather(*q):                                      # (foe, lamp) pairs
    for o, L in q: o.lured(L)
def heel(L, *q):                               # they run behind the light, never under it: it always leads
    h = [1.]
    def at(o, r, u):
        def go():
            d = L.x - L.hist[-4][0] if len(L.hist) > 4 else 0; h[0] = 1. if d > 3 else -1. if d < -3 else h[0]; return L.x - h[0] * r, L.y + u
        o.way = go
    for o, r, u in q: at(o, r, u)
def off(*q):                                         # let go they walk on into the dark, away from him
    for o in q: o.call = None; o.speed = 2.6; o.way = (240 if o.x > o.c.me.x else -60, o.y)
def arms(level):
    c, me, lu = start(level, 52, 78)
    def look_(n):                                    # a lamp slips out of its place, looks about, slips home
        for i, L in enumerate(lu.lamps):
            def fly(L=L, i=i):
                yield from wait(2 + 5 * i); L.out = True; L.want = 1
                for j in range(n): k = j / (n - 1); X, U = lu.home(L.i); a = k * math.tau; L.x, L.up, L.y = X + math.sin(a) * (5 + 2 * level) * (1 if i % 2 == 0 else -1), U + math.sin(k * math.pi) * (5 + 2 * i), me.y; yield
                L.out = False; L.want = None
            c.go(fly())
        yield
    def go(): yield from me.stand(4); yield from look_(22); yield from me.stand(27); yield from me.go(34); yield from me.stand(6); yield from me.go(-46, run=True); yield from me.stand(6); me.dir = 'down'; yield from me.stand(14); me.dir = 'right'; yield from me.stand(4); yield from me.go(12); yield from me.stand(7)
    return whole(c, go())
def a_light(level):
    c, me, lu = start(level, 40, 72, seed=4); L = lu.main
    if level == 1:
        a, b = Prey(c, 92, 72, 'collie'), Prey(c, 86, 46, 'crab')
        def go():
            a.nears(24, .6); b.nears(26, .5); yield from me.stand(8); yield from call(c, L, 118, 'light: a lamp leaves him, stings and stays', y=66); yield from wait(3); a.lured(L); b.lured(L); heel(L, (a, 21, 8), (b, 36, -5)); keys.say('they turn from him and walk to it'); yield from rest(c); yield from me.stand(34)
            yield from call(c, L, 138, 'light again: a step on', y=58); yield from rest(c); yield from me.stand(14); keys.press('light'); keys.say('held: the stick moves the light, they follow'); yield from lead(c, L, ((120, 30, 13), (78, 38, 15), (84, 80, 16), (164, 92, 27))); keys.let('light'); off(a, b)
            yield from both(back(c, L, 14), me.play(Key(CALL, 8))); yield from rest(c); yield from me.stand(16)
        return whole(c, go())
    if level == 2:
        a, b, d = Prey(c, 90, 72, 'collie'), Prey(c, 150, 54, 'kite'), Prey(c, 82, 98, 'grazer'); L2 = lu.lamps[1]
        def go():
            a.nears(24, .6); b.nears(24, .5); d.nears(24, .6); yield from me.stand(4); yield from call(c, L, 98, 'each light sends a lamp of his', y=80); a.lured(L); d.lured(L); yield from rest(c, 4); yield from call(c, L2, 138, y=60); b.lured(L2); yield from rest(c); keys.say('they turn from him and walk to them'); yield from me.stand(24)
            keys.tap('light'); keys.say('third: one comes home through them'); yield from me.play(Key(CALL, 4)); yield from both(me.play(Key(BACK, 9, how='both')), send(c, L, me.x + 26, 9, 11, y=74, high=0, vx=.5)); c.go(back(c, L, 7)); yield from rest(c, 5)
            [o.lured(L2) for o in (a, d)]; keys.press('light'); keys.say('held: the stick moves the light, they follow'); yield from lead(c, L2, ((112, 52, 16), (118, 76, 18))); yield from me.play(Key(GATHER, 10, how='both')); keys.let('light'); keys.say('let go: it goes up in fire'); yield from me.play(Key(SHUT, 3, how='snap')); burstlight(c, L2, 27); yield from me.stand(1)
            yield from me.play(Key(SHUT, 7)); yield from both(back(c, L2), me.play(Key(CALL, 8))); yield from rest(c); yield from me.stand(16)
        return whole(c, go())
    a, b, d = Prey(c, 88, 72, 'collie'), Prey(c, 150, 44, 'kite'), Prey(c, 100, 98, 'crab')
    def go():
        a.nears(24, .5); b.nears(24, .5); d.nears(24, .5); yield from me.stand(4); Q = yield from spread(c, ((88, 58), (138, 46), (136, 88)), 'each light sends one of the three', 8); Z, Y, X = Q; [o.lured(l_) for o, l_ in ((a, Z), (b, Y), (d, X))]; yield from rest(c); keys.say('they part: each goes to its own lamp'); yield from me.stand(28)
        keys.press('light'); keys.say('held: he draws the three into one'); q = [(l_.x, l_.y) for l_ in Q]; [o.lured(Y) for o in (a, b, d)]; a.seat, b.seat, d.seat = (-1, .1), (1, -.3), (.35, 1.1)
        def pose(k): me.calm = False; me.p = P(sink=1 + k, lean=.1, near=(lerp(13, 9, k), lerp(-4, -13, k)), far=(lerp(12, 11, k), lerp(-26, -16, k)), feet=((-5, 0), (5, 0)))
        for i in range(28):
            k = EASE['both']((i + 1) / 28); pose(k)
            for (x, y), l_, tx, ty in zip(q, Q, (108, 116, 112), (68, 67, 72)): l_.x, l_.y = lerp(x, tx, k), lerp(y, ty, k)
            yield
        yield from until(lambda: abs(d.y - 81) < 6, 20); keys.say('one light for three: they fight for it'); yield from brawl(c, d, a); yield from wait(3); yield from brawl(c, b, d); yield from wait(3)
        keys.let('light'); keys.say('let go: they flare as one'); yield from me.play(Key(SHUT, 2, how='snap')); burstlight(c, X, 32); yield from me.stand(1); yield from me.play(Key(SHUT, 5)); yield from both(back(c, X), after(3, back(c, Y, 10)), after(6, back(c, Z, 9)), me.play(Key(CALL, 10))); yield from rest(c); yield from me.stand(16)
    return whole(c, go())
def a_heavy(level):
    c, me, lu = start(level, 34, 74, seed=6); L = lu.main
    if level < 3:
        a = Prey(c, 92, 74, 'crab'); X = (108, 110)[level - 1]
        def go():
            a.nears(24, .5); yield from me.stand(4); yield from call(c, L, X, 'the lamp is a bait: they walk to it'); a.lured(L); yield from rest(c, 5); yield from me.stand(18); yield from bitten(c, L, 'heavy: a beast comes up and swallows it', f=1, kill=1)
            n = [Prey(c, 178, 70, 'collie'), Prey(c, 74, 112, 'grazer')] + ([Prey(c, 122, -4, 'crab')] if level == 2 else []); gather(*((o, L) for o in n)); yield from me.stand((34, 32)[level - 1])
            for o in n: o.speed = 2.8
            keys.say(('two came: one is swallowed, one thrown off', 'more came: it is bigger, and takes them all')[level - 1]); yield from me.stand(18); yield from bitten(c, L, f=-1, kill=(1, 9)[level - 1], size=(1.08, 1.16)[level - 1]); yield from both(back(c, L, 9), me.play(Key(CALL, 9))); yield from rest(c); yield from me.stand(12)
        return whole(c, go())
    fs = [Prey(c, 88, 74, 'collie'), Prey(c, 160, 52, 'crab'), Prey(c, 84, 104, 'grazer')]
    def go():
        fs[0].nears(24, .6); yield from me.stand(4); Q = yield from spread(c, ((104, 74), (118, 66), (112, 82)), 'three lamps, close together', 2); T = Lamp(9); T.x, T.y, T.up, T.out = 110, 75, 20, True; gather(*((o, T) for o in fs)); yield from rest(c, 5); yield from me.stand(24)
        L = Lamp(9); L.x, L.y, L.up, L.out = 110, 75, 20, True
        def wave_():                                 # the land rolls from his hands to the place
            for x in range(50, 84, 9): ripple(c, x, 75, 5, 11, 9, 5); spill(c, x, 75, 1, 4, .8); c.jolt = 2; yield from wait(2)
        c.go(after(5, wave_())); yield from bitten(c, L, 'heavy: the land rolls like a wave', f=-1)
        yield from both(*(back(c, q, 8) for q in Q), me.play(Key(CALL, 8))); yield from rest(c, 4); keys.say('its own lamps stay awake in the grass'); [own_lamp(c, 90 + 20 * j, (80, 69, 81)[j], j) for j in range(3)]; m = [Prey(c, 180, 78, 'collie'), Prey(c, 138, -4, 'grazer'), Prey(c, 82, 112, 'crab')]; T = Lamp(8); T.x, T.y, T.up, T.out = 110, 75, 20, True
        gather(*((o, T) for o in m)); [setattr(o, 'speed', 2.4) for o in m]; yield from me.stand(34); c.own_off = c.t + 9; yield from bitten(c, T, 'heavy once more: it was still there', f=1); yield from me.stand(11)
    return whole(c, go())
def own_lamp(c, x, y, j):                            # one of the huge one's lamps, awake in the torn grass as an eye over water
    t0 = c.t
    def d(sc, t):
        k = min(1, (t - t0 - j * 3) / 7); off_ = getattr(c, 'own_off', 1e9)
        if k <= 0 or t >= off_: return
        h = 5 * k * min(1, (off_ - t) / 5) + .6 * math.sin(t * .12 + j * 2); shut = (t + j * 13) % 47 < 4; px = {}
        for a in range(-5, 6):
            for b in range(-5, 6):
                q = math.hypot(a, b)
                if q < 4.6 and b - h + 3 <= 0: px[a, round(b - h + 3)] = 'k' if q > 3.5 else 'n' if shut and b != 0 else 'k' if shut or (abs(a - round(math.sin(t * .07 + j))) < 1 and abs(b) < 3) else 'W' if a < 0 and b < 1 else 'y' if b < 2 else 's'
        lip = {(a, b): 'w' if b < 2 else 'u' for a in range(-7, 8) for b in range(-1, 4) if .55 + .4 * noise2(a, b, j) < math.hypot(a / 7.5, (b - 1) / 2.6) < 1.05 + .2 * noise2(a, b, j + 5)}
        sc.flat(Cell({**{(a, b): 'k' for a in range(-5, 6) for b in range(-1, 3) if math.hypot(a / 5.5, (b - .5) / 1.9) < 1}, **lip}), x, y); sc.put(Cell(px, True), x, y, shadow=False, z=0); c.lu.blades(sc, x, y + 3, 11, t)
    c.each.append(d); return d
def come(c, *q, gap=16, speed=1.6):                 # they go for him
    for o in q: o.nears(gap, speed); o.call = None
def a_coat(level):                                   # held heavy: the lamps come home over the grass and shut round him
    x0 = (46, 72, 84)[level - 1]; c, me, lu = start(level, x0, 74, seed=21); fs = [Prey(c, *q) for q in (((112, 74, 'collie'),), ((128, 58, 'crab'), (130, 92, 'collie')), ((160, 62, 'crab'), (150, 96, 'collie'), (6, 88, 'grazer')))[level - 1]]
    def go():
        [o.nears(24, .5) for o in fs]; yield from me.stand(4); Q = yield from spread(c, (((112, 72),), ((124, 60), (128, 88)), ((138, 62), (124, 92), (34, 82)))[level - 1], ('the lamp is out there', 'his lamps are out there', 'his lamps are out there')[level - 1], 5); gather(*zip(fs, Q)); yield from rest(c, 5); yield from me.stand((14, 10, 12)[level - 1])
        keys.press('heavy', level); keys.say(('heavy held: he calls the light home', 'heavy held: he calls the lights home', 'heavy held: he calls the lights home')[level - 1])
        def pull():
            for i, L in enumerate(Q):
                x, y = L.x, L.y; c.go(back(c, L, 14, True)); yield from stream(c, x, y, (16, 16, 13)[level - 1], 1 if i % 2 == 0 else -1, burns=level == 3); keys.stage(i + 1); keys.say(('it shuts round him: a coat of light', 'a second light, a second skin', 'they burn who stands in their way')[i]); yield from wait(3 if i < level - 1 else 1)
        yield from both(me.play(Key(OPEN, 6, how='both'), Key(GATHER, 9, how='both'), Key(GATHER, 3)), pull()); n0 = c.on['n']
        if level == 1: come(c, *fs, speed=2); keys.say('who comes near is thrown off, burning'); yield from both(until(lambda: c.on['n'] < 1), hands(c, 34)); yield from hands(c, 22); keys.let('heavy')
        if level == 2:
            come(c, fs[0], speed=2.4); fs[1].nears(30, .7); keys.say('who comes near is thrown off, burning'); g = Prey(c, -16, 74, 'grazer'); g.nears(30, 1.3); yield from until(lambda: c.on['n'] < 2, 50); yield from hands(c, 18); come(c, fs[1], g, speed=2.2); yield from until(lambda: abs(g.x - me.x) < 38 or abs(fs[1].x - me.x) < 38, 50); [o.nears(33, 2.6) for o in (g, fs[1])]; yield from hands(c, 5)
        if level == 3: keys.say('three skins: he is the light himself'); yield from hands(c, 12); keys.say('they run after their light, into the coat'); come(c, *fs[:2], speed=2.8); fs[2].nears(34, 1); yield from until(lambda: c.on['n'] < 2, 60); yield from hands(c, 16); fs[2].nears(25, 2); yield from until(lambda: abs(fs[2].x - me.x) < 32, 50)
        if level > 1: keys.let('heavy'); keys.say('let go: what is left bursts off him'); yield from me.play(Key(GATHER, 3, how='both')); loose_(c, 48); yield from me.play(Key(SHUT, 2, how='snap'), Key(SHUT, 10))
        yield from rest(c); yield from me.stand(24)
    return whole(c, go())
def fed(c, n, x, y, line=None):                      # b: what it swallowed runs back into him, a skin for each
    keys.say(line) if line else 0
    for i in range(n): c.go(after(9 * i, stream(c, x + 8 * (i - 1), y + 3, 17, 1 if i % 2 == 0 else -1)))
def brood(c, Q, line, line2, size=1.0, kw=None, gap=5):    # b, heavy held: skin by skin his coat runs back into the land under his lamps: a beast more for each
    me = c.me; keys.press('heavy', len(Q)); keys.say(line); B = []
    def sink(i, L):
        c.on['n'] = max(0, c.on['n'] - 1); c.on['hit'] = c.t; yield from stream(c, L.x, L.y, 13, 1 if i % 2 == 0 else -1, 1.1, out=True); b = Beast(c, L.x, L.y, -1 if L.x > 110 else 1, size); B.append(b); c.each.append(b.draw) if b.draw not in c.each else 0; keys.stage(i + 1)
        for k in range(6): b.swell = .5 * (k + 1) / 6; yield
        while b.up == 0 and b.swell and b.swell <= .5: b.swell = .44 + .06 * math.sin(c.t * .5); yield
    c.go(both(*(after(5 * i, sink(i, L)) for i, L in enumerate(Q)))); yield from me.play(Key(OPEN, 7, how='both'), Key(OPEN, 9 + 4 * len(Q))); keys.let('heavy'); keys.say(line2)
    yield from both(*(after(gap * i, rise(c, L, b.f, size=size, b=b, **(kw[i] if kw else {}))) for i, (L, b) in enumerate(zip(Q, B))), me.play(Key(OPEN, 7), Key(LIFT, 5, how='out'), Key(LIFT, 1), Key(SHUT, 1, 1), Key(SHUT, 13), Key(REST_, 9, -1, 'both')))
def b_coat(level):                                   # what the beast swallowed runs back into him; heavy held he gives it back for more beasts
    c, me, lu = start(level, 40, 74, seed=22); L = lu.main; fs = [Prey(c, *q) for q in ((90, 74, 'collie'), (140, 56, 'grazer'), (112, 104, 'crab'))[:max(2, level)]]; X = (100, 108, 110)[level - 1]
    def go():
        fs[0].nears(26, .5); yield from me.stand(3); yield from call(c, L, X, ('two come to the lamp', 'two come to the lamp', 'three come to the lamp')[level - 1]); gather(*((o, L) for o in fs)); yield from rest(c, 4); yield from me.stand(17 if level < 3 else 8)
        yield from both(bitten(c, L, 'heavy: the beast swallows' + (' one' if level == 1 else ''), kill=1 if level == 1 else 99, spare=True), after(26 if level < 3 else 30, once(lambda: fed(c, level, X, 74, ('its light runs back into him: a coat', 'their light runs back: a skin for each', 'their light runs back: a skin for each')[level - 1]))))
        if level == 1:
            o = next(o for o in fs if not o.hidden); yield from both(back(c, L), me.play(Key(CALL, 8))); come(c, o, speed=1.9); keys.say('who comes near is thrown off, burning'); yield from me.play(Key(REST_, 5)); yield from both(until(lambda: c.on['n'] < 1, 70), hands(c, 16)); yield from hands(c, 24); yield from rest(c); yield from me.stand(22); return
        L2 = lu.lamps[1]
        if level == 2:
            q = [Prey(c, 178, 60, 'crab'), Prey(c, 110, 112, 'collie')]; yield from call(c, L, 96, 'his lamps go out again', y=79, key='light'); c.go(once(lambda: keys.tap('light'))); yield from send(c, L2, 136, y=62); c.go(bob(c, L2)); Q = [L, L2]; q[0].lured(L2, 6); q[1].lured(L, 6); [setattr(o, 'speed', 2.8) for o in q]; yield from rest(c, 4)
            yield from brood(c, Q, 'heavy held: his coat runs back into the land', 'let go: for every skin a beast more', .84)
        else:
            q = [Prey(c, 186, 76, 'banger'), Prey(c, 72, 112, 'collie'), Prey(c, 160, -8, 'kite')]; spread_ = spread(c, ((74, 88), (112, 72), (148, 56)), 'his lamps go out again', 2); Q = yield from spread_; q[0].lured(Q[1], 2); q[1].lured(Q[0], 5); q[2].lured(Q[2], 5); [setattr(o, 'speed', 3) for o in q]
            yield from brood(c, Q, 'heavy held: his coat runs back into the land', 'let go: three beasts, and the big one breaks', .66, [{}, dict(hold=3, crush=True), {}], gap=5)
        yield from both(*(back(c, q_, 9) for q_ in Q), me.play(Key(CALL, 9))); yield from rest(c, 5); yield from me.stand(11 if level < 3 else 2)
    return whole(c, go())
def c_coat(level):                                   # his leap: his light stays where he stood, he lands in the coat, once for every lamp out there
    if level == 3: return row_(level)
    c, me, lu = start(level, (48, 56)[level - 1], 74, seed=23); c.keep = True; a = Prey(c, -16, 76, 'crab'); b = Prey(c, 196, 74, 'collie')
    def go():
        yield from me.stand(3); Q = yield from spread(c, ((112, 60), (132, 86))[:level], ('the lamp is out there', 'his lamps are out there')[level - 1], 3); a.nears(20, 2); yield from rest(c, 5); yield from me.stand(8)
        if level == 1: yield from leap(c, 58, Q[0], 'he leaps clear: his light stays for them', [(a, 0)]); keys.say('and he lands in the coat'); b.nears(28, 2.4); yield from me.stand(22); keys.say('who comes near is thrown off, burning'); come(c, b, speed=2.8); yield from both(guard(c, 40), me.stand(40)); yield from rest(c); yield from me.stand(12); return
        d = Prey(c, 92, 58, 'grazer'); d.nears(22, .6); yield from me.stand(6); x0 = me.x; a.held_ = True
        def turn(o, g, w): yield from wait(w); o.held_ = False; o.call = None; s_ = 1 if o.x > g['x'] else -1; o.speed = 2.4; o.dir = 'left' if s_ > 0 else 'right'; o.way = lambda: (g['x'] + 21 * s_, g['y'] + 1)
        def mine(g): c.go(turn(a, g, 6)); c.go(turn(d, g, 10))
        yield from leap(c, 58, Q[0], 'he leaps clear: his light stays, they go for it', own=mine); g = c.left; yield from me.stand(8); b.speed = 2.2
        yield from leap(c, x0 - me.x, Q[1], 'he leaps back into it, and it goes off', [(b, 0)], early=lambda: lights_go(c, g)); keys.say('two skins. his other light waits out there'); me.dir = 'right'; yield from me.stand(6); yield from until(lambda: c.left['gone'] is not None, 60); yield from me.stand(26); keys.say('the skins he did not need burst off him'); loose_(c); yield from me.play(Key(SHUT, 6)); yield from rest(c); yield from me.stand(16)
    return whole(c, go())
def row_(level):                                     # c at 3: a row of his own lights; one is struck and they go off one after another
    c, me, lu = start(level, 36, 74, seed=23); c.keep = True; a, b, d = Prey(c, -14, 76, 'crab'), Prey(c, 96, 34, 'collie'), Prey(c, 102, 114, 'grazer')
    def go():
        a.held_ = True; b.speed = .4; b.way = (58, 36); yield from me.stand(3); Q = yield from spread(c, ((66, 52), (110, 56), (144, 58)), 'his lamps are out there', 3); yield from rest(c, 4); G = []
        def go_to(o, i, w=0): yield from wait(w); g = G[min(i, len(G) - 1)]; s_ = 1 if o.x > g['x'] else -1; o.call = None; o.speed = 2.6; o.way = lambda: (g['x'] + 20 * s_, g['y'] + 3)
        yield from leap(c, 42, Q[0], 'he leaps clear: his light stays behind'); G.append(c.left); yield from me.stand(2); yield from leap(c, 42, Q[1], 'once more for each lamp out there'); G.append(c.left); yield from me.stand(2); yield from leap(c, 28, Q[2]); G.append(c.left); me.dir = 'left'; a.held_ = False
        c.go(go_to(b, 1)); c.go(go_to(d, 2)); c.go(strikes(c, a, G[0])); yield from until(lambda: G[0]['gone'] is not None, 60); keys.say('one is struck: all three go off in a row'); yield from me.stand(6); lights_go(c, G[1]); yield from me.stand(6); lights_go(c, G[2]); yield from me.stand(14)
        g = Prey(c, 12, 74, 'kite'); g.x = -16; come(c, g, speed=3.4)
        def breaks(): yield from until(lambda: g.burn > 0, 60); g.doom = 9
        c.go(breaks()); keys.say('three skins: he runs them down'); keys.stick(-1); yield from me.go(36 - me.x, run=True, speed=3.2); keys.stick(); me.dir = 'right'; loose_(c, 16); yield from rest(c, 5); yield from me.stand(16)
    return whole(c, go())
def a_big(level):
    c, me, lu = start(level, 40, 74, seed=24); L, L2 = lu.lamps; g = Prey(c, 100, 74, 'banger')
    def go():
        g.nears(40, .5); yield from me.stand(3); yield from call(c, L, 114, 'the big one turns to the lamp as well'); g.lured(L, 2); g.speed = 1.8; yield from rest(c, 4); yield from me.stand(4)
        def other(): keys.tap('light'); keys.say('light: his other lamp stings it meanwhile'); yield from send(c, L2, 136, 9, 26); yield from send(c, L2, me.x + 26, 9, 22); yield from back(c, L2, 5)
        yield from both(bitten(c, L, 'too big to swallow: the teeth hold it', hold=17, size=1.1, spit=16), after(20, other())); g.stunned = 0; g.nears(12, 3.1); keys.press('heavy', 1); keys.say('heavy held: the coat')
        x, y = L.x, L.y; c.go(back(c, L, 10, True)); yield from both(me.play(Key(OPEN, 3, how='both'), Key(GATHER, 9, how='both')), stream(c, x, y, 11)); keys.stage(1); c.on['n'] = 2; yield from both(until(lambda: c.on['n'] < 2, 60), hands(c, 1)); keys.say('it strikes the coat and is pushed back'); yield from hands(c, 11); keys.let('heavy'); c.on['n'] = 0; g.lured(L, 2); g.stunned = 14
        yield from call(c, L, 106, 'and once more under its feet', n=7); g.stunned = 0; g.speed = 3; yield from me.play(Key(REST_, 6, how='both')); yield from bitten(c, L, 'heavy: the second bite breaks it', hold=5, size=1.16, crush=True); yield from both(back(c, L, 8), me.play(Key(CALL, 7))); yield from rest(c, 5); yield from me.stand(7)
    return whole(c, go())
def a_fight(level):
    c, me, lu = start(level, 104, 74, seed=25, dir='left'); a, b, d = Prey(c, 66, 74, 'collie'), Prey(c, 22, 58, 'grazer'), Prey(c, 30, 104, 'banger'); c.keep = True
    def go():
        a.nears(26, .6); yield from me.stand(3); Q = yield from spread(c, ((50, 74), (38, 66), (42, 82)), 'his lamps go out, they walk to them', 2); T = Lamp(9); T.x, T.y, T.up, T.out = 44, 75, 19, True; gather((a, T), (b, T), (d, T)); d.speed = 2; yield from rest(c, 4); yield from me.stand(17); e = Prey(c, 206, 75, 'crab'); e.way = (138, 75); e.speed = 1.8
        def hits(): e.speed = 2.8; yield from strike(c, e)
        yield from both(bitten(c, T, 'heavy: two are swallowed, the big one held', f=1, hold=8), after(31, hits())); keys.say('he is hit, and leaps clear over it'); keys.stick(1); c.go(after(9, once(lambda: e.lured(Q[2], 14)))); yield from me.dash(46); keys.stick(); me.dir = 'left'; d.stunned = 0; d.nears(14, 2.1); d.nears(66, 2.1); h = Prey(c, 200, 62, 'kite'); h.nears(34, 1.4)
        keys.press('heavy', 3); keys.say('heavy held: he calls his lights home')
        def pull(i, L): x, y = L.x, L.y; c.go(back(c, L, 14, True)); yield from stream(c, x, y, 15, 1 if i % 2 == 0 else -1, burns=True); keys.stage(i + 1)
        yield from both(me.play(Key(OPEN, 5, how='both'), Key(GATHER, 8, how='both'), Key(GATHER, 22)), *(after(8 * i, pull(i, L)) for i, L in enumerate(Q))); come(c, e, h, speed=2.4); keys.say('who comes near is thrown off, burning'); keys.stick(-1); yield from both(me.go(-24, speed=1.5, hold=dict(near=(9, -15), far=(11, -20)))); keys.stick(); yield from until(lambda: c.on['n'] < 2 or e.hidden and h.hidden, 40); yield from hands(c, 9); d.nears(14, 3); yield from until(lambda: abs(d.x - me.x) < 47, 50)
        keys.let('heavy'); keys.say('let go: what is left bursts off him'); yield from me.play(Key(GATHER, 3, how='both')); loose_(c, 52); yield from me.play(Key(SHUT, 2, how='snap')); d.wreck(1.8, 9, -.8); yield from me.play(Key(SHUT, 6), Key(REST_, 4, how='both'))
        keys.stick(-1); yield from me.go(104 - me.x, run=True, speed=3.4); keys.stick(); me.dir = 'left'; yield from me.stand(9)
    return whole(c, go())
def b_fight(level):
    c, me, lu = start(level, 40, 74, seed=26); a, b, d = Prey(c, 88, 74, 'collie'), Prey(c, 134, 54, 'grazer'), Prey(c, 96, 102, 'crab'); L = lu.main
    def go():
        a.nears(26, .6); yield from me.stand(1); yield from call(c, L, 110, 'a lamp goes out, they walk to it'); gather((a, L), (b, L), (d, L)); b.stare = 3; yield from rest(c, 4); yield from me.stand(8); e = Prey(c, 198, 73, 'crab'); e.nears(14, .95)
        yield from both(bitten(c, L, 'heavy: three swallowed', f=-1), after(28, once(lambda: fed(c, 3, 110, 74, 'their light runs back: three skins')))); c.go(back(c, L)); me.calm = False; keys.say('who comes near is thrown off, burning'); e.speed = 4.6; g = Prey(c, 214, 80, 'banger'); g.nears(30, 2.2); yield from until(lambda: e.stunned > 0, 40)
        Q = yield from spread(c, ((92, 72), (128, 76)), 'two lamps for the big one', 3); g.lured(Q[0], 0); g.speed = 2.6
        yield from brood(c, Q, 'heavy held: his coat runs back into the land', 'let go: one beast throws it to the other', .72, [dict(hold=6, spit=36), dict(hold=4, crush=True)], gap=19)
        yield from both(*(back(c, q, 8) for q in Q), me.play(Key(CALL, 7))); yield from rest(c, 4); yield from me.stand(2)
    return whole(c, go())
def c_fight(level):
    c, me, lu = start(level, 40, 74, seed=27); a, b = Prey(c, -10, 76, 'crab'), Prey(c, 170, 56, 'collie'); c.keep = True
    def go():
        a.nears(22, 1); yield from me.stand(3); Q = yield from spread(c, ((96, 81), (124, 52), (72, 94)), 'three lamps out, three leaps to spend', 2); b.lured(Q[1]); yield from rest(c, 4); yield from me.stand(3); a.nears(18, 2)
        yield from leap(c, 66, Q[2], 'he leaps clear, his light stays and goes off', [(a, 0)]); me.dir = 'right'; come(c, b, speed=2.2); keys.say('he lands in the coat'); d = Prey(c, 202, 58, 'grazer'); d.nears(30, 1.5); yield from until(lambda: c.on['n'] < 1, 40); g = Prey(c, 206, 78, 'banger'); g.nears(18, 2.3); yield from me.stand(23)
        yield from leap(c, 40 - me.x, Q[1], 'and back: the next light waits for them', [(g, 0), (d, 5)]); me.dir = 'right'; yield from until(lambda: c.left['gone'] is not None, 40); yield from me.stand(12); g.stunned = 0; g.lured(Q[0], 0); g.speed = 2.6; h = Prey(c, 80, 112, 'kite'); h.lured(Q[0]); yield from me.stand(17)
        yield from both(bitten(c, Q[0], 'heavy: under the last lamp, the beast', f=-1, hold=8, crush=True), guard(c, 40)); yield from both(back(c, Q[0], 9), me.play(Key(CALL, 6))); keys.say('the skin he did not need bursts off him'); loose_(c); yield from me.play(Key(SHUT, 6)); yield from rest(c, 5); yield from me.stand(8)
    return whole(c, go())
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_coat=a_coat, b_coat=b_coat, c_coat=c_coat, a_big=a_big, a_fight=a_fight, b_fight=b_fight, c_fight=c_fight); LEVELS = {'a_big': (2,)} | {f'{k}_fight': (3,) for k in 'abc'}
