# fall_fights.py: the big foe (2) and the fight (3) of the three splashes. the big one is not thrown: slabs, wall and swell break on it and it goes to its knees
from fall_play import *
from slash_fights import swung
GREAT = {'break': 'it breaks as far as it can', 'crown': 'earth and fire, higher than he is', 'swell': 'the grass rolls out of sight'}
def kneels(f, n=6):                                 # its legs give way: it goes down behind the edge of the grass, no frame of its own is bent (exhale_play.kneels)
    own = f.cell; f.sunk = 0
    def cell(): q = own(); return Cell({(x, y + f.sunk): v for (x, y), v in q.px.items() if y + f.sunk <= 0}, q.glow)
    f.cell = cell
    for i in range(n): f.sunk = math.floor(6 * EASE['into']((i + 1) / n) + .5); yield
    f.shake = False; f.c.jolt = max(f.c.jolt, 2); [puffs(f.c, f.x + 9 * w, f.y + 1, 6, w, 2, 16, 1.4) for w in (-1, 1)]
def breaks_on(c, kind, small=False):                # what reaches the big one stops there: it is parted, goes up its front and off to both sides
    def do(f, B):
        w = 1 if f.x > B.X else -1; f.shake = True; n = 1 if small else 2; x = f.x - 9 * w
        for i, (vx, vy, vu, k) in enumerate(((-.7, .5, 3.1, 1), (.5, -.6, 3.7, 3), (-1.2, -.3, 2.4, 4), (.3, .8, 2.7, 2))[:2 * n]): Clod(c, x, f.y + (3 if vy > 0 else -3), 9, vx * w, vy, vu, k, kind != 'swell' and i % 2 == 0, .25, 9)
        [puffs(c, x, f.y + s * 5, 5 + 2 * n, -w, 2, 15, 1.6) for s in (-1, 1)]; c.burst('ember', x, f.y, 10, 6 * n, 1.8, 180 if w > 0 else 0, 130, lift=1.6, life=18); crumbs(c, x, f.y, 5 * n, 5, 1.4, 2.6)
        if small: go_(c, (setattr(f, 'shake', i < 9) for i in range(10)))
        else: f.stunned = 90; go_(c, kneels(f))
    return do
def held(c, me, T, L, kind, text, hover=4, short=8, last=True):
    strip.press('heavy', 2); strip.say('held: his wings keep him up there')
    yield from fallen(c, me, T, L, kind, None, hover, pre=lambda: (strip.let('heavy'), strip.say('let go: he comes down turning')), short=short, last=last, after=lambda B: strip.say(text))
def big(kind):
    def go(L):
        c, me, T = staged(L, 54); G = foe(c, 106, 85, True); G.hp = 60; N = [off(foe(c, 300, y)) for y in (74, 97)]; [setattr(f, 'hp', 2) for f in N]; end = [0]
        def hit(n, vx): return lambda: [cutat(c, f, 20 if vx < .7 else -40, n, vx, stun=40) for f in ringed(c, me.x, me.y, 56)]
        def last(): end[0] = 1; [cutat(c, f, 20, 99, 1.6, 0, size=2.4) for f in ringed(c, me.x, me.y, 58)]
        def g():
            yield from enter(c, G, n=18); off(G); T.heat = .6; strip.tap('light'); strip.say('a big one: two cuts, the edges are sky blue'); yield from both(across(c, me, T, L, hit(1, .5)), heat(T, 1.1, 14)); strip.tap('light'); yield from both(back_over(c, me, T, L, hit(1, .5)), heat(T, 1.8, 10))
            G.stunned = 60; c.rock = breaks_on(c, kind, True); strip.tap('heavy'); strip.say('tapped: a small one breaks on it, and it stands'); yield from leapt(c, me, T, L, kind)
            for f, wx in zip(N, (100, 104)): send(f, 214, wx, f.y, 2.9)
            strip.stick(-1); strip.say('steps back: the edge of it shall meet the big one'); yield from me.go(-18, 0, turn=False); strip.stick()
            G.stunned = 70; c.rock = breaks_on(c, kind); yield from held(c, me, T, L, kind, 'the great one: it goes to its knees', last=False)
            yield from wait(3); tidy(c)
            if kind == 'swell': c.rock = None; G.hp = 1; strip.tap('heavy'); strip.say('and once more, only an ember: enough'); yield from leapt(c, me, T, L, kind, 99)
            else: strip.tap('light'); strip.say('and one cut is enough'); yield from (across if kind == 'break' else back_over)(c, me, T, L, last)
            T.heat = None; yield from homeward(me, 54)
        return closing(c, g(), 280, 4)
    return go
def crowd(c, *P, hp=2): F = [off(foe(c, 300, y, b)) for _, _, y, b in P]; [setattr(f, 'hp', 9 if f.big else hp) for f in F]; return F, lambda v=3.: [send(f, x, wx, y, v) for f, (x, wx, y, _) in zip(F, P)]
def fight_a(L):
    """three cuts, white, the fall between those who come from both sides; then the leap with nobody there"""
    c, me, T = staged(L, 56); A, B, P = foe(c, 104, 75), foe(c, 110, 94), foe(c, 193, 62); A.hp = B.hp = 5; F, come = crowd(c, (216, 134, 78, 0), (-18, 42, 74, 0), (232, 126, 97, 0), (-34, 50, 98, 0), (246, 142, 87, 1))
    def g():
        yield from enter(c, A, B, P, n=14); [off(f) for f in (A, B, P)]; T.heat = .6; strip.say('three cuts on the beat, and the edges are white'); yield from swung(c, me, T, L, 3); come(2.4)
        yield from held(c, me, T, L, 'break', GREAT['break'], last=False); yield from homeward(me, 56)
        strip.tap('heavy'); strip.say('nobody there: the same leap, small'); yield from leapt(c, me, T, L, 'break'); tidy(c); T.heat = None; yield from me.stand(20)
    return closing(c, g(), 300, 12)
def fight_b(L):
    """one cut and the leap, for two; then the whole chain, and the crown for all who come"""
    c, me, T = staged(L, 60); A, B, P = foe(c, 104, 78), foe(c, 112, 93), foe(c, 190, 66); A.hp = B.hp = 3; M, first = crowd(c, (214, 104, 76, 0), (228, 112, 94, 0), hp=6); F, come = crowd(c, (216, 130, 74, 0), (-16, 52, 76, 0), (230, 124, 98, 0), (-30, 60, 96, 0), (242, 136, 86, 1))
    def g():
        yield from enter(c, A, B, P, n=14); [off(f) for f in (A, B, P)]; T.heat = .6; strip.say('one cut, and the leap'); yield from swung(c, me, T, L, 1); strip.tap('heavy'); strip.say('a small splash for two'); yield from both(leapt(c, me, T, L, 'crown'), iter_later(16, first))
        [off(f) for f in M]; strip.say('three cuts: white'); yield from swung(c, me, T, L, 3); come(2.4)
        yield from held(c, me, T, L, 'crown', GREAT['crown'], short=13); T.heat = None; yield from homeward(me, 60)
    return closing(c, g(), 300, 4)
def fight_c(L):
    """two cuts, he turns and walks on with it, then the ground takes all of them along; then the leap with nobody there"""
    c, me, T = staged(L, 50); A, B = foe(c, 100, 76), foe(c, 106, 94); A.hp = B.hp = 3; M, first = crowd(c, (214, 40, 80, 0), (-16, 110, 93, 0), (236, 60, 90, 0)); F, come = crowd(c, (216, 136, 73, 0), (-16, 46, 75, 0), (228, 128, 98, 0), (-28, 54, 97, 0), (240, 142, 85, 1))
    def g():
        yield from enter(c, A, B, n=14); [off(f) for f in (A, B)]; T.heat = .6; strip.say('two cuts'); yield from swung(c, me, T, L, 2); first(2.6)
        strip.press('light'); strip.stick(1); strip.say('held: he turns and walks on with it'); yield from both(wheel(c, me, T, L, 3, 14, 14), heat(T, 2.6, 30)); strip.let('light'); strip.stick(); come(2.5)
        yield from held(c, me, T, L, 'swell', GREAT['swell'], last=False); yield from homeward(me, 50)
        strip.tap('heavy'); strip.say('nobody there: it rolls all the same, small'); yield from leapt(c, me, T, L, 'swell'); tidy(c); T.heat = None; yield from me.stand(14)
    return closing(c, g(), 300, 4)
def iter_later(n, fn): yield from wait(n); fn()
