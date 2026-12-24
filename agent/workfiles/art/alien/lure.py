# lure.py: the Lure, a light on a long stalk out of his brow (weapon 7, body deep): 1 a cold drop, 2 a lamp with a skin that beats, 3 three eyes of light on one stalk
# and the dark thing that lives between them. a) It Goes Ahead b) Sea Sparkle c) Between Two Lights
from scene import *
INKS = {1: 'Wybn', 2: 'Wsou', 3: 'Weip'}            # a level's light: core, body, edge, shade
FLY = {1: 'WWyyb', 2: 'Wssou', 3: 'Weipk'}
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
# the lamp itself, hung from (0, 0) along ang (90 hangs down); lit 0..1, beat 0..1
def bulb(l, ang=90, beat=0, lit=1, shut=0, t=0):
    A, B, C, D = INKS[l] if lit > .5 else {1: 'ybnn', 2: 'ouww', 3: 'pwwk'}[l]
    if l == 1:
        n = 9 + beat * 1.6
        def fn(a, b):
            if a < 0 or a > n: return
            if a < 2.2: return 'b' if abs(b) < 1 else None
            m = (a - 2) / (n - 2); r = 3.3 * math.sin(math.pi * m ** 1.5) ** .75 + .3 * (m < .9)
            if abs(b) <= r: return A if b > -.6 and .35 < m < .8 else C if b < -1.4 or m > .9 else B
        return rim(shape(fn, ang, (12, 5)), 'n')
    if l == 2:
        g = 1 + .16 * beat
        def fn(a, b):
            if a < 0: return
            if a < 2.4: return 'w' if abs(b) < 1.4 + a * .5 else None
            if a > 11.6:
                for j, q in enumerate((-3, 0, 3)):
                    if a < 16.5 - abs(q) * .5 and abs(b - q - math.sin(a * .8 - t * .35 + j) * 1.1) < .6: return 'i' if a > 15 else 'w'
                return
            m = (a - 2.2) / 9.4; r = 5.2 * g * math.sin(math.pi * min(1, m * .86 + .1)) ** .6; r += .5 * math.cos(m * 19)
            if abs(b) > r: return
            d = math.hypot((a - 7.2) / 1.15, b)
            return A if d < 1.7 + 1.1 * beat else B if d < 3 + beat else D if abs(abs(b) - r * .62) < .5 or m > .93 else C if b < r * .5 else B
        return rim(shape(fn, ang, (17, 8)))
    n = 10
    def fn(a, b):
        if a < 0 or a > n + 2: return
        if a < 1.8: return 'p' if abs(b) < 1.1 else None
        if a > n: return 'p' if abs(b) < .6 else None
        m = (a - 1.8) / (n - 1.8); r = 3.7 * math.sin(math.pi * m) ** .7 + .2
        if abs(b) > r: return
        if shut > .6: return 'p' if abs(b) > .6 else 'w'
        return 'k' if abs(b) < .6 and .28 < m < .75 else A if abs(b) < 1.8 and .2 < m < .82 else B if b > -2.4 and m < .85 else C
    return rim(shape(fn, ang, (13, 5)))
IMP = (('......kkkk....', '.k..kknnnkk...', 'kkkknnkkkkkkk.', '.kkkkkkkkikkkk', 'kkkkkkkkkkkkkk', '.k..kkkWkWkWk.', '......kkkkkk..'), ('......kkkk....', '.k..kknnnkkk..', 'kkkknnkkkikkkk', '.kkkkkkkkkWkW.', 'kkkkkkkwwww...', '.kwwwkkWkWkW.', '......kkkkkkk.'))
def imp(t, f=1):                                    # the dark thing between the three lights: a small fish of nothing, jaws and an eye
    m = IMP[t % 46 > 36]; w = math.sin(t * .2); return {((x - 7) * f, y - 3 + (round(w) if x < 4 else 0)): c for y, r in enumerate(m) for x, c in enumerate(r) if c != '.'}
HOME = {1: (((15, -26),), ((2, -24), (5, -32), (11, -33))), 2: (((18, -32),), ((1, -26), (4, -37), (12, -40))), 3: (((2, -48), (25, -44), (21, -30)), ((-1, -27), (2, -39), (11, -43)))}
class Lamp:
    def __init__(s, i): s.i = i; s.x = s.y = s.up = 0; s.vx = s.vu = 0; s.ang = 90; s.va = 0; s.out = False; s.lit = 1; s.big = 1; s.hist = []; s.hide = False; s.host = None; s.new = True
class Lure:
    """his lamps: at home on the stalk (a spring), swung (tip: a place in his frame), or out on their own; each remembers its way for the smear"""
    def __init__(s, c, me):
        s.c, s.me, s.l = c, me, me.level; s.lamps = [Lamp(i) for i in range(len(HOME[s.l][0]))]; s.tip = None; s.sweep = False; s.flare = 0; s.want = 0; s.motes = []; s.dark = 0; s.beat = 0; s.ff = me.f; s.quiet = False; s.impat = None; s.fish = True; s.under_ = False; c.lu = s
        me.under.append(s.far_); me.over.append(s.beard); c.each.append(s.draw)
    @property
    def main(s): return s.lamps[0]
    def far_(s, me): return {}
    def beard(s, me):                                # his mouth arms, opened: the picked ones stripe when stretched, these are drawn
        if 'feelers' not in me.p.hide or me.side_ != 'right': return {}
        k = s.flare; p = me.p; hx, hy = p.head[0] + 15 * p.lean * .6, p.head[1] + p.sink; T = {1: 'yb', 2: 'yb', 3: 'bn'}[s.l]; out = {}; t = me.c.t
        for j, (a, b) in enumerate((((5, -6), (13, -4)), ((7, -7), (18, -8)), ((9, -8), (19, -14)), ((8, -9), (16, -20)))):
            e = (lerp(a[0], b[0], k) + hx + math.sin(t * .5 + j) * .8, lerp(a[1], b[1], k) + hy + math.cos(t * .4 + j * 2) * .8); r = (6 + hx, -13 + hy + j * .6); out.update(tentacle([r, ((r[0] + e[0]) / 2 + 1, (r[1] + e[1]) / 2 + 2 - 2 * k), e], 2.6, 1, T, 'p'))
        return out
    def place(s, q, turn=False): me = s.me; f = s.ff if turn else me.f; return me.x + f * q[0], -q[1] + me.lift + me.hover
    def home(s, i):
        me, p = s.me, s.me.p; x, y = HOME[s.l][0][i]; sk = p.sink + p.head[1]
        if me.side_ != 'right': return x * .72 - 2, y + sk + (3 if me.side_ == 'down' else -2)
        return x + p.head[0] + p.lean * 20, y + sk + abs(p.lean) * 5
    def step(s):
        me, t = s.me, s.c.t; s.ff += max(-.34, min(.34, me.f - s.ff)); s.beat = max(0, math.sin(t * .23)) ** 5 if s.l != 1 else max(0, math.sin(t * .13)) ** 4; s.flare += (s.want - s.flare) * .45
        for L in s.lamps:
            ox, ou = L.x, L.up
            if L.out:
                if L.host: h = L.host; L.x, L.y, L.up = h.x, h.y + 1, h.high * .6 + 7 + h.lift
                want = 90
            else:
                q = s.home(L.i); L.y = me.y
                if s.tip is not None: q = (s.tip[0] + (0, 5, -1)[L.i], s.tip[1] + (0, 4, 8)[L.i])
                X, U = s.place(q, s.tip is None); X += math.sin(t * .09 + L.i * 2) * 1.2 * (s.tip is None); U += math.sin(t * .07 + L.i) * .8 + 5 * (1 - abs(s.ff)) * (s.tip is None)
                if L.new: L.x, L.up = X, U; L.new = False; ox, ou = X, U
                if s.tip is not None: L.x, L.up = X, U
                else: L.vx = (L.vx + (X - L.x) * .3) * .62; L.vu = (L.vu + (U - L.up) * .3) * .62; L.x += L.vx; L.up += L.vu
                want = 90
            dx, du = L.x - ox, L.up - ou
            if L.out and L.host is None: want = 90 + max(-60, min(60, dx * 9))
            elif s.tip is not None and s.sweep: want = L.ang + ((math.degrees(math.atan2(-(du), dx)) - L.ang + 180) % 360 - 180)
            else: want = 90 + max(-70, min(70, dx * 8))
            L.ang += max(-40, min(40, (want - L.ang + 180) % 360 - 180)) * (.8 if s.sweep else .35); L.hist.append((L.x, -L.up, L.y, t, s.sweep or L.big > 1.5)); del L.hist[:-12]
        if not s.quiet: s.alive()
    def alive(s):                                    # what lives round it: 1 it drips, 2 small lights fly in and die, 3 dark fry swim out of it
        c, t, l = s.c, s.c.t, s.l
        for L in s.lamps:
            if L.hide or L.lit < .5: continue
            if l == 1 and t % 30 == 24: s.mote('drip', L.x + math.cos(math.radians(L.ang)) * 9, L.y, max(3, L.up - 10), life=30)
            if l == 2 and t % 13 == 5: s.mote('moth', L.x, L.y, L.up - 7, life=44, on=L, r=17, a=(t * 2.4) % 6.28)
            if l == 3 and t % 46 == 6 + L.i * 14: s.mote('fry', L.x, L.y, L.up - 5, life=40, r=5, a=t * 1.7, on=L)
    def mote(s, kind, x, y, up, vx=0, vu=0, vy=0, life=30, on=None, r=0, a=0, z=4): s.motes.append(dict(kind=kind, x=x, y=y, up=up, vx=vx, vu=vu, vy=vy, life=life, t=0, on=on, r=r, a=a, z=z, down=0, way=[]))
    def shed(s, L, n=2, power=1.6):                  # thrown off a sweep
        for _ in range(n):
            a = random.uniform(0, 6.28); k = {1: 'drip', 2: 'moth', 3: 'fry'}[s.l]; vx = (L.x - L.hist[-2][0]) * .22 if len(L.hist) > 1 else 0; s.mote(k, L.x + math.cos(a) * 3, L.y, L.up - 5, vx + math.cos(a) * power * .5, 1 + math.sin(a) * power * .5, life=random.randint(16, 28))
    def moving(s):
        c = s.c; left = []
        for m in s.motes:
            m['t'] += 1; q = m['t'] / m['life']; k = m['kind']; on = m['on']
            if q >= 1: continue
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
                o = (m['t'] // 2) % 3; w = ((-2, -2), (2, -2), (-1, -1), (1, -1)) if o == 0 else ((-2, 0), (2, 0), (-1, 0), (1, 0)) if o == 1 else ((-1, 1), (1, 1), (-2, 2), (2, 2)); px = {**{a: 's' if q < .8 else 'W' for a in w}, (0, 0): 'W', (0, 1): 'o'}
                px = rim(px, 'u') if q < .92 else {(0, 0): 'W', (1, 0): 'W', (0, 1): 's', (-1, 0): 's', (0, -1): 's'}
            else:
                W = m['way'][::-1]; n = max(2, round(len(W) * min(1, (1 - q) * 2.2, q * 8)))
                W = [(lerp(a[0], b[0], v), lerp(a[1], b[1], v)) for a, b in zip(W[:n], W[1:n]) for v in (0, .34, .67)] or W[:1]
                for i, (a, b) in enumerate(W):
                    X, Y = round(a - m['x']), round(m['up'] - b); px[X, Y] = 'k'
                    if 1 < i < 8: px[X, Y + 1] = 'k'; px[X, Y - 1] = 'p'
                px[0, 0] = 'i'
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
                if l == 3: T = (((0, 0), 'n'), ((w, -1), 'n'), ((2 * w, -2), 'p' if hot else 'n'), ((3 * w, -2), 'i' if hot else 'p'), ((2, 0), 'n'), ((2 + w, -1), 'n'), ((2 + 2 * w, -1), 'p'))       # lies toward it
                else: T = (((0, 0), D if l == 2 else C), ((0, -1), C if l == 2 else B), ((0, -2), B), ((2, 0), D if l == 2 else C), ((2, -1), B), ((2, -2), A if hot else B), ((2 + w, -3), A if hot else B), ((4, 0), 'g'), ((4, -1), B))
                px.update({(a + u, b + v): q for (u, v), q in T})
        sc.flat(Cell(px, True), X, Y)
    def draw(s, sc, t):
        me, c, l = s.me, s.c, s.l; s.step()
        if me.hidden: s.moving(); return
        up_ = me.side_ == 'up'; z = -1 if up_ or s.under_ else 3
        for i, L in enumerate(s.lamps):
            if not L.hide and L.lit > .5 and (l != 3 or L.out or i == 2): s.blades(sc, L.x, L.y + 2, (11, 15, 21)[l - 1], t)
        s.stalk(sc, z)
        for L in s.lamps:
            if L.out and not L.hide and len(L.hist) > 3 and math.dist(L.hist[-1][:2], L.hist[-3][:2]) > 5: s.trail(sc, L, t, 6, .62)
            elif s.sweep and not L.out and not L.hide and not (l == 3 and L.i): s.trail(sc, L, t)
        for L in s.lamps:
            if L.hide: continue
            px = bulb(l, L.ang, s.beat if not L.out else max(0, math.sin(t * .4)) ** 3, L.lit, 1 if (t + L.i * 37) % 97 < 4 else 0, t); sc.put(Cell(px, True), L.x, L.y, lift=L.up, shadow=False, z=z + .3 + (4 if L.out else 0))
        if l == 3 and s.fish and not s.sweep:        # the dark thing keeps between the lamps that are at home
            H = [L for L in s.lamps if not L.hide]
            if H and s.impat is None: x, u, y = sum(L.x for L in H) / len(H), sum(L.up for L in H) / len(H) - 5, me.y; x += math.cos(t * .05) * 3 - (2 * me.f if len(H) == 3 else 0); u += math.sin(t * .1) * 2 + (1 if len(H) == 3 else 9); sc.put(Cell(imp(t, me.f if math.sin(t * .05) < .4 else -me.f), True), x, y, lift=u, shadow=False, z=z + .2)
        s.moving()
    def stalk(s, sc, z):
        me, l = s.me, s.l; p = me.p; f = s.ff if s.tip is None else me.f; pts = HOME[l][1]; H = [L for L in s.lamps]; side = me.side_ == 'right'; ang = math.radians(p.tilt); rx, ry = pts[0]
        if side: rx, ry = rx + p.head[0] + p.lean * 18, ry + p.head[1] + p.sink
        else: rx, ry = 0, ry + p.head[1] + p.sink - 1
        X0, U0 = s.place((rx, ry)); L = H[0]; put = lambda px: sc.put(Cell(px, True), me.x, me.y, shadow=False, z=z); rel = lambda x, u: (x - me.x, -u); T = {1: 'yb', 2: 'ipw', 3: 'ipw'}[l]; w0, w1 = ((2, 1), (3, 1.8), (3.8, 2))[l - 1]
        def end(L):                                  # a lamp gone leaves its end hanging, dark and looking after it
            if L.out or L.hide: q = s.home(L.i); return s.place((q[0] - 2 + math.sin(s.c.t * .12 + L.i) * 1.5, q[1] + 7), s.tip is None)
            return L.x, L.up
        def way(a, b, bow):                          # it lags behind its end as a whip does
            if s.tip is not None and len(H[0].hist) > 4: h = H[0].hist[-4]; m = (lerp((a[0] + b[0]) / 2, h[0], .45), lerp((a[1] + b[1]) / 2, -h[1], .45)); return [rel(*a), rel(*m), rel(*b)]
            q = [(me.x + f * ((v[0] if side else v[0] * .7) + (p.head[0] + p.lean * 19 if side else 0)), me.lift + me.hover - v[1] - p.sink - p.head[1]) for v in bow]; return [rel(*a), *(rel(*v) for v in q), rel(*b)]
        if l < 3:
            px = tentacle(way((X0, U0), end(L), pts[1:]), w0, w1, T, 'W' if l == 1 and L.out else None); put(px)
        else:
            N = ((X0 + end(H[0])[0] + end(H[1])[0]) / 3, (U0 + end(H[0])[1] + end(H[1])[1]) / 3) if s.tip is not None else (me.x + f * ((pts[2][0] + p.head[0] + p.lean * 20) if side else 6), me.lift + me.hover - pts[2][1] - p.sink - p.head[1])
            for j, L in enumerate(H): e = end(L); m = ((N[0] + e[0]) / 2, max(N[1], e[1]) + (3 if s.tip is None else 0)); put(tentacle([rel(*N), rel(*m), rel(*e)], 2.2, 1.2, 'ip'))
            put(tentacle(way((X0, U0), N, pts[1:2]), w0, w1, T, None, 'i'))
    def trail(s, sc, L, t, n=6, wide=1):                     # the way the light really went. 1 a thrown sheet of water 2 a skin of embers, ribbed 3 a black wake with teeth between pink edges
        T = [q for q in L.hist if t - q[3] <= n and (q[4] or L.out)]
        if len(T) < 2: return
        me, l = s.me, s.l; way = curve([(a - me.x, b + 5) for a, b, *_ in T]); N = len(way); px = {}; w = (7, 11, 17)[l - 1] * wide; A, B, C, D = INKS[l]
        for i, (x, y) in enumerate(way):
            k = (i + 1) / N; a, b = way[max(0, i - 2)], way[min(N - 1, i + 2)]; m = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / m, (b[0] - a[0]) / m; h = w / 2 * min(1, k * 1.5) ** .9 * (1 if k < .9 else 1 - (k - .9) * 5); q = -h
            if l == 2: h *= .86 + .2 * math.sin(i * .55)
            while q <= h:
                X, Y = math.floor(x + ux * q + .5), math.floor(y + uy * q + .5); v = abs(q) / max(.5, h); q += .5
                if k < .55 and soft(X, Y, l) > k / .55 + .1: continue
                if l == 1: c = A if k > .5 and v < .5 else B if k > .3 and v < .85 else C
                elif l == 2: c = D if i % 9 < 1.5 and k < .9 else A if k > .72 and v < .4 else B if k > .4 and v < .75 else C
                else: tooth = (i % 13) / 13; c = (B if k > .5 else C) if v > .8 else 'W' if wide == 1 and k > .35 and (q - .5 > 0) == (i % 26 > 12) and v > .8 - .75 * (1 - tooth) and tooth < .8 else 'n' if soft(X, Y, 6) > .7 else 'k'
                px[X, Y] = c
        sc.put(Cell(low(rim(px, 'n' if l == 1 else 'k' if l == 3 else 'w'), 3), True), me.x, me.y, shadow=False, z=-1.2 if s.under_ else 2.6)
    def swing(s, a0, a1, r, n, flat=.5, how='line', r0=None, at=(2, -17), smear=True, shed=2, back=0):
        """the stalk thrown round him: from a0 to a1 degrees (0 ahead, 90 down, -90 up) at r px, flat: how far its round lies on the ground's plane"""
        g = lambda a, R: (at[0] + math.cos(math.radians(a)) * R, at[1] + math.sin(math.radians(a)) * R * flat); s.sweep = smear
        for i in range(n):
            k = EASE[how]((i + 1) / n); q = g(lerp(a0, a1, k), lerp(r0 or r, r, k)); s.tip = (q[0], min(-11 if s.l == 1 else -13, q[1]))
            if smear and shed: s.shed(s.main, shed)
            yield
        s.sweep = False
    def to(s, x, y, n, how='both'):                  # the tip carried, no smear
        L = s.main; a = ((L.x - s.me.x) * s.me.f, s.me.lift + s.me.hover - L.up)
        for i in range(n): k = EASE[how]((i + 1) / n); s.tip = (lerp(a[0], x, k), lerp(a[1], y, k)); yield
    def free(s): s.tip = None; s.sweep = False
def arms(level):
    c, me, lu = start(level, 52, 78)
    def go():
        yield from me.stand(26); yield from me.go(34); yield from me.stand(6); yield from me.go(-46, run=True); yield from me.stand(8); me.dir = 'down'; yield from me.stand(16); me.dir = 'right'; yield from me.stand(4); yield from me.go(12); yield from me.stand(9)
    fr = whole(c, go()); return fr
def whole(c, g):                                     # as long as its script runs, to the frame
    end = []
    x0, y0 = c.me.x, c.me.y; c.home_ = (x0, y0, c.me.dir)
    def run():
        yield from g; me = c.me
        if math.hypot(me.x - x0, me.y - y0) > 3: keys.stick(1 if x0 > me.x else -1); yield from me.go(x0 - me.x, y0 - me.y, run=True, speed=3.4); keys.stick(); me.dir = c.home_[2]; yield from me.stand(12)
        me.x, me.y, me.dir = x0, y0, c.home_[2]
        end.append(len(c.sc.frames))
    c.run(run(), n=330); c.sc._close(); return c.sc.frames[:end[0] if end else 330]
O = dict(hide=('feelers',))
def start(level, x=40, y=74, seed=5, dir='right'):
    c = Stage(seed=seed); me = Alien(c, x, y, 'deep', level, dir); lu = Lure(c, me); return c, me, lu
class Mob(Foe):                                      # the shared foe: a blow rocks it, 17 px of ground of its own, and a light can call it
    lv = 0; call = None; spot = 0; doom = 0
    def hit(s, vx=1.5, *a, **k): super().hit(vx, *a, **k); s.lv += max(-.2, min(.2, vx * .06)); s.vx = vx * .5 if s.big else s.vx
    def lured(s, L, ring=16):                        # walks to the light, stops round it, stares up at it
        s.call = L; s.speed = 1 if s.big else 1.8; side = 1 if s.x > L.x else -1
        def way():
            if s.call is not L: return
            r = ring + (7 if s.big else 0); taken = [o for o in s.c.foes if o is not s and not o.hidden and o.call is L and abs(o.x - L.x) < r + 6 and (o.x > L.x) == (side > 0) and s.c.foes.index(o) < s.c.foes.index(s)]
            return L.x + side * (r + (0, 9, 9)[len(taken) % 3]), L.y + (0, 15, -14)[len(taken) % 3]
        s.way = way; return s
    def tick(s):
        super().tick(); s.lean += s.lv; s.lv = (s.lv - s.lean * .22) * .74; me = s.c.me
        if s.doom: s.doom -= 1; s.wreck(1.2, 7, .5 * (1 if s.x > me.x else -1)) if s.doom == 0 else None
        if s.way and s.lift <= 0 and s.stunned <= 0 and not s.held_ and not s.grip and not me.hidden and abs(s.x - me.x) < 24 and abs(s.y - me.y) < 18:     # past him, never through him
            d = s.way() if callable(s.way) else s.way
            if d and (d[0] - me.x) * (s.x - me.x) < 0: s.y += 1.7 if s.y > me.y + 5 else -1.7
        if s.lift <= 0 and not s.grip and not s.hidden:
            for o in s.c.foes:
                d = s.x - o.x; m = 23 + 6 * (s.big or o.big)
                if o is not s and not o.hidden and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 8: s.x += (1 if d > 0 or (d == 0 and id(s) > id(o)) else -1) * min(1, (m - abs(d)) * .3) * (.3 if s.big else 1)
        if s.call and s.stunned <= 0 and abs(s.call.x - s.x) > 3: s.dir = 'right' if s.call.x > s.x else 'left'
    def cell(s): k = s.lean; s.lean = k if abs(k) > .02 else 0; q = super().cell(); s.lean = k; return q
    def nears(s, gap=20, speed=.45): me = s.c.me; s.speed = speed; s.way = lambda: (me.x + (gap if s.x > me.x else -gap), me.y); return s
    def wreck(s, power=1.8, n=6, way=0):
        if s.hidden: return
        s.stunned = 0; s.sq = 1; s.lean = 0; s.call = None; shatter(s.c, s, n, power, None, 1.9, 10, 3, way); s.c.burst(FLY[s.c.lu.l], s.x, s.y, s.high, 10, 2.4, lift=1.5, life=16, streak=4); s.c.puff(s.x, s.y, s.high, 5, 'Wyyb', 12, vu=.5)
def hook(n, ang, bow=1, w=4.4, T='kknip'):         # a hooked tooth: its tip at (0, 0), its root n px off along ang; tones body, back, light, root, gum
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
                if L_ < 26: px = {**{(round(X * i / 14), round(Y * i / 14 + 2.5 * math.sin(i / 14 * math.pi))): 'p' for i in range(14) if k < 8 or i % 5 < 3}, **px}
            if up > -4: sc.put(Cell(rim(px), True), x, at[1] + 1, lift=max(1, up), shadow=False, z=aside(c, x, at[1] + 1))
            if k == 2: sc.put(Cell(rim({(0, 0): 'W', (1, 0): 'W', (-1, 0): 'e', (0, -1): 'e', (0, 1): 'W'}, 'i'), True), foe.x + ca * rx, foe.y + 2, lift=foe.high * .62 + foe.lift - sa * ry, shadow=False, z=7)
    c.each.append(d)
def sting(c, foe, vx=1.6, up=0, size=1.0, stun=16, **k):   # the light's own hit. 1 a crown of water 2 petals of fire 3 hooked teeth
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
        elif l == 2:                                 # petals: a flower of flame opens, turns, is torn from its heart
            for x in range(-round(R) - 1, round(R) + 2):
                for y in range(-round(R) - 1, round(R) + 2):
                    r = math.hypot(x, y * 1.1); a = math.atan2(y, x) + q * .9 + r * .13; e = R * min(1, .5 + q * 2) * (.7 + .55 * soft(math.cos(a) * 9 + 20, math.sin(a) * 9, 6)) * (.52 + .48 * abs(math.cos(a * 2.5)))
                    if r > e or r < R * (q * 1.35 - .45) or (q > .4 and soft(x, y, 9) < q - .35): continue
                    px[x, y] = A if r < e * .4 else B if r < e * .72 else C
            px = rim(px, 'w')
        sc.put(Cell(px, True), foe.x, foe.y + 3, lift=foe.high * .8 + foe.lift, shadow=False, z=aside(c, foe.x, foe.y + 3))
    c.each.append(d) if l < 3 else hooked(c, foe, f, size)
def mark(c, x, y, r, l, life=40):                   # what the light leaves on the ground: 1 wet, bent grass 2 singed 3 grass gone dark, bitten at its edge
    t0 = c.t; s0 = random.randrange(99); T = {1: 'nbg', 2: 'wuo', 3: 'knp'}[l]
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
CALL = P(sink=1, lean=.16, head=(1, 0), near=(12, -17), far=(3, -7), feet=((-4, 0), (4, 0)), **O); BACK = P(sink=2, lean=-.2, head=(-2, 1), tilt=-8, near=(-6, -9), far=(9, -19), feet=((-5, 0), (4, 0)), **O)
OPEN = P(sink=1, lean=-.1, head=(-1, 0), tilt=-6, near=(11, -3), far=(8, -26), feet=((-6, 0), (5, 0)), **O); SHUT = P(sink=3, lean=.2, head=(1, 1), tilt=5, near=(13, -12), far=(13, -15), feet=((-7, 0), (6, 0)), **O)
LEAD = P(sink=1, lean=.05, near=(11, -13), far=(9, -19), feet=((-4, 0), (4, 0)), **O)
def maw(l, n, up, dn, form=1, tear=0, seed=3, t=0):
    """a head of dark far too big for the light it hangs its teeth round; hinge at (0, 0), facing right; up, dn: degrees its jaws stand open; form 0: nothing but the teeth"""
    L = (27, 33, 40)[l - 1] + 3 * n; T, D = L * .4, L * .2; a, b = math.radians(up), math.radians(dn); ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b); px = {}; tooth = {}; step = 5 + (l > 1); R = math.ceil(L * 1.1); mid = math.radians((up - dn) * .45); A, B, C, E_ = INKS[l]
    def fang(u, i0): i = int(u // step); w = u % step; ln = (4 + (i * 7 + i0 * 5) % 5 + l * 1.2 + n * .5) * (.6 if i == 0 else 1) * (1 if form > .3 else .22 + .2 * n); return ln * (1 - abs(w - step * .4) / (step * .5)), i
    for x in range(-round(L * .75), R + 2):
        for y in range(-R, round(L * .7)):
            u, v = x * ca - y * sa, -x * sa - y * ca; q, w = x * cb + y * sb, -x * sb + y * cb; c = None; e = 1 - max(0, u / L) ** 2; g = 1 - max(0, q / L) ** 2
            if 0 <= u <= L and 0 <= v <= T * math.sqrt(max(0, e)): m = v / (T * math.sqrt(max(.01, e))); c = 'w' if v < 1.6 else E_ if m > .9 and l > 1 or m > .93 else 'n' if m > .7 and soft(u, v, seed) > .35 else 'k'
            elif 0 <= q <= L * .94 and 0 <= w <= D * math.sqrt(max(0, 1 - (max(0, q) / (L * .94)) ** 2)): c = 'w' if w < 1.4 else 'n' if w > D * .7 and soft(q, w, 2) > .5 else 'k'
            if c is None and x < L * .3:             # the head behind the hinge, torn open where the dark ends
                X, Y = x * math.cos(mid) - y * math.sin(mid) + L * .1, x * math.sin(mid) + y * math.cos(mid) + T * .28; h = math.hypot(X / (L * .5), Y / (T * .95))
                if h < 1 and not (X < -L * .18 and soft(x, y + t * .5, seed) < (-X / L - .16) * 2.4): c = 'n' if h > .84 and Y < 0 else E_ if l > 1 and X < -L * .08 and int(X * 1.0) % 5 == 0 and abs(Y) < T * .45 else 'k'
                elif math.hypot(x, y) < L * .3 and x > 0: c = 'w'
            if c and l == 3 and v > T * .8 and False: c = 'p'
            if c and (soft(x + 3, y, seed) < form * 1.05) and not (tear and soft(x * .8, y * .8 + 9, seed) < tear * 1.25 - (x / L) * .35): px[x, y] = c
            if 2 < u < L * .97 and v < 0:
                ln, i = fang(u, 1)
                if -v <= ln and True: tooth[x, y] = 'W' if -v > ln * .35 or form < .3 else B
            if 3 < q < L * .92 and w < 0:
                ln, i = fang(q + step * .5, 2)
                if -w <= ln * .85 and True: tooth[x, y] = 'W' if -w > ln * .3 or form < .3 else B
    if form > .45 and tear < .5:                     # its eye, high on the head
        ex, ey = L * .16 * math.cos(mid) - T * .2, -T * .8 - L * .16 * math.sin(mid); r = 1.6 + l * .8
        for x in range(-6, 7):
            for y in range(-6, 7):
                h = math.hypot(x, y * 1.15)
                if h <= r + 1.2: px[round(ex) + x, round(ey) + y] = 'k' if h > r or (l > 1 and abs(x) < .8 and abs(y) < r * .7) else A if h < r * .6 else B
        if l == 3:                                   # and spines along its back
            for j in range(5):
                a0 = math.radians(-100 - up * .5 - j * 17); 
                for i in range(round(T * .8), round(T * .8 + 9 - j)): px[round(-L * .12 + math.cos(a0) * i * 1.25), round(-T * .2 + math.sin(a0) * i)] = 'i' if i > T * .8 + 6 - j else 'p'
    if tear: tooth = {q: v for q, v in tooth.items() if soft(q[0], q[1], 8) > tear * 1.1 - .2}
    return px, rim(tooth, 'k' if form > .3 else {1: 'b', 2: 'w', 3: 'p'}[l])
def jaws(c, L, f, st):                               # draws the mouth round a lamp as st says: n teeth, up, dn, form, tear; the back of it behind what is inside, its teeth before
    l = c.lu.l; t0 = c.t
    def d(sc, t):
        if not st['on']: return
        if st['form'] < .6: hang(c, L, st, sc, t)
        if st['form'] < .05: return
        n = st['n']; W = (27, 33, 40)[l - 1] + 3 * n; wob = math.sin(t * .15) * 2 * (st['form'] < .2); px, th = maw(l, n, st['up'] + wob, st['dn'], st['form'], st['tear'], t=t); x = st.get('x', L.x) - f * W * .55; y = st.get('y', L.y); up = 13 - min(3, st['form'] * 3); cut = lambda p: {(a * f, b): v for (a, b), v in p.items() if b <= up + 2}
        sc.put(Cell(ink(cut(px)) if px else {}, True), x, y, lift=up, shadow=False, z=-9 if st['dn'] > 6 else 8); sc.put(Cell(cut(th) if st['form'] >= .6 else {}, True), x, y, lift=up, shadow=False, z=9)
        if st['form'] > .5 and st['tear'] < .4: sc.flat(Cell({(a, b): 'n' for a in range(-round(W * .7), round(W * .75)) for b in range(-3, 5) if (a / W / .7) ** 2 + (b / 4.4) ** 2 < .9 + soft(a, b, 3) * .3}), x + f * W * .4, y)
    c.each.append(d)
def bite(c, L, f, st, kill=99, reach=None, slow=6):  # it gathers out of the dark, shuts once, is gone
    l, lu = c.lu.l, c.lu; n = st['n']; W = (27, 33, 40)[l - 1] + 3 * n; st.setdefault('x', L.x); st.setdefault('y', L.y); x, y = st['x'], st['y']; u0, d0 = st['up'], st['dn']
    for i in range(slow): k = (i + 1) / slow; st.update(form=k, up=lerp(u0, 64, k), dn=lerp(d0, 24, k)); yield
    st.update(up=34, dn=12); yield
    st.update(up=2, dn=1); lit = [o for o in c.foes if not o.hidden and -W * .55 - 6 < (o.x - x) * f < W * .55 + 8 and abs(o.y - y) < 18]; c.thud(x + f * W * .3, y, .8 + .25 * l); mark(c, x + f * W * .1, y, W * .5, l); c.stop = max(c.stop, 2)
    small = [o for o in lit if not o.big]; eaten = small[:kill]
    for o in small[kill:]: w_ = 1 if o.x >= c.me.x else -1; sting(c, o, 3.4 * w_, up=3.4, spin=9 * w_, stun=30); o.doom = 17
    for o in lit:
        if o.big: sting(c, o, 2.4 * f, size=1.4, stun=44)
    for o in eaten: o.hidden = True
    for i in range(6): st.update(up=(0, 4, 0, 5, 0, 0)[i], dn=(0, 2, 0, 2, 0, 0)[i]); yield
    for j, o in enumerate(eaten):                    # what it does not want falls out in front of it
        o.x, o.hidden = x + f * (W * .5 + 5 + 9 * j), False; o.lift = 9; o.wreck(1.1, 6, .9 * f)
    for i in range(11): k = (i + 1) / 11; st.update(up=16 * k, dn=5 * k, tear=k); yield
    st['on'] = False
def send(c, L, x, n=8, up=27, y=None, vx=2.0, high=6, hit=True):      # a lamp goes on its own way and stings what it touches
    x0, u0, y0 = L.x, L.up, L.y; L.out = True; done = set(); f = 1 if x >= x0 else -1
    for i in range(n):
        k = EASE['out' if c.lu.l != 2 else 'both']((i + 1) / n); L.x = lerp(x0, x, k); L.up = lerp(u0, up, k) + high * math.sin(k * math.pi); L.y = lerp(y0, y if y is not None else c.me.y + 1, k)
        if i % 2 == 0: c.lu.shed(L, 1, 1)
        for o in c.foes:
            if hit and o not in done and not o.hidden and abs(o.x - L.x) < 11 and abs(o.y - L.y) < 12: done.add(o); sting(c, o, vx * f, up=0 if o.big else 1.2)
        yield
def bob(c, L, up=27):                                # a lamp left out hangs, breathes, forever till it comes home
    t = 0
    while L.out and L.host is None and not L.hide: t += 1; L.up += (up + math.sin(t * .13) * 2 - L.up) * .2; yield
def back(c, L, n=9):                                 # and home onto its stalk
    x0, u0, y0 = L.x, L.up, L.y
    for i in range(n): k = EASE['into']((i + 1) / n); X, U = c.lu.place(c.lu.home(L.i), True); L.x, L.up, L.y = lerp(x0, X, k), lerp(u0, U, k) + 7 * math.sin(k * math.pi), lerp(y0, c.me.y, k); yield
    L.out = False; L.vx = L.vu = 0; L.host = None; L.hide = False
def pose(c, *ks, flare=None):
    if flare is not None: c.lu.want = flare
    yield from c.me.play(*ks)
def rest(c, n=7):                                    # what his strokes carried him he drifts back
    me = c.me; c.lu.want = 0; c.lu.free(); d = (c.home_[0] - me.x) * me.f; yield from me.play(Key(me.rest, n, d if abs(d) < 11 else 0, 'both', lift=0)); me.p = me.rest; me.calm = True
def call(c, L, x, line=None, vx=2.0, key='light'):  # he draws back, his hand opens, the light goes
    keys.tap(key) if key else 0; keys.say(line) if line else 0; yield from pose(c, Key(BACK, 5, how='both'), flare=.3); yield from both(pose(c, Key(CALL, 3, 2, 'snap'), Key(CALL, 5), flare=1), send(c, L, x, vx=vx))
def lead(c, L, way, n, follow=()):                   # the stick moves the light, not him: way is a list of (x, y, frames)
    c.lu.want = .6
    for x, y, m in way:
        x0, y0 = L.x, L.y; keys.stick((x > x0 + 4) - (x < x0 - 4), (y > y0 + 4) - (y < y0 - 4)); 
        for i in range(m):
            k = (i + 1) / m; L.x, L.y = lerp(x0, x, k), lerp(y0, y, k); w = math.sin(c.t * .16); a = max(-1, min(1, (L.x - c.me.x) * c.me.f / 40)); c.me.calm = False; c.me.p = P(sink=1 + .8 * w, lean=.1 * a, head=(a, .5 * w), near=(5 + 8 * a, -13 + 2 * w), far=(6 + 4 * a, -19 - 2 * w), feet=((-4, 0), (4, 0)), **O)
            for o in c.foes:
                if o.call is L: o.speed = 1.5
            yield
    keys.stick()
GLOW = {1: {'o': 'W', 'u': 'W', 'w': 'y', 'r': 'y', 's': 'W', 'n': 'b', 'b': 'y', 'y': 'W', 'p': 'y'}, 2: {'o': 'W', 'u': 's', 'w': 's', 'r': 's', 'n': 'o', 'b': 's', 'y': 'W', 'p': 's'}, 3: {'o': 'W', 'u': 'e', 'w': 'e', 'r': 'e', 'n': 'p', 'b': 'i', 'y': 'W', 'p': 'i'}}
def into(c, L, o, n=8):                              # the light goes into one of them: it glows through its shell
    x0, u0, y0 = L.x, L.up, L.y; L.out = True
    for i in range(n): k = EASE['both']((i + 1) / n); L.x, L.up, L.y = lerp(x0, o.x, k), lerp(u0, o.high * .7 + o.lift, k) + 9 * math.sin(k * math.pi), lerp(y0, o.y + 1, k); yield
    L.host = o; L.hide = True; o.tint = GLOW[c.lu.l]; o.way = None; o.call = None; sting(c, o, .4, size=.8, stun=8)
    R_ = [[(25, 0), (19, -16), (19, 16)] for _ in range(2)]
    for q in c.foes:                                 # each to a place of its own round it
        if q is not o and not q.hidden and q.tint is None: a, b = R_[q.x > o.x].pop(0); a *= 1 if q.x > o.x else -1; q.call = L; q.speed = 1.3; q.way = (lambda a, b: lambda: (o.x + a, o.y + b))(a, b)
def ram(c, q, o, last=False):                        # one of them throws itself at the one that glows
    s_ = 1 if o.x > q.x else -1; q.held_ = True
    for i in range(4): q.x -= s_ * 1; q.sq = .88; yield
    q.sq = 1.08
    for i in range(3): q.x += s_ * 4.6; yield
    q.sq = 1; q.held_ = False; sting(c, o, 1.7 * s_, stun=10) if not last else None; c.burst('steel', o.x - s_ * 6, o.y, 8, 4, 2, 0 if s_ < 0 else 180, 120, lift=2, shape='shard', rest=18, streak=0, life=20)
    for i in range(4): q.x -= s_ * 2; yield
def teeth(c, L, f): st = dict(on=True, n=0, up=44, dn=15, form=0, tear=0, born=[], at=[]); jaws(c, L, f, st); return st
def hang(c, L, st, sc, t):                           # two teeth for each who came, hung in a bow over the light; they come down as the mouth gathers
    l = c.lu.l; k = st['form']; N = len(st['born'])
    for i, b in enumerate(st['born']):
        a = (i - (N - 1) / 2) * 50; st['at'][i] += (a - st['at'][i]) * .25; g = EASE['out'](min(1, (t - b) / 7)); n = (9, 11, 13)[l - 1] * g
        if n < 2: continue
        for s_ in (-1, 1):
            w = math.radians(st['at'][i] + s_ * 14 + math.sin(t * .11 + i * 2) * 2); x, u = math.sin(w) * (27 - 6 * k), math.cos(w) * 16 + 2 - 8 * k + (1 - g) * 5
            px = hook(n, -90 + math.degrees(w) * .5, -s_, 4.4, {1: 'WyWbn', 2: 'WsWow', 3: 'WeWip'}[l]); sc.put(Cell(rim(px, 'nwk'[l - 1]), True), L.x + x, L.y, lift=min(L.up, 30) + u - n * .3, shadow=False, z=9)
def a_light(level):
    c, me, lu = start(level, 44, 70, seed=4); M = lambda x, y, big=False: Mob(c, x, y, big); L = lu.main
    def part(*q):                                   # let go they walk on into the dark, away from him
        for o in q: o.call = None; o.speed = 2.4; o.way = (230, o.y)
    if level == 1:
        a, b = M(104, 70).nears(), M(10, 60); b.dir = 'right'
        def go():
            yield from me.stand(8); yield from call(c, L, 88, 'light sends the lamp ahead: it stings'); a.lured(L); c.go(bob(c, L)); yield from rest(c); b.lured(L); yield from me.stand(18); keys.say('they turn from him and walk to it'); yield from me.stand(18)
            yield from call(c, L, 116); yield from rest(c); yield from me.stand(14); keys.press('light'); keys.say('held: the stick moves the light, they follow'); yield from lead(c, L, ((108, 46, 12), (74, 44, 20), (142, 62, 34)), 0); keys.let('light'); part(a, b)
            yield from both(back(c, L), pose(c, Key(CALL, 8), flare=0)); yield from rest(c); yield from me.stand(16)
        return whole(c, go())
    if level == 2:
        a, b, d = M(100, 70).nears(), M(136, 58), M(8, 60); d.dir = 'right'
        def go():
            yield from me.stand(6); yield from call(c, L, 92, 'light sends the lamp ahead: it stings'); c.go(bob(c, L)); [o.lured(L) for o in (a, b, d)]; yield from rest(c); yield from me.stand(16); yield from call(c, L, 122, 'again: a step on'); yield from rest(c); yield from me.stand(16)
            keys.tap('light'); keys.say('third: it comes home through them'); yield from pose(c, Key(CALL, 4), flare=1); yield from both(pose(c, Key(BACK, 9, how='both')), send(c, L, me.x + 30, 9, 17, vx=.5)); yield from rest(c, 5); yield from me.stand(6)
            [o.lured(L) for o in (a, b, d)]; keys.press('light'); keys.say('held: the stick moves the light, they follow'); yield from lead(c, L, ((92, 52, 14), (122, 58, 18), (118, 70, 14)), 0); keys.let('light'); keys.say('let go: it flares'); yield from pose(c, Key(SHUT, 3, how='snap'), flare=1); burstlight(c, L, 26); yield from me.stand(1)
            yield from both(back(c, L), pose(c, Key(CALL, 8), flare=0)); yield from rest(c); yield from me.stand(18)
        return whole(c, go())
    a, b, d, e = M(100, 70).nears(), M(156, 50), M(152, 92), M(8, 56); e.dir = 'right'; X, Y, Z = lu.lamps
    def go():
        yield from me.stand(6); yield from call(c, Z, 88, 'each light sends one of the three'); c.go(bob(c, Z)); a.lured(Z); e.lured(Z); yield from rest(c, 4); keys.tap('light'); yield from pose(c, Key(BACK, 4, how='both'), flare=.3); b.lured(Y); yield from both(pose(c, Key(CALL, 8, 2, 'snap'), flare=1), send(c, Y, 128, 10, 27, 48)); c.go(bob(c, Y))
        yield from rest(c, 4); keys.tap('light'); yield from pose(c, Key(BACK, 4, how='both'), flare=.3); d.lured(X); yield from both(pose(c, Key(CALL, 8, 2, 'snap'), flare=1), send(c, X, 128, 10, 25, 92)); c.go(bob(c, X)); yield from rest(c); keys.say('they part: each goes to its own'); yield from me.stand(30)
        keys.press('light'); keys.say('held: he draws the three together'); c.lu.want = 1; q = [(l_.x, l_.y) for l_ in lu.lamps]
        for i in range(34):
            k = EASE['both']((i + 1) / 34); me.calm = False; w = math.sin(i * .2); me.p = P(sink=1 + k, lean=.1, near=(lerp(13, 9, k), lerp(-4, -13, k)), far=(lerp(12, 11, k), lerp(-26, -16, k)), feet=((-5, 0), (5, 0)), **O)
            for (x, y), l_, tx, ty in zip(q, lu.lamps, (106, 118, 112), (76, 70, 68)): l_.x, l_.y = lerp(x, tx, k), lerp(y, ty, k)
            yield
        keys.let('light'); keys.say('let go: they flare as one'); yield from pose(c, Key(SHUT, 2, how='snap')); burstlight(c, Z, 32); yield from me.stand(1); yield from pose(c, Key(SHUT, 5)); yield from both(back(c, X), after(3, back(c, Y, 10)), after(6, back(c, Z, 9)), pose(c, Key(CALL, 10), flare=0)); yield from rest(c); yield from me.stand(14)
    return whole(c, go())
def crowd(c, L, st, most=3):                          # two teeth more for each who stands at the light
    while st['on'] and st['form'] < .05:
        n = min(most, sum(1 for o in c.foes if not o.hidden and o.call is L and o.stunned <= 0 and abs(o.x - L.x) < 34 and abs(o.y - L.y) < 20)); st['n'] = max(st['n'], n)
        if len(st['born']) < st['n'] and (not st['born'] or c.t - st['born'][-1] > 4): st['born'].append(c.t); st['at'].append((len(st['born']) - 1) * 25)
        yield
def snap(c, L, st, f=1, kill=99, line=None, key=True):   # he opens his hands slowly; they shut, and out there it shuts
    keys.tap('heavy') if key else 0; keys.say(line) if line else 0; yield from both(bite(c, L, f, st, kill), pose(c, Key(OPEN, 6, how='both'), Key(OPEN, 1), Key(SHUT, 1, 1), Key(SHUT, 8), flare=1), dim(L))
def dim(L):                                          # the light goes on again in the empty place
    yield from wait(6); L.lit = 0; yield from wait(9); L.lit = 1
def lose(o): o.call = None; o.way = None; return o
def host(c, L, o, blows, others, hold=True):         # the light in one of them, the rest throw themselves at it
    yield from into(c, L, o); i = 0
    while i < blows and not o.hidden:
        near_ = [q for q in others if not q.hidden and q.stunned <= 0 and abs(abs(q.x - o.x) - 22) < 8 and not q.held_]
        if near_: q = near_[i % len(near_)]; i += 1; yield from ram(c, q, o, i == blows); yield from wait(3)
        else: yield
def let_out(c, L, o, wreck=True):                    # it breaks, the light is out again over it
    L.host = None; L.hide = False; L.up = 18; o.tint = None; o.wreck(1.7) if wreck and not o.big else sting(c, o, 1, size=1.5, stun=50); mark(c, o.x, o.y, 12, c.lu.l); L.out = True
def hands(c, n):                                     # he only looks on, his hands turning slowly as if in water
    for i in range(n): w = math.sin(i * .17); c.me.calm = False; c.me.p = P(sink=1 + w, lean=.06, head=(0, 0), tilt=min(12, i), near=(10 + 2 * w, -14 - 3 * w), far=(10 - 2 * w, -20 + 3 * w), feet=((-4, 0), (4, 0)), **O); c.lu.want = .6; yield
def a_heavy(level):
    c, me, lu = start(level, 32, 72, seed=6); M = lambda x, y, big=False: Mob(c, x, y, big); L = lu.main; T1, T2 = 'two teeth hang there for each who comes', 'heavy: the mouth shuts on them'
    if level < 3:
        fs = [M(122, 72).nears(), M(8, 58)] + ([M(158, 60)] if level == 2 else []); fs[1].dir = 'right'
        def go():
            yield from me.stand(4); yield from call(c, L, (96, 102)[level - 1], 'light first: they come to the lamp'); c.go(bob(c, L)); [o.lured(L) for o in fs]; yield from rest(c, 5); st = teeth(c, L, 1); c.go(crowd(c, L, st, level + 1)); keys.say(T1); yield from me.stand(34)
            yield from snap(c, L, st, 1, 1 if level == 1 else 2, T2); yield from rest(c)
            a, b = M(166, 74), M(172, 54); d = M(176, 92) if level == 2 else None; a.way, b.way = (104, 74), (136, 54); a.speed = b.speed = 2.2
            if d: d.way = (138, 94); d.speed = 2.2
            yield from me.stand(8); keys.press('heavy', level); keys.say('heavy held: the light goes into one'); yield from both(pose(c, Key(OPEN, 6, how='both'), Key(CALL, 4, 1, 'snap'), flare=1), after(5, host(c, L, a, 0, []))); keys.stage(1)
            keys.say('now they fall on their own'); yield from both(host(c, L, a, 3 if level == 1 else 2, [b, *([d] if d else [])]), hands(c, 30)); let_out(c, L, a)
            if d: yield from hands(c, 3); keys.stage(2); L.out = True; yield from both(host(c, L, b, 1, [d]), hands(c, 12)); let_out(c, L, b); d.hit(2.5, up=2, scrap=False); d.doom = 12
            else: b.hit(2.5, up=2, scrap=False); b.doom = 12
            keys.let('heavy'); yield from both(back(c, L, 10), pose(c, Key(CALL, 9), flare=0)); yield from rest(c); yield from me.stand(12 if level == 1 else 8)
        return whole(c, go())
    X, Y, Z = lu.lamps; a, b, d, e = M(108, 72).nears(), M(156, 52), M(8, 56), M(158, 92); d.dir = 'right'
    def go():
        yield from me.stand(4); keys.tap('light'); keys.say('three lights, and they come to each'); yield from pose(c, Key(BACK, 5, how='both'), flare=.4); yield from both(pose(c, Key(CALL, 3, 2, 'snap'), Key(CALL, 12), flare=1), send(c, Z, 96, 9), after(3, send(c, Y, 134, 9, 27, 54)), after(6, send(c, X, 132, 9, 26, 93)))
        [c.go(bob(c, q)) for q in lu.lamps]; a.lured(Z); b.lured(Y); d.lured(Z); e.lured(X); S = [teeth(c, q, f) for q, f in ((Z, 1), (Y, 1), (X, 1))]; [c.go(crowd(c, q, st, 2)) for q, st in zip((Z, Y, X), S)]; yield from rest(c, 5); keys.say(T1); yield from me.stand(20)
        keys.say('heavy: it goes from light to light'); beat = lambda n: [Key(OPEN, n, how='both'), Key(OPEN, 1), Key(SHUT, 1, 1), Key(SHUT, 6)]; keys.tap('heavy'); yield from both(pose(c, *beat(6), *beat(6), *beat(6), flare=1), bite(c, Z, 1, S[0]), dim(Z), after(14, once(lambda: keys.tap('heavy'))), after(14, bite(c, Y, 1, S[1])), after(14, dim(Y)), after(28, once(lambda: keys.tap('heavy'))), after(28, bite(c, X, 1, S[2])), after(28, dim(X))); [setattr(o, 'doom', 4) for o in (a, b, d, e) if not o.hidden and not o.doom]; a2, b2, d2 = M(178, 72), M(184, 50), M(182, 92)
        for q, w in ((a2, (106, 72)), (b2, (142, 56)), (d2, (142, 90))): q.way = w; q.speed = 2.4
        yield from both(rest(c, 5), *(back(c, q, 8) for q in lu.lamps)); yield from me.stand(8)
        keys.press('heavy', 3); keys.say('heavy held: a light in each of them'); yield from both(pose(c, Key(OPEN, 5, how='both'), Key(CALL, 4, 1, 'snap'), flare=1), after(4, into(c, Z, a2)), after(8, into(c, Y, b2)), after(12, into(c, X, d2)), after(12, once(lambda: keys.stage(1))), after(16, once(lambda: keys.stage(2))), after(20, once(lambda: keys.stage(3)))); keys.say('lit, each falls on the next')
        a2.way = None; b2.way, d2.way = (lambda: (a2.x + 25, a2.y - 7)), (lambda: (a2.x + 27, a2.y + 12)); b2.speed = d2.speed = 1.6
        yield from both(hands(c, 29), after(3, ram(c, a2, b2)), after(10, ram(c, b2, a2)), after(18, ram(c, d2, a2))); keys.let('heavy'); yield from pose(c, Key(SHUT, 3, how='snap'), flare=1); let_out(c, Z, a2); yield from wait(4); let_out(c, Y, b2); yield from wait(4); let_out(c, X, d2); yield from both(*(back(c, q, 11) for q in lu.lamps), pose(c, Key(CALL, 10), flare=0)); yield from rest(c); yield from me.stand(8)
    return whole(c, go())
def burstlight(c, L, r, keep=False):                             # the lamp beats once so hard that all round it are thrown: its own drawn flower or eye, by level
    l = c.lu.l; t0 = c.t; x, y, u = L.x, L.y, L.up - 6; A, B, C, D = INKS[l]; mark(c, x, y, r * .8, l); c.jolt = max(c.jolt, 4); L.big = 1
    for o in c.foes:
        if not o.hidden and abs(o.x - x) < r + 10 and abs(o.y - y) < 18: w_ = 1 if o.x >= c.me.x else -1; sting(c, o, 3.2 * w_, up=2.8, stun=30, spin=7 * w_); o.doom = 0 if o.big or keep else 15
    for i in range(3 * l): a = i * 2.4; c.lu.mote({1: 'drip', 2: 'moth', 3: 'fry'}[l], x, y, u, math.cos(a) * 2.4, 1.5 + math.sin(a) * 2, life=26)
    def d(sc, t):
        k = (t - t0) / 11
        if k >= 1: return
        px = {}; R = r * (1 - (1 - min(1, k * 1.7)) ** 2.4); hole = r * max(0, k * 1.5 - .45); m = {1: 7, 2: 6, 3: 13}[l]
        for a in range(-round(r) - 5, round(r) + 6):
            for b in range(-round(r), round(r * .7)):
                h = math.hypot(a, b * 1.35); g = math.atan2(b * 1.35, a) + (.5 * k + h * .075 if l == 2 else h * .03 if l == 3 else 0); e = R * (1 if l == 1 else .72 + .5 * soft(math.cos(g) * 9 + 20, math.sin(g) * 9, 6)) * ({1: .62 + .38 * abs(math.cos(g * m / 2)) ** 3, 2: .5 + .5 * abs(math.cos(g * m / 2)) ** .6, 3: .42 + .58 * abs(math.cos(g * m / 2)) ** 2.2}[l])
                if h > e or h < hole * (.8 + soft(a, b, 2) * .5) or (k > .35 and soft(a * .8, b * .8, 5) < (k - .3) * 1.1): continue
                q = h / max(1, e); px[a, b] = (A if q < .45 else B if q < .8 else C) if l < 3 else ('W' if q < .3 else 'e' if q < .37 else 'i' if q < .44 else 'k' if q < .84 else 'p' if q < .92 else 'i')
        sc.put(Cell(low(rim(px, {1: 'b', 2: 'w', 3: 'k'}[l]), round(u) + 2), True), x, y, lift=u, shadow=False, z=min(5, c.me.y - y - .7) if abs(c.me.x - x) < r + 16 else 5)
    c.each.append(d)
WHIP = P(sink=3, lean=.34, head=(3, 1), tilt=8, near=(-5, -13), far=(-2, -8), feet=((-8, 0), (6, 0)), **O); COIL = P(sink=3, lean=-.24, head=(-2, 1), tilt=-10, near=(9, -10), far=(-7, -18), feet=((-5, 0), (5, 0)), **O); HIGH = P(sink=-1, lean=-.12, head=(0, -1), tilt=-10, near=(6, -27), far=(-6, -27), feet=((-4, 0), (4, 0)), **O); TURN = P(sink=2, lean=.05, near=(-10, -13), far=(13, -13), feet=((5, 0), (-6, 0)), **O)
def strike(c, r, vx=2.2, up=0, dy=13, back=0, size=1, who=None, stun=16):
    out = [o for o in (who or c.foes) if not o.hidden and -back <= (o.x - c.me.x) * c.me.f <= r + o.w * .5 and abs(o.y - c.me.y) <= dy]; [sting(c, o, vx * (1 if o.x >= c.me.x else -1), up=up, size=size, stun=stun) for o in out]; return out
# b: the dust his strokes leave
def sea(c):
    c.banks = []
    def d(sc, t):
        l = c.lu.l
        for b in list(c.banks):
            k = t - b['t']; r = b['r'] * min(1, k / 7 + .3); s0 = b['s']
            if b['pull']: b['x'], b['y'] = b['pull'](b)
            if b['lit'] is None and k > 16 and not b['pull']:
                for o in c.foes:
                    if not o.hidden and o.stunned <= 0 and o.lift < 4 and abs(o.x - b['x']) < r + 3 and abs(o.y - b['y']) < 9 and o.way: flare(c, b); break
            if b['lit'] is None:                     # dark: small drifting bodies, no two alike, a cold shade under them
                px = {}; sh = {}
                for i in range(7 + 2 * l):
                    a = noise2(i, s0, 1) * 6.28; q = .25 + .75 * noise2(i, s0, 2); x = math.cos(a) * r * q + math.sin(t * .05 + i) * 1.5; y = math.sin(a) * r * .5 * q - 7 + math.sin(t * .08 + i * 2) * 1.5; x, y = round(x), round(y); w = (t // 9 + i) % 4 == 0; A, B, C, D = INKS[l]
                    g = (((0, 0), (0, -1), (1, 0)), ((0, 0), (1, -1), (-1, -1), (0, 1)), ((0, 0), (1, 0), (2, -1), (-1, 1)))[(i + l) % 3]; px.update({(x + u, y + v): (B if w else C if l < 3 else 'p') for u, v in g}); sh.update({(x + u, y + 8 + v): 'g' for u in (-1, 0, 1, 2) for v in (0, 1)})
                sc.flat(Cell(sh), b['x'], b['y']); sc.put(Cell(low(rim(px, {1: 'n', 2: 'w', 3: 'k'}[l]), 1), True), b['x'], b['y'], shadow=False, z=2); continue
            n = t - b['lit']
            if n < 0: continue
            if n == 0:
                mark(c, b['x'], b['y'], b['r'], l, 34)
                for o in c.foes:
                    if not o.hidden and abs(o.x - b['x']) < b['r'] + 7 and abs(o.y - b['y']) < 17 and not b.get('drag'): sting(c, o, b['f'] * (1.6 + .4 * b['n']), up=min(4, 1.4 + b['n'] * .7), size=.9 + .1 * b['n'], stun=22); o.dead_ = getattr(o, 'dead_', 0) + 1; o.doom = 16 if b.get('kill') and not o.big else o.doom
            if n > 13: c.banks.remove(b); continue
            q = n / 13; R = b['r'] * 1.35; H = (13 + 2 * l) * (1 + .3 * min(4, b['n'])) * math.sin(min(1, q * 1.9 + .2) * math.pi * .62); px = {}; foot = {}; A, B, C, D = INKS[l]      # lit: surf that rises out of nothing, leans and curls the way it runs, tears from its foot
            if n in (2, 4): c.burst(FLY[l], b['x'] + b['f'] * R * .5, b['y'] + 1, H * .9, 4, 2, 0 if b['f'] > 0 else 180, 70, lift=1.4, life=13, streak=3)
            for x in range(-round(R) - 14, round(R) + 15):
                for y in range(-round(H) - 3, 1):
                    m = -y / max(1, H); X = x * b['f'] - m * m * 11 * (.7 + q); u = X / R
                    if abs(u) >= 1: continue
                    u -= .18 * (1 - u * u); env = (1 - u * u) ** 1.25 * (.84 + .16 * math.sin(X * .62 + s0)) - (0 if l < 3 else .22 * abs(((X + 40) % 9) / 4.5 - 1) * (1 - u * u))
                    if m > env or env < .07 or m < q * 1.3 - .6 or (abs(u) > .6 and soft(x, y, s0) < (abs(u) - .6) * 1.6) or (q > .3 and soft(x, y + n, s0) < (q - .25) * .95): continue
                    v = m / max(.05, env); hollow = ((u - .52) / .3) ** 2 + ((m - .26) / .24) ** 2 < 1
                    px[x, y] = (D if hollow else A if v > .74 else B if v > .4 else C) if l < 3 else ('p' if hollow else 'W' if v > .8 and m > .3 else 'i' if v > .66 else 'k')
            for x in range(-round(R), round(R) + 1):    # its foot runs out in tongues over the grass, two tones
                for y in range(1, 5):
                    e = (1 - (x / R) ** 2) * (5.5 * soft(x * .8 + s0, 1, 7) + 1) * (1 - q)
                    if y <= e: foot[x, y] = (C if y < e - 1.4 else D) if l < 3 else ('k' if y < e - 1.4 else 'p')
            sc.put(Cell(foot, True), b['x'], b['y'] + 1, shadow=False, z=-6)
            sc.put(Cell(low(rim(px, {1: 'n', 2: 'w', 3: 'k'}[l]), 0), True), b['x'], b['y'] + 2, shadow=False, z=aside(c, b['x'], b['y'] + 2, 4))
    c.each.append(d)
def lay(c, x, y=None, r=None, most=5): c.banks.append(dict(x=x, y=c.me.y if y is None else y, r=r or (12, 13, 14)[c.lu.l - 1], t=c.t, s=random.randrange(97), lit=None, n=0, f=1, pull=None)); del c.banks[:max(0, len([b for b in c.banks if b['lit'] is None]) - most)]
def flare(c, b, n=0, f=None, wait_=0):               # one lights the next, every next crest is higher
    if b['lit'] is not None: return
    b['lit'] = c.t + wait_; b['n'] = n; b['f'] = f or (1 if b['x'] >= c.me.x else -1); rest_ = sorted((q for q in c.banks if q['lit'] is None and math.hypot(q['x'] - b['x'], (q['y'] - b['y']) * 1.6) < 42), key=lambda q: abs(q['x'] - b['x']))
    for q in rest_[:2]: flare(c, q, n + 1, 1 if q['x'] >= b['x'] else -1, wait_ + 5)
def stroke(c, kind, r, go=3, key='light', line=None, **k):   # three ways to throw the stalk, no two on the same path
    lu = c.lu; me = c.me; keys.tap(key) if key else 0; keys.say(line) if line else 0; f = me.f
    if kind == 'low': yield from both(pose(c, Key(COIL, 7, -1, 'both'), flare=.2), lu.swing(150, 205, r * .8, 7, .4, 'both', smear=False, r0=18)); lu.under_ = True; yield from both(pose(c, Key(WHIP, 5, go, 'out'), flare=1), lu.swing(205, -25, r, 5, .3, at=(2, -9)), after(2, once(lambda: strike(c, r + 6)))); lu.under_ = False
    if kind == 'over': yield from both(pose(c, Key(HIGH, 6, 0, 'both'), flare=.5), lu.swing(-40, -165, r * .8, 6, 1, 'both', smear=False, r0=r * .8)); yield from both(pose(c, Key(WHIP, 4, go, 'snap'), flare=1), lu.swing(-165, 22, r, 4, 1), after(3, once(lambda: strike(c, r + 6, up=2.6))))
    if kind == 'round': yield from both(pose(c, Key(COIL, 5, 0, 'both'), flare=.2), lu.swing(22, 140, r * .8, 5, .45, 'both', smear=False, r0=r * .7)); yield from both(pose(c, Key(TURN, 4), Key(WHIP, 4, go), flare=1), lu.swing(140, -245, r + 3, 8, .42), after(3, once(lambda: strike(c, r + 8, up=2, back=r + 8))))
def once(fn): fn(); yield
def slap(c, line=None, key=True, back_=False):                    # up, held, down on the air: the nearest bank catches, the rest take it on
    lu = c.lu; me = c.me; keys.tap('heavy') if key else 0; keys.say(line) if line else 0; yield from both(pose(c, Key(HIGH, 8, 0, 'both'), flare=1), lu.to(-6, -46 if lu.l > 1 else -42, 8)); yield from both(pose(c, Key(WHIP, 3, 3, 'snap')), lu.swing(-110, 38, 33, 3, 1)); L = lu.main; c.thud(L.x, me.y, .8); strike(c, 38, 3, up=1.6); c.stop = max(c.stop, 2)
    B_ = [b for b in c.banks if b['lit'] is None]
    for f in (1, -1):
        for i, b in enumerate(sorted((b for b in B_ if ((b['x'] - me.x) * f >= 0) == (f > 0) or (f < 0 and b['x'] < me.x)), key=lambda b: abs(b['x'] - me.x))):
            if b['lit'] is None: b.update(lit=c.t + 4 * i, n=i, f=f, kill=True)
    if lu.l == 3 and back_:                           # level 3: the surf turns at its end and runs home low, dragging its black foot over what lies there
        R_ = sorted((b for b in B_ if b['x'] > me.x), key=lambda b: -b['x'])
        c.go(after(4 * len(R_) + 5, once(lambda: c.banks.extend(dict(x=b['x'] - 9, y=b['y'], r=b['r'], t=c.t, s=b['s'] + 9, lit=c.t + 4 * i, n=0, f=-1, pull=None, drag=True) for i, b in enumerate(R_)))))
    yield from pose(c, Key(WHIP, 6))
def coat(c, on):                                     # drawn in round himself: a skin of the dust, thinner with each who touches it
    l = c.lu.l; A, B, C, D = INKS[l]
    def d(sc, t):
        n = on['n']
        if n < .2: return
        q = c.me.cell().px; m = min(4.6, 2 + n * .9); px = {}; hot = t - on['hit'] < 5; xs = {}
        for (x, y) in q:
            if y > -1: continue
            for a in range(-int(m), int(m) + 1):
                for b in range(-int(m) - 1, int(m)):
                    if (x + a, y + b) not in q: h = math.hypot(a, b * .9); xs[x + a, y + b] = min(h, xs.get((x + a, y + b), 99))
        for (x, y), h in xs.items():
            e = m * (.45 + .75 * soft(x * .9, y * .7 + t * .7, 4))
            if h < e and y < 2: px[x, y] = (A if h < 2 else B if h < e - 1.3 else C) if hot or l < 3 and h > e * .5 or l == 3 and h > e - 1.2 else (C if l < 3 else 'k')
        sc.put(Cell(low(rim(px, {1: 'n', 2: 'w', 3: 'p'}[l]), 2), True), c.me.x, c.me.y, lift=c.me.lift, shadow=False, z=-1)
    c.each.append(d)
def draw_in(c, on, most, n=16):
    me = c.me; bs = [b for b in c.banks if b['lit'] is None]; keys.press('heavy', most)
    for i, b in enumerate(bs): x0, y0, t0 = b['x'], b['y'], c.t + i * 3; b['pull'] = (lambda x0, y0, t0: lambda b: (lerp(x0, me.x, EASE['into'](max(0, min(1, (c.t - t0) / n)))) , lerp(y0, me.y, EASE['into'](max(0, min(1, (c.t - t0) / n)))) + 6 * math.sin(max(0, min(1, (c.t - t0) / n)) * math.pi)))(x0, y0, t0)
    c.lu.want = 1
    for i in range(n + 3 * len(bs)):
        w = math.sin(i * .25); me.calm = False; k = min(1, i / 8); me.p = P(sink=2 * k, lean=-.05 * k, head=(0, k), near=(lerp(4, 8, k), -10 - 5 * k + w), far=(lerp(5, 11, k), -11 - 5 * k - w), feet=((-5, 0), (5, 0)), **O)
        for j, b in enumerate(bs):
            if b in c.banks and c.t - b['t'] > 0 and i == n + 3 * j: c.banks.remove(b); on['n'] = min(most, on['n'] + 1); keys.stage(int(on['n']))
        yield
def guard(c, on, n):                                 # who comes near it flares it, is thrown, and a skin of it is spent
    for _ in range(n):
        for o in c.foes:
            if on['n'] > 0 and not o.hidden and o.stunned <= 0 and abs(o.x - c.me.x) < 21 + 5 * o.big and abs(o.y - c.me.y) < 12: on['n'] -= 1; on['hit'] = c.t; f = 1 if o.x >= c.me.x else -1; sting(c, o, 3.8 * f, up=2.8, size=1.2, stun=34); o.doom = 0 if o.big else 15; b = dict(x=c.me.x + 15 * f, y=c.me.y, r=11, t=c.t, s=c.t % 97, lit=c.t + 1, n=1, f=f, pull=None); c.banks.append(b); break
        yield
def b_light(level):
    c, me, lu = start(level, 52, 74, seed=8); sea(c); M = lambda x, y, big=False: Mob(c, x, y, big); R = (29, 31, 33)[level - 1]; a, b, d = M(88, 72).nears(24, .5), M(160, 60), M(8, 60); d.dir = 'right'
    def go():
        yield from me.stand(5); yield from stroke(c, 'low', R, line='each stroke leaves a dark dust hanging'); lay(c, me.x + 34, 72); yield from rest(c, 4); b.way = (128, 62); b.speed = 1; yield from stroke(c, 'over', R); lay(c, me.x + 52, 66 if level > 1 else 74); lay(c, me.x + 18, 86) if level == 3 else None; yield from rest(c, 5)
        if level > 1: d.way = (16, 58); yield from stroke(c, 'round', R); lay(c, me.x - 30, 72); lay(c, me.x + 28, 58) if level == 3 else None; yield from rest(c, 6)
        keys.say('what walks into it lights it up'); [o.nears(26, 1.1) for o in (a, b, d)]; yield from me.stand((38, 30, 24)[level - 1])
        for o in (a, b, d):
            if o.hits: o.doom = 8
            else: o.call = None; o.way = (230, o.y) if o.x > me.x else (-60, o.y); o.speed = 2
        keys.press('light'); keys.say('held: he glides and lays it all the way'); keys.stick(1); lu.tip = (-19, -13) if level < 3 else (-27, -22); lu.want = .5
        def drop():
            for i in range(3 if level < 3 else 4): yield from wait(8); lay(c, me.x - 14, me.y, 11)
        yield from both(me.go(60, 0, run=True, turn=True, speed=3, hold=dict(near=(-8, -12), **O)), drop()); keys.let('light'); keys.stick(-1); yield from rest_(c, 4)
        q = [M(2, 74)] + ([M(4, 90)] if level > 1 else [])
        for i, o in enumerate(q): o.dir = 'right'; o.nears(30, 2.2)
        me.dir = 'left'; yield from me.stand((34, 32, 30)[level - 1]); keys.stick(); [setattr(o, 'doom', 9) for o in q]; yield from me.stand(4)
    return whole(c, go())
def rest_(c, n): c.lu.want = 0; c.lu.free(); yield from c.me.settle(n)
def b_heavy(level):
    c, me, lu = start(level, 48, 73, seed=9); sea(c); M = lambda x, y, big=False: Mob(c, x, y, big); R = (29, 31, 33)[level - 1]; fs = [M(122, 73), M(162, 58), M(170, 90)]; fs[2].hidden = level == 1; fs = fs[:level + 1]; on = dict(n=0, hit=-9); coat(c, on)
    def go():
        for o, q in zip(fs, (((98, 87), (114, 60), 0), ((84, 86), (108, 59), (132, 86)), ((84, 87), (112, 59), (140, 87)))[level - 1]): o.way = q; o.speed = 1
        yield from me.stand(4); yield from stroke(c, 'low', R, line='each stroke leaves a bank of dust'); lay(c, me.x + 30, 73); yield from rest(c, 3); yield from stroke(c, 'over', R); lay(c, me.x + 56, 72)
        if level > 1: yield from rest(c, 3); yield from stroke(c, 'round', R); lay(c, me.x + 82, 73)
        if level == 3: lay(c, me.x + 106, 72)
        yield from rest(c, 4)
        yield from slap(c, 'heavy: it breaks from bank to bank', back_=True); yield from rest(c, 6); keys.say(('the next crest is higher', 'each next crest is higher', 'each crest higher, and it runs back')[level - 1]); yield from me.stand((22, 14, 16)[level - 1])
        yield from stroke(c, 'round', R); lay(c, me.x + 26); lay(c, me.x - 24) if level > 1 else None; lay(c, me.x + 4, 88) if level == 3 else None; yield from draw_in(c, on, level, 12); keys.say('heavy held: he draws it in, a coat'); yield from both(guard(c, on, (44, 46, 62)[level - 1]), hands(c, (44, 46, 62)[level - 1]), late(c, level)); keys.let('heavy'); on['n'] = 0; [setattr(o, 'doom', 12) for o in strike(c, 40, 3, up=2.4, back=40)]; yield from rest(c, 7); yield from me.stand(12)
    return whole(c, go())
def late(c, level):                                  # they come at him from both sides, one after the other
    for i, (x, y) in enumerate(((168, 74), (4, 72), (170, 78))[:level]): o = Mob(c, x, y); o.dir = 'left' if x > 80 else 'right'; o.nears(14, 3.0); yield from wait(12)
# c: the lamp goes out, comes on elsewhere; where he stood his own glow is left standing
DARK = {k: 'n' if k in 'ybpiWe' else 'k' for k in 'kwnruglosipbyeW'}
def own(c):                                         # levels 2 and 3: his own cell with his stalk and lamps as one filled shape: px -> (heat, inner line, lamp, outer edge toward the light)
    me, l = c.me, c.lu.l; f = me.f; body = {(x * f, y): v for (x, y), v in me.cell().px.items()}; N, E = HOME[l][1], HOME[l][0]; lamp = {}
    if l == 2: stem = tentacle([*N, E[0]], 3, 1.8, 'kk')
    else:
        a = N[2]; stem = tentacle([*N[:2], a], 2.2, 1.2, 'kk')
        for e in E: stem.update(tentacle([a, ((a[0] + e[0]) / 2, min(a[1], e[1]) - 3), e], 1, .8, 'kk'))
    for x, y in E: lamp.update({(x + a, y + b): v for (a, b), v in bulb(l, 90).items()})
    G = {**body, **stem, **lamp}; out = {}
    for (x, y), v in G.items():
        inner = all((x + a, y + b) in G for a, b in N4); d = min(math.hypot(x - 3, y + 21), math.hypot(x - 18, y + 22) * .9 if l == 2 else 99) + (soft(x, y, 7) - .5) * 1.2
        out[x * f, y] = (d, (x, y) in body and inner and v in 'kw', (x, y) in lamp, (x, y) not in stem and ((x - 1, y) not in G or (x, y - 1) not in G))
    return out
SLITS = ((2, -40), (25, -36), (21, -22))             # level 3: one in each of his three lamps
def lay_glow(c):
    me = c.me; me.p = me.rest; c.glows.append(dict(x=me.x, y=me.y, px=me.cell().px if c.lu.l == 1 else own(c), f=me.f, t=c.t, gone=None, hot=0, hit=(-99, 1))); [q.update(gone=c.t) for q in [q for q in c.glows if q['gone'] is None][:-c.lu.l]]
def take(c):                                         # he comes on where a glow of his stands: it is him again
    g = next((g for g in c.glows if g['gone'] is None and math.dist((g['x'], g['y']), (c.me.x, c.me.y)) < 7), None)
    if g: g['gone'] = c.t; c.glows.remove(g)
    return g
def glows(c):
    c.glows = []
    def pale(g, t, n, q):                            # level 1: a filled pale ghost, torn from the feet up
        px = {}; A, B, C, D = INKS[1]; e = .12 + .1 * math.sin(t * .2 + g['x']); hot = g['hot']
        for (x, y), v in g['px'].items():
            if y > -5 and soft(x, y + t * .3, 3) < e + .25 + (y + 5) * .09: continue
            if q and soft(x, y * .7 + t * .6, 5) < q * 1.2: continue
            v = ('k' if v != 'W' else B) if hot == 9 else {'k': C, 'n': B, 'b': B if n > 3 and not hot else A, 'w': C, 'p': B, 'i': A, 'y': A, 'W': 'k'}.get(v, B); px[x, y - round(q * 5 * (-y / 30))] = v
        return px, 'b' if hot != 9 else C
    def warm(g, t, n, q):                            # level 2: the lamp's own light in his shape, white at brow and lamp, dying down to the feet
        px = {}; hot = g['hot']; up = 1 if hot == 1 or n < 3 or t - g['hit'][0] < 3 else 0; w = math.sin(t * .13 + g['x']) * .9
        for (x, y), (d, inner, lamp, edge) in g['px'].items():
            if y > -9 and soft(x, y + t * .3, 3) < .3 + (y + 9) * .075: continue
            if q and y > 4 - q * 56 + soft(x, t, 5) * 12: continue      # eaten from the feet up
            i = 0 if d < 4.5 + w + 3 * up else 1 if d < 14 + w + 9 * up else 2; i += inner
            if hot == 9: i = 0 if d < 3 else 3
            px[x, y - round(q * 5)] = ('Wsou' if hot != 9 else 'Wouw')[min(3, i)]
        if q < .3: px.update({(a * g['f'], -19 - (a > 2)): 'w' for a in range(1, 5) if (a * g['f'], -19 - (a > 2)) in px})
        return px, 'u' if hot != 9 else 'k'
    def dim_(g, t, n, q):                            # level 3: dark violet, a thin rose edge where the light falls, a slit in each lamp
        px = {}; hot = g['hot']; f = g['f']; up = hot == 1 or t - g['hit'][0] < 4
        for (x, y), (d, inner, lamp, edge) in g['px'].items():
            if y > -9 and soft(x, y + t * .3, 3) < .3 + (y + 9) * .075: continue
            if q and y > 4 - q * 56 + soft(x, t, 5) * 12: continue      # eaten from the feet up
            px[x, y - round(q * 5)] = 'n' if hot == 9 else 'e' if edge else 'n' if inner else 'i' if up and lamp else 'p'
        if q < .3:
            for j, (a, b) in enumerate(SLITS):
                if (t + round(g['x']) + j * 23) % 71 < 4 and not up: continue
                for v in range(-2, 3): px[a * f, b + v] = 'W'
                if up or hot == 9: px.update({(a * f + o, b + v): 'W' for o in (-1, 1) for v in (-1, 0, 1)}); px[a * f, b] = px[a * f, b + 1] = px[a * f, b - 1] = 'k'
        return px, 'k'
    def d(sc, t):
        l = c.lu.l
        for g in list(c.glows):
            n = t - g['t']; q = 0 if g['gone'] is None else (t - g['gone']) / 10
            if q >= 1: c.glows.remove(g); continue
            px, edge = (pale, warm, dim_)[l - 1](g, t, n, q); px = rim(px, edge); m = t - g['hit'][0]
            if m < 11: a = 3.4 * math.cos(m * .75) * (1 - m / 11) * g['hit'][1]; px = {(x + round(a * max(0, -y) / 26), y): v for (x, y), v in px.items()}      # struck, it sways like a flame
            sc.put(Cell(px, True), g['x'], g['y'], shadow=False, z=-1)
            if q: continue
            if l == 1 and t % 9 == 0: c.lu.mote('drip', g['x'] + random.uniform(-6, 6), g['y'], 14 + 8 * random.random(), random.uniform(-.3, .3), .5, life=20)
            if l == 2 and t % 6 == 0: c.rise_('ember', g['x'] - 1, g['y'], 2, 1, 6, .6, 16)
    c.each.append(d)
def fight(c, o, g, side, dy=0, first=0):             # they fight what is left of him: up to it, back a little, and into it, again and again till it bursts
    l = c.lu.l; gap = 21 + (3 * (l - 1) if side * g['f'] < 0 else 0) + 5 * o.big; to = (g['x'] + side * gap, g['y'] + dy); o.call = None; o.speed = 2; o.way = to; on = lambda: g['gone'] is None and not o.hidden and g['hot'] != 9; ok = lambda: on() and o.stunned <= 0 and o.lift <= 0
    yield from wait(first)
    while on():
        if not ok() or math.dist((o.x, o.y), to) > 4.5: yield; continue
        o.held_ = True; o.dir = 'left' if side > 0 else 'right'
        for i in range(5):
            if ok(): o.x += side * .9; o.sq = 1 - .025 * (i + 1); o.lean = .03 * side * (i + 1); yield
        for i in range(3):
            if ok(): o.x -= side * 4; o.sq = 1.05; o.lean = -.16 * side; yield
        if ok():
            g['hit'] = (c.t, -side); x = g['x'] + side * 8; c.burst(FLY[l], x, g['y'] + 1, 9, 5, 1.7, 180 if side < 0 else 0, 120, lift=1.6, life=11, streak=3); o.sq = .92; yield; yield
        for i in range(5):
            if ok(): o.x += side * 1.5; o.sq = 1; o.lean *= .6; yield
        o.held_ = False; o.sq = 1
        for i in range(8):
            if on(): yield
    o.held_ = False; o.sq = 1; o.way = None
def crack(c, g, r=27, hollow=False, keep=False):     # a glow of 2 or 3 breaks: 2 petals of flame 3 black thorns, pink at the root. hollow: off himself, he stands clear in it
    l = c.lu.l; t0 = c.t; x, y = g['x'], g['y']; A, B, C, D = INKS[l]; mark(c, x, y, r * .7, l, 34); c.jolt = max(c.jolt, 3); s0 = random.randrange(90)
    g['gone'] = c.t; c.glows[:] = [q for q in c.glows if q is not g]
    for o in c.foes:
        if not o.hidden and abs(o.x - x) < max(37, r + 10) and abs(o.y - y) < 20: w = 1 if o.x >= x else -1; o.hit(3 * w, up=2.7, stun=30, spin=7 * w, scrap=False, vy=.5 * (1 if o.y > y + 6 else -1 if o.y < y - 6 else 0)); o.doom = 0 if o.big or keep else 13; c.burst(FLY[l], o.x, o.y + 1, 8, 5, 2.4, 0 if w > 0 else 180, 100, lift=1.5, life=12, streak=4)
    A9 = [-90 + (j - 4) * 34 + (noise2(j, s0) - .5) * 14 for j in range(9)]
    def d(sc, t):
        k = t - t0
        if k > 9: return
        q = k / 9; px = {}
        if l == 2:
            R = r * (.62, .86, 1, 1.04, 1.06, 1.06, 1.05, 1.04, 1.02, 1)[k]; hole = max(15 if hollow else 0, r * (q * 1.25 - .2))
            for a in range(-r - 6, r + 7):
                for b in range(-r - 4, 23):
                    v = b * (1.1 if b < 0 else 1.5); h = math.hypot(a, v); w = math.atan2(v, a) + h * .05 + .4 * q; e = R * (.6 + .4 * abs(math.cos(w * 3.5)) ** .7) * (.8 + .35 * soft(math.cos(w) * 9 + s0, math.sin(w) * 9, 6))
                    if h > e or h < hole * (.85 + .35 * soft(a, b, 2)) or (k > 3 and soft(a * .8, b * .8 + k, 5) < (q - .3) * 1.05): continue
                    m = h / e + q * .5; px[a, b] = A if m < .55 else B if m < .95 else C
            px = rim(px, 'w')
        else:
            for j, a in enumerate(A9):               # splinters of his own dark: the tips fly out, then each is eaten from its root
                ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); tip = (r + (8 if hollow else 5) + 5 * noise2(j, s0, 2)) * (.7, .9, 1, 1.03, 1.05, 1.07, 1.09, 1.1, 1.11, 1.12)[k]; root = (15 if hollow else 3) + max(0, k - 3) * (2.2 if hollow else 3.3); L_ = tip - root
                for u in range(round(L_ * 2)):
                    m = u / 2 / L_; h = (3.1 if hollow else 4.2) * (1 - m) ** .8 * min(1, .35 + m * 5); v = -h; bow = 3 * m * m * (1 if j % 2 else -1)
                    while v <= h: w = v + bow; X, Y = ca * (root + u / 2) - sa * w, sa * (root + u / 2) + ca * w; px[round(X), round(Y * .88)] = 'e' if (ca * v - sa * v < -h * .45) and h > .8 else 'n' if (ca * v - sa * v > h * .5) and h > 1.4 else 'p'; v += .4
            px = rim({p: v for p, v in px.items() if p[1] <= 15}, 'k')
        sc.put(Cell(px, True), x, y, lift=14, shadow=False, z=min(4, c.me.y - y - .8))
    c.each.append(d)
def way_(c, x0, y0, x1, y1):                         # the way he went: a torn ribbon of dying glow, bowed, thickest where he came out
    t0 = c.t; l = c.lu.l; A, B, C, D = INKS[l]; s0 = random.randrange(90); n = max(2, round(abs(x1 - x0)))
    def d(sc, t):
        k = (t - t0) / (13 if l == 1 else 7)
        if k >= 1: return
        px = {}
        for i in range(n + 1):
            u = i / n; h = (1 + 3.6 * u + l * .6 if l == 1 else .5 + 1.9 * u) * (1 - k * .75) * (.75 + .35 * math.sin(i * .37 + s0)) * min(1, u * 5); x = (x1 - x0) * u; m = -14 + (y1 - y0) * u + math.sin(u * 7 + s0) * 4.5 - math.sin(u * math.pi) * 6
            for j in range(-math.ceil(h), math.ceil(h) + 1):
                if abs(j) > h or soft(x * .5 + s0, j * 1.6, 4) < k * 1.15 - u * .3 + .1: continue
                v = abs(j) / max(1, h); px[round(x), round(m + j)] = (A if v < .4 else B if v < .75 else C) if l < 3 else 'e' if j < 0 else 'p'
        sc.put(Cell(low(rim(px, {1: 'b', 2: 'w', 3: 'k'}[l]), 1 + max(0, round(y1 - y0))), True), x0, y0, shadow=False, z=1)
    c.each.append(d)
OUT = P(sink=3, lean=.14, head=(1, 1), tilt=5, near=(-5, -13), far=(-2, -8), feet=((-7, 0), (5, 0)), **O)
def blink(c, x, y=None, leave=True, wind=5, face=None, boom=None, kill=None):   # out; three frames of nothing; on, elsewhere, and what lay on the way is struck
    me, lu = c.me, c.lu; y = me.y if y is None else y; lu.want = .4; yield from pose(c, Key(COIL, wind, how='both')); x0, y0 = me.x, me.y
    if leave: lay_glow(c)
    for q in lu.lamps: q.hide = True
    me.hidden = True; f = 1 if x >= x0 else -1; yield; way_(c, x0, y0, x, y); me.x, me.y = x, y; me.lastx, me.lasty = x, y; me.dir = face or ('right' if f > 0 else 'left'); yield
    for o in c.foes:
        k = (o.x - x0) / ((x - x0) or 1); w = -f if k > .4 else f      # thrown back from him, never into his lap
        if not o.hidden and .1 < k < .95 and abs(o.y - lerp(y0, y, k)) < 14 and o.stunned <= 6:
            if o is kill: o.hit(2.7 * w, up=2.7, cut=-20 * f, stun=30, spin=8 * w, scrap=False); o.doom = 11; c.burst(FLY[lu.l], o.x, o.y + 1, 9, 7, 2.4, 0 if w > 0 else 180, 90, lift=1.5, life=12, streak=4)
            elif leave and lu.l < 3: sting(c, o, .8 * w * (.4 if o.big else 1), up=1.8, cut=-20 * f, stun=20)
            else: o.hit(.8 * w * (.4 if o.big else 1), up=1.8, cut=-20 * f, stun=20, scrap=False); c.burst(FLY[lu.l], o.x, o.y + 1, 9, 5, 2, 0 if f > 0 else 180, 90, lift=1.5, life=12, streak=4)
    g = take(c); me.hidden = False
    for q in lu.lamps: q.hide = False; q.new = True; q.hist.clear()
    lu.ff = me.f; lu.want = 1; c.lit(x + 12 * f, y, 22, 3, {1: 'W', 2: 's', 3: 'e'}[lu.l]); c.dust(x, y, 5, -f); me.p = OUT
    if boom and g: boom(g)
    yield from pose(c, Key(OUT, 3))
def tap_blink(c, x, line=None, **k): keys.tap('light'); keys.say(line) if line else 0; keys.stick(1 if x > c.me.x else -1); yield from blink(c, x, **k); keys.stick()
def burst_at(c, g, r): L = Lamp(0); L.x, L.y, L.up = g['x'], g['y'], 20; burstlight(c, L, r); g['gone'] = c.t
def again(c, line=None, face='right'):                             # heavy: back through every glow he left, the last one first; each breaks off him as he comes on in it
    keys.tap('heavy'); keys.say(line) if line else 0; r = (24, 28, 29)[c.lu.l - 1]
    for i, g in enumerate([g for g in c.glows if g['gone'] is None][::-1]): yield from blink(c, g['x'], g['y'], leave=False, wind=5 if i == 0 else 3, face=face, boom=lambda g: burst_at(c, g, r) if c.lu.l == 1 else crack(c, g, r, True))
def bright(c, n, line=None, boom=None):                         # heavy held: they shine brighter with him, then all is dark at once, then all goes up
    keys.press('heavy', c.lu.l); keys.say(line) if line else 0; G = [g for g in c.glows if g['gone'] is None]
    for i in range(n):
        if i % (n // max(1, len(G))) == 3 and i // (n // max(1, len(G))) < len(G): j = i // (n // len(G)); G[-1 - j].update(hot=1, ripe=True); keys.stage(j + 1); c.lit(G[-1 - j]['x'], G[-1 - j]['y'], 18, 4, INKS[c.lu.l][1])
        w = math.sin(i * .3); k = min(1, i / 10); c.me.calm = False; c.lu.want = 1; c.me.p = P(sink=2 * k, lean=-.12 * k, head=(-k, 0), tilt=-8 * k, near=(8 + 2 * k, -14 - 8 * k + w), far=(4 - 6 * k, -14 - 9 * k - w), feet=((-5, 0), (5, 0)), **O); c.me.tremble = 1 if i > n - 8 else 0; yield
    c.me.tremble = 0; keys.let('heavy')
    for g in G: g['hot'] = 9
    for q in c.lu.lamps: q.lit = 0
    c.me.tint = DARK if c.lu.l == 1 else None; yield from pose(c, Key(OPEN, 5)); c.me.tint = None
    for q in c.lu.lamps: q.lit = 1
    if c.lu.l == 3: c.flash = 1
    if c.lu.l == 1: burst_at(c, G[0], 25)
    else:                                            # one after the other, 5 frames apart
        for i, g in enumerate(G[::-1]): c.go(after(5 * i, once(lambda g=g: crack(c, g, 32 - 3 * c.lu.l))))
    if boom: c.go(after(5 * len(G) - 4, once(boom)))
    yield from pose(c, Key(SHUT, 2, how='snap'), Key(SHUT, 4 + 4 * len(G)))
def gone(c, st):                                     # he is not there: one white slit that blinks, the grass parts where he goes and stands up again behind him
    me = c.me; W_ = []
    def d(sc, t):
        if st['on'] and (not W_ or math.dist(W_[-1][:2], (me.x, me.y)) > 2.6): W_.append((me.x, me.y, t))
        W_[:] = [q for q in W_ if t - q[2] < 26]; px = {}
        for i, (x, y, b) in enumerate(W_):           # blades pressed outward from the way he went
            v = max(0, 1 - (t - b) / 26); s1 = round(x * 3 + y)
            for a, r in ((-7, -1), (-4, 2), (4, -2), (7, 1), (0, 3)):
                if noise2(s1, a, 3) > .8: continue
                f = 1 if a > 0 else -1 if a < 0 else -me.f; X, Y = round(x + a + 2 * noise2(s1, a, 1)), round(y + r); h = 7 if abs(a) > 5 else 5
                for z in range(h * 2): px[X + round(f * v * z * z * .055), Y - round(z * .5 * (1 - .4 * v))] = 'n' if z < h * 1.3 else 'b' if v > .35 else 'g'
        sc.flat(Cell(px, True), 0, 0)
        if not st['on']: return
        sc.flat(Cell({(a, b): 'g' for a in range(-8, 9) for b in range(-3, 4) if (a / 8) ** 2 + (b / 2.7) ** 2 <= 1 - .3 * soft(a + t // 2, b, 4)}), me.x, me.y)
        k = (t - st['t']) % 30; f = me.f; h = 1 if k in (17, 20) else 0 if k in (18, 19) else 2; eye = {(u * f, -round(u * .3)): 'k' for u in range(-4, 5)}
        if h: eye = {(u * f, -round(u * .3) + v): 'W' for u in range(-4, 5) for v in range(-(h > 1 and -3 < u < 4), 1 + (h > 1 and -2 < u < 3))}
        sc.put(Cell(rim(eye) if h else eye, True), me.x + 4 * f, me.y, lift=20 + math.sin(t * .2), shadow=False, z=70)
    c.each.append(d)
def glide(c, pts, line=None, speed=2.1, follow=None, face=None, out=None):             # light held: they lose him; let go, he comes on in their midst
    me, lu = c.me, c.lu; keys.press('light'); keys.say(line) if line else 0; yield from pose(c, Key(COIL, 5, how='both')); lay_glow(c)
    st = dict(on=True, t=c.t); gone(c, st); lu.quiet = True; me.hidden = True
    if follow: follow(c.glows[-1])
    for x, y in pts: keys.stick((x > me.x + 3) - (x < me.x - 3), (y > me.y + 3) - (y < me.y - 3)); yield from me.go(x - me.x, y - me.y, speed=speed)
    keys.stick(); keys.let('light'); keys.say(out) if out else 0; st['on'] = False; take(c); me.hidden = False; me.dir = face or (me.dir if me.dir in ('left', 'right') else 'right'); me.lastx, me.lasty = me.x, me.y; lu.quiet = False
    for q in lu.lamps: q.lit = 1; q.new = True; q.hist.clear()
    lu.ff = me.f; me.p = SHUT; lu.want = 1; crack(c, dict(x=me.x, y=me.y, gone=c.t), 27 + 2 * lu.l, True) if lu.l > 1 else burstlight(c, _at(me), 24); yield from pose(c, Key(SHUT, 2, how='snap')); yield from pose(c, Key(SHUT, 8))
def _at(me): L = Lamp(0); L.x, L.y, L.up = me.x, me.y, 20; return L
def late_(c, x, y, g, side, dy=0, first=0): o = Mob(c, x, y); o.dir = 'left' if x > 80 else 'right'; c.go(fight(c, o, g, side, dy, first)); return o
def end_(c, n=14):                                   # what is left of his glows dies with the clip
    [g.update(gone=c.t) for g in c.glows if g['gone'] is None]; [setattr(o, 'doom', 3) for o in c.foes if not o.hidden and not o.doom]; yield from c.me.stand(n)
def c_light(level):
    S = {1: (50, 72), 2: (44, 62), 3: (38, 60)}[level]; c, me, lu = start(level, *S, seed=11); glows(c); a = Mob(c, *{1: (77, 72), 2: (75, 75), 3: (62, 79)}[level]); G = c.glows
    def go():
        yield from me.stand(6)
        if level == 1:
            yield from tap_blink(c, 94, 'light: out, and on again beyond them'); c.go(fight(c, a, G[-1], 1)); yield from rest_(c, 6); keys.say('they turn on what is left of him'); yield from me.stand(46)
            def follow(g): c.go(fight(c, a, g, -1)); late_(c, 172, 60, g, 1, -7); late_(c, 178, 86, g, 1, 11)
            yield from glide(c, ((92, 50), (130, 50), (142, 74), (120, 92), (94, 72)), 'held: only a slit. they lose him', speed=2.1, follow=follow, face='right', out='let go: he flares up where he shone')
        elif level == 2:
            yield from tap_blink(c, 106, 'light: out, and on again beyond them', y=86); c.go(fight(c, a, G[-1], 1)); yield from rest_(c, 6); keys.say('they turn on what is left of him'); yield from me.stand(34)
            def follow(g): late_(c, 176, 82, g, 1); late_(c, 80, 108, g, -1)
            yield from glide(c, ((128, 58), (96, 52), (74, 88), (106, 86)), 'held: only a slit. they lose him', speed=2.4, follow=follow, face='right', out='let go: he flares up where he shone')
        else:
            b = Mob(c, 104, 74); yield from tap_blink(c, 86, 'light: out, and on again beyond them', y=92); c.go(fight(c, a, G[-1], 1, 5)); yield from rest_(c, 5); yield from tap_blink(c, 128, y=60); c.go(fight(c, b, G[-1], 1, -5)); yield from rest_(c, 6); keys.say('they turn on what is left of him'); yield from me.stand(26)
            def follow(g): late_(c, 176, 62, g, 1)
            yield from glide(c, ((140, 86), (112, 94), (100, 66), (128, 60)), 'held: only a slit. they lose him', speed=2.6, follow=follow, face='right', out='let go: he flares up where he shone'); yield from rest_(c, 5); yield from tap_blink(c, 86, y=92, face='right', kill=b)
        yield from rest_(c, 6); yield from me.stand(5); yield from tap_blink(c, S[0], y=S[1], face='right', kill=a); yield from rest_(c, 6); yield from end_(c, 18)
    return whole(c, go())
def c_heavy(level):
    S = {1: (50, 72), 2: (44, 84), 3: (38, 60)}[level]; c, me, lu = start(level, *S, seed=12); glows(c); G = c.glows; a = Mob(c, *{1: (77, 72), 2: (74, 72), 3: (62, 79)}[level]); b = Mob(c, 112, 72) if level > 1 else a; F = 'right'
    def go():
        W = {1: ((94, 72),), 2: ((90, 58), (134, 84)), 3: ((78, 93), (110, 58), (134, 92))}[level]
        yield from me.stand(5)
        for i, (x, y) in enumerate(W):
            yield from tap_blink(c, x, 'light leaves his glow where he stood' if i == 0 else None, y=y)
            if i < 2: c.go(fight(c, (a, b)[i], G[-1], 1))
            yield from rest_(c, (6, 5, 3)[level - 1])
        yield from me.stand((44, 30, 14)[level - 1]); yield from again(c, 'heavy: back through every glow'); yield from rest_(c, 6); yield from me.stand((10, 8, 2)[level - 1])
        if level == 1: V = ((94, 72, None), (50, 72, 'right')); N = ((176, 60, 1, -7), (180, 86, 1, 11))
        elif level == 2: V = ((90, 58, None), (128, 82, None), (*S, 'right')); N = ((114, -8, 1, 0), (182, 82, 1, 0))
        else: V = ((70, 94, None), (130, 91, None), (104, 57, 'right'), (*S, 'right')); N = ((46, 106, -1, 0), (182, 90, 1, 0), (182, 58, 1, 0))
        keys.say(('light again: a new glow', 'light again: two new glows', 'light again: three new glows')[level - 1])
        for i, (x, y, f) in enumerate(V):
            yield from tap_blink(c, x, y=y, face=f)
            if level == 1:
                if i: [late_(c, u, v, G[-1], s_, dy) for u, v, s_, dy in N]
            elif i: u, v, s_, dy = N[i - 1]; late_(c, u, v, G[-1], s_, dy)
            yield from rest_(c, (4, 4, 2)[level - 1])
        if level == 1: yield from me.stand(16)
        yield from bright(c, (18, 24, 24)[level - 1], ('heavy held: his glow bursts far off', 'heavy held: both glows burst', 'heavy held: all three burst')[level - 1]); yield from rest_(c, 6); yield from end_(c, (16, 14, 14)[level - 1])
    return whole(c, go())
# the banger, and one whole fight a set
def a_big(level):
    c, me, lu = start(level, 30, 72, seed=14); L = lu.main; g = Mob(c, 104, 72, True); a = Mob(c, 164, 88)
    def go():
        g.nears(38, .5); yield from me.stand(8); yield from call(c, L, 110, 'the big one turns its back for the lamp'); c.go(bob(c, L)); g.lured(L); st = teeth(c, L, 1); c.go(crowd(c, L, st)); yield from rest(c, 5); a.lured(L); yield from me.stand(26)
        yield from snap(c, L, st, 1, 1, 'heavy: too big to swallow, the bite holds it'); yield from rest(c, 6); keys.press('heavy', 2); keys.say('heavy held: the light goes into it'); q = [Mob(c, 172, 58), Mob(c, 174, 90), Mob(c, 6, 90)]; q[-1].dir = 'right'
        yield from both(pose(c, Key(OPEN, 6, how='both'), Key(CALL, 4, 1, 'snap'), flare=1), after(5, into(c, L, g))); keys.stage(1); keys.say('now the small ones beat it down')
        for o in q: o.speed = 2.2
        yield from both(host(c, L, g, 4, q), hands(c, 44)); keys.stage(2); keys.let('heavy'); let_out(c, L, g); g.stunned = 0; g.wreck(2.2, 16); c.thud(g.x, g.y, 1.4)
        for o in q: w = 1 if o.x > me.x + 40 else -1; o.hit(3 if o.x > g.x else -1.2, up=2.6, scrap=False, stun=30); o.doom = 15
        yield from both(back(c, L, 10), pose(c, Key(CALL, 9), flare=0)); yield from rest(c); yield from me.stand(14)
    return whole(c, go())
def b_big(level):
    c, me, lu = start(level, 46, 72, seed=15); sea(c); g = Mob(c, 146, 72, True); on = dict(n=0, hit=-9); coat(c, on)
    def go():
        yield from me.stand(6); yield from stroke(c, 'low', 31, line='he lays the dust where it must walk'); lay(c, me.x + 32); g.nears(30, .7); yield from rest(c, 3); yield from stroke(c, 'over', 31); lay(c, me.x + 54); yield from rest(c, 5)
        keys.say('each heavy step burns its own feet'); g.speed = 1.1; yield from me.stand(40); lose(g); yield from stroke(c, 'low', 31); lay(c, me.x + 30); yield from rest(c, 3); yield from stroke(c, 'round', 31); lay(c, me.x - 24); lay(c, me.x + 34, 86); yield from draw_in(c, on, 2, 12); keys.say('held: it strikes the coat and is thrown off'); g.stunned = 0; g.nears(12, 1.9)
        yield from both(guard(c, on, 28), hands(c, 28)); keys.let('heavy'); on['n'] = 0; lose(g); lay(c, g.x - 10); c.banks[-1]['t'] -= 9; yield from slap(c, 'and heavy on what is left'); yield from wait(1); g.stunned = 0; g.wreck(2, 16); yield from rest(c); yield from me.stand(14)
    return whole(c, go())
def c_big(level):
    c, me, lu = start(level, 124, 62, seed=16, dir='left'); glows(c); G = c.glows; g = Mob(c, 78, 66, True); g.dir = 'right'
    def go():
        g.nears(34, .6); yield from me.stand(14); yield from tap_blink(c, 60, 'light: through it, his glow stays behind', y=76); lose(g); g.stunned = 6; c.go(fight(c, g, G[-1], -1, 2)); yield from rest_(c, 6); keys.say('it strikes where he last shone'); yield from me.stand(48)
        yield from tap_blink(c, 149, 'and he is through its back again', y=95, face='left'); yield from rest_(c, 6); yield from me.stand(8)
        yield from bright(c, 26, 'heavy held: both glows burst on it', boom=lambda: (g.wreck(2.1, 16), c.thud(g.x, g.y, 1.4))); yield from rest_(c, 6); yield from tap_blink(c, 124, y=62, face='left'); yield from rest_(c, 6); yield from end_(c, 16)
    return whole(c, go())
def a_fight(level):
    c, me, lu = start(level, 50, 72, seed=17); X, Y, Z = lu.lamps; M = lambda x, y, big=False: Mob(c, x, y, big); a, b = M(136, 72), M(166, 58)
    def go():
        yield from me.stand(4); a.nears(30, .7); keys.stick(1); yield from me.go(8, speed=1.8); keys.stick(); yield from call(c, Z, 126, 'the lamp goes ahead, they turn to it'); c.go(bob(c, Z)); a.lured(Z); b.lured(Z); st = teeth(c, Z, 1); c.go(crowd(c, Z, st)); yield from rest(c, 4); yield from me.stand(10); d = M(8, 74); d.dir = 'right'; d.nears(18, 1.5); yield from snap(c, Z, st, 1, 99, 'heavy: it shuts'); c.go(back(c, Z, 8)); yield from rest(c, 3)
        yield from me.struck(1); keys.say('he is hit, and leaps clear'); lu.free(); lu.want = 0; d.way = None; yield from me.dash(62); me.dir = 'left'; g, e = M(4, 58, True), M(-4, 94); g.dir = e.dir = 'right'; g.way, e.way = (36, 64), (40, 92); g.speed = 1.7; e.speed = 2.2; d.way = (64, 72); d.speed = 1.2
        keys.press('heavy', 3); keys.say('heavy held: a light in the small one'); yield from both(pose(c, Key(OPEN, 5, how='both'), Key(CALL, 4, 1, 'snap'), flare=1), after(4, into(c, Z, d))); keys.stage(1); keys.say('and the others fall on it'); g.speed = e.speed = 2; g.way, e.way = (lambda: (d.x - 23, d.y - 9)), (lambda: (d.x - 18, d.y + 14)); yield from both(host(c, Z, d, 2, [g, e]), hands(c, 28)); keys.stage(3); keys.let('heavy'); let_out(c, Z, d); c.go(bob(c, Z)); g.stunned = min(g.stunned, 3); g.lured(Z); e.lured(Z)
        st = teeth(c, Z, -1); c.go(crowd(c, Z, st)); yield from rest(c, 3); yield from me.stand(8); st['n'] = 3; st['x'], st['y'] = min(50, Z.x), 73; yield from snap(c, Z, st, -1, 99, 'heavy tapped: it shuts on the rest'); [o.wreck(2, 14 if o.big else 6) for o in c.foes if not o.hidden and not o.doom]; yield from both(rest(c, 5), back(c, Z, 7))
        keys.stick(-1); yield from me.go(50 - me.x, run=True, speed=3.4); keys.stick(); me.dir = 'right'; yield from me.stand(15)
    return whole(c, go())
def b_fight(level):
    c, me, lu = start(level, 44, 74, seed=18); sea(c); on = dict(n=0, hit=-9); coat(c, on); M = lambda x, y, big=False: Mob(c, x, y, big); a, b = M(130, 74), M(168, 60)
    def go():
        yield from me.stand(4); a.way, b.way = (96, 88), (122, 60); a.speed = b.speed = 1.1; keys.stick(1); yield from me.go(10); keys.stick(); c.home_ = (me.x, 74, 'right'); yield from stroke(c, 'low', 33, line='strokes strike, and leave their dust'); lay(c, me.x + 32); yield from rest(c, 2); yield from stroke(c, 'over', 33); lay(c, me.x + 58); lay(c, me.x + 82, 72); yield from rest(c, 4); yield from slap(c, 'heavy: the wave runs through them'); yield from rest(c, 4); yield from me.stand(5)
        keys.say('his leap'); yield from me.dash(52); me.dir = 'left'; g, d, e = M(10, 72, True), M(6, 90), M(172, 62); g.dir = d.dir = 'right'; g.nears(40, 1); d.nears(30, 1.2); e.nears(30, .8); c.home_ = (me.x, 74, 'left'); yield from me.stand(2); yield from stroke(c, 'round', 33, line='nobody there: only dust, for later'); lay(c, me.x + 28); lay(c, me.x - 28, 86); lay(c, me.x - 30, 62); yield from rest(c, 3)
        yield from draw_in(c, on, 3, 10); keys.say('heavy held: the coat throws who comes'); g.nears(12, 2.2); d.nears(12, 2.2); e.nears(12, 2.4); yield from both(guard(c, on, 34), hands(c, 34)); keys.let('heavy'); on['n'] = 0; lose(g); L = lu.main; yield from slap(c, 'let go into one last blow'); burstlight(c, L, 34); yield from wait(1); [o.wreck(2, 14) for o in c.foes if not o.hidden and o.big]; yield from rest(c, 5); c.home_ = (44, 74, 'right'); keys.stick(-1); yield from me.go(44 - me.x, run=True, speed=3.6); keys.stick(); me.dir = 'right'; yield from me.stand(15)
    return whole(c, go())
def c_fight(level):
    S = (38, 60); c, me, lu = start(level, *S, seed=19); glows(c); G = c.glows; a, b = Mob(c, 62, 78), Mob(c, 104, 74)
    def go():
        yield from me.stand(6); yield from tap_blink(c, 84, 'out, through them, on again', y=92); c.go(fight(c, a, G[-1], 1)); yield from rest_(c, 3); yield from tap_blink(c, 126, y=58, face='right'); c.go(fight(c, b, G[-1], 1)); yield from rest_(c, 3); yield from me.stand(11)
        g = Mob(c, 196, 62, True); g.way = lambda: (me.x + 24, me.y + 1) if me.x < 60 else (150, 70); g.speed = 3; yield from again(c, 'heavy: back through his glows'); yield from rest_(c, 3); keys.say('it finds him once'); g.speed = 4.4
        for i in range(24):
            if g.x < me.x + 28: break
            yield
        yield from both(me.struck(), once(lambda: c.thud(g.x - 10, g.y, .8))); lose(g); lu.free(); yield from me.dash(74); me.dir = 'right'
        def follow(q): c.go(fight(c, g, q, -1, 1)); d = Mob(c, 178, 76); d.way = (118, 80); d.speed = 2.2
        yield from glide(c, ((132, 72), (142, 92)), 'light held: only a slit, and then', speed=2.8, follow=follow, face='left'); yield from tap_blink(c, 60, y=94, face='right'); late_(c, 122, 108, G[-1], -1); yield from rest_(c, 2); yield from tap_blink(c, S[0], y=S[1], face='right'); late_(c, 88, 108, G[-1], 1); yield from rest_(c, 2)
        yield from bright(c, 18, 'heavy held: all of them, one by one', boom=lambda: [o.wreck(2, 14) for o in c.foes if not o.hidden and o.big]); yield from rest_(c, 4); yield from end_(c, 14)
    return whole(c, go())
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, b_light=b_light, b_heavy=b_heavy, c_light=c_light, c_heavy=c_heavy, a_big=a_big, b_big=b_big, c_big=c_big, a_fight=a_fight, b_fight=b_fight, c_fight=c_fight); LEVELS = {f'{k}_big': (2,) for k in 'abc'} | {f'{k}_fight': (3,) for k in 'abc'}
