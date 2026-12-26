"""paws_under: the clips of set a, It Stays Under Me. light: from low outside, down from above, the paw stays on it, leans; heavy: raked out, batted from paw to paw, high up, four furrows"""
from paws_held import *
def begin_a(L, x, y, live):
    c = Stage(); me = Dragon(c, x, y, L, rest=stand('a', L)); me.F = FeetA(me); live(c, me, me.F); me.paw = ''
    for n in ('near', 'far'): me.track(n, lambda m, n=n: (m.spot(n)[0] + 9, m.spot(n)[1] - 4)); c.each.append(slashes(me, n, 'Wsu'))
    return c, me
LOW0 = dict(hip=(-3, 1), chest=(-6, 1), head=(-5, 1), ff=(-9, 5), fn=(3, 0), hn=(-1, 0), wing=.2, tail=-.6)
LOW1 = dict(hip=(3, -2), chest=(5, 5), head=(2, 4), ff=(14, 1), fn=(-2, 0), hn=(-4, 0), wing=-.4, tail=.9, grin=1)
TOP0 = dict(hip=(-3, 4), chest=(-6, -11), head=(-3, -6), fn=(9, 29), ff=(3, 0), wing=.8, flap=-2, tail=-.3, grin=1)
TOP1 = dict(hip=(3, -1), chest=(5, 2), head=(3, 2), fn=(19, 9), ff=(1, 0), hn=(-3, 0), wing=.4, flap=-1, tail=.4, grin=1)
def slides(c, f, d, n=9):                            # struck low: it goes over the grass on its side of the blow, earth before it
    f.way = None; x = f.x; w = 1 if d > 0 else -1
    for i in range(n): f.x = lerp(x, x + d, 1 - (1 - (i + 1) / n) ** 2); i < 6 and c.burst('dirt', f.x + 9 * w, f.y, 1, 2, 1.6, 0 if w > 0 else 180, 50, lift=1, shape='chip', rest=10, glow=False); i % 2 or turf(c, f.x - 8 * w, f.y, 3, 1, i, .6, 1); yield
def low_blow(c, me, f, d=15, n=7):
    """from outside, along the ground: it slides"""
    yield from me.play(Key(LOW0, n, -3, 'both')); cut(me, 'far'); go = reach_to(me, f.x - 12 * me.f, LOW1, 'far'); yield from me.play(Key(LOW1, 2, max(-8, min(16, go)), 'hang')); me.smear_off(); f.hit(.1 * me.f, 0, 0, 14, cut=8); f.vx = 0; c.stop = 2; c.jolt = 2; c.scripts.append(slides(c, f, d * me.f)); yield from me.play(Key({**LOW1, 'head': (4, 3)}, 4))
def top_blow(c, me, f, n=7):
    """down from above on its back: it is pressed flat, sods jump"""
    go = reach_to(me, f.x - 9 * me.f, TOP1); yield from me.play(Key(TOP0, n, go * .6, 'both')); cut(me, 'near'); go = reach_to(me, f.x - 9 * me.f, TOP1); yield from me.play(Key(TOP1, 2, go, 'hang')); me.smear_off(); f.hit(.1 * me.f, 0, 0, 12, cut=80); f.vx = 0; c.stop = 2; c.jolt = 3; turf(c, f.x + 8 * me.f, f.y, 9, 9, 4, 1.6, 2.2); yield from me.play(Key({**TOP1, 'fn': (19, 7), 'head': (3, 4)}, 4))
def light_a(live):
    def go(L):
        c, me = begin_a(L, 50, 86, live); A = Foe(c, 90, 85); B, C = Foe(c, 216, 72), Foe(c, 226, 97, True); B.speed = C.speed = 2.6
        def g():
            say('From Low Outside: It Slides'); yield from enter(c, A, n=20); yield from wait(3); tap('light'); yield from low_blow(c, me, A)
            tap('light'); say('From Above: It Has Enough'); yield from top_blow(c, me, A); B.way = lambda: (A.x + 37, 71); C.way = lambda: (A.x + 59, 98)
            tap('light'); say('Third: It Runs. The Paw Is Faster'); P = yield from pinA(c, me, A); Ps = [P]; far = None
            if L == 3:
                B.way = lambda: (A.x + 7, 71); B.speed = 4.4
                while B.x > A.x + 11: yield
                tap('light'); say('The Other Paw Is Free'); c.scripts.append(runs(c, B, 1, 7)); B.y = 71; B0x = B.x + 2; far = lambda k: dict(ff=(F0[0], F0[1] - 3 * k)); F0 = (0, 0)
                T = {**ONA, 'chest': (3, -4), 'ff': (12, 21), 'grin': 1}
                for _ in range(4): d = reach_to(me, B0x - 15, T, 'far') - reach_to(me, A.x - 15, T); T['ff'] = (T['ff'][0] + d * .8, 21)
                yield from me.play(Key({**T, 'ff': (T['ff'][0] - 9, 31), 'chest': (0, -8), 'head': (-4, -5)}, 7, 0, 'both')); cut(me, 'far'); me.F.lane['far'] = 13; F0 = T['ff']; yield from me.play(Key(T, 3, reach_to(me, A.x - 15, T), 'hang')); me.smear_off(); Q = Held(c, B, me, 'far'); struck_(c, B); c.jolt = 3; turf(c, B.x + 12, B.y, 9, 5, 3, 1.5, 1.8); Ps.append(Q)
            yield from wait((9, 12, 5)[L - 1]); press('light', K := min(2, L)); say('Held: He Leans, It Goes Into The Sods')
            for k in range(1, K + 1):
                Q = leans(c, me, k, Ps, far); yield from Q
                for f in [C] + [B] * (L < 3): c.scripts.append(steps_back(c, f))
                yield from wait((12, 11, 5)[L - 1])
            say('It Breaks. The Others Go' if L < 3 else 'Both Break. The Last One Goes'); let('light'); yield from crush(c, me, Ps, far); leave(c, 3.4); yield from home(me, 50, 12)
        return film(c, g(), 230)
    return go
SCOOP = dict(near=(dict(hip=(-3, 0), chest=(-3, 2), head=(-2, 2), fn=(9, 2), ff=(3, 0), wing=.3, tail=-.4), dict(hip=(1, 0), chest=(2, -7), head=(-2, -6), fn=(17, 17), ff=(1, 0), hn=(-2, 0), wing=-.3, tail=.6, grin=1)),
             far=(dict(hip=(-3, 0), chest=(-2, 2), head=(-2, 1), ff=(3, 2), fn=(2, 0), wing=.3, tail=.4), dict(hip=(1, 0), chest=(2, -7), head=(-3, -6), ff=(12, 17), fn=(0, 0), hn=(-2, 0), wing=-.3, tail=-.5, grin=1)))
SIT = dict(hip=(-5, 4), chest=(-7, -13), head=(-1, -10), fn=(6, 17), ff=(15, 30), hn=(1, 0), wing=1, flap=-2, tail=-.5, grin=1)
GRAB = dict(hip=(-4, 4), chest=(-3, -13), head=(-8, -9), fn=(14, 41), ff=(13, 44), hn=(1, 0), wing=1, flap=-1, tail=-.6, grin=1)
SLAM = dict(hip=(3, -2), chest=(7, 5), head=(3, 5), fn=(20, 0), ff=(18, 0), hn=(-3, 0), hf=(-4, 0), wing=.8, flap=-2, tail=1, grin=1)
def arc(f, dx, high, y, n, lo=5):                    # through the air, its shadow under it; it comes down to where the next paw is
    x0, y0, l0 = f.x, f.y, f.lift
    for i in range(n): q = (i + 1) / n; f.x = lerp(x0, x0 + dx, q); f.y = lerp(y0, y, q); f.lift = lerp(l0, lo, q) + (high - (l0 + lo) / 2) * 4 * q * (1 - q); yield
def strikes_up(c, me, f, name, k, n=6):
    """one paw from below: contact while it is low, then it goes over to the other one"""
    a, b = SCOOP[name]; yield from me.play(Key(a, n, reach_to(me, f.x - 14 * me.f, a, name) * .6, 'both')); cut(me, name); m = {**b, 'fn' if name == 'near' else 'ff': (b['fn' if name == 'near' else 'ff'][0], 9)}
    yield from me.play(Key(m, 1, max(-4, min(10, reach_to(me, f.x - 12 * me.f, m, name))), 'hang')); f.hit(0, 0, 0, 60, cut=-70 * me.f, size=.8 + .3 * k); c.stop = 1 + (k > 1); c.jolt = 1 + k
def juggle(c, me, f, L, on_stage=stage):
    """from paw to paw, harder each time: 1 one, 2 the other, 3 straight up"""
    f.grip = True; f.stunned = 99; f.hidden = False; f.lift = 3; w = me.f; y = me.y
    yield from strikes_up(c, me, f, 'near', 1); on_stage(1); c.scripts.append(arc(f, 9 * w, 24, y - 7, 13)); yield from me.play(Key(SCOOP['near'][1], 3, 1, 'out')); me.smear_off(); yield from me.play(Key(SCOOP['far'][0], 7, 2, 'both')); yield from wait(1)
    if L == 1: return
    yield from strikes_up(c, me, f, 'far', 2, 2); on_stage(2); c.scripts.append(arc(f, 8 * w, 38, y - 1, 16)); yield from me.play(Key(SCOOP['far'][1], 3, 1, 'out')); me.smear_off(); yield from me.play(Key({**SCOOP['near'][0], 'chest': (-3, 5), 'head': (-2, 5)}, 10, 1, 'both')); yield from wait(1)
def high_up(c, me, f):
    """3: he goes up on his haunches after it, it hangs over him; both paws take it down"""
    yield from strikes_up(c, me, f, 'near', 3, 2); stage(3); w = me.f; me.smear_off(); x0, l0 = f.x, f.lift; X = me.x + 31 * w; g = me.play(Key(SIT, 9, -3, 'out'))
    for i in range(10): q = 1 - (1 - (i + 1) / 10) ** 2; f.x = lerp(x0, X, q); f.lift = lerp(l0, 61, q); next(g, None); yield
    for i in range(4): me.m['head'] = (-1, -10 - i % 2); yield
def takes_down(c, me, f):
    w = me.f; g = me.play(Key(GRAB, 4, 2, 'both'))
    for i in range(4): f.lift = 61 - 29 * ((i + 1) / 4) ** 1.7; f.x = lerp(f.x, me.at('near')[0] + 16 * w, .5); next(g); yield
    cut(me, 'both'); f.hit(0, 0, 0, 60, cut=90, size=1.4); c.stop = 2; yield; g = me.play(Key(SLAM, 3, 4, 'hang')); l0 = f.lift
    for i in range(3): next(g); q = (i + 1) / 3; f.lift = lerp(l0, 0, q * q); f.x = lerp(f.x, me.at('near')[0] + 16 * w, .7); yield
    me.smear_off(); c.stop = 3; c.jolt = 6; f.lift = 0; struck_(c, f); P = Held(c, f, me); squirt(c, P, 9); f.grip = None; turf(c, f.x + 12 * w, f.y, 8, 9, 5, 2.2, 2.6)
def ploughed(c, x, y, way, long, foes, done, life=37):
    """the furrows run out: who stands in them is struck when they are there"""
    far = furrows(c, x, y, way, long, 1, life); left = list(foes); c.until = c.t + life - 8
    for _ in range(40):
        for o in [o for o in left if (o.x - x) * way <= far(c.t) + 6]: left.remove(o); done(o)
        if not left: return
        yield
def goes_round(f):                                   # past the big one behind its back, not through it
    yield from wait(14); f.way = lambda: (f.x + 2, 62) if f.y > 70 else (280, 64); f.speed = 3.2
def heavy_a(live):
    def go(L):
        c, me = begin_a(L, 36, 86, live); A, B, G = Foe(c, 76, 85), Foe(c, 124, 86), Foe(c, 160 + 12 * (L != 2), 87, True); D, E = Foe(c, 226, 85), Foe(c, 236, 98); E.hidden = L < 3; G.speed = 1.
        def ground(o): o.hit(4 if o.big else 0, 0, 0, 30, size=2 if o.big else 1.4); broke(o, 1.5, 6 if o.big else 4, 1.2); c.jolt = 5 if o.big else 3
        def g():
            say('Two Blows, Then It Runs, Then The Paw'); yield from enter(c, A, B, G, n=16); tap('light'); yield from low_blow(c, me, A, 12, 5); tap('light'); yield from top_blow(c, me, A, 5); tap('light'); P = yield from pinA(c, me, A, 6); yield from wait(6 if L < 3 else 2)
            tap('heavy'); say('Heavy: Raked Out Into The Next'); yield from me.play(Key(RAKE0, 8, -3, 'both')); struck_(c, A); P.end(); A.dir = 'right'; cut(me, 'near'); c.scripts.append(rolls(c, A, B, G)); L == 1 and c.scripts.append(goes_round(B)); turf(c, A.x, A.y, 10, 9, 2, 2, 2); hole(c, A.x, A.y, 50); yield from me.play(Key(RAKE1, 2, 5, 'hang')); me.smear_off(); yield from me.play(Key({**RAKE1, 'head': (3, 2)}, 5)); D.way = lambda: (me.x + 46, 85); D.speed = 5.; yield from me.play(Key(me.rest, 8, 32 - me.x, 'both')); me.calm = True
            while D.x > me.x + 51: yield
            G.way = lambda: (154 + 12 * (L != 2), 87); G.speed = .8; tap('light'); say('Who Turns To Run Is Pinned At Once'); P = yield from pinA(c, me, D, 7); yield from wait(6 if L < 3 else 2)
            if L == 3: E.way = lambda: (150, 96); E.speed = 2.8
            press('heavy', L); say(('Held: Batted Up Ahead Of Him', 'Held: From Paw To Paw, Harder Each Time', 'Held: From Paw To Paw, Then High Up')[L - 1]); P.end(); D.way = None; hole(c, D.x, D.y, 40); G.way = None; yield from juggle(c, me, D, L, lambda n: (stage(n), c.scripts.append(steps_back(c, G, 9, 6))))
            if L == 3: yield from high_up(c, me, D); say('Let Go: Both Paws Take It Down'); let('heavy'); yield from takes_down(c, me, D); c.scripts.append(ploughed(c, D.x + 6, 86, 1, 78, [E, G], ground)); yield from me.play(Key({**SLAM, 'chest': (8, 6)}, 6)); yield from wait(8)
            else:
                say('Let Go: The Last One Goes Home'); let('heavy'); cut(me, 'near'); R = {**RAKE1, 'fn': (22, 7)}; yield from me.play(Key(R, 2, max(-2, min(12, reach_to(me, D.x - 11, R))), 'hang')); me.smear_off(); D.hit(6, 0, 0, 40, cut=20); c.stop = 3; c.jolt = 4; D.grip = None; c.scripts.append(ends(c, flies(c, D, 6.6, 7, [G]), D, G)); yield from me.play(Key({**RAKE1, 'chest': (11, 5)}, 4), Key({**RAKE1, 'chest': (7, 3), 'fn': (15, 0), 'grin': 0}, 6))
            yield from me.play(Key(me.rest, 12, 36 - me.x, 'both')); me.m = dict(me.rest); me.calm = True
        return film(c, g(), 230)
    return go
# ---- the big one: only its foot is under the paw
FOOT = {**ONA, 'fn': (20, 1), 'chest': (0, -2), 'head': (-6, -4)}
def foot_(k): return {**FOOT, 'hip': (3 + k, -2 * k), 'chest': (1 + k, 1.5 * k - 1), 'head': (-5, -1 + k), 'wing': .4 + .3 * k, 'tail': .5, 'grin': 1}
class Caught:
    """its foot is under the paw: it pulls away, comes 4 px, is jerked back. nothing of it is hidden but the foot"""
    def __init__(s, c, f, way): s.f, s.x, s.on, s.way = f, f.x, True, way; f.grip = True; f.way = lambda: None; f.stunned = 0; c.scripts.append(s.pulls(c))
    def pulls(s, c):
        t = 0
        while s.on:
            u = t % 20; t += 1; s.f.x = s.x + s.way * (4 * min(1, u / 9) if u < 13 else 4 * max(0, 1 - (u - 12) / 2)); s.f.steps += 2 * (u < 13); u == 14 and turf(c, s.x + 6 * s.way, s.f.y, 4, 3, t, 1.2, 1.5); yield
    def free(s): s.on = False; s.f.grip = None; s.f.way = None; s.f.x = s.x
def pins_foot(c, me, G, n=8):
    go = lambda p: reach_to(me, G.x - 14 * me.f, p); yield from me.play(Key(UP, n, go(FOOT) * .5, 'both')); G.way = None; cut(me, 'near'); yield from me.play(Key(FOOT, 3, go(FOOT), 'hang')); me.smear_off(); G.hit(.1, 0, 0, 5, size=1.2); G.vx = 0; c.stop = 2; c.jolt = 3; turf(c, G.x - 8 * me.f, G.y + 1, 9, 8, 2, 1.6, 2); return Caught(c, G, me.f)
def leg_blow(c, me, G, k, n=8):
    """the other paw comes round from the side, at its leg; the first stays on the foot"""
    P = foot_(.6); keep = lambda p: reach_to(me, G.x - 14 * me.f, p); a = {**P, 'ff': (-4, 22), 'chest': (-3, -5), 'head': (-7, -5)}; b = {**P, 'ff': (15, 19), 'chest': (3, -2), 'head': (-5, -2)}
    yield from me.play(Key(a, n, keep(a), 'both')); cut(me, 'far'); yield from me.play(Key(b, 2, keep(b), 'hang')); me.smear_off(); G.hit(0, 0, 0, 7, size=1 + .4 * k, cut=-20 * me.f); c.stop = 2; c.jolt = 2 + k; yield from me.play(Key({**b, 'head': (-4, 0)}, 5))
def off_its_feet(c, me, G, D, n=12):
    """the paw that had its foot goes out sideways and takes the foot along"""
    yield from me.play(Key(RAKE0, 7, -3, 'both')); cut(me, 'near'); D.free(); yield from me.play(Key(RAKE1, 2, max(-3, min(10, reach_to(me, G.x - 12 * me.f, RAKE1))), 'hang')); me.smear_off(); G.hit(8 * me.f, 0, 0, 40, size=1.6, cut=-30 * me.f); c.stop = 3; c.jolt = 5; hole(c, G.x - 4 * me.f, G.y, 30); turf(c, G.x, G.y, 12, 8, 3, 2, 2); yield from me.play(Key({**RAKE1, 'head': (4, 1)}, 5)); broke(G, 1.6, n, 1.2 * me.f); c.jolt = 4
def big_a(live):
    def go(L):
        c, me = begin_a(L, 50, 86, live); G, A = Foe(c, 112, 86, True), Foe(c, 224, 72)
        def g():
            say('Too Big To Lie Under Him'); yield from enter(c, G, n=20); tap('light'); yield from low_blow(c, me, G, 5); tap('light'); yield from top_blow(c, me, G); tap('light'); say('Third: He Pins Its Foot'); D = yield from pins_foot(c, me, G)
            A.way = lambda: (152, 70); A.speed = 2.6; yield from wait(22); press('light', 2); say('Held: He Leans. It Pulls, It Cannot Go')
            for k in (1, 2): p = {**foot_(k), 'chest': (-1, -5), 'head': (-7, -5)}; yield from me.play(Key(p, 6, reach_to(me, G.x - 14, p), 'both')); p = foot_(k); yield from me.play(Key(p, 3, reach_to(me, G.x - 14, p), 'hang')); stage(k); G.hit(0, 0, 0, 5, size=.8); c.jolt = 1 + k; turf(c, G.x - 7, G.y + 1, 9, 6, k, 1.5, 1.8); k == 2 and c.scripts.append(steps_back(c, A)); yield from wait(15)
            let('light'); yield from wait(3); press('heavy', 2); say('Heavy Held: The Other Paw, In Its Side')
            for k in (1, 2): yield from leg_blow(c, me, G, k); stage(k); yield from wait(4)
            say('Let Go: Off Its Feet'); let('heavy'); yield from off_its_feet(c, me, G, D); A.way = lambda: (290, 70); A.speed = 4; leave(c, 4); yield from me.play(Key({**RAKE1, 'grin': 0}, 6)); yield from home(me, 50, 12)
        return film(c, g(), 280)
    return go
def fight_a(live):
    def go(L):
        c, me = begin_a(L, 100, 86, live); A, B, E = Foe(c, 138, 85), Foe(c, -30, 85, dir='right'), Foe(c, 232, 84); G = Foe(c, -40, 88, True, dir='right')
        def ground(o): o.hit(-4 if o.big else 0, 0, 0, 24, size=2 if o.big else 1.4); c.jolt = 4; o.big or broke(o, 1.5, 5, -1.2)
        def g():
            say('One Is Enough To Begin With'); yield from enter(c, A, n=16); tap('light'); yield from low_blow(c, me, A, 10, 5); tap('light'); yield from top_blow(c, me, A, 5); B.way = lambda: (me.x - 27, 85); B.speed = 4.4; tap('light'); P = yield from pinA(c, me, A, 6)
            while B.x < me.x - 31: yield
            B.way = None; me.struck(1, 1.4); c.jolt = 2; say('A Bite From Behind'); B.x += 3; yield from wait(5); E.way = lambda: (176, 85); E.speed = 3.4
            tap('heavy'); say('Heavy: The One Under Him Goes First'); yield from me.play(Key(RAKE0, 6, -2, 'both')); struck_(c, A); P.end(); A.dir = 'right'; cut(me, 'near'); hole(c, A.x, A.y, 40); c.scripts.append(ends(c, flies(c, A, 6.4, 5, [E]), A, E)); yield from me.play(Key(RAKE1, 2, 5, 'hang')); me.smear_off(); yield from me.play(Key({**RAKE1, 'head': (3, 2)}, 5))
            let('stick'); B.way = lambda: (me.x - 34, 85); B.speed = 2; yield from me.turn('left'); tap('light'); say('The One That Bit Runs: Pinned'); P = yield from pinA(c, me, B, 7); G.way = lambda: (24, 88); G.speed = 2.2; yield from wait(3)
            press('heavy', 3); say('Held: From Paw To Paw, Then High Up'); P.end(); B.way = None; hole(c, B.x, B.y, 40); yield from juggle(c, me, B, 3); yield from high_up(c, me, B); say('Let Go: Both Paws Take It Down'); let('heavy'); G.way = None; yield from takes_down(c, me, B); c.scripts.append(ploughed(c, B.x - 4, 86, -1, 66, [G], ground)); yield from me.play(Key({**SLAM, 'chest': (8, 6)}, 5)); yield from wait(4)
            say('The Big One Stands. Its Foot, Then'); G.stunned = 6; G.way = lambda: (46, 87); G.speed = 2.4; yield from me.play(Key(me.rest, 11, -20, 'both')); tap('light'); D = yield from pins_foot(c, me, G, 7); yield from wait(8); press('heavy', 1); yield from leg_blow(c, me, G, 2, 6); stage(1); say('Let Go: Off Its Feet'); let('heavy'); yield from off_its_feet(c, me, G, D)
            yield from me.play(Key({**RAKE1, 'grin': 0}, 4)); yield from me.turn('right'); yield from me.go(100 - me.x, 0, turn=False, speed=1.8); yield from home(me, 100, 5)
        return film(c, g(), 300)
    return go
MOVES = dict(light_a=light_a, heavy_a=heavy_a, big_a=big_a, fight_a=fight_a)
