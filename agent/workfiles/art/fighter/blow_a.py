# blow_a.py: set a, Stand Still. its endings: light 1 the grass goes flat and takes their feet, 2 the needles shoot up under them, 3 the dew falls and
# every poke lands at once; heavy 1 driven down the furrow, stands, tips over, 2 ink: the row goes with the land, 3 he is back in his stance, then the land opens; big: needles out of its back; fight: three furrows
from blow_play import *
def open_hand(c, me, mode, n=8): yield from me.play(Key(OPENS, 3, how='snap')); me.go_(mode); yield from me.play(Key(OPENS, n)); yield from me.settle(6)
def flat(c, me, F):                                  # light 1, held and let go: the wave of laid grass runs out, who stands in it loses his feet when it reaches him
    def g():
        done = []
        for _ in range(16):
            w = wave_at(me.mt + 1)
            for f in F:
                d = math.hypot(f.x - me.px0, (f.y - me.py0) / FLAT) - 9
                if f not in done and d <= w: done.append(f); s = 1 if f.x > me.x else -1; touch(c, me, f, 0); c.burst('turf', f.x - 8 * s, f.y + 1, 4, 7, 2.4, 0 if s > 0 else 180, 80, lift=1.6, shape='leaf', rest=4, glow=False); fly(c, f, s * 15, 10, 11, 190, dy=5 if f.y > me.y else -5, wait=1)
            yield
    yield from me.play(Key(PRE['shove'].but(near=(-15, 0), feet=((-11, 0), (9, 0))), 4, how='both')); me.go_('wave'); me.p = LETGO; c.jolt = 3; c.go(g()); yield
    yield from me.play(Key(LETGO, 13)); yield from me.settle(6)
def spiked(c, me, F):                                # light 2: they are held up on the needles, black all round, then break off them
    def one(f):
        yield; touch(c, me, f, 0); f.tok = object(); f.grip = True; f.stunned = 40; f.over = [pinned(f)]; s = 1 if f.x > me.x else -1
        for i in range(17): f.lift = 21 * (1 - (1 - min(1, (i + 1) / 4)) ** 2) - max(0, i - 11) * .8; f.stunned = 20; f.turn = s * min(20, i * 6); yield
        gone(c, f, s * 1.3)
    for f in F: c.go(one(f))
    c.jolt = 4; yield from open_hand(c, me, 'spike', 14)
def falls(c, me, F, out=False):                      # light 3: the dew drops, and all he gave them lands in one frame. out: thrown the way they came
    def one(f, i):
        s = 1 if f.x > me.x else -1; f.held_ = False; f.lean = 0; touch(c, me, f, 0); f.over = []; put(c, lambda k: burst('b3' if i % 2 else 'b2', 3, .8, (0, 1, 1, 2)[min(3, k)]), f.x - 2 * s, f.y - 2, f.lift + 9, -.9, 4, s); yield; yield
        fly(c, f, s * ((44, 30, 52)[i % 3] if out else 20), (6 if out else 2) + 8 * (i % 2), 13 if out else 9, 420 if out else 60)
    for i, f in enumerate(F): c.go(one(f, i))
    c.jolt = 5; yield from open_hand(c, me, 'wave' if out else 'drop')
def driven(c, me):                                   # heavy 1: the first ploughs the furrow with its feet and is its end from the touch on; who stands behind is pushed before it; there they stand, tip over
    def take(f, i, cut):
        f.tok = object(); f.grip = True; ahead_ = 19 * i
        def g():
            f.dir = 'left' if me.f > 0 else 'right'
            for k in range(13): f.x = cut.tip() + (ahead_ - 7) * me.f; t = cut.k(); f.lean = -.4 * (1 - t) * me.f; f.stunned = 12; k % 2 or i or c.burst('turf', f.x + 6 * me.f, f.y + 1, 2, 2, 1.6, 180 if me.f < 0 else 0, 70, lift=1.6, shape='chip', rest=5, glow=False); yield
            f.lean = 0
            for k in range(8 + i * 4): f.stunned = 12; yield
            for k in range(5): f.turn = 14 * (k + 1); f.lift = 1; yield
            c.thud(f.x, f.y, .6); gone(c, f, .5)
        c.go(g())
    return take
def swept_on(c, me):                                 # heavy 2: the land takes the row along, each higher than the last
    return lambda f, i, cut: fly(c, f, (150 if i else 60 + 12 * i) * me.f * .6, 16 + 9 * i, 15 + 2 * i, 330)
def opens(c, me, F, L=130, w=19, n=12, x=None, torn=12):     # heavy 3: he stands again, nothing has happened; the dew falls, then the land opens under all of them
    keys.say('he stands again. nothing has happened'); yield from me.settle(6); yield from me.stand(n); me.go_('drop'); cut = Cut(c, x or me.x + 20 * me.f, me.y + 2, 3, L, w, me.f, run=7, stay=34, up=1.5, torn=torn); c.jolt = 7; keys.say('then the land opens')
    def one(f):
        while (cut.tip() - f.x) * me.f < 2: yield
        touch(c, me, f, 0); f.over = []; f.held_ = False; f.grip = True; f.tok = object(); f.lean = 0; y, l = f.y, f.lift; c.burst('turf', f.x, f.y, 3, 6, 2, -90, 90, lift=2, shape='leaf', rest=4, glow=False)
        for k in range(5): f.lift = l + 9 * math.sin((k + 1) / 5 * 2); f.turn += 16 * me.f; f.y = y + (me.y + 3 - y) * (k + 1) / 5; yield
        l = f.lift; f.sink_ = 0
        for k in range(12): d = l - .55 * k * k; f.lift = d; f.turn += 9 * me.f; f.over = [lambda q, d=d: {}]; f.cutoff = d; yield
        f.hidden = True
    for f in F: c.go(one(f))
    yield from me.stand(19)
class Sinker(Foe):                                   # a foe that can fall into the cut: what is under the near lip is not seen
    cutoff = None; perch = 0                         # perch: it stands on the needles, that high
    def cell(s):
        q = super().cell()
        if s.cutoff is not None and s.cutoff < 0: q = Cell({(x, y): c for (x, y), c in q.px.items() if y - s.cutoff <= 5}, q.glow)
        return q
def big_ends(c, me, b):                              # big: the needles go through it and stand out of its back; it stands; he is back in his stance; then it breaks
    s = me.f; me.pull(); yield; yield from land(me, Key(HIGH, 3, 12, 'into', 'n')); x, _, _ = me.at(me.man().handat[0]); b.x += max(-6, min(6, x + 10 * s - b.x)); touch(c, me, b, 4); c.jolt = 6; t0 = c.t
    SNAP = [None]; TURN = (1, 4, 0, 5, 2, 3); NEEDLES = ((-58, 17), (-40, 25), (-24, 33), (-8, 38), (8, 33), (24, 24))
    def off(i): return -1 if SNAP[0] is None else c.t - SNAP[0] - TURN.index(i)      # how long ago this one snapped
    def bits(sc, t):                                 # what snaps off drops, lies flat, crumbles
        if SNAP[0] is None: return
        for i, (a, l) in enumerate(NEEDLES):
            e = off(i)
            if not 0 <= e < 15: continue
            r = math.radians(a); m = 6 + l * .66; h0 = 13 - m * math.sin(r); h = max(1, h0 + .6 * e - .5 * e * e); q = min(1, (h0 - h) / max(1, h0 - 1)); d = math.radians(a * (1 - q)); u, v = math.cos(d) * l * .34, math.sin(d) * l * .34
            px = {}; fill(px, [(-u, -v - 1.1), (u, v), (-u, -v + 1.1)], 'n'); px = ink(px); px = {p: w for p, w in px.items() if e < 10 or noise2(p[0] // 2, p[1], i) > (e - 9) / 6}
            sc.put(Cell({(x * s, y): w for (x, y), w in px.items()}, True), b.x + (3 + m * math.cos(r) + min(e, 6) * .7) * s, b.y + (i % 3) * 3 - 2, lift=h, shadow=False, z=1)
    c.each.append(bits)
    def fan(k):                                      # black needles out of its back, a red root, longest in the middle
        px = {}; g = min(1, (k + 1) / 3) * (1 if k < 40 else 0)
        for i, (a, l) in enumerate(NEEDLES):
            l *= .3 if off(i) >= 0 else 1; u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); [fill(px, [(6 * u - v * w, 6 * v + u * w), ((6 + l * g * f) * u, (6 + l * g * f) * v), (6 * u + v * w, 6 * v - u * w)], t) for t, f, w in (('n', 1, 2.4), ('k', .92, 1.4))]
        return ink(px)
    n = b.hits; b.stunned = 90; put(c, lambda k: fan(k) if not b.hidden else None, b.x + 3 * s, b.y - 1, 13, -.6, 60, s); yield; yield from me.play(Key(HIGH, 12)); keys.say('it stands. he is done with it'); yield from me.settle(8); yield from me.stand(9); SNAP[0] = c.t; yield from me.stand(7); gone_big(c, b, s)
def fan3(c, me, F, b, inkn=3):                       # fight: two furrows, a strip of standing grass between them
    def take(f, i, cut):
        if f is b: gone_big(c, b, me.f, (3.2, 4))
        else: fly(c, f, 46 * me.f, 26 + 8 * i, 18, 400, dy=(-10, 0, 9)[i % 3])
    yield from the_blow(c, me, [b] + F, 112, 11, 'big', 14, inkn, 1.1, 7, take, pose=HIGH, up=1.2, slopes=(-.05, .03), offs=(-15, 15), stay=20, per=13)
# the endings alone, for blow/ends.png
def t_(fn, level, r, foes, x=60, big=False, hung=0):
    c = Meadow(); me = Waiter(c, x, 70, level); me.grow(r, 6); F = [Sinker(c, a, y, big=big and i == 0, dir='left' if a > x else 'right') for i, (a, y) in enumerate(foes)]
    if hung: [(setattr(f, 'grip', True), setattr(f, 'lift', 8 + 9 * (i % 2))) for i, f in enumerate(F)]
    def go(): yield from me.stand(14); yield from fn(c, me, F); yield from me.stand(6)
    return c.film(go(), 6)
ENDS = {'light 1': (lambda: t_(flat, 1, 44, ((100, 66), (112, 76), (48, 74)), 80), (22, 27)), 'light 2': (lambda: t_(spiked, 2, 42, ((112, 66), (48, 74)), 80), (22, 30)), 'light 3': (lambda: t_(falls, 3, 46, ((112, 66), (46, 74), (122, 76)), 80, hung=1), (19, 23)),
    'heavy 1': (lambda: t_(lambda c, me, F: the_blow(c, me, F, 62, 12, take=driven(c, me)), 1, 30, ((100, 71),)), (18, 34)), 'heavy 2': (lambda: t_(lambda c, me, F: the_blow(c, me, F, 92, 14, inkn=3, take=swept_on(c, me)), 2, 38, ((100, 71), (126, 67), (150, 74))), (24, 31)),
    'heavy 3': (lambda: t_(lambda c, me, F: opens(c, me, F, 120, 20), 3, 50, ((94, 69), (118, 74), (142, 68)), 50), (38, 46)), 'big': (lambda: t_(lambda c, me, F: big_ends(c, me, F[0]), 2, 40, ((104, 70),), big=True), (24, 53)), 'fight': (lambda: t_(lambda c, me, F: fan3(c, me, F[1:], F[0]), 3, 50, ((92, 70), (122, 62), (140, 78)), 44, big=True), (24, 32))}
if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    from PIL import Image
    def one(n): fn, fr = ENDS[n]; f = fn(); return [f[min(i, len(f) - 1)] for i in fr]
    import multiprocessing as mp
    with ProcessPoolExecutor(8, mp_context=mp.get_context('fork')) as ex: R = list(ex.map(one, ENDS))
    o = Image.new('RGB', (4 * 178 * 2, 4 * 102 * 2), (40, 40, 48))
    for i, ims in enumerate(R):
        for j, im in enumerate(ims): o.paste(im.resize((352, 200), 0), ((i % 2 * 2 + j) * 356, i // 2 * 204))
    o.save(f'{ROOT}/agent/scratch/fighter/blow/ends.png')
