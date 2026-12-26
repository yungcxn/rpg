# exhale_look.py: what each breath makes of him at rest. a: the beast in his throat, b: his own fire has eaten his face, c: a comb of glass down his neck. his body stays the settled one
from exhale_beast import *
KEEP = red.mane_side
# b: the charred heads, same outline as red.HEAD / OPEN / FACE / ROAR (one px more where bone stands bare). side shut, side open, front shut, front open
SKULL = {1: ('''
....kkkkk.........
..kkrrrrrk.....kk.
.krrrrrrrkkk.kkwuk
.krrrkkkrrrrkuwwkk
.kmrrkeEkrwrwwkwkk
.kmmrrkkrwkwwwwknk
.kmmmrrwwkwwwwwwwk
.kwmmrrrwwWkWkkWkk
.kwwjjwrwkWkkWkWk.
..kwjjjwkkkWkkWkk.
...kkwwwwWkwWkwk..
.....kkkkwwwwwwk..
........kkkkkkk...''', '''
.......kkk..kkkk..
....kkkrrrkkwuuuk.
..kkrrrkkrrwwwkkwk
.krrrkkeEkrwkwwwwk
.krrrrrkkrwkwwwwk.
.kmrrrrrrwwwwkWkW.
.kmmrrrwrwWkWk.kW.
.kwmmrrwkkWkk...W.
.kwwmjwwkkkk......
..kwwjjwkkkkkk.W..
...kkwwwwkkWkkWWk.
.....kkkwwWwwwWwk.
........kkkkkkkk..''', '''
....kkkkkk....
..kkrrrrrrkk..
.krrrrrrrrrmk.
krrkkrrrrkkmwk
kmekkkrrkkkewk
.kmeEkrrkEewk.
.kmmkrwrrkmwk.
..kmrwkwrwwk..
..kwrwwwwrwk..
..kwwkwwwkwk..
...kwkwwkwk...
..kwwkwwkwwk..
..kWwwwwwwWk..
..kWkWkkWkWk..
..kWkkWWkkWk..
..kkwkkkkwkk..
...kwWkkWwk...
...kkwwwwkk...
.....kkkk.....''', '''
....kkkkkk....
..kkrrrrrrkk..
.krrrrrrrrrmk.
krrkkrrrrkkmwk
kmekkkrrkkkewk
.kmeEkrrkEewk.
.kmmkrwrrkmwk.
..kmrwkwrwwk..
..kwwwwwwwwk..
..kwwkwwkwwk..
..kWwkwwkwWk..
..kWkWkkWkWk..
..kWkkkkkkWk..
..kwkkrrkkwk..
..kwkkrrkkwk..
..kWkkkkkkWk..
...kWwkkwWk...
...kkwwwwkk...
.....kkkk.....'''),
 2: ('''
....kkkkk.........
..kkrrrrwk.....kk.
.krrrrrwwkkk.kkuuk
.krrwkkkkwwwkuwwkk
.kmrwkkkkkkwwwkkkk
.kmmwkkkWWkkwwwknk
.kmmwwkkkkkwwwwwwk
.kwmwwwkkwWkWkkWkk
.kwwmwwwkkWkkWkWk.
..kwwwwWkkkWkkWkk.
...kkwwWwkwWwkwk..
.....kkwwwwwwwwk..
.......kkkkkkkk...''', '''
.......kkk..kkkk..
....kkkrwwkkuuuuk.
..kkrrwwwwwwwwkkwk
.krrrwkkkkkwwwkkwk
.krrwkkkkkkkwwwwk.
.kmrwkkkWWkwwkWkW.
.kmmwwkkkkwWkW.kW.
.kwmmwwkwWkWkk..W.
.kwwmwwwkWkkk.....
..kwwwwkkkkkkk.W..
...kkwwkWkkWkkWWk.
.....kkwwWwwwWwwk.
........kkkkkkkkk.''', '''
....kkkkkk....
..kkrrrrrrkk..
.krrrrrrrrrmk.
krrwwrwwrwwmwk
kwkkwwwwwwkkwk
kwkkkwwwwkkkwk
.kwkkkwwkkkwk.
.kkwWkwwkWwkk.
..kwwwwwwwwk..
..kkwwuwwwkk..
...kwkwwkwk...
..kwwkwwkwwk..
..kWwwwwwwWk..
..kWkWkkWkWk..
..kWkkWWkkWk..
..kkwkkkkwkk..
...kwWkkWwk...
...kkwwwwkk...
.....kkkk.....''', '''
....kkkkkk....
..kkrrrrrrkk..
.krrrrrrrrrmk.
krrwwrwwrwwmwk
kwkkwwwwwwkkwk
kwkkkwwwwkkkwk
.kwkkkwwkkkwk.
.kkwWkwwkWwkk.
..kwwwwwwwwk..
..kwwkwwkwwk..
..kWwkwwkwWk..
..kWkWkkWkWk..
..kWkkkkkkWk..
..kwkkkkkkwk..
..kwkkkkkkwk..
..kWkkkkkkWk..
...kWwkkwWk...
...kkwwwwkk...
.....kkkk.....'''),
 3: ('''
....kkkkk.........
..kkuuuuwk.....kk.
.kuwwwwwwkkk.kkuuk
.kwwkkkkkwwwuuwwkk
.kwkkkkkkkkwwwkkkk
.kwkkkkWWWkkwwwknk
.kkwwkkkkkkwwwwwwk
..kwwwkkkwWkWkkWkk
..kwkwwkkkWkkWkWk.
..kwwwkWkkkWkkWkk.
...kkwwWwkwWwkwk..
.....kkwwwwwwwwk..
.......kkkkkkkk...''', '''
.......kkk..kkkk..
....kkkuuwkkuuuuk.
..kkuwwwwwwwwwkkwk
.kuwwkkkkkwwwwkkwk
.kwwkkkkkkkwwwwwk.
.kwkkkkWWWkwwkWkW.
.kkwwkkkkkwWkW.kW.
..kwwwkkwWkWkk..W.
..kwkwwkkWkkk.....
..kwwwkkkkkkkk.W..
...kkwwkWkkWkkWWk.
.....kkwwWwwwWwwk.
........kkkkkkkkk.''', '''
....kkkkkk....
..kkuuuuwwkk..
.kuuwwwwwwwwk.
kuwwwwuwwwwwwk
kwkkwwwwwwkkwk
kwkkkwwwwkkkwk
.kwkkkwwkkkwk.
.kkwWkwwkWwkk.
..kwwwwwwwwk..
..kkwwuwwwkk..
...kwkwwkwk...
..kwwkwwkwwk..
..kWwwwwwwWk..
..kWkWkkWkWk..
..kWkkWWkkWk..
..kkwkkkkwkk..
...kwWkkWwk...
...kkwwwwkk...
.....kkkk.....''', '''
....kkkkkk....
..kkuuuuwwkk..
.kuuwwwwwwwwk.
kuwwwwuwwwwwwk
kwkkwwwwwwkkwk
kwkkkwwwwkkkwk
.kwkkkwwkkkwk.
.kkwWkwwkWwkk.
..kwwwwwwwwk..
..kwwkwwkwwk..
..kWwkwwkwWk..
..kWkWkkWkWk..
..kWkkkkkkWk..
..kwkkkkkkwk..
..kwkkkkkkwk..
..kWkkkkkkWk..
...kWwkkwWk...
...kkwwwwkk...
.....kkkk.....''')}
FINS = {1: ((.9, 7, 0), (.74, 10, 1), (.6, 6, 2)), 2: ((.95, 10, 0), (.8, 17, 1), (.66, 12, 2), (.5, 18, 3), (.34, 10, 4)),
        3: ((.97, 15, 0), (.84, 25, 1), (.7, 17, 2), (.56, 28, 3), (.4, 19, 4), (.25, 26, 5), (.06, 17, 6))}       # where on the spine (1 at the head, 0 at the hips), how long
def glass(px, x, y, way, long, wide, lit, seed, L):
    """a blade of dark glass: thin, bowed, a bright hard edge in front, torn behind; lit 0..1 how far the light has run up in it"""
    a = math.radians(way); r = math.ceil(long * 1.2) + 2; f = L > 1
    for i in range(-r, r + 1):
        for j in range(-r, r + 1):
            X, Y = fl(x) + i, fl(y) + j; dx, dy = X - x, Y - y; u = (dx * math.cos(a) + dy * math.sin(a)) / long; v = -dx * math.sin(a) + dy * math.cos(a) + 1.7 * wide * (max(0, min(1, u)) ** 2)
            if not -.15 <= u <= 1: continue
            w = wide * min(1, (1 - u) * 2.6) ** .8 * (.7 + .5 * min(1, u * 3)); torn = (.55 * max(0, math.sin(u * 8 + seed * 2.3)) ** 2 if f else 0) + (.4 * (rnd(int(u * long / 2.4), seed) > .6) if L > 2 else 0); back = w * (1 - torn)      # what is torn out of its hind edge
            if not -back - .3 <= v <= w * .5 + .3: continue
            e = v > w * .5 - .65; h = v < -back + .75; g = abs(u - .62 + v * .04) < .07 or abs(u - .3 + v * .05) < .05       # e its cutting edge, h the hind one, g a glint that lies across
            if lit > 0 and u < lit * 1.05: c = 'W' if e else 'k' if h else 's' if abs(v - w * .1) < w * (.42 - .3 * u) or u > lit * .85 else 'o'
            else: c = ('y' if u > .55 else 'b' if u > .2 else 'n') if e else 'n' if g or (abs(v) < .6 and u < .7) else 'k'
            px[X, Y] = c
class Exhale(Dragon):
    """kind a b c. a: lick 0..1 how far the licks are out, out: the beast is off him (level 3); b: shut, flames; c: run -1..2 where the light is on the comb (0 tail, 1 head), lit_: all lit"""
    grown = 1.                                      # 3: how much of the beast has come back out of his throat
    leap = None                                     # (frame, back): from that frame on the fire that lives on him runs so many frames earlier, so that a clip closes; film() in exhale_play.py sets it
    @property
    def now(s): return s.c.t if s.leap is None or s.c.t < s.leap[0] else s.c.t - s.leap[1]
    def __init__(s, c, x, y, level, kind, dir='right', rest=None):
        s.kind = kind; s.out = False; s.run_ = -1.; s.lit_ = 0.; s.mouth_ = 0.; s.turnhead = 0.
        super().__init__(c, x, y, level, dir, rest)
        if kind == 'a': s.part('body', s._throat); s.part('head', s._sparks); s.under.append(s._behind); s.over.append(s._licks)
        if kind == 'b': s.part('head', s._horn); s.under.append(s._burning); s.over.append(s._burnt)
        if kind == 'c': s.part('body', s._throat); s.part('wing', s._crest); s.part('head', s._sparks); s.over.append(s._spine)
    def _with(s, fn, *a):
        if s.kind == 'b':
            K = [(s.level, True), (s.level, False)]; q = SKULL[s.level]; old = [red.HEADS.get(k) for k in K]; red.HEADS[K[0]] = q[:2]; red.HEADS[K[1]] = q[2:]
            try: return fn(*a)
            finally: [red.HEADS.__setitem__(k, o) if o else red.HEADS.pop(k) for k, o in zip(K, old)]
        if s.kind == 'c':
            red.mane_side = s._comb
            try: return fn(*a)
            finally: red.mane_side = KEEP
        return fn(*a)
    def cell(s):
        c = s._with(super().cell)
        if s.kind == 'b' and s.dir != 'up':         # no warm light in burnt bone: the seams round it have gone out
            x, y = s.spot('jaws'); lo = -16 if s.side else -6; f = s.f
            for (X, Y), v in list(c.px.items()):
                if v in 'os' and y - 11 < Y < y + 5 and (x - (10, 15, 17)[s.level - 1] < X * f if s.side else abs(X - x) < 7 and s.level > 1): c.px[X, Y] = 'k' if v == 'o' else 'w'
        if s.kind == 'b' and s.dir == 'up' and s.level > 1:
            top = s.spot('nape')[1] - (2, 2, -2)[s.level - 1]
            for (X, Y), v in list(c.px.items()):
                if Y < top and v in 'suo' and (s.level > 2 or abs(X) < 11): c.px[X, Y] = {'s': 'u', 'u': 'w', 'o': 'w'}[v]
        return c
    def spot(s, name):
        if name != 'corner': return s._with(super().spot, name)
        x, y = s.spot('jaws'); return (x - 7, y - 1) if s.side else (x + 4, y - 1)
    @property
    def side(s): return s.dir in ('right', 'left')
    # c
    def _comb(s, px, q, C, mane, a, b, n, long, tone, at):
        if n == 5: return KEEP(px, q, C, mane, a, b, n, long, tone, at)
        m = len(C) - 1; F = FINS[s.level]; N = len(F)
        for k, ln, i in F[::-1]:
            j = max(1, min(m - 1, round(m * k))); x, y, r = C[j]; x0, y0, _ = C[max(0, j - 4)]; x1, y1, _ = C[min(m, j + 4)]; back = math.atan2(y0 - y1, x0 - x1); w = math.radians((250, 250, 250)[s.level - 1] + (8, 10, 14)[s.level - 1] * k + 4 * math.sin(i * 2.1) - 7 * (mane - 1.2) + 2.5 * math.sin(s.c.t * .0982 - i * .7)) + .22 * (back - math.radians(200) if back > 0 else back + math.radians(160)); d = 1 - i / max(1, N - 1); t = s.run_ * 1.35 - d
            glass(px, x - math.sin(back) * (r - 1.5), y + math.cos(back) * (r - 1.5), math.degrees(w), ln, (2., 2.2, 2.5)[s.level - 1] * (.7 + ln / 60), max(s.lit_, max(0, min(1, t * 5)) if s.run_ >= 0 else 0), i, s.level)
    def _crest(s, px, q, p):                       # from the front: the same blades stand up behind his brow and off his neck
        if q.side: return
        hy = p.head; T = {1: ((-13, 9), (11, 7)), 2: ((-22, 12), (-7, 17), (13, 14)), 3: ((-30, 17), (-15, 22), (-3, 19), (9, 27), (24, 18))}[s.level]
        for i, (a, ln) in enumerate(T): glass(px, a * .1, hy + 5, a - 90, ln + 4, (1.6, 1.9, 2.1)[s.level - 1], s.lit_ or (max(0, min(1, (s.run_ - .6) * 4)) if s.run_ > 0 else 0), i, s.level)
    def _spine(s, me):                             # from behind: one row down the middle of him, the near ones over the far ones
        if s.dir != 'up': return {}
        px = {}; F = FINS[s.level][::-1]; n = len(F); y1 = s.spot('nape')[1] - 5; y0 = (y1 + 4, y1 + 10, -13)[s.level - 1]
        for j, (k, ln, i) in list(enumerate(F))[::-1]: glass(px, .8 * math.sin(i * 2.3), lerp(y0, y1, j / max(1, n - 1)), -90 + 13 * math.sin(i * 2.3 + 1), ln * .62 + 2, (1.7, 1.9, 2.1)[s.level - 1], max(s.lit_, max(0, min(1, (s.run_ * 1.35 - 1 + i / max(1, n - 1)) * 5)) if s.run_ >= 0 else 0), i, s.level)
        return px
    # a and c: what glows in his throat, runs up the neck and stands in his jaws
    def _throat(s, px, q, p):
        if not q.side: return
        t = s.c.t; C = crossing.crv(p.neck) if hasattr(crossing, 'crv') else red.crv(p.neck); m = len(C) - 1; L = s.level
        go = (t * .035) % 1.6 - .2 if s.kind == 'a' and L > 1 else s.run_ if s.kind == 'c' else 9
        tones = 'sor' if s.kind == 'a' else 'Wso'
        for (x, y), v in list(px.items()):
            if v not in 'rw': continue
            d, i = min((math.hypot(x - a, y - b) / max(r, .5), i) for i, (a, b, r) in enumerate(C))
            if d > .92: continue
            k = i / m; z = abs(k - go) + abs(soft(x * 1.3, y * 1.3, 4) - .5) * .5
            if s.kind == 'a' and L == 1 and k < .5: continue
            seam = abs(soft(x * .9 + 5, y * .7, 8) - .5) < (.035, .05, .06)[L - 1]
            if s.kind == 'a' and seam: px[x, y] = 's' if k > .55 or z < .2 else 'o'
            elif z < .13 and (s.kind == 'a' or go >= 0): px[x, y] = tones[0] if z < .05 else tones[1] if z < .1 or s.kind == 'c' else 'o'
    def _sparks(s, px, q, p):
        if q.back: return
        t = s.c.t; k = s.mouth_ if s.kind == 'c' else 1
        if k <= 0: return
        T = 'Wso' if s.kind == 'a' else 'WWs'
        if q.side:
            x0, y0 = round(p.head[0]), round(p.head[1]) - q.h; rows = red.HEADS.get((s.level, True), (red.HEAD, red.OPEN))[q.grin].split()
            for j, row in enumerate(rows):          # the black between his teeth
                for i, v in enumerate(row):
                    if v in 'kw.' and 8 <= i <= 15 and (7 <= j <= 9 if not q.grin else 6 <= j <= 9) and px.get((x0 + i, y0 + j)) in ('k', 'w') and soft(i * 1.2 - t * .35, j * 1.5 + t * .2, 3) > (.62 if not q.grin else .3): px[x0 + i, y0 + j] = T[2] if i < 11 else T[1]
            if s.kind == 'a' and s.level > 1 and not s.out and not q.grin:     # two dark sparks in a slit of glow look out between his teeth, and blink
                b = fl(1.2 * math.sin(t * .07)); [px.__setitem__((x0 + 9 + i + b, y0 + 8), 's' if i % 4 else 'o') for i in range(5)]; t % 47 > 4 and [px.__setitem__((x0 + 10 + i + b, y0 + 8), 'k') for i in (0, 2)]
        else:
            x, y = s.spot('jaws')
            for a in range(-3, 4):
                for b in range(-3, 0 if not q.grin else 1):
                    X, Y = fl(x) + a, fl(y) + b
                    if px.get((X, Y)) in ('k', 'w') and soft(a * 1.3, b * 1.3 + t * .3, 5) > .5: px[X, Y] = T[1] if abs(a) < 2 else T[2]
    # a: the licks and the beast on his neck
    def _behind(s, me):
        t = s.c.t
        if s.level > 2 or s.out or s.dir != 'up': return {}
        g = Sheet().over((.86, .52, .26), 'Wsor'); y = s.spot('nape')[1] - 1      # from behind only the tip that licks past his cheek
        for f, o in ((1, .6),) if s.level == 1 else ((1, .6), (-1, 2.9)):
            k = max(0, math.sin(t * .0982 + o)) ** .6; v = -24 + 9 * math.sin(t * .31 + f)
            if k > .15: g.tongue(7 * f, y, v if f > 0 else 180 - v, 11 * k, 1.7, -.35 * f, 1, .8, .6, f)
        return g.got()
    def _beast(s, back=False):
        t = s.now; w = math.sin(t * .0982); v = math.sin(t * .0491 + 1)
        if s.side:
            x, y = s.spot('corner'); nx, ny = s.spot('nape'); hx, hy = s.m['chest'][0] + s.m['head'][0] * .4, s.m['chest'][1] + s.m['head'][1] * .4; P = [(-15 + 1.6 * w + hx, -44 + 1.4 * v + hy), (-10 + w + hx, -42 + v + hy), (-6 + .5 * w + hx, -36 + hy), (-9 + hx, -28.5 + hy), (nx - 9, ny + 4), (nx - 1, ny + 7.5), (nx + 5, ny + 6), (x, y + 1)]; a, up = 184 + 9 * v, -1
        else:
            x, y = s.spot('corner'); f = 1 if s.dir == 'down' else -1; P = [(23 * f + w, -43 + v), (17.5 * f + w, -41 + v), (14 * f, -34), (18 * f, -27), (17 * f, y - 5), (10 * f, y + 1), (x if f > 0 else -5, y)]; a, up = (-6 + 8 * v, 1) if f > 0 else (186 + 8 * v, -1)
        P = smooth(P); P = P[int((1 - s.grown) * (len(P) - 8)):]; b, h = beast(Way(P), t, 3, jaw=.22 + .2 * max(0, math.sin(t * .0491)), look=a, r=4.692, up=up, seed=4, small=.76, cool=.1); b.update(h); return b
    def _licks(s, me):
        if s.out: return {}
        t = s.now; L = s.level; g = Sheet().over((.86, .52, .26), 'Wsor'); x, y = s.spot('corner'); cyc = lambda n, o: max(0, math.sin(t * n + o)) ** .6
        if L == 3: return s._beast()
        if s.dir == 'up': return {}
        if s.side:                                  # a thin tongue slips out between his teeth, curls up before his nose, slips in again; at 2 then another at the corner
            for a, ln, wd, bw, px, py, o in ((-30, 9, 2.4, -.34, 7, 1, .6), (-82, 6, 1.8, -.2, 7, 0, .3)) if L == 1 else ((-24, 11, 2.3, -.36, 7, 1, .6), (-84, 9, 1.8, -.2, 7, 0, .2), (206, 9, 1.8, .4, 0, 1, 3.7)):
                k = cyc(.0982, o)
                if k > .15: g.tongue(x + px, y + py, a + 9 * math.sin(t * .31 + a), ln * k, wd * (.6 + .4 * k), bw + .16 * math.sin(t * .37 + a), 1, .8, .6, a)
        else:
            for f, ln, wd, o in ((1, 10, 1.8, .6),) if L == 1 else ((1, 11, 2., .6), (-1, 11, 2., 3.74)):
                k = cyc(.0982, o); v = -22 + 9 * math.sin(t * .31 + f)
                if k > .15: g.tongue(4 * f, y + 1, v if f > 0 else 180 - v, ln * k, wd * (.6 + .4 * k), -.4 * f, 1, .8, .6, f)
        return g.fire((9, .64, .32))
    # b: his horns are burnt too, black flames
    def _horn(s, px, q, p):
        if s.level == 1 or q.back: return
        C = red.crv(p.horn); m = len(C) - 1
        for f in ((1,) if q.side else (1, -1)):
            for (x, y), v in list(px.items()):
                if v not in 'suw': continue
                d, i = min((math.hypot(x - a * f, y - b) - r, i) for i, (a, b, r) in enumerate((a, b + (0 if q.side else p.head), r) for a, b, r in C))
                if d < .7 and (s.level == 3 or i / m + (soft(x, y, 3) - .5) * .4 < .5): px[x, y] = {'s': 'u', 'u': 'w', 'w': 'k'}[v]
    def _burning(s, me):
        t = s.now; L = s.level
        if L == 1 and not s.side: return {}
        x, y = s.spot('brow'); out = {}
        if s.side: R = {1: ((-8, 3, 200, 15, 3), (-3, 0, 216, 14, 3)), 2: ((-9, 3, 192, 14, 3), (-5, 0, 204, 16, 3.3), (0, -1, 214, 12, 2.6)), 3: ((-15, 9, 186, 18, 3.6), (-12, 4, 194, 27, 4.6), (-8, 1, 204, 23, 4.2), (-3, -1, 210, 26, 4.4), (2, -1, 216, 17, 3.4), (6, 1, 222, 11, 2.6))}[L]
        else: R = {2: ((-5, 3, 246, 19, 3.6), (5, 3, 294, 22, 3.6), (0, 0, 268, 20, 3.6)), 3: ((-12, 5, 240, 22, 5.6), (12, 5, 302, 25, 5.8), (-6, 2, 258, 25, 6), (6, 2, 284, 21, 5.6), (0, 0, 272, 28, 5.8))}[L]
        for n in (0, 1):                            # the hind row first, each row with a rim of its own
            g = Sheet()
            for i, (a, b, w, ln, wd) in enumerate(R):
                if i % 2 != n: continue
                k = 1 + .22 * math.sin(t * .1473 + i * 1.9); sw = 1 if s.side else -1 if a < 0 else 1 if a > 0 else math.sin(t * .1); g.tongue(x + a, y + b, w + 6 * math.sin(t * .1 + i), ln * k, wd, (.42 if s.side else .4) * sw * (1 + .4 * math.sin(t * .16 + i)), 1, .5, .4, i)
            out.update(g.black(t, 'W' if n else 'y', .3))
        return out
    def _burnt(s, me):                              # level 1: a wisp still creeps on the burnt edge of his muzzle; the seams beside the bone are dark
        if s.dir == 'up' or s.level == 2: return {}
        t = s.c.t; g = Sheet(); x, y = s.spot('jaws')
        if s.side: return {}
        if s.level == 1:
            for i, (a, w) in enumerate(((-5, 240), (5, 300))): k = .5 + .5 * math.sin(t * .11 + i * 2); g.tongue(x + a, y - 4, w, 7 * k, 1.7, .3 * (1 if a > 0 else -1), 1, .5, .3, i)
        return g.black(t)
