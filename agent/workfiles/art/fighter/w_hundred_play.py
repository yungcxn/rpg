# w_hundred_play.py: what the fights of The Hundred share: the stage with him and his fire on it, foes that circle, hop back, fold round a fist and
# break up, his own blows (straight(..): one light with a fist of coal), the ground of a great blow
from w_hundred_look import *
def start(level, x, y, seed, cool=60): random.seed(seed); c = Air(seed=seed); c.turf = clods(c); fire = Fire(c); marks = Prints(c); w = Worn(c, x, y, level); c.lamp['him'] = lambda: (w.me.x, w.me.y - 10, 40); return c, w, w.me, fire, marks
def clods(c):                                        # turf thrown up: torn bits with grass on one side in two sizes; they fall, lie a moment and are gone
    B = ({(0, 0): 'l', (1, 0): 'g', (2, 0): 'g', (0, 1): 'n', (1, 1): 'n', (2, 1): 'k'}, {(0, 0): 'g', (1, 0): 'l', (0, 1): 'k', (1, 1): 'n'}, {(0, 0): 'g', (1, 1): 'g'})
    def turf(x, y, n=8, power=2.6, way=None, *_):
        Q = [(math.radians(random.uniform(*((25, 155) if not way else (way - 40, way + 40)))), random.uniform(.55, 1.15) * power, random.uniform(-3, 3), random.choice((0, 0, 1, 1, 2))) for _ in range(round(n * .9) + 1)]; land = y + 1
        def g(a, k):
            for A, v, d, b in Q:
                u = v * math.sin(A) * k - .19 * k * k; T = v * math.sin(A) / .19; kk = min(k, T); X, Y = x + v * math.cos(A) * kk * .9, land + d - max(0, u)
                if k > T + 9: continue
                [dot(a, X + p, Y + q, col) for (p, q), col in B[b].items() if k < T + 5 or (p + q) % 2]
        c.lay(g, round(power * 1.2 / .19) + 12)
    return turf
def later(c, n, fn): c.scripts.append(wait(n, fn))
def prowl(c, f, dx, dy, r=5, speed=.8):              # it keeps its place round him, never still
    q = random.uniform(0, 9); f.speed = speed; f.way = lambda: (min(W - 12, max(12, c.me.x + dx + r * math.sin(c.t / 6 + q))), min(H - 5, max(27, c.me.y + dy + r * .6 * math.cos(c.t / 8 + q * 2)))); return f
def scare(c, x, y=80, r=60, but=(), v=1.8):          # who is near a great thing hops back from it, facing it
    for f in alive(c):
        if f not in but and f.stunned <= 0 and math.dist((f.x, f.y), (x, y)) < r and f.lift <= 0 and not f.grip: w = 1 if f.x > x else -1; f.vx, f.vy = w * v * (.5 if f.big else 1), (.5 if f.y > y else -.5); f.vu = 0 if f.big else 1.9; f.lift += 0 if f.big else .1; f.stunned = 8; f.dir = 'left' if w > 0 else 'right'
def gone(f, power=1.6, n=9):                         # a struck foe breaks up where it lies, its pieces do not stay
    k = len(f.c.pieces); f.wreck(power, n)
    for p in f.c.pieces[k:]: p.rest = min(p.rest, 8)
def embers(c, f, n=5): c.burst('ember', f.x, f.y + 1, f.high + f.lift, n, 2.0, 0, 360, lift=1.3, life=16)
def struck(c, f, vx, up=2.2, vy=0, stun=40, burn=True, i=0): f.hit(vx, vy, up, stun, scrap=False); embers(c, f); fold(c, f, 1 if vx >= 0 else -1); f.z = 900; f.over.append(burnt(-3 + i % 3, -8 - (i * 5 % 9 if f.big else 0), c.t, c)) if burn and len(f.over) < 3 else None
def dies(c, f, n=16, power=1.6): later(c, n, lambda: gone(f, power))
def swing(near_): return (P['cross'].but(lean=.42, sink=0), 'n') if near_ else (P['jab'].but(lean=.3, sink=0), 'f')
def straight(w, fire, f=None, S=10, near_=True, wind=5, n=4, to=None, then=None, go=5, key='light', S0=4.5, tail=2.0, hold=3, reach=None, **k):       # drawn back, the coal gathers on his fist, thrown: it lands on the foe's near side
    me, c, s = w.me, w.c, w.me.f; keys.tap(key) if key else None; w.load(wind + 1, min(8, S * .7)); me.gust = (-.4 * s, .3); yield from me.play(Key(P['wind'].but(near=(-8, -10), far=(8, -9), sink=1, lean=-.2) if near_ else P['wind'].but(near=(6, -8), far=(-6, -10), sink=1, lean=-.15), wind, -2, how='both')); yield
    x, y = me.x + 15 * s, me.y - 9; X, Y = to or (f.x - s * (S + f.w * .7), f.y - 9 - f.lift); p, sm = swing(near_); fire.throw((x, y) if (X - x) * s > 9 else (me.x + 6 * s, y), (X, Y), S0, S, n, 2, 6, then, f=s, tail=tail, **({'ang': 0} if (X - x) * s < 14 else {}) | k); me.gust = (.8 * s, .6); yield from me.play(Key(p, 2, go, how='into', smear=sm)); yield from me.keep(hold)
class Pit:                                           # a small hole that heals: broken turf, then singed grass, then nothing
    def __init__(s, c, x, y, r=17, seed=3, life=22): s.c, s.x, s.y, s.r, s.seed, s.life, s.t0 = c, x, y, r, seed, life, c.t; c.back.insert(0, s.draw)
    def draw(s, a, t):
        k = t - s.t0; v = (k - s.life) / 16
        if v >= 1: s.c.back.remove(s.draw); return
        if v > 0:
            m = np.hypot(XX - s.x, (YY - s.y) * 2.2) / s.r + .5 * (noise(XX / 4, YY / 2, s.seed) - .5) < 1.05 - .5 * v; a[m & (noise(XX / 2.4, YY / 1.6, s.seed + 1) > .2 + .6 * v) & (a == NUM['l'])] = NUM['g']
            if v < .6: ground.crater(a, s.x, s.y, s.r * (1 - v), s.seed, sq=2.2, k=1 - v)
        else: ground.crater(a, s.x, s.y, s.r, s.seed, sq=2.2, k=min(1, (k + 1) / 3), lit=None)
class Ring:                                          # the print of the great fist: four deep knuckles ahead, the thumb at the side, the ball of the hand behind; whole grass between them, where he lies
    AT = ((-.74, .50, 6.8), (-.26, .92, 8.4), (.28, .96, 8.6), (.78, .56, 7.0), (-1.02, -.22, 5.2), (-.46, -.92, 6.4), (.34, -1.0, 7.4), (.98, -.36, 5.0))
    def __init__(s, c, x, y, r=36, seed=3): s.c, s.x, s.y, s.r, s.seed, s.t0 = c, x, y, r, seed, c.t; c.back.insert(0, s.draw)
    def draw(s, a, t):
        k = min(1, (t - s.t0 + 1) / 3); hot = max(0, 1 - (t - s.t0) / 46); g = random.Random(s.seed); d = np.hypot((XX - s.x) / s.r, (YY - s.y) / (s.r * .42)); bent = (np.abs(d - 1) < .32 * k + .3 * (noise(XX / 3.5, YY / 1.8, s.seed) - .5)) & (a == NUM['l']); a[bent] = NUM['g']
        for i, (u, v, w) in enumerate(s.AT):
            X, Y = s.x + u * s.r, s.y + v * s.r * .42; w = w * k; q = g.uniform(-.8, .8); P = [(X - w, Y - w * .12 + q), (X - w * .62, Y - w * .46), (X + w * .66, Y - w * .5 + q), (X + w, Y), (X + w * .7, Y + w * .5), (X - w * .6, Y + w * .48 + q)]; m = ground.poly(P); rim = ground.grow(ground.grow(m)) & ~m; a[rim & (hash_(XX.astype(int) // 2, YY.astype(int), i) > .25)] = NUM['g']
            a[m] = NUM['n']; dark = m & (np.roll(m, 1, 0) & np.roll(m, 2, 0)) ; top = m & ~(np.roll(m, max(2, round(w * .3)), 0)); a[top] = NUM['k']; wall = m & ~np.roll(m, -max(1, round(w * .26)), 0); a[wall] = NUM['b']; lip = np.roll(m, 1, 0) & ~m; a[lip & (hash_(XX.astype(int) // 3, 1, i) > .3)] = NUM['g']; up = np.roll(m, -1, 0) & ~m; a[up] = NUM['g']
            if hot > .05: e = m & ~top & ~wall & (noise(XX / 2.4, YY / 1.6 + t * .06, i) < .75 * hot); a[e] = NUM['r']; a[e & (noise(XX / 1.8, YY / 1.8 + t * .1, i + 9) < .45 * hot)] = NUM['s']; s.c.lit |= e
        [sod(a, s.x + u * s.r, s.y + v * s.r * .42, r, f, i) for i, (u, v, r, f) in enumerate(((-1.22, .42, 4.6, -1), (1.2, .5, 5.4, 1), (1.3, -.5, 4, 1), (-.02, 1.42, 4.4, 1))) if k == 1]
def rim_light(me, tones='so'):                       # the fire before him on his edge: cloth and hide, not the face
    def g(s):
        m = s._m; q = m.px; hx, hy = m.head[0], m.head[1]
        return {(x, y): tones[y % 3 == 0] for (x, y), v in q.items() if v not in 'kW' and q.get((x + 1, y), 'k') == 'k' and (x + 2, y) not in q and not (abs(x - hx) < 8 and hy - 2 < y < hy + 6)}
    me.over = [g] if tones else []
