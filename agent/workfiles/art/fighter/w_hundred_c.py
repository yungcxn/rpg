# w_hundred_c.py: c, Called Home. he has twelve fists of fire and no more: lit round his arms, or out there, stuck and burning where they landed
# (Twelve counts them: always twelve). heavy: he opens his hands, all come home by the straight way through whoever stands there; held: they swarm after him
from w_hundred_play import *
OPEN_ = P['raise_'].but(sink=0, view='down', near=(-10, -13), far=(11, -13)); CALL = P['guard'].but(sink=0, lean=-.15, near=(-5, -9), far=(11, -13), hands='palm')
class Twelve:
    """twelve fists. throw(to or foe, S, n, high, then): one leaves his arm and sticks; home(gap): all that are out come back; swarm(): they run after him"""
    hidden = False
    def __init__(s, w):
        s.w, s.c = w, w.c; s.q = [dict(i=i, st='arm', x=0, y=0, S=2.0, k=0, ang=0, f=1, S1=9.5, foe=None) for i in range(12)]; s.way = []; s.cool = {}; s.c.acts.append(s); s.c.back.insert(0, s.holes); s.c.back.append(s.behind); s.c.front.append(s.paint); s.old = []; [q.update(x=s.slot(q)[0], y=s.slot(q)[1]) for q in s.q]; s.c.lamp['out'] = lambda: next(((q['x'], q['y'], 44) for q in s.q if q['st'] in ('stuck', 'fly', 'home')), (0, 0, 1))
    def draw(s, sc): pass
    def count(s): return sum(q['st'] == 'arm' for q in s.q)
    def slot(s, q): A = s.c.t * .07 + q['i'] / 12 * math.tau; r = 17 + 2.2 * math.sin(q['i'] * 2.4 + s.c.t * .11); return s.w.me.x + math.cos(A) * r, s.w.me.y - s.w.me.lift - 9 + math.sin(A) * r * .38 + 1.4 * math.sin(q['i'] * 1.9 + s.c.t * .15), A
    def throw(s, to, S=9.5, n=5, high=0, then=None, dx=0, dy=0):
        q = next((q for q in s.q if q['st'] == 'arm'), None)
        if q is None: return None
        me = s.w.me; S = S * (.74, .6)[q['i'] % 2]; q.update(st='fly', k=0, n=n, S0=4, S1=S, way=None, p0=(me.x + 14 * me.f, me.y - 9), to=to, foe=to if isinstance(to, Foe) else None, high=high, then=then, dx=dx, dy=dy, f=me.f, hits=set(), ang=0, x=me.x + 14 * me.f, y=me.y - 9); return q
    def goal(s, q):
        f = q['foe']
        if f and q.get('way'): u, v, q['ang'], q['f'] = q['way']; return f.x + u, f.y - 10 + v - f.lift
        return (f.x - q['f'] * (q['S1'] * (.62 if f.big else .35) + f.w * .5) + q['dx'], f.y - 9 - f.lift + q['dy']) if f else (q['to'][0], q['to'][1] - 5)
    def home(s, gap=1, n=9):
        for j, q in enumerate(sorted((q for q in s.q if q['st'] == 'stuck'), key=lambda q: math.dist((q['x'], q['y']), (s.w.me.x, s.w.me.y)))): s.leave(q); q.update(st='home', k=-2 - j * gap, n=n, p0=(q['x'], q['y']), hits=set())
    def leave(s, q): s.old.append([q['x'], q['y'], q['S'], q['i'], s.c.t]) if not q['foe'] else None; q['foe'] = None
    def swarm(s, G):                                 # all but those in the big one run after him, and as they pass it they go into it too
        s.G = G; s.free = list(SLOTS); [q.update(st='swarm', k=-2 - 3 * j, j=j, hits={id(G)}) for j, q in enumerate(sorted((q for q in s.q if q['st'] == 'stuck' and q['foe'] is not G), key=lambda q: math.dist((q['x'], q['y']), (s.w.me.x, s.w.me.y))))]
    def tear(s, G, gap=1.7, n=7):                    # one after another out of its far side, right through it, and home
        for j, q in enumerate(sorted((q for q in s.q if q['foe'] is G), key=lambda q: (q['i'] * 7) % 12)): q.update(st='tear', k=-1 - int(j * gap), n=n, j=j)
    def torn(s, q):                                  # it leaves: the big one is jerked after it, fire out of the side where it comes out
        G, me, c = q['foe'], s.w.me, s.c; w = 1 if me.x > G.x else -1; q.update(foe=None, p0=(q['x'], q['y']), f=w); y = q['y']; G.flash = 2; G.shake = False; G.stunned = 99; c.shake(3 + (q['j'] > 8) * 3); embers(c, G, 3)
        c.lay(lambda a, k: (setattr(G, 'x', G.x + w * (2.2, 1.0, -.6, -.7)[k]), setattr(G, 'lean', G.f * w * (.34, .26, .14, .04)[k])), 4); c.lay(lambda a, k: splash(a, c.lit, G.x + w * 8, y, 12 + q['j'] % 3 * 3, 0 if w > 0 else 180, 6, q['i'], 58, k), 4)
    def pierce(s, q, dx, dy, pull):
        for f in alive(s.c):
            if id(f) in q['hits'] or math.dist((f.x, (f.y - 9 - f.lift)), (q['x'], q['y'])) > f.w + q['S'] * .7: continue
            q['hits'].add(id(f)); w = 1 if dx > 0 else -1; struck(s.c, f, w * pull * (1.6 if f.big else 1), 2.0, .04 * dy, 50, i=q['i']); s.c.shake(3); f.flash = 1; x, y = f.x, f.y - 9 - f.lift; s.c.lay(lambda a, k: splash(a, s.c.lit, x + w * 6, y, 11, math.degrees(math.atan2(dy, dx)), 6, q['i'], 100, k), 4, back=True)
    def tick(s):
        me = s.w.me; s.way = (s.way + [(me.x, me.y - 9)])[-60:]
        for q in s.q:
            q['k'] += 1; k = q['k']; ox, oy = q['x'], q['y']
            if q['st'] == 'arm': X, Y, A = s.slot(q); z = min(1, k / 6); q['x'] += (X - ox) * (.35 + .65 * z); q['y'] += (Y - oy) * (.35 + .65 * z); q['S'] += (2.0 - q['S']) * .4
            elif q['st'] == 'fly':
                u = min(1, k / q['n']); gx, gy = s.goal(q); q['x'], q['y'] = q['p0'][0] + (gx - q['p0'][0]) * u ** 1.3, q['p0'][1] + (gy - q['p0'][1]) * u ** 1.3 - 4 * q['high'] * u * (1 - u); q['S'] = q['S0'] + (q['S1'] - q['S0']) * u ** .7
                if k > 1: q['ang'] = math.degrees(math.atan2(q['y'] - oy, abs(q['x'] - ox) or .1))
                if u >= 1:
                    q['st'] = 'stuck'; q['k'] = 0; f = q['foe']
                    if f: f.hit(q['f'] * (1.5 if not f.big else 1.2), 0, 0, 14); fold(s.c, f, q['f']); f.z = 900; s.c.shake(2)
                    else: q['ang'] = 52; s.c.turf(q['x'] + 4 * q['f'], q['to'][1] + 2, 7, 2.4); s.c.shake(3)
                    x, y, S, an, ff = q['x'], q['y'], q['S'], q['ang'], q['f']; s.c.lay(lambda a, k, x=x, y=y, S=S, an=an, ff=ff: splash(a, s.c.lit, x + ff * S * .8, y, S * 1.2, an if ff > 0 else 180 - an, 7, 3, 105, k), 4, back=True); q['then'](x, y) if q['then'] else None
            elif q['st'] == 'stuck':
                if q['foe']: q['foe'].stunned = max(q['foe'].stunned, 5); q['x'], q['y'] = s.goal(q); q['S'] = max(6.5, q['S'] * .995)
                if q['foe'] and q['foe'].hidden: q['foe'] = None; q['to'] = (q['x'], q['y'] + 9); 
                if s.c.t % 11 == q['i']: s.c.burst('ember', q['x'], q['y'] + 9, 8, 1, .7, 0, 180, lift=1.1, life=18)
            elif q['st'] == 'home' and k >= 0:
                gx, gy = me.x, me.y - 10; u = min(1, k / q['n']); e = u ** 1.7; q['x'], q['y'] = q['p0'][0] + (gx - q['p0'][0]) * e, q['p0'][1] + (gy - q['p0'][1]) * e; dx, dy = gx - q['p0'][0], gy - q['p0'][1]; q['f'] = 1 if dx > 0 else -1; q['ang'] = math.degrees(math.atan2(dy, abs(dx) or .1)); near_ = math.dist((q['x'], q['y']), (gx, gy)); q['S'] = min(q['S1'] + 1.5, 2.4 + near_ * .13); s.pierce(q, dx, dy, 2.6)
                if near_ < 15: q['st'] = 'arm'; q['k'] = 0; me.gust = (.35 * q['f'], .5); s.c.burst('ember', q['x'], me.y, me.y - q['y'], 3, 1.4, 0, 360, lift=1.2, life=12)
            elif q['st'] == 'tear':
                if k < 0: q['x'], q['y'] = s.goal(q)
                else:
                    if k == 0: s.torn(q)
                    u = min(1, (k + 1) / q['n']); e = u ** 1.4; hx, hy = me.hand(q['j'] % 2); q['x'], q['y'] = q['p0'][0] + (hx - q['p0'][0]) * e, q['p0'][1] + (hy - q['p0'][1]) * e - 6 * math.sin(math.pi * e) * (1 if q['j'] % 2 else -.6); q['ang'] = math.degrees(math.atan2(q['y'] - oy, abs(q['x'] - ox) or .1)) if k else 0; q['S'] = q['S1'] * (1.25 if u < .7 else 1)
                    if u >= 1: q['st'] = 'glove'; q['k'] = 0; me.gust = (-1.0 * me.f, .7); me.x -= .6 * me.f
            elif q['st'] == 'glove':                     # slips over his hand, seen a moment, then it is one more spark round his arms
                q['x'], q['y'] = me.hand(q['j'] % 2); q['S'] = max(3.2, 5.6 - k * .35); q['ang'] = 0
                if k > 6: q['st'] = 'arm'; q['k'] = 0; s.c.burst('ember', q['x'], me.y, me.y - q['y'], 3, 1.2, 0, 360, lift=1.2, life=12)
            elif q['st'] == 'dive':                      # off his track and into the big one
                u = min(1, k / 5); q['foe'] = None; gx, gy = s.G.x + q['way'][0], s.G.y - 10 + q['way'][1]; q['x'], q['y'] = q['p0'][0] + (gx - q['p0'][0]) * u ** 1.5, q['p0'][1] + (gy - q['p0'][1]) * u ** 1.5; q['f'] = q['way'][3]; q['ang'] += (q['way'][2] - q['ang']) * .5
                if u >= 1: q.update(st='stuck', foe=s.G, k=0, dx=0, dy=0); s.G.hit(0, 0, 0, 30, scrap=False); embers(s.c, s.G, 3); fold(s.c, s.G, q['f'], 6); s.c.shake(3)
            elif q['st'] == 'swarm' and k <= 0:
                f = q['foe']
                if f: q['x'], q['y'] = s.goal(q); f.stunned = max(f.stunned, 5)
                if k == 0:                               # it pulls free: who had it in him is thrown after it
                    s.leave(q)
                    if f and not f.hidden: struck(s.c, f, 2.4, 2.6, 0, 60); s.c.shake(3); dies(s.c, f, 14)
            elif q['st'] == 'swarm':          # a drawn out tail: each keeps its place on his track, the first 20 px behind him
                back_ = 8 + 2.6 * q['j']; way = s.way[-min(len(s.way), round(back_))]; w = me.f; gx = way[0]; gy = way[1] + 7 * math.sin(s.c.t * .4 + q['j'] * 2.3); dx, dy = (gx - ox) * .4, (gy - oy) * .4; L = math.hypot(dx, dy); m = min(1, 10 / (L or 1)); q['x'] += dx * m; q['y'] += dy * m; q['S'] += (q['S1'] - q['S']) * .2
                if L > .8: q['f'] = 1 if dx > 0 else -1; q['ang'] = math.degrees(math.atan2(dy, abs(dx) or .1))
                s.pierce(q, dx, dy, 1.6)
                if s.free and (q['x'] - s.G.x) * w > -4 and abs(q['x'] - s.G.x) < 34: q.update(st='dive', k=0, p0=(q['x'], q['y']), way=s.free.pop(0))
    def holes(s, a, t):
        for q in s.q:
            if q['st'] == 'stuck' and not q['foe']: ground.crater(a, q['x'] + q['S'] * .3 * q['f'], q['y'] + q['S'] * .75, q['S'] * 1.35, q['i'] + 3, kick=.4 * q['f'])
        s.old = [q for q in s.old if t - q[4] < 34]
        for x, y, S, i, t0 in s.old: dent(a, s.c.lit, x, y + S * .8, (t - t0) / 34, S * 1.2, 1, i)
    def mini(s, a, q):                               # one that is at home: a small coal with a flame behind it, on its way round his arms
        A = s.slot(q)[2]; x, y = q['x'], q['y']; d = -1 if math.sin(A) > 0 else 1; [dot(a, x + u, y + v, 'k') for u, v in ((-1, 0), (0, 2), (1, 2), (2, 0), (2, 1), (-1, 1))]; [dot(a, x + u, y + v, c, s.c.lit) for u, v, c in ((0, 0, 'W' if d > 0 else 's'), (1, 0, 's'), (0, 1, 'r'), (1, 1, 'r'), (-2 * d, -1, 'r'), (-1 * d, -1, 's'), (-3 * d, -2, 'r') if (s.c.t + q['i']) % 4 < 2 else (0, -1, 's'))]
    def behind(s, a, t): [s.mini(a, q) for q in s.q if q['st'] == 'arm' and math.sin(s.slot(q)[2]) < 0]
    def paint(s, a, t):
        [s.mini(a, q) for q in s.q if q['st'] == 'arm' and math.sin(s.slot(q)[2]) >= 0]
        for q in sorted((q for q in s.q if q['st'] not in ('arm', 'big')), key=lambda q: q['y']):
            st = q['st']; in_ = st == 'stuck' or st == 'tear' and q['foe'] or st in ('home', 'swarm') and q['k'] < 0; S = q['S']; g_ = in_ and not q['foe']
            if in_: fist(a, s.c.lit, q['x'], q['y'], S, q['ang'], q['f'], t + q['i'] * 3, .75 + .2 * math.sin(t * .2 + q['i']), 0, q['i'] + 1, STUCK, floor=q['y'] + S * .7 if g_ else None, bury=None if g_ else .55, n=2)
            elif st == 'glove': fist(a, s.c.lit, q['x'], q['y'], S, q['ang'], s.w.me.f, t, .8, .1, q['i'] + 1, n=2)
            else: fist(a, s.c.lit, q['x'], q['y'], S, q['ang'], q['f'], t + q['i'] * 3, 4.2 if st == 'tear' else 2.4, 0, q['i'] + 1)
SLOTS = ((-12, -13, 30, 1), (-11, 10, -24, 1), (-14, -2, 2, 1), (-4, -25, 80, 1), (7, 17, -66, -1), (-3, 20, -80, 1), (11, -23, 48, -1), (18, 3, -6, -1))      # where they stand in the big one, from its middle: x, y, angle, way
def cast(w, T, shots, key='light', wind=4, near_=True, keep=3):      # shots: (foe or place, S, n, high, dx, dy); one, or three at once
    me = w.me; s = me.f; keys.tap(key) if key else None; me.gust = (-.4 * s, .3); w.load(wind, 6); yield from me.play(Key(P['wind'].but(near=(-8, -10), far=(8, -9), sink=1, lean=-.2) if near_ else P['wind'].but(near=(6, -8), far=(-6, -10), sink=1, lean=-.15), wind, -2, how='both')); p, sm = swing(near_)
    for to, S, n, high, dx, dy in shots: T.throw(to, S, n, high, None, dx, dy)
    me.gust = (.8 * s, .6); yield from me.play(Key(p, 2, 3, how='into', smear=sm)); yield from me.keep(keep)
def call(w, T, pose=OPEN_, n=16, gap=1):                    # he opens his hands
    me = w.me; keys.tap('heavy'); yield from me.play(Key(P['crouch'].but(sink=2, lean=.1, near=(3, -8), far=(5, -8)), 4, how='both')); T.home(gap); me.gust = (0, .8); me.flare = .6; yield from me.play(Key(pose, 3, how='snap')); yield from me.keep(n); me.flare = 0
def rule():
    c, w, me, fire, marks = start(2, 40, 84, 37); T = Twelve(w); f = crab(c, 112, 84, lambda: (112 + 4 * math.sin(c.t / 7), 84), .4)
    def go():
        keys.say('twelve fists, round his arms'); yield from me.stand(6); keys.say('thrown past it: they stick'); yield from cast(w, T, [((172, 56), 10, 7, 6, 0, 0)], keep=4); f.dir = 'right'; yield from cast(w, T, [((166, 106), 10, 7, 4, 0, 0)], near_=False, keep=4); yield from cast(w, T, [((190, 82), 10, 8, 26, 0, 0)], keep=5)
        yield from me.play(Key(P['guard'].but(sink=0), 5, -4, how='both')); keys.say('nine here, three out there'); yield from me.keep(8); c.want = .45; keys.say('heavy: he calls them home'); f.way = None; yield from call(w, T, CALL, 21, 5); c.want = 0
        keys.say('through whoever stands between'); yield from me.settle(5); yield from me.stand(2); f.stunned = 0; f.dir = 'left'; f.way = lambda: (104 + 4 * math.sin(c.t / 7), 84); f.speed = 1.4; yield from me.stand(5); keys.say('nothing out there: nothing comes'); yield from call(w, T, CALL, 8); yield from me.settle(5); yield from me.stand(60)
    return c.film(go(), n=130)
def fight():
    c, w, me, fire, marks = start(3, 160, 84, 39); me.dir = 'left'; T = Twelve(w); A = crab(c, 112, 84); B = crab(c, 78, 46, lambda: (90, 48), .5); C = crab(c, 62, 104, lambda: (80, 102), .5); G = big(c, -14, 80, None, 1.0); D = crab(c, 136, -12); E = crab(c, -16, 104); F = crab(c, -14, 52); X = {}
    for f in (A, B, C): f.dir = 'right'
    def go():
        keys.say('light: it sticks where it lands'); keys.stick(-1); yield from cast(w, T, [(A, 9.5, 5, 0, 0, 0)]); yield from cast(w, T, [((40, 78), 11, 7, 14, 0, 0)], near_=False); yield from cast(w, T, [(B, 9.5, 6, 0, 0, 0)])
        keys.say('light held: three at once'); keys.press('light', 1); w.load(9, 8); yield from me.play(Key(P['wind'].but(near=(-9, -11), sink=2, lean=-.35), 8, -2, how='both')); keys.stage(1); keys.let('light'); yield from cast(w, T, [((26, 46), 11, 8, 6, 0, 0), ((22, 98), 11, 8, 6, 0, 0), (C, 10, 7, 0, 0, 0)], None, 1, keep=4); keys.stick(0); yield from me.play(Key(P['guard'].but(sink=0), 5, 6, how='both'))
        keys.say('heavy: all come home'); c.want = .5; yield from call(w, T, OPEN_.but(view='right', near=(-7, -14), far=(12, -13), lean=-.15), 17, 1.5); [(setattr(f, 'stunned', 90), dies(c, f, 2 + 4 * i)) for i, f in enumerate((A, B, C))]; c.want = .1
        prowl(c, G, -62, 0, 2, 3.4); prowl(c, E, -78, 25, 4, 3.4); prowl(c, F, -84, -31, 4, 3.4); yield from me.play(Key(P['guard'].but(sink=0), 6, how='both')); yield from me.keep(3)
        while G.x < 91: yield
        G.speed = .3; keys.say('the big one takes it full'); keys.stick(-1); keys.press('light', 1)
        for i in range(3):
            keys.stage(1); shots = [[(G, 8, 5, 0, 0, -13), (G, 9, 6, 0, 0, 6), (E, 9, 6, 0, 0, 0)], [(G, 8, 5, 0, 1, -4), (F, 9, 6, 0, 0, 0), ((36, 84), 11, 8, 18, 0, 0)], [(G, 7.5, 5, 0, -1, 14), ((30, 56), 11, 8, 8, 0, 0), ((38, 107), 11, 8, 4, 0, 0)]][i]; yield from cast(w, T, shots, None, 5, i % 2 == 0, 4); me.flare = .2 * i
        keys.let('light'); G.way = None; D.way = lambda: (me.x - 23, me.y - 1); D.speed = 3.0; yield from cast(w, T, [((112, 38), 11, 7, 6, 0, 0), ((116, 108), 11, 7, 4, 0, 0), ((58, 34), 11, 8, 6, 0, 0)], 'light', 4, False, 5); me.flare = 0; keys.say('twelve are out: he is empty'); yield from me.play(Key(P['guard'].but(sink=0), 5, how='both')); w.big_ = .4
        while D.y < me.y - 5: yield
        D.way = None; keys.say('cold hands: it only shakes'); keys.tap('light'); yield from me.play(Key(P['wind'].but(near=(-8, -10), far=(8, -9)), 4, D.x + 25 - me.x if D.x + 25 > me.x else 0, how='both')); x0 = me.x; yield from me.play(Key(P['cross'].but(lean=.42, sink=0), 2, max(0, me.x - D.x - 20), how='into', smear='n')); hx, hy = me.hand(0); D.hit(-.4, 0, 0, 9, scrap=False); D.flash = 1; fold(c, D, -1, 6); c.puff(hx - 2, me.y + 1, me.y - hy, 4, 'yb', 9, vx=.6); yield from me.keep(3)
        yield from me.keep(6, fn=lambda i: setattr(me, 'p', P['guard'].but(sink=0, near=(8 + (1, -1)[i % 2], -10 + i % 2)))); D.stunned = 0; D.way = lambda: (me.x - 13, me.y - 1); D.speed = 1.6
        while abs(D.x - me.x) > 18: yield
        D.way = None; me.flash = 3; c.stop = 2; c.shake(6); me.gust = (1.6, .5); keys.say('and is bitten'); yield from me.play(Key(P['hurt'], 3, -10, 'snap')); D.vx = -.8; D.stunned = 6; yield from me.keep(4)
        keys.say('heavy held: he runs, they follow'); keys.press('heavy', 3); c.want = .6; T.swarm(G); y0 = me.y; me.flare = .7; G.dir = 'right'; r = me.go(21 - me.x, 3.5, run=True); n_ = (me.x - 21) / 3.5
        for i, _ in enumerate(r):
            me.y = y0 + 19 * math.sin(min(1, i / n_) * math.pi); me.dir = 'left'; keys.stage(1 + min(2, i // 12)) if i % 12 == 0 else None; me.gust = (.5, .3) if i % 5 == 0 else me.gust; yield
        me.y = y0; me.calm = False; me.dir = 'right'; keys.stick(1); G.stunned = 99; keys.say('and stick in it: all twelve'); dies(c, D, 3) if D.hits > 1 else None; yield from me.play(Key(P['guard'].but(sink=2, lean=-.1), 5, 3, how='out'))
        for i in range(24):
            if sum(q['foe'] is G for q in T.q) == 12: break
            yield
        G.shake = True; yield from me.keep(7); G.shake = False; keys.let('heavy'); c.want = .8; X['x'] = G.x; me.gust = (-1, 1); me.flare = 1; keys.say('he opens his arms'); wide = P['wide'].but(sink=1, view='right', near=(-8, -14), far=(12, -13), lean=-.1, hands='palm'); yield from me.play(Key(wide, 3, how='snap')); G.grip = True; T.tear(G)
        def drag(a, k):                              # its heels are dragged over the grass
            for j, dy in enumerate((0, 4)):
                for x in range(round(min(X['x'], X.get('end', G.x))) - 4 + 5 * j, round(X['x']) + 3 + 5 * j): n_ = noise(x / 7.0, j * 5.0, 3); up = round(noise(x / 5.0, 4.0 + j, 5) * 2); [dot(a, x, G0 + dy + q - up, v) for q, v in (((-2, 'g'), (-1, 'k'), (0, 'n'), (1, 'b'), (2, 'g')) if n_ > .42 else ((-1, 'g'), (0, 'n'), (1, 'g')) if n_ > .25 else ((0, 'g'),))]
        G0 = round(G.y) + 1; c.lay(drag, None, back=True)
        for i in range(28):
            if i == 4: keys.say('they tear out right through it')
            me.p = wide.but(near=(-8, -14 + (i % 3 == 0)), lean=-.1 - .012 * i, sink=1 + (i % 4 < 2)); yield
        X['end'] = G.x; keys.say('empty, it falls'); c.shake(6); lay_down(c, G, -1, 11, 3); G.z = 900; G.over = [burnt(0, -9)]; yield from me.keep(9); c.want = 0; me.flare = .3; keys.say('all twelve are home'); w.big_ = 1.0; yield from me.play(Key(P['guard'].but(sink=0), 6, how='both')); me.flare = 0; yield from me.settle(8); yield from me.stand(90)
    return c.film(go(), n=320)
