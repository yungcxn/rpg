# w_crack_clips.py: Cracked Air in motion. look: his three levels on one field, each at rest with what lives round him, then one light each
from w_crack_play import *
def leaf(a, c, x, y, w, cutat=None, k=0):            # a blade that drifts down, whole, then in two
    for n, (u, v) in enumerate(((-3, 1), (-2, 0), (-1, 0), (0, 0), (1, -1), (2, -1), (3, -2))):
        s_ = -1 if n < 3 else 1; X, Y = round(x + u + (s_ * k * .5 if cutat else 0)), round(y + v * w + (k * (.2 if s_ < 0 else .5) if cutat else 0))
        if n == 3 and cutat: continue
        for d, l in ((0, 'e' if n % 3 else 's'), (1, 'w')):
            if 0 <= X < W and 0 <= Y + d < H: a[Y + d, X] = NUM[l]; c.lit[Y + d, X] = True
class Drawn:                                         # look 1: the line his fist drew: k 0 to 1 how far it has run, open 0 to 1 how wide it gapes, off 0 to 1 eaten up from its tail
    Q = ((9, -10), (14, -12), (18, -9), (24, -12), (29, -10), (35, -14)); FORK = (((24, -12), (27, -18), (26, -23)), ((29, -10), (33, -5), (32, 0)), ((18, -9), (20, -4)))
    def __init__(s, x, y): s.x, s.y = x, y
    def draw(s, a, c, k, open_, t):
        q = part(moved(s.Q, s.x, s.y), k); lit = lambda p: seam(a, c, p)
        if open_ > .1: needle(a, c, s.x + 24, s.y - 11, -.09, 13 * open_, 3.4 * open_, t, 4)
        lit(q)
        if k > .7: [lit(part(moved(f, s.x, s.y), (k - .7) / .3)) for f in s.FORK]
TALL = dict(top=((-5, -11), (-6, -17), (-2, -20), (0, -30), (4, -17), (3, -13), (6, -5), (-8, 1)), mid=((-8, 1), (6, -5), (11, 0), (8, 6), (-6, 11), (-10, 7)), low=((-6, 11), (8, 6), (4, 12), (5, 17), (-2, 25)))     # look 2: a long splinter of the field, cracked across twice
APART = dict(top=(4, -9, .22), mid=(9, 0, -.1), low=(5, 8, .3))
HANG = dict(him=(-25, -16, .10, 0), sky=(26, -8, .17, 2), night=(16, -37, .13, 4))                              # look 3: where each group hangs, how late it follows, its breath
SHARDS = dict(him=(((-10, 15), (-13, -5), (-4, -20), (8, -15), (12, 5), (2, 19)),), sky=(((-7, 8), (-9, -5), (2, -11), (3, 3)), ((3, 3), (2, -11), (12, -4), (6, 10))), night=(((-6, 7), (-4, -8), (3, -14), (7, -1), (1, 11)),))
def look():
    c = Air(seed=5); A, B, C = (Lad(c, x, GY, l, Glass(l)) for x, l in ((20, 1), (72, 2), (157, 3)))
    for m in (A, B, C): m.gear.c = c
    T1, T2, T3 = 30, 68, 104; h1, h2, h3 = T1 + 7, T2 + 7, T3 + 7; line = Drawn(A.x + 3, A.y); bits = Bits(c); was = []; at = {n: [C.x + v[0], C.y + v[1], 0, 0] for n, v in HANG.items()}; seen = {}
    def light(me, n, go, back=4):
        yield from me.stand(n); yield from me.play(Key(P['wind'], 6, how='both')); me.gust = (-1.2, .2); me.flare = .4 * (me.level - 1); yield from me.play(Key(P['jab'], 2, go, 'snap', smear='f')); yield from me.keep(4); yield from me.play(Key(P['jab'], 4)); me.flare = 0; yield from me.play(Key(P['guard'], back, -go, 'both')); yield from me.settle(6); yield from me.stand(200)
    def one(a, t):
        if 6 <= t < 26: z = math.sin((t - 6) / 20 * math.pi); seam(a, c, part(moved(Drawn.Q[2:5], A.x + 3, A.y), z))      # at rest: a hairline runs and is gone
        k = along(((h1 - 2, 0, 'out'), (h1 + 1, 1, 'line'), (h1 + 52, 1, 'line'), (h1 + 60, 0, 'into')), t)
        if k > 0: line.draw(a, c, k, along(((h1 + 1, 0, 'out'), (h1 + 6, 1, 'out'), (h1 + 40, 1, 'line'), (h1 + 52, 0, 'both')), t), t)
        x, y, cut = A.x + 27, 26 + t * .72, h1 + 21
        if t < cut: leaf(a, c, x + math.sin((cut - t) * .17) * 4, y, math.sin((cut - t) * .2 + 1))
        elif t < cut + 34: k = t - cut; leaf(a, c, x, min(26 + cut * .72 + k * .55, GY + 2), 1, True, min(k * .8, 13))
        if t == cut: bits.spray(x, y, GY, 4, 0, 300, 1, .6, 0)
    def two(a, t):
        k = along(((h2 - 1, 0, 'line'), (h2 + 2, 1, 'out'), (h2 + 10, 1.12, 'out'), (h2 + 30, 0, 'both')), t); bare = nums(c.sc.ground); x, y = B.x + 25, B.y - 12 + math.sin(t * .08) * 1.6; run = (t * 1.3) % 90 - 40
        for n, f, o in (('low', SHADE, (11, 5)), ('mid', CLEAR, (-13, 7)), ('top', SKY, (12, -9))): u, v, g = APART[n]; shard(a, c, moved(TALL[n], x, y), bare, u * k, v * k, g * k, 1, deep=1, band=run - centre(TALL[n])[1] * 1.6, see=None, face=f)
        if t == h2: bits.spray(x, y, GY, 10, 0, 80, 2.4, 1, .3)
    def three(a, t):
        was.append(dict(C.cell().px)); him = was[max(0, len(was) - 7)]; snap = a.copy(); sky = a.copy(); night(sky, np.ones_like(sky, bool), t, seed=11, cloud=.9); n = t - h3
        for g, (u, v, late, ph) in HANG.items():
            q = at[g]; out = along(((h3 - 1, 0, 'out'), (h3 + 4, 1, 'out'), (h3 + 16, 1, 'line'), (h3 + 34, 0, 'both')), t); w = (C.x + u * (1 + .35 * out), C.y + v * (1 + .22 * out) + math.sin(t * .09 + ph) * 1.6)
            for i in (0, 1): q[2 + i] = (q[2 + i] + (w[i] - q[i]) * late) * .74; q[i] += q[2 + i]
            for j, p in enumerate(SHARDS[g]):
                p = moved(p, q[0] + (j * 5 * out if g == 'sky' else 0), q[1] - (j * 3 * out)); see = sky if g == 'night' or (g == 'sky' and 0 <= n < 12) else None
                if g == 'him':
                    see = SHADE[snap].copy()
                    for (e, f), l in him.items():
                        x_, y_ = round(q[0] - 1 - e), round(q[1] + 11 + f)
                        if 0 <= x_ < W and 0 <= y_ < H and l != '.': see[y_, x_] = NUM[l]
                elif see is None: seen.setdefault((g, j), ((9, 6), (-12, 4))[j]); see = (SKY, CLEAR)[j][rolled(snap, *seen[g, j])]
                shard(a, c, p, a, 0, 0, 0, 1, deep=1, band=None if see is sky else (t * 1.4 + ph * 23) % 130 - 50, see=see)
        if n == 6: spot(a, c, at['him'][0] + 9, at['him'][1], 5)
        if n == 0: bits.spray(C.x + 14, C.y - 11, GY, 9, 0, 70, 3, 1, .3)
    on(c, one); on(c, two); on(c, three, True)
    def words():
        keys.say('1: his fist draws a crack'); yield from wait(T1); keys.tap('light'); yield from wait(T2 - T1); keys.say('2: the pane breaks and closes'); keys.tap('light'); yield from wait(T3 - T2); keys.say('3: the glass strikes after him'); keys.tap('light')
    return c.film(light(A, T1, 3), light(B, T2, 3), light(C, T3, 11, 7), words(), n=160)
def __getattr__(n):
    if n == 'SCENES':
        import importlib; out = dict(look=look)
        for q in 'abc':
            try: m = importlib.import_module('w_crack_' + q)
            except ModuleNotFoundError: continue
            out.update(m.SCENES)
        return out
    raise AttributeError(n)
