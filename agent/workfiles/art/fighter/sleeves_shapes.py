# the shape sheet of STEP 1: scratch/fighter/sleeves/shapes.png
from sleeves import *
import sys
OUT = os.path.join(ROOT, 'agent/scratch/fighter/sleeves')
def rest(level, t=30):
    c = Stage(96, 64); me = Dancer(c, 48, 50, level)
    def go(): yield from me.stand(t + 1)
    c.film(go(), n=t); return c.sc.frames[-1]
FAR = P['wind'].but(near=(-16, -8), far=(8, -10), lean=-.3)
def far(level=2):
    c = Stage(128, 64); me = Dancer(c, 34, 48, level); f = Foe(c, 100, 48)
    def go():
        yield from me.stand(6); yield from me.play(Key(P['guard'], 5), Key(FAR, 8)); me.cast(0, (66, 0, 9), 5, 12); yield from me.play(Key(P['cross'], 5, 6, 'snap'))
        f.hit(2, 0, 2.5, 20); rip(c, f.x - 5, f.y, 9, 0, 1, level); c.burst('steel', f.x - 5, f.y, 9, 5, 2, 180, 90); yield from me.play(Key(P['cross'].but(lean=.5), 8)); yield from me.settle(); yield from me.stand(20)
    c.film(go(), n=60); return c.sc.frames
def wheel(level=2):
    c = Stage(128, 64); me = Dancer(c, 60, 44, level)
    def go():
        yield from me.stand(4); a = 0; me.calm = False
        for i in range(40):
            a += .1 + min(.42, i * .03); co, si = math.cos(a), math.sin(a); me.deep = [9 * si, -9 * si]; v = ('right', 'down', 'left', 'up')[round(a / (math.pi / 2)) % 4]
            me.p = Pose(sink=1 + (i % 6 < 3), view=v, near=(13 * co, -9 + 4 * si), far=(-13 * co, -9 - 4 * si), feet=((-5 * co, 0), (5 * co, 0)))
            for j, S in enumerate(me.S): me.ring(j, a + math.pi * (j % 2), min(38, 16 + i * 2), 1.1)
            yield
        me.deep = [3, -3]; yield from me.settle(); yield from me.stand(20)
    c.film(go(), n=60); return c.sc.frames
def heavy(level=2):
    c = Stage(128, 72); me = Dancer(c, 34, 60, level); f = Foe(c, 102, 60, big=True)
    def go():
        yield from me.stand(4); yield from me.play(Key(P['crouch'].but(view='left', near=(-14, -12), far=(-13, -9)), 9)); yield from me.play(Key(P['leap'].but(near=(-7, -27), far=(-5, -26), lean=-.35), 5, 4, 'out', lift=16)); me.cast(0, (68, 0, 8), 5, 15, via=(22, 0, 58)); me.cast(1, (-30, 0, 9), 6, 8, snap=0, twist=None); yield from me.play(Key(P['axe'].but(near=(15, -14), far=(-12, -8), lean=.45, feet=((-9, -3), (6, -2))), 5, 8, 'into', lift=5))
        f.hit(2, 0, 0, 22, size=2); rip(c, f.x - 6, f.y, 12, 40, 1.7, level, 7); c.stop = 2; c.thud(f.x - 4, f.y, 1.2); yield from me.play(Key(P['crouch'].but(near=(15, -5), far=(-12, -8), lean=.4), 3, 3, lift=0), Key(P['crouch'].but(near=(15, -4), far=(-12, -8), lean=.4), 9)); yield from me.settle(); yield from me.stand(20)
    c.film(go(), n=60); return c.sc.frames
def gale(level=2):
    c = Stage(150, 64); me = Dancer(c, 28, 48, level); fs = [Foe(c, x, 48) for x in (92, 124)]
    def go():
        yield from me.stand(4); yield from me.play(Key(P['low'].but(view='left', near=(-13, -5), far=(-12, -9), lean=-.1), 8)); me.cast(0, (54, 0, 10), 4, 13); yield from me.play(Key(P['cross'].but(near=(20, -13), lean=.5), 4, 6, 'snap')); rip(c, me.x + 48, 48, 10, 0, .9, level, 3); g = Gale(c, me.x + 54, 48, 10, 1, 76, 1, level); c.stop = 2
        def hits():
            while not g.gone:
                for f in fs:
                    if f not in g.met and g.x > f.x - 8: g.met.append(f); f.hit(2, 0, 3.4, 30, spin=12)
                yield
        c.go(hits()); yield from me.play(Key(P['cross'].but(near=(20, -13), lean=.5), 9)); yield from me.settle(); yield from me.stand(20)
    c.film(go(), n=60); return c.sc.frames
def lift(level=2):
    c = Stage(128, 96); me = Dancer(c, 50, 82, level); f = Foe(c, 84, 82)
    def go():
        yield from me.stand(4); yield from me.play(Key(FAR, 6)); me.wind(0, f, 1.8, 0, 1, 6); f.held_ = f.grip = True; yield from me.play(Key(P['jab'].but(near=(17, -11), far=(-8, -9)), 6, 4)); yield from me.play(Key(P['crouch'].but(near=(9, -7), far=(-10, -6)), 6, -4)); a = 0; x0, y0 = me.x, me.y
        for i in range(34):
            e = EASE['both'](min(1, i / 26)); a += .12 + .34 * min(1, i / 9); co, si = math.cos(a), math.sin(a); R = 38 - 8 * e; me.lift = 34 * e; f.x, f.y, f.lift = x0 + co * R, y0 + si * R * .5, 27 * e ** .8; v = ('right', 'down', 'left', 'up')[round(a / (math.pi / 2)) % 4]
            me.deep = [6 * si, -3 * si]; me.p = Pose(sink=-1, view=v, near=(13 * co, -13 + 3 * si), far=(-7 * co, -4), feet=((-3, 2), (3, 0)), lean=0); me.led[0]['t'] = 7
            me.stand_on(1, -a * 1.3) if i > 1 else None
            if i % 4 == 0 and i < 20: c.dust(me.x, me.y, 6, 1 if i % 8 else -1)
            yield
        f.grip = None; me.led.pop(0); f.hit(3, 0, -3, 30, spin=20); yield from me.settle(12); me.deep = [3, -3]; yield from me.stand(12)
    c.film(go(), n=80); return c.sc.frames
def wrap(level=2):
    c = Stage(128, 64); me = Dancer(c, 34, 48, level); f = Foe(c, 78, 48); g = Foe(c, 116, 48)
    def go():
        yield from me.stand(4); yield from me.play(Key(FAR, 7)); me.wind(0, f, 2.2, 0, 1, 8); f.held_ = True; yield from me.play(Key(P['jab'].but(near=(17, -11), far=(-8, -9)), 8, 4)); yield from me.play(Key(P['low'].but(view='down', near=(8, -9), far=(5, -7), lean=-.45), 8, -5))
        me.wind(0, f, 2.2, 1, 0, 9); me.deep = [-5, 3]; yield from me.play(Key(P['guard'].but(view='left', near=(-16, -9), far=(5, -9), lean=-.4), 9, -4)); f.hit(2.6, 0, 0, 40); twirl(c, f); yield from me.play(Key(P['guard'].but(view='left', near=(-16, -8), far=(5, -9), lean=-.3), 9)); me.deep = [3, -3]; yield from me.settle(); yield from me.stand(20)
    c.film(go(), n=60); return c.sc.frames
def blind(level=2):
    c = Stage(128, 64); me = Dancer(c, 34, 48, level); f = Foe(c, 78, 48, big=True)
    def go():
        yield from me.stand(4); yield from me.play(Key(FAR, 7)); me.wind(0, f, 1.4, 0, 1, 7, r=12, low=16, high=18); yield from me.play(Key(P['jab'].but(near=(17, -14), far=(-8, -9)), 7, 4)); yield from me.play(Key(P['low'].but(view='down', near=(8, -9), far=(5, -7), lean=-.45), 30, -5))
    c.film(go(), n=50); return c.sc.frames
def look(level, walk=0):
    c = Stage(96, 64); me = Dancer(c, 48 if not walk else 20, 50, level)
    def go():
        yield from me.stand(8 if walk else 60)
        if walk: yield from me.go(34, 1.6); yield from me.stand(40)
    c.film(go(), n=26 if walk else 40); return c.sc.frames[-1], black(c)
def black(c):
    g, q = c.sc.ground.load(), c.sc.frames[-1].copy(); p = q.load()
    for x in range(q.width):
        for y in range(q.height): p[x, y] = RGB['l'] if p[x, y] == g[x, y] or p[x, y] == RGB['g'] else RGB['k']
    return q
def lone(what, level):                              # an element alone on the grass
    c = Stage(60, 44); y = 34
    def go():
        yield
        if what == 'rip': rip(c, 30, y, 12, 0, 1.3, level)
        if what == 'gale': Gale(c, 8, y, 13, 1, 44, 1.1, level, 4.5)
        if what == 'twirl': f = Foe(c, 30, y); f.stunned = 99; twirl(c, f, 24, {1: 'Wyb', 2: 'Wso', 3: 'Wip'}[level])
        for _ in range(40): yield
    c.film(go(), n=30); return c.sc.frames
def cloth(level):                                   # a sleeve alone: hangs, is flung, falls
    c = Stage(80, 44); S = Sleeve(Weave(**WEAVE[level]), 1, (16, 36, 14), 1); H = [np.array((16., 36., 14.))]; [S.step(H[0], None) for _ in range(40)]
    def go():
        for i in range(40):
            f = max(0, min(1, (i - 4) / 6)); S.guide = None
            if 4 <= i < 12: S.grip = .9; S.taut = 1; S.flip = -1; S.want = S.out = 50; S.guide = lambda k: unroll([H[0], (66, 36, 14)], EASE['hang'](f), 11, S.width, ripple=2.0, t=i * .5, twist=.26)
            elif i == 12: S.right(); S.want = S.w.long; z = np.linspace(0, 1, N)[:, None]; S.O = S.P.copy(); S.O[:, :, 2] -= .6 * np.sin(z * 7) * z
            S.step(H[0], None); yield
    c.each.append(lambda sc, t: sc.put(Cell(ink(S.draw(0, 36)[0]), True), 0, 36, shadow=False)); c.film(go(), n=36); return c.sc.frames
def full():
    film = functools.lru_cache(None)(lambda n, l=2: globals()[n](l)); cut = lambda n, fr, l=2: [film(n, l)[i] for i in fr]; A = [look(l) for l in (1, 2, 3)]; B = [look(l, 1) for l in (1, 2, 3)]
    rows = [[a for a, _ in A] + [a for a, _ in B], [b for _, b in A] + [b for _, b in B], cut('far', (17, 20, 22, 23, 25)), cut('heavy', (20, 22, 26)) + cut('gale', (18, 20)), cut('wheel', (18, 20)) + cut('wheel', (25,), 1) + cut('wheel', (22,)) + cut('wheel', (25,), 3),
        cut('wrap', (13, 20, 32, 38)) + cut('blind', (24,)), cut('lift', (25, 33, 46, 50)) + cut('gale', (20,), 3), [cloth(2)[i] for i in (2, 6, 8, 11, 15)] + [cloth(l)[9] for l in (1, 3)]] + [[lone('rip', l)[i] for i in (1, 3, 7)] + ([lone('gale', l)[i] for i in (2, 6, 9)] if l > 1 else []) + [lone('twirl', l)[i] for i in (4, 12, 22)] for l in (1, 2, 3)]
    sheet(rows, OUT + '/big.png', 5); sheet(rows, OUT + '/one.png', 1); a, b = Image.open(OUT + '/big.png'), Image.open(OUT + '/one.png'); o = Image.new('RGB', (a.width, a.height + b.height + 8), (20, 20, 26)); o.paste(b, (4, 4)); o.paste(a, (0, b.height + 8)); o.save(OUT + '/shapes.png'); os.remove(OUT + '/big.png'); print(o.size)
def sheet(rows, path, k=5):
    H = sum(max(i.height for i in r) + 1 for r in rows); W = max(sum(i.width + 1 for i in r) for r in rows); o = Image.new('RGB', (W, H), (20, 20, 26)); y = 0
    for r in rows:
        x = 0
        for i in r: o.paste(i, (x, y)); x += i.width + 1
        y += max(i.height for i in r) + 1
    o.resize((W * k, H * k), 0).save(path)
if __name__ == '__main__':
    if len(sys.argv) > 2 and sys.argv[1] == 'mix':      # mix scene:frames[:level] ..., one row each
        film = functools.lru_cache(None)(lambda n, l: globals()[n](l)); sheet([[film(a.split(':')[0], int((a.split(':') + [2])[2]))[int(i)] for i in a.split(':')[1].split(',')] for a in sys.argv[2:]], OUT + '/look.png', 3)
    elif len(sys.argv) > 2:
        fr = globals()[sys.argv[1]](int(sys.argv[3]) if len(sys.argv) > 3 else 2); q = [fr[int(i)] for i in sys.argv[2].split(',')]; sheet([q[i:i + 3] for i in range(0, len(q), 3)], OUT + '/look.png', 4)
    else: full()
