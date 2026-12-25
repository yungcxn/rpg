# page5_passives.py: six passives of the open coat as scenes, a b c at level 3, d e f at level 5; "without it" shows the same moment without the passive
import sys
from him import *
import keys, hood
L = sys.modules.get('__main__') if hasattr(sys.modules.get('__main__'), 'Worn') else None
def W(): return L or sys.modules['page5']
def back(c, m, foes, x, places, say):                # the same moment again, without it
    for g in (*foes, m): g.over.clear()
    c.pieces.clear(); c.bits.clear(); m.x = x; m.last = (x, m.y); m.dir = 'right'; m.act = 'idle'; m.arc = None; m.flash = 0
    for f, (a, b) in zip(foes, places): f.x, f.y, f.vx, f.vy, f.vu, f.lift, f.stunned, f.dir, f.way, f.shake, f.hidden, f.turn, f.spin = a, b, 0, 0, 0, 0, 0, 'left', None, 0, False, 0, 0
    keys.say(say); yield from m.stand(10)
def struck(c, m, way): m.flash = 3; c.stop = 2; c.jolt = 3; c.burst('blood', m.x, m.y + 1, 10, 6, 2.2, 0 if way > 0 else 180, 80, lift=1.2)
def knocked(m, way, n=9):
    for k in range(n): m.x += way * 1.8 * (1 - k / n); yield
DROP = [ink(dict.fromkeys(q, 'i') | {q[-1]: 'p'}) for q in (((0, 0), (1, 0), (0, 1), (1, 1)), ((0, 0), (0, 1), (1, 1), (1, 0), (0, 2), (1, 2)), ((0, 0), (1, 0), (0, 1), (1, 1), (2, 1), (1, 2)))]
def shaken():
    w = W(); c = Field(); m = w.Worn(c, 3, 34, 62); n = [3]
    def sick(sc, s):                                 # a stack: drops that crawl up his coat and burst
        for j in range(n[0]):
            k = (c.t * 1.1 + j * 13) % 26; sc.put(Cell(DROP[(int(k) // 9)]), s.x + (-7, 5, -1)[j], s.y, lift=4 + k * .7, shadow=False, z=s.y + 3)
    def off(x, y, way):                              # one stack leaves with the hem
        s = [x, y, 13, way * 2.4, 1.7]
        def d(sc, t):
            if s[2] <= 0: return
            s[0] += s[3]; s[2] += s[4]; s[4] -= .26; sc.put(Cell(DROP[2 if t % 4 < 2 else 1]), s[0], s[1], lift=max(0, s[2]), shadow=True, z=s[1] + 2)
            if s[2] <= 0:
                c.floor(Cell({(a, b): 'p' if kept(a + 9, b + 9, 1.1 - math.hypot(a / 6, b / 2.6)) else 'g' for a in range(-6, 7) for b in range(-2, 3) if math.hypot(a / 6, b / 2.6) < 1}), s[0], s[1])
                for q in (-1, 0, 1): w.fly(c, s[0], s[1], 2, q * .9, 1.3, 'p', 14, 0, q + 1)
        c.each.append(d)
    def go():
        m.over.append(sick); keys.say('Level 3: poisoned, three stacks'); yield from m.stand(26, 'right')
        for left, dx in ((2, 52), (1, 52), (0, -56)):
            keys.stick(1 if dx > 0 else -1); keys.say(f'A roll throws one off: {left} left'); k = 0
            for _ in m.roll(dx, 14):
                k += 1
                if k == 8: n[0] = left; off(m.x, m.y + 2, -m.f)
                yield
            keys.stick(); yield from m.stand(24)
        keys.say('Clean'); yield from m.stand(20, 'down')
    return hood.roll_keys(c.film(go(), n=164), [26, 64, 102])
ARROW = Cell(ink({**{(x, 0): 'u' for x in range(-4, 6)}, (-6, 0): 'W', (-5, 0): 'y', (-4, -1): 'y', (-4, 1): 'y', (5, -1): 'r', (6, 1): 'r', (4, 1): 'r', (6, -1): 'r'}))
def swept():
    w = W(); c = Field(); m = w.Worn(c, 3, 40, 62); A = []; at = []
    class Shot:
        def __init__(s, x): s.x, s.up, s.a, s.va, s.vx, s.vu, s.state = x, 9, 0, 0, -3.4, 0, 'fly'
        def draw(s, sc, t):
            if s.state == 'gone': return
            if s.state != 'rest': s.x += s.vx
            if s.state == 'down':
                s.up += s.vu; s.vu -= .3; s.a += s.va
                if s.up <= 0: s.up, s.a, s.state = 0, 24, 'rest'; c.dust(s.x, 63, 2, 1)
            sc.put(rot(ARROW, s.a) if s.a else ARROW, s.x, 63, lift=s.up, shadow=s.state != 'rest', z=64)
    def volley(sweeps):
        A[:] = [Shot(172), Shot(196), Shot(222)]; hit = False; rolled = None; k = 0
        while any(q.state == 'fly' and q.x > -8 for q in A) and k < 80:
            k += 1; near_ = min((q.x - m.x for q in A if q.state == 'fly' and q.x > m.x - 4), default=99)
            if rolled is None and near_ < 30: at.append(len(c.sc.frames)); keys.stick(1); rolled = m.roll(50, 14)
            if rolled:
                if next(rolled, 'end') == 'end': rolled = 0; keys.stick(); m.act = 'idle'
            for q in A:
                if q.state != 'fly' or abs(q.x - m.x) > 9: continue
                if rolled and sweeps: q.state = 'down'; q.vx, q.vu, q.va = random.uniform(-.6, 1.2), 2.6, 31; c.burst('spark', q.x, 63, 9, 3, 1.6, 0, 100, lift=1, life=8); c.stop = 1
                elif not rolled and rolled is not None and not hit: hit = True; q.state = 'gone'; struck(c, m, -1); c.go(knocked(m, -1))
            yield
    def go():
        keys.say('Level 3: three arrows, one roll'); c.each.append(lambda sc, t: [q.draw(sc, t) for q in A]); yield from m.stand(6, 'right'); yield from volley(True); keys.say('The coat sweeps them down'); yield from m.stand(24)
        A.clear(); yield from back(c, m, [], 40, [], 'Without it: the last one waits'); yield from volley(False); yield from m.stand(18)
    fr = c.film(go(), n=200); return hood.roll_keys(fr, at)
def sheet_over(c, m, foe, n=12):                     # his coat's hem swung forward, over the foe's face and off it again
    t0 = c.t
    def d(sc, t):
        k = (t - t0) / n
        if k >= 1: return
        f = m.f; X0 = m.x + 3 * f; X1 = lerp(X0, foe.x + 5 * f, min(1, k * 2.2)) if k < .7 else lerp(foe.x + 5 * f, m.x - 4 * f, (k - .7) / .3); q = {}; N = max(2, round(abs(X1 - X0)))
        for j in range(N + 1):
            u = j / N; x = X0 + (X1 - X0) * u; top = -12 - 8 * math.sin(u * 2.7) * (1 - .4 * k) + 1.2 * math.sin(j * .9 + t); long_ = 4 + 10 * u + 1.5 * math.sin(j * .8 + t)
            for y in range(round(top), round(top + long_) + 1): q[round(x - m.x), y] = 'r' if y >= round(top + long_) - 1 else 'w' if y > round(top + long_) - 4 and j % 7 > 2 or j in (N // 3, 2 * N // 3) and y > top + 4 else 'u'
        sc.put(Cell(ink(q)), m.x, m.y, shadow=False, z=foe.y + 6)
    c.each.append(d)
def lash(c, foe, m):                                 # the crab's own blow
    f = -1 if foe.x > m.x else 1; foe.dir = 'left' if f < 0 else 'right'; foe.vx = 2.2 * f; slashmark(c, m, 40, 11); struck(c, m, f)
def face():
    w = W(); c = Field(); m = w.Worn(c, 3, 40, 62); foe = Foe(c, 96, 62)
    def come(): foe.speed = 1.1; foe.way = lambda: (m.x, m.y)
    def go():
        keys.say('Level 3: calm, his coat closed'); come(); yield from m.stand(6, 'right')
        while foe.x - m.x > 25: yield
        foe.way = None; keys.tap('light'); keys.say('First blow: the coat in its face'); sheet_over(c, m, foe); yield from m.strike('l1', stun=40); foe.shake = 1
        keys.say('It can not answer for a second'); keys.tap('light'); yield from m.strike('l2', stun=34); keys.tap('light'); yield from m.strike('l3', last=True, up=2.2, vx=2, stun=30); foe.shake = 0; yield from m.stand(18)
        yield from back(c, m, [foe], 40, [(96, 62)], 'Without it'); come()
        while foe.x - m.x > 25: yield
        foe.way = None; keys.tap('light'); yield from m.strike('l1', stun=5, vx=.6); yield from m.stand(3); keys.say('It answers at once'); lash(c, foe, m); yield from knocked(m, -1); yield from m.stand(18)
    return c.film(go(), n=190)
def room():
    w = W(); c = Field(); m = w.Worn(c, 5, 30, 62); a, b, d = Foe(c, 70, 62), Foe(c, 106, 52), Foe(c, 116, 74)
    def close(on):
        for q, p in ((b, (15, -7)), (d, (15, 8))): q.speed = .9; q.way = (lambda p=p: (m.x + p[0], m.y + p[1])) if on else None
    def fell():
        keys.tap('heavy'); yield from m.strike('heavy', foes=[a], last=False, stun=30); a.wreck(1.8, 12, 1); c.stop = 3; c.jolt = 3
    def go():
        keys.say('Level 5: he brings one down'); close(True); yield from m.stand(4, 'right')
        yield from m.go(14, 0, True); yield from fell(); close(False); keys.say('The others give a step')
        for q, vy in ((b, -.8), (d, .8)): q.vx, q.vy, q.vu, q.lift, q.shake = 3.4, vy, 1.8, .1, 1; q.dir = 'left'
        yield from m.stand(10); b.shake = d.shake = 0; keys.say('Half a second is his'); yield from m.stand(12); close(True); keys.say('Then they come again'); yield from m.stand(26)
        close(False); yield from back(c, m, [a, b, d], 30, [(70, 62), (106, 52), (116, 74)], 'Without it'); close(True); yield from m.go(14, 0, True); yield from fell(); m.act = 'idle'; yield from m.stand(8); keys.say('They are on him'); lash(c, b, m); yield from knocked(m, -1); yield from m.stand(16)
    return c.film(go(), n=190)
def rag_eye():
    w = W(); c = Field(); m = w.Worn(c, 5, 38, 62); foe = Foe(c, 100, 62); at = []
    def through(wild):
        foe.speed = .9; foe.way = lambda: (m.x, m.y)
        while foe.x - m.x > 32: yield
        keys.stick(1); at.append(len(c.sc.frames)); foe.way = None; done = False
        for _ in m.roll(58, 14):
            if wild and not done and m.x > foe.x - 2:
                done = True; foe.over.append(hood.blindfold(foe, c.t)); foe.shake = 1; c.stop = 2; [w.fly(c, foe.x, foe.y, 14, q, 1.4, 'r', 18, 0, i) for i, q in enumerate((-1.2, 1.4))]
            yield
        keys.stick(); m.dir = 'left'
    def go():
        keys.say('Level 5: a roll through a foe'); yield from m.stand(6, 'right'); yield from through(True); foe.shake = 0; keys.say('A torn end stays over its eye')
        for f, k_ in ((-1, 8), (1, 6), (-1, 9)):
            foe.dir = 'left' if f < 0 else 'right'
            if f < 0: foe.vx = -1.2; foe.vu = 1.1; foe.lift = .1; slashmark(c, type('At', (), dict(x=foe.x - 16, y=foe.y, high=8, lift=0))(), 50, 11)
            for _ in range(k_): foe.steps += 1; yield
        keys.say('It swings wild for a second')
        if m.x - foe.x > 22: yield from m.go(foe.x + 21 - m.x, 0, True)
        keys.tap('heavy'); yield from m.strike('heavy', last=True, vx=2, stun=30); yield from m.stand(10)
        yield from back(c, m, [foe], 38, [(100, 62)], 'Without it'); yield from through(False); foe.dir = 'right'; yield from m.stand(3); keys.say('It turns and strikes')
        while m.x - foe.x > 20: foe.x += 2.5; foe.steps += 1; yield
        lash(c, foe, m); yield from knocked(m, 1); yield from m.stand(16)
    return hood.roll_keys(c.film(go(), n=200), at)
def red_mark():
    w = W(); c = Field(night=True); m = w.Worn(c, 5, 44, 62); foe = Foe(c, 72, 62); foe.speed = 1.5; on = [False]
    def rag(sc, t):
        c.light(m.x, m.y - 4, 34)
        if on[0]:                                    # a strip tied round its shell, two ends in the wind; it keeps its red by night
            q = {(x, -9 + (x > 3) + (x < -4)): 'r' for x in range(-6, 7)}; q.update({(x, -8 + (x > 3) + (x < -4)): 'r' if x % 4 else 'w' for x in range(-6, 7)})
            for j in range(9):
                for s, h in ((1, 0), (.6, 3)): q[6 + j, round(-9 + h + s * 2 * math.sin(j * .7 + t * .35))] = 'r'; q[6 + j, round(-8 + h + s * 2 * math.sin(j * .7 + t * .35))] = 'r'
            sc.put(Cell(ink(q), True), foe.x, foe.y, lift=foe.lift, shadow=False, z=foe.y + 3)
    c.each.append(rag)
    def go():
        keys.say('Level 5: his blow cracks a shield'); yield from m.stand(12, 'right'); keys.tap('heavy'); yield from m.strike('heavy', last=True, stun=20, vx=1.5); on[0] = True; c.burst('steel', foe.x, foe.y, 9, 6, 2, lift=1.6, life=18)
        keys.say('A red rag stays on it'); yield from m.stand(16); foe.way = lambda: (160, 34); keys.say('It runs off into the dark'); yield from m.stand(56); foe.way = lambda: (120, 26); keys.say('The red is still seen'); yield from m.stand(34)
        foe.way = lambda: (m.x + 20, m.y); yield from m.stand(28)
    return c.film(go(), n=190)
PASSIVES = dict(pa_shaken=shaken, pb_swept=swept, pc_face=face, pd_room=room, pe_rag=rag_eye, pf_mark=red_mark)
