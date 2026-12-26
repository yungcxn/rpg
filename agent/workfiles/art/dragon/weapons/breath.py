# breath.py: the second chapter, the breath: jaws, throat, belly; pure fire. a white heat, b i ate it back, c the kick. the fire: breath_fire.py, the jaws: breath_jaws.py
from arena import *
from breath_fire import *
from breath_jaws import *
from gullet_kit import Ground
from breath_clips import *
class Bare(Dragon):                                 # nobody: for the shapes alone
    def __init__(s, c): super().__init__(c, 20, 82, 1); s.hidden = True; s.steps_ = False
def shape_stream(L):
    """born, straight, the neck turns down and up the view, it goes hotter, he shuts his mouth"""
    c = Stage(); me = Bare(c); a = [0.]; S = Stream(c, lambda: (28, 78, 15, a[0], -1.1), L)
    def g():
        yield from wait(4); S.on = True; yield from wait(22)
        for i in range(12): a[0] = 26 * EASE['both']((i + 1) / 12); S.heat = max(S.heat, i / 12); yield
        yield from wait(6)
        for i in range(18): a[0] = 26 - 48 * EASE['both']((i + 1) / 18); S.heat = max(S.heat, min(L, 2) * i / 17); yield
        yield from wait(8)
        for i in range(8): a[0] = -22 + 22 * EASE['both']((i + 1) / 8); yield
        yield from wait(12); S.on = False; yield from wait(26)
    c.run(g(), n=120); c.sc._close(); return c.sc.frames[:120]
def done(c, g, n): c.run(g(), n=n); c.sc._close(); return c.sc.frames[:n]
def shape_splash(L):
    """it breaks on one body: orange, gold, snow; at 3 the white runs on through him"""
    c = Stage(); me = Bare(c); S = Stream(c, lambda: (28, 82, 15, 0, -1.1), L); e = Foe(c, 100, 83, big=True); e.stunned = 0
    def g():
        yield from wait(4); S.on = True
        for i in range(80):
            S.heat = min((1, 2, 2)[L - 1], max(0, (i - 20) / 24)); S.pierce = L == 3 and S.heat >= 2
            if S.touch: e.shake = True; e.stunned = 12
            yield
        S.on = False; yield from wait(5); e.shake = False; yield from wait(20)
    return done(c, g, 112)
def shape_gout(L):
    """three spits: orange, gold, snow; each leaves a fire"""
    c = Stage(); me = Bare(c)
    def g():
        yield from wait(3)
        for i, y in enumerate((74, 92, 82)): yield from gout(c, lambda y=y: (44, y, 14, (-14, 14, 0)[i], -1.1), L, min(i, L), n=11, end=lambda x, y, e, i=i: Little(c, x, y, L, min(i, L), .9, 60)); yield from wait(12)
    return done(c, g, 84)
def shape_home(L):
    """what a spit leaves burns, sways, lies down toward the jaws and runs home; the jaws are the white point"""
    c = Stage(); c.gold = True; me = Bare(c); m = lambda: (40, 78, 13); F = [Little(c, x, y, L, (0, 0, 1)[L - 1], z) for x, y, z in ((92, 72, 1), (122, 90, 1.25), (74, 96, .8), (146, 74, 1.1), (108, 62, .9))[:2 + L]]; n = [0.]
    def core(sc, t):
        k = sum(f.eaten is not None for f in F); n[0] += (k - n[0]) * .3
        if n[0] > .2: g = {}; drop(g, 40, -13, 1.2 + n[0] * .55, .5, -3, 'WWsso', 3, t); sc.put(Cell(ink(g), True), 0, 78, shadow=False, z=3)
    c.each.append(core)
    def g(): yield from wait(34); [f.home(m, i * 4) for i, f in enumerate(F)]; yield from wait(60)
    return done(c, g, 96)
def shape_wide(L):
    """the whole third before him"""
    c = Stage(); me = Bare(c); w = Wide(c, lambda: (34, 66, 14, 0, -1.0), L, (3, 5, 7)[L - 1], (26, 36, 44)[L - 1], heat=(0, 1, 1)[L - 1])
    def g(): yield from wait(4); yield from w.run(12); yield from wait(80)
    return done(c, g, 96)
def arms(L):
    """he stands, walks, breathes once so the teeth are seen against it, turns and goes home"""
    c = Ground(); me = Breath(c, 50, 82, L); S = me.breathe()
    def g():
        strip.say(('the lower jaw juts out, four tusks', 'iron over the jaws, a sack that swells', 'jaws split past the eyes, a white heart')[L - 1]); yield from me.stand(26)
        strip.stick(1); yield from me.go(26); strip.stick()
        def draw_in(i, n): me.glow = 3 * i / n; me.heat = (0, 1, 2)[L - 1] * i / n
        def pump(n):
            for i in range(n): draw_in(i + 1, n); yield
        strip.tap('light'); c.run_ = True; q = me.play(Key(dict(hip=(-1, 1), chest=(-3, 0), head=(-4, -3), wing=.35, tail=.3, mane=.4, hot=1.5), 9, how='both'))
        for i, _ in enumerate(q): draw_in(min(9, i + 1), 9); yield
        yield from me.play(Key(dict(hip=(1, 0), chest=(2, 2), head=(4, 2), grin=1, wing=-.2, hot=2, fn=(3, 0)), 3, how='into')); me.fire = True; S.heat = me.heat; S.on = True
        for i in range(16): me.part_ = min(1, (i + 1) / 4); me.m['head'] = (4 + .8 * math.sin(i * 1.7), 2 + .5 * math.sin(i * 2.3)); me.glow = 3 - i * .16; L == 3 and i % 3 == 0 and c.lit(me.x + 8, me.y + 2, 22, 4); yield
        S.on = False; me.fire = False; me.glow = me.part_ = 0; yield from me.settle(8); yield from me.turn('left'); strip.stick(-1); yield from me.go(50 - me.x); strip.stick(); yield from me.turn('right'); me.x = 50; yield from me.stand(6)
    c.run(g(), n=128); c.sc._close(); return c.sc.frames[:128]
def blow(*ks):
    """one blow as a black block, no effect: five poses, each held 10 frames"""
    def fn(L):
        c = Stage(); me = Breath(c, 84, 84, L); me.tint = {v: 'k' for v in 'kwnruglosbiypeWEmj'}; me.spit = False
        def g():
            for p, go in ks: yield from me.play(Key(p, 3, go, 'both')); yield from wait(8)
        c.run(g(), n=len(ks) * 11); c.sc._close(); return c.sc.frames[:len(ks) * 11]
    return fn
# a: the third gout, up from below: neck coiled to the ground, then thrown up under them. b: what he ate comes out: he swells, rears, falls onto his forepaws. c: the blast shoves him back
pose_a = blow((dict(hip=(0, -1), chest=(-2, 4), head=(-6, 9), wing=.2, tail=.4), -1), (dict(hip=(-2, -2), chest=(-4, 7), head=(-3, 13), wing=-.6, tail=.8), -2), (dict(hip=(1, 1), chest=(3, 2), head=(9, 4), grin=1, wing=-.8, tail=0, fn=(4, 0)), 5), (dict(hip=(0, 3), chest=(3, -4), head=(6, -12), grin=1, wing=.6, tail=-.6, fn=(5, 5)), 3), (dict(hip=(0, 1), chest=(1, 0), head=(2, -5), wing=.2, tail=-.2), 0))
pose_b = blow((dict(hip=(0, 1), chest=(-1, 1), head=(-5, 2), wing=.1, tail=-.3), 0), (dict(hip=(-3, 4), chest=(-6, -5), head=(-10, -10), wing=.8, tail=.5, fn=(3, 6), ff=(3, 4), mane=.8), -3), (dict(hip=(-2, 5), chest=(-5, -9), head=(-7, -13), grin=1, wing=1, tail=.2, fn=(6, 10), ff=(6, 8), mane=1), 0), (dict(hip=(3, -3), chest=(5, 6), head=(10, 9), grin=1, wing=-.7, tail=.9, fn=(6, 0), ff=(6, 0), mane=-.4), 6), (dict(hip=(1, 1), chest=(3, 4), head=(5, 8), wing=-.3, tail=0), 0))
pose_c = blow((dict(hip=(2, 1), chest=(3, 5), head=(3, 8), wing=-.3, tail=-.4, fn=(5, 0), ff=(5, 0)), 0), (dict(hip=(3, -1), chest=(1, 7), head=(-4, 10), wing=-1, tail=-.6, fn=(6, 0), ff=(6, 0), hn=(-3, 0), hf=(-3, 0)), 0), (dict(hip=(-4, 5), chest=(-5, 2), head=(2, 6), grin=1, wing=1, tail=1, fn=(9, 0), ff=(9, 0), hn=(4, 0), hf=(4, 0)), -8), (dict(hip=(-6, 7), chest=(-7, -2), head=(-2, 1), grin=1, wing=1, tail=.6, fn=(8, 5), ff=(8, 3), hn=(5, 0), hf=(5, 0)), -10), (dict(hip=(-2, 4), chest=(-2, 3), head=(-1, 4), wing=.3, tail=.2, fn=(2, 0), ff=(2, 0)), -4))
SCENES = dict(pose_a=pose_a, pose_b=pose_b, pose_c=pose_c, arms=arms, light_a=light_a, heavy_a=heavy_a, light_b=light_b, heavy_b=heavy_b, light_c=light_c, heavy_c=heavy_c, big_a=big_a, big_b=big_b, big_c=big_c, fight_a=fight_a, fight_b=fight_b, fight_c=fight_c, shape_stream=shape_stream, shape_splash=shape_splash, shape_gout=shape_gout, shape_home=shape_home, shape_wide=shape_wide); LEVELS = dict(big_a=(2,), big_b=(2,), big_c=(2,), fight_a=(3,), fight_b=(3,), fight_c=(3,), pose_a=(2,), pose_b=(2,), pose_c=(2,))
