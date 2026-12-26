# sods_play.py: the plays of Two Clubs: Ground: light, held, heavy. every blow is numbers from his feet and his facing. used by sods.py
from sods_look import *
from element_ground import Ground
from twister_arms import Beast, K
from twister_moves import film, enter
from arena import Stage, Foe, wait, after
import strip
def set_up(L, x, y=88): c = Stage(); me = Beast(c, x, y, L, 'a'); c.kit = k = Ground(L); k.c = c; c.each.append(k.tick); return c, me, k
class Meadow:                                   # what stands about, the whirl in it, what goes round and whom it meets
    WAY = dict(tall=(1.7, .5, .17, 6), flower=(1.5, .7, .16, -5), rock=(1.5, .2, .14, 5), bush=(1.65, .4, .12, 9), fence=(1.8, .3, .1, -9), tree=(1.7, .5, .085, -14), sunflower=(1.75, .62, .11, -9))
    def __init__(s, c, k, me, L, *P): s.c, s.k, s.me, s.L, s.w, s.was = c, k, me, L, None, {}; s.T = [Prop(c, k, n, x, y, .7 if n in ('tree', 'fence') else 1.) for n, x, y in P]; c.each.append(s.meets)
    def whirl(s, x, y): s.w = w = Funnel(s.c, s.k, x, y, s.L); return w
    def lean(s, names=None): [setattr(q, 'w', s.w) for q in s.T if q.state == 'stands' and (names is None or q.n in names)]
    def take(s, *n):                            # by the root, one after the other: n = (name or number in the list, frames later)
        for q, at in [q for q in n if q[0] < len(s.T)]: s.c.scripts.append(s._take(s.T[q], at))
    def _take(s, q, at):
        yield from wait(at)
        if s.w and s.w.goal: q.torn(s.w, *Meadow.WAY[q.n]); q.big > 1.2 and setattr(s.c, 'jolt', 2); [throw(s.k, q.x, q.y, 4, n, vx, 1.8, 40, lie=16) for n, vx in (('clod', -1.), ('sodlet', 1.2))]
    def out(s): return [q for q in s.T if q.state == 'out']
    def meets(s, sc, t):
        for f in s.c.foes:
            if f.hidden or t - s.was.get(f, -99) < 22: continue
            for q in s.out():
                if q.n in ('tall', 'flower') or q.t < 6: continue
                x, y, up = q.c_; rx = 21 if q.n == 'fence' else 14
                if abs(f.x - x) < rx and abs(f.y - y) < 9 and up - f.lift < 30: s.was[f] = t; wy = 1 if math.sin(q.a) > 0 else -1; f.hit(3. if wy > 0 else -.7, .4 if wy > 0 else -1.3, 1.8, 30); s.c.jolt = 3; (f.hits > 2 or q.big > 1.3) and not f.big and f.wreck(1.8, 6, wy); break
            else:
                if s.w and s.w.goal and not f.grip and abs(f.x - s.w.x) < s.w.r * 1.3 and abs(f.y - s.w.y) < 8: s.was[f] = t; f.hit(2.8, .4, 2.6, 30); f.hits > 2 and not f.big and f.wreck(1.8, 6, 1)
    def drop(s):                                # it stands no longer: each thing flies on the way it was going
        s.w.goal = 0.; [setattr(q, 'w', None) for q in s.T if q.state == 'stands']
        for q in s.out():
            p = q.go(-math.sin(q.a) * -2.2, 1.4); q.state = 'gone'; q.big > 1.05 and q.n not in ('tall', 'flower') and s.c.scripts.append(s._falls(p, q))
    def _falls(s, p, q):                        # on whom it comes down
        was = set()
        while p in s.k.P and p.up > 0:
            for f in s.c.foes: not f.hidden and f not in was and abs(f.x - p.x) < 13 and abs(f.y - p.y) < 14 and p.up < 20 and (was.add(f), f.hit(1.8 if p.vx > 0 else -1.8, 0, 1.6, 30), q.big > 1.2 and not f.big and f.wreck(1.8, 6, 1 if p.vx > 0 else -1))
            yield
    def again(s): [s.c.scripts.append(q.back(12)) for q in s.T if q.state != 'stands']; s.w = None
BACK1 = dict(hip=(-4, 3), chest=(-8, 0), head=(-10, -1), ca=205, cr=26, fa=-18, fr=18, fold=.3, tail=.6, fn=(-2, 0)); THRU1 = dict(hip=(5, -1), chest=(12, 5), head=(12, 6), ca=346, cr=30, fa=-60, fr=14, fold=0., tail=-.8, grin=1, fn=(4, 0))
BACK2 = dict(hip=(-4, 1), chest=(-7, 3), head=(-9, 2), fa=165, fr=27, ca=-20, cr=17, fold=.3, tail=-.6); THRU2 = dict(hip=(5, 0), chest=(11, 3), head=(11, 3), fa=8, fr=31, ca=200, cr=16, tail=.8, grin=1, fn=(3, 0))
UP = dict(hip=(-4, 5), chest=(-8, -8), head=(-6, -11), ca=112, cr=28, fa=94, fr=30, fold=.7, tail=.6, fn=(3, 9), ff=(4, 10), grin=1); DOWN = dict(hip=(3, 0), chest=(10, 7), head=(10, 9), ca=-16, cr=30, fa=-9, fr=31, fold=.1, tail=-.9, fn=(4, 0), ff=(5, 0), grin=1)
def comes(c, *F, n=30):                         # from past the edge, not there before
    for i, _ in enumerate(enter(c, *F, n=n)):
        if i == 0: [setattr(f, 'hidden', False) for f in F]
        yield
def struck(m, x0, x1, y0, y1, vx, vy, up, dead=99):      # whoever stands in the drawn way, numbers from his feet, x along his facing
    me = m.me; n = 0
    for f in m.c.foes:
        if not f.hidden and x0 <= (f.x - me.x) * me.f <= x1 and y0 <= f.y - me.y <= y1: f.hit(vx * me.f, vy, up, 30); n += 1; f.hits >= dead and not f.big and f.wreck(1.8, 7, me.f)
    m.c.jolt = 4 + (n > 0); m.c.stop = 2 * (n > 0)
def blow1(m):                                   # the near club, low, from behind him round before him
    me = m.me; strip.tap('light'); yield from me.play(K(BACK1, 7, -3, 'both'), K({**BACK1, 'chest': (-9, 1), 'head': (-11, 0)}, 2))
    m.sheet = Sheet(m.c, m.k, me.x + 16 * me.f, me.y + 4, 118, 14, m.L, rx=48, ry=13, f=me.f); yield from me.play(K({**BACK1, 'hip': (2, 0), 'chest': (4, 5), 'head': (3, 5), 'ca': 290, 'cr': 28}, 1, 4), K(THRU1, 1, 7, 'into')); struck(m, 0, 66, -5, 20, 2.1, -.1, 1.5); yield from me.play(K({**THRU1, 'chest': (13, 6)}, 5, 1)); me.m['ca'] -= 360
def blow2(m, dead=99):                                   # the far one, from over his back round before him
    me = m.me; strip.tap('light'); yield from me.play(K(BACK2, 7, -2, 'both'), K({**BACK2, 'chest': (-8, 4)}, 2))
    m.sheet = Sheet(m.c, m.k, me.x + 2 * me.f, me.y + 9, -61, 0, m.L, rx=84, ry=15, f=me.f, high=(27, 33, 38)[m.L - 1], z=10); yield from me.play(K({**BACK2, 'chest': (3, 1), 'head': (3, 1), 'fa': 80, 'fr': 30}, 1, 4), K(THRU2, 1, 6, 'into')); struck(m, 44, 96, -10, 17, 2.1, .3, 1.5, dead); yield from me.play(K({**THRU2, 'chest': (12, 4)}, 5, 1))
class Swing:                                    # both clubs come down: one broad dark bow with an edge of bone, from over his head to the ground ahead, inward torn into streaks
    def __init__(s, c, me): s.c, s.me, s.x, s.y, s.t = c, me, me.x, me.y, 0; s.L = me.level; c.each.append(s.draw)
    def draw(s, sc, t):
        s.t += 1; i = s.t; g = (.5, 1., 1., 1., 1.)[i - 1]; tear = (0, 0, .35, .65, .9)[i - 1]; D = {}; L = s.L
        for e in range(int(170 * g)):
            v = e / 170; a = 1.75 - 1.85 * v; r = 44 + 3 * L + 7 * math.sin(v * 2.6); w = (9 + 3 * L) * v ** 1.2 + 1
            for q in np.arange(0, w, .5):       # its outer edge whole, inward it is torn into streaks that end each at another place
                n_ = noise2(int(q * 1.1), 3, L); u = q / w
                if v < tear + .5 * u * n_ + .1 * n_ or u > .25 and n_ > .68 or v > 1 - .1 * n_: continue
                D[fl(4 + math.cos(a) * (r - q)), fl(-6 - math.sin(a) * (r - q) * .95)] = ('s' if L < 3 or v > .6 else 'o') if q < 1.2 and v > .3 else 'u' if q < 2.6 else 'k' if u > .6 or n_ > .5 else 'w'
        D and sc.put(Cell({(x * s.me.f, y): c for (x, y), c in D.items() if y <= 2}, True), s.x, s.y, shadow=False, z=5)
        if i >= 5: s.c.each.remove(s.draw)
def slam(m, key=None, wait_=2):                 # both, from above
    me = m.me; key and strip.tap(key); yield from me.play(K(UP, 9, -3, 'both')); yield from wait(wait_); Swing(m.c, me); yield from me.play(K(DOWN, 2, 7, 'into')); m.c.jolt = 6; Dent(m.c, m.k, me.x + 40 * me.f, me.y + 2, (12, 15, 17)[m.L - 1])
def raises(m, key='light'):                     # the third: the ground goes up ahead and the whirl stands in it, 64 px before his feet
    me = m.me; yield from slam(m, key); yield from wait(3); Surge(m.c, m.k, me.x + 44, me.y, m.L, go=16, high=(20, 24, 28)[m.L - 1], n=6, hit=False); struck(m, 28, 78, -14, 16, 2.2, 0, 2.8); yield from wait(3); m.whirl(me.x + 70 * me.f, me.y); yield from wait(3)
def off(m, go=None, high=None):                 # the heavy: the whirl tips over ahead and is the front; with nothing in it half as far
    q = m.out(); w = m.w; full = bool(w and w.goal); [m.c.each.remove(p.draw) for p in q]; [setattr(p, 'state', 'in') for p in q]
    if full: w.goal = 0.; w.vx = 2.6
    d = (48, 58, 68)[m.L - 1]; return Surge(m.c, m.k, m.me.x + 52, m.me.y, m.L, go=go or (d if q else d / 2), high=high or ((32, 40, 46)[m.L - 1] if q else 26), load=q, n=18 if q else 12)
def feeds(m, n, i0=0):                          # held: clubs down, he drives it round with his shoulders, one side after the other
    me = m.me; low = dict(hip=(0, 3), chest=(5, 5), head=(6, 5), fold=.2, grin=1)
    for i in range(n): a = (i + i0) * .3; yield from me.play(K({**low, 'ca': -8 + 26 * math.sin(a), 'cr': 28, 'fa': 4 - 24 * math.sin(a), 'fr': 29, 'chest': (5 + 2 * math.sin(a), 5 + math.cos(a)), 'head': (6 + 2 * math.sin(a), 5), 'tail': .7 * math.sin(a + 2)}, 1))
def light(L):
    c, me, k = set_up(L, 40); m = Meadow(c, k, me, L, *(('tall', 128, 98), ('flower', 82, 104), ('rock', 104, 60), *((('bush', 146, 70), ('fence', 170, 102)) if L > 1 else ()), *((('tree', 176, 72), ('sunflower', 62, 104)) if L > 2 else ()))); A, B, D = Foe(c, 90, 92), Foe(c, 107, 86), Foe(c, 128, 110); C = Foe(c, 148, 96); C.hidden = True
    def g():
        strip.say('the club takes the turf with it'); yield from enter(c, A, B, D, n=26); yield from blow1(m); yield from me.play(K({**me.rest, 'chest': (3, 1)}, 6, -4, 'both')); strip.say('the far one, from over his back'); yield from blow2(m); yield from me.play(K({**me.rest, 'chest': (2, 1)}, 6, -4, 'both')); strip.say('both: the ground gets up and turns'); yield from raises(m)
        m.lean(); m.take(*((0, 2), (1, 5), (2, 9), (3, 14), (4, 20), (5, 26), (6, 16))[:len(m.T)]); yield from me.play(K({**DOWN, 'chest': (8, 5)}, 4)); yield from me.play(K(me.rest, 12, -10, 'both')); me.calm = True; strip.say('what stands about goes round in it'); c.scripts.append(after((9, 9, 11)[L - 1], comes(c, C, n=22))); yield from me.stand(34)
        m.drop(); strip.say(); yield from me.stand(3); m.again()
    return film(c, g())
def held(L):
    c, me, k = set_up(L, 34); m = Meadow(c, k, me, L, *(('tall', 130, 98), ('flower', 82, 104), ('rock', 100, 60), *((('bush', 146, 74), ('fence', 168, 88), ('tall', 90, 66)) if L > 1 else ()), *((('tree', 178, 70), ('sunflower', 164, 104)) if L > 2 else ()))); A, B, D = Foe(c, 150, 92), Foe(c, 168, 84), Foe(c, 30, 108); C = Foe(c, (114, 146, 146)[L - 1], 92); C.hidden = True; A.hidden = B.hidden = D.hidden = True
    def g():
        yield from wait(4); strip.press('light', 2); strip.say('the third blow, held'); yield from raises(m, None); m.lean(('tall', 'flower', 'rock')); m.take((0, 2), (1, 6), (2, 12)); yield from feeds(m, 24); strip.stage(1); strip.say('it takes flowers and stones'); c.scripts.append(comes(c, A, B, D)); yield from feeds(m, 14, 24)
        m.lean(); m.w.goal = 1.14; m.take(*((5, 1), (3, 5), (4, 14), (6, 26), (7, 20))[:max(0, len(m.T) - 3)]); yield from feeds(m, 18, 38); strip.stage(2); strip.say(('nothing bigger comes yet', 'then the bush, then the fence', 'then the fence, then the tree')[L - 1]); [setattr(f, 'way', lambda f=f: (me.x + 74, 97 if f is A else 88)) for f in (A, B)]; A.speed = B.speed = .8; yield from feeds(m, 14, 56); c.scripts.append(after(12, comes(c, C, n=22))); yield from feeds(m, 28, 70); yield from feeds(m, 19, 98)
        A.way = B.way = C.way = None
        strip.let('light'); strip.say('let go, all of it comes down'); m.drop(); yield from me.play(K(me.rest, 6, 0, 'both')); me.calm = True; m.again()
    return film(c, g())
def heavy(L):
    c, me, k = set_up(L, 30); m = Meadow(c, k, me, L, *(('tall', 118, 100), ('flower', 74, 104), ('rock', 92, 60), *((('bush', 128, 72), ('fence', 150, 80), ('tall', 90, 64), ('bush', 62, 108)) if L > 1 else ()), *((('tree', 184, 66), ('sunflower', 150, 104)) if L > 2 else ()))); A, B, D, E, F, G = Foe(c, 142, 92), Foe(c, 160, 84), Foe(c, 124, 111), Foe(c, 150, 90, big=True), Foe(c, 174, 82), Foe(c, 186, 100)
    for f in (A, B, D, E, F, G): f.hidden = True
    def g():
        yield from wait(2); c.scripts.append(comes(c, A, B, D)); yield from raises(m); m.lean(('tall', 'flower', 'bush')); m.take(*((0, 1), (1, 4), (3, 9))[:len(m.T)]); yield from me.play(K(me.rest, 10, -7, 'both')); me.calm = True; strip.say('the bush is in it'if L > 1 else 'grass and flowers are in it'); yield from me.stand(9)
        strip.say('tapped: all of it goes off ahead'); yield from slam(m, 'heavy'); s = off(m); yield from wait(22); yield from me.play(K(me.rest, 10, -7, 'both')); me.calm = True
        c.scripts.append(comes(c, E, F, n=34)); yield from raises(m); m.lean(); m.take(*((2, 1), (6, 3), (4, 8), (5, 5), (7, 14), (8, 10))[:len([0 for q in m.T if q.state == 'stands'])]); strip.press('heavy', 2); strip.say('held: he takes more into it'); m.w.goal = 1.2; yield from feeds(m, 16); strip.stage(1); c.scripts.append(after(20, comes(c, G, n=30))); yield from feeds(m, 12, 16); strip.stage(2); yield from feeds(m, 8, 30)
        strip.let('heavy'); strip.say('higher, farther, the heaviest last'); yield from slam(m, None, 3); off(m, (68, 80, 92)[L - 1], (38, 46, 53)[L - 1]); yield from wait(11); E.speed = D.speed = 2.6; E.way = D.way = lambda: (260, 104); yield from wait(4); E.stunned = min(E.stunned, 6); yield from me.play(K(me.rest, 9, -7, 'both')); strip.say(); m.again(); yield from me.stand((0, 0, 5)[L - 1])
    return film(c, g())
