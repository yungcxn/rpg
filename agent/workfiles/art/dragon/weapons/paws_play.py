"""paws_play: the big one, the fights, the rule of b. a pins the big one's foot, b prints it over and over, c pulls the ground from under it till it kneels"""
from paws_moves import *
def swipe(c, me, f, wind, blow, name, vx=0, n=6, size=1.):
    yield from me.play(Key(wind, n, -2)); go = reach_to(me, f.x - 9 * me.f, blow, name); cut(me, name); yield from me.play(Key(blow, 2, max(-12, min(12, go)), 'hang')); me.smear_off(); f.hit(vx * me.f, 0, 0, 16, cut=50 * me.f, size=size); c.stop = 2; c.jolt = 2; yield from me.play(Key({**blow, 'head': (2, 2)}, 4))
class Down:
    """a big one that cannot get up: sink px of it are in the ground, its own frames, sods before its boots"""
    def __init__(s, c, f): s.c, s.f, s.sink, s.on, s.white = c, f, 0., True, 0; f.way = None; f.hidden = True; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on: return
        f = s.f; f.stunned = 9 if s.white > 0 or t % 20 < 9 else 0; q = f.cell(); k = round(s.sink); s.white -= 1; far, nearer = pit(12, 1 + k / 3, 6); sc.flat(Cell(far), f.x, f.y - 1)
        sc.put(Cell({(a, b + k): 'W' if s.white > 0 and v != 'k' else v for (a, b), v in q.px.items() if b + k <= 1}), f.x + (0, 1, 0, -1)[t // 2 % 4] * (t % 26 < 12), f.y, shadow=False, z=0); sc.put(Cell(nearer, True), f.x, f.y, shadow=False, z=1)
    def blow(s, size=1.): f = s.f; f.hidden = False; f.hit(0, 0, 0, 20, size=size); f.hidden = True; s.white = 2; s.c.jolt = round(2 + size); s.c.stop = 2
    def free(s): s.on = False; s.f.hidden = False
def back_to(me, y):                                  # the last px down the view, a gait never ends quite there
    a = me.y
    for i in range(4): me.y = lerp(a, y, (i + 1) / 4); yield
def sinks(D, to, n=6):
    a = D.sink
    for i in range(n): D.sink = lerp(a, to, ease01((i + 1) / n)); yield
def big_a(live):
    def go(L):
        c, me = begin('a', L, 50, 84, live); G, A = Foe(c, 112, 84, True), Foe(c, 224, 74)
        def g():
            say('Too Big To Lie Under Him'); yield from enter(c, G, n=22); tap('light'); yield from swipe(c, me, G, SW1, SW2, 'far', 3)
            tap('light'); yield from swipe(c, me, G, SW3, SW4, 'near', 3); tap('light'); say('Third: He Pins Its Foot'); yield from me.play(Key(UP, 8, reach_to(me, G.x - 13, ON) * .5, 'both')); G.way = None; cut(me, 'near'); yield from me.play(Key(ON, 3, reach_to(me, G.x - 13, ON), 'hang')); me.smear_off(); D = Down(c, G); D.sink = 2; D.blow(1); turf(c, G.x, G.y, 10, 8, 2, 1.6, 2)
            A.way = lambda: (150, 74); A.speed = 2.6; yield from wait(8); press('light', 2); say('Held: He Leans. It Cannot Go')
            for k in (1, 2): c.scripts.append(sinks(D, 2 + k)); yield from me.play(Key({**lean_(k * .7), 'fn': (20, 9 - 3 * k)}, 7, 0, 'both')); stage(k); D.blow(.8); turf(c, G.x, G.y, 11, 8, k, 1.6, 2); k == 2 and c.scripts.append(scared(c, A, A.x + 9, 10)); yield from wait(7)
            let('light'); yield from wait(3); press('heavy', 2); say('Heavy Held: The Other Paw Strikes The Leg'); P = {**lean_(1), 'fn': (20, 4)}
            for k in (1, 2):
                yield from me.play(Key({**P, 'ff': (6, 20), 'chest': (-1, -5), 'head': (-3, -4)}, 8, 0, 'both')); cut(me, 'far'); T = {**P, 'ff': (21, 11), 'chest': (4, 0), 'head': (1, -1)}; yield from me.play(Key(T, 2, 0, 'hang')); me.smear_off(); stage(k); D.blow(.8 + .5 * k); slashmark(c, G, -50, 12 + 2 * k); c.scripts.append(sinks(D, 4 + k, 3)); yield from me.play(Key({**T, 'head': (2, 1)}, 5))
            say('Let Go: Off Its Feet'); let('heavy'); yield from me.play(Key(RAKE0, 8, -3, 'both')); cut(me, 'near'); D.free(); yield from me.play(Key(RAKE1, 2, 8, 'hang')); me.smear_off(); G.hit(9, 0, 0, 30, size=2, cut=-30); hole(c, G.x, G.y, 34); c.stop = 3; c.jolt = 5; c.thud(G.x, G.y, 1.5); A.way = lambda: (290, 74); A.speed = 4; yield from wait(5); broke(G, 1.6, 12, 1.2); leave(c, 4); yield from me.play(Key({**RAKE1, 'grin': 0}, 6)); yield from home(me, 50, 12)
        return film(c, g(), 280)
    return go
def big_b(live):
    def go(L):
        c, me = begin('b', L, 52, 84, live); G = Foe(c, 108, 84, True); R = 11.5
        def g():
            say('Print On Print, All On One'); yield from enter(c, G, n=22); G.way = lambda: (me.x + 47, 84); G.speed = 1.1
            for wind, blow, name, dx, dz in ((B0, B1, 'near', -3, -5), (B2, B3, 'far', 3, 5)):
                tap('light'); yield from me.play(Key(wind, 7, -2)); cut(me, name); yield from me.play(Key(blow, 2, reach_to(me, G.x - 9, blow, name), 'hang')); me.smear_off(); p = brand(c, G, 3, 220, 1); p.dx, p.dz = dx, dz; yield from me.play(Key({**blow, 'head': (3, 2)}, 5)); yield from wait(3)
            tap('light'); say('Third: Both. It Wears Three And Comes On'); yield from me.play(Key(REAR, 10, 0, 'both')); cut(me, 'both'); yield from me.play(Key(DOWN, 3, reach_to(me, G.x - 14, DOWN), 'hang')); me.smear_off(); p = brand(c, G, 6, 220, 2); p.dx, p.dz = -4, 12; c.jolt = 4; yield from me.play(Key({**DOWN, 'chest': (4, 2)}, 6)); G.way = lambda: (92, 84); yield from me.go(40 - me.x, 0, turn=False, speed=1.8)
            G.speed = .9; press('heavy', 3); say('Held: Three Prints, Three Paws'); yield from me.play(Key({**REAR, 'ff': (1, 0), 'chest': (-4, -7)}, 8, 0, 'both')); W_ = []
            for i, (r, t, u) in enumerate(((.95, .3, 34), (1.25, -.25, 40), (1.05, .1, 50))): w = Waits(c, 0, 0, R * r, L, 5 + 3 * i, t, u); w.on = G; w.off = (-19, 3, 31)[i]; w.flip = i == 2; W_.append(w); stage(i + 1); i == 1 and (yield from me.play(Key(REAR, 6))); yield from wait(8)
            say('Let Go: Two, And The Third On Top'); let('heavy'); cut(me, 'both'); G.way = None; yield from me.play(Key(DOWN, 3, 2, 'hang')); me.smear_off(); c.jolt = 4; c.thud(me.at('near')[0] + 6, me.y, 1.1); x = G.x
            def one(i):
                def on():
                    G.hit((.8, -.8, 0)[i], 0, 0, 40, size=1.2 + .4 * i); c.stop = 1 + i
                    if i == 2: c.scripts.append(then(2, broke, G, 1.2, 10, 1.)); c.scripts.append(then(27, lambda: [setattr(q, 'lie', 99) for q in c.pieces])); c.thud(x, 84, 1.5)
                return on
            for i, k in enumerate((0, 2, 1)): w = W_[k]; w.on = False; c.scripts.append(fall(c, x + (-6, 15, 3)[i], 84 + (1, 0, 2)[i], w.R, L, w.seed, w.up, (1, 1, 4)[i], one(i), fast=True, turn=w.turn, flip=w.flip)); yield from me.play(Key({**DOWN, 'chest': (4, 2)}, (3, 9, 2)[i]))
            yield from home(me, 52, 6)
        return film(c, g(), 280)
    return go
def big_c(live):
    def go(L):
        c, me = begin('c', L, 54, 84, live); G, A = Foe(c, 130, 88, True), Foe(c, 186, 71); S = Sheet(c, 84, 60, 104, 34, L, life=40)
        def g():
            say('Too Heavy To Throw'); yield from enter(c, G, A, n=22); tap('light'); yield from hauls(c, me, S, 10, 7, 9, 8, [A, G]); yield from me.play(Key(me.rest, 4)); tap('light'); say('The Ground Goes, Its Feet Stay: It Kneels'); D = Down(c, G); c.scripts.append(sinks(D, 6, 9)); yield from hauls(c, me, S, 10, 8, 22, 9, [A]); D.blow(.7); G.x -= 2; yield from wait(5)
            tap('light'); yield from me.play(Key(MEET0, 7, 0, 'both')); go = reach_to(me, G.x - 11, MEET1); cut(me, 'near'); yield from me.play(Key(MEET1, 2, go, 'hang')); me.smear_off(); D.blow(1.2); slashmark(c, G, -40, 14); yield from me.play(Key({**MEET1, 'head': (2, 1)}, 5))
            yield from me.go(54 - me.x, 0, turn=False, speed=2.4); press('heavy', 2); say('Held: He Tears Further'); yield from me.play(Key(OUT, 7, 0, 'both'), Key(HOOK, 2, 0, 'hang')); S.t1 = None
            for k in (1, 2): stage(k); me.tremble = 1; c.jolt = k; c.scripts.append(sinks(D, 6 + 2 * k)); c.scripts.append(S.jerk(4, 6, 30 + 11 * k, 9, 6, [A])); turf(c, G.x, G.y, 10, 8, k, 1.8, 2); D.white = 1; yield from me.play(Key({**HOOK, 'hip': (-3 * k, 2), 'chest': (4 - 3 * k, 4)}, 8)); yield from wait(4)
            me.tremble = 0; say('Let Go: From Under It, And Over It'); let('heavy')
            def hit(f): f.hit(.9, 0, 4.4, 40, size=1.4); f.big or c.scripts.append(then(13, broke, f, 1.3, 7, 1))
            c.scripts.append(S.rip(6, hit, big=True)); cut(me, 'both'); c.jolt = 5; yield from me.play(Key(RIP, 3, -3, 'snap')); me.smear_off(); yield from me.play(Key({**RIP, 'chest': (-5, -9)}, 5)); D.sink = 5; D.blow(1); D.free(); c.scripts.append(buried(c, G, 1)); yield from me.play(Key({**RIP, 'chest': (-5, -9)}, 12), Key(me.rest, 9, 0, 'both')); yield from home(me, 54, 8)
        return film(c, g(), 280)
    return go
def rule_b(live):
    def go(L):
        c, me = begin('b', L, 56, 84, live); A = Foe(c, 112, 84)
        def g():
            say('No Print: He Stamps, That Is All'); yield from enter(c, A, n=18); tap('heavy'); yield from me.play(Key(REAR, 10, 0, 'both')); cut(me, 'both'); yield from me.play(Key(DOWN, 3, 0, 'hang')); me.smear_off(); c.jolt = 2; turf(c, me.at('near')[0] + 6, 85, 9, 7, 2); yield from me.play(Key({**DOWN, 'chest': (4, 2)}, 8), Key(me.rest, 7)); yield from wait(5)
            tap('light'); say('A Blow Leaves A Print'); yield from me.play(Key(B0, 7, -2)); cut(me, 'near'); yield from me.play(Key(B1, 2, reach_to(me, A.x - 9, B1), 'hang')); me.smear_off(); p = brand(c, A, 3.4, 60); A.stunned = 70; yield from me.play(Key({**B1, 'head': (3, 2)}, 5), Key(me.rest, 7)); yield from wait(6)
            tap('heavy'); say('Now The Stamp: The Print Strikes'); p.hot = .5; yield from me.play(Key(REAR, 10, -4, 'both')); c.scripts.append(after(1, fall(c, A.x, A.y + 1, 10, L, 3, on=crushed(c, lambda: A.x, lambda: A.y, 10, [A])))); cut(me, 'both'); yield from me.play(Key(DOWN, 3, 2, 'hang')); me.smear_off(); c.jolt = 4; yield from me.play(Key({**DOWN, 'chest': (4, 2)}, 12), Key(me.rest, 7)); yield from home(me, 56, 8)
        return film(c, g(), 150)
    return go
def fight_a(live):
    def go(L):
        c, me = begin('a', L, 74, 84, live); A, B, E = Foe(c, 112, 84), Foe(c, -40, 82, dir='right'), Foe(c, 232, 82); G = Foe(c, 240, 72, True)
        def g():
            say('One Is Enough To Begin With'); yield from enter(c, A, n=16); tap('light'); yield from swipe(c, me, A, SW1, SW2, 'far', .8); tap('light'); yield from swipe(c, me, A, SW3, SW4, 'near', .8); B.way = lambda: (me.x - 26, 83); B.speed = 3.6; tap('light'); P = yield from pins(c, me, A)
            while B.x < me.x - 29: yield
            B.way = None; me.struck(1, 1.4); c.jolt = 2; say('A Bite From Behind'); B.x += 3; yield from wait(6); E.way = lambda: (152, 83); E.speed = 3.4
            tap('heavy'); say('Heavy: The One Under Him Goes First'); yield from me.play(Key(RAKE0, 6, -2, 'both')); struck_(c, A); P.alive = False; cut(me, 'near'); hole(c, A.x, A.y, 40); c.scripts.append(ends(c, flies(c, A, 6.4, 5, [E]), A, E)); yield from me.play(Key(RAKE1, 2, 5, 'hang')); me.smear_off(); yield from me.play(Key({**RAKE1, 'head': (3, 2)}, 4))
            let('stick'); yield from me.turn('left'); tap('light'); yield from swipe(c, me, B, SW3, SW4, 'near', 1.2, 5); tap('light'); say('The Other One Next'); B.way = None; Q = yield from pins(c, me, B); G.way = lambda: (120, 72); G.speed = 2.7
            press('light', 2)
            for k in (1, 2): c.scripts.append(sinks(Q, 3.4 * k)); yield from me.play(Key({**lean_(k * .7), 'fn': (20, 11 - 3.4 * k)}, 6, 0, 'both')); stage(k); struck_(c, B); c.jolt = 2; turf(c, B.x, B.y, 11, 9, k, 1.5, 2); yield from wait(3)
            let('light'); yield from me.play(Key({**lean_(1), 'chest': (0, -6), 'fn': (18, 9)}, 4), Key({**lean_(1.6), 'fn': (19, 1)}, 2)); struck_(c, B); Q.alive = False; broke(B, 1.6, 9, -1.1); hole(c, B.x, B.y, 26); c.jolt = 4; c.thud(B.x, B.y, 1.2); yield from wait(4)
            say('Up To The Big One: Its Foot'); yield from me.go(8, 0); dy = 72 - me.y; yield from me.go(0, dy); yield from me.turn('right'); G.way = None; tap('light'); yield from me.play(Key(UP, 7, reach_to(me, G.x - 13, ON) * .5, 'both')); cut(me, 'near'); yield from me.play(Key(ON, 3, reach_to(me, G.x - 13, ON), 'hang')); me.smear_off(); D = Down(c, G); D.sink = 2; D.blow(1); turf(c, G.x, G.y, 10, 9, 2, 1.6, 2); press('heavy', 2); P = {**lean_(1), 'fn': (20, 7)}
            for k in (1, 2):
                yield from me.play(Key({**P, 'ff': (6, 20), 'chest': (-1, -5), 'head': (-3, -4)}, 6, 0, 'both')); cut(me, 'far'); T = {**P, 'ff': (21, 11), 'chest': (4, 0), 'head': (1, -1)}; yield from me.play(Key(T, 2, 0, 'hang')); me.smear_off(); stage(k); D.blow(.8 + .5 * k); slashmark(c, G, -50, 12 + 2 * k); c.scripts.append(sinks(D, 3 + k, 3)); yield from me.play(Key(T, 3))
            say('Let Go'); let('heavy'); yield from me.play(Key(RAKE0, 6, -3, 'both')); cut(me, 'near'); D.free(); yield from me.play(Key(RAKE1, 2, 8, 'hang')); me.smear_off(); G.hit(9, 0, 0, 30, size=2, cut=-30); c.flash = 1; c.stop = 3; c.jolt = 5; c.thud(G.x, G.y, 1.5); yield from wait(4); broke(G, 1.6, 12, 1.2); yield from me.go(0, 84 - me.y, speed=1.4); yield from me.turn('right'); yield from me.go(74 - me.x, 0, turn=False, speed=1.8); yield from back_to(me, 84); yield from home(me, 74, 5)
        return film(c, g(), 300)
    return go
def fight_b(live):
    def go(L):
        c, me = begin('b', L, 92, 82, live); A, B, G, E = Foe(c, 134, 82), Foe(c, -30, 80, dir='right'), Foe(c, 236, 90, True), Foe(c, -60, 92, dir='right'); R = 11.5; W_, Q = [], []
        def blow(f, wind, hit, name): yield from me.play(Key(wind, 6, -2)); f.way = None; cut(me, name); yield from me.play(Key(hit, 2, max(-14, min(14, reach_to(me, f.x - 9 * me.f, hit, name))), 'hang')); me.smear_off(); Q.append(brand(c, f, 3 * me.f, 400, 1)); f.stunned = 12; yield from me.play(Key({**hit, 'head': (3, 2)}, 4))
        def g():
            say('Everybody Gets One'); yield from enter(c, A, n=16); tap('light'); yield from blow(A, B0, B1, 'near'); A.way = lambda: (178, 67); A.speed = 1.6; B.way = lambda: (46, 80); B.speed = 3.6; yield from me.turn('left'); me.calm = True
            while B.x < 43: yield
            tap('light'); yield from blow(B, B2, B3, 'far'); B.way = lambda: (27, 77); G.way = lambda: (150, 92); G.speed = 2.6; yield from me.turn('right')
            tap('light'); say('A Miss Is A Print Too'); yield from me.play(Key(REAR, 9, 0, 'both')); cut(me, 'both'); yield from me.play(Key(DOWN, 3, 2, 'hang')); me.smear_off(); x = me.at('far')[0] + 13; Q.append(marks(c, x, me.y + 2, L, 400)); c.jolt = 4; yield from me.play(Key({**DOWN, 'chest': (4, 2)}, 5)); E.way = lambda: (41, 95); E.speed = 3.
            yield from me.go(0, 8); yield from me.turn('right'); G.way = None; tap('light'); yield from blow(G, B0, B1, 'near'); G.way = lambda: (152, 92); G.speed = .4; me.struck(-1, 1.6); say('It Strikes Back. It Is Marked Already'); yield from wait(5); yield from me.go(70 - me.x, 0, turn=False, speed=2.6); yield from me.turn('left'); tap('light'); yield from blow(E, B2, B3, 'far'); yield from me.turn('down')
            press('heavy', 3); say('Held: Over Every Print Its Paw'); yield from me.stand(4); yield from me.turn('right'); yield from me.play(Key({**REAR, 'ff': (1, 0), 'chest': (-4, -7)}, 7, 0, 'both')); far_ = [A, B, None, G, E]
            for i, (f, r, t, u) in enumerate(zip(far_, (.95, .9, .8, 1.3, 1.), (.25, -.2, .1, -.25, .3), (33, 28, 24, 42, 30))):
                w = Waits(c, x, 84, R * r, L, 5 + 3 * i, t, u); w.on = f or True; W_.append(w); i % 2 == 0 and stage(i // 2 + 1); yield from wait(4)
                if f: f.way = None; f.stunned = 60
            yield from me.play(Key(REAR, 6)); yield from wait(3); say('Let Go'); let('heavy'); cut(me, 'both'); reach = [abs((far_[i].x if far_[i] else x) - me.x) for i in range(5)]; turn_ = [sorted(reach).index(r) + (sorted(reach).index(r) > 2) for r in reach]      # outward from him, all within 6 frames
            for i, w in enumerate(W_):
                f = far_[i]; fx, fy = (f.x, f.y) if f else (x, 84); f and setattr(f, 'hits', 3); w.on = False; c.scripts.append(after(turn_[i], fall(c, fx, fy + 1, w.R, L, w.seed, w.up, 5, crushed(c, lambda fx=fx: fx, lambda fy=fy: fy, w.R, [f] if f else []), fast=True, turn=w.turn)))
            for q in Q: q.life = c.t - q.t0 + 34
            yield from me.play(Key(DOWN, 3, 2, 'hang')); me.smear_off(); c.flash = 1; c.stop = 2; c.jolt = 5; c.thud(me.at('near')[0] + 6, me.y, 1.3); yield from me.play(Key({**DOWN, 'chest': (4, 2)}, 11), Key(me.rest, 8)); yield from me.go(0, 82 - me.y); yield from me.go(92 - me.x, 0, speed=1.8); yield from me.turn('right'); yield from back_to(me, 82); yield from home(me, 92, 6)
        return film(c, g(), 300)
    return go
def fight_c(live):
    def go(L):
        c, me = begin('c', L, 96, 84, live); A, B, E, F, G = Foe(c, 146, 82), Foe(c, 168, 72), Foe(c, -60, 74, dir='right'), Foe(c, -60, 92, dir='right'), Foe(c, -60, 84, True, dir='right')
        S = Sheet(c, 126, 60, 74, 36, L, life=40); T = Sheet(c, 70, 58, 80, 40, L, way=-1, seed=8, life=30)
        def g():
            say('Out Of Reach, They Think'); yield from enter(c, A, B, n=16); tap('light'); yield from hauls(c, me, S, 13, 8, 8, 9, [A, B]); tap('light'); say('He Does Not Go To Them'); yield from hauls(c, me, S, 9, 8, 20, 9, [A, B])
            tap('light'); yield from meets(c, me, A, 2, 2.4); me.struck(-1, 1.4); say('One Blow Taken'); B.way = lambda: (152, 76); B.speed = 1.; yield from me.play(Key(OUT, 6, 96 - me.x, 'both')); tap('heavy'); say('Heavy: Up It Goes'); yield from me.play(Key({**HOOK, 'chest': (4, 6)}, 4, 0, 'both')); c.scripts.append(S.rip(6, thrown(c, me))); c.jolt = 4; cut(me, 'both'); yield from me.play(Key(RIP, 3, -3, 'snap')); me.smear_off(); yield from me.play(Key({**RIP, 'chest': (-5, -9)}, 8), Key(me.rest, 6, 0, 'both'))
            for f, x, y, v in ((E, 58, 69, 4.2), (F, 52, 93, 4.), (G, 38, 82, 3.8)): f.way = lambda x=x, y=y: (x, y); f.speed = v; f.x = x - 78
            yield from me.go(0, -5); yield from me.turn('left'); yield from wait(4); tap('light'); say('The Same To The Left'); yield from hauls(c, me, T, 8, 7, 9, 9, [E, F, G]); yield from me.play(Key(me.rest, 3)); yield from me.go(8, 5, turn=False); press('heavy', 2); say('Held: The Whole Piece'); yield from me.play(Key(OUT, 6, 0, 'both'), Key(HOOK, 2, 0, 'hang'))
            for f in (E, F, G): f.way = None
            for k in (1, 2): stage(k); me.tremble = 1; c.jolt = k; c.scripts.append(T.jerk(5, 7, 12 + 13 * k, 9, 6, [E, F, G])); turf(c, me.at('far')[0] - 9, me.y, 8, 7, k, 1.8, 2); yield from me.play(Key({**HOOK, 'hip': (-3 * k, 2), 'chest': (4 - 3 * k, 4)}, 7)); yield from wait(4)
            me.tremble = 0; say('Let Go: Up, And Down On Them'); let('heavy'); T.high *= 1.4; c.scripts.append(T.rip(6, thrown(c, me), big=True)); cut(me, 'both'); c.flash = 1; c.jolt = 5; yield from me.play(Key(RIP, 3, -4, 'snap')); me.smear_off(); yield from me.play(Key({**RIP, 'chest': (-5, -9)}, 22), Key(me.rest, 8, 0, 'both')); yield from me.go(96 - me.x, 84 - me.y, turn=False); yield from me.turn('right'); yield from home(me, 96, 4)
        return film(c, g(), 300)
    return go
PLAY = dict(fight_a=fight_a, fight_b=fight_b, fight_c=fight_c, big_a=big_a, big_b=big_b, big_c=big_c, rule_b=rule_b)
