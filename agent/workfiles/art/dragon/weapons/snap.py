"""the leap, round 4 (chapter 9, was 10): comet.py's bite you see without anything that looks for a foe or turns him. every bite is a spot ahead of where he stands and looks, in px from his feet: FIRST, SECOND, HOP and THIRD. heavies, coat and the great jaws are comet's as they are"""
from comet import *
import comet_moves
FIRST, SECOND, AHEAD, HOP, THIRD = 46, 50, 15, 24, 41
TEXT4 = ('he bites, and a bigger one with him', 'again, slanting up out of the ground', 'a leap ahead, and both shut', 'and once more')
spot = lambda me, d, y=0: types_(x=me.x + d * me.f, y=me.y + y, high=9, lift=0, big=False)
def teeth(c, me, e):                                 # his own jaws: whoever is between them, if anybody
    me.gape = .12
    for f in live(c.foes):
        if abs(f.x - e.x) < 12 + 4 * f.big and abs(f.y - e.y) < 10: f.hit(.4 * me.f, 0, 0, 30, size=.7); slashmark(c, f, 78 if me.f > 0 else 102, 8)
inside = lambda c, J: [f for f in live(c.foes) if abs(f.x - J.x) < J.R * .9 + 8]
def first(c, me, L, T=TEXT4):
    key('light', T, 0); f, e = me.f, spot(me, FIRST); J = Jaws(c, me.x + 34 * f, e.y + 1, 20, L, 0, f); x, _ = aim(me, DOWN_, e); x0 = J.x
    def g(i): u = (i + 1) / 7; J.grow(u); J.x = lerp(x0, e.x + 7 * f, u ** 2); J.up = lerp(20, 8.5, u); J.open = u * .8
    yield from to(me, REAR, 7, 1, x=me.x - 3 * f, how='both', hold=.8, fn=g); alight(me); yield from to(me, DOWN_, 2, 1, x=x, how='into'); torn_turf(c, me.x + 10 * f, me.y + 1, f, .5, L); teeth(c, me, e); J.x = e.x + 7 * f; J.back = True; yield
    yield from to(me, PULL, 3, .5, x=min(x * f, (e.x - (36 + J.R * .4) * f) * f) * f, how='out', fn=lambda i: J.grow((.9, 1, 1)[i]))
    bitten(c, J, inside(c, J), 1.1 * f); yield; yield; yield; big_ = J.open > .12; big_ or J.end(); yield from to(me, {**PULL, 'head': (2, 1)}, 2, .3, how='both'); big_ and J.end(); alight(me, False)
def second(c, me, L, T=TEXT4):
    key('light', T, 1); f, e = me.f, spot(me, SECOND, -1); x, _ = aim(me, DIG, e, 25); e.x += AHEAD * f; J = Jaws(c, e.x + 3 * f, e.y + 3, 1, L, 8, f, 1.); J.floor = 3; hx = J.x - .52 * J.R * f
    def swing(a): r = math.radians(a); J.ang = a; J.x = hx + .56 * J.R * math.cos(r) * f; J.up = 1 + .56 * J.R * math.sin(r)
    yield from to(me, DIG, 6, .5, x=x, how='both', hold=.8, fn=lambda i: (J.grow((i + 1) / 6), swing(4 + 2 * i))); alight(me); torn_turf(c, hx - 4 * f, J.y + 2, -f, .9, L); torn_turf(c, hx + 14 * f, J.y + 2, f, .9, L); yield from to(me, RIP, 3, .2, x=x + 2 * f, how='into', fn=lambda i: swing((18, 25, 34)[i]))
    swing(38); q = J.x; J.x = e.x; bitten(c, J, inside(c, J), .9 * f, 2.6); J.x = q; yield; swing(41); yield; swing(42); yield; big_ = J.open > .12; big_ or J.end(); yield from to(me, {**RIP, 'head': (3, -4)}, 3, .4); big_ and J.end(); alight(me, False)
def third(c, me, L, kill=True, T=TEXT4, gather=6):   # low, then one leap ahead: he flies at the open mouth from behind it, and as he lands and snaps, it shuts before him
    key('light', T, 2); f = me.f; x1 = me.x + HOP * f; J = Jaws(c, x1 + THIRD * f, me.y + 1, 9, L, 0, f, 1.06); J.back = True
    yield from to(me, LOW, gather, .6, how='both', hold=1, fn=lambda i: J.grow(.7 * (i + 1) / gather)); alight(me); takeoff(c, me)
    yield from leap(me, x1, me.y, 13, 6, [(.3, OFF, .8), (.8, REAR, 1), (1, {**DOWN_, 'hip': (0, 0), 'chest': (4, 0), 'head': (4, 0)}, .9)], 0, lambda i: J.grow(.7 + .05 * (i + 1)))
    torn_turf(c, x1 + 10 * f, me.y + 1, f, .9, L, 1.3); yield from to(me, DOWN_, 1, .3, lift=0, how='into'); teeth(c, me, spot(me, 34)); bitten(c, J, inside(c, J), 1.4 * f, .6, kill=kill and L < 3); yield; yield; yield
    if L == 3 and J.open < .12: T and len(T) > 3 and T[3] and strip.say(T[3]); yield from again(c, me, J, inside(c, J), kill)
    J.end(); alight(me, False); yield from to(me, {**SKID, 'wing': .5}, 5, .2, lift=0, how='both')
def chain(c, me, L, kill=True, T=TEXT4):
    yield from first(c, me, L, T)
    if L > 1: yield from second(c, me, L, T)
    yield from third(c, me, L, kill, T)
def waits(c, me, L, dx, still=26):                   # held: they open at one distance ahead of him, go along as he creeps, and shut there when he lets go
    strip.press('light'); J = Jaws(c, me.x + 40 * me.f, me.y + 1, 9, L, 0, me.f, 1.04); J.dim = 1.; J.rag = .4; far = 40 + 2 * L + .58 * J.R; n = c.t
    def at(sc, t): J.gone is None and J.shut_ is None and (J.grow(min(1, (t - n) / 26)), setattr(J, 'open', (.25 + .75 * min(1, (t - n) / 26)) * (.93 + .07 * math.sin(t * .4))), setattr(J, 'x', me.x + far * me.f), setattr(J, 'dim', max(.2, 1 - (t - n) / 34)))
    c.each.append(at); strip.stick(me.f); yield from me.go(dx, hold=CREEP, speed=.6, turn=False); strip.stick(); me.m = CREEP(dict(gait.REST), 0); me.calm = False
    for i in range(still): me.m = CREEP(dict(gait.REST), i); me.p = None; yield
    strip.let('light'); strip.say('let go: it shuts on whoever stands in it'); alight(me); J.dim = 0.; yield from to(me, DOWN_, 2, .1, x=me.x - 3 * me.f, how='into'); bitten(c, J, inside(c, J), .6 * me.f, kill=L < 3); yield; yield; yield
    if L == 3: yield from again(c, me, J, inside(c, J))
    J.end(); alight(me, False)
def back(me, x, dir='right', speed=1.5):             # the stick takes him there, and turns him
    s = 1 if x > me.x else -1; strip.stick(s); yield from face(me, 'right' if s > 0 else 'left'); yield from me.go(x - me.x, me.home[1] - me.y, run=True, speed=speed)
    if me.dir != dir: strip.stick(1 if dir == 'right' else -1); yield from face(me, dir)
    strip.stick()
def field(c, F): keep_ = {id(q) for q in F}; c.acts[:] = [q for q in c.acts if not isinstance(q, Foe) or id(q) in keep_]; c.foes[:] = F
def light(L):
    c, me = begin(L, 46, 88); A = [Foe(c, 96, 88), Foe(c, 111, 91), Foe(c, 120, 84)][:1 + (L > 1) + (L > 2)]; side = Foe(c, 108, 32); B = [Foe(c, 224, 88), Foe(c, 244, 84), Foe(c, 262, 90)][:L]; field(c, A + [side] + B)
    for q in B: q.way = None
    def g():
        yield from enter(c, *A, side, n=20); yield from chain(c, me, L); yield from rest_(me, 5); strip.say('who stood beside it is not touched'); yield from wait(8); side.way = (270, 32); side.speed = 2.6
        yield from back(me, 40); comes(c, B, (106, 114, 124)[:L] if L < 3 else (102, 113, 124), 34); strip.say('held: they open ahead of him and wait'); yield from waits(c, me, L, 10, 20)
        yield from to(me, SKID, 4, .2, how='both'); yield from rest_(me, 4); me.steps_ = False; yield from home(me); c.D.D.clear(); yield from wait(2)
    return reel(c, g())
def aims(L):
    """nobody there: the same bites; one behind him: nothing turns him; the stick does"""
    c, me = begin(L, 74, 88); q = Foe(c, 20, 88, dir='right'); r = Foe(c, 34, 50, dir='right'); field(c, [q, r])
    def g():
        yield from enter(c, q, r, n=22); q.way = r.way = None; strip.say('one stands behind him'); yield from first(c, me, L, ()); yield from rest_(me, 6); strip.say('he bites where he looks'); yield from wait(12)
        strip.say('the stick turns him'); strip.stick(-1); yield from face(me, 'left'); yield from wait(3); strip.stick(); yield from first(c, me, L, ()); yield from second(c, me, L, ('', 'now it is ahead of him')); yield from third(c, me, L, True, ('', '', '')); yield from rest_(me, 5)
        yield from back(me, 74); yield from home(me)
    return reel(c, g(), 230)
def big(L):
    c, me = begin(L, 40, 88); b = Foe(c, 96, 88, big=True); field(c, [b])
    def g():
        yield from enter(c, b, n=22); yield from first(c, me, L, ('too big: they stay stuck in it',)); yield from rest_(me, 3); yield from second(c, me, L, ('', 'from below too')); yield from rest_(me, 3); yield from third(c, me, L, False, ('', '', 'and a leap at it'))
        b.stunned = 90; yield from rest_(me, 4)
        if abs(b.x - me.x) < 46: strip.say('a step back'); yield from leap(me, max(24, b.x - 54), 88, 8, 9, AW); yield from landed(c, me)
        strip.say('and the heavy: he shoves, it goes off'); yield from held_heavy(c, me, [], b, L); yield from rest_(me, 5)
        if me.x < b.x and not b.hidden: pass
        yield from back(me, me.home[0]) if abs(me.x - me.home[0]) > 24 else home(me); yield from home(me)
    return reel(c, g(), 280)
def fight(L):
    c, me = begin(L, 42, 88); A = [Foe(c, 90, 87), Foe(c, 106, 91), Foe(c, 118, 85)]; B = [Foe(c, -30, 87, dir='right'), Foe(c, -48, 91, dir='right')]; C = [Foe(c, 230, 86), Foe(c, 250, 91)]; b = Foe(c, 290, 88, big=True); field(c, A + B + C + [b])
    for q in B + C + [b]: q.way = None
    def g():
        yield from enter(c, *A, n=20); comes(c, A, (150, 166, 180), 12); yield from first(c, me, L, ('they jump back: it shuts on nothing',)); comes(c, A, (92, 106, 120), 16); yield from rest_(me, 4); yield from me.go(8)
        for q in A: q.way = None
        yield from second(c, me, L); yield from third(c, me, L); yield from rest_(me, 5); comes(c, B, (max(26, me.x - 46), max(10, me.x - 62)), 22); strip.say('two behind him: the stick turns him'); yield from wait(4); strip.stick(-1); yield from face(me, 'left'); strip.stick()
        yield from tap_heavy(c, me, B, 26, L); yield from rest_(me, 4); yield from back(me, 40); comes(c, C, (104, 116), 24); strip.say('held: they open and wait'); yield from waits(c, me, L, 6, 12); yield from rest_(me, 4)
        comes(c, [b], (132,), 26); yield from wait(10); strip.say('and now all of him'); yield from held_heavy(c, me, [], b, L); yield from rest_(me, 4); yield from back(me, me.home[0], speed=1.8); yield from home(me)
    return reel(c, g(), 300)
SCENES = dict(light=light, aims=aims, big=big, fight=fight); LEVELS = dict(light=(1, 2, 3), aims=(2,), big=(2,), fight=(3,))
