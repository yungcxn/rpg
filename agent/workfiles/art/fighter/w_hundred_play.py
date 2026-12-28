# w_hundred_play.py: what the fights of The Hundred share: the stage with him and his fire on it, foes that circle, hop back, fold round a fist and
# break up, his own blows (straight(..): one light with a fist of coal), the ground of a great blow
from w_hundred_look import *
def start(level, x, y, seed, cool=60): random.seed(seed); c = Air(seed=seed); fire = Fire(c); marks = Prints(c, cool); w = Worn(c, x, y, level); c.lamp['him'] = lambda: (w.me.x, w.me.y - 10, 40); return c, w, w.me, fire, marks
def later(c, n, fn): c.scripts.append(wait(n, fn))
def prowl(c, f, dx, dy, r=5, speed=.8):              # it keeps its place round him, never still
    q = random.uniform(0, 9); f.speed = speed; f.way = lambda: (min(W - 12, max(12, c.me.x + dx + r * math.sin(c.t / 6 + q))), min(H - 5, max(27, c.me.y + dy + r * .6 * math.cos(c.t / 8 + q * 2)))); return f
def scare(c, x, y=80, r=60, but=(), v=1.8):          # who is near a great thing hops back from it, facing it
    for f in alive(c):
        if f not in but and f.stunned <= 0 and math.dist((f.x, f.y), (x, y)) < r and f.lift <= 0 and not f.grip: w = 1 if f.x > x else -1; f.vx, f.vy = w * v * (.5 if f.big else 1), (.5 if f.y > y else -.5); f.vu = 0 if f.big else 1.9; f.lift += 0 if f.big else .1; f.stunned = 8; f.dir = 'left' if w > 0 else 'right'
def gone(f, power=1.6, n=9):                         # a struck foe breaks up where it lies, its pieces do not stay
    k = len(f.c.pieces); f.wreck(power, n)
    for p in f.c.pieces[k:]: p.rest = min(p.rest, 8)
def struck(c, f, vx, up=2.2, vy=0, stun=40, burn=True, i=0, scrap=True): f.hit(vx, vy, up, stun, scrap=scrap); fold(c, f, 1 if vx >= 0 else -1); f.z = 900; f.over.append(burnt(-3 + i % 3, -8 - (i * 5 % 9 if f.big else 0), c.t, c)) if burn and len(f.over) < 3 else None
def dies(c, f, n=16, power=1.6): later(c, n, lambda: gone(f, power))
def swing(near_): return (P['cross'].but(lean=.42, sink=0), 'n') if near_ else (P['jab'].but(lean=.3, sink=0), 'f')
def straight(w, fire, f=None, S=10, near_=True, wind=5, n=4, to=None, then=None, go=5, key='light', S0=4.5, tail=2.0, hold=3, reach=None, **k):       # drawn back, the coal gathers on his fist, thrown: it lands on the foe's near side
    me, c, s = w.me, w.c, w.me.f; keys.tap(key) if key else None; w.load(wind + 1, min(8, S * .7)); me.gust = (-.4 * s, .3); yield from me.play(Key(P['wind'].but(near=(-8, -10), far=(8, -9), sink=1, lean=-.2) if near_ else P['wind'].but(near=(6, -8), far=(-6, -10), sink=1, lean=-.15), wind, -2, how='both')); yield
    x, y = me.x + 15 * s, me.y - 9; X, Y = to or (f.x - s * (S + f.w * .7), f.y - 9 - f.lift); p, sm = swing(near_); fire.throw((x, y) if (X - x) * s > 9 else (me.x + 6 * s, y), (X, Y), S0, S, n, 2, 6, then, f=s, tail=tail, **({'ang': 0} if (X - x) * s < 14 else {}) | k); me.gust = (.8 * s, .6); yield from me.play(Key(p, 2, go, how='into', smear=sm)); yield from me.keep(hold)
class Pits:                                          # b's last: a round hole with the four knuckles of the fist deep in it, its cracks burn outward
    def __init__(s, c, x, y, r=30, seed=3, life=None): s.life = life; s.c, s.x, s.y, s.r, s.seed, s.t0 = c, x, y, r, seed, c.t; c.back.insert(0, s.draw)
    def draw(s, a, t):
        k = min(1, (t - s.t0 + 1) / 3); hot = max(.5, 1 - (t - s.t0) / 80); x, y, r, lit = s.x, s.y, s.r * (.6 + .4 * k), s.c.lit; g = random.Random(s.seed)
        if s.life and t - s.t0 > s.life:             # a small one heals: singed grass, the four pits
            v = min(1, (t - s.t0 - s.life) / 14); m = np.hypot(XX - x, (YY - y) * 2) / r + .5 * (noise(XX / 4, YY / 2, s.seed) - .5) < 1.05; 
            if v < 1: ground.crater(a, x, y, r * (1 - .5 * v), s.seed, sq=2.0, k=1 - v)
            a[m & (noise(XX / 3, YY / 1.6, s.seed + 1) < .3 + .3 * v) & (a == NUM['l'])] = NUM['g']; small_print(a, lit, x, y - 1, 1, -.1, t); return
        for i, A in enumerate((-158, -36, -9, 22, 151) if r > 24 else (-30, 12, 160)):
            l = r * (.62, .34, .7, .42, .3)[i] * k; c, q = math.cos(math.radians(A)), math.sin(math.radians(A)); p = jag(x + c * r * .9, y + q * r * .46, x + c * (r + l), y + q * (r + l) * .5, .45, s.seed + i, 5); n = len(p)
            for j in range(n - 1): trace(a, p[j:j + 2], 'k', 2 if j < n / 2 else 1)
            for j in range(max(1, round((n - 1) * .75 * hot))): trace(a, p[j:j + 2], 'r' if (j + t // 8) % 4 else 's', 1, lit)
        ground.crater(a, x, y, r, s.seed, sq=2.0, k=k)
        for i, (u, v0, v1, w0, z) in enumerate(((-.66, -.30, .30, .10, -.05), (-.24, -.62, .66, .13, -.02), (.20, -.66, .56, .125, .03), (.60, -.36, .22, .09, .06))):       # where a knuckle went in: a long slot with square ends, deep at the back, its front wall in the light
            Q = lambda e: [(x + (u - w0 - e) * r, y + v0 * r * .5 + r * .05), (x + (u + w0 * .5) * r, y + (v0 - e) * r * .5), (x + (u + w0 + e) * r, y + v0 * r * .5 + r * .08), (x + (u + w0 + z + e) * r, y + (v1 - .1) * r * .5), (x + (u + z) * r, y + (v1 + e) * r * .5), (x + (u - w0 + z - e) * r, y + (v1 - .06) * r * .5)]
            m = ground.poly(Q(0)); a[ground.poly(Q(.035)) & (XX < x + u * r) & (noise(YY / 3, XX * 0, i) > .5)] = NUM['b']; a[m] = NUM['k']; wall = m & ~np.roll(m, -max(2, round(r * .07)), 0); a[wall] = NUM['w']; a[m & ~np.roll(m, -1, 0)] = NUM['u']; e = m & ~wall & (noise(XX / 2.5, YY / 2 + t * .08, i) < .62 * hot); a[e] = NUM['r']; a[e & (noise(XX / 1.7, YY / 1.7 + t * .1, i + 9) > .62)] = NUM['s']; lit |= e
