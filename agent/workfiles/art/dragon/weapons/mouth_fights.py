# mouth_fights.py: the mouth's three against a big one, in a fight, and the kick's rule alone
from mouth_play import *
def strikes(c, me, f, to, at=0, speed=1.6):          # one gets to him and hits him once
    f.speed = speed; f.way = to; yield from wait(at)
    for _ in range(60):
        if f.hidden or abs(f.x - me.x) < 27 and abs(f.y - me.y) < 9 and me.m['lift'] < 2: break
        yield
    if not f.hidden: me.struck(1 if f.x < me.x else -1)
def sends(f, x, way, speed): f.x, f.way, f.speed = x, way, speed; f.y = way()[1]
def round_to(c, me, x, y, over, dir):                # by his own stick: past it on the far side, then he looks the other way
    strip.stick(1 if x > me.x else -1, -1); yield from me.go((x - me.x) * .5, over, run=True); strip.stick(1 if x > me.x else -1, 1); yield from me.go(x - me.x, y - me.y, run=True); strip.stick(1 if dir == 'right' else -1); yield from me.turn(dir); strip.stick()
def big_a(L):
    c, me = him(L, 34, 86); big = Foe(c, 150, 87, big=True); side = beside(c, 184, 28, False); E = comes(c, big, side, n=44)
    def g():
        c.go(E); strip.say('a big one comes'); yield from me.stand(4); r = yield from spits(me, c, L); strip.tap('light'); strip.say('his brow against it'); yield from brow(me, c, r); c.go(r.tumble(4, touch=stops_at(c, r, big))); strip.say('it stops at the big one, cracked'); yield from me.play(K(6, **FOLLOW)); yield from me.settle(8); yield from wait(18); strip.stick(1); yield from me.go(r.x - 38 - me.x); strip.stick(); strip.press('light', 2); strip.say('held: his breath, its cracks open'); yield from breathes(me, c, r, 2, 13); strip.let('light'); r.shake = 0; me.heat = 0
        strip.say('it still stands'); big.shake = False; yield from me.settle(8); strip.tap('heavy'); strip.say('he breaks it right before it'); big.stunned = 0; yield from breaks(c, me, r); big.hit(4, 0, 0, 70); big.shake = True; strip.say('every piece goes into it'); yield from me.settle(10); c.go(down(big)); yield from wait(22); big.shake = False; out(c); yield from home(me, 34, 86, run=True)
    return film(c, g(), 370)
def big_b(L):
    c, me = him(L, 108, 84); p = Pool(c, 66, 4, 1.5, (1, 0)); big = Foe(c, 150, 85, big=True); side = beside(c, 184, 28, False); E = comes(c, big, side, n=24)
    def g():
        c.go(E); strip.say('a big one comes'); yield from me.stand(24); big.speed = 1.7; big.way = lambda: (me.x + 34, me.y + 1)
        for i in range(3):
            strip.say(('the slap hardly moves it: it moves him', 'it comes on, he is not there any more', 'the last one down, it walks into it')[i])
            if i < 2: yield from kick(c, me, L, p); yield from wait(8)
        strip.tap('light'); yield from leap(c, me, L, p); yield from me.settle(5); me.full = .3; strip.say('it still comes'); yield from wait(6); strip.press('heavy', L); strip.say('held: his cheeks and throat fill'); yield from fills(c, me, L, 22); strip.let('heavy'); strip.say('straight down: up he goes'); c.go(after(29, falls(c, big))); yield from geyser(c, me, L, p); strip.say('twice in it, and it goes down'); yield from wait(8); out(c); strip.stick(1); yield from me.go(108 - me.x, 84 - me.y, run=True); strip.stick(); me.x, me.y = 108, 84; me.full = 1.; yield from me.settle(4); yield from dry(c, p)
    return film(c, g(), 370)
def falls(c, f, n=8): f.hit(2, 0, 0, 60); f.shake = True; yield from wait(n); f.shake = False; f.wreck(2.4)
def big_c(L):
    c, me = him(L, 34, 86); n = SIZE[L][0]; S = []; big = Foe(c, 92, 85, big=True); side = beside(c, 184, 28, False); E = comes(c, big, side, n=26)
    def g():
        c.go(E); strip.say('a big one comes'); yield from me.stand(24); strip.tap('light'); strip.say('a plate opens before it'); yield from bites(me, c, L, S, 36, 1); big.held_ = True; yield from me.settle(6); strip.tap('light'); strip.say('one more behind it: it cannot go back'); yield from bites(me, c, L, S, 41 + n, 2); me.heat = 0; yield from me.settle(8)
        for i in range(24): big.shake = i % 12 < 6; S[1][0].shakes = big.shake; yield
        big.shake = False; S[1][0].shakes = 0; strip.tap('heavy'); strip.say('both paws: the first shuts on it, then the next'); yield from slams(me); c.go(rows(c, S)); yield from me.play(K(9, **FOLLOW)); yield from me.settle(8); strip.say('it is down on its knee'); big.stunned = 90; big.held_ = True; yield from wait(8); strip.press('heavy', L); strip.say('held: he pours, the ground swells'); s = yield from swells(c, me, L); yield from wait(3); strip.let('heavy'); strip.say('let go: shut'); yield from slams(me); c.go(shuts(c, s, 1.3)); c.go(after(5, falls(c, big, 3))); yield from me.play(K(10, **FOLLOW)); me.heat = 0; yield from me.settle(10); yield from wait(10); out(c); yield from home(me, 34, 86)
    return film(c, g(), 370)
def fight_a(L):
    c, me = him(L, 34, 86); F = [Foe(c, 112, 87), Foe(c, 128, 84)]; A = [Foe(c, -60, 86, dir='right'), Foe(c, -90, 88, dir='right')]; B_ = [Foe(c, 260, y) for y in (76, 87, 97)]; side = beside(c, 176, 25); E = comes(c, *F, side, n=40)
    def g():
        c.go(E); strip.say('from both sides'); yield from me.stand(3); r = yield from spits(me, c, L); sends(A[0], -14, lambda: (me.x - 24, 87), 1.6); sends(A[1], -34, lambda: (me.x - 26, 85), 1.2); c.go(strikes(c, me, A[0], A[0].way, 0, 1.6)); strip.press('light', 1); strip.say('held: his breath on it'); yield from breathes(me, c, r, 1, 14); strip.let('light'); strip.tap('light'); strip.say('over the two ahead'); yield from brow(me, c, r); c.go(r.tumble(3, **crushed(r))); yield from me.play(K(6, **FOLLOW)); yield from me.settle(3); yield from wait(2)
        strip.say('round it, and back the way he came'); A[0].way = lambda: (min(96, me.x - 30), 87); A[1].way = lambda: (min(76, me.x - 50), 85); yield from round_to(c, me, r.x + 38, 86, -26, 'left'); yield from me.settle(3); strip.tap('light'); strip.say('his shoulder: over those behind him'); yield from shoulder(me, c, r, 10); c.go(r.tumble(3, -1, **crushed(r, -1))); yield from me.play(K(6, **FOLLOW)); yield from me.settle(3); yield from wait(2)
        for f, x in zip(B_, (214, 226, 220)): sends(f, x, lambda y=f.y, x=x: (158 + (x - 214), y), 1.1)
        yield from round_to(c, me, max(28, r.x - 38), 86, -26, 'right'); strip.press('heavy', L); strip.say('held: his breast against it, it grows'); yield from pushes(c, me, r, 1, on=1, stages=L); strip.stick(1); yield from me.go(r.x - 38 - me.x, run=True); strip.stick(); yield from me.settle(3); strip.tap('heavy'); strip.say('he rears, and it goes to pieces into them'); c.quick = 1; yield from breaks(c, me, r); yield from me.settle(7); out(c); yield from home(me, 34, 86, run=True); me.heat = 0; yield from wait(13)
    return film(c, g(), 370)
def fight_b(L):
    c, me = him(L, 72, 86); p = Pool(c, 48, 4, 1.5, (1, 0)); F = [Foe(c, 119, 87), Foe(c, 270, 85), Foe(c, -60, 86, dir='right'), Foe(c, -60, 84, dir='right'), Foe(c, 280, 88), Foe(c, 280, 84), Foe(c, 280, 87), Foe(c, -60, 85, dir='right')]; side = beside(c); E = comes(c, F[0], side, n=16)
    def g():
        c.go(E); yield from me.stand(1); sends(F[2], -14, lambda: (me.x - 24, 86), 2.4); c.go(strikes(c, me, F[2], F[2].way, 0, 2.4)); sends(F[1], 230, lambda: (me.x + 34, me.y), 1.6); strip.say('from both sides'); yield from me.stand(13); strip.say('one slap of melt: it throws him back'); yield from kick(c, me, L, p, F[:1]); yield from wait(3); strip.tap('light'); strip.say('down: ahead and behind at once'); yield from leap(c, me, L, p, far=12, die=F[1:3]); yield from me.settle(5); me.full = 1
        sends(F[3], -14, lambda: (me.x - 40, 85), 1.8); sends(F[4], 216, lambda: (me.x + 43, 88), 1.5); sends(F[5], 236, lambda: (me.x + 51, 85), 1.6); strip.stick(-1); yield from me.turn('left'); strip.stick(); strip.press('light', L); strip.say('held: he rides it back'); me.heat = 1; yield from me.play(K(6, 'both', hip=(-2, 2), chest=(-4, 0), head=(-6, -5), wing=.7, hot=2), K(1, chest=(6, 2), head=(10, 5), grin=1, hot=2)); yield from ride(c, me, L, p, 20, 26, L); strip.let('light'); me.heat = 0; yield from me.settle(5); me.full = 1
        strip.tap('heavy'); strip.say('a hard one: shot through those behind him'); yield from shot(c, me, L, p); yield from me.settle(5); sends(F[6], 214, lambda: (me.x + 26, 87), .9); sends(F[7], 40, lambda: (me.x - 32, 85), 2.6); F[7].x = -14; strip.press('heavy', L); strip.say('held: his cheeks and throat fill'); yield from fills(c, me, L, 21); strip.let('heavy'); strip.say('up over all of them, and down'); yield from geyser(c, me, L, p, F[6:]); yield from wait(4); out(c); strip.stick(-1); yield from me.go(72 - me.x, 0, run=True); strip.stick(1); yield from me.turn('right'); strip.stick(); me.x, me.y = 72, 86; me.full = 1.; yield from me.settle(4); yield from dry(c, p)
    return film(c, g(), 370)
def fight_c(L):
    c, me = him(L, 90, 86); n = SIZE[L][0]; S = []; T = []; F = [Foe(c, 142, 85), Foe(c, 186, 70), Foe(c, 190, 97)]; A = [Foe(c, -60, 86, dir='right'), Foe(c, -60, 82, dir='right'), Foe(c, -60, 90, dir='right')]; side = beside(c); E = comes(c, *F, side, n=24)
    def g():
        c.go(E); sends(A[0], -14, lambda: (me.x - 24, 86), 1.5); c.go(strikes(c, me, A[0], A[0].way, 0, 1.4)); strip.say('from both sides'); yield from me.stand(18); strip.tap('light'); strip.say('the lawn flies open under the first'); yield from bites(me, c, L, S, 36, 1); yield from me.settle(4); strip.stick(-1); yield from me.turn('left'); strip.stick(); A[0].way = lambda: (me.x - 52, 86); sends(A[1], -14, lambda: (18, 82), 1.); sends(A[2], -20, lambda: (14, 91), 1.); yield from wait(3); strip.tap('light'); strip.say('he turns: one on this side too'); yield from bites(me, c, L, T, 36, 3)
        strip.press('light', L); strip.say('held: he goes on pouring'); p = Pool(c, 60, 6, 1.5, (-1, 0)); yield from pours(c, me, T, p, L, 14); yield from me.settle(4); strip.stick(1); yield from me.turn('right'); strip.stick(); strip.tap('light'); strip.say('one more beyond the first: three stand'); yield from bites(me, c, L, S, 41 + n, 2); me.heat = 0; yield from me.settle(4); strip.tap('heavy'); strip.say('both paws: row after row it shuts'); yield from slams(me); c.go(rows(c, S)); yield from me.play(K(9, **FOLLOW)); yield from me.settle(6)
        G_ = [Foe(c, x, y) for x, y in ((250, 78), (262, 92), (274, 85))]; [setattr(f, 'way', lambda x=x, y=f.y: (x, y)) for f, x in zip(G_, (138, 148, 156))]; [setattr(f, 'speed', 2.2) for f in G_]; strip.press('heavy', L); strip.say('held: the ground swells under them'); c.go(rows(c, T, .5)); s = yield from swells(c, me, L, n=12); yield from wait(2); strip.let('heavy'); strip.say('let go: shut'); yield from slams(me); c.go(shuts(c, s, 1.3)); yield from me.play(K(10, **FOLLOW)); me.heat = 0; yield from me.settle(6); out(c); yield from home(me, 90, 86); yield from dry(c, *[q.pool for q in (s,) if hasattr(q, 'pool')])
    return film(c, g(), 370)
def rule_b(L):                                       # the kick alone, slowly: one in it; then nobody there: the same blow, the same way back
    c, me = him(L, 108, 84); p = Pool(c, 48, 4, 1.5, (1, 0)); f = Foe(c, 150, 85); E = comes(c, f, n=20)
    def g():
        c.go(E); strip.say('one before him'); yield from me.stand(22); strip.say('the slap burns it and throws him back'); yield from kick(c, me, L, p, [f], wind=9); yield from wait(12); strip.say('nobody there: the same slap, the same way'); yield from kick(c, me, L, p, wind=9); yield from wait(14); out(c); strip.say('that far from where he stood'); yield from wait(6); strip.stick(1); yield from me.go(108 - me.x); strip.stick(); me.x = 108; me.full = 1.; yield from me.settle(4); yield from dry(c, p)
    return film(c, g(), 370)
