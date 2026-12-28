# w_crack_clips.py: Cracked Air in motion. look: his three levels on one field, each at rest with what lives round him, then one light each
from w_crack_plate import *
from w_crack_play import *
MOTH = (('oo...oo', 'ossksso', '.oskso.', '.ro.or.'), ('.oo.oo.', '.oskso.', '..oko..', '..r.r..'), ('...oo..', '..kso..', '..kso..', '...r...'), ('.oo.oo.', '.oskso.', '..oko..', '..r.r..'))
def moth(a, c, x, y, t, cut=None):                   # a butterfly, 7 px: its wings beat; cut: (x, y, x, y) of its halves, each falls its own way
    for j, row in enumerate(MOTH[0 if cut else t // 2 % 4]):
        for i, l in enumerate(row):
            if l == '.' or cut and i == 3: continue
            X, Y = (x, y) if not cut else cut[:2] if i < 3 else cut[2:]; X, Y = round(X) + i - 3, round(Y) + j - 2
            if 0 <= X < W and 0 <= Y < H: a[Y, X] = NUM[l]; c.lit[Y, X] = True
class Knuckles(Glass):                               # the look: 1 a hairline runs over the tape now and then; 2 a third splinter on each fist
    def hand(s, at, ang, which, man):
        out = super().hand(at, ang, which, man); t = s.c.t if s.c else 0; x, y = math.floor(at[0]), math.floor(at[1])
        if s.level == 1 and which: k = t % 26; out.update({(x + 1 + i, y - 3 + i): 'W' for i in range(-1, 4) if 0 <= k - i - 2 < 6}); out.update({(x + 2 + d, y - 1 + e): 'W' for d, e in N4} if k in (7, 8) else {})
        return out
JAG = ((-17, -9), (-8, -7), (0, -6), (22, 1), (4, 4), (-5, 6), (-13, 5), (-10, 0))      # look 2: the plate his blow tears out of the air
CHIP = (((-8, -3), (3, -5), (9, 1), (-2, 4)), ((-6, 3), (-3, -5), (8, 0)), ((-5, -2), (6, -3), (1, 4)))
LOOSE = ((0, 16, -13, .34, 0, ((-4, 1), (1, -9), (4, 0), (0, 5))), (0, 21, -4, .22, 1, ((-4, -4), (3, -6), (4, 1), (-1, 9))), (0, 13, -1, .15, 0, ((-3, -2), (2, -4), (1, 5))), (1, -15, -10, .26, 1, ((-3, -7), (3, -3), (2, 5), (-3, 2))), (1, -19, -1, .17, 0, ((-3, 1), (2, -5), (3, 3))))      # look 3: loose glass before each fist (which, its place at rest, how late it follows, night in it)
def look():
    c = Air(seed=5); hatch = scene.stage.SHEET.crop((32, 0, 48, 16)).convert('RGBA'); [c.sc.ground.paste(hatch, q, hatch) for q in ((32, 32), (48, 32), (48, 16), (32, 96), (64, 96), (80, 80), (144, 48), (160, 64), (176, 48), (144, 80), (128, 32), (176, 80), (160, 16))]
    A, B, C = (Lad(c, x, y, l, Knuckles(l)) for x, y, l in ((16, 50, 1), (28, 100, 2), (120, 74, 3))); bits = Bits(c)
    for m in (A, B, C): m.gear.c = c
    T1, T2, T3 = 13, 49, 88; far_ = Field([(A.x + 29, A.y - 10)], 4, 130, 6); web_ = Panes(c, far_); web_.lean = 4; at_ = NS(h1=999, h2=999, h3=999, c1=(0, 0), c2=(0, 0))
    def one(a, t):                                   # a butterfly round the place of his fist, into the crack, in two; later another one sits down before him
        u = t - 37; X, Y = A.x + 30, A.y - 14
        if u < 0: z = min(1, -u / 12); moth(a, c, X + math.sin(t * .23) * 9 * z + (6 * z), Y - 11 * z + math.sin(t * .41) * 4 * z, t)
        elif u < 70: moth(a, c, 0, 0, t, (X - 1 - min(u, 16) * .55, min(A.y + 1, Y + u * .3 + u * u * .06), X + 1 + min(u, 20) * .5, min(A.y + 4, Y + u * .2 + u * u * .035)))
        if u == 0: bits.spray(X, Y, A.y, 5, 0, 300, 1.2, .8, 0)
        if t >= 98: z = 1 - ease((t - 98) / 34); moth(a, c, A.x + 17 + 44 * z + math.sin(t * .2) * 5 * z, A.y - 3 - 30 * z + math.sin(t * .37) * 4 * z, t if z > .02 or t % 24 < 6 else 4)
    def two(a, t):                                   # the plate flies, point ahead, turns over once, stands in the turf and shivers
        k = t - at_.h2; x, y = at_.c2
        if k < 0: return
        n = 10; z = 1 - (1 - min(1, (k + 1) / n)) ** 1.6; X1, Y1 = x + 46, B.y - 9; up = math.sin(min(1, z) * math.pi) * 9; X, Y = x + 10 + (X1 - x - 10) * z, y + (Y1 - y) * z ** 2 - up; j = k - n; snap = a.copy()
        if k < n + 6: q = max(0, (k - n) / 6); [splinters(a, c, [(x + 6 + (X - x - 20) * f - 8 * q, y + d + (Y - y) * f, l * (1 - q), .08 + d * .02)]) for f, d, l in ((.2, -6, 6), (.45, 5, 9), (.7, -2, 7), (.05, 3, 4)) if k > f * 6]
        for i, p in enumerate(CHIP):
            m = k - 1 - i
            if 0 <= m < 13: d = 1 - (1 - (m + 1) / 13) ** 1.5; shard(a, c, moved(p, x + 8, y), snap, (34 + 9 * i) * d, (-9, 8, -2)[i] * d + (B.y - y) * d ** 4 * .8, m * (.5, -.4, .7)[i], 1 - .5 * d, max(.35, abs(math.cos(m * .5))), deep=1, band=None, face=(SKY, CLEAR, SKY)[i])
        turn_ = 1.05 * z ** 2 + (math.exp(-j / 3) * math.sin(j * 2.3) * .16 if j > 0 else 0); size = min(1, .55 + k * .25); m = 1 if t < 146 else 1
        M = shard(a, c, moved(JAG, X, Y), snap, 0, 0, turn_, size, max(.3, abs(math.cos(k * .63))) if k < n else 1, deep=2, band=(t * 1.5) % 80 - 36, face=SKY, see=None if k < n else np.where((XX - X) * .5 + YY - Y > 1 + (IX % 9 < 4), rolled(snap, 6, 7), SKY[rolled(snap, 9, -5)]))
        if j >= 0: base = snap[round(Y1) + 11:, :]; r0 = round(Y1) + 11; a[r0:, 60:140] = base[:, 60:140]; r = [(xx, r0 + (xx * 7 % 3) - 1) for xx in range(round(X1) - 4, round(X1) + 24)]; [a.__setitem__((slice(yy, yy + 2), xx), (NUM['n'], NUM['g'])) for xx, yy in r if M[r0 - 3:r0 + 1, xx].any()]
        if j == 0: c.shake(4); bits.spray(X1 + 8, B.y, B.y, 12, -90, 150, 2.4, 1.6, .5)
    loose = [NS(x=C.x + q[1], y=C.y + q[2], u=0, v=0) for q in LOOSE]; was = []
    big_ = Field([(164, C.y - 14)], 11, 330, 5); img = NS(on=False)
    def glass(a, t):                                 # 3: his picture in the broken air: what he did 8 frames ago
        was.append((dict(C.cell().px), C.x)); snap = a.copy()
        if img.on and wall.b:
            px, _ = was[max(0, len(was) - 9)]; M = np.isin(big_.I, list(wall.b)); lay_ = dict(px); X, Y = 170, C.y + 5
            for (u, v), l in lay_.items():
                x, y = round(X + u), round(Y + v)
                if 0 <= x < W and 0 <= y < H and l != '.' and M[y, x]: a[y, x] = NUM[l]
    on(c, glass); wall = Panes(c, big_)
    def fists(a, t):
        sky = a.copy(); night(sky, np.ones_like(sky, bool), t, seed=11, cloud=.8)
        for n, ((i, dx, dy, late, dark, p), q) in enumerate(zip(LOOSE, loose)):
            h = C.man().handat[1 - i]; w = (C.x + dx, C.y + dy) if C.calm else (C.x + h[0] + dx * .55, C.y + h[1] + (dy + 7) * .8); q.u = (q.u + (w[0] - q.x) * late) * .66; q.v = (q.v + (w[1] + math.sin(t * .13 + n * 2) * 1.5 - q.y) * late) * .66; q.x += q.u; q.y += q.v; g = math.sin(t * .08 + n * 1.7) * .22 + q.u * .09
            if dark: shard(a, c, moved(p, q.x, q.y), a, 0, 0, g, deep=1, band=None, see=sky)
            else: shard(a, c, moved(p, q.x, q.y), a, 0, 0, g, deep=1, face=None if (t + n * 19) % 60 > 5 else CLEAR, see=None if (t + n * 19) % 60 > 5 else np.full_like(a, NUM['W']), band=None)
    on(c, fists)
    def light(me, n, go, fn, pose='jab', smear='f', limb=1, wind=6, hold=4, flare=0, back=6):
        yield from me.stand(n); me.flare = flare; yield from blow(me, 'wind' if limb else P['guard'].but(near=(-8, -11), lean=-.12), wind, pose, go, limb, fn, hold, smear, 1.2 + flare); yield from me.play(Key(P['guard'], back, -go, 'both')); me.flare = 0; yield from me.settle(6); yield from me.stand(200)
    def h1(x, y): at_.h1 = c.t; web_.hit(x + 9, y, 6, .6); c.lay(lambda a, k: star_hit(a, c, x + 4, y, k, .75, 3), 5); bits.spray(x + 6, y, A.y, 9, 0, 150, 2.4, 1.1, .4); c.shake(3)
    def h2(x, y): at_.h2, at_.c2 = c.t, (x, y); c.lay(lambda a, k: star_hit(a, c, x + 4, y, k, 1, 5), 5); bits.spray(x + 4, y, B.y, 14, 0, 110, 3.2, 1.2, .4); c.shake(5)
    def h3(x, y):
        img.on = True; wall.hit(166, C.y - 16, 15, .8); c.shake(5); c.lay(lambda a, k: star_hit(a, c, x + 5, y, k, 1.1, 7), 5); bits.spray(x + 6, y, C.y, 12, 0, 120, 3, 1.2, .3)
        def after(): yield from wait(9); L = wall.take(); img.on = False; X, Y = 170, C.y - 8; Flight(c, big_, L, X - 26, Y, 1, 3.6, 28, 15, 100, 1.1, seed=4, fan=1.1); c.lay(lambda a, k: star_hit(a, c, X, Y, k, 1.9, 9), 5); c.shake(9); c.ringout(X, C.y, 90, 10, 'g'); bits.spray(X, Y, C.y, 26, 0, 260, 4, 1.8, .5); C.gust = (-2.4, 1)
        c.go(after())
    on(c, one); on(c, two)
    def words():
        keys.say('1: the air cracks at his fist'); yield from wait(T1); keys.tap('light'); yield from wait(T2 - T1); keys.say('2: he tears a plate out of it'); keys.tap('light'); yield from wait(T3 - T2 - 4); web_.heal = c.t; yield from wait(4); keys.say('3: he strikes, then the glass'); keys.tap('light')
    return c.film(light(A, T1, 3, h1), light(B, T2, 4, h2, 'cross', 'n', 0, 6, 5, .3), light(C, T3, 6, h3, 'jab', 'f', 1, 8, 12, .8, 8), words(), n=156)
def __getattr__(n):
    if n == 'SCENES':
        import importlib; out = dict(look=look)
        for q in 'abc':
            try: m = importlib.import_module('w_crack_' + q)
            except ModuleNotFoundError: continue
            out.update(m.SCENES)
        return out
    raise AttributeError(n)
